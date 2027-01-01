#!/usr/bin/env python3
"""Checks the settings window in the test session: nest.sh up, then this. With the keys and the mouse, in every theme. What
stands in the files afterwards is the proof. The internet is a stand-in (stand-in.sh): it knows London and nowhere."""
import json, os, re, sys, time
from pathlib import Path
import nestlib
from nestlib import check, hypr, inside, keys, nest, tools

state, log, told = nest / 'state/aryshell', nest / 'aryshell/log', nest / 'told'
bin_ = str(tools.parent / 'bin/aryshell')
def settings(): return json.loads(inside('qs', '-c', 'aryshell', 'ipc', 'call', 'settings', 'state') or '{}')
def choice(): return json.loads((state / 'state.json').read_text())
def read(name): return (state / name).read_text() if (state / name).exists() else ''
def shown(): return 'aryshell-settings' in inside('hyprctl', 'layers')
def page(name): inside(bin_, 'settings', name); time.sleep(.7)
def wait(done, most=6):
    end = time.time() + most
    while time.time() < end:
        if done(): return True
        time.sleep(.1)
    return False
SUPER_COMMA = ('+super', 'comma', '-super', 'wait:500')

inside(bin_, 'theme', 'menu'); inside(bin_, 'dark'); time.sleep(3)
keys('at:1280,1200', 'wait:200')
before = len(log.read_text())

# ---- open and close
keys(*SUPER_COMMA); check('Super+comma opens it', (settings()['open'], shown()), (True, True))
keys('esc'); check('Esc closes it', (settings()['open'], shown()), (False, False))
keys(*SUPER_COMMA, *SUPER_COMMA); check('Super+comma twice: closed again', shown(), False)
page('weather'); check('aryshell settings weather', (settings()['open'], settings()['section']), (True, 'weather'))
page('general'); check('another page while it is open', (settings()['open'], settings()['section']), (True, 'general'))
keys('at:100,700', 'click'); check('a click elsewhere closes it', shown(), False)
page('general'); keys('at:1970,252', 'click'); check('the cross closes it', shown(), False)
keys('+super', 'x', '-super', 'wait:500', *SUPER_COMMA); check('it takes the place of the config panel', ('aryshell-panel' in inside('hyprctl', 'layers'), shown()), (False, True))
keys('esc')
keys('+super', 'space', '-super', 'wait:600', *'settings', 'wait:500', 'enter', 'wait:700'); check('the launcher finds it', shown(), True)

# ---- general, by the keys
page('general'); keys('at:2300,1300', 'wait:100')
s = settings(); check('24 hours, 25 dec, monday', (s['time'], s['midnight'], s['date'], s['weekdays'][0], s['column']), ('19:05', '00:05', 'Fri 25 Dec', 'mo', 6))
keys('right', 'down', 'right', 'down', 'right', 'wait:300')
s = settings(); check('12 hours, dec 25, sunday', (s['time'], s['midnight'], s['date'], s['long'], s['weekdays'][0], s['column']), ('7:05 pm', '12:05 am', 'Fri Dec 25', 'Friday December 25, 2026', 'su', 0))
c = choice(); check('it is kept', (c['hours'], c['dates'], c['week']), ('12', 'month', 'sunday'))
keys('left', 'up', 'left', 'up', 'left', 'wait:300'); check('and back', [choice()[k] for k in ('hours', 'dates', 'week')], ['24', 'day', 'monday'])
keys('down', 'down', 'down', 'right', 'right', 'down', 'right', 'right', 'right', 'wait:300'); check('lock after 10 minutes, dark after 15', read('idle').split(), ['600', '900'])
keys('left', 'left', 'left', 'up', 'left', 'left', 'wait:300'); check('never again', read('idle').split(), ['0', '0'])

# ---- weather
(state / 'place').write_text('51.5 -0.1\n'); page('weather')
keys('enter', *'nowhere', 'wait:1200'); asked = [l for l in told.read_text().splitlines() if 'geocoding' in l]
check('typing asks after a pause, not for every letter', 0 < len([l for l in asked if 'name=now' in l]) < 3, True)
keys('esc'); check('Esc closes only the field', (shown(), read('place')), (True, '51.5 -0.1\n'))
keys('enter', *'london', 'enter', 'wait:900'); check('Enter takes the first town', read('place'), '51.5 -0.1\nLondon\n')
keys('enter', *'london', 'wait:1200', 'down', 'enter', 'wait:300'); check('the second one with the arrow', read('place'), '43 -81.2\nLondon\n')
keys('down', 'enter', 'wait:300'); check('off', (read('place').strip(), shown()), ('', True))
inside(bin_, 'weather', 'London'); check('aryshell weather writes the same', read('place'), '51.5 -0.1\nLondon\n')

