#!/usr/bin/env python3
"""Sews cursor/: every shape drawn here, as an Xcursor file with 24, 32 and 48 px and as a hyprcursor. usage: cursor.py
Needs rsvg-convert and pillow. Everything is on a field of 100. The two small sizes have a heavier line and no small things."""
import io, math, os, shutil, struct, subprocess, zipfile
from pathlib import Path
from PIL import Image

LINE, SIZES = '#3b3048', (24, 32, 48)
DEFS = ('<defs><linearGradient id="fur" x1="0" y1="0" x2=".2" y2="1"><stop offset="0" stop-color="#cfe5f0"/><stop offset=".45" stop-color="#a5c9da"/><stop offset="1" stop-color="#7ba7bf"/></linearGradient>'
        '<linearGradient id="bel" x1="0" y1="0" x2=".2" y2="1"><stop offset="0" stop-color="#ffffff"/><stop offset="1" stop-color="#dfe5f0"/></linearGradient>'
        '<linearGradient id="pk" x1="0" y1="0" x2=".2" y2="1"><stop offset="0" stop-color="#ffc3cf"/><stop offset="1" stop-color="#f58aa3"/></linearGradient></defs>')

class Pen:
    """Pieces of cloth, a line around each, and foam around all of them, so that it stands on any ground."""
    def __init__(self, big): self.big, self.w, self.under, self.over = big, 4.6 if big else 7.5, '', ''
    def cloth(self, d, fill, more='', turn=''):
        self.under += f'<path d="{d}" fill="#fff" stroke="#fff" stroke-width="{self.w + 7}" stroke-linejoin="round" stroke-linecap="round"{turn}/>'
        self.over += f'<g{turn}><path d="{d}" fill="{fill}"/>{more}<path d="{d}" fill="none" stroke="{LINE}" stroke-width="{self.w}" stroke-linejoin="round" stroke-linecap="round"/></g>'
        return self
    def ink(self, d, w=1.0, c=LINE): self.over += f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{self.w * w}" stroke-linecap="round" stroke-linejoin="round"/>'; return self
    def small(self, svg): self.over += svg if self.big else ''; return self
    def face(self, x, y, turn=0, s=1.0):
        blush = '<circle cx="-13" cy="8" r="7" fill="#ff9d92" opacity=".75"/><circle cx="13" cy="8" r="7" fill="#ff9d92" opacity=".75"/>' if self.big else ''
        mouth = f'<path d="M-6 9q3 4 6 0q3 4 6 0" fill="none" stroke="{LINE}" stroke-width="2.8" stroke-linecap="round"/>' if self.big else ''
        self.over += f'<g transform="translate({x} {y}) rotate({turn}) scale({s})">{blush}<path d="M-16 4l8-5M16 4l-8-5" stroke="{LINE}" stroke-width="{4.4 if self.big else 6.5}" stroke-linecap="round"/>{mouth}</g>'
        return self
    def svg(self): return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100" width="100" height="100">{DEFS}<g transform="translate(3.5 3.5) scale(.93)">{self.under}{self.over}</g></svg>'

ARROW = 'M8 8C10 5 14 5 17 7L83 50C89 54 86 60 79 60L62 61C70 70 80 74 88 90 74 94 60 86 52 72 46 70 44 66 40 72L30 84C26 89 20 87 19 81z'
def arrow(p, s=1.0):
    turn = f' transform="translate({8 - 8 * s} {8 - 8 * s}) scale({s})"' if s != 1 else ''
    p.cloth(ARROW, 'url(#fur)', '<path d="M12 14L68 51C50 50 38 56 26 74z" fill="#fdfbff"/>', turn)
    return p.face(8 + 27 * s, 8 + 38 * s, -8, .82 * s)
def badge(p, sign, fill='url(#pk)'):
    p.cloth('M76 54a21 21 0 1 0 0 42a21 21 0 1 0 0-42z', fill)
    return p.ink(sign, .95)
PALM = 'M13 58C9 50 18 44 25 50L30 55V30C30 20 43 20 43 30V24C43 14 56 14 56 24V30C57 21 69 22 69 32V38C72 31 82 34 81 43C81 62 84 76 74 88H38C30 78 20 68 13 58z'
FIST = 'M20 60C16 52 22 46 30 48V42C31 34 43 34 45 40C48 33 59 34 60 41C64 36 73 38 74 45C80 43 85 47 84 54C84 70 82 80 74 88H38C32 80 25 70 20 60z'
def cuff(p): return p.cloth('M36 80H78L76 96H40z', 'url(#pk)')
WIDE = 'M3 50L30 24C34 30 34 34 34 38H66C66 34 66 30 70 24L97 50 70 76C66 70 66 66 66 62H34C34 66 34 70 30 76z'
def size(p, turn):
    shade = '<path d="M14 53L29 65C31 58 34 57 38 57H62C66 57 69 58 71 65L86 53z" fill="#fdfbff"/>' if not turn else ''
    p.cloth(WIDE, 'url(#fur)', shade, f' transform="rotate({turn} 50 50)"' if turn else '')
    return p.face(50, 47 if not turn else 48, 0, .7)
