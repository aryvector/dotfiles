"""Which program opens what: browser, files, editor, pictures, video, and the terminals there are.
  programs.py               a JSON object: { kind: { now: id, all: [{ id, name, run }] } }
  programs.py <kind> <id>   from now on this one, for every type of that kind it says it can open; then the same object"""
import json, os, re, shlex, subprocess, sys
from pathlib import Path

home = Path.home()
folders = [Path(os.environ.get('XDG_DATA_HOME') or home / '.local/share')] + [Path(p) for p in (os.environ.get('XDG_DATA_DIRS') or '/usr/local/share:/usr/share').split(':') if p]
# kind: the type that tells who can do it, and which types change with it
kinds = {
    'browser': ('x-scheme-handler/http', r'x-scheme-handler/https?|text/html|application/xhtml\+xml'),
    'files': ('inode/directory', r'inode/directory'),
    'editor': ('text/plain', r'text/(?!html)[^/]+|application/(json|toml|yaml|x-yaml|x-shellscript|xml)'),
    'pictures': ('image/png', r'image/.+'),
    'video': ('video/mp4', r'video/.+'),
}

def read(path):
    """The [Desktop Entry] part as a dict. Not configparser: a value may hold % and the names of keys have capitals."""
    found, inside = {}, False
    for line in path.read_text(errors='replace').splitlines():
        if line.startswith('['): inside = line.strip() == '[Desktop Entry]'
        elif inside and '=' in line and not line.startswith('#'):
            key, value = line.split('=', 1)
            found.setdefault(key.strip(), value.strip())
    return found

entries = {}
for folder in folders:
    base = folder / 'applications'
    for path in sorted(base.rglob('*.desktop')) if base.is_dir() else []:
        name = str(path.relative_to(base)).replace('/', '-')
        if name in entries: continue            # the first folder counts
        try: entries[name] = read(path)
        except OSError: pass

def words(entry, key): return [w for w in entry.get(key, '').split(';') if w]
def shown(entry): return entry.get('NoDisplay') != 'true' and entry.get('Hidden') != 'true' and entry.get('Type', 'Application') == 'Application'
def can(kind, entry):
    if kind == 'terminal': return 'TerminalEmulator' in words(entry, 'Categories') and bool(run(entry))
    groups = words(entry, 'Categories')
    if kind == 'editor' and 'TextEditor' in groups: return True       # Code is one and does not say that it opens text
    if kinds[kind][0] not in words(entry, 'MimeType'): return False
    # A browser opens pictures too, and an editor folders. Nobody looks for them there.
    return {'files': 'FileManager' in groups, 'browser': 'WebBrowser' in groups}.get(kind, 'WebBrowser' not in groups)
def run(entry):
    try: first = shlex.split(entry.get('Exec', ''))[0]
    except (ValueError, IndexError): return ''
    return '' if os.path.basename(first) in ('env', 'flatpak') else first      # one word is not enough to start these
# Without DISPLAY: xdg-mime asks the X server which desktop this is, and one that does not answer would hold it forever.
bare = {k: v for k, v in os.environ.items() if k != 'DISPLAY'}
def ask(*cmd): return subprocess.run(['xdg-mime', *cmd], capture_output=True, text=True, env=bare, stdin=subprocess.DEVNULL)

if len(sys.argv) == 3:
    kind, name = sys.argv[1:]
    if kind not in kinds or name not in entries: sys.exit(f'{name}: no such program for {kind}')
    wanted = {kinds[kind][0], *(w for w in words(entries[name], 'MimeType') if re.fullmatch(kinds[kind][1], w))}
    done = ask('default', name, *sorted(wanted))
    if done.returncode: sys.exit(done.stderr.strip() or 'xdg-mime could not change it')

answer = {}
for kind in [*kinds, 'terminal']:
    now = ask('query', 'default', kinds[kind][0]).stdout.strip() if kind in kinds else ''
    names = [n for n, e in entries.items() if shown(e) and can(kind, e) or n == now]
    rows = [{'id': n, 'name': entries[n].get('Name', n), 'run': run(entries[n])} for n in names if n in entries]
    answer[kind] = {'now': now, 'all': sorted(rows, key=lambda r: r['name'].lower())}
print(json.dumps(answer))
