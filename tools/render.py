"""Fill the templates in apps/ from every theme.json: <data>/aryshell/gen/<theme>-<dark|light>/. Writes only what changed.

A template says {{name}} for a value of the theme, {{name|rgb}} for "r,g,b", {{name|bare}} for a colour without "#",
{{a|mix b 20}} for a with 20 % of b in it, and {{> file}} for another template. `{{> file dark}}` fills that one from the
dark values and `{{> file var}}` with CSS variables instead of colours. The values and their defaults: values() below.
"""
import colorsys, json, os, re, shutil, sys
from pathlib import Path

repo = Path(__file__).resolve().parent.parent
data = Path(os.environ.get('XDG_DATA_HOME') or Path.home() / '.local/share') / 'aryshell'
LOOKS = ('dark', 'light')

# The terminal colours: 1 error, 2 accent as text, 3 warning, 4 and 5 second and
# third colour as text, 6 accent dimmed, 7 paper of a picture, 8 muted, 10 12 13 14 fills. A theme names what differs.
TERMINAL = {
    'dark': {'0': '#0e0e0e', '1': '#ff5a4f', '3': '#ffb000', '6': '#5f7a00', '10': '#c6ff00'},
    'light': {'0': '#1a1a1a', '1': '#b3261e', '3': '#a84a00', '6': '#7a9900', '10': '#c6ff00'},
}
# Fills are too weak or too loud as letters, so a fetch gets them from colours of the 256 that nobody misses.
FILL = {1: 52, 6: 58, 7: 59, 10: 22, 12: 17, 13: 53, 14: 23}


def rgb(c): return tuple(int(c[i:i + 2], 16) for i in (1, 3, 5))
def mix(a, b, share): return '#%02x%02x%02x' % tuple(round(x + (y - x) * share / 100) for x, y in zip(rgb(a), rgb(b)))
def luminance(c): return sum(w * (x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4) for w, x in zip((.2126, .7152, .0722), (v / 255 for v in rgb(c))))
def contrast(a, b):
    a, b = sorted((luminance(a), luminance(b)), reverse=True)
    return (a + .05) / (b + .05)
def readable(c, fg, *grounds):
    """c, moved toward the text colour until it has 4.5:1 on every ground."""
    share = 0
    while share < 100 and min(contrast(mix(c, fg, share), g) for g in grounds) < 4.5: share += 2
    return mix(c, fg, share)


def vivid(c, *grounds):
    """c on light paper: the same hue, stronger, and darker until it has 4.5:1 on every ground."""
    h, l, s = colorsys.rgb_to_hls(*(x / 255 for x in rgb(c)))
    while min(contrast(c, g) for g in grounds) < 4.5:
        l -= .01
        c = '#%02x%02x%02x' % tuple(round(255 * x) for x in colorsys.hls_to_rgb(h, l, max(s, .7)))
    return c


MARKS = {  # what a chosen file or place looks like, beside its ground
    'fill': 'border: none;', 'bar': 'border: none; border-left: 3px solid palette(link);', 'frame': 'border: 2px solid palette(highlighted-text);',
    'pill': 'border: 2px solid palette(link); border-radius: 10px;',
}
PLACE = 26   # the size of icons in the column of places. Nothing else asks for it, so a theme can draw them otherwise, or not at all


