#!/usr/bin/env python3
"""Virtual keyboard and pointer for the test session of nest.sh. Speaks the Wayland wire format, so it needs no package.

usage: keys.py <step>...   e.g. keys.py +super tab wait:300 k -super
  tab       press and release        +super    press           -super      release
  wait:300  milliseconds             at:x,y    move pointer    by:dx,dy    move it relatively
  click     left button              wheel:1   one notch down
  area:5120x1440   the size of all screens together, for at: after it (2560x1440)
  click:right, click:middle          drag:dx[,dy]   hold the left button and move that far
  code:59   any other key by its Linux number, here F1
Each step prints its name and the time in ms, to compare with the shell's own log.
"""
import glob, os, socket, struct, sys, time

KEYS = {'esc': 1, 'tab': 15, 'super': 125, 'shift': 42, 'up': 103, 'down': 108, 'left': 105, 'right': 106, 'delete': 111, 'grave': 41, '0': 11, 'minus': 12, 'equal': 13, 'semicolon': 39, 'comma': 51, 'enter': 28,
        'ctrl': 29, 'alt': 56, 'backspace': 14, 'space': 57, 'volumeup': 115, 'volumedown': 114, 'mute': 113, 'micmute': 190,
        **{c: 16 + i for i, c in enumerate('qwertyuiop')}, **{c: 30 + i for i, c in enumerate('asdfghjkl')},
        **{c: 44 + i for i, c in enumerate('zxcvbnm')}, **{str(d): 1 + d for d in range(1, 10)}, **{f'f{d}': 58 + d for d in range(1, 5)}}
MODS = {'super': 64, 'shift': 1, 'ctrl': 4, 'alt': 8}

# Only ever the socket inside the test session's own folder: this cannot type into the real desktop.
name = os.environ.get('NEST', 'nest')
nest = os.path.join(os.environ['XDG_RUNTIME_DIR'].removesuffix('/' + name), name)
sock = socket.socket(socket.AF_UNIX)
sock.connect(glob.glob(nest + '/wayland-?')[0])

u32 = lambda n: struct.pack('<I', n & 0xffffffff)
fixed = lambda n: struct.pack('<i', round(n * 256))
def string(s):
    b = s.encode() + b'\0'
    return u32(len(b)) + b + b'\0' * (-len(b) % 4)
def send(obj, op, body=b'', fds=()):
    socket.send_fds(sock, [u32(obj) + u32((8 + len(body)) << 16 | op) + body], fds)

buf, keymap = b'', None
def pump(until):
    """Read events until `until(object, opcode, body)` is true."""
    global buf, keymap
    while True:
        while len(buf) >= 8 and len(buf) >= (size := struct.unpack('<I', buf[4:8])[0] >> 16):
            obj, op, body = struct.unpack('<I', buf[:4])[0], buf[4] | buf[5] << 8, buf[8:size]
            buf = buf[size:]
            if obj == 1 and op == 0: sys.exit(f'protocol error: {body!r}')
            if until(obj, op, body): return
        data, fds, *_ = socket.recv_fds(sock, 65536, 4)
        if not data: sys.exit('the test session closed the connection')
        buf += data
        if fds: keymap = fds[0]

REGISTRY, SYNC, SEAT, KMAN, PMAN, KBD, VKBD, VPTR = range(2, 10)
names = {}
def globals_done(obj, op, body):
    if obj == REGISTRY and op == 0:
        n = struct.unpack('<I', body[4:8])[0]
        names[body[8:8 + n - 1].decode()] = struct.unpack('<I', body[:4])[0]
    return obj == SYNC
def bind(name, new_id): send(REGISTRY, 0, u32(names[name]) + string(name) + u32(1) + u32(new_id))
send(1, 1, u32(REGISTRY)); send(1, 0, u32(SYNC)); pump(globals_done)
bind('wl_seat', SEAT); bind('zwp_virtual_keyboard_manager_v1', KMAN); bind('zwlr_virtual_pointer_manager_v1', PMAN)
send(SEAT, 1, u32(KBD))                                       # wl_keyboard, only to receive the session's keymap
fmt = []
pump(lambda obj, op, body: obj == KBD and op == 0 and (fmt.append(body) or True))
send(KMAN, 0, u32(SEAT) + u32(VKBD)); send(VKBD, 0, fmt[0], [keymap])
send(PMAN, 0, u32(SEAT) + u32(VPTR))

now = lambda: u32(int(time.monotonic() * 1000))
held, area = 0, (2560, 1440)
def key(name, down):
    global held
    send(VKBD, 1, now() + u32(KEYS[name]) + u32(down))
    if name in MODS:
        held = held | MODS[name] if down else held & ~MODS[name]
        send(VKBD, 2, u32(held) + u32(0) * 3)

for step in sys.argv[1:]:
    print(f'{time.time() * 1000:.1f} {step}', flush=True)
    verb, _, arg = step.partition(':')
    if verb == 'wait': time.sleep(float(arg) / 1000)
    elif verb == 'code': KEYS[step] = int(arg); key(step, 1); time.sleep(.03); key(step, 0)
    elif verb == 'area': area = tuple(map(int, arg.split('x')))
    elif verb == 'at':
        x, y = map(int, arg.split(','))
        send(VPTR, 1, now() + u32(x) + u32(y) + u32(area[0]) + u32(area[1])); send(VPTR, 4)
    elif verb == 'by':
        x, y = map(float, arg.split(','))
        send(VPTR, 0, now() + fixed(x) + fixed(y)); send(VPTR, 4)
    elif verb == 'click':
        button = {'': 272, 'right': 273, 'middle': 274}[arg]
        for down in 1, 0: send(VPTR, 2, now() + u32(button) + u32(down)); send(VPTR, 4); time.sleep(.03)
    elif verb == 'drag':
        send(VPTR, 2, now() + u32(272) + u32(1)); send(VPTR, 4)
        dx, dy = map(float, (arg + ',0').split(',')[:2])
        for _ in range(80): time.sleep(.004); send(VPTR, 0, now() + fixed(dx / 80) + fixed(dy / 80)); send(VPTR, 4)     # as often as a real mouse
        send(VPTR, 2, now() + u32(272) + u32(0)); send(VPTR, 4)
    elif verb == 'wheel':
        send(VPTR, 7, now() + u32(0) + fixed(15 * int(arg)) + u32(int(arg))); send(VPTR, 4)
    elif verb[0] == '+': key(verb[1:], 1)
    elif verb[0] == '-': key(verb[1:], 0)
    else: key(verb, 1); time.sleep(.03); key(verb, 0)
time.sleep(.1)
