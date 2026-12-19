"""The museum's surface materials: CC0 texture sets from ambientCG and Poly Haven, fetched into
Museum\\materials\\<name>\\ as color.jpg, normal.jpg (OpenGL: Godot's way), rough.jpg and, where there is one,
ao.jpg - the names src/museum/look.gd reads. Both sites' textures are CC0 (res/credits.txt names them).

    python -I tools/museum/get_materials.py            fetch what is missing (the surfaces, then the decals)
    python -I tools/museum/get_materials.py --sheet F  a contact sheet of the colours (to choose by eye)

A new surface: a line in SETS (our name, the site, its id there, the size), then run this.
"""
import io, json, os, sys, urllib.request, zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "Museum", "materials")
AGENT = {"User-Agent": "museum-fetch/1.0"}

# our name, site (acg = ambientCG, ph = Poly Haven), the id there, the size
SETS = [
    ("wallpaper_a", "acg", "Wallpaper001A", "1K"), ("wallpaper_b", "acg", "Wallpaper001B", "1K"),
    ("wallpaper_c", "acg", "Wallpaper001C", "1K"), ("wallpaper_d", "acg", "Wallpaper002A", "1K"),
    ("wallpaper_e", "acg", "Wallpaper002B", "1K"), ("wallpaper_f", "acg", "Wallpaper002C", "1K"),
    ("carpet_03", "acg", "Carpet003", "1K"), ("carpet_08", "acg", "Carpet008", "1K"),
    ("carpet_12", "acg", "Carpet012", "1K"), ("carpet_13", "acg", "Carpet013", "1K"),
    ("carpet_15", "acg", "Carpet015", "1K"), ("carpet_16", "acg", "Carpet016", "1K"),
    ("office_ceiling", "acg", "OfficeCeiling001", "1K"),
    ("wood_26", "acg", "Wood026", "1K"), ("wood_51", "acg", "Wood051", "1K"), ("wood_66", "acg", "Wood066", "1K"),
    ("chipboard", "acg", "Chipboard004", "1K"), ("plastic", "acg", "Plastic010", "1K"),
    ("woodfloor_51", "acg", "WoodFloor051", "1K"), ("woodfloor_40", "acg", "WoodFloor040", "1K"),
    ("fabric_26", "acg", "Fabric026", "1K"), ("fabric_61", "acg", "Fabric061", "1K"),
    ("plaster_indoor", "ph", "plastered_wall_04", "1k"), ("plaster_white", "ph", "white_plaster_02", "1k"),
    ("ceiling", "ph", "ceiling_interior", "1k"), ("carpet_dirty", "ph", "dirty_carpet", "1k"),
    ("wallpaper_decrepit", "ph", "decrepit_wallpaper", "1k"), ("paint_peeling", "ph", "peeling_painted_wall", "1k"),
    ("laminate", "ph", "laminate_floor_02", "1k"), ("wood_floor", "ph", "wood_floor", "1k"),
    ("parquet", "ph", "herringbone_parquet", "1k"), ("concrete_smooth", "ph", "smooth_concrete_floor", "1k"),
    ("concrete_wall", "ph", "concrete_wall_008", "1k"), ("concrete_painted", "ph", "painted_concrete", "1k"),
    ("garage_floor", "ph", "garage_floor", "1k"), ("concrete_brushed", "ph", "brushed_concrete", "1k"),
    # the second room's plaza (2026-12-18): dressed stone walls, paving, a dark polished court
    ("stone_blocks", "ph", "large_sandstone_blocks", "1k"), ("stone_wall", "ph", "stone_wall", "1k"),
    ("stone_slates", "ph", "castle_wall_slates", "1k"), ("stone_medieval", "ph", "medieval_blocks_02", "1k"),
    ("paving_cobble", "ph", "cobblestone_floor_08", "1k"), ("paving_slate", "ph", "slate_floor", "1k"),
    ("paving_stones", "acg", "PavingStones070", "1K"), ("rock", "acg", "Rock030", "1K"),
    # the plaza's second pass (2026-12-19): large irregular old flags, with their height
    ("paving_flags", "ph", "monastery_stone_floor", "2k"),
    # the plaza's carved heads: old weathered timber
    ("wood_weathered", "ph", "weathered_brown_planks", "1k"),
    # the arcade, run down (2026-12-19): failing plaster, old lino behind the counter, rust, a shutter, ceiling tiles
    ("plaster_damaged", "ph", "damaged_plaster", "1k"), ("plaster_cracked", "ph", "worn_cracked_plaster", "1k"),
    ("plaster_painted", "ph", "painted_plaster_wall", "1k"), ("plaster_broken", "ph", "rough_plaster_broken", "1k"),
    ("lino_old", "ph", "old_linoleum_flooring_01", "1k"), ("metal_rusty", "ph", "rusty_metal_02", "1k"),
    ("metal_painted_rusty", "ph", "rusty_painted_metal", "1k"), ("shutter", "ph", "painted_metal_shutter", "1k"),
    ("polystyrene", "ph", "polystyrene", "1k"), ("canvas", "ph", "rough_linen", "1k"),
    ("ceiling_tiles_b", "acg", "OfficeCeiling002", "1K"), ("ceiling_tiles_c", "acg", "OfficeCeiling005", "1K"),
    # the corridor to the holodeck and its door (2026-12-19): clean metal, plates, a dark rubber floor
    ("metal_brushed", "acg", "Metal032", "1K"), ("metal_panels", "acg", "MetalPlates006", "1K"),
    ("metal_plate", "ph", "metal_plate", "1k"), ("rubber_tiles", "ph", "rubber_tiles", "1k"),
    ("metal_dark", "acg", "Metal038", "1K"), ("fabric_panel", "acg", "Fabric048", "1K"),
]

