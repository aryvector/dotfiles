#!/usr/bin/env python3
"""The login screen (greeter/), without greetd and without root, in a test session of its own called nest7.

  check-login.py                 all checks, about four minutes
  check-login.py shots <folder>  pictures only: every theme, dark and light

greeter/start runs as greetd would run it, in a box where /usr/share, /var/lib, the users and the sessions are made up. A
small program here speaks the protocol of greetd instead of it: the password is "right". systemctl and the text login only
write down that they were called. Needs bubblewrap.
"""
import atexit, json, os, shutil, signal, socket, struct, subprocess, sys, tempfile, threading, time
from pathlib import Path

repo = Path(__file__).resolve().parents[1]
real = Path(os.environ['XDG_RUNTIME_DIR'])
os.environ['NEST'] = 'nest7'
nest, box = real / 'nest7', real / 'login7'       # the session outside, and the runtime folder of the greeter inside
if nest.exists() or box.exists(): sys.exit(f'{nest} or {box} exists: another run is going on, or one ended badly.')
import nestlib
from nestlib import check, inside, keys, tools

work = Path(tempfile.mkdtemp(prefix='aryshell-login-'))
atexit.register(shutil.rmtree, work, ignore_errors=True)
(work / 'have').mkdir(); (work / 'have/aryshell').symlink_to(repo / 'wallpapers/others')
subprocess.run([repo / 'greeter/install.sh', 'stage', work / 'stage'], check=True, env=os.environ | {'XDG_DATA_HOME': str(work / 'have')})
THEMES = sorted((json.loads(f.read_text())['order'], f.parent.name) for f in (work / 'stage/shell/themes').glob('*/theme.json'))
THEMES = [name for _, name in THEMES]

def stub(name, text):
    path = work / 'bin' / name
    path.write_text(f'#!/bin/sh\n{text}\n'); path.chmod(0o755)
(work / 'bin').mkdir()
stub('systemd-cat', f'shift 2; exec "$@" >>{work}/log 2>&1')
stub('systemctl', f'echo "$@" >>{work}/power')
stub('agreety', f'printf "%s\\n" "$@" >{work}/text')
(work / 'sessions').mkdir()
for name, text in {'hyprland': 'Name=Hyprland\nExec=/usr/bin/start-hyprland\nDesktopNames=Hyprland', 'plasma': 'Name=Plasma\nExec=plasma --with %u this\nDesktopNames=KDE;Plasma;',
                   'gone': 'Name=Gone\nTryExec=not-there\nExec=x', 'hidden': 'Name=Hidden\nNoDisplay=true\nExec=x'}.items():
    (work / f'sessions/{name}.desktop').write_text(f'[Desktop Entry]\n{text}\n[Desktop Action x]\nExec=wrong\n')
(work / 'vconsole.conf').write_text('KEYMAP=de-latin1-nodeadkeys\n')

class Greetd:
    """The other end of the socket. `ways`: what is asked, a list of (kind, text, right answer)."""
    def __init__(self, path):
        self.ways, self.asked, self.started, self.pending, self.dead = [('secret', 'Password: ', 'right')], [], None, None, False
        self.silent = False
        self.server = socket.socket(socket.AF_UNIX); self.server.bind(str(path)); self.server.listen()
        threading.Thread(target=self.accept, daemon=True).start()
    def accept(self):
        while True:
            try: client = self.server.accept()[0]
            except OSError: return
            threading.Thread(target=self.talk, args=(client,), daemon=True).start()
    def talk(self, client):
        def read(n):
            got = b''
            while len(got) < n:
                part = client.recv(n - len(got))
                if not part: raise EOFError
                got += part
            return got
        try:
            while True:
                request = json.loads(read(struct.unpack('=I', read(4))[0]))
                if self.silent: continue
                answer = json.dumps(self.reply(request)).encode()
                client.sendall(struct.pack('=I', len(answer)) + answer)
        except (EOFError, OSError): pass
    def step(self):
        if not self.pending: self.pending = None; self.ready = True; return {'type': 'success'}
        kind, text, _ = self.pending[0]
        return {'type': 'auth_message', 'auth_message_type': kind, 'auth_message': text}
    def reply(self, r):
        self.asked.append(r)
        if r['type'] == 'create_session': self.pending = list(self.ways); self.ready = False; return self.step()
        if r['type'] == 'cancel_session':
            dead, self.pending, self.ready, self.dead = self.dead, None, False, False
            return {'type': 'error', 'error_type': 'error', 'description': 'unable to send message: Connection refused'} if dead else {'type': 'success'}
        if r['type'] == 'start_session':
            if not self.ready: return {'type': 'error', 'error_type': 'error', 'description': 'session is not ready'}
            self.started = r; return {'type': 'success'}
        _, _, want = self.pending.pop(0)
        if want is not None and r.get('response') != want:
            time.sleep(1); self.dead = True; return {'type': 'error', 'error_type': 'auth_error', 'description': 'pam_authenticate: AUTH_ERR'}
        return self.step()
    def users(self): return [r['username'] for r in self.asked if r['type'] == 'create_session']