def values(theme, look):
    """Everything a template can name. Colours not in theme.json are made from those that are."""
    apps = theme.get('apps', {})
    v = {**theme['dark'], **(theme['light'] if look == 'light' else {}), **apps.get(look, {})}
    fg, bg = v['fg'], v['bg']
    # A theme that forgets one of these must not keep the programs from every other one.
    v.setdefault('acc', fg); v.setdefault('card', bg); v.setdefault('muted', mix(fg, bg, 40)); v.setdefault('line', v['muted'])
    v.setdefault('accText', v['acc']); v.setdefault('slab', v['acc']); v.setdefault('onSlab', bg)
    v.setdefault('deep', v['line']); v.setdefault('ghost', v['card'])
    v.setdefault('head', v['card']); v.setdefault('onHead', fg)      # title strips
    v.setdefault('edge', v['line'])                                  # lines round boxes, buttons and fields
    v.setdefault('win', bg); v.setdefault('list', bg)                # a KDE window, and the list of files in it
    v.setdefault('alt', v['list']); v.setdefault('select', v['slab']); v.setdefault('onSelect', fg if 'select' in apps.get(look, {}) else v['onSlab'])
    v.setdefault('side', bg); v.setdefault('tabGround', bg); v.setdefault('onTab', fg); v.setdefault('bar', bg); v.setdefault('onBar', fg); v.setdefault('page', bg)   # tab, status line and page of the editor
    v.setdefault('term', bg)                                         # the ground of the terminal
    v.setdefault('soft', mix(fg, v['muted'], 45))                    # strings in code, second text
    text = lambda c: readable(c, fg, bg, v['card'], v['side'], v['term'])
    for name in ('accText', 'muted', 'soft'): v[name] = text(v[name])
    v['tabTop'], v['tabFoot'] = (v['line'], v['accText']) if apps.get('tabLine') == 'bottom' else (v['accText'], v['line'])   # where the editor marks the open tab
    for box in ('boxCpu', 'boxMem', 'boxNet', 'boxProc'): v.setdefault(box, v['edge'])
    t = {**TERMINAL[look], '2': v['accText'], '7': fg if look == 'dark' else bg, '8': v['muted'], '12': v['deep'], '13': v['deep'], '14': v['muted'], **{k: v[k] for k in v if k.isdigit()}}
    t.setdefault('4', mix(v['accText'], fg, 55)); t.setdefault('5', mix(fg, v['muted'], 40))
    cyan = v.get('cyan', mix(v['accText'], v['muted'], 45))
    safe = {1: t['1'], 2: t['2'], 3: t['3'], 4: t['4'], 5: t['5'], 6: cyan, 7: v['soft'], 8: t['8']}
    v['c0'], v['c15'] = t['0'], fg
    for n, c in safe.items(): v[f'c{n}'] = text(c)
    for n in range(1, 7): v[f'c{n + 8}'] = text(mix(v[f'c{n}'], fg, 15)) if n != 2 else v['c2']
    for n, slot in FILL.items(): v[f'f{slot}'] = t[str(n)]
    v = {k: c for k, c in v.items() if not k.isdigit()}
    for part, c in (('graphLow', v['c4']), ('graphMid', v['soft']), ('graphHigh', v['accText'])): v.setdefault(part, c)
    v.update(red=v['c1'], amber=v['c3'], onRed=max(('#0e0e0e', '#ffffff'), key=lambda c: contrast(c, v['c1'])))
    fonts = theme.get('fonts', {}); mono = fonts.get('mono', 'JetBrains Mono')
    v.update(id=theme['id'], name=theme['name'], look=look, data=str(data), mono=mono, display=fonts.get('display', mono))
    # ui: the letters of menus, mono: those of a terminal, where the font of the shell does not fit there
    shape = {'ui': mono, 'mono': mono, 'radius': 0, 'border': 2, 'lean': 0, 'caps': False, 'tabs': 'separator', 'opacity': 1, 'prompt': '{#1;32}{path}{#}{git}{err} > ', 'git': ' {#90}({branch}){#}', 'error': ' {#31}{status}{#}'}
    v.update({k: apps.get(k, d) for k, d in shape.items()})
    v['pad'] = f'window_padding_width {apps["pad"]}' if 'pad' in apps else ''   # the air round the text of a terminal
    v['size'] = f'font_size {apps["size"]}' if 'size' in apps else ''   # a pixel font is sharp at one size only
    # The file manager. icon: its size among icons; row, glyph: the height of a line in a list and the size of the drawing in it.
    files = {'view': 'icons', 'columns': ['size', 'modificationtime'], 'widths': [520, 170, 230], 'icon': 80, 'row': 34, 'glyph': 16, 'font': mono, 'size': 10, 'words': mono, 'mark': 'fill', **apps.get('files', {})}
    v['files'] = files
    v['words'], v['mark'] = files['words'], MARKS[files['mark']]
    v['chosen'] = 'lean' if v['lean'] and files['mark'] == 'fill' else files['mark']   # the same in a terminal
    v['case'] = 'uppercase' if v['caps'] else 'none'
    v['qtEdge'] = 'palette(window-text)' if v['edge'] == fg else 'palette(mid)'
    v['breeze'] = 'breeze-dark' if look == 'dark' else 'breeze'
    # What the words of a program look like: "<colour> [bold] [italic]", the colour by its name or as #rrggbb.
    syntax = {'keyword': 'accText', 'string': 'soft', 'number': 'fg', 'comment': 'muted', 'function': 'fg', 'type': 'fg', **apps.get('syntax', {})}
    for k, s in syntax.items():
        colour, *style = s.split()
        v[f'{k}Colour'], v[f'{k}Style'] = v.get(colour) or vivid(colour, bg, v['card']), ' '.join(style)
    return v


