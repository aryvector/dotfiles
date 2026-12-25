# Turns three pictures into flat two-tone art for the menu theme.
# usage: python3 cutout.py <job> <source picture> <out.png>
#   hero   red background keyed out, black and off-white kept (transparent PNG)
#   panel  cream-and-black picture cropped to its inner panel, cream mapped to off-white
#   split  black-and-white picture, white mapped to off-white, scaled to the screen
import sys
import numpy as np
from PIL import Image

Image.MAX_IMAGE_PIXELS = None
INK, PAPER = np.array([0x0e, 0x0e, 0x0e]), np.array([0xe8, 0xe6, 0xdf])

def two_tone(gray):                       # gray 0..1 -> RGB between ink and off-white
    return (INK + (PAPER - INK) * gray[..., None]).round().astype(np.uint8)

def hero(src, out):
    im = np.asarray(Image.open(src).convert('RGB'), dtype=float)
    r, g = im[..., 0], im[..., 1]
    red = np.clip((r - g) / 200.0, 0, 1)                      # 1 on the red ground, 0 on black and white
    alpha = 1 - red
    gray = np.clip(np.where(alpha > 0.02, g / 255 / np.maximum(alpha, 0.02), 0), 0, 1)
    rgba = np.dstack([two_tone(gray), (alpha * 255).round().astype(np.uint8)])
    img = Image.fromarray(rgba, 'RGBA').crop((1100, 0, 2260, 1440))
    assert img.getchannel('A').getextrema() == (0, 255)
    img.save(out, optimize=True); print(out, img.size)

def panel(src, out):
    im = Image.open(src).convert('L')
    w, h = im.size
    im = im.crop((round(0.10 * w), round(0.09 * h), round(0.90 * w), round(0.91 * h)))
    gray = (np.asarray(im, dtype=float) / 255 > 0.5).astype(float)
    img = Image.fromarray(two_tone(gray), 'RGB'); img.save(out, optimize=True); print(out, img.size)

def split(src, out):
    im = Image.open(src).convert('RGBA').convert('L').resize((2560, 1440), Image.LANCZOS)
    gray = np.clip((np.asarray(im, dtype=float) / 255 - 0.1) / 0.8, 0, 1)
    img = Image.fromarray(two_tone(gray), 'RGB'); img.save(out, optimize=True); print(out, img.size)

if __name__ == '__main__':
    {'hero': hero, 'panel': panel, 'split': split}[sys.argv[1]](sys.argv[2], sys.argv[3])
