#!/usr/bin/env python3
"""Makes sounds/*.wav: bubbles, and a squeak of the shark when it matters. Every tone climbs while it dies away. Usage: sounds.py"""
import math, struct, wave
from pathlib import Path

RATE = 24000
# name: loudness, then the bubbles: when, from how high, to how high, how long
SOUNDS = {
    'notice': (.12, [(0, 420, 760, .09), (.10, 560, 1080, .11)]),
    'critical': (.18, [(0, 700, 1250, .10), (.13, 700, 1250, .10), (.30, 1150, 620, .20)]),
    'timer': (.15, [(0, 390, 700, .12), (.15, 490, 880, .12), (.30, 590, 1050, .12), (.46, 780, 1400, .24)]),
    'tick': (.05, [(0, 900, 1500, .02)]),
}
folder = Path(__file__).resolve().parent / 'sounds'
folder.mkdir(exist_ok=True)
for name, (loud, notes) in SOUNDS.items():
    points = [0.0] * int((max(at + long for at, _, _, long in notes) + .06) * RATE)
    for at, low, high, long in notes:
        turn = 0
        for i in range(int((long + .05) * RATE)):
            s = i / RATE
            turn += math.tau * (low + (high - low) * min(1, s / long) ** 1.6) / RATE
            points[int(at * RATE) + i] += min(1, s / .006) * min(1, (long + .05 - s) / .05) * math.exp(-1.6 * s / long) * (math.sin(turn) + .12 * math.sin(2 * turn))
    top = max(map(abs, points))
    with wave.open(str(folder / f'{name}.wav'), 'wb') as out:
        out.setnchannels(1); out.setsampwidth(2); out.setframerate(RATE)
        out.writeframes(b''.join(struct.pack('<h', round(32767 * loud * p / top)) for p in points))
