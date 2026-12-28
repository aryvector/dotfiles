#!/usr/bin/env python3
"""No text leaves its frame, in any theme. nest.sh up with NEST_HOME=<empty folder>, then this: check-fit.py [folder/] [theme...]
Everything that shows words of somebody else gets long and awkward ones: songs, windows, workspaces, tasks, notifications,
networks, devices, files, the town, the user. Then each screen of each theme is opened and fit.qml, a helper that is only in the
copy of the shell made here, measures what is painted: words that are wider than their place, that leave the frame they stand
in, also a leaning one, that are cut off hard or run into others. "manga:light" is a theme in light. With a folder (it ends in /)
a picture of every screen goes there, because a measure does not see everything. About a minute for each theme.

It locks nothing: Lock.qml is drawn in a plain window, without a field and without the login."""
import json, os, re, shutil, subprocess, sys, time
from pathlib import Path
import nestlib
from nestlib import check, hypr, inside, keys, nest, tools

repo = tools.parent; ary = str(repo / 'bin/aryshell'); home = Path(os.environ['NEST_HOME'])
folder = next((Path(word) for word in sys.argv[1:] if word.endswith('/')), None)
themes = [word for word in sys.argv[1:] if not word.endswith('/')] or sorted(p.parent.name for p in (repo / 'shell/themes').glob('*/theme.json') if '"coming"' not in p.read_text())

WORDS = '10 Games Like Persona To Play Next Before The Long Winter Is Over And The Snow Has Melted'
ONE = 'Donaudampfschifffahrtselektrizitätenhauptbetriebswerkbauunterbeamtengesellschaft'
JAPANESE = '吾輩は猫である。名前はまだ無い。どこで生れたかとんと見当がつかぬ。何でも薄暗いじめじめした所で泣いていた事だけは記憶している'
EMOJI = '🎧🎮 the 👩‍👩‍👧‍👦 mix 🌧️🌧️🌧️ for a very long night 🚂✨ and the morning after 🥐☕'
# Songs also of the length where a theme may still try to show all of it.
SONGS = {'song': WORDS[:34], 'word': ONE[:30], 'kanji': JAPANESE[:20]}
KINDS = {'words': WORDS, 'one': ONE, 'japanese': JAPANESE, 'emoji': EMOJI}
USER = 'maximiliana.hohenberg'

