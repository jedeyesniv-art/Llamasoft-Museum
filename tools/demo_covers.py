# demo_covers.py - covers for Jeff's C64 demos (Syncro, Syncro II, Taurus / Torus, Taurus / Torus Two: no packaging
# of their own) from their title screens (owner 2026-12-14): the screen, never stretched, on a 900 x 1200 panel.
#
#   python tools/demo_covers.py        (build\retro8.exe; writes art/panels/<id>.png)
import os, subprocess, sys
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORK = os.path.join(ROOT, 'logs', 'demo_covers')
DEMOS = {   # panel id: (version, the frame showing its title screen)
    'syncro': ('syncro_c64', 600),
    'syncro_ii': ('syncro_ii_c64', 600),
    'torus': ('torus_c64', 600),
    'torus_two': ('torus_two_c64', 600),
}


def shot(version, frame):
    os.makedirs(WORK, exist_ok=True)
    out = os.path.join(WORK, version + '.bmp')
    subprocess.run([os.path.join(ROOT, 'build', 'retro8.exe'), '--game=' + version, '--headless',
                    '--frames=%d' % (frame + 5), '--userdata=' + os.path.join(WORK, 'ud'), '--shot=%d:%s' % (frame, out)],
                   timeout=600, capture_output=True)
    return Image.open(out).convert('RGB')


def cover(screen):
    W, H = 900, 1200
    # the C64's picture at its pixel shape (PAL: 0.936 wide), whole-pixel sharp then eased to the panel's width
    sw = W - 60
    sh = round(sw * screen.height / (screen.width * 0.936))
    big = screen.resize((screen.width * 6, screen.height * 6), Image.NEAREST).resize((sw, sh), Image.LANCZOS)
    panel = Image.new('RGB', (W, H), (12, 10, 30))
    d = ImageDraw.Draw(panel)
    y = (H - sh) // 2
    d.rectangle((30 - 6, y - 6, 30 + sw + 5, y + sh + 5), fill=(100, 90, 200))   # a C64-blue frame
    panel.paste(big, (30, y))
    return panel


def main():
    want = sys.argv[1:] or list(DEMOS)
    for id_ in want:
        version, frame = DEMOS[id_]
        out = os.path.join(ROOT, 'art', 'panels', id_ + '.png')
        cover(shot(version, frame)).save(out)
        print(id_, '->', out)


main()
