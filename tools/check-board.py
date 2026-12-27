#!/usr/bin/env python3
"""Checks what every dashboard shares (services/Board.qml and what it reads): NEST_HOME=<empty folder below /tmp> nest.sh up, then
this with the same NEST_HOME. It draws a dashboard of its own, so it holds for a theme that is not built yet."""
import datetime, json, os, re, shutil, subprocess, sys, time
from pathlib import Path
from PIL import Image
import nestlib
from nestlib import check, inside, keys, nest, tools

home = Path(os.environ.get('NEST_HOME') or sys.exit('set NEST_HOME to the folder nest.sh up was given')).resolve()
if not str(home).startswith('/tmp/'): sys.exit('NEST_HOME must be below /tmp')
copy, data = home / 'copy', home / '.local/share'; ary, shell = copy / 'bin/aryshell', copy / 'shell'
todo, note, shots = data / 'aryshell/todo.txt', data / 'aryshell/note.txt', home / 'Pictures/screenshots'
WINDOW = '''import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
Scope {
    id: root
    required property var t
    required property var bar
    LazyLoader {
        active: Busy.sheet === "dashboard"
        PanelWindow {
            id: window
            readonly property var desk: board
            screen: root.bar.screen
            anchors { top: true; bottom: true; left: true; right: true }
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            WlrLayershell.namespace: "aryshell-dashboard"
            component Field: Item {
                property alias what: field.what
                width: 900; height: 40
                visible: board.typing === what
                BoardField { id: field; board: window.desk; anchors.fill: parent; font.pixelSize: 30 }
            }
            FocusScope {
                anchors.fill: parent
                focus: true
                Keys.onPressed: event => board.key(event)
                Board { id: board; onLeave: Busy.sheet = "" }
                Field { what: "new" }
                Loader { y: 50; active: board.typing === "edit"; sourceComponent: Field { what: "edit" } }
                Field { what: "day"; y: 100 }
                BoardText { board: window.desk; y: 200; width: 900; height: 400; font.pixelSize: 30 }
            }
        }
    }
}
'''
def wait(test, seconds=5):
    end = time.time() + seconds
    while not (got := test()) and time.time() < end: time.sleep(.1)
    return got
def state():
    said = inside('qs', '-c', 'aryshell', 'ipc', 'call', 'board', 'state')
    if not said.startswith('{'): print(said, (nest / 'aryshell/log').read_text()[-3000:], sep='\n'); sys.exit('no board')
    return json.loads(said)
def see(*names): now = state(); return tuple(now.get(n) for n in names)
def there(): return 'aryshell-dashboard' in inside('hyprctl', 'layers')
def lines(file): return file.read_text().splitlines() if file.exists() else []
def words(text): return [{' ': 'space', '-': 'minus'}.get(c, c) for c in text]
def toggle(): inside('hyprctl', 'dispatch', 'hl.dsp.event("aryshell dashboard")'); time.sleep(.6)

# A copy of this tree with one theme more. The tree itself stays as it is.
shutil.copytree(tools.resolve().parent, copy, symlinks=True, ignore=shutil.ignore_patterns('.git', '__pycache__')); shutil.copytree(tools / 'test-theme', shell / 'themes/test'); (shell / 'themes/test/Sheets.qml').write_text(WINDOW)
link = nest / 'config/quickshell/aryshell'; link.unlink(); link.symlink_to(shell)
shots.mkdir(parents=True); todo.parent.mkdir(parents=True, exist_ok=True)
for i, name in enumerate(('old', 'middle', 'a b#1%')):
    Image.new('RGB', (64, 36), (80 * i, 0, 0)).save(shots / f'{name}.png'); os.utime(shots / f'{name}.png', (1.7e9 + i * 9e4,) * 2)
hour = datetime.datetime.now() + datetime.timedelta(hours=3); (nest / 'rain').write_text(f'{hour:%H}'); (nest / 'state/aryshell/place').write_text('51.5 -0.1\nLondon\n')
inside(ary, 'shell', 'off'); time.sleep(.5); inside(ary, 'shell', 'on'); time.sleep(2); inside(ary, 'theme', 'test'); time.sleep(1.5)
toggle(); check('it opens', there(), True)

# ---- the to-do list and its field
today = datetime.date.today(); tomorrow = today + datetime.timedelta(days=1)
keys('t', *words('tomorrow call mum')); check('t opens the field, letters are text', see('part', 'typing', 'draft'), ('t', 'new', 'tomorrow call mum'))
now = state(); check('what it was read as, and its day in the month', (str(tomorrow.day) in now['meaning'], now['marked']), (True, [str(tomorrow)]))
keys('enter', *words('eggs'), 'enter'); check('enter keeps it, the field stays for the next', (see('typing', 'draft'), len(lines(todo))), (('new', ''), 2))
keys('down'); check('down goes to the list', see('typing', 'at'), ('', 0))
keys('space'); check('space ticks it', sum(l.startswith('x ') for l in lines(todo)), 1)
check('and it goes to the end', state()['tasks'][-1].startswith('x '), True)
keys('up'); check('up from the first line: a new one', state()['typing'], 'new'); keys('esc'); check('esc leaves only the field', (state()['typing'], there()), ('', True))
keys('enter', *words(' milk'), 'enter'); check('enter changes the words', any('eggs milk' in l for l in lines(todo)), True)
keys('f'); check('f: a focus for this line', state()['focus'], [True, 'eggs milk']); keys('f'); check('f again starts no second one', state()['focus'][1], 'eggs milk')
keys('d', 'f'); check('f outside the list holds the focus', (state()['part'], state()['focus'][0]), ('f', False))
keys('tab', 'tab'); check('tab goes round', state()['part'], 'n')
keys('t', 'esc', 'delete'); check('delete takes the line away', any('eggs milk' in l for l in lines(todo)), False); check('and its focus', state()['focus'][1], '')

