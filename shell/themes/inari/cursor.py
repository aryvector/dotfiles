#!/usr/bin/env python3
"""Cuts the five cursors of inari: cursor/ (the cut) and cursor-<kind>/ for blade, leaf, red and spark, every shape as an Xcursor
file for 24, 32 and 48 px and as a hyprcursor. The names that lead to a shape (left_ptr, hand2 ...) are the links in cursor/.
usage: cursor.py      Needs rsvg-convert and pillow, then tools/cursor-preview.py inari.
A field has 24 squares and is a quarter larger than the size that is asked for. Around everything is a dark line and a pale one, so
it is seen on any picture."""
import io, json, math, struct, subprocess, zipfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from PIL import Image

HERE, N, SIZES, LARGER, BEAT = Path(__file__).resolve().parent, 24, (24, 32, 48), 1.25, 110
INK, BONE, SUN, RED, HOT, STEEL, GOLD = '#14080a', '#fbf4ea', '#f1ee7a', '#e0202c', '#ff2a34', '#b8b0b8', '#e8a53c'
MID = 12, 12
# The body, the line around it, the pale line outside of that, what is lit.
KINDS = {'': (BONE, INK, BONE, HOT), 'blade': (BONE, INK, BONE, HOT), 'leaf': (INK, BONE, INK, HOT), 'red': (RED, BONE, INK, SUN), 'spark': (BONE, INK, BONE, HOT)}

def cut(look, *paths, fill=None, line=1.0, rim=.5):
    """Shapes as one piece of paper: a path, or (path, how thick its stroke is)."""
    body, edge, out, _ = look
    paths = [p if isinstance(p, tuple) else (p, 0) for p in paths]
    def laid(c, more): return ''.join(f'<path d="{d}" fill="{"none" if w else c}" stroke="{c}" stroke-width="{w + 2 * more}" stroke-linejoin="{"round" if w else "miter"}" stroke-linecap="round" stroke-miterlimit="5"/>' for d, w in paths)
    return laid(out, line + rim) + laid(edge, line) + laid(fill or body, 0)
def ring(r, x=0, y=0): return f'M{x - r} {y}a{r} {r} 0 1 0 {2 * r} 0a{r} {r} 0 1 0 {-2 * r} 0Z'
def dot(r, x, y, c): return f'<path d="{ring(r, x, y)}" fill="{c}"/>'
def line(d, c, w=1.0): return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'
def at(what, x=0, y=0, turn=0, large=1.0): return f'<g transform="translate({x} {y}) rotate({turn}) scale({large})">{what}</g>'

ARROW = 'M2 2V18.600L6.200 15.200L9.200 22L12.700 20.500L9.700 13.700H15.300Z'
SLIT = 'M-6 17.400L30 5.400'               # where the blade went through
def halves(look, wide, d=ARROW, slit=SLIT, up='M-6 17.400L30 5.400V-20H-6Z', low='M-6 17.400L30 5.400V40H-6Z', back=0.0):
    """Cut in two: the lower piece slides along the cut, and there is light between them."""
    clips = f'<clipPath id="u"><path d="{up}"/></clipPath><clipPath id="l"><path d="{low}"/></clipPath>'
    return clips + at(f'<g clip-path="url(#l)">{cut(look, d)}</g>', wide * .15 - back, wide * .9) + f'<g clip-path="url(#u)">{cut(look, d)}</g>'
def light(w, d='M1.600 15.200L18.500 9.600'): return line(d, HOT, w) + line(d, '#fff', w * .3)
LEAF = 'M0 -6.200C2.900 -3.300 3.100 1.700 0 6.200C-3.100 1.700 -2.900 -3.300 0 -6.200Z'
def leaf(look, large=1.0, turn=0): return at(cut((RED, INK, BONE, 0), LEAF, line=.8, rim=.5) + line('M0 -4.400V4.200', '#7d1020', .7), turn=turn, large=large)
def star(r, w=.14):
    d = lambda l: f'M{-l} 0L0 {-r * w}L{l} 0L0 {r * w}ZM0 {-l * .62}L{r * w} 0L0 {l * .62}L{-r * w} 0Z'
    return f'<path d="{d(r)}" fill="{HOT}" stroke="{HOT}" stroke-width="{r * .16}" stroke-linejoin="round" opacity=".9"/><path d="{d(r)}" fill="#fff"/>' + dot(r * .2, 0, 0, '#fff')
