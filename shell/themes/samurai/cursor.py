#!/usr/bin/env python3
"""Cuts cursor-katana/, the second cursor of this theme: every shape as an Xcursor file with 24, 32 and 48 px and as a hyprcursor.
usage: cursor.py      Needs rsvg-convert and pillow. Everything is on a field of 50: black steel with a bright edge, and red where it cuts.
This set is drawn half as large again as the size that is asked for (LARGER); she and her katana take a field of FIELD, and of SWING while she cuts."""
import base64, io, math, os, random, re, shutil, struct, subprocess, zipfile
from pathlib import Path
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

SIZES, BEAT, LARGER = (24, 32, 48), 60, 1.5
INK, EDGE, RIM, RED, DEEP, PINK, STEEL, IRON, BLACK, SEA, ICE = '#0b090a', '#fdfcf8', '#b9c4c7', '#f9523a', '#b8260f', '#ffa288', '#8b9a9e', '#2b3335', '#1f1b1c', '#2bdcd2', '#c4ecee'

def path(points): return 'M' + 'L'.join(f'{x:.2f} {y:.2f}' for x, y in points) + 'Z'
def put(points, turn=0, x=25, y=25, s=1.0):
    c, n = math.cos(math.radians(turn)) * s, math.sin(math.radians(turn)) * s
    return [(x + a * c - b * n, y + a * n + b * c) for a, b in points]
def tint(d, c): return f'<path d="{d}" fill="{c}"/>'

class Pen:
    """Pieces with an ink line around each, and one rim of pale steel around all of them, so that they stand on any ground."""
    def __init__(self, big): self.big, self.w, self.under, self.over, self.field, self.scale = big, 1.6 if big else 1.9, '', '', 50, 1
    def cut(self, d, fill, more='', turn='', join='miter', rule=''):
        how = f'stroke-linejoin="{join}" stroke-miterlimit="3"{rule}'
        self.under += f'<path d="{d}" fill="{RIM}" stroke="{RIM}" stroke-width="{self.w + 1.6}" {how}{turn}/>'
        self.over += f'<g{turn}><path d="{d}" fill="{INK}" stroke="{INK}" stroke-width="{self.w}" {how}/><path d="{d}" fill="{fill}"{rule}/>{more}</g>'
        return self
    def ink(self, d, w=1.0, c=INK): self.over += f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{self.w * w}"/>'; return self
    def svg(self): return f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" viewBox="0 0 {self.field} {self.field}" width="{self.field}" height="{self.field}">{self.under}{self.over}</svg>'

# She, out of figure.png as she stands there: fox ears, straight fringe, hair that flies, teal cape, the long katana in its sheath and the end of
# its hilt held out: that is the point of the cursor. What tells her from anybody is laid over the picture in flat colours, so that it holds at
# 40 px. On a link she draws, raises it and cuts once through that point; the last frame, the blade out with its edge still hot, stays.
PALE, HOT, GOLD, DARK, COLD, CAPE, J = EDGE, '#ffd9a0', '#e3bd62', '#15191b', '#5f6f75', '#1f8f90', 'stroke-linejoin="miter" stroke-miterlimit="4"'
FIELD, ROOM, SWING, REACH = 71, 13, 97, 36      # REACH: from her hand to the point when it is out
END = 2, 13.5; GRIP = END[0] + REACH * .7071, END[1] + REACH * .7071
CUTS = (80, 60, 45, 55, 60, 60, 60000)
TURN = (0, 60, -46, -52, -40, -16, 0)      # of the katana in each frame; + is up and back
AWAY = ' transform="translate(-25 37)"'      # signs stand below the hilt
W, H, LARGE, LEAN = 1346, 1193, .0502, 14      # the picture as it was traced; its size in the field; how far she leans
def fill(d, c, w=0): return f'<path d="{d}" fill="{c}"' + (f' stroke="{INK}" stroke-width="{w}" stroke-linejoin="round"' if w else '') + '/>'
def line(d, c, w): return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"/>'
def strip(y0, y1, a, b, k, top, end, n=18):      # a strip along a sword that bends by k between top and end
    ys = [y0 + (y1 - y0) * i / n for i in range(n + 1)]; at = lambda f, y: k * math.sin(math.pi * min(1, max(0, (y - top) / (end - top)))) + (f(y) if callable(f) else f)
    return 'M' + 'L'.join(f'{at(a, y):.2f} {y:.2f}' for y in ys) + 'L' + 'L'.join(f'{at(b, y):.2f} {y:.2f}' for y in ys[::-1]) + 'Z'
