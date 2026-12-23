"""make_covers.py - the launcher's cover panels (art/panels/<id>.png, 900 x 1200 = the panel's 3:4) from the
owner's picked pictures in art/. Never stretched: each source is optionally flattened (quad: the cover's four
corners in a photo, TL TR BR BL, mapped flat to the shape `quad_aspect`) or cropped (box), colour-adjusted
(saturation / brightness / contrast factors), then either cut to 3:4 about a point ('crop') or fitted whole with a
blurred, darkened copy of itself filling the rest ('fit'). Run: python tools/make_covers.py [ids...]"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageEnhance, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SRC, OUT = ROOT / "art", ROOT / "art" / "panels"
W, H = 900, 1200

COVERS = {
    "gridrunner": dict(src="gridrunner.jpg", mode="fit"),
    "matrix": dict(src="matrix.jpg", mode="fit"),
    # the cassette photo: the inlay's corners from edge lines fitted to it (tilted ~2-3 degrees, some perspective);
    # 0.644 = the inlay's shape (the clean scan voidrunner.png, 206 x 320)
    "voidrunner": dict(src="voidrunner (1).png", quad=[(80.7, 70.7), (604.2, 54.6), (576.2, 956.0), (40.1, 926.0)],
                       quad_aspect=0.644, mode="fit"),
    "sgr": dict(src="super GR.jpg", mode="fit"),
    "grpp": dict(src="gr++ 2.png", mode="crop", centre=(0.5, 0.5), saturation=1.45, brightness=1.3, contrast=1.1),
    # Gridrunner++'s other edition (launcher: the cover while ARSE ON FIRE is chosen)
    "grpp_aof": dict(src="gr++ arse.png", mode="crop", centre=(0.5, 0.5)),
    "grrev": dict(src="GR Rev.jpg", mode="crop", centre=(0.5, 0.35)),
    # Gridrunner 2018 (Minotaur Arcade): no box art - composed from the owner's 4K capture of its title screen (Game
    # Bar's PNG; the .jxr HDR original tone-maps wrong): its wide curved logo split into GRID / RUNNER and stacked, the
    # subtitle, the minotaur scaled up as pixel art, on the screen's own starfield (compose_gr2018)
    "gr2018": dict(src="gr2018 title.png", mode="compose_gr2018"),
    # Deflex / Hover Bovver 2 (PC 2000, downloads - no box art): composed from the games' own pictures (compose_pcvm):
    # a play frame (pcvm's frame dump, 240x320, the score bar cut off) as the backdrop, the logo from the game's
    # sprite sheet on top. Sources: "deflex play.png" / "deflex sprites.png" (data/sprite1), "hb2 lawn.png",
    # "hb2 title.png" (the title screen: its GRAND THEFT FLYMO line), "hb2 sprites.png" (data/sprite6.tga),
    # "hb2 sprites2.png" (data/sprite2.tga: the toy sheep). Those sources are NOT in git (game pictures; .gitignore):
    # frames from pcvm_test.txt shots, sheets saved from the games' data with PIL (NOTES.md "Deflex and Hover Bovver 2").
    "deflex": dict(src="deflex play.png", mode="compose_pcvm"),
    "hover_bovver_2": dict(src="hb2 lawn.png", mode="compose_pcvm"),
    # The Steam games (owner 2026-12-08): Steam's library capsules (600 x 900, 2:3), fitted whole. Sources: "steam
    # <id> 600x900.jpg" from the Steam client's appcache\librarycache\<appid>\library_600x900.jpg or the store's CDN
    # (cdn.cloudflare.steamstatic.com/steam/apps/<appid>/library_600x900.jpg) - not in git. (Space Giraffe, Tempest
    # 4000: the Tempest Collection's art/panels covers, copied; Gridrunner Revolution / 2018: the Gridrunner
    # Collection's.)
    # Polybius has no library capsule (Steam shows its header on a blur): its library hero (the play picture, cut to
    # 3:4 about the tunnel) behind its store capsule (616 x 353: the logo) - compose_hero_capsule
    "polybius": dict(src="steam polybius hero.jpg", capsule="steam polybius capsule.jpg", centre=(0.5, 0.45),
                     mode="compose_hero_capsule"),
    "moose_life": dict(src="steam moose_life 600x900.jpg", mode="fit"),
    "akka_arrh": dict(src="steam akka_arrh 600x900.jpg", mode="fit"),
    "jeff_minter_story": dict(src="steam jeff_minter_story 600x900.jpg", mode="fit"),
    "i_robot": dict(src="steam i_robot 600x900.jpg", mode="fit"),
    # Llamasoft on the Atari (folded in 2026-12-08; sources in art/atari: scans/ = Atarimania's box and disk scans
    # from its Private\labels-real, captures/ = the owner's CRT++ title captures (its logs\steamshots\own) and our
    # frames - both folders kept out of git; the owner's art in art/atari itself is). Box fronts where there are
    # some, fitted whole; Defender 2000's box flattened from the photo (the cartridge hides its foot: cut above it).
    "andes_attack_st": dict(src="atari/scans/andes_attack_llamasoft_d7.jpg", mode="fit"),
    "super_gridrunner": dict(src="atari/scans/super_grid_runner_d7.jpg", mode="fit"),
    "photon_storm": dict(src="atari/scans/photon_storm_arc_d7.jpg", mode="fit"),
    "defender_2000": dict(src="atari/defender-atari-jaguar-boxed-5.jpg",
                          quad=[(65, 95), (612, 78), (612, 722), (68, 728)], quad_aspect=547 / 640, mode="fit"),
    # The others (no box): compose_atari - the owner's title capture across the top (its CRT look), under it the
    # game's disk (a scan) or, with none, a play frame (sharp-scaled), on a blurred, darkened copy of the title.
    "llamatron": dict(src="atari/captures/Llamatron.png", below="atari/scans/llamatron_st_format_d7.jpg",
                      mode="compose_atari"),
    "trip_a_tron": dict(src="atari/captures/Trip.png", below="atari/trip disk.jpg", mode="compose_atari"),
    "rmc_st": dict(src="atari/captures/Revenge.png", below="atari/scans/revenge_of_the_mutant_camels_1mb_ste_d7.jpg",
                   mode="compose_atari"),
    "rmc_tt": dict(src="atari/revenge_of_the_mutant_camels_tt_[llamasoft].png", below="atari/captures/rmctt_2800.png",
                   pixels=True, mode="compose_atari"),
    "llamazap": dict(src="atari/captures/llamazap_950.png", below="atari/scans/llamazap_d7_3.jpg", pixels_top=True,
                     mode="compose_atari"),
    "hardcore": dict(src="atari/captures/Hardcore.png", below="atari/captures/hardcore_2200.png", pixels=True,
                     mode="compose_atari"),
    "defender_2": dict(src="atari/captures/defender2_1450.png", below="atari/captures/defender2_2100.png",
                       pixels=True, pixels_top=True, mode="compose_atari"),
    # The 8-bit games (2026-12-11): the cassette / disk inlays' fronts, fitted whole. Sources in art/scans8 (not in
    # git): the 300 dpi scans of archive.org's "zzap-sizzlers-collection-iigremlin" (C64 GameBox inlay archive) where
    # it has the game, else Everygamegoing's (everygamegoing.com: its inlal_front = the whole inlay, covl = the front
    # alone). fbox = the front within the inlay, as fractions (x0, y0, x1, y1). NOTES.md "The 8-bit games' covers".
    "andes_attack": dict(src="scans8/andes_attack_vic20_front.jpg", mode="fit"),   # (TheGamesDB's front, 448 x 643)
    "laser_zone": dict(src="scans8/laser_zone_c64_inlay.jpg", fbox=(0.527, 0, 1, 1), mode="fit"),
    "amc": dict(src="scans8/amc_c64_inlay.jpg", fbox=(0.537, 0, 1, 1), mode="fit"),
    "hellgate": dict(src="scans8/hellgate_c64_inlay.jpg", fbox=(0.537, 0, 1, 1), mode="fit"),
    "hover_bovver": dict(src="scans8/hover_bovver_c64_inlay.jpg", fbox=(0.546, 0, 1, 1), mode="fit"),
    "rmc": dict(src="scans8/rmc_c64_inlay.jpg", fbox=(0.546, 0, 1, 1), mode="fit"),
    "ancipital": dict(src="scans8/ancipital_c64_inlay.jpg", fbox=(0.546, 0, 1, 1), mode="fit"),
    "sheep_in_space": dict(src="scans8/sheep_in_space_c64_inlay.jpg", fbox=(0.546, 0, 1, 1), mode="fit"),
    "metagalactic_llamas": dict(src="scans8/metagalactic_llamas_c64_front.jpg", mode="fit"),
    "mama_llama": dict(src="scans8/mama_llama_c64_front.jpg", mode="fit"),
    "batalyx": dict(src="scans8/batalyx_c64_inlay.jpg", fbox=(0.546, 0, 1, 1), mode="fit"),
    "iridis_alpha": dict(src="scans8/iridis_alpha_c64_inlay.jpg", fbox=(0.355, 0, 1, 1), mode="fit"),
    # (Mastertronic's "Revenge II" front - the C64 tape's painting; this scan is the ST box, MobyGames 31018: the owner's)
    "romc": dict(src="scans8/romc_st_front.jpg", mode="fit"),
    # VIC-20 games added 2026-12-13: Everygamegoing's tape fronts (covl/vic20/llamasoft/tapes/<Name>-000.jpg; small:
    # Abductor 243 x 342, Traxx 322 x 480 - to replace when better turn up). Rox III: the Spanish (Indescomp) tape
    # inlay from Juan A. Maestre's zip (639 x 600, front right of the spine).
    "abductor": dict(src="scans8/abductor_vic20_front.jpg", mode="fit"),
    "traxx": dict(src="scans8/traxx_vic20_front.jpg", mode="fit"),
    "rox_iii": dict(src="scans8/roxiii_vic20_tape_spain.jpg", fbox=(0.39, 0, 0.995, 1), mode="fit"),
    # A version's own cover (the launcher shows <version id>.png while that version is chosen): Metagalactic Llamas
    # VIC-20, Everygamegoing's front (340 x 409; the tape's "UNEXPANDED VIC 20")
    "metagalactic_llamas_vic20": dict(src="scans8/metagalactic_llamas_vic20_front.jpg", mode="fit"),
    # Jeff's Spectrum games (2026-12-23; were their title screens): Spectrum Computing / World of Spectrum's scans -
    # Superdeflex's colour front (391 x 540; the first tape had Llamasoft's stock llama inlay), Headbangers Heaven's
    # inlay (778 x 502). The other first games: tools/early_covers.py.
    "super_deflex": dict(src="scans8/super_deflex_zx_front.jpg", mode="fit"),
    "headbangers_heaven": dict(src="scans8/headbangers_heaven_zx_inlay.jpg", fbox=(0.545, 0.004, 0.997, 0.99), mode="fit"),
    # Attack of the Mutant Camels, Atari 8-bit: Mastertronic's tape front (Everygamegoing, 400 x 632)
    "amc_a8": dict(src="scans8/amc_atari8_front.jpg", mode="fit"),
}


def crop_to(im, aspect, cx, cy):
    w, h = im.size
    if w / h > aspect:
        nw = round(h * aspect)
        x = min(max(round(cx * w - nw / 2), 0), w - nw)
        return im.crop((x, 0, x + nw, h))
    nh = round(w / aspect)
    y = min(max(round(cy * h - nh / 2), 0), h - nh)
    return im.crop((0, y, w, y + nh))


def flatten(im, quad, aspect):
    """The quad (TL TR BR BL in im) mapped onto an upright rectangle of that aspect, as tall as the quad."""
    h = round(max(quad[3][1] - quad[0][1], quad[2][1] - quad[1][1]))
    w = round(h * aspect)
    dst = [(0, 0), (w, 0), (w, h), (0, h)]
    # PIL's PERSPECTIVE takes the output -> input mapping: solve the 8 coefficients
    a, b = [], []
    for (x, y), (u, v) in zip(dst, quad):
        a.append([x, y, 1, 0, 0, 0, -u * x, -u * y]); b.append(u)
        a.append([0, 0, 0, x, y, 1, -v * x, -v * y]); b.append(v)
    coeffs = np.linalg.solve(np.array(a, float), np.array(b, float))
    return im.transform((w, h), Image.PERSPECTIVE, tuple(coeffs), Image.BICUBIC)


def compose_gr2018(src):
    k = src.width / 1600   # (the boxes below in a 1600-wide view of the 16:9 capture)

    def box(x0, y0, x1, y1):
        return src.crop((int(x0 * k), int(y0 * k), int(x1 * k), int(y1 * k)))

    def fit(im, w):
        r = w / im.width
        return im.resize((round(im.width * r), round(im.height * r)), Image.LANCZOS)

    stars = box(1050, 780, 1600, 900)   # a stretch of starfield with nothing else in it, tiled
    out = Image.new("RGB", (W, H))
    for y in range(0, H, stars.height):
        for x in range(0, W, stars.width):
            out.paste(stars, (x, y))

    def put(im, y):   # black is see-through (the stars show between the letters)
        mask = im.convert("L").point(lambda v: 255 if v > 24 else 0)
        out.paste(im, ((W - im.width) // 2, int(y)), mask)
        return y + im.height

    y = put(fit(box(115, 140, 605, 262), 780), 70) + 10        # GRID
    y = put(fit(box(740, 140, 1505, 262), 820), y) + 50        # RUNNER
    y = put(fit(box(475, 266, 1150, 300), 640), y) + 14        # SUPER SPACE BATTLE
    y = put(fit(box(360, 312, 1265, 355), 780), y) + 60        # WITH THE POWER OF AN OX!
    mino = box(710, 420, 880, 610)
    put(fit(mino.resize((mino.width * 2, mino.height * 2), Image.NEAREST), 360), y)   # the minotaur, kept blocky
    return out


def pixels(im, w):
    """Pixel art to width w: nearest to the next whole multiple, then smooth down (sharp, never smeared)."""
    k = max(1, -(-w // im.width))
    big = im.resize((im.width * k, im.height * k), Image.NEAREST)
    return big.resize((w, round(im.height * w / im.width)), Image.LANCZOS)


def keyed(im, test):
    """im (RGBA) with the pixels failing test(r, g, b) made see-through, edges kept hard (pixel art)."""
    im = im.convert("RGBA")
    a = np.array(im)
    keep = test(a[..., 0].astype(int), a[..., 1].astype(int), a[..., 2].astype(int))
    a[..., 3] = np.where(keep, 255, 0)
    return Image.fromarray(a)


def shadowed(out, im, x, y, radius=14, strength=0.85):
    """im pasted at x, y over a soft dark shadow of itself (legible on a busy backdrop)."""
    pad = radius * 3
    sh = Image.new("RGBA", (im.width + 2 * pad, im.height + 2 * pad), (0, 0, 0, 0))
    alpha = im.getchannel("A").point(lambda v: int(v * strength))
    sh.paste(Image.new("RGBA", im.size, (0, 0, 0, 255)), (pad, pad), alpha)
    sh = sh.filter(ImageFilter.GaussianBlur(radius))
    out.alpha_composite(sh, (int(x) - pad, int(y) - pad))
    out.alpha_composite(sh, (int(x) - pad, int(y) - pad))
    out.alpha_composite(im, (int(x), int(y)))


def backdrop(frame, box, brightness):
    """A play frame cut to 3:4 (box: the part without the score bar), sharp-scaled to the panel, darkened, with a
    vignette so the logo and the panel's edge read."""
    im = crop_to(frame.crop(box), W / H, 0.5, 0.5)
    im = pixels(im, W).resize((W, H), Image.LANCZOS)
    im = ImageEnhance.Brightness(im).enhance(brightness)
    yy, xx = np.mgrid[0:H, 0:W]
    d = np.sqrt(((xx - W / 2) / (W / 2)) ** 2 + ((yy - H / 2) / (H / 2)) ** 2)
    v = np.clip(1.15 - 0.45 * d ** 2, 0.35, 1.0)
    a = (np.array(im.convert("RGB")).astype(float) * v[..., None]).clip(0, 255).astype(np.uint8)
    return Image.fromarray(a).convert("RGBA")


