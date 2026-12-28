#!/usr/bin/env python3
"""The to-do list and the plan in pawday (github.com/aryvector/pawday), the same in both places.

usage: pawday.py pair     asks for a pairing link, made in pawday under its devices: this computer becomes one of them
       pawday.py sync     compare both sides and carry over what changed; the shell calls it
       pawday.py status   is it connected, and when did it last work
       pawday.py off      forget the plan; the tasks that are in the list stay there

What goes across: today's rows of the plan, and every single task with a date from today on. A task without a date stays here, as
the plan only knows days. Rows both people share are left alone. A row that was carried over to a day that has it anyway is in the list once, for both. A row that comes back every week can be ticked, put on another day
and left out for today from here; its words are changed in the plan.
"""
import difflib, fcntl, json, os, re, secrets, stat, string, subprocess, sys, time
import urllib.error, urllib.request
from datetime import date
from pathlib import Path
from urllib.parse import urlsplit

state = Path(os.environ.get('XDG_STATE_HOME') or Path.home() / '.local/state') / 'aryshell'
todo = Path(os.environ.get('XDG_DATA_HOME') or Path.home() / '.local/share') / 'aryshell/todo.txt'
KEY, KNOWN = state / 'pawday.json', state / 'pawday-known.json'        # the token, and what both sides looked like last time
WIDE, LONG, MOST = 40, 140, 30              # the plan's own limits: a title, a note, single tasks on one day
LINE = re.compile(r'(?:(\d{4}-\d\d-\d\d)\s+)?(?:(\d\d:\d\d)\s+)?(.*)')


def put(path, value, mode=0o600):
    path.parent.mkdir(parents=True, exist_ok=True)
    new = path.with_name(f'.{path.name}.{os.getpid()}')
    with open(os.open(new, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, mode), 'w', encoding='utf-8') as f: f.write(value)
    os.replace(new, path)
def read(path, other):
    try: return json.loads(path.read_text(encoding='utf-8'))
    except (OSError, ValueError): return other

class Refused(Exception): pass

class NoRedirect(urllib.request.HTTPRedirectHandler):       # the token goes to the address it was made for and to no other
    def redirect_request(self, *_): return None
web = urllib.request.build_opener(NoRedirect)

def ask(at, method, path, body=None):
    head = {'User-Agent': 'aryshell', 'Origin': at['origin']}
    if body is not None: head['Content-Type'] = 'application/json'
    if 'cookie' in at: head['Cookie'] = at['cookie']
    call = urllib.request.Request(at['origin'] + at['base'] + '/' + path, method=method, headers=head, data=None if body is None else json.dumps(body).encode())
    try:
        with web.open(call, timeout=15) as got: return json.loads(got.read(8 << 20) or b'null'), got.headers
    except urllib.error.HTTPError as e:
        raise Refused(e.code) from None


# ---- the plan as tasks

def clock(text):
    found = re.fullmatch(r'(\d{1,2}):(\d\d)', text or '')
    return f'{int(found[1]):02}:{found[2]}' if found and int(found[1]) < 24 and int(found[2]) < 60 else ''
def words(row):
    title, note = ' '.join(row['l'].split()), ' '.join(row.get('note', '').split())
    return note if title.endswith('…') and note.startswith(title[:-1]) else title       # a long task of ours, see fields()
def moved_key(day, key):        # as mvKey() of the plan, so that it can take the move back
    front, h = f'm{day[5:7]}{day[8:]}-', 2166136261
    if len(front + key) <= 24: return front + key
    for c in key: h = (h ^ ord(c)) * 16777619 % 2**32
    out = ''
    while h: h, i = divmod(h, 36); out = (string.digits + string.ascii_lowercase)[i] + out
    return front + (out or '0')
def said(day, row): return ' '.join(filter(None, (day, clock(row.get('at', {}).get(day) or row.get('t')), words(row))))
def fields(what, at):
    row = {'l': what, 't': f'{int(at[:2])}{at[2:]}' if at else ''}
    if len(what) > WIDE: row.update(l=what[:WIDE - 1] + '…', note=what[:LONG])
    return row

