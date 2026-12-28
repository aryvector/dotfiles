#!/usr/bin/env python3
"""Checks drawing on a screenshot: NEST_HOME=<empty folder> nest.sh up, then this with the same NEST_HOME."""
import io, os, re, subprocess, sys, time
from pathlib import Path
from PIL import Image, ImageChops
import nestlib
from nestlib import check, inside, keys, nest, tools

home = Path(os.environ.get('NEST_HOME') or sys.exit('set NEST_HOME to the folder nest.sh up was given')).resolve()
if home == Path(os.path.expanduser('~')).resolve(): sys.exit('NEST_HOME must not be your own home folder')
ary, shots = tools / '../bin/aryshell', home / 'Pictures/screenshots'
def wait(test, seconds=5):
    end = time.time() + seconds
    while not (got := test()) and time.time() < end: time.sleep(.05)
    return got
def there(): return 'aryshell-draw' in inside('hyprctl', 'layers')
def draw(file): said = inside('qs', '-c', 'aryshell', 'ipc', 'call', 'draw', 'open', str(file)); time.sleep(1.2); return said
def pictures(): return sorted(shots.glob('*.png'))
def clipboard(): return Image.open(io.BytesIO(subprocess.run([tools / 'nest.sh', 'in', 'wl-paste', '--type', 'image/png'], capture_output=True).stdout)).convert('RGB')
def same(a, b): return a.size == b.size and not ImageChops.difference(a, b).getbbox()
# Where a point of a 2560x1440 picture stands on the screen of the test, which has that size too.
def at(x, y): return round(1280 + (x - 1280) * 1002 / 1440), round(697 + (y - 720) * 1002 / 1440)
def drag(a, b): (x, y), (u, v) = at(*a), at(*b); keys(f'at:{x},{y}', 'wait:100', f'drag:{u - x},{v - y}', 'wait:200')

inside(ary, 'shell', 'on'); time.sleep(1.5)
before = set(pictures()); taker = subprocess.Popen([tools / 'nest.sh', 'in', ary, 'screenshot', 'all'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
new = wait(lambda: set(pictures()) - before); check('all of the screen, without a question', [Image.open(f).size for f in new or []], [(2560, 1440)])

# The chooser: what is drawn, the whole screen by its key, and nothing with Escape.
def choose(*steps):
    before = set(pictures()); taker = subprocess.Popen([tools / 'nest.sh', 'in', ary, 'screenshot'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    open_ = wait(lambda: 'aryshell-snip' in inside('hyprctl', 'layers')); time.sleep(.3); keys(*steps); new = wait(lambda: set(pictures()) - before, 2); time.sleep(.4); taker.terminate()
    return bool(open_), [Image.open(f).size for f in new or []], 'aryshell-snip' in inside('hyprctl', 'layers')
check('an area is as large as it was drawn', choose('1', 'at:300,400', 'wait:100', 'drag:400,250'), (True, [(400, 250)], False))
check('3 takes the screen', choose('3'), (True, [(2560, 1440)], False)); check('escape takes nothing', choose('esc'), (True, [], False))

# Noise: every pixel that is touched shows.
first = shots / 'a b#1%.png'; Image.frombytes('RGB', (2560, 1440), os.urandom(2560 * 1440 * 3)).save(first, compress_level=1); bytes_, plain = first.read_bytes(), Image.open(first).convert('RGB')
check('it opens', (draw(first), there()), ('true', True)); check('one at a time', draw(first), 'false')
before = set(pictures()); keys('h'); drag((400, 300), (900, 500)); keys('enter'); new = wait(lambda: set(pictures()) - before, 8); check('one file more', len(new or []), 1); time.sleep(.6)
drawn = Image.open(new.pop()).convert('RGB'); box = ImageChops.difference(plain, drawn).getbbox(); check('as many pixels as before', drawn.size, plain.size)
check('the block is where it was drawn', [abs(a - b) <= 3 for a, b in zip(box, (400, 300, 900, 500))], [True] * 4); check('and all black: nothing shows through', drawn.crop(box).getextrema(), ((0, 0),) * 3)
rest = plain.copy(); rest.paste((0, 0, 0), box); check('every other pixel is as it was', same(rest, drawn), True); check('so is the first file', first.read_bytes() == bytes_, True)
check('the clipboard has it', same(clipboard(), drawn), True); check('it has closed', there(), False)

draw(first); before = set(pictures()); keys('c'); drag((1000, 400), (1600, 900)); keys('+ctrl', 'c', '-ctrl', 'wait:1200'); cut = clipboard()
check('cut to the box', [abs(a - b) <= 3 for a, b in zip(cut.size, (600, 500))], [True] * 2); check('with the pixels of the first', any(same(cut, plain.crop((x, y, x + cut.width, y + cut.height))) for x in range(996, 1005) for y in range(396, 405)), True)
check('only copied: no file', (set(pictures()) - before, list(nest.glob('aryshell-drawn*'))), (set(), []))

draw(first); keys('a'); drag((600, 600), (900, 700)); keys('esc'); check('Escape asks when something is drawn', there(), True); keys('esc'); check('the second one closes', there(), False)
draw(first); before = set(pictures()); keys('b', '2'); drag((500, 500), (900, 900)); keys('3'); drag((1500, 500), (1900, 900)); keys('enter'); new = wait(lambda: set(pictures()) - before, 8); time.sleep(.6); drawn = Image.open(new.pop()).convert('RGB')
check('each keeps its own colour', [drawn.crop((x - 5, 700, x + 6, 701)).getcolors() and c in [k for _, k in drawn.crop((x - 5, 700, x + 6, 701)).getcolors()] for x, c in ((500, (255, 196, 0)), (1500, (31, 123, 255)))], [True] * 2)
draw(first); keys('p'); drag((600, 600), (900, 700)); keys('u', 'esc'); check('undo leaves nothing to ask for', there(), False)
draw(shots / 'none.png'); before = set(pictures()); keys('enter'); check('no picture: nothing is saved', (there(), set(pictures()) - before), (True, set())); keys('esc'); check('and it closes', there(), False)
taker.terminate()
log = (nest / 'aryshell/log').read_text() if (nest / 'aryshell/log').exists() else ''
check('no errors of it in the log', re.findall(r'.*(?:Draw|ThemedWindow|SettingsFrame)\.qml(?!.*Cannot open).*', log), [])
sys.exit(bool(nestlib.failed))
