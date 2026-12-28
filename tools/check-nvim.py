"""Checks for the editor behind `aryshell edit`: a real Neovim in a pseudo terminal, with the keys and clicks as kitty sends them.
Everything happens in a home folder below /tmp. The first run fetches the plugins from GitHub, about 5 s.

  tools/check-nvim.py                        everything
  tools/check-nvim.py <folder>               keep the plugins in that folder, for the next run
  tools/check-nvim.py <folder> <part>...     only these parts: base, replace, git, debug, cmake, tasks, notes, languages, claude
"""
import fcntl, json, os, pty, re, shutil, statistics, struct, subprocess, sys, tempfile, termios, threading, time
from pathlib import Path

from nestlib import check
import nestlib, render

tools = Path(__file__).resolve().parent
repo = tools.parent
MODS = {'shift': 1, 'alt': 2, 'ctrl': 4, 'super': 8}
LETTERS = {'up': 'A', 'down': 'B', 'right': 'C', 'left': 'D', 'home': 'H', 'end': 'F', 'f1': 'P', 'f2': 'Q', 'f4': 'S'}
NUMBERS = {'delete': 3, 'pageup': 5, 'pagedown': 6, 'f3': 13, 'f5': 15, 'f7': 18, 'f8': 19, 'f9': 20, 'f10': 21, 'f11': 23, 'f12': 24}
CODES = {'esc': 27, 'enter': 13, 'tab': 9, 'backspace': 127, 'space': 32}

class Editor:
    """Neovim in a terminal that answers and types as kitty does."""
    def __init__(self, env, *args, cols=130, rows=38, cwd=None):
        self.socket = tempfile.mktemp(prefix='ary-', suffix='.sock', dir='/tmp')
        self.fd, end = pty.openpty()
        fcntl.ioctl(end, termios.TIOCSWINSZ, struct.pack('HHHH', rows, cols, 0, 0))
        self.env = env
        self.begin = time.monotonic()
        self.program = subprocess.Popen(['setsid', '-c', 'nvim', '--listen', self.socket, '-u', str(repo / 'apps/nvim/init.lua'), *map(str, args)], stdin=end, stdout=end, stderr=end, env=env, cwd=cwd or env['HOME'])
        os.close(end)
        self.out = b''
        threading.Thread(target=self.read, daemon=True).start()
    def read(self):
        while True:
            try: new = os.read(self.fd, 65536)
            except OSError: return
            if not new: return
            for ask, answer in ((b'\x1b[5n', b'\x1b[0n'), (b'\x1b]11;?', b'\x1b]11;rgb:0000/0000/0000\x07'), (b'\x1b[?u', b'\x1b[?0u'), (b'\x1b[c', b'\x1b[?62;22c'), (b'\x1b[0c', b'\x1b[?62;22c')):
                if ask in new: os.write(self.fd, answer)
            self.out = (self.out + new)[-2000000:]
    def lua(self, code):
        """What this Lua gives, as JSON."""
        r = subprocess.run(['nvim', '--server', self.socket, '--remote-expr', "luaeval('vim.json.encode((function() " + code.replace("'", "''") + " end)())')"], capture_output=True, text=True, env=self.env, timeout=10)
        try: return json.loads(r.stdout or r.stderr)
        except ValueError: return f'{r.stdout}{r.stderr}'.strip()
    def until(self, code, want, seconds=4):
        """What it is in the end: as soon as it is what we want, or after that time."""
        stop = time.monotonic() + seconds
        while (got := self.lua(code)) != want and time.monotonic() < stop: time.sleep(.03)
        return got
    def write(self, data): os.write(self.fd, data.encode() if isinstance(data, str) else data)
    def type(self, text): self.write(text); time.sleep(.05)
    def press(self, *keys):
        for key in keys:
            *mods, name = key.split('+') if key != '+' else ['+']
            m = 1 + sum(MODS[x] for x in mods)
            if name in LETTERS: self.write(f'\x1b[1;{m}{LETTERS[name]}' if m > 1 else f'\x1bO{LETTERS[name]}' if name[0] == 'f' else f'\x1b[{LETTERS[name]}')
            elif name in NUMBERS: self.write(f'\x1b[{NUMBERS[name]};{m}~' if m > 1 else f'\x1b[{NUMBERS[name]}~')
            elif m == 1 and name in ('enter', 'tab', 'backspace'): self.write({'enter': '\r', 'tab': '\t', 'backspace': '\x7f'}[name])
            else: self.write(f'\x1b[{CODES.get(name) or ord(name)};{m}u')
            time.sleep(.04)
    def mouse(self, row, col, button=0, times=1, to=None, mod=0):
        """Rows and columns from 1. button: 0 left, 1 middle, 2 right, 64 wheel up, 65 wheel down."""
        for _ in range(times):
            self.write(f'\x1b[<{button + mod};{col};{row}M')
            if button >= 64: continue
            time.sleep(.02)
            if to: self.write(f'\x1b[<{button + 32};{to[1]};{to[0]}M'); time.sleep(.03); row, col = to
            self.write(f'\x1b[<{button + mod};{col};{row}m')
            time.sleep(.02)
        time.sleep(.06)
    def screen(self): return self.lua("vim.cmd.redraw(); local r = {}; for i = 1, vim.o.lines do local l = {}; for j = 1, vim.o.columns do l[j] = vim.fn.screenstring(i, j) end; r[i] = table.concat(l) end; return r")
    def find(self, text, nth=0, left=999):
        """Row and column of a text on the screen."""
        seen = [(i + 1, m.start() + 1) for i, line in enumerate(self.screen()) for m in re.finditer(re.escape(text), line) if m.start() < left]
        return seen[nth] if len(seen) > nth else None
    def close(self):
        if self.program.poll() is None:
            try: os.killpg(self.program.pid, 9)
            except ProcessLookupError: pass
        self.program.wait()
        try: os.close(self.fd)
        except OSError: pass
        Path(self.socket).unlink(missing_ok=True)

SHIM = {   # a clipboard of its own, and a server for a language that only this check knows
    'wl-copy': '#!/bin/sh\ncat >"$HOME/.clip"\n', 'wl-paste': '#!/bin/sh\ncat "$HOME/.clip" 2>/dev/null\n', 'gio': '#!/bin/sh\necho "$@" >>"$HOME/gio"\nfor last; do :; done\nmv "$last" "$HOME/trash"\n',
}
TEXT = "return vim.api.nvim_buf_get_lines(require'ary.tabs'.buffer(), 0, -1, false)"
MODE = 'return vim.api.nvim_get_mode().mode'
NAME = "return require'ary.tabs'.name(require'ary.tabs'.buffer())"
TABS = "local t = require'ary.tabs'; return vim.tbl_map(t.name, t.list(t.group()))"
SELECTED = "local e = require'ary.edit'; local a, b = e.selection(); return (a and e.text(a, b) or ''):sub(1, 30)"

def world(top, plugins=None):
    home = top / 'home'
    folder = home / 'projects'
    (folder / 'src').mkdir(parents=True); (top / 'bin').mkdir()
    (home / '.local/state/aryshell/code/logs').mkdir(parents=True)      # as 'aryshell edit' does it, or Neovim writes its log into the project
    for name, text in SHIM.items(): (top / 'bin' / name).write_text(text); (top / 'bin' / name).chmod(0o755)
    shutil.copy(tools / 'claude-stand-in.py', top / 'bin/claude')      # in every check, so that none can start the real one
    (folder / 'a.txt').write_text('one two three\nfour five six\nseven\n')
    (folder / 'b.txt').write_text('second file, one line\n')
    (folder / 'src/c.c').write_text('int add(int first, int second) { return first + second; }\nint main(void) {\n    int number = add(1, 2);\n    return number;\n}\n')
    env = {k: v for k, v in os.environ.items() if not re.match('XDG_|N?VIM|KITTY|HYPR|WAYLAND|DISPLAY|TMUX|CLAUDE|AI_AGENT', k)}
    env.update(HOME=str(home), NVIM_APPNAME='aryshell/code', TERM='xterm-kitty', COLORTERM='truecolor', PATH=f'{top}/bin:{env["PATH"]}', WAYLAND_DISPLAY='none', SHELL='/bin/sh', HISTFILE='', PS1='ready> ')
    if plugins:
        site = home / '.local/share/aryshell/code/site'
        site.parent.mkdir(parents=True); plugins.mkdir(parents=True, exist_ok=True); site.symlink_to(plugins.resolve())
    subprocess.run([sys.executable, tools / 'render.py'], env=env, stdout=subprocess.DEVNULL, check=True)
    dress(home, 'menu-dark')
    return home, folder, env
