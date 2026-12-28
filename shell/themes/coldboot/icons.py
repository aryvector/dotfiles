#!/usr/bin/env python3
"""Draws the things of cold boot that other programs show too: icons/ (the emblems of the programs, and with -on the one that is
chosen), signs/ (the small ones of the bar, -ink for a pale ground) and apps/icons/coldboot/ (folders and files).
usage: icons.py      Needs rsvg-convert and pillow. Folders and their signs come from draw.py.
Big things have 36 squares, as art/ has. Small ones are drawn again: 16 squares for 16 to 32 px, 13 for the column of places."""
from pathlib import Path
from PIL import Image
from draw import FOLDER, ON, THINGS, K, W, I2, I3, L, R, B, M, svg

HERE = Path(__file__).resolve().parent
FILES = HERE.parents[2] / 'apps/icons/coldboot'
U, V, Y, P = '#e4e2ff', '#7d79cf', '#ffe08a', '#ff9ab5'      # lavender in light and in shadow, butter, pale pink
DISC = 'M12 2h9l6 3 4 6v9l-4 6-6 4h-9l-6-4-4-6v-9l4-6z'

APPS = {   # the front of each thing; its thickness is made below
    'bitwarden': f'<path d="M3 3h26v14l-4 7-9 7-9-7-4-7z" fill="{I2}" stroke="{K}"/><path d="M16 7h9v9l-3 5-6 5z" fill="{B}"/>',
    'blender': f'<path d="M12 9h12l6 5v9l-6 6H12l-6-6v-3L1 16v-3h12l-7-5V4h4z" fill="{L}" stroke="{K}"/><path d="M14 13h9l3 3v5l-3 3h-9l-3-3v-5z" fill="{W}"/><path d="M16 16h6v5h-6z" fill="{B}"/>',
    'brave': f'<path d="M9 2h14l3 3 4 1-1 6-3 11-10 8L6 23 3 12 2 6l4-1z" fill="{R}" stroke="{K}"/><path d="M8 8l5 2h6l5-2 2 3-4 5 1 4-7 6-7-6 1-4-4-5z" fill="{W}"/><path d="M9 11h4v2H9zM19 11h4v2h-4zM14 18h4v2h-1v3h-2v-3h-1z" fill="{K}"/>',
    'claude': f'<path d="M7 2h18l5 5v14l-5 5H16l-7 6v-6H7l-5-5V7z" fill="{U}" stroke="{K}"/><path d="M16 5v18M7 14h18M10 8l12 12M22 8L10 20" stroke="{R}" stroke-width="2.600"/>',
    'code': f'<path d="M22 2l8 4v20l-8 4-12-10-5 4-3-2v-3l5-3-5-3v-3l3-2 5 4z" fill="{I3}" stroke="{K}"/><path d="M23 9v14l-8-7z" fill="{W}" stroke="{K}"/><path d="M24 4l5 3v18l-5 3z" fill="{B}"/>',
    'editor': f'<path d="M4 2h17l6 6v23H4z" fill="{W}" stroke="{K}"/><path d="M21 2v6h6" fill="{I2}" stroke="{K}"/><path d="M8 11h13M8 15h13M8 19h8M8 23h6" stroke="{M}"/><path d="M27 11l4 4-12 12-5 1 1-5z" fill="{Y}" stroke="{K}"/><path d="M27 11l4 4-3 3-4-4z" fill="{R}" stroke="{K}"/>',
    'heroic': f'<path d="M3 3h26v14l-4 7-9 7-9-7-4-7z" fill="{L}" stroke="{K}"/><path d="M14 8l2-3 2 3v11h-4z" fill="{W}" stroke="{K}"/><path d="M10 19h12v3H10z" fill="{Y}" stroke="{K}"/><path d="M14 22h4v5h-4z" fill="{B}" stroke="{K}"/>',
    'kitty': f'<path d="M3 9V2h3l6 5h9l6-5h3v26H3z" fill="{U}" stroke="{K}"/><path d="M6 11h21v14H6z" fill="{K}"/><path d="M9 14l4 3-4 3M15 22h7" stroke="#86e0ff" stroke-width="2" fill="none"/>',
    'lutris': f'<path d="M8 8h16l5 4 2 11-3 5h-4l-4-6h-8l-4 6H4l-3-5L3 12z" fill="{L}" stroke="{K}"/><path d="M8 12h3v3h3v3h-3v3H8v-3H5v-3h3z" fill="{W}"/><path d="M20 12h3v3h-3zM24 16h3v3h-3z" fill="{R}"/><path d="M19 16h3v3h-3z" fill="{B}"/>',
    'mpv': f'<path d="{DISC}" fill="{L}" stroke="{K}"/><path d="M12 6h9l4 3 2 4v6l-4 5-4 2h-7l-5-3-3-5v-5l4-5z" fill="{W}"/><path d="M13 9l10 7-10 7z" fill="{R}" stroke="{K}"/>',
    'mullvad': f'<path d="M4 15h24l3 6-4 8H7l-6-5z" fill="{V}" stroke="{K}"/><path d="M6 15V9l5-5h10l5 5v6l3 2H3z" fill="{Y}" stroke="{K}"/><path d="M13 7h6v5h-6z" fill="{W}" stroke="{K}"/><path d="M9 19h3v3H9zM19 19h3v3h-3z" fill="{K}"/><path d="M13 22h6l1 3-3 2h-2l-3-2z" fill="{P}" stroke="{K}"/>',
    'obs': f'<path d="{DISC}" fill="{K}" stroke="{K}"/><path d="M12 4h8l-3 3-1 6-5 2-6-2 2-5z" fill="{I2}"/><path d="M22 6l5 5 1 8-3 3-2-4-5-3 1-6z" fill="{L}"/><path d="M4 17l7 1 4-1 4 4-1 7h-6l-6-5z" fill="{I3}"/>',
    'qbittorrent': f'<path d="{DISC}" fill="{B}" stroke="{K}"/><path d="M6 11l5-6 8-1" stroke="{I2}" stroke-width="2" fill="none"/><path d="M13 7h6v9h5l-8 8-8-8h5z" fill="{W}" stroke="{K}"/><path d="M9 25h14v2H9z" fill="{W}"/>',
    'settings': f'<path d="M13 1h6v4l3 1 3-3 4 4-3 3 1 3h4v6h-4l-1 3 3 3-4 4-3-3-3 1v4h-6v-4l-3-1-3 3-4-4 3-3-1-3H1v-6h4l1-3-3-3 4-4 3 3 3-1z" fill="{L}" stroke="{K}"/><path d="M13 10h6l3 3v6l-3 3h-6l-3-3v-6z" fill="{I2}" stroke="{K}"/><path d="M14 14h4v4h-4z" fill="{W}"/>',
    'steam': f'<path d="{DISC}" fill="{K}" stroke="{K}"/><path d="M4 9l3-4 5-2h9" stroke="{B}" stroke-width="2" fill="none"/><path d="M2 17l9 4 9-9" stroke="{W}" stroke-width="4" fill="none"/><path d="M18 6h6l3 3v5l-3 3h-6l-3-3V9z" fill="{W}"/><path d="M19 9h4l1 1v3l-1 1h-4l-1-1v-3z" fill="{I3}" stroke="{K}"/><path d="M9 18h4l3 2v4l-3 3H9l-2-3v-4z" fill="{W}"/><path d="M10 21h3v3h-3z" fill="{R}"/>',
}

