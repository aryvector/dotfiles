#!/usr/bin/env python3
"""Checks Super+letter and the float rules in the test session: NEST_CONFIG=<copy of your config> nest.sh up, then this.
Every app is a stand-in: a terminal with the right class, started by a script that comes first in the session's PATH."""
import subprocess, sys, time
import nestlib
from nestlib import active, check, focus, hypr, inside, keys, nest, order, tools

APPS = {   # letter: class, the command it runs
    'b': ('brave-browser', 'brave'), 't': ('kitty', 'kitty'), 'e': ('org.kde.dolphin', 'dolphin'), 'c': ('code-oss', 'code'),
    'n': ('aryshell-code', 'nvim'), 'g': ('steam', 'steam'), 'h': ('heroic', 'heroic'),
    'r': ('blender', 'blender'), 'o': ('com.obsproject.Studio', 'obs'), 'm': ('mpv', 'mpv --player-operation-mode=pseudo-gui'),
    'k': ('Bitwarden', 'bitwarden-desktop'), 'i': ('com.anthropic.Claude', 'claude-desktop')}
SIZES = {(.30, .45): ['org.gnome.Calculator', 'Bitwarden', 'bitwarden', 'Mullvad VPN', 'org.pulseaudio.pavucontrol', 'blueman-manager', 'nm-connection-editor'],
         (.50, .60): ['org.kde.dolphin', 'org.gnome.TextEditor', 'nwg-look', 'qt6ct', 'vesktop', 'discord', 'org.qbittorrent.qBittorrent'],
         (.70, .75): ['mpv', 'heroic', 'net.lutris.Lutris', 'io.github.Faugus.faugus-launcher']}
OWN = [('brave-browser', 'web'), ('kitty', 'shell'), ('code-oss', 'main.go'), ('blender', 'scene'), ('com.obsproject.Studio', 'OBS'),
       ('steam', 'Steam'), ('steam', 'Friends List'), ('steam_app_1', 'A game'), ('org.kde.dolphin', 'Copying - Dolphin'),
       ('brave-browser', 'Picture-in-picture'), ('brave-browser', 'Save As'), ('xdg-desktop-portal-gtk', 'Open File'),
       ('noctalia.Noctalia.Settings', 'Settings'), ('some-launcher', 'Launcher'), ('org.kde.ark', 'Ark')]

started = nest / 'started'
def stub(command, text): (nest / 'bin' / command).write_text(f'#!/bin/sh\n{text}\n'); (nest / 'bin' / command).chmod(0o755)
def terminal(cls, title): return ['/usr/bin/kitty', '--config', 'NONE', '-o', 'confirm_os_window_close=0', '--class', cls, '--title', title, 'cat']
# Like the real one it takes the .. out of a path before it follows a link, and starts nothing when that does not exist.
stub('uwsm', 'shift 2; case "$1" in */*) [ -e "$(realpath -sm "$1")" ] || exit 1 ;; esac; exec "$@"')
for cls, command in APPS.values():
    name = command.split()[0]
    stub(name, f'echo {name} "$@" >>{started}\nexec ' + ' '.join(f"'{a}'" for a in terminal(cls, name)))
# `aryshell edit` opens Neovim in a kitty of its own.
kitty = (nest / 'bin/kitty').read_text().split('\n', 1)[1]
stub('kitty', f'case "$*" in "--detach --class aryshell-code "*) exec nvim ;; esac\n' + kitty)

def windows(): return {w['address']: w for w in hypr('clients')}
def wait(test, seconds=5):
    end = time.time() + seconds
    while not (got := test()) and time.time() < end: time.sleep(.05)
    return got
