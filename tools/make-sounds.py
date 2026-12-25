#!/usr/bin/env python3
"""The shared sounds of the shell, shell/sounds/*.wav: a few struck tones, made here from sine waves, so nobody has to be
asked for them. Short and quiet on purpose. A theme can bring its own in shell/themes/<id>/sounds.  Usage: make-sounds.py"""
import math, struct, wave
from pathlib import Path

RATE = 24000
# name: loudness (1 is the most a file can hold), then notes: when it is struck, how high, how fast it dies away (seconds)
SOUNDS = {
    'notice': (.10, [(0, 880, .07), (.09, 1174.7, .10)]),
    'critical': (.18, [(0, 659.3, .10), (.16, 659.3, .10), (.32, 523.3, .20)]),
    'timer': (.14, [(0, 784, .16), (.18, 988, .16), (.36, 1318.5, .30)]),
    'tick': (.05, [(0, 1500, .008)]),
}
folder = Path(__file__).resolve().parent.parent / 'shell/sounds'
folder.mkdir(exist_ok=True)
for name, (loud, notes) in SOUNDS.items():
    long = max(at + 5 * fade for at, _, fade in notes)
    def level(t):
        """All notes at this moment: the tone and a little of the one above, with a soft start of 3 ms."""
        on = [(t - at, high, fade) for at, high, fade in notes if t >= at]
        return sum(min(1, s / .003) * math.exp(-s / fade) * (math.sin(math.tau * high * s) + .25 * math.sin(2 * math.tau * high * s)) for s, high, fade in on)
    points = [level(i / RATE) for i in range(int(long * RATE))]
    top = max(map(abs, points))
    with wave.open(str(folder / f'{name}.wav'), 'wb') as out:
        out.setnchannels(1); out.setsampwidth(2); out.setframerate(RATE)
        out.writeframes(b''.join(struct.pack('<h', round(32767 * loud * p / top)) for p in points))
