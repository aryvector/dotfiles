#!/usr/bin/env python3
"""Checks command, the launcher: NEST_HOME=<empty folder> nest.sh up, then this with the same NEST_HOME. NEST_CONFIG works too.
The apps, the games, the files and the power commands in there are stand-ins that write down how they were started.
No power command is ever confirmed: that they ask is checked, what they do is not."""
import json, os, re, shutil, sqlite3, subprocess, sys, time
from pathlib import Path
import nestlib
from nestlib import active, check, focus, hypr, inside, keys, nest, tools

home = Path(os.environ.get('NEST_HOME') or sys.exit('set NEST_HOME to the folder nest.sh up was given')).resolve()
if home == Path(os.path.expanduser('~')).resolve(): sys.exit('NEST_HOME must not be your own home folder')
data, started, log = home / '.local/share', nest / 'started', nest / 'aryshell/log'
CODES = {'=': ['code:13'], '>': ['+shift', 'code:52', '-shift'], '.': ['code:52'], '-': ['code:12'], '0': ['code:11'], ' ': ['space'], '*': ['+shift', '8', '-shift'],
         '+': ['+shift', 'code:13', '-shift'], '(': ['+shift', '9', '-shift'], ')': ['+shift', 'code:11', '-shift'], "'": ['code:40'], ';': ['code:39'], '$': ['+shift', '4', '-shift']}

def wait(test, seconds=5):
    end = time.time() + seconds
    while not (got := test()) and time.time() < end: time.sleep(.05)
    return got
def write(path, text='', mode=0o644): path.parent.mkdir(parents=True, exist_ok=True); path.write_text(text); path.chmod(mode)
def stub(command, text): write(nest / 'bin' / command, f'#!/bin/sh\n{text}\n', 0o755)
def state(): return json.loads(inside('qs', '-c', 'aryshell', 'ipc', 'call', 'command', 'state') or '{}')
def typed(text): return [step for letter in text for step in CODES.get(letter, [letter])]
KEY = ['+super', 'space', '-super', 'wait:250']
def opened(text='', *more):
    """Open it, type, and say what it shows."""
    keys(*KEY, *typed(text), *more); return state()
def runs():
    """What the stand-ins were started with since the last time."""
    wait(started.exists, 3); time.sleep(.1)
    said = started.read_text().splitlines() if started.exists() else []; started.unlink(missing_ok=True)
    return said
def clipboard(): return inside('wl-paste', '--no-newline')
def copied(*words, text): subprocess.run([tools / 'nest.sh', 'in', 'wl-copy', *words], input=text, text=True, stderr=subprocess.DEVNULL); time.sleep(.3)
def clips(): return int(inside('qs', '-c', 'aryshell', 'ipc', 'call', 'clipboard', 'count') or -1)
def layers(): return re.findall(r'namespace: ([\w-]+)', inside('hyprctl', 'layers'))

# ---- a home folder with nothing real in it
shutil.copytree(tools / 'fixtures/games/data', data, dirs_exist_ok=True); shutil.copytree(tools / 'fixtures/games/config', nest / 'config', dirs_exist_ok=True)
(data / 'lutris/pga.db').unlink(missing_ok=True)
with sqlite3.connect(data / 'lutris/pga.db') as db: db.executescript((data / 'lutris/pga.sql').read_text())
def app(name, title, command, more=''): write(data / f'applications/{name}.desktop', f'[Desktop Entry]\nType=Application\nName={title}\nExec={command}\n{more}')
kitty = '/usr/bin/kitty --config NONE -o confirm_os_window_close=0'
stub('standin', f'echo "$@" >>{started}')
stub('brave', f'echo brave "$@" >>{started}; exec {kitty} --class brave-browser --title "new tab" cat')
app('brave-browser', 'Brave', 'brave %U'); app('code-oss', 'Code - OSS', 'standin code %F'); app('words', 'Éclair Words', 'standin words "two words" %f', 'GenericName=Writer\nKeywords=letters;')
app('texty', 'Texty', 'standin inside', 'Terminal=true'); app('hidden', 'Hidden Thing', 'standin hidden', 'NoDisplay=true')
stub('kitty', f'[ "$1" = -e ] || exec /usr/bin/kitty "$@"; echo kitty "$@" >>{started}')
for name in 'steam', 'heroic', 'lutris', 'faugus-launcher', 'xdg-open': stub(name, f'echo {name} "$@" >>{started}')
odd = "report 'q'; touch $(touch owned) x.txt"
for name in 'Documents/report final.txt', 'Documents/' + odd, '.ssh/report_key', '.local/share/keyrings/report', '.password-store/report.gpg', 'My-Keyrings/report', 'node_modules/report.js', '.hidden-report': write(home / name)
for name in 'work/engine', 'work/site': (home / name / '.git').mkdir(parents=True, exist_ok=True)
os.utime(home / 'work/engine/.git', (1, 1))
(nest / 'state/aryshell/used.json').unlink(missing_ok=True); started.unlink(missing_ok=True)
inside(tools / '../bin/aryshell', 'shell', 'on'); time.sleep(1.5)
keys('at:1800,1300')

