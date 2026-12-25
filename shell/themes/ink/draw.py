#!/usr/bin/env python3
"""Draws the pictures of the ink theme.

    ./draw.py                                  the art in art/, which has no figure in it
    ./draw.py figure DESK.png LOCK.png FOLDER  the pictures with a figure: her.png, her-21.png, her-dusk.png, her-day.png
                                               and lock.png. DESK and LOCK are one-bit pictures of 640x360.

What the desktop draws itself is left out: the eyes, the spirals, the holes and the red hair. Their places stay free.
Needs numpy and Pillow. The layout numbers here must match Desktop.qml, Lock.qml and Launcher.qml."""
import sys, os, math
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
W, H, SS, G = 2560, 1440, 2, 4          # screen, supersampling, field grid cell
GW, GH = W // G, H // G
PAPER, INK, RED, SICK = (232, 230, 223), (11, 11, 11), (214, 31, 44), (198, 255, 0)
YY, XX = np.mgrid[0:GH, 0:GW].astype(np.float32)
XX = (XX + .5) * G
YY = (YY + .5) * G


# ---------- small tools ----------
def sstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def noise(scale, seed, octaves=4, sx=1.0):
    """Value noise on the field grid, 0..1. sx stretches it sideways."""
    r = np.random.default_rng(seed)
    out = np.zeros((GH, GW), np.float32)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        s = scale / G / 2 ** o
        g = r.random((int(GH / s) + 3, int(GW / (s * sx)) + 3)).astype(np.float32)
        im = Image.fromarray(g).resize((int(g.shape[1] * s * sx) + 1, int(g.shape[0] * s) + 1), Image.BICUBIC)
        out += amp * np.asarray(im)[:GH, :GW]
        tot += amp
        amp *= .5
    return out / tot