# (sets fetched before height.jpg was taken, whose height is wanted now: fetched again)
HEIGHTS = ["stone_blocks", "stone_wall", "paving_slate"]

# DECALS: ambientCG's (CC0) - a colour and an opacity, laid over a surface (Godot's Decal): Museum\decals\<name>\
# color.png (the colour with the opacity as its alpha), normal.jpg, rough.jpg. Atlases (several pieces in one
# picture) come the same way: the room's code takes its piece.
DECALS = [
    ("leak_01", "Leaking001", "1K"), ("leak_03", "Leaking003", "1K"), ("leak_04", "Leaking004", "1K"),
    ("leak_06", "Leaking006", "1K"), ("leak_08", "Leaking008", "1K"), ("leak_10", "Leaking010A", "1K"),
    ("leak_11", "Leaking011B", "1K"), ("gum_01", "ChewingGum001", "1K"), ("gum_02", "ChewingGum002", "1K"),
    ("graffiti", "GraffitiSet001", "2K"), ("tape_hazard", "Tape001", "1K"), ("tape_duct", "Tape006", "1K"),
    ("cardboard", "CardboardSet001", "1K"),
]


def get(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers=AGENT), timeout=120) as r:
        return r.read()


def fetch_acg(folder, ident, size):
    z = zipfile.ZipFile(io.BytesIO(get("https://ambientcg.com/get?file=%s_%s-JPG.zip" % (ident, size))))
    want = {"_Color.jpg": "color.jpg", "_NormalGL.jpg": "normal.jpg", "_Roughness.jpg": "rough.jpg",
            "_AmbientOcclusion.jpg": "ao.jpg", "_Metalness.jpg": "metal.jpg"}
    for n in z.namelist():
        for end, ours in want.items():
            if n.endswith(end): open(os.path.join(folder, ours), "wb").write(z.read(n))
    return "ambientCG %s (%s), CC0 - https://ambientcg.com/a/%s" % (ident, size, ident)


