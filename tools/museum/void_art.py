"""The void's own art (src/museum/void_set.gd; owner 2026-12-19: the living room "a fragment of a reality floating
here in the void ... a scattering of Xbox360 games around on the floor and other items you might find in a 25 year
old's apartment. Messy but not dirty, and evocative of that era"): the printed things of a flat of 2008, made here
by drawing and noise -> Museum\\art\\void\\*.png. Never in git. Every title, band, magazine and brand on them is made
up: nothing here is a real product's cover.

    python -I tools/museum/void_art.py [name ...]      all of it, or the pictures named
    python -I tools/museum/void_art.py --sheet F       a contact sheet of what is there

  cases     16 game covers, 4 x 4 (each 270 x 380: a console game's case of the day - a pale band across its head)
  dvds      8 film covers, 4 x 2 (a DVD's black keep case)
  mags      4 magazine covers, 2 x 2
  posters   3 posters side by side (a gig, a print of rings, a film)
  pizza     a pizza box's lid
  cans      3 can labels side by side (an energy drink, a cola, a lager), each wraps its can once
  calendar  a wall calendar open at a month of 2008
"""
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "Museum", "art", "void")
FONTS = r"C:\Windows\Fonts"
INTER = os.path.join(ROOT, "res", "museum", "fonts", "InterVariable.ttf")


def font(name, size):
    for f in (os.path.join(FONTS, name), INTER):
        try:
            return ImageFont.truetype(f, size)
        except OSError:
            pass
    return ImageFont.load_default()


