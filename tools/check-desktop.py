#!/usr/bin/env python3
"""Checks the empty desktop in the test session: nest.sh up, then check-desktop.py <folder for pictures> [cut-out figure].
Its music player, its sound, its weather and its games are made up, so nothing here reaches the network or the speakers."""
import json, math, os, re, shutil, sqlite3, struct, subprocess, sys, time, wave
from pathlib import Path

if sys.argv[1:] == ['player']:      # a music player without music: plays for ever, pauses when asked
    import dbus, dbus.service
    from dbus.mainloop.glib import DBusGMainLoop
    from gi.repository import GLib
    DBusGMainLoop(set_as_default=True)
    PLAYER, PROPS = 'org.mpris.MediaPlayer2.Player', 'org.freedesktop.DBus.Properties'
    song = dbus.Dictionary({'mpris:trackid': dbus.ObjectPath('/song'), 'xesam:title': 'last train,\nempty <b>platform</b>', 'mpris:length': dbus.Int64(276_000_000)}, signature='sv')
    class Player(dbus.service.Object):
        status, start = 'Playing', time.time() - 112
        def props(self): return dbus.Dictionary({'Identity': 'test', 'PlaybackStatus': self.status, 'Metadata': song, 'CanControl': True, 'CanPlay': True, 'CanPause': True,
                                                 'CanSeek': True, 'Rate': 1.0, 'Position': dbus.Int64((time.time() - self.start) * 1e6)}, signature='sv')
        @dbus.service.method(PROPS, in_signature='ss', out_signature='v')
        def Get(self, _, name): return self.props()[name]
        @dbus.service.method(PROPS, in_signature='s', out_signature='a{sv}')
        def GetAll(self, _): return self.props()
        @dbus.service.signal(PROPS, signature='sa{sv}as')
        def PropertiesChanged(self, interface, changed, gone): pass
        @dbus.service.method(PLAYER)
        def PlayPause(self):
            self.status = 'Paused' if self.status == 'Playing' else 'Playing'
            self.PropertiesChanged(PLAYER, {'PlaybackStatus': self.status}, [])
    name = dbus.service.BusName('org.mpris.MediaPlayer2.test', dbus.SessionBus())
    player = Player(dbus.SessionBus(), '/org/mpris/MediaPlayer2')
    GLib.MainLoop().run()

import nestlib
from nestlib import active, check, hypr, inside, keys, nest, tools

if len(sys.argv) < 2: sys.exit(__doc__)
shots = Path(sys.argv[1]).resolve(); shots.mkdir(parents=True, exist_ok=True)
data, state, asked = nest / 'data', nest / 'state/aryshell', nest / 'asked'
env = [f'XDG_DATA_HOME={data}', f'DBUS_SESSION_BUS_ADDRESS=unix:path={nest}/bus', f'PATH={nest}/bin:{os.environ["PATH"]}', 'ARYSHELL_BENCH=1', 'MALLOC_CONF=narenas:2']

