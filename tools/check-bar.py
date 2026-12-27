#!/usr/bin/env python3
"""Checks the bar, the notifications, the volume display, the password prompt and `aryshell shell on` in the test
session: nest.sh up, then this. Noctalia runs in there too, with a small config of its own and an empty home folder."""
import json, os, re, shutil, signal, socket, subprocess, sys, threading, time
from pathlib import Path
import nestlib
from nestlib import active, check, inside, keys, nest, submap, tools, shells

GRAY, BELL, TRAY, VOLUME = 'at:1200,1000', 'at:2276,22', 'at:2247,22', 'at:2046,22'      # places on a 2560x1440 screen
log = nest / 'aryshell/log'

def wait(test, seconds=5):
    end = time.time() + seconds
    while not (got := test()) and time.time() < end: time.sleep(.05)
    return got
def start(*cmd, **more): return subprocess.Popen([tools / 'nest.sh', 'in', *map(str, cmd)], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, **more)
def shell(mode): return inside(tools / '../bin/aryshell', 'shell', mode)
def count():
    said = inside('qs', '-c', 'aryshell', 'ipc', 'call', 'shell', 'notices')
    return json.loads(said) if said.startswith('{') else {}
def layers(): return re.findall(r'namespace: ([\w-]+)', inside('hyprctl', 'layers'))
def layer(name): return 'aryshell-' + name in layers()
def box(name): return next((tuple(map(int, m)) for m in re.findall(r'xywh: (\d+) (\d+) (\d+) (\d+), a: \S+, namespace: aryshell-' + name, inside('hyprctl', 'layers'))), None)
def owner(name='org.freedesktop.Notifications'): return (re.findall(r'^Comm=(.*)', inside('busctl', '--user', 'status', name), re.M) or [''])[0]
def send(*words, app='test'): return start('notify-send', '-a', app, *words)
def volume(): return inside('wpctl', 'get-volume', '@DEFAULT_AUDIO_SINK@').removeprefix('Volume: ')
def crash(how): [os.kill(p, how) for p in shells()]
def lines(proc):
    """What a stand-in prints, collected as it comes."""
    got = []
    threading.Thread(target=lambda: [got.append(line.strip()) for line in proc.stdout], daemon=True).start()
    return got

# ---- Noctalia gives its parts up and gets them back
(nest / 'home').mkdir(exist_ok=True); (nest / 'config/noctalia').mkdir(exist_ok=True)
(nest / 'bin/noctalia').write_text(f'#!/bin/sh\nexec env HOME={nest}/home /usr/bin/noctalia "$@"\n'); (nest / 'bin/noctalia').chmod(0o755)
config = nest / 'config/noctalia/config.toml'
config.write_text('[shell]\noffline_mode = true\npolkit_agent = true\n[bar.default]\nstart = ["clock"]\nend = ["tray", "volume"]\n[wallpaper]\nenabled = false\n')
written = config.read_text()
polkit = start('python3', tools / 'stand-in.py', 'polkit', stdin=subprocess.PIPE); asked = lines(polkit)
tray = start('python3', tools / 'stand-in.py', 'tray', 'Foo'); clicked = lines(tray)
noctalia = lambda: (owner(), 'noctalia-bar-default' in layers(), layer('bar'))
def ends_in(mode): return (Path(nest, 'state/aryshell/mode').read_text().strip(), len(shells()), *noctalia())
OFF, BESIDE, ON = ('off', 0, 'noctalia', True, False), ('beside', 1, 'noctalia', True, False), ('on', 1, 'qs', False, True)

