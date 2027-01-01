#!/usr/bin/env python3
"""Cuts the main menu's cursor, its selector, for the other themes: shell/themes/<id>/cursor-selector/ is the same drawing with
the colours and the print below. Needs rsvg-convert and pillow.

usage: cursor-selector.py [<id>...]   then tools/cursor-preview.py <id>, and its name under "cursors" in theme.json"""
import io, re, struct, subprocess, sys, zipfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from PIL import Image

THEMES = Path(__file__).resolve().parent.parent / 'shell/themes'
FROM = THEMES / 'menu/cursor'
LINE, BODY, SLAB, LIT = '#0e0e0e', '#e8e6df', '#3122e0', '#c6ff00'
ARROW = 'M1 1L15.7 7.6L15.1 8.7L9.8 10.2L13.8 19.2L11.2 20.8L4.2 12.8Z'

def fill(d, c): return f'<path d="{d}" fill="{c}"/>'
def line(d, c, w=1.0): return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}"/>'
def dots(c, x0, y0, x1, y1, r0, r1, step=2.4):
    """A raster that grows towards the lower right."""
    out, row, y = '', 0, y0
    while y <= y1:
        x = x0 + row % 2 * step / 2
        while x <= x1: r = r0 + (r1 - r0) * ((x - x0) / (x1 - x0) + (y - y0) / (y1 - y0)) / 2; out += f'<circle cx="{x:.2f}" cy="{y:.2f}" r="{r:.2f}" fill="{c}"/>'; x += step
        y += step / 2; row += 1
    return out
def grid(c, x0, y0, n, m, s, on): return ''.join(f'<rect x="{x0 + x * s:.2f}" y="{y0 + y * s:.2f}" width="{s}" height="{s}" fill="{c}"/>' for y in range(m) for x in range(n) if on(x, y))
def bars(y, h, *c): return ''.join(f'<rect x="{2 + i * 3}" y="{y}" width="3" height="{h}" fill="{k}"/>' for i, k in enumerate(c))
HEART = [[0, 1, 0, 1, 0], [1, 1, 1, 1, 1], [0, 1, 1, 1, 0], [0, 0, 1, 0, 0]]

