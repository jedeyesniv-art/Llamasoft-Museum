"""The arcade room's cabinet art (src/museum/room8.gd): each working cabinet's marquee and side art, made from the
game's own Steam library art on this machine (bring-your-own: Steam's appcache\\librarycache - never shipped, never in
git) -> Museum\\art\\cabs\\<id>_marquee.png, <id>_side.png. Owner 2026-12-17: "We can make cabinet art out of the Steam
art for them so they're accurate-ish."

  marquee   the wide hero picture, cut to the marquee's shape, the game's logo over it where Steam has one (else its
            header picture, its title in it, in the middle)
  side      the tall library picture (600 x 900), as the cabinet's side

    python -I tools/museum/cab_art.py
"""
import os, sys
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
CACHE = r'C:\Program Files (x86)\Steam\appcache\librarycache'
OUT = os.path.join(ROOT, 'Museum', 'art', 'cabs')
GAMES = {'akka': 2005680, 'irobot': 2932910, 'polybius': 906120}
MARQUEE = (1024, 256)   # (4:1, the marquee's shape in room8.gd)


def find(appid, *names):
    """The newest file of the first name found under the game's cache folder (Steam keeps some in hashed folders)."""
    base = os.path.join(CACHE, str(appid))
    for name in names:
        hits = [os.path.join(d, name) for d, _, fs in os.walk(base) if name in fs]
        if hits: return max(hits, key=os.path.getmtime)
    return None


def cover(im, size):
    """im cut and scaled to fill size (its middle kept)."""
    w, h = size
    s = max(w / im.width, h / im.height)
    im = im.resize((max(w, round(im.width * s)), max(h, round(im.height * s))), Image.LANCZOS)
    x, y = (im.width - w) // 2, (im.height - h) // 2
    return im.crop((x, y, x + w, y + h))


os.makedirs(OUT, exist_ok=True)
missing = []
for gid, appid in GAMES.items():
    hero = find(appid, 'library_hero.jpg', 'header.jpg', 'library_header.jpg')
    tall = find(appid, 'library_600x900.jpg')
    logo = find(appid, 'logo.png')
    if not hero or not tall:
        missing.append(gid)
        continue
    m = cover(Image.open(hero).convert('RGB'), MARQUEE)
    if logo:   # (the logo over the hero, darkened a little under it)
        m = Image.blend(m, Image.new('RGB', MARQUEE, (0, 0, 0)), 0.35)
        lg = Image.open(logo).convert('RGBA')
        s = min(MARQUEE[0] * 0.8 / lg.width, MARQUEE[1] * 0.9 / lg.height)
        lg = lg.resize((round(lg.width * s), round(lg.height * s)), Image.LANCZOS)
        m.paste(lg, ((MARQUEE[0] - lg.width) // 2, (MARQUEE[1] - lg.height) // 2), lg)
    else:   # (no logo: the header - its title in it - in the middle, the hero round it)
        head = find(appid, 'header.jpg', 'library_header.jpg')
        if head and head != hero:
            m = Image.blend(m, Image.new('RGB', MARQUEE, (0, 0, 0)), 0.35)
            hd = Image.open(head).convert('RGB')
            hd = hd.resize((round(hd.width * MARQUEE[1] / hd.height), MARQUEE[1]), Image.LANCZOS)
            m.paste(hd, ((MARQUEE[0] - hd.width) // 2, 0))
    m.save(os.path.join(OUT, gid + '_marquee.png'))
    Image.open(tall).convert('RGB').resize((600, 900), Image.LANCZOS).save(os.path.join(OUT, gid + '_side.png'))
    print('%-9s marquee from %s%s, side from %s' % (gid, os.path.basename(hero), ' + logo' if logo else '',
                                                    os.path.basename(tall)))
if missing:
    sys.exit('no Steam art for: %s (open the game\'s page in the Steam library once)' % ', '.join(missing))
print('->', OUT)