def fill(text, v, theme):
    def include(m):
        name, how = m[1], m[2]
        w = v if not how else {k: f'var(--ary-{k})' if str(c).startswith('#') else c for k, c in v.items()} if how == 'var' else values(theme, how)
        return fill((repo / 'apps' / name).read_text(), w, theme)
    def one(m):
        name, op, *args = m[1].replace('|', ' ').split() + ['']
        c = v[name]
        if op == 'rgb': return ','.join(map(str, rgb(c)))
        if op == 'bare': return c[1:]
        if op == 'mix': return mix(c, v[args[0]], int(args[1]))
        assert not op, m[0]
        return str(c)
    text = re.sub(r'\{\{> (\S+?)(?: (\w+))?\}\}', include, text)
    return re.sub(r'\{\{(\w+(?:\|[^}]*)?)\}\}', one, text)


def stronger(css):
    """In a GTK 3 theme our rules and those of the theme below have the same rank, so the longer selector would win."""
    def one(m): return ', '.join(f'{part.strip()}:not(.ary):not(.ary):not(.ary)' for part in m[1].split(',')) + ' {'
    head, mark, rest = re.sub(r' text-transform: \w+;', '', css).partition('/* What GTK 3 needs')   # which GTK 3 does not know
    return head + mark + re.sub(r'(?m)^([^@/\s{][^{}]*?) \{', one, rest)


def fish(form, v):
    """A prompt in the words of theme.json as fish code: {#1;32} colours, {path} {git} {err} {user} {host} {branch} {status}."""
    names = {'path': '(prompt_pwd)', 'user': '$USER', 'host': '(prompt_hostname)', 'branch': '$branch', 'status': '$code', 'git': '$git', 'err': '$err'}
    out = []
    for piece in re.split(r'(\{[^}]*\})', form):
        if not piece: continue
        if piece[0] != '{': out.append("'" + piece.replace('\\', '\\\\').replace("'", "\\'") + "'")
        elif piece[1] == '#': out.append("\\e'[" + recolour(piece[2:-1] or '0', True) + "m'")
        else: out.append(names[piece[1:-1]])
    return ''.join(out)


def recolour(codes, words=False):
    """Fills go to their own colours, see FILL. In a prompt red is a word, not a picture."""
    if ';5;' in codes or ';2;' in codes: return codes
    out = []
    for code in codes.split(';'):
        n = int(code or 0)
        slot = next((s for low, s in ((30, n - 30), (40, n - 40), (90, n - 82), (100, n - 92)) if low <= n < low + 8), None)
        ground = 40 <= n < 48 or 100 <= n < 108
        out.append(f'{48 if ground else 38};5;{FILL[slot]}' if slot in FILL and not (words and slot == 1) else code)
    return ';'.join(out)


def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    text = text if isinstance(text, bytes) else text.encode()
    if path.is_file() and path.read_bytes() == text: return
    new = path.with_name(f'.{path.name}.{os.getpid()}')
    new.write_bytes(text)
    os.replace(new, path)
    changed.append(path)

def link(path, target):
    if path.is_symlink() and os.readlink(path) == str(target): return
    path.parent.mkdir(parents=True, exist_ok=True)
    new = path.with_name(f'.{path.name}.{os.getpid()}')
    new.symlink_to(target)
    os.replace(new, path)
    changed.append(path)

changed = []

