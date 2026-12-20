"""The museum's magazine pages: the scans inside the PDFs the owner found - the second room's tablets (room2.gd PRESS),
read close in the museum (reader.gd).

  quarantine\\mamallama_manual\\Zzap! 64 _ mama llama review.pdf   ->  zzap_mama_llama_review.jpg
      (Zzap!64, May 1985, p. 116: the review)
  quarantine\\mamallama_manual\\ZZap_64_Issue_009_1986_Jan.pdf     ->  zzap_minter_interview_spread.jpg, _3.jpg
      ("Slay It With Flowers", Gary Liddon's interview with Jeff: the pages say Christmas Special 1985, pp. 80-82)
  quarantine\\documents\\Syncro\\Synchro article.pdf                ->  horizons_syncro_spread.jpg
      (Commodore Horizons, January 1985, pp. 38-39: "64 star game: Jeff Minter's Syncro")
  quarantine\\documents\\Syncro\\Synchro code.pdf                   ->  horizons_syncro_listing_1..3.jpg
      (the same issue, pp. 42-44: the listing)

Out: Museum\\art\\press\\ (git-ignored, never shipped as-is). Each page is one JPEG in its PDF: a single page is
written byte for byte; a SPREAD (two facing pages, the owner 2026-12-20: "laid out so the two pages connect as a
spread") is one picture made of the two - the left page cut where the right one's scan takes over (each scan holds a
little of the other side of the fold: the cut and the right page's drop found by matching the two strips, 2026-12-20),
saved again (JPEG, quality 92).

Usage: python -I tools/museum/press_pages.py [the quarantine folder] [out folder]
"""
import io
import os
import sys

from PIL import Image
from pypdf import PdfReader

here = os.path.dirname(os.path.abspath(__file__))
root = os.path.normpath(os.path.join(here, "..", ".."))
src = sys.argv[1] if len(sys.argv) > 1 else os.path.join(root, "quarantine")
out = sys.argv[2] if len(sys.argv) > 2 else os.path.join(root, "Museum", "art", "press")

# a PDF, its pages: a name each (written as it is), or a spread: ("name", left page's cut x, right page's first x,
# the right page lowered by this many pixels) over two pages
PDFS = [(r"mamallama_manual\Zzap! 64 _ mama llama review.pdf", ["zzap_mama_llama_review"]),
        (r"mamallama_manual\ZZap_64_Issue_009_1986_Jan.pdf", [("zzap_minter_interview_spread", 947, 25, 2), "zzap_minter_interview_3"]),
        (r"documents\Syncro\Synchro article.pdf", [("horizons_syncro_spread", 946, 17, 4)]),
        (r"documents\Syncro\Synchro code.pdf", ["horizons_syncro_listing_1", "horizons_syncro_listing_2", "horizons_syncro_listing_3"])]


def scan(page, pdf):
    images = page.images
    if len(images) != 1 or not images[0].name.lower().endswith((".jpg", ".jpeg")):
        sys.exit("%s: a page that is not one JPEG scan" % pdf)
    return images[0].data


os.makedirs(out, exist_ok=True)
for pdf, names in PDFS:
    reader = PdfReader(os.path.join(src, pdf))
    want = sum(2 if isinstance(n, tuple) else 1 for n in names)
    if len(reader.pages) != want:
        sys.exit("%s: %d pages, expected %d" % (pdf, len(reader.pages), want))
    pages = iter(reader.pages)
    for n in names:
        if isinstance(n, tuple):
            name, cut, first, drop = n
            left = Image.open(io.BytesIO(scan(next(pages), pdf))).convert("RGB")
            right = Image.open(io.BytesIO(scan(next(pages), pdf))).convert("RGB")
            right = right.crop((first, 0, right.width, right.height))
            pic = Image.new("RGB", (cut + right.width, left.height))
            pic.paste(left.crop((0, 0, cut, left.height)), (0, 0))
            pic.paste(right.crop((0, 0, right.width, 1)).resize((right.width, drop)), (cut, 0))   # (its top row, held over the drop)
            pic.paste(right, (cut, drop))
            path = os.path.join(out, name + ".jpg")
            pic.save(path, quality=92)
        else:
            data = scan(next(pages), pdf)
            path = os.path.join(out, n + ".jpg")
            with open(path, "wb") as f:
                f.write(data)
            pic = Image.open(io.BytesIO(data))
        print("%s  %dx%d" % (path, pic.width, pic.height))
