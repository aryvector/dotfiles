#!/usr/bin/env python3
"""Films the test session of nest.sh: every frame its compositor draws, for some seconds. Needs numpy.

usage: frames.py <seconds> [folder]   prints one line per frame: time in ms, how many pixels are pure magenta, and how many
of 115200 samples differ from the most common grey. Set the background of Hyprland to magenta first, and a frame in which the
desktop is missing gives itself away; an empty frame has hardly any samples that differ.
With a folder it keeps each frame there, a quarter as wide, as <time>.ppm.
"""
import glob, mmap, os, socket, struct, sys, time
import numpy as np

seconds, folder = float(sys.argv[1]), sys.argv[2] if len(sys.argv) > 2 else None
name = os.environ.get('NEST', 'nest')
nest = os.path.join(os.environ['XDG_RUNTIME_DIR'].removesuffix('/' + name), name)
sock = socket.socket(socket.AF_UNIX)
sock.connect(glob.glob(nest + '/wayland-?')[0])
u32 = lambda n: struct.pack('<I', n)
def string(s):
    b = s.encode() + b'\0'
    return u32(len(b)) + b + b'\0' * (-len(b) % 4)
def send(obj, op, body=b'', fds=()): socket.send_fds(sock, [u32(obj) + u32((8 + len(body)) << 16 | op) + body], fds)
buf = b''
def events():
    global buf
    while True:
        while len(buf) >= 8 and len(buf) >= (size := struct.unpack('<I', buf[4:8])[0] >> 16):
            obj, op, body = struct.unpack('<I', buf[:4])[0], buf[4] | buf[5] << 8, buf[8:size]
            buf = buf[size:]
            if obj == 1 and op == 0: sys.exit(f'protocol error: {body!r}')
            yield obj, op, body
        data = sock.recv(65536)
        if not data: sys.exit('the test session closed the connection')
        buf += data
stream = events()

REGISTRY, SYNC, SHM, OUTPUT, COPY, FIRST, POOL, BUFFER, NEXT = range(2, 11)      # a new number must be the next one
names = {}
send(1, 1, u32(REGISTRY)); send(1, 0, u32(SYNC))
for obj, op, body in stream:
    if obj == REGISTRY and op == 0:
        n = struct.unpack('<I', body[4:8])[0]
        names[body[8:8 + n - 1].decode()] = struct.unpack('<I', body[:4])[0]
    if obj == SYNC: break
for i, (what, version) in enumerate((('wl_shm', 1), ('wl_output', 1), ('zwlr_screencopy_manager_v1', 2))):
    send(REGISTRY, 0, u32(names[what]) + string(what) + u32(version) + u32(SHM + i))

memory, frame, end = None, FIRST, time.time() + seconds
while time.time() < end:
    send(COPY, 0, u32(frame) + u32(0) + u32(OUTPUT))
    for obj, op, body in stream:
        if obj != frame: continue
        if op == 0:                                                    # the buffer it wants; version 2 sends only this one
            form, width, height, stride = struct.unpack('<4I', body)
            if memory is None:
                fd = os.memfd_create('frame'); os.ftruncate(fd, stride * height); memory = mmap.mmap(fd, stride * height)
                send(SHM, 0, u32(POOL) + u32(stride * height), [fd])
                send(POOL, 0, u32(BUFFER) + u32(0) + u32(width) + u32(height) + u32(stride) + u32(form))
            send(frame, 2, u32(BUFFER))                                # once something has changed
        elif op == 2:
            image = np.frombuffer(memory, np.uint8).reshape(height, stride)[:, :width * 4].reshape(height, width, 4)
            at = round(time.time() * 1000)
            green = image[::4, ::8, 1]     # no line of four pixels slips through
            print(at, int(((image[..., 0] == 255) & (image[..., 1] == 0) & (image[..., 2] == 255)).sum()), green.size - int(np.bincount(green.ravel()).max()), flush=True)
            if folder:
                small = image[::4, ::4, :3]
                if form in (0, 1): small = small[..., ::-1]            # argb and xrgb lie backwards in memory
                with open(f'{folder}/{at}.ppm', 'wb') as out: out.write(f'P6 {small.shape[1]} {small.shape[0]} 255\n'.encode() + small.tobytes())
            break
        elif op == 3: sys.exit('the frame could not be copied')
    send(frame, 1)
    frame = max(NEXT, frame + 1)