def tasks(me, kinds, today, known):
    """{"<day> <key>": {line, done, row, plan, twins}} of what is open to us: today's rows, and single tasks from today on or known already."""
    out = {}
    def add(day, key, row, plan):
        here = me['days'].get(day, {})
        if row['kind'] in ('info', 'dogs') or key in here.get('skip', {}) or key in here.get('moved', {}): return
        done = here.get('cnt', {}).get(key, 0) >= row.get('n', 1) if row['kind'] == 'count' else key in here.get('ticks', {})
        out[f'{day} {key}'] = {'line': said(day, row), 'done': done, 'row': row, 'plan': plan}
    wd, kind = date.fromisoformat(today).weekday(), me['days'].get(today, {}).get('type') or (kinds[0]['id'] if kinds else 'home')
    for key in dict.fromkeys([*me['order'], *me['rows']]):
        row = me['rows'].get(key)
        if row and wd in row.get('days', range(7)) and (not row.get('types') or kind in row['types']) and row.get('start', today) <= today <= row.get('end', today): add(today, key, row, True)
    for day, here in sorted(me['days'].items()):
        for key, row in here.get('extra', {}).items():
            if day >= today or f'{day} {key}' in known: add(day, key, row, False)
    own = {words(task['row']): task for task in out.values() if task['plan']}
    for name, task in list(out.items()):                    # carried over to today, which has the row itself: one line for both
        if name[:10] == today and 'from' in task['row'] and words(task['row']) in own:
            own[words(task['row'])].setdefault('twins', []).append((name[11:], task['row'])); del out[name]
    return out


# ---- the list as tasks

def bare(raw): line = raw.strip(); return (line[2:].strip(), True) if line.startswith('x ') else (line, False)
def raw(line, done): return ('x ' if done else '') + line

def follow(before, now):
    """Which line of `before` is which of `now`: by its words, and what is left by its place, as a changed line stays where it was."""
    at, free = {}, set(range(len(now)))
    for same in (lambda a, b: a == b, lambda a, b: bare(a)[0] == bare(b)[0]):
        for i, line in enumerate(before):
            if i not in at and bare(line)[0]:
                j = next((j for j in sorted(free) if same(line, now[j])), None)
                if j is not None: at[i] = j; free.discard(j)
    for op, a, b, c, d in difflib.SequenceMatcher(None, [bare(x)[0] for x in before], [bare(x)[0] for x in now], False).get_opcodes():
        if op == 'replace':
            left, right = [i for i in range(a, b) if i not in at and bare(before[i])[0]], [j for j in range(c, d) if j in free and bare(now[j])[0]]
            for i, j in zip(left, right): at[i] = j; free.discard(j)
    return at, free


def real(day):
    try: return date.fromisoformat(day).isoformat() == day
    except ValueError: return False

