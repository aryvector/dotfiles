"""Programs outside the shell follow the theme.

aryshell apps on       terminal, prompt, btop, GTK, Qt, Dolphin, Code, icons and cursor follow the theme from now on
aryshell apps off      undo: every file and setting is as it was before, also how Dolphin shows folders
aryshell theme [<id>] [--light|--dark] [--cursor <id>] [--icons <id>] [--fetch <id>]
                       another theme, or one part from another theme ("own": from the theme itself); no words: what is set
aryshell light, aryshell dark
aryshell apps follow   somebody else has changed the choice in state.json
aryshell gen           fill the templates again, after a change to a theme.json

What is chosen stands in <state>/aryshell/state.json: theme, look, and mix: { theme: { cursor, icons, fetch } }.

Each configuration file gets one marked block or a few keys. The file as it was is copied to
<state>/aryshell/backup/<date>/ first, and `apps off` puts it back, or takes only our lines out if you changed it since.
"""
import contextlib, fcntl, hashlib, json, os, re, shutil, signal, subprocess, sys, time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import render
from render import LOOKS, data, link, repo, write

home = Path.home()
config = Path(os.environ.get('XDG_CONFIG_HOME') or home / '.config')
share = data.parent
state = Path(os.environ.get('XDG_STATE_HOME') or home / '.local/state') / 'aryshell'
run = Path(os.environ.get('XDG_RUNTIME_DIR') or state) / 'aryshell'
CURSOR_SIZE = 28
PARTS = ('cursor', 'icons', 'fetch')
EDITORS = (('Code - OSS', '.vscode-oss'), ('VSCodium', '.vscode-oss'), ('Code', '.vscode'))
NOCTALIAS = [config / f for f in ('kitty/kitty.conf', 'btop/btop.conf', 'alacritty/alacritty.toml', 'gtk-3.0/gtk.css', 'gtk-4.0/gtk.css', 'qt6ct/qt6ct.conf', 'kdeglobals')]
EXTENSION = 'aryshell.theme'
EDITOR_KEYS = ('window.autoDetectColorScheme', 'workbench.preferredDarkColorTheme', 'workbench.preferredLightColorTheme', 'workbench.colorTheme', 'workbench.colorCustomizations', 'editor.fontFamily', 'chat.editor.fontFamily', 'chat.fontFamily', 'windowColors.theme')
# How Code is laid out where code.css can paint it (code.sh). A value of the owner's own wins.
LAYOUT = {'window.title': '${dirty}${activeEditorShort}${separator}${rootName}', 'window.titleBarStyle': 'native', 'window.customTitleBarVisibility': 'never', 'window.menuBarVisibility': 'toggle', 'window.zoomLevel': 1, 'workbench.activityBar.location': 'bottom', 'breadcrumbs.enabled': False, 'window.menuStyle': 'custom', 'workbench.tree.indent': 14,
          'editor.lineHeight': 1.8, 'editor.renderLineHighlight': 'all', 'editor.guides.indentation': False, 'editor.bracketPairColorization.enabled': False, 'terminal.integrated.drawBoldTextInBrightColors': False}
# The map of the code at the right, off unless theme.json says apps.map. The words behind it tell our line from one the owner writes.
NO_MAP = '"editor.minimap.enabled": false /* not in this theme */'
PAINTED = Path('/usr/bin/code-oss')
IFACE = 'org.gnome.desktop.interface'

kept = state / 'apps.json'
now = {'follow': False, 'on': False, 'files': {}, 'settings': {}, 'links': []}
if kept.is_file(): now.update(json.loads(kept.read_text()))
def save(): write(kept, json.dumps(now, indent=1))
def chosen():
    try: read = json.loads((state / 'state.json').read_text())
    except (OSError, ValueError): read = {}
    return read if isinstance(read, dict) else {}
def known(): return {t['id'] for t in render.themes()}
def theme(): return next((t for t in (chosen().get('theme'),) if t in known()), 'menu')
def look(): return 'light' if chosen().get('look') == 'light' else 'dark'
def tone():
    """What websites and programs hear. The light look of koma is a dark room too: "scheme": "dark" in its apps."""
    return 'dark' if next((t for t in render.themes() if t['id'] == theme()), {}).get('apps', {}).get('scheme') == 'dark' else look()
def mixed(name): return str(((chosen().get('mix') or {}).get(theme()) or {}).get(name)).partition(':')[0]
def cursor():
    """The name of its icon theme. A theme may have more cursors than one: samurai:katana is shell/themes/samurai/cursor-katana."""
    kind = str(((chosen().get('mix') or {}).get(theme()) or {}).get('cursor')).partition(':')[2]
    return f'rice-{part("cursor")}' + (f'-{kind}' if mixed('cursor') == part('cursor') and kind in kinds(part('cursor')) else '')
