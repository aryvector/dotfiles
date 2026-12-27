#!/usr/bin/env python3
"""Makes the pictures of art/ a quarter as large, with 256 colours of their own each, the largest with 128: pack.py, after draw.mjs. Needs pillow."""
from pathlib import Path
from PIL import Image

for file in (Path(__file__).resolve().parent / 'art').glob('*.png'):
    picture = Image.open(file)
    if picture.mode != 'P': picture.convert('RGBA').quantize(128 if picture.width > 1500 else 256, method=Image.Quantize.LIBIMAGEQUANT, dither=Image.Dither.FLOYDSTEINBERG).save(file, optimize=True)
