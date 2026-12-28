#!/usr/bin/env python3
"""Checks the theme host and the theme switcher, in a session of its own: check-themes.py <empty folder> [part...].
It starts a copy of this repository with two more themes, one of them broken, so nest.sh must not be up under this NEST name.
Pictures and the copy stay in the folder. Takes about twelve minutes, every face of the switcher gets the same checks, and
20 seconds more for each theme that is built. A part is a face (gaze, loop, onair, lineup, tryon, cards) or "rest", all that comes
after the faces: parts can run at the same time, each with a folder and a NEST name of its own.
Needs numpy for the film and pillow for a picture."""
import json, os, re, shutil, signal, socket, struct, subprocess, sys, threading, time, zlib
from pathlib import Path
from PIL import Image

if len(sys.argv) < 2: sys.exit(__doc__)
parts = sys.argv[2:]
here, out = Path(__file__).resolve().parent, Path(sys.argv[1]).resolve()
copy, home = out / 'copy', out / 'home'
data = home / '.local/share'
out.mkdir(parents=True, exist_ok=True)
if copy.exists(): sys.exit(f'{copy} is there already: give an empty folder')
shutil.copytree(here.parent, copy, symlinks=True, ignore=shutil.ignore_patterns('.git', '__pycache__'))
themes = copy / 'shell/themes'
# A service wins over a file of the same name in a theme, and that theme does not load.
clash = {p.name for p in (copy / 'shell/services').glob('*.qml')} & {p.name for p in themes.glob('*/*.qml')}
if clash: sys.exit(f'a service and a file of a theme have the same name: {clash}')
shutil.copytree(copy / 'tools/test-theme', themes / 'test')
shutil.copytree(copy / 'tools/test-theme', themes / 'broken')
# However many themes are built: at first only the main menu can be chosen, the others are coming. They have their turn at the end.
built = {f: f.read_text() for f in themes.glob('*/theme.json') if json.loads(f.read_text()).get('status') != 'coming' and f.parent.name not in ('menu', 'test', 'broken')}
for f, text in built.items(): f.write_text(json.dumps({**json.loads(text), 'status': 'coming'}))
about = json.loads((themes / 'test/theme.json').read_text())
# The test theme borrows a cursor and a greeting, so that there is something to mix.
for part in ('cursor', 'fetch'): shutil.copytree(themes / 'manga' / part, themes / 'test' / part)
about['parts'].update(cursor=['borrowed', 'the one of manga page'], fetch=['borrowed', 'the one of manga page'])
shutil.copytree(themes / 'menu/cursor', themes / 'test/cursor-other'); about['cursors'] = {'other': ['a second one', 'the one of the main menu']}
last = ':'.join(['menu', *list(json.loads((themes / 'menu/theme.json').read_text()).get('cursors', {}))[-1:]])     # one step back from its own is the last one of the main menu
(themes / 'test/theme.json').write_text(json.dumps(about))
# Every call for the programs outside the shell is written down.
apps = copy / 'tools/apps.py'
code = apps.read_text(); assert code.count('\nimport contextlib') == 1
apps.write_text(code.replace('\nimport contextlib', "\nimport os, sys\nopen(os.environ['XDG_STATE_HOME'] + '/apps.log', 'a').write(' '.join(sys.argv[1:]) + '\\n')\nimport contextlib", 1))
(themes / 'broken/theme.json').write_text(json.dumps({**about, 'id': 'broken', 'name': 'broken theme', 'order': 91}))
(themes / 'broken/Bar.qml').write_text('import QtQuick\nItem { required property var t; oops }\n')

# The ground behind the desktop is magenta, also after a theme has loaded the config again.
with open(copy / 'hypr/themes.lua', 'a') as f: f.write('hl.config({ misc = { background_color = "rgb(ff00ff)" } })\n')

def png(path, colour):
    path.parent.mkdir(parents=True, exist_ok=True)
    part = lambda kind, body: struct.pack('>I', len(body)) + kind + body + struct.pack('>I', zlib.crc32(kind + body))
    path.write_bytes(b'\x89PNG\r\n\x1a\n' + part(b'IHDR', struct.pack('>IIBBBBB', 64, 36, 8, 2, 0, 0, 0)) + part(b'IDAT', zlib.compress((b'\0' + bytes(colour) * 64) * 36)) + part(b'IEND', b''))