# For each theme: the line, the arrow, the slab behind it, the hand, the slab behind that; then what is printed on the arrow and on the hand.
LOOKS = {
    # the bars of the test card
    'closedown': ('#040504', '#d9dccf', '#6f7a63', '#d9dccf', '#6f7a63', bars(10.5, 12, '#d9dccf', '#c6ff00', '#6f7a63', '#1c1f19') + line('M0 10.200H24', '#040504', .8),
                  bars(13.600, 8, '#d9dccf', '#d9dccf', '#c6ff00', '#6f7a63', '#1c1f19', '#1c1f19') + line('M0 13.400H24', '#040504', .8) + fill('M8 0H14V5H8Z', '#c6ff00')),
    # facets of ice
    'coldboot': ('#16215c', '#ffffff', '#8fd0ff', '#ffffff', '#8fd0ff', fill('M1 1L9.800 10.200L13.800 19.200L11.200 20.800L4.200 12.800Z', '#8fd0ff') + fill('M4.200 12.800L9.800 10.200L11 21Z', '#4d8fe0'),
                 fill('M3 9L8 13L12 21H2Z', '#8fd0ff') + fill('M12 21L16 14L21 13V21Z', '#8fd0ff') + fill('M16 21L18 17L21 15V21Z', '#4d8fe0') + fill('M11.800 1H14L10.600 14H9Z', '#8fd0ff')),
    # hazard stripes and a lamp
    'deck': ('#0e0e0e', '#c6ff00', '#f2f3ee', '#f2f3ee', '#c6ff00', ''.join(line(f'M2 {y}L16 {y - 6}', '#0e0e0e', 1.500) for y in (16, 19.500, 23)), fill('M5 15.800H21V21H5Z', '#c6ff00') + ''.join(line(f'M{x} 21.500L{x + 4} 15.500', '#0e0e0e', 1.500) for x in (5, 8.600, 12.200, 15.800)) + line('M5 15.500H21', '#0e0e0e', .9) + fill('M8 0H14V4.400H8Z', '#ff5a1f')),
    # the fire climbs
    'flood': ('#0d0304', '#ffd84e', '#ff5a14', '#ffd84e', '#ff5a14', fill('M0 13L4 9.500L5 12L8 7.600L9 11L13 6L16 9V24H0Z', '#ff5a14') + fill('M3 18L7 14L8.500 17L11 13.500L16 18V24H3Z', '#e01c10'),
              fill('M3 15L6 11L8.400 14L10.400 9.500L13 14L15 11.500L17 14.500L19 12L21 15V22H3Z', '#ff5a14') + fill('M5 20L8.500 16.500L10.500 18.500L13 15.500L15.500 18.500L18 16.500V22H5Z', '#e01c10')),
    # one cut of the blade, her red nails
    'inari': ('#14080a', '#fbf4ea', '#ff2a34', '#fbf4ea', '#ff2a34', fill('M1 1L9 4.600L3 7.400Z', '#ff2a34') + line('M0 16.200L18 9.800', '#14080a', 3) + line('M0 16.200L18 9.800', '#ff2a34', 1.700),
              fill('M8 0H15V4.800L8 5.800Z', '#ff2a34') + fill('M12 8H21V10.700L12 10.400Z', '#ff2a34') + line('M3 19.400L22 14.200', '#14080a', 2.800) + line('M3 19.400L22 14.200', '#ff2a34', 1.500)),
    # the line of the name
    'index': ('#0e0e0e', '#f6f4ee', '#c6ff00', '#f6f4ee', '#c6ff00', fill('M8.200 13L13 11.500L15 22H9Z', '#0e0e0e') + fill('M8 15.800L13 14L14 16.600L9 18.800Z', '#c6ff00'), fill('M4 15.900H21V21H4Z', '#0e0e0e') + fill('M4 17.200H21V18.900H4Z', '#c6ff00')),
    # dipped in jam
    'jam': ('#3b1a15', '#fff3e2', '#d8322a', '#fff3e2', '#d8322a', fill('M0 0H17V9L13.600 8.400L12.800 10.500H11.300L10.600 9L8.800 9.600V13A1.100 1.100 0 0 1 6.600 13V10.400L5 11V12.400H2Z', '#d8322a') + line('M4.200 4.600L8 6.200', '#ffb3a0', 1.100),
            fill('M6 0H15V8.600L13.500 8A1 1 0 0 1 11.700 8L11.400 10.600A.900 .900 0 0 1 9.700 10.600L9.400 7.400L7 7Z', '#d8322a') + line('M11.400 3V5.400', '#ffb3a0', 1) + fill('M12 15.300L13.300 14.500L14.600 15.300L15.900 14.500L17.200 15.300L16.600 17L14.600 18.800L12.700 17Z', '#d8322a')),
    # a raster
    'manga': ('#0e0e0e', '#ffffff', '#8c8c88', '#ffffff', '#8c8c88', dots('#0e0e0e', 4, 5, 16, 21, .1, 1.050, 2.200), dots('#0e0e0e', 7, 11, 20, 20.500, .1, 1.050, 2.200) + fill('M8 0H14V4.800H8Z', '#c6ff00')),
    # a heart of pixels
    'mix': ('#0b2532', '#f2fafc', '#4aa0c4', '#f2fafc', '#4aa0c4', grid('#f27a90', 4, 4.500, 5, 4, 1.200, lambda x, y: HEART[y][x]) + grid('#9cc9dc', 6, 13, 8, 8, 1.200, lambda x, y: x + y > 6), grid('#f27a90', 10.300, 13.800, 5, 4, 1.300, lambda x, y: HEART[y][x]) + grid('#f27a90', 8, 1, 5, 2, 1.300, lambda x, y: True)),
    # the paper band around a book
    'obi': ('#0e0e0e', '#ece4d2', '#a8946c', '#ece4d2', '#a8946c', fill('M0 12.400L16 5.400V10.400L0 17.400Z', '#c6ff00') + line('M0 12.400L16 5.400M0 17.400L16 10.400', '#0e0e0e', .8), fill('M3 14.600H21V18.400H3Z', '#c6ff00') + line('M3 14.500H21M3 18.400H21', '#0e0e0e', .8) + line('M10 16.500H15.500', '#0e0e0e', 1)),
    # the red sun and the cloth
    'samurai': ('#080607', '#f3ece2', '#3fa79b', '#f3ece2', '#3fa79b', '<circle cx="6" cy="7" r="3.900" fill="#f9523a"/>' + line('M4 17.500L16 13.500M5 20.500L17 16.500', '#080607', 1.100), '<circle cx="13.300" cy="16.400" r="3.300" fill="#f9523a"/>' + fill('M8 0H14.500V4H8Z', '#080607')),
    # two colours and a face
    'sticker': ('#181d48', '#ffc21a', '#8f6bff', '#ffc21a', '#8f6bff', fill('M0 0H18L0 9Z', '#ff6a1a') + line('M0 9L18 0', '#fff8ec', 1.300), fill('M7 0H15V5.200L8 6.600Z', '#ff6a1a') + line('M8 6.800L15 5.400', '#fff8ec', 1.200) + '<circle cx="11.300" cy="15.300" r=".950" fill="#181d48"/><circle cx="15.300" cy="15.300" r=".950" fill="#181d48"/>' + line('M11 17.300Q13.300 19.600 15.600 17.300', '#181d48', 1.100)),
    # ripped red paper
    'torn': ('#0a0a0b', '#ffffff', '#ff1a38', '#ffffff', '#ff1a38', fill('M0 14L4 11.800L5.500 13.400L8 10.600L9.400 12.600L12 9.600L16 11V24H0Z', '#0a0a0b') + fill('M0 15.600L4 13.400L5.500 15L8 12.200L9.400 14.200L12 11.200L16 12.600V24H0Z', '#ff1a38'), fill('M3 15.400L6.500 14L8.500 16L11 13.800L13 16L15.500 13.800L17.500 15.800L21 14V22H3Z', '#0a0a0b') + fill('M3 17L6.500 15.600L8.500 17.600L11 15.400L13 17.600L15.500 15.400L17.500 17.400L21 15.600V22H3Z', '#ff1a38')),
    # the signal breaks up
    'wired': ('#0e0e0e', '#c6ff00', '#5c8a00', '#c6ff00', '#5c8a00', grid('#0e0e0e', 2, 8, 12, 12, 1.200, lambda x, y: (x + y) % 2 and y > 2 and (y > 5 or y % 2)), grid('#0e0e0e', 3.200, 12.800, 14, 7, 1.200, lambda x, y: (x + y) % 2 and (y > 1 or y % 2)) + fill('M8 0H14V3.600H8Z', '#f2ffd0'))}