class Login:
    """One start of the greeter. `break_` may change the copy of the installed files first."""
    def __init__(self, choice='menu dark', users=('you',), last='', break_=None):
        for name in 'share', 'data': shutil.rmtree(work / name, ignore_errors=True)
        for name in 'log', 'power', 'text': (work / name).unlink(missing_ok=True)
        shutil.copytree(work / 'stage', work / 'share/aryshell-login'); (work / 'share/wayland-sessions').mkdir()
        if break_: break_(work / 'share/aryshell-login')
        (work / 'data/choice').mkdir(parents=True); (work / 'data/greeter').mkdir()
        (work / 'data/choice/you').write_text(choice + '\n'); (work / 'data/greeter/last').write_text(last)
        (work / 'passwd').write_text('root:x:0:0::/root:/bin/bash\n' + ''.join(f'{u}:x:{1000 + i}:1000::/home/{u}:/bin/bash\n' for i, u in enumerate(users))
                                     + 'robot:x:1050:1000::/:/usr/bin/nologin\nnobody:x:65534:65534::/:/usr/bin/nologin\n')
        box.mkdir(mode=0o700)
        self.greetd = Greetd(box / 'greetd')
        outer = next(p for p in nest.glob('wayland-?'))
        env = {k: v for k, v in os.environ.items() if not k.startswith(('HYPRLAND', 'XDG', 'DBUS', 'NEST', 'WAYLAND'))} | {
            'PATH': f'{work}/bin:/usr/bin', 'XDG_RUNTIME_DIR': str(box), 'WAYLAND_DISPLAY': str(outer), 'GREETD_SOCK': str(box / 'greetd'),
            'HYPRLAND_NO_SD_VARS': '1', 'HYPRLAND_NO_SD_NOTIFY': '1', 'HYPRLAND_NO_SD_TARGET': '1',
            'DBUS_SESSION_BUS_ADDRESS': f'unix:path={nest}/bus', 'DBUS_SYSTEM_BUS_ADDRESS': f'unix:path={nest}/system-bus'}
        self.run = subprocess.Popen(['bwrap', '--dev-bind', '/', '/', '--tmpfs', '/tmp', '--bind', work, work,      # its own /tmp: with its own process ids it takes the X11 lock of the real desktop for a dead one and removes it
            '--overlay-src', '/usr/share', '--overlay-src', work / 'share', '--ro-overlay', '/usr/share',
            '--ro-bind', work / 'sessions', '/usr/share/wayland-sessions', '--tmpfs', '/var/lib', '--bind', work / 'data', '/var/lib/aryshell-login',
            '--ro-bind', work / 'passwd', '/etc/passwd', '--ro-bind', work / 'vconsole.conf', '/etc/vconsole.conf', '--ro-bind', work / 'bin/systemctl', '/usr/bin/systemctl',
            '--unshare-pid', '--proc', '/proc', '--die-with-parent', '/usr/share/aryshell-login/start'], env=env, stdin=subprocess.DEVNULL, stdout=open(work / 'out', 'w'), stderr=subprocess.STDOUT, text=True, start_new_session=True)
    def up(self, seconds=20):
        ok = wait(lambda: (box / 'aryshell-shown').exists() or self.run.poll() is not None, seconds) and self.run.poll() is None
        inside('hyprctl', '-q', 'dispatch', 'hl.dsp.window.fullscreen()')
        time.sleep(1.5)      # the pictures come after the first frame
        return ok
    def ctl(self, *args):
        signature = next((box / 'hypr').iterdir()).name
        return subprocess.run(['hyprctl', *args], capture_output=True, text=True, env=os.environ | {'XDG_RUNTIME_DIR': str(box), 'HYPRLAND_INSTANCE_SIGNATURE': signature}).stdout
    def shot(self, file, *args): subprocess.run(['grim', *args, str(file)], env=os.environ | {'XDG_RUNTIME_DIR': str(box), 'WAYLAND_DISPLAY': next(p.name for p in box.glob('wayland-?'))})
    def log(self): return (work / 'log').read_text(errors='replace') if (work / 'log').exists() else ''
    def said(self): return [line.split('login: ')[1] for line in self.log().splitlines() if 'login: ' in line]
    def ended(self, seconds=15): return wait(lambda: self.run.poll() is not None, seconds)
    def text(self): return (work / 'text').read_text().splitlines() if (work / 'text').exists() else None
    def last(self): return (work / 'data/greeter/last').read_text()
    def close(self):
        if self.run.poll() is None: os.killpg(self.run.pid, signal.SIGKILL); self.run.wait()
        self.greetd.server.close()
        time.sleep(.3); shutil.rmtree(box, ignore_errors=True)
    def __enter__(self): return self
    def __exit__(self, *_): self.close()