# ---- the key
subprocess.run([tools / 'nest.sh', 'six', 'typing']); wait(lambda: active() == 'typing')
s = opened(); check('Super+Space opens it', (s['open'], 'aryshell-command' in layers(), s['tab'], s['tiles']), (True, True, 'all', 8))
check('with the games, last played first', (s['about'], s['listed'][0], s['rows']), ('play', 'game:steam steam://rungameid/10', 6))
keys(*KEY); check('the key again closes it', state()['open'], False)
opened(); keys('esc'); check('Esc closes it', state()['open'], False)
check('the window has the focus back', active(), 'typing')
opened(); keys('at:2300,1350', 'click'); check('a click beside it closes it', state()['open'], False); keys('at:1800,1300')
opened(); keys('+super', 'a', '-super', 'wait:200'); check('Super+A opens the bell instead', (state()['open'], 'aryshell-popout' in layers()), (False, True)); keys('esc')
s = opened('zz'); keys('esc'); check('it starts empty every time', (s['query'], opened()['query']), ('zz', '')); keys('esc')
keys('+super', '+space', 'wait:30', '-space', '-super', *typed('texty'), 'wait:300'); s = state(); check('keys right after it are not lost', s['query'][-4:], 'exty'); keys('esc')

# ---- apps and windows
s = opened('bra'); check('bra: Brave is first', s['id'], 'app:brave-browser'); keys('enter'); wait(lambda: active() == 'brave-browser')
check('Enter starts it, without %U, and it has the focus', (runs(), active()), (['brave'], 'brave-browser'))
focus('typing'); s = opened('bra'); check('open: its window comes first', s['id'][:7], 'window:'); keys('enter'); check('Enter goes there', (active(), started.exists()), ('brave-browser', False))
s = opened('eclair'); check('without the accent', s['id'], 'app:words'); keys('enter'); check('quoted words stay together', runs(), ['words two words'])
s = opened('writer lett'); check('by what it is', s['id'], 'app:words'); keys('esc')
opened('texty', 'enter'); check('a terminal app gets a terminal', runs(), ['kitty -e standin inside'])
s = opened('hidden thing'); check('hidden entries stay hidden', 'app:hidden' in s['listed'], False); keys('esc')
for _ in range(3): opened('eclair', 'enter')
runs(); s = opened(); check('used most: first', s['id'], 'app:words')
keys('code:106', 'code:106', 'code:105'); check('left and right in the tiles', state()['sel'], 1); keys('down', 'down'); check('down goes on to the games', state()['sel'], 9)
keys('up', 'up'); check('and back up', state()['sel'], 0); keys('esc')
s = opened('', 'tab', 'down', 'down', 'down', 'down', 'down', 'down', 'down', 'down', 'down'); check('a long list scrolls', (s['tab'], s['sel'], s['first']), ('apps', 9, 2)); keys('esc')
opened('', 'at:1000,860', 'wait:50', 'at:1010,870'); check('the mouse chooses', state()['id'], 'game:lutris lutris:rungameid/7'); keys('click'); check('and clicks', runs(), ['lutris lutris:rungameid/7']); keys('at:1800,1300')

# ---- games, one of each launcher
want = {'stone': 'steam steam://rungameid/10', 'night': 'heroic --no-gui heroic://launch?appName=1423049311&runner=gog', 'awake': 'heroic --no-gui heroic://launch?appName=Waker&runner=legendary',
        'click circ': 'lutris lutris:rungameid/7', 'world of': 'faugus-launcher --game world-of-war'}
for text, command in want.items(): opened(text, 'enter'); check('game: ' + text, runs(), [command])
s = opened('', 'tab', 'tab'); check('the play list, without tools, extras and hidden ones', (s['tab'], s['rows']), ('play', 7)); keys('esc')

# ---- files and projects
def files(s): return sorted(i.removeprefix(f'file:{home}/') for i in s['listed'] if i.startswith('file:'))
s = opened('', 'tab', 'tab', 'tab', *typed('report'), 'wait:800'); check('files: not from hidden or secret folders', files(s), sorted(['Documents/' + odd, 'Documents/report final.txt']))
keys(*typed(' final'), 'wait:500', 'enter'); check('Enter opens it', runs(), [f'xdg-open {home}/Documents/report final.txt'])
s = opened('', 'tab', 'tab', 'tab', *typed("t 'q';"), 'wait:800', 'enter'); time.sleep(.5)
check('a name full of shell signs is only a name', (runs(), (home / 'owned').exists(), (nest / 'owned').exists()), ([f'xdg-open {home}/Documents/{odd}'], False, False))
s = opened('$(touch owned)', 'wait:800', 'enter'); time.sleep(.3); keys('esc'); check('and so is what is typed', (list(home.rglob('owned')), started.exists() and runs()), ([], [f'xdg-open {home}/Documents/{odd}']))
s = opened('', *['tab'] * 6, 'wait:200'); check('projects, last changed first', [Path(i).name for i in s['listed']], ['site', 'engine']); keys('enter'); check('open in the editor', runs(), [f'code {home}/work/site'])

