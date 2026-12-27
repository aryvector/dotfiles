#!/usr/bin/env python3
"""Draws icons/: every app is a small soft toy with a face, <name>.svg, and lifted by a white edge, <name>-on.svg."""
import re
from math import cos, pi, sin
from pathlib import Path

out = Path(__file__).resolve().parent / 'icons'
LINE = '#3b3048'
W = 3.4
def path(d, fill, w=W, more=''): return f'<path d="{d}" fill="{fill}" stroke="{LINE}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"{more}/>'
def ink(d, w=2.8, c=LINE): return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'
def seam(d, c='#ffffff', o=.75): return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="1.700" stroke-dasharray="3.400 2.800" stroke-linecap="round" stroke-opacity="{o}"/>'
def soft(d, c='#ffffff', o=.45): return f'<path d="{d}" fill="{c}" fill-opacity="{o}"/>'
def dot(x, y, r, c, o=1): return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{c}" fill-opacity="{o}"/>'
def face(x, y, d=9, mouth='u', blush='#ff8f8f'):
    """Two eyes d from the middle, the cheeks beside them and a mouth."""
    eyes = ''.join(dot(x + s * d, y, 3, LINE) + dot(x + s * d + 1, y - 1.1, 1.1, '#fff') for s in (-1, 1))
    cheeks = ''.join(dot(x + s * (d + 5), y + 5, 3.6, blush, .75) for s in (-1, 1))
    lips = {'u': f'M{x - 3} {y + 3.5}q3 3.600 6 0', 'w': f'M{x - 4} {y + 3.5}q2 3 4 0q2 3 4 0', 'o': f'M{x} {y + 4}v.6'}[mouth]
    return cheeks + eyes + ink(lips, 2.2)
def star(n, r0, r1, cx=32, cy=33, turn=-pi / 2):
    """A star or a flower with soft points."""
    p = [(cx + r * cos(turn + i * pi / n), cy + r * sin(turn + i * pi / n)) for i, r in enumerate([r0, r1] * n)]
    mid = lambda a, b: f'{(a[0] + b[0]) / 2:.1f} {(a[1] + b[1]) / 2:.1f}'
    return f'M{mid(p[-1], p[0])}' + ''.join(f'Q{a[0]:.1f} {a[1]:.1f} {mid(a, b)}' for a, b in zip(p, p[1:] + p[:1])) + 'z'
ROUND = 'M32 7C47 7 57 18 57 33S47 58 32 58S7 48 7 33S17 7 32 7z'
SHINE = 'M15 24C18 16 25 12 32 12C26 16 20 20 18 28C16 29 14 27 15 24z'

