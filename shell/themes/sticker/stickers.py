#!/usr/bin/env python3
"""Cuts the stickers: icons/<emblem>.svg for the programs, stick/<name>.svg for everything else. Each is a flat drawing with a cream
edge as a plotter cuts it, a little shade below and a few rubbed specks. <emblem>-on.svg is lifted, <name>-off.svg the empty place
that a sticker leaves on its sheet, one for each look. usage: stickers.py [folder]   (another folder than this one). Needs rsvg-convert and pillow."""
import io, random, re, subprocess, sys
from pathlib import Path
from PIL import Image

here = Path(sys.argv[1] if len(sys.argv) > 1 else Path(__file__).resolve().parent)
C = dict(K='#1c2230', W='#f3ecdd', L='#f6c445', D='#cf9426', P='#f0592b', Q='#c03c16', T='#a6b1ea', U='#7884c9', V='#2f3a63', X='#1f2846', G='#cfcabd', M='#8fd9c4')

def p(d, fill='none', w=5, line='K', more=''):      # a piece: its ground and a line around it
    return f'<path d="{d}" fill="{C.get(fill, fill)}" stroke="{C.get(line, line)}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"{more}/>'
def g(d, fill, o=1): return f'<path d="{d}" fill="{C[fill]}"' + (f' fill-opacity="{o}"' if o != 1 else '') + '/>'          # a tone inside one
def i(d, c='K', w=5): return p(d, 'none', w, c)                       # a stroke
def o(x, y, r): return f'M{x - r} {y}a{r} {r} 0 1 0 {2 * r} 0a{r} {r} 0 1 0 {-2 * r} 0z'
def box(x, y, w, h, r): return f'M{x + r} {y}h{w - 2 * r}q{r} 0 {r} {r}v{h - 2 * r}q0 {r} {-r} {r}h{2 * r - w}q{-r} 0 {-r} {-r}v{2 * r - h}q0 {-r} {r} {-r}z'
def turn(a, body): return f'<g transform="rotate({a} 64 64)">{body}</g>'

FOLDER = 'M8 30q0-12 12-12h26q8 0 11 8l3 8h48q12 0 12 12v50q0 12-12 12H20q-12 0-12-12z'
POCKET = 'M8 56q0-8 9-8h94q9 0 9 8v40q0 12-12 12H20q-12 0-12-12z'
SHIELD = 'M64 8q22 14 46 14q4 64-46 98q-50-34-46-98q24 0 46-14z'
SPLAT = 'M64 6l9 27 21-19-5 28 28-5-19 20 26 8-27 9 19 21-28-5 5 28-20-19-9 27-8-27-21 19 5-28-28 5 19-21-27-8 27-9-19-20 28 5-5-28 20 19z'

