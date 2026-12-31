"""THE FLOOR MARK (src/museum/screen.gd _mark; GitHub #3): Llamasoft's sheep, out of Deflex's title picture (the iPad
game, Minotaur\\deflex.ipa) - the logo Space Giraffe and Gridrunner Revolution open with -> Museum\\art\\marks\\sheep.png,
its glow on nothing. The word under it is left off.

    python -I tools/museum/floor_mark.py       then tex_pack.py and tex_phone.py
"""
import io, os, zipfile
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
SIZE = 1024
EDGE = 110     # the glow outside the outline is darker than this

z = zipfile.ZipFile(os.path.join(ROOT, 'Minotaur', 'deflex.ipa'))
name = next(n for n in z.namelist() if n.endswith('/Default-LandscapeLeft.png'))
im = Image.open(io.BytesIO(z.read(name))).convert('RGB').crop((341, 152, 661, 472))
im = im.crop((30, 0, 282, 252))   # the sheep alone, above the word
im = im.resize((SIZE, SIZE), Image.LANCZOS)

# outside = the dark reached from the corner (the sheep's black face is inside, and stays)
bright = im.convert('RGB').split()
peak = Image.new('L', im.size)
peak.putdata([max(p) for p in zip(*(c.get_flattened_data() for c in bright))])
region = peak.point(lambda v: 0 if v < EDGE else 255)
for corner in ((0, 0), (SIZE - 1, 0), (0, SIZE - 1), (SIZE - 1, SIZE - 1)):
    if region.getpixel(corner) == 0:
        ImageDraw.floodfill(region, corner, 128)
out = []
for (r, g, b), m, w in zip(im.get_flattened_data(), peak.get_flattened_data(), region.get_flattened_data()):
    if w != 128: out.append((r, g, b, 255))
    elif m < 4: out.append((0, 90, 110, 0))
    else: out.append((r * EDGE // m, g * EDGE // m, b * EDGE // m, m * 255 // EDGE))
res = Image.new('RGBA', im.size)
res.putdata(out)
to = os.path.join(ROOT, 'Museum', 'art', 'marks')
os.makedirs(to, exist_ok=True)
res.save(os.path.join(to, 'sheep.png'))
print('Museum/art/marks/sheep.png', res.size)
