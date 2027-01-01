#!/usr/bin/env python3
"""Cuts cursor/ of koma: every shape as an Xcursor file with 24, 32 and 48 px and as a hyprcursor. The names that lead to a shape stay as they are.
Then cuts cursor-<kind>/ for each of KINDS: its arrow, its link and what it shows while it works; every other shape is a link into cursor/.
usage: cursor.py      Needs pillow, then tools/cursor-preview.py mix.
Everything is drawn on a field of 16 squares: X ink, w paper, s its shade, h heart, l its light. A field is a third larger than the size
that is asked for, so that a square is 2, 3 and 4 px and stays sharp. The kinds have more colours: r R p red, y e gold, n deep blue."""
import json, struct, zipfile
from pathlib import Path
from PIL import Image

HERE = Path(__file__).resolve().parent
OUT, SIZES, N, BEAT = HERE / 'cursor', ((24, 2), (32, 3), (48, 4)), 16, 140
C = {'X': '#03090d', 'w': '#f1f7fa', 's': '#a9c6d4', 'h': '#4fa3c7', 'l': '#cfe0e8',
     'n': '#133f54', 'r': '#e2405a', 'R': '#a3244a', 'p': '#ffb3c1', 'y': '#ffd166', 'e': '#fff1d0'}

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
HEART = '''.XX.XX
XhhXhhX
XhlhhhX
XhhhhhX
.XhhhX
..XhX
...X'''
SMALL = '''.X.X
XhXhX
XhhhX
.XhX
..X'''
BIG = '''..XXX...XXX
.XhhhX.XhhhX
XhllhhXhhhhhX
XhlhhhhhhhhhX
XhhhhhhhhhhhX
XhhhhhhhhhhhX
.XhhhhhhhhhX
..XhhhhhhhX
...XhhhhhX
....XhhhX
.....XhX
......X'''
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
.XwwwwwwwwsX
..XwwwwwwsX
...XwwwwwsX
...XXXXXXXX'''
FIST = '''..XXXXXXX
.XwXwXwXwX
.XwXwXwXwXX
XXwwwwwwwXwX
XwwwwwwwwwwX
XwwwwwwwwwwX
.XwwwwwwwwsX
..XwwwwwwsX
...XwwwwwsX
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
.XwlllllwX
XwlllllllwX
XwlllllllwX
XwlllllllwX
XwlllllllwX
XwlllllllwX
.XwlllllwX
..XwwwwwXwX
...XXXXXXwwX
.........XwwX
..........XwX
...........XX'''
NOT = '''..XXX...XXX
.XhhhX.XhhhX
XhllhhXwXhhhX
XhlhhXwXhhhhX
XhhhhhXwXhhhX
XhhhhXwXhhhhX
.XhhhhXwXhhX
..XhhXwXhhX
...XhhXwXX
....XXwXX
.....XwX
......X'''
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
STAR = '''..X
.XyX
XyyyX
.XyX
..X'''
STAR_ON = '''...X
..XyX
.XyyyX
XyyeyyX
.XyyyX
..XyX
...X'''
BOW = '''.XX.XX
XrrXrrX
XrpRprX
XrrXrrX
.XX.XX'''
LARGE_BOW = '''.XXX.XXX
XrrrXrrrX
XrprRrprX
XrrrXrrrX
.XXX.XXX'''
NEXT = '''XX
XyXX
XyyyXX
XyyyyyX
XyyyXX
XyXX
XX'''
BUBBLE = '''XXXXXXX
XwwwwwX
XhwhwhX
XwwwwwX
XwXXXXX
XX'''
DOTS = '''XXXXXXX
XwXwXwX
XXXXXXX'''
SIGN = {'+': ((3, 5), (4, 5), (5, 5), (6, 5), (7, 5), (5, 3), (5, 4), (5, 6), (5, 7)), '-': ((3, 5), (4, 5), (5, 5), (6, 5), (7, 5))}

def field(*parts):
    """{(x, y): letter} of drawings laid over each other, each with its corner."""
    return {(x + dx, y + dy): c for d, dx, dy in parts for y, row in enumerate(d.split('\n')) for x, c in enumerate(row) if c != '.'}
def poured(d, share, dx, dy):
    """A heart that is full from below up to a share."""
    rows = d.split('\n'); top = 1 + round((len(rows) - 2) * (1 - share))
    return '\n'.join(r if i >= top else r.replace('h', 'w').replace('l', 'w') for i, r in enumerate(rows)), dx, dy
def turned(d): return '\n'.join(''.join(r[x] if x < len(r) else '.' for r in d.split('\n')) for x in range(max(map(len, d.split('\n')))))
def mirrored(d): w = max(map(len, d.split('\n'))); return '\n'.join(r.ljust(w, '.')[::-1] for r in d.split('\n'))
def zoom(sign): return {**field((GLASS, 1, 1)), **{(x + 1, y + 1): 'X' for x, y in SIGN[sign]}}

def hand(paint):
    """The hand over a link, in other colours."""
    at = field((POINT, 0, 0))
    return {p: paint(at, *p) if c == 'w' else c for p, c in at.items()}
def shaded(at, x, y): return 's' if at.get((x + 1, y)) == 'X' and y > 6 else 'w'
STEPS, MID, TIP = (1, 1, 0, .2, .4, .6, .8), (8, 8), (4, 0)
SHAPES = {   # name: (hot spot, frames)
    'default': ((0, 0), [field((ARROW, 0, 0), poured(SMALL, 0, 9, 10))]),
    'pointer': (TIP, [{**hand(shaded), **field((HEART, 8, 8))}]),
    'text': ((8, 8), [field((BEAM, 5, 2))]), 'crosshair': (MID, [field((CROSS, 2, 2))]),
    'wait': (MID, [field(poured(BIG, s, 1, 2)) for s in STEPS]), 'progress': ((0, 0), [field((ARROW, 0, 0), poured(HEART, s, 8, 8)) for s in STEPS]),
    'help': ((0, 0), [field((ARROW, 0, 0), (ASKS, 9, 7))]), 'copy': ((0, 0), [field((ARROW, 0, 0), (PLUS, 8, 8))]), 'context-menu': ((0, 0), [field((ARROW, 0, 0), (MENU, 8, 8))]),
    'ew-resize': (MID, [field((SIDE, 1, 4))]), 'ns-resize': (MID, [field((turned(SIDE), 4, 1))]),
    'col-resize': (MID, [field((SIDE, 1, 4), (poured(SMALL, 1, 0, 0)[0], 6, 6))]), 'row-resize': (MID, [field((turned(SIDE), 4, 1), (SMALL, 6, 6))]),
    'nwse-resize': (MID, [field((SLANT, 2, 2))]), 'nesw-resize': (MID, [field((mirrored(SLANT), 3, 2))]), 'move': (MID, [field((MOVE, 1, 1))]),
    'grab': (MID, [field((HAND, 2, 1))]), 'grabbing': (MID, [field((FIST, 2, 3))]), 'not-allowed': (MID, [field((NOT, 1, 2))]),
    'zoom-in': ((6, 6), [zoom('+')]), 'zoom-out': ((6, 6), [zoom('-')]),
}

def filled(inside, paint):
    """A shape with an ink line round it: inside(x, y) says what belongs to it, from the middle of each square; paint(x, y) gives its letter."""
    at = {(x, y) for x in range(1, N) for y in range(1, N) if inside(x - .5, y - .5)}
    rim = {(x + i, y + j) for x, y in at for i, j in ((0, 1), (1, 0), (0, -1), (-1, 0))} - at
    return {**{p: 'X' for p in rim}, **{p: paint(*p) for p in at}}
def arrow(paint):
    """The arrow in other colours."""
    return {p: paint(*p) if c == 'w' else c for p, c in field((ARROW, 0, 0)).items()}
def pair(plain, on, busy=None):
    """The shapes of another pointer. While it works a small heart fills beside it."""
    return {'default': ((0, 0), [plain]), 'pointer': (TIP, [on]), 'progress': ((0, 0), busy or [{**plain, **field(poured(HEART, s, 8, 8))} for s in STEPS])}
def next_(x, y): return 3 * y >= x and 3 * x >= y and x + y <= 17
def blush(x, y): return 'p' if y < 6 or y < 9 and (x + y) % 2 else 'r'
def night(x, y): return 'l' if any(field((ARROW, 0, 0)).get((x + i, y + j)) == 'X' for i, j in ((0, 1), (1, 0), (0, -1), (-1, 0))) else 'n'
WHITE = field((ARROW, 0, 0))
def touches(at, x, y): return any(at.get((x + i, y + j)) == 'X' for i, j in ((0, 1), (1, 0), (0, -1), (-1, 0)))
def dots(n): return {**WHITE, **{(x + 8, y + 10): 's' if c == 'w' and x // 2 >= n else c for (x, y), c in field((DOTS, 0, 0)).items()}}
KINDS = {
    'next': pair(filled(next_, lambda x, y: 'l' if x + y < 6 else 'h'), {**hand(lambda at, x, y: 'l' if at.get((x - 1, y)) == 'X' else 'h'), **field((NEXT, 8, 8))}),
    'blush': pair(arrow(blush), {**hand(lambda at, x, y: 'r' if y < 3 else 'p' if y < 6 or x + y > 15 else 'w'), **field((SMALL.replace('h', 'r'), 5, 8))}),
    'night': pair({**arrow(night), **field((STAR, 9, 9))}, {**hand(lambda at, x, y: 'l' if touches(at, x, y) else 'n'), **field((STAR_ON, 7, 0))}),
    'ribbon': pair({**WHITE, **field((BOW, 7, 9))}, {**{p: c for p, c in hand(shaded).items() if p[1] < 11}, **field((LARGE_BOW, 3, 9))},
        [{**WHITE, **field(poured(HEART, s, 8, 8))} for s in STEPS]),
    'typing': pair(dots(3), {**hand(shaded), **field((BUBBLE, 8, 0))}, [dots(n) for n in (0, 1, 1, 2, 2, 3, 3)]),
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
cut(OUT, 'mix', about['parts']['cursor'][1], SHAPES)
for name, shapes in KINDS.items():
    linked(HERE / f'cursor-{name}', shapes); cut(HERE / f'cursor-{name}', f'mix-{name}', about['cursors'][name][1], shapes)
