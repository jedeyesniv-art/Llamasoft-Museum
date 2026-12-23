# early_covers.py - covers for the first games (owner 2026-12-23), in the manner of Llamasoft's own first tapes (Andes
# Attack, Rat Man): one dark ink on a coloured card, a photocopied drawing, the title in a box.
#   ratman        the tape's own front (zimmers.net's scan, 205 x 304): its two tones put back - the scan's rainbow
#                 smears are the scanner's
#   blitzkrieg    the tape's own inlay = Llamasoft's stock one (a llama, the name typed on the spine; Lemon20's scan):
#                 its cut-off right edge made good from Superdeflex's, the name printed where Superdeflex's has it
#   deflex_v, 3d_labyrinth    NEW DRAWINGS, not period ones: no illustrated cover was found (Deflex V: VIC-Soft's plain
#                 "DEFLECT" label; 3D Labyrinth: dK'tronics' typed label, shared with Rox III)
# (Superdeflex and Headbangers Heaven have real fronts: tools/make_covers.py.)
#   python tools/early_covers.py [ids]      sources: art/scans8 (not in git) -> art/panels/<id>.png, 900 x 1200
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCANS, OUT = os.path.join(ROOT, 'art', 'scans8'), os.environ.get('COVERS_OUT') or os.path.join(ROOT, 'art', 'panels')
W, H, S = 900, 1200, 2   # (drawn S times bigger)
BOLD = 'C:/Windows/Fonts/arialbd.ttf'   # (Andes Attack's title is Helvetica Bold)


def gray(im):
    return np.asarray(im.convert('L'), float) / 255


def smooth(a, r):
    lo, hi = a.min(), a.max()
    im = Image.fromarray(np.uint8(np.clip((a - lo) / (hi - lo + 1e-9), 0, 1) * 255)).filter(ImageFilter.GaussianBlur(r))
    return np.asarray(im, float) / 255 * (hi - lo) + lo


