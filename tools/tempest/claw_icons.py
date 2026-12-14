"""The Tempest games' claws, cut from in-play screenshots (owner 2026-12-14: "use the claws for the icons").

    python -I tools/tempest/claw_icons.py <captures folder>

The captures (made by running the games, see NOTES.md "The Tempest Collection folded in"):
  t2k_2600.bmp     native Tempest 2000 in play, CRT look off, window 1280x960 (T2KN_WINDOW, T2KN_PRESS fire,
                   T2KN_WINSHOT=2600) - the lives row's first claw
  t3kbig_5500.bmp  t3k.exe --check-combat --winsize=1600x1200 --winshot=5500 - one life left, its claw alone
  txk_2800.bmp     txk.exe --headless (start, then cross) --shot=2800 - the lives row's first claw (yellow on the web)
Writes art/claws/t2k.png, t3k.png, txk.png (RGBA, the glow kept as alpha), which tools/mosaic_icons.py makes the
mosaic icons from (t2500, Space Horse, too).
"""
import os
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, 'art', 'claws')


def from_black(img, box, pad=6):
    """A glowing sprite on black: alpha = brightness, colour un-premultiplied."""
    c = img.crop(box).convert('RGB')
    px = c.load()
    pts = [(x, y) for x in range(c.width) for y in range(c.height) if max(px[x, y]) > 60]
    x0, y0 = min(p[0] for p in pts), min(p[1] for p in pts)
    x1, y1 = max(p[0] for p in pts), max(p[1] for p in pts)
    c = c.crop((max(0, x0 - pad), max(0, y0 - pad), min(c.width, x1 + pad + 1), min(c.height, y1 + pad + 1)))
    out = Image.new('RGBA', c.size)
    src, dst = c.load(), out.load()
    for y in range(c.height):
        for x in range(c.width):
            r, g, b = src[x, y]
            m = max(r, g, b)
            a = min(255, int(m * 1.25))
            if a < 12:
                continue
            k = 255.0 / max(m, 1)
            dst[x, y] = (min(255, int(r * k)), min(255, int(g * k)), min(255, int(b * k)), a)
    return out


def from_yellow(img, box, pad=4):
    """TxK's lives claw: yellow over the purple web - alpha = how yellow."""
    c = img.crop(box).convert('RGB')
    px = c.load()
    def yel(p):
        return max(0, min(p[0], p[1]) - p[2])
    cols = [x for x in range(c.width) if any(yel(px[x, y]) > 90 for y in range(c.height))]
    # the first claw: the first run of columns
    start = cols[0]
    end = start
    for x in cols[1:]:
        if x - end > 2:
            break
        end = x
    rows = [y for y in range(c.height) if any(yel(px[x, y]) > 90 for x in range(start, end + 1))]
    c = c.crop((max(0, start - pad), max(0, rows[0] - pad), end + pad + 1, rows[-1] + pad + 1))
    out = Image.new('RGBA', c.size)
    src, dst = c.load(), out.load()
    for y in range(c.height):
        for x in range(c.width):
            a = min(255, int(yel(src[x, y]) * 1.6))
            if a >= 16:
                dst[x, y] = (255, 230, 40, a)
    return out


def bigger(im, width=192):   # past the mosaic's 128 so it is drawn smooth, not pixel-sharp
    return im.resize((width, round(im.height * width / im.width)), Image.LANCZOS)


def main():
    cap = sys.argv[1]
    os.makedirs(OUT, exist_ok=True)
    t2k = from_black(Image.open(os.path.join(cap, 't2k_2600.bmp')), (110, 161, 240, 250))
    t3k = from_black(Image.open(os.path.join(cap, 't3kbig_5500.bmp')), (100, 983, 230, 1070))
    txk = from_yellow(Image.open(os.path.join(cap, 'txk_2800.bmp')), (350, 25, 510, 95))
    for name, im in (('t2k', t2k), ('t3k', t3k), ('txk', txk)):
        bigger(im).save(os.path.join(OUT, name + '.png'))
        print(name, im.size, '->', os.path.join(OUT, name + '.png'))


main()
