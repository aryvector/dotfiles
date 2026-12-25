# Draws the pages of koma from one drawing, wallpaper 023: a girl's face in 1-bit pixel art. It is somebody's picture and
# not in the repository. What comes out of here stands in wallpapers/others/mix. Desktop.qml and Lock.qml say which page they want.
# usage: python3 page.py <023.png> ~/.local/share/aryshell/mix      (needs numpy and Pillow, about 5 s)
#   page.png            the page as printed, copy 0      night/3.png .. 8.png   what the tape made of it: 3 by day, 8 at two at night
#   night/day.png       the day page, hair as lines      night/figure.png       the other field, small
# A source becomes two-tone ink first. Then the tape: the comb (second field moved, its new ink in red), the tear,
# the leaning last lines, the wear, the scan lines. Nothing here is drawn by hand.
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

if len(sys.argv) != 3: sys.exit("usage: page.py <023.png> <folder>")
OUT = Path(sys.argv[2]); (OUT / "night").mkdir(parents=True, exist_ok=True)
W, H = 2560, 1440
PAPER, INK, RED, SICK = (240, 236, 225), (12, 12, 12), (207, 22, 38), (198, 255, 0)
DAY_PAPER, DAY_INK, DAY_RED = (246, 244, 238), (26, 26, 26), (181, 18, 32)
FIELD = 8                       # height of one field line, px. two fields make a frame
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
field2 = ((yy // FIELD) % 2 == 1)

def blur(a, r):
    return np.asarray(Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r))).astype(np.float32) / 255

def crisp(a, r=1.2, k=6):
    return np.clip((blur(a, r) - .5) * k + .5, 0, 1)

def smooth_up(mask, doublings):
    """pixel art to smooth ink: double, blur, threshold, again"""
    im = Image.fromarray((mask * 255).astype(np.uint8))
    for i in range(doublings):
        im = im.resize((im.width * 2, im.height * 2), Image.BICUBIC).filter(ImageFilter.GaussianBlur(1.6))
        if i < doublings - 1:
            im = im.point(lambda v: 255 if v > 127 else 0)
    return im

def pixel_art(path, box, doublings):
    """1-bit art on a 4 px grid. box is in logical pixels. returns ink 0..1 at screen size"""
    a = (np.asarray(Image.open(path).convert("L"))[::4, ::4] < 128).astype(np.float32)
    x0, y0, x1, y1 = box
    im = smooth_up(a[y0:y1, x0:x1], doublings)
    im = im.resize((round(im.width * H / im.height), H), Image.LANCZOS).crop((0, 0, W, H))
    return crisp(np.asarray(im).astype(np.float32) / 255)

def box_distance(box):
    x0, y0, x1, y1 = box
    return np.hypot(np.maximum(np.maximum(x0 - xx, xx - x1), 0), np.maximum(np.maximum(y0 - yy, yy - y1), 0))

def shift_rows(a, dx):
    """a[y, x] <- a[y, x + dx[y, x]] with clamping"""
    idx = np.clip(np.arange(W)[None, :] + np.broadcast_to(dx, (H, W)).astype(np.int32), 0, W - 1)
    return np.take_along_axis(a, idx, axis=1)

def strokes(paths, scale=2):
    """paths: list of (points, widths). returns coverage 0..1"""
    im = Image.new("L", (W * scale, H * scale), 0)
    d = ImageDraw.Draw(im)
    for pts, ws in paths:
        for (xa, ya), (xb, yb), w in zip(pts[:-1], pts[1:], ws):
            d.line((xa * scale, ya * scale, xb * scale, yb * scale), fill=255, width=max(1, round(w * scale)))
    return np.asarray(im.resize((W, H), Image.LANCZOS)).astype(np.float32) / 255

def quiet_mask(zones, pad=8, soft=70):
    """1 where wear may go, 0 in the text zones, with a slow edge so no box shows"""
    q = np.ones((H, W), np.float32)
    for x0, y0, x1, y1 in zones:
        q[max(0, y0 - pad - soft):y1 + pad + soft, max(0, x0 - pad - soft):x1 + pad + soft] = 0
    q = blur(q, soft / 2.2)
    for x0, y0, x1, y1 in zones:
        q[max(0, y0 - pad):y1 + pad, max(0, x0 - pad):x1 + pad] = 0
    return q