PROGRAMS = {
    'brave': p(o(64, 64, 46), 'T') + g('M64 110a46 46 0 0 0 42-65 60 60 0 0 1-62 60 46 46 0 0 0 20 5z', 'U') + p('M36 34c14-8 26-2 26 8s-14 8-12 18-14 10-20 4-6-20 6-30zM74 62c12-8 28-2 28 8s-14 26-22 22-16-22-6-30z', 'L', 4) + i(o(64, 64, 46)) + i('M10 82c-10 18 24 14 58-6s60-46 48-56', 'K', 13) + i('M10 82c-10 18 24 14 58-6s60-46 48-56', 'P', 5),
    'kitty': i('M42 10l18 18L88 8') + i('M30 110l-6 10M98 110l6 10', 'K', 7) + p(box(10, 28, 108, 82, 14), 'P') + g('M12 92h104v6q0 12-12 12H24q-12 0-12-12z', 'Q') + i(box(10, 28, 108, 82, 14)) + g(box(20, 38, 72, 60, 12), 'K') + i('M32 56l14 12-14 12M54 82h20', 'L', 8) + p(o(105, 52, 5.5), 'L', 4) + p(o(105, 72, 5.5), 'W', 4),
    'code': turn(-38, p(box(6, 38, 116, 52, 26), 'T') + g('M8 72c4 10 12 18 24 18h64c12 0 20-8 24-18-8 6-14 8-24 8H32c-10 0-18-2-24-8z', 'U') + i(box(6, 38, 116, 52, 26)) + p('M38 38h52v52H38z', 'W') + i('M56 53L46 64l10 11M72 53l10 11-10 11', 'P', 7) + ''.join(g(o(x, y, 3), 'K') for x, y in ((20, 56), (28, 70), (100, 57), (108, 70)))),
    'dolphin': p('M10 34q0-12 12-12h24q7 0 10 7l3 7h47q12 0 12 12v48q0 12-12 12H22q-12 0-12-12z', 'D') + p('M22 40h70v30H22z', 'W', 4) + p('M10 60q0-10 11-10h86q11 0 11 10l-3 38q-1 10-12 10H25q-11 0-12-10z', 'L') + i('M42 72l8 8M50 72l-8 8M78 72l8 8M86 72l-8 8M56 92q8 7 16 0'),
    'settings': i('M4 52l-2-10M124 52l2-10', 'K', 9) + p('M4 52q0-18 18-20l84 0q18 2 18 20v22q0 22-24 22-18 0-26-14-10-10-20 0-8 14-26 14Q4 96 4 74z', 'K') + p('M14 56q0-12 12-14h20q12 2 12 14v10q0 20-22 20T14 68z', 'D', 4) + p('M70 56q0-12 12-14h20q12 2 12 14v12q0 18-22 18T70 66z', 'D', 4) + g('M22 66l18-20h8L26 74zM78 66l18-20h8L82 74z', 'W', .75),
    'steam': i('M44 34q-10-9 0-17t0-15M68 34q-10-9 0-17t0-15', 'K', 13) + i('M44 34q-10-9 0-17t0-15M68 34q-10-9 0-17t0-15', 'W', 4) + p('M92 58h10a17 17 0 0 1 0 34H88v-10h12a7 7 0 0 0 0-14h-8z', 'T') + p('M14 46h80v36q0 32-32 32H46q-32 0-32-32z', 'T') + g('M17 84q30 14 74 0q-2 27-29 27H46q-28 0-29-27z', 'U') + i('M14 46h80v36q0 32-32 32H46q-32 0-32-32z') + g('M38 62l8 5 8-9 8 9 8-5v20H38z', 'L') + i('M38 62l8 5 8-9 8 9 8-5v20H38z', 'K', 4),
    'heroic': p('M32 24H12q-2 34 28 38v-10q-16-4-17-17h10zM96 24h20q2 34-28 38v-10q16-4 17-17H95z', 'D') + p('M54 74h20v20H54zM38 94h52v20H38z', 'Q') + p('M30 12h68v30q0 38-34 40Q30 80 30 42z', 'L') + g('M84 14h12v28q0 32-26 38 14-14 14-38z', 'D') + i('M30 12h68v30q0 38-34 40Q30 80 30 42z') + p('M64 26l5 11 12 1-9 8 3 12-11-6-11 6 3-12-9-8 12-1z', 'P', 4),
    'lutris': p('M56 56h16v34H56z', 'G') + p(o(64, 36, 25), 'P') + g('M64 61a25 25 0 0 0 23-35q-2 26-38 30a25 25 0 0 0 15 5z', 'Q') + i(o(64, 36, 25)) + i('M52 30q3-8 11-9', 'W', 5) + p('M12 92q0-14 14-14h76q14 0 14 14v12q0 12-12 12H24q-12 0-12-12z', 'V') + g('M14 104h100q0 10-10 10H24q-10 0-10-10z', 'X') + i('M12 92q0-14 14-14h76q14 0 14 14v12q0 12-12 12H24q-12 0-12-12z') + p(o(34, 94, 7), 'L', 4) + p(o(94, 94, 7), 'T', 4),
    'blender': p('M64 8l50 26v58l-50 28-50-28V34z', 'L') + g('M66 62l46-26v55l-46 26z', 'P') + g('M16 37l46 25v55L16 91z', 'D') + i('M64 8l50 26v58l-50 28-50-28V34zM14 35l50 27 50-27M64 62v58') + i('M52 34l12-7 12 7', 'W', 5),
    'obs': p('M92 54l26-14v52L92 78z', 'U') + p(box(10, 34, 84, 66, 12), 'T') + g('M12 84h80v4q0 10-10 10H22q-10 0-10-10z', 'U') + i(box(10, 34, 84, 66, 12)) + p(o(48, 66, 21), 'W') + p(o(48, 66, 11), 'K') + g(o(52, 62, 3.500), 'W') + p(o(82, 46, 5.500), 'P', 4) + p('M28 34v-8q0-6 6-6h20q6 0 6 6v8z', 'V'),
    'mpv': p(box(10, 50, 108, 64, 10), 'V') + p('M12 30L110 8l6 20L18 50z', 'W') + g('M34 25l16-3 10 18-16 4zM72 16l16-4 10 19-16 4z', 'K') + i('M12 30L110 8l6 20L18 50z') + p('M54 66l26 16-26 16z', 'L'),
    'bitwarden': p(SHIELD, 'T') + g('M66 14q20 11 41 11 1 58-41 89z', 'U') + i(SHIELD) + p('M64 42a14 14 0 0 1 8 25l5 21H51l5-21a14 14 0 0 1 8-25z', 'W'),
    'mullvad': p('M10 70q0-40 54-40t54 40q0 44-54 44T10 70z', 'V') + p('M46 84q18-10 36 0 0 18-18 18T46 84z', 'T', 4) + g('M56 82h16l-8 9z', 'K') + g(o(36, 74, 5), 'W') + g(o(92, 74, 5), 'W') + p('M4 56q4-44 60-44t60 44q-60-14-120 0z', 'L') + g('M88 20q28 10 32 32-14-3-26-4 2-14-6-28z', 'D') + i('M4 56q4-44 60-44t60 44q-60-14-120 0z') + p('M52 16q12-6 24 0v18q-12-3-24 0z', 'W', 4),
    'qbittorrent': turn(28, p('M18 60a46 46 0 0 1 92 0v52H80V60a16 16 0 0 0-32 0v52H18z', 'P') + g('M98 30a46 46 0 0 1 10 30v26H96V60q0-18 2-30z', 'Q') + p('M18 90h30v22H18zM80 90h30v22H80z', 'W') + i('M18 60a46 46 0 0 1 92 0v52H80V60a16 16 0 0 0-32 0v52H18z') + i('M30 52q4-16 18-20', 'W', 5)),
    'editor': p('M20 14h62l22 22v80H20z', 'W') + p('M82 14v22h22z', 'T') + i('M36 48h36M36 64h26M36 80h16', 'U', 6) + turn(0, p('M58 100l6-20 44-46 15 14-44 47z', 'L') + p('M108 34l6-6q4-4 9 1l5 5q4 5 0 9l-5 5z', 'P') + g('M58 100l3-10 7 7z', 'K') + i('M64 80l14 15')),
    'claude': p(SPLAT, 'P') + p(o(64, 64, 17), 'L', 4) + i('M56 62v2M72 62v2M59 71q5 4 10 0', 'K', 4),
}
OTHERS = {
    'folder': p(FOLDER, 'Q') + p(POCKET, 'P') + g('M10 92h108v4q0 10-10 10H20q-10 0-10-10z', 'Q') + i(POCKET) + i('M20 62h34', 'W', 6),
    'music': i('M20 74V58a44 44 0 0 1 88 0v16', 'K', 15) + i('M20 74V58a44 44 0 0 1 88 0v16', 'G', 6) + ''.join(p(box(x, 62, 34, 50, 16), 'P') + g(f'M{x + 2} 92q10 8 30 2v2q0 16-15 16T{x + 2} 96z', 'Q') + i(box(x, 62, 34, 50, 16)) for x in (8, 86)) + i('M58 98V68l22-6v26', 'K', 6) + p(o(52, 99, 6), 'K', 2) + p(o(74, 90, 6), 'K', 2),
    'games': i('M64 34V20q0-8 10-8') + p('M34 34h60c20 0 28 20 30 46s-18 30-28 14l-6-8H38l-6 8C22 110 2 106 4 80s10-46 30-46z', 'V') + g('M5 84c2 20 18 22 27 10l6-8h52l6 8c9 12 25 10 27-10-6 8-14 10-24-2-3-4-5-5-9-5H38c-4 0-6 1-9 5-10 12-18 10-24 2z', 'X') + i('M34 34h60c20 0 28 20 30 46s-18 30-28 14l-6-8H38l-6 8C22 110 2 106 4 80s10-46 30-46z') + i('M36 46v22M25 57h22', 'W', 9) + p(o(84, 64, 7), 'L', 4) + p(o(99, 50, 7), 'P', 4),
    'mail': p(box(8, 26, 112, 78, 12), 'W') + i('M12 96l38-34M116 96L78 62', 'K', 4) + p('M10 34l46 38q8 6 16 0l46-38', 'T') + p('M64 88C46 76 42 66 48 58s14-4 16 3c2-7 10-11 16-3s2 18-16 30z', 'P'),
    'wifi': ''.join(i(d, c, w) for c, w in (('K', 25), ('P', 14)) for d in ('M12 52a74 74 0 0 1 104 0', 'M34 76a43 43 0 0 1 60 0')) + p(o(64, 100, 11), 'L') + i('M17 49a68 68 0 0 1 44-18', 'W', 4),
    'cable': i('M64 84v14q0 16 18 16h26', 'K', 15) + i('M64 84v14q0 16 18 16h26', 'T', 5) + p('M42 8h12v26H42zM74 8h12v26H74z', 'G') + p('M28 34h72v20q0 32-36 32T28 54z', 'P') + g('M88 36h10v18q0 26-24 29 14-12 14-29z', 'Q') + i('M28 34h72v20q0 32-36 32T28 54z') + p('M68 44L54 62h9l-4 14 15-19h-9z', 'L', 3.5),
    'bluetooth': p('M64 6q38 0 38 58t-38 58-38-58T64 6z', 'T') + g('M66 9q33 2 33 55t-33 55q20-14 20-55T66 9z', 'U') + i('M64 6q38 0 38 58t-38 58-38-58T64 6z') + i('M46 46l36 34-18 18V30l18 18-36 34', 'K', 15) + i('M46 46l36 34-18 18V30l18 18-36 34', 'W', 6),
    'vpn': turn(0, p('M62 74l44-44 14 14-8 8 8 8-12 12-8-8-24 24z', 'D') + p(o(44, 82, 34), 'L') + g('M44 116a34 34 0 0 0 31-48q-2 34-48 42a34 34 0 0 0 17 6z', 'D') + i(o(44, 82, 34)) + p(o(38, 88, 12), 'W')),
    'quiet': p('M50 104h28q0 14-14 14t-14-14z', 'D') + p('M24 92V60q0-40 40-40t40 40v32l12 14H12z', 'L') + g('M94 40q8 8 8 20v33l8 9H88q8-30 6-62z', 'D') + i('M24 92V60q0-40 40-40t40 40v32l12 14H12z') + i('M40 66q8 7 16 0M72 66q8 7 16 0M59 82q5 4 10 0') + i('M98 8h18l-18 20h18', 'K', 13) + i('M98 8h18l-18 20h18', 'W', 5),
    'night': p('M78 8Q40 34 62 72t60 18q-14 32-52 32-60-6-60-60Q14 14 78 8z', 'L') + g('M30 98q26 22 66 12-12 9-26 9-26-2-40-21z', 'D') + i('M78 8Q40 34 62 72t60 18q-14 32-52 32-60-6-60-60Q14 14 78 8z') + i('M26 60q6 6 13 2') + p('M96 16l5 12 13 1-10 9 3 13-11-7-11 7 3-13-10-9 13-1z', 'P', 4),
    'light': ''.join(i(f'M64 64L{x} {y}', 'K', 17) for x, y in ((64, 8), (64, 120), (8, 64), (120, 64), (24, 24), (104, 104), (24, 104), (104, 24))) + ''.join(i(f'M64 64L{x} {y}', 'P', 7) for x, y in ((64, 8), (64, 120), (8, 64), (120, 64), (24, 24), (104, 104), (24, 104), (104, 24))) + p(o(64, 64, 33), 'L') + g('M66 97a33 33 0 0 0 29-46q-4 32-44 43a33 33 0 0 0 15 3z', 'D') + i(o(64, 64, 33)) + i('M51 60v4M77 60v4M55 76q9 7 18 0'),
    'awake': p('M26 26h76l-9 84q-1 10-10 10H45q-9 0-10-10z', 'W') + p('M29 54h70l-4 36H33z', 'P') + g('M84 54h15l-4 36H80z', 'Q') + i('M29 54h70l-4 36H33z') + p('M20 14q0-6 6-6h76q6 0 6 6v12H20z', 'V') + i('M56 64l16 0M54 78l20 0', 'W', 5),
    'box': p('M12 40l52-22 52 22v56l-52 24-52-24z', 'D') + g('M66 64l48-22v53l-48 22z', 'L') + i('M12 40l52-22 52 22v56l-52 24-52-24zM12 40l52 23 52-23M64 63v57') + p('M36 29l52 23v18l12-5V46L50 24z', 'P', 4),
    'timer': i('M64 26V12M50 10h28', 'K', 9) + i('M98 34l8-8', 'K', 9) + p(o(64, 72, 46), 'P') + p(o(64, 72, 33), 'W') + i('M64 50v24l16 9', 'K', 7) + i('M31 60q5-14 17-19', 'W', 0),
    'film': p(box(12, 20, 104, 88, 10), 'V') + p(box(32, 34, 64, 60, 4), 'T') + ''.join(g(box(x, y, 9, 11, 2), 'W') for x in (17, 102) for y in (28, 48, 69, 90)) + p('M54 48l26 16-26 16z', 'L'),
    'heart': p('M64 114C14 80 4 52 18 30s40-16 46 8c6-24 32-30 46-8s4 50-46 84z', 'P') + g('M64 110c42-29 53-50 46-70 6 6 8 34-46 70z', 'Q') + i('M28 44q4-12 16-12', 'W', 6),
}

