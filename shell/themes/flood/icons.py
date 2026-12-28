#!/usr/bin/env python3
"""Draws what other programs show too: icons/ (the emblems of the programs, a black shape on a sheet of colour with a light
behind it; with -on the one that is chosen) and apps/icons/flood/ (folders, files, and the line signs beside places).
usage: icons.py      What is written {{so}} is a colour of `apps` in theme.json, see tools/render.py. The signs on folders are those of apps/icons/."""
import re
from pathlib import Path

HERE = Path(__file__).resolve().parent
ALL = HERE.parents[2] / 'apps/icons'
FILES = ALL / 'flood'
K, W = '#0d0304', '#fff4ea'
RED, BLUE, ROSE, BONE, SUN, GREEN, FIRE = '#ee2413', '#3f9fe6', '#e0247f', '#c9c2b8', '#f5b81f', '#6fbf4b', '#ff7a1a'

# Each sheet is cut a little otherwise.
SHEETS = ('M4 6L43 3L45 43L3 45Z', 'M3 4L45 5L43 45L5 43Z', 'M5 3L44 6L45 44L3 42Z', 'M3 6L42 4L45 45L6 44Z')
APPS = {   # the colour of the sheet, the black shape, what is cut out of it
    'bitwarden': (BLUE, 'M10 9L38 8V25Q37 35 24 41Q11 35 10 25Z', f'<path d="M24 14L33 13.500V25Q32 30.500 24 35Z" fill="{BLUE}"/>'),
    'blender': (FIRE, 'M22 8L41 22Q44 38 27 39Q12 39 12 28L4 28L16 20H9V15H26Z', f'<path d="M27 21a8 7.500 0 1 0 .1 0" fill="{W}"/><path d="M27 25a4 3.700 0 1 0 .1 0" fill="{K}"/>'),
    'brave': (RED, 'M15 7H33L38 13L41 14L37 32L24 42L11 32L7 14L10 13Z', f'<path d="M13 17L22 20L20 25L14 22ZM35 17L26 20L28 25L34 22ZM20 31L24 28L28 31L24 35Z" fill="{W}"/>'),
    'claude': (FIRE, 'M24 5L27 18L36 9L31 20L43 19L32 25L42 32L30 30L34 41L25 32L20 43L20 31L9 38L16 28L5 26L16 22L8 13L20 19Z', ''),
    'code': (BLUE, 'M34 6L42 10V38L34 42L18 28L11 33.500L7 31V17L11 14.500L18 20Z', f'<path d="M33 17V31L24 24Z" fill="{BLUE}"/><path d="M11 20V28L15 24Z" fill="{BLUE}"/>'),
    'dolphin': (BONE, 'M6 11H20L23 16H42V39H6Z', f'<path d="M10 21H38V24H10Z" fill="{BONE}"/>'),
    'editor': (GREEN, 'M11 6H31L38 13V42H11Z', f'<path d="M16 18H33V21H16ZM16 25H33V28H16ZM16 32H26V35H16Z" fill="{GREEN}"/>'),
    'heroic': (ROSE, 'M24 5L29 11V26H37V32H28V36L31 41H17L20 36V32H11V26H19V11Z', f'<path d="M23 12H25V26H23Z" fill="{ROSE}"/>'),
    'kitty': (SUN, 'M7 8L17 14H31L41 8V40H7Z', f'<path d="M12 21L19 26L12 31M22 32H34" stroke="{SUN}" stroke-width="3.600" fill="none"/>'),
    'lutris': (RED, 'M14 13H34Q42 14 43 30Q43 38 37 37L31 31H17L11 37Q5 38 5 30Q6 14 14 13Z', f'<path d="M15 17H18V20H21V23H18V26H15V23H12V20H15ZM31 17.500a2.500 2.500 0 1 0 .1 0M35 22a2.500 2.500 0 1 0 .1 0" fill="{W}"/>'),
    'mpv': (ROSE, 'M24 6a18 18 0 1 0 .1 0', f'<path d="M19 15L34 24L19 33Z" fill="{W}"/>'),
    'mullvad': (SUN, 'M11 21Q11 8 24 8Q37 8 37 21L43 26L39 38H9L5 26Z', f'<path d="M20 11H28V19H20Z" fill="{SUN}"/><path d="M15 27H20V31H15ZM28 27H33V31H28Z" fill="{W}"/>'),
    'obs': (BONE, 'M24 6a18 18 0 1 0 .1 0', f'<path d="M24 11a7 7 0 1 0 .1 0M16 23a7 7 0 1 0 .1 0M31.500 23a7 7 0 1 0 .1 0" fill="{BONE}"/><path d="M24 15a3 3 0 1 0 .1 0M16 27a3 3 0 1 0 .1 0M31.500 27a3 3 0 1 0 .1 0" fill="{K}"/>'),
    'qbittorrent': (GREEN, 'M19 6H29V20H38L24 34L10 20H19ZM8 36H40V42H8Z', ''),
    'settings': (BONE, 'M20 5H28V11L33 13L37 9L42 15L38 19L39 21H44V28H39L37 32L41 36L35 41L31 37L28 38V43H20V38L16 37L12 41L6 35L10 31L9 28H4V20H9L11 16L7 12L13 7L17 11L20 10Z', f'<path d="M24 16a8 8 0 1 0 .1 0" fill="{BONE}"/><path d="M24 20.500a3.500 3.500 0 1 0 .1 0" fill="{K}"/>'),
    'steam': (BLUE, 'M31 7a10 10 0 1 1 -1 20L23 33a7.500 7.500 0 1 1 -8 -6.500L21 18A10 10 0 0 1 31 7Z', f'<path d="M31 12a5 5 0 1 0 .1 0M16 30.500a3 3 0 1 0 .1 0" fill="{BLUE}"/>'),
}