ON_FOLDER = {   # apps/icons/<the names in tools/render.py>
    'documents': ON['doc'], 'download': ON['down'], 'pictures': ON['pic'], 'music': ON['note'], 'videos': ON['film'], 'home': ON['home'], 'code': ON['code'],
    'desktop': f'<path d="M12 13h16v11H12z" fill="{W}" stroke="{K}"/><path d="M14 15h12v7H14z" fill="{I3}"/><path d="M17 24h6v3h-6z" fill="{W}" stroke="{K}"/>',
    'games': f'<path d="M14 15h12l3 4v7h-4l-2-3h-6l-2 3h-4v-7z" fill="{W}" stroke="{K}"/><path d="M15 17h1v1h1v1h-1v1h-1v-1h-1v-1h1z" fill="{K}"/><path d="M22 17h2v2h-2zM24 19h2v2h-2z" fill="{R}"/>',
    'templates': f'<path d="M14 12h12v17H14z" fill="{W}" stroke="{K}" stroke-dasharray="2 2"/><path d="M19 17h2v7h-2zM17 19.500h6v2h-6z" fill="{B}"/>',
    'share': f'<path d="M15 20l9-5M15 20l9 5" stroke="{K}" stroke-width="2"/><path d="M12 18h5v5h-5zM22 12h5v5h-5zM22 23h5v5h-5z" fill="{W}" stroke="{K}"/>',
    'star': f'<path d="M20 12l2 5h6l-4 4 2 7-6-4-6 4 2-7-4-4h6z" fill="{Y}" stroke="{K}"/>',
}
ON_PAGE = {
    'image': f'<path d="M10 14h16v13H10z" fill="{I3}" stroke="{K}"/><path d="M21 16h3v3h-3z" fill="{W}"/><path d="M11 26l4-6 4 4 2-2 4 4z" fill="{R}"/>',
    'video': f'<path d="M9 14h18v14H9z" fill="{K}"/><path d="M11 16h1v2h-1zM11 20h1v2h-1zM11 24h1v2h-1zM24 16h1v2h-1zM24 20h1v2h-1zM24 24h1v2h-1z" fill="{W}"/><path d="M14 16h8v10h-8z" fill="{I2}"/><path d="M16 17l5 4-5 4z" fill="{R}"/>',
    'audio': f'<path d="M15 27V15l8-2v12" stroke="{K}" stroke-width="2" fill="none"/><path d="M11 25h5v4h-5zM19 23h5v4h-5z" fill="{B}" stroke="{K}"/>',
    'archive': f'<path d="M16 4h2v2h-2zM18 6h2v2h-2zM16 8h2v2h-2zM18 10h2v2h-2zM16 12h2v2h-2zM18 14h2v2h-2z" fill="{K}"/><path d="M15 17h6v9h-6z" fill="{L}" stroke="{K}"/><path d="M17 22h2v2h-2z" fill="{K}"/>',
    'program': f'<path d="M9 13h18v15H9z" fill="{I2}" stroke="{K}"/><path d="M9 13h18v4H9z" fill="{L}" stroke="{K}"/><path d="M12 20l3 2-3 2M17 25h6" stroke="{K}" fill="none"/>',
    'text': f'<path d="M11 15h14M11 19h14M11 23h14M11 27h8" stroke="{M}"/>',
}
PAGE = f'<path d="M7 3h15l7 7v23H7z" fill="{W}" stroke="{K}"/><path d="M8 32h20v1H8z" fill="{I2}"/><path d="M22 3v7h7" fill="{I2}" stroke="{K}"/>'
THING = {
    'drive': f'<path d="M7 8h22l4 12H3z" fill="{U}" stroke="{K}"/><path d="M3 20h30v10H3z" fill="{L}" stroke="{K}"/><path d="M7 25h12" stroke="{K}" stroke-width="2"/><path d="M26 24h3v3h-3z" fill="#86e0ff" stroke="{K}"/>',
    'recent': f'<path d="M13 3h10l6 4 4 6v10l-4 6-6 4H13l-6-4-4-6V13l4-6z" fill="{W}" stroke="{K}"/><path d="M18 6v2M18 28v2M6 18h2M28 18h2" stroke="{K}" stroke-width="2"/><path d="M18 11v8h6" stroke="{B}" stroke-width="2.600" fill="none"/>',
    'user-trash': THINGS['trash'],
    'user-trash-full': f'<path d="M9 8l3-6 5 2 5-3 6 7z" fill="{W}" stroke="{K}"/><path d="M8 11h20l-2 22H10z" fill="#dfeeff" stroke="{K}"/><path d="M6 7h24v4H6z" fill="{L}" stroke="{K}"/><path d="M13 14l1 16M18 14v16M23 14l-1 16" stroke="{M}"/>',
}