def new(before): return wait(lambda: next((a for a in windows() if a not in before), None))
def open_as(cls, title='x'):
    before = windows()
    subprocess.Popen([tools / 'nest.sh', 'in', *terminal(cls, title)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    address = new(before); time.sleep(.4)
    return windows()[address]
def close(address):
    inside('hyprctl', 'dispatch', f'hl.dsp.window.close({{ window = "address:{address}" }})')
    wait(lambda: address not in windows())
def facts(cls, title):
    """How a window opens, as the rules decide it."""
    w = open_as(cls, title); close(w['address'])
    return {k: w[k] for k in ('floating', 'pinned', 'fullscreen', 'size')} | {'workspace': w['workspace']['name'], 'at': w['at'] if w['floating'] else None}
def binds(): return sorted((b['submap'], b['modmask'], b['key'], b['keycode'], b['dispatcher'].split(':')[0], b['description']) for b in hypr('binds'))
def mode(name):
    inside(tools / '../bin/aryshell', 'shell', name); time.sleep(.5)
    check(f'{name}: no config errors', inside('hyprctl', 'configerrors'), '')
def press(letter): keys('+super', letter, '-super')

mode('off')
keys('at:1280,740')
own, own_binds, dolphin, calculator = {o: facts(*o) for o in OWN}, binds(), facts('org.kde.dolphin', 'Home'), facts('org.gnome.Calculator', 'Calculator')

mode('beside')
gone, added = [[b[2] for b in x if b not in y and b[0] == ''] for x, y in ((own_binds, binds()), (binds(), own_binds))]
check('keys taken from the config', sorted(gone), [k for k in ('C', 'E', 'T', 'Tab', 'W') if any(b[1:3] == (64, k) for b in own_binds)])
check('keys added', sorted(added), sorted([*map(str.upper, APPS), 'Tab']))

inside('hyprctl', 'dispatch', 'hl.dsp.focus({ workspace = 1 })')
home = open_as('home')['address']
for letter, (cls, command) in APPS.items():
    started.write_text(''); before = windows()
    press(letter); address = new(before); time.sleep(.3)
    check(f'{letter}: starts {command}', (started.read_text().split('\n'), active()), ([command, ''], cls))
    inside('hyprctl', 'dispatch', f'hl.dsp.window.move({{ workspace = 2, follow = false, window = "address:{address}" }})'); focus('home')
    press(letter); check(f'{letter}: jumps to it on another workspace', (active(), hypr('activeworkspace')['id']), (cls, 2))
    press(letter); check(f'{letter}: goes back', (active(), hypr('activeworkspace')['id']), ('home', 1))
    check(f'{letter}: started once', len(started.read_text().split('\n')), 2)
    close(address)

files, film = open_as('org.kde.dolphin')['address'], open_as('mpv')['address']
def on_top(): return hypr('clients')[-1]['address']      # Hyprland lists them from the bottom to the top
before = on_top(); press('e'); check('a floating window under another one comes to the front', (before, on_top(), active()), (film, files, 'org.kde.dolphin'))
keys('at:1280,740', 'by:3,3'); check('and keeps the keys when the mouse moves', active(), 'org.kde.dolphin')
inside('hyprctl', 'dispatch', f'function() require("aryshell.go").to("{home}") end'); keys('by:3,3', 'by:-3,-3')
check('a tiled one under both keeps them too', active(), 'home')
for a in files, film: close(a)

first, second = open_as('kitty')['address'], open_as('kitty')['address']
inside('hyprctl', 'dispatch', f'hl.dsp.focus({{ window = "address:{first}" }})'); focus('home')
press('t'); check('two windows: the one used last', hypr('activewindow')['address'], first)
inside('hyprctl', 'dispatch', 'hl.dsp.focus({ workspace = 3 })'); time.sleep(.3)
press('t'); check('from an empty workspace', hypr('activewindow')['address'], first)
for a in home, second: close(a)
press('t'); check('nothing to go back to: stays', hypr('activewindow')['address'], first)

started.write_text(''); before = windows()
for _ in range(2): inside('hyprctl', 'eval', 'require("aryshell.summon")("nope", "nope --flag")')
check('a missing app says so once', inside('hyprctl', 'repl', '#hl.notification.get() .. hl.notification.get()[1]:get_text()'), '1nope is not installed')
check('and does nothing else', (started.read_text(), windows().keys()), ('', before.keys()))
close(first)

m = next(m for m in hypr('monitors') if m['focused']); left, top, right, bottom = m['reserved']
middle = (left + m['width'] - right) / 2, (top + m['height'] - bottom) / 2
for (width, height), classes in SIZES.items():
    for cls in classes:
        w = open_as(cls); close(w['address'])
        share = [w['size'][0] / m['width'] / width, w['size'][1] / m['height'] / height]
        off = [abs(w['at'][i] + w['size'][i] / 2 - middle[i]) for i in (0, 1)]
        check(f'{cls} floats, {width:.0%} x {height:.0%}, centred', w['floating'] and max(abs(s - 1) for s in share) <= .02 and max(off) <= 8 or (w['floating'], w['at'], w['size']), True)
w = open_as('nwg-look')
inside('hyprctl', 'dispatch', 'hl.dsp.window.fullscreen()'); time.sleep(.3); close(w['address'])
check('closed while fullscreen: the size stays', facts('nwg-look', 'x')['size'], w['size'])
def put(cls, title, x, y, width, height):
    """Moves and resizes a new window, closes it, and says where the next one opens."""
    w = open_as(cls, title); to = f'window = "address:{w["address"]}"'
    inside('hyprctl', 'dispatch', f'hl.dsp.window.resize({{ x = {width}, y = {height}, {to} }})')
    inside('hyprctl', 'dispatch', f'hl.dsp.window.move({{ x = {x}, y = {y}, {to} }})'); time.sleep(.5); close(w['address'])
    return where(cls, title)
def where(cls, title): f = facts(cls, title); return f['at'] + f['size']
pip = 'brave-browser', 'Picture-in-picture'
check('a window comes back where it was, in its size', put('nwg-look', 'x', 300, 200, 901, 603), [300, 200, 901, 603])
check('names with a space too', put('Mullvad VPN', 'x', 310, 210, 800, 600), [310, 210, 800, 600])
check('picture-in-picture comes back where it was', put(*pip, 1853, 702, 640, 360), [1853, 702, 640, 360])
check('and stays pinned', facts(*pip)['pinned'], True)
inside('hyprctl', 'reload'); time.sleep(1)
check('a reload keeps the places', [where(*pip), where('nwg-look', 'x')], [[1853, 702, 640, 360], [300, 200, 901, 603]])
places = nest / 'state/aryshell/places'
places.write_text('pip\t9000\t-50\t640\t360\nnonsense\n'); inside('hyprctl', 'reload'); time.sleep(1)
check('a place outside the screen is pulled back in', where(*pip), [m['width'] - 640, 0, 640, 360])
places.unlink(); inside('hyprctl', 'reload'); time.sleep(1)
for cls in 'brave-browser', 'code-oss', 'kitty', 'steam': check(f'{cls} stays tiled', facts(cls, 'x')['floating'], False)
for o in OWN: check('opens as before: ' + ', '.join(o), facts(*o), own[o])

(nest / 'dialog.qml').write_text('''//@ pragma AppId mpv
import QtQuick; import Quickshell
ShellRoot { Window { id: main; visible: true; title: "main"; width: 400; height: 300
    Window { visible: main.active || visible; transientParent: main; modality: Qt.WindowModal; title: "dialog"; width: 420; height: 260 } } }''')
subprocess.Popen([tools / 'nest.sh', 'in', 'qs', '-p', nest / 'dialog.qml'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
wait(lambda: len(windows()) == 2); time.sleep(.5)
check('a dialog of a listed app floats in its own size', {w['title']: (w['class'], w['floating'], w['size']) for w in windows().values()},
      {'main': ('mpv', True, [1792, 1080]), 'dialog': ('mpv', True, [420, 260])})
inside('qs', '-p', nest / 'dialog.qml', 'kill')

mode('off')
check('off: every key is back', binds(), own_binds)
keys('at:1280,740')
check('off: the files window opens as before', facts('org.kde.dolphin', 'Home'), dolphin)
check('off: the calculator opens as before', facts('org.gnome.Calculator', 'Calculator'), calculator)
mode('beside')
sys.exit(nestlib.failed > 0)
