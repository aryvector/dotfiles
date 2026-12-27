"""The words of the song, the recording and the text from the screen, and what the services know: the to-do list, notifications,
volume, clipboard, timer, battery, songs and sounds. Nothing reaches the internet: the words, the recorder and the reader are
made up. Usage: export NEST=... NEST_HOME=<empty folder>; tools/nest.sh up; python3 tools/check-extras.py"""
import datetime, json, os, re, subprocess, sys, time
from pathlib import Path
from nestlib import check, inside, keys, nest, tools

ary = tools / '../bin/aryshell'
def extras(): return json.loads(inside('qs', '-c', 'aryshell', 'ipc', 'call', 'shell', 'extras') or '{}')
def wait(test, seconds=6):
    end = time.time() + seconds
    while time.time() < end:
        if test(): return True
        time.sleep(.05)
    return False
def start(*cmd): return subprocess.Popen([tools / 'nest.sh', 'in', *map(str, cmd)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
def asked(): return [line for line in (nest / 'told').read_text().splitlines() if 'lrclib' in line]
def words(): return extras()['words']
def call(*words): return inside('qs', '-c', 'aryshell', 'ipc', 'call', 'shell', *words)
def ask(service, name, *words): return json.loads(call('ask', service, name, '|'.join(words)) or 'null')
def entries(of): return json.loads(call('entries', of) or '[]')
def shell(): inside(ary, 'shell', 'on'); wait(lambda: extras())
def send(title, *more, app='test'): inside('notify-send', '-a', app, *more, title)
def busy(how): inside('hyprctl', '-q', 'dispatch', f'hl.dsp.event("aryshell busy {how}")'); time.sleep(.2)

# ---------- the words of the song: it is 276 s long and starts at second 112
lines = lambda what: '\n'.join(f'[{s // 60:02}:{s % 60:02}.00] {what} {s}' for s in range(100, 276)) + '\n[04:30.00]'
(nest / 'words').write_text(json.dumps([{'duration': 200, 'syncedLyrics': lines('short')}, {'duration': 277, 'syncedLyrics': lines('sung <b>') + '\nno time'}, {'duration': 276, 'syncedLyrics': None}]))
extras()
player = start('python3', tools / 'stand-in.py', 'player', 'tunes')
check('the words come', wait(lambda: words()[1]), True)
said = words(); at = int(said[1].split()[-1])
check('of the version that is as long, with the line before and after, as plain text', said, [f'sung <b> {at - 1}', f'sung <b> {at}', f'sung <b> {at + 1}'])
check('at the right moment', 112 <= at <= 122, True)
time.sleep(2); check('they go on by themselves', int(words()[1].split()[-1]) - at in (2, 3), True)
check('one question, with title and artist and nothing else', [re.sub(r'^\S+ ', '', line) for line in asked()],
      ['-q -fsS -m 20 --max-filesize 4000000 -A lyrics -G https://lrclib.net/api/search --data-urlencode artist_name=The Night Shift --data-urlencode track_name=Last train, empty platform'])
inside('busctl', '--user', 'call', 'org.mpris.MediaPlayer2.tunes', '/org/mpris/MediaPlayer2', 'org.mpris.MediaPlayer2.Player', 'PlayPause'); time.sleep(.4)
still = words(); time.sleep(1.5); check('a paused song stands still', words(), still)
inside('busctl', '--user', 'call', 'org.mpris.MediaPlayer2.tunes', '/org/mpris/MediaPlayer2', 'org.mpris.MediaPlayer2.Player', 'SetPosition', 'ox', '/song/1', '200500000'); time.sleep(.4)
check('a jump takes them along', words()[1], 'sung <b> 200')
inside(ary, 'lyrics', 'off'); check('lyrics off', wait(lambda: words() == ['', '', '']), True)
inside(ary, 'lyrics', 'on'); check('and on again, without another question', (wait(lambda: words()[1] != ''), len(asked())), (True, 1))
player.kill(); subprocess.run(['pkill', '-f', f'{tools}/stand-in.py player tunes']); wait(lambda: words()[1] == '')
player = start('python3', tools / 'stand-in.py', 'player', 'brave'); time.sleep(3)
check('nobody is asked about a video in the browser', (words(), len(asked())), (['', '', ''], 1))
subprocess.run(['pkill', '-f', f'{tools}/stand-in.py player brave'])

# ---------- the recording
def draw(*how):
    wait(lambda: 'selection' in inside('hyprctl', 'layers')); time.sleep(.3); keys('at:300,300', 'by:1,0', *how)
def film(*how): inside(ary, 'record'); draw(*how)
folder = Path(os.environ['NEST_HOME'], 'Videos/recordings')     # without it they would be in the real one
film('drag:640,360')
check('a box: it runs', wait(lambda: extras()['film'][0]), True)
inside('notify-send', 'later'); time.sleep(1.8)
now = extras(); check('the time runs, and notifications wait in the list', (now['film'][1] in ('0:01', '0:02', '0:03'), now['shown'], now['kept']), (True, [], 1))
inside('notify-send', '-u', 'critical', 'alarm'); time.sleep(.3); check('a critical one is not filmed either', extras()['now'], [])
inside(ary, 'record'); check('the same again stops it', wait(lambda: not extras()['film'][0]), True); check('and the critical one is there', wait(lambda: 'alarm' in extras()['now']), True)
check('and says so', wait(lambda: any(title.startswith('Recorded, 0:0') for title in extras()['shown'])), True)
films = sorted(folder.glob('*.mp4')); told = films[0].read_text() if films else ''
check('of the box that was drawn', re.findall(r'-region (\S+)', told), ['641x361+301+300'])
film('click'); wait(lambda: extras()['film'][0]); inside(ary, 'record'); wait(lambda: len(list(folder.glob('*.mp4'))) == 2)
check('a click takes the whole screen', re.findall(r'-region (\S+)', sorted(folder.glob('*.mp4'))[-1].read_text()), ['2560x1440+0+0'])
wait(lambda: extras()['kept'] == 4); film('esc'); wait(lambda: 'selection' not in inside('hyprctl', 'layers')); time.sleep(.5)      # until the one before has said so, a new one does not begin
check('escape: nothing runs, nothing is written', (extras()['film'][0], len(list(folder.glob('*.mp4'))), (nest / 'aryshell/record').exists()), (False, 2, False))

# ---------- the text
def text(*how): start(ary, 'text'); draw(*how); time.sleep(1.2)
text('drag:600,100')
check('the words are in the clipboard, without the gaps in the Japanese', inside('wl-paste', '-n'), '今日は良い\nSettings を開く\n\nnew  line')
check('it says what it has copied', 'Copied' in extras()['shown'], True)
last = lambda: [line for line in (nest / 'told').read_text().splitlines() if line.startswith('tesseract')][-1].split(' - ')[1]
check('a wide box is read across', last(), '-l jpn+eng --psm 6')
text('drag:80,500'); check('a high one downwards', last(), '-l jpn_vert --psm 5')
check('no picture stays behind', list((nest / 'aryshell').glob('text.*.png')), [])

# ---------- the to-do list
day = lambda n: (datetime.date.today() + datetime.timedelta(n)).isoformat()
todo = Path(os.environ['NEST_HOME'], '.local/share/aryshell/todo.txt'); todo.parent.mkdir(parents=True, exist_ok=True)
old = f'# mine\nx {day(-1)} 08:00 bread\n\n{day(1)} 10:00 call Ann\nbook the train\nbook the train\n   \n'
todo.write_text(old); shell()
def tasks(): return [(t['what'], t['time'], t['done']) for t in entries('Todo')]
check('to-do: a file from before is read, by time, what is done at the end', tasks(), [('call Ann', '10:00', False), ('book the train', '', False), ('book the train', '', False), ('bread', '08:00', True)])
def reads(text): got = ask('Todo', 'read', text); return got['day'], got['time'], got['what']
weekday = (datetime.date.today() + datetime.timedelta(3)).strftime('%A').lower()
for text, want in [('tomorrow 9:30 dentist', (day(1), '09:30', 'dentist')), (f'{weekday} train', (day(3), '', 'train')), ('tomorrow at 6 pm film', (day(1), '18:00', 'film')), ('today bread', (day(0), '', 'bread')),
                   (datetime.date.today().strftime('%A') + ' choir', (day(7), '', 'choir')), ('0:00 night', (day(1), '00:00', 'night')), ('buy milk', ('', '', 'buy milk')), ('sun cream', ('', '', 'sun cream')), ('tomorrow', ('', '', 'tomorrow')),
                   ('12 eggs', ('', '', '12 eggs')), ('25:00 no', ('', '', '25:00 no')), ('2026-02-31 no', ('', '', '2026-02-31 no')), ('month end', ('', '', 'month end')), (day(9) + ' 07:15 bus', (day(9), '07:15', 'bus'))]:
    check(f'to-do: "{text}"', reads(text), want)
check('to-do: add', (ask('Todo', 'add', 'tomorrow 9:30 dentist'), todo.read_text()), (True, old.rstrip('\n ') + f'\n{day(1)} 09:30 dentist\n'))
ask('Todo', 'tick', '#0'); ask('Todo', 'change', '#0', 'tomorrow 11:00 call Bob')
check('to-do: tick the first, change the next, the other lines stay as they are', todo.read_text(), f'# mine\nx {day(-1)} 08:00 bread\n\n{day(1)} 11:00 call Bob\nbook the train\nbook the train\nx {day(1)} 09:30 dentist\n')
ask('Todo', 'untick', '#3'); ask('Todo', 'remove', '#2')
check('to-do: untick, and one of two equal lines goes', todo.read_text(), f'# mine\nx {day(-1)} 08:00 bread\n\n{day(1)} 11:00 call Bob\nbook the train\n{day(1)} 09:30 dentist\n')
subprocess.Popen(f'printf "from outside\\n" >>"{todo}"', shell=True).wait(); done = ask('Todo', 'tick', '#0')
check('to-do: a line from outside in the same moment is not lost', (done, todo.read_text().splitlines()[-2:]), (True, [f'x {day(1)} 09:30 dentist', 'from outside']))
todo.write_text('other\n'); check('to-do: nothing is written for a line that is gone', (ask('Todo', 'tick', '#1') in (False, None), todo.read_text()), (True, 'other\n'))
wait(lambda: len(entries('Todo')) == 1); check('to-do: no words, no line; "x" and "#" in front are words', (ask('Todo', 'add', ' '), ask('Todo', 'add', '# x ray'), todo.read_text()), (False, True, 'other\nX ray\n'))
todo.chmod(0); check('to-do: a file that cannot be read is left alone', ask('Todo', 'add', 'new'), False); todo.chmod(0o600); check('to-do: with all it had', todo.read_text(), 'other\nX ray\n')
todo.unlink(); time.sleep(.3); check('to-do: the first task makes the file', (ask('Todo', 'add', 'first'), todo.read_text()), (True, 'first\n'))
real = todo.with_name('real.txt'); real.write_text('linked\n'); todo.unlink(); todo.symlink_to(real); time.sleep(.3)
check('to-do: a link stays a link', (ask('Todo', 'add', 'two'), todo.is_symlink(), real.read_text()), (True, True, 'linked\ntwo\n'))
ago = datetime.datetime.now() - datetime.timedelta(minutes=30); long_ago = ago - datetime.timedelta(days=2)
todo.unlink(); todo.write_text(f'{ago:%Y-%m-%d %H:%M} the oven\n{long_ago:%Y-%m-%d %H:%M} old news\n{day(1)} 10:00 later\n')
(nest / 'state/aryshell/todo-told').write_text(str(int(time.time() * 1000) - 3600000)); shell()
check('to-do: what came while the shell was off is told, once', (wait(lambda: entries('Notifs'), 8), [n['title'] for n in entries('Notifs')]), (True, ['the oven']))
shell(); time.sleep(4); check('to-do: and not again', entries('Notifs'), [])

# ---------- notifications: who is shown, in which order
now = lambda: extras()['now']
for i in range(5): send(f'n{i}', '-t', '2000')
check('five come: three stand there, in their order', now(), ['n0', 'n1', 'n2'])
send('fire', '-u', 'critical'); check('a critical one stands first and hides no other for good', now(), ['fire', 'n0', 'n1'])
send('flood', '-u', 'critical'); check('a new one does not hide it', now(), ['fire', 'flood', 'n0'])
check('everyone gets its turn', wait(lambda: 'n4' in now(), 20), True); check('and only the critical ones stay', wait(lambda: now() == ['fire', 'flood'], 8), True)
send('chat'); busy(1); check('over a film only the critical ones', (now(), extras()['volume'][0]), (['fire', 'flood'], True))
send('unseen'); check('what comes then waits in the list', (now(), extras()['shown'].count('unseen'), extras()['kept']), (['fire', 'flood'], 0, 9))
busy(2); send('quake', '-u', 'critical'); time.sleep(.6); check('shared: none at all, and no volume', (now(), extras()['volume'][0]), ([], False)); ask('Notifs', 'drop', '#0')
send('storm', '-u', 'critical'); busy(0); check('right after it: the critical one that came', now(), ['fire', 'flood', 'storm'])
ask('Notifs', 'drop', '#0'); check('then the one that was cut off', now(), ['fire', 'flood', 'chat'])
ask('Notifs', 'clear')
asks = start('sh', '-c', f'notify-send -a mail -u critical -A default=open -A later=Later letter >"{nest}/answer"'); wait(lambda: entries('Notifs')); ask('Notifs', 'click', '#0'); time.sleep(.3)
note = entries('Notifs')[0]; check('a click opens it; it stays in the list, a critical one also on the screen', ((nest / 'answer').read_text().strip(), note['read'], note['actions'], now()), ('default', True, [], ['letter']))
ask('Notifs', 'drop', '#0'); check('the x takes it out', (entries('Notifs'), now()), ([], []))
send('plain'); ask('Notifs', 'click', '#0'); check('one without an action leaves the screen and stays in the list', (now(), len(entries('Notifs'))), ([], 1))
send('a', app='Kitty'); send('b', app='mail'); send('c', '-h', 'string:desktop-entry:kitty', app='Kitty')
check('the list: by day and program', json.loads(call('entries', 'groups')), [[True, 'today', 'Kitty', ['c', 'a']], [False, 'today', 'mail', ['b']], [False, 'today', 'test', ['plain']]])
chosen = lambda: next((n['title'] for n in entries('Notifs') if n['chosen']), None)
went = [(ask('Notifs', 'move', by), chosen())[1] for by in ('1', '1', '1', '1', '1', '-1')]; check('through it with the keys, in that order', went, ['c', 'a', 'b', 'plain', 'plain', 'b'])
ask('Notifs', 'drop', '#1'); check('the x under the keys leaves them at a neighbour', chosen(), 'plain')
check('the program by its icon', entries('Notifs')[0]['who'], {'emblem': 'kitty', 'name': 'kitty'})
ask('Notifs', 'clear'); inside('notify-send', '-i', 'http://127.0.0.1:1/x.png', 'outside'); inside('notify-send', '-i', str(tools / '../shell/themes/menu/preview/window.png'), 'a file')
check('a picture from here, none from outside', [n['picture'].split('/')[-1] for n in entries('Notifs')], ['window.png', ''])
ask('Notifs', 'clear')

# ---------- louder while muted
def wpctl(*words): inside('wpctl', *words); time.sleep(.3); return extras()['volume'][1:]
speaker = '@DEFAULT_AUDIO_SINK@'; wpctl('set-volume', speaker, '0.5')
check('muted stays muted when it gets quieter', (wpctl('set-mute', speaker, '1'), wpctl('set-volume', speaker, '0.4')), ([50, True], [40, True]))
check('louder unmutes', wpctl('set-volume', speaker, '5%+'), [45, False])

# ---------- the clipboard
def clips(): return [('picture' if c['picture'] else c['text'], c['pinned']) for c in entries('Clipboard')]
def put(*words, file='/dev/null'): inside('sh', '-c', f'wl-copy "$@" <"{file}" >/dev/null 2>&1', 'sh', *words); time.sleep(.5)
picture = tools / '../shell/themes/menu/preview/window.png'; put('one'); ask('Clipboard', 'forget'); put('one'); put('two')
put('--type', 'image/png', file=picture); check('clipboard: a picture too', clips(), [('picture', False), ('two', False), ('one', False)])
shown = Path(entries('Clipboard')[0]['picture'].removeprefix('file://')); check('as it was copied, in memory, for the owner only', (shown.read_bytes() == picture.read_bytes(), str(shown).startswith(str(nest)), oct(shown.stat().st_mode & 0o77)), (True, True, '0o0'))
put('--sensitive', 'secret'); check('no password', clips()[0], ('picture', False))
put('three'); ask('Clipboard', 'copy', '#1'); time.sleep(.6); check('back into the clipboard', (clips()[0][0], inside('wl-paste', '--list-types').split()[0]), ('picture', 'image/png'))
ask('Clipboard', 'pin', '#0'); ask('Clipboard', 'pin', '#3'); ask('Clipboard', 'remove', '#2')
check('pin two, delete one', clips(), [('picture', True), ('one', True), ('two', False)])
inside('qs', '-c', 'aryshell', 'ipc', 'call', 'clipboard', 'forget'); check('locking takes what is not pinned', clips(), [('picture', True), ('one', True)])
shell(); check('pins are there after a start', wait(lambda: clips() == [('picture', True), ('one', True)]), True)
check('with the picture', shown.exists() and shown.read_bytes() == picture.read_bytes(), True)
ask('Clipboard', 'remove', '#0'); ask('Clipboard', 'pin', '#0'); time.sleep(.3); pins = nest / 'state/aryshell/pins'
check('let go, nothing stays on the disk', (clips(), [p.name for p in pins.iterdir()], (pins / 'list.json').read_text().strip(), shown.exists()), ([('one', False)], ['list.json'], '[]', False))

# ---------- timer and sounds
played = nest / 'played'; (nest / 'bin/pw-play').write_text(f'#!/bin/sh\nfor f; do :; done; echo "${{f##*/}}" >>"{played}"\n'); (nest / 'bin/pw-play').chmod(0o755)
heard = lambda: played.read_text().split() if played.exists() else []
send('silent'); time.sleep(.3); check('sounds are off at first', heard(), [])
ask('Sounds', 'set', 'yes'); state = nest / 'state/aryshell/state.json'; check('only yes or no is taken', json.loads(state.read_text())['sounds'] in (False, 'yes'), True)
state.write_text(json.dumps(json.loads(state.read_text()) | {'sounds': True, 'work': 50, 'rest': 10})); check('own lengths for work and rest', wait(lambda: extras()['focus'][1] == '50:00'), True)
send('x'); send('y', '-u', 'critical'); send('z', '-h', 'boolean:suppress-sound:true'); time.sleep(.3); check('one for a notification, one for a critical one', heard(), ['notice.wav', 'critical.wav'])
wpctl('set-volume', speaker, '0.6'); check('and for the volume', heard()[2:], ['tick.wav'])
check('times', [ask('Pomodoro', 'read', t) for t in ('10', '10 min', '90 s', '1 h', '1h30', '1 h 5 min', 'soon', '0', '', '99 h')], [600, 600, 90, 3600, 5400, 3900, 0, 0, 0, 0])
ask('Pomodoro', 'toggle'); time.sleep(2.2); ask('Pomodoro', 'count', '2 s'); check('a plain timer takes the place of the focus', extras()['focus'][0], 'timer')
check('it ends with a sound and a notification', (wait(lambda: 'The timer is over' in extras()['shown'], 5), heard()[3:]), (True, ['timer.wav']))
name, left, runs = extras()['focus']; check('and the focus stands where it was', (name, left in ('49:57', '49:58', '49:59'), runs), ('focus', True, False)); ask('Pomodoro', 'reset')
ask('Notifs', 'clear'); state.write_text(json.dumps(json.loads(state.read_text()) | {'sounds': False}))

# ---------- songs: the paused one stays
one = start('python3', tools / 'stand-in.py', 'player', 'brave'); time.sleep(1); two = start('python3', tools / 'stand-in.py', 'player', 'tunes'); time.sleep(1.5)
pause = lambda who: inside('busctl', '--user', 'call', f'org.mpris.MediaPlayer2.{who}', '/org/mpris/MediaPlayer2', 'org.mpris.MediaPlayer2.Player', 'PlayPause')
pause('brave'); time.sleep(.4); check('a song', extras()['song'], ['Last train, empty platform', True, True]); ask('Media', 'toggle'); time.sleep(.4)
check('paused, it is still here', extras()['song'], ['Last train, empty platform', False, True]); ask('Media', 'toggle'); time.sleep(.4); check('and it is the same one that goes on', extras()['song'][1], True)
for who in 'brave', 'tunes': subprocess.run(['pkill', '-f', f'{tools}/stand-in.py player {who}'])

# ---------- what is told by itself, in the small message of the theme
told = lambda: json.loads(inside('qs', '-c', 'aryshell', 'ipc', 'call', 'command', 'state') or '{}').get('said')
tunes = subprocess.Popen([tools / 'nest.sh', 'in', 'python3', tools / 'stand-in.py', 'player', 'tunes'], stdin=subprocess.PIPE, stdout=subprocess.DEVNULL, text=True)
check('a song: title and artist', wait(lambda: told() == 'now playing: Last train, empty platform · The Night Shift'), True)
def sing(**new): tunes.stdin.write(json.dumps(new) + '\n'); tunes.stdin.flush(); time.sleep(.9)
sing(**{'xesam:title': 'A' * 90}); check('the next one is shown, a long title is cut', (told(), 'aryshell-said' in inside('hyprctl', 'layers')), ('now playing: ' + 'A' * 63 + '…', True))
busy(1); sing(**{'xesam:title': 'unseen'}); busy(0); check('not over a fullscreen window, and not after it', told(), 'now playing: ' + 'A' * 63 + '…')
pause('tunes'); time.sleep(.6); pause('tunes'); time.sleep(.9); check('the same one that goes on is no news', told(), 'now playing: ' + 'A' * 63 + '…'); tunes.kill(); subprocess.run(['pkill', '-f', f'{tools}/stand-in.py player tunes'])
# A made-up keyboard sends no lock: hyprctl says how it stands.
(nest / 'bin/hyprctl').write_text(f'#!/bin/sh\n[ "$*" = "-j devices" ] && exec cat "{nest}/devices"\nexec /usr/bin/hyprctl "$@"\n'); (nest / 'bin/hyprctl').chmod(0o755)
def locks(caps, num): (nest / 'devices').write_text(json.dumps({'keyboards': [{'name': 'one', 'capsLock': caps, 'numLock': num, 'active_keymap': 'English (US)'}]}))
locks(False, True); keys('code:58'); locks(True, True); keys('code:58'); check('caps lock', told(), 'caps lock: on')
locks(True, False); keys('code:69'); check('num lock', told(), 'num lock: off'); (nest / 'bin/hyprctl').unlink()
ask('Notifs', 'toggleQuiet'); time.sleep(.3); check('do not disturb', told(), 'do not disturb: on'); ask('Notifs', 'toggleQuiet'); time.sleep(.3)
inside('busctl', '--system', 'set-property', 'org.freedesktop.NetworkManager', '/org/freedesktop/NetworkManager', 'org.freedesktop.NetworkManager', 'WirelessEnabled', 'b', 'false')
check('wi-fi that goes', wait(lambda: told() == 'wi-fi: off'), True)
inside('busctl', '--system', 'set-property', 'org.freedesktop.NetworkManager', '/org/freedesktop/NetworkManager', 'org.freedesktop.NetworkManager', 'WirelessEnabled', 'b', 'true'); time.sleep(.4)
inside(ary, 'awake', 'on'); check('stay awake', told().startswith('stay awake: on'), True); inside(ary, 'awake', 'off')

# ---------- the battery of a laptop
check('no battery, nothing', extras()['battery'], [False, 0, ''])
cell = subprocess.Popen([tools / 'nest.sh', 'in', 'python3', tools / 'stand-in.py', 'battery'], stdin=subprocess.PIPE, stdout=subprocess.DEVNULL, text=True); time.sleep(1); shell()
def cells(how): cell.stdin.write(how + '\n'); cell.stdin.flush(); time.sleep(.5); return extras()['battery']
warnings = lambda: [n['title'] for n in entries('Notifs') if n['app'] == 'battery' and n['critical']]
check('a battery', (cells('42 discharging 130'), warnings()), ([True, 42, '2:10 left'], []))
cells('10 discharging 20'); cells('9 discharging 18'); check('low: one warning', warnings(), ['Battery at 10 %'])
check('charging', cells('9 charging 65'), [True, 9, '1:05 until full']); cells('9 discharging 18'); check('the next time it warns again', warnings(), ['Battery at 9 %', 'Battery at 10 %'])
check('full', cells('100 full 0'), [True, 100, 'full'])
cell.kill(); subprocess.run(['pkill', '-f', f'{tools}/stand-in.py battery']); shell()

bad = [line for line in inside('qs', '-c', 'aryshell', 'log').splitlines() if re.search('Lyrics|Film|NetMark|services/|TypeError|ReferenceError', line)]
check('nothing in the log', bad, [])
from nestlib import failed
sys.exit(failed > 0)
