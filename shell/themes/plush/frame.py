#!/usr/bin/env python3
"""Makes fonts/PlushFrame.ttf, the face and the buttons of a floating window: frame.py, after a change to them.
The plugin hyprbars writes one line of text and nothing else. So the shark's face and its three buttons are characters here,
in colour: one set for the day, one for the night. Needs fonttools."""
import math
from pathlib import Path
from fontTools.colorLib.builder import buildCOLR, buildCPAL
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.cu2quPen import Cu2QuPen
from fontTools.pens.ttGlyphPen import TTGlyphPen

here = Path(__file__).resolve().parent
COLOURS = [  # line, blush, white, pink, for each look
    '3b3048ff', 'ff9d9270', 'fdfbffff', 'ff93a9ff', 'ffffffff',
    '1f1530ff', 'ff8a7c70', 'ffeeddff', 'f08aa4ff', 'fff3e2ff']
LINE, BLUSH, FIELD, PINK, TOOTH = range(5)
glyphs, widths, codes, layers = {}, {}, {}, {}
order = ['.notdef']

def shape(draw):
    pen = TTGlyphPen(None)
    draw(Cu2QuPen(pen, 1, reverse_direction=False))
    return pen.glyph()
glyphs['.notdef'], widths['.notdef'] = shape(lambda pen: None), (500, 0)

def ring(pen, x, y, r, back=False):
    k = .5523 * r
    p = [(x + r, y), [(x + r, y - k), (x + k, y - r), (x, y - r)], [(x - k, y - r), (x - r, y - k), (x - r, y)], [(x - r, y + k), (x - k, y + r), (x, y + r)], [(x + k, y + r), (x + r, y + k), (x + r, y)]]
    if back:
        p = [(x + r, y), [(x + r, y + k), (x + k, y + r), (x, y + r)], [(x - k, y + r), (x - r, y + k), (x - r, y)], [(x - r, y - k), (x - k, y - r), (x, y - r)], [(x + k, y - r), (x + r, y - k), (x + r, y)]]
    pen.moveTo(p[0])
    for curve in p[1:]: pen.curveTo(*curve)
    pen.closePath()
def line(pen, points, w):
    """A line with round ends: a disc at every point and a bar between two."""
    for x, y in points: ring(pen, x, y, w / 2)
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        n = math.hypot(x1 - x0, y1 - y0); a, b = -(y1 - y0) / n * w / 2, (x1 - x0) / n * w / 2
        pen.moveTo((x0 + a, y0 + b)); pen.lineTo((x1 + a, y1 + b)); pen.lineTo((x1 - a, y1 - b)); pen.lineTo((x0 - a, y0 - b)); pen.closePath()
def curve(p0, p1, p2, n=9):
    return [((1 - s) ** 2 * p0[0] + 2 * s * (1 - s) * p1[0] + s * s * p2[0], (1 - s) ** 2 * p0[1] + 2 * s * (1 - s) * p1[1] + s * s * p2[1]) for s in [i / n for i in range(n + 1)]]

def add(code, width, parts):
    for look in (0, 1):
        name = f'u{code + 0x80 * look:X}'
        glyphs[name], widths[name], codes[code + 0x80 * look] = shape(lambda pen: ring(pen, width / 2, 350, 350)), (width, 0), name
        order.append(name)
        layers[name] = []
        for i, (colour, draw) in enumerate(parts):
            part = f'{name}.{i}'
            glyphs[part], widths[part] = shape(draw), (width, 0)
            order.append(part)
            layers[name].append((part, colour + 5 * look))

# ---- the face. One unit is a pixel of a title 30 high, counted from its middle.
U, MIDDLE = 1000 / 30, 330
at = lambda x, y: (x * U, MIDDLE - y * U)
def face(*lines):
    return lambda pen: [line(pen, [at(*p) for p in points], w * U) for points, w in lines]
add(0x10F000, round(92 * U), [
    (BLUSH, lambda pen: [ring(pen, *at(x, 5), 13 * U) for x in (17, 75)]),
    (BLUSH, lambda pen: [ring(pen, *at(x, 5), 9 * U) for x in (17, 75)]),
    (LINE, face(([(10, -4), (25, -13)], 5), ([(67, -13), (82, -4)], 5))),
    (TOOTH, lambda pen: (pen.moveTo(at(42, 6)), pen.lineTo(at(50, 6)), pen.lineTo(at(46, 13)), pen.closePath())),
    (LINE, face((curve((33, 2), (39, 11), (46, 3)), 3.6), (curve((46, 3), (53, 11), (59, 2)), 3.6), ([(42, 7), (46, 13), (50, 7)], 2.4))),
])
# ---- the buttons, on a square of 1000
def button(field, *signs):
    return [(LINE, lambda pen: ring(pen, 500, 350, 480)), (field, lambda pen: ring(pen, 500, 350, 385)), (LINE, lambda pen: [line(pen, p, 90) for p in signs])]
add(0x10F010, 1000, button(PINK, [(350, 200), (650, 500)], [(350, 500), (650, 200)]))
add(0x10F011, 1000, button(FIELD, [(355, 205), (355, 495), (645, 495), (645, 205), (355, 205)]))
add(0x10F012, 1000, button(FIELD, [(330, 205), (330, 495), (670, 495), (670, 205), (330, 205)], [(500, 495), (500, 205)]))

font = FontBuilder(1000, isTTF=True)
font.setupGlyphOrder(order)
font.setupCharacterMap(codes)
font.setupGlyf(glyphs)
font.setupHorizontalMetrics({name: (width, getattr(glyphs[name], 'xMin', 0) or 0) for name, (width, _) in widths.items()})
font.setupHorizontalHeader(ascent=950, descent=-250)
font.setupOS2(sTypoAscender=950, sTypoDescender=-250, sTypoLineGap=0, usWinAscent=950, usWinDescent=250, fsType=0)
font.setupNameTable({'familyName': 'Plush Frame', 'styleName': 'Regular', 'psName': 'PlushFrame', 'fullName': 'Plush Frame', 'uniqueFontIdentifier': 'PlushFrame 1'})
font.setupPost()
font.font['COLR'] = buildCOLR(layers, version=0)
font.font['CPAL'] = buildCPAL([[tuple(int(c[i:i + 2], 16) / 255 for i in (0, 2, 4, 6)) for c in COLOURS]])
font.font['head'].created = font.font['head'].modified = 0   # the same file every time
font.font.recalcTimestamp = False
font.save(here / 'fonts/PlushFrame.ttf')
