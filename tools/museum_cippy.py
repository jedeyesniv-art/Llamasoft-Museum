"""The museum's Cippy (src/museum/room2.gd): the goat-man's sprite cut out of Batalyx's Cippy on the Run.

    python -I tools/museum_cippy.py        -> Museum\\cippy.png (white on clear, one pixel a C64 pixel; not in git)

Runs retro8 without a window to the sub-game's first screen (key 4 on the title), takes its picture, and keeps the
white shape in the middle of it.
"""
import os
import subprocess
import sys

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def main():
    work = os.path.join(ROOT, "logs", "museum_cippy")
    os.makedirs(work, exist_ok=True)
    shot = os.path.join(work, "cippy.bmp")
    subprocess.run([os.path.join(ROOT, "build", "retro8.exe"), "--game=batalyx_c64_native", "--headless",
                    "--frames=1000", "--userdata=" + work, "--key=500:4:6", "--shot=985:" + shot], timeout=120)
    a = np.asarray(Image.open(shot).convert("RGB")).astype(int)
    scale = a.shape[1] // 384                      # the picture is the C64's 384 x 272, whole pixels
    region = a[40 * scale:92 * scale, 160 * scale:220 * scale]
    white = region.min(2) > 200
    ys = np.nonzero(white.any(1))[0]
    xs = np.nonzero(white.any(0))[0]
    if len(ys) == 0:
        sys.exit("no sprite found")
    white = white[ys[0]:ys[-1] + 1:scale, xs[0]:xs[-1] + 1:scale]
    out = np.zeros(white.shape + (4,), np.uint8)
    out[white] = 255
    os.makedirs(os.path.join(ROOT, "Museum"), exist_ok=True)
    Image.fromarray(out, "RGBA").save(os.path.join(ROOT, "Museum", "cippy.png"))
    print("Museum\\cippy.png", white.shape[1], "x", white.shape[0])


if __name__ == "__main__":
    main()
