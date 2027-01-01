#!/usr/bin/env python3
"""Cuts the five cursors of flood: cursor/ (the eye) and cursor-<kind>/ for flame, saucer, lamp and torn, every shape as an Xcursor
file for 24, 32 and 48 px and as a hyprcursor. The names that lead to a shape (left_ptr, hand2 ...) are the links in cursor/.
usage: cursor.py      Needs rsvg-convert and pillow, then tools/cursor-preview.py flood.
A field has 24 squares and is a quarter larger than the size that is asked for, so a square is 1.25, 1.67 and 2.5 px: edges that stand
upright are on even numbers. Around everything is a dark line and a pale one, so it is seen on any flood."""
import io, json, math, struct, subprocess, zipfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from PIL import Image

HERE, N, SIZES, LARGER, BEAT = Path(__file__).resolve().parent, 24, (24, 32, 48), 1.25, 110
INK, BONE, SUN, FIRE, RED, ICE, SKY, PINK, ROSE = '#0d0304', '#fff4ea', '#ffd84e', '#ff5a14', '#e01c10', '#eafcff', '#58b4f2', '#f03c96', '#ffd3e6'
MID, TIP = (12, 12), (2, 1)       # the lines around a body reach out one square, so its tip is at 3, 3.5
# The body, the line around it, the pale line outside of that, what is lit.
KINDS = {'': (INK, SUN, INK, SUN), 'flame': (FIRE, INK, BONE, SUN), 'saucer': (SKY, INK, ICE, ICE), 'lamp': (PINK, INK, ROSE, SUN), 'torn': (BONE, INK, BONE, RED)}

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

ARROW, DART = 'M2 2L2 18L6.200 14.200L8.800 20L11.800 18.600L9.200 13L15 12.600Z', 'M2 2L2 17L7 12.400L14.200 12Z'

def eye(r, turn=0, c=SUN):
    """A ringed eye around 0, 0, its rings cut by hand."""
    def rough(q, k): return 'M' + 'L'.join(f'{math.cos(a / 9 * math.tau + k) * q * (1 + .06 * math.sin(a * 5 + k)):.2f} {math.sin(a / 9 * math.tau + k) * q * (1 + .06 * math.sin(a * 5 + k)):.2f}' for a in range(9)) + 'Z'
    return dot(r + 1.2, 0, 0, INK) + dot(r, 0, 0, c) + at(line(rough(r * .62, 0), INK, r * .2), turn=turn) + dot(r * .24, 0, 0, INK)
BLAZE = 'M0 0L2.400 5.400L3.900 3.900Q7 9 5.800 13Q4.600 16.600 0 16.600Q-4.800 16.600 -5.600 12.600Q-6.200 9 -3.400 6.200L-2.500 7.800Z'
def flame(look, core, high=1.0):
    """A flame with its tip at 0, 0."""
    return cut(look, BLAZE) + at(f'<path d="{BLAZE}" fill="{core}"/>', 0, 15.6 - 9 * high, large=.54 * high)
HULL = 'M-6.500 0Q-6 -1.800 -3 -2.200Q-2.600 -5 0 -5Q2.600 -5 3 -2.200Q6 -1.800 6.500 0Q4 2.200 0 2.200Q-4 2.200 -6.500 0Z'
def saucer(look, lit=(), beam=''):
    return beam + cut((INK, ICE, INK, 0), HULL, line=.7, rim=.5) + ''.join(dot(.75, x, .1, SUN if i in lit else SKY) for i, x in enumerate((-3.4, 0, 3.4)))
DROP = 'M2 2L15.400 5.800A6.400 6.400 0 1 1 5.800 15.400Z'
def lamp(look, r, c): return cut(look, DROP) + dot(r + 1, 11, 11, INK) + dot(r, 11, 11, c)
RIP = 'M-2 6.600L4 9L5.600 7.400L9 11.400L10.800 9.600L16 13.400L26 13'
def halves(look, wide, d=ARROW):
    """Torn across: the upper piece is bone, the lower one is black."""
    clips = f'<clipPath id="u"><path d="{RIP}V-4H-4Z"/></clipPath><clipPath id="l"><path d="{RIP}V28H-4V6.600Z"/></clipPath>'
    return clips + at(f'<g clip-path="url(#l)">{cut((INK, INK, BONE, 0), d, line=.6, rim=.9)}</g>', wide * .5, wide) + f'<g clip-path="url(#u)">{cut(look, d)}</g>'
CARD = 'M4.500 3.500H19.500V20.500H4.500Z'

def swing(i): return math.sin(i / 8 * math.tau)
def arrow(kind, look): return at(drawn(kind, look), 1, 1.5, large={'torn': .92, 'flame': 1.08, 'lamp': 1.08}.get(kind, 1))
def drawn(kind, look):
    """What points."""
    if kind == '': return cut(look, DART) + at(eye(4.2), 14, 15.6)
    if kind == 'flame': return at(flame(look, SUN, .9), 2.6, 3, -36)
    if kind == 'saucer': return cut(look, DART) + at(saucer(look, (1,)), 15, 16.4, -18, .95)
    if kind == 'lamp': return lamp(look, 2.8, ROSE)
    return halves(look, 1.4)
