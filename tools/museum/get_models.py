"""The museum's furniture and props: CC0 models from Poly Haven, fetched as glTF (their own size, in metres, standing
on the floor) into Museum\\models\\ph\\<id>\\<id>.gltf with their textures - what src/museum/look.gd's model() reads.
Poly Haven's models are CC0 (res/credits.txt names the site).

    python -I tools/museum/get_models.py [id ...]     fetch MODELS (or the ids given) where missing

A new prop: its Poly Haven id into MODELS (or on the command line), then run this.
"""
import json, os, sys, urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "Museum", "models", "ph")
AGENT = {"User-Agent": "museum-fetch/1.0"}
SIZE = "1k"
MODELS = [
    # the bedroom
    "SchoolChair_01", "boombox", "cassette_player", "alarm_clock_01", "dirty_football", "cardboard_box_01",
    "decorative_book_set_01", "painted_wooden_nightstand", "stationery_supplies", "office_notepads",
    # the galleries
    "hanging_picture_frame_01",
    # the arcade, run down (2026-12-19): its lights, its rubbish, the counter's things, what the cleaner left
    "mounted_fluorescent_lights", "trashbag", "metal_trash_can", "can_rusted", "cigarette_pack", "WetFloorSign_01",
    "plastic_broom", "dustpan", "bleach_bottle", "all_purpose_cleaner", "plastic_bottle_gallon", "CashRegister_01",
    "metal_stool_01", "bar_chair_round_01", "plastic_crate_01", "hand_truck", "wooden_ladder", "metal_toolbox",
    "circuit_board", "security_camera_01", "fire_alarm", "korean_fire_extinguisher_01", "wall_clock", "power_box_01",
    "modular_airduct_rectangular_01", "modular_electric_cables", "rollershutter_window_01", "street_rat",
    "utility_box_01", "screwdriver",
    # the void (2026-12-19): the living room - a flat of 2008 - and the fragments drifting far off
    "potted_plant_01", "potted_plant_02", "modern_coffee_table_01", "steel_frame_shelves_03", "wine_bottles_01",
    "book_encyclopedia_set_01", "classic_laptop", "gamepad", "Ottoman_01", "side_table_01", "street_lamp_01",
    "korean_public_payphone_01", "painted_wooden_bench", "Television_01", "old_bed_frame",
    # the bedroom's clutter (2026-12-19)
    "portable_cassette_player", "digital_wrist_watch", "binder_notebook", "dartboard",
    "food_apple_01", "wicker_basket_01",
]


def get(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers=AGENT), timeout=180) as r:
        return r.read()


def fetch(ident):
    folder = os.path.join(OUT, ident)
    main = os.path.join(folder, ident + ".gltf")
    if os.path.exists(main): return
    files = json.loads(get("https://api.polyhaven.com/files/" + ident))
    g = files["gltf"][SIZE]["gltf"]
    os.makedirs(folder, exist_ok=True)
    for rel, inc in g.get("include", {}).items():
        path = os.path.join(folder, rel.replace("/", os.sep))
        os.makedirs(os.path.dirname(path), exist_ok=True)
        open(path, "wb").write(get(inc["url"]))
    open(main, "wb").write(get(g["url"]))
    open(os.path.join(folder, "source.txt"), "w").write("Poly Haven %s (%s), CC0 - https://polyhaven.com/a/%s\n" % (ident, SIZE, ident))
    print("got", ident, sum(os.path.getsize(os.path.join(d, f)) for d, _, fs in os.walk(folder) for f in fs) // 1024, "KB")


if __name__ == "__main__":
    for ident in (sys.argv[1:] or MODELS):
        try: fetch(ident)
        except Exception as e: print("FAILED", ident, e)