shell('off'); wait(lambda: 'registered' in asked and ends_in('off') == OFF)
check('off: Noctalia has the notifications and the bar', ends_in('off'), OFF)
inside('noctalia', 'msg', 'panel-close'); asked.clear()
shell('on'); time.sleep(.5)
check('on: ours has them, Noctalia still runs', (ends_in('on'), inside('noctalia', 'msg', 'bluetooth-status') != ''), (ON, True))
check('on: the password prompt changed hands', asked, ['unregistered', 'registered'])
shell('beside'); time.sleep(.5); check('beside: Noctalia has them back, party select is ours', ends_in('beside'), BESIDE)
shell('off'); time.sleep(.5); check('off again', ends_in('off'), OFF)
check("Noctalia's config is untouched", (config.read_text(), sorted(p.name for p in config.parent.iterdir())), (written, ['config.toml']))
for steps in ['on', 'beside', 'off', 'on'], ['off', 'beside'], ['on', 'off'], ['on', 'beside']:
    for s in steps: shell(s)
    time.sleep(.5); check('one after the other: ' + ', '.join(steps), ends_in(steps[-1]), {'on': ON, 'beside': BESIDE, 'off': OFF}[steps[-1]])
for steps in ['on', 'beside', 'off'], ['off', 'on', 'beside', 'on'], ['on', 'off', 'beside']:
    running = []
    for s in steps: running.append(start(tools / '../bin/aryshell', 'shell', s)); time.sleep(.05)
    for r in running: r.wait()
    time.sleep(.5); check('without waiting: ' + ', '.join(steps), ends_in(steps[-1]), {'on': ON, 'beside': BESIDE, 'off': OFF}[steps[-1]])
inside('qs', '-c', 'aryshell', 'kill'); shell('beside'); check('killed and started again at once', len(shells()), 1)

# ---- a crash
shell('on'); pid = shells(); crash(signal.SIGSEGV)
check('a crash: the shell is back by itself', (wait(lambda: shells() and shells() != pid and owner() == 'qs' and layer('bar'), 5), wait(lambda: 'registered' in asked[-1:], 5)), (True, True))
held = subprocess.Popen([sys.executable, tools / 'keys.py', '+super', 'tab', 'wait:1500', '-super', 'wait:300'], stdout=subprocess.DEVNULL); time.sleep(.6); before = submap()
crash(signal.SIGKILL); wait(lambda: owner() == 'noctalia', 8); held.wait(); time.sleep(1)
check('it crashes again while party select is open: the keys are free', (before, submap()), ('party', ''))
check('a second one within a minute: Noctalia has everything', (ends_in('off'), asked[-1]), (OFF, 'registered'))
shell('on'); os.kill(shells()[0], signal.SIGSTOP); keys('+super', '+ctrl', '+alt', 'backspace', '-alt', '-ctrl', '-super')
wait(lambda: owner() == 'noctalia', 8); time.sleep(.5)
check('a shell that hangs: the way back by key works', ends_in('off'), OFF)

