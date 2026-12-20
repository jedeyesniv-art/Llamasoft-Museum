"""The museum's magazine pages: the scans inside the PDFs the owner found, taken out as they are (no recompression) -
Mama Llama's tablets in the second room (room2.gd PRESS).

  quarantine\\mamallama_manual\\Zzap! 64 _ mama llama review.pdf   ->  Museum\\art\\press\\zzap_mama_llama_review.jpg
      (Zzap!64, May 1985, p. 116: the review)
  quarantine\\mamallama_manual\\ZZap_64_Issue_009_1986_Jan.pdf     ->  Museum\\art\\press\\zzap_minter_interview_1..3.jpg
      ("Slay It With Flowers", Gary Liddon's interview with Jeff: the pages say Christmas Special 1985, pp. 80-82)

Out: Museum\\art\\press\\ (git-ignored, never shipped as-is). Each page is one JPEG in its PDF: written byte for byte.

Usage: python -I tools/museum/press_pages.py [the PDFs' folder] [out folder]
"""
import os
import sys

from pypdf import PdfReader

here = os.path.dirname(os.path.abspath(__file__))
root = os.path.normpath(os.path.join(here, "..", ".."))
src = sys.argv[1] if len(sys.argv) > 1 else os.path.join(root, "quarantine", "mamallama_manual")
out = sys.argv[2] if len(sys.argv) > 2 else os.path.join(root, "Museum", "art", "press")

PDFS = [("Zzap! 64 _ mama llama review.pdf", ["zzap_mama_llama_review"]),
        ("ZZap_64_Issue_009_1986_Jan.pdf", ["zzap_minter_interview_1", "zzap_minter_interview_2", "zzap_minter_interview_3"])]

os.makedirs(out, exist_ok=True)
for pdf, names in PDFS:
    reader = PdfReader(os.path.join(src, pdf))
    if len(reader.pages) != len(names):
        sys.exit("%s: %d pages, expected %d" % (pdf, len(reader.pages), len(names)))
    for page, name in zip(reader.pages, names):
        images = page.images
        if len(images) != 1 or not images[0].name.lower().endswith((".jpg", ".jpeg")):
            sys.exit("%s: a page that is not one JPEG scan" % pdf)
        path = os.path.join(out, name + ".jpg")
        with open(path, "wb") as f:
            f.write(images[0].data)
        print("%s  %dx%d" % (path, images[0].image.width, images[0].image.height))
