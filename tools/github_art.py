"""The GitHub page's picture: our key art (tools/steam_art.py - the llama on its dark orange field, scanlines) laid
out at GitHub's social preview size, 1280 x 640, with the llama left and the name right. One picture for both uses:

  art/github/social_1280x640.png   the repository's social preview (Settings > General > Social preview > Edit >
                                   Upload an image: GitHub has no command for it) and README.md's header

python -I tools/github_art.py [out dir]      (default art\\github\\ - in git: README.md shows it)

  art/github/video_1280x720.png    the video's thumbnail (16:9): the museum on the left, the launcher on the right, the
                                   key art's band with the name below. Made only with --video=FOLDER, the folder with
                                   its two pictures: zone.png (the museum, 1920 x 1080: --x=nointro,warp8,win1920x1080
                                   --shot-frame=700) and launcher_grid.bmp (llamasoft.exe --set=view=grid --select=20
                                   --shot=, 1280 x 720).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import steam_art as sa  # noqa: E402


def social(w=1280, h=640, px=5):
    """Cells of 5 px (256 x 128 of them): the llama three cells a dot, the name two - 31 cells clear at each side
    (GitHub asks for a 40 px border: cards crop to it)."""
    g = sa.Grid(w // px, h // px)
    k_llama, k_text, gap = 3, 2, 16
    name = [sa.text_cells('LLAMASOFT'), sa.text_cells('MUSEUM')]
    lw, lh = len(sa.LLAMA[0]) * k_llama, len(sa.LLAMA) * k_llama
    tw = max(len(n[0]) for n in name) * k_text
    x = (g.w - lw - gap - tw) // 2
    g.put(sa.LLAMA, x, (g.h - lh) // 2, k_llama)
    th = 7 * k_text
    ty = (g.h - (2 * th + 3 * k_text)) // 2
    g.put(name[0], x + lw + gap, ty, k_text)
    g.put(name[1], x + lw + gap, ty + th + 3 * k_text, k_text)
    return g.render(px, out_w=w, out_h=h).convert('RGB')


def chip(text, px):
    """A label in the key art's look: its letters on the scanlined field, three cells of field around them."""
    rows = sa.text_cells(text)
    g = sa.Grid(len(rows[0]) + 6, 7 + 6)
    g.put(rows, 3, 3)
    return g.render(px)


def video(shots, w=1280, h=720, px=5):
    from PIL import Image, ImageDraw, ImageEnhance, ImageFilter
    band = 36 * px                    # the name's band at the bottom
    top = h - band
    x_top, x_bottom = 800, 650        # the slanted line between the two pictures
    img = Image.new('RGBA', (w, h), (0, 0, 0, 255))
    # right: the launcher's covers (its grid's first columns, a little larger than life)
    launcher = Image.open(os.path.join(shots, 'launcher_grid.bmp')).convert('RGBA')
    covers = launcher.crop((70, 112, 70 + 600, 112 + 490)).resize((w - x_bottom + 30, top), Image.LANCZOS)
    img.paste(covers, (x_bottom - 30, 0))
    # left: the museum, cut on the slant
    museum = Image.open(os.path.join(shots, 'zone.png')).convert('RGBA')
    zoom = 1.3                        # (closer: the sign over the dance floor near the middle of its half)
    museum = museum.resize((round(museum.width * top * zoom / museum.height), round(top * zoom)), Image.LANCZOS)
    museum = ImageEnhance.Color(museum).enhance(1.15).crop((264, 40, 264 + x_top, 40 + top))
    mask = Image.new('L', (x_top, top), 0)
    ImageDraw.Draw(mask).polygon([(0, 0), (x_top, 0), (x_bottom, top), (0, top)], fill=255)
    img.paste(museum, (0, 0), mask)
    # the line itself: the key art's ink, a shadow to its right
    shade = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(shade).line([(x_top + 10, 0), (x_bottom + 10, top)], fill=(0, 0, 0, 170), width=26)
    img.alpha_composite(shade.filter(ImageFilter.GaussianBlur(9)))
    d = ImageDraw.Draw(img)
    d.line([(x_top, -4), (x_bottom, top + 4)], fill=sa.INK + (255,), width=12)
    # the labels, each over its picture
    for text, right in (('A 3D MUSEUM', False), ('72 GAMES', True)):
        c = chip(text, 6)
        x = w - c.width - 28 if right else 28
        d.rectangle((x + 8, 28 + 8, x + c.width + 8, 28 + c.height + 8), fill=(0, 0, 0, 150))
        d.rectangle((x - 4, 28 - 4, x + c.width + 3, 28 + c.height + 3), fill=sa.INK + (255,))
        img.alpha_composite(c, (x, 28))
    # the band: the llama and the name on the field, a line of ink over it
    g = sa.Grid(w // px, band // px)
    name = sa.text_cells('LLAMASOFT MUSEUM')
    total = len(sa.LLAMA[0]) + 10 + len(name[0]) * 2
    x = (g.w - total) // 2
    g.put(sa.LLAMA, x, (g.h - len(sa.LLAMA)) // 2)
    g.put(name, x + len(sa.LLAMA[0]) + 10, (g.h - 14) // 2, 2)
    img.alpha_composite(g.render(px, out_w=w, out_h=band), (0, top))
    d.rectangle((0, top - 6, w, top + 5), fill=sa.INK + (255,))
    return img.convert('RGB')


def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    out = args[0] if args else os.path.join(sa.ROOT, 'art', 'github')
    os.makedirs(out, exist_ok=True)
    social().save(os.path.join(out, 'social_1280x640.png'), optimize=True)
    for a in sys.argv[1:]:
        if a.startswith('--video='):
            video(a.split('=', 1)[1]).save(os.path.join(out, 'video_1280x720.png'), optimize=True)
    print('->', out)


if __name__ == '__main__':
    main()