def dress(home, name):      # as tools/apps.py does it
    new = home / '.local/share/aryshell/.new'
    new.symlink_to(home / f'.local/share/aryshell/gen/{name}'); os.replace(new, home / '.local/share/aryshell/current')


def typing(e, folder):
    clip = Path(e.env['HOME']) / '.clip'
    e.type('Hey ')
    check('a file that was opened takes letters at once', e.until(TEXT + '[1]', 'Hey one two three'), 'Hey one two three')
    e.press('super+2', 'super+k'); time.sleep(.3); check('a key of the desktop writes nothing', e.lua(TEXT + '[1]'), 'Hey one two three')
    e.press('ctrl+z'); check('Ctrl+Z', e.until(TEXT + '[1]', 'one two three'), 'one two three')
    e.press('ctrl+shift+z'); check('Ctrl+Shift+Z', e.until(TEXT + '[1]', 'Hey one two three'), 'Hey one two three')
    e.press('ctrl+z', 'ctrl+y'); check('Ctrl+Y', e.until(TEXT + '[1]', 'Hey one two three'), 'Hey one two three')
    e.press('ctrl+z', 'ctrl+home', 'shift+right', 'shift+right', 'shift+right')
    check('Shift with an arrow selects', e.until(SELECTED, 'one'), 'one')
    e.type('1st'); check('what is typed takes the place of the selection', e.until(TEXT + '[1]', '1st two three'), '1st two three')
    e.press('ctrl+shift+right'); check('with Ctrl a word', e.until(SELECTED, ' two'), ' two')
    e.press('ctrl+c'); check('Ctrl+C puts it into the clipboard of the desktop', e.until("local f = io.open(vim.env.HOME .. '/.clip'); return f and f:read 'a'", ' two'), ' two')
    e.press('end', 'ctrl+v'); check('Ctrl+V', e.until(TEXT + '[1]', '1st two three two'), '1st two three two')
    clip.write_text('from outside\nand more'); e.press('ctrl+a', 'ctrl+v'); check('Ctrl+A and what another program has copied', e.until(TEXT, ['from outside', 'and more']), ['from outside', 'and more'])
    e.press('ctrl+z'); check('one step back is the whole text', e.until('return #vim.api.nvim_buf_get_lines(0, 0, -1, false)', 3), 3)
    e.press('ctrl+home', 'shift+down', 'ctrl+x'); check('Ctrl+X over two lines', e.until(TEXT, ['four five six', 'seven']), ['four five six', 'seven'])
    e.press('ctrl+v'); check('and back', e.until(TEXT + '[1]', '1st two three two'), '1st two three two')
    e.press('ctrl+home', 'alt+down'); check('Alt with an arrow moves the line', e.until(TEXT, ['four five six', '1st two three two', 'seven']), ['four five six', '1st two three two', 'seven'])
    e.press('shift+alt+down'); check('Shift+Alt copies it', e.until('return #vim.api.nvim_buf_get_lines(0, 0, -1, false)', 4), 4)
    e.press('ctrl+shift+k'); check('Ctrl+Shift+K takes it away', e.until('return #vim.api.nvim_buf_get_lines(0, 0, -1, false)', 3), 3)
    e.press('ctrl+home', 'shift+down', 'shift+down', 'tab'); check('Tab moves all selected lines in', e.until(TEXT, ['    four five six', '    1st two three two', 'seven']), ['    four five six', '    1st two three two', 'seven'])
    e.press('shift+tab'); check('Shift+Tab out again', e.until(TEXT + '[2]', '1st two three two'), '1st two three two')
    e.press('esc', 'ctrl+home', 'end', 'ctrl+backspace'); check('Ctrl+Backspace takes a word', e.until(TEXT + '[1]', 'four five '), 'four five ')
    for key in ('esc', 'esc', 'esc'): e.press(key)
    e.type('x'); check('Escape leads nowhere: letters are still letters', e.until(TEXT + '[1]', 'four five x'), 'four five x')
    e.press('ctrl+s'); check('Ctrl+S', e.until("return vim.fn.readfile('" + str(folder / 'a.txt') + "')", ['four five x', '1st two three two', 'seven']), ['four five x', '1st two three two', 'seven'])
    e.press('down', 'home', 'ctrl+right', 'ctrl+left'); e.press('ctrl+right', 'right', 'ctrl+d', 'ctrl+d'); e.type('2'); check('Ctrl+D: the next same word too', e.until(TEXT + '[2]', '1st 2 three 2'), '1st 2 three 2')
    e.press('backspace'); e.type('zwei'); check('and typing goes on in both', e.until(TEXT + '[2]', '1st zwei three zwei'), '1st zwei three zwei')
    e.press('esc', 'ctrl+f'); e.type('seven'); time.sleep(.3); check('Ctrl+F finds', e.find('1 of 1') is not None, True)
    e.press('esc'); check('and Escape leaves it selected', e.until(SELECTED, 'seven'), 'seven')
    e.press('ctrl+h'); time.sleep(.2); e.press('tab'); e.type('nine'); e.press('ctrl+alt+enter', 'esc'); check('Ctrl+H replaces', e.until(TEXT + '[3]', 'nine'), 'nine')


def click(e, text, nth=0, listed=False, **how):
    """On that text, once it is on the screen. listed: in the list of files."""
    for _ in range(60):
        if place := e.find(text, nth, 30 if listed else 999): break
        time.sleep(.05)
    else: check(f'"{text}" is on the screen', False, True); return
    e.mouse(place[0], place[1] + min(1, len(text) - 1), **how)
def shows(e, text, seconds=4):
    stop = time.monotonic() + seconds
    while time.monotonic() < stop:
        if e.find(text): return True
        time.sleep(.05)
    return False
def gone(e, text):
    for _ in range(60):
        if not e.find(text): return True
        time.sleep(.05)
    return False


