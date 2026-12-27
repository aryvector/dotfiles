#!/usr/bin/env python3
"""Two screens: checks in the test session that every theme draws on the right one. nest.sh up, then this; it makes the second
screen itself (nest.sh second). What Hyprland says about its layers is the proof. With names as arguments: only these themes."""
import json, os, re, subprocess, sys, time
import nestlib
from nestlib import check, hypr, inside, keys, nest, tools

bin_, log = str(tools.parent / 'bin/aryshell'), nest / 'aryshell/log'
themes = sys.argv[1:] or sorted(p.parent.name for p in (tools.parent / 'shell/themes').glob('*/theme.json') if '"coming"' not in p.read_text())
FIRST, SECOND = 'nest', 'nest2'
def second(*size): subprocess.run([tools / 'nest.sh', 'second', *size], capture_output=True); time.sleep(2)
def layers():
    """The names of our layers on each screen, without those that are always there."""
    return {name: sorted(l['namespace'][9:] for level in screen['levels'].values() for l in level if l['namespace'].startswith('aryshell-')) for name, screen in hypr('layers').items()}
def on(what): return [name for name, all in layers().items() if what in all]
def settle(what, there=True):
    for _ in range(40):
        if bool(on(what)) == there: break
        time.sleep(.05)
    return on(what)
def event(what): inside('hyprctl', '-q', 'dispatch', f'hl.dsp.event("aryshell {what}")'); time.sleep(.4)
def spaces(): return {m['name']: m['activeWorkspace']['name'] for m in hypr('monitors')}
def size(): m = hypr('monitors'); return 'area:%dx%d' % (max(x['x'] + round(x['width'] / x['scale']) for x in m), max(x['y'] + round(x['height'] / x['scale']) for x in m))
def go(screen, *steps):
    """The mouse in the middle of that screen, so that it is the one in use, then the steps."""
    m = next(m for m in hypr('monitors') if m['name'] == screen)
    x, y = m['x'] + round(m['width'] / m['scale'] / 2), m['y'] + round(m['height'] / m['scale'] / 2)
    keys(size(), f'at:{x + 9},{y}', f'at:{x},{y}', 'wait:150', *steps)
def bar(screen):
    level = next(l for level in hypr('layers')[screen]['levels'].values() for l in level if l['namespace'] == 'aryshell-bar')
    return level

both = [FIRST, SECOND]
for theme in themes:
    # The second one stands beside it in another size and with another scale than the first.
    second(*[('1920x1080@60', '1'), ('2560x1440@60', '1.25'), ('1080x1920@60', '1')][themes.index(theme) % 3])
    inside(bin_, 'theme', theme); time.sleep(2.5)
    said = lambda what: f'{theme}: {what}'
    check(said('bar and desktop on both'), (sorted(on('bar')), sorted(on('desktop'))), (both, both))
    for screen in both:
        go(screen)
        inside('notify-send', '-t', '2000', 'test', 'two screens'); check(said(f'notification on {screen}'), settle('notices'), [screen])
        inside('wpctl', 'set-volume', '@DEFAULT_AUDIO_SINK@', '0.4' if screen == FIRST else '0.5'); check(said(f'volume on {screen}'), settle('osd'), [screen])
        for name, what in ('command', 'command'), ('config', 'panel'), ('dashboard', 'dashboard'), ('settings', 'settings'):
            event(name); check(said(f'{name} on {screen}'), settle(what), [screen]); go(screen, 'esc', 'wait:300')
        check(said('all closed'), [n for n in ('command', 'panel', 'dashboard', 'settings') if on(n)], [])
        keys('+super', 'tab', 'wait:400'); check(said(f'Super+Tab on {screen}'), settle('switcher'), [screen]); keys('esc', '-super', 'wait:300')
        before = spaces()
        # At the edge of the screen; obi's band stands a little higher on an empty desktop.
        strip = bar(screen); x = strip['x'] + strip['w'] // 2
        for y in [strip['y'] + strip['h'] - 12, strip['y'] + strip['h'] // 4] if strip['y'] > 200 else [12]:
            keys(size(), f'at:{x},{y}', 'wait:100', 'wheel:1', 'wait:400'); now = spaces()
            if now != before: break
        keys('wheel:-1', 'wait:400')
        other = SECOND if screen == FIRST else FIRST
        several = any(w['windows'] and w['id'] != before[screen] for w in hypr('workspaces') if w['monitor'] == screen)
        check(said(f'the wheel on the bar of {screen} turns that one alone'), (now[screen] != before[screen], now[other] == before[other], spaces()[other] == before[other]), (several, True, True))
    # One goes and comes back.
    second('off'); check(said('one screen left'), (on('bar'), on('desktop')), ([FIRST], [FIRST]))
    second(); check(said('and the second is back'), (sorted(on('bar')), sorted(on('desktop'))), (both, both))
pids = nestlib.shells(); check('one shell, and it never crashed', len(pids), 1)
found = sorted({re.sub(r'\x1b\[\d*m', '', l).strip()[:200] for l in log.read_text(errors='replace').splitlines() if 'WARN' in l and re.search(r'TypeError|ReferenceError|Unable to assign', l)})
print(*found[:40], sep='\n')
second('off')
sys.exit(nestlib.failed > 0)
