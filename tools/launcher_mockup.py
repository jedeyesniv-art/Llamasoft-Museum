"""Mock-up pictures of the launcher's new look (owner 2026-12-19: the Steam key art's rust red, cream, scanlines; clean,
restrained), made from the real icons, covers and names - to be marked up before the launcher's code changes.

python -I tools/launcher_mockup.py [out dir]     (default logs\\launcher_mockup)

Writes <view>_4k.png (3840x2160) and <view>_deck.png (1280x800) for: mosaic, grid, list, codex, menu; and
colourways.png. Needs logs\\overhaul_look\\tiles.txt (llamasoft.exe --list-tiles=...).
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
sys.path.insert(0, os.path.dirname(__file__))
import steam_art  # noqa: E402  (the llama and the two colours)

FIELD = steam_art.FIELD            # the rust red
INK = steam_art.INK                # the warm white
DARK = (24, 20, 18)                # near-black, warm
GREY = (52, 46, 42)                # dark grey panels
DEEP = (120, 46, 12)               # the red, a step darker (bars on the field)
FONT = os.path.join(ROOT, 'res', 'museum', 'fonts', 'InterVariable.ttf')
PANELS = os.path.join(ROOT, 'art', 'panels')

COLOURWAYS = [   # area, field, ink
    ('The games', FIELD, INK),
    ('The library', (36, 84, 74), INK),
    ('Settings and menus', (44, 44, 48), INK),
    ('More Llamasoft', (176, 124, 28), (28, 22, 16)),
    ('The museum', (22, 74, 96), INK),
]

TITLES = {'amc': 'Attack of the Mutant Camels', 'rmc': 'Revenge of the Mutant Camels', 'romc': 'Return of the Mutant Camels',
          't2k': 'Tempest 2000', 't3k': 'Tempest 3000', 'txk': 'TxK', 't4k': 'Tempest 4000', 'sg': 'Space Giraffe',
          'grpp': 'Gridrunner++', 'grrev': 'Gridrunner Revolution', 'vlm': 'Virtual Light Machine', 'vlm2': 'VLM-2',
          'gr2018': 'Minotaur Arcade Volume 1', 't2500': 'Tempest 2500: Space Horse', '3d_labyrinth': '3D Labyrinth',
          'rox_iii': 'Rox III', 'syncro_ii': 'Syncro II', 'deflex_v': 'Deflex V', 'rmc_st': 'Revenge of the Mutant Camels',
          'andes_attack_st': 'Andes Attack', 'colourspace_st': 'Colourspace', 'defender_2': 'Defender II',
          'trip_a_tron': 'Trip-A-Tron', 'i_robot': 'I, Robot', 'jeff_minter_story': 'Llamasoft: The Jeff Minter Story'}
YEARS = [1981, 1981, 1981, 1982, 1982, 1982, 1982, 1982, 1982, 1982, 1982, 1983, 1983, 1983, 1983, 1983, 1984, 1984, 1984,
         1984, 1984, 1984, 1985, 1985, 1985, 1985, 1986, 1986, 1986, 1987, 1987, 1988, 1988, 1989, 1990, 1990, 1991, 1992,
         1992, 1993, 1994, 1994, 1996, 2000, 2000, 2000, 2000, 2002, 2004, 2008, 2009, 2009]


def title_of(i):
    if i in TITLES:
        return TITLES[i]
    return ' '.join(w.capitalize() for w in i.replace('mino_', '').split('_'))


def tiles():
    ids = []
    with open(os.path.join(ROOT, 'logs', 'overhaul_look', 'tiles.txt'), encoding='utf-8') as f:
        for line in f:
            p = line.rstrip('\n').split('\t')
            if p and p[0] and p[1] != 'link':
                ids.append(p[0])
    return ids


class Page:
    def __init__(self, w, h, field=FIELD):
        self.w, self.h, self.u = w, h, h / 1080.0
        self.im = Image.new('RGB', (w, h), field)
        self.d = ImageDraw.Draw(self.im)
        self.scan(0, 0, w, h, field)
        self.fonts = {}

    def px(self, v):
        return int(round(v * self.u))

    def scan(self, x, y, w, h, colour, k=0.86, period=4):
        """Scanlines over a red area: the lower half of every row of `period` units a step darker."""
        p = max(2, self.px(period))
        dark = tuple(int(c * k) for c in colour)
        self.d.rectangle([x, y, x + w - 1, y + h - 1], fill=colour)
        for yy in range(y - y % p + p // 2, y + h, p):
            self.d.rectangle([x, max(y, yy), x + w - 1, min(y + h, yy + p - p // 2) - 1], fill=dark)

    def font(self, size, weight='Regular'):
        key = (self.px(size), weight)
        if key not in self.fonts:
            f = ImageFont.truetype(FONT, key[0])
            f.set_variation_by_name(weight)
            self.fonts[key] = f
        return self.fonts[key]

    def text(self, s, x, y, size, colour=INK, weight='Regular', anchor='la'):
        self.d.text((x, y), s, font=self.font(size, weight), fill=colour, anchor=anchor)

    def width(self, s, size, weight='Regular'):
        return self.d.textlength(s, font=self.font(size, weight))

    def box(self, x, y, w, h, colour):
        self.d.rectangle([int(x), int(y), int(x + w) - 1, int(y + h) - 1], fill=colour)

    def frame(self, x, y, w, h, colour, t):
        t = max(1, int(t))
        self.d.rectangle([int(x), int(y), int(x + w) - 1, int(y + h) - 1], outline=colour, width=t)

    def paste(self, im, x, y, w, h, fit=True, nearest=False):
        if im is None:
            return
        iw, ih = im.size
        if fit:
            k = min(w / iw, h / ih)
        else:
            k = max(w / iw, h / ih)
        nw, nh = max(1, int(iw * k)), max(1, int(ih * k))
        im2 = im.resize((nw, nh), Image.NEAREST if nearest else Image.LANCZOS)
        if not fit:
            l, t = (nw - int(w)) // 2, (nh - int(h)) // 2
            im2 = im2.crop((l, t, l + int(w), t + int(h)))
            nw, nh = im2.size
        ox, oy = int(x + (w - nw) / 2), int(y + (h - nh) / 2)
        if im2.mode == 'RGBA':
            self.im.paste(im2, (ox, oy), im2)
        else:
            self.im.paste(im2, (ox, oy))

    def llama(self, x, y, cell, colour=INK):
        for r, row in enumerate(steam_art.LLAMA):
            for c, ch in enumerate(row):
                if ch == 'X':
                    self.box(x + c * cell, y + r * cell, cell, cell, colour)

    def glyph(self, s, x, y, size, ink=INK, paper=None):
        """A pad button: a filled disc (or a lozenge for LB / Start ...) with its letter. Returns its width."""
        f = self.font(size * 0.62, 'Bold')
        tw = self.d.textlength(s, font=f)
        hgt = self.px(size)
        wid = max(hgt, int(tw + hgt * 0.7))
        paper = paper if paper is not None else tuple(self.im.getpixel((min(self.w - 1, int(x)), min(self.h - 1, int(y)))))
        self.d.rounded_rectangle([int(x), int(y), int(x) + wid, int(y) + hgt], radius=hgt // 2, fill=ink)
        self.d.text((x + wid / 2, y + hgt / 2), s, font=f, fill=paper, anchor='mm')
        return wid

    def hints(self, items, y, ink=INK, paper=DARK, size=24):
        """A row of (glyphs, label) from the left margin."""
        x = self.px(72)
        for glyphs, label in items:
            for g in glyphs:
                x += self.glyph(g, x, y, size, ink, paper) + self.px(6)
            x += self.px(6)
            self.text(label, x, y + self.px(size) / 2, size * 0.8, ink, 'Medium', 'lm')
            x += self.width(label, size * 0.8, 'Medium') + self.px(36)


def load(path):
    try:
        return Image.open(path).convert('RGBA')
    except OSError:
        return None


def icon_of(i):
    return load(os.path.join(PANELS, 'icons', i + '.png'))


def cover_of(i):
    return load(os.path.join(PANELS, i + '.png'))


def header(p, shelves=True, area='Collection', door=True, count='13 of 72'):
    u = p.px
    p.box(0, 0, p.w, u(118), DEEP)   # (owner 2026-12-19: the shelves' darker red up to the top - one colour)
    p.llama(u(72), u(26), max(1, u(3)))
    p.text('The Llamasoft Museum', u(160), u(30), 34, INK, 'SemiBold')
    p.text(area, u(160), u(74), 22, (236, 214, 190), 'Regular')
    if door:   # the museum's door: its own colourway, on its own button
        label = 'Walk the museum'
        wid = p.width(label, 22, 'SemiBold') + u(96)
        x = p.w - u(72) - wid
        p.box(x, u(34), wid, u(52), COLOURWAYS[4][1])
        gw = p.glyph('R3', x + u(14), u(46), 28, INK, COLOURWAYS[4][1])
        p.text(label, x + u(26) + gw, u(60), 22, INK, 'SemiBold', 'lm')
        p.text(count, x - u(36), u(60), 20, (236, 214, 190), 'Regular', 'rm')
    if shelves:
        names = ['All', 'Favourites', 'VIC-20', 'C16', 'C64', 'Atari 8-bit', 'Spectrum', 'Atari ST', 'Amiga', 'Falcon',
                 'Jaguar', 'Nuon', 'Xbox 360', 'PS Vita', 'PC', 'iOS', 'Steam', 'More Llamasoft']
        y = u(118)
        p.box(0, y, p.w, u(64), DEEP)
        x = u(72)
        x += p.glyph('LB', x, y + u(18), 28, INK, DEEP) + u(22)
        for k, n in enumerate(names):
            wid = p.width(n, 22, 'SemiBold' if k == 0 else 'Medium')
            if x + wid > p.w - u(150):
                break
            if k == 0:
                p.box(x - u(16), y + u(10), wid + u(32), u(44), INK)
                p.text(n, x, y + u(32), 22, FIELD, 'SemiBold', 'lm')
            else:
                p.text(n, x, y + u(32), 22, INK, 'Medium', 'lm')
            x += wid + u(40)
        p.glyph('RB', x, y + u(18), 28, INK, DEEP)


def footer(p, title, sub, version=None, list_view=False):
    u = p.px
    y = p.h - u(170)
    p.box(0, y, p.w, u(170), DARK)
    p.text(title, u(72), y + u(18), 44, INK, 'SemiBold')
    p.text(sub, u(72), y + u(74), 22, (200, 188, 168), 'Regular')
    if version:
        wid = p.width(version, 24, 'Medium')
        x = p.w - u(72) - wid
        p.text(version, x, y + u(44), 24, INK, 'Medium', 'lm')
        p.glyph('X', x - u(52), y + u(26), 34, INK, DARK)
        p.text('1 of 2', p.w - u(72), y + u(82), 18, (200, 188, 168), 'Regular', 'ra')
    p.hints([(['A'], 'Start'), (['Y'], 'Favourite'), (['R'], 'About this game'), (['LB', 'RB'], 'Shelf'),
             (['LT', 'RT'], 'View'), (['Start'], 'Filter'), (['Back'], 'Menu'), (['B'], 'Quit')], y + u(122))


def mosaic(w, h, ids, sel=12):
    p = Page(w, h)
    u = p.px
    header(p)
    top, bottom = u(182), h - u(170)
    cols = 12
    rows = (len(ids) + cols - 1) // cols
    gap = u(14)
    ts = min((bottom - top - u(48) - gap * (rows - 1)) / rows, (w - u(144) - gap * (cols - 1)) / cols)
    x0 = (w - (cols * ts + (cols - 1) * gap)) / 2
    y0 = top + (bottom - top - (rows * ts + (rows - 1) * gap)) / 2
    for k, i in enumerate(ids):
        r, c = divmod(k, cols)
        x, y = x0 + c * (ts + gap), y0 + r * (ts + gap)
        on = k == sel
        if on:
            g = u(10)
            p.box(x - g, y - g, ts + 2 * g, ts + 2 * g, INK)
        p.box(x, y, ts, ts, DARK)
        ic = icon_of(i)
        m = ts * 0.12
        if ic is not None:
            p.paste(ic, x + m, y + m, ts - 2 * m, ts - 2 * m, nearest=max(ic.size) <= 64)
        else:
            p.paste(cover_of(i), x, y, ts, ts, fit=False)
    footer(p, title_of(ids[sel]), '1983   VIC-20   Llamasoft', 'VIC-20, enhanced')
    return p.im


def grid(w, h, ids, sel=7):
    p = Page(w, h)
    u = p.px
    header(p, count='8 of 72')
    top, bottom = u(182), h - u(170)
    cols = 6 if w / h > 1.7 else 5
    gap = u(34)
    tw = (w - u(144) - gap * (cols - 1)) / cols * 0.94
    th = tw * 4 / 3
    x0 = (w - (cols * tw + (cols - 1) * gap)) / 2
    y0 = top + u(40)
    p.im.paste(FIELD, (0, 0, 0, 0))
    for k, i in enumerate(ids[:cols * 3]):
        r, c = divmod(k, cols)
        x, y = x0 + c * (tw + gap), y0 + r * (th + gap + u(8))
        if y > bottom:
            break
        if k == sel:
            g = u(12)
            p.box(x - g, y - g, tw + 2 * g, th + 2 * g, INK)
        p.box(x, y, tw, th, DARK)
        p.paste(cover_of(i), x, y, tw, th, fit=False)
    footer(p, title_of(ids[sel]), '1982   VIC-20, C64, Atari 8-bit   Llamasoft', 'C64, enhanced')
    return p.im


def listing(w, h, ids, sel=12):
    p = Page(w, h)
    u = p.px
    header(p)
    top, bottom = u(182), h - u(86)
    # the directory: left
    lx, lw = u(72), int(w * 0.40)
    y = top + u(26)
    rh = u(46)
    last = None
    first = max(0, sel - 6)
    for k in range(first, len(ids)):
        yr = YEARS[min(k, len(YEARS) - 1)]
        if yr != last:
            if y + u(60) > bottom:
                break
            p.text(str(yr), lx, y + u(10), 20, INK, 'Bold')
            p.box(lx + u(70), y + u(22), lw - u(70), max(1, u(2)), INK)
            y += u(44)
            last = yr
        if y + rh > bottom:
            break
        on = k == sel
        if on:
            p.box(lx - u(16), y, lw + u(32), rh, INK)
        p.text(title_of(ids[k]), lx, y + rh / 2, 26, FIELD if on else INK, 'SemiBold' if on else 'Regular', 'lm')
        p.text('VIC-20' if k % 3 else 'VIC-20  C64', lx + lw, y + rh / 2, 18, FIELD if on else (236, 214, 190), 'Medium', 'rm')
        y += rh
    # the game in focus: right, on a dark panel
    px0 = lx + lw + u(72)
    pw = w - px0 - u(72)
    p.box(px0, top + u(26), pw, bottom - top - u(52), DARK)
    cw = min(pw * 0.36, (bottom - top - u(120)) * 0.75)
    ch = cw * 4 / 3
    p.paste(cover_of(ids[sel]), px0 + u(36), top + u(62), cw, ch, fit=False)
    tx = px0 + u(36) + cw + u(40)
    p.text(title_of(ids[sel]), tx, top + u(58), 44, INK, 'SemiBold')
    p.text('It is all about drawing boxes', tx, top + u(122), 24, (220, 206, 184), 'Regular')
    facts = [('Released', '1983'), ('Machine', 'VIC-20'), ('By', 'Jeff Minter, Llamasoft'), ('Versions', 'Enhanced, Original'),
             ('In the museum', 'The hall')]
    fy = top + u(190)
    for a, b in facts:
        p.text(a, tx, fy, 20, (200, 188, 168), 'Medium')
        p.text(b, tx + u(190), fy, 20, INK, 'Regular')
        fy += u(38)
    p.box(0, p.h - u(86), p.w, u(86), DARK)
    p.hints([(['A'], 'Start'), (['R'], 'About this game'), (['X'], 'Version'), (['Y'], 'Favourite'), (['LB', 'RB'], 'Shelf'),
             (['LT', 'RT'], 'View'), (['Start'], 'Filter'), (['Back'], 'Menu')], p.h - u(58))
    return p.im


ABOUT = [
    'Traxx is a maze game of painted lines. The screen is a grid of thirty-six squares on rails; the runner paints the '
    'rail behind it, and a square is won by running round three of its sides and back onto painted rail.',
    'The painted line reaches only twelve cells. Run further without closing a square, or cross your own line, and it '
    'is wiped - so the game is played one box at a time, each new box started from the last.',
    'It was written for the unexpanded VIC-20 in 1983, between Laser Zone and Matrix, and is one of the few Llamasoft '
    'games of the time with nothing to shoot: the pursuers cannot be killed, only avoided.',
]


def wrap(p, s, size, width, weight='Regular'):
    words, lines, cur = s.split(), [], ''
    for wd in words:
        t = (cur + ' ' + wd).strip()
        if p.width(t, size, weight) > width and cur:
            lines.append(cur)
            cur = wd
        else:
            cur = t
    if cur:
        lines.append(cur)
    return lines


def codex(w, h, ids, sel=12):
    p = Page(w, h)
    u = p.px
    header(p, shelves=False, area='Collection   /   Traxx', count='')
    top, bottom = u(118), h - u(86)
    # left: cover, a screenshot
    lx = u(72)
    cw = min(u(360), (bottom - top - u(96)) * 0.42)
    ch = cw * 4 / 3
    p.box(lx - u(8), top + u(40) - u(8), cw + u(16), ch + u(16), INK)
    p.paste(cover_of(ids[sel]), lx, top + u(40), cw, ch, fit=False)
    shot = load(os.path.join(ROOT, 'tests', 'golden', 'traxx_vic20@1490.png'))
    sh = cw * 0.75
    sy = top + u(40) + ch + u(36)
    if sy + sh < bottom - u(10):
        p.box(lx, sy, cw, sh, DARK)
        p.paste(shot, lx, sy, cw, sh, fit=False)
    # middle: the text
    tx = lx + cw + u(64)
    tw = int(w * 0.44)
    y = top + u(34)
    p.text(title_of(ids[sel]), tx, y, 64, INK, 'SemiBold')
    y += u(84)
    p.text('A maze of painted lines: close every box before the pursuers reach you', tx, y, 26, INK, 'Medium')
    y += u(64)
    for para in ABOUT:
        for line in wrap(p, para, 24, tw):
            if y + u(34) > bottom - u(10):
                break
            p.text(line, tx, y, 24, INK, 'Regular')
            y += u(36)
        y += u(18)
    # controls
    if y + u(180) < bottom:
        p.text('Controls', tx, y, 22, INK, 'Bold')
        p.box(tx + u(120), y + u(14), tw - u(120), max(1, u(2)), INK)
        y += u(46)
        for glyphs, label in [(['L'], 'Move along the rails (d-pad too)'), (['A'], 'Start a game'),
                              (['X'], 'Options screen: how many pursuers'), (['Back'], 'The menu')]:
            x = tx
            for g in glyphs:
                x += p.glyph(g, x, y, 30, INK, FIELD) + u(8)
            p.text(label, tx + u(120), y + u(15), 24, INK, 'Regular', 'lm')
            y += u(44)
    # right: versions, facts, documents - dark panels
    rx = tx + tw + u(64)
    rw = w - rx - u(72)
    y = top + u(40)
    p.box(rx, y, rw, u(196), DARK)
    p.text('Versions', rx + u(28), y + u(22), 20, (200, 188, 168), 'Bold')
    p.box(rx + u(16), y + u(62), rw - u(32), u(56), INK)
    p.text('VIC-20, enhanced', rx + u(34), y + u(90), 24, DARK, 'SemiBold', 'lm')
    p.glyph('A', rx + rw - u(170), y + u(74), 30, DARK, INK)
    p.text('Start', rx + rw - u(40), y + u(90), 22, DARK, 'SemiBold', 'rm')
    p.text('VIC-20, original', rx + u(34), y + u(150), 24, INK, 'Regular', 'lm')
    y += u(196) + u(24)
    fh = u(300)
    if y + fh < bottom:
        p.box(rx, y, rw, fh, DARK)
        p.text('Facts', rx + u(28), y + u(22), 20, (200, 188, 168), 'Bold')
        fy = y + u(66)
        for a, b in [('Released', '1983'), ('Machine', 'VIC-20'), ('By', 'Jeff Minter'), ('Publisher', 'Llamasoft'),
                     ('Game file', 'llamasoft.co.uk'), ('In the museum', 'The hall')]:
            p.text(a, rx + u(28), fy, 20, (200, 188, 168), 'Medium')
            p.text(b, rx + u(200), fy, 20, INK, 'Regular')
            fy += u(36)
        y += fh + u(24)
    if y + u(150) < bottom:
        lib = COLOURWAYS[1][1]
        p.box(rx, y, rw, u(150), lib)
        p.text('Documents', rx + u(28), y + u(22), 20, INK, 'Bold')
        p.text('Cassette inlay and instructions', rx + u(28), y + u(64), 22, INK, 'Regular')
        p.text('In the library - coming later', rx + u(28), y + u(102), 18, (206, 222, 214), 'Regular')
    p.box(0, p.h - u(86), p.w, u(86), DARK)
    p.hints([(['A'], 'Start'), (['X'], 'Version'), (['Y'], 'Favourite'), (['LB', 'RB'], 'Previous / next game'),
             (['R'], 'Scroll'), (['B'], 'Back')], p.h - u(58))
    return p.im


def menu(w, h, ids):
    base = mosaic(w, h, ids)
    p = Page(w, h)
    p.im = base
    p.d = ImageDraw.Draw(p.im)
    u = p.px
    field = COLOURWAYS[2][1]
    # the games dimmed behind, the menu a panel in the settings' colourway on the left
    dim = Image.new('RGB', (w, h), (0, 0, 0))
    p.im.paste(Image.blend(p.im, dim, 0.45), (0, 0))
    p.d = ImageDraw.Draw(p.im)
    pw = int(w * 0.36)
    p.box(0, 0, pw, h, field)
    p.llama(u(72), u(40), max(1, u(3)))
    p.text('Menu', u(160), u(44), 40, INK, 'SemiBold')
    rows = [('Walk the museum', '', False), ('', '', None), ('View', 'Mosaic', True), ('Fullscreen', 'On', False),
            ('Master volume', '80%', False), ('Even loudness', 'On', False), ('Game files folder', 'Game Files', False),
            ('', '', None), ('Add to Steam', '', False), ('Check for updates', '', False), ('Credits', '', False),
            ('', '', None), ('Quit', '', False)]
    y = u(150)
    for a, b, on in rows:
        if on is None:
            p.box(u(72), y + u(12), pw - u(144), max(1, u(2)), (96, 96, 102))
            y += u(26)
            continue
        if on:
            p.box(u(40), y, pw - u(80), u(56), INK)
        p.text(a, u(72), y + u(28), 26, field if on else INK, 'SemiBold' if on else 'Regular', 'lm')
        if b:
            p.text(('<  ' + b + '  >') if on else b, pw - u(72), y + u(28), 24, field if on else (206, 206, 212), 'Medium', 'rm')
        y += u(60)
    p.hints([(['A'], 'Choose'), (['L'], 'Change'), (['B'], 'Close')], h - u(70), INK, field)
    return p.im


def colourways(w=1920, h=420):
    p = Page(w, h, DARK)
    p.box(0, 0, w, h, DARK)
    n = len(COLOURWAYS)
    cw = (w - 72 * 2 - 24 * (n - 1)) / n
    for k, (name, field, ink) in enumerate(COLOURWAYS):
        x = 72 + k * (cw + 24)
        if k in (0, ):
            p.scan(int(x), 60, int(cw), 300, field)
        else:
            p.box(x, 60, cw, 300, field)
        p.llama(x + 28, 92, 4, ink)
        p.text(name, x + 28, 220, 30, ink, 'SemiBold')
        p.text('Aa  The quick llama  1983', x + 28, 270, 20, ink, 'Regular')
        p.box(x + 28, 310, 150, 30, ink)
        p.text('Selected', x + 40, 325, 18, field, 'SemiBold', 'lm')
    return p.im


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, 'logs', 'launcher_mockup')
    os.makedirs(out, exist_ok=True)
    ids = tiles()
    for name, fn in (('mosaic', mosaic), ('grid', grid), ('list', listing), ('codex', codex), ('menu', menu)):
        for tag, (w, h) in (('4k', (3840, 2160)), ('deck', (1280, 800))):
            fn(w, h, ids).save(os.path.join(out, f'{name}_{tag}.png'))
        fn(1920, 1080, ids).save(os.path.join(out, f'{name}_1080.png'))
    colourways().save(os.path.join(out, 'colourways.png'))
    print('written to', out)


if __name__ == '__main__':
    main()