def sd_box(x0, y0, x1, y1, r=0):
    cx, cy, hx, hy = (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2 - r, (y1 - y0) / 2 - r
    dx, dy = np.abs(XX - cx) - hx, np.abs(YY - cy) - hy
    return np.hypot(np.maximum(dx, 0), np.maximum(dy, 0)) + np.minimum(np.maximum(dx, dy), 0) - r


def sd_lens(cx, cy, hw, hh, p=1.0):
    """A tall eye-shaped slit. Not a true distance, close enough near the sides."""
    t = np.clip(1 - ((YY - cy) / hh) ** 2, 0, 1) ** p
    return np.maximum(np.abs(XX - cx) - hw * t, np.abs(YY - cy) - hh)


def up(f, size=(W * SS, H * SS)):
    return np.asarray(Image.fromarray(np.ascontiguousarray(f, np.float32)).resize(size, Image.BICUBIC))


def at(f, P):
    """Sample a grid field at points P[..., 2] (screen px), nearest cell."""
    i = np.clip((P[..., 1] / G).astype(int), 0, GH - 1)
    j = np.clip((P[..., 0] / G).astype(int), 0, GW - 1)
    return f[i, j]


def bil(f, p):
    x = np.clip(p[:, 0] / G - .5, 0, GW - 1.001)
    y = np.clip(p[:, 1] / G - .5, 0, GH - 1.001)
    j, i = x.astype(int), y.astype(int)
    a, b = x - j, y - i
    return f[i, j] * (1 - a) * (1 - b) + f[i, j + 1] * a * (1 - b) + f[i + 1, j] * (1 - a) * b + f[i + 1, j + 1] * a * b


def flow(vx, vy, obstacles, whorls=()):
    """Bend a direction field around obstacles: (distance field, reach px, strength). Whorls: (x, y, radius, spin)."""
    vx, vy = vx.copy(), vy.copy()
    for (wx, wy, rad, spin) in whorls:
        dx, dy = XX - wx, YY - wy
        r = np.hypot(dx, dy) + 1e-3
        k = np.exp(-(r / rad) ** 2) * 3.0
        vx += k * (-dy / r * spin - dx / r * .22)
        vy += k * (dx / r * spin - dy / r * .22)
    for d, reach, s in obstacles:
        ny, nx = np.gradient(d)
        n = np.hypot(nx, ny) + 1e-6
        nx, ny = nx / n, ny / n
        a = s * (1 - sstep(0, reach, d))
        vn = vx * nx + vy * ny
        vx += -a * vn * nx + a * .12 * nx
        vy += -a * vn * ny + a * .12 * ny
    n = np.hypot(vx, vy) + 1e-6
    return vx / n, vy / n


def hush(d):
    """How much to thin the strands near text (d: distance field of the text boxes). None cross the text itself."""
    return sstep(80, 0, d) * .8 + sstep(10, -2, d) * 3


def trace(seeds, vx, vy, steps, h=7.0):
    """Follow the field both ways from each seed. Returns P[N, 2*steps-1, 2]."""
    out = []
    for sgn in (-1, 1):
        p = seeds.astype(np.float32).copy()
        P = np.empty((len(p), steps, 2), np.float32)
        for t in range(steps):
            P[:, t] = p
            u, v = bil(vx, p), bil(vy, p)
            q = p + .5 * h * sgn * np.stack([u, v], 1)
            p = p + h * sgn * np.stack([bil(vx, q), bil(vy, q)], 1)
        out.append(P)
    return np.concatenate([out[0][:, :0:-1], out[1]], 1)


def bundles(rng, spacing, per, spread, box=(0, 0, W, H)):
    """Jittered grid of bundle seeds; each bundle is `per` strands side by side, like combed hair."""
    xs = np.arange(box[0], box[2], spacing)
    ys = np.arange(box[1], box[3], spacing)
    c = np.stack(np.meshgrid(xs, ys), -1).reshape(-1, 2) + rng.random((len(xs) * len(ys), 2)) * spacing
    seeds = np.repeat(c, per, 0) + rng.normal(0, spread, (len(c) * per, 2))
    bid = np.repeat(np.arange(len(c)), per)
    return seeds.astype(np.float32), bid


def draw_runs(d, P, vis, fill, width, minlen=16):
    for pts, v in zip(P, vis):
        idx = np.flatnonzero(np.diff(np.concatenate([[0], v.view(np.int8), [0]])))
        for a, b in zip(idx[::2], idx[1::2]):
            if b - a >= minlen:
                d.line([(x * SS, y * SS) for x, y in pts[a:b]], fill=fill, width=width, joint='curve')


def lock_poly(pts, wmax, taper=None):
    """A tapered lock of hair around a traced centre line."""
    t = np.linspace(0, 1, len(pts))
    w = wmax * (np.sin(np.pi * t) ** .7 if taper is None else taper)
    dxy = np.gradient(pts, axis=0)
    n = np.stack([-dxy[:, 1], dxy[:, 0]], 1)
    n /= (np.hypot(n[:, 0], n[:, 1])[:, None] + 1e-6)
    a, b = pts + n * w[:, None], pts - n * w[:, None]
    return [(x * SS, y * SS) for x, y in np.concatenate([a, b[::-1]])]


def spiral(cx, cy, r0, r1, turns, n=None, phase=0.0, wob=0.0, rng=None):
    n = n or int(60 * turns) + 8
    t = np.linspace(0, 1, n)
    r = r0 + (r1 - r0) * t
    if wob and rng is not None:
        r = r * (1 + wob * np.cumsum(rng.normal(0, 1, n)) / math.sqrt(n))
    a = phase + t * turns * 2 * math.pi
    return np.stack([cx + r * np.cos(a), cy + r * np.sin(a)], 1)


def pline(d, pts, fill, width):
    d.line([(x * SS, y * SS) for x, y in pts], fill=fill, width=width, joint='curve')



# ---------- the eye ----------
def eye(ink, cx, cy, w, opened=1.0, gaze=(0, 0), tilt=0.0, seed=0, tint=None, closed=False, iris=.62, bags=True):
    """A staring eye cut into the black. ink: L image at SS scale, 255 = ink. tint: L layer that gets the iris disc."""
    r = np.random.default_rng(seed)
    pad = int(w * .95 * SS)
    ox, oy = int(cx * SS) - pad, int(cy * SS) - pad
    size = (2 * pad, 2 * pad)
    ca, sa = math.cos(tilt), math.sin(tilt)

    def tr(x, y):   # eye space (px, origin at the eye centre) to patch px
        return ((x * ca - y * sa) * SS + pad, (x * sa + y * ca) * SS + pad)

    t = np.linspace(0, 1, 56)
    xs = (t - .5) * w
    hu, hl = .31 * w * opened, .16 * w * opened
    upy = -hu * np.sin(np.pi * t) ** .72 * (1 + .22 * (t - .5)) - .035 * w * (t - .5)
    loy = hl * np.sin(np.pi * t) ** .95 - .035 * w * (t - .5)
    patch = ink.crop((ox, oy, ox + size[0], oy + size[1]))
    d = ImageDraw.Draw(patch)
    lw = max(2, int(w * .016 * SS))
    if closed:
        arc = [tr(x, .05 * w * math.sin(math.pi * tt)) for x, tt in zip(xs, t)]
        d.line(arc, fill=0, width=lw + 1, joint='curve')
        for tt in np.linspace(.12, .88, 9):
            x = (tt - .5) * w
            y = .05 * w * math.sin(math.pi * tt)
            d.line([tr(x, y), tr(x + (tt - .5) * .10 * w, y + w * (.07 + .03 * r.random()))], fill=0, width=max(2, lw - 1))
        ink.paste(patch, (ox, oy))
        return
    almond = [tr(x, y) for x, y in zip(xs, upy)] + [tr(x, y) for x, y in zip(xs[::-1], loy[::-1])]
    mask = Image.new('L', size, 0)
    ImageDraw.Draw(mask).polygon(almond, fill=255)
    inner = Image.new('L', size, 0)
    di = ImageDraw.Draw(inner)
    ir = (hu + hl) * .5 * iris
    icx, icy = gaze[0] * w, (hl - hu) * .42 + gaze[1] * w

    def ell(dr, x, y, rad, **kw):
        a, b = tr(x, y)
        dr.ellipse((a - rad * SS, b - rad * SS, a + rad * SS, b + rad * SS), **kw)

    for k in range(r.integers(3, 6) * 2):      # thin veins from the corners
        side = -1 if k % 2 else 1
        p = np.array([side * w * (.46 - .05 * r.random()), (r.random() - .5) * hl * .7])
        pts = [tr(*p)]
        for _ in range(int(5 + 6 * r.random())):
            p = p + np.array([-side * w * .028, (r.random() - .5) * w * .03])
            pts.append(tr(*p))
        di.line(pts, fill=255, width=max(1, SS - 1))
    ell(di, icx, icy, ir, fill=0, outline=255, width=max(2, int(ir * .13 * SS)))
    nl = int(26 + ir * 1.1)
    for k in range(nl):                        # the iris: fine lines pulled towards the pupil
        a = 2 * math.pi * (k + r.random() * .6) / nl
        r1, r2 = ir * (.40 + .12 * r.random()), ir * (.74 + .22 * r.random())
        di.line([tr(icx + r1 * math.cos(a), icy + r1 * math.sin(a)), tr(icx + r2 * math.cos(a), icy + r2 * math.sin(a))],
                fill=255, width=max(1, int(ir * .035 * SS)))
    shade = Image.new('L', size, 0)            # shadow of the lid over the top of the iris
    ds = ImageDraw.Draw(shade)
    ell(ds, icx, icy, ir, fill=255)
    cut = [tr(-w, icy - ir * .42), tr(w, icy - ir * .42), tr(w, icy + 2 * ir), tr(-w, icy + 2 * ir)]
    ds.polygon(cut, fill=0)
    inner = Image.fromarray(np.maximum(np.asarray(inner), np.asarray(shade)))
    di = ImageDraw.Draw(inner)
    ell(di, icx, icy, ir * .34, fill=255)
    ell(di, icx - ir * .34, icy - ir * .30, ir * .17, fill=0)
    patch.paste(inner, (0, 0), mask)
    if tint is not None:
        tp = tint.crop((ox, oy, ox + size[0], oy + size[1]))
        disc = Image.new('L', size, 0)
        ell(ImageDraw.Draw(disc), icx, icy, ir * .93, fill=255)
        tp.paste(disc, (0, 0), mask)
        tint.paste(tp, (ox, oy))
    d = ImageDraw.Draw(patch)
    # the lid above, drawn as light on the black: a fold, lashes, tired lines below
    fold = [tr(x, y - w * (.055 + .05 * math.sin(math.pi * tt))) for x, y, tt in zip(xs, upy, t)]
    d.line(fold[4:-3], fill=0, width=lw, joint='curve')
    for tt in np.linspace(.08, .97, int(10 + w / 14)):
        i = int(tt * 55)
        x, y = xs[i], upy[i]
        L = w * (.035 + .05 * tt + .03 * r.random())
        ang = -math.pi / 2 + (tt - .45) * 1.5
        d.line([tr(x, y), tr(x + L * math.cos(ang), y + L * math.sin(ang))], fill=0, width=max(2, lw - 1))
    if bags:
        for k in range(3):
            off = w * (.045 + .04 * k)
            a, b = 10 + 5 * k, 46 - 6 * k
            d.line([tr(x, y + off) for x, y in zip(xs[a:b], loy[a:b])], fill=0, width=max(2, lw - 1 - (k > 0)), joint='curve')
    ink.paste(patch, (ox, oy))


def scale2x(p):
    """The Scale2x rule: doubles one-bit pixel art and joins its diagonal steps."""
    q = np.pad(p, 1, mode='edge')
    a, b, c, d = q[:-2, 1:-1], q[1:-1, 2:], q[1:-1, :-2], q[2:, 1:-1]
    out = np.repeat(np.repeat(p, 2, 0), 2, 1)
    out[0::2, 0::2] = np.where((c == a) & (c != d) & (a != b), a, p)
    out[0::2, 1::2] = np.where((a == b) & (a != c) & (b != d), b, p)
    out[1::2, 0::2] = np.where((d == c) & (d != b) & (c != a), c, p)
    out[1::2, 1::2] = np.where((b == d) & (b != a) & (d != c), d, p)
    return out


def smooth(bits, blur=1.3, gain=3.5):
    """Turn 4 px one-bit pixels into soft-edged ink: Scale2x twice, blur, pull the contrast back."""
    im = Image.fromarray((scale2x(scale2x(bits)) * 255).astype(np.uint8))
    v = np.asarray(im.filter(ImageFilter.GaussianBlur(blur)), np.float32) / 255
    return np.clip((v - .5) * gain + .5, 0, 1)


def open2(b):
    """Keep only shapes at least 2 px wide."""
    e = b[:-1, :-1] & b[1:, :-1] & b[:-1, 1:] & b[1:, 1:]
    o = np.zeros_like(b)
    o[:-1, :-1] |= e; o[1:, :-1] |= e; o[:-1, 1:] |= e; o[1:, 1:] |= e
    return o


def chains(mask):
    """The one-pixel lines of a mask as ordered pixel chains (8-connected), walked from the line ends."""
    pts = set(zip(*(int_ for int_ in map(lambda a: a.tolist(), np.nonzero(mask)))))
    nb = lambda p: [(p[0] + a, p[1] + b) for a in (-1, 0, 1) for b in (-1, 0, 1) if (a or b) and (p[0] + a, p[1] + b) in pts]
    out = []
    for start in sorted(pts, key=lambda p: len(nb(p))):
        if start not in pts:
            continue
        pts.discard(start)
        ch = [start]
        for _ in (0, 1):                                                       # walk one way, turn round, walk the other
            p, prev = ch[-1], (ch[-2] if len(ch) > 1 else None)
            while True:
                n = nb(p)
                if not n:
                    break
                if prev is None:
                    n.sort(key=lambda q: abs(q[0] - p[0]) + abs(q[1] - p[1]))
                else:                                                          # keep going as straight as possible
                    n.sort(key=lambda q: -((q[0] - p[0]) * (p[0] - prev[0]) + (q[1] - p[1]) * (p[1] - prev[1])))
                q = n[0]
                pts.discard(q)
                ch.append(q)
                prev, p = p, q
            ch.reverse()
        out.append(ch)
    return out


def shifts(b):
    """The eight neighbours of every pixel, clockwise from the one above."""
    p = np.pad(b, 1)
    return [p[:-2, 1:-1], p[:-2, 2:], p[1:-1, 2:], p[2:, 2:], p[2:, 1:-1], p[2:, :-2], p[1:-1, :-2], p[:-2, :-2]]


def near(b):
    return b | np.logical_or.reduce(shifts(b))


def open3(b):
    """Keep only shapes at least 3 px wide."""
    return near(b & np.logical_and.reduce(shifts(b)))


def skeleton(m):
    """Zhang-Suen thinning: every stroke down to its one-pixel centre line."""
    m = m.copy()
    while True:
        changed = False
        for step in (0, 1):
            n = shifts(m)
            count = sum(v.astype(np.int8) for v in n)
            turns = sum((~a & b).astype(np.int8) for a, b in zip(n, n[1:] + n[:1]))
            p2, p4, p6, p8 = n[0], n[2], n[4], n[6]
            ok = (~(p2 & p4 & p6) & ~(p4 & p6 & p8)) if step == 0 else (~(p2 & p4 & p8) & ~(p2 & p6 & p8))
            rm = m & (count >= 2) & (count <= 6) & (turns == 1) & ok
            if rm.any():
                m &= ~rm
                changed = True
        if not changed:
            return m


def strokes(mask, width, join=None):
    """Draw the one-pixel lines of a source mask again as round pen lines of `width` screen px. Line ends that touch
    the `join` mask reach one pixel into it, so strokes stay attached to the shapes they grow from. Returns 0..1."""
    im = Image.new('L', (mask.shape[1] * G * SS, mask.shape[0] * G * SS), 0)
    d = ImageDraw.Draw(im)
    w = max(1, round(width * SS))
    hh, ww = mask.shape
    for ch in chains(mask):
        if join is not None:
            for end in (0, -1):
                p = ch[end]
                for a, b in ((-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (-1, 1), (1, -1), (1, 1)):
                    q = (p[0] + a, p[1] + b)
                    if 0 <= q[0] < hh and 0 <= q[1] < ww and join[q]:
                        ch.insert(0, q) if end == 0 else ch.append(q)
                        break
        p = (np.array(ch, np.float32)[:, ::-1] + .5) * G * SS                  # x, y at SS scale
        if len(p) < 3:
            for x, y in p:
                d.ellipse((x - w * .6, y - w * .6, x + w * .6, y + w * .6), fill=255)
            if len(p) == 2:
                d.line([tuple(v) for v in p], fill=255, width=w)
            continue
        q = np.pad(p, ((2, 2), (0, 0)), mode='edge')
        p = (q[:-4] + 2 * q[1:-3] + 3 * q[2:-2] + 2 * q[3:-1] + q[4:]) / 9     # take the pixel steps out
        d.line([tuple(v) for v in p], fill=255, width=w, joint='curve')
        for x, y in (p[0], p[-1]):
            d.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=255)
    return np.asarray(im.resize((mask.shape[1] * G, mask.shape[0] * G), Image.LANCZOS), np.float32) / 255


def fine(bits, width=2.6, keep=None):
    """The figure at the line weight of the hair. Shapes at least 3 source pixels wide keep their form. Every thinner
    light stroke (4 to 8 px on screen) is traced along its centre and drawn again as a smooth pen line. Inside `keep`
    (her face) nothing is redrawn."""
    area = open3(bits)
    if keep is not None:
        area |= bits & keep
    return np.maximum(smooth(area, blur=1.4), strokes(skeleton(bits & ~area), width, area))


def hatch(tone, seed=3, solid=None):
    """Tone (1 = dark, screen size) as pen hatching: one direction, then crossed, then solid."""
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    wob = np.asarray(Image.fromarray(noise(160, seed)).resize((W, H), Image.BICUBIC)) * 26
    tri = lambda u, p: np.abs(2 * ((u / p) % 1) - 1)
    a = np.clip((tone * 1.25 - tri((x + y) * .7071 + wob, 9.0)) * 4 + .5, 0, 1) * (tone > .08)
    b = np.clip(((tone - .5) * 2.2 - tri((x - y) * .7071 + wob, 9.0)) * 4 + .5, 0, 1)
    out = np.maximum(a, b)
    return out if solid is None else np.maximum(out, np.clip((tone - solid) * 14, 0, 1))


def grow(mask, px):
    im = Image.fromarray((mask * 255).astype(np.uint8))
    for _ in range(px // 2):
        im = im.filter(ImageFilter.MaxFilter(5))
    return np.asarray(im) > 128


def soft_d(mask, blur=10):
    """A rough distance field from a mask on the grid: -20 inside, 60 far outside."""
    v = np.asarray(Image.fromarray((mask * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(blur)), np.float32) / 255
    return 60 - 80 * v


def hair(rng, vx, vy, mass_g, show_dark, show_light, keep_out, spacing=42, per=4, spread=11.0, steps=80):
    """Strands over the whole screen. Returns a strand layer (L, SS): light lines on the black, dark lines on paper.
    mass_g: grid field, >0 on the black. show_dark / show_light: grid fields, strand shows where field + jitter > 0."""
    seeds, bid = bundles(rng, spacing, per, spread)
    P = trace(seeds, vx, vy, steps)
    jb = rng.normal(0, 1, bid.max() + 1)[bid][:, None] * .6 + rng.normal(0, 1, (len(P), 1)) * .5
    on_mass = at(mass_g, P) > 0
    vis = np.where(on_mass, at(show_dark, P) + jb * .11 > 0, at(show_light, P) + jb * 16 > 0) & ~(at(keep_out, P) > .5)
    st = Image.new('L', (W * SS, H * SS), 0)
    d = ImageDraw.Draw(st)
    thick = rng.random(len(P)) < .3
    draw_runs(d, P[~thick], vis[~thick], 255, 2)
    draw_runs(d, P[thick], vis[thick], 255, 4)
    return st


def fringe(rng, mass, vx, vy, edge_d, n, lo=-34, hi=18, wmax=(5, 17), steps=(10, 34), fill=255, keep=None, clear=22):
    """Tapered locks along an edge of the black, so that it reads as hair and not as a cut-out."""
    cand = np.argwhere((edge_d > lo) & (edge_d < hi))
    pick = cand[rng.integers(0, len(cand), n)]
    seeds = np.stack([(pick[:, 1] + rng.random(n)) * G, (pick[:, 0] + rng.random(n)) * G], 1).astype(np.float32)
    P = trace(seeds, vx, vy, steps[1])
    d = ImageDraw.Draw(mass)
    mid = P.shape[1] // 2
    for pts in P:
        k = rng.integers(steps[0], steps[1])
        if keep is not None and at(keep, pts[mid - k:mid + k]).min() < clear:
            continue
        d.polygon(lock_poly(pts[mid - k:mid + k], rng.uniform(*wmax)), fill=fill)


# ---------- scene 1: the desktop ----------
def crossing(d, rng, x0, y0, x1, y1, n, spread=15):
    """Locks that fall across the paper from the left: thick at the root, a hair at the tip. Then loose hairs."""
    t = np.linspace(0, 1, 70)
    for i in range(n + 14):
        off = float(np.clip(rng.normal(0, spread), -1.7 * spread, 1.7 * spread)) * (1 if i < n else 1.5)
        x = x0 + (x1 - x0) * t * (rng.uniform(.55, 1.0) if i < n else 1)
        y = y0 + (y1 - y0) * t + off * (.35 + .65 * np.sin(np.pi * t)) + rng.uniform(-8, 8) * np.sin(2 * np.pi * t)
        pts = np.stack([x, y], 1)
        if i < n:
            d.polygon(lock_poly(pts, rng.uniform(3, 8), taper=(1 - t) ** .7 * .9 + .1 * np.sin(np.pi * t)), fill=255)
        else:
            pline(d, pts, 255, 2 if i % 2 else 3)



# ---------- saving ----------
def grey(ink):
    """Ink on paper in 16 steps. ink: 0..1, screen size."""
    im = Image.fromarray(np.clip(np.rint(ink * 15), 0, 15).astype(np.uint8), 'P')
    im.putpalette([round(p + (i - p) * k / 15) for k in range(16) for p, i in zip(PAPER, INK)])
    return im


def small(im):
    """A picture with holes, in 64 colours."""
    return im.quantize(64, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE)


def down(im):
    return im.resize((im.width // SS, im.height // SS), Image.LANCZOS)


def flat(ink, alpha):
    """Ink and paper with holes. Both 0..1."""
    rgb = np.array(PAPER, np.float32) * (1 - ink[..., None]) + np.array(INK, np.float32) * ink[..., None]
    return Image.fromarray(np.dstack([rgb, np.clip(alpha, 0, 1) * 255]).round().astype(np.uint8), 'RGBA')


def ones(im):
    return np.asarray(im, np.float32) / 255


# ---------- the desktop ----------
EYES = [(132, 150 + 82 * i) for i in range(9)]                                 # workspaces 1..9
STRIP = [(2084, 64, 2464, 606), (2084, 736, 2464, 940), (2084, 1066, 2464, 1410)]
# the eyes in the hair: x, y, width
WILD = [(1500, 600, 330), (1845, 965, 150), (486, 172, 170), (1675, 1285, 120), (1915, 395, 76), (150, 1345, 128), (1880, 1420, 64)]
WILD_DAY = [(1410, 640, 250), (150, 1345, 128)]


def desk(stage, art=None, veil=False):
    """dusk: half of the screen is paper. 21: the paper is a strip. night: and the hair curls. day: the page is paper.
    veil: only the hair at both edges, to lay over any other wallpaper."""
    rng = np.random.default_rng(23)
    day, dusk = stage == 'day', stage == 'dusk'
    figure, light = np.zeros((GH, GW), bool), None
    if art is not None:
        SHIFT = 240                                # the figure sits left of centre
        body = Image.new('L', (GW, GH), 0)         # her head and body, in source pixels
        ImageDraw.Draw(body).polygon([(x * .32, y * .32) for x, y in [(690, 0), (1235, 0), (1280, 200), (1300, 330), (1160, 470), (1160, 1125),
                                                                      (700, 1125), (700, 480), (640, 300)]], fill=255)
        body = np.asarray(body) > 128
        shift = lambda a, n: np.pad(a, ((0, 0), (0, n)))[:, n:]
        light = shift(fine(art, keep=body), SHIFT)
        figure = grow(shift(art, SHIFT // G), 10) | shift(body, SHIFT // G)
    fig_d = soft_d(figure)

    labels = [sd_box(150, y - 17, 330, y + 17, 12) - 14 for x, y in EYES]
    wob = (noise(300, 5) - .5) * 64
    wild = [] if stage in ('dusk', '21') else [WILD_DAY[1]] if day and art is None else WILD_DAY if day else WILD if art is not None else []
    whorls = [(1500, 1180, 90, 1)] if day else [(1930, 1225, 120, 1), (1770, 150, 95, -1)] if stage == 'night' else []
    if day or dusk:                                # her own hair, and what hangs at the left edge
        blob = np.minimum((np.hypot((XX - 990) / 660, (YY - 770) / 790) - 1) * 660, XX - (205 if day else 990))
        paper_d = -(blob + wob)
    else:
        neck = sum(np.exp(-((YY - y) / 50) ** 2) for y in (671, 1003)) * 46    # between the blocks the hair closes in
        paper_d = np.maximum(1994 + neck - XX, XX - 2522 + neck * .8) + wob
    content = np.minimum.reduce([sd_box(x0 - 14, y0 - 12, x1 + 14, y1 + 12, 8) for x0, y0, x1, y1 in STRIP])
    content = np.minimum(content, np.abs(XX - 2056) - 24)                      # the red hair keeps its room
    if day:
        content = np.minimum.reduce([content] + labels)                        # there the labels stand on paper
    # the strands go round every eye; the sprite of an eye brings its own black
    wild_d = np.minimum.reduce([np.hypot(XX - x, (YY - y) * 1.6) - w * .56 for x, y, w in wild]) if wild else np.full((GH, GW), 9e3, np.float32)
    work_d = np.minimum.reduce([np.hypot(XX - x, (YY - y) * 1.5) - 46 for x, y in EYES] + labels)
    giant = art is None and not veil               # without a figure one eye looks out of the hair instead
    big_d = np.hypot(XX - 900, (YY - 660) * 1.55) - 470 if giant else np.full((GH, GW), 9e3, np.float32)
    room_d = np.minimum(work_d, big_d)
    eye_d = np.minimum(room_d, wild_d)

    # hair direction: down, pushed outwards from her head, with slow wander
    n1, n2 = noise(520, 1) - .5, noise(520, 2) - .5
    hx, hy = XX - 990, YY - 330
    hr = np.hypot(hx, hy) + 1
    k = 420 / (hr + 420)
    vx, vy = flow(k * hx / hr * 1.15 + n1 * 1.1, 1 + k * hy / hr * .5 + n2 * .5,
                  [(paper_d, 120, .7), (content, 60, 1.0), (eye_d, 60, 1.0), (fig_d, 70, .8)], whorls=whorls)

    mass = Image.fromarray(((up(paper_d) > 0) * 255).astype(np.uint8))
    fringe(rng, mass, vx, vy, paper_d, 1500 if day or dusk else 620, lo=-40, hi=14, wmax=(4, 15), steps=(12, 40), keep=content)
    fringe(rng, mass, vx, vy, paper_d, 220, lo=4, hi=46, wmax=(2, 6), steps=(14, 40), fill=0)   # paper slivers in the black

    sheen = noise(330, 9, sx=2.6)
    side = sstep(700, 60, XX) * .05 + sstep(1500, 2000, XX) * .05              # a little more at the edges
    edge = np.exp(-np.maximum(paper_d, 0) / 46) * .5 + np.exp(-np.maximum(eye_d, 0) / 30) * .45
    whorl = sum(np.exp(-(np.hypot(XX - x, YY - y) / (r * 1.25)) ** 2) for x, y, r, _ in whorls) if whorls else 0
    show_dark = (sheen - (.56 if giant else .615) + side) * 1.4 + edge + whorl * .5 - sstep(40, 0, room_d) * 3
    show_light = paper_d + (56 if day or dusk else 34) - sstep(8, -4, content) * 999
    st = hair(rng, vx, vy, paper_d, show_dark, show_light, figure.astype(np.float32))
    m, s = ones(mass), ones(st)
    ink = Image.fromarray(((m + s - 2 * m * s) * 255).astype(np.uint8))
    if giant:
        eye(ink, 900, 660, 820, opened=1.12, tilt=-.06, seed=9, iris=.56)
        d = ImageDraw.Draw(ink)
        sd = np.stack([900 + rng.uniform(-370, 370, 13), np.full(13, 500.0)], 1).astype(np.float32)
        for pts in trace(sd, vx, vy, 74):
            pline(d, pts, 255, 5)
    out = ones(down(ink))
    if veil:
        cur_d = np.minimum(XX - 350, 1900 - XX) + (noise(260, 8) - .5) * 70
        cur = Image.fromarray(((up(cur_d) < 0) * 255).astype(np.uint8))
        fringe(rng, cur, vx, vy, cur_d, 700, lo=-14, hi=60, wmax=(4, 16), steps=(16, 60))
        return small(flat(out, ones(down(cur))))
    return grey(out if light is None else out * (1 - light))


def crossing_lock(x0, y0, x1, y1, n, box):
    """A lock of hair that falls across the paper, cut to its box."""
    ink = Image.new('L', (W * SS, H * SS), 0)
    crossing(ImageDraw.Draw(ink), np.random.default_rng(n), x0, y0, x1, y1, n)
    a = down(ink).crop(box)
    im = Image.new('RGBA', a.size, INK + (0,))
    im.putalpha(a)
    return small(im)


# ---------- the eyes, in layers: the ball, the iris that moves on it, and the lid with a hole ----------
def eye_layers(w, seed, name, strands=0, black=None):
    """black: how far the black round the eye goes: sideways, up, down. All in widths of the eye."""
    pad = int(w * .95)
    size = (2 * pad * SS, 2 * pad * SS)
    opened = 1.12
    out = {}
    hu, hl = .31 * w * opened, .16 * w * opened
    ir = (hu + hl) * .5 * .56
    # The ball is paper with veins, larger than the hole.
    ink = Image.new('L', size, 255)
    eye(ink, pad, pad, w, opened=opened, seed=seed, iris=.02)
    solid = Image.new('L', size, 0)
    ImageDraw.Draw(solid).ellipse((pad * SS - w * SS * .54, pad * SS - w * SS * .4, pad * SS + w * SS * .54, pad * SS + w * SS * .26), fill=255)
    d = ImageDraw.Draw(ink)
    d.ellipse([v * SS for v in (pad - ir * .5, pad - .07 * w - ir * .5, pad + ir * .5, pad - .07 * w + ir * .5)], fill=0)    # no pupil here
    out['ball'] = flat(ones(down(ink)), ones(down(solid)))
    # The iris, seen through a hole as large as itself.
    n = int(ir * 2.3)
    for tint in (None, SICK):
        a = Image.new('L', (n * SS, n * SS), 0)
        c = n / 2
        d = ImageDraw.Draw(a)
        r = np.random.default_rng(seed + 1)
        ell = lambda dr, x, y, rad, **kw: dr.ellipse(((x - rad) * SS, (y - rad) * SS, (x + rad) * SS, (y + rad) * SS), **kw)
        ell(d, c, c, ir, fill=0, outline=255, width=max(2, int(ir * .13 * SS)))
        for k in range(int(26 + ir * 1.1)):
            t = 2 * math.pi * (k + r.random() * .6) / int(26 + ir * 1.1)
            r1, r2 = ir * (.40 + .12 * r.random()), ir * (.74 + .22 * r.random())
            d.line([((c + q * math.cos(t)) * SS, (c + q * math.sin(t)) * SS) for q in (r1, r2)], fill=255, width=max(1, int(ir * .035 * SS)))
        d.chord([(c - ir) * SS, (c - ir) * SS, (c + ir) * SS, (c + ir) * SS], 205, 335, fill=255)             # the shadow of the lid
        ell(d, c, c, ir * .34, fill=255)
        ell(d, c - ir * .34, c - ir * .30, ir * .17, fill=0)
        disc = Image.new('L', a.size, 0)
        ell(ImageDraw.Draw(disc), c, c, ir, fill=255)
        im = flat(ones(down(a)), ones(down(disc)))
        if tint:
            v = ones(down(a))[..., None]
            im = Image.fromarray(np.dstack([np.array(SICK) * (1 - v) + np.array(INK) * v, ones(down(disc)) * 255]).round().astype(np.uint8), 'RGBA')
        out['iris' + ('-sick' if tint else '')] = im
    # The lids: black with a ragged rim, and the hole. half and shut are the frames of a blink.
    rng = np.random.default_rng(seed + 2)
    t = np.linspace(0, 2 * math.pi, 240, endpoint=False)
    rim = 1 + .03 * np.sin(5 * t + 1) + .02 * np.sin(11 * t) + .008 * np.convolve(rng.normal(0, 2, 240), [.25, .5, .25], 'same')
    halo = Image.new('L', size, 0)
    if black:
        rim = 1 + (rim - 1) * .4
    wide, high, low = black or (.66, .45, .45)
    ImageDraw.Draw(halo).polygon([((pad + wide * w * math.cos(a) * q) * SS, (pad + (low - high) / 2 * w + (low + high) / 2 * w * math.sin(a) * q) * SS) for a, q in zip(t, rim)], fill=255)
    hairs = [np.stack([pad + x + .10 * w * np.sin(np.linspace(0, 2.4, 40) + p) + np.linspace(0, .16 * w * (1 if p > 1 else -1), 40),
                       np.linspace(pad - w * .34, pad + w * .27, 40)], 1) for x, p in zip(rng.uniform(-w * .4, w * .4, strands), rng.uniform(0, 2, strands))]
    for lid, op in (('open', opened), ('half', .5), ('shut', 0)):
        ink = Image.new('L', size, 255)
        eye(ink, pad, pad, w, opened=op or 1, seed=seed, closed=not op, iris=.02)
        hole = Image.new('L', size, 0)
        if op:
            q = np.linspace(0, 1, 56)
            xs = (q - .5) * w
            upy = -.31 * w * op * np.sin(np.pi * q) ** .72 * (1 + .22 * (q - .5)) - .035 * w * (q - .5)
            loy = .16 * w * op * np.sin(np.pi * q) ** .95 - .035 * w * (q - .5)
            ImageDraw.Draw(hole).polygon([((x + pad) * SS, (y + pad) * SS) for x, y in [*zip(xs, upy), *zip(xs[::-1], loy[::-1])]], fill=255)
        dh, di = ImageDraw.Draw(hole), ImageDraw.Draw(ink)
        for pts in hairs:
            pline(dh, pts, 0, max(2, round(w * .009)))
            pline(di, pts, 255, max(2, round(w * .009)))
        out['lid-' + lid] = flat(ones(down(ink)), ones(down(ImageChops.subtract(halo, hole))))
    for part, im in out.items():
        yield f'{name}-{part}', im


def flat_eye(w, seed, closed=False, tint=None, opened=.8, gaze=(0, 0)):
    """A small eye in one piece: a workspace, or one character of a password."""
    pad = int(w * .95)
    size = (2 * pad * SS, 2 * pad * SS)
    ink, disc = Image.new('L', size, 255), Image.new('L', size, 0)
    eye(ink, pad, pad, w, closed=closed, opened=opened, seed=seed, gaze=gaze, bags=False, tint=disc if tint else None, iris=.62)
    a = 1 - ones(down(ink))                        # everything light: it lies on black
    if not tint:
        return Image.fromarray(np.dstack([np.full(a.shape + (3,), PAPER, np.uint8), (a * 255).round().astype(np.uint8)]), 'RGBA')
    t = ones(down(disc))[..., None]
    return Image.fromarray(np.dstack([np.array(PAPER) * (1 - t) + np.array(tint) * t, a * 255]).round().astype(np.uint8), 'RGBA')


# ---------- the hair behind a row of windows in the switcher ----------
def curtain():
    rng = np.random.default_rng(31)
    vx, vy = flow((noise(600, 3) - .5) * .5, 1 + (noise(420, 4) - .5) * .25, [])
    sheen = noise(170, 9, sx=.3)                                               # long streaks down the hair
    band = np.maximum(300 - YY, YY - 640)                                      # < 0 where the hair is, and ragged above and below
    show = (sheen - .60) * .32 - sstep(-10, 40, band + (noise(60, 12, sx=.2) - .5) * 60) * 3
    st = hair(rng, vx, vy, np.ones((GH, GW), np.float32), show, show, np.zeros((GH, GW), np.float32), spacing=34, steps=90)
    return grey(1 - ones(down(st))).crop((0, 250, W, 690))


# ---------- the paper of the launcher ----------
def sheet():
    """A column of paper between two edges of hair, with nothing outside. Heavy locks sway down the left one. Cut to x 1400..2060."""
    rng = np.random.default_rng(29)
    wob = (noise(300, 15) - .5) * 50
    paper_d = np.maximum(1504 - XX, XX - 1996) + wob                           # < 0 on paper
    text = sd_box(1540, -50, 1960, 1500, 8)
    vx, vy = flow((noise(520, 1) - .5) * .7, 1 + (noise(520, 2) - .5) * .4, [(paper_d, 120, .7), (text, 60, 1.0)])
    mass = Image.fromarray(((up(paper_d) > 0) * 255).astype(np.uint8))
    fringe(rng, mass, vx, vy, paper_d, 700, lo=-40, hi=14, wmax=(4, 14), steps=(12, 40), keep=text)
    show_dark = (noise(330, 9) - .5) * 1.4 + np.exp(-np.maximum(paper_d, 0) / 40) * .6
    left = 1 - sstep(1560, 1600, XX)
    wx, wy = flow((noise(430, 5) - .5) * 2.6, 1 + (noise(300, 6) - .5) * .3, [(text, 70, 1.0)])
    fringe(rng, mass, wx, wy, np.where(XX < 1530, paper_d - 46, 999), 150, lo=-40, hi=46, wmax=(8, 28), steps=(26, 74), fill=0)
    fringe(rng, mass, wx, wy, np.where(XX < 1530, paper_d - 40, 999), 90, lo=-34, hi=40, wmax=(3, 9), steps=(20, 60), keep=text, clear=6)
    st = hair(rng, vx, vy, paper_d, show_dark - left * 9, paper_d + 30 - sstep(8, -4, text) * 999 - left * 999, np.zeros((GH, GW), np.float32))
    m, s = ones(mass), ones(st)
    out_d = np.maximum(1436 - XX, XX - 2024) + (noise(200, 17) - .5) * 40      # the outer edge, > 0 is nothing
    a = Image.fromarray(((up(out_d) < 0) * 255).astype(np.uint8))
    fringe(rng, a, vx, vy, out_d, 420, lo=-20, hi=16, wmax=(3, 10), steps=(14, 46), keep=None)
    ink = Image.fromarray(((m + s - 2 * m * s) * 255).astype(np.uint8))
    return small(flat(ones(down(ink)), ones(down(a))).crop((1400, 0, 2060, H)))


# ---------- the dashboard: her face from close by ----------
# What stands there, as in Dashboard.qml: x0, y0, x1, y1. No strand crosses these.
WORDS = [(100, 36, 2460, 356), (1062, 380, 1498, 830), (200, 872, 1010, 1050), (1580, 872, 2360, 1050), (64, 1060, 580, 1410), (632, 1060, 1988, 1410), (2040, 1060, 2496, 1410), (200, 1410, 2360, 1440)]
CURLS = [(60, 980, 80, 1), (2505, 520, 90, -1), (2470, 990, 60, 1), (60, 420, 70, -1)]


def close_up(day):
    """Her hair, parted above the middle. It falls on both sides of the eyes and between what is written."""
    rng = np.random.default_rng(61)
    text = np.minimum.reduce([sd_box(*b, 60) for b in WORDS])
    eye_d = np.minimum.reduce([np.hypot((XX - x) / 1.5, YY - 660) - 300 for x in (580, 1980)])
    side = np.tanh((XX - W / 2) / 420)
    vx, vy = flow(side * np.exp(-YY / 420) * 1.5 + (noise(420, 1) - .5) * .5, .55 + (noise(520, 2) - .5) * .3, [(text, 60, 1.0), (eye_d, 70, 1.0)],
                  whorls=[(x, y, r, spin) for x, y, r, spin in CURLS])
    ragged = (noise(46, 12) - .4) * 90                                          # no edge of a box shows
    curls = np.maximum.reduce([np.exp(-((XX - x) ** 2 + (YY - y) ** 2) / (1.1 * r) ** 2) for x, y, r, _ in CURLS])
    show = (noise(230, 9, sx=.45) - .54) * 1.2 + curls * .1 - sstep(330, 250, np.abs(XX - W / 2)) * (1 - curls) * .6 - sstep(60, 0, text - ragged) * 1.2 - sstep(6, -4, text) * 9 - sstep(40, 0, eye_d - ragged) * 9
    st = ones(down(hair(rng, vx, vy, np.ones((GH, GW), np.float32), show, show, np.zeros((GH, GW), np.float32), spacing=26, per=5, spread=8, steps=90)))
    ink = st if day else 1 - st
    return grey(np.hstack([ink[:, :240], ink[:, -240:]]))                       # both edges, side by side: nothing is between them


# ---------- the lock ----------
def reink(bits, rng_seed=3):
    """Redraw a dithered one-bit picture as ink: solid black and solid white stay, the dither becomes hatching."""
    dark = ~bits
    sb, sw = smooth(open2(dark)), smooth(open2(bits))
    tone = Image.fromarray((dark * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.7)).resize((W, H), Image.BICUBIC)
    return np.maximum(hatch(np.asarray(tone, np.float32) / 255, rng_seed), sb) * (1 - sw)                   # 1 = ink


def lock(art=None):
    rng = np.random.default_rng(57)
    eyes = [(860, 300, 250, -.12, 21), (700, 1180, 170, .14, 22), (1010, 120, 90, .3, 23), (120, 1330, 96, -.2, 24), (505, 205, 70, .2, 25)]
    wob = (noise(260, 5) - .5) * 60
    if art is None:                                                            # the hair covers all of it, and one eye takes her place
        eyes.append((1790, 720, 760, .05, 9))
        cur_d = np.full((GH, GW), -999.0, np.float32)
    else:
        art_ink = reink(art)
        cur_d = XX - (1190 - .34 * YY) + wob                                   # < 0 inside the curtain, which ends left of her arm
    part_d = sd_lens(262, 560, 104, 500, .5) + (noise(200, 6) - .5) * 30       # the parting that holds the time, < 0 on paper
    eye_d = np.minimum.reduce([np.hypot(XX - x, (YY - y) * 1.6) - w * .56 for x, y, w, _, _ in eyes])
    quiet = sd_box(478, 590, 960, 880, 40)
    n1, n2 = noise(520, 1) - .5, noise(520, 2) - .5
    vx, vy = flow(-.34 + n1 * .8, 1 + n2 * .3, [(part_d, 110, .9), (eye_d, 60, 1.0), (quiet, 90, .8)], whorls=[(380, 1240, 90, 1)])
    text = sd_box(205, 150, 320, 960, 6)
    mass = Image.fromarray(((up(part_d) > 0) * 255).astype(np.uint8))
    fringe(rng, mass, vx, vy, part_d, 380, lo=-34, hi=12, wmax=(3, 12), steps=(14, 46), keep=text)
    cur = Image.fromarray(((up(cur_d) < 0) * 255).astype(np.uint8))
    if art is not None:
        fringe(rng, cur, vx, vy, cur_d, 420, lo=-14, hi=50, wmax=(4, 16), steps=(16, 60))
    sheen = noise(330, 9, sx=2.6)
    edge = np.exp(-np.maximum(part_d, 0) / 46) * .5 + np.exp(-np.maximum(eye_d, 0) / 30) * .45 + np.exp(-np.abs(cur_d) / 60) * .25
    show_dark = (sheen - (.67 if art is not None else .62)) * 1.4 + edge * .8 - sstep(40, 0, eye_d) * 3 - hush(quiet)
    st = hair(rng, vx, vy, part_d, show_dark, part_d + 30 - sstep(8, -4, text) * 999, (cur_d > 70).astype(np.float32))
    m, s, c = ones(mass), ones(st), ones(cur)
    gen = m + s - 2 * m * s
    if art is not None:
        a = np.asarray(Image.fromarray((art_ink * 255).astype(np.uint8)).resize((W * SS, H * SS), Image.BICUBIC), np.float32) / 255
        hairs = s * (1 - c)                                                    # loose hairs that leave the curtain: light on dark art, dark on light
        gen = gen * c + (a + hairs - 2 * a * hairs) * (1 - c)
    ink = Image.fromarray((gen * 255).astype(np.uint8))
    for x, y, w, tilt, seed in eyes:
        eye(ink, x, y, w, opened=1.12, tilt=tilt, seed=seed, iris=.56)
    d = ImageDraw.Draw(ink)
    for x, y, w, n in [(860, 300, 250, 8)] + ([(1790, 720, 760, 12)] if art is None else []):
        sd = np.stack([x + rng.uniform(-w * .44, w * .44, n), np.full(n, y - w * .2)], 1).astype(np.float32)
        for pts in trace(sd, vx, vy, int(w / 9.6)):
            pline(d, pts, 255, 4)
    return grey(ones(down(ink)))


def bits(path):
    im = Image.open(path).convert('L')
    assert im.size == (GW, GH), f'{path} is {im.size}, not {GW}x{GH}'
    return np.asarray(im) > 128                                                # True = light


def main(args):
    if args[:1] == ['figure']:
        body, face, folder = bits(args[1]), bits(args[2]), args[3]
        jobs = {'her': lambda: desk('night', body), 'her-21': lambda: desk('21', body), 'her-dusk': lambda: desk('dusk', body),
                'her-day': lambda: desk('day', body), 'lock': lambda: lock(face)}
    else:
        folder = os.path.join(HERE, 'art')
        jobs = {'night': lambda: desk('night'), 'day': lambda: desk('day'), 'veil': lambda: desk('21', veil=True), 'lock': lock, 'curtain': curtain, 'sheet': sheet,
                'across-1': lambda: crossing_lock(2100, 630, 2500, 712, 5, (2070, 590, 2530, 740)),
                'across-2': lambda: crossing_lock(2460, 962, 2090, 1044, 4, (2060, 930, 2500, 1080))}
        for i, (w, seed, strands) in enumerate([(330, 11, 7), (150, 12, 2)]):
            for name, im in eye_layers(w, seed, 'big' if i == 0 else 'small', strands):
                jobs[name] = lambda im=im: small(im)
        for name, im in eye_layers(680, 9, 'face', black=(.62, .47, .335)):
            if 'iris' not in name:                                             # Dashboard.qml draws what these two look with
                jobs[name] = lambda im=im: small(im.crop((im.width // 2 - 470, im.height // 2 - 330, im.width // 2 + 470, im.height // 2 + 330)))
        jobs['face'], jobs['face-day'] = lambda: close_up(False), lambda: close_up(True)
        jobs['eye-open'] = lambda: small(flat_eye(88, 41))
        jobs['eye-here'] = lambda: small(flat_eye(112, 41, tint=RED, opened=1.1))
        jobs['eye-shut'] = lambda: small(flat_eye(84, 47, closed=True))
        if args:
            jobs = {k: v for k, v in jobs.items() if k in args}
    os.makedirs(folder, exist_ok=True)
    for name, job in jobs.items():
        job().save(os.path.join(folder, name + '.png'), optimize=True)
        print('drew', name)


if __name__ == '__main__':
    main(sys.argv[1:])
