# The other pictures of koma for the light look: the same drawings printed on the paper of the day, ink where the tape was
# light. Desktop.qml takes them from the folder "light", under the same name.
# usage: python3 day.py ~/.local/share/aryshell/mix      (needs numpy and Pillow, about 5 s)
import sys
from pathlib import Path
import numpy as np
from PIL import Image

if len(sys.argv) != 2: sys.exit("usage: day.py <folder>")
FOLDER = Path(sys.argv[1]); (FOLDER / "light").mkdir(exist_ok=True)
PAPER, INK, RED = (np.array(c, np.float32) for c in ((240, 236, 225), (12, 12, 12), (207, 22, 38)))
DAY_PAPER, DAY_INK, DAY_RED = (np.array(c, np.float32) for c in ((246, 244, 238), (26, 26, 26), (181, 18, 32)))
PRINTED = {"shore"}             # on paper already, a second turn would make it night

for name in ("barrel", "draw", "gate", "shore", "well"):
    seen = np.asarray(Image.open(FOLDER / f"{name}.png").convert("RGB")).astype(np.float32) - INK
    # how much paper and how much red every pixel holds
    paper, red = np.clip(np.linalg.lstsq(np.stack([PAPER - INK, RED - INK], 1), seen.reshape(-1, 3).T, rcond=None)[0], 0, 1).reshape(2, *seen.shape[:2], 1)
    light = paper if name in PRINTED else np.clip(1 - paper - red, 0, 1)
    out = DAY_INK + light * (DAY_PAPER - DAY_INK) + red * (DAY_RED - DAY_INK)
    Image.fromarray(np.clip(out, 0, 255).round().astype(np.uint8)).quantize(64, dither=Image.Dither.NONE).save(FOLDER / "light" / f"{name}.png", optimize=True)
