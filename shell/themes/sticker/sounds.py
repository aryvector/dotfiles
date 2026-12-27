#!/usr/bin/env python3
"""Makes sounds/*.wav: a sticker comes off its sheet, short rips that climb and a snap at the end. Usage: sounds.py"""
import math, random, struct, wave
from pathlib import Path

RATE = 24000
# name: loudne# name: loudness, then the pulls: when, how long, from how high to how high, and if it ends with a snap
SOUNDS = {
    'notice': (.13, [(0, .16, 900, 2600, True)]),
    'critical': (.20, [(0, .10, 900, 2200, True), (.17, .10, 900, 2200, True), (.34, .22, 700, 3000, True)]),
    'timer': (.17, [(0, .13, 800, 1900, True), (.24, .13, 1000, 2400, True), (.48, .26, 1200, 3200, True)]),
    'tick': (.06, [(0, .012, 2400, 2800, False)]),
}
folder = Path(__file__).resolve().parent / 'sounds'
folder.mkdir(exist_ok=True)
for name, (loud, notes) in SOUNDS.items():
    dice = random.Random(3)
    points = [0.0] * int((max(at + long for at, long, *_ in notes) + .12) * RATE)
    for at, long, low, high, snap in notes:
        # Noise through a narrow filter that climbs, in small jerks as the glue lets go.
        a = b = 0.0
        for i in range(int(long * RATE)):
            s = i / RATE
            turn = 2 * math.sin(math.pi * (low + (high - low) * s / long) / RATE)
            a += turn * b
            b += turn * (dice.uniform(-1, 1) - a - .35 * b)
            jerk = .45 + .55 * abs(math.sin(math.pi * s * 95))
            points[int(at * RATE) + i] += b * jerk * min(1, s / .01) * min(1, (long - s) / .006) * (.4 + .6 * s / long)
        for i in range(int(.09 * RATE) if snap else 0):
            s = i / RATE
            points[int((at + long) * RATE) + i] += 1.1 * math.sin(math.tau * (240 + 500 * math.exp(-s * 90)) * s) * math.exp(-s * 55)
    top = max(map(abs, points))
    with wave.open(str(folder / f'{name}.wav'), 'wb') as out:
        out.setnchannels(1); out.setsampwidth(2); out.setframerate(RATE)
        out.writeframes(b''.join(struct.pack('<h', round(32767 * loud * p / top)) for p in points))