def fetch_ph(folder, ident, size):
    files = json.loads(get("https://api.polyhaven.com/files/" + ident))
    want = {"Diffuse": "color.jpg", "nor_gl": "normal.jpg", "Rough": "rough.jpg", "AO": "ao.jpg",
            "Displacement": "height.jpg"}   # (height.jpg: the relief, for a floor drawn in depth - old_stone.gdshader)
    for theirs, ours in want.items():
        if theirs in files and size in files[theirs] and "jpg" in files[theirs][size]:
            open(os.path.join(folder, ours), "wb").write(get(files[theirs][size]["jpg"]["url"]))
    return "Poly Haven %s (%s), CC0 - https://polyhaven.com/a/%s" % (ident, size, ident)


def fetch_decal(folder, ident, size):
    from PIL import Image
    z = zipfile.ZipFile(io.BytesIO(get("https://ambientcg.com/get?file=%s_%s-JPG.zip" % (ident, size))))
    colour = alpha = None
    for n in z.namelist():
        if n.endswith("_Color.jpg"): colour = Image.open(io.BytesIO(z.read(n))).convert("RGB")
        elif n.endswith("_Opacity.jpg"): alpha = Image.open(io.BytesIO(z.read(n))).convert("L")
        elif n.endswith("_NormalGL.jpg"): open(os.path.join(folder, "normal.jpg"), "wb").write(z.read(n))
        elif n.endswith("_Roughness.jpg"): open(os.path.join(folder, "rough.jpg"), "wb").write(z.read(n))
    if colour is None: raise RuntimeError("no colour in " + ident)
    if alpha is None: alpha = Image.new("L", colour.size, 255)
    colour.putalpha(alpha.resize(colour.size))
    colour.save(os.path.join(folder, "color.png"))
    return "ambientCG %s (%s), CC0 - https://ambientcg.com/a/%s" % (ident, size, ident)


def main():
    if len(sys.argv) > 2 and sys.argv[1] == "--sheet":
        from PIL import Image, ImageDraw
        names = [s[0] for s in SETS if os.path.exists(os.path.join(OUT, s[0], "color.jpg"))]
        cols = 6
        sheet = Image.new("RGB", (cols * 260, ((len(names) + cols - 1) // cols) * 280), (20, 20, 20))
        for i, n in enumerate(names):
            im = Image.open(os.path.join(OUT, n, "color.jpg")).convert("RGB").resize((256, 256))
            sheet.paste(im, ((i % cols) * 260, (i // cols) * 280))
            ImageDraw.Draw(sheet).text(((i % cols) * 260 + 4, (i // cols) * 280 + 260), n, fill=(255, 255, 255))
        sheet.save(sys.argv[2])
        return
    os.makedirs(OUT, exist_ok=True)
    for name, site, ident, size in SETS:
        folder = os.path.join(OUT, name)
        if os.path.exists(os.path.join(folder, "color.jpg")) and not (name in HEIGHTS and not os.path.exists(os.path.join(folder, "height.jpg"))): continue
        os.makedirs(folder, exist_ok=True)
        try:
            src = (fetch_acg if site == "acg" else fetch_ph)(folder, ident, size)
            open(os.path.join(folder, "source.txt"), "w").write(src + "\n")
            print("got", name, sorted(os.listdir(folder)))
        except Exception as e:
            print("FAILED", name, ident, e)
    for name, ident, size in DECALS:
        folder = os.path.join(ROOT, "Museum", "decals", name)
        if os.path.exists(os.path.join(folder, "color.png")): continue
        os.makedirs(folder, exist_ok=True)
        try:
            src = fetch_decal(folder, ident, size)
            open(os.path.join(folder, "source.txt"), "w").write(src + "\n")
            print("got decal", name, sorted(os.listdir(folder)))
        except Exception as e:
            print("FAILED decal", name, ident, e)


if __name__ == "__main__":
    main()