def start(*cmd, **more): return subprocess.Popen([tools / 'nest.sh', 'in', 'setsid', *map(str, cmd)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, text=True, **more)
def wait(test, seconds=6):
    end = time.time() + seconds
    while not (got := test()) and time.time() < end: time.sleep(.05)
    return got
def fit(*words): return inside('qs', '-c', 'aryshell', 'ipc', 'call', 'fit', *map(str, words))
def event(what): inside('hyprctl', '-q', 'dispatch', f'hl.dsp.event("aryshell {what}")')
def workspace(where): inside('hyprctl', '-q', 'dispatch', f'hl.dsp.focus({{ workspace = "{where}" }})')

# ---------- a copy of the shell with the helper in it, a clock that stands at the longest date, and a long user name
copy = nest / 'fit'; shutil.copytree(repo / 'shell', copy / 'shell')
for name in 'bin', 'tools', 'hypr': (copy / name).symlink_to(repo / name)
CLOCK = 'import QtQuick\nQtObject { property int precision; property bool enabled; property date date: new Date(2026, 8, 30, 22, 58, 38); property int hours: 22; property int minutes: 58; property int seconds: 38 }\n'
for file in (copy / 'shell').rglob('*.qml'):
    text = file.read_text(); new = text.replace('SystemClock {', 'FitClock {').replace('Quickshell.env("USER")', f'"{USER}"')
    # Its windows cannot be found from outside, so each tells the helper about itself.
    new = re.sub(r'^(\s*(?:Panel|Popup|Floating)Window \{\n\s*id: (\w+)\n)', r'\1    readonly property QtObject fit: QtObject { Component.onCompleted: FitList.windows = [...FitList.windows, \2] }\n', new, flags=re.M)
    if 'FitList' in new and 'import qs.services' not in new: new = new.replace('import Quickshell\n', 'import Quickshell\nimport qs.services\n', 1)
    if new == text: continue
    file.write_text(new)
    if 'FitClock {' in new: (file.parent / 'FitClock.qml').write_text(CLOCK)
(copy / 'shell/services/FitList.qml').write_text('pragma Singleton\nimport QtQuick\nQtObject { property var windows: [] }\n')
(copy / 'shell/services/Fit.qml').write_text((tools / 'fit.qml').read_text())
root = copy / 'shell/shell.qml'; text = root.read_text(); assert text.count('ShellRoot {') == 1
root.write_text(text.replace('ShellRoot {', 'ShellRoot {\n    Fit {}', 1))
link = nest / 'config/quickshell/aryshell'; link.unlink(); link.symlink_to(copy / 'shell')

# ---------- the words
data = home / '.local/share/aryshell'; data.mkdir(parents=True, exist_ok=True)
for pictures in (repo / 'wallpapers/others').iterdir():
    if pictures.is_dir() and not (data / pictures.name).exists(): (data / pictures.name).symlink_to(pictures)
(data / 'todo.txt').write_text(f'2026-09-30 23:55 {WORDS}\n2026-10-01 09:30 {ONE}\n2026-10-07 {JAPANESE}\n2026-09-29 18:00 {EMOJI}\n{WORDS}\n{ONE}\nx {WORDS}\nx {JAPANESE}\n')
for name in f'summer {WORDS}.txt', f'summer-{ONE}.txt', f'summer {JAPANESE[:40]}.txt', f'summer {EMOJI[:30]}.txt':
    (home / 'Documents' / WORDS).mkdir(parents=True, exist_ok=True); (home / 'Documents' / WORDS / name).write_text('')
for name in WORDS, ONE: (home / 'projects' / name / '.git').mkdir(parents=True, exist_ok=True)
steam = home / '.local/share/Steam/steamapps'; steam.mkdir(parents=True, exist_ok=True); (steam / 'libraryfolders.vdf').write_text('"libraryfolders" { }')
for i, name in enumerate(KINDS.values()): (steam / f'appmanifest_{i + 1}.acf').write_text(f'"AppState"\n{{\n"appid" "{i + 1}"\n"name" "{name}"\n"lastplayed" "1600000000"\n}}\n')
state = nest / 'state/aryshell'; chosen = state / 'state.json'
chosen.write_text(json.dumps((json.loads(chosen.read_text()) if chosen.exists() else {}) | {'hours': '12', 'motion': 'none'}))
(state / 'place').write_text('51.5 -0.1\nLlanfairpwllgwyngyllgogerychwyrndrobwllllantysiliogogogoch\n')
curl = nest / 'bin/curl'; said = curl.read_text()
curl.write_text(said.replace('"temperature_2m":3.2,"weather_code":1', '"temperature_2m":-12.6,"weather_code":86').replace('[4.1,6.2,3.3]', '[-14.1,-16.2,-13.3]').replace('[1,61,71]', '[86,2,86]')
                .replace('- 1)).4"', '- 15)).4"').replace('sky,$((${h#0} % 4))"', 'sky,$((${h#0} % 2 * 84 + 2))"').replace('one=$(date +%F) two=$(date -d tomorrow +%F) three=$(date -d \'2 days\' +%F)', 'one=2026-09-30 two=2026-10-01 three=2026-10-02'))
(nest / 'vpn').write_text('{"state":"connected","details":{"location":{"hostname":"gb-mnc-wg-001"}}}\n')
updates = nest / 'bin/checkupdates'; updates.write_text('#!/bin/sh\nfor i in 1 2 3 4 5 6; do echo "lib32-gst-plugins-bad-libs-with-everything-$i 1:1.26.10.r999.gabcdef-12 -> 1:1.28.10.r999.gabcdef-14"; done\n')
(nest / 'bright').write_text('100\n')
lines = [f'[{s // 60:02}:{s % 60:02}.00] {list(KINDS.values())[s % 4]}' for s in range(100, 276)]
(nest / 'words').write_text(json.dumps([{'duration': 276, 'syncedLyrics': '\n'.join(lines)}]))
# The invented machine, with long names for its networks and devices.
machine = (tools / 'stand-in.py').read_text()
for old, new in (("('attic', ", f"({'The Neighbours In The Attic 5GHz'!r}, "), ("b'attic'", "b'The Neighbours In The Attic 5GHz'"), ("id='attic'", "id='The Neighbours In The Attic 5GHz'"), ("('garden <b>shed</b>', ", "('Schwarzwaldbahnhofsvorstehernetz', "),
                 ("('cafe', ", "('喫茶店の無線ネットワーク', "), ("'headphones'", "'WH-1000XM5 noise cancelling headphones of the living room'"), ("'gamepad'", "'Drahtlosmehrkanalkopfhörerverstärkeranlage'"), ("'speaker <b>x</b>'", "'居間の大きなスピーカー 🎧 and the small one'"), (', True, 70)', ', True, 100)')):
    assert old in machine, old; machine = machine.replace(old, new)
(nest / 'fit/machine.py').write_text(machine)
os.kill(int((nest / 'system.pid').read_text()), 15)
time.sleep(.3); start('python3', copy / 'machine.py', 'system')
for name, kind in ('Focusrite Scarlett 18i20 USB Analogue Surround 7.1 Output', 'Audio/Sink'), ('Blue Snowball iCE Condenser Microphone Mono Input Of The Desk', 'Audio/Source'):
    inside('pw-cli', 'create-node', 'adapter', f'{{ factory.name=support.null-audio-sink node.name="{name[:9]}" node.description="{name}" media.class={kind} object.linger=true audio.position=[ FL FR ] }}')
for name in 'Focusrite', 'Blue Snow':
    ident = next((n['id'] for n in json.loads(inside('pw-dump') or '[]') if n.get('info', {}).get('props', {}).get('node.name') == name), None)
    if ident: inside('wpctl', 'set-default', str(ident))
inside('wpctl', 'set-volume', '@DEFAULT_AUDIO_SINK@', '1.0')
battery = start('python3', tools / 'stand-in.py', 'battery', stdin=subprocess.PIPE); time.sleep(.3); battery.stdin.write('100 discharging 719\n'); battery.stdin.flush()
for title in WORDS, ONE: start('python3', tools / 'stand-in.py', 'tray', title, stdin=subprocess.PIPE)
polkit = start('python3', tools / 'stand-in.py', 'polkit', stdin=subprocess.PIPE)
player = start('python3', tools / 'stand-in.py', 'player', 'tunes', stdin=subprocess.PIPE)
def song(kind):
    text = (KINDS | SONGS)[kind]
    player.stdin.write(json.dumps({'xesam:title': text, 'xesam:artist': [text + ' and the others'], 'xesam:album': 'Album ' + text, 'name': 'The Player Of ' + text}) + '\n'); player.stdin.flush(); time.sleep(.3)

inside(ary, 'shell', 'on')
if not wait(lambda: fit('look', 'false').startswith('[')): sys.exit('the helper does not answer:\n' + '\n'.join((nest / 'aryshell/log').read_text().splitlines()[-15:]))
def window(where, title, app): workspace(where); time.sleep(.2); start('kitty', '--config', 'NONE', '-o', 'confirm_os_window_close=0', '-o', 'cursor_blink_interval=0', '--class', app, '--title', title, 'sleep', '3600'); time.sleep(.6)
window('name:the photographs of the long summer', JAPANESE, 'org.example.PhotographOrganiserProfessional')
window('2', EMOJI, 'mpv'); window('2', ONE, 'org.example.' + ONE)
window('1', ONE, 'code'); window('1', JAPANESE, 'org.example.PhotographOrganiserProfessional'); window('1', WORDS, 'kitty')
for text in KINDS.values(): subprocess.run([tools / 'nest.sh', 'in', 'wl-copy', '--type', 'text/plain;charset=utf-8'], input=text + '\n' + text, text=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL); time.sleep(.15)
def note(kind): start('notify-send', '-a', 'The Organiser Of ' + kind, '-A', 'open=Open the photographs', '-A', 'later=Remind me tomorrow', '-A', 'never=Never show it again', '-t', '20000', KINDS[kind], KINDS[kind] + ' ' + KINDS[kind] + '\n' + KINDS[kind])

# ---------- looking
found = {}
def look(theme, scene):
    said = json.loads(fit('look', 'false') or '[]')
    if folder: folder.mkdir(parents=True, exist_ok=True); subprocess.run([tools / 'nest.sh', 'shot', folder / f'{theme.replace(":", "-")}-{scene}.png'], capture_output=True)
    if scene.startswith(('dashboard', 'config', 'question')) and not (open := fit('open')).startswith(('dashboard', 'config')): check(f'{theme}: {scene} is open', open, 'yes')
    fresh = 0
    for one in said:
        if scene.startswith('question') and one['what'] == 'goes under something': continue       # the question lies over the sheet
        if 'party' in (one['text'], one['more']): continue       # the shade of a word behind the switcher of menu
        key = theme, one['what'], one['where'], one['more'][:20], one['at'][0] // 40, one['at'][1] // 8
        if key in found: continue
        found[key] = one; fresh += 1
        print(f"     {scene}: {one['what']} by {one['by']} px at {one['at'][0]},{one['at'][1]}: {one['where']}: {one['text']!r} {one['more']}", flush=True)
    check(f'{theme}: {scene}', fresh, 0)

for name in themes:
    theme, _, light = name.partition(':'); began = time.time()
    inside(ary, 'light' if light else 'dark'); inside(ary, 'theme', theme); keys('at:1280,900', 'wait:1500')
    if not wait(lambda: fit('theme') == theme, 4): inside(ary, 'theme', theme); check(f'{theme}: is on', wait(lambda: fit('theme') == theme, 6), True)
    fit('full'); song('words'); workspace('1'); time.sleep(.6); look(name, 'windows')
    count = int(fit('popout', 99) or 0)
    for n in range(count): fit('popout', n); time.sleep(.5); look(name, f'popout-{n}')
    fit('popout', 99); time.sleep(.3)
    event('open'); time.sleep(.7); look(name, 'switcher'); event('team 1'); time.sleep(.5); look(name, 'switcher-2'); event('leave'); time.sleep(.4)
    for kind in 'words', 'one', 'japanese': note(kind); time.sleep(.15)
    time.sleep(.6); look(name, 'notices')
    keys('at:1280,900'); inside('wpctl', 'set-volume', '@DEFAULT_AUDIO_SINK@', '0.98'); time.sleep(.2); inside('wpctl', 'set-volume', '@DEFAULT_AUDIO_SINK@', '1.0'); time.sleep(.35); look(name, 'volume')
    fit('clear')
    event('command'); time.sleep(.9); look(name, 'launcher')
    for tab in 'apps', 'play', 'clipboard', 'keys', 'projects', 'actions': fit('command', tab); time.sleep(.4); look(name, 'launcher-' + tab)
    fit('command', 'all'); keys(*'summer', 'wait:700'); look(name, 'launcher-search'); fit('said'); time.sleep(.3); look(name, 'said'); keys('esc', 'esc')
    fit('sheet', 'config'); time.sleep(1); look(name, 'config')
    # A theme has its own names for the lists of its panel, so they are taken from the panel itself.
    panel = (repo / 'shell/themes' / theme / 'Panel.qml').read_text()
    for n, words in enumerate((('Networks', 'network'), ('Devices', 'bluetooth'), ('Outputs', 'Mixer', 'sound'), ('Pending', 'updates'))):
        drawer = next((word for word in words if f'"{word}"' in panel), '')
        fit('drawer', drawer); time.sleep(.5); check(f'{name}: the panel has {words}', bool(drawer), True); look(name, f'config-{n}')
    fit('sheet', 'config'); time.sleep(.2); fit('sheet', 'config'); time.sleep(.5)
    for what in 'vpn', 'poweroff': fit('question', what); time.sleep(.4); look(name, 'question-' + what)
    fit('question', ''); fit('sheet', 'config'); time.sleep(.2)
    fit('sheet', 'dashboard'); time.sleep(1)
    for n in range(int(fit('page', 0) or 1)):
        fit('page', n); fit('full'); time.sleep(.7); look(name, f'dashboard-{n}')
        for kind in (*SONGS, *KINDS) if n in (0, 2) else (): song(kind); time.sleep(.2); look(name, f'dashboard-{n}-{kind}')
    fit('sheet', 'dashboard'); time.sleep(.2)
    workspace('3'); time.sleep(.8); fit('full')
    for kind in *SONGS, *KINDS: song(kind); time.sleep(.4); look(name, 'desktop-' + kind)
    fit('edges', 'true'); time.sleep(.5); look(name, 'edges'); fit('edges', 'false')
    polkit.stdin.write('Authentication is needed to run /usr/bin/pacman as the super user, to install lib32-gst-plugins-bad-libs and ' + ONE + '\n'); polkit.stdin.flush(); time.sleep(.9); look(name, 'password'); keys('esc', 'wait:300')
    fit('lock', theme, 'false'); time.sleep(.8); look(name, 'lock'); fit('lock', theme, 'true'); time.sleep(.8); look(name, 'login'); fit('lock', '', 'false')
    inside(ary, 'theme'); time.sleep(1.2); look(name, 'themes'); keys('esc', 'wait:300')
    inside(ary, 'settings'); time.sleep(1); look(name, 'settings'); keys('esc', 'wait:200')
    print(f'     {name}: {time.time() - began:.0f} s', flush=True)

known = 'Qt 6.1', 'Handler was registered', 'UPower', 'polkit', 'InterfaceFlags', 'qt.svg', 'host portal', 'hero.png', 'panel.png'
for line in (nest / 'aryshell/log').read_text().splitlines():
    if ('WARN' in line or 'ERROR' in line) and not any(k in line for k in known): print('     log:', line[:300])
print(f'\n{nestlib.failed} failed' if nestlib.failed else '\nall right'); sys.exit(bool(nestlib.failed))
