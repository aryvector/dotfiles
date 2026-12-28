#!/usr/bin/env python3
"""Packs every cursor of the themes for other desktops: cursor-pack.py <folder> [<theme>[:<kind>]...]
<theme>-<kind>-linux.tar.xz: a folder for ~/.local/share/icons, Xcursor and hyprcursor. <theme>-<kind>-windows.zip: .cur and .ani with
an install.inf (right click, Install). try/<name>-<shape>.png and cursors.json are for a page that shows them. Needs pillow, rsvg-convert."""
import io, json, re, struct, subprocess, sys, tarfile, zipfile, hashlib
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from PIL import Image

THEMES = Path(__file__).resolve().parents[1] / 'shell/themes'
NAME = 'kissaki'
ROLES = [('Arrow', 'default'), ('Help', 'help'), ('AppStarting', 'progress'), ('Wait', 'wait'), ('Crosshair', 'crosshair'), ('IBeam', 'text'), ('NWPen', 'default'), ('No', 'not-allowed'), ('SizeNS', 'ns-resize'), ('SizeWE', 'ew-resize'),
         ('SizeNWSE', 'nwse-resize'), ('SizeNESW', 'nesw-resize'), ('SizeAll', 'move'), ('UpArrow', 'default'), ('Hand', 'pointer'), ('Pin', 'default'), ('Person', 'default')]
SIZES = (32, 48, 64, 96)
DAY = (2026, 12, 28, 0, 0, 0)

def frames(folder, shape):
    """(hot spot as parts of the field, crisp, [(milliseconds, {size: picture})])"""
    with zipfile.ZipFile(folder / 'hyprcursors' / f'{shape}.hlc') as box:
        meta = box.read('meta.hl').decode(); value = lambda key, other: next(iter(re.findall(rf'^{key} *= *(\S+)', meta, re.M)), other)
        crisp = value('resize_algorithm', '') in ('nearest', 'none'); hot = float(value('hotspot_x', 0)), float(value('hotspot_y', 0))
        lines = [[part.strip() for part in line.split(',')] for line in re.findall(r'^define_size *= *(.+)$', meta, re.M)]
        largest = max(int(line[0]) for line in lines); drawn = []
        for size, file, *wait in (line for line in lines if int(line[0]) == largest):
            raw = box.read(file)
            if file.endswith('.svg'): made = {s: Image.open(io.BytesIO(subprocess.run(['rsvg-convert', '-w', str(s), '-h', str(s)], input=raw, capture_output=True, check=True).stdout)).convert('RGBA') for s in SIZES}
            else:
                whole = Image.open(io.BytesIO(raw)).convert('RGBA')
                if crisp: made = {s: whole.resize((s, s), Image.Resampling.NEAREST) for s in SIZES if whole.width % s == 0 or s % whole.width == 0}
                else: made = {s: whole.resize((s, s), Image.Resampling.LANCZOS) for s in SIZES if s <= whole.width}
                made = made or {whole.width: whole}
            drawn.append((int(wait[0]) if wait else 0, made))
    return hot, drawn

