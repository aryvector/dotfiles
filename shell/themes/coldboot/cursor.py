#!/usr/bin/env python3
"""Cuts cursor/ of cold boot: every shape as an Xcursor file with 24, 32 and 48 px and as a hyprcursor. The names that lead to a shape stay as they are.
Then cuts cursor-<kind>/ for each of KINDS: its arrow, its link and what it shows while it works; every other shape is a link into cursor/.
usage: cursor.py      Needs pillow, then tools/cursor-preview.py coldboot.
Everything is drawn on a field of 16 squares; the letters are the colours in C. A field is a third larger than the size
that is asked for, so that a square is 2, 3 and 4 px and stays sharp."""
import json, struct, zipfile
from pathlib import Path
from PIL import Image

HERE = Path(__file__).resolve().parent
OUT, SIZES, N, BEAT = HERE / 'cursor', ((24, 2), (32, 3), (48, 4)), 16, 140
C = {'X': '#17245a', 'w': '#ffffff', 'i': '#bfe0ff', 'e': '#86c3f5', 'b': '#3a78d8', 'r': '#ff5f8f', 'R': '#d5205c',
     'n': '#17245a', 'm': '#2b3b91', 'p': '#9fd0ff', 'y': '#ffe08a', 'v': '#b6b4f2', 'V': '#7d79cf', 'u': '#e4e2ff'}

ARROW = '''XX
XwX
XwwX
XwwwX
XwwwwX
XwwwwwX
XwwwwwwX
XwwwwwwwX
XwwwwwwwwX
XwwwwwXXXX
XwwXwwX
XwX.XwwX
XX..XwwX
.....XX'''
POINT = '''....XX
...XwwX
...XwwX
...XwwX
...XwwXXX
...XwwXwwXXX
.XXXwwXwwXwwX
XwwXwwwwwwwwX
XwwwwwwwwwwwX
.XwwwwwwwwwwX
..XwwwwwwwwwX
..XwwwwwwwwX
...XwwwwwwwX
...XXXXXXXXX'''
BEAM = '''XXX.XXX
XwwXwwX
.XXwXX
..XwX
..XwX
..XwX
..XwX
..XwX
..XwX
..XwX
.XXwXX
XwwXwwX
XXX.XXX'''
SIDE = '''...X......X
..XX......XX
.XwX......XwX
XwwXXXXXXXXwwX
XwwwwwwwwwwwwX
XwwXXXXXXXXwwX
.XwX......XwX
..XX......XX
...X......X'''
SPLIT = '''...X.XXXX.X
..XX.XwwX.XX
.XwX.XwwX.XwX
XwwXXXwwXXXwwX
XwwwwwwwwwwwwX
XwwXXXwwXXXwwX
.XwX.XwwX.XwX
..XX.XwwX.XX
...X.XXXX.X'''
SLANT = '''XXXXXX
XwwwX
XwwX
XwwwX
XwXwwX
XX.XwwX...X
X...XwwX.XX
.....XwwXwX
......XwwwX
.......XwwX
......XwwwX
.....XXXXXX'''
MOVE = '''......XX
.....XwwX
....XwwwwX
....XXwwXX
..XX.XwwX.XX
.XwXXXwwXXXwX
XwwwwwwwwwwwwX
XwwwwwwwwwwwwX
.XwXXXwwXXXwX
..XX.XwwX.XX
....XXwwXX
....XwwwwX
.....XwwX
......XX'''
HAND = '''....XXXX
.XXXwXwXXX
.XwXwXwXwX
.XwXwXwXwXX
.XwXwXwXwXwX
XXwwwwwwwXwX
XwXwwwwwwwwX
XwwwwwwwwwwX
.XwwwwwwwwwX
.XwwwwwwwwwX
..XwwwwwwwX
...XwwwwwwX
...XXXXXXXX'''
FIST = '''..XXXXXXX
.XwXwXwXwX
.XwXwXwXwXX
XXwwwwwwwXwX
XwwwwwwwwwwX
XwwwwwwwwwwX
.XwwwwwwwwwX
..XwwwwwwwX
...XwwwwwwX
...XXXXXXXX'''
CROSS = '''.....XXX
.....XwX
.....XwX
.....XwX
.....XwX
XXXXXX.XXXXXX
XwwwwX.XwwwwX
XXXXXX.XXXXXX
.....XwX
.....XwX
.....XwX
.....XwX
.....XXX'''
GLASS = '''...XXXXX
..XwwwwwX
.XwiiiiiwX
XwiiiiiiiwX
XwiiiiiiiwX
XwiiiiiiiwX
XwiiiiiiiwX
XwiiiiiiiwX
.XwiiiiiwX
..XwwwwwXwX
...XXXXXXwwX
.........XwwX
..........XwX
...........XX'''
NOT = '''....XXXXX
...XrrrrrX
..XrrrrrrrX
.XrrwrrrwrrX
XrrwwwrwwwrrX
XrrrwwwwwrrrX
XrrrrwwwrrrrX
XrrrwwwwwrrrX
XrrwwwrwwwrrX
.XrrwrrrwrrX
..XrrrrrrrX
...XrrrrrX
....XXXXX'''
ASKS = '''.XXXX
XwwwwX
XwXXwX
.X.XwX
..XwX
..XXX
..XwX
..XXX'''
PLUS = '''..XXX
..XwX
XXXwXXX
XwwwwwX
XXXwXXX
..XwX
..XXX'''
MENU = '''XXXXXXX
XwwwwwX
XwXXXwX
XwwwwwX
XwXXXwX
XwwwwwX
XXXXXXX'''
FLAKE = '''.....#.....
...#.#.#...
.#..###..#.
..#..#..#..
.###.#.###.
#...###...#
.###.#.###.
..#..#..#..
.#..###..#.
...#.#.#...
.....#.....'''
FLECK = '''..#..
#.#.#
.###.
#.#.#
..#..'''
STAR = '''..X
.XyX
XyyyX
.XyX
..X'''
STAR_ON = '''...X
...X
..XyX
XXywyXX
..XyX
...X
...X'''
SIGN = {'+': ((3, 5), (4, 5), (5, 5), (6, 5), (7, 5), (5, 3), (5, 4), (5, 6), (5, 7)), '-': ((3, 5), (4, 5), (5, 5), (6, 5), (7, 5))}
NEAR = [(i, j) for i in (-1, 0, 1) for j in (-1, 0, 1) if i or j]

