"""What goes wrong seldom, in each theme that is named: a window that closes while the switcher is held, a close from the
switcher, and a notification that gets another title. Usage: NEST=... tools/nest.sh up; python3 tools/check-edges.py menu obi"""
import subprocess, sys, time
from nestlib import active, check, hypr, inside, keys, shells, submap, tools

CLOSES = ('sticker', 'torn', 'closedown', 'inari', 'mix', 'wired', 'samurai', 'flood', 'jam', 'coldboot')     # a middle click on a window in the switcher closes it
def layer(name): return f'namespace: aryshell-{name}' in inside('hyprctl', 'layers')
def go(space): inside('hyprctl', 'dispatch', f'hl.dsp.focus({{ workspace = "{space}" }})'); time.sleep(.3)
def classes(): return sorted(w['class'] for w in hypr('clients'))
def opens(cls, space):
    go(space)
    subprocess.Popen([tools / 'nest.sh', 'in', 'setsid', 'kitty', '--config', 'NONE', '-o', 'confirm_os_window_close=0', '--class', cls, '--title', cls, 'sleep', '600'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    for _ in range(50):
        time.sleep(.1)
        if active() == cls: return time.sleep(.3)
    sys.exit(cls + ' did not open')
def shut(cls): inside('hyprctl', 'dispatch', f'hl.dsp.window.close({{ window = "class:^{cls}$" }})')
def held(*steps, act):
    """Hold the switcher, do `act` in the middle of it, let go."""
    proc = subprocess.Popen([sys.executable, tools / 'keys.py', '+super', 'tab', 'wait:400', *steps, 'wait:1500', '-super', 'wait:300'], stdout=subprocess.DEVNULL)
    time.sleep(1.2); act(); proc.wait(); time.sleep(.4)

for theme in sys.argv[1:]:
    inside(tools / '../bin/aryshell', 'theme', theme); time.sleep(2.5)
    pid = shells()
    check(f'{theme} is on', inside('qs', '-c', 'aryshell', 'ipc', 'call', 'shell', 'theme'), theme)

    opens('alone', 2); go(1)
    held(act=lambda: shut('alone'))
    check(f'{theme}: the only window closes while the switcher is held: it goes, and the keys are free', (layer('switcher'), submap(), classes()), (False, '', []))

    opens('here', 1); opens('second', 2); opens('third', 3); go(1)
    held('up', act=lambda: (time.sleep(.3), shut('second')))     # it opens on the third, which was used last
    # Either the workspace that was chosen, empty now, or a window that is still there.
    check(f'{theme}: the shown workspace goes: the keys are free, and it is one of the others', (layer('switcher'), submap(), classes(), hypr('activeworkspace')['id'] == 2 or active() in ('here', 'third')), (False, '', ['here', 'third'], True))

    # Hyprland ends the shell when it asks for a picture of a window that has just gone, and here the next one goes too.
    for name, on, off in (('switcher', ['+super', 'tab', 'wait:500'], ['-super']), ('dashboard', ['+super', '+shift', 'x', '-shift', '-super', 'wait:700'], ['esc'])):
        for cls in ('here', 'third', 'fourth'):
            if cls not in classes(): opens(cls, 1)
        go(1); keys(*on)
        for cls in ('here', 'third', 'fourth'): shut(cls)
        time.sleep(1); keys(*off); check(f'{theme}: three windows close at once under the {name}: the shell stays', shells(), pid)
    opens('here', 1); opens('third', 3)

    if theme in CLOSES:
        go(1)
        spots = [f'at:{x},{y}' for x, y in ((1280, 700), (700, 700), (1900, 700), (2210, 1220), (350, 220), (700, 500), (1900, 500), (700, 900), (1900, 900))]
        for spot in spots:
            keys('at:2,700', '+super', 'tab', 'wait:500', spot, 'wait:150', 'click:middle', 'wait:500', 'esc', '-super', 'wait:300')
            if len(classes()) < 2: break
        check(f'{theme}: a middle click in the switcher closes one window', len(classes()), 1)
    for cls in classes(): shut(cls)

    n = inside('notify-send', '-p', '-t', '3000', 'ninety percent', 'a file')
    time.sleep(2.3); inside('notify-send', '-r', n, '-t', '3000', 'it is finished', 'a file')
    time.sleep(1.7); check(f'{theme}: a notification with a new title gets its time again', layer('notices'), True)
    time.sleep(2.2); check(f'{theme}: and then it goes', layer('notices'), False)
    check(f'{theme}: the shell is the same one', shells(), pid)
from nestlib import failed
sys.exit(f'{failed} failed' if failed else 0)