def cur(hot, made):
    toc, body, at = b'', b'', 6 + 16 * len(made)
    for size, im in made.items():
        flip = im.transpose(Image.Transpose.FLIP_TOP_BOTTOM); wide = (size + 31) // 32 * 4; alpha = flip.getchannel('A').tobytes(); mask = bytearray(wide * size)
        for i, a in enumerate(alpha):
            if not a: y, x = divmod(i, size); mask[y * wide + x // 8] |= 128 >> x % 8
        dib = struct.pack('<3I2H6I', 40, size, 2 * size, 1, 32, 0, 0, 0, 0, 0, 0) + flip.tobytes('raw', 'BGRA') + bytes(mask)
        toc += struct.pack('<4B2H2I', size, size, 0, 0, min(size - 1, int(hot[0] * size)), min(size - 1, int(hot[1] * size)), len(dib), at + len(body)); body += dib
    return struct.pack('<3H', 0, 2, len(made)) + toc + body
def chunk(name, data): return name + struct.pack('<I', len(data)) + data + b'\0' * (len(data) % 2)
def ani(hot, drawn):
    drawn = [(wait, {s: im for s, im in made.items() if s < 96} or made) for wait, made in drawn]      # a moving one without the largest: it weighs too much
    n = len(drawn); rates = [max(1, round(wait * 60 / 1000)) for wait, _ in drawn]
    body = chunk(b'anih', struct.pack('<9I', 36, n, n, 0, 0, 0, 0, rates[0], 1)) + chunk(b'rate', struct.pack(f'<{n}I', *rates)) + chunk(b'LIST', b'fram' + b''.join(chunk(b'icon', cur(hot, made)) for _, made in drawn))
    return chunk(b'RIFF', b'ACON' + body)

def inf(title, folder, files):
    at = f'%10%\\Cursors\\{folder}\\'; paths = ','.join(at + files[shape] for _, shape in ROLES); own = sorted(set(files.values()))
    return '\r\n'.join(['; Right click this file and choose Install. Then: Settings, Mouse, Additional mouse settings, Pointers, and pick', f'; "{title}" from the list.', '[Version]', 'Signature="$CHICAGO$"', '', '[DefaultInstall]',
        'CopyFiles=Pictures', 'AddReg=Scheme', '', '[DestinationDirs]', f'Pictures=10,"Cursors\\{folder}"', '', '[Pictures]', *own, '', '[Scheme]', f'HKCU,"Control Panel\\Cursors\\Schemes","{title}",0x00020000,"{paths}"', '',
        '[SourceDisksNames]', f'1="{title}"', '', '[SourceDisksFiles]', *(f'{file}=1' for file in own), ''])

def pack(job):
    out, theme, kind, words, about = job
    source = THEMES / theme / ('cursor' + (f'-{kind}' if kind else '')); short = f'{theme}-{kind or "first"}'; folder = f'{NAME}-{short}'; title = f'{NAME} {about["name"]}, {words[0]}'
    shapes = {shape: frames(source, shape) for shape in {s for _, s in ROLES}}
    files, made = {}, {}
    for shape, (hot, drawn) in shapes.items():
        files[shape] = f'{shape}.{"ani" if len(drawn) > 1 else "cur"}'; made[files[shape]] = ani(hot, drawn) if len(drawn) > 1 else cur(hot, drawn[0][1])
    with zipfile.ZipFile(out / f'{short}-windows.zip', 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as box:
        for file, data in [('install.inf', inf(title, folder, files).encode('ascii')), *sorted(made.items())]: box.writestr(zipfile.ZipInfo(f'{folder}/{file}', DAY), data, zipfile.ZIP_DEFLATED, 9)
    says = f'{words[0]}: {words[1]}'
    def plain(info): info.uid = info.gid = 0; info.uname = info.gname = ''; info.mtime = 1798416000; return info
    with tarfile.open(out / f'{short}-linux.tar.xz', 'w:xz', preset=9) as box:
        own = {'index.theme': f'[Icon Theme]\nName={folder}\nComment={says}\n', 'manifest.hl': f'name = {folder}\ndescription = {says}\nversion = 1.0\ncursors_directory = hyprcursors\n'}
        for file, text in own.items(): data = text.encode(); info = tarfile.TarInfo(f'{folder}/{file}'); info.size = len(data); box.addfile(plain(info), io.BytesIO(data))
        for part in 'cursors', 'hyprcursors': box.add(source / part, f'{folder}/{part}', filter=plain)
    tries = {}
    for shape in 'default', 'pointer':
        hot, drawn = shapes[shape]; sizes = drawn[0][1]
        im = max((made for _, made in drawn), key=lambda m: sum(m[min(m)].getchannel('A').histogram()[128:]))[min(sizes)]; im.save(out / f'try/{short}-{shape}.png', optimize=True); tries[shape] = [int(hot[0] * im.width), int(hot[1] * im.width)]
    file = lambda end: {'file': f'{short}-{end}', 'kb': round((out / f'{short}-{end}').stat().st_size / 1024)}
    return {'id': short, 'theme': theme, 'name': words[0], 'says': words[1], 'hot': tries, 'linux': file('linux.tar.xz'), 'windows': file('windows.zip')}

if __name__ == '__main__':
    out = Path(sys.argv[1]); (out / 'try').mkdir(parents=True, exist_ok=True); jobs = []
    abouts = sorted(((json.loads(f.read_text()), f.parent.name) for f in THEMES.glob('*/theme.json')), key=lambda one: one[0]['order'])
    for about, theme in abouts:
        for kind, words in [('', about['parts']['cursor']), *about.get('cursors', {}).items()]:
            if not sys.argv[2:] or theme in sys.argv[2:] or f'{theme}:{kind}' in sys.argv[2:]: jobs.append((out, theme, kind, words, about))
    with ThreadPoolExecutor(6) as pool: made = list(pool.map(pack, jobs))
    (out / 'cursors.json').write_text(json.dumps([{'theme': theme, 'name': about['name'], 'cursors': own} for about, theme in abouts if (own := [{k: v for k, v in one.items() if k != 'theme'} for one in made if one['theme'] == theme])], indent=1, ensure_ascii=False) + '\n')
    (out / 'SHA256SUMS').write_text(''.join(f'{hashlib.sha256(f.read_bytes()).hexdigest()}  {f.name}\n' for f in sorted(out.iterdir()) if f.name.endswith(('.zip', '.tar.xz'))))
    print(len(made), 'cursors,', sum(f.stat().st_size for f in out.rglob('*') if f.is_file()) // 1048576, 'MB')