def emblem(i, colour, shape, inside, on):
    sheet = SHEETS[i % 4]
    rim = f'<path d="{sheet}" fill="{K}" stroke="{K}" stroke-width="5"/><path d="{sheet}" fill="{W}" stroke="{W}" stroke-width="2.600"/>' if on else ''
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48" width="48" height="48">{rim}<path d="{sheet}" fill="{colour}" stroke="{K}" stroke-width="{0 if on else 2}"/><path d="M24 8a16 16 0 1 0 .1 0" fill="{W}" fill-opacity=".26"/><path d="{shape}" fill="{K}"/>{inside}</svg>\n'

def svg(body): return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48">{body}</svg>\n'
EDGE = 'stroke="{{foldInk}}" stroke-width="2.500" stroke-linejoin="miter"'
THINGS = {
    # A folder is a window of the shell: a tab, a sheet of paper that looks out, the front.
    'folder': svg(f'<path d="M4 9L19 8L23 14L43 13V39H4Z" fill="{{{{foldBack}}}}" {EDGE}/><path d="M8 13.500L41 12L42 24H8Z" fill="{{{{paper}}}}" {EDGE}/><path d="M3 18.500L45 17L43.500 42L5 43Z" fill="{{{{fold}}}}" {EDGE}/><g fill="{{{{foldInk}}}}"><!-- sign --></g>'),
    'file': svg(f'<path d="M9 5L30 4L40 14L39 44L8 43Z" fill="{{{{paper}}}}" {EDGE}/><path d="M30 4V14H40Z" fill="{{{{fold}}}}" {EDGE}/><g fill="{{{{paperInk}}}}"><!-- sign --></g>'),
    'drive': svg(f'<path d="M11 11L37 10L44 28H4Z" fill="{{{{foldBack}}}}" {EDGE}/><path d="M4 27H44L43 39L5 40Z" fill="{{{{fold}}}}" {EDGE}/><path d="M10 32H24V35H10Z" fill="{{{{foldInk}}}}"/><path d="M36 30.500a3 3 0 1 0 .1 0" fill="{{{{paper}}}}"/>'),
    'recent': svg(f'<path d="M24 5a19 19 0 1 0 .1 0" fill="{{{{paper}}}}" {EDGE}/><path d="M24 12V25L33 30" fill="none" stroke="{{{{foldInk}}}}" stroke-width="4"/>'),
}
CAN = f'<path d="M9 14L39 13L36 43L13 44Z" fill="{{{{fold}}}}" {EDGE}/><path d="M18 19L19 38M24 19V38M30 19L29 38" stroke="{{{{foldInk}}}}" stroke-width="3" fill="none"/><path d="M5 9L43 8V14H5ZM19 4H29V9H19Z" fill="{{{{foldBack}}}}" {EDGE}/>'
THINGS |= {'user-trash': svg(CAN), 'user-trash-full': svg(f'<path d="M10 12L15 2L23 6L31 1L38 12Z" fill="{{{{paper}}}}" {EDGE}/>' + CAN)}
KINDS = {'image': 'kindPic', 'video': 'kindFilm', 'audio': 'kindSound', 'archive': 'kindPack'}      # on a page; the others are ink