# ---- the days
keys('d', 'right', 'down'); there8 = today + datetime.timedelta(days=8); check('arrows: a day and a week on', state()['day'], str(there8))
keys('enter', *words('dentist'), 'enter'); check('enter writes a line for that day', [str(there8) in l and 'dentist' in l for l in lines(todo) if 'dentist' in l], [True])
length = (datetime.date(there8.year + there8.month // 12, there8.month % 12 + 1, 1) - datetime.timedelta(days=1)).day
check('the month has all its days, from monday', see('month', 'first'), (length, 1))

# ---- the note
keys('n', *words('for me 1'), 'esc'); check('the note is kept', (lines(note), see('typing', 'kept')), (['for me 1'], ('', True)))
note.write_text('from an editor\n'); check('what an editor wrote is shown', bool(wait(lambda: state()['note'] == 'from an editor')), True)
keys('n', 'x', 'wait:1000'); check('it goes on at the end and is kept while typed', lines(note), ['from an editorx']); keys('esc')

# ---- the screenshots
keys('s'); check('the newest first', [Path(p).name for p in state()['shots']], ['a b#1%.png', 'middle.png', 'old.png'])
keys('enter', 'wait:300'); check('enter copies it', inside('wl-paste', '--list-types').split(), ['image/png'])
keys('right', 'delete'); check('delete: into the wastebasket', (bool(wait(lambda: len(state()['shots']) == 2)), (data / 'Trash/files/middle.png').exists()), (True, True))
keys('left', 'e', 'wait:900'); layers = inside('hyprctl', 'layers'); check('e draws on it', ('aryshell-draw' in layers, there()), (True, False)); keys('esc'); toggle()

# ---- the loudness and the switches
keys('v', *['left'] * 3); loud = state()['voices'][0][1]; keys('right', 'right'); check('arrows change it by five', state()['voices'][0][1] - loud, 10)
keys('m'); check('m: silent', state()['voices'][0][2], True); keys('m')
quiet = dict((s[0], s[2]) for s in state()['switches'])['quiet']; keys('4'); check('4: quiet', dict((s[0], s[2]) for s in state()['switches'])['quiet'], not quiet); keys('4')
check('disks, the one of the system first', state()['disks'][:1], ['system'])
check('rain', state()['rain'], f'rain from {hour:%H}, dry again at {hour + datetime.timedelta(hours=1):%H}')

# ---- the programs. Processes of the real machine are on this list too: nothing is answered before the name is the one of this test.
work = home / 'burner27.py'; work.write_text('''import os, signal, sys
if sys.argv[1] == "stubborn": signal.signal(signal.SIGTERM, signal.SIG_IGN)
for _ in range(5):
    if not os.fork(): break
while True: pass
''')
def burn(how): p = subprocess.Popen([sys.executable, work, how], start_new_session=True); wait(lambda: 'burner27' in [x['name'] for x in state()['programs']], 15); return p
def ask():
    for _ in range(5):
        names = [x['name'] for x in state()['programs']]
        if 'burner27' not in names: return False
        keys('u', 'p', *['down'] * names.index('burner27'), 'x')
        if state()['asked'] == 'burner27': return True
        keys('esc')
        if not there(): toggle()
    return False
def left(p): return [q for q in subprocess.run(['pgrep', '-s', str(p.pid)], capture_output=True, text=True).stdout.split() if Path(f'/proc/{q}/stat').read_text().split()[2] != 'Z']
for how in ('gentle', 'stubborn'):
    p = burn(how)
    try:
        if not ask(): check(f'{how}: on the list and asked about', False, True); continue
        check(f'{how}: it asks, and says no first', see('asked', 'sure', 'hard'), ('burner27', False, False)); keys('enter'); check('enter alone stops nothing', len(left(p)), 6)
        if ask(): keys('tab', 'enter')
        gone = bool(wait(lambda: not left(p), 3)); check(f'{how}: ' + ('yes ends all of it' if how == 'gentle' else 'it stays'), gone, how == 'gentle')
        if how == 'stubborn':
            time.sleep(8); check('the second question says so', (ask(), state()['hard']), (True, True))
            if state()['asked'] == 'burner27': keys('tab', 'enter')
            check('and that yes ends it', bool(wait(lambda: not left(p), 5)), True)
    finally:
        try: os.killpg(p.pid, 9)
        except ProcessLookupError: pass
        p.wait()

keys('esc'); wait(lambda: not there()); check('esc closes', there(), False)
reader = f'XDG_RUNTIME_DIR={nest}\0'.encode()
def readers():
    found = []
    for q in subprocess.run(['pgrep', '-f', 'services/busiest.py'], capture_output=True, text=True).stdout.split():
        try: found += [q] * (reader in Path(f'/proc/{q}/environ').read_bytes())
        except OSError: pass
    return found
check('closed, nothing reads', bool(wait(lambda: not readers(), 4)), True)
note.chmod(0); toggle(); keys('n', 'q', 'wait:1000'); note.chmod(0o600); check('a note that cannot be read is not written over', lines(note), ['from an editorx']); keys('esc', 'esc')
log = (nest / 'aryshell/log').read_text() if (nest / 'aryshell/log').exists() else ''
check('no errors of it in the log', re.findall(r'.*(?:WARN|ERROR).*(?:Board|Busiest|Memo|Shots|Weather|Pomodoro|Stats|Updates|Sheets)\w*\.qml.*', log), [])
sys.exit(bool(nestlib.failed))