def bubbles(p, at, x, y, s=1.0):
    for i in range(3):
        k = ((at / 8) + i / 3) % 1
        r = (4 + 8 * k) * s
        cx, cy = x + (6 * math.sin(6.28 * k + i)) * s, y - 48 * k * s
        d = f'M{cx - r:.1f} {cy:.1f}a{r:.1f} {r:.1f} 0 1 0 {2 * r:.1f} 0a{r:.1f} {r:.1f} 0 1 0 {-2 * r:.1f} 0z'
        p.cloth(d, '#fdfbff')
    return p
def whale(p, at):
    y = 3 * math.sin(math.pi * at / 4)
    turn = f' transform="translate(0 {y:.1f})"'
    p.cloth('M20 62C8 60 2 50 6 42C16 40 24 48 25 56zM21 66C10 70 6 80 12 86C22 86 28 76 27 68z', 'url(#fur)', '', turn)
    p.cloth('M22 58C22 34 38 22 54 24C74 26 82 44 78 62C74 80 62 88 48 87C32 86 22 76 22 58z', 'url(#fur)', '<path d="M32 90C24 66 34 48 50 48C70 46 78 60 70 90z" fill="#fdfbff"/>', turn)
    p.over += f'<g{turn}><circle cx="44" cy="58" r="{4.6 if p.big else 6}" fill="{LINE}"/><circle cx="66" cy="57" r="{4.6 if p.big else 6}" fill="{LINE}"/></g>'
    if p.big: p.over += f'<g{turn}><circle cx="38" cy="67" r="5" fill="#ff9d92" opacity=".8"/><circle cx="71" cy="65" r="5" fill="#ff9d92" opacity=".8"/><path d="M50 62h11q-1 9-6 9t-5-9z" fill="#a52a4d" stroke="{LINE}" stroke-width="2.4" stroke-linejoin="round"/></g>'
    p.cloth('M40 27C32 16 22 18 22 26S32 36 40 29C48 36 56 34 56 25S46 17 40 27z', 'url(#pk)', '', turn)
    return bubbles(p, at, 86, 66)
GLASS = 'M40 8a32 32 0 1 0 0 64a32 32 0 1 0 0-64z'
def glass(p, sign): p.cloth('M62 62L70 56L95 82C99 90 90 98 82 94z', 'url(#pk)'); p.cloth(GLASS, 'url(#fur)', '<circle cx="40" cy="40" r="22" fill="#fdfbff"/>'); return p.ink(sign, 1.1)
FOUR = 'M50 4L68 26C62 27 60 30 61 39 70 40 73 38 74 32L96 50 74 68C73 62 70 60 61 61 60 70 62 73 68 74L50 96 32 74C38 73 40 70 39 61 30 60 27 62 26 68L4 50 26 32C27 38 30 40 39 39 40 30 38 27 32 26z'