def files_and_tabs(e, folder):
    e.press('ctrl+s')
    click(e, 'b.txt', listed=True)
    check('a click in the list shows a file', e.until(NAME, 'b.txt'), 'b.txt')
    click(e, 'src', listed=True); click(e, 'c.c', listed=True)
    check('a click on a folder opens it, and the next file takes the place of the one only looked at', e.until(TABS, ['a.txt', 'c.c']), ['a.txt', 'c.c'])
    click(e, 'b.txt', listed=True, times=2); time.sleep(.2); e.type('+')
    check('a double click keeps it open, ready to type', (e.until(TEXT + '[1]', '+second file, one line'), e.lua(TABS)), ('+second file, one line', ['a.txt', 'b.txt']))
    check('the tab of a file that is not saved has a dot', shows(e, 'b.txt  ●'), True)
    e.press('ctrl+s'); check('and a cross after Ctrl+S', shows(e, 'b.txt  ×'), True)
    click(e, 'a.txt  '); check('a click on a tab', e.until(NAME, 'a.txt'), 'a.txt')
    e.press('ctrl+tab'); check('Ctrl+Tab goes to the one before', e.until(NAME, 'b.txt'), 'b.txt')
    click(e, '×', e.lua(TABS).index('a.txt')); check('the cross closes', 'a.txt' in e.until(TABS, ['b.txt']), False)
    e.press('ctrl+shift+t'); check('Ctrl+Shift+T opens it again', e.until(NAME, 'a.txt'), 'a.txt')
    click(e, 'b.txt  ×', button=1); time.sleep(.2); check('the middle button closes', 'b.txt' in e.lua(TABS), False)
    e.press('ctrl+\\'); check('Ctrl+\\ splits', e.until("return #require'ary.tabs'.groups()", 2), 2)
    e.press('ctrl+w'); check('and Ctrl+W closes that part', e.until("return #require'ary.tabs'.groups()", 1), 1)
    e.press('ctrl+b'); check('Ctrl+B hides the list', e.until("return require'ary.side'.window() == nil", True), True)
    e.press('ctrl+b'); check('and brings it back', shows(e, 'PROJECTS'), True)
    # the menu of the list
    click(e, 'b.txt', listed=True, button=2); click(e, 'Rename...'); time.sleep(.2); e.type('new'); e.press('enter')
    check('right click, Rename', (shows(e, 'new.txt'), (folder / 'new.txt').is_file()), (True, True))
    click(e, 'src', listed=True, button=2); click(e, 'New file...'); time.sleep(.2); e.type('fresh.txt'); e.press('enter')
    check('right click, New file', (e.until(NAME, 'fresh.txt'), (folder / 'src/fresh.txt').is_file()), ('fresh.txt', True))
    click(e, 'new.txt', listed=True, button=2); click(e, 'Copy path'); time.sleep(.2)
    check('right click, Copy path', (Path(e.env['HOME']) / '.clip').read_text(), str(folder / 'new.txt'))
    click(e, 'new.txt', listed=True, button=2); click(e, 'Delete'); shows(e, 'Move to trash'); e.press('enter')
    check('right click, Delete: into the trash, after a question', (gone(e, 'new.txt'), (Path(e.env['HOME']) / 'trash').is_file(), sorted(p.name for p in folder.iterdir())), (True, True, ['a.txt', 'src']))
    e.press('ctrl+p'); time.sleep(.2); e.type('c.c'); e.press('enter')
    check('Ctrl+P goes to a file', e.until(NAME, 'c.c'), 'c.c')
    e.press('ctrl+shift+p'); time.sleep(.2); e.type('select all'); e.press('enter')
    check('Ctrl+Shift+P runs a command', e.until(SELECTED, 'int add(int first, int second)'), 'int add(int first, int second)')
    e.press('ctrl+home', 'ctrl+shift+f'); time.sleep(.2); e.type('return'); check('Ctrl+Shift+F searches in all files', shows(e, '2 results in 1 file'), True)
    click(e, 'return number;', times=2); check('a double click on a hit goes there', e.until(SELECTED, 'return'), 'return')
    check('at its line', e.lua('return vim.api.nvim_win_get_cursor(0)[1]'), 4)
    e.press('ctrl+shift+e', 'esc')


def code(e, folder):
    e.press('ctrl+g'); time.sleep(.2); e.type('2'); e.press('enter'); time.sleep(.2); e.press('end', 'enter')
    e.type('int numbers = 0;'); e.press('enter'); e.type('num')
    check('suggestions while typing', shows(e, 'numbers  '), True)
    e.press('tab'); got = e.until(TEXT + '[4]', '    numbers', 2)
    check('Tab takes one', got in ('    numbers', '    number'), True)
    e.type(' = (1'); check('a bracket brings its other half', e.until(TEXT + '[4]:sub(-6)', '= (1)'.rjust(6)), ' = (1)')
    e.type(')'); check('which is not typed twice', e.until(TEXT + '[4]:sub(-6)', ' = (1)'), ' = (1)')
    e.type(';'); e.press('ctrl+s')
    e.press('ctrl+/'); check('Ctrl+/ comments', e.until(TEXT + '[4]:sub(1, 7)', '    // '), '    // '); e.press('ctrl+/')
    (folder / 'p.py').write_text("if a:\n    print(f'{len(b())} files')\n"); e.lua("require'ary.tabs'.open('%s')" % (folder / 'p.py')); e.until(NAME, 'p.py'); e.press('ctrl+home', 'down', 'end', 'enter')
    e.type('def c(d):'); e.press('enter'); e.type('return d'); e.press('enter'); e.type('e')
    check('a new line begins where it should', e.until(TEXT, ['if a:', "    print(f'{len(b())} files')", '    def c(d):', '        return d', '    e']), ['if a:', "    print(f'{len(b())} files')", '    def c(d):', '        return d', '    e'])
    e.press('esc', 'ctrl+s', 'ctrl+w'); e.until(NAME, 'c.c')
    if not shutil.which('clangd'): print('     no clangd here: errors, definition and rename are not checked'); return
    e.press('ctrl+home', 'ctrl+f'); time.sleep(.1); e.type('add(1'); e.press('esc'); time.sleep(.2); e.press('left', 'f12')
    check('F12 goes to the definition', e.until('return vim.api.nvim_win_get_cursor(0)', [1, 4]), [1, 4])
    e.press('f2'); shows(e, 'New Name'); e.type('sum'); e.press('enter')
    check('F2 renames everywhere', e.until("local t = table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), ' '); return select(2, t:gsub('sum%(', ''))", 2), 2)
    e.press('ctrl+end'); e.type('oops'); check('an error is counted and has a line under it', e.until('return vim.diagnostic.count(0)[1] or 0', 1) >= 1, True)
    n = e.lua("local ns = vim.tbl_filter(function(n) return n:find 'diagnostic.underline' or n:find 'diagnostic/underline' end, vim.tbl_keys(vim.api.nvim_get_namespaces())); local c = 0; for _, m in ipairs(vim.api.nvim_buf_get_extmarks(0, -1, 0, -1, { details = true })) do if (m[4].hl_group or ''):find 'DiagnosticUnderlineError' then c = c + 1 end end; return c")
    check('drawn', n >= 1, True)
    e.press('ctrl+z'); time.sleep(.2)


def the_rest(e, folder, home):
    # the menu in a file, with a selection
    e.press('ctrl+home', 'shift+right', 'shift+right', 'shift+right')
    row, col = e.find('int sum') or e.find('int add')
    e.mouse(row, col + 1, button=2); click(e, 'Copy  '); time.sleep(.2)
    check('right click on a selection copies it, and it stays', ((home / '.clip').read_text(), e.until(SELECTED, 'int')), ('int', 'int'))
    e.mouse(row, col + 4, to=(row, col + 7)); check('dragging the mouse selects', len(e.until(SELECTED, 'sum')), 3)
    e.type('('); check('a bracket goes round it', '(' in e.until(TEXT + '[1]:sub(1, 9)', 'int (sum)'), True); e.press('ctrl+z', 'esc')

    e.press('ctrl+`'); check('Ctrl+` opens the terminal', shows(e, 'ready>'), True)
    e.type('echo $((40+2))\r'); check('which works, and the line at the foot stays', (shows(e, '42'), 'UTF-8' in e.screen()[-1]), (True, True))
    e.press('ctrl+`'); check('and hides it', e.until(MODE, 'i'), 'i')

    look = lambda: e.lua("local n = vim.api.nvim_get_hl(0, { name = 'Normal' }); return ('#%06x #%06x'):format(n.bg, n.fg)")
    for theme in render.themes():
        for l in render.LOOKS:
            v = render.values(theme, l); dress(home, f'{theme["id"]}-{l}')
            stop = time.monotonic() + 3; want = f'{v["bg"]} {v["fg"]}'.lower()
            while (now := look()) != want and time.monotonic() < stop: time.sleep(.02)
            if now != want: check(f'{theme["id"]} {l} in the open window', now, want)
            weak[f'{theme["id"]} {l}'] = e.lua(WEAK)
    check('an open window follows every theme, dark and light', len(weak), 2 * len(render.themes()))
    check('and every text has 4.5:1 on its ground', {k: v for k, v in weak.items() if v}, {})
    dress(home, 'menu-dark')

    e.press('ctrl+end'); e.type('// end')
    e.press('ctrl+q'); check('Ctrl+Q asks about what is not saved', shows(e, 'Do you want to save'), True)
    e.press('esc'); time.sleep(.2); check('Escape stays', e.program.poll(), None)
    time.sleep(1.2)
    e.close()      # as when the window is closed from outside

