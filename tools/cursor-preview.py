#!/usr/bin/env python3
"""Draws shell/themes/<id>/preview/cursor.png, the picture of a cursor in the mix, from its cursor/ folder, and the same for
every cursor-<kind>/ beside it. Needs pillow.

usage: cursor-preview.py [<id>...]    without a name: every theme that has a cursor"""
import struct, sys
from pathlib import Path
from PIL import Image

themes = Path(__file__).resolve().parent.parent / 'shell/themes'
SHAPES, CELL = ('default', 'pointer', 'text', 'wait'), 64

def largest(path):
    """The first picture of the largest size in an Xcursor file."""
    raw = path.read_bytes()
    head, count = struct.unpack('<4xI4xI', raw[:16])
    parts = [struct.unpack('<3I', raw[head + 12 * i:head + 12 * i + 12]) for i in range(count)]
    at = max((p for p in parts if p[0] == 0xfffd0002), key=lambda p: p[1])[2]
    header, _, _, _, width, height = struct.unpack('<6I', raw[at:at + 24])
    picture = Image.frombytes('RGBa', (width, height), raw[at + header:at + header + 4 * width * height], 'raw', 'BGRa')
    return picture.convert('RGBA')

for folder in sorted(f for id in sys.argv[1:] or ['*'] for f in themes.glob(f'{id}/cursor*') if f.is_dir()):
    sheet = Image.new('RGBA', (CELL * len(SHAPES), CELL))
    for i, shape in enumerate(SHAPES):
        picture = largest(folder / 'cursors' / shape)
        picture = picture.crop(picture.getbbox())
        picture.thumbnail((CELL - 8, CELL - 8))
        sheet.alpha_composite(picture, (CELL * i + (CELL - picture.width) // 2, (CELL - picture.height) // 2))
    out = folder.parent / f'preview/{folder.name}.png'
    out.parent.mkdir(exist_ok=True)
    sheet.save(out, optimize=True)
    print(out)