# ---- the bar and the tray, with a window that writes down what is typed
shell('on'); typed = nest / 'typed'
start('/usr/bin/kitty', '--config', 'NONE', '-o', 'confirm_os_window_close=0', '--class', 'typing', 'sh', '-c', f'cat >>{typed}')
wait(lambda: active() == 'typing'); keys(GRAY, 'wait:500')
clicked.clear(); keys(TRAY, 'click', 'wait:50', 'click:middle')
check('tray: click and middle click', clicked, ['activate', 'secondary'])
clicked.clear(); keys(TRAY, 'click:right', 'wait:200'); check('tray: a right click opens the menu', layer('popout'), True)
keys('esc'); check('Esc closes it', layer('popout'), False)
keys(TRAY, 'click:right', 'wait:200', GRAY, 'click'); check('a click elsewhere closes it', layer('popout'), False)
keys(TRAY, 'click:right', 'wait:200', 'click:right'); check('the icon again closes it', layer('popout'), False)
keys(TRAY, 'click:right', 'wait:200', BELL, 'click', 'wait:200'); check('the bell instead closes the menu', layers().count('aryshell-popout'), 1); keys('esc', GRAY)
clicked.clear(); keys(TRAY, 'click:right', 'wait:300', 'at:2247,112', 'click')
check('an entry works and closes it', ([c for c in clicked if c.endswith('clicked')], layer('popout')), (['menu 1 clicked'], False))
clicked.clear(); keys(TRAY, 'click:right', 'wait:300', 'at:2247,221', 'click', 'wait:200', 'at:2247,285', 'click')
check('a submenu opens in place', [c for c in clicked if c.endswith('clicked')], ['menu 7 clicked'])
keys(GRAY); check('the window has the focus back', active(), 'typing')
keys('at:267,22', 'click'); check('a click on a team goes there', nestlib.hypr('activeworkspace')['id'], 2)
keys('at:193,22', 'wheel:-1'); check('the wheel goes back', nestlib.hypr('activeworkspace')['id'], 1)
keys('wheel:1'); check('and stays when no other workspace has a window', nestlib.hypr('activeworkspace')['id'], 1)
inside('hyprctl', 'dispatch', 'hl.dsp.focus({ workspace = "3" })'); far = start('/usr/bin/kitty', '--config', 'NONE', '--class', 'far', 'cat'); wait(lambda: active() == 'far'); time.sleep(.3); seen = []
for way in (1, 1, -1, -1): keys('at:1700,22', f'wheel:{way}', 'wait:200'); seen.append(nestlib.hypr('activeworkspace')['id'])
check('both ways round the workspaces with windows, past the empty one', seen, [1, 3, 1, 3])
inside('hyprctl', 'dispatch', 'hl.dsp.focus({ workspace = "5" })'); last = start('/usr/bin/kitty', '--config', 'NONE', '--class', 'last', 'cat'); wait(lambda: active() == 'last'); time.sleep(.3)
for up, all in (-1, [3, 5, 1, 3]), (1, [5, 3, 1, 5]):
    inside('hyprctl', 'dispatch', 'hl.dsp.focus({ workspace = "1" })'); time.sleep(.3); seen = []
    for _ in all: keys('at:1700,22', f'wheel:{up}', 'wait:200'); seen.append(nestlib.hypr('activeworkspace')['id'])
    check(f'three of them, wheel {"down" if up > 0 else "up"}: one after the other, and round', seen, all)
last.terminate(); far.terminate(); inside('hyprctl', 'dispatch', 'hl.dsp.focus({ workspace = "1" })'); time.sleep(.5)
window = nestlib.hypr('clients')[0]['address']; go = lambda: (inside('hyprctl', 'dispatch', f'function() require("aryshell.go").to("{window}") end'), time.sleep(.3), inside('hyprctl', 'cursorpos'))[2]
keys('at:193,22'); check('to a window with the pointer on the bar: it stays there', (go(), nestlib.hypr('activewindow')['address']), ('193, 22', window))
keys('at:3,1430'); check('from anywhere else it comes along', go() != '3, 1430', True)
keys(GRAY)

# ---- volume, on the speaker that does not exist
inside('wpctl', 'set-volume', '@DEFAULT_AUDIO_SINK@', '0.5'); time.sleep(.3); at = box('osd')
check('the volume shows in the lower right corner', bool(at) and at[0] > 2100 and at[1] > 1300, True)
time.sleep(1.2); check('and is gone after a second', layer('osd'), False)
keys(VOLUME, 'wheel:-1', 'wait:100'); check('wheel up on the bar', volume(), '0.52')
keys(VOLUME, 'click', 'wait:100'); check('click mutes', volume(), '0.52 [MUTED]'); check('which shows too', layer('osd'), True)
keys(VOLUME, 'click', 'wait:1200'); check('and back', volume(), '0.52')
if any(b['key'] == 'XF86AudioRaiseVolume' for b in nestlib.hypr('binds')):   # with NEST_CONFIG
    keys(GRAY, 'volumeup', 'wait:100'); check('the volume key, with one display and not two', (volume() > '0.52', [l for l in layers() if 'osd' in l]), (True, ['aryshell-osd'])); time.sleep(1.2)
inside('wpctl', 'set-mute', '@DEFAULT_AUDIO_SOURCE@', '1'); time.sleep(.3); check('the microphone shows', layer('osd'), True); time.sleep(1.2)
inside('wpctl', 'set-volume', '@DEFAULT_AUDIO_SOURCE@', '0.4'); time.sleep(.3); check('its volume, which calls change, does not', layer('osd'), False)
inside('wpctl', 'set-mute', '@DEFAULT_AUDIO_SOURCE@', '0'); keys(GRAY, 'wait:1000')

