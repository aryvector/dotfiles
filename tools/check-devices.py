#!/usr/bin/env python3
"""Sound outputs, the tray in every theme, joining a Wi-Fi, pairing and the media keys, in the test session: nest.sh up, then
this. The devices are stand-ins (nest.sh, stand-in.py). With names as arguments: the tray only in these themes."""
import io, re, subprocess, sys, threading, time
import nestlib
from nestlib import check, hypr, inside, keys, nest, tools
from PIL import Image, ImageChops, ImageStat

bin_, log, system = str(tools.parent / 'bin/aryshell'), nest / 'aryshell/log', nest / 'system.log'
themes = sys.argv[1:] or sorted(p.parent.name for p in (tools.parent / 'shell/themes').glob('*/theme.json') if '"coming"' not in p.read_text())
AWAY = 'at:900,1420'
def wait(test, seconds=4):
    end = time.time() + seconds
    while not (got := test()) and time.time() < end: time.sleep(.05)
    return got
def layer(name): return 'namespace: aryshell-' + name in inside('hyprctl', 'layers')
def picture(): return Image.open(io.BytesIO(subprocess.run([tools / 'nest.sh', 'in', 'grim', '-t', 'ppm', '-'], capture_output=True).stdout)).convert('RGB')
def lines(file): return file.read_text().splitlines() if file.exists() else []
def since(start, word): return [line for line in lines(system)[start:] if word in line]
def said(): return inside('qs', '-c', 'aryshell', 'ipc', 'call', 'switches', 'said')
def text(words): keys(*['space' if c == ' ' else c for c in words])
def theme(name): inside(bin_, 'theme', name); time.sleep(2.5)

# ---- two outputs, in the main menu: its config, then the line with the name of the output in use
def sinks(): return dict(re.findall(r'(\d+)\. (test-\w+)', inside('wpctl', 'status').split('Sources')[0]))
def output(): return re.search(r'node.name = "(.*)"', inside('wpctl', 'inspect', '@DEFAULT_AUDIO_SINK@'))[1]
def volume(): return inside('wpctl', 'get-volume', '@DEFAULT_AUDIO_SINK@')
theme('menu'); SPEAKER, HEADSET = 'at:1398,250', 'at:1398,307'
if sorted(sinks().values()) == ['test-headset', 'test-speaker']:
    keys(AWAY, '+super', 'x', '-super', 'wait:400', 'at:2410,186', 'click', 'wait:400')
    keys(HEADSET, 'click'); check('the headset is chosen', output(), 'test-headset')
    inside('wpctl', 'set-volume', '@DEFAULT_AUDIO_SINK@', '0.3')
    keys(SPEAKER, 'click'); inside('wpctl', 'set-volume', '@DEFAULT_AUDIO_SINK@', '0.7'); check('and the speaker', (output(), volume()), ('test-speaker', 'Volume: 0.70'))
    keys(HEADSET, 'click'); check('each keeps its volume', (output(), volume()), ('test-headset', 'Volume: 0.30'))
    inside('pw-cli', 'destroy', next(id for id, name in sinks().items() if name == 'test-headset'))
    check('unplugged: the other one takes over', wait(lambda: 'test-speaker' == output()), True)
    keys('at:2150,222', 'click'); check('and the slider moves that one', 0.4 < float(volume().split()[1]) < 0.6, True); keys('esc', 'esc')
else: check('two outputs (this check unplugs one, start the test session again)', sorted(sinks().values()), ['test-headset', 'test-speaker'])

# ---- the media keys, by their numbers, with a program that plays
player = subprocess.Popen([tools / 'nest.sh', 'in', 'python3', tools / 'stand-in.py', 'player', 'tunes'], stdout=subprocess.PIPE, text=True); heard = []
threading.Thread(target=lambda: [heard.append(line.strip()) for line in player.stdout], daemon=True).start()
bound = {b['key'] for b in hypr('binds')}
for name, step in ('XF86AudioRaiseVolume', 'volumeup'), ('XF86AudioLowerVolume', 'volumedown'), ('XF86AudioMute', 'mute'):
    if name in bound: old, mark = volume(), len(lines(nest / 'told')); keys(step); check(f'{name} does something', volume() != old or 'noctalia msg volume' in ' '.join(lines(nest / 'told')[mark:]), True)
    else: print('     not bound here:', name)
for name, step, word in ('XF86AudioPlay', 'code:164', 'playpause'), ('XF86AudioNext', 'code:163', 'next'), ('XF86AudioPrev', 'code:165', 'previous'):
    if name in bound: heard.clear(); mark = len(lines(nest / 'told')); keys(step); check(f'{name} reaches the player', heard == [word] or 'noctalia msg media' in ' '.join(lines(nest / 'told')[mark:]), True)
    else: print('     not bound here:', name)

# ---- a Wi-Fi with a password: garden is the second in the list under the bar, the field stands below it
NET, BT = 'at:2114,22', 'at:2240,22'
mark = len(lines(system)); keys(AWAY, NET, 'click', 'wait:1200', 'at:2110,423', 'click', 'wait:300'); text('wrong password'); keys('enter')
check('a wrong password: it tried and says so', (since(mark, 'add'), wait(lambda: 'did not work' in said())), (['add with a password'], True))
text('right password'); keys('enter')     # the field has come back by itself: the network is a known one by now
check('the field is there again, and the right one joins', (since(mark, 'update'), wait(lambda: bool(since(mark, 'joined')))), (['update'], True)); time.sleep(1); picture().save(nest / 'joined.png'); keys('esc', 'esc')