# ---- sums
for text, want in ('=2+2', '4'), ('= 2*(3+4)', '14'), ('=0.1+0.2', '0.3'): opened(text, 'enter', 'wait:300'); check(text, (clipboard(), state()['said']), (want, f'{want}: copied'))
sums = {'2*(3+4)^2': '98', '-2^2': '-4', '2^-1': '0.5', '200+10%': '220', '15% * 80': '12', '200-50%': '100', 'sqrt(16)+pi*0': '4', '2pi': '6.28318530718', '1,5*2': '3', '1e3': '1000', '10/4/5': '0.5',
        'round(2.6)': '3', '100*50%+1': '51', '1/0': '', '2+': '', '(2': '', '2 2': '', '3!': '', 'constructor(1)': '', 'alert(1)': '', '(' * 5000: ''}
got = {text: inside('qs', '-c', 'aryshell', 'ipc', 'call', 'command', 'sum', '--', text) for text in sums}
check('more sums, and what is none', {t[:20]: g for t, g in got.items() if g != sums[t]}, {})
s = opened('=qt.quit()'); check('no code runs', (s['rows'], s['open']), (0, True)); keys('esc')

# ---- clipboard
inside('qs', '-c', 'aryshell', 'ipc', 'call', 'clipboard', 'forget'); before = clips()
for text in 'first', 'second\nline', 'third': copied(text=text)
s = opened('', *['tab'] * 4); check('three texts, newest first', (before, s['tab'], s['rows'], clips()), (0, 'clipboard', 3, 3))
keys('down', 'enter', 'wait:400'); check('Enter copies the second again', (clipboard(), clips()), ('second\nline', 3))
copied('--sensitive', text='TOPSECRET-marked'); check('a marked password is not kept', clips(), 3)
subprocess.run([tools / 'nest.sh', 'six', 'Bitwarden']); time.sleep(1); focus('Bitwarden'); copied(text='TOPSECRET-front'); check('nor what is copied in Bitwarden', clips(), 3)
inside('hyprctl', 'dispatch', 'hl.dsp.window.close({ window = "class:^(Bitwarden)$" })'); focus('typing')
copied(text='x' * 300000); check('nor a text that is too long to keep whole', clips(), 3); copied(text='TOPSECRET-plain'); check('a normal one is', clips(), 4)
for i in range(60): subprocess.run([tools / 'nest.sh', 'in', 'wl-copy'], input=str(i), text=True, stderr=subprocess.DEVNULL)
time.sleep(1); check('no more than 50', clips(), 50)
s = opened('', *['tab'] * 4, *typed('59')); check('and they can be searched', s['rows'], 1); keys('esc')
keys('+super', 'v', '-super', 'wait:200'); check('Super+V opens them', (state()['open'], state()['tab']), (True, 'clipboard')); keys('esc')
inside('qs', '-c', 'aryshell', 'ipc', 'call', 'clipboard', 'forget'); check('forget', clips(), 0)

# ---- keys
s = opened('', '+ctrl', 'k', '-ctrl', 'wait:500'); binds = [b for b in hypr('binds') if not b['submap']]
check('Ctrl+K: every key Hyprland has', (s['tab'], s['rows']), ('keys', len(binds)))
check('with its name and what it does', 'super + space = command: apps, windows, files, games, sums, settings' in s['notes'], True)
check('none without words', [n for n in s['notes'] if n.endswith('= ') or 'nil' in n], []); keys('esc')

# ---- commands
s = opened('>'); check('> lists the commands', s['listed'], ['do:' + c for c in ('lock', 'light', 'dark', 'stay awake', 'do not disturb', 'record', 'copy text', 'wallpaper', 'theme', 'suspend', 'log out', 'reboot', 'power off')]); keys('esc')
quiet = lambda: json.loads(inside('qs', '-c', 'aryshell', 'ipc', 'call', 'shell', 'notices'))['quiet']
opened('>dist', 'enter', 'wait:100'); check('do not disturb: on, and it says so', (quiet(), state()['said'], 'aryshell-said' in layers(), state()['open']), (True, 'do not disturb: on', True, False))
opened('>dist', 'enter'); check('and off', (quiet(), state()['said']), (False, 'do not disturb: off')); time.sleep(2); check('the message leaves', 'aryshell-said' in layers(), False)
helps = subprocess.run(['sed', '-n', '/^case/,$p', tools / '../bin/aryshell'], capture_output=True, text=True).stdout
for name, part in ('light', '"light '), ('dark', '"dark '), ('stay awake', '"awake toggle'), ('lock', '"lock '), ('wallpaper', '"wallpaper '), ('theme', '"theme '):
    if part in helps: print('     not checked here, it is built:', name); continue
    opened('>' + name, 'enter', 'wait:300'); check(name + ', which is not there yet, says so', state()['said'], name + ': not in this version yet')