def pointer_size():
    """What the settings keep for this cursor. The file may have been edited by hand."""
    sizes = chosen().get('pointers'); size = sizes.get(cursor().removeprefix('rice-')) if isinstance(sizes, dict) else None
    return min(64, max(16, size)) if type(size) is int else CURSOR_SIZE
def kinds(id): return [d.name[7:] for d in (repo / 'shell/themes' / id).glob('cursor-*')]
def part(name): return mixed(name) if mixed(name) in known() else theme()
def quiet(*cmd): return subprocess.run(cmd, capture_output=True, text=True).stdout.strip() if shutil.which(cmd[0]) else ''


# ---- files that belong to somebody else

def digest(path): return hashlib.sha256(path.read_bytes()).hexdigest() if path.is_file() else ''
def edit(path, change):
    """Change the text of a file, after keeping a copy of the file as it was."""
    path = Path(os.path.realpath(path))
    old = path.read_text() if path.is_file() else ''
    new = change(old)
    if new == old: return
    mine = now['files'].setdefault(str(path), {'copy': None, 'keys': {}})
    if mine.get('wrote') and digest(path) != mine['wrote']: mine['theirs'] = True   # its owner was here since: the copy is too old
    if 'wrote' not in mine:
        if path.is_file():
            where = state / 'backup' / now['date'] / str(path).lstrip('/')
            where.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(path, where)
            mine['copy'] = str(where)
        mine['wrote'] = ''
        save()   # before the file changes, so that a crash here can be undone
    mode = path.stat().st_mode if path.exists() else None
    write(path, new)
    if mode: path.chmod(mode)
    mine['wrote'] = digest(path)

def without(text, a, b): return re.sub(rf'\n?[^\n]*{re.escape(a)}aryshell:begin.*?aryshell:end[^\n]*(?=\n|$)', '', text, count=1, flags=re.S)
def block(path, lines, a='# ', b='', place=None):
    """Our lines between two marks, at the end of the file or where place(text) says."""
    def change(text):
        text = without(text, a, b)
        at = place(text) if place else len(text.rstrip('\n'))
        rest = text[at:] if text[at:].startswith('\n') else '\n' + text[at:]   # never behind our mark: it goes with its line
        return text[:at] + '\n' * (at > 0) + f'{a}aryshell:begin{b}\n{lines}\n{a}aryshell:end{b}' + rest
    edit(path, change)

def set_key(text, section, key, value, before=None):
    """key=value in an ini file, by lines, so that nothing else moves. value None: no such line. before[key] gets the old line."""
    lines = text.split('\n')
    start = 0
    if section:
        head = section if section.startswith('[') else f'[{section}]'
        start = next((i + 1 for i, line in enumerate(lines) if line.strip() == head), None)
        if start is None:
            if value is None: return text
            lines = [*'\n'.join(lines).rstrip('\n').split('\n'), '', head, ''] if text.strip() else [head, '']
            start = len(lines) - 1
    end = next((i for i in range(start, len(lines)) if lines[i].startswith('[')), len(lines))
    at = next((i for i in range(start, end) if re.match(rf'\s*{re.escape(key)}\s*=', lines[i])), None)
    if before is not None: before.setdefault(f'{section}\n{key}', lines[at] if at is not None else None)
    if value is None:
        if at is not None: del lines[at]
    elif at is not None: lines[at] = value
    else:
        while end > start and not lines[end - 1].strip(): end -= 1
        lines.insert(end, value)
    return '\n'.join(lines)
def keys(path, values, gap=''):
    path = Path(os.path.realpath(path))
    mine = now['files'].setdefault(str(path), {'copy': None, 'keys': {}})
    def change(text):
        for (section, key), value in values.items(): text = set_key(text, section, key, f'{key}{gap}={gap}{value}', mine['keys'])
        return text
    edit(path, change)

def put_back():
    for name, mine in now['files'].items():
        path = Path(name)
        if 'wrote' not in mine: continue
        if digest(path) in (mine['wrote'], '') and not mine.get('theirs'):
            if mine['copy']: write(path, Path(mine['copy']).read_bytes()); shutil.copystat(mine['copy'], path)
            else: path.unlink(missing_ok=True)
            continue
        # Changed since then by its owner or by its program: take out our lines only.
        text = path.read_text()
        if path.name == 'extensions.json': write(path, listed(text)); continue
        if path.name == 'settings.json': write(path, ungrown(text)); continue
        for a, b in (('# ', ''), ('/* ', ' */'), ('// ', '')): text = without(text, a, b)
        text = re.sub(r'(?m)^#aryshell# ', '', text)
        text = re.sub(r'(?m)^/\* aryshell: (.*) \*/$', r'\1', text)
        text = re.sub(rf',? ?"{re.escape(str(data))}/current/alacritty.toml"', '', text)
        for where, line in mine['keys'].items(): text = set_key(text, *where.split('\n'), line)
        for head in {where.split('\n')[0] for where, line in mine['keys'].items() if line is None and where[0] != '\n'}:   # and no empty part of ours
            text = re.sub(rf'\n*^{re.escape(head if head[0] == "[" else f"[{head}]")}\n+(?=\[|\Z)', lambda m: '\n\n' if m.end() < len(m.string) and m.start() else '\n' * bool(m.start()), text, count=1, flags=re.M)
        write(path, text)
    now['files'] = {}