weak = {}
# Every pair of a letter and its ground that can stand on the screen, by the groups: those with a ground of their own, and the words of a file on the grounds of a file.
WEAK = """
  local function lum(c) local s = 0; for i, w in ipairs { .2126, .7152, .0722 } do local v = bit.band(bit.rshift(c, 24 - 8 * i), 255) / 255; s = s + w * (v <= .04045 and v / 12.92 or ((v + .055) / 1.055) ^ 2.4) end; return s end
  local function ratio(a, b) a, b = lum(a), lum(b); if a < b then a, b = b, a end; return (a + .05) / (b + .05) end
  local function hl(n) return vim.api.nvim_get_hl(0, { name = n, link = false }) end
  local out, skip = {}, { AryTabEdge = 1, AryTabLine = 1, ArySideLine = 1, AryRowSide = 1, AryRowCard = 1, AryRowBar = 1, AryChipEdge = 1, AryFieldEdge = 1, WinSeparator = 1, EndOfBuffer = 1, NvimTreeWinSeparator = 1, FloatBorder = 1, PmenuBorder = 1 }
  for name, g in pairs(vim.api.nvim_get_hl(0, {})) do
    if g.fg and g.bg and not skip[name] and not name:find '^Nvim' and not name:find '^RedrawDebug' and not name:find 'delimiter.vimdoc' and not name:find '^Float[A-Z]' and ratio(g.fg, g.bg) < 4.5 then out[#out + 1] = ('%s %.1f'):format(name, ratio(g.fg, g.bg)) end
  end
  for _, word in ipairs { 'Normal', 'Comment', 'String', 'Number', 'Keyword', 'Function', 'Type' } do for _, ground in ipairs { 'Normal', 'CursorLine' } do
    local r = ratio(hl(word).fg or hl('Normal').fg, hl(ground).bg); if r < 4.5 then out[#out + 1] = ('%s on %s %.1f'):format(word, ground, r) end
  end end
  for _, ground in ipairs { 'Visual', 'Search', 'LspReferenceText', 'DiffAdd', 'DiffDelete' } do local r = ratio(hl('Normal').fg, hl(ground).bg); if r < 4.5 then out[#out + 1] = ('text on %s %.1f'):format(ground, r) end end
  for _, word in ipairs { 'ArySideMuted', 'NvimTreeGitFileNewHL', 'NvimTreeGitFileDirtyHL', 'NvimTreeGitFileDeletedHL', 'NvimTreeGitFileIgnoredHL' } do local r = ratio(hl(word).fg, hl('ArySide').bg); if r < 4.5 then out[#out + 1] = ('%s in the list of files %.1f'):format(word, r) end end
  table.sort(out); return out
"""


def later(env, home, folder):
    """The same folder once more."""
    e = Editor(env)
    try:
        check('without a path: the folder and the files from before', e.until(NAME, 'c.c', 20), 'c.c')
        check('with what was not saved', e.until(TEXT + '[vim.api.nvim_buf_line_count(0)]', '}// end'), '}// end')
        e.press('ctrl+q'); shows(e, "Don't save"); e.press('right', 'enter')
        try: e.program.wait(3)
        except subprocess.TimeoutExpired: pass
        check('Ctrl+Q, "Don\'t save" ends it', e.program.poll(), 0)
        check('and nothing was written', '// end' in (folder / 'src/c.c').read_text(), False)
    finally: e.close()
    # how long it takes until a file stands there, in a terminal
    took = []
    for _ in range(5):
        e = Editor(env, folder / 'a.txt'); stop = time.monotonic() + 5
        while b'four five' not in e.out and time.monotonic() < stop: time.sleep(.001)
        took.append((time.monotonic() - e.begin) * 1000); e.close()
    took = statistics.median(took)
    print(f'     a file is on the screen after {took:.0f} ms')
    check('in less than 300 ms', took < 300, True)


def called(env, folder):
    """Plain `nvim` with the same setup: by hand in a folder, and by another program."""
    def git(*args): return subprocess.run(['git', '-c', 'user.name=x', '-c', 'user.email=x@x', *args], cwd=folder, env=env, capture_output=True, text=True).stdout.strip()
    def end(e):
        try: e.program.wait(4)
        except subprocess.TimeoutExpired: pass
        return e.program.poll()
    side = "return require'ary.side'.window() ~= nil"
    git('init', '-q'); git('add', '.'); git('commit', '-qm', 'one')
    message = folder / '.git/COMMIT_EDITMSG'; message.write_text('\n# a comment of Git\n')
    (folder / 'long.txt').write_text('\n'.join(map(str, range(1, 101))))
    first = Editor(env, '+42', folder / 'long.txt'); e = None
    try:
        check('+42 is the line', first.until("return vim.api.nvim_win_get_cursor(require'ary.tabs'.group())[1]", 42, 20), 42)
        e = Editor(env, folder / 'b.txt')
        check('a second window of a folder does not take what the first one has open', e.until(TABS, ['b.txt'], 20), ['b.txt']); e.close()
        e = Editor(env, message)
        check('a message for Git comes alone', (e.until(NAME, message.name, 20), e.lua(TABS), e.lua(side)), (message.name, [message.name], False))
        e.type('two'); e.press('ctrl+s'); time.sleep(.3); e.press('ctrl+w')
        check('and closing it ends the editor', (end(e), message.read_text()), (0, 'two\n# a comment of Git\n')); e.close()
        e = Editor(env, '-d', folder / 'a.txt', folder / 'b.txt')
        check('-d compares two files', (e.until("return #require'ary.tabs'.groups()", 2, 20), e.lua('return vim.wo.diff'), e.lua(side)), (2, True, False)); e.close()
        script = subprocess.run(['nvim', '--headless', '-u', repo / 'apps/nvim/init.lua', '-c', 'normal! dd', '-c', 'wq', folder / 'long.txt'], env=env, capture_output=True, text=True, timeout=20)
        check('a script reaches its file', (script.returncode, (folder / 'long.txt').read_text()[:4]), (0, '2\n3\n'))
    finally:
        first.close()
        if e: e.close()
    # the command itself, with a kitty that only says what it was asked
    fake = folder.parent.parent / 'bin/kitty'; fake.write_text('#!/bin/sh\nfor a; do case $a in +*) echo "$a";; esac; done\necho "$a"\n'); fake.chmod(0o755)
    (folder / 'odd:7').write_text('')
    def edit(*args): return subprocess.run([repo / 'bin/aryshell', 'edit', *args], cwd=folder, env=dict(env, XDG_RUNTIME_DIR=str(folder)), capture_output=True, text=True).stdout.split()
    a, odd = str(folder / 'a.txt'), str(folder / 'odd:7')
    check('aryshell edit takes a line', [edit('a.txt:42'), edit('a.txt:42:7'), edit('a.txt:42:'), edit('+42', 'a.txt'), edit('a.txt'), edit('odd:7'), edit()[:1]], [['+42', a]] * 4 + [[a], [odd], ['--']])
    fake.unlink(); (folder / 'odd:7').unlink()
    # what kitty keeps for itself elsewhere has to be let through
    names = {'F5': 'f5', '`': 'grave_accent', 'Bslash': 'backslash', 'CR': 'enter', 'PageUp': 'page_up', 'PageDown': 'page_down'}
    ours = {names.get(k, k.lower()) for k in re.findall(r"'<C-S-([^>]+)>'", (repo / 'apps/nvim/lua/ary/keys.lua').read_text())}
    check('kitty lets every key of Ctrl+Shift through', ours - set(re.findall(r'aryshell_code ctrl\+shift\+(\S+)', (repo / 'apps/kitty.conf').read_text())), set())

