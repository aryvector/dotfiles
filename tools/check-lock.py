#!/usr/bin/env python3
"""The lock screen, the idle lock and "stay awake", in a test session of their own called nest6.

  check-lock.py                 all checks, about six minutes
  check-lock.py shots <folder>  pictures only: every theme that is built, dark, light and with a wrong password

Never on the real session and never with a real password. It works on a copy of the repository in which the lock asks a
stand-in instead of the machine's PAM login (the password is "right"), suspend, reboot and power off only write a line
into a file, and Noctalia is a stand-in too. nest.sh gives it buses, sound and a password helper of its own; this script
adds a systemd user manager. Before each lock it proves that all of this is so, and stops if it is not.
"""
import atexit, json, os, re, shutil, signal, subprocess, sys, tempfile, threading, time
from pathlib import Path

if sys.argv[1:2] == ['player']:   # a music player for the private bus, started further down
    import dbus, dbus.service
    from dbus.mainloop.glib import DBusGMainLoop
    from gi.repository import GLib
    assert 'nest6' in os.environ['DBUS_SESSION_BUS_ADDRESS']
    DBusGMainLoop(set_as_default=True)
    P = 'org.mpris.MediaPlayer2'
    track = dbus.Dictionary({'mpris:trackid': dbus.ObjectPath('/t/1'), 'mpris:length': dbus.Int64(276_000_000), 'xesam:title': 'Last train, <b>empty</b> platform'}, signature='sv')
    props = {P: {'Identity': 'test', 'CanQuit': False, 'CanRaise': False, 'HasTrackList': False},
             P + '.Player': {'PlaybackStatus': 'Paused', 'Metadata': track, 'Position': dbus.Int64(112_000_000), 'Rate': 1.0, 'MinimumRate': 1.0, 'MaximumRate': 1.0,
                             'Volume': 1.0, 'CanControl': True, 'CanPlay': True, 'CanPause': True, 'CanSeek': False, 'CanGoNext': False, 'CanGoPrevious': False}}
    class Player(dbus.service.Object):
        @dbus.service.method('org.freedesktop.DBus.Properties', in_signature='ss', out_signature='v')
        def Get(self, face, name): return props[face][name]
        @dbus.service.method('org.freedesktop.DBus.Properties', in_signature='s', out_signature='a{sv}')
        def GetAll(self, face): return props.get(face, {})
    name = dbus.service.BusName(P + '.test', dbus.SessionBus())
    Player(name, '/org/mpris/MediaPlayer2')
    GLib.MainLoop().run()
    sys.exit()
if sys.argv[1:2] == ['logind']:   # tells the private system bus that the machine goes to sleep, and that it is awake again
    import dbus, dbus.service
    from dbus.mainloop.glib import DBusGMainLoop
    DBusGMainLoop(set_as_default=True)
    assert 'nest6' in os.environ['DBUS_SYSTEM_BUS_ADDRESS']
    class Logind(dbus.service.Object):
        @dbus.service.signal('org.freedesktop.login1.Manager', signature='b')
        def PrepareForSleep(self, start): pass
    logind = Logind(dbus.service.BusName('org.freedesktop.login1', dbus.SystemBus()), '/org/freedesktop/login1')
    print('ready', flush=True)
    for line in sys.stdin: logind.PrepareForSleep(line.strip() == 'sleep'); logind.connection.flush()
    sys.exit()

real = Path(os.environ['XDG_RUNTIME_DIR'])
if real.name.startswith('nest'): sys.exit('this is a test session already')
real_signature = os.environ.get('HYPRLAND_INSTANCE_SIGNATURE', '')
nest = real / 'nest6'
if nest.exists(): sys.exit(f'{nest} exists: another run is going on, or one ended badly. See its pid file before you remove anything.')

# --- the copy -------------------------------------------------------------------------------------------------------
copy = Path(tempfile.mkdtemp(prefix='aryshell-lock-'))
atexit.register(shutil.rmtree, copy, ignore_errors=True)
for part in ('bin', 'hypr', 'shell', 'tools', 'systemd'):
    shutil.copytree(Path(__file__).resolve().parents[1] / part, copy / part)

def patch(file, old, new):
    path = copy / file
    text = path.read_text()
    if text.count(old) != 1: sys.exit(f'{file}: expected {old!r} once, found it {text.count(old)} times. Nothing was started.')
    path.write_text(text.replace(old, new))

def stub(name, text):
    path = copy / name
    path.write_text(f'#!/bin/sh\n{text}\n'); path.chmod(0o755)
    return path