def end_of_values(text):
    """Where the last value in the outermost { } of a JSON file with comments ends."""
    last = end = i = 0
    while i < len(text):
        if text[i] == '"':
            i += 1
            while i < len(text) and text[i] != '"': i += 1 + (text[i] == '\\')
        elif text.startswith('//', i): i = (text.find('\n', i) + len(text) + 1) % (len(text) + 1); continue
        elif text.startswith('/*', i): i = text.index('*/', i) + 2; continue
        if i < len(text) and not text[i].isspace():
            if text[i] == '}': end = last
            last = i + 1
        i += 1
    return end

def ungrown(text):
    """Code's settings without our block. Code puts a new setting behind the last one, so in the block: that one stays."""
    found = re.search(r'\n?[^\n]*// aryshell:begin\n(.*?)\n[^\n]*aryshell:end[^\n]*(?=\n|$)', text, re.S)
    if not found: return text
    text, after = text[:found.start()], text[found.end():]
    if end_of_values('{' + after) > 1:   # a line written by hand behind the block: its comma stood in the block
        at = end_of_values(text + '\n}')
        if at and text[at - 1] not in '{,': text = f'{text[:at]},{text[at:]}'
    text += after
    layout = [NO_MAP, *(f'{json.dumps(k)}: {json.dumps(v)}' for k, v in LAYOUT.items())]
    theirs = '\n'.join(l for l in found[1].split('\n') if l.strip().rstrip(',') not in ('', *layout) and not l.strip().startswith(tuple(f'"{k}":' for k in EDITOR_KEYS))).rstrip().rstrip(',')
    if not theirs: return text
    at = end_of_values(text)
    return f'{text[:at]}{"" if text[:at].rstrip()[-1] in "{," else ","}\n{theirs}{text[at:]}'


# ---- what goes where

def own_links():
    if PAINTED.is_file():
        yield data / 'code.sh', repo / 'apps/code.sh'
        yield data / 'code.css', data / 'current/code.css'
    yield share / 'fonts/aryshell', repo / 'apps/fonts'               # for code, the same in every theme
    yield config / 'fastfetch/config.jsonc', data / 'fetch/config.jsonc'
    for theme in render.themes():
        t = theme['id']
        yield share / f'icons/rice-{t}', repo / f'shell/themes/{t}/cursor'
        for kind in kinds(t):      # one in <data>/cursors/<theme>-<kind> goes before: drawings that may be used here but not passed on
            mine = data / f'cursors/{t}-{kind}'
            yield share / f'icons/rice-{t}-{kind}', mine if mine.is_dir() else repo / f'shell/themes/{t}/cursor-{kind}'
        yield share / f'fonts/aryshell-{t}', repo / f'shell/themes/{t}/fonts'
        for l in LOOKS:
            yield share / f'icons/aryshell-{t}-{l}', data / f'gen/{t}-{l}/icons'
            # One for each look: Dolphin keeps the text it began with and reads the rest again later, and would mix two looks.
            yield share / f'color-schemes/aryshell-{t}-{l}.colors', data / f'gen/{t}-{l}/kde.colors'
            yield share / f'themes/aryshell-{t}-{l}', data / f'gen/{t}-{l}/gtk-theme'

def letters():
    """The letters of code, those of menus and buttons, and their size: fonts.mono of the theme, or apps.mono, apps.ui and apps.size."""
    t = next(t for t in render.themes() if t['id'] == theme()); mono = t.get('fonts', {}).get('mono', 'JetBrains Mono')
    own = t.get('apps', {})
    return own.get('mono', mono), own.get('ui', mono), own.get('size', 10)

