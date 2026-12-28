#!/usr/bin/env python3
"""Makes fonts/MenuLean.ttf: Anton, leaning as everything here does (Slant.qml). hyprbars cannot lean its title. Needs fonttools."""
from pathlib import Path
from fontTools.ttLib import TTFont
LEAN, NAME = .2126, 'Menu Lean'

fonts = Path(__file__).resolve().parent / 'fonts'
font = TTFont(fonts / 'Anton-Regular.ttf', recalcTimestamp=False)
glyf = font['glyf']
for glyph in map(glyf.__getitem__, font.getGlyphOrder()):
    # A glyph of parts leans with them; only the places of its parts move.
    if glyph.isComposite():
        for part in glyph.components:
            if hasattr(part, 'x'): part.x += round(part.y * LEAN)
    elif glyph.numberOfContours > 0:
        glyph.coordinates.transform(((1, 0), (LEAN, 1))); glyph.coordinates.toInt()
for glyph in map(glyf.__getitem__, font.getGlyphOrder()): glyph.recalcBounds(glyf)
# The hints and the marks were made for upright letters.
for table in ('fpgm', 'prep', 'cvt ', 'gasp', 'GPOS', 'DSIG'):
    if table in font: del font[table]
for name in glyf.glyphs.values(): name.removeHinting()
for name in font['name'].names:
    if name.nameID in (1, 3, 4, 6, 16): name.string = NAME.replace(' ', '') if name.nameID == 6 else NAME
font.save(fonts / 'MenuLean.ttf')
