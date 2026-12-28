"""Checks for tools/pawday.py: a pawday server with its example config, a to-do list and a second device, all below /tmp.

  tools/check-pawday.py <folder of pawday>
"""
import importlib.util, json, os, shutil, socket, subprocess, sys, tempfile, time
from datetime import date, timedelta
from pathlib import Path

failed = 0
def check(name, ok, seen=''):
    global failed
    failed += not ok
    print('ok  ' if ok else 'FAIL', name, '' if ok else seen, flush=True)

if len(sys.argv) != 2: sys.exit(__doc__)
tool = Path(__file__).resolve().parent / 'pawday.py'
source, tmp = Path(sys.argv[1]).resolve(), Path(tempfile.mkdtemp(prefix='ary-pawday-'))
with socket.socket() as s: s.bind(('127.0.0.1', 0)); port = s.getsockname()[1]
shutil.copytree(source / 'static', tmp / 'app/static'); shutil.copy(source / 'server.py', tmp / 'app')
(tmp / 'conf').mkdir()
conf = json.loads((source / 'config.example/config.json').read_text()) | {'origin': f'http://127.0.0.1:{port}', 'port': port}
(tmp / 'conf/config.json').write_text(json.dumps(conf))
# notify-send of its own: a message of the check must not show on the desktop
(tmp / 'bin').mkdir(); (tmp / 'bin/notify-send').write_text(f'#!/bin/sh\necho "$@" >> {tmp}/told\n'); (tmp / 'bin/notify-send').chmod(0o755)
env = os.environ | {'DAY_CONFIG': str(tmp / 'conf'), 'DAY_DATA': str(tmp / 'data'), 'XDG_STATE_HOME': str(tmp / 'state'), 'XDG_DATA_HOME': str(tmp / 'share'), 'PATH': f'{tmp}/bin:' + os.environ['PATH']}
os.environ.update(env)
spec = importlib.util.spec_from_file_location('pawday', tool); paw = importlib.util.module_from_spec(spec); spec.loader.exec_module(paw)

def serve():
    server = subprocess.Popen([sys.executable, '-I', tmp / 'app/server.py'], env=env, stdout=subprocess.DEVNULL, stderr=open(tmp / 'server.log', 'a'))
    for _ in range(100):
        try: socket.create_connection(('127.0.0.1', port), 0.2).close(); return server
        except OSError: time.sleep(0.05)
    sys.exit('the server does not start: ' + (tmp / 'server.log').read_text()[-500:])
def link(user): return subprocess.run([sys.executable, '-I', tmp / 'app/server.py', 'pair', user], env=env, capture_output=True, text=True, check=True).stdout.strip()
def run(*words): got = subprocess.run([sys.executable, tool, *words], env=env, capture_output=True, text=True); return got.returncode, got.stdout + got.stderr
def sync():
    code, said = run('sync')
    if code: print('  sync:', said.strip()[-600:])
    return code == 0

today = date.today(); day = lambda n: (today + timedelta(n)).isoformat()
T, M, W = day(0), day(1), day(7)
todo = tmp / 'share/aryshell/todo.txt'
def lines(): return [line for line in todo.read_text().split('\n') if line]
def write(*new): todo.write_text('\n'.join([*new, '']))
def swap(old, new): now = lines(); now[now.index(old)] = new; write(*[line for line in now if line is not None])