log = copy / 'log'; log.touch()
(copy / 'pam').mkdir()
stub('password', '[ "$(/usr/bin/tr -d "\\0")" = right ]')
(copy / 'pam/stand-in').write_text(f'auth required pam_exec.so quiet expose_authtok {copy}/password\n')
(copy / 'pam/blocked').write_text(f'auth optional pam_echo.so The account is locked due to 3 failed logins.\nauth required pam_exec.so quiet expose_authtok {copy}/password\nauth requisite pam_deny.so\n')
patch('shell/lock.qml', 'config: "login"', f'config: "stand-in"; configDirectory: "{copy}/pam"')
patch('shell/LockScreen.qml', '["systemctl", what]', f'["{stub("power", f"echo power $1 >>{log}")}", what]')
inhibit = stub('inhibit', f'''trap 'echo free "$1" "$2" >>{log}' EXIT; trap exit TERM
echo hold "$1" "$2" >>{log}; cat <&0 & wait''')
patch('shell/services/Idle.qml', '["systemd-inhibit"', f'["{inhibit}"')
os.environ['NEST'] = 'nest6'
if '${NEST:-' not in (copy / 'tools/nest.sh').read_text(): sys.exit('nest.sh does not know NEST. Nothing was started.')

os.environ |= {'DBUS_SESSION_BUS_ADDRESS': f'unix:path={nest}/bus', 'DBUS_SYSTEM_BUS_ADDRESS': f'unix:path={nest}/system-bus', 'XDG_DATA_HOME': str(copy / 'data')}
art = Path(__file__).resolve().parents[1] / 'wallpapers/others/menu/lock.png'
if art.exists():
    (copy / 'data/aryshell/menu').mkdir(parents=True); shutil.copy(art, copy / 'data/aryshell/menu/lock.png')

sys.path.insert(0, str(copy / 'tools'))
import nestlib
from nestlib import check, hypr, inside, keys, tools
assert nestlib.nest == nest and tools == copy / 'tools'

# --- what the checks use --------------------------------------------------------------------------------------------
LOCK = nest / 'config/quickshell/aryshell/lock.qml'
def prove():
    """Every lock command goes through here first."""
    env = dict(line.split('=', 1) for line in inside('env').splitlines() if '=' in line)
    lock = LOCK.read_text() + LOCK.with_name('LockScreen.qml').read_text()
    facts = {
        'runtime folder': env['XDG_RUNTIME_DIR'] == str(nest),
        'display': (nest / env['WAYLAND_DISPLAY']).is_socket(),
        'Hyprland': env['HYPRLAND_INSTANCE_SIGNATURE'] != real_signature and (nest / 'hypr' / env['HYPRLAND_INSTANCE_SIGNATURE']).is_dir(),
        'session bus': str(nest) in env['DBUS_SESSION_BUS_ADDRESS'], 'system bus': str(nest) in env['DBUS_SYSTEM_BUS_ADDRESS'],
        'stand-in for the login': 'config: "stand-in"' in lock and 'config: "login"' not in lock and '"systemctl"' not in lock,
        'the copy': LOCK.resolve() == copy / 'shell/lock.qml',
        'the password helper': inside('which', 'qs') == str(nest / 'bin/qs') and '/helper' in (nest / 'bin/qs').read_text(),
        'stand-in for Noctalia': inside('which', 'noctalia') == str(nest / 'bin/noctalia') and str(log) in (nest / 'bin/noctalia').read_text()}
    if not all(facts.values()): stop(f'NOT SAFE, stopped before locking: {[k for k, v in facts.items() if not v]}')
def stop(why):
    down(); sys.exit(why)
def ctl(*args): return subprocess.run([tools / 'nest.sh', 'in', 'systemctl', '--user', *args], capture_output=True, text=True)
def wait(test, seconds=5):
    end = time.time() + seconds
    while not (got := test()) and time.time() < end: time.sleep(.02)
    return got
def locked(): return json.loads(inside('hyprctl', 'locked', '-j'))['locked']
def secure(): return inside('qs', '-p', str(LOCK), 'ipc', 'call', 'lock', 'secure') == 'true'
def pid():
    """The lock process. Its command line and its runtime folder say that it is ours."""
    for p in Path('/proc').glob('[0-9]*'):
        try:
            if str(LOCK).encode() in (line := (p / 'cmdline').read_bytes()) and line.startswith((b'/usr/bin/qs\0', b'qs\0')) and b'\0-n\0' in line \
                    and f'XDG_RUNTIME_DIR={nest}'.encode() in (p / 'environ').read_bytes().split(b'\0'): return int(p.name)
        except OSError: pass
def lock():
    prove()
    out = subprocess.run([tools / 'nest.sh', 'in', copy / 'bin/aryshell', 'lock'], capture_output=True, text=True, timeout=20)
    return out.returncode, locked(), secure()
def type_(word): keys(*word, 'enter')
def unlock(): type_('right'); return wait(lambda: not locked())
def complaints():
    """What the running lock wrote about its own files."""
    return [l for l in inside('qs', '-p', str(LOCK), 'log').splitlines() if '.qml' in l and ('WARN' in l or 'ERROR' in l) and not re.search(r'Cannot open.*/aryshell/.*\.(png|jpe?g)', l)]
def shot(file): inside('grim', str(file))
def pixels(*area):
    from PIL import Image
    import io
    raw = subprocess.run([tools / 'nest.sh', 'in', 'grim', '-t', 'ppm', *area, '-'], capture_output=True).stdout
    return Image.open(io.BytesIO(raw)).convert('RGB')