# ---- pairing: the speaker under "new devices"
mark = len(lines(system)); keys(AWAY, BT, 'click', 'wait:500')
picture().save(nest / 'devices.png')
for y in range(340, 640, 24):
    keys(f'at:2200,{y}', 'click')
    if since(mark, 'pair'): break
check('a new device is paired, trusted and connected', [bool(since(mark, w)) for w in ('pair speaker', 'set Trusted', 'connect speaker')], [True] * 3); keys('esc', 'esc')

# ---- the tray
class Tray:
    def __init__(self):
        self.proc = subprocess.Popen([tools / 'nest.sh', 'in', 'python3', tools / 'stand-in.py', 'tray', 'Vault', 'pixels'], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
        self.got = []; threading.Thread(target=lambda: [self.got.append(line.strip()) for line in self.proc.stdout], daemon=True).start()
    def tell(self, word): self.proc.stdin.write(word + '\n'); self.proc.stdin.flush(); time.sleep(.6)
def place(tray):
    """Where the icon stands: what turns black and white with it, three times over."""
    mask = None
    for _ in range(3):
        tray.tell('black'); dark = picture().convert('L'); tray.tell('white'); light = picture().convert('L')
        turned = ImageChops.subtract(light, dark).point(lambda v: 255 * (v > 90)); mask = ImageChops.darker(mask, turned) if mask else turned
    return mask.getbbox()
def shade(box): return ImageStat.Stat(picture().convert('L').crop(box)).mean[0]
subprocess.Popen([tools / 'nest.sh', 'in', '/usr/bin/kitty', '--config', 'NONE', 'sleep', '3000'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)   # over an empty desktop ink keeps its bar away
for name in themes:
    theme(name); keys(AWAY); tray = Tray(); time.sleep(1); box = place(tray)
    told = lambda what: f'{name}: {what}'
    check(told('an icon of pixels only is shown'), box is not None and 8 <= box[2] - box[0] <= 40, True)
    if not box: tray.proc.terminate(); continue
    x, y = (box[0] + box[2]) // 2, (box[1] + box[3]) // 2; ICON = f'at:{x},{y}'
    keys(ICON, 'click', 'wait:50', 'click:middle'); check(told('click and middle click'), tray.got, ['activate', 'secondary'])
    keys(AWAY); before = picture(); keys(ICON, 'click:right', 'wait:500'); after = picture(); check(told('a right click opens the menu'), layer('popout'), True)
    menu = ImageChops.difference(before, after).crop((max(0, x - 500), 0, min(2560, x + 500), 1440)).convert('L').point(lambda v: 255 * (v > 24)).getbbox()
    after.crop((max(0, x - 500), max(0, y - 420), max(0, x - 500) + 1000, max(0, y - 420) + 840)).save(nest / f'tray-{name}.png')
    if menu:
        tray.got.clear(); middle = max(0, x - 500) + (menu[0] + menu[2]) // 2
        for row in range(menu[1] + 8, menu[3], 14):
            if abs(row - y) < 32: continue
            if not layer('popout'): keys(ICON, 'click:right', 'wait:300')     # that was beside it
            keys(f'at:{middle},{row}', 'click')
            if any('clicked' in c for c in tray.got): break
        check(told('its first entry works and closes it'), ([c for c in tray.got if 'clicked' in c], layer('popout')), (['menu 1 clicked'], False))
    keys('esc', AWAY); calm = picture().crop((box[0] - 30, box[1] - 12, box[2] + 30, box[3] + 12))
    tray.tell('NeedsAttention'); picture().crop((max(0, x - 500), max(0, y - 100), x + 500, y + 100)).save(nest / f'calls-{name}.png'); check(told('it calls: the bar shows it'), ImageChops.difference(calm, picture().crop((box[0] - 30, box[1] - 12, box[2] + 30, box[3] + 12))).getbbox() is not None, True)
    tray.tell('Passive'); check(told('passive: it is gone'), place(tray), None)
    tray.tell('Active'); check(told('and back'), bool(place(tray)), True); keys(AWAY); there = shade(box)
    keys(ICON, 'click:right', 'wait:300'); tray.proc.stdin.close(); subprocess.run(['pkill', '-f', f'{tools}/stand-in.py tray Vault']); time.sleep(1); gone = layer('popout'); keys('esc', AWAY)
    check(told('the program ends with its menu open: icon and menu go'), (abs(shade(box) - there) > 25, gone), (True, False))

pids = nestlib.shells(); check('one shell', len(pids), 1)
found = sorted({re.sub(r'\x1b\[\d*m', '', l).strip()[:200] for l in log.read_text(errors='replace').splitlines() if 'WARN' in l and re.search(r'TypeError|ReferenceError|Unable to assign', l)})
print(*found[:40], sep='\n')
subprocess.run(['pkill', '-f', f'{tools}/stand-in.py player tunes'])
sys.exit(nestlib.failed > 0)
