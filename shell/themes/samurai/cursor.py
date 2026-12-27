#!/usr/bin/env python3
"""Cuts cursor-katana/, the second cursor of this theme: every shape as an Xcursor file with 24, 32 and 48 px and as a hyprcursor.
usage: cursor.py      Needs rsvg-convert and pillow. Everything is on a field of 50: black steel with a bright edge, and red where it cuts.
A sword is long and slim, so that this set is drawn a quarter larger than the size that is asked for (LARGER)."""
import io, math, os, shutil, struct, subprocess, zipfile
from pathlib import Path
from PIL import Image

SIZES, BEAT, LARGER = (24, 32, 48), 60, 1.25
INK, EDGE, RIM, RED, DEEP, PINK, STEEL, IRON, BLACK, SEA, ICE = '#0b090a', '#fdfcf8', '#b9c4c7', '#f9523a', '#b8260f', '#ffa288', '#8b9a9e', '#2b3335', '#1f1b1c', '#2bdcd2', '#c4ecee'

def path(points): return 'M' + 'L'.join(f'{x:.2f} {y:.2f}' for x, y in points) + 'Z'
def put(points, turn=0, x=25, y=25, s=1.0):
    c, n = math.cos(math.radians(turn)) * s, math.sin(math.radians(turn)) * s
    return [(x + a * c - b * n, y + a * n + b * c) for a, b in points]
def tint(d, c): return f'<path d="{d}" fill="{c}"/>'

class Pen:
    """Pieces with an ink line around each, and one rim of pale steel around all of them, so that they stand on any ground."""
    def __init__(self, big): self.big, self.w, self.under, self.over = big, 1.6 if big else 1.9, '', ''
    def cut(self, d, fill, more='', turn='', join='miter', rule=''):
        how = f'stroke-linejoin="{join}" stroke-miterlimit="3"{rule}'
        self.under += f'<path d="{d}" fill="{RIM}" stroke="{RIM}" stroke-width="{self.w + 1.6}" {how}{turn}/>'
        self.over += f'<g{turn}><path d="{d}" fill="{INK}" stroke="{INK}" stroke-width="{self.w}" {how}/><path d="{d}" fill="{fill}"{rule}/>{more}</g>'
        return self
    def ink(self, d, w=1.0, c=INK): self.over += f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{self.w * w}"/>'; return self
    def svg(self): return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 50 50" width="50" height="50">{self.under}{self.over}</svg>'

# Her sword. Every part lies on one circle, as in sword.js: s runs from the guard to the tip and below 0 along the grip, r > 0 is the side of the edge.
TIP_AT, BLADE, GRIP, HALF, ROUND, TURN = (2.9, 2.9), 41, 16.3, 2.25, 185, math.radians(54)
def at(s, r):
    t = TURN + (s - BLADE) / ROUND
    return TIP_AT[0] + (ROUND + r) * math.cos(t) - (ROUND - HALF) * math.cos(TURN), TIP_AT[1] - (ROUND + r) * math.sin(t) + (ROUND - HALF) * math.sin(TURN)
def seg(a, b, r, n=14): return [at(a + (b - a) * i / n, r) for i in range(n + 1)]
def band(a, b, r0, r1): return path(seg(a, b, r1) + seg(b, a, r0))
def free(*points): return path([at(*p) for p in points])
def strip(a, b, c, d, w0, w1, fork=2.6, n=18):
    """A strip of cloth along a curve, wide and forked at its end."""
    pts = [tuple((1 - t) ** 3 * a[k] + 3 * t * (1 - t) ** 2 * b[k] + 3 * t * t * (1 - t) * c[k] + t ** 3 * d[k] for k in (0, 1)) for t in (i / n for i in range(n + 1))]
    up, down = [], []
    for i, (x, y) in enumerate(pts):
        (x0, y0), (x1, y1) = pts[max(0, i - 1)], pts[min(n, i + 1)]
        l, h = math.hypot(x1 - x0, y1 - y0), (w0 + (w1 - w0) * i / n) / 2 * (1 - .45 * math.sin(i / n * 7) ** 2)
        up.append((x - (y1 - y0) / l * h, y + (x1 - x0) / l * h)); down.append((x + (y1 - y0) / l * h, y - (x1 - x0) / l * h))
    (x0, y0), (x1, y1) = pts[-3], pts[-1]
    l = math.hypot(x1 - x0, y1 - y0); ex, ey = (x1 - x0) / l * fork, (y1 - y0) / l * fork
    return path(up[:-1] + [(up[-1][0] + ex, up[-1][1] + ey), (x1 - ex * .5, y1 - ey * .5), (down[-1][0] + ex * .3, down[-1][1] + ey * .3)] + down[:-1][::-1])