def field(*parts):
    """{(x, y): letter} of drawings laid over each other, each with its corner."""
    return {(x + dx, y + dy): c for d, dx, dy in parts for y, row in enumerate(d.split('\n')) for x, c in enumerate(row) if c != '.'}
def turned(d): return '\n'.join(''.join(r[x] if x < len(r) else '.' for r in d.split('\n')) for x in range(max(map(len, d.split('\n')))))
def mirrored(d): w = max(map(len, d.split('\n'))); return '\n'.join(r.ljust(w, '.')[::-1] for r in d.split('\n'))
def painted(squares, paint): return {p: paint(squares, *p) if c == 'w' else c for p, c in squares.items()}
def edged(edge, body='w'):
    """The side away from the light has the colour of the edge."""
    return lambda at, x, y: edge if at.get((x + 1, y)) == 'X' else body
def ice(*parts): return painted(field(*parts), edged('e'))
def grown(d, r, dx, dy, ink='w', tip='e', rim='X'):
    """A crystal that has grown so far from its middle, with a line around it."""
    rows = d.split('\n'); mid = len(rows) // 2
    at = {(x, y) for y, row in enumerate(rows) for x, c in enumerate(row) if c == '#' and max(abs(x - mid), abs(y - mid)) <= r}
    return {(x + dx, y + dy): c for (x, y), c in ({(x + i, y + j): rim for x, y in at for i, j in NEAR} | {(x, y): tip if max(abs(x - mid), abs(y - mid)) > 2 else ink for x, y in at}).items()}

