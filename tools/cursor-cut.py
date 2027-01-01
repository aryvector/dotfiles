#!/usr/bin/env python3
"""Makes another cursor for a theme out of four drawings: shell/themes/<id>/cursor-<kind>/drawn/{default,pointer,text,wait}.svg, each on
a field of 50 and with the tip at 3, 3, or where tip="x y" on its <svg> says. The signs beside the arrow are added here, and while you wait
the drawing swings, turns when its <svg> has turns="1", or in quarters with turns="4". The other shapes are those of the theme's first
cursor. All are drawn a quarter larger than the size that is asked for, or as larger="1" on the <svg> of default says. Needs rsvg-convert and pillow.

Of a folder that is called cursor, a theme's first, it cuts what is drawn there: all four, or the link only when the rest has a maker of its own.

usage: cursor-cut.py <folder>...      then tools/cursor-preview.py <id>, and its name under "cursors" in theme.json"""
import io, json, re, struct, subprocess, sys, zipfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from PIL import Image

SIZES, LARGER, FRAMES, BEAT = (24, 32, 48), 1.25, 12, 70      # most are long and slim, so a quarter larger
INK, PALE, TIP, MID = '#0b090a', '#fbf9f4', (3, 3), (25, 25)
SWING = (0, 5, 9, 11, 9, 5, 0, -5, -9, -11, -9, -5)

def told(svg, key, other):
    """What the <svg> of a drawing says about itself."""
    found = re.search(rf'<svg[^>]*\b{key}="([^"]*)"', svg)
    return found[1] if found else other

def sheet(*parts): return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 50 50" width="50" height="50">' + ''.join(parts) + '</svg>'
def link(folder):
    svg = (folder / 'drawn/pointer.svg').read_text()
    return {'pointer': (tuple(map(float, told(svg, 'tip', '3 3').split())), [sheet(re.fullmatch(r'\s*<svg[^>]*>(.*)</svg>\s*', svg, re.S)[1])])}
