"""The bedroom's books (owner 2026-12-26: "realistic books"; real scans, any publisher): the covers of computing books
a British teenager of the 1980s had, from archive.org's scans, and a spine made for each (scans show no spines): the
cover's own edge colour, the title set down it.

Fetched into quarantine\\books when not there; out: Museum\\art\\books\\<id>.jpg (the cover) and <id>_spine.jpg.
Then: python -I tools/museum/tex_pack.py.   room3.gd REAL_BOOKS names the same ids.

Usage: python -I tools/museum/book_covers.py
"""
import os
import urllib.request

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
SRC = os.path.join(ROOT, "quarantine", "books")
OUT = os.path.join(ROOT, "Museum", "art", "books")
AGENT = {"User-Agent": "museum-fetch/1.0"}
# our id, archive.org's item, the spine's words, the publisher's mark at its foot, the part of the scan that is the
# cover (fractions: left, top, right, bottom), the spine's colour (None: the cover's edge) and its letters'
BOOKS = [
    ("st_internals", "Atari_ST_Internals_Abacus_2_3rd_edition_1986", "ATARI ST INTERNALS", "Abacus", (0, 0, 1, 1), None, (30, 60, 70)),
    ("st_machine_language", "Atari_ST_Machine_Language_Abacus_4_1988", "ATARI ST MACHINE LANGUAGE", "Abacus", (0, 0, 1, 1), None, (30, 60, 70)),
    ("st_tricks_tips", "Atari_ST_Tricks_Tips_Abacus_5_1986", "ATARI ST TRICKS & TIPS", "Abacus", (0, 0, 1, 1), None, (30, 60, 70)),
    ("programming_6502", "Programming_the_6502", "Programming the 6502   Zaks", "SYBEX", (0, 0, 1, 1), (88, 110, 180), (255, 255, 255)),
    ("c64_prg", "c64-programmer-ref", "COMMODORE 64 PROGRAMMER'S REFERENCE GUIDE", "", (0.06, 0.0, 0.95, 0.83), (70, 50, 110), (240, 235, 220)),
    ("mapping_c64", "Compute_s_Mapping_the_Commodore_64", "MAPPING THE COMMODORE 64   Leemon", "COMPUTE!", (0.03, 0, 1, 1), (214, 230, 226), (20, 50, 70)),
    ("usborne_machine_code", "machine-code-for-beginners", "MACHINE CODE FOR BEGINNERS", "Usborne", (0, 0, 1, 1), (250, 250, 245), (220, 30, 40)),
    ("usborne_adventure", "write-your-own-adventure-programs", "WRITE YOUR OWN ADVENTURE PROGRAMS", "Usborne", (0, 0, 1, 1), (250, 250, 245), (30, 70, 190)),
]


def font(size):
    for f in ("arialbd.ttf", "DejaVuSans-Bold.ttf"):
        try: return ImageFont.truetype(f, size)
        except OSError: pass
    return ImageFont.load_default()


def main():
    os.makedirs(SRC, exist_ok=True)
    os.makedirs(OUT, exist_ok=True)
    for name, item, words, mark, part, colour, ink in BOOKS:
        scan = os.path.join(SRC, item + "_cover.jpg")
        if not os.path.exists(scan):
            url = "https://archive.org/download/%s/page/n0_w1000.jpg" % item
            open(scan, "wb").write(urllib.request.urlopen(urllib.request.Request(url, headers=AGENT), timeout=300).read())
            print("fetched", os.path.basename(scan))
        im = Image.open(scan).convert("RGB")
        w, h = im.size
        im = im.crop((round(w * part[0]), round(h * part[1]), round(w * part[2]), round(h * part[3])))
        im = im.resize((round(im.width * 640 / im.height), 640), Image.LANCZOS)
        im.save(os.path.join(OUT, name + ".jpg"), quality=90)
        if colour is None:   # the cover's left edge, averaged
            edge = im.crop((4, 40, 14, im.height - 40)).resize((1, 1), Image.BOX)
            colour = edge.getpixel((0, 0))
        # the spine, drawn lying down (its top at the left), then stood up: the words read from the top down
        sp = Image.new("RGB", (512, 64), colour)
        d = ImageDraw.Draw(sp)
        size = 30
        while size > 10 and d.textlength(words, font=font(size)) > (512 - 40 - (70 if mark else 0)): size -= 1
        d.text((20, 32), words, font=font(size), fill=ink, anchor="lm")
        if mark: d.text((512 - 14, 32), mark, font=font(14), fill=ink, anchor="rm")
        sp.rotate(-90, expand=True).save(os.path.join(OUT, name + "_spine.jpg"), quality=90)
        print(name, im.size, colour)


if __name__ == "__main__":
    main()
