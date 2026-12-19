"""The arcade's dust sheets (owner 2026-12-19: "we ... can use real sheets on the bad machines to sell that more"):
each a sheet dropped over one of the arcade's own cabinet models in Blender's cloth simulation (tools/museum/cloth.py)
-> Museum\\models\\arcade\\sheets\\<name>.glb, its origin the cabinet's foot, its front +z - arcade.gd lays it over
the same model. Never in git.

    python -I tools/museum/arcade_sheets.py [name ...] [--preview DIR]      all of them, or those named

SHEETS: the model it falls on (Museum\\models\\arcade\\museum), stood as arcade.gd stands it (its height, its turn to
the front), then the sheet: across, along, where its middle lies off the cabinet's (x to its right, y to its back),
thrown on this much askew.
"""
import os, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MODELS = os.path.join(ROOT, "Museum", "models", "arcade", "museum")
OUT = os.path.join(ROOT, "Museum", "models", "arcade", "sheets")
BLENDER = [r"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe", r"C:\Program Files\Blender Foundation\Blender 5.2\blender.exe",
           r"C:\Program Files\Blender Foundation\Blender 5.1\blender.exe", r"C:\Program Files\Blender Foundation\Blender 5.0\blender.exe", "blender"]
# name: model, height, turn, sheet (across, along), middle (x, y), askew, extra arguments
SHEETS = {
    "defender":  ["defender_arcade.glb", 1.78, -90, (2.5, 3.5), (-0.05, 0.1), 7, []],
    "rusty":     ["rusty_japanese_arcade.glb", 1.68, 0, (2.4, 3.3), (0.08, 0.05), -6, []],
    "generic":   ["arcade_machine.glb", 1.85, 0, (2.7, 3.7), (0.0, 0.15), 3, []],
    # a narrow one thrown over askew: a shoulder and a side bare
    "slipping":  ["defender_arcade.glb", 1.78, -90, (1.5, 3.3), (-0.2, 0.05), 16, []],
    "slipping2": ["asteroids_arcade.glb", 1.8, -90, (1.6, 3.5), (0.16, 0.0), -12, []],
    # ... and one that went all the way: in a heap at the cabinet's left foot
    "fallen":    ["asteroids_arcade.glb", 1.8, -90, (2.6, 2.7), (-0.62, 0.2), 14, []],
    # dropped on the floor, over a box somebody left under it
    "dropped":   [None, 0, 0, (1.9, 2.5), (0.0, 0.0), 20, ["--boxes", "-0.2,-0.25,0,0.2,0.2,0.34", "--drop", "0.5"]],
}


def blender():
    for b in BLENDER:
        if os.path.isabs(b) and os.path.exists(b): return b
    return "blender"


def make(name, preview):
    model, tall, turn, (w, l), (mx, my), askew, extra = SHEETS[name]
    os.makedirs(OUT, exist_ok=True)
    out = os.path.join(OUT, name + ".glb")
    a = [blender(), "--background", "--python", os.path.join(ROOT, "tools", "museum", "cloth.py"), "--", out,
         "--sheet", str(w), str(l), "--at", str(mx - w / 2), str(-my + l / 2), "--turn", str(askew), "--floor", "0",
         "--cells", "0.022", "--frames", "130"]
    if model: a += ["--over", os.path.join(MODELS, model), "--over-height", str(tall), "--over-turn", str(turn)]
    if preview: a += ["--preview", os.path.join(preview, name + ".png")]
    r = subprocess.run(a + extra, capture_output=True, text=True, errors="replace")
    lines = [x for x in r.stdout.splitlines() if x.startswith(("over:", "cloth:", "preview:"))]
    print(name, "-", "; ".join(lines) if os.path.exists(out) else "FAILED\n" + r.stdout[-2000:] + r.stderr[-2000:])


if __name__ == "__main__":
    args = sys.argv[1:]
    preview = None
    if "--preview" in args:
        i = args.index("--preview")
        preview = args[i + 1]
        del args[i:i + 2]
    for n in (args or SHEETS): make(n, preview)
