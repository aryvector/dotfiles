#!/usr/bin/env python3
"""Checks party select in the test session: nest.sh up, nest.sh six, then this. Prints each check and the latencies."""
import glob, json, os, socket, subprocess, sys, threading, time
from pathlib import Path
import nestlib
from nestlib import active, check, focus, hypr, inside, keys, nest, order, submap, tools

events = []   # (ms, line) from Hyprland's event socket
def listen():
    s = socket.socket(socket.AF_UNIX); s.connect(glob.glob(f'{nest}/hypr/*/.socket2.sock')[0])
    for line in s.makefile(): events.append((time.time() * 1000, line.strip()))
threading.Thread(target=listen, daemon=True).start()
def after(ms, event): return min((t for t, e in events if t >= ms and e.startswith(event)), default=float('nan')) - ms

def places(when='first'):
    """Where the members stood at the first frame (or the last one) of the screen shown last: [address, x, y, w, h, picture w, picture h]"""
    return json.loads([l for l in inside('qs', '-c', 'aryshell', 'log').splitlines() if f'BENCH {when} ' in l][-1].split(f'BENCH {when} ')[1])
def middle(place): return f'at:{place[1] + place[3] // 2},{place[2] + place[4] // 2}'

team1 = ['brave-browser', 'code', 'kitty']
for w in ['mpv', 'notes', 'Bitwarden', *team1]: focus(w)          # last used: kitty, code, brave | Bitwarden, notes, mpv
check('start', order()[:6], ['kitty', 'code', 'brave-browser', 'Bitwarden', 'notes', 'mpv'])

keys('+super', 'tab', 'wait:200', 'k', 'wait:100', '-super')
check('K is the second most recent other window', active(), 'brave-browser')
check('submap is empty after picking', submap(), '')
keys('+super', 'tab', '-super'); check('tap goes back', active(), 'kitty')
keys('+super', 'tab', '-super'); check('tap again returns', active(), 'brave-browser')

focused, gone, taps = [], [], time.time() * 1000
for _ in range(10):
    sent = keys('+super', '+tab', 'wait:40', '-super', '-tab')     # Super let go first, as fast fingers do
    focused.append(after(sent['-super'], 'activewindowv2>>'))
check('ten fast taps, Super let go before Tab', active(), 'brave-browser')
check('submap is empty after fast taps', submap(), '')
check('a fast tap never shows the screen', any(t >= taps and e.startswith('openlayer>>aryshell') for t, e in events), False)
for _ in range(4):
    sent = keys('+super', '+tab', 'wait:300', '-super', '-tab'); gone.append(after(sent['-super'], 'closelayer>>aryshell'))
check('four slow ones', active(), 'brave-browser')
want = order()[2]
keys('+super', '+tab', 'wait:300', '-super', '-tab', 'wait:150', '+super', '+tab', 'wait:120', 'k', '-super', '-tab')
check('Super+Tab again 150 ms after the screen closed still takes keys', active(), want)
print(f'     after the release: focus {min(focused):.1f} to {max(focused):.1f} ms, screen gone {min(gone):.1f} to {max(gone):.1f} ms')
check('focus within 100 ms and the screen gone within 50 ms', max(focused) < 100 and max(gone) < 50, True)

for ms in 0, 10, 25, 50:
    for key, place in ('k', 2), ('j', 1), ('l', 0):
        want = order()[place]
        keys('+super', '+tab', f'wait:{ms}', '+' + key, '-super', '-' + key, '-tab'); check(f'{key} {ms} ms after Super+Tab', active(), want)
focus('brave-browser'); keys('+super', 'tab', 'k', 'tab', '-super'); check('Tab again moves on: K, then L', active(), 'brave-browser')
keys('at:300,900'); before = active()                              # the pointer focuses what is under it
keys('+super', 'tab', 'wait:300', 'esc', '-super')
check('Esc stays', (active(), submap()), (before, ''))
pos = inside('hyprctl', 'cursorpos'); check('Esc puts the pointer back', pos, '300, 900')