def write(path, text): path.parent.mkdir(parents=True, exist_ok=True); path.write_text(text)
def start(*cmd): return subprocess.Popen([tools / 'nest.sh', 'in', 'env', *env, *map(str, cmd)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
def state_of():
    out = inside('qs', '-c', 'aryshell', 'ipc', 'call', 'desktop', 'state')
    return json.loads(out) if out.startswith('{') else {}
def wait(test, seconds=5):
    """How long until test() is true, NaN for never."""
    begin = time.time()
    while time.time() - begin < seconds:
        if test(): return time.time() - begin
        time.sleep(.05)
    return math.nan
def shell():
    inside(str(tools.parent / 'bin/aryshell'), 'shell', 'off')
    wait(lambda: not pid())
    write(state / 'mode', 'on')
    inside('env', *env, 'qs', '-c', 'aryshell', '-n', '-d')
    if math.isnan(wait(state_of)): sys.exit('the shell did not start:\n' + inside('qs', '-c', 'aryshell', 'log')[-2000:])
    time.sleep(1.5)
def pid():
    for p in subprocess.run(['pgrep', '-x', 'qs|quickshell'], capture_output=True, text=True).stdout.split():
        if f'XDG_RUNTIME_DIR={nest}\0'.encode() in Path(f'/proc/{p}/environ').read_bytes() and b'aryshell' in Path(f'/proc/{p}/cmdline').read_bytes(): return p
def cost(what, most):
    time.sleep(3)
    out = subprocess.run([tools / 'bench.sh', pid(), '20'], capture_output=True, text=True).stdout
    cpu, memory = map(float, re.findall(r'(?:cpu|memory) ([\d.]+)', out))
    print(f'     {what}: {cpu} % of one core, {memory:.0f} MB')
    check(f'{what}: at most {most} % and 300 MB', cpu <= most and memory <= 300, True)
def pixel(x, y): return inside('sh', '-c', f'grim -g "{x},{y} 1x1" -t ppm - | tail -c 3 | od -An -tx1').replace(' ', '')
def shot(name): subprocess.run([tools / 'nest.sh', 'shot', shots / name], check=True)
def window(cls, space=1):
    proc = start('kitty', '--config', 'NONE', '-o', 'confirm_os_window_close=0', '--class', cls, 'sleep', 'infinity')
    wait(lambda: any(w['class'] == cls for w in hypr('clients'))); time.sleep(.5)
    if space != 1: inside('hyprctl', 'dispatch', f'hl.dsp.window.move({{ workspace = "{space}", follow = false }})'); time.sleep(.5)
    return proc
def close(cls): inside('hyprctl', 'dispatch', f'hl.dsp.window.close({{ window = "class:^({cls})$" }})'); wait(lambda: not any(w['class'] == cls for w in hypr('clients'))); time.sleep(.5)
def workspace(n): inside('hyprctl', 'dispatch', f'hl.dsp.focus({{ workspace = {n} }})'); time.sleep(.5)

# ---------- the made-up world ----------
if not (nest / 'bus').exists():
    start('dbus-daemon', '--session', '--nofork', '--nopidfile', f'--address=unix:path={nest}/bus'); wait((nest / 'bus').exists)
if not (nest / 'pipewire-0').exists():
    write(nest / 'config/pipewire/pipewire.conf.d/test.conf', 'context.objects = [ { factory = adapter, args = { factory.name = support.null-audio-sink, '
          'node.name = test-speaker, media.class = Audio/Sink, audio.position = [ FL FR ] } } ]')
    write(nest / 'config/wireplumber/wireplumber.conf.d/test.conf', 'wireplumber.profiles = { main = { hardware.audio = disabled, hardware.bluetooth = disabled, hardware.video-capture = disabled } }')
    start('pipewire'); wait((nest / 'pipewire-0').exists); start('wireplumber'); time.sleep(1)
now = time.strftime('%Y-%m-%dT')
answer = {'current': {'temperature_2m': 3.2, 'weather_code': 0, 'wind_speed_10m': 12.4}, 'daily': {'sunrise': [now + '00:00', now + '23:59'], 'sunset': [now + '00:00', now + '00:00']}}
write(nest / 'answer', json.dumps(answer))
write(nest / 'bin/curl', f'#!/bin/sh\necho "$@" >>{asked}\ncat {nest}/answer\n'); (nest / 'bin/curl').chmod(0o755)
steam = data / 'Steam/steamapps'
write(steam / 'libraryfolders.vdf', f'"libraryfolders" {{ "0" {{ "path"  "{data}/Steam" }} "1" {{ "path"  "{data}/more" }} }}')
write(steam / 'appmanifest_1.acf', '"AppState" { "appid" "1"\n "name"  "A game"\n }')
write(steam / 'appmanifest_2.acf', '"AppState" { "appid" "2"\n "name"  "Proton 10.0"\n }')
write(data / 'more/steamapps/appmanifest_3.acf', '"AppState" { "appid" "3"\n "name"  "Another game"\n }')
write(nest / 'config/heroic/gog_store/installed.json', '{"installed": [{"appName": "1"}, {"appName": "2"}]}')
write(nest / 'config/heroic/legendaryConfig/legendary/installed.json', '{"a": {"app_name": "a"}}')
write(data / 'faugus-launcher/games.json', '[{"title": "one", "gameid": "one"}]')
(data / 'lutris').mkdir()
db = sqlite3.connect(data / 'lutris/pga.db'); db.executescript('create table games (id, name, installed, service, playtime, lastplayed); insert into games (id, name, installed) values (1, "a", 1), (2, "b", 0), (3, "c", 1), (4, "d", 1)'); db.close()
todo = data / 'aryshell/todo.txt'
write(todo, 'finish the essay draft\nx done already\n2020-01-01 long ago\n\n2099-01-02 12:00 far\n2099-01-01 10:00 call\n')
if len(sys.argv) > 2: (data / 'aryshell/menu').mkdir(); shutil.copy(sys.argv[2], data / 'aryshell/menu/hero.png')

# ---------- what it shows ----------
write(state / 'state.json', '{"look": "dark"}')
shell()
s = state_of(); live = s['live']
check('it shows on an empty workspace', s['shown'], True)
layers = {name: level for level, found in hypr('layers')['nest']['levels'].items() for name in [l['namespace'] for l in found]}
check('below the windows', layers.get('aryshell-desktop'), '1')
check('no windows', live[0][0], 'no windows open')
check('games', live[1], ['9 games installed', 'steam 2 · heroic 3 · lutris 3 · faugus 1'])
check('no player', live[2], ['nothing playing', ''])
check('plan', live[3], ['finish the essay draft · 2 more', 'next: 1 jan 10:00 call'])
time.sleep(2); live = state_of()['live']
check('processor, memory and network', bool(re.fullmatch(r'cpu \d+%( \d+°)?( · gpu \d+%( \d+°)?)?', live[4][0]) and re.fullmatch(r'mem \d+\.\d of \d+ gb · net ↓ \d+\.\d+ mb/s', live[4][1])), True)
check('no place: no weather and no request', (s['weather'], asked.exists()), ('', False))
cost('idle desktop', 1)

write(state / 'place', '64.1 -21.9\n'); wait(lambda: state_of()['weather'])
check('weather', state_of()['weather'], '3° clear · wind 12 km/h · sunrise 23:59' if time.strftime('%H:%M') < '23:59' else '3° clear · wind 12 km/h')
check('one request, with the rounded place and a plain name', re.sub(r'&current.*', '', asked.read_text()).strip(), '-q -fsS -m 20 -A weather https://api.open-meteo.com/v1/forecast?latitude=64.1&longitude=-21.9')
workspace(3); workspace(1)
check('coming back does not ask again', len(asked.read_text().splitlines()), 1)
write(state / 'place', 'https://example.org 1'); wait(lambda: not state_of()['weather']); time.sleep(.5)
check('a broken place: nothing is asked', (state_of()['weather'], len(asked.read_text().splitlines())), ('', 1))
write(nest / 'answer', '{"error": true}'); write(state / 'place', '1.0 2.0'); wait(lambda: len(asked.read_text().splitlines()) > 1); time.sleep(.5)
check('a useless answer shows nothing', state_of()['weather'], '')
write(nest / 'answer', json.dumps(answer)); write(state / 'place', '64.1 -21.9'); wait(lambda: state_of()['weather'])

plan = lambda text: (lambda: state_of()['live'][3][0] == text)
write(todo, 'water the plants\n'); check('an edited to-do file shows within 1 s', wait(plan('water the plants')) < 1, True)
write(todo.with_suffix('.new'), 'replaced <b>x</b>\n'); todo.with_suffix('.new').rename(todo); check('also when an editor replaces the file', wait(plan('replaced <b>x</b>')) < 1, True)
todo.unlink(); check('also when it goes', wait(plan('nothing to do')) < 1, True)
write(todo, 'finish the essay draft\ntwo\nthree\n2099-01-01 10:00 call\n'); check('and when it is back', wait(plan('finish the essay draft · 2 more')) < 1, True)

# ---------- choosing ----------
keys('at:1800,1000', 'by:1,0'); keys('up', 'up', 'up', 'up', 'up')
check('up stops at the first word', state_of()['chosen'], 0)
def sheets(): return sorted(set(re.findall(r'namespace: aryshell-(command|dashboard|panel)', inside('hyprctl', 'layers'))))
for word, wanted in ('play', ['command', 'panel']), ('listen', ['dashboard']), ('plan', ['dashboard']), ('system', ['panel']):
    keys('down', 'enter', 'wait:900'); check(f'enter on {word} opens it', sheets(), wanted); keys('esc', 'wait:400')
keys('down'); check('down stops at the last word, and no window came', (state_of()['chosen'], hypr('clients'), sheets()), (4, [], []))
keys('at:400,680', 'by:1,0', 'click', 'wait:900'); check('the pointer chooses, a click on play shows the games', (state_of()['chosen'], sheets()), (1, ['command', 'panel'])); keys('esc', 'wait:400')

window('kitty', 2)
check('party shows the team used last', state_of()['live'][0][0], '1 open · team 2 work')
check('a window on another workspace: it still shows', state_of()['shown'], True)
keys('at:1800,1000', 'up'); keys('enter')
check('enter on party goes to the window used last', (active(), hypr('activeworkspace')['id'], state_of()['shown']), ('kitty', 2, False))
workspace(1); check('and back', state_of()['shown'], True)

# ---------- with music ----------
start(sys.executable, Path(__file__).resolve(), 'player')
with wave.open(str(nest / 'tone.wav'), 'wb') as f:
    f.setparams((1, 2, 48000, 0, 'NONE', ''))
    f.writeframes(b''.join(struct.pack('<h', int(26000 * (.15 + .85 * abs(math.sin(i / 14000))) * math.sin(i / 20))) for i in range(48000 * 70)))
start('pw-play', nest / 'tone.wav'); wait(lambda: state_of()['peak'] > .3)
keys('down', 'down')
s = state_of()
check('listen: title and time', (s['live'][2][0], bool(re.fullmatch(r'0[12]:\d\d / 04:36', s['live'][2][1]))), ('last train, empty <b>platform</b>', True))
check('the bars follow the sound', s['peak'] > .3, True)
loud = []
for volume in '0.2', '1.0':
    inside('wpctl', 'set-volume', '@DEFAULT_AUDIO_SINK@', volume); time.sleep(2.2); loud.append(max(state_of()['peak'] for _ in range(12) if not time.sleep(.2)))
check('a low volume does not make them higher', abs(loud[0] - loud[1]) < .1, True)
time.sleep(1.2); check('the time moves on', state_of()['live'][2][1] != s['live'][2][1], True)
shot('desktop-dark.png')
write(state / 'state.json', '{"look": "light"}'); time.sleep(.5)
check('light', (pixel(1000, 300), pixel(2300, 150)), ('f6f4ee', '1a1a1a'))
shot('desktop-light.png'); write(state / 'state.json', '{"look": "dark"}'); time.sleep(.5)
check('dark', (pixel(1000, 300), pixel(2300, 150)), ('0e0e0e', 'c6ff00'))
cost('desktop with music', 4)
inside('env', *env, 'busctl', '--user', 'call', 'org.mpris.MediaPlayer2.test', '/org/mpris/MediaPlayer2', 'org.mpris.MediaPlayer2.Player', 'PlayPause'); time.sleep(.5)
check('paused', state_of()['live'][2][1].startswith('paused  '), True)
inside('env', *env, 'busctl', '--user', 'call', 'org.mpris.MediaPlayer2.test', '/org/mpris/MediaPlayer2', 'org.mpris.MediaPlayer2.Player', 'PlayPause')

# ---------- with a window ----------
window('kitty2')
s = state_of()
check('a window comes: it has the focus, the desktop is gone', (active(), s['shown']), ('kitty2', False))
keys('down', 'up'); time.sleep(4)
later = state_of()
check('nothing runs behind a window', (later['live'][4], later['peak'], later['chosen']), (s['live'][4], s['peak'], s['chosen']))
cost('with a window, music on', .3)
inside('hyprctl', 'dispatch', 'hl.dsp.window.float()'); time.sleep(.5)
check('a floating window leaves it there', state_of()['shown'], True)
inside('hyprctl', 'dispatch', 'hl.dsp.window.float()'); time.sleep(.5)
check('tiled again: it is gone', state_of()['shown'], False)
inside('hyprctl', 'dispatch', 'hl.dsp.window.move({ workspace = "special", follow = false })'); time.sleep(.5)
check('its last window went to the special workspace: it shows', state_of()['shown'], True)
inside('hyprctl', 'dispatch', 'hl.dsp.workspace.toggle_special()'); time.sleep(.5)
check('special workspace open: it is gone', state_of()['shown'], False)
inside('hyprctl', 'dispatch', 'hl.dsp.workspace.toggle_special()'); time.sleep(.5)
check('and closed: it shows', state_of()['shown'], True)
close('kitty2'); close('kitty'); keys('down')
check('keys work without touching the mouse after the last window closed', state_of()['chosen'], s['chosen'] + 1)
log = subprocess.run([tools / 'nest.sh', 'in', 'qs', '-c', 'aryshell', 'log'], capture_output=True, text=True).stdout
check('no warning about our own files in the log', [l for l in log.splitlines() if 'WARN' in l and '.qml' in l and 'hero.png' not in l and 'panel.png' not in l], [])
sys.exit(nestlib.failed > 0)