# ---- notifications
def fresh():
    if count()['kept']: keys(BELL, 'click', 'wait:200', 'at:2445,117', 'click', 'wait:200', 'esc')
    keys(GRAY)
fresh(); send('-t', '2000', 'a', 'b'); wait(lambda: layer('notices')); began, at = time.time(), box('notices')
check('a notification shows at the right edge, under the bar', (at[0] > 1900, at[1] >= 45, at[0] + at[2]), (True, True, 2560))
wait(lambda: not layer('notices'), 9); check('and leaves after its time', 1.5 < time.time() - began < 3, True)
check('it is kept behind the bell', count(), {'kept': 1, 'shown': 0, 'unread': 1, 'quiet': False, 'busy': False})
typed.write_text(''); send('-t', '4000', 'typing', 'goes on'); wait(lambda: layer('notices'))
before = active(); keys('q', 'w', 'at:2300,139', 'wait:200', 'e', 'r', 'enter')
check('focus and keys stay with the window, also with the mouse on it', (active(), typed.read_text().strip()), (before, 'qwer'))
time.sleep(4); check('the mouse on it holds it', layer('notices'), True)
keys(GRAY); check('and it leaves afterwards', wait(lambda: not layer('notices'), 6), True)
send('-t', '0', 'never', 'leave'); check('"never" leaves too', (wait(lambda: layer('notices')), wait(lambda: not layer('notices'), 8)), (True, True))

fresh(); p = send('with an action', 'text', '-A', 'yes=Do it'); wait(lambda: layer('notices')); time.sleep(.3)
keys('at:2452,151', 'click'); check('an action works', p.communicate(timeout=5)[0].strip(), 'yes'); check('and closes it', count()['kept'], 0)
p = send('with a default', 'text', '-A', 'default=Open'); wait(lambda: layer('notices')); keys('at:2200,119', 'click')
check('a click does what it offers', p.communicate(timeout=5)[0].strip(), 'default'); check('and keeps it in the list', (count()['kept'], count()['shown']), (1, 0)); fresh()
keys(GRAY); send('swipe', 'me'); wait(lambda: layer('notices')); keys('at:2200,119', 'drag:60', 'wait:300'); check('a short swipe springs back', count()['shown'], 1)
keys('at:2200,119', 'drag:200', 'wait:300'); check('a long one throws it away', (count()['kept'], layer('notices')), (0, False))
keys(GRAY); send('its text', 'takes a click'); wait(lambda: layer('notices')); keys('at:2200,145', 'drag:60', 'wait:300', 'click', 'wait:300'); check('a click on the text counts, also after a short swipe', (count()['kept'], count()['shown']), (1, 0)); fresh()
keys(GRAY); send('-u', 'critical', '-t', '1000', 'battery', 'low'); time.sleep(8); check('a critical one stays', layer('notices'), True)
keys('at:2490,109', 'click'); check('until it is closed', count()['kept'], 0)