BIG, LITTLE, MID = (0, 1, 2, 3, 4, 5, 5, 5), (0, 1, 2, 2), (8, 8)
def wait(**how): return MID, [grown(FLAKE, r, 2, 2, **how) for r in BIG]
def busy(arrow, **how): return (0, 0), [{**arrow, **grown(FLECK, r, 10, 10, **how)} for r in LITTLE]
ARROWS, TIP = ice((ARROW, 0, 0)), (4, 0)
SHAPES = {   # name: (hot spot, frames)
    'default': ((0, 0), [ARROWS]), 'pointer': (TIP, [ice((POINT, 0, 0))]),
    'text': ((8, 8), [field((BEAM, 5, 2))]), 'crosshair': (MID, [field((CROSS, 2, 2))]),
    'wait': wait(), 'progress': busy(ARROWS),
    'help': ((0, 0), [{**ARROWS, **field((ASKS, 9, 7))}]), 'copy': ((0, 0), [{**ARROWS, **field((PLUS, 8, 8))}]), 'context-menu': ((0, 0), [{**ARROWS, **field((MENU, 8, 8))}]),
    'ew-resize': (MID, [ice((SIDE, 1, 4))]), 'ns-resize': (MID, [ice((turned(SIDE), 4, 1))]),
    'col-resize': (MID, [ice((SPLIT, 1, 4))]), 'row-resize': (MID, [ice((turned(SPLIT), 4, 1))]),
    'nwse-resize': (MID, [ice((SLANT, 2, 2))]), 'nesw-resize': (MID, [ice((mirrored(SLANT), 3, 2))]), 'move': (MID, [ice((MOVE, 1, 1))]),
    'grab': (MID, [ice((HAND, 2, 1))]), 'grabbing': (MID, [ice((FIST, 2, 3))]), 'not-allowed': (MID, [field((NOT, 1, 1))]),
    'zoom-in': ((6, 6), [{**field((GLASS, 1, 1)), **{(x + 1, y + 1): 'X' for x, y in SIGN['+']}}]), 'zoom-out': ((6, 6), [{**field((GLASS, 1, 1)), **{(x + 1, y + 1): 'X' for x, y in SIGN['-']}}]),
}

def kind(arrow, link, at=TIP, **crystal): return {'default': ((0, 0), [arrow]), 'pointer': (at, [link]), 'wait': wait(**crystal), 'progress': busy(arrow, **crystal)}
def frost(at, x, y):
    """Blue at the tip, and it gets thin in single squares."""
    return 'b' if x + y < 4 else 'e' if x + y < 8 or x + y in (8, 10) and x % 2 or x + y == 13 and x % 3 == 1 else 'w'
def snowed(d, lies):
    """The shape in blue, and white on what lies uppermost; its line goes up with the snow."""
    at = painted(field((d, 0, 0)), edged('b', 'e'))
    for x, y in lies:
        for p in ((x, y - 1), (x + 1, y), (x + 1, y - 1)):
            if at.get(p) != 'w': at[p] = 'X'
        at[x, y] = 'w'
    return at
def night(at, x, y): return 'p' if at.get((x + 1, y)) == 'X' else 'n'
def dark(d):
    """Navy with a pale line inside a dark one, so that it shows on any ground."""
    at = field((d, 0, 0))
    return {p: 'p' if c == 'X' else 'n' for p, c in at.items()}
def frozen(d, shine):
    """Clear ice: lit from the left, dark at the lower right, and one streak of light across it."""
    at = field((d, 0, 0))
    def paint(at, x, y): return 'e' if 'X' in (at.get((x + 1, y)), at.get((x, y + 1))) else 'w' if at.get((x - 1, y)) == 'X' or x + y in shine else 'i'
    return painted(at, paint)
def drips(*at):
    """Icicles, each with its corner and how long it is."""
    return {p: c for x, y, n in at for p, c in ({(x + i, y + j): 'X' for j in range(n) for i in (0, 2)} | {(x + 1, y + j): 'i' if j < n - 1 else 'e' for j in range(n)} | {(x + 1, y + n): 'X'}).items()}