# The small ones, a letter for each square. By night their line is paler (apps.thing in theme.json), or they fall apart in a dark list.
INK = {'K': '{{thing}}', 'k': K, 'w': W, 'i': I2, 'e': I3, 'v': L, 'V': V, 'u': U, 'r': R, 'p': P, 'b': B, 'm': M, 'y': Y}
SMALL = {   # for 16 to 32 px, and for the column of places
    'folder': ('''................
................
.KKKKK..........
KuuuuuKKKKKKK...
KuuuuuuuuuuuKKK.
KvvvvvvvvvvvKVK.
KvvvvvvvvvvvKVK.
KvvvvvvvvvvvKVK.
KvvvvvvvvvvvKVK.
KvvvvvvvvvvvKVK.
KvvvvvvvvvvvKVK.
KvvvvvvvvvvvKVK.
KvvvvvvvvvvvKK..
KKKKKKKKKKKKK...''', (4, 6), '''.............
KKKKK........
KuuuuKKKKKK..
KuuuuuuuuuKKK
KvvvvvvvvvKVK
KvvvvvvvvvKVK
KvvvvvvvvvKVK
KvvvvvvvvvKVK
KvvvvvvvvvKVK
KvvvvvvvvvKVK
KvvvvvvvvvKK.
KKKKKKKKKKK..''', (3, 4)),
    'file': ('''..KKKKKKKK......
..KwwwwwwKK.....
..KwwwwwwKiK....
..KwwwwwwKiiK...
..KwwwwwwKKKK...
..KwwwwwwwwwK...
..KwwwwwwwwwK...
..KwwwwwwwwwK...
..KwwwwwwwwwK...
..KwwwwwwwwwK...
..KwwwwwwwwwK...
..KwwwwwwwwwK...
..KwwwwwwwwwK...
..KiiiiiiiiiK...
..KKKKKKKKKKK...''', (5, 7), '', (0, 0)),
    'home': ('''.......KK.......
......KppK......
.....KppppK.KKK.
....KppppppKKpK.
...KppppppppKpK.
..KppppppppppKK.
.KppppppppppppK.
KppppppppppppppK
KKKwwwwwwwwwwKKK
..KwwwKKKKwwwK..
..KwwwKbbKwwwK..
..KwwwKbbKwwwK..
..KwwwKbbKwwwK..
..KiiiKbbKiiiK..
..KKKKKKKKKKKK..''', None, '''......K......
.....KpK.KK..
....KpppKpK..
...KpppppKK..
..KpppppppK..
.KpppppppppK.
KKKKKKKKKKKKK
..KwwwwwwwK..
..KwwKKKwwK..
..KwwKbKwwK..
..KiiKbKiiK..
..KKKKKKKKK..''', None),
    'desktop': ('''.KKKKKKKKKKKKK..
.KuuuuuuuuuuuK..
.KueeeeeeeeeuK..
.KueeeewewewuK..
.KueeeeewwweuK..
.KueeewwwwwwuK..
.KueeeeewwweuK..
.KueeeewewewuK..
.KuuuuuuuuuuuK..
.KKKKKKKKKKKKK..
....KvvvvvK.....
KKKKKKKKKKKKKKK.
KvvvvvvvvvvvvvK.
KvvvvvvvvvKKKvK.
KKKKKKKKKKKKKKK.''', None, '''.KKKKKKKKKKK.
.KuuuuuuuuuK.
.KueeeweeeuK.
.KuewewewuuK.
.KueewwweeuK.
.KuewewewuuK.
.KueeeweeeuK.
.KKKKKKKKKKK.
KKKKKKKKKKKKK
KvvvvvvvKKKvK
KKKKKKKKKKKKK''', None),
    'trash': ('''.....KKKKK......
.KKKKKKKKKKKKK..
.KvvvvvvvvvvvK..
.KKKKKKKKKKKKK..
..KiiiiiiiiiK...
..KimiiimiimK...
..KimiiimiimK...
..KimiiimiimK...
..KimiiimiimK...
...KmiimiimK....
...KmiimiimK....
...KmiimiimK....
...KiiiiiiiK....
...KKKKKKKKK....''', None, '''....KKKKK....
.KKKKKKKKKKK.
.KvvvvvvvvvK.
.KKKKKKKKKKK.
..KiiiiiiiK..
..KimimimiK..
..KimimimiK..
..KimimimiK..
..KimimimiK..
..KimimimiK..
..KiiiiiiiK..
..KKKKKKKKK..''', None),
    'drive': ('''................
................
...KKKKKKKKKK...
...KuuuuuuuuK...
..KuuuuuuuuuuK..
..KuuuuuuuuuuK..
.KuuuuuuuuuuuuK.
.KKKKKKKKKKKKKK.
.KvvvvvvvvvvvvK.
.KvKKKKKvvvbbvK.
.KvvvvvvvvvbbvK.
.KVVVVVVVVVVVVK.
.KKKKKKKKKKKKKK.''', None, '''.............
..KKKKKKKKK..
..KuuuuuuuK..
.KuuuuuuuuuK.
.KuuuuuuuuuK.
KKKKKKKKKKKKK
KvvvvvvvvvvvK
KvKKKKvvvbbvK
KvvvvvvvvbbvK
KVVVVVVVVVVVK
KKKKKKKKKKKKK''', None),
    'recent': ('''....KKKKKKK.....
...KwwwKwwwK....
..KwwwwwwwwwK...
.KwwwwwbwwwwwK..
KwwwwwwbwwwwwwK.
KwwwwwwbwwwwwwK.
KwwwwwwbwwwwwwK.
KKwwwwwbbbbwwKK.
KwwwwwwwwwwwwwK.
KwwwwwwwwwwwwwK.
KwwwwwwwwwwwwwK.
.KwwwwwwwwwwwK..
..KiwwwwwwwiK...
...KiiiKiiiK....
....KKKKKKK.....''', None, '''....KKKKK....
..KKwwKwwKK..
.KwwwwwwwwwK.
.KwwwwbwwwwK.
KwwwwwbwwwwwK
KwwwwwbwwwwwK
KKwwwwbbbbwKK
KwwwwwwwwwwwK
KwwwwwwwwwwwK
.KwwwwwwwwwK.
.KiwwwwwwwiK.
..KKiiKiiKK..
....KKKKK....''', None),
}
TINY = {   # what stands on a small folder or page
    'documents': '#####|.....|#####|.....|###..', 'download': '..#..|..#..|#####|.###.|..#..', 'pictures': '.....|.#...|###.#|#####|#####', 'music': '.####|.#..#|.#..#|##.##|##.##',
    'videos': '##...|####.|#####|####.|##...', 'games': '.....|#####|#.#.#|#####|#...#',
    'code': '.#.#.|#...#|#...#|#...#|.#.#.', 'templates': '#.#.#|.....|#...#|.....|#.#.#', 'share': '...##|.#.##|##...|.#.##|...##', 'star': '..#..|#####|.###.|.###.|.#.#.',
    'image': '...#.|.#...|###.#|#####|#####', 'video': '##...|####.|#####|####.|##...', 'audio': '.####|.#..#|.#..#|##.##|##.##', 'archive': '..#..|.#...|..#..|.###.|.###.',
    'program': '#.#.#|.###.|##.##|.###.|#.#.#', 'text': '#####|.....|#####|.....|###..',
}
PAINT = {'image': 'r', 'video': 'r', 'audio': 'b', 'archive': 'V', 'code': 'b', 'program': 'b', 'text': 'm'}

