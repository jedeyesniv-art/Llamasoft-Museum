r"""The museum's Batalyx board (the second room's artwork; owner 2026-12-18: "the art ... is cropped at the side, let's
give the full view"): the WHOLE front of the C64 inlay, cut from the scan (art/scans8/batalyx_c64_inlay.jpg: back,
spine, front) - not the launcher's 3 : 4 panel, which trims it.

  python -I tools/museum/batalyx_board.py  ->  Museum\batalyx_front.png"""
import os
from PIL import Image

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
FRONT = (0.5235, 0.008, 0.9975, 0.992)   # the front cover in the scan (left, top, right, bottom)

im = Image.open(os.path.join(ROOT, "art", "scans8", "batalyx_c64_inlay.jpg")).convert("RGB")
w, h = im.size
im = im.crop((int(FRONT[0] * w), int(FRONT[1] * h), int(FRONT[2] * w), int(FRONT[3] * h)))
im = im.resize((2048, round(2048 * im.height / im.width)), Image.LANCZOS)
out = os.path.join(ROOT, "Museum", "batalyx_front.png")
im.save(out)
print(out, im.size)