def as_root(script, *args):
    """Runs a script as root of a box with an empty /etc, /usr/share and /var/lib. Nobody else is in there, so owners are left out."""
    fake = work / 'root'; fake.mkdir(exist_ok=True)
    for name, text in {'systemctl': 'echo "$@" >>/etc/called', 'chown': ':', 'install': 'while getopts dm:o:g: o; do [ $o = d ] && d=1; done; shift $((OPTIND - 1)); [ "$d" ] && exec mkdir -p "$1"; cat "$1" >"$2"'}.items():
        (fake / name).write_text(f'#!/bin/sh\n{text}\n'); (fake / name).chmod(0o755)
    run = subprocess.run(['bwrap', '--dev-bind', '/', '/', '--tmpfs', '/etc', '--tmpfs', '/usr/share', '--tmpfs', '/var/lib', '--unshare-user', '--uid', '0', '--gid', '0', '--setenv', 'PATH', f'{fake}:/usr/bin',
                          'sh', '-euc', script, 'sh', *map(str, args)], capture_output=True, text=True)
    return run.stdout + run.stderr
def wait(test, seconds=5):
    end = time.time() + seconds
    while not (got := test()) and time.time() < end: time.sleep(.05)
    return got
def complaints(log): return [l for l in log.splitlines() if 'WARN' in l and ('.qml' in l or 'Cannot open' in l)]

