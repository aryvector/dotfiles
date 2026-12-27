#!/usr/bin/env python3
"""Cuts cursor/: every shape drawn here, as an Xcursor file with 24, 32 and 48 px and as a hyprcursor. usage: cursor.py
Needs rsvg-convert and pillow. Everything is on a field of 50: a yellow sticker with a navy line, a cream edge and an orange tip."""
import io, math, os, shutil, struct, subprocess, zipfile
from pathlib import Path
from PIL import Image

LINE, SIZES = '#14183a', (24, 32, 48)
YELLOW, ORANGE, CREAM, BLUE = '#ffc21a', '#f5481a', '#f3ecdd', '#a6b1ea'

class Pen:
    """Pieces of vinyl with a line around each, and one cream edge around all of them, so that they stand on any ground."""
    def __init__(self, big): self.big, self.w, self.under, self.over = big, 2.8 if big else 3.4, '', ''
    def cut(self, d, fill=YELLOW, more='', turn=''):
        self.under += f'<path d="{d}" fill="{CREAM}" stroke="{CREAM}" stroke-width="7.5" stroke-linejoin="round" stroke-linecap="round"{turn}/>'
        self.over += f'<g{turn}><path d="{d}" fill="{fill}"/>{more}<path d="{d}" fill="none" stroke="{LINE}" stroke-width="{self.w}" stroke-linejoin="round" stroke-linecap="round"/></g>'
        return self
    def ink(self, d, w=1.0, c=LINE): self.over += f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{self.w * w}" stroke-linecap="round" stroke-linejoin="round"/>'; return self
    def small(self, svg): self.over += svg if self.big else ''; return self
    def svg(self): return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 50 50" width="50" height="50">{self.under}{self.over}</svg>'

def tint(d, c=ORANGE): return f'<path d="{d}" fill="{c}"/>'
def arrow(p, s=1.0):
    turn = f' transform="translate({6 - 6 * s} {5 - 5 * s}) scale({s})"' if s != 1 else ''
    return p.cut('M6 5L6 40L15 32L21 46L29 42.500L23 29L35 28Z', YELLOW, tint('M6 5L6 19L17.500 17.500Z'), turn)
def badge(p, sign, fill=ORANGE, c=CREAM): p.cut('M37 25a10.500 10.500 0 1 0 0 21a10.500 10.500 0 1 0 0-21z', fill); return p.ink(sign, 1.05, c)
HAND = 'M17 46C12 40 6 33 5 28C5 25 8 24 11 27L14 30V9C14 4 20 4 20 9V21C21 18 26 18 26.500 21.500C28 19 32.500 19.500 33 23C35 21 39 22 39 26V35C39 41 36 44 35 46Z'
PALM = 'M17 46C12 40 5 32 4 27C4 24 7 23 10 26L13 29V13C13 8.500 18.500 8.500 18.500 13V9C18.500 4.500 24.500 4.500 24.500 9V10C25.500 6 31 6.500 31 11V15C32 12 37 13 37 17V34C37 40 36 43 35 46Z'
FIST = 'M17 45C13 41 8 35 8 30C8 26 11 25 13.500 27V22C13.500 18 19 18 19.500 21C20.500 17.500 26 17.500 26.500 21C28 18 32.500 18.500 33 22.500C35 20.500 39 21.500 39 25.500V34C39 40 36 43 35 45Z'
WIDE = 'M4 25L15 14V20.500H35V14L46 25L35 36V29.500H15V36Z'
def size(p, turn): return p.cut(WIDE, YELLOW, tint('M4 25L15 14V20.500H20V29.500H15V36Z'), f' transform="rotate({turn} 25 25)"' if turn else '')
FOUR = 'M25 3L33 12H28.500V21.500H38V17L47 25L38 33V28.500H28.500V38H33L25 47L17 38H21.500V28.500H12V33L3 25L12 17V21.500H21.500V12H17Z'
RING = 'M25 6A19 19 0 1 0 44 25H34.500A9.500 9.500 0 1 1 25 15.500Z'
def ring(p, at, turn=''):   # a roll of tape that runs off
    return p.cut(RING, YELLOW, tint('M25 6A19 19 0 0 0 6.500 21.500L15.800 23A9.500 9.500 0 0 1 25 15.500Z'), f' transform="{turn} rotate({at * 45} 25 25)"')
def glass(p, sign): p.cut('M30 34L34 30L45 41C47 45 44 47 41 45Z', ORANGE); p.cut('M20 4a16 16 0 1 0 0 32a16 16 0 1 0 0-32z', CREAM); return p.ink(sign, 1.15)