def printed(svg, id, to):
    """In the colours of a theme, with its print on the arrow, under the line, and on the hand."""
    hand = re.findall(rf'<path d="([^"]+)" fill="{LIT}"/>', svg) if ARROW not in svg else []
    svg = svg.replace(f'<path d="{ARROW}" fill="{BODY}"/>', f'<path d="{ARROW}" fill="{BODY}"/>[arrow]')
    if len(hand) == 6: svg = svg.replace('</svg>', '<clipPath id="hand">' + ''.join(f'<path d="{d}"/>' for d in hand) + '</clipPath><g clip-path="url(#hand)">[hand]</g></svg>')
    svg = re.sub('#[0-9a-f]{6}', lambda m: to[m[0]], svg)
    return svg.replace('[arrow]', LOOKS[id][5]).replace('[hand]', LOOKS[id][6])

def draw(job):
    svg, wide = job
    png = subprocess.run(['rsvg-convert', '-w', str(wide), '-h', str(wide)], input=svg.encode(), capture_output=True, check=True).stdout
    return Image.open(io.BytesIO(png)).convert('RGBa').tobytes('raw', 'BGRa')

def cut(id, pool):
    line, body, slab, lit, behind = LOOKS[id][:5]; out = THEMES / id / 'cursor-selector'
    for d in ('cursors', 'hyprcursors'):
        (out / d).mkdir(parents=True, exist_ok=True)
        for old in (out / d).iterdir(): old.unlink()
    for box in sorted((FROM / 'hyprcursors').iterdir()):
        to = {LINE: line, BODY: body, LIT: lit, SLAB: behind if box.stem == 'pointer' else slab}; svgs = []
        with zipfile.ZipFile(box) as old, zipfile.ZipFile(out / 'hyprcursors' / box.name, 'w') as new:
            for part in old.infolist():
                text = old.read(part).decode()
                if part.filename.endswith('.svg'): text = printed(text, id, to); svgs.append((part.filename, text))
                new.writestr(zipfile.ZipInfo(part.filename, (2026, 1, 1, 0, 0, 0)), text, zipfile.ZIP_DEFLATED)
        # The X cursor: sizes, hot spots and times stay, every picture is drawn anew.
        raw = bytearray((FROM / 'cursors' / box.stem).read_bytes()); head, many = struct.unpack('<4xI4xI', raw[:16]); svgs = [t for _, t in sorted(svgs)]; seen, places, jobs = {}, [], []
        for i in range(many):
            _, size, at = struct.unpack('<3I', raw[head + 12 * i:head + 12 * i + 12]); wide = struct.unpack('<I', raw[at + 16:at + 20])[0]
            n = seen.get(size, 0); seen[size] = n + 1; places.append(at + 36); jobs.append((svgs[n], wide))
        for at, px in zip(places, pool.map(draw, jobs)): raw[at:at + len(px)] = px
        (out / 'cursors' / box.stem).write_bytes(raw)
    for f in (FROM / 'cursors').iterdir():
        if f.is_symlink(): (out / 'cursors' / f.name).symlink_to(f.readlink())
    says = "The main menu's selector with the print of this theme."
    (out / 'index.theme').write_text(f'[Icon Theme]\nName=rice-{id}-selector\nComment={says}\n')
    (out / 'manifest.hl').write_text(f'name = rice-{id}-selector\ndescription = {says}\nversion = 0.1\ncursors_directory = hyprcursors\n')

if __name__ == '__main__':
    with ThreadPoolExecutor(8) as pool:
        for id in sys.argv[1:] or LOOKS: cut(id, pool); print(id)
