#!/usr/bin/env python3
"""Makes fonts/MenuFrame.otf, the letters of the title strips in hypr.lua: frame.py, after a change to the emblems.
The plugin hyprbars writes one line in one font. So the emblems, Anton and the signs of the buttons stand here as
characters of the last private range (JetBrains Mono uses the first), in the sizes they have beside the title.
Needs fonttools, pillow, rsvg-convert and potrace."""
import re, subprocess, tempfile
from pathlib import Path
from PIL import Image
from fontTools.fontBuilder import FontBuilder
from fontTools.misc.transform import Transform
from fontTools.pens.boundsPen import BoundsPen
from fontTools.pens.t2CharStringPen import T2CharStringPen
from fontTools.pens.transformPen import TransformPen
from fontTools.svgLib.path import parse_path
from fontTools.ttLib import TTFont

here = Path(__file__).resolve().parent
UNIT = 1000 / 14                    # one pixel of the design, whose title is 14 high
MIDDLE = 365                        # of the capitals of JetBrains Mono: everything is centred on it
TILE, NAME, LEAN = 30 * UNIT, 24 * UNIT, 0.15
anton = TTFont(here / 'fonts/Anton-Regular.ttf')
letters, cmap, em = anton.getGlyphSet(), anton.getBestCmap(), anton['head'].unitsPerEm
glyphs, widths, codes = {}, {}, {}

def add(code, width, draw=lambda pen: None):
    name = f'u{code:04X}' if code else '.notdef'
    pen = T2CharStringPen(round(width), letters)
    draw(pen)
    glyphs[name], widths[name] = pen.getCharString(), (round(width), 0)
    if code: codes[code] = name
def polygon(pen, points):
    pen.moveTo(points[0])
    for p in points[1:]: pen.lineTo(p)
    pen.closePath()
def leaning(x, y, w, h, back=False):
    """Clockwise, or the other way for a hole. x and w are at half height, y is counted from the middle."""
    d = LEAN * h / 2
    p = [(x - d, y - h / 2), (x + d, y + h / 2), (x + w + d, y + h / 2), (x + w - d, y - h / 2)]
    return [(a + LEAN * y, b + MIDDLE) for a, b in (p[::-1] if back else p)]
def capitals(char, size):
    bounds = BoundsPen(letters)
    letters[cmap[ord(char)]].draw(bounds)
    return bounds.bounds, size / em

add(0, 600)
# The emblems, traced from their icons: what is dark there.
for i, svg in enumerate(sorted(p for p in (here / 'icons').glob('*.svg') if not p.stem.endswith('-on'))):
    with tempfile.TemporaryDirectory() as folder:
        png, pbm = Path(folder, 'a.png'), Path(folder, 'a.pbm')
        subprocess.run(['rsvg-convert', '-w', '2048', '-h', '2048', '-b', '#e8e6df', '-o', png, svg], check=True)
        Image.open(png).convert('L').point(lambda v: 255 * (v > 123)).convert('1').save(pbm)
        traced = subprocess.run(['potrace', '-s', '-t', '4', '-O', '1', '-o', '-', pbm], check=True, capture_output=True, text=True).stdout
    a, b, c, d = map(float, re.search(r'translate\(([-\d.]+),([-\d.]+)\) scale\(([-\d.]+),([-\d.]+)\)', traced).groups())
    k = TILE / 2048
    # In potrace y grows upwards already, 0.1 pixels a step.
    place = Transform(k * c, 0, 0, -k * d, 0, MIDDLE - TILE / 2)
    add(0x10E000 + i, TILE, lambda pen: [parse_path(p, TransformPen(pen, place)) for p in re.findall(r'<path d="([^"]+)"', traced)])
    print(f'{0x10E000 + i:X} {svg.stem}')

# Any other app: the first letter of its name on the same tile.
for char in 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789?':
    def draw(pen):
        polygon(pen, leaning(.09 * TILE, 0, .82 * TILE, .94 * TILE, back=True))   # the letter is the hole
        (x0, y0, x1, y1), k = capitals(char, .72 * TILE)
        letters[cmap[ord(char)]].draw(TransformPen(pen, (k, 0, 0, k, TILE / 2 - k * (x0 + x1) / 2, MIDDLE - k * (y0 + y1) / 2)))
    add(0x10E300 + ord(char), TILE, draw)

# Anton in its own size: what the name of the app is written in.
(_, foot, _, head), k = capitals('H', NAME)
for code in range(0x20, 0x7F):
    add(0x10E100 + code, k * letters[cmap[code]].width + (0.4 * UNIT), lambda pen: letters[cmap[code]].draw(TransformPen(pen, (k, 0, 0, k, 0, MIDDLE - k * (foot + head) / 2))))
add(0x10E0F0, 12 * UNIT)              # the space between the parts

# The buttons, drawn on a square of 1000: two panes for "tile it", one for "as large as the screen", a cross.
def frame(pen, x, w, h, line):
    polygon(pen, leaning(x, 0, w, h))
    polygon(pen, leaning(x + line, 0, w - 2 * line, h - 2 * line, back=True))
add(0x10E080, 1000, lambda pen: (polygon(pen, leaning(120, 0, 340, 760)), frame(pen, 540, 340, 760, 90)))
add(0x10E081, 1000, lambda pen: frame(pen, 120, 760, 760, 90))
def cross(pen):
    a, b = 330, 75
    polygon(pen, [(500 + x, MIDDLE + y) for x, y in [(-a - b, a), (-a + b, a), (0, b), (a - b, a), (a + b, a), (b, 0), (a + b, -a), (a - b, -a), (0, -b), (-a + b, -a), (-a - b, -a), (-b, 0)]])
add(0x10E082, 1000, cross)

font = FontBuilder(1000, isTTF=False)
font.setupGlyphOrder(list(glyphs))
font.setupCharacterMap(codes)
font.setupCFF('MenuFrame', {}, glyphs, {})
font.setupHorizontalMetrics(widths)
top, bottom = round(MIDDLE + TILE / 2), round(TILE / 2 - MIDDLE)
font.setupHorizontalHeader(ascent=top, descent=-bottom)
font.setupOS2(sTypoAscender=top, sTypoDescender=-bottom, sTypoLineGap=0, usWinAscent=top, usWinDescent=bottom, fsType=0)
font.setupNameTable({'familyName': 'Menu Frame', 'styleName': 'Regular', 'psName': 'MenuFrame', 'fullName': 'Menu Frame', 'uniqueFontIdentifier': 'MenuFrame 1',
    'copyright': 'Letters from Anton, Copyright 2020 The Anton Project Authors (https://github.com/googlefonts/AntonFont.git)',
    'licenseDescription': 'SIL Open Font License, Version 1.1, see OFL-Anton.txt', 'licenseInfoURL': 'http://scripts.sil.org/OFL'})
font.setupPost()
font.font['head'].created = font.font['head'].modified = 0   # the same file every time
font.font.recalcTimestamp = False
font.save(here / 'fonts/MenuFrame.otf')