def replace(top, plugins):
    home, folder, env = world(top, plugins)
    (folder / 'd.txt').write_bytes(b'one $5\r\nand one\r\n'); (folder / 'e.txt').write_text('one'); (folder / 'e.txt').chmod(0o755)
    read = lambda name: (folder / name).read_bytes().decode()
    e = Editor(env, folder / 'a.txt', cwd=folder)
    try:
        e.until(NAME, 'a.txt', 30); e.press('ctrl+shift+h'); shows(e, 'Replace with'); e.type('one'); e.press('tab'); e.type('$1')
        check('Ctrl+Shift+H shows what will stand there', (shows(e, '5 results in 4 files'), shows(e, 'one$1 two')), (True, True))
        e.press('enter', 'enter'); check('Enter goes to the first hit, and again replaces it', (e.until("return vim.fn.readfile('%s')[1]" % (folder / 'a.txt'), '$1 two three'), read('b.txt')), ('$1 two three', 'second file, one line\n'))
        check('in an open file as something that can be undone', e.lua(TEXT + '[1]'), '$1 two three')
        shows(e, '4 results in 3 files'); e.press('ctrl+alt+enter')
        check('all of them only after a question', (shows(e, 'Replace 4 hits in 3 files'), read('b.txt')), (True, 'second file, one line\n'))
        e.press('enter'); shows(e, '4 replaced in 3 files')
        check('then in every file, line ends and rights as they were', (read('b.txt'), read('d.txt'), read('e.txt'), (folder / 'e.txt').stat().st_mode & 0o777), ('second file, $1 line\n', '$1 $5\r\nand $1\r\n', '$1', 0o755))
        e.press('ctrl+shift+p'); time.sleep(.2); e.type('take back the last'); time.sleep(.2); e.press('enter'); shows(e, 'Taken back in 3 of 3')
        check('and all of it can be taken back', (read('b.txt'), read('d.txt'), read('e.txt')), ('second file, one line\n', 'one $5\r\nand one\r\n', 'one'))
        click(e, '.*'); time.sleep(.2); e.press('ctrl+shift+h'); time.sleep(.2); e.press('ctrl+a'); e.type(r'(\w+) line'); e.press('tab', 'ctrl+a'); e.type('$1 row')
        check('an expression with its parts', shows(e, 'one lineone row'), True)
        click(e, 'one lineone row', button=2); click(e, 'Replace in this line'); time.sleep(.3)
        check('by the menu of the right button', read('b.txt'), 'second file, one row\n')
        e.press('esc'); e.type('x'); check('Escape leads back to the text', e.until(TEXT + '[1]:find "x" ~= nil', True), True)
    finally: e.close()

def git_bar(top, plugins):
    home, folder, env = world(top, plugins)
    def git(*args): return subprocess.run(['git', *args], cwd=folder, env=env, capture_output=True, text=True).stdout.strip()
    git('init', '-q'); git('config', 'user.name', 'x'); git('config', 'user.email', 'x@x'); git('add', '.'); git('commit', '-qm', 'one')
    (folder / 'a.txt').write_text('one two three\nfour 5 six\nseven\n'); (folder / 'src/c.c').write_text('int x;\n'); (folder / 'new.txt').write_text('new\n')
    status = lambda: git('status', '--porcelain', '-uall').split('\n')
    parts = "return vim.tbl_map(function(w) return require'ary.tabs'.name(vim.api.nvim_win_get_buf(w)) .. (vim.wo[w].diff and ' diff' or '') end, require'ary.tabs'.groups())"
    e = Editor(env, folder / 'b.txt', cwd=folder)
    try:
        e.until(NAME, 'b.txt', 30); shows(e, 'PROJECTS'); e.press('ctrl+shift+g')
        check('Ctrl+Shift+G shows what has changed', (shows(e, 'CHANGES  3'), shows(e, 'c.c  src')), (True, True))
        click(e, 'a.txt', listed=True)
        check('a click compares a file with what it was', e.until(parts, ['a.txt (before) diff', 'a.txt diff']), ['a.txt (before) diff', 'a.txt diff'])
        click(e, 'c.c', listed=True)
        check('the next one takes its place', e.until(parts, ['c.c (before) diff', 'c.c diff']), ['c.c (before) diff', 'c.c diff'])
        row, col = e.find('a.txt', left=30)
        e.mouse(row, 30); check('the plus stages', (shows(e, 'STAGED  1'), status()[0]), (True, 'M  a.txt'))
        click(e, 'a.txt', listed=True); check('what is staged is compared with the last commit', e.until(parts, ['a.txt (last commit) diff', 'a.txt (staged) diff']), ['a.txt (last commit) diff', 'a.txt (staged) diff'])
        row, col = e.find('a.txt', left=30); e.mouse(row, 30); check('the minus takes it out again', (gone(e, 'STAGED'), status()[0]), (True, ' M a.txt'.strip()))
        row, col = e.find('c.c', left=30); e.mouse(row, 27); check('taking changes back is asked first', (shows(e, 'Take back the changes in c.c'), (folder / 'src/c.c').read_text()), (True, 'int x;\n'))
        e.press('esc'); time.sleep(.2); check('and Escape keeps them', (folder / 'src/c.c').read_text(), 'int x;\n')
        e.mouse(row, 27); shows(e, 'Take back the changes in c.c'); e.press('enter'); gone(e, 'c.c  src'); check('else the file is as it was', (folder / 'src/c.c').read_text()[:7], 'int add')
        click(e, 'What has changed?'); e.press('ctrl+enter'); check('no commit without a message', (shows(e, 'Write a message first'), git('rev-list', '--count', 'HEAD')), (True, '1'))
        e.type('A second one'); e.press('enter', 'enter'); e.type('# with "more"')
        row, col = e.find('a.txt', left=30); e.mouse(row, 30); shows(e, 'STAGED  1'); click(e, 'Commit  '); shows(e, 'Committed: A second one')
        check('the message and only what was staged', (git('log', '-1', '--format=%B'), git('show', '--format=', '--name-only'), status()), ('A second one\n\n# with "more"', 'a.txt', ['?? new.txt']))
        e.press('tab', 'space'); check('by keys too: Tab goes into the list, Space stages', (shows(e, 'STAGED  1'), status()), (True, ['A  new.txt']))
        e.type('next'); check('letters go on in the message', e.until("return vim.api.nvim_get_current_line()", 'next'), 'next')
        e.press('esc'); e.press('ctrl+w'); time.sleep(.2); e.lua("require'ary.tabs'.open('%s')" % (folder / 'b.txt')); e.until(NAME, 'b.txt')
        e.type('Z'); check('and then one types in the file, which stands alone again', (e.until(TEXT + '[1]:sub(1, 1)', 'Z'), e.lua(parts)), ('Z', ['b.txt']))
        check('nothing was pushed, nothing is there to push to', git('remote'), '')
    finally: e.close()

def with_code(home, *names):
    """Extensions of Code that are really there, as copies: Python would write its caches between their files."""
    found = {name: sorted((Path.home() / '.vscode-oss/extensions').glob(name + '-*')) for name in names}
    for paths in found.values():
        if paths: shutil.copytree(paths[-1], home / '.vscode-oss/extensions' / paths[-1].name, symlinks=True)
    return [bool(paths) for paths in found.values()]