def sword():
    """A katana: its tip is at 0, 0, and it stands upright."""
    blade, wrap = 'M0 0C3 6 3.600 13 1.200 20.500L-.9 20C1.200 13 1.100 6.500 0 0Z', 'M-1.300 22.200L.7 22.700L-1.700 30L-3.500 29.400Z'
    return cut((BONE, INK, BONE, 0), blade, line=.8, rim=.5) + f'<path d="M0 0C1.100 6.500 1.200 13 -.9 20L.1 20.200C2.200 13 2 6.500 0 0Z" fill="{STEEL}"/>' + cut((RED, INK, BONE, 0), wrap, line=.8, rim=.5) + line('M-1.600 24.200L-.2 25.400M-2.500 26.800L-1.100 28', GOLD, .8) + cut((GOLD, INK, BONE, 0), 'M-3.200 19.800L3 21.700L2.600 23L-3.600 21.100Z', line=.7, rim=.4)
CARD = 'M6 4.500H18V19H6Z'

def swing(i): return math.sin(i / 8 * math.tau)
def arrow(kind, look): return at(drawn(kind, look), *((3, 3) if kind == 'spark' else (.3, .2)), large=.86 if kind == 'spark' else .93)
def drawn(kind, look):
    """What points."""
    if kind == '': return halves(look, .5) + light(1.3)
    if kind == 'blade': return at(sword(), 1.700, 1.500, -48, .92)
    if kind == 'leaf': return cut(look, ARROW) + at(leaf(look, .85), 17.200, 18, 24)
    if kind == 'red': return cut(look, ARROW)
    return cut(look, ARROW) + at(star(3.6), 2.200, 2.400, -7)
def waits(kind, look, i):
    """One of eight pictures around 0, 0, while you wait."""
    if kind == '': w = 1.6 + 1.3 * swing(i); return at(halves(look, w, CARD), -12, -12) + at(light(1 + .5 * w, 'M-9 3L9 -3'), 0, w * .45)
    if kind == 'blade': return at(at(sword(), 0, -11.500, large=.8), turn=i * 45)
    if kind == 'leaf': return at(leaf(look, 1.45), 2.4 * swing(i), -1.600 * swing(i + 2), 40 * swing(i))
    if kind == 'red': return cut(look, (ring(6.500), 2.6)) + line(f'M0 0L{5.200 * math.sin(i * math.tau / 8):.2f} {-5.200 * math.cos(i * math.tau / 8):.2f}', RED, 2.2)
    return at(star(8.500 + 2 * swing(i)), turn=i * 11.250)

