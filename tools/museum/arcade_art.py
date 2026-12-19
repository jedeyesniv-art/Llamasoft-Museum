"""The arcade's own art (src/museum/arcade_set.gd; owner 2026-12-19: "a realistic, run down arcade ... like it was
once shining neon and exciting. Now there is rubbish and dirty old machines"): made here by drawing and noise, over
the CC0 sets tools/museum/get_materials.py fetched -> Museum\\materials\\arcade_carpet (a surface, read by look.gd)
and Museum\\art\\arcade\\*.png (decals and pictures). Never in git.

    python -I tools/museum/arcade_art.py [name ...]      all of it, or the pictures named
    python -I tools/museum/arcade_art.py --sheet F       a contact sheet of what is there

  arcade_carpet    the floor: a dark carpet with the confetti of every arcade of its day (squiggles, triangles,
                   zigzags), faded and dirty; its pile from the carpet_12 set
  grime            noise for the dust on the dead machines (the room's shader reads it)
  wear, stain_a/b/c, ring_a/b      the carpet worn pale where people stood; spills; the ceiling tiles' water marks
  blood            Polybius's stain: a dried pool, half of it scrubbed and bleached, a drag, the drops nobody cleaned
  atari            the Atari sign painted on the wall (the logo: Wikimedia Commons' "Atari logo alt.svg", George
                   Opperman's 1972 mark, in quarantine\\arcade_art - fetched here if it is not there), chipped, grimed
  mural            the walls' stripes: three bands of colour and their shapes, faded
  notice_a/b/c/d   "OUT OF ORDER" and its kin, on paper, taped up;  scores  the high score board
  change           the change machine's face;  tile, tile_n  a ceiling tile and its relief
  sheet            a decorator's dust sheet: canvas, dust, old paint and water marks
  token            a token's two faces
"""
import math, os, sys, urllib.request
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "Museum", "art", "arcade")
MATS = os.path.join(ROOT, "Museum", "materials")
QUAR = os.path.join(ROOT, "quarantine", "arcade_art")
ATARI_URL = "https://thumb.wikimedia.org/wikipedia/commons/thumb/3/3e/Atari_logo_alt.svg/1920px-Atari_logo_alt.svg.png"
FONTS = r"C:\Windows\Fonts"
INTER = os.path.join(ROOT, "res", "museum", "fonts", "InterVariable.ttf")

MAGENTA, CYAN, YELLOW = (255, 45, 165), (40, 215, 255), (255, 225, 50)
LIME, ORANGE, VIOLET = (130, 255, 70), (255, 125, 35), (150, 90, 255)


# ------------------------------------------------------------------------------------------------------ the kit

def noise(n, f, seed):
    """n x n smooth noise that tiles, f cells across, 0..1 (a random grid, enlarged through its spectrum)."""
    g = np.random.default_rng(seed).random((f, f))
    F = np.fft.fftshift(np.fft.fft2(g))
    P = np.zeros((n, n), complex)
    a = (n - f) // 2
    P[a:a + f, a:a + f] = F
    out = np.real(np.fft.ifft2(np.fft.ifftshift(P)))
    return (out - out.min()) / (out.max() - out.min())


def fbm(n, f, octaves, seed, gain=0.5):
    out = np.zeros((n, n))
    amp, total = 1.0, 0.0
    for o in range(octaves):
        if f >= n: break
        out += amp * noise(n, f, seed + o * 101)
        total += amp
        amp *= gain
        f *= 2
    out /= total
    return (out - out.min()) / (out.max() - out.min())


def smooth(x, a, b):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def grid(n, m=None):
    """u, v over the picture, -1..1 (v down)."""
    m = m or n
    v, u = np.mgrid[0:m, 0:n]
    return (u + 0.5) / n * 2 - 1, (v + 0.5) / m * 2 - 1


def rgba(colour, alpha):
    """A picture of one colour (or an (h, w, 3) array of colours) with this alpha (0..1 array)."""
    h, w = alpha.shape
    a = np.zeros((h, w, 4), np.float64)
    a[..., :3] = colour
    a[..., 3] = np.clip(alpha, 0, 1) * 255
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")


def arr(im):
    return np.asarray(im).astype(np.float64)


def font(names, size):
    for n in names if isinstance(names, (list, tuple)) else [names]:
        p = n if os.path.isabs(n) else os.path.join(FONTS, n)
        if os.path.exists(p):
            try: return ImageFont.truetype(p, size)
            except Exception: pass
    return ImageFont.truetype(INTER, size)


MARKER = ["Inkfree.ttf", "segoeprb.ttf", "comicbd.ttf"]
BLOCK = ["impact.ttf", "arialbd.ttf"]
PLAIN = ["arialbd.ttf"]


def save(im, name, folder=OUT):
    os.makedirs(folder, exist_ok=True)
    im.save(os.path.join(folder, name))
    print("made", name, im.size, im.mode)


def blot(n, seed, f=3, reach=0.78, edge=0.12, power=1.0, m=None):
    """A stain's shape, 0..1: noise held inside a soft disc - ragged, with bays and islands."""
    m = m or n
    u, v = grid(n, m)
    r = np.sqrt(u * u + v * v)
    nz = fbm(max(n, m), f, 5, seed)[:m, :n]
    body = (1.0 - r / reach) + (nz - 0.5) * 1.1
    return smooth(body, 0.0, edge) ** power


