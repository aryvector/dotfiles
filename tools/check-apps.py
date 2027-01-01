"""Checks for the programs that follow the theme. Starts its own test session with an empty home and stops it at the end.

  tools/check-apps.py                      about 40 s; NEST=<name> for another folder than "nestapps"
  tools/check-apps.py <folder> [<theme>..] then pictures of the programs, dark and light. btop shows what runs on this
                                           computer, so they do not belong into the repository.
"""
import fcntl, json, os, pty, re, select, shutil, statistics, struct, subprocess, sys, termios, time
from pathlib import Path

os.environ.setdefault('NEST', 'nestapps')
from nestlib import check, inside, nest, tools
import nestlib, render

home, config, share = nest / 'home', nest / 'config', nest / 'home/.local/share'
env = {'HOME': str(home), 'XDG_DATA_HOME': str(share), 'SHELL': shutil.which('fish') or '/bin/sh'}
def run(*cmd): return inside('env', *(f'{k}={v}' for k, v in env.items()), *cmd)
def ary(*words): return run(*([tools.parent / 'bin/aryshell'] if words[0] == 'apps' else [sys.executable, tools / 'apps.py']), *words)
def start(*cmd): subprocess.Popen([tools / 'nest.sh', 'in', 'env', *(f'{k}={v}' for k, v in env.items()), *map(str, cmd)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)

# Files as somebody could have them: colours of their own, comments, a comma at the end, no line break at the end.
OWN = {
    config / 'kitty/kitty.conf': 'font_size 12\nremember_window_size no\nbackground #123456\n',
    config / 'btop/btop.conf': 'color_theme = "Default"\ntruecolor = true\nshown_boxes = "cpu mem net proc"\nupdate_ms = 500',
    config / 'fish/config.fish': 'set -g mine 1\n',
    config / 'gtk-3.0/gtk.css': '@import url("noctalia.css");\n',
    config / 'gtk-4.0/gtk.css': '@import url("noctalia.css");\nlabel { margin: 0; }\n',
    config / 'qt6ct/qt6ct.conf': '[Appearance]\nstyle=Breeze\nicon_theme=breeze\n\n[Fonts]\nfixed="Mono,9"\n',
    config / 'alacritty/alacritty.toml': '[general]\nimport = ["mine.toml"]\n\n[colors.primary]\nbackground = "#123456"\n\n[font]\nsize = 12\n',
    config / 'kdeglobals': '[Colors:View]\nBackgroundNormal=1,2,3\n\n[General]\nBrowserApplication=x\n',
    config / 'dolphinrc': '[General]\nVersion=202\nShowFullPath=true\n\n[DetailsMode]\nIconSize=48\nPreviewSize=48\n\n[KFileDialog Settings]\nPlaces Icons Static Size=22\n\n[MainWindow]\nMenuBar=Disabled\n',
    config / 'Code - OSS/User/settings.json': '{\n    // mine, with a } and "quotes"\n    "workbench.colorCustomizations": { "editor.background": "#123456" },\n    "files.eol": "\\n", /* a comma follows */\n}\n',
    home / '.vscode-oss/extensions/extensions.json': '[{"identifier":{"id":"some.body"},"version":"1.0.0","relativeLocation":"some.body-1.0.0"}]',
    home / '.icons/default/index.theme': '[Icon Theme]\nInherits=somebody\n',
}

# How somebody has arranged Dolphin: it keeps that in an attribute of this folder.
VIEW, ATTRIBUTE = share / 'dolphin/view_properties/global', 'user.kde.fm.viewproperties#1'
ARRANGED = '[Dolphin]\nSortRole=size\nTimestamp=2026,12,23,13,18,44.681\nVersion=4\nViewMode=2\n'
def view(): return os.getxattr(VIEW, ATTRIBUTE).decode() if VIEW.is_dir() and ATTRIBUTE in os.listxattr(VIEW) else None

KEYS = 'gtk-theme', 'icon-theme', 'cursor-theme', 'font-name'
def chosen(): return [run('gsettings', 'get', 'org.gnome.desktop.interface', key) for key in KEYS]

def everything():
    """Every file and link outside our own data and state, with what is in it."""
    files = [p for top in (config, home) for p in top.rglob('*') if p.is_symlink() or p.is_file()]
    ours = (share / 'aryshell', config / 'hypr', config / 'quickshell', config / 'pipewire', config / 'wireplumber', config / 'dconf', config / 'pulse')
    return {'the view of Dolphin': view(), 'its folder': VIEW.is_dir(), **{str(p): os.readlink(p) if p.is_symlink() else p.read_bytes() for p in files
            if not p.is_relative_to(home / '.cache') and not any(p.is_relative_to(o) for o in ours) and 'fish/' not in str(p.parent) + '/' * (p.name != 'config.fish')}}
def different(a, b): return sorted(k.replace(str(nest), '') for k in a.keys() | b.keys() if a.get(k) != b.get(k))


class Terminal:
    """A program in a terminal of that size, which answers what a terminal is asked."""
    def __init__(self, cols, rows, *cmd):
        self.fd, end = pty.openpty()
        fcntl.ioctl(end, termios.TIOCSWINSZ, struct.pack('HHHH', rows, cols, 0, 0))
        clean = {k: v for k, v in os.environ.items() if not re.match('KITTY|HYPR|WAYLAND|DISPLAY|FISH|__fish|TMUX|TERM_PROGRAM', k)}
        self.begin = time.monotonic()
        self.program = subprocess.Popen(['setsid', '-c', *cmd], stdin=end, stdout=end, stderr=end, cwd=home, env={
            **clean, **env, 'TERM': 'xterm-256color', 'COLORTERM': 'truecolor', 'XDG_RUNTIME_DIR': str(nest), 'XDG_CONFIG_HOME': str(config), 'XDG_STATE_HOME': str(nest / 'state'),
            'XDG_CACHE_HOME': str(nest / 'cache'), 'DBUS_SESSION_BUS_ADDRESS': f'unix:path={nest}/bus', 'DBUS_SYSTEM_BUS_ADDRESS': f'unix:path={nest}/system-bus'})
        os.close(end)
    def read(self, until=None, seconds=3):
        """What it wrote, up to a text or until it is quiet."""
        text, stop = '', time.monotonic() + seconds
        while time.monotonic() < stop and select.select([self.fd], [], [], .4 if not until else .1)[0] or (until and time.monotonic() < stop):
            if not select.select([self.fd], [], [], 0)[0]: continue
            try: new = os.read(self.fd, 65536).decode(errors='replace')
            except OSError: break
            for ask, answer in (('\x1b[c', '\x1b[?62;22c'), ('\x1b[0c', '\x1b[?62;22c'), ('\x1b[6n', '\x1b[1;1R'), ('\x1b[?u', '\x1b[?0u')):
                if ask in new: os.write(self.fd, answer.encode())
            text += new
            if until and until in text: break
        self.took = (time.monotonic() - self.begin) * 1000
        return text
    def say(self, text): os.write(self.fd, text.encode())
    def close(self): os.killpg(self.program.pid, 9); self.program.wait(); os.close(self.fd)

def first_prompt(cols, rows, times=7):
    """How long a new shell takes until its prompt stands, in ms: fish announces it with this code."""
    took = []
    for _ in range(times):
        t = Terminal(cols, rows, 'fish', '-i'); t.read('\x1b]133;A'); took.append(t.took); t.close()
    return statistics.median(took)


def colours():
    pairs = [(f'c{n}', g) for n in (*range(1, 7), *range(8, 16)) for g in ('bg', 'card')] + [(t, g) for t in ('fg', 'muted', 'soft', 'accText') for g in ('bg', 'card')]
    pairs += [('onSlab', 'slab'), ('onHead', 'head'), ('onTab', 'tabGround'), ('onBar', 'bar'), ('onRed', 'red'), ('fg', 'ghost'), ('c0', 'f22'), ('fg', 'win'), ('fg', 'list'), ('fg', 'alt'), ('onSelect', 'select')]
    pairs += [(f'{s}Colour', 'bg') for s in ('keyword', 'string', 'number', 'comment', 'function', 'type')]
    weak = []
    for theme in render.themes():
        for look in render.LOOKS:
            v = render.values(theme, look)
            weak += [f'{theme["id"]} {look} {a} on {b} {render.contrast(v[a], v[b]):.1f}' for a, b in pairs if render.contrast(v[a], v[b]) < 4.5]
            # Dolphin draws the other columns with 70 % of the text, and in a chosen line sometimes in the colour of the others.
            weak += [f'{theme["id"]} {look} a column of the list on {b} {render.contrast(second, v[b]):.1f}' for second in (render.mix(v['fg'], v['list'], 30),) for b in ('list', 'alt', 'select') if render.contrast(second, v[b]) < 3 and (b != 'select' or v['files']['view'] == 'details')]
    check('every text has 4.5:1 on its ground', weak, [])
    check('a colour that is too weak is made readable', render.contrast(render.readable('#222222', '#ffffff', '#111111'), '#111111') >= 4.5, True)
    check('a fetch gets its fills from their own colours', render.recolour('1;30;102'), '1;30;48;5;22')
    check('red in a prompt stays the readable red', render.recolour('1;31', True), '1;31')


def files():
    before = everything()
    ary('apps', 'on')
    kitty = (config / 'kitty/kitty.conf').read_text()
    check('kitty.conf ends with our lines', kitty.endswith('# aryshell:end\n') and kitty.startswith(OWN[config / 'kitty/kitty.conf']), True)
    editor = (config / 'Code - OSS/User/settings.json').read_text()
    plain = json.loads(re.sub(r',(\s*\})', r'\1', re.sub(r'(?m)^\s*//.*$|/\*.*?\*/', '', editor)))
    check('settings.json of Code can still be read', (plain['workbench.colorTheme'], plain['workbench.colorCustomizations'], plain['files.eol'], plain['editor.fontFamily'], plain['chat.fontFamily'], plain['windowColors.theme']), ('aryshell dark', {}, '\n', "'IBM Plex Mono', 'JetBrains Mono', monospace", "'JetBrains Mono', monospace", 'remove'))
    check('its list of extensions has ours too', [e['identifier']['id'] for e in json.loads((home / '.vscode-oss/extensions/extensions.json').read_text())], ['some.body', 'aryshell.theme'])
    if shutil.which('nvim'): check('the editor in a terminal is in the menu', ((share / 'applications/aryshell-code.desktop').is_file(), os.access(share / 'kio/servicemenus/aryshell-code.desktop', os.X_OK)), (True, True))
    if shutil.which('node') and (share / 'aryshell/code.sh').exists():   # with a stand-in for electron
        (nest / 'electron.js').write_text('exports.app = { on() {}, relaunch(o) { console.log(o.execPath, ...o.args); } };')
        press = f'require("{tools.parent}/apps/code.cjs"); require("electron").app.relaunch({{ execPath: "/usr/lib/code/code.mjs", args: ["a.txt"] }})'
        check("Code's own Restart goes by our start script", run(f'NODE_PATH={nest}', 'node', '-e', press), f'{share}/aryshell/code.sh a.txt')
    import tomllib
    toml = tomllib.loads((config / 'alacritty/alacritty.toml').read_text())
    check('alacritty.toml: ours after the other import, own colours asleep', ([Path(p).name for p in toml['general']['import']], 'colors' in toml, toml['font']), (['mine.toml', 'alacritty.toml'], False, {'size': 12}))
    broken = [p for p, to in everything().items() if os.path.islink(p) and not os.path.exists(p)]
    check('every link leads somewhere', broken, [])
    page = share / 'aryshell/newtab'
    def tab(): t = json.loads((page / 'theme.json').read_text()); return t['name'], t['css'] != '', [n for n in ('display', 'mono') if not (page / t['files'][n].partition('?')[0]).is_file()]
    for t in render.themes(): ary('theme', t['id']); check(f"the new tab page follows: {t['id']}", tab(), (t['name'], True, []))
    ary('theme', 'menu'); first = everything(); ary('apps', 'on'); ary('theme', 'menu')
    check('a second time changes nothing', different(first, everything()), [])
    check('filling the templates again changes nothing', run(sys.executable, tools / 'render.py'), '0 files changed')

    check('on: the settings are ours', [a == b for a, b in zip(chosen(), settings)], [False] * 4)
    ary('apps', 'off')
    check('off: every file is as before, byte for byte', different(before, everything()), [])
    check('off: the settings too', chosen(), settings)
    ary('apps', 'on')
    own = config / 'kitty/kitty.conf'; own.write_text(own.read_text() + 'font_size 14\n')
    with (config / 'kdeglobals').open('a') as f: f.write('[Mine]\na=b\n')
    ary('apps', 'off')
    check('a line added in between stays, ours go', own.read_text(), OWN[own] + 'font_size 14\n')
    check('the same in kdeglobals', ('a=b' in (config / 'kdeglobals').read_text(), 'BackgroundNormal=1,2,3\n' in (config / 'kdeglobals').read_text()), (True, True))
    for path in (own, config / 'kdeglobals'): path.write_text(OWN[path])
    # The same with another look after it. Code puts a new setting behind the last one, which is ours.
    code = config / 'Code - OSS/User/settings.json'
    ary('apps', 'on')
    code.write_text(code.read_text().replace('\n    // aryshell:end', ',\n    "editor.fontSize": 14\n    // aryshell:end'))
    with (config / 'kdeglobals').open('a') as f: f.write('[Mine]\na=b\n')
    read = lambda: json.loads(re.sub(r',(\s*\})', r'\1', re.sub(r'(?m)^\s*//.*$|/\*.*?\*/', '', code.read_text())))
    if Path('/usr/bin/code-oss').is_file():
        here = read().get('editor.minimap.enabled'); ary('theme', 'samurai'); there = read().get('editor.minimap.enabled'); ary('theme', 'menu')
        check('the map of the code follows the theme', (here, there, read().get('editor.minimap.enabled')), (False, None, False))
        code.write_text(code.read_text().replace('"editor.minimap.enabled": false', '"editor.minimap.enabled": true'))
    ary('light'); ary('dark')
    mapped = {'editor.minimap.enabled': True} if Path('/usr/bin/code-oss').is_file() else {}
    if mapped:
        check('the map stays when the owner switches it on', read().get('editor.minimap.enabled'), True)
    check('a setting made in Code survives a change of the look', (read().get('editor.fontSize'), read()['workbench.colorTheme']), (14, 'aryshell dark'))
    ary('apps', 'off')
    check('and the way back, and so does one in kdeglobals', (read(), 'a=b' in (config / 'kdeglobals').read_text(), 'aryshell' in code.read_text()),
        ({'workbench.colorCustomizations': {'editor.background': '#123456'}, 'files.eol': '\n', 'editor.fontSize': 14, **mapped}, True, False))
    for path in (code, config / 'kdeglobals'): path.write_text(OWN[path])
    ary('apps', 'on')
    code.write_text(code.read_text().replace('\n    // aryshell:end', ',\n    // aryshell:end\n    "editor.tabSize": 2'))
    ary('apps', 'off')
    check('a setting written behind our block stays, and the file can be read', (read().get('editor.tabSize'), read()['files.eol']), (2, '\n'))
    code.write_text(OWN[code])
    scheme = lambda: run('gsettings', 'get', 'org.gnome.desktop.interface', 'color-scheme')
    run('gsettings', 'set', 'org.gnome.desktop.interface', 'color-scheme', 'prefer-light'); ary('dark'); dark = scheme(); ary('apps', 'pause')
    check('shell off gives light and dark back, also when the programs never followed', (dark, scheme()), ("'prefer-dark'", "'prefer-light'"))
    ary('apps', 'on'); ary('apps', 'pause')
    check('shell off gives the files back', own.read_text(), OWN[own])
    ary('apps', 'resume')
    check('shell on takes them again', 'aryshell:begin' in own.read_text(), True)


def dolphin():
    """How it shows folders goes back too, whoever has touched it in between: its owner, or Dolphin when it closes."""
    rc = config / 'dolphinrc'
    schemes = []      # an open Dolphin reads the file it began with again: one for both looks would mix them
    for l in 'dark', 'light':
        ary(l); name = re.search('^ColorScheme=(.*)', rc.read_text(), re.M)[1]; schemes.append((share / f'color-schemes/{name}.colors').read_text() if name.endswith('-' + l) else '')
    check('Dolphin: each look has colours of its own', all(schemes) and schemes[0] != schemes[1], True)
    ary('apps', 'off'); before = everything()
    ary('theme', 'obi'); ary('apps', 'on')
    check('Dolphin shows a list where the design has one', ('ViewMode=1\n' in view(), 'SortRole=size\n' in view(), 'ViewFont=Gelasio' in rc.read_text(), 'MenuBar=Disabled' in rc.read_text()), (True,) * 4)
    ary('theme', 'manga')
    check('and icons where it has icons', ('ViewMode=0\n' in view(), 'Icons_text' in view()), (True, True))
    os.setxattr(VIEW, ATTRIBUTE, view().replace('ViewMode=0', 'ViewMode=2').encode())
    ary('light'); ary('dark')
    check('a view chosen by hand survives a change of the look', 'ViewMode=2\n' in view(), True)
    for theme in render.themes(): ary('theme', theme['id'])
    ary('apps', 'off')
    check('after every theme: Dolphin is as before, byte for byte', different(before, everything()), [])

    ary('theme', 'obi'); ary('apps', 'on')
    os.setxattr(VIEW, ATTRIBUTE, view().replace('SortRole=size', 'SortRole=type').encode())
    ary('apps', 'off')
    check('what its owner arranged in between stays, ours goes', view(), ARRANGED.replace('SortRole=size', 'SortRole=type'))
    os.setxattr(VIEW, ATTRIBUTE, ARRANGED.encode())

    for made in (VIEW, VIEW.parent.parent):   # nothing arranged ever: no attribute, then no folder either
        os.removexattr(VIEW, ATTRIBUTE)
        if made != VIEW: shutil.rmtree(made)
        before = everything(); ary('apps', 'on'); on = view(); ary('apps', 'off')
        check('a Dolphin that was never arranged is that again', (bool(on), different(before, everything()), made.exists()), (True, [], made == VIEW))
        VIEW.mkdir(parents=True, exist_ok=True); os.setxattr(VIEW, ATTRIBUTE, ARRANGED.encode())

    ary('apps', 'on')
    if not shutil.which('dolphin'): return
    start('dolphin', home)
    windows = lambda: json.loads(inside('hyprctl', 'clients', '-j'))
    for _ in range(100):
        if windows(): break
        time.sleep(.2)
    time.sleep(1); ary('apps', 'off')
    for w in windows(): inside('hyprctl', '-q', 'dispatch', f'hl.dsp.window.close({{ window = "address:{w["address"]}" }})')
    for _ in range(50):
        if not windows(): break
        time.sleep(.2)
    time.sleep(.5)
    # It writes the file in its own order, and lines of its own into it.
    has = lambda text: {line for line in text.split('\n') if '=' in line}
    more = sorted(has(rc.read_text()) - has(OWN[rc]))
    check('a Dolphin that was open meanwhile writes nothing of ours back', (view(), sorted(has(OWN[rc]) - has(rc.read_text())), [l for l in more if re.match('ColorScheme|ShowStatus|ToolButton|Icon|UseSystem|ViewFont|Preview|LeftP', l)]), (ARRANGED, [], []))
    rc.write_text(OWN[rc]); ary('apps', 'on')


def live():
    ary('theme', 'menu', '--dark')
    v = {(t['id'], l): render.values(t, l) for t in render.themes() for l in render.LOOKS}
    start('kitty', '--listen-on', f'unix:{nest}/kitty', '-o', 'allow_remote_control=yes', '--class', 'probe')
    def ground():
        found = re.search(r'(?m)^background\s+(\S+)', run('kitty', '@', '--to', f'unix:{nest}/kitty', 'get-colors'))
        return found and found[1]
    for _ in range(30):
        if ground(): break
        time.sleep(.2)
    check('kitty starts in the theme', ground(), v['menu', 'dark']['bg'])
    btop = Terminal(120, 40, 'sh', '-c', 'btop; :') if shutil.which('btop') else None
    code = lambda look: '48;2;' + ';'.join(map(str, render.rgb(v['menu', look]['bg'])))
    if btop: check('btop starts in the theme', code('dark') in btop.read(code('dark')), True)
    shell = Terminal(60, 15, 'fish', '-i'); shell.read()
    begin = time.monotonic(); ary('light'); took = time.monotonic() - begin
    print(f'     dark to light took {took * 1000:.0f} ms')
    check('dark to light in less than a second', took < 1, True)
    time.sleep(.5)
    check('an open kitty changes', ground(), v['menu', 'light']['bg'])
    if btop: check('an open btop changes', code('light') in btop.read(code('light')), True); btop.close()
    check('GTK and the rest are told', [run('gsettings', 'get', 'org.gnome.desktop.interface', k) for k in ('color-scheme', 'gtk-theme', 'icon-theme')], ["'prefer-light'", "'aryshell-menu-light'", "'aryshell-menu-light'"])
    mark = '◢'   # only in the prompt of menu
    shell.say('\r'); check('the prompt of the theme', mark in shell.read(), True)

    ary('theme', 'manga', '--dark')
    shell.say('\r'); check('an open shell has the prompt of the next theme at its next line', mark in shell.read(), False)
    ary('theme', 'menu', '--cursor', 'manga', '--icons', 'manga', '--fetch', 'manga')
    check('cursor, icons and fetch from another theme', (chosen(), (share / 'aryshell/fetch').resolve().parent.name), (["'aryshell-menu-dark'", "'aryshell-manga-dark'", "'rice-manga'", "'JetBrains Mono 10'"], 'manga'))
    check('an unknown theme is refused', ary('theme', 'nothing'), '')
    check('and nothing changed', ary('theme'), 'menu dark, cursor manga, icons manga, fetch manga')
    ary('theme', 'menu', '--cursor', 'samurai:katana'); check('the second cursor of a theme', (chosen()[2], (share / 'icons/rice-samurai-katana/cursors/default').exists()), ("'rice-samurai-katana'", True))
    ary('theme', 'menu', '--cursor', 'own', '--icons', 'own', '--fetch', 'own')
    choice = nest / 'state/aryshell/state.json'
    choice.write_text(json.dumps({'theme': 'manga', 'look': 'light', 'sun': True, 'motion': 'less', 'mix': {'manga': {'cursor': 'menu'}, 'menu': {'icons': 'manga'}}}))
    ary('apps', 'follow')
    check('the choice of the theme switcher', ary('theme'), 'manga light, cursor menu')
    ary('theme', 'menu', '--dark', '--icons', 'own')
    kept = json.loads(choice.read_text())
    check('what else stands in that file stays', [kept[k] for k in ('theme', 'look', 'sun', 'motion', 'mix')], ['menu', 'dark', False, 'less', {'manga': {'cursor': 'menu'}, 'menu': {}}])
    ary('apps', 'off'); shell.say('\r')
    check('off: an open shell has its old prompt back', mark in shell.read(), False)
    shell.say('functions -q fish_prompt; and echo pro""mpt\r'); check('and there is one', 'prompt' in shell.read(), True); shell.close()
    check('off: an open kitty has its own colours back', ground(), '#123456')
    run('kitty', '@', '--to', f'unix:{nest}/kitty', 'close-window')


def greeting():
    ary('apps', 'off')
    plain = first_prompt(60, 15)
    ary('apps', 'on')
    def greets(cols, rows):
        t = Terminal(cols, rows, 'fish', '-i'); text = t.read(); t.close()
        return '48;5;' in text.split('\x1b]133;A')[0]
    check('a fetch from 82 x 18 on, none below', [greets(*size) for size in ((82, 18), (81, 18), (82, 17), (160, 50))], [True, False, False, True])
    small, big = first_prompt(60, 15), first_prompt(120, 40)
    print(f'     a new shell stands after {plain:.0f} ms without us, {small:.0f} ms with the prompt, {big:.0f} ms with the fetch')
    check('the prompt costs less than 30 ms, the fetch less than 150', (small - plain < 30, big - plain < 150), (True, True))


def pictures(folder, themes):
    folder.mkdir(parents=True, exist_ok=True)
    work = home / 'projects/demo'; work.mkdir(parents=True)
    for name in ('cover.png', 'notes.txt', 'song.flac', 'clip.mp4', 'old.zip'): (work / name).touch()
    for name in ('Music', 'Pictures', 'Documents'): (work / name).mkdir()
    shutil.copy(tools / 'render.py', work)
    (home / '.vscode-oss/extensions/extensions.json').write_text('[]')   # Code refuses a list with somebody who is not there
    editor = config / 'Code - OSS/User/settings.json'
    editor.write_text(editor.read_text().replace('{', '{ "security.workspace.trust.enabled": false, "chat.disableAIFeatures": true,', 1))
    for theme in themes or [t['id'] for t in render.themes()]:
        for look in render.LOOKS:
            ary('theme', theme, f'--{look}')
            for name, *programs in (('terminal', ('kitty', '-d', work), ('kitty', '-o', 'font_size=10', '-o', 'confirm_os_window_close=0', 'btop')), ('files', ('dolphin', work)), ('gtk', ('gnome-calculator',)),
                                    ('code', ('code', '--user-data-dir', config / 'Code - OSS', '--extensions-dir', home / '.vscode-oss/extensions', '--password-store=basic', work, work / 'render.py'))):
                for program in programs:
                    if shutil.which(program[0]): start(*program); time.sleep(1.5)
                time.sleep(6 if name == 'code' else 1)
                inside('grim', folder / f'{theme}-{look}-{name}.png')
                for w in json.loads(inside('hyprctl', 'clients', '-j')): inside('hyprctl', '-q', 'dispatch', f'hl.dsp.window.close({{ window = "address:{w["address"]}" }})')
                time.sleep(1)
    print(f'     pictures: {folder}')


if nest.exists(): sys.exit(f'{nest} is there already. Is it yours? NEST={nest.name} tools/nest.sh down')
subprocess.run([tools / 'nest.sh', 'up'], env={**os.environ, 'HOME': str(home), 'XDG_DATA_HOME': str(share)}, stdout=subprocess.DEVNULL, check=True)
try:
    for path, text in OWN.items(): path.parent.mkdir(parents=True, exist_ok=True); path.write_text(text)
    VIEW.mkdir(parents=True); os.setxattr(VIEW, ATTRIBUTE, ARRANGED.encode())
    for key in KEYS: run('gsettings', 'set', 'org.gnome.desktop.interface', key, 'somebody')
    settings = chosen(); check('somebody has settings of their own', settings, ["'somebody'"] * 4)
    colours(); files(); dolphin(); live(); greeting()
    if len(sys.argv) > 1: pictures(Path(sys.argv[1]).resolve(), sys.argv[2:])
finally:
    subprocess.run([tools / 'nest.sh', 'down'], stdout=subprocess.DEVNULL)
print(f'{nestlib.failed} failed' if nestlib.failed else 'all good')
sys.exit(bool(nestlib.failed))