for name in 'suspend', 'log out', 'reboot', 'power off':
    s = opened('>' + name, 'enter'); check(name + ' asks', (s['armed'], s['open']), ('do:' + name, True))
    keys('esc'); check('  Esc says no', (state()['armed'], state()['open']), ('', True)); keys('esc')
s = opened('>power', 'enter', 'down'); check('going on says no too', (s['armed'], s['rows']), ('', 4)); keys('esc')
opened('>reboot'); keys('+enter', 'wait:1500', '-enter'); check('holding Enter down is one Enter', (state()['armed'], state()['open']), ('do:reboot', True)); keys('esc', 'esc')
inside(tools / '../bin/aryshell', 'shell', 'on'); time.sleep(1); ask = lambda: inside('qs', '-c', 'aryshell', 'ipc', 'call', 'command', 'ask')
said = [ask(), ask()]; time.sleep(.6); said.append(ask()); check('asked, a second Enter at once is not an answer, one after half a second is', said, ['test', 'test', 'test test'])
check('nothing was switched off', (nest / 'power').read_text() if (nest / 'power').exists() else '', '')

# ---- a fullscreen window, a game, a shared screen
focus('typing'); inside('hyprctl', 'dispatch', 'hl.dsp.window.fullscreen()'); time.sleep(.6)
s = opened(); check('over a fullscreen window it opens on the key', (s['open'], 'aryshell-command' in layers()), (True, True)); inside('grim', nest / 'over.png'); keys('esc'); check('and goes', state()['open'], False)
inside('hyprctl', 'dispatch', 'hl.dsp.window.fullscreen()'); time.sleep(.5)
opened(); inside('grim', nest / 'shot.png'); time.sleep(.5); check('a screenshot does not close it', state()['open'], True)
write(nest / 'share.qml', 'import QtQuick; import Quickshell; import Quickshell.Wayland\nPanelWindow { width: 10; height: 10; ScreencopyView { anchors.fill: parent; captureSource: Quickshell.screens[0]; live: true } }')
share = subprocess.Popen([tools / 'nest.sh', 'in', '/usr/bin/qs', '-p', nest / 'share.qml'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
check('a shared screen that begins closes it', wait(lambda: not state()['open']), True); inside('/usr/bin/qs', '-p', nest / 'share.qml', 'kill'); share.wait()

# ---- speed
time.sleep(.5); mark = len(log.read_text())
for _ in range(10): keys(*KEY, 'esc')
first = [int(ms) for ms in re.findall(r'first frame (\d+) ms', log.read_text()[mark:])]
print('     first frame, 10 times:', first, 'ms'); check('first frame within 50 ms', len(first) == 10 and max(first) <= 50, True)
took = float(inside('qs', '-c', 'aryshell', 'ipc', 'call', 'command', 'search', 'brow', '500')); print('     500 entries searched in', took, 'ms'); check('500 entries within a frame', took < 6.9, True)

inside('hyprctl', 'dispatch', 'hl.dsp.window.close({ window = "class:^(brave-browser)$" })')
logs = [log.read_text(errors='replace'), *(p.read_bytes().decode(errors='replace') for p in nest.glob('quickshell/**/*log*') if p.is_file()), *(p.read_text() for p in (nest / 'state/aryshell').iterdir() if p.is_file())]
check('no copied text in a log or a file', any('TOPSECRET' in text or 'second' in text for text in logs), False)
inside(tools / '../bin/aryshell', 'shell', 'beside'); time.sleep(.5); keys(*KEY); binds = [b['description'] for b in hypr('binds') if not b['submap']]
check('beside another shell: no launcher and no key of ours for it', ('aryshell-command' in layers(), 'clipboard' in binds, any(b.startswith('command:') for b in binds)), (False, False, False))
problems = [line for line in logs[0].splitlines() if ('WARN' in line or 'ERROR' in line) and 'Qt 6.1' not in line and 'hero.png' not in line and 'panel.png' not in line and not any(known in line for known in ('quickshell.network', 'qt.svg', 'polkit'))]
check('no warning in the log', problems, [])
sys.exit(nestlib.failed > 0)