png(data / 'aryshell/test/one.png', (200, 40, 40)); png(data / 'aryshell/test/two.png', (40, 200, 40)); png(data / 'aryshell/menu/hero.png', (232, 230, 223))
os.environ['NEST_HOME'] = str(home)
sys.path.insert(0, str(copy / 'tools'))
import nestlib
from nestlib import check, focus, hypr, inside, keys, nest, tools

bin, state = str(copy / 'bin/aryshell'), nest / 'state/aryshell/state.json'
def ask(*what): return inside('qs', '-c', 'aryshell', 'ipc', 'call', *what)
def on(): return ask('shell', 'theme')
def face(): return json.loads(ask('switcher', 'state') or '{}')
def saved():
    try: return json.loads(state.read_text())
    except (OSError, ValueError): return {}
def wait(test, seconds=5):
    begin = time.time()
    while time.time() - begin < seconds:
        if test(): return time.time() - begin
        time.sleep(.02)
    return float('nan')
def to(theme):
    said = inside(bin, 'theme', theme)
    return wait(lambda: on() == theme)
def calls(): return (nest / 'state/apps.log').read_text().splitlines().count('apps follow') if (nest / 'state/apps.log').exists() else 0
def mouse(name): return [l.split()[-1] for l in (nest / 'told').read_text().splitlines() if ' set org.gnome.desktop.interface cursor-theme ' in l][-1:] == [f'rice-{name}']     # gsettings is a stand-in
# Pictures that are not there are part of this test, and those handlers are for other checks only.
def warnings(): return [l for l in inside('qs', '-c', 'aryshell', 'log').splitlines() if 'WARN' in l and '.qml' in l and not re.search(r'Cannot open.*\.(png|jpe?g|webp)|broken|registered for target (command|desktop)', l)]
def quiet(what): check(what, warnings()[:5], [])
def pid():
    for p in subprocess.run(['pgrep', '-x', 'qs|quickshell'], capture_output=True, text=True).stdout.split():
        try:
            if f'XDG_RUNTIME_DIR={nest}\0'.encode() in Path(f'/proc/{p}/environ').read_bytes() and b'aryshell' in Path(f'/proc/{p}/cmdline').read_bytes(): return p
        except OSError: pass
def layers(): return sorted(l['namespace'] for level in hypr('layers')['nest']['levels'].values() for l in level if l['namespace'].startswith('aryshell'))
EMPTY = ['aryshell-bar', 'aryshell-desktop', 'aryshell-edge', 'aryshell-edge']    # without a window, and each of them once
def windows(): return sorted([w['address'], w['at'], w['size'], w['workspace']['id'], w['floating'], w['fullscreen'], w['focusHistoryID']] for w in hypr('clients'))
# The window under the pointer has the focus for a moment when a screen of ours goes, so it may be the last but one after that.
def now(all): return [[*w[:-1], w[-1] == 0] for w in all]
def pixel(x, y): return inside('sh', '-c', f'grim -g "{x},{y} 1x1" -t ppm - | tail -c 3 | od -An -tx1').replace(' ', '')
def cost(what, most=300):
    time.sleep(3)
    said = subprocess.run([tools / 'bench.sh', pid(), '15'], capture_output=True, text=True).stdout
    cpu, memory = map(float, re.findall(r'(?:cpu|memory) ([\d.]+)', said))
    print(f'     {what}: {cpu} % of one core, {memory:.0f} MB')
    check(f'{what}: at most 1 % and {most} MB', cpu <= 1 and memory <= most, True)
    return memory

