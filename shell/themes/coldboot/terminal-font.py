#!/usr/bin/env python3
"""Makes fonts/ColdBootMono-Regular.ttf: the letters of DotGothic16 that are half a square wide, and no others. With its wide ones a
terminal does not take it as a font of one width and shows another. The letters are not changed, their lines stand closer; the OFL of fonts/ goes for both.
usage: terminal-font.py      Needs fonttools."""
from pathlib import Path
from fontTools import subset
from fontTools.ttLib import TTFont

HERE = Path(__file__).resolve().parent / 'fonts'
font = TTFont(HERE / 'DotGothic16-Regular.ttf')
keep = [u for u, name in font.getBestCmap().items() if font['hmtx'][name][0] == 500]
how = subset.Options(layout_features=[], name_IDs=['*'], name_languages=['*'])
cut = subset.Subsetter(how); cut.populate(unicodes=keep); cut.subset(font)
font['hmtx'].metrics['.notdef'] = (500, font['hmtx']['.notdef'][1])
font['post'].isFixedPitch = 1
for table, up, down in (('hhea', 'ascent', 'descent'), ('OS/2', 'sTypoAscender', 'sTypoDescender'), ('OS/2', 'usWinAscent', 'usWinDescent')):    # lines of 20 px at 16, not of 24
    setattr(font[table], up, 940); setattr(font[table], down, 310 if down == 'usWinDescent' else -310)
font['hhea'].lineGap = font['OS/2'].sTypoLineGap = 0
for line in list(font['name'].names):
    if line.nameID in (1, 16) and line.langID not in (0x409, 0): font['name'].removeNames(line.nameID, line.platformID, line.platEncID, line.langID)
for line in font['name'].names:
    if line.nameID in (1, 3, 4, 6, 16): line.string = {4: 'Cold Boot Mono Regular', 6: 'ColdBootMono-Regular'}.get(line.nameID, 'Cold Boot Mono')
font.save(HERE / 'ColdBootMono-Regular.ttf')
print(len(keep), 'letters')