def noise(shape, r, seed):
    k = max(1, int(r / 2))   # (coarse noise made small and eased up: no banding)
    small = np.random.default_rng(seed).random((shape[0] // k + 2, shape[1] // k + 2)).astype(np.float32)
    im = Image.fromarray(small).resize((small.shape[1] * k, small.shape[0] * k), Image.BICUBIC) if k > 1 else None
    n = np.asarray(im, float)[:shape[0], :shape[1]] if im else smooth(small[:shape[0], :shape[1]].astype(float), r)
    return (n - n.mean()) / (n.std() + 1e-9)


def printed(ink, card, dark, seed=1):
    """ink (0..1, any size) as print on a card, 900 x 1200: uneven ink, the card's grain, worn edges."""
    a = np.asarray(Image.fromarray(np.uint8(np.clip(ink, 0, 1) * 255)).resize((W, H), Image.LANCZOS), float) / 255
    a = np.clip(smooth(a, 0.7) * (0.95 + 0.02 * noise(a.shape, 30, seed)), 0, 1)
    specks = noise(a.shape, 0.9, seed + 1)
    a = np.where(specks > 3.6, a * 0.35, a)          # ink that didn't take
    a = np.where(specks < -4.0, np.maximum(a, 0.6), a)   # and dirt
    rgb = np.array(card, float) * (1 - a[..., None]) + np.array(dark, float) * a[..., None]
    rgb *= (1 + 0.012 * noise(a.shape, 0.6, seed + 2) + 0.006 * noise(a.shape, 60, seed + 3))[..., None]
    y, x = np.mgrid[0:H, 0:W]
    edge = np.minimum(np.minimum(x, W - 1 - x), np.minimum(y, H - 1 - y))
    rgb += (np.exp(-edge / 2.5) * 26)[..., None]
    return Image.fromarray(np.uint8(np.clip(rgb, 0, 255)))


def title(ink, lines, box, size):
    """Andes Attack's title: a card-coloured panel into the corner, a thick ink frame, the words."""
    im = Image.fromarray(np.uint8(ink * 255))
    d = ImageDraw.Draw(im)
    x0, y0, x1, y1 = [v * S for v in box]
    d.rectangle((x0, y0, x1, y1), fill=0)
    d.rectangle((x0 + 24 * S, y0 + 24 * S, x1 - 24 * S, y1 - 24 * S), fill=255)
    d.rectangle((x0 + 42 * S, y0 + 42 * S, x1 - 42 * S, y1 - 42 * S), fill=0)
    f = ImageFont.truetype(BOLD, size * S)
    step = size * 1.12 * S
    y = (y0 + y1) / 2 - step * (len(lines) - 1) / 2
    for t in lines:
        d.text(((x0 + x1) / 2, y), t, font=f, fill=255, anchor='mm')
        y += step
    return np.asarray(im, float) / 255


def photocopy(light, seed, lines):
    """A lit picture (0 dark .. 1 light) as ink: solid darks and lights, the middle in engraver's lines and grain."""
    t = 0.5 + 0.30 * lines + 0.055 * noise(light.shape, 1.6, seed) + 0.03 * noise(light.shape, 5, seed + 9)
    return smooth(1 / (1 + np.exp(-(t - light) * 40)), 0.8)


def rays(cx, cy, focal):
    y, x = np.mgrid[0:H * S, 0:W * S].astype(float)
    return (x / S - cx) / focal + 1e-6, (y / S - cy) / focal + 1e-6


# ---- Llamasoft's stock llama, off the Blitzkrieg inlay ----
def llama_scan():
    """The inlay's front as ink (its right edge is cut off in the scan)."""
    b = Image.open(os.path.join(SCANS, 'blitzkrieg_vic20_inlay.jpg')).convert('RGB').crop((290, 4, 784, 782))
    g = np.asarray(b, float)[..., 0]   # (red: the card is bright in it, the ink dark)
    card = np.asarray(Image.fromarray(np.uint8(g)).filter(ImageFilter.MaxFilter(31)).filter(ImageFilter.GaussianBlur(20)), float)
    return np.clip((0.93 - g / card) / 0.30, 0, 1)


def do_blitzkrieg():
    a = llama_scan()
    h, w = a.shape
    a[:6] = a[-6:] = 0
    sd = Image.open(os.path.join(SCANS, 'super_deflex_zx_inlay.jpg')).convert('RGB').crop((141, 0, 403, 388))
    sd = np.clip((0.62 - gray(sd)) / 0.35, 0, 1)

    # the same print on both: the size and place where Superdeflex's lies best on ours
    def big(k):
        im = Image.fromarray(np.uint8(sd * 255)).resize((round(sd.shape[1] * k), round(sd.shape[0] * k)), Image.LANCZOS)
        return np.asarray(im, float) / 255
    best = None
    N = 1024
    ref = np.fft.rfft2(smooth(a, 1.5) - a.mean(), (N, N))
    for k in np.arange(1.80, 2.25, 0.01):
        m = big(k)[:, :-8]
        c = np.fft.irfft2(ref * np.conj(np.fft.rfft2(m - m.mean(), (N, N))), (N, N)) / np.sqrt((m * m).sum())
        i = np.unravel_index(np.argmax(c), c.shape)
        if best is None or c[i] > best[0]:
            best = (c[i], k, *[v if v < N / 2 else v - N for v in i])
    _, k, oy, ox = best
    print('  superdeflex on it: x%.2f at %d, %d' % (k, ox, oy))
    m = np.clip((big(k) - 0.42) / 0.25, 0, 1)
    full = np.zeros((h, round(h * 0.75)))
    full[:, :w] = a
    # (from the seam on Superdeflex's: both its "!!", then only what ours lacks)
    xs = np.arange(full.shape[1]) - ox
    for y in range(h):
        seam = 446 if y < 112 else 472
        full[y, seam:] = 0
        ok = (np.arange(full.shape[1]) >= seam) & (xs < m.shape[1] - 10)
        full[y, ok] = m[np.clip(y - oy, 0, m.shape[0] - 1), xs[ok]]
    # centred as printed: the same margin either side
    cols = np.where((full[20:-20] > 0.6).sum(0) > 2)[0]
    full = np.roll(full, (full.shape[1] - cols[0] - cols[-1]) // 2, 1)
    left = (full.shape[1] - (cols[-1] - cols[0])) / 2 / full.shape[1] * W
    im = Image.fromarray(np.uint8(full * 255)).resize((W * S, H * S), Image.LANCZOS)
    ImageDraw.Draw(im).text(((left + 6) * S, 236 * S), 'BLITZKRIEG', font=ImageFont.truetype(BOLD, 64 * S), fill=235,
                            anchor='ls')
    return printed(np.clip((np.asarray(im, float) / 255 - 0.3) / 0.35, 0, 1), (250, 104, 112), (74, 34, 50), 3)


def do_ratman():
    im = Image.open(os.path.join(SCANS, 'ratman_vic20_front.jpg')).convert('RGB').crop((14, 15, 197, 291))
    w, h = W * S, round(W * S * im.height / im.width)
    a = np.asarray(im.resize((w, h), Image.BICUBIC), float) / 255
    light = smooth(0.5 * a[..., 0] + 0.5 * a[..., 1], 2)   # (red + green: the card's yellow-green)
    light = np.clip(light + 0.9 * (light - smooth(light, 14)), 0, 1)   # (the pen's lines, thinner than the scan's pixels)
    # three tones, as printed: ink, the green background, the bright card
    dark, mid, card = [np.array(c, float) for c in ((38, 42, 22), (118, 140, 58), (214, 246, 92))]
    k0 = 1 / (1 + np.exp(-(light - 0.36) * 16))
    k1 = 1 / (1 + np.exp(-(light - 0.70) * 15))
    rgb = dark + (mid - dark) * k0[..., None] + (card - mid) * k1[..., None]
    rgb *= (1 + 0.02 * noise(light.shape, 1.2, 2) + 0.006 * noise(light.shape, 80, 3))[..., None]
    out = Image.fromarray(np.uint8(np.clip(rgb, 0, 255))).resize((W, round(h / S)), Image.LANCZOS)
    return fit_on_blur(out)


def fit_on_blur(im):   # (make_covers.py's "fit": the whole front on its own blurred, darkened copy)
    k = H / im.height
    whole = im.resize((round(im.width * k), H), Image.LANCZOS)
    back = im.resize((W, round(im.height * W / im.width)), Image.LANCZOS)
    back = back.crop((0, (back.height - H) // 2, W, (back.height - H) // 2 + H)).filter(ImageFilter.GaussianBlur(24))
    back = back.point(lambda v: int(v * 0.55))
    back.paste(whole, ((W - whole.width) // 2, 0))
    return back


# ---- 3D Labyrinth: down a stone passage, the llama at the end of it ----
def do_labyrinth():
    u, v = rays(430, 500, 620)
    depth = np.full(u.shape, 1e9)
    light = np.zeros(u.shape)
    HALF, UP, DOWN, CELL, END = 1.0, 1.05, 1.0, 2.0, 11.0
    openings = {(-1, 2), (1, 1), (1, 3), (-1, 4)}   # (side, cell) with a way off
    floor = v > 0
    with np.errstate(divide='ignore', invalid='ignore'):
        zf = np.where(floor, DOWN / v, UP / -v)
        zw = HALF / np.abs(u)
    side = np.where(u > 0, 1, -1)
    wall = zw < zf
    z = np.minimum(np.where(wall, zw, zf), END)
    X, Y = u * z, v * z
    cell = np.floor(z / CELL).astype(int)
    open_ = np.zeros(u.shape, bool)
    for s, c in openings:
        open_ |= wall & (side == s) & (cell == c) & (z < END)
    far = (z >= END)

    def blocks(a, b, seed, wa=0.62, hb=0.41):   # masonry: mortar dark, each stone its own shade, rough
        row = np.floor(b / hb)
        a2 = a / wa + 0.5 * (row % 2)
        col = np.floor(a2)
        fa, fb = a2 - col, b / hb - row
        joint = np.minimum(np.minimum(fa, 1 - fa) * wa, np.minimum(fb, 1 - fb) * hb)
        shade = np.modf(np.abs(np.sin(col * 127.1 + row * 311.7 + seed) * 43758.5))[0]
        return joint, shade

    j1, s1 = blocks(z, Y + UP, 1.0)
    j2, s2 = blocks(X + 1, z, 5.0, 0.5, 0.55)
    joint, shade = np.where(wall, j1, j2), np.where(wall, s1, s2)
    fall = 1.0 / (1 + 0.012 * (z - 1) ** 2)
    glow = np.exp(-(END - z) / 3.2)   # (light from the way out)
    base = np.where(wall, np.where(side > 0, 0.60, 0.44), np.where(floor, 0.66, 0.26))
    light = base * fall * (0.68 + 0.6 * shade) + 0.5 * glow
    light = np.where(joint < 0.022 + 0.004 * z, 0.04, light)
    # a way off: into it, its far side's wall catches a little light
    zc = np.floor(z / CELL) * CELL
    edge = np.minimum(z - zc, zc + CELL - z)
    inside = 0.03 + 0.0 * z
    light = np.where(open_, inside, light)
    # the back wall of each opening seen past the near corner
    for s, c in openings:
        z1 = (c + 1) * CELL   # its far side wall, facing us: x from s*HALF outward
        x1, y1 = u * z1, v * z1
        m = open_ & (side == s) & (cell == c) & (np.abs(x1) > HALF) & (y1 < DOWN) & (y1 > -UP)
        jb, sb = blocks(np.abs(x1), y1 + UP, 9.0 + c, 0.55, 0.41)
        lit = (0.50 - 0.16 * (np.abs(x1) - HALF)) * (0.7 + 0.6 * sb)
        light = np.where(m, np.where(jb < 0.025 + 0.004 * z1, 0.04, lit), light)
        # its floor, dark wet stone
        fl = open_ & (side == s) & (cell == c) & (y1 >= DOWN)
        light = np.where(fl, 0.33, light)
    light = np.where(open_ & (edge < 0.05), 0.85, light)   # (the corners' worn edges)
    # the way out, full of light
    light = np.where(far, 1.0, light)
    y, x = np.mgrid[0:H * S, 0:W * S].astype(float)
    hatch = np.where(wall, np.sin((y + 0.35 * x * side) / S * 2 * np.pi / 7.5), np.sin((y + 0.0 * x) / S * 2 * np.pi / 6.5))
    ink = photocopy(light, 11, hatch)
    # the llama, standing in the light: its outline filled
    a = llama_scan()[95:655, 20:478]
    m = Image.fromarray(np.uint8(a * 255)).filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.MinFilter(7))
    lh = 0.80 * 2 * 620 / END * S
    m = m.resize((round(m.width * lh / m.height), round(lh)), Image.LANCZOS)
    foot = (500 + 620 * DOWN / END + 3) * S
    lay = Image.fromarray(np.uint8(np.clip(ink, 0, 1) * 255))
    lay.paste(255, (round(436 * S - m.width / 2), round(foot - m.height)), m)
    ink = title(np.asarray(lay, float) / 255, ['3D', 'LABYRINTH'], (470, 965, 900, 1200), 58)
    return printed(ink, (244, 164, 62), (62, 26, 18), 5)


# ---- Deflex V: the ball off the bats ----
def do_deflex():
    F, CX, CY = 1080, 450, 330
    u, v = rays(CX, CY, F)
    n = np.sqrt(u * u + v * v + 1)
    tilt = 0.52
    c, s = np.cos(tilt), np.sin(tilt)
    # camera at (0, h, 0) looking down by tilt; y up
    dx, dy, dz = u / n, (-v * c - s) / n, (c - v * s) / n
    E = np.array([0.0, 6.2, 0.0])
    best = np.full(u.shape, 1e9)
    light = np.full(u.shape, 0.02)
    L = np.array([-0.55, 0.75, -0.36]); L /= np.linalg.norm(L)
    # the board
    with np.errstate(divide='ignore', invalid='ignore'):
        t = np.where(dy < -1e-4, -E[1] / dy, 1e9)
    fx, fz = dx * t, dz * t
    board = t < 60
    PATH = [(-4.6, 2.2), (2.5, 6.3), (-2.4, 9.6), (2.6, 14.6), (-3.0, 21.0), (6, 27)]   # (from us to far away)
    gx, gz = np.abs(fx - np.round(fx)), np.abs(fz - np.round(fz))
    grid = np.minimum(gx, gz)
    g = np.where(grid < 0.018 + 0.0016 * t, 0.62, 0.0)
    bl = 0.02 + g * np.exp(-((t - 9) / 14) ** 2)
    light = np.where(board, bl, light)
    best = np.where(board, t, best)
    y, x = np.mgrid[0:H * S, 0:W * S].astype(float)
    hatch = np.sin((x + y) / S * 2 * np.pi / 7)

    def slab(px, pz, ang, half, high, thick):
        """an upright bat: an oriented box"""
        nonlocal best, light
        ca, sa = np.cos(ang), np.sin(ang)
        ox, oz = -px, -pz
        lox, loz = ox * ca + oz * sa, -ox * sa + oz * ca
        ldx, ldz = dx * ca + dz * sa, -dx * sa + dz * ca
        tmin, tmax, axis, sign = np.full(u.shape, -1e9), np.full(u.shape, 1e9), np.zeros(u.shape, int), np.zeros(u.shape)
        for i, (o_, d_, lo, hi) in enumerate(((lox, ldx, -half, half), (E[1], dy, 0, high), (loz, ldz, -thick, thick))):
            d_ = np.where(np.abs(d_) < 1e-9, 1e-9, d_)
            t1, t2 = (lo - o_) / d_, (hi - o_) / d_
            near, away = np.minimum(t1, t2), np.maximum(t1, t2)
            axis = np.where(near > tmin, i, axis)
            sign = np.where(near > tmin, -np.sign(d_), sign)
            tmin, tmax = np.maximum(tmin, near), np.minimum(tmax, away)
        hit = (tmin < tmax) & (tmin > 0) & (tmin < best)
        nx = np.where(axis == 0, sign * ca, np.where(axis == 2, -sign * sa, 0))
        nz = np.where(axis == 0, sign * sa, np.where(axis == 2, sign * ca, 0))
        ny = np.where(axis == 1, sign, 0)
        lam = np.clip(nx * L[0] + ny * L[1] + nz * L[2], 0, 1)
        up = E[1] + dy * tmin
        along = lox + ldx * tmin
        sh = 0.24 + 0.62 * lam + 0.10 * (up / high)
        rim = np.where(axis == 2, np.minimum(np.minimum(up, high - up), half - np.abs(along)), 1)
        sh = np.where((axis == 2) & (rim < 0.10) & (rim > 0.055), 0.0, sh)
        light = np.where(hit, sh, light)
        best = np.where(hit, tmin, best)

    def turn(i):   # a bat at the path's corner i: square to the bounce
        a, b, d = [np.array(PATH[k], float) for k in (i - 1, i, i + 1)]
        q = (a - b) / np.linalg.norm(a - b) + (d - b) / np.linalg.norm(d - b)
        q /= np.linalg.norm(q)
        p = b - q * 0.42
        slab(p[0], p[1], np.arctan2(q[1], q[0]) - np.pi / 2, 1.25, 1.35, 0.13)
        return b, q

    ends = [turn(i) for i in range(1, len(PATH) - 1)]
    im = Image.fromarray(np.uint8(np.clip(light, 0, 1) * 255))
    d = ImageDraw.Draw(im)
    HB = 0.62

    def at(X, Y, Z):
        ry, rz = Y - E[1], Z
        zc = rz * c - ry * s
        yc = -(ry * c + rz * s)
        return (CX + F * X / zc) * S, (CY + F * yc / zc) * S, F * S / zc

    # the ball's streak: from far off to us, widening, in long strokes
    rng = np.random.default_rng(4)
    pts = [np.array(p, float) for p in PATH]
    ball = pts[0] * 0.50 + pts[1] * 0.50
    legs = [(pts[i + 1], pts[i]) for i in range(len(pts) - 2, 0, -1)] + [(pts[1], ball)]
    for k, (a, b) in enumerate(legs):
        for j in range(26):
            f0, f1 = sorted(rng.random(2))
            if j < 9: f0, f1 = 0, 1
            off = rng.uniform(-0.27, 0.27) if j >= 9 else (j - 4) * 0.052
            q = np.array([-(b - a)[1], (b - a)[0]]); q /= np.linalg.norm(q)
            p0, p1 = a + (b - a) * f0 + q * off * (0.3 + 0.7 * f0), a + (b - a) * f1 + q * off
            x0, y0, s0 = at(p0[0], HB, p0[1]); x1, y1, s1 = at(p1[0], HB, p1[1])
            w0, w1 = s0 * 0.007, s1 * 0.018
            nx, ny = -(y1 - y0), x1 - x0
            m = max(1e-6, np.hypot(nx, ny)); nx, ny = nx / m, ny / m
            d.polygon([(x0 + nx * w0, y0 + ny * w0), (x1 + nx * w1, y1 + ny * w1), (x1 - nx * w1, y1 - ny * w1),
                       (x0 - nx * w0, y0 - ny * w0)], fill=250 if j % 4 else 20)
    # a burst where it struck
    for (b, q) in ends:
        x0, y0, s0 = at(b[0], HB, b[1])
        r = []
        for i in range(26):
            a = i / 26 * 2 * np.pi
            rr = s0 * (0.62 if i % 2 == 0 else 0.24) * rng.uniform(0.8, 1.25)
            r.append((x0 + np.cos(a) * rr, y0 + np.sin(a) * rr))
        d.polygon(r, fill=255, outline=0, width=3 * S)
    # the ball
    x0, y0, s0 = at(ball[0], HB, ball[1])
    R = s0 * 0.78
    light = np.asarray(im, float) / 255
    bx, by = (x - x0) / R, (y - y0) / R
    rr = bx * bx + by * by
    bz = np.sqrt(np.clip(1 - rr, 0, 1))
    lam = np.clip(-0.50 * bx - 0.62 * by + 0.60 * bz, 0, 1)
    sph = 0.10 + 0.86 * lam ** 0.9 + 0.35 * np.clip((rr - 0.86) / 0.14, 0, 1) * (bx > 0.2)
    sph = np.where((bx + 0.36) ** 2 + (by + 0.42) ** 2 < 0.016, 1.2, sph)
    light = np.where(rr < 1.10, 0.0, light)
    light = np.where(rr < 1, sph, light)
    hatch = np.where(rr < 1, np.sin(np.arcsin(np.clip(by * 0.8 + bx * 0.45, -1, 1)) * 26), hatch)
    ink = photocopy(light, 21, hatch)
    ink = title(ink, ['DEFLEX', 'V'], (530, 965, 900, 1200), 66)
    return printed(ink, (92, 186, 232), (16, 30, 66), 7)


ALL = {'ratman': do_ratman, 'blitzkrieg': do_blitzkrieg, '3d_labyrinth': do_labyrinth, 'deflex_v': do_deflex}

if __name__ == '__main__':
    for id_ in sys.argv[1:] or ALL:
        ALL[id_]().save(os.path.join(OUT, id_ + '.png'))
        print(id_)