def waits(kind, look, i):
    """One of eight pictures around 0, 0, while you wait."""
    if kind == '': return eye(7.6 + .9 * swing(i), i * 5)
    if kind == 'flame': return at(flame(look, SUN, .95 + .2 * swing(i)), 0, -9.4, 4 * swing(i + 2))
    if kind == 'saucer': return at(saucer(look, ((i // 2) % 4 if i // 2 < 3 else 1,), f'<path d="M-3 1L-6 9.500H6L3 1Z" fill="{SUN}" stroke="{INK}" stroke-width=".8"/>' if i % 8 < 4 else ''), 0, -2 + .8 * swing(i), 5 * swing(i), 1.25)
    if kind == 'lamp': return cut(look, ring(8)) + dot(5.4, 0, 0, INK) + dot(3.1 + 1.3 * swing(i), 0, 0, SUN if swing(i) > -.1 else ROSE)
    return at(halves(look, 1.6 + 1.2 * swing(i), CARD), -12, -12)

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
ROUND = 'M7.800 13L19.400 13C20 17.600 17.400 21.400 13.200 21.400C10 21.400 8 20 6.600 17.600Z'
PLACE = {None: (-.900, 5.200, .94)}        # x, y, how large
RIFT = 'M-2 15.600L5 17L7 14.800L10 18L12.200 15.200L17 18L26 15.600'
def hand(look, palm=PALM, **how): return cut(look, palm, *TOPS, **how) + ''.join(f'<path d="{d}" fill="{look[0]}" stroke="{look[0]}" stroke-width=".22"/>' for d in (palm, *TOPS))
def link(kind, look):
    """What the cursor is over a link: the hand, with the lines of the arrow and what the arrow carries."""
    x, y, large = PLACE.get(kind, PLACE[None]); a = math.radians(-20); tx, ty = 11.500 * large, 1.100 * large
    def put(what): return at(what, x, y, -20, large)
    def inner():
        if kind == '': return put(hand(look)) + at(eye(4.2), 17.400, 17.600)
        if kind == 'flame': return put(hand(look, ROUND)) + at(f'<path d="{BLAZE}" fill="{SUN}"/>', 11.400, 11.800, -20, .5)
        if kind == 'saucer': return put(hand(look)) + at(saucer(look, (1,)), 16.200, 18.800, -18)
        if kind == 'lamp': return put(hand(look, ROUND)) + dot(3.7, 14, 16.300, INK) + dot(2.7, 14, 16.300, ROSE)
        clips = f'<clipPath id="u"><path d="{RIFT}V-4H-4Z"/></clipPath><clipPath id="l"><path d="{RIFT}V28H-4V15.600Z"/></clipPath>'
        return clips + at(f'<g clip-path="url(#l)">{put(hand((INK, INK, BONE, 0), line=.6, rim=.9))}</g>', .7, 1.3) + f'<g clip-path="url(#u)">{put(hand(look))}</g>'
    return (x + tx * math.cos(a) - ty * math.sin(a), y + tx * math.sin(a) + ty * math.cos(a)), [inner()]
def shapes(kind, look):
    """name: (hot spot, frames)"""
    body, edge, _, lit = look
    point, dark = arrow(kind, look), INK if body != INK else SUN
    inside = SUN if body == INK else INK        # a line drawn on the body
    def whole(*parts): return [''.join(parts)]
    def turned(d, a): return whole(at(at(cut(look, d), -12, -12), 12, 12, a))
    def sign(d, more=''): return whole(at(point, 0, 0, large=.86), cut((lit if lit != RED else BONE, INK, BONE if lit != BONE else INK, 0), d, line=.8), more)
    frames = [waits(kind, look, i) for i in range(8)]
    lens = lambda d: whole(cut(look, ('M15.500 15.500L20.500 20.500', 2.4)), cut(look, ring(6.6, 10, 10)), dot(5, 10, 10, BONE if body == INK or kind == 'flame' else ICE if kind == 'saucer' else BONE), line(d, INK, 1.8))
    return {
        'default': (TIP, whole(point)), 'pointer': link(kind, look),
        'text': (MID, whole(cut(look, BEAM))), 'crosshair': (MID, whole(cut(look, 'M11 2H13V9H11Z', 'M11 15H13V22H11Z', 'M2 11H9V13H2Z', 'M15 11H22V13H15Z', line=.8), dot(1.2, 12, 12, INK), dot(.7, 12, 12, lit))),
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
            write(HERE / ('cursor' + (f'-{kind}' if kind else '')), 'flood' + (f'-{kind}' if kind else ''), says, shapes(kind, look), links)
