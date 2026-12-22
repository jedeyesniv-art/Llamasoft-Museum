"""The Tempest Zone's television: our own model (owner 2026-12-22: the downloaded one's licence didn't let it ship) -
a 1990s 4:3 CRT set in black plastic, nobody's in particular, no maker's name on it. RUN BY BLENDER:

    blender --background --python tools/museum/crt_tv.py            -> Museum\\models\\crt_tv.glb

As the set before it (src/museum/room4.gd scales and places it): metres, standing on y = 0, 0.468 wide, 0.452 high,
0.39 deep, its face at the model's -z (Blender's +y), and a node called "Screen": the curved glass, its UVs 0..1 over
exactly the part seen in the bezel (4:3) - where crt_screen.gdshader draws the game.

Everything is rings lofted from one to the next: a rounded rectangle of the same number of points each time.
"""
import math, os
import bpy, bmesh

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "Museum", "models", "crt_tv.glb")
W, H = 0.468, 0.452
CZ = H / 2                          # the cabinet's middle
SZ = 0.268                          # the picture's middle
SW, SH = 0.412, 0.309               # the picture seen: 4:3
ARC = 8                             # points to a corner
SIDE = 10                           # ... and to a straight side


def ring(w, h, r, y, cz, bulge=0.0):
    """A rounded rectangle, w x h round (0, cz), at depth y; bulge: its sides' middles bowed out."""
    pts = []
    for cx, cy, a0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        for i in range(ARC + 1):
            a = math.radians(a0 + 90 * i / ARC)
            pts.append((cx * (w / 2 - r) + r * math.cos(a), cy * (h / 2 - r) + r * math.sin(a)))
        a = pts[-1]
        nx, ny = {(1, 1): (-1, 1), (-1, 1): (-1, -1), (-1, -1): (1, -1), (1, -1): (1, 1)}[(cx, cy)]
        b = (nx * (w / 2 - r), ny * h / 2) if ny == cy else (nx * w / 2, ny * (h / 2 - r))
        for i in range(1, SIDE):
            t = i / SIDE
            pts.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
    out = []
    for x, z in pts:
        bx = bulge * (1 - (2 * z / h) ** 2) * (2 * x / w)
        bz = bulge * (1 - (2 * x / w) ** 2) * (2 * z / h)
        out.append((x + bx, y, z + bz + cz))
    return out