keys('+super', 'tab', 'wait:200', 'down', 'wait:200', '-super'); check('Down shows team 2', active(), 'Bitwarden')
keys('+super', 'tab', 'wait:200', 'wheel:-1', 'wait:200', '-super'); check('wheel up shows team 1', active(), before)
keys('+super', 'tab', 'wait:200', '2', 'wait:50', '-super'); check('Super+2 sends team 2 in', hypr('activeworkspace')['id'], 2)
keys('at:300,900'); last = active()                                # not the one in the middle, where the screen leaves the pointer
keys('+super', 'tab', 'wait:200', 'down', 'wait:200', '-super'); check('an empty team: go to its workspace', hypr('activeworkspace')['id'], 3)
keys('+super', 'tab', '-super'); check('from an empty workspace a tap goes back', active(), last)

focus('kitty'); focus('code')                                      # J kitty, K brave, L code
keys('+super', 'tab', 'wait:300', 'esc', '-super'); spots = [middle(p) for p in places()]
keys('+super', 'tab', 'wait:300', spots[1], 'click', 'wait:50', '-super'); check('click picks the member under the pointer', active(), 'brave-browser')
check('submap is empty after a click', submap(), '')
for name, move, want in (('straight down picks K', 'by:0,50', 'brave-browser'), ('to the left picks J', 'by:-50,20', 'kitty'),
                         ('to the right picks L', 'by:50,20', 'code'), ('of 30 px does nothing', 'by:-20,22', 'brave-browser'),
                         ('up, where nobody stands, does nothing', 'by:0,-60', 'brave-browser')):
    focus('kitty'); focus('code')
    keys('+super', 'tab', 'wait:300', 'k', move, 'wait:30', '-super'); check('a flick ' + name, active(), want)
focus('kitty'); focus('code')
keys('+super', 'tab', 'wait:300', spots[2], 'wait:30', '-super'); check('further away: the member under the pointer', active(), 'code')
focus('kitty'); focus('code')
keys('+super', 'tab', 'wait:300', 'at:200,650', 'click', 'wait:100', '-super'); check('click on a team shows its last used window', active(), last)

focus('kitty'); focus('code')
keys('+super', 'tab', 'wait:150', spots[1], 'click', '-super'); check('click during the entrance', active(), 'brave-browser')

def layer_while_held(*steps):
    proc = subprocess.Popen([sys.executable, tools / 'keys.py', '+super', 'tab', 'wait:500', *steps, '-super', 'wait:300'], stdout=subprocess.DEVNULL)
    time.sleep(.35); seen = 'aryshell-switcher' in inside('hyprctl', 'layers'); proc.wait(); time.sleep(.3)
    return seen
focus('kitty'); focus('code')
check('the screen shows over normal windows', layer_while_held('k'), True)
focus('kitty'); focus('code'); inside('hyprctl', 'dispatch', 'hl.dsp.window.fullscreen()'); time.sleep(.5)
check('nothing over a fullscreen window', layer_while_held('k'), False); check('but the keys work', active(), 'brave-browser')
inside('hyprctl', 'eval', 'hl.window_rule({ match = { class = "^(game)$" }, content = "game", workspace = "2" })')
subprocess.run([tools / 'nest.sh', 'six', 'game']); time.sleep(1)
check('nothing over a game', (active(), layer_while_held()), ('game', False))
Path(nest, 'share.qml').write_text('import QtQuick; import Quickshell; import Quickshell.Wayland\n'
    'FloatingWindow { color: "red"; ScreencopyView { anchors.fill: parent; captureSource: Quickshell.screens[0]; live: true } }')