# Beside places and in the small sizes: one line, as the signs of the shell are drawn (signs.js, 24 by 24).
LINES = {
    'home': 'M4 11L12 4L20 11M6 10V20H18V10M10 20V14H14V20', 'desktop': 'M3 5H21V16H3ZM8 20H16M12 16V20', 'templates': 'M4 4H20V20H4ZM4 9H20M10 9V20', 'star': 'M12 3L14.500 9.500H21L16 13.500L18 20L12 16L6 20L8 13.500L3 9.500H9.500Z',
    'share': 'M6 9.500a2.500 2.500 0 1 0 .1 0M18 3.500a2.500 2.500 0 1 0 .1 0M18 15.500a2.500 2.500 0 1 0 .1 0M8 11L16 7M8 13L16 17', 'documents': 'M5 3H14L19 8V21H5ZM8 12H16M8 16H16', 'download': 'M12 3V15M6 10L12 16L18 10M4 20H20',
    'program': 'M3 5H21V19H3ZM7 9L10 12L7 15M12 15H17', 'text': 'M5 3H14L19 8V21H5ZM8 12H16M8 16H16', 'archive': 'M4 4H20V9H4ZM5 9V20H19V9M10 13H14', 'drive': 'M6 5H18L21 14V19H3V14ZM3 14H21M7 16.500H10',
}
KIT = dict(re.findall(r'(\w+): "([^"]+)"', (HERE / 'signs.js').read_text()))
LINES |= {to: KIT[name] for to, name in {'folder': 'folder', 'pictures': 'pic', 'image': 'pic', 'music': 'note', 'audio': 'note', 'videos': 'film', 'video': 'film', 'games': 'pad', 'code': 'code', 'recent': 'clock', 'trash': 'bin'}.items()}
def lined(d, view, large, thick): return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{view}"><path transform="scale({large})" d="{d}" fill="none" stroke="{{{{thing}}}}" stroke-width="{thick}" stroke-linejoin="round" stroke-linecap="round"/></svg>\n'

if __name__ == '__main__':
    for d in HERE / 'icons', FILES: d.mkdir(parents=True, exist_ok=True)
    for i, (name, (colour, shape, inside)) in enumerate(APPS.items()):
        for file, on in ((name, False), (f'{name}-on', True)): (HERE / f'icons/{file}.svg').write_text(emblem(i, colour, shape, inside, on))
    out = dict(THINGS)
    for name, colour in KINDS.items(): out[name] = f'<g fill="{{{{{colour}}}}}">{(ALL / f"{name}.svg").read_text().strip()}</g>\n'
    files = ('image', 'video', 'audio', 'archive', 'code', 'program', 'text')
    for name, d in LINES.items():
        if name not in files or name == 'code': out[f'place-{name}'] = lined(d, '0 0 24 24', 1, 2)
        if name not in files or name == 'code': out[f'small-{name}'] = lined(d, '0 0 16 16', .6667, 2)
        if name in files: out[f'small-file-{name}'] = lined(d, '0 0 16 16', .6667, 2)
    for name, text in out.items(): (FILES / f'{name}.svg').write_text(text)
    print(len(APPS), 'emblems,', len(out), 'drawings for files')