def shapes(folder):
    """name: (hot spot, its frames as svg)"""
    raw = {n: (folder / f'drawn/{n}.svg').read_text() for n in ('default', 'pointer', 'text', 'wait')}
    # Two of them stand in one picture, so that each has names of its own.
    inner = {n: re.sub(r'(\bid="|url\(#|href="#)', rf'\g<1>{n}-', re.fullmatch(r'\s*<svg[^>]*>(.*)</svg>\s*', s, re.S)[1]) for n, s in raw.items()}
    look = json.loads((folder.parent / 'theme.json').read_text())['dark']; lit = look.get('acc') or look.get('accText')
    def put(n, how): return f'<g transform="{how}">{inner[n]}</g>'
    def sign(d, more=''): return sheet(put('default', 'translate(.6 .6) scale(.8)'), f'<path d="{d}" fill="{PALE}" stroke="{PALE}" stroke-width="4.6" stroke-linejoin="round"/><path d="{d}" fill="{lit}" stroke="{INK}" stroke-width="2.2" stroke-linejoin="round" paint-order="stroke"/>{more}')
    turns = told(raw['wait'], 'turns', ''); turn = [i * 360 / FRAMES if turns == '1' else i * 4 // FRAMES * 90 if turns == '4' else SWING[i] for i in range(FRAMES)]
    tip = {n: tuple(map(float, told(raw[n], 'tip', '3 3').split())) for n in raw}
    return {'default': (tip['default'], [sheet(inner['default'])]), 'pointer': (tip['pointer'], [sheet(inner['pointer'])]), 'text': (MID, [sheet(inner['text'])]),
        'wait': (MID, [sheet(put('wait', f'rotate({a} 25 25)')) for a in turn]),
        'progress': (TIP, [sheet(put('default', 'translate(.6 .6) scale(.8)'), put('wait', f'translate(37.5 12.5) scale(.46) rotate({a}) translate(-25 -25)')) for a in turn]),
        'help': (TIP, [sign('M30.500 8L34 4.500H41L44.500 8V12.500L38.500 16V20H34V13.500L39.500 10.500V9.500H34.500V12H30.500ZM34 22.500H38.500V27H34Z')]),
        'copy': (TIP, [sign('M34 4H40V10.500H46.500V16.500H40V23H34V16.500H27.500V10.500H34Z')]),
        'context-menu': (TIP, [sign('M29 4H46V22H29Z', f'<path d="M32 9.500H43M32 13.500H43M32 17.500H40" stroke="{INK}" stroke-width="2"/>')])}

def draw(job):
    svg, wide = job
    png = subprocess.run(['rsvg-convert', '-w', str(wide), '-h', str(wide)], input=svg.encode(), capture_output=True, check=True).stdout
    return Image.open(io.BytesIO(png)).convert('RGBa').tobytes('raw', 'BGRa')

def dress(folder, first, id, kind, says, mine):
    """Empties the folder and leads every shape that it does not draw to the first cursor."""
    for d in ('cursors', 'hyprcursors'):
        (folder / d).mkdir(exist_ok=True)
        for old in (folder / d).iterdir(): old.unlink()
    (folder / 'index.theme').write_text(f'[Icon Theme]\nName=rice-{id}-{kind}\nComment={says}\n')
    (folder / 'manifest.hl').write_text(f'name = rice-{id}-{kind}\ndescription = {says}\nversion = 0.1\ncursors_directory = hyprcursors\n')
    for f in (first / 'cursors').iterdir():
        if f.name not in mine: (folder / 'cursors' / f.name).symlink_to(f.resolve().name if f.resolve().name in mine else f'../../cursor/cursors/{f.name}')
    for f in (first / 'hyprcursors').iterdir():
        if f.stem not in mine: (folder / 'hyprcursors' / f.name).symlink_to(f'../../cursor/hyprcursors/{f.name}')

def cut(folder):
    first, id, kind = folder.parent / 'cursor', folder.parent.name, folder.name.removeprefix('cursor-')
    says = f'{kind.replace("-", " ")}, a cursor of {id}'; mine = shapes(folder) if (folder / 'drawn/default.svg').exists() else link(folder)
    larger = float(told((folder / f'drawn/{next(iter(mine))}.svg').read_text(), 'larger', LARGER))
    if folder != first: dress(folder, first, id, kind, says, mine)
    for name, ((x, y), frames) in mine.items():
        beat = BEAT if len(frames) > 1 else 0
        jobs = [(svg, px, round(px * larger)) for px in SIZES for svg in frames]
        parts = [(px, wide, raw) for (_, px, wide), raw in zip(jobs, pool.map(draw, [(svg, wide) for svg, _, wide in jobs]))]
        start, toc, body = 16 + 12 * len(parts), b'', b''
        for px, wide, raw in parts:
            toc += struct.pack('<3I', 0xfffd0002, px, start + len(body))
            body += struct.pack('<9I', 36, 0xfffd0002, px, 1, wide, wide, int(x * wide / 50), int(y * wide / 50), beat) + raw
        (folder / 'cursors' / name).write_bytes(struct.pack('<4s3I', b'Xcur', 16, 0x10000, len(parts)) + toc + body)
        with zipfile.ZipFile(first / f'hyprcursors/{name}.hlc') as box: also = [l for l in box.read('meta.hl').decode().splitlines() if l.startswith('define_override')]
        meta = ['resize_algorithm = bilinear', f'nominal_size = {1 / larger}', f'hotspot_x = {x / 50:.4f}', f'hotspot_y = {y / 50:.4f}']
        meta += [f'define_size = 0, {name}-{i}.svg' + (f', {beat}' if beat else '') for i in range(len(frames))] + also
        with zipfile.ZipFile(folder / f'hyprcursors/{name}.hlc', 'w') as box:
            for file, text in [('meta.hl', '\n'.join(meta) + '\n')] + [(f'{name}-{i}.svg', s) for i, s in enumerate(frames)]: box.writestr(zipfile.ZipInfo(file, (2026, 1, 1, 0, 0, 0)), text, zipfile.ZIP_DEFLATED)
    print(folder)

if len(sys.argv) < 2: sys.exit(__doc__)
with ThreadPoolExecutor(8) as pool:
    for f in sys.argv[1:]: cut(Path(f).resolve())