server = serve()
try:
    user, other = 'leon', 'jill'
    said, head = paw.ask({'origin': conf['origin'], 'base': ''}, 'POST', 'api/pair/claim', {'token': link(user).split('#p=')[1], 'name': 'phone', 'kind': 'phone'})
    phone = {'origin': conf['origin'], 'base': '', 'cookie': head['Set-Cookie'].split(';')[0]}
    def me(): return paw.ask(phone, 'GET', f'api/u/{user}/state')[0]['me']
    def web(patch): paw.ask(phone, 'PATCH', f'api/u/{user}/state', {'me': patch})
    def extra(on): return me()['days'].get(on, {}).get('extra', {})
    def key(on, title): return next((k for k, r in extra(on).items() if r['l'] == title), None)
    others = lambda: {p.name: p.read_bytes() for p in (tmp / 'data').rglob('*.json') if other in p.name or 'shared' in p.name}
    before = others()

    todo.parent.mkdir(parents=True)
    write('buy bread', f'{M} 10:00 call the bank', '# mine')
    check('without a connection nothing happens', sync() and lines() == ['buy bread', f'{M} 10:00 call the bank', '# mine'])
    check('a link that is none is refused', run('pair', 'https://example.org/')[0] != 0 and run('pair', 'http://example.org/#p=' + 'a' * 43)[0] != 0)
    code, said = run('pair', link(user))
    check('it connects', code == 0 and 'connected to the plan of leon' in said, said)
    check('the token is for the owner only', (tmp / 'state/aryshell/pawday.json').stat().st_mode & 0o777 == 0o600)
    check("today's plan is in the list, with times as the list writes them", {f'{T} 07:00 Wake up', f'{T} Water', f'{T} 22:30 Bed'} <= set(lines()), lines())
    check('rows of both people are not', not any('Dogs out' in line for line in lines()))
    check('a task with a date is in the plan, one without is not', extra(M) and [(r['l'], r['t']) for r in extra(M).values()] == [('call the bank', '10:00')] and lines()[:3] == ['buy bread', f'{M} 10:00 call the bank', '# mine'], extra(M))
    now = todo.read_text(); sync(); sync()
    check('nothing changes by comparing again', todo.read_text() == now and len(extra(M)) == 1)

    # from the list
    swap(f'{T} 07:00 Wake up', f'x {T} 07:00 Wake up'); swap(f'{T} Water', f'x {T} Water'); sync(); d = me()['days'][T]
    check('a tick here is a tick there, and a full count', d.get('ticks', {}).get('wake') == 1 and d.get('cnt', {}).get('water') == 8, d)
    swap(f'x {T} Water', f'{T} Water'); sync(); check('and back', 'water' not in me()['days'][T].get('cnt', {}))
    swap(f'{M} 10:00 call the bank', f'{M} 09:30 call the other bank'); sync()
    check('new words and a new time', [(r['l'], r['t']) for r in extra(M).values()] == [('call the other bank', '9:30')], extra(M))
    swap(f'{M} 09:30 call the other bank', f'{W} 09:30 call the other bank'); sync()
    check('another day', not extra(M) and [r['l'] for r in extra(W).values()] == ['call the other bank'])
    long = 'write the long letter to the landlord about the window in the kitchen and the door'
    write(*lines(), f'{M} {long}'); sync(); sync()
    row = next(iter(extra(M).values()))
    check('a long task is whole in the note, and stays whole here', len(row['l']) == 40 and row['note'] == long and f'{M} {long}' in lines(), row)
    swap(f'{M} {long}', f'{M} short letter'); sync(); check('shortened, the note goes', next(iter(extra(M).values())) == {'l': 'short letter', 't': '', 'kind': 'tick'}, extra(M))
    huge = 'a' * 90 + ' ' + 'b' * 90
    write(*lines(), f'{M} {huge}'); sync(); sync(); check('one that is too long even for that is not cut here', f'{M} {huge}' in lines()); swap(f'{M} {huge}', None); sync()
    swap(f'{M} short letter', None); sync(); check('taken away here, it is gone there', not extra(M))
    swap(f'{W} 09:30 call the other bank', 'call the other bank'); sync(); check('without its date it stays only here', not extra(W) and 'call the other bank' in lines())
    swap(f'{T} 21:00 Read', f'{T} 20:15 Read'); sync(); sync()
    check('another time for today only', me()['rows']['read']['at'] == {T: '20:15'} and me()['rows']['read']['t'] == '21:00' and f'{T} 20:15 Read' in lines())
    swap(f'{T} 20:15 Read', f'{T} 20:15 Read a book'); sync(); check('the words of a weekly row are set back', f'{T} 20:15 Read' in lines() and me()['rows']['read']['l'] == 'Read')
    swap(f'{T} 20:15 Read', f'{M} 20:15 Read'); sync(); sync()
    check('a weekly row on another day, as the plan does it', me()['days'][T]['moved'] == {'read': M} and list(extra(M)) == [f'm{T[5:7]}{T[8:]}-read'] and next(iter(extra(M).values()))['from'] == T and lines().count(f'{M} 20:15 Read') == 1, extra(M))
    swap(f'{T} 22:30 Bed', None); sync(); sync(); check('a weekly row taken away is left out for today', me()['days'][T]['skip'] == {'bed': 1} and me()['rows'].get('bed') and not any('Bed' in line for line in lines()))
    swap(f'x {T} 07:00 Wake up', None); sync(); sync(); check('what is done may leave the list and stays done', me()['days'][T]['ticks'].get('wake') == 1 and not any('Wake' in line for line in lines()))
    write(*lines(), '2026-02-31 no such day', f'{day(-3)} long over', f'x {M} done at once'); sync()
    check('no such day and days that are over stay here; done at once is done there', '2026-02-31 no such day' in lines() and not extra(day(-3)) and me()['days'][M]['ticks'].get(key(M, 'done at once')) == 1)

    # from the plan
    web({'days': {M: {'extra': {'dent': {'l': 'dentist', 't': '8:05', 'kind': 'tick', 'note': 'bring the card'}}}}}); sync(); check('written there, it is here', f'{M} 08:05 dentist' in lines())
    swap(f'{M} 08:05 dentist', f'{M} 08:05 dentist, upstairs'); sync(); check('a note of the plan is kept', extra(M)['dent'].get('note') == 'bring the card' and extra(M)['dent']['l'] == 'dentist, upstairs')
    web({'days': {M: {'extra': {'dent': {'l': 'other dentist', 't': '9:00'}}, 'ticks': {'dent': 1}}}}); sync(); check('changed and ticked there', f'x {M} 09:00 other dentist' in lines())
    web({'days': {M: {'extra': {'dent': None}, 'ticks': {'dent': None}}}}); sync(); check('taken away there', not any('dentist' in line for line in lines()))
    web({'rows': {'new': {'l': 'Stretch', 't': 'any time', 'kind': 'tick'}, 'say': {'l': 'only a word', 'kind': 'info'}}}); sync(); check('a new weekly row; one that only says something is no task', f'{T} Stretch' in lines() and not any('only a word' in line for line in lines()))
    check('nothing without a date was lost', {'buy bread', '# mine', 'call the other bank'} <= set(lines()))

    c = f'm{day(-1)[5:7]}{day(-1)[8:]}-new'
    web({'days': {T: {'extra': {c: {'l': 'Stretch', 't': 'any time', 'kind': 'tick', 'from': day(-1)}}}}}); sync(); sync(); check('carried over to a day that has it anyway: once in the list', lines().count(f'{T} Stretch') == 1, lines())
    swap(f'{T} Stretch', f'x {T} Stretch'); sync(); check('and its tick is for both', {'new', c} <= me()['days'][T]['ticks'].keys(), me()['days'][T])
    swap(f'x {T} Stretch', f'{T} Stretch'); sync(); check('and back', not {'new', c} & me()['days'][T]['ticks'].keys())
    web({'days': {T: {'extra': {c: None}}}}); sync(); check('one of them taken away there, the other one stays', lines().count(f'{T} Stretch') == 1)
    # both at once, and without the net
    write(*lines(), f'{M} both'); sync(); k = key(M, 'both')
    web({'days': {M: {'ticks': {k: 1}}}}); swap(f'{M} both', f'{M} both, changed here'); sync()
    check('ticked there while it was changed here: both count', f'x {M} both, changed here' in lines() and extra(M)[k]['l'] == 'both, changed here')
    server.terminate(); server.wait(); now = todo.read_text(); code, said = run('sync')
    check('without an answer the list stays as it is', code != 0 and todo.read_text() == now and 'Traceback' not in said, said)
    write(*lines(), f'{M} written offline'); swap(f'{T} Stretch', f'x {T} Stretch'); run('sync'); server = serve(); sync()
    check('and what was written meanwhile goes over later', key(M, 'written offline') and me()['days'][T]['ticks'].get('new') == 1)
    # a line that is written while the plan is asked
    real = paw.ask
    def slow(at, method, path, body=None):
        if method == 'PATCH': write(*lines(), 'written meanwhile')
        return real(at, method, path, body)
    web({'days': {M: {'extra': {'late': {'l': 'came late', 'kind': 'tick'}}}}}); write(*lines(), f'{M} one more'); paw.ask = slow; paw.sync(); paw.ask = real
    check('a line written at the same moment is not lost', {'written meanwhile', f'{M} came late', f'{M} one more'} <= set(lines()), lines()); sync(); check('nor doubled', lines().count(f'{M} one more') == 1 and [r['l'] for r in extra(M).values()].count('one more') == 1)
    keep = len(extra(M)); todo.rename(tmp / 'aside'); sync()
    check('a list that is gone does not empty the plan', len(extra(M)) == keep and f'{M} came late' in lines())
    # yesterday's rows go with their day; a tick that had not gone over yet still does
    known = tmp / 'state/aryshell/pawday-known.json'; k = json.loads(known.read_text()); Y = day(-1)
    k['tasks'][f'{Y} new'] = {'line': f'{Y} Stretch', 'done': False, 'there': f'{Y} Stretch'}; k['lines'].append(f'{Y} Stretch'); known.write_text(json.dumps(k)); write(*lines(), f'x {Y} Stretch'); sync()
    check('a weekly row goes with its day, its tick does not', f'x {Y} Stretch' not in lines() and me()['days'][Y]['ticks'] == {'new': 1})

    check('the other person and what both share is untouched', others() == before, list(before))
    check('it says how it stands', 'last compared' in run('status')[1])
    names = lambda: [one['name'] for one in paw.ask(phone, 'GET', f'api/u/{user}/devices')[0]]
    now = lines(); had = names(); code, said = run('off')
    check('off: the device is gone there, the list stays', 'desktop to-do' in had and names() == ['phone'] and lines() == now and not (tmp / 'state/aryshell/pawday.json').exists(), said)
    run('pair', link(user)); check('connected again, nothing is there twice', len(lines()) == len(set(lines())), lines())
    for one in paw.ask(phone, 'GET', f'api/u/{user}/devices')[0]:
        if one['name'] == 'desktop to-do': paw.ask(phone, 'DELETE', f'api/u/{user}/devices/{one["id"]}', {})
    now = todo.read_text(); run('sync'); run('sync')
    check('thrown out there, it says so once and leaves the list', todo.read_text() == now and (tmp / 'told').read_text().count('aryshell pawday') == 1 and 'aryshell pawday' in run('status')[1])
finally:
    server.terminate(); server.wait(); shutil.rmtree(tmp)
sys.exit(bool(failed))