focus('kitty')
share = subprocess.Popen([tools / 'nest.sh', 'in', 'qs', '-p', nest / 'share.qml'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL); time.sleep(1.5)
check('nothing over a shared screen', layer_while_held(), False)
inside('qs', '-p', str(nest / 'share.qml'), 'kill'); share.wait(); time.sleep(1); focus('kitty')
check('and back after the share', layer_while_held(), True)

# Pictures: windows with a red border and a blue middle, in the shapes of a real desktop.
red, blue = (255, 0, 0), (0, 0, 255)
def opens(cls, w, h):
    inside('hyprctl', 'eval', f'hl.window_rule({{ match = {{ class = "^{cls}$" }}, float = true, workspace = "3", size = {{ {w}, {h} }} }})')
    subprocess.Popen([tools / 'nest.sh', 'in', 'setsid', 'kitty', '--config', 'NONE', '--start-as', 'normal', '-o', 'confirm_os_window_close=0', '-o', 'window_padding_width=30',
                      '-o', 'background=#ff0000', '-o', 'color4=#0000ff', '--class', cls, '--title', cls, 'bash', '-c', r"while :; do printf '\e[H\e[44m\e[J\e[?25l'; sleep .1; done"],
                     stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    for _ in range(30):
        time.sleep(.1)
        if active() == cls: break
    time.sleep(.3); inside('hyprctl', 'dispatch', f'hl.dsp.window.resize({{ x = {w}, y = {h}, window = "class:^{cls}$" }})')
def held(*steps, act=lambda: None):
    """Hold the screen, do `act`, take a picture of it. Returns pixel(x, y)."""
    proc = subprocess.Popen([sys.executable, tools / 'keys.py', '+super', 'tab', 'wait:200', *steps, 'wait:1800', 'esc', '-super', 'wait:200'], stdout=subprocess.DEVNULL)
    time.sleep(.6); act(); time.sleep(.6); inside('grim', '-t', 'ppm', str(nest / 'shot.ppm')); proc.wait(); time.sleep(.2)
    data = Path(nest, 'shot.ppm').read_bytes(); wide = int(data.split(None, 3)[1]); body = data[data.index(b'255\n') + 4:]
    return lambda x, y: tuple(body[3 * (y * wide + x):][:3])
def like(a, b): return max(abs(i - j) for i, j in zip(a, b)) < 24
def pictures(pixel, name):
    sizes = {w['address'][2:]: (w['class'], *w['size']) for w in hypr('clients')}
    wrong = []
    for address, x, y, w, h, pw, ph in places('last'):
        cls, ww, wh = sizes[address]
        if cls == 'Bitwarden':
            if any(like(pixel(i, j), c) for i in range(x + 4, x + w - 4, 5) for j in range(y + 4, y + h - 4, 5) for c in (red, blue)): wrong.append('Bitwarden is shown')
            continue
        cx, cy = x + w // 2, y + h // 2
        if not any(like(pixel(i, cy), red) for i in range(x, x + w)): wrong.append(f'{cls} has no picture'); continue
        across = [i for i in range(x - 2, x + w + 2) if like(pixel(i, cy), red) or like(pixel(i, cy), blue)]
        down = [j for j in range(y - 2, y + h + 2) if like(pixel(cx, j), red) or like(pixel(cx, j), blue)]
        got = across[-1] - across[0] + 1, down[-1] - down[0] + 1
        if abs(got[0] - got[1] * ww / wh) > 3: wrong.append(f'{cls} {ww}x{wh} is drawn {got}')
        if got[0] > ww + 1 or got[1] > wh + 1: wrong.append(f'{cls} is larger than life')
        # red in all four corners and on all four sides, blue in the middle: whole and upright
        edges = [(i, j) for i in (across[0] + 2, cx, across[-1] - 2) for j in (down[0] + 2, cy, down[-1] - 2) if (i, j) != (cx, cy)]
        if not all(like(pixel(*e), red) for e in edges) or not like(pixel(cx, cy), blue): wrong.append(f'{cls} is not whole')
    check(name, wrong, [])
inside('hyprctl', 'dispatch', 'hl.dsp.focus({ workspace = 3 })'); time.sleep(.3)
shapes = [('half', 1250, 1340), ('full', 2520, 1340), ('files', 1280, 864), ('column', 640, 1340), ('video', 1280, 720), ('quarter', 1250, 660), ('Bitwarden', 768, 648), ('small', 768, 420), ('ninth', 900, 900)]
for n, shape in enumerate(shapes, 1):
    if n == 1: keys('at:60,1400')
    opens(*shape)
    if n == 1: check('a window on an empty workspace has the focus, wherever the pointer is', active(), 'half')
    # with one window the screen starts in the team used last
    pictures(held(*(['down', 'down'] if n == 1 else ['k'])), f'{n} windows: every picture whole, upright, in its own proportions')
    if n > 1: check(f'{n} windows: {min(n, 8)} members, and nobody moved after the first frame', (len(places()), places()), (min(n, 8), places('last')))
inside('hyprctl', 'dispatch', 'hl.dsp.window.resize({ x = 700, y = 1200, window = "class:^full$" })')
address = next(w['address'][2:] for w in hypr('clients') if w['class'] == 'full')
keys('+super', 'tab', 'wait:200', 'esc', '-super')
check('a window resized just before: the new shape at the first frame', [abs(p[5] / p[6] - 700 / 1200) < .01 for p in places() if p[0] == address], [True])
for cls in 'ninth', 'small', 'Bitwarden', 'quarter', 'video': inside('hyprctl', 'dispatch', f'hl.dsp.window.close({{ window = "class:^{cls}$" }})'); time.sleep(.2)
focus('half'); focus('column')                                     # J half
pictures(held('j', act=lambda: opens('late', 1000, 500)), 'a window that opens meanwhile: pictures are right')
check('and it stands last', len(places()) + 1 == len(places('last')) and [p[0] for p in places('last')][:-1] == [p[0] for p in places()], True)
pictures(held('j', act=lambda: inside('hyprctl', 'dispatch', 'hl.dsp.window.close({ window = "class:^files$" })')), 'a window that closes meanwhile: pictures are right')
for w in hypr('clients'):
    if w['workspace']['name'] == '3': inside('hyprctl', 'dispatch', f'hl.dsp.window.close({{ window = "address:{w["address"]}" }})')
time.sleep(.5)

focus('brave-browser'); focus('code'); focus('kitty')              # J code, K brave
proc = subprocess.Popen([sys.executable, tools / 'keys.py', '+super', 'tab', 'wait:200', 'k', 'wait:500', '-super', 'wait:300'], stdout=subprocess.DEVNULL)
time.sleep(.5); inside('hyprctl', 'dispatch', 'hl.dsp.window.close({ window = "class:^(code)$" })'); proc.wait()
check('a window that closes meanwhile does not shift the choice', active(), 'brave-browser')
check('no layer is left', 'aryshell-switcher' in inside('hyprctl', 'layers'), False)
before = active()
proc = subprocess.Popen([sys.executable, tools / 'keys.py', '+super', 'tab', 'wait:1500', '-super', 'wait:300'], stdout=subprocess.DEVNULL)
time.sleep(.6)
check('submap while held', submap(), 'party')
for p in nestlib.shells(): os.kill(p, 9)
time.sleep(.5)
check('shell killed while open: submap is empty, Super still down', submap(), '')
proc.wait()
check('focus is unchanged', active(), before)
inside('env', 'ARYSHELL_BENCH=1', 'qs', '-c', 'aryshell', '-n', '-d'); time.sleep(1.5)
check('the shell starts again', inside('qs', '-c', 'aryshell', 'ipc', 'call', 'shell', 'ready'), 'true')
keys('+super', 'tab', '-super'); check('and works', active() != before, True)
sys.exit(nestlib.failed > 0)