# ---- putting it in and taking it out
OLD = '[general]\nsource_profile = false\n[default_session]\n# mine\nuser = "old"\ncommand = "old --greeter"\n[initial_session]\ncommand = "x"\nuser = "you"\n'
NEW = OLD.replace('user = "old"\ncommand = "old --greeter"\n', '').replace('[default_session]\n', '[default_session]\ncommand = "/usr/share/aryshell-login/start"\nuser = "greeter"\n')
ON = f'sh {repo}/greeter/root {work}/stage you hyprland-uwsm; '
if sys.argv[1:2] != ['shots']:
    check('only what starts first changes', as_root('mkdir /etc/greetd; printf %s "$1" >/etc/greetd/config.toml; ' + ON + 'cat /etc/greetd/config.toml', OLD), NEW)
    check('twice, and back: the old file is there', as_root('mkdir -p /etc/greetd /etc/systemd/system; >/etc/systemd/system/display-manager.service; printf %s "$1" >/etc/greetd/config.toml; ' + ON * 2
          + '/usr/share/aryshell-login/off >/dev/null; cat /etc/greetd/config.toml /etc/called; ls /usr/share /var/lib /etc/systemd/system', OLD),
          OLD + 'daemon-reload\n' * 3 + '/etc/systemd/system:\ndisplay-manager.service\n\n/usr/share:\n\n/var/lib:\n')
    check('without a login screen: on, and off again', as_root(ON + '/usr/share/aryshell-login/off >/dev/null; cat /etc/called; ls /etc/greetd'), 'daemon-reload\nenable greetd\ndaemon-reload\ndisable greetd\n')
    check('the first login goes into the session of now, the later ones where the last one went', as_root(ON + 'cat /var/lib/aryshell-login/greeter/last; echo you plasma >/var/lib/aryshell-login/greeter/last; ' + ON + 'cat /var/lib/aryshell-login/greeter/last'), 'you hyprland-uwsm\nyou plasma\n')

def down():
    if nest.exists(): subprocess.run([tools / 'nest.sh', 'down'], capture_output=True)
subprocess.run([tools / 'nest.sh', 'up'], check=True, stdout=subprocess.DEVNULL)
atexit.register(down)

if sys.argv[1:2] == ['shots']:
    out = Path(sys.argv[2]); out.mkdir(parents=True, exist_ok=True)
    for theme in THEMES:
        for look in 'dark', 'light':
            with Login(f'{theme} {look}', users=('you', 'guest')) as l:
                print(theme, look, 'up' if l.up() else 'NOT UP', *complaints(l.log()))
                l.shot(out / f'{theme}-{look}.png')
    sys.exit()

# ---- somebody logs in
with Login('obi light') as l:
    check('it comes up', l.up(), True)
    check('the keyboard of the system', '"layout": "de"' in l.ctl('devices', '-j') and 'nodeadkeys' in l.ctl('devices', '-j'), True)
    keys('enter'); check('an empty password is no try', l.greetd.asked, [])
    keys(*'wrong', 'enter'); time.sleep(1.5)
    check('a wrong one: still there, and it says so', (l.run.poll(), l.greetd.started, l.said()), (None, None, ['wrong password']))
    keys('f2'); time.sleep(.2)
    check('restart wants the key twice', (work / 'power').exists(), False)
    keys('f2'); check('and then does it', (work / 'power').read_text(), 'reboot\n')
    keys(*'right', 'enter')
    check('the right one ends it', l.ended(), True)
    check('and starts Hyprland', l.greetd.started, {'type': 'start_session', 'cmd': ['/usr/bin/start-hyprland'], 'env': ['XDG_SESSION_TYPE=wayland', 'XDG_SESSION_DESKTOP=Hyprland', 'XDG_CURRENT_DESKTOP=Hyprland']})
    check('for the only user', l.greetd.users(), ['you', 'you'])
    check('and remembers it', l.last(), 'you hyprland\n')
    check('without the text login', (l.run.returncode, l.text()), (0, None))

with Login() as l:
    l.up(); keys('at:1220,1380', 'wait:200', 'click', 'wait:300', 'click'); wait((work / 'power').exists)
    check('the mouse works too, twice as well', (work / 'power').read_text(), 'reboot\n')

# ---- several users and sessions, and what PAM says
with Login(users=('you', 'guest'), last='guest plasma\nyou hyprland\n') as l:
    l.greetd.ways = [('info', 'Your password ends soon.', None), ('secret', 'Password: ', 'right'), ('visible', 'Code: ', '42')]
    l.up()
    keys('f4', *'right', 'enter'); time.sleep(.5)
    keys('4', '2', 'enter'); check('a second question is answered', l.ended(), True)
    check('the user that was chosen, in the session of last time', (l.greetd.users(), l.greetd.started['cmd']), (['you'], ['/usr/bin/start-hyprland']))
    check('both are remembered', l.last(), 'you hyprland\nguest plasma\n')