@contextlib.contextmanager
def fonts_change():
    """Around every change to the links in the font folder. fontconfig tells by the time of a folder, in whole seconds, whether its
    list of fonts is still right. A program that looks in the second of a change would keep the old list for good, so the folder
    gets a second that it never had and in which nobody has looked."""
    folder = share / 'fonts'
    changed_at = lambda: folder.stat().st_mtime_ns if folder.is_dir() else 0
    before = changed_at()
    yield
    if changed_at() not in (0, before): os.utime(folder, (max(int(time.time()), before // 10**9) + 1,) * 2)

def settle():
    """Everything that is the same for all themes."""
    with fonts_change():
        for path, target in own_links():
            if os.path.lexists(path) and str(path) not in now['links']: continue   # somebody's own: left alone
            if str(path) not in now['links']: now['links'].append(str(path)); save()
            link(path, target)
    here = data / 'current'
    mono, ui, size = letters()
    if (config / 'kitty').is_dir(): block(config / 'kitty/kitty.conf', f'include {here}/kitty.conf')
    if (config / 'fish').is_dir(): block(config / 'fish/config.fish', f'source "{data}/aryshell.fish"')
    if shutil.which('btop') and (config / 'btop/btop.conf').is_file():
        link_own(config / 'btop/themes/aryshell.theme', here / 'btop.theme')
        keys(config / 'btop/btop.conf', {('', 'color_theme'): '"aryshell"'}, ' ')
    alacritty = config / 'alacritty/alacritty.toml'
    if alacritty.is_file():
        def change(text):   # its own colours would win over an imported file
            out, colours = [], False
            for line in text.split('\n'):
                if line.startswith('['): colours = line.startswith('[colors')
                out.append(f'#aryshell# {line}' if colours and line.strip() else line)
            text = '\n'.join(out)
            if f'{here}/alacritty.toml' in text: return text
            text, n = re.subn(r'(?m)^(import\s*=\s*\[[^\]]*?),?\s*\]', lambda m: f'{m[1]}{"" if m[1].rstrip().endswith("[") else ", "}"{here}/alacritty.toml"]', text, count=1)
            return text if n else set_key(text, 'general', 'import', f'import = ["{here}/alacritty.toml"]')
        edit(alacritty, change)
    # The colours Noctalia adds for GTK rank above every theme. As a comment it still finds its line and does not add it again.
    for css in (config / 'gtk-3.0/gtk.css', config / 'gtk-4.0/gtk.css'):
        if css.is_file(): edit(css, lambda text: re.sub(r'(?m)^@import url\("noctalia\.css"\);$', r'/* aryshell: \g<0> */', text))
    # GTK 4 reads this when a program starts. GTK 3 gets a whole theme instead, which can change while it runs.
    after_imports = lambda text: max((m.end() for m in re.finditer(r'@import[^;]*;.*', text)), default=0)
    block(config / 'gtk-4.0/gtk.css', f'@import url("file://{here}/gtk4.css");', '/* ', ' */', after_imports)
    icon = f'aryshell-{part("icons")}-{look()}'
    if shutil.which('qt6ct') or (config / 'qt6ct').is_dir():
        keys(config / 'qt6ct/qt6ct.conf', {('Appearance', 'color_scheme_path'): here / 'qt.conf', ('Appearance', 'custom_palette'): 'true', ('Appearance', 'icon_theme'): icon,
                                           ('Interface', 'stylesheets'): here / 'qt.qss', **{('Fonts', k): f'"{family},{size},-1,5,400,0,0,0,0,0,0,0,0,0,0,1"' for k, family in (('general', ui), ('fixed', mono))}})
    kde, section = {('Icons', 'Theme'): icon}, ''
    for line in (here / 'kde.colors').read_text().split('\n'):
        if line.startswith('['): section = line
        elif '=' in line: kde[(section, line.split('=')[0])] = line.split('=', 1)[1]
    keys(config / 'kdeglobals', kde)
    if shutil.which('dolphin') or (config / 'dolphinrc').is_file(): file_manager()
    keys(home / '.icons/default/index.theme', {('Icon Theme', 'Inherits'): cursor()})
    editor_settings()

def editor_settings():
    mono = letters()[0]
    themed = next(t for t in render.themes() if t['id'] == theme()).get('apps', {})
    for name, folder in EDITORS:
        if not (config / name / 'User').is_dir(): continue
        ours = dict(zip(EDITOR_KEYS, (True, 'aryshell dark', 'aryshell light', f'aryshell {tone()}', {}, *[f"'IBM Plex Mono', '{mono}', monospace"] * 2, f"'{mono}', monospace", 'remove')))   # the last one: the extension Window Colors paints over every theme
        def change(text):   # behind their own values: the last one counts
            text = ungrown(text) if text.strip() else '{\n}\n'
            painted = name == 'Code - OSS' and PAINTED.is_file()
            layout = {k: v for k, v in LAYOUT.items() if f'"{k}"' not in text} if painted else {}
            # First of all lines: Code puts a new setting behind the value of the last one, before a comment there.
            no_map = [f'    {NO_MAP}'] if painted and not themed.get('map') and '"editor.minimap.enabled"' not in text else []
            lines = ',\n'.join(no_map + [f'    {json.dumps(k)}: {json.dumps(v)}' for k, v in {**ours, **layout}.items()])
            at = end_of_values(text)
            comma = '' if text[:at].rstrip()[-1] in '{,' else '    ,\n'
            rest = text[at:] if text[at:].startswith('\n') else '\n' + text[at:]
            return f'{text[:at]}\n    // aryshell:begin\n{comma}{lines}\n    // aryshell:end{rest}'
        edit(config / name / 'User/settings.json', change)

def file_manager():
    """Dolphin as the theme draws it: a list or icons, their size and font. It reads this when it starts, the view with every folder."""
    f, theirs = (render.values(next(t for t in render.themes() if t['id'] == name), look())['files'] for name in (theme(), part('icons')))
    font = f'{f["font"]},{f["size"]},-1,5,400,0,0,0,0,0,0,0,0,0,0,1'
    icons, rows = f['icon'], theirs['row'] if (repo / f'apps/icons/{part("icons")}/row-folder.svg').exists() else 22   # the drawings for lines have one size
    keys(config / 'dolphinrc', {
        ('UiSettings', 'ColorScheme'): f'aryshell-{theme()}-{look()}', ('General', 'ShowStatusBar'): 'FullWidth',
        ('[MainWindow][Toolbar mainToolBar]', 'ToolButtonStyle'): 'IconOnly', ('[MainWindow][Toolbar mainToolBar]', 'IconSize'): 16,
        ('PlacesPanel', 'IconSize'): render.PLACE, ('KFileDialog Settings', 'Places Icons Static Size'): render.PLACE,   # Dolphin copies the one to the other
        **{(mode, key): value for mode, size in (('DetailsMode', rows), ('IconsMode', icons))
           for key, value in (('UseSystemFont', 'false'), ('ViewFont', font), ('IconSize', size), ('PreviewSize', size))}, ('DetailsMode', 'LeftPadding'): 8})
    details = f['view'] == 'details'
    arrange({('Dolphin', 'ViewMode'): int(details), ('Dolphin', 'PreviewsShown'): 'false' if details else 'true',
             ('Dolphin', 'VisibleRoles'): ','.join(('CustomizedDetails', 'Details_text', *(f'Details_{c}' for c in f['columns']))) if details else 'Icons_text',
             ('Dolphin', 'HeaderColumnWidths'): ','.join(map(str, f['widths']))})

VIEW = 'user.kde.fm.viewproperties#1'   # the name of the attribute in which Dolphin keeps how a folder is shown
def view_of(folder):
    try: return os.getxattr(folder, VIEW).decode()
    except OSError: return None
def show_view(folder, text):
    if text is not None: os.setxattr(folder, VIEW, text.encode())
    elif view_of(folder) is not None: os.removexattr(folder, VIEW)

def arrange(values):
    """How all folders are shown. Dolphin keeps it as an ini file in an attribute of this folder."""
    folder = share / 'dolphin/view_properties/global'
    mine, old = now.get('view'), view_of(folder)
    want = {f'{section}\n{key}': f'{key}={value}' for (section, key), value in values.items()}
    if mine and mine.get('ours') == want: return   # what its owner has changed since stays until the next theme
    if not mine:
        made = next((str(p) for p in (*reversed(folder.parents), folder) if not p.exists()), None)
        folder.mkdir(parents=True, exist_ok=True)
        mine = now['view'] = {'text': old, 'keys': {}, 'made': made}; save()
    text = old if old is not None else '[Dolphin]\nVersion=4\n'
    for where, line in want.items(): text = set_key(text, *where.split('\n'), line, mine['keys'])
    try: show_view(folder, text)
    except OSError: keys(folder / '.directory', values)   # a file system without attributes: then Dolphin reads this file
    mine.update(ours=want, wrote=text); save()

def view_back():
    mine, folder = now.pop('view', None), share / 'dolphin/view_properties/global'
    if not mine: return
    text = view_of(folder)
    if text == mine.get('wrote'): text = mine['text']
    elif text is not None:   # arranged anew by its owner: only what is still ours goes back
        for where, line in mine.get('ours', {}).items():
            if line in text.split('\n'): text = set_key(text, *where.split('\n'), mine['keys'][where])
    if folder.is_dir(): show_view(folder, text)
    if mine['made'] and text is None and folder.is_dir():
        for p in (folder, *folder.parents):   # the folders we made, while nothing is in them
            if any(p.iterdir()): break
            p.rmdir()
            if str(p) == mine['made']: break

def link_own(path, target):
    if os.path.lexists(path) and str(path) not in now['links']: return
    if str(path) not in now['links']: now['links'].append(str(path)); save()
    link(path, target)

def editor_theme():
    """An extension with the two looks. Code watches these files ("_watch"), so an open window changes too."""
    for folder in {f for n, f in EDITORS if (config / n / 'User').is_dir()}:
        out = home / folder / f'extensions/{EXTENSION}-1.0.0'
        if str(out) not in now['links']: now['links'].append(str(out)); save()
        write(out / 'package.json', json.dumps({
            'name': 'theme', 'displayName': 'aryshell', 'publisher': 'aryshell', 'version': '1.0.0', 'engines': {'vscode': '^1.70.0'}, 'categories': ['Themes'],
            'contributes': {'themes': [{'label': f'aryshell {l}', 'uiTheme': 'vs' if l == 'light' else 'vs-dark', 'path': f'./themes/{l}.json', '_watch': True} for l in LOOKS]}}, indent=1))
        for l in LOOKS: write(out / f'themes/{l}.json', (data / f'gen/{theme()}-{l}/code.json').read_bytes())
        # Code only sees a new folder by itself while it keeps no list of what is installed.
        entry = {'identifier': {'id': EXTENSION}, 'version': '1.0.0', 'location': {'$mid': 1, 'path': str(out), 'scheme': 'file'}, 'relativeLocation': out.name}
        if (out.parent / 'extensions.json').is_file(): edit(out.parent / 'extensions.json', lambda text: listed(text, entry))

def newtab():
    """The new tab page of Brave, an extension the owner loads once. An open page reads theme.json again, so it is written last."""
    out, t = data / 'newtab', next(t for t in render.themes() if t['id'] == theme())
    v, own = render.values(t, look()), repo / 'shell/themes' / theme()
    for f in (repo / 'apps/newtab').iterdir(): write(out / f.name, f.read_bytes())
    fonts = [p for f in (*t.get('fonts', {}).get('files', ()), '../menu/fonts/JetBrainsMono.ttf') if (p := own / f).is_file()]
    found = [line.split('\t') for line in quiet('fc-scan', '-f', '%{file}\t%{family}\n', *map(str, fonts)).splitlines()]
    def font(family): return Path(next((file for file, names in found if family in names.split(',')), None) or quiet('fc-match', '-f', '%{file}', family))
    files = {name: font(v[name]) for name in ('display', 'mono')}
    hung = (chosen().get('wallpaper') or {}).get(theme(), t.get('picture')) or ''
    wall = data / theme() / hung if hung and '/' not in hung else None
    if wall and look() == 'light':      # of a picture for both looks, the one for this look
        stem = wall.stem.removesuffix('-dark'); wall = next((p for end in ('light', 'day') for p in wall.parent.glob(f'{stem}-{end}.*')), wall)
    if wall and wall.is_file(): files['wall'] = wall
    for name, p in files.items(): write(out / (name + p.suffix), p.read_bytes())
    css = own / 'newtab.css'
    write(out / 'theme.json', json.dumps({
        'name': t['name'], 'css': css.read_text() if css.is_file() else '', 'colours': {'text': v['fg'], **{k: v[k] for k in ('page', 'edge', 'slab', 'onSlab', 'accText', 'muted')}},
        'files': {name: f'{name}{p.suffix}?{digest(p)[:12]}' for name, p in files.items()}}, indent=1))

def editor_start():
    """The entries of Code in the menu, with our start script."""
    for entry in Path('/usr/share/applications').glob('code*.desktop') if PAINTED.is_file() else ():
        text, ours = entry.read_text(), share / 'applications' / entry.name
        if not re.search(r'(?m)^Exec=code-oss\b', text) or os.path.lexists(ours) and str(ours) not in now['links']: continue
        if str(ours) not in now['links']: now['links'].append(str(ours)); save()
        write(ours, re.sub(r'(?m)^Exec=code-oss\b', lambda m: f'Exec={data}/code.sh', text))

def editor_entry():
    """`aryshell edit` in the menu, and under the right mouse button in Dolphin. It opens no kind of file by itself."""
    if not shutil.which('nvim'): return
    ours, click = share / 'applications/aryshell-code.desktop', share / 'kio/servicemenus/aryshell-code.desktop'
    for f in (ours, click):
        if str(f) not in now['links']: now['links'].append(str(f)); save()
    write(ours, f"""[Desktop Entry]
Type=Application
Name=Code in Neovim
GenericName=Text editor
Comment=An editor that works like Code, in a terminal
Exec="{repo}/bin/aryshell" edit %F
Icon=aryshell-code
StartupWMClass=aryshell-code
Categories=Development;TextEditor;
Keywords=code;nvim;vim;text;
""")
    write(click, f"""[Desktop Entry]
Type=Service
MimeType=text/plain;application/x-zerosize;inode/directory;
Actions=edit
X-KDE-Priority=TopLevel

[Desktop Action edit]
Name=Open in Neovim
Icon=aryshell-code
Exec="{repo}/bin/aryshell" edit %F
""")
    click.chmod(0o755)   # Dolphin leaves out one in a home folder that may not run

def listed(text, entry=None):
    """Code's list of extensions with ours in it, or without."""
    rest = [e for e in json.loads(text) if e['identifier']['id'] != EXTENSION]
    return json.dumps(rest + [entry] * bool(entry), separators=(',', ':'), ensure_ascii=False)

def setting(key, value):
    old = quiet('gsettings', 'get', IFACE, key)
    if not old or old.strip("'") == str(value): return
    now['settings'].setdefault(key, old); save()
    quiet('gsettings', 'set', IFACE, key, str(value))

def session(p):
    """The runtime folder a program was started with. btop's is closed to us, so its parent answers."""
    try: return next((v[16:] for v in (p / 'environ').read_bytes().split(b'\0') if v.startswith(b'XDG_RUNTIME_DIR=')), b'').decode()
    except PermissionError: return session(Path('/proc') / re.search(r'PPid:\s*(\d+)', (p / 'status').read_text())[1])

def tell(name, number):
    """Send a signal to a program of this session, if it listens: one that is still starting would die of it."""
    for p in Path('/proc').glob('[0-9]*'):
        try:
            if (p / 'comm').read_text().strip() != name or session(p) != os.environ.get('XDG_RUNTIME_DIR'): continue
            waits = re.findall(r'Sig(?:Cgt|Blk):\s*(\w+)', (p / 'status').read_text())   # kitty blocks it and reads it from a file
            if any(int(w, 16) >> number - 1 & 1 for w in waits): os.kill(int(p.name), number)
        except (OSError, TypeError): pass

def open_editors():
    """Every Code - OSS with a window in this session, and how it was started."""
    if not PAINTED.is_file() or not os.environ.get('HYPRLAND_INSTANCE_SIGNATURE'): return
    for pid in {w['pid'] for w in json.loads(quiet('hyprctl', 'clients', '-j') or '[]')}:
        try: words = Path(f'/proc/{pid}/cmdline').read_bytes()
        except OSError: continue
        if b'/usr/lib/code/code.mjs' in words: yield pid, words

def plain_editor():
    """A Code that was open before our start script cannot take the look, and its own Restart starts it without us again: say so, once."""
    for pid, words in open_editors():
        if b'code.cjs' in words or pid == now.get('told'): continue
        now['told'] = pid
        quiet('notify-send', '-a', 'aryshell', 'Code still has its old look', 'Close all its windows and open it again. Do not use its own Restart button.')

def pointer():
    setting('cursor-theme', cursor())
    setting('cursor-size', pointer_size())
    if os.environ.get('HYPRLAND_INSTANCE_SIGNATURE'): quiet('hyprctl', 'setcursor', cursor(), str(pointer_size()))

def show():
    """Point everything at the theme that is set, and tell the programs that run."""
    link(data / 'current', data / f'gen/{theme()}-{look()}')
    link(data / 'fetch', data / f'gen/{part("fetch")}/fetch')
    editor_theme()
    editor_start()
    editor_entry()
    user = config / 'Code - OSS/User/settings.json'
    first = not user.is_file() or 'aryshell:begin' not in user.read_text()
    settle()
    newtab()
    setting('gtk-theme', f'aryshell-{theme()}-{look()}')
    setting('icon-theme', f'aryshell-{part("icons")}-{look()}')
    pointer()
    setting('color-scheme', f'prefer-{tone()}')
    setting('font-name', '{1} {2}'.format(*letters()))   # GTK, and with it the menus of Brave and Code
    refresh()
    plain_editor()
    # When the icons of its side bar move to the foot, an open Code takes customTitleBarVisibility out and shows a title bar of its own.
    # They move only once, so the same block put down again stays.
    if first and any(open_editors()): time.sleep(2); editor_settings()

def refresh():
    # Their includes changed, but not the files they watch.
    for path in (config / 'qt6ct/qt6ct.conf', config / 'alacritty/alacritty.toml'):
        if path.is_file(): os.utime(path)
    tell('kitty', signal.SIGUSR1)
    tell('btop', signal.SIGUSR2)

# Noctalia writes colours for the same programs whenever its own change. While ours are on it is told to leave them, in a
# file of its own that is dead after a logout, like the one bin/aryshell makes for the bar.
def noctalia(leave):
    if not (config / 'noctalia').is_dir(): return
    extra, real = config / 'noctalia/zz-aryshell-apps.toml', run / 'noctalia-apps.toml'
    if leave == extra.exists(): return
    if leave: write(real, '[theme.templates]\nbuiltin_ids = []\n'); link(extra, real)
    else: extra.unlink(missing_ok=True)
    before, calm = None, 0
    for _ in range(30):   # until it has taken its own lines out, or put them back
        time.sleep(.1)
        after = [digest(p) for p in NOCTALIAS]
        calm = calm + 1 if after == before else 0
        before = after
        if calm > 7: break

def on():
    if not now['on']:
        now.update(on=True, date=time.strftime('%Y-%m-%d-%H%M%S'))
        for path in NOCTALIAS:   # as they were with Noctalia's lines still in
            path = Path(os.path.realpath(path))
            if path.is_file():
                where = state / 'backup' / now['date'] / str(path).lstrip('/')
                where.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(path, where)
                now['files'][str(path)] = {'copy': str(where), 'keys': {}, 'wrote': ''}
        save()
        noctalia(True)
        for path in NOCTALIAS:
            path = os.path.realpath(path)
            if path in now['files']: now['files'][path]['wrote'] = digest(Path(path))
    else: noctalia(True)
    show()

def settings_back():
    if 'noctalia' in now['settings']: quiet('noctalia', 'msg', 'theme-mode-set', now['settings'].pop('noctalia'))
    for key, old in now['settings'].items(): quiet('gsettings', 'set', IFACE, key, old.strip("'"))
    now['settings'] = {}

def off():
    if not now['on']: return
    put_back()
    view_back()
    size, cursor = now['settings'].get('cursor-size', '24'), now['settings'].get('cursor-theme', '').strip("'")
    settings_back()
    default = home / '.icons/default/index.theme'
    found = re.search(r'(?m)^Inherits\s*=\s*([^,\n]+)', default.read_text()) if default.is_file() else None
    if found: cursor = found[1]
    if cursor and os.environ.get('HYPRLAND_INSTANCE_SIGNATURE'): quiet('hyprctl', 'setcursor', cursor, size)
    (data / 'current').unlink(missing_ok=True)
    away = data / 'gen/off'      # shells that are open go back to the prompt from before at their next line
    write(away / 'prompt.fish', (repo / 'apps/prompt-off.fish').read_text())
    link(data / 'current', away)
    with fonts_change():
        for path in map(Path, now['links']):
            if path.is_symlink():
                path.unlink()
                if path.parent.name == 'fastfetch' and not any(path.parent.iterdir()): path.parent.rmdir()
            elif path.is_dir() and path.name.startswith('aryshell.theme-'): shutil.rmtree(path)
            elif path.parent in (share / 'applications', share / 'kio/servicemenus'): path.unlink(missing_ok=True)
    now.update(on=False, links=[])
    noctalia(False)
    refresh()


def follow():
    """The choice has changed."""
    was = quiet('noctalia', 'msg', 'theme-mode-get')   # empty when it does not run
    if was in LOOKS and was != look():
        now['settings'].setdefault('noctalia', was); save()
        quiet('noctalia', 'msg', 'theme-mode-set', look())
    if now['on']: render.render({theme(), *map(part, PARTS)}); show(); return
    # The programs that ask the desktop still hear of light and dark, and GTK 3, which only knows two themes.
    setting('color-scheme', f'prefer-{tone()}')
    if quiet('gsettings', 'get', IFACE, 'gtk-theme').startswith("'adw-gtk3"): setting('gtk-theme', 'adw-gtk3' + '-dark' * (tone() == 'dark'))

def main(words):
    do = words[0] if words else ''
    if do in LOOKS: do, words = 'theme', ['theme', f'--{do}']
    if do == 'gen': print(f'{len(render.render())} files changed'); return
    if do == 'theme':
        rest = words[1:]
        if not rest:
            print(f'{theme()} {look()}' + ''.join(f', {p} {part(p)}' for p in PARTS if part(p) != theme()) + ('' if now['on'] else ' (the programs do not follow: aryshell apps on)')); return
        new, parts = chosen(), {}
        while rest:
            word = rest.pop(0)
            if word in ('--light', '--dark'): new.update(look=word[2:], sun=False)
            elif word[2:] in PARTS and word.startswith('--') and rest: parts[word[2:]] = rest.pop(0)
            else: new['theme'] = word
        wrong = [t for t in ([new['theme']] if 'theme' in new else []) + [t for t in parts.values() if t != 'own'] if t not in known() | {f'{t}:{kind}' for t in known() for kind in kinds(t)}]
        if wrong: sys.exit(f'no such theme: {" ".join(wrong)}. There are: {" ".join(sorted(known()))}')
        mine = new.setdefault('mix', {}).setdefault(new.get('theme', 'menu'), {})
        for name, t in parts.items():
            if t == 'own': mine.pop(name, None)
            else: mine[name] = t
        write(state / 'state.json', json.dumps(new, indent=2) + '\n')
        follow()
        print(f'{theme()} {look()}')
    elif words == ['apps', 'follow']: follow()
    elif words == ['apps', 'newtab']: now['on'] and newtab()
    elif words == ['apps', 'pointer']: now['on'] and pointer()
    elif words == ['apps', 'on']: render.render(); now['follow'] = True; on(); print(f'on. The files as they were: {state / "backup" / now["date"]}. Undo: aryshell apps off')
    elif words == ['apps', 'off']: now['follow'] = False; off(); print('off')
    # What `aryshell shell on` and `shell off` call: the wish of the owner stays.
    elif words == ['apps', 'resume']: now['follow'] and (render.render(), on())
    elif words == ['apps', 'pause']: off(); settings_back()
    else: sys.exit(__doc__.strip())
    save()


if __name__ == '__main__':
    state.mkdir(parents=True, exist_ok=True)
    with open(state / 'apps.lock', 'w') as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        if kept.is_file(): now.update(json.loads(kept.read_text()))   # another switch may have ended just now
        main(sys.argv[1:])