PLATE = '-g', '1960,705 500x82'
THEMES = copy / 'shell/themes'
def built(): return [f.parent.name for f in sorted(THEMES.glob('*/theme.json')) if json.loads(f.read_text()).get('status') != 'coming']
def choose(**choice): state(json.dumps(choice))
def state(text): (nest / 'state/aryshell/state.json').write_text(text)
def awake(word): return inside(str(copy / 'bin/aryshell'), 'awake', word)
def lines(word): return log.read_text().splitlines().count(word)

class Recording:
    """Pictures of one spot of the screen, as fast as they come. The spot shows a magenta window when nothing is locked."""
    def __enter__(self):
        self.shots, self.on = [], True
        def record():
            while self.on: self.shots.append((time.time(), pixels('-g', '1200,700 40x40').getpixel((20, 20))))
        self.threads = [threading.Thread(target=record) for _ in range(6)]
        for t in self.threads: t.start()
        return self
    def __exit__(self, *_):
        self.on = False
        for t in self.threads: t.join()
        self.shots.sort()
        self.seen = sum(p[0] > 200 and p[1] < 60 and p[2] > 200 for _, p in self.shots)
        self.gap = max(b[0] - a[0] for a, b in zip(self.shots, self.shots[1:])) * 1000

def up():
    subprocess.run([tools / 'nest.sh', 'up'], check=True, stdout=subprocess.DEVNULL)
    stand_in = nest / 'bin/noctalia'; stand_in.write_text(f'#!/bin/sh\necho noctalia "$@" >>{log}\n'); stand_in.chmod(0o755)
    units = nest / 'config/systemd/user'; units.mkdir(parents=True)
    shutil.copy(copy / 'systemd/aryshell-lock.service', units)
    # Its sockets would take the place of the buses and the sound that nest.sh started.
    for unit in 'sockets.target', 'timers.target', 'paths.target': (units / unit).symlink_to('/dev/null')
    global manager
    manager = subprocess.Popen([tools / 'nest.sh', 'in', 'env', '-u', 'NOTIFY_SOCKET', '-u', 'MANAGERPID', '/usr/lib/systemd/systemd', '--user', '--unit=basic.target'],
                               stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
    wait(lambda: ctl('is-active', 'basic.target').returncode == 0)
    window('magenta')
    prove()
def shells():
    said = inside('qs', '-c', 'aryshell', 'list', '-j')
    return [i['pid'] for i in json.loads(said)] if said.startswith('[') else []   # a sentence when there is none
def ready(): return inside('qs', '-c', 'aryshell', 'ipc', 'call', 'shell', 'ready') == 'true'
def crash():
    """The shell dies. The loop of "aryshell keep" starts it again, or gives up when it is the second time in a minute."""
    for p in shells(): os.kill(p, signal.SIGKILL)
def shell(mode): return subprocess.run([tools / 'nest.sh', 'in', copy / 'bin/aryshell', 'shell', mode], capture_output=True, text=True, timeout=40).returncode
def window(colour):
    subprocess.Popen([tools / 'nest.sh', 'in', 'kitty', '--config', 'NONE', '-o', f'background={colour}', '-o', 'confirm_os_window_close=0', '--class', colour, 'cat'],
                     stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    wait(lambda: any(w['class'] == colour for w in hypr('clients'))); time.sleep(.5)
def down():
    if nest.exists():
        ctl('stop', 'aryshell-lock.service'); ctl('exit')
        try: manager.wait(5)
        except Exception: pass
        subprocess.run(['chmod', '-R', 'u+rwx', nest], stderr=subprocess.DEVNULL)   # systemd leaves folders without any rights
        subprocess.run([tools / 'nest.sh', 'down'])

# --- the checks -----------------------------------------------------------------------------------------------------
def pictures(folder):
    folder = Path(folder).resolve(); folder.mkdir(parents=True, exist_ok=True)
    player = subprocess.Popen([tools / 'nest.sh', 'in', sys.executable, __file__, 'player'], stderr=subprocess.DEVNULL)
    shell('off')
    for id in built():
        for look in 'dark', 'light':
            name = f'{id}, {look}'
            choose(theme=id, look=look)
            check(f'{name}: locked', lock(), (0, True, True)); time.sleep(1.5)
            check(f'{name}: the theme draws without complaints', complaints(), [])
            keys(*'right'); shot(folder / f'lock-{id}-{look}.png')
            keys('esc'); type_('wrong'); shot(folder / f'lock-{id}-{look}-wrong.png')
            check(f'{name}: unlocked', unlock(), True); time.sleep(.5)
    player.kill()

def checks():
    check('0. the service is known', ctl('cat', 'aryshell-lock.service').returncode, 0)
    check('0. locks, and only then says so', lock(), (0, True, True))
    check('0. the theme draws without complaints', complaints(), [])
    first = pid()
    check('0. a second lock changes nothing', (lock(), pid()), ((0, True, True), first))

    empty = pixels(*PLATE)
    keys(*'wron'); check('1. the plate shows that keys arrive', pixels(*PLATE) != empty, True)
    type_('g')
    check('1. wrong password: stays locked', (locked(), secure()), (True, True))
    check('1. ... and the field is empty', pixels(*PLATE) == empty, True)
    keys('enter', 'enter'); check('1. enter on an empty field is no try', (locked(), secure()), (True, True))
    check('2. right password: unlocks', unlock(), True)
    check('2. ... and the process is gone', wait(lambda: pid() is None), True)
    check('2. ... and the service does not bring it back', (time.sleep(1), pid(), ctl('is-active', 'aryshell-lock.service').stdout.strip()), (None, None, 'inactive'))
    check('   the window behind can be seen', pixels('-g', '1200,700 40x40').getpixel((20, 20))[0] > 200, True)

    good = (copy / 'password').read_text()
    lock(); time.sleep(1)
    status = Path(f'/proc/{pid()}/status').read_text()
    print('     memory in MB:', {k: int(re.search(k + r':\s+(\d+)', status)[1]) // 1024 for k in ('VmRSS', 'RssAnon', 'RssFile')})
    keys('+shift', 'r', '1', '-shift', 'g', '+shift', 'code:12', '-shift', 'code:57', '1')
    stub('password', '[ "$(/usr/bin/tr -d "\\0")" = "R!g_ 1" ]')
    keys('enter'); check('2. a password with capitals, signs and a space arrives whole', wait(lambda: not locked()), True)
    (copy / 'password').write_text(good)

    lock()
    inside('hyprctl', 'output', 'create', 'headless', 'two'); time.sleep(1.5)
    check('2. a second screen that comes while locked is locked too', (locked(), secure(), len(set(pixels('-o', 'two').resize((64, 36)).getcolors(4000))) > 3), (True, True, True))
    inside('hyprctl', 'output', 'remove', 'two'); time.sleep(.5)
    before = pid()
    inside('hyprctl', 'output', 'remove', 'nest'); time.sleep(1); inside('hyprctl', 'output', 'create', 'headless', 'nest'); time.sleep(2)
    check('2. every screen goes and comes back: locked, the same process', (locked(), wait(secure), pid() == before), (True, True, True))
    check('2. ... and the password opens it', unlock(), True)

    with Recording() as film:
        lock(); time.sleep(.3)
        since = time.time()
        for _ in range(3):
            victim = pid(); killed = time.time()
            os.kill(victim, signal.SIGKILL)
            back = wait(lambda: (p := pid()) and p != victim and secure(), 4)
            print(f'     locked again {1000 * (time.time() - killed):.0f} ms after kill -9')
            check('4. locked again within 2 s after kill -9', bool(back) and time.time() - killed < 2, True)
            time.sleep(.3)
    film.shots = [s for s in film.shots if s[0] > since]
    seen = sum(p[0] > 200 and p[1] < 60 and p[2] > 200 for _, p in film.shots)
    rate = len(film.shots) / (film.shots[-1][0] - film.shots[0][0])
    print(f'     {len(film.shots)} pictures, {rate:.0f} per second, longest gap {film.gap:.0f} ms')
    check('3. at least 60 pictures per second', rate >= 60, True)
    check('3. no picture shows the window behind', seen, 0)
    check('4. ... and the password opens it', unlock(), True)

    lock()
    ctl('stop', 'aryshell-lock.service'); time.sleep(.3)
    if victim := pid(): os.kill(victim, signal.SIGKILL)
    time.sleep(2)
    check('5. service stopped: still locked, no process', (locked(), pid()), (True, None))
    picture = pixels()
    check('5. ... and no window on the screen', any(p[0] > 200 and p[1] < 60 and p[2] > 200 for _, p in picture.resize((256, 144)).getcolors(40000)), False)
    if len(sys.argv) > 2: picture.save(sys.argv[2])
    check('5. ... and "aryshell lock" gives the prompt back', (lock(), unlock()), ((0, True, True), True))

    lock()
    functions = re.findall(r'function (\w+)', inside('qs', '-p', str(LOCK), 'ipc', 'show'))
    check('6. the lock answers one question and has no other function', functions, ['secure'])
    before = (hypr('activewindow').get('address'), len(hypr('clients')), hypr('activeworkspace')['id'])
    keys('+super', 'tab', 'wait:300', 'k', '-super'); keys('+super', 'b', '-super'); keys('+super', 'e', '-super'); keys('+super', '2', '-super')
    keys('+super', 'wait:100', '-super'); keys('esc')
    time.sleep(1)
    check('7. Super+Tab, summon keys and workspaces do nothing', (hypr('activewindow').get('address'), len(hypr('clients')), hypr('activeworkspace')['id']), before)
    check('7. ... and nothing of ours is above the lock', (locked(), nestlib.submap() in ('', 'ok', 'nil')), (True, True))

    keys('code:60'); check('8. F2 once does nothing', lines('power reboot'), 0)
    time.sleep(3.2); keys('code:60'); check('8. ... nor again after three seconds', lines('power reboot'), 0)
    keys('code:60'); check('8. ... twice: reboot', lines('power reboot'), 1)
    keys('code:61', 'code:61'); keys('code:59')
    check('8. F3 twice: power off, F1: suspend, still locked', (lines('power poweroff'), lines('power suspend'), locked()), (1, 1, True))
    check('8. ... and the password still opens it', unlock(), True)

    # Without the service, as on a system without systemd.
    ctl('mask', '--runtime', 'aryshell-lock.service'); shutil.move(nest / 'config/systemd/user/aryshell-lock.service', copy / 'unit'); ctl('daemon-reload')
    check('9. locks without the service', lock(), (0, True, True))
    victim = pid(); os.kill(victim, signal.SIGKILL)
    check('9. ... comes back after kill -9', bool(wait(lambda: (p := pid()) and p != victim and secure(), 2)), True)
    check('9. ... and unlocks for good', (unlock(), time.sleep(1), pid()), (True, None, None))
    ctl('unmask', '--runtime', 'aryshell-lock.service'); shutil.move(copy / 'unit', nest / 'config/systemd/user/aryshell-lock.service'); ctl('daemon-reload')

    # PAM says why it refuses, as pam_faillock does for a blocked account.
    patch('shell/lock.qml', 'config: "stand-in"', 'config: "blocked"'); (copy / 'pam/stand-in').rename(copy / 'pam/x')
    (copy / 'shell/lock.qml').write_text((copy / 'shell/lock.qml').read_text().replace('config: "blocked"', 'config: "stand-in"')); (copy / 'pam/blocked').rename(copy / 'pam/stand-in')
    lock(); type_('right'); check('10. a blocked account stays locked with the right password', locked(), True)
    if len(sys.argv) > 2: shot(Path(sys.argv[2]).with_name('blocked.png'))
    (copy / 'pam/x').rename(copy / 'pam/stand-in'); check('10. ... and opens when the block is over', unlock(), True)

    # The theme is broken: the password must still work.
    drawing = copy / 'shell/themes/menu/Lock.qml'; good = drawing.read_text(); drawing.write_text('nonsense')
    check('11. locks with a broken theme file', lock(), (0, True, True))
    check('11. ... and the password opens it', unlock(), True); drawing.write_text(good)

    lit = lambda: hypr('monitors')[0]['dpmsStatus']
    watching = lambda: inside('qs', '-c', 'aryshell', 'ipc', 'call', 'awake', 'watching')
    idle = nest / 'state/aryshell/idle'
    check('12. without a setting nothing counts the time', (idle.exists(), watching()), (False, 'false'))
    idle.write_text('0 0\n'); time.sleep(.5); check('12. ... nor with "0 0"', watching(), 'false')
    keys('by:1,0'); time.sleep(9); check('12. ... and nothing locks or goes dark', (locked(), lit()), (False, True))
    prove(); idle.write_text('4 7\n'); keys('by:1,0'); start = time.time()
    check('12. with "4 7" it locks by itself', bool(wait(locked, 8)), True); print(f'     after {time.time() - start:.1f} s')
    check('12. ... turns the screen off', wait(lambda: not lit(), 6), True); print(f'     after {time.time() - start:.1f} s')
    keys('esc'); check('12. ... a key turns it on, still locked', (wait(lit, 2), locked()), (True, True))
    check('12. ... and the password opens it', unlock(), True)

    block = '--what=idle:sleep --mode=block'
    check('13. stay awake goes on and off', (awake('status'), awake('on'), awake('toggle'), awake('toggle')), ('off', 'on', 'off', 'on'))
    check('13. ... and asks to block sleep', (wait(lambda: lines(f'hold {block}') == 2), lines(f'free {block}')), (True, 1))
    keys('by:1,0'); time.sleep(9)
    check('13. ... nothing locks, the screen stays on', (locked(), lit()), (False, True))
    check('13. ... Super+L still locks', (prove(), keys('+super', 'l', '-super'), bool(wait(secure)))[2], True); unlock()
    old = shells(); crash(); wait(lambda: shells() not in ([], old) and ready(), 8)
    check('13. ... a dead shell blocks nothing, a new one goes on with it', (lines(f'free {block}'), awake('status'), wait(lambda: lines(f'hold {block}') == 3)), (2, 'on', True))
    check('13. ... off: the block ends', (awake('off'), wait(lambda: lines(f'free {block}') == 3)), ('off', True))

    # Fullscreen video: mpv asks for it itself, and only while it plays.
    video = copy / 'v.mp4'
    subprocess.run(['ffmpeg', '-loglevel', 'error', '-f', 'lavfi', '-i', 'testsrc=size=320x180:rate=30:duration=60', video])
    mpv = subprocess.Popen([tools / 'nest.sh', 'in', 'mpv', '--no-config', '--fs', '--ao=null', '--vo=gpu', str(video)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    wait(lambda: any(w['class'] == 'mpv' for w in hypr('clients'))); unlock() if locked() else None; nestlib.focus('mpv'); time.sleep(9)
    check('14. a fullscreen video holds the lock and the dark screen back', (locked(), lit()), (False, True))
    keys('space' if 'space' in (tools / 'keys.py').read_text() else 'code:57')
    check('14. ... until it is paused', bool(wait(locked, 9)), True)
    unlock(); mpv.terminate()
    idle.unlink(); time.sleep(.5)

    delay = '--what=sleep --mode=delay'
    logind = subprocess.Popen([tools / 'nest.sh', 'in', sys.executable, __file__, 'logind'], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
    logind.stdout.readline(); time.sleep(.5)
    def tell(word): prove(); logind.stdin.write(word + '\n'); logind.stdin.flush()
    held, free = lines(f'hold {delay}'), lines(f'free {delay}')
    check('15. sleep waits for the lock', held > free, True)
    tell('sleep'); check('15. ... which comes', bool(wait(secure)), True)
    check('15. ... and then lets it go', (wait(lambda: lines(f'free {delay}') == free + 1), lines(f'hold {delay}')), (True, held))
    tell('awake'); check('15. after the sleep: locked, and ready for the next', (wait(lambda: lines(f'hold {delay}') == held + 1), locked()), (True, True))
    check('15. ... and the password opens it', unlock(), True)
    logind.stdin.close()

    inside('hyprctl', 'eval', 'hl.config({ misc = { allow_session_lock_restore = false } })')
    check('16. a session in which a crashed lock could not come back: says that it does not lock', lock(), (1, False, False))
    inside('hyprctl', 'reload', 'config-only')

    # The real notifications of the shell, and a song.
    def corner(y): return len(pixels('-g', f'104,{y} 500x40').getcolors(9000)) > 1
    song = subprocess.Popen([tools / 'nest.sh', 'in', sys.executable, __file__, 'player'], stderr=subprocess.DEVNULL)
    unread = lambda: json.loads(inside('qs', '-c', 'aryshell', 'ipc', 'call', 'shell', 'notices'))['unread']
    check('17. no notification: no line', (unread(), lock(), time.sleep(1.5), corner(1196), corner(1244)), (0, (0, True, True), None, False, True))
    for i in 1, 2, 3: inside('notify-send', '-a', 'test', f'secret {i}', 'nobody may read this')
    check('17. three come while locked: the shell counts them, the lock shows a line', (unread(), wait(lambda: corner(1196), 12)), (3, True))
    if len(sys.argv) > 2: shot(Path(sys.argv[2]).with_name('notices.png'))
    unlock(); song.terminate()

    def film_of(what, act, then):
        """`act` happens while locked. No picture may show the window behind, and afterwards `then` must hold."""
        with Recording() as film: result = act(); time.sleep(.5)
        rate = len(film.shots) / (film.shots[-1][0] - film.shots[0][0])
        check(f'18. {what}: stays locked', (locked(), bool(wait(secure))), (True, True))
        check('18. ... no picture shows the window behind', (film.seen, rate > 60), (0, True))
        check('18. ... ' + then[0], then[1](), True)
        return result
    mode = lambda: (nest / 'state/aryshell/mode').read_text().strip()
    def dies(p): os.kill(p, signal.SIGKILL)
    def lock_dies(): old = pid(); dies(old); return wait(lambda: pid() not in (None, old) and secure(), 5)
    def both(): old = shells(), pid(); crash(); dies(old[1]); wait(lambda: pid() not in (None, old[1]) and secure(), 5); wait(lambda: mode() == 'off' or shells() not in ([], old[0]) and ready(), 8)
    nestlib.focus('magenta')
    check('18. shell on, and unlocked the window can be seen', (shell('on'), pixels('-g', '1200,700 40x40').getpixel((20, 20))[0] > 200), (0, True))
    lock(); same = pid(); old = shells()
    film_of('the shell is killed', lambda: (crash(), wait(lambda: shells() not in ([], old) and ready(), 8)), ('the same lock, a new shell', lambda: pid() == same and shells() != old and mode() == 'on'))
    film_of('the shell crashes twice in a minute and goes off, the lock dies with it', both, ('the shell is off', lambda: bool(wait(lambda: mode() == 'off' and not shells(), 8))))
    film_of('shell off, then the lock dies', lock_dies, ('it came back', lambda: pid() is not None))
    check('18. ... and the password opens it', unlock(), True)
    check('18. shell on', shell('on'), 0); lock()
    film_of('shell and lock are killed together', both, ('both are back', lambda: mode() == 'on' and ready()))
    for word in 'beside', 'off', 'beside', 'on':
        same = pid()
        film_of(f'shell {word}', lambda: shell(word), ('the same lock', lambda: pid() == same and mode() == word))
        film_of(f'the lock dies in mode {word}', lock_dies, ('it came back', lambda: pid() not in (None, same)))
    check('18. ... and the password opens it', unlock(), True)

    # A password prompt of the shell wants every key. The lock must win.
    polkit = subprocess.Popen([tools / 'nest.sh', 'in', sys.executable, tools / 'stand-in.py', 'polkit'], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
    polkit.stdout.readline(); shell('on'); time.sleep(1)
    prompt = lambda: 'aryshell-prompt' in inside('hyprctl', 'layers')
    lock(); polkit.stdin.write('test\n'); polkit.stdin.flush()
    check('19. a password prompt opens behind the lock', bool(wait(prompt)), True)
    check('19. ... the keys still go to the lock', (type_('wrong'), locked(), unlock(), prompt()), (None, True, True, True))
    keys('esc'); polkit.terminate()

    # Beside another shell, Noctalia looks after it.
    # Except light or dark, asked once at each start of the shell. Night light may not be in here: that is for the open panel.
    said = lambda: [l for l in log.read_text().splitlines() if l.startswith('noctalia') and l != 'noctalia msg theme-mode-get']
    shell('beside')
    check('20. beside: stay awake goes to Noctalia, and says so', [('Noctalia' in awake(w)) for w in ('on', 'off', 'toggle', 'status')], [True] * 4)
    check('20. ... with these words', said(), ['noctalia msg caffeine-enable', 'noctalia msg caffeine-disable', 'noctalia msg caffeine-toggle'])
    shell('on'); check('20. on: ours again', (awake('on'), awake('off'), len(said())), ('on', 'off', 3))

    themes()

def themes():
    """The lock wears the chosen theme. The shell is off: it would put a wrong choice right before the lock reads it."""
    shell('off')
    own = [i for i in built() if (THEMES / i / 'Lock.qml').exists()]
    MENU, INK, PLAIN = (198, 255, 0), (26, 26, 26), (14, 14, 14)   # the slab in dark and in light, and the prompt without a drawing
    BLUE, ORANGE = (16, 16, 255), (255, 128, 0)
    def opens(name, colour, wrong=False):
        """Locks, looks at the drawing, and opens with the password. No window may be seen."""
        got = lock(); time.sleep(.7)
        whole = pixels()
        window = any(p[0] > 200 and p[1] < 60 and p[2] > 200 for _, p in whole.resize((256, 144)).getcolors(40000))
        stays = (type_('wrong'), locked())[1] if wrong else True
        check(name, (got, whole.getpixel((2400, 1200)), window, stays, unlock()), ((0, True, True), colour, False, True, True))
        wait(lambda: pid() is None)
    def theme(id, lock_qml, **more):
        (THEMES / id).mkdir(exist_ok=True)
        (THEMES / id / 'theme.json').write_text(json.dumps({'id': id, 'name': id, 'dark': {'bg': '#1010ff'}, 'light': {'bg': '#ff8000'}, 'fonts': {'mono': 'JetBrains Mono'}} | more))
        if lock_qml: (THEMES / id / 'Lock.qml').write_text(lock_qml)
    needs = 'required property var t; required property bool light; required property string user; required property int typed; required property string message; ' \
            'required property bool caps; required property string layout; required property string power; required property int notices; required property var player\n'
    def drawing(rest='', imports='', root='Rectangle'): return f'import QtQuick\n{imports}\n{root} {{ {needs} color: light ? t.light.bg : t.dark.bg\n{rest} }}\n'

    choose(look='dark'); opens('21. dark', MENU)
    choose(look='light'); opens('21. light', INK)
    for name, text in ('empty', ''), ('cut off', '{"theme": "blue", "look": "li'), ('a list', '["light"]'), ('null', 'null'), ('wrong kinds', '{"theme": 7, "look": {"a": 1}}'):
        state(text); opens(f'22. state.json is broken, {name}: main menu, dark', MENU)
    (nest / 'state/aryshell/state.json').unlink(); opens('22. no state.json: main menu, dark', MENU)

    theme('blue', drawing('Near { text: message }')); (THEMES / 'blue/Near.qml').write_text('import QtQuick\nText { color: "white" }\n')
    choose(theme='blue', look='dark'); opens('23. a theme with its own lock, dark', BLUE, wrong=True)
    choose(theme='blue', look='light'); opens('23. ... light', ORANGE)
    choose(theme='menu', look='dark', mix={'menu': {'window': 'blue', 'clock': 'blue'}}); opens('23. a mix borrows no lock: the main theme draws it', MENU)
    for id in 'nosuch', '../themes/blue', 'blue/../blue', 'blue/', '..', '.', '', 'Blue', 'index\n':
        choose(theme=id, look='dark'); opens(f'24. theme {id!r}: main menu', MENU)
    theme('later', drawing(), status='coming'); choose(theme='later'); opens('24. a theme that is not built yet: main menu', MENU)

    broken = {
        'without a Lock.qml': None,
        'with a syntax error': 'import QtQuick\nItem { nonsense',
        'with an unknown type': drawing('Nonsense {}'),
        'that wants a property nobody gives': drawing('required property int extra'),
        'that asks for qs.core': drawing(imports='import qs.core'),
        'that is a window': drawing(imports='import Quickshell', root='PanelWindow')}
    for i, (what, text) in enumerate(broken.items()):
        theme(f'broken{i}', text); choose(theme=f'broken{i}'); opens(f'25. a lock {what}: main menu', MENU, wrong=True)
    theme('nojson', drawing()); (THEMES / 'nojson/theme.json').write_text('{'); choose(theme='nojson'); opens('25. a theme.json that is broken: main menu', MENU)

    theme('throws', drawing('Component.onCompleted: { throw new Error("test") } Timer { interval: 50; repeat: true; running: true; onTriggered: nothing.at.all() } Text { text: t.no.such.thing }'))
    choose(theme='throws'); opens('26. a lock that throws at run time', BLUE, wrong=True)
    theme('hides', drawing('visible: false')); choose(theme='hides'); opens('27. a lock that hides itself: the plain prompt', PLAIN, wrong=True)
    theme('covers', drawing('z: 1000\nRectangle { anchors.fill: parent; color: parent.color; z: 1000 }\n'
        'TextInput { id: mine; focus: true; onActiveFocusChanged: if (!activeFocus) forceActiveFocus(); Component.onCompleted: forceActiveFocus(); Keys.onPressed: event => event.accepted = true }\n'
        'Timer { interval: 20; repeat: true; running: true; onTriggered: mine.forceActiveFocus() }\nMouseArea { anchors.fill: parent; onPressed: mine.forceActiveFocus() }\n'
        'Shortcut { sequences: ["Return", "Enter", "r", "Escape"]; context: Qt.ApplicationShortcut }'))
    choose(theme='covers'); opens('27. a lock that covers everything and wants the keys for itself', BLUE, wrong=True)

    theme('crashes', drawing('Process { running: true; command: ["sh", "-c", "kill -SEGV $PPID"] }', imports='import Quickshell.Io'))
    choose(theme='crashes'); start = time.time(); prove()
    subprocess.run([tools / 'nest.sh', 'in', copy / 'bin/aryshell', 'lock'], capture_output=True, timeout=20)
    calm = lambda: (p := pid()) and secure() and (time.sleep(.5), pid())[1] == p and pixels('-g', '2400,1200 4x4').getpixel((1, 1)) == MENU
    check('28. a lock that takes the process down: the main menu takes over', bool(wait(calm, 10)), True); print(f'     after {time.time() - start:.1f} s')
    check('28. ... and the password opens it', (locked(), unlock()), (True, True)); wait(lambda: pid() is None)
    choose(theme='blue'); opens('28. ... and the next lock wears the theme again', BLUE)

    good = {f: (THEMES / 'menu' / f).read_text() for f in ('Lock.qml', 'theme.json')}
    for f in good:
        (THEMES / 'menu' / f).write_text('nonsense')
        choose(theme='broken1'); opens(f'29. the theme and the {f} of the main menu are both broken: the plain prompt', PLAIN, wrong=True)
        (THEMES / 'menu' / f).write_text(good[f])

    theme('opener', drawing('Timer { interval: 1500; running: true; onTriggered: lock.locked = false }'))
    choose(theme='opener'); lock(); first = pid(); choose(theme='menu')
    check('29. a lock that opens itself without the password is locked again within 2 s', (bool(wait(lambda: not locked(), 4)), bool(wait(lambda: pid() not in (None, first) and secure(), 2))), (True, True))
    inside('hyprctl', 'eval', 'hl.config({ misc = { allow_session_lock_restore = false } })'); prove()
    try: second = subprocess.run([tools / 'nest.sh', 'in', 'qs', '-p', LOCK], capture_output=True, timeout=8).returncode
    except subprocess.TimeoutExpired: second = 'still there'
    inside('hyprctl', 'reload', 'config-only')
    check('29. a second lock that Hyprland refuses ends with an error, the first one stays', (second, secure(), unlock()), (1, True, True)); wait(lambda: pid() is None)

    # What QML cannot forbid is looked for here, in the files as they are in the repository.
    allowed = {'QtQuick', 'QtQuick.Shapes', 'QtQuick.Effects', 'QtQuick.Layouts', 'Quickshell', 'Quickshell.Widgets', 'Quickshell.Services.Mpris'}
    words = re.compile(r'\b(PamContext|WlSessionLock|Process|Socket|IpcHandler|execDetached|XMLHttpRequest|Qt\.(quit|exit|createQmlObject|createComponent)|TextInput|TextField|TextEdit|MouseArea|Shortcut|Keys|forceActiveFocus|echoMode|children|Window|(lock|pam|field)\.(?!png|jpg)\w+)\b')
    for id in own:
        files = {f.stem: re.sub(r'//.*', '', f.read_text()) for f in (THEMES / id).glob('*.qml')}
        used = ['Lock']   # and the files next to it that it draws with
        for name in used: used += [f for f in files if f not in used and re.search(rf'(?<!\.)\b{f}\b', files[name])]
        text = '\n'.join(files[name] for name in used)   # a part may hear the mouse: without other imports it reaches nothing
        check(f'30. {id}: its Lock.qml only draws, with {used[1:]}', (set(re.findall(r'^import ([\w.]+)', text, re.M)) - allowed, [m[0] for name in used for m in words.finditer(files[name]) if name == 'Lock' or m[0] != 'MouseArea']), (set(), []))
        choose(theme=id, look='dark'); lock(); time.sleep(1)
        check(f'30. {id}: draws without complaints and opens', (complaints(), unlock()), ([], True)); wait(lambda: pid() is None)

signal.signal(signal.SIGTERM, lambda *_: sys.exit('stopped'))   # so that the end below still cleans up
try:
    up()
    pictures(sys.argv[2]) if sys.argv[1:2] == ['shots'] else checks()
finally:
    down()
print('all good' if not nestlib.failed else f'{nestlib.failed} FAILED')
sys.exit(bool(nestlib.failed))
