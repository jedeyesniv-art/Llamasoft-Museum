# demo_covers.py - covers from title screens (owner 2026-12-14), for the games with no packaging of their own: Jeff's
# C64 demos (Syncro, Syncro II, Taurus / Torus, Taurus / Torus Two) and the coverdisc's early games (Deflex V,
# 3D Labyrinth, Ratman, Defenda, Rox 64). The screen at its machine's pixel shape (retro8's aspect), never stretched,
# on a 900 x 1200 panel framed in its machine's colour.
#
#   python tools/demo_covers.py        (build\retro8.exe; writes art/panels/<id>.png)
import os, re, subprocess, sys
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORK = os.path.join(ROOT, 'logs', 'demo_covers')
DEMOS = {   # panel id: (version, the frame showing its title screen[, retro8 flags getting there])
    'syncro': ('syncro_c64', 600),
    'syncro_ii': ('syncro_ii_c64', 600),
    'torus': ('torus_c64', 600),
    'torus_two': ('torus_two_c64', 600),
    'deflex_v': ('deflex_v_vic20', 250),        # its "DEFLEX V" banner
    # (its title is a page of text: the Llamasoft llama over "GENERATING MAZE.." instead, after its questions)
    '3d_labyrinth': ('3d_labyrinth_vic20', 1140, ['--padbtn=200:a:8', '--padbtn=330:a:8', '--padbtn=500:a:8']),
    'ratman': ('ratman_vic20', 500),
    'defenda': ('defenda_vic20', 350),          # "DEFENDA IS NOW LOADING", the llama and the points
    'rox_64': ('rox_64_c64', 700),
}
FRAME = {'c64': (100, 90, 200), 'vic20': (80, 170, 160)}   # C64 blue; the VIC-20's cyan


def shot(version, frame, flags=()):
    os.makedirs(WORK, exist_ok=True)
    out = os.path.join(WORK, version + '.bmp')
    r = subprocess.run([os.path.join(ROOT, 'build', 'retro8.exe'), '--game=' + version, '--headless',
                        '--frames=%d' % (frame + 5), '--userdata=' + os.path.join(WORK, 'ud'),
                        '--shot=%d:%s' % (frame, out), *flags], timeout=600, capture_output=True, text=True)
    m = re.findall(r'aspect ([0-9.]+)', r.stdout + r.stderr)
    return Image.open(out).convert('RGB'), float(m[-1])


def cover(screen, aspect, frame_rgb):
    W, H = 900, 1200
    # the picture at its machine's shape (width / height = aspect), whole-pixel sharp then eased to the panel's width
    sw = W - 60
    sh = round(sw / aspect)
    big = screen.resize((screen.width * 6, screen.height * 6), Image.NEAREST).resize((sw, sh), Image.LANCZOS)
    panel = Image.new('RGB', (W, H), (12, 10, 30))
    d = ImageDraw.Draw(panel)
    y = (H - sh) // 2
    d.rectangle((30 - 6, y - 6, 30 + sw + 5, y + sh + 5), fill=frame_rgb)
    panel.paste(big, (30, y))
    return panel


def main():
    want = sys.argv[1:] or list(DEMOS)
    for id_ in want:
        version, frame, *flags = DEMOS[id_]
        out = os.path.join(ROOT, 'art', 'panels', id_ + '.png')
        screen, aspect = shot(version, frame, flags[0] if flags else ())
        cover(screen, aspect, FRAME['vic20' if 'vic20' in version else 'c64']).save(out)
        print(id_, '->', out)


main()