def compose_pcvm(cid, frame):
    if cid == "deflex":
        out = backdrop(frame, (8, 8, 232, 290), 0.55)   # (inside the flashing border; the score bar cut)
        sheet = Image.open(SRC / "deflex sprites.png").convert("RGBA")
        # the logo: red / white / blue glow on black - black see-through, its glow kept
        logo = keyed(sheet.crop((2, 74, 122, 112)), lambda r, g, b: np.maximum(np.maximum(r, g), b) > 28)
        logo = pixels(logo, 760)
        shadowed(out, logo, (W - logo.width) // 2, 70)
        # the Llamasoft banner (the game's splash) at the foot, framed by a thin line
        banner = pixels(sheet.crop((0, 0, 224, 72)), 760)
        bx, by = (W - banner.width) // 2, H - banner.height - 70
        shadowed(out, Image.new("RGBA", (banner.width + 8, banner.height + 8), (255, 60, 170, 255)), bx - 4, by - 4)
        out.alpha_composite(banner, (bx, by))
        return out.convert("RGB")
    # Hover Bovver 2: the lawn, the logo and the title screen's GRAND THEFT FLYMO, the toy sheep
    out = backdrop(frame, (0, 0, 240, 288), 0.6)
    sheet = Image.open(SRC / "hb2 sprites.png").convert("RGBA")
    logo = keyed(sheet.crop((0, 161, 191, 198)), lambda r, g, b: np.maximum(np.maximum(r, g), b) > 70)
    logo = pixels(logo, 840)
    shadowed(out, logo, (W - logo.width) // 2, 60, radius=18, strength=1.0)
    title = Image.open(SRC / "hb2 title.png").convert("RGBA")
    sub = keyed(title.crop((28, 45, 216, 57)), lambda r, g, b: (r > 150) & (g < 110) & (b < 110))
    sub = pixels(sub, 760)
    shadowed(out, sub, (W - sub.width) // 2, 60 + logo.height + 18, radius=10, strength=1.0)
    toys = Image.open(SRC / "hb2 sprites2.png").convert("RGBA")
    sheep = keyed(toys.crop((0, 0, 62, 62)), lambda r, g, b: np.maximum(np.maximum(r, g), b) > 12)
    sheep = pixels(sheep, 420)
    shadowed(out, sheep, W - sheep.width - 40, H - sheep.height - 50, radius=16, strength=0.9)
    return out.convert("RGB")


def compose_hero_capsule(c, hero):
    out = crop_to(hero, W / H, *c["centre"]).resize((W, H), Image.LANCZOS)
    out = ImageEnhance.Brightness(out).enhance(0.8).convert("RGBA")
    cap = Image.open(SRC / c["capsule"]).convert("RGBA")
    cw = 820
    cap = cap.resize((cw, round(cap.height * cw / cap.width)), Image.LANCZOS)
    x, y = (W - cw) // 2, 90
    shadowed(out, Image.new("RGBA", (cap.width + 6, cap.height + 6), (255, 70, 200, 255)), x - 3, y - 3)
    out.alpha_composite(cap, (x, y))
    return out.convert("RGB")


def compose_atari(c, top):
    """The title across the top, the disk (or a play frame) below it, on a blurred, darkened copy of the title."""
    back = crop_to(top, W / H, 0.5, 0.5).resize((W // 8, H // 8), Image.LANCZOS)
    back = back.filter(ImageFilter.GaussianBlur(3)).resize((W, H), Image.BICUBIC)
    out = ImageEnhance.Brightness(back).enhance(0.4).convert("RGBA")
    tw = W - 60
    t = pixels(top, tw) if c.get("pixels_top") else top.resize((tw, round(top.height * tw / top.width)), Image.LANCZOS)
    below = Image.open(SRC / c["below"]).convert("RGB")
    room = H - 60 - t.height - 50 - 60   # (margins: top, the gap, the foot)
    bw = W - 60 if c.get("pixels") else 640
    b = pixels(below, bw) if c.get("pixels") else below.resize((bw, round(below.height * bw / below.width)), Image.LANCZOS)
    if b.height > room:   # (too tall: fitted to the room left)
        k = room / b.height
        b = b.resize((round(b.width * k), room), Image.LANCZOS)
    gap = (H - t.height - b.height) // 3
    shadowed(out, t.convert("RGBA"), (W - t.width) // 2, gap)
    shadowed(out, b.convert("RGBA"), (W - b.width) // 2, 2 * gap + t.height, radius=18)
    return out.convert("RGB")


def make(c, cid=""):
    im = Image.open(SRC / c["src"]).convert("RGB")
    if c["mode"] == "compose_hero_capsule":
        return compose_hero_capsule(c, im)
    if c["mode"] == "compose_gr2018":
        return compose_gr2018(im)
    if c["mode"] == "compose_pcvm":
        return compose_pcvm(cid, im)
    if c["mode"] == "compose_atari":
        return compose_atari(c, im)
    if "quad" in c:
        im = flatten(im, c["quad"], c["quad_aspect"])
    if "box" in c:
        im = im.crop(c["box"])
    if "fbox" in c:
        x0, y0, x1, y1 = c["fbox"]
        im = im.crop((round(x0 * im.width), round(y0 * im.height), round(x1 * im.width), round(y1 * im.height)))
    for key, enh in (("brightness", ImageEnhance.Brightness), ("contrast", ImageEnhance.Contrast),
                     ("saturation", ImageEnhance.Color)):
        if key in c:
            im = enh(im).enhance(c[key])
    if c["mode"] == "crop":
        return crop_to(im, W / H, *c["centre"]).resize((W, H), Image.LANCZOS)
    back = crop_to(im, W / H, 0.5, 0.5).resize((W // 8, H // 8), Image.LANCZOS)
    back = back.filter(ImageFilter.GaussianBlur(3)).resize((W, H), Image.BICUBIC)
    back = ImageEnhance.Brightness(back).enhance(0.45)
    k = min(W / im.width, H / im.height)
    fg = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    back.paste(fg, ((W - fg.width) // 2, (H - fg.height) // 2))
    return back


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for cid in sys.argv[1:] or COVERS:
        make(COVERS[cid], cid).save(OUT / f"{cid}.png", optimize=True)
        print(OUT / f"{cid}.png")


if __name__ == "__main__":
    main()
