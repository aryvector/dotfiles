"""Prints the installed games of Steam, Heroic, Lutris and Faugus as a JSON list, last played first. A missing launcher
is left out. Each: name, launcher, store, hours (0: unknown), last (seconds since 1970, 0: unknown), run (the command)."""
import json, os, re, sqlite3, sys
from datetime import datetime
from pathlib import Path

data = Path(os.environ.get('XDG_DATA_HOME') or Path.home() / '.local/share')
config = Path(os.environ.get('XDG_CONFIG_HOME') or Path.home() / '.config')

def game(name, launcher, run, store='', hours=0, last=0):
    return dict(name=name, launcher=launcher, store=store, hours=round(hours), last=int(last), run=run)
def read(file):
    try: return json.loads(file.read_text())
    except (OSError, ValueError): return {}

def seconds(iso): return datetime.fromisoformat(iso).timestamp() if iso else 0

def valve(file):
    """Valve's own format: "key" "value" and "key" { ... }. Keys in small letters."""
    top = here = {}
    above, key = [], None
    for quoted, brace in re.findall(r'"((?:[^"\\]|\\.)*)"|([{}])', file.read_text(errors='replace')):
        if brace == '{': above.append(here); here = here.setdefault(key, {}); key = None
        elif brace: here = above.pop() if above else top
        elif key is None: key = quoted.lower()
        else: here[key] = re.sub(r'\\(.)', r'\1', quoted); key = None
    return top

def steam():
    apps, played = data / 'Steam/steamapps', {}
    folders = {apps.resolve()} | {Path(f['path'], 'steamapps').resolve() for f in valve(apps / 'libraryfolders.vdf').get('libraryfolders', {}).values() if isinstance(f, dict) and 'path' in f}
    for file in data.glob('Steam/userdata/*/config/localconfig.vdf'):
        found = valve(file)
        for key in 'userlocalconfigstore', 'software', 'valve', 'steam', 'apps': found = found.get(key, {})
        played.update({k: v for k, v in found.items() if isinstance(v, dict)})
    for file in (f for folder in folders for f in folder.glob('appmanifest_*.acf')):
        app = valve(file).get('appstate', {}); ident = app.get('appid', '')
        if not ident.isdigit() or not app.get('name') or re.match('Proton|Steam Linux Runtime|Steamworks Common', app['name']): continue
        mine = played.get(ident, {})
        yield game(app['name'], 'steam', ['steam', 'steam://rungameid/' + ident], hours=int(mine.get('playtime', 0)) / 60,
                   last=max(int(mine.get('lastplayed', 0)), int(app.get('lastplayed', 0))))

def heroic():
    home = config / 'heroic'
    def listed(file):
        """The games in a file: a list, a list under some key, or one entry per game."""
        part = read(home / file)
        if isinstance(part, dict): part = next((v for v in part.values() if isinstance(v, list)), part.values())
        return [g for g in part if isinstance(g, dict)]
    titles = {g.get('app_name'): g.get('title') for store in ('legendary', 'gog', 'nile') for g in listed(f'store_cache/{store}_library.json')}
    times = read(home / 'store/timestamp.json')
    for store, runner, file in (('epic', 'legendary', 'legendaryConfig/legendary/installed.json'), ('gog', 'gog', 'gog_store/installed.json'),
                                ('amazon', 'nile', 'nile_config/nile/installed.json'), ('', 'sideload', 'sideload_apps/library.json')):
        for g in listed(file):
            ident = g.get('app_name') or g.get('appName') or g.get('id')
            if not ident or not re.fullmatch(r'[\w.-]+', ident) or g.get('is_dlc') or g.get('is_installed') is False: continue
            time = times.get(ident, {})
            yield game(g.get('title') or titles.get(ident) or ident, 'heroic', ['heroic', '--no-gui', f'heroic://launch?appName={ident}&runner={runner}'], store,
                       (time.get('totalPlayed') or 0) / 60, seconds(time.get('lastPlayed')))

def lutris():
    with sqlite3.connect(f'file:{data}/lutris/pga.db?mode=ro', uri=True) as db:
        for ident, name, store, hours, last in db.execute('select id, name, service, playtime, lastplayed from games where installed = 1'):
            yield game(name, 'lutris', ['lutris', f'lutris:rungameid/{int(ident)}'], store or '', float(hours or 0), last or 0)

def faugus():
    for g in json.loads((data / 'faugus-launcher/games.json').read_text()):
        if g.get('hidden') or not g.get('gameid'): continue
        yield game(g['title'], 'faugus', ['faugus-launcher', '--game', g['gameid']], hours=int(g.get('playtime') or 0) / 3600, last=seconds(g.get('last_played')))

games = []
for launcher in steam, heroic, lutris, faugus:
    try: games += launcher()
    except FileNotFoundError: pass
    except (OSError, ValueError, TypeError, KeyError, AttributeError, sqlite3.Error) as e:   # a format this does not know
        if not isinstance(e, sqlite3.OperationalError): print(launcher.__name__, type(e).__name__, file=sys.stderr)
print(json.dumps(sorted(games, key=lambda g: (-g['last'], g['name'].lower()))))
