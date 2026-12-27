#!/usr/bin/env python3
"""Makes the fonts of a floating window's strip: frame.py, after a change to them or to the stickers.
The plugin hyprbars writes text and nothing else. So fonts/StickerFrame.ttf has the buttons, the bar code and the tape as characters in
colour, and fonts/StickerSlaps.ttf the stickers of the programs as small pictures. Needs fonttools and rsvg-convert."""
import subprocess
from pathlib import Path
from fontTools.colorLib.builder import buildCOLR, buildCPAL
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import newTable
from fontTools.ttLib.tables.BitmapGlyphMetrics import SmallGlyphMetrics
from fontTools.ttLib.tables.C_B_D_T_ import cbdt_bitmap_format_17
from fontTools.ttLib.tables.E_B_L_C_ import BitmapSizeTable, SbitLineMetrics, Strike, eblc_sub_table_classes

here = Path(__file__).resolve().parent
PROGRAMS = 'bitwarden blender brave claude code dolphin editor heroic kitty lutris mpv mullvad obs qbittorrent settings steam'.split()   # hypr.lua counts them the same way

def builder(name, order, codes, glyphs, widths):
    font = FontBuilder(1000, isTTF=True)
    font.setupGlyphOrder(order); font.setupCharacterMap(codes); font.setupGlyf(glyphs)
    font.setupHorizontalMetrics({n: (w, getattr(glyphs[n], 'xMin', 0) or 0) for n, w in widths.items()})
    font.setupHorizontalHeader(ascent=950, descent=-250)
    font.setupOS2(sTypoAscender=950, sTypoDescender=-250, sTypoLineGap=0, usWinAscent=950, usWinDescent=250, fsType=0)
    file = name.replace(' ', '')
    font.setupNameTable({'familyName': name, 'styleName': 'Regular', 'psName': file, 'fullName': name, 'uniqueFontIdentifier': file + ' 1'})
    font.setupPost()
    font.font['head'].created = font.font['head'].modified = 0   # the same file every time
    font.font.recalcTimestamp = False
    return font.font, here / f'fonts/{file}.ttf'

# ---- buttons, code and tape. hyprbars draws one in a square as wide as the button, with letters of 0.62 of that. So a pixel is so
# many units, and the middle is at 350. The picture is cut at the width of the letter: that is as wide as the whole button.
UNITS, MIDDLE, WIDE = {40: 1000 / 24.8, 170: 1000 / 105.4}, 350, round(1000 / .62)
glyphs, widths, codes, layers, order = {}, {}, {}, {}, ['.notdef']
def shape(*areas, wide=40):          # each a list of points in pixels from the middle, y down
    pen, U = TTGlyphPen(None), UNITS[wide]
    for points in areas:
        pen.moveTo((WIDE / 2 + points[0][0] * U, MIDDLE - points[0][1] * U))
        for x, y in points[1:]: pen.lineTo((WIDE / 2 + x * U, MIDDLE - y * U))
        pen.closePath()
    return pen.glyph()
glyphs['.notdef'], widths['.notdef'] = shape(), 500
box = lambda x, y, w, h: [(x, y), (x + w, y), (x + w, y + h), (x, y + h)]
hole = lambda x, y, w, h: box(x, y, w, h)[::-1]
COLOURS = ['f3ecddff', '14183aff', 'f5481aff', 'ffc21aeb', 'e0a40eff']
PAPER, INK, ORANGE, TAPE, FOLD = range(5)
def add(code, parts, wide=40):
    name = f'u{code:X}'
    glyphs[name], widths[name], codes[code] = shape(box(-20, -20, 40, 40), wide=wide), WIDE, name
    order.append(name); layers[name] = []
    for i, (colour, areas) in enumerate(parts):
        glyphs[f'{name}.{i}'], widths[f'{name}.{i}'] = shape(*areas, wide=wide), WIDE
        order.append(f'{name}.{i}'); layers[name].append((f'{name}.{i}', colour))