# ---- programs
page('programs'); time.sleep(1)
def default(kind): return inside('env', '-u', 'DISPLAY', 'xdg-mime', 'query', 'default', kind)
found = json.loads(inside('python3', str(tools.parent / 'shell/services/programs.py')))
names = [p['id'] for p in found['browser']['all']]
if len(names) > 1:
    for want in names[1], names[0]:
        keys('enter', 'wait:300', *['down'] * (names.index(want) + 1), 'enter', 'wait:900')
        check('browser: ' + want, (default('x-scheme-handler/https'), default('text/html')), (want, want))
runs = [p['run'] for p in found['terminal']['all']]
keys('down', 'enter', 'wait:300', *['down'] * len(runs), 'enter', 'wait:300'); check('terminal', settings()['terminal'], runs[-1])
inside('sh', '-c', f'jq "del(.terminal)" {state}/state.json >{state}/new && mv {state}/new {state}/state.json')

# ---- notifications and the theme
page('notifications'); keys('enter', 'wait:300'); check('do not disturb', read('quiet').strip(), 'on'); keys('enter', 'wait:300'); check('and off', read('quiet').strip(), 'off')
keys('down', 'enter', 'wait:300'); check('sounds', choice()['sounds'], True); keys('enter', 'wait:300'); check('and off', choice()['sounds'], False)
page('timer'); keys('right', 'down', 'right', 'right', 'wait:300'); check('timer: 30 minutes and 7', (choice()['work'], choice()['rest']), (30, 7))
keys('left', 'left', 'up', 'left', 'wait:300'); check('and back', (choice()['work'], choice()['rest']), (25, 5))
page('theme'); keys('down', 'down', 'down', 'right', 'wait:2500'); check('light, and the window stays', (choice()['look'], shown()), ('light', True))
keys('right', 'wait:2500'); check('by the sun', choice()['sun'], True)
keys('left', 'left', 'wait:2500'); check('dark', (choice()['look'], choice()['sun']), ('dark', False))
# The size of the cursor belongs to the cursor: another one has its own, and the first finds its size again.
def mouse(): return [l.split()[-1] for l in told.read_text().splitlines() if ' set org.gnome.desktop.interface cursor-size ' in l][-1:]
inside(bin_, 'apps', 'on'); time.sleep(1); page('general'); page('theme')
keys('down', 'down', 'down', 'down', 'right', 'wait:300', 'right', 'wait:1200'); check('a larger cursor', (choice().get('pointers'), mouse()), ({'menu': 36}, ['36']))
inside(bin_, 'mix', 'cursor', 'menu:burst'); check('another cursor has the usual size', wait(lambda: mouse() == ['28']), True)
keys('left', 'wait:1200'); check('and a smaller one of its own', (choice().get('pointers'), mouse()), ({'menu': 36, 'menu-burst': 24}, ['24']))
inside(bin_, 'mix', 'cursor', 'own'); check('the first has its size again', wait(lambda: mouse() == ['36']), True)
keys(*['left'] * 6, 'wait:1200'); check('not smaller than 16', (choice()['pointers']['menu'], mouse()), (16, ['16']))
inside(bin_, 'apps', 'off'); time.sleep(.5); page('general'); page('theme'); keys('down', 'down', 'down', 'wait:200')
keys('up', 'up', 'up', 'enter', 'wait:900'); check('choose opens the switcher in its place', ('aryshell-switcher' in inside('hyprctl', 'layers'), shown()), (True, False)); keys('esc')

# ---- every theme, dark and light: it opens, and nothing complains
for theme in sorted(p.parent.name for p in (tools.parent / 'shell/themes').glob('*/theme.json') if '"coming"' not in p.read_text()):
    for look in 'dark', 'light':
        inside(bin_, 'theme', theme); inside(bin_, look); time.sleep(2.5)
        pages = []
        for name in 'general', 'weather', 'programs', 'notifications', 'timer', 'theme', 'shortcuts', 'about': page(name); pages.append(shown())
        keys('esc'); check(f'{theme}, {look}', (all(pages), shown()), (True, False))
inside(bin_, 'theme', 'menu'); inside(bin_, 'dark')
check('nothing in the log', [l for l in log.read_text(errors='replace')[before:].splitlines() if re.search(r'Settings|Town|Weather|when\.js|programs\.py', l) and 'WARN' in l], [])
sys.exit(nestlib.failed > 0)