def speaker(rest): return [(a + b).ljust(12, '.') for a, b in zip(('....K', '...KK', 'KKKeK', 'KeeeK', 'KeeeK', 'KeeeK', 'KKKeK', '...KK', '....K'), rest)]
def battery(inside, nub='KK'): return ['KKKKKKKKKK..', 'K........K..'] + [f'K{row}{nub}K' if nub != 'K' else f'K{row}K..' for row in inside] + ['K........K..', 'KKKKKKKKKK..']
def cells(n, c='b'): return ['.' + ' '.join(c if i < n else 'o' for i in range(4)).replace(' ', '.')[:7]] * 4
def bars(n): return [''.join((('b' if i < n else 'o') if 11 - y <= h else '.') * 2 + '.' for i, h in enumerate((3, 5, 8, 11)))[:12] for y in range(11)]
def shield(rows): return ['KKKKKKKKKKK'] + [f'K{r}K' for r in rows] + ['.KiiiiiiiK.', '..KiiiiiK..', '...KKiKK...', '.....K.....']
NONE = [''] * 9
SIGNS = {   # K line, e and b fills, i pale, o what is not lit, r hot, p soft pink, y butter
    'vol0': speaker(NONE), 'vol1': speaker(['', '', '', '..K', '..K', '..K', '', '', '']), 'vol2': speaker(['', '....K', '....K', '..K.K', '..K.K', '..K.K', '....K', '....K', '']),
    'vol3': speaker(['....K', '.....K', '...K..K', '..K.K.K', '..K.K.K', '..K.K.K', '...K..K', '.....K', '....K']),
    'mute': speaker(['', '', '..r...r', '...r.r', '....r', '...r.r', '..r...r', '', '']),
    'bat1': battery(cells(1)), 'bat2': battery(cells(2)), 'bat3': battery(cells(3)), 'bat4': battery(cells(4)), 'batlow': battery(cells(1, 'r')),
    'charge': battery(['....yy..', '..yyy...', '...yyy..', '..yy....']),
    'wifi1': bars(1), 'wifi2': bars(2), 'wifi3': bars(3), 'wifi4': bars(4),
    'offline': [''.join('r' if x in (y, y + 1) else c for x, c in enumerate(row)) for y, row in enumerate(bars(0))],
    'wired': '..K..K..K..|..K..K..K..|KKKKKKKKKKK|KeeeeeeeeeK|KeeeeeeeeeK|KeeeeeeeeeK|.KKeeeeeKK.|...KKKKK...|.....K.....|.....K.....|.....KKKKKK'.split('|'),
    'bell': '.....KK.....|...KKiiKK...|..KiiiiiiK..|..KiiiiiiK..|..KiiiiiiK..|..KiiiiiiK..|.KiiiiiiiiK.|.KiiiiiiiiK.|KKKKKKKKKKKK|............|....KKKK....'.split('|'),
    'bellnew': '.....KK.....|...KKppKK...|..KppppppK..|..KppppppK..|..KppppppK..|..KppppppK..|.KppppppppK.|.KppppppppK.|KKKKKKKKKKKK|............|....KKKK....'.split('|'),
    'quiet': 'rr...KK.....|.rrKKiiKK...|..rriiiiiK..|..KrriiiiK..|..KirriiiK..|..KiirriiK..|.KiiiirriiK.|.KiiiiirriK.|KKKKKKKKrrKK|.........rr.|....KKKK..rr'.split('|'),
    'play': 'KK.........|KbKK.......|KbbbKK.....|KbbbbbKK...|KbbbbbbbKK.|KbbbbbKK...|KbbbKK.....|KbKK.......|KK.........'.split('|'),
    'pause': 'KKKK..KKKK|KbbK..KbbK|KbbK..KbbK|KbbK..KbbK|KbbK..KbbK|KbbK..KbbK|KbbK..KbbK|KbbK..KbbK|KbbK..KbbK|KKKK..KKKK'.split('|'),
    'rec': '...KKKK...|.KKrrrrKK.|.KrrrrrrK.|KrrrrrrrrK|KrrrrrrrrK|KrrrrrrrrK|KrrrrrrrrK|.KrrrrrrK.|.KKrrrrKK.|...KKKK...'.split('|'),
    'awake': '...K..K....|..K..K.....|...K..K....|...........|KKKKKKKKK..|KeeeeeeeKKK|KeeeeeeeK.K|KeeeeeeeK.K|KeeeeeeeKKK|.KeeeeeK...|KKKKKKKKK..'.split('|'),
    'timer': '...KKKKK...|.....K.....|..KKKKKKK..|.KiiiiiiiK.|KiiiibiiiiK|KiiiibiiiiK|KiiiibbbiiK|KiiiiiiiiiK|KiiiiiiiiiK|.KiiiiiiiK.|..KKKKKKK..'.split('|'),
    'update': '.....K.....|....KbK....|...KbbbK...|..KbbbbbK..|.KKKbbbKKK.|...KbbbK...|...KbbbK...|...KKKKK...|K.........K|K.........K|KKKKKKKKKKK'.split('|'),
    'down': '...KKK...|...KbK...|...KbK...|...KbK...|KKKKbKKKK|.KbbbbbK.|..KbbbK..|...KbK...|....K....'.split('|'),
    'fast': '......KK..|.....KyK..|....KyyK..|...KyyK...|..KyyyKKKK|.KyyyyyyK.|KKKKyyyK..|...KyyK...|..KyyK....|..KyK.....|..KK......'.split('|'),
    'saver': '........KKK|.....KKKeeK|...KKeeeebK|..KeeeeebeK|.KeeeeebeK.|.KeeeebeeK.|.KeeebeeK..|.KeebeeKK..|.KKbKKK....|.K.........|K..........'.split('|'),
    'settings': '....KKK....|.KK.KeK.KK.|.KeKKeKKeK.|..KeeeeeK..|KKKeKKKeKKK|KeeeK.KeeeK|KKKeKKKeKKK|..KeeeeeK..|.KeKKeKKeK.|.KK.KeK.KK.|....KKK....'.split('|'),
    'btlink': '.....K.....|.....KK....|b.K..K.K..b|...K.K..K..|....KKKK...|b....KK...b|....KKKK...|...K.K..K..|b.K..K.K..b|.....KK....|.....K.....'.split('|'),
    'vpn': shield(['iiiiiiiii', 'iiiibbiii', 'iiibiibii', 'iiibiibii', 'iibbbbbbi', 'iibbbbbbi']), 'vpnoff': [r.replace('i', '.') for r in shield(['.' * 9] * 6)],
    'vpnwait': shield(['iiiiiiiii'] * 3 + ['ibiibiibi'] + ['iiiiiiiii'] * 2), 'vpnblock': shield(['iiiiiiiii', 'irriiirri', 'iirrirrii', 'iiirrriii', 'iirrirrii', 'irriiirri']),
}
DARK = {'K': '#eaf5ff', 'e': '#4d8fd8', 'b': '#8fd0ff', 'i': '#22367f', 'o': '#5f78ca', 'r': '#ff5f8f', 'p': '#ff8fb0', 'y': '#ffe08a'}
PALE = {'K': K, 'e': I3, 'b': B, 'i': '#dff3ff', 'o': '#9db4dd', 'r': '#d5205c', 'p': '#ff9ab5', 'y': '#ffcf4d'}


