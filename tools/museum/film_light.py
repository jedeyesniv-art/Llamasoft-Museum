# film_light.py FRAMES_DIR OUT [BANDS] - the light a film gives off, for the museum's video walls (room7.gd: Neon
# Rev's quarter-pipe). Each frame (film_NNNN.png, in film.gd's order: forwards, then back) cut into BANDS columns;
# each column's average colour, 0..255. OUT (JSON): {"fps": 30, "bands": N, "order": [...], "frames": [[r, g, b, ...]]}
# - "order" = the film's frames in play order, "frames" = each frame's bands. Run by film_neonrev.ps1 after the encode.
import glob
import json
import os
import sys

from PIL import Image

src, out = sys.argv[1], sys.argv[2]
bands = int(sys.argv[3]) if len(sys.argv) > 3 else 6
files = sorted(glob.glob(os.path.join(src, "film_*.png")))
if not files:
    sys.exit("no film_*.png in " + src)
frames = []
for f in files:
    im = Image.open(f).convert("RGB").resize((bands, 1), Image.BOX)   # (a box filter: each band's mean)
    frames.append([c for x in range(bands) for c in im.getpixel((x, 0))])
order = list(range(len(files))) + list(range(len(files) - 2, 0, -1))
with open(out, "w") as o:
    json.dump({"fps": 30, "bands": bands, "order": order, "frames": frames}, o, separators=(",", ":"))
print("film_light: %d frames, %d bands -> %s" % (len(files), bands, out))