def edge(body, colour, more, extra=''):      # every line once more, wide
    lines = re.findall(r'<g transform[^>]*>|</g>|<path[^>]*stroke="#1c2230"[^>]*/>', body)
    text = ''.join(re.sub(r'stroke-width="([\d.]+)"', lambda m: f'stroke-width="{float(m[1]) + more:g}"', re.sub(r'(fill|stroke)="#[0-9a-f]+"', rf'\1="{colour}"', line)) for line in lines)
    return f'<g{extra}>{text}</g>'
def specks(name, body, many):      # only where the sticker is
    r = random.Random(name); out = ''
    there = Image.open(io.BytesIO(subprocess.run(['rsvg-convert', '-w', '152', '-h', '152'], input=svg(body).encode(), capture_output=True, check=True).stdout)).getchannel('A')
    for _ in range(many):
        x, y, s = r.uniform(4, 124), r.uniform(4, 124), r.uniform(.5, 1.3)
        if min(there.getpixel((int(x + 12 + dx), int(y + 12 + dy))) for dx in (-4, 0, 4) for dy in (-4, 0, 4)) < 250: continue
        out += f'M{x:.1f} {y:.1f}l{s * r.uniform(1, 2.5):.1f} {s * r.uniform(-1, 1):.1f} {-s * r.uniform(.5, 1.5):.1f} {s * r.uniform(1, 2):.1f}z'
    return f'<path d="{out}" fill="#f3ecdd" fill-opacity=".62"/>'
