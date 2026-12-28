#!/usr/bin/env python3
"""Draws logo.png and logo.txt: the fox mask of ../cut.js, cut in two. The second is the same in half letters, for a terminal without
pictures, in slots of the palette (see ../theme.json, apps). Needs rsvg-convert and pillow.   usage: logo.py"""
import io, json, re, subprocess
from collections import Counter
from pathlib import Path
from PIL import Image

HERE = Path(__file__).resolve().parent
WIDE, HIGH = 34, 14      # in letters
LAYERS = json.loads(re.search(r'^const fox = (.*);$', (HERE.parent / 'cut.js').read_text(), re.M)[1])
half = ''.join(f'<path d="{d}" fill="{colour}"/>' for colour, d in LAYERS)
edge = f'<path d="{LAYERS[0][1]}" fill="none" stroke="#6b3036" stroke-width="5"/><path d="{LAYERS[1][1]}" fill="none" stroke="#6b3036" stroke-width="5"/>'      # so that it stands on a pale ground too
both = lambda part: f'<g transform="translate(100 14)">{part}<g transform="scale(-1 1)">{part}</g></g>'
nose = '<path d="M100 78V206" stroke="#fbf4ea" stroke-width="1.500"/>'
def drawing(fox, slash): return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="-36 -8 272 238" width="1088" height="952">
<clipPath id="a"><path d="M-60 -100H260V95L-60 151Z"/></clipPath><clipPath id="b"><path d="M-60 400H260V95L-60 151Z"/></clipPath>
<filter id="f" x="-.2" y="-4" width="1.400" height="9"><feGaussianBlur stdDeviation="5"/></filter>
<g transform="translate(5 -2.500)"><g clip-path="url(#a)">{fox}</g></g><g transform="translate(-5 2.500)"><g clip-path="url(#b)">{fox}</g></g>
{slash}</svg>'''
GLOW = '<path d="M-30 146L100 119.500L230 100L100 126.500Z" fill="#ff2a34" stroke="#ff2a34" stroke-width="4" filter="url(#f)" opacity=".7"/><path d="M-32 146L100 119.500L232 100L100 126.500Z" fill="#ff2a34"/>'
BAR = '<path d="M-36 145L236 101" stroke="#ff2a34" stroke-width="8"/>'      # one half letter high
SLOTS = {(251, 244, 234): 7, (205, 188, 184): 8, (216, 24, 42): 10, (20, 8, 10): 0, (255, 42, 52): 1}

def code(slot, ground): return slot + (40 if ground else 30) if slot < 8 else slot - 8 + (100 if ground else 90)
def near(p): return None if p[3] < 120 else SLOTS[min(SLOTS, key=lambda c: sum((a - b) ** 2 for a, b in zip(c, p)))]
def png(svg): return Image.open(io.BytesIO(subprocess.run(['rsvg-convert'], input=svg.encode(), stdout=subprocess.PIPE, check=True).stdout)).convert('RGBA')

if __name__ == '__main__':
    png(drawing(both(edge) + both(half) + nose, GLOW)).resize((544, 476), Image.LANCZOS).save(HERE / 'logo.png', optimize=True)
    plain = png(drawing(both(half), BAR))
    def slot(x, y):        # the colour that fills most of this half letter
        box = [n * side // many for n, side, many in ((x, 1088, WIDE), (y, 952, 2 * HIGH), (x + 1, 1088, WIDE), (y + 1, 952, 2 * HIGH))]
        return Counter(map(near, plain.crop(box).resize((8, 8), Image.NEAREST).getdata())).most_common(1)[0][0]
    rows = []
    for y in range(HIGH):
        row = ''
        for x in range(WIDE):
            up, low = slot(x, 2 * y), slot(x, 2 * y + 1)
            row += ' ' if up is None and low is None else f'\x1b[0;{code(up, False)}m▀\x1b[0m' if low is None else f'\x1b[0;{code(low, False)}m▄\x1b[0m' if up is None else f'\x1b[0;{code(up, False)};{code(low, True)}m▀\x1b[0m'
        rows.append(row)
    (HERE / 'logo.txt').write_text('\n'.join(rows) + '\n')
