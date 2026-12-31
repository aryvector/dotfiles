#!/usr/bin/env python3
"""The same places in every theme: the volume display stands in the bottom right corner, a notification in the top right one,
neither on the bar, and a click on the clock opens the dashboard. nest.sh up, then this. With names as arguments: only these
themes. About ten seconds for each.

What is drawn is measured in a picture before and after, inside the layer Hyprland names, so a shadow or an empty edge of the
window does not count for it. The clock is found by what changes in the bar when it goes from 24 hours to 12. A window is
open: on an empty desktop some bars stand elsewhere."""
import json, sys, time
import numpy
from PIL import Image
import nestlib
from nestlib import check, hypr, inside, keys, nest, tools
import subprocess

bin_, state = str(tools.parent / 'bin/aryshell'), nest / 'state/aryshell/state.json'
themes = sys.argv[1:] or sorted(p.parent.name for p in (tools.parent / 'shell/themes').glob('*/theme.json') if '"coming"' not in p.read_text())
WIDE, HIGH = 2560, 1440
AIR = range(-8, 57)      # to the edge or the bar: 24 is the rule, frames, shadows and what a thing hangs on take their part

def picture():
    subprocess.run([tools / 'nest.sh', 'shot', nest / 'places.png'], capture_output=True)
    return numpy.asarray(Image.open(nest / 'places.png').convert('RGB')).astype(int)
def layer(name):
    return next(((l['x'], l['y'], l['w'], l['h']) for level in next(iter(hypr('layers').values()))['levels'].values() for l in level if l['namespace'] == f'aryshell-{name}'), None)
def appear(name, there=True):
    for _ in range(40):
        if bool(layer(name)) == there: break
        time.sleep(.05)
    return layer(name)
def drawn(before, after, area):
    """The part of the area that changed: left, top, right, bottom."""
    x, y, w, h = area; x, y = max(0, x), max(0, y)
    ys, xs = numpy.nonzero(numpy.abs(after - before)[y:y + h, x:x + w].max(axis=2) > 24)
    return (x + xs.min(), y + ys.min(), x + xs.max() + 1, y + ys.max() + 1) if len(xs) else None
def hours(kind):
    data = json.loads(state.read_text()); data['hours'] = kind; state.write_text(json.dumps(data, indent=2)); time.sleep(.5)
def clock(area):
    """Where the bar changes with the kind of clock, from its nearer end inwards. What stands beside the clock moves with it, so
    there is a place for every 50 pixels."""
    one = picture(); hours('12'); two = picture(); hours('24')
    x, y, w, h = area; hit = numpy.nonzero((numpy.abs(two - one)[y:y + h, x:x + w].max(axis=2) > 24).any(axis=0))[0]
    if not len(hit): return []
    found = []
    for start in range(hit[0], hit[-1] + 1, 50):
        part = numpy.abs(two - one)[y:y + h, x + start:x + start + 50].max(axis=2) > 24
        if not part.any(): continue
        rows, columns = numpy.nonzero(part.any(axis=1))[0], numpy.nonzero(part.any(axis=0))[0]
        found.append((int(x + start + (columns[0] + columns[-1]) // 2), int(y + (rows[0] + rows[-1]) // 2)))
    return sorted(found, key=lambda at: min(at[0], WIDE - at[0]))

subprocess.Popen([tools / 'nest.sh', 'in', 'setsid', 'kitty', '--config', 'NONE', '-o', 'confirm_os_window_close=0', '-o', 'cursor_blink_interval=0', '--title', 'still', 'sleep', '3600'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL); time.sleep(1.5)
for theme in themes:
    inside(bin_, 'theme', theme); inside('wpctl', 'set-volume', '@DEFAULT_AUDIO_SINK@', '0.40'); keys('at:1280,900', 'wait:2500')
    _, high, _, low = hypr('monitors')[0]['reserved']      # the bar, and a dock where there is one
    before = picture()

    inside('wpctl', 'set-volume', '@DEFAULT_AUDIO_SINK@', '0.55'); appear('osd'); time.sleep(.45); area = layer('osd')
    box = area and drawn(before, picture(), area)
    gaps = box and (WIDE - box[2], HIGH - low - box[3])
    # flood keeps the room for three digits, so that nothing moves while it gets louder
    check(f'{theme}: volume bottom right', bool(gaps) and (gaps[0] in AIR or theme == 'flood' and gaps[0] < 130) and gaps[1] in AIR and box[0] > WIDE / 2 and box[1] > HIGH / 2, True)
    print('     ', f'{gaps[0]} from the right, {gaps[1]} from the ' + ('bar' if low else 'bottom') + f', {box[2] - box[0]}x{box[3] - box[1]}' if gaps else 'nothing drawn', flush=True)
    appear('osd', False)

    # One note is there already: the bell in the bar changes with the first one and again with the tenth, and a balloon may reach up to it.
    inside('qs', '-c', 'aryshell', 'ipc', 'call', 'shell', 'ask', 'Notifs', 'clear', '')
    inside('notify-send', '-t', '500', '-a', 'Signal', 'Mika', 'are you there?'); appear('notices'); appear('notices', False); time.sleep(.3)
    before = picture()
    inside('notify-send', '-t', '1500', '-a', 'Signal', 'Mika', 'are we still on for six?'); appear('notices'); time.sleep(.45); area = layer('notices')
    box = area and drawn(before, picture(), area)
    gaps = box and (WIDE - box[2], box[1] - high)
    check(f'{theme}: notification top right', bool(gaps) and all(gap in AIR for gap in gaps) and box[0] > WIDE / 2 and box[3] < HIGH / 2, True)
    print('     ', f'{gaps[0]} from the right, {gaps[1]} from the ' + ('bar' if high else 'top') + f', {box[2] - box[0]}x{box[3] - box[1]}' if gaps else 'nothing drawn', flush=True)
    appear('notices', False)

    places, opened = clock(layer('bar')), None
    # From 10:00 to 12:59 the digits are the same and only "pm" is new, so the place is on the clock only while that shows.
    for kind, at in [(kind, at) for kind in ('24', '12') for at in places]:
        hours(kind); keys('at:%d,%d' % at, 'click', 'wait:100')
        if layer('dashboard'): opened = at; break
        keys('esc', 'at:1280,900')
    hours('24')
    check(f'{theme}: a click on the clock opens the dashboard', bool(opened), True)
    if not opened: print('      tried', places, flush=True)
    if opened: print('      the clock is at %d,%d' % opened, flush=True)
    keys('esc', 'at:1280,900', 'wait:200')

print(f'\n{nestlib.failed} failed' if nestlib.failed else '\nall right')
sys.exit(bool(nestlib.failed))