key = box(-17, -17, 34, 34)
cross = [[(-7, -4.6), (-4.6, -7), (7, 4.6), (4.6, 7)], [(4.6, -7), (7, -4.6), (-4.6, 7), (-7, 4.6)]]
add(0x10F100, [(ORANGE, [key]), (INK, cross)])
add(0x10F101, [(PAPER, [key]), (INK, [box(-6.5, -6.5, 13, 13), hole(-3, -3, 6, 6)])])
add(0x10F102, [(PAPER, [key]), (INK, [box(-8, -4, 12, 12), hole(-5, -1, 6, 6), box(-3, -8, 11, 3), box(5, -5, 3, 8)])])
bars, x, s = [], 0, 77
while x < 156:              # four pieces of 40 beside each other are one code
    s = s * 16807 % 2147483647; w = 2 + s % 3 * 2; s = s * 16807 % 2147483647; bars.append((x, w)); x += w + 2 + s % 3 * 2
for n in range(4):
    cut = [(max(x, 40 * n), min(x + w, 40 * n + 40)) for x, w in bars]
    add(0x10F110 + n, [(PAPER, [box(a - 40 * n - 20, -16, b - a, 32) for a, b in cut if b > a])])
side = [(70 - 4 * (i % 2), -19 + i * 4.75) for i in range(9)]
lean = lambda points: [(x, y - .05 * x) for x, y in points]
add(0x10F120, [(TAPE, [lean([(-x, y) for x, y in side] + side[::-1])]), (FOLD, [lean(box(-54, 8, 36, 1.4)), lean(box(6, -9, 48, 1.4))])], 170)
font, file = builder('Sticker Frame', order, codes, glyphs, widths)
font['COLR'] = buildCOLR(layers, version=0)
font['CPAL'] = buildCPAL([[tuple(int(c[i:i + 2], 16) / 255 for i in (0, 2, 4, 6)) for c in COLOURS]])
font.save(file)

# ---- the stickers, for letters of 44 pixels: they are three times as high as the letters beside them. They sit low, the plugin
# cuts off what reaches far above the letters. A line that is LOWER pixels higher at the top puts the letters in the middle of the bar.
SIZE, STEP, LOWER = 122, 158, 24
pen = TTGlyphPen(None).glyph()
order = ['.notdef'] + PROGRAMS
font, file = builder('Sticker Slaps', order, {0x10F000 + i: n for i, n in enumerate(PROGRAMS)}, {n: TTGlyphPen(None).glyph() for n in order}, {n: 500 if n == '.notdef' else round(1000 * STEP / 44) for n in order})
font['hhea'].ascent = font['OS/2'].sTypoAscender = font['OS/2'].usWinAscent = 950 + round(1000 * LOWER / 44)
strike = {}
for name in PROGRAMS:
    glyph = cbdt_bitmap_format_17(b'', font)
    glyph.metrics = SmallGlyphMetrics()
    glyph.metrics.height = glyph.metrics.width = SIZE
    glyph.metrics.BearingX, glyph.metrics.BearingY, glyph.metrics.Advance = 8, round(SIZE / 2 - .08 * 44 + LOWER / 2), STEP
    turned = (here / f'icons/{name}.svg').read_text().replace('viewBox="-12 -12 152 152">', 'viewBox="-12 -12 152 152"><g transform="rotate(-7 64 64)">').replace('</svg>', '</g></svg>')
    glyph.imageData = subprocess.run(['rsvg-convert', '-w', str(SIZE), '-h', str(SIZE)], input=turned.encode(), capture_output=True, check=True).stdout
    strike[name] = glyph
font['CBDT'], font['CBLC'] = newTable('CBDT'), newTable('CBLC')
font['CBDT'].version = font['CBLC'].version = 3.0
font['CBDT'].strikeData = [strike]
one = Strike(); one.bitmapSizeTable = table = BitmapSizeTable()
for side in ('hori', 'vert'):
    line = SbitLineMetrics(); setattr(table, side, line)
    for field in 'ascender descender widthMax caretSlopeNumerator caretSlopeDenominator caretOffset minOriginSB minAdvanceSB maxBeforeBL minAfterBL pad1 pad2'.split(): setattr(line, field, 0)
    line.ascender, line.descender, line.widthMax = 42 + LOWER, -11, SIZE
table.colorRef = table.startGlyphIndex = 0; table.startGlyphIndex, table.endGlyphIndex, table.ppemX, table.ppemY, table.bitDepth, table.flags = 1, len(PROGRAMS), 44, 44, 32, 1
index = eblc_sub_table_classes[1](b'', font); index.indexFormat, index.imageFormat, index.imageDataOffset = 1, 17, 0
index.names, index.firstGlyphIndex, index.lastGlyphIndex = PROGRAMS, 1, len(PROGRAMS)
one.indexSubTables = [index]
font['CBLC'].strikes = [one]
font.save(file)