LINE = "return vim.api.nvim_win_get_cursor(require'ary.tabs'.group())[1]"
def debugger(top, plugins):
    home, folder, env = world(top, plugins)
    (folder / 'p.py').write_text('def add(a, b):\n    c = a + b\n    return c\n\nthing = {"x": 1, "list": [1, 2]}\nprint(add(2, 3))\nname = input("name? ")\nprint("hello", name)\n')
    (folder / 'm.c').write_text('#include <stdio.h>\nint twice(int n) {\n    int r = n * 2;\n    return r;\n}\nint main(void) {\n    int six = twice(3);\n    printf("it is %d\\n", six);\n    return 0;\n}\n')
    session = "local d = package.loaded.dap; return d ~= nil and d.session() ~= nil"
    e = Editor(env, folder / 'p.py', cwd=folder)
    try:
        e.until(NAME, 'p.py', 30); shows(e, 'PROJECTS')
        e.press('f5'); check('without an adapter it says what is missing', shows(e, 'needs debugpy'), True)
        python, lldb = with_code(home, 'ms-python.debugpy', 'vadimcn.vscode-lldb')
        row, col = e.find('c = a + b'); e.mouse(row, 36)
        check('a click at the left edge sets a breakpoint', shows(e, '●  2'), True)
        e.press('ctrl+g'); time.sleep(.2); e.type('6'); e.press('enter'); time.sleep(.2); e.press('f9'); check('F9 too', shows(e, '●  6'), True)
        e.press('up', 'enter', 'up'); check('it goes along with its line', (shows(e, '●  7'), gone(e, '●  6')), (True, True))
        e.press('ctrl+z', 'ctrl+s'); shows(e, '●  6')
        if python:
            e.press('f5'); check('F5 starts, and it stands at the breakpoint', (e.until(LINE, 6, 10), shows(e, 'thing  {')), (6, True))
            click(e, 'thing', listed=True); click(e, "'list'  ", listed=True); check('what has parts can be unfolded', (shows(e, "'x'  1"), shows(e, '0  1')), (True, True))
            e.press('f11'); check('F11 goes into the function', (e.until(LINE, 2), shows(e, 'add  p.py:2')), (2, True))
            e.press('f10'); check('F10 over the line', (e.until(LINE, 3), shows(e, 'c  5')), (3, True))
            click(e, '<module>', listed=True); check('a click in the calls goes there', e.until(LINE, 6), 6)
            e.press('ctrl+shift+y'); time.sleep(.2); e.type('add(20, 1) + 0'); e.press('enter'); check('the console counts with it', shows(e, '│21'), True)
            e.press('f5')
            click(e, 'RUN'); shows(e, 'name?'); e.type('you'); e.press('enter'); check('the program takes what is typed', shows(e, 'hello you'), True)
            check('and it ends', e.until(session, False), False)
            e.lua("vim.api.nvim_set_current_win(require'ary.tabs'.group())"); e.press('ctrl+end'); e.type('# end'); check('then one types on in the file', e.until(TEXT + '[8]:sub(-5)', '# end'), '# end'); e.press('ctrl+z', 'ctrl+s')
        else: print('     no debugpy of Code here: Python is not checked')
        if lldb and shutil.which('cc'):
            e.lua("require'ary.tabs'.open('%s')" % (folder / 'm.c')); e.until(NAME, 'm.c'); e.press('ctrl+g'); time.sleep(.2); e.type('3'); e.press('enter'); time.sleep(.2); e.press('f9'); shows(e, '●  3')
            e.press('f5'); check('a file in C is built and stands at its breakpoint', (e.until(LINE, 3, 15), shows(e, 'n  3'), shows(e, 'main  m.c:7')), (3, True, True))
            e.press('shift+f11'); check('Shift+F11 goes out of the function', e.until(LINE, 7), 7)
            e.press('shift+f5'); check('Shift+F5 ends it', e.until(session, False), False)
        else: print('     no CodeLLDB of Code here: C is not checked')
        time.sleep(.3)
    finally: e.close()
    e = Editor(env, folder / 'p.py', cwd=folder)
    try: check('the breakpoints are there again the next time', (e.until(NAME, 'p.py', 20), shows(e, '●  2'), e.lua("return #require'ary.marks'.list 'stop'")), ('p.py', True, 3 if lldb else 2))
    finally: e.close()

def cmake(top, plugins):
    home, folder, env = world(top, plugins)
    project = home / 'a project'; (project / 'src').mkdir(parents=True)
    (project / 'CMakeLists.txt').write_text('cmake_minimum_required(VERSION 3.20)\nproject(two CXX)\nadd_library(helper src/help.cpp)\nadd_executable(first src/first.cpp)\ntarget_link_libraries(first helper)\nadd_executable(second src/second.cpp)\n')
    (project / 'src/help.cpp').write_text('int help(int n) { return n + 1; }\n')
    (project / 'src/first.cpp').write_text('#include <iostream>\nint help(int);\nint main() {\n    int n = help(41);\n    std::cout << "first says " << n << std::endl;\n}\n')
    (project / 'src/second.cpp').write_text('#include <iostream>\nint main() { std::string who; std::cin >> who; std::cout << "second heard " << who << std::endl; }\n')
    (project / 'say.py').write_text('import os\nprint("python in", os.path.basename(os.getcwd()))\n')
    if not shutil.which('cmake'): print('     no cmake here: not checked'); return
    lldb, = with_code(home, 'vadimcn.vscode-lldb')
    e = Editor(env, project, project / 'src/first.cpp', cwd=project)
    try:
        e.until(NAME, 'first.cpp', 30); shows(e, 'A PROJECT')
        check('a CMake project is known by its line at the foot', shows(e, 'Build   Choose the program') or 'Choose the program' in e.screen()[-1], True)
        e.press('ctrl+f5'); check('Ctrl+F5 configures and asks which program', (shows(e, 'The program to run', 20), shows(e, 'second')), (True, True))
        e.type('first'); time.sleep(.2); e.press('enter'); check('builds it and runs it', shows(e, 'first says 42', 20), True)
        check('for the debugger, and with the list for clangd', ('CMAKE_BUILD_TYPE:STRING=Debug' in (project / 'build/CMakeCache.txt').read_text(), (project / 'build/compile_commands.json').is_file()), (True, True))
        check('the second program was not built for that', (project / 'build/second').exists(), False)
        e.press('f7'); stop = time.monotonic() + 20
        while not (project / 'build/second').exists() and time.monotonic() < stop: time.sleep(.05)
        check('F7 builds everything', (project / 'build/second').exists(), True); time.sleep(.5)
        click(e, 'first  '); shows(e, 'The program to run'); e.type('second'); time.sleep(.2); e.press('enter')
        check('a click at the foot chooses another one', 'second' in e.until("return require'ary.folders'.memory.target", 'second'), True)
        e.press('ctrl+f5'); e.until(MODE, 't', 15); shows(e, 'RUN'); time.sleep(.3); e.type('me'); e.press('enter'); check('a program that asks gets its answer', shows(e, 'second heard me'), True)
        check('and when it is over one types in the file again', e.until(MODE, 'i'), 'i')
        e.lua("require'ary.folders'.memory.target = 'first'"); e.press('ctrl+home'); e.type('oops '); e.press('ctrl+f5'); check('a build that fails says so and runs nothing', shows(e, 'The build has failed', 20), True)
        e.press('ctrl+z'); time.sleep(.2); e.press('ctrl+s')
        if lldb:
            e.press('ctrl+g'); time.sleep(.2); e.type('5'); e.press('enter'); time.sleep(.2); e.press('f9', 'f5')
            check('F5 debugs the chosen program', (e.until(LINE, 5, 20), shows(e, 'n  42')), (5, True)); e.press('shift+f5'); time.sleep(.5)
        e.press('ctrl+shift+d'); check('the bar names what F5 starts', shows(e, '  first            '), True)
        e.lua("require'ary.tabs'.open('%s')" % (project / 'say.py')); e.until(NAME, 'say.py'); check('for a Python file it is that file', shows(e, 'The open file'), True)
        click(e, '\ueb2c', 0)
        check('a Python file runs by the button over it', shows(e, 'python in a project'), True)
    finally: e.close()

def tasks(top, plugins):
    home, folder, env = world(top, plugins)
    project = folder / 'a project'; (project / '.vscode').mkdir(parents=True); (project / 'src').mkdir()
    (project / 'check me.sh').write_text('#!/bin/sh\necho "$# of $1 in ${PWD##*/}, $WHO"\n'); (project / 'check me.sh').chmod(0o755)
    text = """{ // as in Code /* */
      "tasks": [
        { "label": "other", "command": "echo wrong", "group": "build" },
        { "label": "check", "type": "shell", "command": "no-such.bat", "linux": { "command": "${workspaceFolder}/check me.sh" }, "args": ["${fileBasename}"],
          "options": { "cwd": "${workspaceFolder}/src", "env": { "WHO": "me" } }, "group": { "kind": "build", "isDefault": true } },
      ],
    }"""
    (project / '.vscode/tasks.json').write_text(text)
    for name, words in (("it's; a.txt", 'x\n'), ('a.mesh', '#version 460\n'), ('a.task', '#version 460\n'), ('plan.spec', '# words\npixel 1 2\n'), ('rpm.spec', '# a package\nName: x\n')): (project / 'src' / name).write_text(words)
    e = Editor(env, project / "src/it's; a.txt", cwd=folder)
    try:
        e.until(NAME, "it's; a.txt", 30); time.sleep(.5)
        e.type('new '); e.press('ctrl+shift+b')
        check('Ctrl+Shift+B starts the build task above the file, with its name as one word', shows(e, "1 of it's; a.txt in src, me"), True)
        check('and the file was saved before', (project / "src/it's; a.txt").read_text(), 'new x\n')
        (project / '.vscode/tasks.json').write_text('{ "tasks": [ { "label": "line", "command": "echo one | tr o 0", "group": "build" } ] }')
        e.press('ctrl+shift+b'); check('a line for the shell works too', shows(e, '0ne'), True)
        (project / '.vscode/tasks.json').write_text("""{ "tasks": [ { "label": "long", "command": "seq 12; sleep .2; echo at the e''nd", "group": "build" } ] }""")
        e.press('ctrl+shift+b'); check('the end of a long one is in sight', shows(e, 'at the end', 3), True)
        (project / '.vscode/tasks.json').write_text('{ "tasks": [ { "label": "asks", "command": "echo ${input:x}", "group": "build" } ] }')
        e.press('ctrl+shift+b'); check('what it cannot fill in it says', shows(e, 'needs ${input:x}'), True)
        types = {}
        for name in ('a.mesh', 'a.task', 'plan.spec', 'rpm.spec'): e.lua("require'ary.tabs'.open('%s')" % (project / 'src' / name)); e.until(NAME, name); types[name] = e.lua('return vim.bo.filetype')
        check('kinds of files', types, {'a.mesh': 'glsl', 'a.task': 'glsl', 'plan.spec': 'jproperties', 'rpm.spec': 'spec'})
    finally: e.close()

