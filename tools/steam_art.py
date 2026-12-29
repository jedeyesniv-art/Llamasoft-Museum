"""Llamasoft Museum's own art (owner 2026-12-17: "quite minimalist", in the spirit of 3D Labyrinth's Llamasoft flag
- a dark orange field, a white llama, scanlines). A fresh drawing: our own llama and lettering, drawn on a coarse
"machine" grid and shown with a scanline in every grid row.

python -I tools/steam_art.py [out dir]      (default art\\steam\\ - in git too, for links to the pictures)

  capsule_600x900.png      library grid (portrait; the Deck's main view)
  wide_capsule_920x430.png the "recent games" row
  hero_1920x620.png        the banner at the top of the game's page (no text: Steam puts the logo over it)
  logo.png                 transparent, over the hero
  icon_256.png             the llama on its field
  flag_1600x1000.png       the flag itself (to look at; also the README's / a release page's picture)
and, in the repo: res/collection.ico (the launcher's program icon: 16 / 24 / 32 / 48 / 64 / 128 / 256), and
src/museum/splash.png (1920 x 1080: the museum's boot splash - project.godot application/boot_splash, owner
2026-12-20: "when the museum boots we get a Godot splash. Can we make it our key art?").

Edition: --edition=collection adds "THE COLLECTION" under the name (the Collection alone); the default is the plain
name (the Collection + the museum).
"""
import os
import shutil
import sys

from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))

FIELD = (170, 70, 20)      # the dark orange
INK = (250, 238, 214)      # the llama and the letters: a warm white
SCAN = 0.70                # the dark half of each grid row, as a fraction of its colour

# Our llama, standing, facing right (X = ink). 24 x 22 cells.
LLAMA = [
    '..................X.X...',
    '..................XXX...',
    '.................XXXXX..',
    '.................XXXXXXX',
    '.................XXXX...',
    '.................XXX....',
    '.................XXX....',
    '.................XXX....',
    '.................XXX....',
    '.................XXX....',
    '.XX..............XXX....',
    '..XXXXXXXXXXXXXXXXXX....',
    '..XXXXXXXXXXXXXXXXXX....',
    '...XXXXXXXXXXXXXXXXX....',
    '...XXXXXXXXXXXXXXXX.....',
    '....XXXXXXXXXXXXXX......',
    '....XX.XX.....XX.XX.....',
    '....XX.XX.....XX.XX.....',
    '....XX.XX.....XX.XX.....',
    '....XX.XX.....XX.XX.....',
    '....XX.XX.....XX.XX.....',
    '...XXX.XXX...XXX.XXX....',
]