# ---------------------------------------------------------------------------------------------------- the carpet

def carpet():
    N = 2048
    SS = 2
    rng = np.random.default_rng(1984)
    canvas = Image.new("RGB", (N * SS, N * SS), (0, 0, 0))
    d = ImageDraw.Draw(canvas)
    cols = [MAGENTA, CYAN, YELLOW, LIME, ORANGE, VIOLET, MAGENTA, CYAN]
    W = N * SS

    def poly(points, colour, width):
        for ox in (-W, 0, W):
            for oy in (-W, 0, W):
                d.line([(x + ox, y + oy) for x, y in points], fill=colour, width=width, joint="curve")

    def fill(points, colour):
        for ox in (-W, 0, W):
            for oy in (-W, 0, W):
                d.polygon([(x + ox, y + oy) for x, y in points], fill=colour)

    def turn(points, at, ang):
        c, s = math.cos(ang), math.sin(ang)
        return [(at[0] + x * c - y * s, at[1] + x * s + y * c) for x, y in points]

    # (laid on a jittered grid: evenly busy, never lined up)
    cells = 10
    for gy in range(cells):
        for gx in range(cells):
            at = ((gx + 0.5 + rng.uniform(-0.38, 0.38)) * W / cells, (gy + 0.5 + rng.uniform(-0.38, 0.38)) * W / cells)
            col = cols[rng.integers(len(cols))]
            ang = rng.uniform(0, math.tau)
            k = SS * rng.uniform(1.5, 2.3)
            kind = rng.integers(9)
            if kind == 0:     # a squiggle
                pts = [(x * k, 16 * k * math.sin(x / 13.0)) for x in range(-60, 61, 3)]
                poly(turn(pts, at, ang), col, int(7 * k))
            elif kind == 1:   # a zigzag
                pts = [((i - 3) * 22 * k, (14 if i % 2 else -14) * k) for i in range(7)]
                poly(turn(pts, at, ang), col, int(6 * k))
            elif kind == 2:   # a triangle's outline
                pts = [(34 * k * math.cos(a), 34 * k * math.sin(a)) for a in (0, math.tau / 3, 2 * math.tau / 3, 0)]
                poly(turn(pts, at, ang), col, int(6 * k))
            elif kind == 3:   # a triangle, filled
                pts = [(20 * k * math.cos(a), 20 * k * math.sin(a)) for a in (0, math.tau / 3, 2 * math.tau / 3)]
                fill(turn(pts, at, ang), col)
            elif kind == 4:   # a ring
                pts = [(24 * k * math.cos(a), 24 * k * math.sin(a)) for a in np.linspace(0, math.tau, 40)]
                poly(turn(pts, at, 0), col, int(6 * k))
            elif kind == 5:   # confetti: three short bars
                for j in range(3):
                    o = turn([(-18 * k, 0), (18 * k, 0)], (at[0] + rng.uniform(-40, 40) * k, at[1] + rng.uniform(-40, 40) * k), ang + j * 1.1)
                    poly(o, cols[rng.integers(len(cols))], int(8 * k))
            elif kind == 6:   # a four-point star
                pts = []
                for i in range(8):
                    r = (30 if i % 2 == 0 else 8) * k
                    pts.append((r * math.cos(i * math.tau / 8), r * math.sin(i * math.tau / 8)))
                fill(turn(pts, at, ang), col)
            elif kind == 7:   # an arc and a dot
                pts = [(40 * k * math.cos(a), 40 * k * math.sin(a)) for a in np.linspace(0, 2.2, 26)]
                poly(turn(pts, at, ang), col, int(7 * k))
                dot = turn([(8 * k * math.cos(a), 8 * k * math.sin(a)) for a in np.linspace(0, math.tau, 16)], at, 0)
                fill(dot, cols[rng.integers(len(cols))])
            else:             # a lightning bolt
                pts = [(-10, -34), (8, -34), (0, -8), (14, -8), (-10, 34), (-2, 4), (-14, 4)]
                fill(turn([(x * k, y * k) for x, y in pts], at, ang), col)
    pattern = arr(canvas.resize((N, N), Image.LANCZOS))
    # its pile, from the dark carpet set: four tiles across (half a metre each, the picture 2 m)
    pile_dir = os.path.join(MATS, "carpet_12")
    def tiled(name, mode):
        p = os.path.join(pile_dir, name)
        if not os.path.exists(p): return None
        t = Image.open(p).convert(mode).resize((N // 4, N // 4), Image.LANCZOS)
        big = Image.new(mode, (N, N))
        for y in range(4):
            for x in range(4): big.paste(t, (x * N // 4, y * N // 4))
        return big
    pile = tiled("color.jpg", "L")
    lum = arr(pile) / 255.0 if pile is not None else np.full((N, N), 0.3)
    lum = lum / lum.mean()
    lum = 1.0 + (lum - 1.0) * 0.9
    base = np.array([15.0, 14.0, 30.0])
    on = pattern.max(axis=2, keepdims=True) / 255.0
    col = base * (1 - on) + pattern * 0.8 * on
    dirt = fbm(N, 3, 5, 7)[..., None]                       # (the years: greyer and browner in patches)
    grey = col.mean(axis=2, keepdims=True)
    col = col * (1 - 0.3 * dirt) + (grey * np.array([1.05, 0.98, 0.86])) * (0.3 * dirt)
    col = col * lum[..., None] * (0.74 + 0.26 * (1 - dirt))
    folder = os.path.join(MATS, "arcade_carpet")
    save(Image.fromarray(np.clip(col, 0, 255).astype(np.uint8), "RGB"), "color.jpg", folder)
    for name, mode in (("normal.jpg", "RGB"), ("rough.jpg", "L"), ("ao.jpg", "L")):
        t = tiled(name, mode)
        if t is not None: save(t, name, folder)
    open(os.path.join(folder, "source.txt"), "w").write("ours: tools/museum/arcade_art.py (the pile: ambientCG Carpet012, CC0)\n")


def grime():
    n = 1024
    a = fbm(n, 4, 7, 11)
    b = fbm(n, 24, 4, 12)
    # (streaks: noise stretched down the picture)
    s = np.repeat(fbm(n, 32, 3, 13)[:n // 8, :], 8, axis=0)
    g = np.clip(0.55 * a + 0.25 * b + 0.2 * s, 0, 1)
    save(Image.fromarray((g * 255).astype(np.uint8), "L"), "grime.png")


# ---------------------------------------------------------------------------------------------- stains and wear

def wear():
    """The carpet worn where feet went: paler, flatter - a long patch, ragged."""
    w, h = 1024, 512
    u, v = grid(w, h)
    nz = fbm(1024, 5, 5, 21)[:h, :w]
    fine = fbm(1024, 60, 3, 22)[:h, :w]
    body = 1.0 - np.sqrt((u * 0.98) ** 4 + (v * 1.05) ** 2) + (nz - 0.5) * 0.7
    a = smooth(body, 0.0, 0.55) * (0.55 + 0.45 * fine)
    col = np.zeros((h, w, 3))
    col[...] = np.array([96, 90, 92]) + (fine[..., None] - 0.5) * 40
    save(rgba(col, a * 0.62), "wear.png")


def stain(name, seed, colour, strength, ring=0.5):
    n = 512
    m = blot(n, seed, f=4, reach=0.8, edge=0.2)
    edge = np.clip(m * (1 - m) * 4, 0, 1)                   # (a tide line: darker where it dried last)
    inner = fbm(n, 9, 4, seed + 5)
    a = m * (0.55 + 0.45 * inner) * strength + edge * ring * strength
    # a few drops flung off it
    rng = np.random.default_rng(seed)
    dots = Image.new("L", (n, n), 0)
    d = ImageDraw.Draw(dots)
    for i in range(26):
        ang, r = rng.uniform(0, math.tau), rng.uniform(0.55, 0.98) * n / 2
        x, y, s = n / 2 + r * math.cos(ang), n / 2 + r * math.sin(ang), rng.uniform(2, 9)
        d.ellipse((x - s, y - s, x + s, y + s), fill=int(rng.uniform(90, 220)))
    a = np.maximum(a, arr(dots.filter(ImageFilter.GaussianBlur(1.2))) / 255.0 * strength)
    col = np.zeros((n, n, 3))
    col[...] = np.array(colour) * (0.8 + 0.4 * inner[..., None])
    save(rgba(col, a), name + ".png")


def ring(name, seed):
    """A ceiling tile's water mark: brown tide lines, one inside another, yellow between."""
    n = 512
    u, v = grid(n)
    nz = fbm(n, 3, 5, seed)
    r = np.sqrt(u * u + v * v) + (nz - 0.5) * 0.55
    a = np.zeros((n, n))
    for edge, k in ((0.72, 1.0), (0.52, 0.8), (0.33, 0.6)):
        a = np.maximum(a, np.exp(-((r - edge) / 0.025) ** 2) * k)       # the lines
    wash = smooth(0.74 - r, 0.0, 0.1) * (0.3 + 0.25 * fbm(n, 8, 3, seed + 1))
    a = np.clip(a * 0.75 + wash, 0, 1)
    col = np.zeros((n, n, 3))
    col[...] = np.array([112, 78, 36]) * (0.75 + 0.5 * nz[..., None])
    save(rgba(col, a), name + ".png")


def blood():
    """Polybius's stain (owner: "a dubious old bloodstain that's been partially cleaned, partially obscured with age
    if you look close enough"): old blood is brown, near black where it lay thickest; somebody scrubbed at the middle
    of it in circles with bleach and gave up - the carpet there paler than the carpet round it, a pink-brown ghost
    left in the pile - and never touched the far edge, the drag leading off it, or the drops. Then years of dust.
    The picture's top is the cabinet's foot (the pool runs under it); the drag leaves to the right."""
    n = 1024
    u, v = grid(n)
    rng = np.random.default_rng(1981)
    nz = fbm(n, 4, 6, 31)
    fine = fbm(n, 40, 3, 32)
    # the pool: off-centre, up toward the cabinet
    pu, pv = u + 0.08, v + 0.22
    r = np.sqrt((pu / 0.62) ** 2 + (pv / 0.5) ** 2)
    pool = smooth(1.0 - r + (nz - 0.5) * 0.75, 0.0, 0.14)
    # the drag: smears off to the right and down, thinning
    t = np.clip((u - 0.15) / 0.8, 0, 1)
    line = pv - 0.18 - 0.42 * t - 0.06 * np.sin(u * 9.0)
    streaks = 0.5 + 0.5 * np.sin(line * 140.0 + nz * 9.0)
    drag = np.exp(-(line / (0.13 - 0.07 * t)) ** 2) * smooth(u, 0.05, 0.3) * (1 - t) ** 0.7 * (0.35 + 0.65 * streaks) * (0.5 + 0.5 * fine)
    # the drops: flung out round the pool, more near it; some long
    dots = Image.new("L", (n, n), 0)
    d = ImageDraw.Draw(dots)
    for i in range(170):
        ang = rng.uniform(0, math.tau)
        rr = 0.5 + abs(rng.normal(0, 0.22))
        x, y = (-0.08 + rr * 0.72 * math.cos(ang)) * n / 2 + n / 2, (-0.22 + rr * 0.6 * math.sin(ang)) * n / 2 + n / 2
        s = max(1.2, rng.gamma(2.0, 2.2))
        long = rng.uniform(1.0, 2.6) if rng.random() < 0.35 else 1.0
        blob = Image.new("L", (int(s * long * 2) + 4, int(s * 2) + 4), 0)
        ImageDraw.Draw(blob).ellipse((2, 2, blob.width - 3, blob.height - 3), fill=int(rng.uniform(120, 255)))
        blob = blob.rotate(-math.degrees(ang), expand=True, resample=Image.BICUBIC)
        dots.paste(ImageChops.lighter(dots.crop((int(x), int(y), int(x) + blob.width, int(y) + blob.height)), blob), (int(x), int(y)))
    drops = arr(dots.filter(ImageFilter.GaussianBlur(0.9))) / 255.0
    stainv = np.clip(np.maximum(pool * (0.72 + 0.28 * fine), drag * 0.8), 0, 1)
    edge = np.clip(pool * (1 - pool) * 4, 0, 1)
    # the scrubbing: overlapping circles of strokes over the pool's middle and near side - not its far (top) edge,
    # not the drag's end
    scrub = np.zeros((n, n))
    arcs = np.zeros((n, n))
    for i in range(15):
        cx, cy = rng.uniform(-0.5, 0.25), rng.uniform(-0.2, 0.3)
        rad = rng.uniform(0.2, 0.34)
        dd = np.sqrt((u - cx) ** 2 + (v - cy) ** 2)
        scrub = np.maximum(scrub, smooth(rad - dd, 0.0, 0.1))
        arcs += (0.5 + 0.5 * np.sin(dd * rng.uniform(150, 210) + rng.uniform(0, 6))) * smooth(rad - dd, 0.0, 0.08)
    arcs = np.clip(arcs / 3.0, 0, 1)
    scrub = scrub * (0.72 + 0.28 * fbm(n, 7, 3, 33))
    scrub *= smooth(v, -0.56, -0.3)                          # (the strip against the cabinet's foot: out of the brush's reach)
    # the colours
    dark = np.array([74.0, 13.0, 9.0])                        # dried, thick
    brown = np.array([118.0, 36.0, 18.0])                     # dried, thin
    ghost = np.array([146.0, 80.0, 68.0])                    # what the bleach left of it
    bleach = np.array([150.0, 140.0, 128.0])                 # the carpet itself, bleached
    thick = np.clip(stainv * 1.2 - 0.25 + edge * 0.4, 0, 1)[..., None]
    col = brown * (1 - thick) + dark * thick
    a = np.clip(stainv * 0.97 + edge * 0.1, 0, 1)
    a = np.maximum(a, drops * 0.8)
    col = np.where((drops > stainv)[..., None], dark, col)
    # scrubbed: the stain lifted (most of it), its colour gone to the ghost; the carpet paler in the strokes
    lifted = scrub * (0.6 + 0.4 * arcs)
    col = col * (1 - lifted[..., None]) + (ghost * (0.4 + 0.6 * stainv[..., None]) + bleach * (0.6 - 0.6 * stainv[..., None])) * lifted[..., None]
    a_scrub = np.clip(0.3 * arcs + 0.26 * stainv + 0.13, 0, 1) * scrub
    a = a * (1 - lifted * 0.86) + a_scrub
    # the years: dust over all of it, more in patches; the edges lost
    dust = fbm(n, 6, 4, 34)
    a *= 0.84 + 0.16 * dust
    grey = col.mean(axis=2, keepdims=True)
    col = col * 0.84 + grey * 0.16
    rr = np.sqrt(u * u + v * v)
    a *= smooth(1.0 - rr, 0.0, 0.08) if False else smooth(1.0 - np.maximum(np.abs(u), np.abs(v)), 0.0, 0.06)
    save(rgba(col, a), "blood.png")


# -------------------------------------------------------------------------------------------- the walls' paint

def atari():
    """The sign painted on the wall: the logo in old cream gloss, chipped off in flakes, a run of dirt down from the
    wordmark, the wall's damp through it."""
    src = os.path.join(QUAR, "atari_alt.png")
    if not os.path.exists(src):
        os.makedirs(QUAR, exist_ok=True)
        req = urllib.request.Request(ATARI_URL, headers={"User-Agent": "museum-fetch/1.0"})
        open(src, "wb").write(urllib.request.urlopen(req, timeout=60).read())
        open(os.path.join(QUAR, "source.txt"), "w").write("Atari logo alt.svg - George Opperman's 1972 Atari logo; Wikimedia Commons (public domain there: a simple mark; the trademark is Atari's)\n" + ATARI_URL + "\n")
    logo = Image.open(src).convert("LA").getchannel("A")
    W, H = 1024, 1280
    lw = 860
    lh = int(lw * logo.height / logo.width)
    if lh > H - 120:
        lh = H - 120
        lw = int(lh * logo.width / logo.height)
    mask = Image.new("L", (W, H), 0)
    mask.paste(logo.resize((lw, lh), Image.LANCZOS), ((W - lw) // 2, (H - lh) // 2))
    m = arr(mask) / 255.0
    n = 1280
    flakes = fbm(n, 22, 4, 41)[:H, :W]
    big = fbm(n, 4, 4, 42)[:H, :W]
    chip = smooth(flakes * 0.75 + big * 0.5, 0.8, 0.84)                 # gone where the noise is high: flakes, in patches
    scratch = np.repeat(fbm(n, 64, 2, 43)[:H // 16 + 1, :W], 16, axis=0)[:H, :]
    a = m * (1 - chip * 0.92) * (0.82 + 0.18 * scratch)
    yellow = fbm(n, 5, 4, 44)[:H, :W][..., None]
    col = np.array([226.0, 214.0, 186.0]) * (1 - 0.3 * yellow) + np.array([150.0, 120.0, 70.0]) * (0.3 * yellow)
    # dirt run down the paint from above (the damp) - darker streaks
    runs = np.repeat(fbm(n, 48, 3, 45)[:1, :W], H, axis=0) * smooth(fbm(n, 3, 3, 46)[:H, :W], 0.35, 0.8)
    col = col * (1 - 0.55 * runs[..., None])
    save(rgba(col, a), "atari.png")


def mural():
    """The stripes that ran round the room: three bands - magenta, cyan, yellow - stepping up and down, triangles and
    rings beside them. Faded and flaking: the paint thin, gone in patches."""
    W, H = 4096, 1024
    SS = 1
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # the bands: along y0, a step up at each of xs
    def band(y, t, colour):
        pts = [(0, y)]
        level = 0
        steps = [(700, -1), (1250, 1), (2300, -1), (2760, -1), (3450, 1), (3800, 1)]
        for x, way in steps:
            dy = way * 210
            pts.append((x - (y - 512) * way * 1.0, y + level))
            level += dy
            pts.append((x + abs(dy) - (y - 512) * way * 1.0, y + level))
        pts.append((W, y + level))
        d.line(pts, fill=colour + (255,), width=t, joint="curve")
    band(590, 56, MAGENTA)
    band(672, 56, CYAN)
    band(754, 56, YELLOW)
    rng = np.random.default_rng(88)
    for i in range(22):
        x, y, s = rng.uniform(100, W - 100), rng.uniform(110, 420), rng.uniform(40, 110)
        colour = [MAGENTA, CYAN, YELLOW, LIME, VIOLET, ORANGE][rng.integers(6)] + (255,)
        kind = rng.integers(4)
        ang = rng.uniform(0, math.tau)
        if kind == 0:
            d.polygon([(x + s * math.cos(ang + k * math.tau / 3), y + s * math.sin(ang + k * math.tau / 3)) for k in range(3)], outline=colour, width=14)
        elif kind == 1:
            d.ellipse((x - s, y - s, x + s, y + s), outline=colour, width=14)
        elif kind == 2:
            d.line([(x + (k - 3) * s * 0.5, y + (s * 0.4 if k % 2 else -s * 0.4)) for k in range(7)], fill=colour, width=16, joint="curve")
        else:
            d.polygon([(x + s * 0.7 * math.cos(ang + k * math.tau / 3), y + s * 0.7 * math.sin(ang + k * math.tau / 3)) for k in range(3)], fill=colour)
    a = arr(im)
    n = 4096
    flakes = np.tile(fbm(1024, 20, 4, 51), (1, 4))[:H, :W]
    big = np.tile(fbm(1024, 3, 4, 52), (1, 4))[:H, :W]
    wide = fbm(1024, 2, 3, 53)
    wide = np.asarray(Image.fromarray((wide * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC)) / 255.0
    gone = smooth(flakes * 0.7 + big * 0.35 + wide * 0.45, 0.93, 0.99)
    alpha = a[..., 3] / 255.0 * (1 - gone * 0.95) * (0.62 + 0.3 * flakes)
    col = a[..., :3]
    grey = col.mean(axis=2, keepdims=True)
    col = (col * 0.62 + grey * 0.38) * 0.8                          # (faded: the sun never got in, the smoke did)
    save(rgba(col, alpha), "mural.png")


# ------------------------------------------------------------------------------------------- paper and the like

def paper(size, seed, tint=(236, 228, 205)):
    w, h = size
    n = 512
    creases = fbm(n, 3, 4, seed)[:h, :w]
    spots = fbm(n, 30, 3, seed + 1)[:h, :w]
    col = np.zeros((h, w, 3))
    col[...] = np.array(tint, float) * (0.86 + 0.14 * creases[..., None]) - (spots[..., None] > 0.82) * 14
    # (foxing at the edges)
    u, v = grid(w, h)
    e = smooth(np.maximum(np.abs(u), np.abs(v)), 0.75, 1.0)[..., None]
    col = col * (1 - 0.25 * e) + np.array([150.0, 115.0, 60.0]) * 0.25 * e
    return Image.fromarray(np.clip(col, 0, 255).astype(np.uint8), "RGB").convert("RGBA")


def tape_bits(im, seed):
    """Strips of old tape over the picture's corners (yellowed, see-through at their ends)."""
    rng = np.random.default_rng(seed)
    w, h = im.size
    for cx, cy in ((0.08, 0.06), (0.92, 0.07), (0.5, 0.03)):
        if rng.random() < 0.25: continue
        t = Image.new("RGBA", (int(w * 0.24), int(h * 0.1)), (214, 196, 140, 205))
        t = t.rotate(rng.uniform(-28, 28), expand=True, resample=Image.BICUBIC)
        im.alpha_composite(t, (max(0, int(cx * w - t.width / 2)), max(0, int(cy * h - t.height / 2))))
    return im


def notice(name, lines, seed, fonts=MARKER, ink=(26, 24, 60), size=(512, 384), big=118):
    w, h = size
    pad = 40
    sheet = paper((w - 2 * pad, h - 2 * pad), seed)
    d = ImageDraw.Draw(sheet)
    y = 22
    for text, k in lines:
        f = font(fonts, int(big * k))
        while d.textlength(text, font=f) > sheet.width - 30: f = font(fonts, f.size - 4)
        tw = d.textlength(text, font=f)
        d.text(((sheet.width - tw) / 2, y), text, font=f, fill=ink + (235,))
        y += int(f.size * 1.02)
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    rot = sheet.rotate(np.random.default_rng(seed).uniform(-3.5, 3.5), expand=True, resample=Image.BICUBIC)
    im.alpha_composite(rot, ((w - rot.width) // 2, (h - rot.height) // 2))
    save(tape_bits(im, seed), name + ".png")


def scores():
    """The high score board: a whiteboard in a metal frame, years of marker ghosts; one row somebody rubbed out."""
    w, h = 1024, 704
    im = Image.new("RGBA", (w, h), (120, 124, 128, 255))
    board = np.zeros((h - 40, w - 40, 3))
    g = fbm(1024, 5, 4, 61)[:h - 40, :w - 40]
    board[...] = np.array([226.0, 228.0, 222.0]) * (0.86 + 0.14 * g[..., None])
    b = Image.fromarray(board.astype(np.uint8), "RGB").convert("RGBA")
    d = ImageDraw.Draw(b)
    d.text((40, 16), "HIGH SCORES", font=font(MARKER, 92), fill=(190, 30, 40, 230))
    rows = [("DEFENDER", "YAK", "999,975"), ("ASTEROIDS", "JCM", "99,990"), ("I, ROBOT", "LLA", "1,250,400"),
            ("AKKA ARRH", "MA", "684,000"), ("PONG", "OX", "15 - 0"), ("POLYBIUS", "", "")]
    y = 140
    f = font(MARKER, 62)
    for game, who, score in rows:
        ink = (24, 40, 110, 225) if game != "PONG" else (20, 100, 50, 225)
        d.text((44, y), game, font=f, fill=ink)
        d.text((470, y), who, font=f, fill=ink)
        d.text((950 - d.textlength(score, font=f), y), score, font=f, fill=ink)
        y += 80
    # Polybius's row: a name and a score wiped off with a hand - a grey smear where they were
    smear = np.zeros((b.height, b.width))
    u, v = grid(b.width, b.height)
    yy = (y - 80 + 40) / b.height * 2 - 1
    smear = np.exp(-((v - yy) / 0.075) ** 2) * smooth(u, -0.15, 0.0) * (0.4 + 0.6 * fbm(1024, 30, 2, 62)[:b.height, :b.width])
    b.alpha_composite(rgba(np.array([120.0, 118.0, 132.0]), smear * 0.55))
    # the board's years: ghosts of old writing, a film of grey
    ghost = Image.new("RGBA", b.size, (0, 0, 0, 0))
    gd = ImageDraw.Draw(ghost)
    rng = np.random.default_rng(63)
    for i in range(9):
        gd.text((rng.uniform(20, 700), rng.uniform(120, 560)), ["GRIDRUNNER", "888,880", "AMC", "TEMPEST", "1UP", "??", "ZZAP", "42", "MUTANT"][i], font=font(MARKER, int(rng.uniform(40, 90))), fill=(70, 70, 110, 34))
    b.alpha_composite(ghost)
    b.alpha_composite(rgba(np.array([90.0, 84.0, 70.0]), fbm(1024, 4, 5, 64)[:b.height, :b.width] * 0.3))
    im.alpha_composite(b, (20, 20))
    save(im.convert("RGB"), "scores.png")


def change():
    """The change machine's face: grey enamel, a yellow header, the slot and the tray; taped over it, EMPTY."""
    w, h = 512, 1024
    g = fbm(1024, 6, 5, 71)[:h, :w]
    scratch = np.repeat(fbm(1024, 80, 2, 72)[:h // 4, :w], 4, axis=0)
    col = np.zeros((h, w, 3))
    col[...] = np.array([108.0, 112.0, 118.0]) * (0.8 + 0.2 * g[..., None]) * (0.92 + 0.08 * scratch[..., None])
    im = Image.fromarray(col.astype(np.uint8), "RGB").convert("RGBA")
    d = ImageDraw.Draw(im)
    d.rectangle((24, 30, w - 24, 210), fill=(214, 172, 30, 255))
    f = font(BLOCK, 132)
    d.text(((w - d.textlength("CHANGE", font=f)) / 2, 44), "CHANGE", font=f, fill=(20, 18, 16, 255))
    d.rectangle((60, 260, w - 60, 430), fill=(26, 27, 30, 255))                 # the instructions' plate
    f2 = font(PLAIN, 34)
    for i, t in enumerate(["INSERT COINS", "TOKENS FALL BELOW", "NO REFUNDS"]):
        d.text(((w - d.textlength(t, font=f2)) / 2, 276 + i * 48), t, font=f2, fill=(205, 205, 195, 255))
    d.rounded_rectangle((176, 470, 336, 560), 10, fill=(40, 42, 46, 255), outline=(150, 152, 156, 255), width=5)   # the coin slot's plate
    d.rectangle((246, 484, 266, 546), fill=(4, 4, 4, 255))
    d.ellipse((80, 480, 140, 540), fill=(60, 12, 10, 255), outline=(150, 152, 156, 255), width=4)                # a dead lamp
    d.rounded_rectangle((110, 760, w - 110, 900), 14, fill=(8, 8, 9, 255), outline=(150, 152, 156, 255), width=6)  # the tray
    d.ellipse((w - 100, 600, w - 60, 640), fill=(30, 30, 32, 255), outline=(170, 170, 170, 255), width=4)        # the lock
    # the years: rust creeping in from the foot and the edges, grime
    u, v = grid(w, h)
    rust = smooth(fbm(1024, 9, 5, 73)[:h, :w] + 0.5 * smooth(v, 0.5, 1.0) + 0.3 * smooth(np.abs(u), 0.8, 1.0), 0.72, 0.9)
    im.alpha_composite(rgba(np.array([96.0, 48.0, 20.0]), rust * 0.85))
    im.alpha_composite(rgba(np.array([30.0, 26.0, 20.0]), fbm(1024, 5, 5, 74)[:h, :w] * 0.4))
    # EMPTY, on paper
    note = paper((250, 130), 75)
    nd = ImageDraw.Draw(note)
    nf = font(MARKER, 74)
    nd.text(((250 - nd.textlength("EMPTY", font=nf)) / 2, 18), "EMPTY", font=nf, fill=(150, 20, 24, 235))
    note = tape_bits(note, 76).rotate(-5, expand=True, resample=Image.BICUBIC)
    im.alpha_composite(note, (130, 596))
    save(im.convert("RGB"), "change.png")


def tile():
    """A ceiling tile: mineral fibre - pinholes and worm tracks in off-white - and its relief."""
    n = 512
    rng = np.random.default_rng(81)
    hgt = Image.new("L", (n, n), 255)
    d = ImageDraw.Draw(hgt)
    for i in range(900):
        x, y, s = rng.uniform(0, n), rng.uniform(0, n), rng.uniform(0.8, 2.6)
        d.ellipse((x - s, y - s, x + s, y + s), fill=int(rng.uniform(0, 120)))
    for i in range(240):                                               # the tracks: short wandering lines
        x, y, ang = rng.uniform(0, n), rng.uniform(0, n), rng.uniform(0, math.tau)
        pts = [(x, y)]
        for k in range(int(rng.uniform(3, 9))):
            ang += rng.uniform(-0.8, 0.8)
            x, y = x + 5 * math.cos(ang), y + 5 * math.sin(ang)
            pts.append((x, y))
        d.line(pts, fill=int(rng.uniform(20, 130)), width=int(rng.uniform(1, 3)))
    hgt = hgt.filter(ImageFilter.GaussianBlur(0.7))
    hf = arr(hgt) / 255.0
    u, v = grid(n)
    bevel = smooth(np.maximum(np.abs(u), np.abs(v)), 0.955, 1.0)        # (the edge sits in the grid: a soft dip)
    hf = hf - bevel * 0.6
    g = fbm(n, 4, 4, 82)
    col = np.zeros((n, n, 3))
    col[...] = np.array([205.0, 199.0, 184.0]) * (0.88 + 0.12 * g[..., None]) * (0.55 + 0.45 * np.clip(hf, 0, 1)[..., None])
    save(Image.fromarray(np.clip(col, 0, 255).astype(np.uint8), "RGB"), "tile.png")
    gy, gx = np.gradient(hf)
    k = 5.0
    nrm = np.dstack((-gx * k, gy * k, np.ones_like(hf)))
    nrm /= np.linalg.norm(nrm, axis=2, keepdims=True)
    save(Image.fromarray(((nrm * 0.5 + 0.5) * 255).astype(np.uint8), "RGB"), "tile_n.png")


def sheet():
    """A decorator's dust sheet, flat (the cloth's own 0..1): canvas, grey with dust where it lies on top of the
    machine (its middle), old emulsion in spots and drips, tea-coloured water marks, a boot print or two."""
    n = 1024
    u, v = grid(n)
    rng = np.random.default_rng(91)
    g = fbm(n, 5, 6, 92)
    weave = 0.5 + 0.25 * np.sin(np.mgrid[0:n, 0:n][0] * 2.4) + 0.25 * np.sin(np.mgrid[0:n, 0:n][1] * 2.4)
    col = np.zeros((n, n, 3))
    col[...] = np.array([186.0, 176.0, 152.0]) * (0.8 + 0.2 * g[..., None]) * (0.93 + 0.07 * weave[..., None])
    im = Image.fromarray(np.clip(col, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    # water marks
    for i in range(7):
        s = int(rng.uniform(150, 380))
        m = blot(s, 100 + i, f=3, reach=0.85, edge=0.18)
        edge = np.clip(m * (1 - m) * 4, 0, 1)
        im.alpha_composite(rgba(np.array([120.0, 86.0, 42.0]), m * 0.2 + edge * 0.4), (int(rng.uniform(0, n - s)), int(rng.uniform(0, n - s))))
    # old paint: spots, a few runs
    d = ImageDraw.Draw(im)
    for i in range(260):
        x, y = rng.uniform(0, n), rng.uniform(0, n)
        s = max(1.0, rng.gamma(1.6, 2.4))
        c = [(232, 230, 222), (232, 230, 222), (170, 196, 205), (214, 190, 140), (120, 40, 44), (60, 76, 110)][rng.integers(6)]
        d.ellipse((x - s, y - s * rng.uniform(0.7, 1.3), x + s, y + s), fill=c + (int(rng.uniform(150, 235)),))
    for i in range(10):
        x, y, s = rng.uniform(0, n), rng.uniform(0, n), rng.uniform(14, 40)
        c = [(232, 230, 222), (170, 196, 205), (214, 190, 140)][rng.integers(3)]
        m = blot(int(s * 4), 200 + i, f=3, reach=0.8, edge=0.15)
        im.alpha_composite(rgba(np.array(c, float), m * 0.85), (int(x), int(y)))
    # dust: grey over the middle (the top of what it covers), in drifts
    top = smooth(1.0 - np.sqrt((u / 0.42) ** 2 + (v / 0.36) ** 2), -0.2, 0.7)
    im.alpha_composite(rgba(np.array([92.0, 88.0, 84.0]), np.clip(top * (0.35 + 0.4 * fbm(n, 8, 4, 93)) + 0.12 * g, 0, 1)))
    save(im.convert("RGB"), "sheet.png")


def token():
    n = 256
    im = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse((6, 6, n - 6, n - 6), fill=(176, 138, 52, 255), outline=(120, 90, 30, 255), width=10)
    d.ellipse((34, 34, n - 34, n - 34), outline=(130, 98, 34, 255), width=4)
    f = font(BLOCK, 52)
    for i, t in enumerate(["NO CASH", "VALUE"]):
        d.text(((n - d.textlength(t, font=f)) / 2, 72 + i * 58), t, font=f, fill=(110, 82, 28, 255))
    im.alpha_composite(rgba(np.array([40.0, 30.0, 14.0]), fbm(n, 6, 4, 95) * 0.45 * (arr(im)[..., 3] / 255.0)))
    save(im, "token.png")


MAKERS = {
    "arcade_carpet": carpet, "grime": grime, "wear": wear,
    "stain_a": lambda: stain("stain_a", 301, (34, 22, 14), 0.75),
    "stain_b": lambda: stain("stain_b", 302, (40, 30, 26), 0.6, 0.7),
    "stain_c": lambda: stain("stain_c", 303, (22, 20, 20), 0.85, 0.3),
    "ring_a": lambda: ring("ring_a", 311), "ring_b": lambda: ring("ring_b", 312),
    "blood": blood, "atari": atari, "mural": mural,
    "notice_a": lambda: notice("notice_a", [("OUT OF", 1.0), ("ORDER", 1.0)], 401),
    "notice_b": lambda: notice("notice_b", [("OUT OF", 0.9), ("ORDER", 0.9), ("sorry!", 0.5)], 402, ink=(150, 20, 24)),
    "notice_c": lambda: notice("notice_c", [("BROKEN", 0.9), ("eats coins", 0.6)], 403, ink=(20, 20, 20)),
    "notice_d": lambda: notice("notice_d", [("DO NOT", 1.0), ("SWITCH ON", 0.8)], 404, ink=(150, 20, 24)),
    "scores": scores, "change": change, "tile": tile, "sheet": sheet, "token": token,
}


def contact(path):
    names = sorted(f for f in os.listdir(OUT) if f.endswith(".png"))
    extra = os.path.join(MATS, "arcade_carpet", "color.jpg")
    cols = 5
    cell = 400
    total = len(names) + (1 if os.path.exists(extra) else 0)
    out = Image.new("RGB", (cols * cell, ((total + cols - 1) // cols) * (cell + 24)), (70, 64, 82))
    d = ImageDraw.Draw(out)
    for i, n in enumerate(names + (["arcade_carpet"] if os.path.exists(extra) else [])):
        im = Image.open(extra if n == "arcade_carpet" else os.path.join(OUT, n)).convert("RGBA")
        k = (cell - 8) / max(im.size)
        im = im.resize((int(im.width * k), int(im.height * k)))
        out.paste(im, ((i % cols) * cell + 4, (i // cols) * (cell + 24) + 4), im)
        d.text(((i % cols) * cell + 6, (i // cols) * (cell + 24) + cell + 4), n, fill=(255, 255, 255))
    out.save(path)


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[1] == "--sheet":
        contact(sys.argv[2])
    else:
        for name in (sys.argv[1:] or MAKERS):
            MAKERS[name]()