def sync():
    at = read(KEY, None)
    if not at or at.get('lost'): return
    known = read(KNOWN, None) if todo.exists() else None       # a list that is gone was not emptied by hand: the plan fills it again
    known = known or {'tasks': {}, 'lines': [], 'gone': []}
    def file(): return todo.read_text(encoding='utf-8').split('\n') if todo.exists() else []
    now, today = file(), date.today().isoformat()
    try:
        me = ask(at, 'GET', f'api/u/{at["user"]}/state')[0]['me']
        kinds = next((p for p in ask(at, 'GET', 'api/me')[0] if p['id'] == at['user']), {}).get('dayTypes', [])
    except Refused as e:
        if e.args[0] == 401:
            put(KEY, json.dumps({**at, 'lost': True}))
            subprocess.run(['notify-send', '-a', 'to-do', 'The plan does not know this computer any more', 'aryshell pawday connects it again'], check=False)
        raise
    there, before = tasks(me, kinds, today, known['tasks']), known['lines']
    where, new = follow(before, now)
    base, patch, edit, add, gone, taken = {}, {}, {}, [], set(known['gone']), set()      # edit: {index of a line: what it becomes, or None}

    def day_of(day, part): return patch.setdefault('days', {}).setdefault(day, {}).setdefault(part, {})
    def tick(day, key, row, done):
        if row['kind'] == 'count': day_of(day, 'cnt')[key] = row.get('n', 1) if done else None
        else: day_of(day, 'ticks')[key] = 1 if done else None
    def leave(day, key, plan, to=None):
        if not plan:
            for part in ('extra', 'ticks', 'cnt', 'lst'): day_of(day, part)[key] = None
        elif to: day_of(day, 'moved')[key] = to
        else: day_of(day, 'skip')[key] = 1
    def room(day): return len(me['days'].get(day, {}).get('extra', {}).keys() | patch.get('days', {}).get(day, {}).get('extra', {}).keys()) < MOST
    def create(day, row, line, done, key=None):
        key = key or 'r' + ''.join(secrets.choice(string.ascii_lowercase + string.digits) for _ in range(7))
        day_of(day, 'extra')[key] = row
        if done: tick(day, key, row, True)
        base[f'{day} {key}'] = {'line': line, 'done': done, 'there': said(day, row)}

    for name, was in known['tasks'].items():
        day, key = name.split(' '); task = there.pop(name, None)
        i = next((i for i, line in enumerate(before) if i not in taken and bare(line)[0] == was['line']), None); taken.add(i)
        j = where.get(i)
        if task is None:                                    # gone from the plan, or the day of a weekly row is over
            if j is None: continue
            if day < today and key in me['rows'] and bare(now[j])[1] != was['done']: tick(day, key, me['rows'][key], not was['done'])
            edit[j] = None
            continue
        row, plan = task['row'], task['plan']
        if j is None:                                       # taken off the list: what was done stays done in the plan
            if was['done'] or task['done']: gone.add(name)
            else:
                leave(day, key, plan)
                for twin, _ in task.get('twins', ()): leave(day, twin, False)
            continue
        line, done = bare(now[j]); ticked = done != was['done']
        if not ticked: done = task['done']
        to, hour, what = LINE.fullmatch(line).groups()
        if line == was['line']: line = task['line'] if task['line'] != was['there'] else line
        elif to != day and to and (to < today or not real(to) or not room(to)) or plan and what != words(row): line = task['line']      # not ours to change
        elif to != day:                                     # another day, or none
            leave(day, key, plan, to)
            for twin, _ in task.get('twins', ()): leave(day, twin, False)
            if to:
                row = {k: v for k, v in row.items() if k in ('kind', 's', 'items', 'n', 'unit', 'min', 'links', 'st', *(['note'] if words(row) == ' '.join(row['l'].split()) else []))} | fields(what, hour)
                create(to, row | ({'from': day} if plan else {}), line, done, moved_key(day, key) if plan else None)
            continue
        elif plan: patch.setdefault('rows', {}).setdefault(key, {})['at'] = {old: None for old in row.get('at', {}) if old < today} | {day: fields('', hour)['t'] or None}
        else:
            new_row = fields(what, hour) if what != words(row) else {'t': fields('', hour)['t']}
            if 'l' in new_row and words(row) != ' '.join(row['l'].split()): new_row = {'note': None, **new_row}      # the rest of a long title was in there
            day_of(day, 'extra')[key] = new_row
            row = {k: v for k, v in (row | new_row).items() if v is not None}
            task['line'] = said(day, row)
        if ticked:
            for one, its in [(key, row), *task.get('twins', ())]: tick(day, one, its, done)
        edit[j] = raw(line, done)
        base[name] = {'line': line, 'done': done, 'there': task['line']}
    for j in sorted(new):                                   # written here
        line, done = bare(now[j]); day, hour, what = LINE.fullmatch(line).groups()
        if line.startswith('#') or not what or not day or day < today or not real(day): continue
        same = next((n for n, t in there.items() if t['line'] == line), None)      # it is in the plan already, as after connecting again
        if same:
            task = there.pop(same)
            if done and not task['done']: tick(*same.split(' '), task['row'], True)
            done = done or task['done']; edit[j] = raw(line, done)
            base[same] = {'line': line, 'done': done, 'there': line}
        elif room(day): create(day, {'kind': 'tick', **fields(what, hour)}, line, done)
    for name, task in there.items():                        # written there
        if name in gone: continue
        add.append(raw(task['line'], task['done'])); base[name] = {'line': task['line'], 'done': task['done'], 'there': task['line']}

    if patch: ask(at, 'PATCH', f'api/u/{at["user"]}/state', {'me': patch})
    def carry(onto):
        place, out = follow(now, onto)[0], list(onto)
        for j, line in edit.items():
            if line != now[j] and j in place and out[place[j]] == now[j]: out[place[j]] = line
        out = [line for line in out if line is not None]
        if not add: return out
        while out and not out[-1].strip(): out.pop()
        return [*out, *add, '']
    lines = carry(now)
    # Somebody may have written while the plan was asked: their list is what gets the changes, and theirs go over in the next round.
    if lines != now: put(todo, '\n'.join(carry(file())), stat.S_IMODE(todo.stat().st_mode) if todo.exists() else 0o644)
    put(KNOWN, json.dumps({'tasks': base, 'lines': lines, 'gone': [n for n in gone if n[:10] >= today and n not in base], 'when': int(time.time())}, ensure_ascii=False))