def sword(p, s=1.0, cuts=False):
    L, h, g = BLADE, HALF, -GRIP
    turn = f' transform="translate({TIP_AT[0] * (1 - s):.2f} {TIP_AT[1] * (1 - s):.2f}) scale({s})"' if s != 1 else ''
    def cut(d, fill, more='', join='round'): p.cut(d, fill, more, turn, join)
    if cuts:   # the red trail of a cut, along the edge
        far = lambda k: [at(1 + (L - 5) * i / 26, h + k * math.sin(math.pi * (i / 26) ** .62) ** 1.2) for i in range(27)]
        near = [at(1 + (L - 5) * i / 26, h - .5) for i in range(26, -1, -1)]
        cut(path(far(7.4) + near), RED, tint(path(far(4.2) + near), '#ffc069') + tint(path(far(1.8) + near), '#fff6e8'), 'miter')
    x, y = at(g + .4, -2)
    cut(strip((x, y), (x - 6, y + 1), (x - 8, y - 9), (x - 17, y - 5.5), 1.4, 3.4), DEEP, '', 'miter')
    cut(strip((x, y), (x - 5, y + 7), (x - 12, y - 4), (x - 22, y + 3), 1.6, 4.2), RED, tint(strip((x - 1, y + 1), (x - 5, y + 6), (x - 12, y - 5), (x - 20, y + 1.6), .4, 1.2, .2), PINK), 'miter')
    # the blade: dark steel, the bright edge with its wavy line, a glint
    blade = path(seg(1, L - 7.5, h) + [at(L - 5, h * .78), at(L - 2.6, h * .2), at(L, -h)] + seg(L - 1, 1, -h))
    wave = [at(1 + (L - 1) * i / 22, h * .3 + (.42 * math.sin(i * 1.5) + .22 * math.sin(i * 2.6 + 1)) * h / 2.4) for i in range(23)]
    steel = tint(band(0, L, -h, -h * .3), '#20282b') + ''.join(tint(free((q, -h), (q + k, -h), (q + k + 1.6, -h * .3), (q + 1.6, -h * .3)), '#0d1112') for q, k in ((4, 5), (17, 7), (30, 4)))
    steel += tint(path(wave + seg(L, 0, h + 1)), '#f4fbfb') + (tint(band(0, L - 5, -h * .42, -h * .26), '#7e959c') if p.big else '')
    steel += tint(free((L - 7.8, h), (L - 6.6, -h * .3), (L - 6, -h * .3), (L - 7.2, h)), '#11171a') + tint(free((L * .52, -h), (L * .52 + 1.7, -h), (L * .52 + 3.6, h), (L * .52 + 1.9, h)), '#ffffff')
    cut(blade, '#39474c', f'<clipPath id="blade"><path d="{blade}"/></clipPath><g clip-path="url(#blade)">{steel}</g>', 'miter')
    # the grip: red cord crossed over pale skin
    grip, step, wrap = band(g, -1.6, -h, h), 3.5, ''
    for i in range(-1, int(GRIP / step) + 1):
        q = g + i * step + .4
        for a, b, c in ((q, q + step, DEEP), (q + step, q, RED)): wrap += f'<path d="{free((a - 1.15, -h), (a + 1.15, -h), (b + 1.15, h), (b - 1.15, h))}" fill="{c}" stroke="{INK}" stroke-width=".4"/>'
    cut(grip, '#fbf4ea', f'<clipPath id="grip"><path d="{grip}"/></clipPath><g clip-path="url(#grip)">{wrap}</g>')
    cut(free((g - 2.2, -h * 1.6), (g - 2.2, h * 1.6), (g + .4, h * 1.6), (g + .4, -h * 1.6)), '#6f787c', tint(free((g - 2.2, h * .5), (g - 2.2, h * 1.6), (g + .4, h * 1.6), (g + .4, h * .5)), '#c9d2d4'))
    # the gold plate and the square guard
    cut(free((.6, -h * 1.2), (6, -h * 1.05), (6, h * 1.05), (.6, h * 1.2)), '#d9b56a', tint(free((.6, -h * 1.2), (6, -h * 1.05), (6, -h * .3), (.6, -h * .3)), '#94743a') + tint(free((2, -h * .25), (4.4, -h * .25), (4.4, h * .4), (2, h * .4)), '#a01d10'))
    side = lambda k: [(1.3, k * h * 1.7), (.9, k * h * 2.35), (-.9, k * h * 2.35), (-1.7, k * h * 1.7)]
    cut(free(*side(-1)[::-1], *side(1)), '#4b5559', tint(free((-1.7, 0), (1.3, 0), *side(1)), '#aab4b7'))
    x, y = at(g + .6, -1.8)
    cut(path([(x + 2 * math.cos(j * math.pi / 4), y + 1.7 * math.sin(j * math.pi / 4)) for j in range(8)]), RED)
    return p

