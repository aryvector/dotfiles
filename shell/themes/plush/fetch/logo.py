#!/usr/bin/env python3
"""Makes logo.txt from art/whale.png: two pixels in every letter. logo.py, after the whale has changed. Needs pillow."""
from pathlib import Path
from PIL import Image

here = Path(__file__).resolve().parent
WIDE, ROWS = 34, 16
whale = Image.open(here.parent / 'art/whale.png').convert('RGBA').crop((20, 10, 594, 566)).resize((WIDE, 2 * ROWS), Image.BOX)
def ink(p): return None if p[3] < 110 else ';'.join(str(v // 6 * 6) for v in p[:3])
lines = []
for y in range(0, 2 * ROWS, 2):
    line = ''
    for x in range(WIDE):
        up, low = ink(whale.getpixel((x, y))), ink(whale.getpixel((x, y + 1)))
        line += f'\x1b[38;2;{up};48;2;{low}m▀\x1b[0m' if up and low else f'\x1b[38;2;{up}m▀\x1b[0m' if up else f'\x1b[38;2;{low}m▄\x1b[0m' if low else ' '
    lines.append('  ' + line)
(here / 'logo.txt').write_text('\n'.join(lines))
