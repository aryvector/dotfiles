#!/usr/bin/env python3
"""Checks the room, the empty desktop of manga, in the test session: nest.sh up, then check-room.py <folder for pictures>.
Its panels are turned, so every click goes where the shell says that the thing is drawn."""
import json, subprocess, sys, time
from pathlib import Path
import nestlib
from nestlib import check, inside, keys, nest, tools

if len(sys.argv) < 2: sys.exit(__doc__)
shots = Path(sys.argv[1]).resolve(); shots.mkdir(parents=True, exist_ok=True)
state, data = nest / 'state/aryshell', nest / 'data'; todo = data / 'aryshell/todo.txt'
env = [f'XDG_DATA_HOME={data}', 'ARYSHELL_BENCH=1']
def write(path, text): path.parent.mkdir(parents=True, exist_ok=True); path.write_text(text)
def call(*words): return inside('qs', '-c', 'aryshell', 'ipc', 'call', 'desktop', *map(str, words)).strip()
def now(): out = call('state'); return json.loads(out) if out.startswith('{') else {}
def wait(test, seconds=5):
    end = time.time() + seconds
    while time.time() < end:
        if test(): return True
        time.sleep(.05)
    return False
screen = nestlib.hypr('monitors')[0]; area = f"area:{screen['width']}x{screen['height']}"
def click(panel, x, y): keys(area, 'at:' + call('spot', panel, x, y), 'by:1,0', 'click', 'wait:300')

(data / 'aryshell').mkdir(parents=True, exist_ok=True)
if not (data / 'aryshell/manga').exists(): (data / 'aryshell/manga').symlink_to(tools.parent / 'wallpapers/others/manga')
write(state / 'state.json', '{"theme": "manga", "look": "dark"}'); write(state / 'place', '')
write(todo, 'x water the plants\n' + time.strftime('%Y-%m-%d') + ' 23:59 finish the poster\nback up the photo drive\nrenew the domain\n')
player = subprocess.Popen([tools / 'nest.sh', 'in', 'python3', tools / 'stand-in.py', 'player', 'tunes'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
inside(str(tools.parent / 'bin/aryshell'), 'shell', 'off'); wait(lambda: not nestlib.shells()); write(state / 'mode', 'on')
inside('env', *env, 'qs', '-c', 'aryshell', '-n', '-d')
if not wait(now, 10): sys.exit('the shell did not start:\n' + inside('qs', '-c', 'aryshell', 'log')[-2000:])
time.sleep(1.5)

# ---------- every time fits
for w, h in (2560, 1440), (1920, 1200), (1600, 1200), (3440, 1440), (1080, 1920), (1366, 768):
    for half in '', 'am', 'pm':
        r = json.loads(call('reach', w, h, half)); bar = min(h / 1440, w / 2000) * 52
        hours = [r[f'hours{n}' if half else f'hours{n:02}'] for n in (range(1, 13) if half else range(24))]; minutes = [r[f'minutes{n:02}'] for n in range(60)]
        check(f'{w} x {h} {half or "24 h"}: every time is on the page, below the bar, hours left and minutes right of her',
              (min(b[0] for b in hours) > 0, max(b[2] for b in hours) < min(b[0] for b in minutes), max(b[2] for b in minutes) < w, min(b[1] for b in hours + minutes) > bar), (True,) * 4)

# ---------- the panels work by mouse, though they are turned
step = json.loads(call('size', 'todo'))[2]
check('the tasks', now()['todo'], ['water the plants', 'finish the poster', 'back up the photo drive', 'renew the domain'])
click('todo', 300, 26 + step * 2 + 25); check('a click ticks a task', 'x back up the photo drive' in todo.read_text(), True)
check('and it keeps its place', now()['todo'][2:3], ['back up the photo drive'])
click('todo', 45, 26 + step * 2 + 25); check('another one takes it back', '\nback up the photo drive' in todo.read_text(), True)
click('todo', 80, 26 + step * 4 + 16); check('add a task opens a line to write on', now()['adding'], True)
keys(*'dentist', 'enter', 'wait:300'); check('and it is in the list', todo.read_text().split('\n')[-2], 'dentist')
keys('esc', 'wait:200'); check('esc puts it away', now()['adding'], False)
wide = json.loads(call('size', 'month'))[0]
click('month', wide - 38, 34); check('the next month', now()['month'], 1)
click('month', wide - 74, 34); click('month', wide - 74, 34); check('and back', now()['month'], -1)
click('month', 60, 34); check('a click on its name: this month', now()['month'], 0)
keys(area, 'at:' + call('spot', 'month', 150, 150), 'wheel:1', 'wait:300'); check('the wheel turns it too', now()['month'], 1); keys('wheel:-1', 'wait:200')
wait(lambda: now()['song'] == 'last train, empty platform'); check('the song', now()['song'], 'last train, empty platform')
y = 229 + json.loads(call('size', 'song'))[2]; playing = now()['playing']; click('song', 26 + 63, y); check('a click pauses it', (playing, now()['playing']), (True, False))
click('song', 26 + 63, y); check('and it plays again', now()['playing'], True)
click('weather', 80, 36); keys(*'lon', 'wait:1500', 'enter', 'wait:500'); check('a town is set on the panel', (state / 'place').read_text().split('\n')[1:2], ['London'])
check('and its weather comes', wait(lambda: now()['weather']), True)
time.sleep(1); subprocess.run([tools / 'nest.sh', 'shot', shots / 'room.png'], check=True)
player.terminate(); subprocess.run(['pkill', '-f', f'{tools}/stand-in.py player tunes'])
log = inside('qs', '-c', 'aryshell', 'log')
check('no warning about our own files in the log', [l for l in log.splitlines() if 'WARN' in l and '/manga/' in l and 'Handler was registered' not in l], [])
sys.exit(nestlib.failed > 0)