# Two cuts that chase each other round, hers in red and that of the spirit in teal.
def chase(p, step, x=25, y=25, s=1.0):
    for half, a, b in ((0, RED, '#ffb09f'), (180, SEA, ICE)):
        turn = f' transform="translate({x} {y}) scale({s}) rotate({step * 45 + half}) translate(-25 -25)"'
        p.cut('M8 33C1.500 18 11 4.500 26 4.500C36 4.500 43 11 44.500 18.500C38 12.500 32 11.500 26 12.500C16 14 9.500 21 8 33Z', a, tint('M9.500 21C12 11.500 19 6.800 27 6.800C33 6.800 38 9.500 41 13C35 9.800 29.500 9.500 24 10.500C17 12 12 15.500 9.500 21Z', b), turn, 'round')
    return p

# The point of a blade, away from the middle: one side in the light, the other in the dark.
TIP = [(0, -22), (8.200, -9), (2.800, -11), (2.800, 0), (-2.800, 0), (-2.800, -11), (-8.200, -9)]
def point(p, turn, tip=TIP): return p.cut(path(put(tip, turn)), '#eef4f4', tint(path(put([q for q in tip if q[0] >= 0] + [(0, tip[3][1])], turn)), '#3b4749'))
def knot(p): return p.cut(path(put([(0, -5.200), (5.200, 0), (0, 5.200), (-5.200, 0)])), RED)
def size(p, turn): return knot(point(point(p, turn), turn + 180))
SHORT = [(0, -22.500), (9, -10.500), (2, -12), (2, -11.900), (-2, -11.900), (-2, -12), (-9, -10.500)]
def split(p, turn): return point(point(p, turn, SHORT), turn + 180, SHORT).cut(path(put([(-19, -1), (-16, -4), (19, -4), (19, 1), (16, 4), (-19, 4)], turn)), RED)

# Her glove: black plates, the light on one side, red cord over the knuckles.
def hand(p, tops, base=25):
    p.cut(f'M11 {base + 1}L5 {base - 5}L1.800 {base - 1}L4.500 {base + 5}L13 {base + 14}Z', IRON, tint(f'M5 {base - 5}L1.800 {base - 1}L4.500 {base + 5}L6.500 {base + 2}Z', STEEL))
    for x, top in zip((10, 17.600, 25.200, 32.800), tops):
        p.cut(f'M{x} {top + 3}L{x + 2.500} {top}H{x + 5}L{x + 7.200} {top + 3}V{base + 2}H{x}Z', IRON, tint(f'M{x} {top + 3}L{x + 2.500} {top}H{x + 3.200}V{base + 2}H{x}Z', STEEL) + tint(f'M{x} {(top + base) / 2:.1f}l7.200 -2v2.200l-7.200 2z', INK))
    p.cut(f'M10 {base}H40V{base + 9}L36 {base + 19}H15L10 {base + 7}Z', BLACK, tint(f'M10 {base}H40V{base + 5}H10Z', RED) + ''.join(tint(f'M{x} {base}h2.600l-3 5h-2.600z', DEEP) for x in (18, 26, 34)) + tint(f'M13.500 {base + 14.500}H37.800L36 {base + 19}H15Z', STEEL))
    return p

