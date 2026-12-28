#!/usr/bin/env python3
"""Draws icons/: the emblems of the programs, a pale sign on a dark plate, cut in two by the blade; with -on the red plate of the
one that is chosen. The signs are those of the bar, shell/services/signs/.
usage: icons.py"""
import re
from pathlib import Path

HERE = Path(__file__).resolve().parent
SIGNS = HERE.parents[1] / 'services/signs'
PLATE = 'M9.500 3.500H38L45 10.500L39 44.500H10L3 37.500Z'       # two corners are off, as on everything she cuts
# The blade goes from the lower left to the upper right; a half is what lies on its side, a little moved along.
HALVES = (('a', 'M-20 -20H70V8.600L-20 41.400Z', '1.100 -.700'), ('b', 'M-20 70H70V8.600L-20 41.400Z', '-1.100 .700'))

def emblem(name, on):
    drawn = re.search(r'<mask[^>]*>(.*)</mask>', (SIGNS / f'{name}.svg').read_text(), re.S)[1]
    ground, edge, ink = ('#d61c28', '#ff5058', '#fff8ee') if on else ('#140a0c', '#8a3038', '#f4ece2')
    drawn = drawn.replace('#fff', ink).replace('#000', ground)
    masks = ''.join(f'<mask id="{i}" maskUnits="userSpaceOnUse" x="-20" y="-20" width="90" height="90"><path d="{d}" fill="#fff"/></mask>' for i, d, _ in HALVES)
    parts = ''.join(f'<g transform="translate({by})"><g mask="url(#{i})"><g transform="translate(24 24) scale(.72) translate(-24 -24)" stroke-linecap="round" stroke-linejoin="round">{drawn}</g></g></g>' for i, _, by in HALVES)
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48" width="48" height="48">{masks}<path d="{PLATE}" fill="{ground}" stroke="{edge}" stroke-width="1.200"/>{parts}</svg>\n'

if __name__ == '__main__':
    (HERE / 'icons').mkdir(exist_ok=True)
    names = [f.stem for f in sorted(SIGNS.glob('*.svg')) if (HERE.parent / 'menu/icons' / f.name).exists()]
    for name in names:
        for end, on in (('', False), ('-on', True)): (HERE / f'icons/{name}{end}.svg').write_text(emblem(name, on))
    print(len(names), 'emblems')
