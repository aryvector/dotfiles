"""Which of the owner's programs work hardest, and the way to end one.
  busiest.py                          a line of JSON every two seconds, until nobody reads it: [{ name, pids: ["pid:start"], cpu, memory }]
                                      cpu in percent of the whole machine, memory in gigabytes
  busiest.py stop|kill <pid:start>... asks these to end, or ends them. The start time tells that a number still means the same process.
A program is a process with all its children that run the same file: a browser is one line, not forty. Two scripts are two programs,
also when one has started the other."""
import json, os, signal, sys, time
from pathlib import Path

tick, page, me = os.sysconf('SC_CLK_TCK'), os.sysconf('SC_PAGE_SIZE'), os.getuid()
# The session itself. Without one of these there is no desktop, so none of them is on the list.
SESSION = {'Hyprland', '.Hyprland-wrapped', 'start-hyprland', 'qs', 'quickshell', 'systemd', '(sd-pam)', 'uwsm', 'Xwayland', 'dbus-daemon', 'dbus-broker', 'dbus-broker-launch',
           'pipewire', 'pipewire-pulse', 'wireplumber', 'xdg-desktop-portal', 'xdg-desktop-portal-hyprland', 'xdg-desktop-portal-gtk', 'gnome-keyring-daemon', 'ssh-agent', 'gpg-agent', 'noctalia'}
# These run other programs: the file or the window says which.
HOSTS = ('python', 'node', 'electron', 'bash', 'sh', 'fish', 'zsh', 'perl', 'ruby', 'java', 'bwrap', 'wine')

def look(pid):
    """parent, start, work so far in ticks, the name of the file; None when it is gone, is somebody else's or is the kernel's."""
    base = Path('/proc', pid)
    try:
        if base.stat().st_uid != me: return
        text = (base / 'stat').read_text(errors='replace')
        name, rest = text[text.index('(') + 1:text.rindex(')')], text[text.rindex(')') + 2:].split()
        try: file = os.readlink(base / 'exe').removesuffix(' (deleted)')
        except OSError: file = name
        return {'pid': pid, 'parent': rest[1], 'start': rest[19], 'work': int(rest[11]) + int(rest[12]), 'file': file, 'comm': name}
    except (OSError, ValueError, IndexError): return

def script_of(one):
    try: words = Path('/proc', one['pid'], 'cmdline').read_text(errors='replace').split('\0')[1:]
    except OSError: words = []
    return next((w for w in words if w and not w.startswith('-')), '')

def called(one):
    name = os.path.basename(one['file'])
    if not name.startswith(HOSTS): return name
    script = script_of(one)
    if not script: return one['comm']
    path = Path(script)
    # .../code-oss/code.mjs, .../app.asar and .../main.js say less than their folder.
    return path.parent.name if path.suffix == '.asar' or path.stem in ('main', 'index', 'app', 'cli') and path.parent.name else path.stem or one['comm']

def memory(pid):
    # Without what it shares with others, or forty parts of a browser would count the same libraries forty times.
    try: size, held, shared = (Path('/proc', pid, 'statm').read_text().split() + ['0'] * 3)[:3]
    except (OSError, ValueError): return 0
    return max(0, int(held) - int(shared)) * page / 1e9

def total():
    with open('/proc/stat') as f: return sum(map(int, f.readline().split()[1:9]))

def everything(): return {pid: one for pid in os.listdir('/proc') if pid.isdigit() and (one := look(pid))}

def same(one, above):
    if one['file'] != above['file']: return False
    return not os.path.basename(one['file']).startswith(HOSTS) or script_of(one) in ('', script_of(above))

def root(one, all):
    while (above := all.get(one['parent'])) and same(one, above): one = above
    return one['pid']

def watch():
    before, then, mine = everything(), total(), str(os.getpid())
    time.sleep(.5)
    while True:
        all, now = everything(), total()
        found = {}
        for pid, one in all.items():
            if one['comm'] in SESSION or os.path.basename(one['file']) in SESSION or pid == mine: continue
            old, top = before.get(pid), root(one, all)
            entry = found.setdefault(top, {'name': '', 'pids': [], 'cpu': 0, 'memory': 0})
            entry['pids'].append(f"{pid}:{one['start']}")
            entry['cpu'] += one['work'] - (old['work'] if old and old['start'] == one['start'] else one['work'])
        for entry in found.values(): entry['cpu'] = round(100 * entry['cpu'] / max(1, now - then), 1)
        # Memory only of those that may be shown: it is the slow part.
        busy = sorted(found.items(), key=lambda e: -e[1]['cpu'])[:16]
        for top, entry in busy: entry['name'], entry['memory'] = called(all[top]), round(sum(memory(p.split(':')[0]) for p in entry['pids']), 2)
        print(json.dumps([entry for _, entry in busy]), flush=True)
        before, then = all, now
        time.sleep(2)

if __name__ == '__main__':
    if len(sys.argv) == 1:
        try: watch()
        except (BrokenPipeError, KeyboardInterrupt): os._exit(0)
    elif sys.argv[1] in ('stop', 'kill'):
        for word in sys.argv[2:]:
            pid, start = word.split(':')
            one = look(pid)
            if not one or one['start'] != start or one['comm'] in SESSION: continue
            try: os.kill(int(pid), signal.SIGKILL if sys.argv[1] == 'kill' else signal.SIGTERM)
            except ProcessLookupError: pass
    else: sys.exit(__doc__)