def material(name, colour, rough, metal=0.0, glow=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*colour, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if glow:
        b.inputs["Emission Color"].default_value = (*colour, 1)
        b.inputs["Emission Strength"].default_value = glow
    return m


def make(name, bm, mats, smooth=35):
    me = bpy.data.meshes.new(name)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    for m in mats: me.materials.append(m)
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.shade_auto_smooth(angle=math.radians(smooth))
    o.select_set(False)
    return o


def loft(bm, rings, cap_last=True):
    """rings: [(points, material index of the band that leads to it)]"""
    rows = [[bm.verts.new(p) for p in r] for r, _ in rings]
    for k in range(1, len(rows)):
        n = len(rows[k])
        for i in range(n):
            f = bm.faces.new((rows[k - 1][i], rows[k - 1][(i + 1) % n], rows[k][(i + 1) % n], rows[k][i]))
            f.material_index = rings[k][1]
    if cap_last:
        f = bm.faces.new(rows[-1])
        f.material_index = rings[-1][1]


def block(bm, lo, hi, mat, bevel=0.0):
    r = bmesh.ops.create_cube(bm, size=1.0)
    for v in r["verts"]:
        v.co = [lo[i] + (v.co[i] + 0.5) * (hi[i] - lo[i]) for i in range(3)]
    faces = {f for v in r["verts"] for f in v.link_faces}
    for f in faces: f.material_index = mat
    if bevel:
        e = {e for v in r["verts"] for e in v.link_edges}
        for f in bmesh.ops.bevel(bm, geom=list(e), offset=bevel, segments=2, affect="EDGES", profile=0.6)["faces"]: f.material_index = mat


def disc(bm, x, y0, y1, z, r, mat, hole=0.0, n=24):
    ra = lambda rad, y: [(x + rad * math.cos(2 * math.pi * i / n), y, z + rad * math.sin(2 * math.pi * i / n)) for i in range(n)]
    rows = [(ra(r, y0), mat), (ra(r, y1 - 0.0008), mat), (ra(r - 0.0008, y1), mat)]
    if hole: rows += [(ra(hole, y1), mat), (ra(hole, y1 - 0.006), mat)]
    loft(bm, rows)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    shell = material("shell", (0.020, 0.021, 0.024), 0.46)
    bezel = material("bezel", (0.011, 0.0115, 0.013), 0.30)
    dark = material("dark", (0.003, 0.003, 0.0035), 0.75)
    button = material("button", (0.035, 0.036, 0.040), 0.38)
    chrome = material("metal", (0.55, 0.54, 0.50), 0.3, 1.0)
    yellow, white, red = (material(n, c, 0.4) for n, c in
                          (("yellow", (0.75, 0.52, 0.02)), ("white", (0.7, 0.7, 0.68)), ("red", (0.6, 0.02, 0.02))))
    led = material("led", (1.0, 0.06, 0.03), 0.4, 0.0, 3.0)
    label = material("label", (0.42, 0.42, 0.40), 0.7)
    mats = [shell, bezel, dark, button, chrome, yellow, white, red, led, label]

    # the cabinet, from the bezel's lip round the glass out to its face, back along its sides and in to the tube's neck
    bm = bmesh.new()
    loft(bm, [
        (ring(SW - 0.004, SH - 0.004, 0.016, -0.034, SZ, 0.002), 1),
        (ring(SW + 0.003, SH + 0.003, 0.018, -0.022, SZ, 0.002), 1),
        (ring(SW + 0.022, SH + 0.022, 0.024, -0.0035, SZ, 0.001), 1),    # the slope in to the glass
        (ring(SW + 0.027, SH + 0.027, 0.026, -0.0015, SZ, 0.001), 1),
        (ring(W - 0.016, H - 0.016, 0.014, 0.0, CZ), 0),                 # the face
        (ring(W - 0.006, H - 0.006, 0.016, -0.003, CZ), 0),
        (ring(W, H, 0.018, -0.010, CZ), 0),
        (ring(W, H, 0.018, -0.060, CZ), 0),
        (ring(W - 0.003, H - 0.003, 0.017, -0.0615, CZ), 2),             # the join of front and back
        (ring(W - 0.003, H - 0.003, 0.017, -0.0635, CZ), 2),
        (ring(W, H, 0.018, -0.065, CZ), 0),
        (ring(W - 0.010, H - 0.008, 0.022, -0.150, CZ), 0),
        (ring(W - 0.030, H - 0.026, 0.034, -0.172, CZ - 0.004), 0),
        (ring(W - 0.078, H - 0.078, 0.050, -0.196, CZ - 0.014), 0),
        (ring(W - 0.112, H - 0.122, 0.052, -0.236, CZ - 0.028), 0),
        (ring(W - 0.140, H - 0.168, 0.050, -0.318, CZ - 0.046), 0),
        (ring(W - 0.160, H - 0.196, 0.046, -0.352, CZ - 0.054), 0),
        (ring(W - 0.206, H - 0.246, 0.034, -0.366, CZ - 0.058), 0),
    ])
    make("Cabinet", bm, mats)

    bm = bmesh.new()
    # the foot it stands on
    block(bm, (-0.190, -0.300, 0.0), (0.190, -0.030, 0.016), 0, 0.003)
    block(bm, (-0.120, -0.340, 0.0), (0.120, -0.290, 0.060), 0, 0.004)
    # the control strip under the picture: a groove above it, a flap, buttons, the standby light, the front sockets
    block(bm, (-0.219, -0.002, 0.0880), (0.219, 0.0004, 0.0893), 2)
    block(bm, (-0.074, -0.001, 0.030), (0.074, 0.0016, 0.074), 1, 0.0012)
    for i in range(5): block(bm, (-0.062 + i * 0.0205, 0.0, 0.0475), (-0.062 + i * 0.0205 + 0.0145, 0.0042, 0.0535), 3, 0.0011)
    block(bm, (0.0465, 0.0, 0.0445), (0.0635, 0.0050, 0.0565), 3, 0.0018)
    block(bm, (0.0535, 0.0008, 0.0632), (0.0565, 0.0024, 0.0650), 8)
    for i, m in enumerate((5, 6, 7)):
        disc(bm, -0.052 + i * 0.0165, 0.0, 0.0030, 0.0375, 0.0042, m, 0.0021)
    # a speaker each side: rows of short slots
    for s in (-1, 1):
        for row in range(9):
            for col in range(10):
                x = s * (0.0905 + col * 0.0125)
                z = 0.0245 + row * 0.0062
                block(bm, (x - 0.0045, -0.004, z), (x + 0.0045, 0.00035, z + 0.0026), 2)
    # the back: its slots along the housing, a plate, the sockets
    for s in (-1, 1):
        for i in range(16):
            y = -0.240 - i * 0.0048
            x = (W - 0.112 - (0.028 * (i * 0.0048 + 0.004) / 0.082)) / 2
            block(bm, (s * x - 0.0016, y, CZ - 0.090), (s * x + 0.0016, y + 0.0022, CZ + 0.030), 2)
    for i in range(22):
        x = -0.105 + i * 0.010
        block(bm, (x - 0.0022, -0.3672, CZ + 0.002), (x + 0.0022, -0.3655, CZ + 0.040), 2)
    block(bm, (-0.055, -0.3668, CZ - 0.062), (0.030, -0.3655, CZ - 0.014), 9, 0.0004)
    for i, m in enumerate((5, 6, 7)):
        disc(bm, 0.055 + i * 0.016, -0.3645, -0.3725, CZ - 0.040, 0.0052, m, 0.0026)
    make("Parts", bm, mats, 30)

    # the glass: a shallow dome a little larger than the opening; its UVs are the opening's
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    nx, nz = 32, 24
    gw, gh = SW + 0.012, SH + 0.012
    grid = []
    for j in range(nz + 1):
        row = []
        for i in range(nx + 1):
            x, z = (i / nx - 0.5) * gw, (j / nz - 0.5) * gh
            row.append(bm.verts.new((x, -0.0185 - 0.42 * x * x - 0.42 * z * z, z + SZ)))
        grid.append(row)
    for j in range(nz):
        for i in range(nx):
            f = bm.faces.new((grid[j][i + 1], grid[j][i], grid[j + 1][i], grid[j + 1][i + 1]))   # (its front to +y)
            for loop in f.loops:
                c = loop.vert.co
                loop[uv].uv = (0.5 - c.x / SW, 0.5 - (c.z - SZ) / SH)   # (from the front +x is on the left; glTF turns v over, the shader wants it up)
    make("Screen", bm, [material("glass", (0.004, 0.0045, 0.005), 0.08)], 80)
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_apply=True)
    print("crt_tv: %d faces -> %s" % (sum(len(o.data.polygons) for o in bpy.data.objects), OUT))


main()