ON_ARROW = [(x, x) for x in range(3, 10)] + [(4, 3), (5, 4), (7, 6), (8, 7), (5, 6), (6, 7)]
KINDS = {
    'frost': kind(painted(field((ARROW, 0, 0)), frost), painted(field((POINT, 0, 0)), lambda at, x, y: 'b' if y < 2 else 'e' if y < 4 or y < 6 and (x + y) % 2 else 'w')),
    'snow': kind(snowed(ARROW, ON_ARROW), snowed(POINT, [(4, 1), (5, 1), (7, 5), (8, 5), (10, 6), (11, 6), (1, 7), (2, 7)])),
    'icicle': kind({**frozen(ARROW, (9, 10)), **drips((7, 10, 2)), (7, 9): 'X', (8, 9): 'e', (9, 9): 'X'},
        {**{p: c for p, c in frozen(POINT, (14, 15)).items() if p[1] < 12}, (3, 12): 'X', (11, 12): 'X', **drips((3, 12, 1), (7, 12, 1))}),
    'night': kind({**dark(ARROW), **field((STAR, 10, 10))}, {**dark(POINT), **field((STAR_ON, 8, 0))}, ink='y', tip='p'),
    'lavender': kind(painted(field((ARROW, 0, 0)), edged('v')), painted(field((POINT, 0, 0)), edged('V', 'v')), ink='u', tip='v'),
}

def picture(squares, k):
    im = Image.new('RGBA', (N, N))
    for at, c in squares.items(): im.putpixel(at, tuple(bytes.fromhex(C[c][1:])) + (255,))
    return im.resize((N * k, N * k), Image.NEAREST).tobytes('raw', 'BGRA')
def svg(squares):
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {N} {N}" width="{N}" height="{N}" shape-rendering="crispEdges">' + ''.join(
        f'<path fill="{C[l]}" d="' + ''.join(f'M{x} {y}h1v1h-1z' for (x, y), c in squares.items() if c == l) + '"/>' for l in C if l in squares.values()) + '</svg>'

def cut(out, id, says, shapes):
    for name, ((x, y), frames) in shapes.items():
        assert all(0 <= a < N and 0 <= b < N for f in frames for a, b in f), name
        beat = BEAT if len(frames) > 1 else 0
        parts = [(px, k, picture(f, k)) for px, k in SIZES for f in frames]
        start, toc, body = 16 + 12 * len(parts), b'', b''
        for px, k, raw in parts:
            toc += struct.pack('<3I', 0xfffd0002, px, start + len(body))
            body += struct.pack('<9I', 36, 0xfffd0002, px, 1, N * k, N * k, x * k, y * k, beat) + raw
        (out / 'cursors' / name).write_bytes(struct.pack('<4s3I', b'Xcur', 16, 0x10000, len(parts)) + toc + body)
        file = f'hyprcursors/{name}.hlc'
        with zipfile.ZipFile(OUT / file) as box: also = [l for l in box.read('meta.hl').decode().splitlines() if l.startswith('define_override')]
        meta = ['resize_algorithm = nearest', 'nominal_size = 0.75', f'hotspot_x = {x / N:.4f}', f'hotspot_y = {y / N:.4f}']
        meta += [f'define_size = 0, {name}-{i}.svg' + (f', {beat}' if beat else '') for i in range(len(frames))] + also
        with zipfile.ZipFile(out / file, 'w') as box:
            for part, text in [('meta.hl', '\n'.join(meta) + '\n')] + [(f'{name}-{i}.svg', svg(f)) for i, f in enumerate(frames)]:
                box.writestr(zipfile.ZipInfo(part, (2026, 1, 1, 0, 0, 0)), text, zipfile.ZIP_DEFLATED)
    (out / 'index.theme').write_text(f'[Icon Theme]\nName=rice-{id}\nComment={says}\n')
    (out / 'manifest.hl').write_text(f'name = rice-{id}\ndescription = {says}\nversion = 0.1\ncursors_directory = hyprcursors\n')

def linked(out, shapes):
    """Empties the folder of a kind and leads every shape that it does not draw to cursor/."""
    for d in ('cursors', 'hyprcursors'):
        (out / d).mkdir(parents=True, exist_ok=True)
        for old in (out / d).iterdir(): old.unlink()
        for f in (OUT / d).iterdir():
            own = f.resolve().name     # an alias of a shape it draws leads to its own
            if f.stem not in shapes: (out / d / f.name).symlink_to(own if own in shapes else f'../../cursor/{d}/{f.name}')

about = json.loads((HERE / 'theme.json').read_text())
cut(OUT, 'coldboot', about['parts']['cursor'][1], SHAPES)
for name, shapes in KINDS.items():
    linked(HERE / f'cursor-{name}', shapes); cut(HERE / f'cursor-{name}', f'coldboot-{name}', about['cursors'][name][1], shapes)
