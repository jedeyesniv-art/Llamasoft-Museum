"""The bedroom's Zzap! 64s and the landing's framed cuttings (owner 2026-12-26: "real Zzap 64 scans for the mags in
the bin", "issue 1 and 8 are the key ones"; "newspaper or press clippings" in the corridor - framed, read close).

From archive.org's scans of the magazine (Newsfield Publications; the items ZZap64Issue0011985May, ...0081985Dec,
...0181986Oct), fetched into quarantine\\zzap when they are not there:

  issue 1, May 1985        the cover (Mama Llama on it); p. 61 "Crowther on Minter" (cut out of the page)
  issue 8, December 1985   the cover ("BATALYX - Minter's latest is a CLASSIC"); pp. 12-14, the Batalyx review (a Sizzler)
  issue 18, October 1986   the cover ("THE YAK IS BACK! IRIDIS ALPHA"); pp. 108-109, the Iridis Alpha review (a Sizzler)

Out: Museum\\art\\press\\ (git-ignored): zzap_cover_001 / _008 / _018.jpg, zzap_batalyx_1..3.jpg, zzap_batalyx_spread.jpg
(pp. 12-13 side by side: the magazine open on the bedroom's floor), zzap_iridis_alpha_1..2.jpg,
zzap_crowther_on_minter.jpg. Then: python -I tools/museum/tex_pack.py

Usage: python -I tools/museum/zzap_pages.py
"""
import io
import os
import urllib.request
import zipfile

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
SRC = os.path.join(ROOT, "quarantine", "zzap")
OUT = os.path.join(ROOT, "Museum", "art", "press")
AGENT = {"User-Agent": "museum-fetch/1.0"}
# the item, its file's name there, the scans wanted (0 = the cover; the scan's number, not the page's)
ISSUES = [
    ("ZZap64Issue0011985May", None, [0, 60]),
    ("ZZap64Issue0081985Dec", "ZZap_64_Issue_008_1985_Dec", [0, 11, 12, 13]),
    ("ZZap64Issue0181986Oct", "ZZap_64_Issue_018_1986_Oct", [0, 107, 108]),
]


def scan(item, name, n):
    path = os.path.join(SRC, "%s_p%03d.jpg" % (item, n))
    if not os.path.exists(path):
        os.makedirs(SRC, exist_ok=True)
        if name is None:   # (issue 1's page pictures are the scan's full size)
            url = "https://archive.org/download/%s/page/n%d_w1600.jpg" % (item, n)
            open(path, "wb").write(urllib.request.urlopen(urllib.request.Request(url, headers=AGENT), timeout=300).read())
        else:              # (the others: the pages out of the item's JPEG 2000 set)
            z = os.path.join(SRC, item + "_jp2.zip")
            if not os.path.exists(z):
                urllib.request.urlretrieve("https://archive.org/download/%s/%s_jp2.zip" % (item, name), z)
            zf = zipfile.ZipFile(z)
            names = sorted(x for x in zf.namelist() if x.endswith(".jp2"))
            Image.open(io.BytesIO(zf.read(names[n]))).convert("RGB").save(path, quality=92)
        print("fetched", os.path.basename(path))
    return Image.open(path).convert("RGB")


def save(im, name, tall=0):
    if tall and im.height > tall: im = im.resize((round(im.width * tall / im.height), tall), Image.LANCZOS)
    im.save(os.path.join(OUT, name), quality=90)
    print(name, im.size)


def main():
    os.makedirs(OUT, exist_ok=True)
    one, eight, eighteen = ISSUES
    save(scan(one[0], one[1], 0), "zzap_cover_001.jpg", 1024)
    save(scan(eight[0], eight[1], 0), "zzap_cover_008.jpg", 1024)
    save(scan(eighteen[0], eighteen[1], 0), "zzap_cover_018.jpg", 1024)
    pages = [scan(eight[0], eight[1], n) for n in (11, 12, 13)]
    for i, p in enumerate(pages): save(p, "zzap_batalyx_%d.jpg" % (i + 1))
    spread = Image.new("RGB", (pages[0].width + pages[1].width, pages[0].height))
    spread.paste(pages[0], (0, 0))
    spread.paste(pages[1], (pages[0].width, 0))
    save(spread, "zzap_batalyx_spread.jpg", 1024)
    for i, n in enumerate((107, 108)): save(scan(eighteen[0], eighteen[1], n), "zzap_iridis_alpha_%d.jpg" % (i + 1))
    p61 = scan(one[0], one[1], 60)   # "Crowther on Minter": the boxed piece at the page's foot, its left two thirds
    w, h = p61.size
    save(p61.crop((round(w * 0.045), round(h * 0.535), round(w * 0.985), round(h * 0.975))), "zzap_crowther_on_minter.jpg", 1300)


if __name__ == "__main__":
    main()