APPS = {  # the emblems of a theme, and what the programs call their icon
    'brave': 'brave-browser brave-desktop com.brave.Browser', 'kitty': 'kitty utilities-terminal org.kde.konsole Alacritty', 'dolphin': 'system-file-manager org.kde.dolphin org.gnome.Nautilus',
    'code': 'com.visualstudio.code.oss com.visualstudio.code vscode visual-studio-code vscodium aryshell-code', 'steam': 'steam', 'heroic': 'heroic com.heroicgameslauncher.hgl',
    'lutris': 'lutris net.lutris.Lutris', 'blender': 'blender org.blender.Blender', 'obs': 'com.obsproject.Studio obs', 'mpv': 'mpv io.mpv.Mpv',
    'bitwarden': 'bitwarden com.bitwarden.desktop', 'mullvad': 'mullvad-vpn', 'qbittorrent': 'qbittorrent org.qbittorrent.qBittorrent', 'claude': 'claude-desktop claude',
    'editor': 'org.gnome.TextEditor accessories-text-editor text-editor org.kde.kwrite org.kde.kate', 'settings': 'preferences-system systemsettings org.gnome.Settings',
}
PLACES = {  # a folder with a sign on it; the sign is apps/icons/<name>.svg
    '': 'folder inode-directory folder-open', 'documents': 'folder-documents folder-text folder-txt', 'download': 'folder-download folder-downloads', 'pictures': 'folder-pictures folder-images folder-image folder-picture',
    'music': 'folder-music folder-sound', 'videos': 'folder-videos folder-video', 'home': 'user-home folder-home', 'desktop': 'user-desktop desktop', 'games': 'folder-games', 'code': 'folder-development folder-script folder-html',
    'templates': 'folder-templates', 'share': 'folder-publicshare folder-public folder-remote folder-network folder-cloud network-workgroup', 'star': 'folder-favorites folder-bookmark',
}
FILES = [  # the first that fits a file type of the installed icons
    ('image', r'image'), ('video', r'video'), ('audio', r'audio'), ('archive', r'zip|compress|tar|archive|package|rar|7z|rpm|deb|iso|cd-image'),
    ('code', r'text-x-(?!generic|readme|changelog|log|plain)|script|json|xml|html|css|javascript|yaml|toml|sql|x-(?:php|perl|ruby|python)'), ('program', r'executable|appimage|sharedlib|object|msdownload'),
    ('text', r''),
]


DEVICES = {  # what else stands in the column of places
    'drive': 'drive-harddisk drive-harddisk-root drive-harddisk-encrypted drive-partition drive-removable-media drive-removable-media-usb drive-removable-media-usb-pendrive drive-optical media-optical '
             'media-optical-audio media-optical-video media-optical-data media-flash-sd-mmc media-flash-memory-stick media-floppy network-server smartphone phone camera-photo computer media-optical-dvd-video media-optical-blu-ray media-optical-mixed-cd',
    'recent': 'document-open-recent folder-open-recent view-history go-jump-today view-calendar-day view-calendar-week view-calendar-month',
}


