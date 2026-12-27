# Makes the pictures of wired: an ordered (Bayer 8x8) dither to three flat tones, 640x360 cells, which the desktop shows
# at four times the size. The pictures are somebody's work and stand in wallpapers/others/wired. night.png and day.png
# are drawn here from nothing and stand in while there is no other.
# usage: python3 dither.py <job> <source> <out>       (needs numpy and Pillow, 1 s)
#   night, day (no source)        our own
#   balcony       wallhaven m3dm1k   ~/.local/share/aryshell/wired/balcony.png        the desktop by night
#   street-light  wallhaven wqm2e6   ~/.local/share/aryshell/wired/street-light.png   the desktop by day, and the light lock
#   lock          wallhaven mdzzj8   ~/.local/share/aryshell/wired/lock.png           the lock; room.png is the same, 128 cells further left, for the desktop
#   any, any-day                     ~/.local/share/aryshell/wired/<name>.png         any other picture, for dark or for light
import sys
import numpy as np
from PIL import Image

Image.MAX_IMAGE_PIXELS = None
DARK = [(0x0e, 0x0e, 0x0e), (0x4f, 0x66, 0x00), (0xc6, 0xff, 0x00)]   # black, dim chartreuse, chartreuse
LIGHT = [(0x1a, 0x1a, 0x1a), (0x7a, 0x99, 0x00), (0xf6, 0xf4, 0xee)]  # ink, olive, paper
GW, GH = 640, 360

# box: crop of the source as fractions (x0, y0, x1, y1), pasted at `at` (cells). glow: (cx, cy, rx, ry), the ellipse in
# cells that stays lit; outside it the picture fades to the ground.
JOBS = {
    'balcony':      dict(box=(0.14, 0.0, 1.0, 1.0), at=(3, 0, 553, 360), glow=(240, 196, 190, 176), gain=1.55, gamma=0.9, pal=DARK),
    'street-light': dict(box=(0.12, 0.0, 0.98, 0.814), at=(3, 67, 553, 360), glow=(240, 204, 190, 172), gain=1.0, gamma=0.9, pal=LIGHT),
    'lock':         dict(box=(0.0, 0.0, 0.81, 1.0), at=(121, 0, 640, 360), glow=(436, 170, 200, 250), gain=1.9, gamma=1.0, pal=DARK),
    'any':          dict(box=None, at=(0, 0, 480, 360), glow=(240, 196, 190, 176), gain=None, gamma=0.9, pal=DARK),
    'any-day':      dict(box=None, at=(0, 0, 480, 360), glow=(240, 196, 190, 176), gain=None, gamma=0.9, pal=LIGHT),
    'night':        dict(glow=(240, 196, 200, 180), pal=DARK),
    'day':          dict(glow=(240, 196, 200, 180), pal=LIGHT),
}


def bayer(n):
    m = np.array([[0]])
    while m.shape[0] < n:
        m = np.block([[4 * m, 4 * m + 2], [4 * m + 3, 4 * m + 1]])
    return (m + 0.5) / (n * n)


def town(day):
    """A moon behind the roofs of a town where one window is still lit. By day the same with a sun."""
    yy, xx = np.mgrid[0:GH, 0:GW].astype(float)
    lum = 0.34 + 0.26 * yy / GH
    far = np.hypot(xx - 262, yy - 158)
    lum += 0.35 * np.clip(1 - (far - 84) / 90, 0, 1) ** 2
    lum[far < 84] = 0.93
    for x, y, r in (232, 128, 17), (290, 118, 9), (276, 176, 24), (226, 184, 10), (310, 168, 12), (252, 214, 13):
        lum[(np.hypot(xx - x, yy - y) < r) & (far < 80)] = 0.72
    for y, x0, x1 in (106, 150, 236), (110, 178, 262), (188, 262, 402), (192, 236, 366), (196, 290, 344):     # clouds
        lum[y:y + 4, x0:x1] = 0.5
    rng = np.random.default_rng(23)
    x = 0
    while x < GW:                                                                                            # roofs
        w, top = int(rng.integers(26, 62)), int(rng.integers(236, 288))
        lum[top + 26:, x:x + w] = 0.0
        slope = np.abs(xx - (x + w / 2)) * (26 / (w / 2 + 3))
        lum[(yy > top + slope) & (yy <= top + 26) & (xx >= x - 3) & (xx < x + w + 3)] = 0.0
        if rng.random() < 0.6:                                                                               # an aerial
            a = x + w // 2 + int(rng.integers(-8, 8))
            lum[top - 22:top + 12, a] = 0.0
            for k, half in (0, 9), (5, 7), (10, 5): lum[top - 20 + k, a - half:a + half + 1] = 0.0
        x += w
    for x, y in (118, 316), (178, 330), (356, 322), (420, 334): lum[y:y + 9, x:x + 7] = 0.42                  # asleep
    lum[304:318, 262:274] = 1.0                                                                              # awake
    lum[304:318, 268] = lum[311, 262:274] = 0.0
    if day: lum = np.where(lum < 0.05, 0.12, 0.45 + 0.5 * lum); lum[far < 84] = 0.5
    return lum


def run(job, src, out):
    j = JOBS[job]
    if job in ('night', 'day'):
        lum = town(job == 'day')
    else:
        im = Image.open(src).convert('L')
        ax, ay, bx, by = j['at']
        if j['box']:
            im = im.crop(tuple(round(f * (im.width, im.height)[i % 2]) for i, f in enumerate(j['box'])))
        else:                                                    # the middle, in the shape of the place it gets
            k = min(im.width / (bx - ax), im.height / (by - ay)); w, h = k * (bx - ax), k * (by - ay)
            im = im.crop((round((im.width - w) / 2), round((im.height - h) / 2), round((im.width + w) / 2), round((im.height + h) / 2)))
        im = np.asarray(im.resize((bx - ax, by - ay), Image.LANCZOS), dtype=float) / 255
        lum = np.zeros((GH, GW))
        lum[ay:by, ax:bx] = im
        gain = j['gain'] or 0.55 / max(0.05, (im ** j['gamma']).mean())
        lum = np.clip(lum ** j['gamma'] * gain, 0, 1)
    cx, cy, rx, ry = j['glow']
    yy, xx = np.mgrid[0:GH, 0:GW]
    fade = np.clip((1.0 - np.hypot((xx - cx) / rx, (yy - cy) / ry)) / 0.45, 0, 1)
    fade = fade * fade * (3 - 2 * fade)
    lum = 1 - (1 - lum) * fade if j['pal'] is LIGHT else lum * fade          # on paper it fades to paper
    level = np.floor(lum * 2 + np.tile(bayer(8), (GH // 8 + 1, GW // 8 + 1))[:GH, :GW]).clip(0, 2).astype(np.uint8)
    img = Image.fromarray(level, 'P')
    img.putpalette(sum(j['pal'], ()))
    img.save(out, optimize=True)
    share = [round(float((level == k).mean()), 2) for k in range(3)]
    assert img.size == (GW, GH) and all(share), share
    print(out, 'tone share', share)


if __name__ == '__main__':
    if len(sys.argv) != 4 and not (len(sys.argv) == 3 and sys.argv[1] in ('night', 'day')): sys.exit('usage: dither.py <job> <source> <out>, or dither.py night|day <out>')
    run(sys.argv[1], sys.argv[2], sys.argv[-1])
