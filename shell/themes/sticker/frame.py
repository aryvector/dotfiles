#!/usr/bin/env python3
"""Makes fonts/StickerSlaps.ttf: frame.py, after a change to the stickers. They are the stickers of the programs as small pictures, one
stands before the title on the strip of a floating window. The rest of that strip is by tools/strip.py. Needs fonttools and rsvg-convert."""
import subprocess
from pathlib import Path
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
