#!/usr/bin/env python3
"""Draws art/ of cold boot: folders, things, signs in two colours, and the snow, ice, stripes and shadow its windows are made of.
usage: draw.py      Needs rsvg-convert and pillow.
Every picture has one pixel for each pixel of the drawing; the shell shows it twice as large.
Only what repeats (snow, icicles, stripes, shadow) is saved twice as large already: a repeated picture cannot be scaled."""
import io, math, random, re, subprocess
from pathlib import Path
from PIL import Image

ART = Path(__file__).resolve().parent / 'art'
K, W, I2, I3, L, R, B, M, N = '#17245a', '#ffffff', '#bfe0ff', '#86c3f5', '#b6b4f2', '#ff5f8f', '#3a78d8', '#5d73ad', '#0b1440'

FOLDER = f'''<path d="M6 32h26v2H6z" fill="{N}" opacity=".35"/><path d="M29 5l4 3v21l-4 3z" fill="#7d79cf" stroke="{K}"/>
<path d="M4 10V7l8-3 3 3 14-4v3z" fill="#e4e2ff" stroke="{K}"/><path d="M4 11L29 5v22L4 33z" fill="{L}" stroke="{K}"/>
<path d="M5 12l23-5.5v3L5 15z" fill="#e4e2ff"/><path d="M5 27l23-5.5v5L5 32z" fill="#9b98e4"/>'''
ON = {   # what stands on a folder says what is in it
    '': '',
    'doc': f'<path d="M14 12h9l4 4v13H14z" fill="{W}" stroke="{K}"/><path d="M17 19h7M17 22h7M17 25h5" stroke="{M}"/>',
    'note': f'<path d="M18 25V14l8-2v11" stroke="{K}" stroke-width="2" fill="none"/><path d="M14 24h4v4h-4zM22 22h4v4h-4z" fill="{K}"/>',
    'pic': f'<path d="M12 14h15v13H12z" fill="{W}" stroke="{K}"/><path d="M14 16h11v9H14z" fill="{I3}"/><path d="M20 17h3v3h-3z" fill="{W}"/><path d="M14 25l4-5 3 3 2-2 2 4z" fill="{R}"/>',
    'down': f'<path d="M18 12h5v7h4l-6.5 7L14 19h4z" fill="{W}" stroke="{K}"/>',
    'film': f'<path d="M12 14h16v12H12z" fill="{K}"/><path d="M14 16h2v2h-2zM14 20h2v2h-2zM14 23h2v2h-2zM24 16h2v2h-2zM24 20h2v2h-2zM24 23h2v2h-2z" fill="{W}"/><path d="M18 16h4v8h-4z" fill="{I3}"/>',
    'flake': f'<path d="M20 12v16M13 16l14 8M27 16l-14 8" stroke="{W}" stroke-width="2"/>',
    'code': f'<path d="M17 14l-5 5 5 5M23 14l5 5-5 5" stroke="{K}" stroke-width="2" fill="none"/>',
    'home': f'<path d="M20 12l8 8h-2v8H14v-8h-2z" fill="{W}" stroke="{K}"/><path d="M18 22h4v6h-4z" fill="{R}"/>',
}
THINGS = {
    'term': f'<path d="M3 5h30v24H3z" fill="#dfeeff" stroke="{K}"/><path d="M6 8h24v17H6z" fill="{K}"/><path d="M9 12l4 3-4 3M15 20h6" stroke="#86e0ff" stroke-width="2" fill="none"/><path d="M12 29h12v3H12z" fill="{L}" stroke="{K}"/>',
    'globe': f'<path d="M13 3h10l6 5 4 7v7l-4 6-6 5H13l-6-5-4-6v-7l4-7z" fill="{I3}" stroke="{K}"/><path d="M9 8l9-3 4 5-4 5-7 1-3 6-3-6zM22 17l8-1-2 9-6 5-3-6z" fill="{W}"/>',
    'trash': f'<path d="M8 11h20l-2 22H10z" fill="#dfeeff" stroke="{K}"/><path d="M6 7h24v4H6zM14 4h8v3h-8z" fill="{L}" stroke="{K}"/><path d="M13 14l1 16M18 14v16M23 14l-1 16" stroke="{M}"/>',
    'computer': f'<path d="M5 4h26v20H5z" fill="#e4e2ff" stroke="{K}"/><path d="M8 7h20v14H8z" fill="{I3}"/><path d="M18 8v12M12 11l12 6M24 11l-12 6" stroke="{W}"/><path d="M3 26h30v6H3z" fill="{L}" stroke="{K}"/><path d="M23 29h7" stroke="{K}"/>',
    'page': f'<path d="M7 3h15l7 7v23H7z" fill="{W}" stroke="{K}"/><path d="M22 3v7h7" fill="{I2}" stroke="{K}"/><path d="M11 15h14M11 19h14M11 23h14M11 27h8" stroke="{M}"/>',
    'film': f'<path d="M3 7h30v22H3z" fill="{K}"/><path d="M9 10h18v16H9z" fill="{I2}"/><path d="M15 13l8 5-8 5z" fill="{R}"/><path d="M5 10h2v3H5zM5 16h2v3H5zM5 22h2v3H5zM29 10h2v3h-2zM29 16h2v3h-2zM29 22h2v3h-2z" fill="{W}"/>',
    'picture': f'<path d="M3 5h30v26H3z" fill="{W}" stroke="{K}"/><path d="M6 8h24v20H6z" fill="{I3}"/><path d="M20 11h5v5h-5z" fill="{W}"/><path d="M6 28l8-10 6 6 4-4 6 8z" fill="{B}"/>',
    'message': f'<path d="M8 2h20l6 6v14l-6 6H18l-8 7v-7H8l-6-6V8z" fill="{I2}" stroke="{K}"/><path d="M16 7h4v10h-4zM16 20h4v4h-4z" fill="#d5205c"/>',
}
ACTS = {   # what the launcher can do, and the signs of the messages
    'gear': f'<path d="M15 3h6v4l4 2 3-3 4 4-3 3 1 2h3v6h-3l-1 2 3 3-4 4-3-3-4 2v4h-6v-4l-4-2-3 3-4-4 3-3-1-2H3v-6h3l1-2-3-3 4-4 3 3 4-2z" fill="{L}" stroke="{K}"/><path d="M12 12h2v2h-2z" fill="#e4e2ff"/><path d="M15 13h6l2 2v6l-2 2h-6l-2-2v-6z" fill="{W}" stroke="{K}"/>',
    'lock': f'<path d="M11 16V8l3-4h8l3 4v8" stroke="{K}" stroke-width="5" fill="none"/><path d="M11 16V8l3-4h8l3 4v8" stroke="#dfeeff" stroke-width="3" fill="none"/><path d="M6 15h24v18H6z" fill="{I3}" stroke="{K}"/><path d="M7 16h22v3H7z" fill="{W}"/><path d="M16 21h4v3h-1v5h-2v-5h-1z" fill="{K}"/>',
    'key': f'<path d="M7 9h8l4 4v2h14v6h-3v4h-4v-4h-3v3h-4v-3l-4 4H7l-4-4v-8z" fill="{L}" stroke="{K}"/><path d="M8 14h5v7H8z" fill="{W}" stroke="{K}"/><path d="M19 16h13v2H19z" fill="#e4e2ff"/>',
    'sun': f'<path d="M18 2v5M18 29v5M2 18h5M29 18h5M6 6l4 4M26 26l4 4M30 6l-4 4M10 26l-4 4" stroke="{K}" stroke-width="5"/><path d="M18 3v5M18 28v5M3 18h5M28 18h5M7 7l4 4M25 25l4 4M29 7l-4 4M11 25l-4 4" stroke="{R}" stroke-width="3"/><path d="M14 9h8l5 5v8l-5 5h-8l-5-5v-8z" fill="{R}" stroke="{K}"/><path d="M14 12h5v2h-3v4h-2z" fill="#ffd9e5"/>',
    'night': f'<path d="M15 3h7l-5 6v9l6 6h9l-4 6-6 3h-8l-7-4-4-7V13l5-7z" fill="{I3}" stroke="{K}"/><path d="M12 8l-4 6v7" stroke="{W}" stroke-width="2" fill="none"/><path d="M27 5v7M23.500 8.500h7" stroke="{W}" stroke-width="1"/><path d="M26 6h2v2h2v2h-2v2h-2v-2h-2V8h2z" fill="{W}"/>',
    'sleep': f'<path d="M12 6h5l-4 6v8l5 5h8l-4 5-5 3h-6l-6-3-3-6v-8l4-7z" fill="{I3}" stroke="{K}"/><path d="M19 13h8l-8 8h8M27 3h6l-6 6h6" stroke="{B}" stroke-width="2" fill="none"/>',
    'cup': f'<path d="M25 15h4l3 3v4l-3 3h-4" fill="none" stroke="{K}" stroke-width="5"/><path d="M25 15h4l3 3v4l-3 3h-4" fill="none" stroke="{L}" stroke-width="3"/><path d="M4 13h22v14l-4 5H8l-4-5z" fill="{W}" stroke="{K}"/><path d="M5 14h20v4H5z" fill="{L}"/><path d="M10 9V5M15 9V3M20 9V5" stroke="{I3}" stroke-width="2"/>',
    'sound': f'<path d="M3 13h8l9-9v28l-9-9H3z" fill="{I3}" stroke="{K}"/><path d="M4 14h7v3H4z" fill="{W}"/><path d="M24 13v10M28 10v16M32 7v22" stroke="{B}" stroke-width="2"/>',
    'bars': f'<path d="M3 25h5v7H3zM11 19h5v13h-5zM19 12h5v20h-5zM27 4h5v28h-5z" fill="{B}" stroke="{K}"/><path d="M4 26h1v5H4zM12 20h1v11h-1zM20 13h1v18h-1zM28 5h1v26h-1z" fill="{I2}"/>',
    'tooth': f'<path d="M13 3h10l5 6v18l-5 6H13l-5-6V9z" fill="{B}" stroke="{K}"/><path d="M12 13l11 9-5 5V9l5 5-11 9" stroke="{W}" stroke-width="2" fill="none"/>',
    'shield': f'<path d="M18 3l13 4v12l-5 8-8 6-8-6-5-8V7z" fill="{I3}" stroke="{K}"/><path d="M18 4l12 4v11l-4 7-8 6z" fill="{B}"/><path d="M12 17l5 5 8-9" stroke="{W}" stroke-width="3" fill="none"/>',
    'bell': f'<path d="M7 26V13l5-7h12l5 7v13l3 3H4z" fill="#ffd9e5" stroke="{K}"/><path d="M11 13l3-4" stroke="{W}" stroke-width="2"/><path d="M8 24h20v2H8z" fill="{R}"/><path d="M14 30h8v3h-8z" fill="{L}" stroke="{K}"/><path d="M16 2h4v4h-4z" fill="{L}" stroke="{K}"/>',
    'timer': f'<path d="M12 4h12l8 8v12l-8 8H12l-8-8V12z" fill="{W}" stroke="{K}"/><path d="M14 7h8l7 7v8l-7 7h-8l-7-7v-8z" fill="none" stroke="{I2}"/><path d="M18 9v10h7" stroke="{B}" stroke-width="3" fill="none"/><path d="M18 5v2M18 29v2M5 18h2M29 18h2" stroke="{K}" stroke-width="2"/>',
    'camera': f'<path d="M11 10l3-5h8l3 5" fill="{L}" stroke="{K}"/><path d="M3 10h30v20H3z" fill="#dfeeff" stroke="{K}"/><path d="M4 11h28v4H4z" fill="{L}"/><path d="M15 13h6l4 4v6l-4 4h-6l-4-4v-6z" fill="{K}"/><path d="M15 17h6v6h-6z" fill="{I3}"/><path d="M15 17h3v3h-3z" fill="{W}"/><path d="M27 12h3v2h-3z" fill="{R}"/>',
    'drop': f'<path d="M24 3h5l4 4v5l-5 5-9-9z" fill="{L}" stroke="{K}"/><path d="M17 9l10 10" stroke="{K}" stroke-width="3"/><path d="M18 12l6 6-12 12H6v-6z" fill="{W}" stroke="{K}"/><path d="M12 19l9 0-10 10H7v-5z" fill="{R}"/><path d="M4 31h3v3H4z" fill="{R}"/>',
    'face': f'<path d="M12 3h12l9 9v12l-9 9H12l-9-9V12z" fill="#ffd9e5" stroke="{K}"/><path d="M12 12h3v5h-3zM21 12h3v5h-3z" fill="{K}"/><path d="M10 21l4 4h8l4-4" stroke="{K}" stroke-width="2" fill="none"/><path d="M7 18h4v2H7zM25 18h4v2h-4z" fill="{R}"/>',
    'words': f'<path d="M4 5h28v26H4z" fill="{W}" stroke="{K}"/><path d="M5 6h26v4H5z" fill="{I2}"/><path d="M10 14h16M18 14v13" stroke="{K}" stroke-width="3"/><path d="M8 27h5M23 27h5" stroke="{I3}" stroke-width="2"/>',
    'theme': f'<path d="M5 9h22v22H5z" fill="{L}" stroke="{K}"/><path d="M9 5h22v22H9z" fill="{I3}" stroke="{K}"/><path d="M20 8v16M13 12l14 8M27 12l-14 8" stroke="{W}" stroke-width="2"/>',
    'out': f'<path d="M4 3h18v30H4z" fill="{L}" stroke="{K}"/><path d="M4 3l11 4v26L4 33z" fill="#e4e2ff" stroke="{K}"/><path d="M11 18h2v3h-2z" fill="{K}"/><path d="M17 15h8v-5l8 8-8 8v-5h-8z" fill="{R}" stroke="{K}"/>',
    'again': f'<path d="M28 13a11 11 0 1 0 1 9" stroke="{K}" stroke-width="7" fill="none"/><path d="M28 13a11 11 0 1 0 1 9" stroke="{B}" stroke-width="5" fill="none"/><path d="M33 3v14H19z" fill="{B}" stroke="{K}"/>',
    'power': f'<path d="M11 8l-6 6v9l7 8h12l7-8v-9l-6-6" stroke="{K}" stroke-width="7" fill="none"/><path d="M11 8l-6 6v9l7 8h12l7-8v-9l-6-6" stroke="{R}" stroke-width="5" fill="none"/><path d="M15 2h6v16h-6z" fill="{R}" stroke="{K}"/>',
    'sum': f'<path d="M6 3h24v30H6z" fill="{L}" stroke="{K}"/><path d="M9 6h18v6H9z" fill="{I2}" stroke="{K}"/><path d="M9 15h4v4H9zM16 15h4v4h-4zM9 21h4v4H9zM16 21h4v4h-4zM9 27h4v4H9zM16 27h4v4h-4zM23 15h4v4h-4z" fill="{W}"/><path d="M23 21h4v10h-4z" fill="{R}"/>',
    'clip': f'<path d="M6 5h24v28H6z" fill="{L}" stroke="{K}"/><path d="M9 9h18v21H9z" fill="{W}"/><path d="M13 3h10v6H13z" fill="{I3}" stroke="{K}"/><path d="M12 14h12M12 18h12M12 22h12M12 26h7" stroke="{M}"/>',
    'plus': f'<path d="M5 3h18v30H5z" fill="{W}" stroke="{K}"/><path d="M8 9h4v4H8zM8 16h4v4H8z" fill="{I2}" stroke="{K}"/><path d="M14 11h6M14 18h6" stroke="{M}"/><path d="M22 18h5v5h5v5h-5v5h-5v-5h-5v-5h5z" fill="{B}" stroke="{K}"/>',
    'pad': f'<path d="M9 9h18l5 6 1 12-4 4-7-6h-8l-7 6-4-4 1-12z" fill="{L}" stroke="{K}"/><path d="M9 11h18v2H9z" fill="#e4e2ff"/><path d="M11 15h3v3h3v3h-3v3h-3v-3H8v-3h3z" fill="{K}"/><path d="M24 15h3v3h-3zM21 19h3v3h-3z" fill="{R}"/>',
    'alarm': f'<path d="M12 2h12l10 10v12L24 34H12L2 24V12z" fill="#d5205c" stroke="{K}"/><path d="M13 4h10l9 9" stroke="#ff9ab5" fill="none"/><path d="M16 8h4v12h-4zM16 23h4v4h-4z" fill="{W}"/>',
    'ask': f'<path d="M8 2h20l6 6v14l-6 6H18l-8 7v-7H8l-6-6V8z" fill="{I2}" stroke="{K}"/><path d="M12 11V9l2-2h7l3 3v3l-6 4v2" stroke="{K}" stroke-width="3" fill="none"/><path d="M16 22h4v3h-4z" fill="{K}"/>',
    'crystal': f'<path d="M18 2v32M4 10l28 16M32 10L4 26" stroke="{K}" stroke-width="5"/><path d="M13 4l5 5 5-5M13 32l5-5 5 5M4 16l7-2-2-7M32 16l-7-2 2-7M4 20l7 2-2 7M32 20l-7 2 2 7" stroke="{K}" stroke-width="4" fill="none"/><path d="M18 3v30M5 10.500l26 15M31 10.500l-26 15" stroke="{I3}" stroke-width="3"/><path d="M13 4l5 5 5-5M13 32l5-5 5 5M4 16l7-2-2-7M32 16l-7-2 2-7M4 20l7 2-2 7M32 20l-7 2 2 7" stroke="{W}" stroke-width="2" fill="none"/><path d="M16 16h4v4h-4z" fill="{W}"/>',
}
SMALL = {
    'up': f'<path d="M8 1l7 7h-4v6H5V8H1z" fill="{I3}" stroke="{K}"/>',
    'back': f'<path d="M1 8l7-7v4h7v6H8v4z" fill="{I3}" stroke="{K}"/>',
    'fwd': f'<path d="M15 8L8 1v4H1v6h7v4z" fill="{I3}" stroke="{K}"/>',
    'stop': f'<path d="M5 1h6l4 4v6l-4 4H5l-4-4V5z" fill="{R}" stroke="{K}"/><path d="M5 5l6 6M11 5l-6 6" stroke="{W}" stroke-width="2"/>',
    'again': f'<path d="M13 5a6 6 0 1 0 1 5" stroke="{B}" stroke-width="3" fill="none"/><path d="M15 1v7H8z" fill="{B}"/>',
    'home': f'<path d="M8 1l7 7h-2v7H3V8H1z" fill="#ff9ab5" stroke="{K}"/><path d="M6 10h4v5H6z" fill="{W}" stroke="{K}"/>',
    'prev': f'<path d="M2 3v10M14 3v10L4 8z" fill="{B}" stroke="{K}"/>',
    'play': f'<path d="M3 2v12l10-6z" fill="{B}" stroke="{K}"/>',
    'pause': f'<path d="M3 2h4v12H3zM9 2h4v12H9z" fill="{B}" stroke="{K}"/>',
    'next': f'<path d="M14 3v10M2 3v10l10-5z" fill="{B}" stroke="{K}"/>',
    'find': f'<path d="M4 1h5l3 3v5l-3 3H4L1 9V4z" fill="#dff3ff" stroke="{K}"/><path d="M11 11l4 4" stroke="{M}" stroke-width="3"/>',
    'vol': f'<path d="M1 5h4l5-4v14l-5-4H1z" fill="{I3}" stroke="{K}"/><path d="M12 5v6M14 3v10" stroke="{B}"/>',
    'mute': f'<path d="M1 5h4l5-4v14l-5-4H1z" fill="{I2}" stroke="{K}"/><path d="M11 5h1v1h-1zM12 6h1v1h-1zM13 7h1v1h-1zM14 8h1v1h-1zM15 9h1v1h-1zM15 5h1v1h-1zM14 6h1v1h-1zM12 8h1v1h-1zM11 9h1v1h-1z" fill="{R}"/>',
    'net': f'<path d="M1 13h3V9H1zM6 13h3V6H6zM11 13h3V2h-3z" fill="{B}" stroke="{K}"/>',
    'nonet': f'<path d="M1 13h3V9H1zM6 13h3V6H6zM11 13h3V2h-3z" fill="{W}" stroke="{M}"/>',
    'bell': f'<path d="M3 12V6l3-4h4l3 4v6h2v1H1v-1z" fill="#ffd9e5" stroke="{K}"/><path d="M6 14h4" stroke="{K}" stroke-width="2"/>',
    'quiet': f'<path d="M3 12V6l3-4h4l3 4v6h2v1H1v-1z" fill="{I2}" stroke="{K}"/><path d="M1 1l14 14" stroke="{R}" stroke-width="2"/>',
    'desk': f'<path d="M1 2h14v12H1z" fill="{W}" stroke="{K}"/><path d="M1 5h14" stroke="{K}"/>',
    'clock': f'<path d="M5 1h6l4 4v6l-4 4H5l-4-4V5z" fill="{W}" stroke="{K}"/><path d="M8 4v4h3" stroke="{B}" stroke-width="2" fill="none"/>',
    'lock': f'<path d="M5 7V4l2-2h2l2 2v3" stroke="{M}" stroke-width="2" fill="none"/><path d="M2 7h12v8H2z" fill="{I3}" stroke="{K}"/><path d="M7 10h2v3H7z" fill="{K}"/>',
    # what the bar tells: services/Marks.qml has the names
    'rec': f'<path d="M5 1h6l4 4v6l-4 4H5l-4-4V5z" fill="{R}" stroke="{K}"/><path d="M6 6h4v4H6z" fill="{W}"/>',
    'timer': f'<path d="M3 1h10v3L9 8l4 4v3H3v-3l4-4-4-4z" fill="{W}" stroke="{K}"/><path d="M5 13h6v1H5zM7 11h2v2H7zM6 4h4v1H6z" fill="{B}"/>',
    'awake': f'<path d="M1 6h10v6l-2 2H3l-2-2z" fill="{W}" stroke="{K}"/><path d="M11 7h3v4h-3" stroke="{K}" fill="none"/><path d="M4 1v3M8 1v3" stroke="{M}"/>',
    'update': f'<path d="M6 1h4v5h4l-6 6-6-6h4z" fill="{I3}" stroke="{K}"/><path d="M1 15h14" stroke="{K}"/>',
    **{f'bat{n}': f'<path d="M1 4h12v8H1z" fill="{W}" stroke="{K}"/><path d="M14 6h2v4h-2z" fill="{K}"/><path d="M2 5h{[2, 5, 8, 10][n - 1]}v6H2z" fill="{B}"/>' for n in (1, 2, 3, 4)},
    'batlow': f'<path d="M1 4h12v8H1z" fill="{W}" stroke="{K}"/><path d="M14 6h2v4h-2z" fill="{K}"/><path d="M2 5h2v6H2z" fill="{R}"/>',
    'charge': f'<path d="M1 4h12v8H1z" fill="{I2}" stroke="{K}"/><path d="M14 6h2v4h-2z" fill="{K}"/><path d="M8 1L3 8h3l-1 6 6-8H8z" fill="{R}" stroke="{K}"/>',
    'fast': f'<path d="M9 1L2 9h4l-1 6 8-9H9z" fill="{R}" stroke="{K}"/>',
    'saver': f'<path d="M2 14V7l5-5h7v7l-5 5z" fill="{I3}" stroke="{K}"/><path d="M1 15L11 5" stroke="{K}"/>',
    'wired': f'<path d="M1 2h14v10h-3v3H4v-3H1z" fill="{W}" stroke="{K}"/><path d="M5 5v3M8 5v3M11 5v3" stroke="{B}"/>',
    'offline': f'<path d="M1 2h14v10h-3v3H4v-3H1z" fill="{I2}" stroke="{K}"/><path d="M5 4l6 6M11 4l-6 6" stroke="{R}" stroke-width="2"/>',
    **{f'wifi{n}': ''.join(f'<path d="M{1 + 4 * i} 14v-{3 + 3 * i}h2v{3 + 3 * i}z" fill="{B if i < n else W}" stroke="{K if i < n else M}"/>' for i in range(4)) for n in range(5)},
    'vpn': f'<path d="M2 2h12v6l-2 4-4 3-4-3-2-4z" fill="{I3}" stroke="{K}"/><path d="M5 7l2 2 4-4" stroke="{K}" stroke-width="2" fill="none"/>',
    'vpnwait': f'<path d="M2 2h12v6l-2 4-4 3-4-3-2-4z" fill="{I2}" stroke="{K}"/><path d="M4 7h2v2H4zM7 7h2v2H7zM10 7h2v2h-2z" fill="{K}"/>',
    'vpnoff': f'<path d="M2 2h12v6l-2 4-4 3-4-3-2-4z" fill="{W}" stroke="{M}"/>',
    'vpnblock': f'<path d="M2 2h12v6l-2 4-4 3-4-3-2-4z" fill="{R}" stroke="{K}"/><path d="M7 4h2v5H7zM7 10h2v2H7z" fill="{W}"/>',
    'btlink': f'<path d="M5 1h6l3 3v8l-3 3H5l-3-3V4z" fill="{B}" stroke="{K}"/><path d="M5 5l6 6-3 2V3l3 2-6 6" stroke="{W}" fill="none"/>',
    'note': f'<path d="M6 13V3l7-2v10" stroke="{K}" stroke-width="2" fill="none"/><path d="M2 11h4v4H2zM9 9h4v4H9z" fill="{B}" stroke="{K}"/>',
}
SMALL |= {   # the switches, and the tabs of the launcher
    'bt': f'<path d="M5 1h6l3 3v8l-3 3H5l-3-3V4z" fill="{B}" stroke="{K}"/><path d="M7.500 3h1v10h-1z" fill="{W}"/><path d="M8 3h2v1H8zM10 4h1v2h-1zM9 6h1v1H9zM9 9h1v1H9zM10 10h1v2h-1zM8 12h2v1H8zM5 5h1v1H5zM6 6h1v1H6zM7 7h2v2H7zM6 9h1v1H6zM5 10h1v1H5z" fill="{W}"/>',
    'moon': f'<path d="M6 1h4L8 4v4l3 3h4l-2 3-3 1H6l-4-3-1-4 1-4z" fill="{I3}" stroke="{K}"/><path d="M12 2h1v1h1v1h-1v1h-1V4h-1V3h1z" fill="{W}"/>',
    'sun': f'<path d="M7 0h2v3H7zM7 13h2v3H7zM0 7h3v2H0zM13 7h3v2h-3zM2 2h2v2H2zM12 2h2v2h-2zM2 12h2v2H2zM12 12h2v2h-2z" fill="{R}"/><path d="M5 5h6v6H5z" fill="{R}" stroke="{K}"/><path d="M6 6h2v1H7v1H6z" fill="#ffd9e5"/>',
    'cup': f'<path d="M12 7h2v4h-2" stroke="{K}" stroke-width="3" fill="none"/><path d="M12 7h2v4h-2" stroke="{L}" fill="none"/><path d="M2 6h10v6l-2 2H4l-2-2z" fill="{W}" stroke="{K}"/><path d="M3 7h8v1H3z" fill="{L}"/><path d="M4 2h1v2H4zM7 1h1v3H7zM10 2h1v2h-1z" fill="{I3}"/>',
    'cable': f'<path d="M5 1h2v4H5zM9 1h2v4H9z" fill="{M}"/><path d="M3 5h10v4l-3 3H6L3 9z" fill="{I3}" stroke="{K}"/><path d="M7 12h2v4H7z" fill="{B}"/>',
    'shield': f'<path d="M8 1l6 2v5l-2 4-4 3-4-3-2-4V3z" fill="{I3}" stroke="{K}"/><path d="M8 2l5 2v4l-2 3-3 3z" fill="{B}"/><path d="M5 7l3 3 4-5" stroke="{W}" stroke-width="1.500" fill="none"/>',
    'apps': f'<path d="M2 2h5v5H2z" fill="{L}" stroke="{K}"/><path d="M9 2h5v5H9zM2 9h5v5H2z" fill="{I3}" stroke="{K}"/><path d="M9 9h5v5H9z" fill="{R}" stroke="{K}"/>',
    'pad': f'<path d="M4 4h8l3 3v5l-2 1-3-3H6l-3 3-2-1V7z" fill="{L}" stroke="{K}"/><path d="M5 6h1v1h1v1H6v1H5V8H4V7h1z" fill="{K}"/><path d="M10 6h2v2h-2z" fill="{R}"/>',
    'folder': f'<path d="M1 3h5l2 2h7v9H1z" fill="{L}" stroke="{K}"/><path d="M2 6h12v1H2z" fill="#e4e2ff"/>',
    'clip': f'<path d="M3 2h10v13H3z" fill="{L}" stroke="{K}"/><path d="M5 5h6v8H5z" fill="{W}"/><path d="M6 1h4v3H6z" fill="{I3}" stroke="{K}"/><path d="M6 7h4v1H6zM6 9h4v1H6z" fill="{M}"/>',
    'key': f'<path d="M2 5h5l1 2h7v3h-2v2h-2v-2H8l-1 2H2l-1-1V6z" fill="{L}" stroke="{K}"/><path d="M3 7h2v2H3z" fill="{W}"/>',
    'code': f'<path d="M5 3L1 8l4 5M11 3l4 5-4 5" stroke="{B}" stroke-width="2" fill="none"/><path d="M9 3h1v3H9zM8 6h1v4H8zM7 10h1v3H7z" fill="{L}"/>',
    'gear': f'<path d="M6 0h4v16H6zM0 6h16v4H0zM2 2h3v3H2zM11 2h3v3h-3zM2 11h3v3H2zM11 11h3v3h-3zM3 3h10v10H3z" fill="{K}"/><path d="M7 1h2v14H7zM1 7h14v2H1zM3 3h1v1H3zM12 3h1v1h-1zM3 12h1v1H3zM12 12h1v1h-1zM4 4h8v8H4z" fill="{L}"/><path d="M6 6h4v4H6z" fill="{K}"/><path d="M7 7h2v2H7z" fill="{W}"/>',
    'mic': f'<path d="M3 7h1v3h1v1h6v-1h1V7h1v3l-2 2H9v2h2v1H5v-1h2v-2H5l-2-2z" fill="{B}"/><path d="M6 1h4v8H6z" fill="{I3}" stroke="{K}"/>',
    'note': f'<path d="M5 2h9v3H5zM5 2h2v10H5zM12 2h2v8h-2zM2 10h5v4H2zM9 8h5v4H9z" fill="{B}"/>',
    'bolt': f'<path d="M8 0h4l-2 5h4L6 16l1-7H2z" fill="{R}" stroke="{K}"/>',
    'pin': f'<path d="M5 1h6v2l-1 1v3l3 3H3l3-3V4L5 3z" fill="{R}" stroke="{K}"/><path d="M7 10h2v5H7z" fill="{M}"/>',
}
# The same signs by night: a pale line, and dark in it.
NIGHT = {K: '#9fd0ff', W: '#0c1444', I2: '#22367f', I3: '#3450a8', B: '#8fd0ff', M: '#5f78ca', R: '#ff5f8f', '#ffd9e5': '#7a3a72', '#ff9ab5': '#7a3a72', '#dff3ff': '#0c1444'}
EYE = f'<path d="M4 3h10l4 5v3l-4 6H4l-4-6V8z" transform="translate(.5 .5)" fill="{W}" stroke="{K}"/>'