def svg(body, pad=12): return f'<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="{-pad} {-pad} {128 + 2 * pad} {128 + 2 * pad}">{body}</svg>\n'
def sheet(name, body, lift=0):
    shade = edge(body, '#14183a', 16, f' opacity=".{3 if not lift else 26}" transform="translate(0 {3 + lift})"')
    return svg(shade + edge(body, '#e2d8c2', 17.5) + edge(body, '#fbf6ea', 14.5) + body + specks(name, body, 44))

def write(path, text): path.parent.mkdir(parents=True, exist_ok=True); path.write_text(re.sub(r'(\d+\.\d)00\b', r'\1', text))
for name, body in PROGRAMS.items():
    write(here / f'icons/{name}.svg', sheet(name, body))
    write(here / f'icons/{name}-on.svg', sheet(name, body, 5))
for name, body in OTHERS.items(): write(here / f'stick/{name}.svg', sheet(name, body))
for name in ('wifi', 'cable', 'bluetooth', 'vpn', 'quiet', 'night', 'light', 'awake'):
    for look, (hole, cut) in {'': ('#e3d8c0', '#c9bda3'), '-night': ('#262d5e', '#3d468a')}.items():
        write(here / f'stick/{name}-off{look}.svg', svg(edge(OTHERS[name], cut, 17.5) + edge(OTHERS[name], hole, 14)))
print(len(PROGRAMS), 'programs,', len(OTHERS), 'others')
