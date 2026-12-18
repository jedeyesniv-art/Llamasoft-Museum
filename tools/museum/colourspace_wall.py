r"""The museum's Colourspace wall (the bend into the second room; owner 2026-12-18: "record a short, high resolution
video where we hold to the left, so the pattern flows that way").

Colourspace (Atari 8-bit, 1985) itself, played by the Lightsynth Collection's program (build\lightsynth\
colourspace.exe, headless): one step of symmetry on (no mirror: one light, the whole width), the stick held LEFT with
fire down - the light crosses the picture leftwards for ever, wrapping at its edge - and nudged down now and then so
it works its way over the whole height. Every frame is shot; here they are cut to the drawing (the 80 cells the light
wraps in: the wall repeats the picture side by side with no seam), the end faded into the start (the loop), made 4x
larger with hard pixels, and filmed by Godot (film_from_frames.gd) at the Atari's 50 a second.

  python -I tools/museum/colourspace_wall.py [--keep]
    -> Museum\loops\colourspace_wall.ogv, colourspace_wall.txt (each frame's colour as light: r g b a line)
Needs: build.bat (colourspace.exe), tools/get_third_party.sh (Godot), Pillow."""
import os, shutil, subprocess, sys
from PIL import Image

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
WORK = os.path.join(ROOT, "logs", "colourspace_wall")
OUT = os.path.join(ROOT, "Museum", "loops")
GODOT = os.path.join(ROOT, "third_party", "godot", "Godot_v4.8-stable_win64_console.exe")
FIRST, FRAMES, FADE = 1500, 1400, 60      # the film: from this frame of the program, this long; the loop's cross-fade
BOX = (10, 26, 330, 206)                 # the drawing in the core's 336 x 240 picture (80 cells of 4 across: the light wraps in it)
SCALE = 4


def capture():
    raw = os.path.join(WORK, "raw")
    shutil.rmtree(raw, ignore_errors=True)
    os.makedirs(raw)
    args = [os.path.join(ROOT, "build", "lightsynth", "colourspace.exe"), "--headless", "--frames=%d" % (FIRST + FRAMES + 2),
            "--userdata=" + os.path.join(WORK, "ud"), "--set=music_mode=0", "--pad=1300:sym+",
            "--joy=1350:lf:%d" % (FRAMES + 200)]
    for f in range(1350, FIRST + FRAMES, 45): args.append("--joy=%d:d:3" % f)      # (down a little, now and then)
    args += ["--shot=%d:%04d.bmp" % (FIRST + i, i) for i in range(FRAMES)]
    subprocess.run(args, cwd=raw, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    return raw


def main():
    raw = capture()
    frames = [Image.open(os.path.join(raw, "%04d.bmp" % i)).convert("RGB").crop(BOX) for i in range(FRAMES)]
    # the loop: the last FADE frames fade into the ones before the first kept frame's place - the film is frames
    # FADE .. FRAMES, its end blended towards frames 0 .. FADE, so its last frame leads into its first
    film = []
    for i in range(FADE, FRAMES):
        im = frames[i]
        k = i - (FRAMES - FADE)
        if k >= 0: im = Image.blend(im, frames[k], (k + 1) / float(FADE + 1))
        film.append(im)
    png = os.path.join(WORK, "frames")
    shutil.rmtree(png, ignore_errors=True)
    os.makedirs(png)
    w, h = film[0].size
    lines = []
    for i, im in enumerate(film):
        im.resize((w * SCALE, h * SCALE), Image.NEAREST).save(os.path.join(png, "%04d.png" % i), compress_level=1)
        px = list(im.resize((16, 8), Image.BOX).getdata())
        lin = [sum((p[c] / 255.0) ** 2.2 for p in px) / len(px) for c in range(3)]
        lines.append("%.4f %.4f %.4f" % tuple(lin))
    os.makedirs(OUT, exist_ok=True)
    open(os.path.join(OUT, "colourspace_wall.txt"), "w").write("\n".join(lines) + "\n")
    cfg = os.path.join(ROOT, "src", "museum", "override.cfg")
    open(cfg, "w").write("[display]\nwindow/size/viewport_width.movie=%d\nwindow/size/viewport_height.movie=%d\n" % (w * SCALE, h * SCALE))
    try:
        subprocess.run([GODOT, "--path", os.path.join(ROOT, "src", "museum"), "--script", "res://film_from_frames.gd",
                        "--write-movie", os.path.join(OUT, "colourspace_wall.ogv"), "--fixed-fps", "50",
                        "--", "--frames=" + png, "--count=%d" % len(film)], check=True)
    finally:
        os.remove(cfg)
    print("%d frames, %d x %d -> %s" % (len(film), w * SCALE, h * SCALE, os.path.join(OUT, "colourspace_wall.ogv")))
    if "--keep" not in sys.argv: shutil.rmtree(raw, ignore_errors=True), shutil.rmtree(png, ignore_errors=True)


if __name__ == "__main__":
    main()