def icons(theme, look, v, out):
    here = repo / 'shell/themes' / theme['id'] / 'icons'
    if not here.is_dir(): return
    ours = repo / 'apps/icons' / theme['id']
    tiny = (ours / 'small-folder.svg').exists()     # drawings of 16 squares for the small sizes, where the big ones would be a blur
    head = [f'[Icon Theme]\nName=aryshell-{theme["id"]}-{look}\nInherits=Adwaita,{v["breeze"]},hicolor\nDirectories=column,row,apps,{"tiny22,tiny," if tiny else ""}places,mimetypes\n']   # the first that fits a size is taken
    head += [f'[{d}]\nContext={c}\nSize=48\nMinSize=8\nMaxSize=512\nType=Scalable\n' for d, c in (('apps', 'Applications'), ('places', 'Places'), ('mimetypes', 'MimeTypes'))]
    head += [f'[{d}]\nContext={c}\nSize={size}\nType=Fixed\n' for d, c, size in (('column', 'Places', PLACE), ('row', 'MimeTypes', v['files']['row']))]
    if tiny: head += [f'[{d}]\nContext=Places\nSize={size}\nMinSize={low}\nMaxSize={high}\nType=Scalable\n' for d, size, low, high in (('tiny22', 22, 22, 24), ('tiny', 16, 8, 40))]
    write(out / 'index.theme', '\n'.join(head))
    for emblem, names in APPS.items():
        first, *rest = names.split()
        if not (here / f'{emblem}.svg').exists(): continue
        write(out / f'apps/{first}.svg', (here / f'{emblem}.svg').read_bytes())
        for name in rest: link(out / f'apps/{name}.svg', f'{first}.svg')
    part = lambda name: next(f for f in (ours / f'{name}.svg', repo / 'apps/icons' / f'{name}.svg') if f.exists()).read_text()
    def drawn(name, sign):   # between the marks: only without a sign, and only with one
        text = re.sub(r'<!-- plain -->.*?<!-- /plain -->' if sign else r'<!-- badge -->.*?<!-- /badge -->', '', part(name), flags=re.S)
        return fill(re.sub(r'<!-- /?(plain|badge) -->', '', text).replace('<!-- sign -->', part(sign) if sign else ''), v, theme)
    for sign, names in PLACES.items():
        first, *rest = names.split()
        write(out / f'places/{first}.svg', drawn('folder', sign))
        for name in rest: link(out / f'places/{name}.svg', f'{first}.svg')
    for sign, names in DEVICES.items():
        first, *rest = names.split()
        write(out / f'places/{first}.svg', fill(part(sign), v, theme))
        for name in rest: link(out / f'places/{name}.svg', f'{first}.svg')
    for name in ('user-trash', 'user-trash-full'): write(out / f'places/{name}.svg', fill(part(name), v, theme))
    def little(name, names):    # at 22 the 16 squares keep their size and get air around them
        for d, view in (('tiny', '0 0 16 16'), ('tiny22', '-3 -3 22 22')):
            write(out / f'{d}/ary-{name}.svg', fill(part(f'small-{name}'), v, theme).replace('0 0 16 16', view, 1))
            for one in names.split(): link(out / f'{d}/{one}.svg', f'ary-{name}.svg')
    if tiny:
        for sign, names in {**PLACES, **DEVICES, 'trash': 'user-trash user-trash-full'}.items(): little(sign or 'folder', names)
        for sign, _ in FILES: little(f'file-{sign}', '')
    own = v['files'].get('types', {})   # a file type that looks like one of the emblems
    for sign, _ in FILES: write(out / f'mimetypes/ary-{sign}.svg', (here / f'{own[sign]}.svg').read_bytes() if sign in own else drawn('file', sign))
    # Drawings for one size only. A small one in a large box is what makes the lines of a list as high as in the design.
    small, row, glyph = (ours / 'row-folder.svg').exists(), v['files']['row'], v['files']['glyph']
    def boxed(name):
        def one(m): side = int(m[1]) * row / glyph; return f'viewBox="{-(side - int(m[1])) / 3:.2f} {-(side - int(m[1])) / 2:.2f} {side:.2f} {side:.2f}"'
        return re.sub(r'viewBox="0 0 (\d+) \d+"', one, fill(part(name), v, theme), count=1)
    if small:
        write(out / 'row/ary-folder.svg', boxed('row-folder')); write(out / 'row/ary-file.svg', boxed('row-file'))
        for name in ' '.join(PLACES.values()).split(): link(out / f'row/{name}.svg', 'ary-folder.svg')
    # One drawing for every place, or one for each: place-<sign>.svg, place-folder.svg and place-trash.svg.
    for sign, names in {**PLACES, **DEVICES, 'trash': 'user-trash user-trash-full'}.items():
        one = f'place-{sign or "folder"}' if (ours / f'place-{sign or "folder"}.svg').exists() else 'place'
        write(out / f'column/ary-{one}.svg', fill(part(one), v, theme))
        for name in names.split(): link(out / f'column/{name}.svg', f'ary-{one}.svg')
    types = {f.stem for d in Path('/usr/share/icons').glob('*/mimetypes/*') if d.is_dir() for f in d.glob('*.svg')} | {'text-x-generic', 'unknown', 'image-x-generic', 'video-x-generic', 'audio-x-generic', 'package-x-generic', 'application-x-executable', 'text-x-script', 'text-html'}
    for name in sorted(types):
        if name == 'inode-directory' or name.endswith('-symbolic'): continue
        kind = next(sign for sign, form in FILES if re.search(form, name))
        link(out / f'mimetypes/{name}.svg', f'ary-{kind}.svg')
        if tiny:
            for d in 'tiny', 'tiny22': link(out / f'{d}/{name}.svg', f'ary-file-{kind}.svg')
        if small: link(out / f'row/{name}.svg', 'ary-file.svg')