with Login(users=('you', 'guest'), last='guest plasma\n') as l:
    l.up(); keys(*'right', 'enter'); l.ended()
    check('the last user is there first, a command keeps its words', (l.greetd.users(), l.greetd.started['cmd'], l.greetd.started['env'][2]), (['guest'], ['plasma --with this'], 'XDG_CURRENT_DESKTOP=KDE:Plasma'))
with Login() as l:
    l.up(); keys('code:63', *'right', 'enter'); l.ended()
    check('another session', l.greetd.started['cmd'], ['plasma --with this'])
with Login() as l:
    l.greetd.ways = [('error', 'The account is locked due to 3 failed logins.', None), ('secret', 'Password: ', 'right')]
    l.up(); keys(*'wrong', 'enter'); time.sleep(1.5)
    check('a locked account says why', l.said(), ['The account is locked due to 3 failed logins.'])
def hurry(here): path = here / 'shell/greeter.qml'; text = path.read_text(); assert 'interval: 40000' in text; path.write_text(text.replace('interval: 40000', 'interval: 2000'))
with Login(break_=hurry) as l:
    l.greetd.silent = True
    l.up(); keys(*'right', 'enter'); time.sleep(3)
    check('no answer at all: it says so', l.said(), ['the login does not answer. ctrl+alt+f2 has a text console'])
    l.greetd.silent = False; keys(*'right', 'enter'); check('and the next try works', l.ended(), True)
    check('nothing in there leaves a memory dump', 'ulimit -c 0' in (repo / 'greeter/start').read_text(), True)
with Login() as l:
    l.up(); l.ctl('output', 'create', 'headless', 'second'); time.sleep(1.5)
    check('a second screen: still locked', (l.run.poll(), len(json.loads(l.ctl('monitors', '-j')))), (None, 2))
    keys(*'right', 'enter'); check('and somebody can log in', l.ended(), True)

# ---- what a user can write
for bad in '../../../../home/you light', 'menu dark; reboot', '', 'x' * 5000, 'nothere light':
    with Login(bad) as l: check(f'"{bad[:30]}" as the theme does no harm', l.up(), True)

# ---- every theme without a complaint
for theme in THEMES:
    for look in 'dark', 'light':
        with Login(f'{theme} {look}') as l: check(f'{theme} {look}', (l.up(), complaints(l.log())), (True, []))

# ---- when something is broken
def spoil(path, text='nonsense {'): return lambda here: (here / path).write_text(text)
with Login('obi dark', break_=spoil('shell/themes/obi/Lock.qml')) as l:
    check('a broken theme: the main menu', l.up(), True)
    keys(*'right', 'enter'); check('and somebody can log in', l.ended(), True)
def both(here): spoil('shell/themes/obi/Lock.qml')(here); spoil('shell/themes/menu/Lock.qml')(here)
with Login('obi dark', break_=both) as l:
    check('that broken too: the plain prompt', l.up(), True)
    keys(*'right', 'enter'); check('and somebody can log in', l.ended(), True)
TEXT = ['--cmd', '/usr/bin/start-hyprland']
for what, break_ in {'greeter.qml is broken': spoil('shell/greeter.qml'), 'LockScreen.qml is broken': spoil('shell/LockScreen.qml'), 'Hyprland does not start': spoil('hyprland.lua', 'os.exit(1)'),
                     'Quickshell does not start': lambda here: stub('qs', 'exit 1'), 'Quickshell hangs': lambda here: stub('qs', 'exec sleep 100'), 'the config is broken': spoil('hyprland.lua')}.items():
    with Login(break_=break_) as l: check(f'{what}: the text login', (l.ended(45), l.text()), (True, TEXT))
    (work / 'bin/qs').unlink(missing_ok=True)
with Login() as l:
    l.up(); subprocess.run(['pkill', '-9', '-s', str(l.run.pid), '-f', 'aryshell-login/hyprland.lua'])
    check('Hyprland crashes later: the text login', (l.ended(), l.text()), (True, TEXT))
print(f'{nestlib.failed} failed'); sys.exit(nestlib.failed > 0)