def noise(w, h, f, seed):
    """Smooth noise 0..1: random values on a grid of f cells, enlarged."""
    rng = np.random.default_rng(seed)
    small = Image.fromarray((rng.random((max(2, h // f), max(2, w // f))) * 255).astype(np.uint8))
    return np.asarray(small.resize((w, h), Image.BICUBIC)).astype(np.float32) / 255.0


def gradient(w, h, top, bottom):
    a = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None, None]
    img = np.asarray(top, np.float32)[None, None, :] * (1.0 - a) + np.asarray(bottom, np.float32)[None, None, :] * a
    return Image.fromarray(np.broadcast_to(img, (h, w, 3)).astype(np.uint8).copy())


def fit(draw, text, name, width, start):
    size = start
    while size > 8:
        f = font(name, size)
        if draw.textlength(text, font=f) <= width:
            return f
        size -= 1
    return font(name, 8)


def title(img, text, name, box, colour, shadow=(0, 0, 0), start=64, gap=0.95):
    """A title in a box (x0, y0, x1, y1): its words one to a line, each as wide as fits."""
    d = ImageDraw.Draw(img)
    x0, y0, x1, y1 = box
    words = text.split("|")
    y = y0
    for w in words:
        f = fit(d, w, name, x1 - x0, start)
        tw = d.textlength(w, font=f)
        x = x0 + (x1 - x0 - tw) / 2
        if shadow is not None:
            d.text((x + 2, y + 3), w, font=f, fill=shadow)
        d.text((x, y), w, font=f, fill=colour)
        y += int(f.size * gap)
    return y


# --------------------------------------------------------------------------------------------- the covers' art

def art(kind, w, h, seed, a, b, c):
    """A picture w x h in one of a few manners, in three colours (dark, mid, bright)."""
    rng = np.random.default_rng(seed)
    img = gradient(w, h, a, b)
    d = ImageDraw.Draw(img, "RGBA")
    if kind == "planet":            # a world's limb, stars, a ship's trail
        for _ in range(140):
            x, y = rng.integers(0, w), rng.integers(0, h)
            v = int(rng.integers(120, 255))
            d.point((x, y), (v, v, v, 255))
        r = int(w * 0.9)
        d.ellipse((w * 0.5 - r, h * 0.62, w * 0.5 + r, h * 0.62 + 2 * r), fill=c + (255,))
        d.ellipse((w * 0.5 - r, h * 0.66, w * 0.5 + r, h * 0.66 + 2 * r), fill=tuple(int(v * 0.35) for v in c) + (255,))
        d.line((w * 0.1, h * 0.55, w * 0.8, h * 0.2), fill=(255, 255, 255, 200), width=3)
        d.ellipse((w * 0.78, h * 0.17, w * 0.84, h * 0.23), fill=(255, 255, 255, 255))
    elif kind == "road":            # a road to a low sun
        d.ellipse((w * 0.25, h * 0.2, w * 0.75, h * 0.2 + w * 0.5), fill=c + (255,))
        d.rectangle((0, h * 0.5, w, h), fill=tuple(int(v * 0.25) for v in a) + (255,))
        d.polygon(((w * 0.46, h * 0.5), (w * 0.54, h * 0.5), (w * 1.1, h), (-w * 0.1, h)), fill=(30, 30, 36, 255))
        for i in range(7):
            k0, k1 = (i / 7.0) ** 2, ((i + 0.5) / 7.0) ** 2
            y0, y1 = h * (0.5 + 0.5 * k0), h * (0.5 + 0.5 * k1)
            d.polygon(((w * 0.5 - 2 - 8 * k0, y0), (w * 0.5 + 2 + 8 * k0, y0), (w * 0.5 + 2 + 8 * k1, y1), (w * 0.5 - 2 - 8 * k1, y1)), fill=(240, 240, 220, 255))
    elif kind == "figure":          # a figure against the light
        d.ellipse((w * 0.1, h * 0.05, w * 0.9, h * 0.05 + w * 0.8), fill=c + (120,))
        cx = w * 0.5
        d.ellipse((cx - w * 0.09, h * 0.3, cx + w * 0.09, h * 0.3 + w * 0.18), fill=(8, 8, 10, 255))
        d.polygon(((cx - w * 0.22, h * 0.52), (cx + w * 0.22, h * 0.52), (cx + w * 0.3, h), (cx - w * 0.3, h)), fill=(8, 8, 10, 255))
        d.rectangle((cx - w * 0.12, h * 0.42, cx + w * 0.12, h * 0.56), fill=(8, 8, 10, 255))
    elif kind == "city":            # a skyline at night, lit windows
        x = 0
        while x < w:
            bw = int(rng.integers(w // 10, w // 5))
            top = int(h * rng.uniform(0.3, 0.75))
            d.rectangle((x, top, x + bw - 2, h), fill=(12, 12, 18, 255))
            for yy in range(top + 6, h, 9):
                for xx in range(x + 4, x + bw - 6, 7):
                    if rng.random() < 0.3:
                        d.rectangle((xx, yy, xx + 3, yy + 4), fill=c + (255,))
            x += bw
    elif kind == "burst":           # rays from a point, a shape over them
        cx, cy = w * 0.5, h * 0.5
        for i in range(24):
            a0 = i * math.tau / 24
            a1 = a0 + math.tau / 48
            R = w * 2
            d.polygon(((cx, cy), (cx + math.cos(a0) * R, cy + math.sin(a0) * R), (cx + math.cos(a1) * R, cy + math.sin(a1) * R)), fill=c + (150,))
        d.regular_polygon((cx, cy, w * 0.22), 5, rotation=int(rng.integers(0, 72)), fill=(250, 250, 250, 255))
    elif kind == "grid":            # a lit grid to the horizon, something bright over it
        d.rectangle((0, h * 0.55, w, h), fill=(6, 6, 14, 255))
        for i in range(-12, 13):
            d.line((w * 0.5 + i * w * 0.03, h * 0.55, w * 0.5 + i * w * 0.25, h), fill=c + (220,), width=1)
        for i in range(9):
            y = h * (0.55 + 0.45 * (i / 9.0) ** 2)
            d.line((0, y, w, y), fill=c + (220,), width=1)
        d.polygon(((w * 0.5, h * 0.2), (w * 0.62, h * 0.48), (w * 0.38, h * 0.48)), fill=(255, 255, 255, 255))
    elif kind == "stripes":         # bold bands on a slant, a ball or a wheel
        for i in range(-6, 14):
            if i % 2 == 0:
                d.polygon(((i * w * 0.14, 0), ((i + 1) * w * 0.14, 0), ((i + 1) * w * 0.14 - h * 0.5, h), (i * w * 0.14 - h * 0.5, h)), fill=c + (255,))
        d.ellipse((w * 0.28, h * 0.4, w * 0.72, h * 0.4 + w * 0.44), fill=(245, 245, 245, 255), outline=(10, 10, 10, 255), width=4)
    else:                           # rings (the print): circles in circles
        cx, cy = w * 0.5, h * 0.52
        cols = (a, b, c, (250, 240, 200))
        for i in range(18, 0, -1):
            r = i * w * 0.045
            d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=cols[i % 4] + (255,))
    grain = noise(w, h, 2, seed + 7)[..., None] * 18 - 9
    return Image.fromarray(np.clip(np.asarray(img.convert("RGB")).astype(np.float32) + grain, 0, 255).astype(np.uint8))


GAMES = [
    ("ORBITAL|DUSK", "planet", (8, 10, 40), (50, 20, 90), (60, 150, 230), "impact.ttf"),
    ("APEX|RALLY 3", "road", (250, 150, 40), (200, 60, 30), (255, 230, 120), "ariblk.ttf"),
    ("IRON|VERDICT", "figure", (40, 44, 48), (110, 100, 90), (220, 190, 150), "impact.ttf"),
    ("FRET|STORM", "burst", (120, 20, 30), (30, 10, 20), (250, 200, 40), "ariblk.ttf"),
    ("NIGHTSHIFT|CITY", "city", (20, 20, 50), (90, 40, 90), (255, 220, 120), "impact.ttf"),
    ("DEEP|SIGNAL", "grid", (4, 30, 40), (10, 80, 80), (60, 255, 200), "ariblk.ttf"),
    ("KICKABOUT|08", "stripes", (20, 120, 50), (20, 80, 40), (240, 240, 240), "impact.ttf"),
    ("BLAST|CARTEL", "burst", (240, 200, 40), (230, 110, 20), (200, 30, 30), "impact.ttf"),
    ("LAST|PARALLEL", "planet", (30, 6, 30), (120, 30, 60), (240, 140, 60), "georgiab.ttf"),
    ("UNGULATE|UPRISING", "rings", (230, 60, 120), (60, 40, 160), (250, 190, 40), "ariblk.ttf"),
    ("COLD|HARBOUR", "figure", (30, 50, 70), (120, 150, 170), (230, 240, 250), "georgiab.ttf"),
    ("MOTO|MAYHEM", "road", (60, 160, 230), (230, 240, 250), (250, 250, 250), "impact.ttf"),
    ("VOXEL|SAINTS", "grid", (60, 20, 100), (200, 60, 160), (255, 240, 120), "ariblk.ttf"),
    ("RED SHIFT|RACERS", "stripes", (160, 20, 20), (60, 10, 10), (250, 210, 60), "impact.ttf"),
    ("SQUADRON|51", "planet", (10, 30, 20), (60, 90, 60), (200, 220, 160), "impact.ttf"),
    ("THE LONG|ORBIT", "rings", (10, 10, 30), (30, 60, 120), (120, 220, 250), "georgiab.ttf"),
]
FILMS = [
    ("THE QUIET|MILE", "road", (20, 20, 30), (120, 80, 60), (240, 200, 150), "georgiab.ttf"),
    ("SUBURBAN|ZOMBIES", "figure", (30, 60, 30), (10, 20, 10), (190, 230, 120), "impact.ttf"),
    ("HEIST|O'CLOCK", "city", (10, 10, 14), (60, 50, 30), (250, 210, 100), "ariblk.ttf"),
    ("LOVE,|PROBABLY", "burst", (240, 200, 210), (230, 120, 150), (255, 255, 255), "georgiab.ttf"),
    ("STARFALL", "planet", (4, 4, 20), (20, 30, 80), (220, 220, 250), "impact.ttf"),
    ("SERIES ONE|THE OFFICE PARK", "stripes", (200, 200, 190), (150, 150, 140), (90, 110, 130), "arialbd.ttf"),
    ("KUNG FU|ACCOUNTANT", "burst", (200, 30, 20), (90, 10, 10), (250, 220, 60), "impact.ttf"),
    ("NORTHERN|LINE", "city", (30, 30, 34), (70, 70, 80), (240, 240, 230), "georgiab.ttf"),
]


def cover(entry, w, h, seed, band):
    text, kind, a, b, c, face = entry
    img = Image.new("RGB", (w, h), (0, 0, 0))
    top = int(h * 0.105) if band else 0
    img.paste(art(kind, w, h - top, seed, a, b, c), (0, top))
    d = ImageDraw.Draw(img)
    if band:   # the pale band across a game case's head: a bright tab at its end, a few grey marks for its small print
        d.rectangle((0, 0, w, top), fill=(236, 238, 232))
        d.rectangle((0, 0, int(w * 0.2), top), fill=(150, 200, 40))
        d.ellipse((int(w * 0.06), int(top * 0.2), int(w * 0.06) + int(top * 0.6), int(top * 0.8)), fill=(236, 238, 232))
        d.rectangle((int(w * 0.26), int(top * 0.38), int(w * 0.7), int(top * 0.62)), fill=(120, 124, 120))
        d.rectangle((0, top, w, top + 2), fill=(90, 120, 30))
    y0 = top + int((h - top) * (0.06 if kind in ("road", "city", "grid", "stripes") else 0.62))
    title(img, text, face, (int(w * 0.07), y0, int(w * 0.93), h), (255, 255, 255), start=int(w * 0.3))
    # the small print along the foot: a rating's box, a maker's mark
    d.rectangle((int(w * 0.05), h - int(h * 0.1), int(w * 0.05) + int(w * 0.11), h - int(h * 0.02)), fill=(245, 245, 245), outline=(10, 10, 10), width=2)
    d.text((int(w * 0.075), h - int(h * 0.092)), "%d" % (12 + 3 * (seed % 3)), font=font("ariblk.ttf", int(w * 0.07)), fill=(10, 10, 10))
    d.rectangle((int(w * 0.72), h - int(h * 0.06), int(w * 0.94), h - int(h * 0.03)), fill=(245, 245, 245))
    return img


def cases():
    w, h = 270, 380
    sheet = Image.new("RGB", (w * 4, h * 4))
    for i, e in enumerate(GAMES):
        sheet.paste(cover(e, w, h, 100 + i, True), ((i % 4) * w, (i // 4) * h))
    return sheet


def dvds():
    w, h = 270, 380
    sheet = Image.new("RGB", (w * 4, h * 2))
    for i, e in enumerate(FILMS):
        sheet.paste(cover(e, w, h, 300 + i, False), ((i % 4) * w, (i // 4) * h))
    return sheet


def mags():
    w, h = 420, 560
    names = [("JOYPAD", "MONTHLY", (220, 30, 40), "grid", "ISSUE 187   MARCH 2008", ["THE 50 BEST|GAMES OF 2007", "HD: IS IT|WORTH IT?", "ONLINE|SPECIAL"]),
             ("RIFF", "", (20, 20, 20), "figure", "No. 412   15 MARCH 2008", ["THE STATIC|LLAMAS", "FESTIVAL|GUIDE '08", "FREE CD"]),
             ("CIRCUIT", "", (30, 90, 200), "burst", "APRIL 2008", ["BUILD A|MEDIA PC", "TOUCH|PHONES", "100 FREE|DOWNLOADS"]),
             ("LISTINGS", "THIS WEEK", (240, 190, 30), "city", "22 - 28 MARCH", ["WHAT'S ON", "FILM  GIGS|CLUBS  TV", ""])]
    sheet = Image.new("RGB", (w * 2, h * 2))
    for i, (name, sub, col, kind, date, lines) in enumerate(names):
        dark = tuple(int(v * 0.3) for v in col)
        img = art(kind, w, h, 500 + i, dark, tuple(min(255, int(v * 0.8) + 40) for v in col), (250, 240, 200))
        d = ImageDraw.Draw(img)
        d.rectangle((0, 0, w, int(h * 0.2)), fill=col)
        f = fit(d, name, "impact.ttf", w * 0.9, 130)
        d.text((w * 0.05, int(h * 0.01)), name, font=f, fill=(255, 255, 255))
        if sub:
            d.text((w * 0.06, int(h * 0.155)), sub, font=font("arialbd.ttf", 22), fill=(255, 255, 255))
        d.text((w * 0.55, int(h * 0.165)), date, font=font("arial.ttf", 15), fill=(255, 255, 255))
        y = int(h * 0.3)
        for k, line in enumerate(lines):
            if not line:
                continue
            for part in line.split("|"):
                ff = font("ariblk.ttf", 34 if k == 0 else 24)
                d.text((w * 0.06 + 2, y + 2), part, font=ff, fill=(0, 0, 0))
                d.text((w * 0.06, y), part, font=ff, fill=(255, 255, 255) if k != 1 else (255, 235, 80))
                y += ff.size + 2
            y += 26
        d.rectangle((w * 0.74, h * 0.9, w * 0.95, h * 0.97), fill=(255, 255, 255))   # (the bar code's patch)
        for x in range(int(w * 0.76), int(w * 0.94), 4):
            d.line((x, h * 0.91, x, h * 0.96), fill=(0, 0, 0), width=1 + (x % 3 == 0))
        sheet.paste(img, ((i % 2) * w, (i // 2) * h))
    return sheet


def posters():
    w, h = 500, 700
    sheet = Image.new("RGB", (w * 3, h), (0, 0, 0))
    # a gig: two colours, a made-up band at a made-up hall
    gig = Image.new("RGB", (w, h), (236, 226, 200))
    d = ImageDraw.Draw(gig)
    for i in range(9, 0, -1):
        r = i * 34
        d.ellipse((w / 2 - r, 250 - r, w / 2 + r, 250 + r), fill=(200, 40, 40) if i % 2 else (236, 226, 200))
    title(gig, "THE STATIC|LLAMAS", "impact.ttf", (30, 440, w - 30, h), (20, 20, 24), shadow=None, start=110, gap=0.9)
    d.text((34, 600), "+ SUPPORT   THE ASSEMBLY ROOMS", font=font("arialbd.ttf", 22), fill=(200, 40, 40))
    d.text((34, 632), "SATURDAY 14 JUNE 2008   DOORS 7.30   £9 ADV", font=font("arial.ttf", 17), fill=(20, 20, 24))
    sheet.paste(gig, (0, 0))
    # a print: rings
    sheet.paste(art("rings", w, h, 71, (240, 90, 40), (40, 30, 110), (250, 200, 60)), (w, 0))
    # a film
    film = cover(FILMS[4], w, h, 304, False)
    d = ImageDraw.Draw(film)
    d.text((34, h - 120), "IN CINEMAS SUMMER 2008", font=font("arialbd.ttf", 20), fill=(230, 230, 240))
    sheet.paste(film, (w * 2, 0))
    # paper: a little wear, the folds it was posted in
    arr = np.asarray(sheet).astype(np.float32)
    arr *= (0.9 + 0.1 * noise(w * 3, h, 60, 9))[..., None]
    for x in range(0, w * 3, w // 2):
        arr[:, x:x + 2] *= 0.93
    arr[h // 2:h // 2 + 2] *= 0.93
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))


def pizza():
    w = 512
    img = Image.new("RGB", (w, w), (196, 164, 120))
    arr = np.asarray(img).astype(np.float32) * (0.92 + 0.12 * noise(w, w, 3, 4))[..., None]
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(img)
    d.rectangle((24, 24, w - 24, w - 24), outline=(170, 30, 30), width=6)
    d.ellipse((136, 96, 376, 336), outline=(170, 30, 30), width=8)
    for i in range(8):
        a = i * math.tau / 8
        d.line((256, 216, 256 + math.cos(a) * 116, 216 + math.sin(a) * 116), fill=(170, 30, 30), width=4)
    title(img, "HOT & FRESH", "impact.ttf", (60, 350, w - 60, w), (170, 30, 30), shadow=None, start=70)
    d.text((150, 436), "PIZZA  -  TO YOUR DOOR", font=font("arialbd.ttf", 20), fill=(30, 110, 50))
    return img


def cans():
    w, h = 420, 250
    sheet = Image.new("RGB", (w * 3, h))
    for i, (name, a, b, c, face) in enumerate([("VOLT", (10, 10, 12), (40, 44, 50), (160, 255, 40), "impact.ttf"),
                                               ("KOLA", (190, 20, 20), (120, 10, 10), (255, 255, 255), "georgiab.ttf"),
                                               ("PILS", (20, 80, 40), (220, 200, 120), (250, 240, 200), "ariblk.ttf")]):
        img = gradient(w, h, a, b)
        d = ImageDraw.Draw(img)
        if i == 0:
            d.polygon(((150, 20), (230, 20), (190, 110), (250, 110), (150, 235), (185, 135), (130, 135)), fill=c)
        elif i == 1:
            d.arc((-60, 60, w + 60, 320), 190, 350, fill=c, width=14)
        else:
            d.ellipse((130, 45, 290, 205), outline=c, width=8)
        f = fit(d, name, face, 150, 90)
        d.text((w * 0.52, h * 0.3), name, font=f, fill=c)
        d.rectangle((0, 0, w, 10), fill=(200, 202, 205))
        d.rectangle((0, h - 10, w, h), fill=(200, 202, 205))
        sheet.paste(img, (i * w, 0))
    return sheet


def calendar():
    w, h = 420, 600
    img = Image.new("RGB", (w, h), (246, 244, 238))
    img.paste(art("road", w, 300, 88, (120, 190, 240), (250, 200, 120), (255, 240, 200)), (0, 0))
    d = ImageDraw.Draw(img)
    d.text((24, 312), "JUNE 2008", font=font("ariblk.ttf", 34), fill=(30, 30, 34))
    f = font("arial.ttf", 20)
    for i, day in enumerate("MTWTFSS"):
        d.text((30 + i * 54, 362), day, font=font("arialbd.ttf", 18), fill=(200, 40, 40) if i > 4 else (90, 90, 96))
    n = 1
    for row in range(6):
        for col in range(7):
            if (row == 0 and col < 6) or n > 30:
                continue
            d.text((28 + col * 54, 392 + row * 32), "%d" % n, font=f, fill=(30, 30, 34))
            if n == 14:
                d.ellipse((20 + col * 54, 388 + row * 32, 58 + col * 54, 420 + row * 32), outline=(200, 40, 40), width=3)
            n += 1
    return img


MAKERS = {"cases": cases, "dvds": dvds, "mags": mags, "posters": posters, "pizza": pizza, "cans": cans, "calendar": calendar}


def sheet(path):
    pics = [Image.open(os.path.join(OUT, n + ".png")).convert("RGB") for n in MAKERS if os.path.exists(os.path.join(OUT, n + ".png"))]
    tall = 420
    pics = [p.resize((max(1, p.width * tall // p.height), tall)) for p in pics]
    out = Image.new("RGB", (sum(p.width for p in pics) + 8 * len(pics), tall), (20, 20, 20))
    x = 0
    for p in pics:
        out.paste(p, (x, 0))
        x += p.width + 8
    out.save(path)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    args = sys.argv[1:]
    if args[:1] == ["--sheet"]:
        sheet(args[1])
    else:
        for name in (args or list(MAKERS)):
            MAKERS[name]().save(os.path.join(OUT, name + ".png"))
            print("made", name)
