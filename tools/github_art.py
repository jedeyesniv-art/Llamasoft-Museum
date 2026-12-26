"""The GitHub page's picture: our key art (tools/steam_art.py - the llama on its dark orange field, scanlines) laid
out at GitHub's social preview size, 1280 x 640, with the llama left and the name right. One picture for both uses:

  art/github/social_1280x640.png   the repository's social preview (Settings > General > Social preview > Edit >
                                   Upload an image: GitHub has no command for it) and README.md's header

python -I tools/github_art.py [out dir]      (default art\\github\\ - in git: README.md shows it)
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


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(sa.ROOT, 'art', 'github')
    os.makedirs(out, exist_ok=True)
    social().save(os.path.join(out, 'social_1280x640.png'), optimize=True)
    print('->', out)


if __name__ == '__main__':
    main()