def runs(at, ink=lambda c: c):
    """The squares {(x, y): colour} as paths, one for each colour, a row at a time."""
    paths = {}
    for (x, y), c in sorted(at.items(), key=lambda s: (s[0][1], s[0][0])):
        row = paths.setdefault(ink(c), [])
        if row and row[-1][1] == y and row[-1][0] + row[-1][2] == x: row[-1][2] += 1
        else: row.append([x, y, 1])
    return ''.join(f'<path fill="{c}" d="{"".join(f"M{x} {y}h{n}v1h-{n}z" for x, y, n in rows)}"/>' for c, rows in paths.items())
def page(body, view, size=''): return f'<svg xmlns="http://www.w3.org/2000/svg" {size}viewBox="{view}" shape-rendering="crispEdges">{body}</svg>\n'
def squares(im): return {(x, y): '#%02x%02x%02x' % im.getpixel((x, y))[:3] for x in range(im.width) for y in range(im.height) if im.getpixel((x, y))[3] > 127}
def mapped(rows, dx=0, dy=0): return {(x + dx, y + dy): c for y, row in enumerate(rows) for x, c in enumerate(row) if c != '.'}
def around(at): return {(x + i, y + j) for x, y in at for i in (-1, 0, 1) for j in (-1, 0, 1)} - at.keys()
def thick(at):
    """A front gets three squares of depth to the right and below, lavender in shadow, with a line around it all."""
    side = {(x + d, y + d) for x, y in at for d in (1, 2, 3)} - at.keys()
    inner = {(x, y): V for x, y in side if all((x + i, y + j) in side or (x + i, y + j) in at for i, j in ((1, 0), (0, 1), (1, 1)))}
    return {**{p: K for p in side}, **inner, **at}