# hostile: markup, pictures from outside, 5000 characters, control characters
trap = socket.create_server(('127.0.0.1', 0)); trap.settimeout(1); url = f'http://127.0.0.1:{trap.getsockname()[1]}/x.png'
fresh(); long = f'<img src="{url}"/><b>bold</b> <a href="{url}">link</a> \x1b[31m \u202egnp ' + 'word ' * 1000
send('-u', 'critical', '-i', url, '-h', f'string:image-path:{url}', '<b>title</b>' * 50, long); wait(lambda: layer('notices')); time.sleep(.5)
low = box('notices')[3]; check('5000 characters stay small', low < 260, True)
keys('at:2434,109', 'click', 'wait:300'); check('and open on a click', low + 100 < box('notices')[3] < 700, True)
keys('at:2200,289', 'click', 'wait:300'); check('and close again, on a click on the text', box('notices')[3], low)
try: trap.accept(); loaded = True
except TimeoutError: loaded = False
check('no picture is loaded from outside', loaded, False)
fresh(); burst = [send('-t', '3000', f'number {i}', 'x') for i in range(30)]; wait(lambda: count()['kept'] == 30)
check('30 in a second: three on the screen, the others wait, all kept', (count(), box('notices')[3] < 600), ({'kept': 30, 'shown': 30, 'unread': 30, 'quiet': False, 'busy': False}, True))
check('each has its time, and then they are gone', (wait(lambda: count().get('shown') == 0, 45), wait(lambda: not layer('notices'), 1)), (True, True))
keys(BELL, 'click', 'wait:300'); check('the bell opens the list and counts from zero', (layer('popout'), count()['unread']), (True, 0))
inside('notify-send', 'while', 'reading'); check('a new one waits while the list is open', layer('notices'), False)
keys('esc', GRAY); keys('+super', 'a', '-super', 'wait:200'); check('Super+A opens it too', layer('popout'), True)
keys('esc'); fresh(); check('clear all', count()['kept'], 0)
for i in range(130): inside('notify-send', '-t', '2000', str(i), 'x')
check('no more than 100 are kept', count()['kept'], 100); fresh()
keys(BELL, 'click:right'); check('a right click on the bell: do not disturb', count()['quiet'], True)
keys(GRAY); send('quiet', 'please'); time.sleep(.5); check('counted, not shown', (layer('notices'), count()['unread']), (False, 1))
send('-u', 'critical', 'but', 'this'); time.sleep(.5); check('a critical one still shows', layer('notices'), True)
keys(BELL, 'click:right', 'wait:100'); check('and loud again', count()['quiet'], False); fresh()
ident = inside('notify-send', '-p', '-t', '2000', 'progress', '10 %'); wait(lambda: layer('notices')); wait(lambda: not layer('notices'), 9)
inside('notify-send', '-r', ident, 'progress', '20 %'); time.sleep(.3); check('new text for an old one does not bring it back', (layer('notices'), count()['kept']), (False, 1))
inside('notify-send', '-r', ident, 'done', 'x'); time.sleep(.3); check('a new title does', (layer('notices'), count()['kept']), (True, 1))

# ---- nothing over a fullscreen window, a game or a shared screen, but for what is critical and, where nobody else sees it, the volume
fresh(); inside('hyprctl', 'dispatch', 'hl.dsp.window.fullscreen()'); time.sleep(.5)
send('over', 'fullscreen'); send('-u', 'critical', 'over', 'fullscreen'); inside('wpctl', 'set-volume', '@DEFAULT_AUDIO_SINK@', '0.6'); time.sleep(.6)
check('fullscreen: the critical one and the volume show, both are counted', (layer('notices'), layer('osd'), count()['shown'], count()['busy'], count()['unread']), (True, True, 1, True, 2))
keys('+super', 'a', '-super', 'wait:200'); check('Super+A does not take the keys there', layer('popout'), False)
crash(signal.SIGKILL); wait(lambda: count().get('busy'), 4); check('a shell that starts under a fullscreen window knows', count().get('busy'), True)
send('-u', 'critical', 'over', 'fullscreen'); time.sleep(.6)
inside('hyprctl', 'dispatch', 'hl.dsp.window.fullscreen()'); time.sleep(.5); check('afterwards the critical one shows', (layer('notices'), count()['shown']), (True, 1))
fresh(); inside('hyprctl', 'eval', 'hl.window_rule({ match = { class = "^(game)$" }, content = "game" })'); subprocess.run([tools / 'nest.sh', 'six', 'game']); time.sleep(1)
send('over', 'a game'); time.sleep(.5); check('a game: nothing shows', (layer('notices'), count()['unread']), (False, 1))
inside('hyprctl', 'dispatch', 'hl.dsp.window.close({ window = "class:^(game)$" })'); time.sleep(.5)
Path(nest, 'share.qml').write_text('import QtQuick; import Quickshell; import Quickshell.Wayland\n'
    'FloatingWindow { color: "red"; ScreencopyView { anchors.fill: parent; captureSource: Quickshell.screens[0]; live: true } }')
