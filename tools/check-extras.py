"""The words of the song, the recording and the text from the screen. Nothing reaches the internet: the words, the recorder
and the reader are made up. Usage: export NEST=... NEST_HOME=<empty folder>; tools/nest.sh up; python3 tools/check-extras.py"""
import json, os, re, subprocess, sys, time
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
inside(ary, 'record'); check('the same again stops it', wait(lambda: not extras()['film'][0]), True)
check('and says so', wait(lambda: any(title.startswith('Recorded, 0:0') for title in extras()['shown'])), True)
films = sorted(folder.glob('*.mp4')); told = films[0].read_text() if films else ''
check('of the box that was drawn', re.findall(r'-region (\S+)', told), ['641x361+301+300'])
film('click'); wait(lambda: extras()['film'][0]); inside(ary, 'record'); wait(lambda: len(list(folder.glob('*.mp4'))) == 2)
check('a click takes the whole screen', re.findall(r'-region (\S+)', sorted(folder.glob('*.mp4'))[-1].read_text()), ['2560x1440+0+0'])
film('esc'); time.sleep(.5)
check('escape: nothing runs, nothing is written', (extras()['film'][0], len(list(folder.glob('*.mp4'))), (nest / 'aryshell/record').exists()), (False, 2, False))

# ---------- the text
def text(*how): start(ary, 'text'); draw(*how); time.sleep(1.2)
text('drag:600,100')
check('the words are in the clipboard, without the gaps in the Japanese', inside('wl-paste', '-n'), '今日は良い\nSettings を開く\n\nnew  line')
check('it says what it has copied', extras()['shown'][:1], ['Copied'])
last = lambda: [line for line in (nest / 'told').read_text().splitlines() if line.startswith('tesseract')][-1].split(' - ')[1]
check('a wide box is read across', last(), '-l jpn+eng --psm 6')
text('drag:80,500'); check('a high one downwards', last(), '-l jpn_vert --psm 5')
check('no picture stays behind', list((nest / 'aryshell').glob('text.*.png')), [])
bad = [line for line in inside('qs', '-c', 'aryshell', 'log').splitlines() if re.search('Lyrics|Film|NetMark|TypeError|ReferenceError', line)]
check('nothing in the log', bad, [])
from nestlib import failed
sys.exit(failed > 0)