def glass(p, sign):
    p.cut('M30.500 34.500L34.500 30.500L46.500 42L42 46.500Z', BLACK, tint('M35 36.200L38.500 35.800L39 39.500L36.800 40.800Z', RED) + tint('M40 41L43.500 40.600L44.500 43.500L42.200 45.300Z', RED))
    p.cut('M20 4a16 16 0 1 0 0 32a16 16 0 1 0 0-32z', IRON, tint('M20 4a16 16 0 0 0-16 16h5a11 11 0 0 1 11-11z', STEEL) + f'<circle cx="20" cy="20" r="11" fill="{EDGE}" stroke="{INK}" stroke-width="1.800"/>')
    return p.ink(sign, 1.3, DEEP)
ASKS = 'M30.500 8L34 4.500H41L44.500 8V12.500L38.500 16V20H34V13.500L39.500 10.500V9.500H34.500V12H30.500ZM34 22.500H38.500V27H34Z'

tip, mid = (2.5, 2.5), (25, 25)
SHAPES = {   # name: (hot spot, draw(pen, frame), frames)
    'default': (tip, lambda p, i: sword(p), 1),
    'pointer': (tip, lambda p, i: sword(p, cuts=True), 1),
    'text': (mid, lambda p, i: p.cut('M16 4.500H34L31 9.500H27.500V40.500H31L34 45.500H16L19 40.500H22.500V9.500H19Z', '#eef4f4', tint('M25 4.500H34L31 9.500H27.500V40.500H31L34 45.500H25Z', '#3b4749') + tint('M22.500 21.500L27.500 19.500V28.500L22.500 30.500Z', RED)), 1),
    'wait': (mid, lambda p, i: chase(p, i), 8),
    'progress': (tip, lambda p, i: chase(sword(p, .8), i, 37.5, 12.5, .46), 8),
    'help': (tip, lambda p, i: sword(p, .8).cut(ASKS, '#ffc069'), 1),
    'copy': (tip, lambda p, i: sword(p, .8).cut('M34 4H40V10.500H46.500V16.500H40V23H34V16.500H27.500V10.500H34Z', SEA), 1),
    'context-menu': (tip, lambda p, i: sword(p, .8).cut('M30.500 4H46V22H27.500V7Z', '#eef4f4', tint('M30.500 4H46V9H27.500V7Z', RED) + tint('M31 12H43V14.500H31ZM31 16.500H39.500V19H31Z', INK)), 1),
    'move': (mid, lambda p, i: knot(point(point(point(point(p, 0), 90), 180), 270)), 1),
    'ew-resize': (mid, lambda p, i: size(p, 90), 1),
    'ns-resize': (mid, lambda p, i: size(p, 0), 1),
    'nwse-resize': (mid, lambda p, i: size(p, -45), 1),
    'nesw-resize': (mid, lambda p, i: size(p, 45), 1),
    'col-resize': (mid, lambda p, i: split(p, 90), 1),
    'row-resize': (mid, lambda p, i: split(p, 0), 1),
    'crosshair': (mid, lambda p, i: [p.cut(path(put([(0, -5), (2.600, -13), (2.600, -21), (-2.600, -19), (-2.600, -13)], r)), RED) for r in (0, 90, 180, 270)][-1], 1),
    'not-allowed': (mid, lambda p, i: p.cut('M25 4.500a20.500 20.500 0 1 0 0 41a20.500 20.500 0 1 0 0-41zM19 14A12.500 12.500 0 0 1 36 31zM14 19A12.500 12.500 0 0 0 31 36z', RED, tint('M25 4.500A20.500 20.500 0 0 0 4.500 25H9.500A15.500 15.500 0 0 1 25 9.500Z', '#ff8a70'), '', 'round', ' fill-rule="evenodd"'), 1),
    'grab': (mid, lambda p, i: hand(p, (8, 4, 5, 10)), 1),
    'grabbing': (mid, lambda p, i: hand(p, (17, 15, 15.500, 18)), 1),
    'zoom-in': ((20, 20), lambda p, i: glass(p, 'M20 14v12M14 20h12'), 1),
    'zoom-out': ((20, 20), lambda p, i: glass(p, 'M14 20h12'), 1),
}
ALSO = {line.split()[0]: line.split()[1:] for line in '''default arrow left_ptr top_left_arrow
pointer hand hand1 hand2 pointing_hand
text ibeam xterm vertical-text
wait clock watch
progress half-busy left_ptr_watch
help dnd-ask left_ptr_help question_arrow whats_this
copy alias dnd-copy dnd-link link
move all-resize all-scroll fleur size_all
ew-resize e-resize w-resize h_double_arrow left_side right_side sb_h_double_arrow size_hor
ns-resize n-resize s-resize v_double_arrow top_side bottom_side sb_v_double_arrow size_ver
nwse-resize nw-resize se-resize bd_double_arrow bottom_right_corner top_left_corner size_fdiag
nesw-resize ne-resize sw-resize fd_double_arrow bottom_left_corner top_right_corner size_bdiag
col-resize split_h
row-resize split_v
crosshair cell cross cross_reverse diamond_cross plus tcross
not-allowed X_cursor circle crossed_circle dnd-no-drop forbidden no-drop pirate
grab openhand
grabbing closedhand dnd-move dnd-none
zoom-in zoom_in
zoom-out zoom_out'''.splitlines()}

