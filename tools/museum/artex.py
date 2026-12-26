"""The Artex ceiling: the combed fans of a 1970s - 80s British ceiling (owner 2026-12-26: "the ceilings could have an
Artex textured plaster finish" - the swirls / fans), drawn here - no download. A surface set as look.gd reads them:
Museum\\materials\\artex\\ color.jpg, normal.jpg (OpenGL), rough.jpg, ao.jpg; it tiles (6 fans across, 12 rows).

Each fan is a half circle combed in arcs about its middle, its rim raised where the comb pushed the plaster; a row
overlaps the row before, the fans of the next row set half a fan along. Lay it at 1.2 m a tile: fans 20 cm wide.

    python -I tools/museum/artex.py            then: python -I tools/museum/tex_pack.py
"""
import os
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "Museum", "materials", "artex")
N = 1024
ACROSS, ROWS = 6, 12
S = N / ACROSS                   # a fan's width
R = S * 0.70                     # its radius (it overlaps its neighbours)
TEETH = 9                        # the comb's ridges across a fan's radius


def height():
    rng = np.random.default_rng(1986)
    y, x = np.mgrid[0:N, 0:N].astype(np.float64)
    h = np.zeros((N, N))
    done = np.zeros((N, N), bool)
    # the last row laid lies on top: drawn first here, the ones under it only where nothing is yet
    for row in range(ROWS + 2, -3, -1):
        cy = row * N / ROWS
        for i in range(-1, ACROSS + 1):
            cx = (i + 0.5 * (row % 2)) * S
            wob = rng.uniform(-1, 1, 4)                    # a hand's work: no two the same
            dx = x - cx - wob[0] * S * 0.03
            dy = y - cy - wob[1] * S * 0.03
            d = np.hypot(dx, dy)
            r = R * (1.0 + wob[2] * 0.03)
            inside = (d < r) & (dy <= 0) & ~done
            if not inside.any(): continue
            ang = np.arctan2(-dy, dx)                      # 0 .. pi across the fan
            comb = 0.5 + 0.5 * np.cos(2 * np.pi * (d / r * TEETH + wob[3] * 0.5 + 0.15 * np.sin(ang * 3 + wob[0] * 6)))
            comb = comb ** 1.6                             # sharp ridges, wide troughs
            rim = np.exp(-((d - r) / (r * 0.035)) ** 2)    # the plaster pushed up at the sweep's end
            start = np.exp(-((ang - np.pi) / 0.10) ** 2) + np.exp(-(ang / 0.10) ** 2)   # ... and where the comb was set down / lifted
            fan = 0.55 * comb * np.clip(d / (r * 0.12), 0, 1) + 0.75 * rim + 0.25 * start * np.clip(d / r, 0, 1)
            h[inside] = fan[inside] + 0.08 * (row % 3)     # (rows a hair apart in height: the overlap's step)
            done |= inside
    # wrap: the picture is one period both ways already (whole fans, whole rows) - only the wobble breaks it: blend the seam
    grain = rng.normal(0, 1, (N, N))
    f = np.fft.fft2(grain)
    ky = np.fft.fftfreq(N)[:, None]; kx = np.fft.fftfreq(N)[None, :]
    k = np.hypot(kx, ky)
    fine = np.real(np.fft.ifft2(f * np.exp(-(k / 0.18) ** 2)))
    soft = np.real(np.fft.ifft2(f * np.exp(-(k / 0.012) ** 2)))
    h = h + 0.10 * fine / fine.std() + 0.12 * soft / soft.std()
    # (a little blur: paint over plaster, no knife edges)
    hf = np.fft.fft2(h)
    h = np.real(np.fft.ifft2(hf * np.exp(-(k / 0.22) ** 2)))
    return (h - h.min()) / (h.max() - h.min())


def main():
    os.makedirs(OUT, exist_ok=True)
    h = height()
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5
    k = 9.0
    n = np.dstack([-gx * k, gy * k, np.ones_like(h)])     # (OpenGL: green up)
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    Image.fromarray(np.uint8((n * 0.5 + 0.5) * 255 + 0.5)).save(os.path.join(OUT, "normal.jpg"), quality=95)
    # the troughs hold shade and dust, the ridges are rubbed bright: white paint gone a little cream
    lap = (np.roll(h, 1, 0) + np.roll(h, -1, 0) + np.roll(h, 1, 1) + np.roll(h, -1, 1)) / 4 - h
    ao = np.clip(1.0 - np.clip(lap, 0, None) * 30.0 - (1.0 - h) * 0.18, 0.35, 1.0)
    Image.fromarray(np.uint8(ao * 255)).save(os.path.join(OUT, "ao.jpg"), quality=92)
    c = 0.86 + 0.10 * h
    col = np.dstack([c, c * 0.985, c * 0.95])
    Image.fromarray(np.uint8(np.clip(col, 0, 1) * 255)).save(os.path.join(OUT, "color.jpg"), quality=92)
    Image.fromarray(np.uint8((0.78 + 0.12 * (1 - h)) * 255)).save(os.path.join(OUT, "rough.jpg"), quality=92)
    open(os.path.join(OUT, "source.txt"), "w").write("ours: tools/museum/artex.py (drawn, no download)\n")
    print("artex ->", OUT)


if __name__ == "__main__":
    main()