toys = {
    'brave': path('M14 12L22 14L32 7L42 14L50 12L57 24L52 44Q46 54 32 59Q18 54 12 44L7 24z', '#ff9a5c') + soft('M14 14L22 17L31 11L20 34L12 26z', o=.35) + path('M19 25Q32 18 45 25Q47 40 32 47Q17 40 19 25z', '#fff6ee', 2.4) + face(32, 30, 7, 'w'),
    'kitty': path('M9 9L22 15Q32 12 42 15L55 9Q58 20 56 34Q54 57 32 57Q10 57 8 34Q6 20 9 9z', '#4a5a86') + soft('M12 14L21 18L14 32Q11 24 12 14z', o=.25) + ink('M18 29l6 5-6 5M40 40h8', 3.6, '#fdfbff') + dot(16, 45, 4, '#ff8f9f', .8) + dot(48, 47, 4, '#ff8f9f', .8) + ink('M29 45l3 2.500 3-2.500', 2.4, '#fdfbff'),
    'dolphin': path('M32 6Q37 5 40 9Q46 8 48 13Q55 14 55 21Q60 26 57 33Q55 44 40 54L40 59H24L24 54Q9 44 7 33Q4 26 9 21Q9 14 16 13Q18 8 24 9Q27 5 32 6z', '#ffb3c3') + ink('M32 14V44M20 18Q23 34 28 45M44 18Q41 34 36 45', 2.2, '#c7647d') + soft('M12 22Q14 16 20 15Q14 24 14 34Q10 28 12 22z', o=.5) + face(32, 32, 9.500, 'u', '#ff6f8a'),
    'code': path('M44 32L58 18Q61 32 58 47z', '#6fb3e8') + path('M5 33Q12 13 32 13T52 33T32 53T5 33z', '#8fcbf2') + soft('M12 28Q18 18 30 17Q22 22 18 32Q12 34 12 28z') + ink('M22 27l-6 6 6 6M34 27l6 6-6 6', 3.4) + ink('M26 42q2 2 4 0', 2.4) + dot(12, 40, 3.4, '#ff9d92', .8) + dot(43, 41, 3.4, '#ff9d92', .8),
    'claude': path(star(6, 32, 17), '#f0976b') + seam(star(6, 24, 13), o=.55) + face(32, 32, 7.500, 'u', '#ff5f5f'),
    'editor': path('M12 8H42L54 20V56Q32 60 12 56z', '#ffe9a8') + path('M42 8L42 20H54z', '#ffcf6b', 2.6) + ink('M20 20h14M20 48h22', 2.6, '#c79a3c') + face(32, 33, 9, 'u'),
    'settings': path(star(8, 32, 24), '#8fd9c4') + path('M32 18Q46 18 46 33T32 48T18 33T32 18z', '#e9fff8', 2.6) + face(32, 31, 6.500, 'u'),
    'steam': path(ROUND, '#54729f') + soft(SHINE, o=.35) + ink('M10 40L25 45L38 28', 7, '#fdfbff') + path('M41 14Q51 14 51 24T41 34T31 24T41 14z', '#fdfbff', 2.8) + dot(41, 24, 3, LINE) + path('M24 37Q31 37 31 44T24 51T17 44T24 37z', '#fdfbff', 2.8) + dot(24, 44, 2.4, LINE) + dot(43, 44, 4, '#ff9d92', .8),
    'heroic': path(star(5, 34, 21, cy=35), '#c9a7f0') + seam(star(5, 25, 16, cy=35), o=.7) + face(32, 34, 8, 'w'),
    'lutris': path('M10 20Q8 9 18 11M54 20Q56 9 46 11', '#c98a56') + path('M32 10Q56 10 56 34Q56 57 32 57Q8 57 8 34Q8 10 32 10z', '#e0a067') + path('M32 34Q46 34 46 45Q44 55 32 55Q20 55 18 45Q18 34 32 34z', '#fff0dc', 2.4) + dot(21, 29, 3.2, LINE) + dot(43, 29, 3.2, LINE) + path('M28 38h8l-4 4z', LINE, 2) + ink('M32 43v3q-3 3-6 0M32 46q3 3 6 0M12 40l7 1M52 40l-7 1', 2.2),
    'blender': ink('M8 42L34 18M14 20H40', 11) + ink('M8 42L34 18M14 20H40', 5, '#ffb066') + path('M38 18Q58 20 58 38T38 57T17 40T38 18z', '#ffb066') + path('M38 27Q49 27 49 38T38 48T27 38T38 27z', '#fdfbff', 2.6) + dot(38, 38, 5.4, '#4f8fd0') + dot(40, 36, 1.8, '#fff') + dot(25, 49, 3, '#ff7f6b', .8),
    'obs': ''.join(ink(f'M32 33L{32 + 28 * cos(a):.1f} {33 + 28 * sin(a):.1f}', 6) for a in [i * pi / 6 for i in range(12)]) + path('M32 13Q52 13 52 33T32 53T12 33T32 13z', '#6a5f86') + soft('M18 27Q21 18 30 17Q24 22 22 30Q18 32 18 27z', o=.3) + ''.join(dot(32 + s * 8, 32, 4, '#fdfbff') + dot(32 + s * 8 + .6, 32, 2, LINE) for s in (-1, 1)) + dot(19, 39, 3, '#ff8f9f', .8) + dot(45, 39, 3, '#ff8f9f', .8) + ink('M29 40q3 3 6 0', 2.2, '#fdfbff'),
    'mpv': path(ROUND, '#b78ad8') + soft(SHINE) + path('M24 19Q22 17 22 21V45Q22 49 26 47L46 35Q49 33 46 31z', '#fdfbff', 2.8) + dot(28, 31, 2.4, LINE) + dot(36, 31, 2.4, LINE) + ink('M30 36q2 2 4 0', 2.200) + dot(25.500, 36, 2.200, '#ff8f9f', .8),
    'bitwarden': path('M32 6Q44 12 55 12Q58 44 32 59Q6 44 9 12Q20 12 32 6z', '#7fa8e8') + soft('M13 16Q21 16 30 11V20Q18 22 15 34Q12 26 13 16z', o=.4) + face(32, 27, 9, 'o') + path('M32 38Q36 38 36 42Q36 44 34 45L35 51H29L30 45Q28 44 28 42Q28 38 32 38z', '#fdfbff', 2.4),
    'mullvad': path('M32 16Q56 16 56 40Q56 58 32 58Q8 58 8 40Q8 16 32 16z', '#a88a78') + path('M7 28Q8 7 32 7T57 28Q32 22 7 28z', '#ffd35c') + path('M27 12Q32 8 37 12V20Q32 18 27 20z', '#fff3c4', 2.6) + face(32, 35, 10, 'u') + path('M29 41Q32 38 35 41Q34 46 32 46T29 41z', '#ff9fb0', 2.2),
    'qbittorrent': path('M32 5Q54 28 54 40Q54 59 32 59Q10 59 10 40Q10 28 32 5z', '#8fd3ea') + soft('M30 15Q20 28 18 38Q14 40 15 35Q18 26 30 15z') + face(32, 32, 9, 'u') + ink('M32 41V52M27 47.500L32 52.500L37 47.500', 3.2),
}
head = '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">'
for name, body in toys.items():
    (out / f'{name}.svg').write_text(f'{head}{body}</svg>\n')
    # The edge of one that is chosen: every line once more, wide and white, below all of it.
    edge = ''.join(re.sub(r'stroke-width="([\d.]+)"', lambda m: f'stroke-width="{float(m[1]) + 6}"', line).replace(f'stroke="{LINE}"', 'stroke="#ffffff"') for line in re.findall(rf'<path[^>]*stroke="{LINE}"[^>]*/>', body))
    (out / f'{name}-on.svg').write_text(f'{head}<g transform="translate(3.5 3.5) scale(.89)">{edge}{body}</g></svg>\n')