# Our letters: 5 x 7, square-cornered.
FONT = {
    'A': ['.XXX.', 'X...X', 'X...X', 'XXXXX', 'X...X', 'X...X', 'X...X'],
    'C': ['.XXXX', 'X....', 'X....', 'X....', 'X....', 'X....', '.XXXX'],
    'E': ['XXXXX', 'X....', 'X....', 'XXXX.', 'X....', 'X....', 'XXXXX'],
    'F': ['XXXXX', 'X....', 'X....', 'XXXX.', 'X....', 'X....', 'X....'],
    'H': ['X...X', 'X...X', 'X...X', 'XXXXX', 'X...X', 'X...X', 'X...X'],
    'I': ['XXXXX', '..X..', '..X..', '..X..', '..X..', '..X..', 'XXXXX'],
    'L': ['X....', 'X....', 'X....', 'X....', 'X....', 'X....', 'XXXXX'],
    'M': ['X...X', 'XX.XX', 'X.X.X', 'X.X.X', 'X...X', 'X...X', 'X...X'],
    'N': ['X...X', 'XX..X', 'X.X.X', 'X..XX', 'X...X', 'X...X', 'X...X'],
    'O': ['.XXX.', 'X...X', 'X...X', 'X...X', 'X...X', 'X...X', '.XXX.'],
    'S': ['.XXXX', 'X....', 'X....', '.XXX.', '....X', '....X', 'XXXX.'],
    'T': ['XXXXX', '..X..', '..X..', '..X..', '..X..', '..X..', '..X..'],
    'U': ['X...X', 'X...X', 'X...X', 'X...X', 'X...X', 'X...X', '.XXX.'],
    ' ': ['...'] * 7,
    # (the rest of the alphabet, the digits and a little punctuation - 2026-12-20, for the museum's placards:
    # tools/museum/plaques.py; the art above uses none of them)
    'B': ['XXXX.', 'X...X', 'X...X', 'XXXX.', 'X...X', 'X...X', 'XXXX.'],
    'D': ['XXXX.', 'X...X', 'X...X', 'X...X', 'X...X', 'X...X', 'XXXX.'],
    'G': ['.XXXX', 'X....', 'X....', 'X..XX', 'X...X', 'X...X', '.XXXX'],
    'J': ['....X', '....X', '....X', '....X', '....X', 'X...X', '.XXX.'],
    'K': ['X...X', 'X..X.', 'X.X..', 'XX...', 'X.X..', 'X..X.', 'X...X'],
    'P': ['XXXX.', 'X...X', 'X...X', 'XXXX.', 'X....', 'X....', 'X....'],
    'Q': ['.XXX.', 'X...X', 'X...X', 'X...X', 'X.X.X', 'X..X.', '.XX.X'],
    'R': ['XXXX.', 'X...X', 'X...X', 'XXXX.', 'X.X..', 'X..X.', 'X...X'],
    'V': ['X...X', 'X...X', 'X...X', 'X...X', 'X...X', '.X.X.', '..X..'],
    'W': ['X...X', 'X...X', 'X...X', 'X.X.X', 'X.X.X', 'XX.XX', 'X...X'],
    'X': ['X...X', 'X...X', '.X.X.', '..X..', '.X.X.', 'X...X', 'X...X'],
    'Y': ['X...X', 'X...X', '.X.X.', '..X..', '..X..', '..X..', '..X..'],
    'Z': ['XXXXX', '....X', '...X.', '..X..', '.X...', 'X....', 'XXXXX'],
    '0': ['.XXX.', 'X...X', 'X..XX', 'X.X.X', 'XX..X', 'X...X', '.XXX.'],
    '1': ['..X..', '.XX..', '..X..', '..X..', '..X..', '..X..', '.XXX.'],
    '2': ['.XXX.', 'X...X', '....X', '...X.', '..X..', '.X...', 'XXXXX'],
    '3': ['XXXX.', '....X', '....X', '.XXX.', '....X', '....X', 'XXXX.'],
    '4': ['...X.', '..XX.', '.X.X.', 'X..X.', 'XXXXX', '...X.', '...X.'],
    '5': ['XXXXX', 'X....', 'X....', 'XXXX.', '....X', '....X', 'XXXX.'],
    '6': ['.XXX.', 'X....', 'X....', 'XXXX.', 'X...X', 'X...X', '.XXX.'],
    '7': ['XXXXX', '....X', '...X.', '..X..', '..X..', '..X..', '..X..'],
    '8': ['.XXX.', 'X...X', 'X...X', '.XXX.', 'X...X', 'X...X', '.XXX.'],
    '9': ['.XXX.', 'X...X', 'X...X', '.XXXX', '....X', '....X', '.XXX.'],
    '-': ['...', '...', '...', 'XXX', '...', '...', '...'],
    '.': ['.', '.', '.', '.', '.', '.', 'X'],
    ':': ['.', '.', 'X', '.', '.', 'X', '.'],
    "'": ['X', 'X', '.', '.', '.', '.', '.'],
    '/': ['....X', '...X.', '...X.', '..X..', '.X...', '.X...', 'X....'],
}


def text_cells(s, gap=1):
    rows = [''] * 7
    for i, ch in enumerate(s):
        g = FONT[ch]
        for r in range(7):
            rows[r] += g[r] + ('.' * gap if i < len(s) - 1 else '')
    return rows


