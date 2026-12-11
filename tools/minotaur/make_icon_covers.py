r"""The Minotaur Project's panel covers (art/panels/mino_*.png, 900 x 1200) from each game's own icon in its IPA
(Minotaur\*.ipa): the biggest square Icon*.png (or iTunesArtwork, 512 px, where the game has one), CgBI-decoded,
large in the middle with iOS 4's rounded corners (and its gloss where the game asked for it, UIPrerenderedIcon off -
as Minotaur Project Remastered's launcher drew them), a soft shadow, over the same icon blown up, blurred and darkened.
Run from the repo: python -I tools/minotaur/make_icon_covers.py [id ...]"""
import io, os, plistlib, re, sys, zipfile
from PIL import Image, ImageChops, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cgbi  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GAMES = {   # panel id: (IPA, upscale filter - Gridrunner's icon is pixel art)
    'mino_rescue': ('minotaurrescue.ipa', Image.LANCZOS),
    'mino_gridrunner': ('gridrunner.ipa', Image.NEAREST),
    'mino_minotron': ('minotron2112.ipa', Image.LANCZOS),
    'mino_deflex': ('deflex.ipa', Image.LANCZOS),
    'mino_goatup': ('goatup.ipa', Image.LANCZOS),
    'mino_minos': ('cavernsofminos.ipa', Image.LANCZOS),
    'mino_fiveaday': ('fiveaday.ipa', Image.LANCZOS),
    'mino_superoxwars': ('superoxwars.ipa', Image.LANCZOS),
    'mino_goatup2': ('goatup2.ipa', Image.LANCZOS),
}
W, H, ICON = 900, 1200, 620


def decode(data):
    if data[:8] == b'\x89PNG\r\n\x1a\n':
        tmp = io.BytesIO(data)
        try:
            return cgbi.load_bytes(data) if hasattr(cgbi, 'load_bytes') else _cgbi_bytes(data)
        except Exception:
            return Image.open(tmp).convert('RGBA')
    return Image.open(io.BytesIO(data)).convert('RGBA')   # (iTunesArtwork: a JPEG or PNG without its extension)


def _cgbi_bytes(data):
    import tempfile
    fd, path = tempfile.mkstemp(suffix='.png')
    try:
        with os.fdopen(fd, 'wb') as f:
            f.write(data)
        return cgbi.load(path).convert('RGBA')
    finally:
        os.unlink(path)


def game_icon(ipa):
    best, prerendered = None, False
    with zipfile.ZipFile(ipa) as z:
        for name in z.namelist():
            if re.fullmatch(r'Payload/[^/]+\.app/Info\.plist', name):
                prerendered = bool(plistlib.loads(z.read(name)).get('UIPrerenderedIcon', False))
        for name in z.namelist():
            art = re.fullmatch(r'Payload/[^/]+\.app/iTunesArtwork(\.png)?', name)
            if not art and (not re.fullmatch(r'Payload/[^/]+\.app/Icon[^/]*\.png', name) or 'Small' in name):
                continue
            img = decode(z.read(name))
            if img.width == img.height and (best is None or img.width > best.width):
                best = img
    return best, prerendered


def rounded_mask(size, radius, scale=4):
    m = Image.new('L', (size[0] * scale, size[1] * scale), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, m.width - 1, m.height - 1), radius * scale, fill=255)
    return m.resize(size, Image.LANCZOS)


def gloss(icon):
    w, h = icon.size
    g = Image.new('L', (w, h), 0)
    ImageDraw.Draw(g).ellipse((-w * 0.45, -h * 1.05, w * 1.45, h * 0.52), fill=255)
    fade = Image.linear_gradient('L').resize((w, h)).point(lambda v: int(150 - 90 * min(1, v / 127)))
    white = Image.new('RGBA', (w, h), (255, 255, 255, 0))
    white.putalpha(ImageChops.multiply(g, fade))
    return Image.alpha_composite(icon, white)


def cover(icon, prerendered, flt):
    base = icon.convert('RGB')
    bg = base.resize((H, H), Image.LANCZOS).crop(((H - W) // 2, 0, (H - W) // 2 + W, H))
    bg = bg.filter(ImageFilter.GaussianBlur(60)).point(lambda v: int(v * 0.45))
    out = bg.convert('RGBA')
    big = icon.convert('RGBA').resize((ICON, ICON), flt)
    if not prerendered:
        big = gloss(big)
    mask = rounded_mask(big.size, ICON * 0.17)
    big.putalpha(ImageChops.multiply(big.getchannel('A'), mask))
    x, y = (W - ICON) // 2, (H - ICON) // 2 - 40
    shadow = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    sm = Image.new('L', (W, H), 0)
    sm.paste(mask.point(lambda v: v * 200 // 255), (x, y + 24))
    shadow.putalpha(sm.filter(ImageFilter.GaussianBlur(28)))
    out = Image.alpha_composite(out, shadow)
    out.alpha_composite(big, (x, y))
    return out.convert('RGB')


def main():
    ids = sys.argv[1:] or list(GAMES)
    for gid in ids:
        ipa, flt = GAMES[gid]
        icon, pre = game_icon(os.path.join(ROOT, 'Minotaur', ipa))
        if icon is None:
            print(gid, ': no icon found')
            continue
        out = os.path.join(ROOT, 'art', 'panels', gid + '.png')
        cover(icon, pre, flt).save(out)
        print(gid, ': icon %dx%d%s ->' % (icon.width, icon.height, ' (prerendered)' if pre else ''), out)


if __name__ == '__main__':
    main()
