"""Andes Attack ST's mosaic icon (owner 2026-12-14: "the ship with the llama", from their capture of play, turned to
face right). The demo never carries a llama, so: the ship is the game's own sprite (its title screen, the hull without
the exhaust flame), the llama is taken off the owner's capture (art/atari/captures/andes_st_llama_carry.png, CRT look
and all: sampled on the ST's 320 x 200 grid, its own orange / yellow kept, the blur's dark fringe dropped), placed as
in the capture under the ship lined up there; then the whole mirrored to face right.
python -I tools/andes_st_icon.py <title frame bmp: llamatron ANDES.BOY frame 1800> -> art/panels/icons/andes_attack_st.png"""
import os, sys
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CAP = os.path.join(ROOT, 'art', 'atari', 'captures', 'andes_st_llama_carry.png')
ORANGE, YELLOW = (255, 109, 0), (255, 219, 0)     # the game's llama (its side bar's)


def main(title):
    t = np.asarray(Image.open(title).convert('RGB').crop((128, 35, 190, 50))).astype(int)[:, 18:]   # no flame
    on = t.sum(2) > 60
    ys, xs = np.where(on)
    t, on = t[ys.min():ys.max() + 1, xs.min():xs.max() + 1], on[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    sl, onl = t[:, ::-1], on[:, ::-1]                 # facing left, as in play
    im = np.asarray(Image.open(CAP).convert('RGB')).astype(float)
    x0, sx, sy = 327, 3185 / 320, 2160 / 200          # the capture's picture: x 327-3511, the full height
    X0, X1, Y0, Y1 = 203, 252, 52, 98                 # the ST pixels around the ship and its llama
    cap = np.zeros((Y1 - Y0, X1 - X0, 3))
    for y in range(Y0, Y1):
        for x in range(X0, X1):
            cx, cy = int(x0 + (x + 0.5) * sx), int((y + 0.5) * sy)
            cap[y - Y0, x - X0] = im[cy - 2:cy + 3, cx - 2:cx + 3].reshape(-1, 3).mean(0)
    h, w = onl.shape
    best = min((np.abs(cap[dy:dy + h, dx:dx + w] - sl)[onl].sum(), dx, dy)
               for dy in range(cap.shape[0] - h) for dx in range(cap.shape[1] - w))
    _, dx, dy = best
    out = np.zeros(cap.shape[:2] + (4,), np.uint8)
    for y in range(dy + h - 1, cap.shape[0]):
        for x in range(cap.shape[1]):
            r, g, b = cap[y, x]
            if r >= 150 and b < 90 and r + g + b > 260:
                out[y, x] = (YELLOW if g >= 150 else ORANGE) + (255,)
    out[dy:dy + h, dx:dx + w][onl] = np.concatenate([sl[onl], np.full((onl.sum(), 1), 255)], 1)
    img = Image.fromarray(out, 'RGBA')
    img = img.crop(img.getbbox()).transpose(Image.FLIP_LEFT_RIGHT)
    dst = os.path.join(ROOT, 'art', 'panels', 'icons', 'andes_attack_st.png')
    img.save(dst)
    print('andes_attack_st ->', dst, img.size)


if __name__ == '__main__':
    main(sys.argv[1])