class Grid:
    """A coarse canvas of cells: None = the field (or clear), else ink."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.cells = [[False] * w for _ in range(h)]

    def put(self, sprite, x, y, k=1):
        for r, line in enumerate(sprite):
            for c, ch in enumerate(line):
                if ch == 'X':
                    for dy in range(k):
                        for dx in range(k):
                            yy, xx = y + r * k + dy, x + c * k + dx
                            if 0 <= yy < self.h and 0 <= xx < self.w:
                                self.cells[yy][xx] = True

    def put_centred(self, sprite, cx, y, k=1):
        self.put(sprite, cx - len(sprite[0]) * k // 2, y, k)

    def render(self, px, field=True, out_w=None, out_h=None):
        """Each cell px x px; the lower part of each cell row dimmed (the scanline). field=False: clear background."""
        W, H = self.w * px, self.h * px
        img = Image.new('RGBA', (W, H), FIELD + (255,) if field else (0, 0, 0, 0))
        pix = img.load()
        dark_from = max(1, round(px * 0.6))
        for y in range(H):
            dim = (y % px) >= dark_from
            cy = y // px
            for x in range(W):
                if self.cells[cy][x // px]:
                    c = INK
                elif field:
                    c = FIELD
                else:
                    continue
                if dim:
                    c = tuple(int(v * SCAN) for v in c)
                pix[x, y] = c + (255,)
        if out_w and (out_w, out_h) != (W, H):   # centre on a field of the exact size (cells stay square)
            full = Image.new('RGBA', (out_w, out_h), (0, 0, 0, 0))
            if field:
                full = Grid.field(out_w, out_h, px)
            full.alpha_composite(img, ((out_w - W) // 2, (out_h - H) // 2))
            img = full
        return img

    @staticmethod
    def field(w, h, px):
        img = Image.new('RGBA', (w, h), FIELD + (255,))
        dark = tuple(int(v * SCAN) for v in FIELD) + (255,)
        dark_from = max(1, round(px * 0.6))
        for y in range(h):
            if (y % px) >= dark_from:
                img.paste(dark, (0, y, w, y + 1))
        return img


def lockup(edition, k_llama=2):
    """The llama over the name: cell rows, centred on a common axis. Returns (sprites with offsets, w, h)."""
    name = [text_cells('LLAMASOFT'), text_cells('MUSEUM')]
    sub = text_cells('THE COLLECTION') if edition == 'collection' else None
    return name, sub


def compose(w_cells, h_cells, edition, k_llama, k_text, top=None, field=True):
    g = Grid(w_cells, h_cells)
    name, sub = lockup(edition)
    lh = len(LLAMA) * k_llama
    th = 7 * k_text
    block = lh + 4 * k_text + th + 2 * k_text + th + (4 * k_text + 7 if sub else 0)
    y = top if top is not None else (h_cells - block) // 2
    g.put_centred(LLAMA, w_cells // 2, y, k_llama)
    y += lh + 4 * k_text
    g.put_centred(name[0], w_cells // 2, y, k_text)
    y += th + 2 * k_text
    g.put_centred(name[1], w_cells // 2, y, k_text)
    if sub:
        y += th + 4 * k_text
        g.put_centred(sub, w_cells // 2, y, 1)
    return g


def save(img, out, name):
    img.convert('RGBA' if img.mode == 'RGBA' and name == 'logo.png' else 'RGB').save(os.path.join(out, name))


def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    edition = 'museum'
    for a in sys.argv[1:]:
        if a.startswith('--edition='):
            edition = a.split('=', 1)[1]
    out = args[0] if args else os.path.join(ROOT, 'art', 'steam')
    os.makedirs(out, exist_ok=True)

    px = 6   # the hero's cell, in output pixels
    # capsule 600 x 900: 150 x 225 cells of 4 px
    save(compose(150, 225, edition, 4, 2, top=40).render(4), out, 'capsule_600x900.png')
    # the flag 1600 x 1000 (to look at): cells of 8 px
    save(compose(200, 125, edition, 3, 2).render(8), out, 'flag_1600x1000.png')
    # wide 920 x 430: llama left, name right
    g = Grid(230, 107)   # cells of 4 px
    g.put(LLAMA, 14, (107 - len(LLAMA) * 3) // 2, 3)
    ty = 30 if edition == 'collection' else 36
    g.put(text_cells('LLAMASOFT'), 102, ty, 2)
    g.put(text_cells('MUSEUM'), 102, ty + 20, 2)
    if edition == 'collection':
        g.put(text_cells('THE COLLECTION'), 102, ty + 40, 1)
    save(g.render(4, out_w=920, out_h=430), out, 'wide_capsule_920x430.png')
    # hero 1920 x 620: the field, a big llama low on the right, no text (Steam lays the logo on the left)
    g = Grid(320, 104)
    g.put(LLAMA, 196, (104 - len(LLAMA) * 4) // 2, 4)
    save(g.render(px, out_w=1920, out_h=620), out, 'hero_1920x620.png')
    # logo (transparent): the lockup alone, cells of 8 px
    lg = compose(84, 84 if edition == 'collection' else 76, edition, 2, 1, top=1)
    lg.render(8, field=False).save(os.path.join(out, 'logo.png'))
    # icon: the llama on its field (cells of 8 in 256: the llama 24 x 22 in a 32 x 32 grid)
    ic = Grid(32, 32)
    ic.put(LLAMA, 4, 5, 1)
    icon = ic.render(8)
    save(icon, out, 'icon_256.png')
    # the museum's boot splash 1920 x 1080: the flag's lockup on a 16:9 field (always the museum's name), two thirds
    # of the flag's size, its scanlines too (owner 2026-12-20: "a third smaller on the screen, with scanlines scaled
    # down as well"): drawn three times over (cells of 16 px, 360 x 203 of them) and boxed down 3:1 - cells of 5 1/3
    splash = compose(360, 203, 'museum', 3, 2).render(16)
    splash = splash.crop((0, 4, 5760, 3244)).resize((1920, 1080), Image.BOX)
    save(splash, os.path.join(ROOT, 'src', 'museum'), 'splash.png')
    # res/collection.ico: big sizes from the scanlined icon; small ones plain (scanlines turn to mush below 48)
    plain = Image.new('RGBA', (32, 32), FIELD + (255,))
    for r, line in enumerate(LLAMA):
        for c, ch in enumerate(line):
            if ch == 'X':
                plain.putpixel((4 + c, 5 + r), INK + (255,))
    def at(s):   # (every size drawn for itself: Pillow fills a missing one with the nearest, 32 for 48 .. 128)
        if s == 256: return icon.convert('RGBA').resize((256, 256), Image.LANCZOS) if icon.size != (256, 256) else icon.convert('RGBA')
        if s % 32: return plain.resize((768, 768), Image.NEAREST).resize((s, s), Image.BOX)
        k = s // 32
        im = plain.resize((s, s), Image.NEAREST)
        for y in range(s if k > 2 else 0):
            if y % k >= k - max(1, int(k * 0.4)):   # (each cell's scanline)
                for x in range(s): im.putpixel((x, y), tuple(int(v * 0.7) for v in im.getpixel((x, y))[:3]) + (255,))
        return im
    sizes = [16, 24, 32, 48, 64, 128, 256]
    ico_path = os.path.join(ROOT, 'res', 'collection.ico')
    drawn = [at(s) for s in sizes]
    drawn[-1].save(ico_path, sizes=[(s, s) for s in sizes], append_images=drawn[:-1], bitmap_format='bmp')
    shutil.copyfile(ico_path, os.path.join(ROOT, 'src', 'museum', 'museum.ico'))   # (the museum's program: export_presets.cfg)
    print('made capsule, flag, wide, hero, logo, icon ->', out)
    print('made', ico_path)


if __name__ == '__main__':
    main()