def pair():
    link = (sys.argv[2] if len(sys.argv) > 2 else input('the pairing link: ')).strip(); at = urlsplit(link)
    token = re.fullmatch(r'p=([A-Za-z0-9_-]{20,100})', at.fragment)
    local = at.hostname in ('127.0.0.1', 'localhost')
    if not token or not (at.scheme == 'https' or at.scheme == 'http' and local): sys.exit('that is not a pairing link: make one in pawday, under its devices')
    here = {'origin': f'{at.scheme}://{at.netloc}', 'base': at.path.rstrip('/')}
    try: said, head = ask(here, 'POST', 'api/pair/claim', {'token': token[1], 'name': 'desktop to-do', 'kind': 'desktop'})
    except Refused as e: sys.exit({404: 'that link was used already or is too old: make a new one', 409: 'too many devices: take one away in pawday first', 429: 'too many tries, wait a quarter of an hour'}.get(e.args[0], f'pawday said no ({e.args[0]})'))
    KNOWN.unlink(missing_ok=True)
    put(KEY, json.dumps({**here, 'user': said['user'], 'cookie': head['Set-Cookie'].split(';')[0]}))
    sync(); print(f'connected to the plan of {said["user"]}: the to-do list and the plan are the same from now on')

def off():
    at = read(KEY, None)
    if not at: return print('it was not connected')
    try:
        for one in ask(at, 'GET', f'api/u/{at["user"]}/devices')[0]:
            if one['me']: ask(at, 'DELETE', f'api/u/{at["user"]}/devices/{one["id"]}', {})
    except (Refused, OSError): print('the plan did not answer: take "desktop to-do" off its devices yourself')
    for path in (KEY, KNOWN): path.unlink(missing_ok=True)
    print('off; the tasks in the list stay')

def status():
    at, known = read(KEY, None), read(KNOWN, {})
    if not at: print('not connected')
    elif at.get('lost'): print('the plan does not know this computer any more: aryshell pawday')
    else: print(f'connected to {urlsplit(at["origin"]).netloc}, last compared {time.strftime("%H:%M", time.localtime(known["when"]))}' if 'when' in known else 'connected, not compared yet')


if __name__ == '__main__':
    what = {'pair': pair, 'sync': sync, 'off': off, 'status': status}.get(sys.argv[1] if len(sys.argv) > 1 else '')
    if not what: sys.exit(__doc__)
    state.mkdir(parents=True, exist_ok=True)
    with open(state / 'pawday.lock', 'w') as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        try: what()
        except Refused as e: sys.exit(f'pawday said no ({e.args[0]})')
        except OSError as e: sys.exit(f'no answer from pawday: {e}')