tip, mid = (8, 8), (50, 50)
SHAPES = {   # name: (hot spot, draw(pen, frame), frames)
    'default': (tip, lambda p, i: arrow(p), 1),
    'pointer': ((38, 6), lambda p, i: cuff(p.cloth('M30 14C30 3 46 3 46 14V42C50 36 60 37 61 44 66 39 75 42 75 49 81 46 88 50 87 58 86 74 82 82 76 88H38C30 78 20 68 13 58 9 50 18 44 25 50L30 55z', 'url(#bel)')).small(f'<path d="M61 46v10M75 51v8" stroke="{LINE}" stroke-width="4" stroke-linecap="round"/><circle cx="38" cy="15" r="4" fill="#ffab9d"/><circle cx="53" cy="66" r="9" fill="#ffc3cf"/>'), 1),
    'text': (mid, lambda p, i: p.cloth('M46 24H54V76H46z', '#a5c9da').cloth('M50 22C46 8 30 4 24 10 28 20 40 24 50 22C54 8 70 4 76 10 72 20 60 24 50 22zM50 78C46 92 30 96 24 90 28 80 40 76 50 78C54 92 70 96 76 90 72 80 60 76 50 78z', 'url(#fur)'), 1),
    'wait': (mid, whale, 8),
    'progress': (tip, lambda p, i: bubbles(arrow(p, .82), i, 84, 92, .72), 8),
    'help': (tip, lambda p, i: badge(arrow(p, .74), 'M69 70a7 7 0 1 1 9.500 6.500q-2.500 1.500-2.500 4M76 87.500v.1', '#fdfbff'), 1),
    'copy': (tip, lambda p, i: badge(arrow(p, .74), 'M76 65v20M66 75h20'), 1),
    'context-menu': (tip, lambda p, i: arrow(p, .74).cloth('M56 58q0-6 6-6h28q6 0 6 6v32q0 6-6 6H62q-6 0-6-6z', '#fdfbff').ink('M66 65h20M66 75h20M66 85h12', .8), 1),
    'move': (mid, lambda p, i: p.cloth(FOUR, 'url(#fur)').face(50, 48, 0, .78), 1),
    'ew-resize': (mid, lambda p, i: size(p, 0), 1),
    'ns-resize': (mid, lambda p, i: size(p, 90), 1),
    'nwse-resize': (mid, lambda p, i: size(p, 45), 1),
    'nesw-resize': (mid, lambda p, i: size(p, -45), 1),
    'col-resize': (mid, lambda p, i: p.cloth('M4 50L26 30V70zM96 50L74 30V70z', 'url(#fur)').cloth('M42 12H58V88H42z', 'url(#pk)'), 1),
    'row-resize': (mid, lambda p, i: p.cloth('M50 4L70 26H30zM50 96L70 74H30z', 'url(#fur)').cloth('M12 42H88V58H12z', 'url(#pk)'), 1),
    'crosshair': (mid, lambda p, i: p.cloth('M46 6H54V36H46zM46 64H54V94H46zM6 46H36V54H6zM64 46H94V54H64z', '#a5c9da').cloth('M50 45a5 5 0 1 0 0 10a5 5 0 1 0 0-10z', '#ff93a9'), 1),
    'not-allowed': (mid, lambda p, i: p.cloth('M50 6a44 44 0 1 0 0 88a44 44 0 1 0 0-88zM39.1 26.4A26 26 0 0 1 73.6 60.9zM26.4 39.1A26 26 0 0 0 60.9 73.6z', '#f0486c" fill-rule="evenodd').small('<path d="M22 30A35 35 0 0 1 42 15" stroke="#ffc3cf" stroke-width="5" fill="none" stroke-linecap="round"/>'), 1),
    'grab': (mid, lambda p, i: cuff(p.cloth(PALM, 'url(#bel)')).small(f'<path d="M43 30v16M56 30v14M69 38v8" stroke="{LINE}" stroke-width="4" stroke-linecap="round"/><circle cx="54" cy="64" r="9" fill="#ffc3cf"/>'), 1),
    'grabbing': (mid, lambda p, i: cuff(p.cloth(FIST, 'url(#bel)')).small(f'<path d="M45 42v9M60 43v8M74 47v7" stroke="{LINE}" stroke-width="4" stroke-linecap="round"/>'), 1),
    'zoom-in': ((40, 40), lambda p, i: glass(p, 'M40 29v22M29 40h22'), 1),
    'zoom-out': ((40, 40), lambda p, i: glass(p, 'M29 40h22'), 1),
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

out = Path(__file__).resolve().parent / 'cursor'
SAYS = 'A small shark points the way, the hand is a mitten, and while you wait the whale blows bubbles.'
if out.exists(): shutil.rmtree(out)
(out / 'cursors').mkdir(parents=True); (out / 'hyprcursors').mkdir()
(out / 'index.theme').write_text(f'[Icon Theme]\nName=rice-plush\nComment={SAYS}\n')
(out / 'manifest.hl').write_text(f'name = rice-plush\ndescription = {SAYS}\nversion = 0.1\ncursors_directory = hyprcursors\n')
for name, (hot, draw, frames) in SHAPES.items():
    x, y = (3.5 + .93 * v for v in hot)
    drawn = {big: [draw(Pen(big), i).svg() for i in range(frames)] for big in (False, True)}
    parts = []
    for px in SIZES:
        for svg in drawn[px > 40]:
            png = subprocess.run(['rsvg-convert', '-w', str(px), '-h', str(px)], input=svg.encode(), capture_output=True, check=True).stdout
            parts.append((px, Image.open(io.BytesIO(png)).convert('RGBa').tobytes('raw', 'BGRa')))
    at, toc, body = 16 + 12 * len(parts), b'', b''
    for px, raw in parts:
        toc += struct.pack('<3I', 0xfffd0002, px, at + len(body))
        body += struct.pack('<9I', 36, 0xfffd0002, px, 1, px, px, int(x * px / 100), int(y * px / 100), 150 if frames > 1 else 0) + raw
    (out / 'cursors' / name).write_bytes(struct.pack('<4s3I', b'Xcur', 16, 0x10000, len(parts)) + toc + body)
    for other in ALSO.get(name, []): os.symlink(name, out / 'cursors' / other)
    with zipfile.ZipFile(out / 'hyprcursors' / f'{name}.hlc', 'w', zipfile.ZIP_DEFLATED) as box:
        lines = ['resize_algorithm = bilinear', f'hotspot_x = {x / 100:.4f}', f'hotspot_y = {y / 100:.4f}']
        lines += [f'define_size = 0, {name}-{i}.svg' + (', 150' if frames > 1 else '') for i in range(frames)]
        lines += [f'define_override = {other}' for other in ALSO.get(name, [])]
        for file, text in [('meta.hl', '\n'.join(lines) + '\n')] + [(f'{name}-{i}.svg', drawn[False][i]) for i in range(frames)]:
            box.writestr(zipfile.ZipInfo(file, (2026, 1, 1, 0, 0, 0)), text, zipfile.ZIP_DEFLATED)
print(len(SHAPES), 'shapes,', sum(len(v) for v in ALSO.values()), 'other names')