SIDE = 'M1.800 12L7 6.800V10.400H17V6.800L22.200 12L17 17.200V13.600H7V17.200Z'
SPLIT = 'M1.800 12L6.400 7.400V10.400H10V5H14V10.400H17.600V7.400L22.200 12L17.600 16.600V13.600H14V19H10V13.600H6.400V16.600Z'
MOVE = 'M12 1.800L16 6H13.600V10.400H18V8L22.200 12L18 16V13.600H13.600V18H16L12 22.200L8 18H10.400V13.600H6V16L1.800 12L6 8V10.400H10.400V6H8Z'
BEAM = 'M8 2H16V5H13.400V19H16V22H8V19H10.600V5H8Z'
PALM = 'M7.400 12.500L9 20H16.500L18 13.500V11H8Z'
FINGERS = [('M8.600 13V6.600', 2.2), ('M11.600 12V4.600', 2.2), ('M14.600 12V5.200', 2.2), ('M17.400 13V7.600', 2.2), ('M8.400 17L4.800 12.800', 2.2)]
FIST = [('M8.600 12V9.800', 2.2), ('M11.600 12V9', 2.2), ('M14.600 12V9.200', 2.2), ('M17.400 13V10.400', 2.2), ('M8.400 16.500L6.200 13.800', 2.2)]
# The hand over a link: its fingers and its thumb, the palm, a palm that is round.
TOPS = ('M10 1.600L13 1.600L10.600 14L7.600 14Z', 'M12.600 8.600L14.700 8.600L13.700 14L11.600 14Z', 'M15.500 9.600L17.500 9.600L16.700 14L14.700 14Z', 'M18.300 10.800L19.900 10.800L19.300 14L17.700 14Z', 'M7.900 12.500L5.560 10L3.700 11.700L6.600 17.600L9 17Z')
PALM = 'M7.800 13L19.400 13L18.600 17L16 20L8 20L6.600 17.600Z'
WRIST = 'M7.800 13L19.400 13L18.600 17.400L16.800 19.600H8.400L6.600 17.600Z'
PLACE = {None: (-.900, 5.200, .94), 'blade': (.200, 4.700, .8)}        # x, y, how large
def hand(look, palm=PALM, **how): return cut(look, palm, *TOPS, **how) + ''.join(f'<path d="{d}" fill="{look[0]}" stroke="{look[0]}" stroke-width=".22"/>' for d in (palm, *TOPS))
def link(kind, look):
    """What the cursor is over a link: the hand, with the lines of the arrow and what the arrow carries."""
    x, y, large = PLACE.get(kind, PLACE[None]); a = math.radians(-20); tx, ty = 11.500 * large, 1.100 * large
    def put(what): return at(what, x, y, -20, large)
    def inner():
        if kind == '':
            low = 'M-6 20L30 8V40H-6Z'
            return f'<clipPath id="u"><path d="M-6 20L30 8V-20H-6Z"/></clipPath><clipPath id="l"><path d="{low}"/></clipPath>' + at(f'<g clip-path="url(#l)">{put(hand(look))}</g>', .4, .9) + f'<g clip-path="url(#u)">{put(hand(look))}</g>' + light(1.3, 'M4 17.200L21.400 11.400')
        if kind == 'blade':
            return put(cut((RED, INK, BONE, 0), 'M10 19H15.400V25.500H10Z', line=.9) + line('M11.200 21.800L14 23.200M11.200 24L14 25.400', GOLD) + hand(look, WRIST) + cut((GOLD, INK, BONE, 0), 'M6.200 18.600H19V20.600H6.200Z', line=.9, rim=.4))
        if kind == 'leaf': return put(hand(look)) + at(leaf(look, .85), 20, 17.600, 24)
        if kind == 'red': return put(hand(look))
        return put(hand(look)) + at(star(3.6), 9.900, 3, -7)
    return (x + tx * math.cos(a) - ty * math.sin(a), y + tx * math.sin(a) + ty * math.cos(a)), [inner()]
def shapes(kind, look):
    """name: (hot spot, frames)"""
    body, edge, _, lit = look
    TIP = (5, 5) if kind == 'spark' else (2, 1)
    point, dark = arrow(kind, look), INK if body != INK else BONE
    inside = BONE if body == INK else INK        # a line drawn on the body
    def whole(*parts): return [''.join(parts)]
    def turned(d, a): return whole(at(at(cut(look, d), -12, -12), 12, 12, a))
    def sign(d, more=''): return whole(at(point, 0, 0, large=.86), cut((HOT, INK, BONE, 0), d, line=.8), more)
    frames = [waits(kind, look, i) for i in range(8)]
    lens = lambda d: whole(cut(look, ('M15.500 15.500L20.500 20.500', 2.4)), cut(look, ring(6.6, 10, 10)), dot(5, 10, 10, INK if body == INK else BONE), line(d, BONE if body == INK else INK, 1.8))
    return {
        'default': (TIP, whole(point)), 'pointer': link(kind, look),
        'text': (MID, whole(cut(look, BEAM))), 'crosshair': (MID, whole(cut(look, 'M11 2H13V9H11Z', 'M11 15H13V22H11Z', 'M2 11H9V13H2Z', 'M15 11H22V13H15Z', line=.8), dot(1.2, 12, 12, INK), dot(.7, 12, 12, HOT))),
        'wait': (MID, [at(f, 12, 12) for f in frames]), 'progress': (TIP, [at(point, 0, 0, large=.86) + at(f, 18.2, 6, large=.5) for f in frames]),
        'help': (TIP, sign('M14.500 5L16.500 2H20.500L22.500 4V6.500L19.700 8.600V10H17.200V7.400L19.800 5.600V4.700H17.300L16.800 6ZM17.200 11.200H19.700V13.600H17.200Z')),
        'copy': (TIP, sign('M17 2.500H20V5.500H23V8.500H20V11.500H17V8.500H14V5.500H17Z')),
        'context-menu': (TIP, sign('M14.500 2H22.500V12.500H14.500Z', line('M16.500 4.700H20.500M16.500 7.200H20.500M16.500 9.700H19', INK, 1.1))),
        'ew-resize': (MID, turned(SIDE, 0)), 'ns-resize': (MID, turned(SIDE, 90)), 'nwse-resize': (MID, turned(SIDE, 45)), 'nesw-resize': (MID, turned(SIDE, -45)),
        'col-resize': (MID, turned(SPLIT, 0)), 'row-resize': (MID, turned(SPLIT, 90)), 'move': (MID, turned(MOVE, 0)),
        'grab': (MID, whole(cut(look, PALM, *FINGERS), line('M10.100 11.500V8M13.100 11V8M16 11.500V8.600', edge, .8))),
        'grabbing': (MID, whole(cut(look, PALM, *FIST), line('M10.100 12.500V10M13.100 12.500V10M16 12.500V10.400', edge, .8))),
        'not-allowed': (MID, whole(cut((RED, INK, BONE, 0), (ring(7, 12, 12), 3)), cut((RED, INK, BONE, 0), ('M7.500 7.500L16.500 16.500', 2.6), line=0, rim=0))),
        'zoom-in': ((10, 10), lens('M10 7V13M7 10H13')), 'zoom-out': ((10, 10), lens('M7 10H13')),
    }