share = start('/usr/bin/qs', '-p', nest / 'share.qml'); time.sleep(1.5)
send('over', 'a share'); time.sleep(.5); inside('wpctl', 'set-volume', '@DEFAULT_AUDIO_SINK@', '0.5'); time.sleep(.3); check('a shared screen: nothing shows, not the volume either', (layer('notices'), layer('osd'), count()['unread']), (False, False, 2))
inside('/usr/bin/qs', '-p', nest / 'share.qml', 'kill'); share.wait(); time.sleep(.5)
send('and', 'back'); time.sleep(.5); check('and after the share it does', layer('notices'), True); fresh()
share = start('/usr/bin/qs', '-p', nest / 'share.qml'); time.sleep(1.5); shell('off')
inside('/usr/bin/qs', '-p', nest / 'share.qml', 'kill'); share.wait(); time.sleep(.5); shell('on')
send('a share', 'that ended while the shell was off'); time.sleep(.5); check('is not counted for ever', layer('notices'), True); fresh()

# ---- the password prompt. The helper of the test session takes "right"; the real one is out of reach.
asked.clear(); print('     in front:', repr(active())); nestlib.focus('typing'); typed.write_text('')
def ask(text): polkit.stdin.write(text + '\n'); polkit.stdin.flush(); return wait(lambda: layer('prompt'))
send('-u', 'critical', 'before', 'the prompt'); wait(lambda: layer('notices'))
check('a program asks: the prompt shows', ask('<b>may</b> I'), True); time.sleep(.5)
send('-u', 'critical', 'during', 'the prompt'); time.sleep(.5); check('and no notification with it', layer('notices'), False)
keys(*'wrong', 'enter', 'wait:500'); check('a wrong password: it asks again', (layer('prompt'), asked), (True, []))
keys(*'right', 'enter', 'wait:500'); check('the right one', (layer('prompt'), asked), (False, ['answered']))
check('the notifications are back', layer('notices'), True); asked.clear()
ask('again'); time.sleep(.3); keys('esc', 'wait:300'); check('Esc says no', (layer('prompt'), asked), (False, ['refused']))
keys(GRAY, 'q', 'enter'); check('nothing typed there reached the window', typed.read_text().strip(), 'q')
logs = [log.read_text(errors='replace'), *(p.read_bytes().decode(errors='replace') for p in nest.glob('quickshell/**/*log*') if p.is_file())]
check('and nothing is in a log', any(re.search('(?<![A-Za-z])(wrong|right)', text) for text in logs), False)   # Brightness.qml is no password
fresh()

# ---- workspaces without a number: Hyprland gives them all the same one
def go(where): inside('hyprctl', 'dispatch', f'hl.dsp.focus({{ workspace = "{where}" }})'); time.sleep(.4)
def here(): return next((m['activeWorkspace']['name'], m['specialWorkspace']['name']) for m in nestlib.hypr('monitors') if m['name'] == 'nest')
apart = []
for name, where in ('one', 'name:one'), ('other', 'name:other'), ('away', 'special'):
    go(where); apart.append(start('kitty', '--config', 'NONE', '--class', name, 'cat')); wait(lambda: active() == name); time.sleep(.3)
go('name:one'); go('special:special'); inside('hyprctl', 'dispatch', 'hl.dsp.workspace.toggle_special()') if here()[1] else None; time.sleep(.4)
keys('at:161,22', 'wheel:1', 'wait:300'); check('the wheel leaves a workspace with a name too', here()[0] != 'one', True)
for p in apart: p.terminate()
go('1')

inside('hyprctl', 'dispatch', 'hl.dsp.window.close({ window = "class:^(typing)$" })')
problems = [line for line in log.read_text().splitlines() if ('WARN' in line or 'ERROR' in line) and 'Qt 6.1' not in line and not any(known in line for known in ('quickshell.network', 'UPower', 'qt.svg', 'menu/hero.png', 'menu/panel.png'))]   # the drawings of other programs' icons are not ours, and the two pictures are not in the test session
check('no warning in the log', problems, [])
for p in tray, polkit: p.terminate()
sys.exit(nestlib.failed > 0)