def night(body): return re.sub('#[0-9a-f]{6}', lambda c: NIGHT.get(c[0], c[0]), body)


def svg(size, body):
    page = f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 {size} {size}" shape-rendering="crispEdges">{body}</svg>'
    return Image.open(io.BytesIO(subprocess.run(['rsvg-convert'], input=page.encode(), capture_output=True, check=True).stdout)).convert('RGBA')


def rgb(c, a=255): return (int(c[1:3], 16), int(c[3:5], 16), int(c[5:7], 16), a)


def snow(w, high, seed):
    """Snow that lies on an edge, a column of whole pixels at a time. Both ends run out, so that it can stand on a window."""
    r, im, h = random.Random(seed), Image.new('RGBA', (w, high + 2)), 1
    for x in range(w):
        h = max(1, min(high, h + r.choice((-1, 0, 0, 0, 1)), min(x, w - 1 - x) // 2 + 1))
        for y in range(high + 1 - h, high + 1): im.putpixel((x, y), rgb(W))
        im.putpixel((x, high + 1), rgb(I2))
        if r.random() < .05 and h > 2: im.putpixel((x, high), rgb('#cfe8ff'))
    return im


def icicles(w, high, seed):
    r, im, x = random.Random(seed), Image.new('RGBA', (w, high + 5)), 0
    while x < w - 9:
        n, h = r.randint(4, 8), 5 + int(r.random() ** 1.6 * high)
        for k in range(n):
            long = max(1, int(h * (1 - abs(k - (n - 1) / 2) / (n / 2))))
            for y in range(min(long, high + 5)): im.putpixel((x + k, y), rgb(W if k < n / 2 - .5 else I2 if k < n / 2 + .6 else '#7fbdf0'))
        x += n + r.randint(0, 3)
    return im


def tile(rows, colours):
    im = Image.new('RGBA', (len(rows[0]), len(rows)))
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c in colours: im.putpixel((x, y), colours[c])
    return im


def flakes(w, h, seed, dots, large, stars):
    """A piece of the falling snow. It repeats, so nothing lies on its edge."""
    r, im = random.Random(seed), Image.new('RGBA', (w, h))
    for i in range(dots + large + stars):
        x, y = r.randrange(4, w - 4), r.randrange(4, h - 4)
        for a, b in [(0, 0)] if i < dots else [(0, 0), (1, 0), (0, 1), (1, 1)] if i < dots + large else [(0, k) for k in range(-3, 4)] + [(k, 0) for k in range(-3, 4)] + [(-2, -2), (2, -2), (-2, 2), (2, 2)]:
            im.putpixel((x + a, y + b), rgb(W))
    return im


def moon(r):
    """A crescent in five steps, for a clock without a picture behind it."""
    im, steps, tones = Image.new('RGBA', (2 * r, 2 * r)), (0, .16, .34, .52, .7), ('#0b1440', '#26358a', '#5f8fd8', '#bfe0ff', '#ffffff')
    for y in range(2 * r):
        for x in range(2 * r):
            u, v = (x + .5 - r) / r, (y + .5 - r) / r
            if u * u + v * v >= 1: continue
            deep = math.hypot(u - .3, v + .28) - .72 + (.05 if (x + y) % 2 else -.05)      # every other pixel a little further: that softens the steps
            im.putpixel((x, y), rgb(tones[max([0] + [i for i, s in enumerate(steps) if deep > s * .8])]))
    return im


if __name__ == '__main__':
    ART.mkdir(exist_ok=True)
    out = {f'folder-{k}' if k else 'folder': svg(36, FOLDER + v) for k, v in ON.items()}
    out |= {k: svg(36, v) for k, v in (THINGS | ACTS).items()}
    out |= {f's-{k}': svg(16, v) for k, v in SMALL.items()}
    out |= {f's-{k}-night': svg(16, night(v)) for k, v in SMALL.items()}
    out |= {'eye': svg(20, EYE), 'moon': moon(236)}
    # one column of the music: ice, blue, and pink where it is loud
    out['column'] = tile(['aaaaaa' if y % 4 < 3 else '......' for y in range(48)], {'a': rgb(I3)})
    for y in range(48):
        for x in range(6):
            if y % 4 < 3 and y < 32: out['column'].putpixel((x, y), rgb(R if y < 20 else B))
    twice = {'lies': snow(640, 6, 9), 'lies-low': snow(640, 4, 5), 'icicles': icicles(640, 20, 9),
             'flakes-1': flakes(300, 260, 4, 9, 0, 0), 'flakes-2': flakes(340, 300, 5, 0, 7, 0), 'flakes-3': flakes(1100, 560, 6, 0, 6, 9)}
    # stripes of a title that is in use, by day and by night; the shadow is every other pixel
    for name, a, b in (('stripes', W, I3), ('stripes-night', '#1b2a6c', '#4d8fd8')):
        twice[name] = tile([''.join('a' if (x + y) % 8 < 4 else 'b' for x in range(8)) for y in range(8)], {'a': rgb(a), 'b': rgb(b)})
    twice['shade'] = tile(['a.', '.a'], {'a': rgb(N, 191)})
    out |= {k: im.resize((2 * im.width, 2 * im.height), Image.Resampling.NEAREST) for k, im in twice.items()}
    for name, im in out.items(): im.save(ART / f'{name}.png', optimize=True)
    print(len(out), 'pictures')