if nest.exists(): sys.exit(f'{nest} is up already')
subprocess.run([tools / 'nest.sh', 'up'], check=True, stdout=subprocess.DEVNULL)
try:
    # What Hyprland tells: which layers come, and whether anything happens to a window.
    seen = []
    def listen():
        s = socket.socket(socket.AF_UNIX); s.connect(str(next((nest / 'hypr').glob('*/.socket2.sock'))))
        for line in s.makefile(errors='replace'): seen.append(line.strip())
    threading.Thread(target=listen, daemon=True).start()
    calm = lambda: inside('hyprctl', '-q', 'dispatch', 'hl.dsp.event("aryshell busy 0")')    # a film counts as a shared screen

    # ---------- the host ----------
    check('it starts with the main menu', (on(), layers()), ('menu', EMPTY))
    listed = inside(bin, 'theme', 'list').splitlines()
    check('the list: every theme and the two of this test, the one that is on has a star', (len(listed), listed[0]), (len(list(themes.glob('*/theme.json'))), '* menu       main menu'))
    cost('idle, main menu')
    check('a theme that is not built is refused', ('is not a theme' in subprocess.run([tools / 'nest.sh', 'in', bin, 'theme', 'manga'], capture_output=True, text=True).stderr, saved()['theme']), (True, 'menu'))
    state.write_text(json.dumps({**saved(), 'theme': 'manga'})); time.sleep(.5); wait(lambda: saved().get('theme') == 'menu')
    check('also when the file says so', (on(), saved()['theme']), ('menu', 'menu'))
    took = to('test')
    check('another theme', (on(), layers(), pixel(1000, 900)), ('test', EMPTY, '101040'))
    keys('at:1002,302'); still = nest / 'cache/aryshell/stills/test@.jpg'
    wait(still.exists, 12)
    # Blue all over, the pointer would be white.
    check('the still of the desktop, without the pointer', still.exists() and max(Image.open(still).crop((990, 290, 1030, 330)).convert('RGB').getextrema()[0]) < 60, True)
    print(f'     from the command to the end of the change: {took * 1000:.0f} ms')
    config = lambda: keys('+super', 'x', '-super', 'wait:300')
    config(); check('config in a theme without one of its own: the main menu\'s, once', layers().count('aryshell-panel'), 1)
    inside(bin, 'light'); wait(on); time.sleep(.3); check('light and dark leave it open', layers().count('aryshell-panel'), 1)
    border = lambda: inside('hyprctl', 'getoption', 'general.col.active_border'); bright = border(); inside(bin, 'dark'); wait(on); time.sleep(.3)
    check('and the borders of the windows follow', ('1a1a1a' in bright, 'c6ff00' in border()), (True, True))
    to('menu'); time.sleep(.3); check('another theme closes it and leaves nothing behind', layers(), EMPTY)
    config(); check('and it opens again, once', layers().count('aryshell-panel'), 1); to('test'); time.sleep(.3); check('the other way too', layers(), EMPTY)
    inside(bin, 'theme', 'broken'); time.sleep(1)
    check('a broken theme: the one before stays, on the screen and in the file', (on(), saved()['theme'], layers(), pixel(1000, 900)), ('test', 'test', EMPTY, '101040'))
    inside(bin, 'light'); time.sleep(.4); check('light', pixel(1000, 900), 'e0e8ff')
    inside(bin, 'wallpaper', 'two'); time.sleep(.4); check('a wallpaper by name, at once', pixel(1000, 900), '28c828')
    inside(bin, 'wallpaper', '../menu/hero.png'); check('no picture from elsewhere', saved()['wallpaper'], {'test': 'two.png'})
    inside(bin, 'dark'); inside(bin, 'wallpaper', 'none'); time.sleep(.4); check('and none', pixel(1000, 900), '101040')
    to('menu'); inside(bin, 'mix', 'clock', 'test'); time.sleep(.6)
    check('a mix is kept with its theme', (saved()['mix'], on()), ({'menu': {'clock': 'test'}}, 'menu'))
    subprocess.run([tools / 'nest.sh', 'shot', out / 'mixed.png'])
    inside(bin, 'mix', 'clock', 'own'); check('and given back', saved()['mix'], {'menu': {}})

    # ---------- every face: windows ----------
    subprocess.run([tools / 'nest.sh', 'six'], stdout=subprocess.DEVNULL); time.sleep(1.5)
    focus('code'); inside('hyprctl', 'dispatch', 'hl.dsp.window.float()'); time.sleep(.5)
    inside(bin, 'apps', 'on')      # in the empty home of this session
    flip, call = ('+super', '+shift', 'grave', '-shift', '-super'), ('+super', 'grave', '-super', 'wait:200')   # nobody is faster than the first frame
    for name, page in {'gaze': 'Gaze', 'loop': 'Loop', 'onair': 'OnAir', 'lineup': 'LineUp', 'tryon': 'TryOn', 'cards': 'Cards'}.items():
        if parts and name not in parts: continue
        print(f'--- {name}')
        # The arrows go the way things lie in this face: to the next theme and back, to another wallpaper, to the large wallpapers, one of them back;
        # in the mix to the next part, to another theme for it, and for its light.
        after, ago, hung = ('down', 'up', 'left') if name == 'gaze' else ('right', 'left', 'up')
        deeper, ahead = 'w', 'left' if name in ('loop', 'onair') else 'up'
        part, less, more, lighter = ('right', 'down', 'up', 'down') if name == 'onair' else ('down', 'left', 'right', 'right')
        far = [after] * (len(built) - 9)      # from the eleventh theme, the last with a key of its own, to the one of this test
        state.write_text(json.dumps({'face': name})); time.sleep(.6); wait(on)
        focus('code'); time.sleep(.3); before = windows(); seen.clear()
        if name in ('gaze', 'loop', 'onair'):      # the others change as on air does
            film = subprocess.Popen([sys.executable, tools / 'frames.py', '36'], stdout=subprocess.PIPE, text=True); time.sleep(1)
            for i in range(20):
                # Half of them as cuts, because the film is a shared screen, and half with the change of this face.
                if i >= 10: calm()
                keys(*flip); wait(on, 3)
            for i in range(4):
                time.sleep(1); calm()      # the picture that a change takes and the film together count as a shared screen, which closes the switcher
                keys(*call, 'wait:300'); calm(); keys(*(('minus', *far) if i % 2 == 0 else ('1',)), 'enter'); wait(lambda: on() == ('test' if i % 2 == 0 else 'menu'))
            frames = [line.split()[1:] for line in film.communicate()[0].splitlines() if re.fullmatch(r'\d+ \d+ \d+', line)]
            check('24 switches, four of them from the switcher: the windows are the same, with place, size and focus', windows(), before)
            check('Hyprland says nothing about a window', [e for e in seen if e.split('>>')[0] in ('openwindow', 'closewindow', 'movewindow', 'changefloatingmode', 'fullscreen')], [])
            check('the change came fourteen times, and not while the screen was shared', sum(e == 'openlayer>>aryshell-change' for e in seen), 14)
            print(f'     {len(frames)} frames filmed')
            check('no frame shows the ground behind the desktop', (len(frames) > 200, sum(int(n) > 0 for n, _ in frames)), (True, 0))
            check('and none is empty', sum(int(n) < 100 for _, n in frames), 0)
            check('24 is an even number', on(), 'menu')

        focus('kitty'); inside('hyprctl', 'dispatch', 'hl.dsp.window.fullscreen()'); time.sleep(.6)
        before = windows(); seen.clear(); keys(*flip); wait(on, 3)
        check('over a fullscreen window: a cut, the window untouched', (on(), [e for e in seen if 'openlayer' in e and 'change' in e], windows()), ('test', [], before))
        inside('hyprctl', 'dispatch', 'hl.dsp.window.fullscreen()'); to('menu')
        # The pointer lies over another window than the one with the focus now.

        # ---------- the switcher ----------
        time.sleep(1); before = windows(); place = inside('hyprctl', 'cursorpos'); asked = calls()
        keys(*call)
        check('Super and the key left of 1 open it, on the theme that is on', ('aryshell-switcher' in layers(), face()['theme'], face()['level'], face()['face']), (True, 'menu', 'themes', name))
        time.sleep(.5); subprocess.run([tools / 'nest.sh', 'shot', out / f'{name}-themes.png'])
        keys('minus', *far, 'wait:300', hung, 'c', 'l'); d = face()['draft']
        check('an arrow, c and l: its wallpaper, its cursor, dark or light', (face()['level'], d['wallpaper'].get('test'), d['mix'].get('test'), d['look']), ('themes', 'two.png', {'cursor': 'test:other'}, 'light'))
        keys(hung, 'c', 'l', '1', ago, 'wait:200'); check('and round again; back from the first is the last', (face()['draft']['wallpaper'].get('test'), face()['draft']['mix'].get('test'), face()['draft']['look'], face()['theme'] != 'menu'), ('one.png', {}, 'dark', True))
        keys('1')
        keys(after, 'enter'); check('one that is coming cannot be chosen', (face()['open'], face()['theme'], face()['note'], on()), (True, 'manga', 'manga page is not built yet', 'menu'))
        keys('esc'); check('esc: gone, nothing changed, the windows, the focus and the pointer as before', (face()['open'], on(), windows(), inside('hyprctl', 'cursorpos')), (False, 'menu', before, place))
        keys(*call, 'minus', *far, deeper, ahead)
        check('its wallpapers', (face()['theme'], face()['level'], face()['picture']), ('test', 'pictures', 'two.png'))
        time.sleep(.5); subprocess.run([tools / 'nest.sh', 'shot', out / f'{name}-wallpapers.png'])
        keys('m', part, part, less, part, part, less, 'esc', 'esc'); time.sleep(.5)
        check('left with esc after changes: nothing is told to the programs outside, nothing is kept', (calls() - asked, mouse('menu'), saved().get('mix', {}), on()), (0, True, {}, 'menu'))
        keys(*call, 'minus', *far, deeper, ahead, 'enter'); wait(lambda: on() == 'test')
        check('enter: theme and picture together', (on(), saved()['wallpaper'].get('test'), face()['open'], windows()), ('test', 'two.png', False, before))
        time.sleep(2.5); check('and the programs outside follow', (calls() - asked, mouse('test'), os.readlink(data / 'aryshell/fetch').split('/')[-2]), (1, True, 'test'))
        keys(*call, 'm', part, part, less)
        check('mix: the clock of the main menu', face()['draft']['mix'].get('test'), {'clock': 'menu'})
        time.sleep(.5); subprocess.run([tools / 'nest.sh', 'shot', out / f'{name}-mix.png'])
        keys('backspace'); check('backspace: its own', face()['draft']['mix'].get('test'), {})
        keys(part, part, less, part, less, 'enter'); wait(on); time.sleep(2.5)
        check('mix: cursor and terminal of the main menu, also outside', (saved()['mix'].get('test'), mouse(last.replace(':', '-')), os.readlink(data / 'aryshell/fetch').split('/')[-2]), ({'cursor': last, 'fetch': 'menu'}, True, 'menu'))
        keys(*call, 'm', *[part] * 4, more, more, 'enter'); time.sleep(2.5); check('mix: the second cursor of a theme, also outside', (saved()['mix'].get('test'), mouse('test-other')), ({'cursor': 'test:other', 'fetch': 'menu'}, True))
        keys(*call, 'm', *[part] * 4, less, less, 'enter'); time.sleep(2.5); check('and back', (saved()['mix'].get('test'), mouse(last.replace(':', '-'))), ({'cursor': last, 'fetch': 'menu'}, True))
        keys(*call, 'm', '+shift', 'backspace', '-shift', part, part, less)
        keys(*[part] * 4, lighter, part, 'space', part, less)
        d = face()['draft']; check('light, a widget, less motion; nothing on the desktop yet', (d['look'], d['hidden'], d['motion'], saved()['look']), ('light', ['clock'], 'less', 'dark'))
        keys('s', 'n', 'i', 'g', 'h', 't', 'enter'); check('s keeps it under a name', [(m['name'], m['of'], m['mix']) for m in saved()['saved']], [('night', 'test', {'clock': 'menu'})])
        keys('esc'); time.sleep(.4); subprocess.run([tools / 'nest.sh', 'shot', out / f'{name}-kept.png'])
        keys('esc'); check('left without enter: the desktop is as it was', (saved()['look'], saved()['motion'], on()), ('dark', 'full', 'test'))
        keys(*call, 'f1', '1'); d = face()['draft']; keys('esc')
        check('a mix that was only looked at leaves nothing behind', (d['theme'], d['look'], d['hidden'], d['motion'], d['mix'].get('test')), ('menu', 'dark', [], 'full', {'cursor': last, 'fetch': 'menu'}))
        keys(*call, 'f1', 'enter'); wait(on)
        s = saved(); check('f1 and enter bring the mix back', (s['theme'], s['look'], s['hidden'], s['motion'], s['mix']['test']), ('test', 'light', ['clock'], 'less', {'clock': 'menu'}))
        keys(*call, 'f1', 'delete', 'esc'); check('delete forgets it', saved()['saved'], [])
        keys(*call, 't', 'wait:200'); page = face()['level'], face()['spot']; keys('space', '1', '2', 'wait:200'); check('t: which themes; the one that is on stays', (page, saved().get('off')), (('which', 'test'), ['menu', 'manga']))
        keys('esc', 'wait:200'); f = face(); check('back on the same theme, the others are passed by', (f['level'], f['theme'], {'menu', 'manga'} & set(f['mine'])), ('themes', 'test', set()))
        keys('t', 'a', 'esc', 'esc', 'wait:200'); check('a: all of them again', (saved()['off'], on()), ([], 'test'))
        if name == 'onair':
            keys(*call, 'at:2222,1280', 'drag:150'); half = face()['open'], on(); keys('1', 'at:2222,1280', 'drag:300'); wait(on)
            check('the lever: half way changes nothing, all the way is a cut', (*half, face()['open'], on(), now(windows())), (True, 'test', False, 'menu', now(before)))
            keys('at:1000,1000'); to('test'); before = windows()       # the focus followed the pointer
        keys(*call, '1', '+shift', 'enter', '-shift'); wait(on); check('shift and enter: a cut', on(), 'menu')
        seen.clear(); keys(*call, 'm', *[part] * 8, less, 'enter'); wait(on); took = to('test')
        check('motion none: a cut', (saved()['motion'], sum(e == 'openlayer>>aryshell-change' for e in seen)), ('none', 1)); to('menu')
        inside(bin, 'wallpaper'); time.sleep(.5); check('the command for the wallpapers opens them', (face()['open'], face()['level']), (True, 'pictures')); keys('esc')
        inside(bin, 'theme'); time.sleep(.5); check('and the one for the themes', face()['level'] if face()['open'] else '', 'themes'); keys('esc')
        check('the windows after all this', windows(), before)

    if parts and 'rest' not in parts:
        print('all good' if not nestlib.failed else f'{nestlib.failed} failed'); sys.exit(nestlib.failed > 0)

    # ---------- which face ----------
    print('---')
    state.write_text('{}'); time.sleep(.6); wait(on)
    keys(*call); first_face = face()['face']; keys('tab'); second = face()['face']; keys('esc', *call); third = face()['face']
    check('the face the theme asks for; tab shows another for this visit', (first_face, second, third), ('gaze', 'loop', 'gaze'))
    keys('tab', 'p', 'esc'); check('p keeps it', saved()['face'], 'loop')
    keys(*call, 'p', 'esc'); check('and gives it back', saved()['face'], 'follow')
    keys(*call, 'm', *['down'] * 6, 'right', 'right', 'enter'); wait(lambda: not face()['open']); wait(on); time.sleep(1)
    keys(*call, 'm', *['down'] * 6, *['left'] * (2 if saved()['look'] == 'dark' else 1), 'enter')
    check('only "by the sun" changed: kept, and the switcher goes', (saved()['sun'], face()['open']), (False, False)); inside(bin, 'dark'); wait(on)
    to('test'); keys(*call); check('another theme asks for another face', face()['face'], 'loop'); keys('esc'); to('menu')
    inside(bin, 'apps', 'off')
    quiet('no warning about our own files so far')

    # ---------- accidents ----------
    inside('sh', '-c', f"echo '{{ \"motion\": \"full\" }}' >{state}"); time.sleep(.5)
    old = pid(); inside(bin, 'theme', 'test'); time.sleep(.12); os.kill(int(old), signal.SIGKILL)
    wait(lambda: pid() not in (None, old) and on(), 8); time.sleep(.5)
    check('killed in the middle of a change: the file is whole and one theme is on', (saved().get('theme'), on(), layers()), ('test', 'test', ['aryshell-bar', 'aryshell-desktop']))
    inside(bin, 'shell', 'off'); state.write_text('{"theme": "broken"}'); inside(bin, 'shell', 'on')
    check('started with a broken theme: there is a bar', (ask('shell', 'ready'), 'aryshell-bar' in layers()), ('true', True))
    inside(bin, 'shell', 'off'); state.write_text('{"theme": 7, "mix": [], "saved": "x", '); inside(bin, 'shell', 'on')
    check('started with a file that makes no sense: the main menu', (on(), layers()), ('menu', ['aryshell-bar', 'aryshell-desktop']))

    # ---------- every theme that is built ----------
    for f, text in built.items(): f.write_text(text)
    names = sorted(f.parent.name for f in built)
    def fresh(theme): inside(bin, 'shell', 'off'); state.write_text(json.dumps({'theme': theme})); inside(bin, 'shell', 'on'); wait(on); inside('hyprctl', 'reload', 'config-only'); time.sleep(1)
    fresh('menu')
    # A workspace nobody looks at gets its new gaps when it is shown.
    focus('notes'); time.sleep(.5); focus('kitty'); time.sleep(.5); before = windows(); keyed = lambda: [w[0] for w in windows() if w[-1] == 0]
    for name in names:
        old = len(warnings()); to(name); time.sleep(1.5)
        check(f'{name} comes on, the focus stays, nothing complains', (on(), {'aryshell-bar', 'aryshell-desktop'} <= set(layers()), keyed(), inside('hyprctl', 'configerrors').replace('no errors', '').strip(), warnings()[old:][:5]),
            (name, True, [w[0] for w in before if w[-1] == 0], '', []))
    to('menu'); time.sleep(1.5); check('back at the main menu the windows are as they were', windows(), before)

    for c in ('brave-browser', 'kitty', 'code', 'mpv', 'notes', 'Bitwarden'): inside('hyprctl', 'dispatch', f'hl.dsp.window.close({{ window = "class:^({c})$" }})')
    # The jacket of obi is no higher than its strip while a window floats on the desktop, also a pinned one on another workspace.
    to('obi'); time.sleep(1); jacket = lambda: pixel(20, 1200) == 'c6ff00'; seen_jacket = [jacket()]
    inside('hyprctl', '-q', 'eval', 'hl.window_rule({ match = { class = "^pip$" }, float = true, pin = true, size = { 640, 360 }, move = { 1890, 1030 } })')
    inside('sh', '-c', 'setsid kitty --config NONE -o confirm_os_window_close=0 --class pip sleep 600 >/dev/null 2>&1 &'); time.sleep(2.5); seen_jacket.append(jacket())
    inside('hyprctl', '-q', 'dispatch', 'hl.dsp.focus({ workspace = 5 })'); time.sleep(1); seen_jacket.append(jacket())
    inside('hyprctl', 'dispatch', 'hl.dsp.window.close({ window = "class:^(pip)$" })'); time.sleep(1.5); seen_jacket.append(jacket())
    check('obi: the jacket folds for a floating window, and opens again', seen_jacket, [True, False, False, True])
    inside('hyprctl', '-q', 'dispatch', 'hl.dsp.focus({ workspace = 1 })'); to('menu')
    # Qt keeps some of what each theme needed once. A second round must not add to it.
    once = cost('idle after every theme once', 410)
    for name in names: to(name); time.sleep(1.5)
    to('menu')
    for i in range(20): to('test' if i % 2 == 0 else 'menu')
    check('a second round and 20 switches add at most 40 MB', cost('idle after every theme twice', 410) - once <= 40, True)
    # The pictures the switcher shows: one from before an update goes, and none is taken with something in front of the desktop.
    stills = still.parent; stills.mkdir(parents=True, exist_ok=True)
    for name in ('inari@duel.jpg', 'index@plate.jpg', 'obi'): (stills / f'{name}.jpg').write_bytes(b'kept')
    os.utime(stills / 'inari@duel.jpg.jpg', (1e9, 1e9)); fresh('menu')
    check('a still older than its theme goes, one that names no wallpaper too, a newer one stays', [p.name for p in sorted(stills.glob('[io]*.jpg'))], ['index@plate.jpg.jpg'])
    shot = stills / 'menu@hero.png.jpg'; wait(shot.exists, 12); time.sleep(.5); shot.write_bytes(b'kept')
    keys('+super', '+shift', 'x', '-shift', '-super', 'wait:600'); inside(bin, 'light'); wait(on); time.sleep(4)
    check('no still while the dashboard is open', ('aryshell-dashboard' in layers(), shot.read_bytes() == b'kept'), (True, True))
    keys('esc'); wait(lambda: shot.read_bytes() != b'kept', 12)
    check('and one as soon as it is closed', shot.read_bytes() != b'kept', True); inside(bin, 'dark'); wait(on)
    for name in names: fresh(name); cost(f'idle, {name}')
    quiet('no warning about our own files in the log')
finally:
    subprocess.run([tools / 'nest.sh', 'down'], stdout=subprocess.DEVNULL)
print('all good' if not nestlib.failed else f'{nestlib.failed} failed')
sys.exit(nestlib.failed > 0)
