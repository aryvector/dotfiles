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
    """The picture of the largest size in an Xcursor file; of a moving one the frame that shows most."""
    raw = path.read_bytes()
    head, count = struct.unpack('<4xI4xI', raw[:16])
    parts = [struct.unpack('<3I', raw[head + 12 * i:head + 12 * i + 12]) for i in range(count)]
    size, found = max(p[1] for p in parts if p[0] == 0xfffd0002), []
    for at in [p[2] for p in parts if p[:2] == (0xfffd0002, size)]:
        header, _, _, _, width, height = struct.unpack('<6I', raw[at:at + 24])
        found.append(Image.frombytes('RGBa', (width, height), raw[at + header:at + header + 4 * width * height], 'raw', 'BGRa').convert('RGBA'))
    return max(found, key=lambda f: sum(f.getchannel('A').histogram()[128:]))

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
