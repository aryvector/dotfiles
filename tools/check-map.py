#!/usr/bin/env python3
"""Checks the reckoning of deck, no session needed: where the windows stand on its map (map.js), and when an order is due (due.js)."""
import shutil, subprocess, sys
from pathlib import Path

deck = Path(__file__).resolve().parent.parent / 'shell/themes/deck'
if not shutil.which('node'): sys.exit('not checked here: node is missing')
code = ''.join((deck / name).read_text().replace('.pragma library', '') for name in ('map.js', 'due.js')) + r'''
const m = { width: 2560, height: 1440, scale: 1, x: 0, y: 0, lastIpcObject: { transform: 0, reserved: [0, 64, 0, 44] } };
const win = (x, y, w, h, floating) => ({ monitor: m, lastIpcObject: { at: [x, y], size: [w, h], floating } });
const least = [0.16, 0.13];
const good = (what, ok) => { console.log((ok ? 'ok    ' : 'WRONG ') + what); if (!ok) process.exitCode = 1 };
function whole(what, windows) {
    const all = arrange(windows, least).map(one => one[1]), e = 1e-6;
    good(what + ': all there', all.length === windows.length);
    good(what + ': inside the map', all.every(([x, y, w, h]) => x > -e && y > -e && x + w < 1 + e && y + h < 1 + e));
    good(what + ': none on another', !all.some((a, i) => all.some((b, j) => j > i && a[0] + a[2] > b[0] + e && b[0] + b[2] > a[0] + e && a[1] + a[3] > b[1] + e && b[1] + b[3] > a[1] + e)));
    return all;
}
const two = whole('two side by side', [win(0, 64, 1280, 1332), win(1280, 64, 1280, 1332)]);
good('they stay where they are', two[1][0] === 0.5 && two[1][2] === 0.5);
// Hyprland halves the last window again and again.
const spiral = []; { let x = 0, y = 64, w = 2560, h = 1332; for (let i = 0; i < 12; i++) { const wide = w >= h; if (i < 11) wide ? w /= 2 : h /= 2; spiral.push(win(x, y, w, h)); wide ? x += w : y += h } }
good('twelve windows: each has room for its name', whole('twelve windows', spiral).every(([, , w, h]) => w >= least[0] && h >= least[1]));
whole('nine and three that float', [...spiral.slice(0, 9), win(600, 300, 900, 700, true), win(700, 400, 900, 700, true), win(100, 100, 200, 100, true)]);

const now = new Date(2026, 11, 25, 14, 0), at = (day, hour, minute) => ({ when: new Date(2026, 11, day, hour, minute), time: 'x' });
const said = task => until(task, now, (date, format) => format, date => date.getHours() + ':' + String(date.getMinutes()).padStart(2, '0'));
for (const [task, right] of [[{}, ''], [at(25, 13, 59), 'late'], [at(25, 14, 20), 'in 20 min'], [at(25, 18, 5), '18:05'], [{ when: new Date(2026, 11, 25, 23, 59) }, 'today'], [at(27, 9, 0), 'ddd 9:00'], [at(31, 23, 0), 'd mmm 23:00']])
    good('due: ' + (right || 'nothing'), said(task) === right);
'''
sys.exit(subprocess.run(['node', '-'], input=code, text=True).returncode)
