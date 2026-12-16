"""The museum's iPad (src/museum/ipad.gd): its face is the Minotaur Project Remastered launcher's iPad - the picture
made by C:\\Gridios\\Launcher\\tools\\make_launcher_assets.py (the white iPad 2, iOS 4's home screen, the nine games'
icons, the sheepie sticker on its corner).

    python -I tools/minotaur/make_ipad_face.py [C:\\Gridios\\Launcher\\assets\\ipad.png]

Writes res/minotaur/ipad_face.png (the picture as it is) and res/minotaur/ipad_sticker.png (the same size, clear but
for the part of the sticker that lies over the screen: drawn over a game's picture, so the sticker stays stuck on).
"""
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', '..', 'res', 'minotaur')
SRC = sys.argv[1] if len(sys.argv) > 1 else r'C:\Gridios\Launcher\assets\ipad.png'
# The screen in the picture (make_launcher_assets.py: 768 x 1024 points at 1.6 pixels, at 154, 176).
SX, SY, SW, SH = 154, 176, 1229, 1638

im = Image.open(SRC).convert('RGBA')
a = np.asarray(im).astype(np.int32)
h, w = a.shape[:2]
# The sticker's corner of the screen. Its die-cut edge is white: what that edge closes off from the rest of the
# screen is the sticker.
x0, y0, x1, y1 = 1150, SY, SX + SW, 420
box = a[y0:y1, x0:x1]
white = (box[..., :3].min(axis=2) >= 236)
open_ = ~white
lab, n = ndimage.label(open_)
# the screen's own part: every open region that touches the box's left or bottom side
outside = set(lab[:, 0].tolist()) | set(lab[-1, :].tolist())
outside.discard(0)
screen = np.isin(lab, list(outside))
sticker = ~screen
# white specks of the wallpaper's bubbles are not the sticker: keep what is joined to the box's top / right sides
lab2, n2 = ndimage.label(sticker)
keep = set(lab2[0, :].tolist()) | set(lab2[:, -1].tolist())
keep.discard(0)
sticker = np.isin(lab2, list(keep))
sticker = ndimage.binary_fill_holes(sticker)
soft = ndimage.gaussian_filter(sticker.astype(np.float32), 0.7)
over = np.zeros((h, w, 4), np.uint8)
over[y0:y1, x0:x1, :3] = box[..., :3]
over[y0:y1, x0:x1, 3] = np.clip(soft * 255, 0, 255).astype(np.uint8)
os.makedirs(OUT, exist_ok=True)
im.save(os.path.join(OUT, 'ipad_face.png'))
Image.fromarray(over, 'RGBA').save(os.path.join(OUT, 'ipad_sticker.png'))
print('sticker over the screen: %d pixels' % int(sticker.sum()))