def page(body): return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {N} {N}" width="{N}" height="{N}">{body}</svg>'
def draw(job):
    svg, wide = job
    png = subprocess.run(['rsvg-convert', '-w', str(wide), '-h', str(wide)], input=svg.encode(), capture_output=True, check=True).stdout
    return Image.open(io.BytesIO(png)).convert('RGBa').tobytes('raw', 'BGRa')

def write(out, id, says, all, links):
    for d in ('cursors', 'hyprcursors'):
        (out / d).mkdir(parents=True, exist_ok=True)
        for old in (out / d).iterdir(): old.unlink()
    for name, to in links.items(): (out / 'cursors' / name).symlink_to(to)
    for name, ((x, y), frames) in all.items():
        frames, beat = [page(f) for f in frames], BEAT if len(frames) > 1 else 0
        jobs = [(f, px, round(px * LARGER)) for px in SIZES for f in frames]
        parts = [(px, wide, raw) for (_, px, wide), raw in zip(jobs, pool.map(draw, [(f, wide) for f, _, wide in jobs]))]
        start, toc, body = 16 + 12 * len(parts), b'', b''
        for px, wide, raw in parts:
            toc += struct.pack('<3I', 0xfffd0002, px, start + len(body))
            body += struct.pack('<9I', 36, 0xfffd0002, px, 1, wide, wide, int(x * wide / N), int(y * wide / N), beat) + raw
        (out / 'cursors' / name).write_bytes(struct.pack('<4s3I', b'Xcur', 16, 0x10000, len(parts)) + toc + body)
        meta = ['resize_algorithm = bilinear', f'nominal_size = {1 / LARGER:.4f}', f'hotspot_x = {x / N:.4f}', f'hotspot_y = {y / N:.4f}']
        meta += [f'define_size = 0, {name}-{i}.svg' + (f', {beat}' if beat else '') for i in range(len(frames))] + [f'define_override = {a}' for a, to in links.items() if to == name]
        with zipfile.ZipFile(out / f'hyprcursors/{name}.hlc', 'w') as box:
            for part, text in [('meta.hl', '\n'.join(meta) + '\n')] + [(f'{name}-{i}.svg', f) for i, f in enumerate(frames)]:
                box.writestr(zipfile.ZipInfo(part, (2026, 1, 1, 0, 0, 0)), text, zipfile.ZIP_DEFLATED)
    (out / 'index.theme').write_text(f'[Icon Theme]\nName=rice-{id}\nComment={says}\n')
    (out / 'manifest.hl').write_text(f'name = rice-{id}\ndescription = {says}\nversion = 0.1\ncursors_directory = hyprcursors\n')

if __name__ == '__main__':
    links = {f.name: f.resolve().name for f in (HERE / 'cursor/cursors').iterdir() if f.is_symlink()}
    about = json.loads((HERE / 'theme.json').read_text())
    with ThreadPoolExecutor(4) as pool:
        for kind, look in KINDS.items():
            says = about['cursors'][kind][1] if kind else about['parts']['cursor'][1]
            write(HERE / ('cursor' + (f'-{kind}' if kind else '')), 'inari' + (f'-{kind}' if kind else ''), says, shapes(kind, look), links)