out = Path(__file__).resolve().parent / 'cursor-katana'
SAYS = 'Her sword in black steel with a red grip and a red ribbon: its tip is the point, on a link it cuts. While you wait, two cuts chase each other.'
if out.exists(): shutil.rmtree(out)
(out / 'cursors').mkdir(parents=True); (out / 'hyprcursors').mkdir()
(out / 'index.theme').write_text(f'[Icon Theme]\nName=rice-samurai-katana\nComment={SAYS}\n')
(out / 'manifest.hl').write_text(f'name = rice-samurai-katana\ndescription = {SAYS}\nversion = 0.1\ncursors_directory = hyprcursors\n')
for name, (hot, draw, frames) in SHAPES.items():
    x, y = (2 * v for v in hot)
    drawn = {big: [draw(Pen(big), i).svg() for i in range(frames)] for big in (False, True)}
    parts = []
    for px in SIZES:
        wide = round(px * LARGER)
        for svg in drawn[wide > 45]:
            png = subprocess.run(['rsvg-convert', '-w', str(wide), '-h', str(wide)], input=svg.encode(), capture_output=True, check=True).stdout
            parts.append((px, wide, Image.open(io.BytesIO(png)).convert('RGBa').tobytes('raw', 'BGRa')))
    start, toc, body = 16 + 12 * len(parts), b'', b''
    for px, wide, raw in parts:
        toc += struct.pack('<3I', 0xfffd0002, px, start + len(body))
        body += struct.pack('<9I', 36, 0xfffd0002, px, 1, wide, wide, int(x * wide / 100), int(y * wide / 100), BEAT if frames > 1 else 0) + raw
    (out / 'cursors' / name).write_bytes(struct.pack('<4s3I', b'Xcur', 16, 0x10000, len(parts)) + toc + body)
    for other in ALSO.get(name, []): os.symlink(name, out / 'cursors' / other)
    with zipfile.ZipFile(out / 'hyprcursors' / f'{name}.hlc', 'w', zipfile.ZIP_DEFLATED) as box:
        lines = ['resize_algorithm = bilinear', f'nominal_size = {1 / LARGER}', f'hotspot_x = {x / 100:.4f}', f'hotspot_y = {y / 100:.4f}']
        lines += [f'define_size = 0, {name}-{i}.svg' + (f', {BEAT}' if frames > 1 else '') for i in range(frames)]
        lines += [f'define_override = {other}' for other in ALSO.get(name, [])]
        for file, text in [('meta.hl', '\n'.join(lines) + '\n')] + [(f'{name}-{i}.svg', drawn[False][i]) for i in range(frames)]:
            box.writestr(zipfile.ZipInfo(file, (2026, 1, 1, 0, 0, 0)), text, zipfile.ZIP_DEFLATED)
print(len(SHAPES), 'shapes,', sum(len(v) for v in ALSO.values()), 'other names')