def fetch(theme, out):
    here = repo / 'shell/themes' / theme['id'] / 'fetch'
    if not here.is_dir(): return
    esc = lambda text: re.sub(r'((?:\x1b|\\u001b)\[)([\d;]*)m|\{#([\d;]*)\}', lambda m: f'{m[1]}{recolour(m[2])}m' if m[1] else f'{{#{recolour(m[3])}}}' if m[3] else m[0], text)
    write(out / 'config.jsonc', esc((here / 'config.jsonc').read_text()).replace('~/.config/aryshell/fetch/current', str(data / 'fetch')))
    write(out / 'logo.txt', esc((here / 'logo.txt').read_text()))
    # kitty shows a real picture where the letters are: logo.png of the theme, or of its folder with pictures by others.
    picture = next((f for f in (here / 'logo.png', data / theme['id'] / 'logo.png') if f.is_file()), None)
    if not picture: (out / 'kitty.jsonc').unlink(missing_ok=True); return
    rows = re.sub(r'\x1b\[[\d;]*m', '', (here / 'logo.txt').read_text()).rstrip('\n').split('\n')
    wide, high = theme.get('apps', {}).get('logo', (max(map(len, rows)), len(rows)))
    write(out / 'kitty.jsonc', re.sub(r'"type": "file-raw", "source": "[^"]*"', f'"type": "kitty-direct", "source": "{picture}", "width": {wide}, "height": {high}', (out / 'config.jsonc').read_text()))


def themes():
    found = [json.loads(f.read_text()) for f in (repo / 'shell/themes').glob('*/theme.json')]
    return sorted((t for t in found if {'bg', 'fg'} <= t.get('dark', {}).keys() and 'light' in t), key=lambda t: t.get('order', 99))


def render(only=None):
    """All themes, or only these and the ones that have no files yet."""
    write(data / 'aryshell.fish', (repo / 'apps/aryshell.fish').read_text().replace('{{data}}', str(data)))
    for theme in themes():
        if only and theme['id'] not in only and (data / 'gen' / theme['id'] / 'fetch').exists(): continue
        for look in LOOKS:
            out, v = data / 'gen' / f'{theme["id"]}-{look}', values(theme, look)
            files = values(theme, v['files'].get('look', look))      # a theme may give Files and the other KDE programs its light look all day
            for name in ('kitty.conf', 'alacritty.toml', 'btop.theme', 'qt.conf', 'qt.qss', 'kde.colors', 'code.json', 'gtk4.css', 'nvim.lua'):
                # "terminal": "dark" in the apps of a theme: its terminal stays dark in the light look too.
                own = values(theme, 'dark') if name in ('kitty.conf', 'alacritty.toml', 'btop.theme') and theme.get('apps', {}).get('terminal') == 'dark' else files if name.startswith(('qt.', 'kde.')) else v
                write(out / name, fill((repo / 'apps' / name).read_text(), own, theme))
            look_of_code = repo / 'shell/themes' / theme['id'] / 'code.css'
            write(out / 'code.css', fill((repo / 'apps/code.css').read_text() + (look_of_code.read_text() if look_of_code.is_file() else ''), v, theme))
            tone = 'dark' if theme.get('apps', {}).get('scheme') == 'dark' else look       # see apps.py
            base = f'/usr/share/themes/adw-gtk3{"-dark" if tone == "dark" else ""}/gtk-3.0/gtk.css'
            v['base'] = f'file://{base}' if os.path.exists(base) else f'resource:///org/gtk/libgtk/theme/Adwaita/gtk-contained{"-dark" if tone == "dark" else ""}.css'
            css = stronger(fill((repo / 'apps/gtk3.css').read_text(), v, theme))
            # A GTK program asks for the second file when its own settings prefer dark. It is one look either way.
            for name in ('gtk.css', 'gtk-dark.css'): write(out / 'gtk-theme/gtk-3.0' / name, css)
            plain = base.replace('gtk-3.0', 'gtk-4.0')   # for GTK 4 programs without libadwaita; the rest of their look is gtk4.css
            write(out / 'gtk-theme/gtk-4.0/gtk.css', f'@import url("file://{plain}");\n' if os.path.exists(plain) else '@import url("resource:///org/gtk/libgtk/theme/Default/Default-%s.css");\n' % tone)
            write(out / 'gtk-theme/index.theme', f'[Desktop Entry]\nType=X-GNOME-Metatheme\nName=aryshell-{theme["id"]}-{look}\n')
            v.update(left=fish(v['prompt'], v), gitPart=fish(v['git'], v), errorPart=fish(v['error'], v))
            write(out / 'prompt.fish', fill((repo / 'apps/prompt.fish').read_text(), v, theme))
            icons(theme, look, files, out / 'icons')
        fetch(theme, data / 'gen' / theme['id'] / 'fetch')
    return changed


if __name__ == '__main__':
    print(f'{len(render())} files changed')