def far_from(protect):
    """0 inside the boxes that must not move, 1 from 260 px away"""
    if not protect:
        return np.ones((H, W), np.float32)
    t = np.clip(np.minimum.reduce([box_distance(b) for b in protect]) / 260, 0, 1)
    return t * t * (3 - 2 * t)

def tape(g, protect=(), quiet=(), copy=8, seed=214, extra=None, tear_y=84, hair_paths=None):
    """g: ink 0..1. returns (ink, red, wear) after `copy` generations on tape"""
    rng = np.random.default_rng(seed)
    k = copy / 8
    move = 30 * k * far_from(protect)
    # the comb: in the second field everything has moved, except what is protected. what is new there is red
    moved = shift_rows(g, move)
    if extra is not None:                                      # lettering moves less: it has to stay readable
        g = np.clip(g - extra, 0, 1)
        moved = np.clip(moved - shift_rows(extra, np.full((H, W), 9 * k)), 0, 1)
    red = np.where(field2, np.clip(moved - g, 0, 1), 0)
    ink = np.where(field2, np.minimum(moved, g), g)
    # the tear: a band where the tape lost its place
    dx = np.zeros((H, 1), np.float32)
    if copy >= 3:
        for y in range(tear_y, tear_y + 64):
            t = (y - tear_y) / 64
            dx[y] = 150 * k * np.sin(t * np.pi) ** 2 * (1 if (y // 4) % 2 else .55) + rng.normal(0, 5)
    # head switching: the last lines lean over
    if copy >= 2:
        for y in range(1296, H):
            dx[y] = (-((y - 1296) ** 1.45) * 1.1 + rng.normal(0, 9)) * k
    ink, red = shift_rows(ink, dx), shift_rows(red, dx)
    # wear: dry strokes pulled along the lines. brush mark and dropout are the same mark
    inside = blur((ink > .5).astype(np.float32), 10) > .97
    q = quiet_mask(quiet)
    paths = []
    density = blur(rng.random((H // 40 + 1, W // 160 + 1)).repeat(40, 0).repeat(160, 1)[:H, :W], 60)
    for y in range(3, H, 4):
        x = int(rng.integers(-400, 0))
        while x < W:
            x += int(rng.exponential(900 - 760 * float(density[y, min(max(x, 0), W - 1)]))) + 30
            if x >= W: break
            n = int(rng.exponential(70)) + 12
            w0 = rng.choice([.7, 1, 1, 1.6, 2.4])
            paths.append(([(x + i * n / 6, y) for i in range(7)], [w0 * (1 - abs(i / 6 - .35) * 1.3) for i in range(6)]))
            x += n
    band = np.clip(1 - np.abs(yy - 1340) / 60, 0, 1) + np.clip(1 - np.abs(yy - tear_y - 32) / 50, 0, 1) * .8
    wear = strokes(paths) * inside * q * np.clip(.42 + band, 0, 1) * min(1, k * 2)
    hair = strokes(hair_paths) * inside * q if hair_paths and copy else 0
    ink = np.clip(ink - wear * .95 - hair * .9, 0, 1)
    return ink, red * (1 - (wear > .3)), wear + hair

def paint(ink, red, paper=PAPER, black=INK, blood=RED, scan=.10):
    p = np.array(paper, np.float32)[None, None, :] * (1 - scan * ((yy % FIELD) == FIELD - 1))[..., None]   # one dark line in eight
    rgb = p * (1 - ink[..., None]) + np.array(black, np.float32) * ink[..., None]
    rgb = rgb * (1 - red[..., None]) + np.array(blood, np.float32) * red[..., None]
    return Image.fromarray(rgb.astype(np.uint8))

# ---------------------------------------------------------------- the desktop page: wallpaper 023, her face, 3 x
QUIET = [(0, 290, 690, 1300), (2150, 380, 2560, 1010), (2150, 1090, 2560, 1380)]    # text zones of the scenes
EYES, MOUTH = (770, 300, 2020, 540), (1250, 860, 1660, 1140)
g = pixel_art(sys.argv[1], (190, 61, 404, 181), 4)
cover = Image.new("L", (W, H), 0)                                # her hair takes the cardigan, the specks and the far lock
d = ImageDraw.Draw(cover)
d.polygon([(0, 930), (640, 930), (800, 1010), (700, 1180), (520, 1440), (0, 1440)], fill=255)
d.rectangle((0, 0, 690, 960), fill=255)
d.rectangle((2170, 1060, W, H), fill=255)
g = np.maximum(g, blur(np.asarray(cover).astype(np.float32) / 255, 3) > .5)
g0 = g.copy()                                                    # the frame as drawn, before the tape touches it

sfx = Image.new("L", (W, H), 0)                                  # the hiss of the tape, lettered as manga does
ImageDraw.Draw(sfx).text((2172, 104), "ザーッ", font=ImageFont.truetype("/usr/share/fonts/noto-cjk/NotoSerifCJK-Black.ttc", 128, index=0), fill=255)
SFX = np.asarray(sfx).astype(np.float32) / 255

rng = np.random.default_rng(214)
HAIR = []
def strand(x0, y0, x1, y1, bend, w):
    pts, ws, ph, fr = [], [], rng.uniform(0, 6.28), rng.uniform(1.5, 3.5)
    for i in range(45):
        t = i / 44
        pts.append((x0 + (x1 - x0) * t + bend * np.sin(t * np.pi) + 3 * np.sin(t * fr * 2 + ph), y0 + (y1 - y0) * t))
        ws.append(w * (.25 + np.sin(t * np.pi) ** .6))
    HAIR.append((pts, ws[:-1]))
for i in range(110):                                             # left: down the cheek and round the jaw
    x = rng.normal(765, 22)
    strand(x, rng.uniform(-40, 300), x + rng.normal(190, 70), rng.uniform(1000, 1330), rng.normal(-95, 22), rng.choice([.8, 1, 1.3, 1.8]))
for i in range(130):                                             # right: straight down past the cheek
    x = rng.normal(2062, 26)
    strand(x, rng.uniform(-40, 330), x + rng.normal(18, 22), rng.uniform(1000, 1420), rng.normal(-22, 14), rng.choice([.8, 1, 1.3, 1.8]))
for i in range(90):                                              # the fringe: every strand leaves the crown
    x = rng.uniform(830, 1990)
    lean = (x - 1400) * .16
    strand(x - lean, rng.uniform(-60, 20), x + lean * .4, rng.uniform(170, 330), lean * .5, rng.choice([.7, .9, 1.2]))

for copy in 0, 3, 4, 5, 6, 8:
    ink, red, wear = tape(g, (EYES, MOUTH), QUIET, copy=copy, extra=SFX, hair_paths=HAIR)
    ink[1060:, 2170:] = 1; red[1060:, 2170:] = 0                 # the corner stays dark after the lean
    paint(ink, red).save(OUT / (f"night/{copy}.png" if copy else "page.png"), optimize=True)
    # her eyes are the same in both fields, and no wear lies in a text zone
    assert float(red[300:540, 770:2020].max()) == 0, "red in the eyes"
    for x0, y0, x1, y1 in QUIET:
        assert float(wear[y0:y1, x0:x1].max()) < .02, "wear inside a text zone"

# the day page: copy 0. no comb, no wear. her hair is drawn as the lines of the picture, thick near the face, gone under text
near = 1 - far_from((EYES, MOUTH, (800, 0, 2000, 300)))
q = quiet_mask([(0, 290, 720, 1300), (2110, 380, 2560, 1010)], soft=160)
thick = FIELD * (.32 + .68 * near) * q
line = np.clip(thick / 2 - np.abs((yy % FIELD) - FIELD / 2 + .5) + .5, 0, 1)
paint(g0 * line, np.zeros_like(g0), DAY_PAPER, DAY_INK, DAY_RED, scan=0).save(OUT / "night/day.png", optimize=True)

# the figure: the same face from the other field, small and faint. only its paper shows, one line in four
FX0, FX1, FY1, FS = 760, 2040, 700, .26
a = np.asarray(Image.fromarray(((1 - g0[0:FY1, FX0:FX1]) * 255).astype(np.uint8)).resize((round((FX1 - FX0) * FS), round(FY1 * FS)), Image.LANCZOS)).astype(np.float32) / 255
fy, fx = np.mgrid[0:a.shape[0], 0:a.shape[1]].astype(np.float32)
out = np.zeros((a.shape[0], a.shape[1], 4), np.uint8)
out[..., :3] = SICK
out[..., 3] = (a * (fy % 4 < 1) * np.clip(fy / 30, 0, 1) * np.clip(fx / 20, 0, 1) * np.clip((a.shape[1] - fx) / 20, 0, 1) * 150).astype(np.uint8)
Image.fromarray(out).save(OUT / "night/figure.png", optimize=True)