def lay(d, how=''):      # the pale rim and the ink under a shape
    return tuple(f'<path d="{d}" {how} fill="{c}" stroke="{c}" stroke-width="{w}" {J}/>' for c, w in ((RIM, 3.1), (INK, 1.2)))
def katana(turn, hot=False):      # drawn: slim blade with its edge outside the curve, small guard, long grip
    s = lambda y0, y1, a, b, n=18: strip(y0, y1, a, b, -2.5, -REACH, 6, n)
    e = lambda y: -1.25 * min(1, ((y + REACH) / 7) ** .7); k = lambda y: 1.25 * min(1, (y + REACH) / 3)
    blade, guard, grip = s(-REACH, -5, e, k), s(-5.2, -3.6, -3.1, 3.1, 2), s(-3.6, 7, -1.2, 1.2, 6); how = f'transform="translate({GRIP[0]} {GRIP[1]}) rotate({turn - 45})"'
    art = fill(blade, PALE) + fill(s(-REACH + 4, -5, .35, k), '#728087') + (fill(s(-REACH, -5, e, -.1), RED) if hot else '') + fill(guard, GOLD) + fill(grip, '#39444a') + fill(s(5.4, 7, -1.2, 1.2, 2), PALE)
    return lay(blade + guard + grip, how), f'<g {how}>{art}</g>'
KEEP = 'M560 20H1000L1060 300L1345 340L1250 415L1345 470L1240 520L1345 640L1215 640L1290 800L1190 760L1345 850L1290 930L1120 925L1060 800L1010 880L900 860L800 800L690 780L650 850L545 925L575 800L470 700L380 640L0 600V360L280 440L560 500L660 520L660 380Z'      # ears, head, hair, cape, down to the belt
HILT = 'M0 340L140 350L290 455L345 520L345 650L240 650L0 600Z'
SHEATH = 'M455 590L560 610L800 760L1010 900L1250 1120L1240 1138L1175 1142L960 965L760 815L520 655Z'
def corners(d):
    q, x, y = [], 0, 0
    for c, n in re.findall(r'([MLHV])([^MLHVZ]*)', d):
        v = [float(i) for i in n.split()]; x, y = v if c in 'ML' else (v[0], y) if c == 'H' else (x, v[0]); q.append((x, y))
    return q