tip, mid = (4.5, 3.5), (25, 25)
SHAPES = {   # name: (hot spot, draw(pen, frame), frames)
    'default': (tip, lambda p, i: arrow(p), 1),
    'pointer': ((17, 4), lambda p, i: p.cut(HAND, YELLOW, tint('M14 15V9C14 4 20 4 20 9V15Z')), 1),
    'text': (mid, lambda p, i: p.cut('M17 5C21 5 23 6 25 8C27 6 29 5 33 5V11C30 11 28.500 12 28.500 15V35C28.500 38 30 39 33 39V45C29 45 27 44 25 42C23 44 21 45 17 45V39C20 39 21.500 38 21.500 35V15C21.500 12 20 11 17 11Z'), 1),
    'wait': (mid, lambda p, i: ring(p, i), 8),
    'progress': (tip, lambda p, i: ring(arrow(p, .74), i, 'translate(25 24) scale(.48)'), 8),
    'help': (tip, lambda p, i: badge(arrow(p, .74), 'M33.800 33a3.300 3.300 0 1 1 4.500 3q-1.300 .7-1.300 2M37 41.300v.1', CREAM, LINE), 1),
    'copy': (tip, lambda p, i: badge(arrow(p, .74), 'M37 30.500v10M32 35.500h10'), 1),
    'context-menu': (tip, lambda p, i: arrow(p, .74).cut('M28 26H46V46H28Z', CREAM).ink('M32 32h10M32 36h10M32 40h6', .75), 1),
    'move': (mid, lambda p, i: p.cut(FOUR, YELLOW, tint('M25 20a5 5 0 1 0 0 10a5 5 0 1 0 0-10z')), 1),
    'ew-resize': (mid, lambda p, i: size(p, 0), 1),
    'ns-resize': (mid, lambda p, i: size(p, 90), 1),
    'nwse-resize': (mid, lambda p, i: size(p, 45), 1),
    'nesw-resize': (mid, lambda p, i: size(p, -45), 1),
    'col-resize': (mid, lambda p, i: p.cut('M3 25L13 15V35ZM47 25L37 15V35Z').cut('M21 6H29V44H21Z', ORANGE), 1),
    'row-resize': (mid, lambda p, i: p.cut('M25 3L35 13H15ZM25 47L35 37H15Z').cut('M6 21H44V29H6Z', ORANGE), 1),
    'crosshair': (mid, lambda p, i: p.cut('M22.800 4H27.200V18H22.800ZM22.800 32H27.200V46H22.800ZM4 22.800H18V27.200H4ZM32 22.800H46V27.200H32Z').cut('M25 23a2 2 0 1 0 0 4a2 2 0 1 0 0-4z', ORANGE), 1),
    'not-allowed': (mid, lambda p, i: p.cut('M25 4a21 21 0 1 0 0 42a21 21 0 1 0 0-42zM19.500 13.500A13 13 0 0 1 36.500 30.500zM13.500 19.500A13 13 0 0 0 30.500 36.500z', ORANGE + '" fill-rule="evenodd'), 1),
    'grab': (mid, lambda p, i: p.cut(PALM, YELLOW, tint('M11 38H36.500L35 46H17Z', BLUE)).small(f'<path d="M18.500 13v9M24.500 10v12M31 13v9" stroke="{LINE}" stroke-width="2.200" stroke-linecap="round"/>'), 1),
    'grabbing': (mid, lambda p, i: p.cut(FIST, YELLOW, tint('M10.500 37H38.500L35 45H17Z', BLUE)).small(f'<path d="M19.500 22v5M26.500 22v5M33 23v4" stroke="{LINE}" stroke-width="2.200" stroke-linecap="round"/>'), 1),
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

out = Path(__file__).resolve().parent / 'cursor'
SAYS = 'Yellow stickers with an orange tip. While you wait, a roll of tape turns.'
if out.exists(): shutil.rmtree(out)
(out / 'cursors').mkdir(parents=True); (out / 'hyprcursors').mkdir()
(out / 'index.theme').write_text(f'[Icon Theme]\nName=rice-sticker\nComment={SAYS}\n')
(out / 'manifest.hl').write_text(f'name = rice-sticker\ndescription = {SAYS}\nversion = 0.1\ncursors_directory = hyprcursors\n')
for name, (hot, draw, frames) in SHAPES.items():
    x, y = (2 * v for v in hot)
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