if __name__ == '__main__':
    for d in (HERE / 'icons', HERE / 'signs', FILES): d.mkdir(parents=True, exist_ok=True)
    for name, body in {**APPS, 'dolphin': FOLDER + ON['doc']}.items():
        at = squares(svg(36, body)); at = at if name == 'dolphin' else thick(at)
        assert all(0 <= a < 36 for p in at for a in p), name
        for file, look in ((name, at), (f'{name}-on', {**{p: W for p in around(at)}, **at})):
            (HERE / f'icons/{file}.svg').write_text(page(runs(look), '0 0 36 36', 'width="36" height="36" '))
    for name, rows in SIGNS.items():
        wide, high = max(map(len, rows)), len(rows)
        assert wide <= 12 and high <= 12, name
        at = mapped(rows, (12 - wide) // 2, (12 - high) // 2)
        for file, ink in ((name, DARK), (f'{name}-ink', PALE)): (HERE / f'signs/{file}.svg').write_text(page(runs(at, ink.get), '0 0 12 12', 'width="24" height="24" '))

    # 40 squares for a thing of 36: at 80 px each is two pixels, as on the desktop.
    big = lambda body: page(body, '-2 -2 40 40')
    out = {'folder': big(FOLDER + '<!-- sign -->'), 'file': big(PAGE + '<!-- sign -->'), **{k: big(v) for k, v in THING.items()}, **ON_FOLDER, **ON_PAGE}
    for name, (small, sign, column, stands) in SMALL.items():
        # The house and the computer are things of their own.
        for kind in {'folder': ['', *(k for k in ON_FOLDER if k not in SMALL)], 'file': [*ON_PAGE, 'code']}.get(name, ['']):
            tiny, paint = TINY[kind].split('|') if kind else [], PAINT[kind] if name == 'file' else 'k'
            put = lambda rows, corner: mapped(rows.split('\n')) | {p: paint for p in mapped(tiny, *(corner or (0, 0)))}
            called = f'file-{kind}' if name == 'file' else kind or name
            out[f'small-{called}'] = page(runs(put(small, sign), INK.get), '0 0 16 16')
            if column: out[f'place-{called}'] = page(runs(put(column, stands), INK.get), '0 0 13 13')
    for name, text in out.items(): (FILES / f'{name}.svg').write_text(text)
    print(len(APPS) + 1, 'emblems,', len(SIGNS), 'signs,', len(out), 'drawings for files')
