#!/usr/bin/env python3
"""Makes the fonts of the strips of floating windows: strip.py [theme...], after a change to shell/themes/<id>/strip/*.svg.
The plugin hyprbars writes text and nothing else, so every piece of a strip is a character in colour. strip/strip.json says how:
  high   of the bar in pixels
  size   of the title, as bar_text_size     line   how far below the top of the bar the letters stand
  cap    cap.svg before the title: its width, or none    row    [name, width] from left to right, as cells at the right end: ornament, then tile, grow and close
  looks  {"light": {"#c6ff00": "#7a9900"}}: a font more for each, with these colours in the place of others
A piece is <name>.svg, as wide as its cell and as high as the bar. hypr/strip.lua reads the same file. Needs fonttools and rsvg-convert."""
import json, re, subprocess, sys
from pathlib import Path
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import newTable
from fontTools.ttLib.tables.BitmapGlyphMetrics import SmallGlyphMetrics
from fontTools.ttLib.tables.C_B_D_T_ import cbdt_bitmap_format_17
from fontTools.ttLib.tables.E_B_L_C_ import BitmapSizeTable, SbitLineMetrics, Strike, eblc_sub_table_classes

FIRST = 0x10E000        # the cap; the cells of the row follow. The same in hypr/strip.lua
TALL = 2.4              # of a line, in letters: the picture of the smallest cell has to fit

def letters(size): return round(size * .62)      # hyprbars writes a button with letters of that size

def make(folder, look=""):
    say = json.loads((folder / 'strip.json').read_text()); high, title, line = say['high'], say['size'], say['line']
    name = f'Aryshell Strip {folder.parent.name} {look}'.strip(); sunk = (2 * line - high) / title      # the line stands lower than the middle by half of this
    up, down = (TALL + sunk) / 2, (TALL - sunk) / 2
    cells = [('cap', 'cap', title)] if say.get('cap') else []
    cells += [(f'cell{i}', piece, letters(wide)) for i, (piece, wide) in enumerate(say['row'])]
    order = ['.notdef'] + [glyph for glyph, _, _ in cells]
    wides = {glyph: say['cap'] if glyph == 'cap' else say['row'][int(glyph[4:])][1] for glyph in order[1:]}
    font = FontBuilder(1000, isTTF=True); font.setupGlyphOrder(order)
    font.setupCharacterMap({FIRST + (0 if glyph == 'cap' else 1 + int(glyph[4:])): glyph for glyph in order[1:]})
    font.setupGlyf({glyph: TTGlyphPen(None).glyph() for glyph in order})
    font.setupHorizontalMetrics({'.notdef': (500, 0)} | {glyph: (round(1000 * wides[glyph] / size), 0) for glyph, _, size in cells})
    rise, fall = round(1000 * up), round(1000 * down)
    font.setupHorizontalHeader(ascent=rise, descent=-fall); font.setupOS2(sTypoAscender=rise, sTypoDescender=-fall, sTypoLineGap=0, usWinAscent=rise, usWinDescent=fall, fsType=0)
    plain = name.replace(' ', ''); font.setupNameTable({'familyName': name, 'styleName': 'Regular', 'psName': plain, 'fullName': name, 'uniqueFontIdentifier': plain + ' 1'}); font.setupPost()
    font = font.font; font['head'].created = font['head'].modified = 0; font.recalcTimestamp = False      # the same file every time
    font['CBDT'], font['CBLC'] = newTable('CBDT'), newTable('CBLC'); font['CBDT'].version = font['CBLC'].version = 3.0
    font['CBDT'].strikeData, font['CBLC'].strikes = [], []
    for size in sorted({size for _, _, size in cells}):
        strike, ours = {}, [cell for cell in cells if cell[2] == size]
        for glyph, piece, _ in ours:
            wide = wides[glyph]; bitmap = cbdt_bitmap_format_17(b'', font); bitmap.metrics = m = SmallGlyphMetrics()
            m.height, m.width, m.BearingX, m.BearingY, m.Advance = high, wide, 0, -(-(high - (-rise * size // 1000) + (-fall * size // 1000)) // 2), wide      # rounded as the letters are, or a cell sits a pixel off
            drawing = re.sub('#[0-9a-f]{6}', lambda c: say['looks'][look].get(c[0], c[0]), (folder / f'{piece}.svg').read_text()) if look else (folder / f'{piece}.svg').read_text()
            bitmap.imageData = subprocess.run(['rsvg-convert', '-w', str(wide), '-h', str(high)], input=drawing.encode(), capture_output=True, check=True).stdout
            strike[glyph] = bitmap
        one = Strike(); one.bitmapSizeTable = table = BitmapSizeTable()
        for side in ('hori', 'vert'):
            metrics = SbitLineMetrics(); setattr(table, side, metrics)
            for field in 'ascender descender widthMax caretSlopeNumerator caretSlopeDenominator caretOffset minOriginSB minAdvanceSB maxBeforeBL minAfterBL pad1 pad2'.split(): setattr(metrics, field, 0)
            metrics.ascender, metrics.descender, metrics.widthMax = min(127, round(up * size)), max(-128, -round(down * size)), max(wides[glyph] for glyph, _, _ in ours)
        ids = [font.getGlyphID(glyph) for glyph in strike]
        table.colorRef, table.startGlyphIndex, table.endGlyphIndex, table.ppemX, table.ppemY, table.bitDepth, table.flags = 0, min(ids), max(ids), size, size, 32, 1
        one.indexSubTables = []
        for glyph in strike:
            index = eblc_sub_table_classes[1](b'', font); index.indexFormat, index.imageFormat, index.imageDataOffset = 1, 17, 0
            index.names, index.firstGlyphIndex, index.lastGlyphIndex = [glyph], font.getGlyphID(glyph), font.getGlyphID(glyph); one.indexSubTables.append(index)
        font['CBDT'].strikeData.append(strike); font['CBLC'].strikes.append(one)
    font.save(folder.parent / f'fonts/{plain}.ttf'); print(name, len(cells), 'pieces')

for folder in sorted((Path(__file__).resolve().parent.parent / 'shell/themes').glob('*/strip')):
    if folder.parent.name in sys.argv[1:] or not sys.argv[1:]:
        for look in ('', *json.loads((folder / 'strip.json').read_text()).get('looks', {})): make(folder, look)