def notes(top, plugins):
    home, folder, env = world(top, plugins)
    (folder / 'n.c').write_text("""// TODO: make it fast, a mispeled word
// ! never twice
int find(const char *all, int first) {
    if (first) {
        int one = 1;
        long number = 22;   // FIXME wrong
        return one;
    }
}
""")
    (folder / 'read.md').write_text('# Text\n\nTODO write this\n'); (folder / 'other.c').write_text('int TODO = 1;\n')
    # how a place on the screen looks: its colours and what is under it
    look = lambda row, col: e.lua(f"vim.cmd.redraw(); local c = vim.api.nvim__inspect_cell(1, {row - 1}, {col - 1})[2]; return {{ fg = c.foreground, bg = c.background, curl = c.undercurl }}")
    colour = lambda name, part='fg': e.lua(f"return vim.api.nvim_get_hl(0, {{ name = '{name}', link = false }}).{part}")
    e = Editor(env, folder / 'n.c', cwd=folder)
    try:
        e.until(NAME, 'n.c', 30); shows(e, 'PROJECTS'); e.until("return require'ary.notes'.ready == true", True)
        at = lambda text: e.find(text)
        row, col = at('TODO'); check('TODO stands out in a comment', e.until(f"vim.cmd.redraw(); return vim.api.nvim__inspect_cell(1, {row - 1}, {col - 1})[2].background", colour('AryTodo', 'bg')), colour('AryTodo', 'bg'))
        row, col = at('FIXME'); check('FIXME in another colour', look(row, col)['bg'], colour('AryFixme', 'bg'))
        row, col = at('! never'); check('a comment that begins with ! too', look(row, col + 3)['fg'], colour('AryBad'))
        row, col = at('int one'); check('each step of the indent has a colour of its own', [look(row, col - 8)['fg'], look(row, col - 4)['fg']], [colour('AryStep1'), colour('AryStep2')])
        row, col = at('mispeled'); check('a wrong word in a comment has a line under it, the code has none', (look(row, col).get('curl'), look(*at('char')).get('curl')), (True, None))
        e.press('ctrl+f'); time.sleep(.2); e.type('mispeled'); e.press('esc'); time.sleep(.2); e.press('left', 'ctrl+.')
        check('Ctrl+. knows better ones', shows(e, 'Add "mispeled" to the dictionary'), True)
        e.press('enter'); check('and puts one in', e.until(TEXT + '[1]:find "misspelled" ~= nil', True), True)
        e.press('ctrl+z'); row, col = at('mispeled'); e.mouse(row, col + 2, button=2); click(e, 'Add "mispeled"'); time.sleep(.3)
        check('the right button adds it to the dictionary', (look(*at('mispeled')).get('curl'), 'mispeled' in (home / '.local/share/aryshell/code/spell/en.utf-8.add').read_text()), (None, True))
        if shutil.which('clangd'): e.press('ctrl+end'); e.type('oops'); check('an error stands at the end of its line', e.until("return #vim.diagnostic.get(0) > 0", True, 8) and any(shows(e, 'oops     ' + m, 1) for m in e.lua("return vim.tbl_map(function(d) return d.message:sub(1, 25) end, vim.diagnostic.get(0))")), True); e.press('ctrl+z')
        e.press('ctrl+alt+t'); check('Ctrl+Alt+T lists them all, and only from comments and texts', (shows(e, '3 results in 2 files'), e.find('other.c', left=30)), (True, None))
        e.type('wrong'); check('what is typed filters', shows(e, '1 result in 1 file'), True)
        e.press('enter'); check('Enter goes there', e.until(LINE, 6), 6)
        e.press('ctrl+shift+f'); check('the search is the search again', (shows(e, 'SEARCH'), gone(e, 'TODO AND')), (True, True)); e.press('esc', 'ctrl+b', 'ctrl+b')
        e.press('ctrl+g'); time.sleep(.2); e.type('6'); e.press('enter'); time.sleep(.2); e.press('alt+a')
        check('Alt+A puts the signs below each other', e.until(TEXT + '[5]', '        int one     = 1;'), '        int one     = 1;')
        e.press('ctrl+alt+d'); time.sleep(.4); e.type('Finds it'); e.press('tab'); e.type('where')
        check('Ctrl+Alt+D writes the comment above the function', e.until('return vim.api.nvim_buf_get_lines(0, 2, 9, false)', None, .3)[:7], ['/**', ' * @brief Finds it', ' *', ' * @param all where', ' * @param first ', ' * @return ', ' */'])
        e.press('esc', 'ctrl+z', 'ctrl+z', 'ctrl+z'); e.until(TEXT + '[3]:sub(1, 8)', 'int find')
        e.press('ctrl+home', 'down', 'end', 'enter'); e.type('/**'); e.press('enter'); time.sleep(.4); check('so does /** with Enter', e.until(TEXT + '[4]', ' * @brief What it does'), ' * @brief What it does')
        e.press('esc', 'ctrl+s'); e.press('ctrl+home', 'ctrl+alt+k'); e.press('ctrl+end', 'ctrl+alt+k'); e.lua("require'ary.tabs'.open('%s')" % (folder / 'read.md')); e.until(NAME, 'read.md'); e.press('ctrl+home', 'ctrl+alt+k')
        e.press('ctrl+alt+l'); check('bookmarks: the next one, in another file too', (e.until(NAME, 'n.c'), e.lua(LINE)), ('n.c', 1))
        e.press('ctrl+alt+l'); check('and the one below it', e.until(LINE, e.lua('return vim.api.nvim_buf_line_count(0)')) > 10, True)
        e.press('ctrl+alt+j', 'ctrl+alt+j'); check('and back', e.until(NAME, 'read.md'), 'read.md')
        row, col = at('TODO write'); e.mouse(row, 36, button=2); click(e, 'Bookmark on or off'); time.sleep(.2); check('the right button in the margin sets one', e.lua("return #require'ary.marks'.list 'book'"), 4)
        e.type('Z'); check('and one types on', e.until("return table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false)):find 'Z' ~= nil", True), True); e.press('ctrl+z')
    finally: e.close()

