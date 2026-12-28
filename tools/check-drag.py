"""Drags a window in the switcher of each theme that is named: to another workspace, to a new one, and to nowhere. The spots are where
a window of workspace 1 after `nest.sh six` and the targets stand on a screen of 2560x1440.
Usage: NEST=... NEST_CONFIG=<the owner's folder> tools/nest.sh up; python3 tools/check-drag.py menu obi"""
import subprocess, sys, time
from nestlib import check, hypr, inside, keys, shells, tools

# where the mouse waits before, where it grabs, how far to workspace 2, how far to a new one
SPOTS = {'menu': ('5,700', '900,1000', '-700,-346', '-700,-50'), 'sticker': ('5,700', '700,480', '430,890', '730,890'), 'index': ('5,700', '500,400', '100,840', '1010,840'),
         'obi': (None, '1900,420', '0,150', '0,880'), 'manga': (None, '258,350', '1022,0', '200,711'), 'deck': (None, '300,420', '800,0', '300,780'),
         'inari': ('1200,1380', '500,600', '590,0', '980,0'), 'closedown': (None, '300,180', '1950,120', '1100,540'), 'flood': (None, '500,600', '-12,690', '516,690'), 'torn': (None, '300,200', '1700,1050', '1130,520'),
         'mix': (None, '500,600', '-58,662', '502,662'),
         'coldboot': (None, '500,600', '-55,670', '501,670'), 'wired': ('2000,700', '242,250', '758,0', '1758,0'),
         'samurai': ('5,700', '380,1140', '1060,0', '433,-630'), 'jam': (None, '750,450', '404,899', '908,899')}
def where(): return {w['class']: w['workspace']['id'] for w in hypr('clients')}
def fresh():
    for w in hypr('clients'): inside('hyprctl', 'dispatch', f'hl.dsp.window.kill({{ window = "address:{w["address"]}" }})')
    for _ in range(40):
        if not hypr('clients'): break
        time.sleep(.1)
    keys('at:1280,720', 'by:1,0'); inside('hyprctl', 'dispatch', 'hl.dsp.focus({ workspace = 1 })'); time.sleep(.5)
    subprocess.run([tools / 'nest.sh', 'six']); time.sleep(1)
for theme in sys.argv[1:]:
    inside(tools / '../bin/aryshell', 'theme', theme); time.sleep(2.5)
    wait, grab, there, new = SPOTS[theme]; pid = shells()
    for name, by, to in (('another workspace', there, 2), ('a new one', new, 4), ('nowhere', '14,0', 1)):
        fresh(); before = where()
        keys(*([f'at:{wait}', 'by:3,0', 'wait:200'] if wait else []), '+super', 'tab', 'wait:600', f'at:{grab}', 'by:1,0', 'wait:100', f'drag:{by}', 'wait:400', 'esc', '-super')
        moved = [(before[c], now) for c, now in where().items() if now != before[c]]
        check(f'{theme}: a drag to {name}', moved, [] if to == 1 else [(1, to)])
    check(f'{theme}: the shell is the same one', shells(), pid)
from nestlib import failed
sys.exit(f'{failed} failed' if failed else 0)
