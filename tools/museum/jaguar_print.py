"""The printing on the Jaguar's case for tools/museum/jaguar.py (JAGUAR; the Atari mark and "64-BIT INTERACTIVE MULTIMEDIA
SYSTEM"), lifted off a photo of a real one: Evan Amos's Atari-Jaguar-Bare-HL.jpg (Wikimedia Commons, public domain) in
quarantine\\jaguar_ref. The camera it was taken with was solved from matching points on four of his photos (2026-12-23), so
the case's top comes out flat, in millimetres, each word where it is on the case. Needs numpy, scipy, Pillow:

    python tools/museum/jaguar_print.py     -> Museum\\models\\src\\jaguar_logo.png, jaguar_text.png
"""
import os
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial.transform import Rotation

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PHOTO = os.path.join(ROOT, "quarantine", "jaguar_ref", "Bare-HL-full.jpg")
OUT = os.path.join(ROOT, "Museum", "models", "src")
# the solved camera: turn (rotation vector), place (mm), focal length (thousands of pixels), picture's middle (hundreds),
# for the photo at 1920 x 1328
CAMERA = [2.15677, 0.81327, -0.3361, -28.65786, 7.14004, 1009.21402, 6.23333, 1.0213, -0.06992]
LOGO, TEXT = (-101.0, -33.0, -92.0, -48.0), (-48.0, 52.0, -118.0, -99.0)   # (x0, x1, y0, y1 in mm: as jaguar.py's)
PPM = 16                                                                 # pixels to a millimetre


def flat(im, rect, height):
    x0, x1, y0, y1 = rect
    X, Y = np.meshgrid(np.arange(x0, x1, 1 / PPM), np.arange(y1, y0, -1 / PPM))
    c, k = CAMERA, im.shape[1] / 1920
    P = Rotation.from_rotvec(c[:3]).apply(np.stack([X, Y, height(X, Y)], -1).reshape(-1, 3)) + c[3:6]
    u = (960 + c[7] * 100 + c[6] * 1000 * P[:, 0] / P[:, 2]) * k
    v = (664 + c[8] * 100 + c[6] * 1000 * P[:, 1] / P[:, 2]) * k
    return np.stack([map_coordinates(im[..., i], [v, u], order=1).reshape(X.shape) for i in range(3)], -1)


def height(X, Y):
    """jaguar.py's top(x, y)."""
    xs, zs = zip(*[(0, 38.6), (40, 38.4), (64, 37.3), (80, 33.4), (93, 28.2), (107, 20.4), (114, 15.6), (125, 8)])
    z = sum(np.interp(np.abs(X + d), xs, zs) for d in (-6, -3, 0, 3, 6)) / 5
    return z - 0.0181 * np.maximum(0, -50 - Y) ** 1.6


def save(alpha, colour, name):
    a = np.clip(gaussian_filter(alpha, 0.8), 0, 1)
    out = np.zeros(a.shape + (4,), "uint8")
    out[..., :3] = colour
    out[..., 3] = (a * 255).astype("uint8")
    Image.fromarray(out).save(os.path.join(OUT, name))
    print(name, a.shape[1], "x", a.shape[0])


def main():
    os.makedirs(OUT, exist_ok=True)
    im = np.asarray(Image.open(PHOTO).convert("RGB")).astype(float)
    a = flat(im, LOGO, height)
    save((gaussian_filter(a[..., 0] - a[..., 2], 1.2) - 38) / 22, (196, 74, 34), "jaguar_logo.png")
    b = flat(im, TEXT, height)
    save((b.min(axis=2) - 120) / 60, (225, 225, 222), "jaguar_text.png")


main()