def languages(top, plugins):
    home, folder, env = world(top, plugins)
    (folder / 's.frag').write_text('#version 330 core\nout vec4 c;\nvoid main() {\n    c = vec4(1.0, y, 0, 1);\n}\n')
    (folder / 'x.js').write_text('let a=1\nfunction f( b ){ return b }\n'); (folder / 'p.py').write_text('import sys\nimport json\ndef f( a,b ):\n    return json.dumps(a)+sys.argv[b]\n')
    e = Editor(env, folder / 's.frag', cwd=folder)
    go = lambda name: (e.lua("require'ary.tabs'.open('%s')" % (folder / name)), e.until(NAME, name))
    clients = "return vim.tbl_map(function(c) return c.name end, vim.lsp.get_clients { bufnr = 0 })"
    try:
        e.until(NAME, 's.frag', 30)
        if shutil.which('glslangValidator'): check('an error in a shader', shows(e, "'y' : undeclared"), True)
        e.lua("vim.diagnostic.set(vim.api.nvim_create_namespace 'long', 0, { { lnum = 1, col = 0, message = ('a long word '):rep(30) .. 'the end.\\nand a note' }, { lnum = 2, col = 0, message = 'short' } })")
        e.press('ctrl+home', 'down'); check('a message too long for its line stands whole below it', shows(e, 'the end.') and shows(e, 'and a note'), True)
        e.type(' '); time.sleep(.5); check('also while typing', shows(e, 'and a note'), True); e.press('backspace')
        e.press('down'); check('and is gone when the cursor leaves', gone(e, 'and a note'), True)
        time.sleep(.5); check('a short one stays at the end of its line', e.lua("return #vim.api.nvim_buf_get_extmarks(0, vim.api.nvim_create_namespace 'ary.whole', 0, -1, {})"), 0)
        if not shutil.which('prettier'): go('x.js'); e.press('shift+alt+f'); check('it says that prettier is missing', shows(e, 'The package prettier does.'), True)
    finally: e.close()
    pretty, ruff, jedi = with_code(home, 'esbenp.prettier-vscode', 'charliermarsh.ruff', 'ms-python.python')
    e = Editor(env, folder / 'x.js', cwd=folder)
    try:
        e.until(NAME, 'x.js', 30); shows(e, 'PROJECTS')
        if pretty and shutil.which('node'):
            e.press('shift+alt+f'); check('prettier of Code formats', e.until(TEXT + '[2]', 'function f(b) {'), 'function f(b) {')
            e.press('ctrl+z'); check('Ctrl+Z takes it back in one step', e.until(TEXT, ['let a=1', 'function f( b ){ return b }']), ['let a=1', 'function f( b ){ return b }'])
        go('p.py')
        if ruff:
            e.until(clients, ['python', 'ruff'] if jedi else ['ruff'], 10); time.sleep(.5)
            e.lua("require'ary.keys'.box '> sort the imports'"); time.sleep(.3); e.press('enter'); check('ruff of Code sorts the imports', e.until(TEXT + '[1]', 'import json'), 'import json')
            time.sleep(.3); e.press('shift+alt+f'); check('and formats', e.until("return table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), '\\n'):find('def f(a, b):', 1, true) ~= nil", True), True)
        if jedi: e.press('ctrl+end', 'enter'); e.type('js'); check('Python has suggestions from the server of Code', shows(e, 'json      ') or e.lua(clients), True)
    finally: e.close()

def claude(top, plugins):
    home, folder, env = world(top, plugins)
    e = Editor(env, folder, folder / 'a.txt', cwd=folder, cols=170)
    locks = lambda: len(list((home / '.claude/ide').glob('*.lock')))
    FILE = "local t = require'ary.tabs'; for _, w in ipairs(t.groups()) do local b = vim.api.nvim_win_get_buf(w); if vim.b[b].claudecode_diff_tab_name then return t.name(b) end end; return ''"
    def tell(text):
        if e.lua(MODE) != 't': e.press('ctrl+esc'); e.until(MODE, 't')
        e.type(text); e.press('enter')
    try:
        e.until(NAME, 'a.txt', 30); shows(e, 'PROJECTS')
        check('nothing listens before the first use', (locks(), e.lua("return package.loaded.claudecode == nil")), (0, True))
        e.press('ctrl+esc'); check('Ctrl+Esc starts Claude Code at the right', (shows(e, 'stand-in for Claude'), shows(e, 'CLAUDE CODE'), e.until(MODE, 't'), locks()), (True, True, 't', 1))
        e.press('ctrl+esc'); check('and goes back to the file, one types on', e.until(MODE, 'i'), 'i')
        e.press('ctrl+home', 'shift+down', 'shift+down'); check('it is told what is selected', shows(e, r"sees a.txt: 'one two three\nfour"), True)
        e.press('alt+k'); check('Alt+K sends the lines', (shows(e, '@a.txt#1-2'), e.until(MODE, 't')), (True, 't')); e.press('enter')
        tell('propose a.txt three 3'); check('what it proposes stands beside the file', (e.until(FILE, 'a.txt (Claude)'), shows(e, 'one two 3'), e.until(MODE, 't')), ('a.txt (Claude)', True, 't'))
        click(e, 'Take'); check('Take takes it', (shows(e, 'answer FILE_SAVED'), e.until(FILE, ''), e.until(TEXT + '[1]', 'one two 3'), (folder / 'a.txt').read_text()[:9]), (True, '', 'one two 3', 'one two 3'))
        e.lua("require'ary.tabs'.open('%s')" % (folder / 'a.txt')); e.until(MODE, 'i'); e.press('ctrl+home'); e.type('Z'); tell('propose a.txt two 2'); check('nothing is proposed over what is not saved, and it says so', (shows(e, 'Claude wants to change'), e.lua(FILE)), (True, '')); e.press('ctrl+esc'); e.until(MODE, 'i'); e.press('ctrl+z', 'ctrl+f'); time.sleep(.3); e.press('esc'); time.sleep(.2); check('a box is not taken for a file', e.find("sees : ''"), None)
        tell('propose src/c.c number total'); e.until(FILE, 'c.c (Claude)'); click(e, 'Leave'); check('Leave does not', (shows(e, 'answer DIFF_REJECTED'), e.until(FILE, ''), 'total' in (folder / 'src/c.c').read_text()), (True, '', False))
        tell('propose src/new.c x int'); e.until(FILE, 'new.c (Claude)'); e.press('ctrl+esc'); e.until(MODE, 'i'); e.press('end'); e.type(' y;'); e.press('ctrl+s')
        check('a new file, changed by hand first, taken with Ctrl+S', (e.until(FILE, ''), (time.sleep(.3), (folder / 'src/new.c').read_text())[1]), ('', 'x y;\n'))
        e.lua("require'ary.tabs'.open('%s')" % (folder / 'b.txt')); e.until(MODE, 'i'); tell(f'write {folder}/b.txt written by it'); check('a file that it writes itself is new at once', e.until(TEXT + '[1]', 'written by it'), 'written by it')
        e.press('ctrl+esc'); e.until(MODE, 'i'); e.press('ctrl+`'); check('the terminal below goes beside it', (shows(e, 'TERMINAL'), e.lua("local w, h = 0, 0; for _, x in ipairs(vim.api.nvim_tabpage_list_wins(0)) do if vim.w[x].ary_beside then h = vim.api.nvim_win_get_height(x) end end; return h > 30")), (True, True)); e.press('ctrl+`')
        e.mouse(1, 168); check('hidden, it goes on', (gone(e, 'CLAUDE CODE'), locks()), (True, 1))
        tell('bye'); check('when it ends its window goes, and one types on', (gone(e, 'CLAUDE CODE'), e.until(MODE, 'i')), (True, 'i'))
        e.press('ctrl+q'); e.program.wait(5); check('nothing listens afterwards', locks(), 0)
    finally: e.close()

PARTS = {'replace': replace, 'git': git_bar, 'debug': debugger, 'cmake': cmake, 'tasks': tasks, 'notes': notes, 'languages': languages, 'claude': claude}

def main():
    plugins = [a for a in sys.argv[1:] if a != 'base' and a not in PARTS]
    plugins = Path(plugins[0]) if plugins else None
    for name in [a for a in sys.argv[1:] if a == 'base' or a in PARTS] or ['base', *PARTS]:
        print(name); begin = time.monotonic()
        if name == 'base': base(plugins)
        else:
            top = Path(tempfile.mkdtemp(prefix='ary-nvim-', dir='/tmp'))
            try: PARTS[name](top, plugins)
            finally: shutil.rmtree(top, ignore_errors=True)
        print(f'     {time.monotonic() - begin:.0f} s')
    print(f'{nestlib.failed} failed' if nestlib.failed else 'all good')
    sys.exit(bool(nestlib.failed))

def base(plugins):
    top = Path(tempfile.mkdtemp(prefix='ary-nvim-', dir='/tmp'))
    e = None
    try:
        home, folder, env = world(top, plugins)
        e = Editor(env, folder, folder / 'a.txt')
        check('it opens', e.until(NAME, 'a.txt', 30), 'a.txt')
        typing(e, folder); files_and_tabs(e, folder); code(e, folder); the_rest(e, folder, home); later(env, home, folder); called(env, folder)
        check('nothing outside the folders of aryshell', sorted(str(p.relative_to(home)) for p in home.rglob('*') if p.is_file() and not p.is_relative_to(folder) and 'aryshell' not in p.parts), ['.clip', 'gio', 'trash'])
    finally:
        if e: e.close()
        shutil.rmtree(top, ignore_errors=True)

if __name__ == '__main__': main()
