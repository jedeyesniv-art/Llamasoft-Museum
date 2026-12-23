"""The Jaguar cartridges' labels on the Tempest Zone's round table (src/museum/room4.gd; owner 2026-12-18: "make our
carts look like this, with a Space Horse cover too"):

    python -I tools/museum/cart_labels.py [PHOTO]

  Museum\\art\\carts\\d2k.png     Defender 2000's own label, cut from the owner's photo of the cartridge
                                (default: C:\\LlamatronRecomp\\art\\1397067-item-big-AJAG-DEFENDER-A-1.jpg)
  Museum\\art\\carts\\t2500.png   Space Horse's - there never was one: the Tempest Collection's cover
                                (art\\tempest\\panels\\t2500.png, t2500_logo.png) in the same label's layout, the
                                JAGUAR 64-BIT mark from the photo
  Museum\\art\\carts\\t2k.png     Tempest 2000's, in the console's slot (2026-12-23): its box cover's art in that layout
Museum\\ is not in git and never shipped as it is.
"""
import os, sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PHOTO = sys.argv[1] if len(sys.argv) > 1 else r"C:\LlamatronRecomp\art\1397067-item-big-AJAG-DEFENDER-A-1.jpg"
LABEL = (63, 148, 540, 365)          # the label in the photo
MARK = (66, 278, 218, 328)           # ... its JAGUAR 64-BIT mark
SIZE = (1024, 468)


def font(name, size):
    for f in (name, "arial.ttf"):
        try: return ImageFont.truetype(f, size)
        except OSError: pass
    return ImageFont.load_default()


def main():
    out = os.path.join(REPO, "Museum", "art", "carts")
    os.makedirs(out, exist_ok=True)
    photo = Image.open(PHOTO).convert("RGB")
    d2k = photo.crop(LABEL).resize(SIZE, Image.LANCZOS).filter(ImageFilter.UnsharpMask(2, 60, 2))
    d2k.save(os.path.join(out, "d2k.png"))

    cover = Image.open(os.path.join(REPO, "art", "tempest", "panels", "t2500.png")).convert("RGB")
    logo = Image.open(os.path.join(REPO, "art", "tempest", "panels", "t2500_logo.png")).convert("RGB")
    # the cover's beast and web, as wide as the label
    w, h = cover.size
    cw = int(w * 0.8)                      # (its right four fifths: the beast on the web's rim)
    ch = int(cw * SIZE[1] / SIZE[0])
    top = int(h * 0.5)
    art = cover.crop((w - cw, top, w, top + ch)).resize(SIZE, Image.LANCZOS)
    art = Image.blend(art, Image.new("RGB", SIZE, (10, 0, 22)), 0.35)
    # the small print's side darkened, as the photo's label is behind its text
    shade = Image.new("L", SIZE, 0)
    ImageDraw.Draw(shade).rectangle((300, 215, SIZE[0], SIZE[1]), fill=150)
    shade = shade.filter(ImageFilter.GaussianBlur(40))
    art = Image.composite(Image.new("RGB", SIZE, (6, 0, 14)), art, shade)
    # the logo across the top (its black is nothing)
    lw = int(SIZE[0] * 0.93)
    lg = logo.resize((lw, int(logo.size[1] * lw / logo.size[0])), Image.LANCZOS)
    band = Image.new("RGB", SIZE, (0, 0, 0))
    band.paste(lg, ((SIZE[0] - lw) // 2, 6))
    mask = band.convert("L").point(lambda v: min(255, v * 4))
    under = Image.new("L", SIZE, 0)
    ImageDraw.Draw(under).rectangle((0, 0, SIZE[0], 6 + lg.size[1]), fill=120)
    art = Image.composite(Image.new("RGB", SIZE, (0, 0, 0)), art, under.filter(ImageFilter.GaussianBlur(18)))
    art = Image.composite(band, art, mask)
    # the JAGUAR 64-BIT mark, from the photo (its red and yellow kept, its dark ground left out)
    mk = photo.crop(MARK)
    mw = 330
    mk = mk.resize((mw, int(mk.size[1] * mw / mk.size[0])), Image.LANCZOS)
    r, g, b = mk.split()
    key = ImageChops.lighter(r, g).point(lambda v: 0 if v < 105 else min(255, (v - 105) * 4))
    art.paste(mk, (14, SIZE[1] - mk.size[1] - 34), key)
    # the small print and the part number
    d = ImageDraw.Draw(art)
    small = font("arialbd.ttf", 17)
    lines = ["TEMPEST 2500, or SPACE HORSE \u00a9 2026. Tempest 2000 with Jeff",
             "Minter's Virtual Light Machine behind the web: the Tempest",
             "Collection's own bonus mode. TEMPEST 2000 \u00a9 1994 Atari Corporation.",
             "Tempest and Jaguar are trademarks of Atari. There never was",
             "such a cartridge: this label is Llamasoft Museum's own,",
             "made for the cartridge on this table. Not for sale."]
    for i, t in enumerate(lines): d.text((372, 248 + i * 22), t, font=small, fill=(238, 238, 240))
    d.text((SIZE[0] - 118, 392), "TC2500", font=font("arialbd.ttf", 22), fill=(245, 245, 245))
    d.text((SIZE[0] - 118, 418), "2026-12", font=font("arialbd.ttf", 16), fill=(245, 245, 245))
    art.save(os.path.join(out, "t2500.png"))

    # Tempest 2000's: the cover's demon and web, its title across the top
    cover = Image.open(os.path.join(REPO, "art", "panels", "t2k.png")).convert("RGB")
    w, h = cover.size
    top = int(h * 0.46)
    art = cover.crop((0, top, w, top + int(w * SIZE[1] / SIZE[0]))).resize(SIZE, Image.LANCZOS)
    title = cover.crop((int(w * 0.02), int(h * 0.02), int(w * 0.98), int(h * 0.18)))
    tw = int(SIZE[0] * 0.86)
    title = title.resize((tw, int(title.size[1] * tw / title.size[0])), Image.LANCZOS)
    shade = Image.new("L", SIZE, 0)
    ImageDraw.Draw(shade).rectangle((0, 0, SIZE[0], title.size[1] - 30), fill=255)
    art = Image.composite(Image.new("RGB", SIZE, (8, 8, 14)), art, shade.filter(ImageFilter.GaussianBlur(22)))
    band = Image.new("RGB", SIZE, (0, 0, 0))
    band.paste(title, ((SIZE[0] - tw) // 2, 2))
    r, g, b = band.split()
    art = Image.composite(band, art, ImageChops.lighter(r, g).point(lambda v: 0 if v < 60 else min(255, (v - 60) * 5)))
    art.paste(mk, (14, SIZE[1] - mk.size[1] - 34), key)
    art.save(os.path.join(out, "t2k.png"))
    print("made", out)


main()