def picture(name, im): f = io.BytesIO(); im.quantize(128 if name else 16, method=Image.Quantize.FASTOCTREE).save(f, 'PNG', optimize=True); return base64.b64encode(f.getvalue()).decode()
def cutout(hilt):      # (the pale rim and the ink under her, she herself), as pictures; without the hilt when the sword is out
    im = Image.open(Path(__file__).resolve().parents[3] / 'wallpapers/others/samurai/figure.png').convert('RGBA').resize((W, H), Image.LANCZOS); keep = Image.new('L', im.size, 0)
    pen = ImageDraw.Draw(keep); pen.polygon(corners(KEEP), fill=255)
    if not hilt: pen.polygon(corners(HILT), fill=0)
    a = Image.composite(im.getchannel('A'), Image.new('L', im.size, 0), keep); im = ImageEnhance.Color(im.convert('RGB').point(lambda v: int(255 * (v / 255) ** .86))).enhance(1.35); im.putalpha(a); o = ''
    small = Image.new('L', ((W + 120) // 4, (H + 120) // 4), 0); small.paste(a.resize((W // 4, H // 4)), (15, 15))
    for c, grow in ((RIM, 12), (INK, 6)):
        q = Image.new('RGBA', small.size, c); q.putalpha(small.filter(ImageFilter.MaxFilter(2 * grow + 1)).filter(ImageFilter.GaussianBlur(1.5)))
        o += f'<image x="-60" y="-60" width="{W + 120}" height="{H + 120}" preserveAspectRatio="none" xlink:href="data:image/png;base64,{picture(0, q)}"/>'
    return o, f'<image width="{W}" height="{H}" xlink:href="data:image/png;base64,{picture(1, im.resize((W // 4, H // 4), Image.LANCZOS))}"/>'
SHE = cutout(True), cutout(False)
def rim(d): return ''.join(f'<path d="{d}" fill="{c}" stroke="{c}" stroke-width="{w}" stroke-linejoin="round"/>' for c, w in ((RIM, 97), (INK, 48)))
def flat(lit=0):      # what makes her her, laid flat over the art: ears, light on the hair, the face under a straight fringe, shirt, cape
    o=''
    o+=fill('M628 118L700 175L772 232L735 280L700 215Z','#b59c96')+fill('M848 60L895 150L930 240L900 262L862 200Z','#b59c96')      # inside the ears
    o+=line('M775 300C800 270 850 262 905 292','#7f979c',20)+line('M1010 395C1120 380 1240 375 1330 392','#6f868c',18)+line('M1030 470C1120 520 1230 540 1330 520','#6f868c',14)
    o+=fill('M748 398L820 412L912 428L914 470L880 520L828 532L778 492L752 440Z','#fbe6da')      # her face under the straight fringe
    for x,y in ((789,452),(888,464)): o+=fill(f'M{x-30-lit*8} {y-6}L{x-10} {y-24}L{x+32+lit*30} {y-16-lit*6}L{x+22} {y+16}L{x-6} {y+26}L{x-24} {y+14}Z','#e0141c')+line(f'M{x-34} {y-16}L{x-8} {y-30}L{x+32} {y-20}','#14090b',12)
    o+=fill('M735 380L912 408L912 432L735 404Z','#1d2528')
    o+=fill('M702 668L900 640L930 770L800 748L710 720Z','#ffffff')+fill('M700 735L922 772L916 800L700 765Z','#20282b')
    o+=fill('M880 548L925 540L990 684L948 692Z','#f2c230')      # the lining of her cape
    o+=fill('M985 520L1060 560L1180 740L1330 830L1345 850L1290 930L1110 925L1060 760L1000 690L930 545Z','#1f8f90')+line('M1010 580C1060 660 1080 740 1130 850','#59c6c2',16)
    o+=fill('M690 775L640 855L540 930L570 800L600 745Z','#1f8f90')
    return o
def sheath():
    return fill('M455 590L560 610L800 760L1010 900L1250 1120L1240 1138L1175 1142L960 965L760 815L520 655Z','#20282b',14)+line('M540 622C720 705 900 830 1215 1108','#9fb4ba',15)+line('M1190 1075L1160 1108','#eef4f4',18)
def arm(): return fill('M400 530L520 520L640 552L725 575L780 562L865 590L880 660L760 690L640 655L520 625L430 600Z','#39464b',14)+line('M520 545L720 590','#93a7ad',15)+line('M868 556L895 655','#e8352c',42)+line('M520 545L548 551','#e8352c',16)
def hilt():
    g=fill('M8 425L80 396L112 412L250 482L280 520L250 560L75 480L60 540L18 530Z','#c9d4d6',14)
    for x in (120,165,210): g+=line(f'M{x} {425+(x-120)*.5}L{x-14} {478+(x-120)*.5}','#39464b',15)
    return g+fill('M285 480L400 485L425 530L395 560L275 525Z','#eebf4a',12)+fill('M258 500L300 520L345 600L320 622L262 600Z','#5d7077',12)
def paper(): return fill('M420 618L450 660L436 672L452 706L432 735L412 700L424 688L408 660Z','#fff',8)+fill('M482 655L505 690L492 702L512 742L494 768L474 730L486 718L470 690Z','#fff',8)
def she(x, y, what): return f'<g transform="translate({x:.2f} {y:.2f}) scale({LARGE}) rotate({LEAN}) translate(-8 -425)">{what}</g>'
def spot(x, y): c, n = math.cos(math.radians(LEAN)), math.sin(math.radians(LEAN)); return ((x - 8) * c - (y - 425) * n) * LARGE, ((x - 8) * n + (y - 425) * c) * LARGE      # where a place of the picture is
HAND = spot(385, 560)
def ready(out=0, lit=0):      # the sword in its sheath, or a little way out
    x, y = END[0] + out, END[1] + out
    if not out: return she(x, y, rim(SHEATH) + SHE[0][0] + SHE[0][1] + flat() + sheath() + arm() + hilt() + paper())
    a, b = x + HAND[0], y + HAND[1]; steel = f'M{a:.2f} {b:.2f}L{a - out:.2f} {b - out:.2f}'
    return she(x, y, rim(SHEATH) + SHE[1][0]) + line(steel, RIM, 6) + she(END[0], END[1], rim('M8 425L112 412L280 520L250 560L18 530Z')) + she(x, y, SHE[1][1] + flat(lit) + sheath() + arm() + paper()) + line(steel, INK, 4.4) + line(steel, PALE, 2.4) + she(END[0], END[1], hilt())
def lunge(turn=0, hot=False, lit=0):
    x, y = GRIP[0] - HAND[0], GRIP[1] - HAND[1]; (r, i), blade = katana(turn, hot)
    return she(x, y, rim(SHEATH) + SHE[1][0]) + r + i + she(x, y, SHE[1][1] + flat(lit) + sheath() + paper()) + blade + she(x, y, arm()) + f'<circle cx="{GRIP[0]:.2f}" cy="{GRIP[1]:.2f}" r="2.500" fill="#93a3a8" stroke="{INK}" stroke-width=".9"/>'
def swing(a, b, w, core=True, out=0):      # the cut in the air: a thin crescent on the path of the point, from turn a to turn b
    n = 26; at = lambda t, r: '%.2f %.2f' % (GRIP[0] + r * math.sin(math.radians(t - 45)), GRIP[1] - r * math.cos(math.radians(t - 45)))
    ts = [a + (b - a) * i / n for i in range(n + 1)]; thick = lambda i, q: q * math.sin(math.pi * (i / n) ** 1.8)
    shape = lambda q, r: 'M' + 'L'.join(at(t, REACH + out + r) for t in ts) + 'L' + 'L'.join(at(t, REACH + out + r - thick(i, q)) for i, t in reversed(list(enumerate(ts)))) + 'Z'
    return f'<path d="{shape(w, .8)}" fill="{RED}" stroke="{INK}" stroke-width=".8" {J}/>' + (fill(shape(w * .45, .3), PALE) if core else '')
def sparks(r, n=7, s=1):      # splinters that fly away from the point
    g, o = random.Random(4), ''
    for i in range(n):
        q, d, z = g.uniform(0, 2 * math.pi), r * g.uniform(.5, 1), s * g.uniform(1.4, 2.8); c, k = math.cos(q), math.sin(q); x, y = END[0] + d * c, END[1] + d * k
        o += f'<path d="M{x - z * c:.1f} {y - z * k:.1f}L{x - .5 * k:.1f} {y + .5 * c:.1f}L{x + z * c:.1f} {y + z * k:.1f}L{x + .5 * k:.1f} {y - .5 * c:.1f}Z" fill="{g.choice((RED, HOT, PALE))}" stroke="{INK}" stroke-width=".35"/>'
    return o
def star(r): return f'<path transform="translate({END[0]} {END[1]}) rotate(-14)" d="M0 {-r}L{r*.1} {-r*.1}L{r*.7} 0L{r*.1} {r*.1}L0 {r}L{-r*.1} {r*.1}L{-r*.7} 0L{-r*.1} {-r*.1}Z" fill="{PALE}" stroke="{RED}" stroke-width=".6"/>'
def link(i):
    she = lunge(TURN[i], i > 1, (0, .5, 1.6, 1.2, .7, .3, 0)[i]) if i else ready(6, .8)
    return (she, she, swing(70, -48, 7) + swing(40, -52, 2, False, -7) + she + star(11), swing(30, -54, 4.500) + she + star(7) + sparks(8), swing(-6, -54, 2, False) + she + sparks(11), she + sparks(13, 6, .7), she)[i]
def sword(p, i=None):
    p.field, p.scale = FIELD if i is None else SWING, .83
    p.over += ready() if i is None else f'<g transform="translate({ROOM} {ROOM})">{link(i)}</g>'
    return p

# Two cuts that chase each other round, hers in red and that of the spirit in teal.
def chase(p, step, x=25, y=25, s=1.0):
    for half, a, b in ((0, RED, '#ffb09f'), (180, SEA, ICE)):
        turn = f' transform="translate({x} {y}) scale({s}) rotate({step * 45 + half}) translate(-25 -25)"'
        p.cut('M8 33C1.500 18 11 4.500 26 4.500C36 4.500 43 11 44.500 18.500C38 12.500 32 11.500 26 12.500C16 14 9.500 21 8 33Z', a, tint('M9.500 21C12 11.500 19 6.800 27 6.800C33 6.800 38 9.500 41 13C35 9.800 29.500 9.500 24 10.500C17 12 12 15.500 9.500 21Z', b), turn, 'round')
    return p

# The point of a blade, away from the middle: one side in the light, the other in the dark.
TIP = [(0, -22), (8.200, -9), (2.800, -11), (2.800, 0), (-2.800, 0), (-2.800, -11), (-8.200, -9)]
def point(p, turn, tip=TIP): return p.cut(path(put(tip, turn)), '#eef4f4', tint(path(put([q for q in tip if q[0] >= 0] + [(0, tip[3][1])], turn)), '#3b4749'))
def knot(p): return p.cut(path(put([(0, -5.200), (5.200, 0), (0, 5.200), (-5.200, 0)])), RED)
def size(p, turn): return knot(point(point(p, turn), turn + 180))
SHORT = [(0, -22.500), (9, -10.500), (2, -12), (2, -11.900), (-2, -11.900), (-2, -12), (-9, -10.500)]
def split(p, turn): return point(point(p, turn, SHORT), turn + 180, SHORT).cut(path(put([(-19, -1), (-16, -4), (19, -4), (19, 1), (16, 4), (-19, 4)], turn)), RED)

# Her glove: black plates, the light on one side, red cord over the knuckles.
def hand(p, tops, base=25):
    p.cut(f'M11 {base + 1}L5 {base - 5}L1.800 {base - 1}L4.500 {base + 5}L13 {base + 14}Z', IRON, tint(f'M5 {base - 5}L1.800 {base - 1}L4.500 {base + 5}L6.500 {base + 2}Z', STEEL))
    for x, top in zip((10, 17.600, 25.200, 32.800), tops):
        p.cut(f'M{x} {top + 3}L{x + 2.500} {top}H{x + 5}L{x + 7.200} {top + 3}V{base + 2}H{x}Z', IRON, tint(f'M{x} {top + 3}L{x + 2.500} {top}H{x + 3.200}V{base + 2}H{x}Z', STEEL) + tint(f'M{x} {(top + base) / 2:.1f}l7.200 -2v2.200l-7.200 2z', INK))
    p.cut(f'M10 {base}H40V{base + 9}L36 {base + 19}H15L10 {base + 7}Z', BLACK, tint(f'M10 {base}H40V{base + 5}H10Z', RED) + ''.join(tint(f'M{x} {base}h2.600l-3 5h-2.600z', DEEP) for x in (18, 26, 34)) + tint(f'M13.500 {base + 14.500}H37.800L36 {base + 19}H15Z', STEEL))
    return p

def glass(p, sign):
    p.cut('M30.500 34.500L34.500 30.500L46.500 42L42 46.500Z', BLACK, tint('M35 36.200L38.500 35.800L39 39.500L36.800 40.800Z', RED) + tint('M40 41L43.500 40.600L44.500 43.500L42.200 45.300Z', RED))
    p.cut('M20 4a16 16 0 1 0 0 32a16 16 0 1 0 0-32z', IRON, tint('M20 4a16 16 0 0 0-16 16h5a11 11 0 0 1 11-11z', STEEL) + f'<circle cx="20" cy="20" r="11" fill="{EDGE}" stroke="{INK}" stroke-width="1.800"/>')
    return p.ink(sign, 1.3, DEEP)
ASKS = 'M30.500 8L34 4.500H41L44.500 8V12.500L38.500 16V20H34V13.500L39.500 10.500V9.500H34.500V12H30.500ZM34 22.500H38.500V27H34Z'

tip, mid = END, (25, 25)
SHAPES = {   # name: (hot spot, draw(pen, frame), frames)
    'default': (tip, lambda p, i: sword(p), 1),
    'pointer': ((tip[0] + ROOM, tip[1] + ROOM), lambda p, i: sword(p, i=i), 7),
    'text': (mid, lambda p, i: p.cut('M16 4.500H34L31 9.500H27.500V40.500H31L34 45.500H16L19 40.500H22.500V9.500H19Z', '#eef4f4', tint('M25 4.500H34L31 9.500H27.500V40.500H31L34 45.500H25Z', '#3b4749') + tint('M22.500 21.500L27.500 19.500V28.500L22.500 30.500Z', RED)), 1),
    'wait': (mid, lambda p, i: chase(p, i), 8),
    'progress': (tip, lambda p, i: chase(sword(p), i, 12.5, 43.5, .42), 8),
    'help': (tip, lambda p, i: sword(p).cut(ASKS, '#ffc069', '', AWAY), 1),
    'copy': (tip, lambda p, i: sword(p).cut('M34 4H40V10.500H46.500V16.500H40V23H34V16.500H27.500V10.500H34Z', SEA, '', AWAY), 1),
    'context-menu': (tip, lambda p, i: sword(p).cut('M30.500 4H46V22H27.500V7Z', '#eef4f4', tint('M30.500 4H46V9H27.500V7Z', RED) + tint('M31 12H43V14.500H31ZM31 16.500H39.500V19H31Z', INK), AWAY), 1),
    'move': (mid, lambda p, i: knot(point(point(point(point(p, 0), 90), 180), 270)), 1),
    'ew-resize': (mid, lambda p, i: size(p, 90), 1),
    'ns-resize': (mid, lambda p, i: size(p, 0), 1),
    'nwse-resize': (mid, lambda p, i: size(p, -45), 1),
    'nesw-resize': (mid, lambda p, i: size(p, 45), 1),
    'col-resize': (mid, lambda p, i: split(p, 90), 1),
    'row-resize': (mid, lambda p, i: split(p, 0), 1),
    'crosshair': (mid, lambda p, i: [p.cut(path(put([(0, -5), (2.600, -13), (2.600, -21), (-2.600, -19), (-2.600, -13)], r)), RED) for r in (0, 90, 180, 270)][-1], 1),
    'not-allowed': (mid, lambda p, i: p.cut('M25 4.500a20.500 20.500 0 1 0 0 41a20.500 20.500 0 1 0 0-41zM19 14A12.500 12.500 0 0 1 36 31zM14 19A12.500 12.500 0 0 0 31 36z', RED, tint('M25 4.500A20.500 20.500 0 0 0 4.500 25H9.500A15.500 15.500 0 0 1 25 9.500Z', '#ff8a70'), '', 'round', ' fill-rule="evenodd"'), 1),
    'grab': (mid, lambda p, i: hand(p, (8, 4, 5, 10)), 1),
    'grabbing': (mid, lambda p, i: hand(p, (17, 15, 15.500, 18)), 1),
    'zoom-in': ((20, 20), lambda p, i: glass(p, 'M20 14v12M14 20h12'), 1),
    'zoom-out': ((20, 20), lambda p, i: glass(p, 'M14 20h12'), 1),
}
ALSO = {line.split()[0]: line.split()[1:] for line in '''default arrow left_ptr top_left_arrow
pointer hand hand1 hand2 pointing_hand
text ibeam xterm vertical-text
wait clock watch
progress half-busy left_ptr_watch
help dnd-ask left_ptr_help question_arrow whats_this
copy alias dnd-copy dnd-link link
move all-resize all-scroll fleur size_all
ew-resize e-resize w-resize h_double_arrow left_side right_side sb_h_double_arrow size_hor
ns-resize n-resize s-resize v_double_arrow top_side bottom_side sb_v_double_arrow size_ver
nwse-resize nw-resize se-resize bd_double_arrow bottom_right_corner top_left_corner size_fdiag
nesw-resize ne-resize sw-resize fd_double_arrow bottom_left_corner top_right_corner size_bdiag
col-resize split_h
row-resize split_v
crosshair cell cross cross_reverse diamond_cross plus tcross
not-allowed X_cursor circle crossed_circle dnd-no-drop forbidden no-drop pirate
grab openhand
grabbing closedhand dnd-move dnd-none
zoom-in zoom_in
zoom-out zoom_out'''.splitlines()}

out = Path(__file__).resolve().parent / 'cursor-katana'
SAYS = 'She, her katana in its sheath; on a link she draws and cuts once. While you wait, two cuts chase each other.'
if out.exists(): shutil.rmtree(out)
(out / 'cursors').mkdir(parents=True); (out / 'hyprcursors').mkdir()
(out / 'index.theme').write_text(f'[Icon Theme]\nName=rice-samurai-katana\nComment={SAYS}\n')
(out / 'manifest.hl').write_text(f'name = rice-samurai-katana\ndescription = {SAYS}\nversion = 0.1\ncursors_directory = hyprcursors\n')
for name, (hot, draw, frames) in SHAPES.items():
    pen = Pen(True); draw(pen, 0); field = pen.field; x, y = (100 * v / field for v in hot)      # in hundredths of the field
    waits = CUTS if name == 'pointer' else [BEAT] * frames; larger = LARGER * pen.scale * field / 50
    drawn = {big: [draw(Pen(big), i).svg() for i in range(frames)] for big in (False, True)}
    parts = []
    for px in SIZES:
        wide = round(px * larger)
        for svg, wait in zip(drawn[px * LARGER > 45], waits):
            png = subprocess.run(['rsvg-convert', '-w', str(wide), '-h', str(wide)], input=svg.encode(), capture_output=True, check=True).stdout
            parts.append((px, wide, wait, Image.open(io.BytesIO(png)).convert('RGBa').tobytes('raw', 'BGRa')))
    start, toc, body = 16 + 12 * len(parts), b'', b''
    for px, wide, wait, raw in parts:
        toc += struct.pack('<3I', 0xfffd0002, px, start + len(body))
        body += struct.pack('<9I', 36, 0xfffd0002, px, 1, wide, wide, int(x * wide / 100), int(y * wide / 100), wait if frames > 1 else 0) + raw
    (out / 'cursors' / name).write_bytes(struct.pack('<4s3I', b'Xcur', 16, 0x10000, len(parts)) + toc + body)
    for other in ALSO.get(name, []): os.symlink(name, out / 'cursors' / other)
    with zipfile.ZipFile(out / 'hyprcursors' / f'{name}.hlc', 'w', zipfile.ZIP_DEFLATED) as box:
        lines = ['resize_algorithm = bilinear', f'nominal_size = {1 / larger}', f'hotspot_x = {x / 100:.4f}', f'hotspot_y = {y / 100:.4f}']
        lines += [f'define_size = 0, {name}-{i}.svg' + (f', {waits[i]}' if frames > 1 else '') for i in range(frames)]
        lines += [f'define_override = {other}' for other in ALSO.get(name, [])]
        for file, text in [('meta.hl', '\n'.join(lines) + '\n')] + [(f'{name}-{i}.svg', drawn[False][i]) for i in range(frames)]:
            box.writestr(zipfile.ZipInfo(file, (2026, 1, 1, 0, 0, 0)), text, zipfile.ZIP_DEFLATED)
print(len(SHAPES), 'shapes,', sum(len(v) for v in ALSO.values()), 'other names')
