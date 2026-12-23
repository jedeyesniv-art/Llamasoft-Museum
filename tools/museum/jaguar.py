"""The Tempest Zone's Atari Jaguar: our own model (2026-12-23), measured off Evan Amos's public-domain photos of a real one
(Wikimedia Commons: Atari-Jaguar-Bare-HL / -LL / -LR / -Back / -Back-LL.jpg) - their cameras solved from points seen in
several of them, scaled to its published 9 1/2 inches across. First: jaguar_print.py (the printing). RUN BY BLENDER:

    blender --background --python tools/museum/jaguar.py [-- --blend OUT.blend]      -> Museum\\models\\jaguar.glb

In millimetres here, x right (seen from its front), y back, z up; written in metres standing on 0, its front at glTF's
+z (room4.gd _build_tv). Each part is an outline filled with points and lifted to a height given by a function, with a
skirt down from its edge: no booleans.
"""
import math, os, sys
import bpy, bmesh
from mathutils import Vector
from mathutils.geometry import delaunay_2d_cdt

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "Museum", "models", "jaguar.glb")
SRC = os.path.join(ROOT, "Museum", "models", "src")
FLOOR = -24.6                                  # its feet, in the photos' heights
LOGO, TEXT = (-101.0, -33.0, -92.0, -48.0), (-48.0, 52.0, -118.0, -99.0)   # (jaguar_print.py's rectangles)

# ------------------------------------------------------------------------------------------------------- the shape
CROWN = [(0, 38.6), (40, 38.4), (64, 37.3), (80, 33.4), (93, 28.2), (107, 20.4), (114, 15.6), (125, 8)]


def line(pts, x):
    for (a, p), (b, q) in zip(pts, pts[1:]):
        if x <= b: return p + (q - p) * (x - a) / (b - a)
    return pts[-1][1]


def top(x, y):
    """The wings and the front: arched across, falling to the front."""
    s = sum(line(CROWN, abs(x + d)) for d in (-6, -3, 0, 3, 6)) / 5
    return s - (0.0181 * (-50 - y) ** 1.6 if y < -50 else 0)


def smooth(a, b, v):
    t = min(1, max(0, (v - a) / (b - a)))
    return t * t * (3 - 2 * t)


def ledge(x, y):
    """The sunk middle: the slot's deck, the round seat, the crease behind the slot and the slope to the back."""
    front = top(x, y) - 0.02
    z = 29.2 + max(0, 62 - y) * 0.052
    z += (front - z) * smooth(-14, -60, y)
    r = math.hypot(x, y + 4)
    if r < 52: z -= 4.2 * (1 - (r / 52) ** 2) ** 0.8
    arc = 125.5 - (abs(x) / 62) ** 2 * 13.5
    if y > arc: z -= 8.7 * (y - arc) / (142 - arc)
    return z


def low(x, y):
    """Under the fins, and the corners behind them."""
    return line([(0, 20.5), (72, 20.5), (105, 3.4), (120, -3)], abs(x))


R_IN = 62.0
SEAT = [(R_IN * math.cos(math.radians(a)), -4 - R_IN * math.sin(math.radians(a))) for a in range(0, 181, 5)]   # right, round the front, left
def mirror(p): return [(-x, y) for x, y in reversed(p)]
FIN_FRONT = [(62, 81), (112, 53.5)]            # where the wings' smooth part ends and the fins start, and their back ends
FIN_BACK = [(62, 124), (118, 93)]
LENS_UP = [(0, -84), (12, -84.4), (24, -85.8), (35, -87.8), (44, -90.0), (50, -92.6), (54.6, -96.4), (57.6, -101.5), (58.8, -107), (58.6, -110.6)]
LENS_FRONT = [(57.2, -112.8), (52, -114.6), (40, -117.2), (26, -119.2), (12, -120.3), (0, -120.6)]
CORNER = [(62.5, -110.6), (75, -107.2), (87, -101.4), (96, -94.4), (102, -86), (105, -76.5), (106.2, -66), (106.4, -54), (106.4, -42)]


# -------------------------------------------------------------------------------------------------------- the tools
def inside(poly, x, y):
    c = False
    for (x1, y1), (x2, y2) in zip(poly, poly[1:] + poly[:1]):
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1) + x1: c = not c
    return c


def off(poly, x, y):
    """How far from the outline."""
    best = 1e9
    for (x1, y1), (x2, y2) in zip(poly, poly[1:] + poly[:1]):
        dx, dy = x2 - x1, y2 - y1
        t = max(0, min(1, ((x - x1) * dx + (y - y1) * dy) / ((dx * dx + dy * dy) or 1)))
        best = min(best, math.hypot(x - x1 - t * dx, y - y1 - t * dy))
    return best


def dense(poly, step):
    out = []
    for (x1, y1), (x2, y2) in zip(poly, poly[1:] + poly[:1]):
        n = max(1, math.ceil(math.hypot(x2 - x1, y2 - y1) / step))
        out += [(x1 + (x2 - x1) * i / n, y1 + (y2 - y1) * i / n) for i in range(n)]
    return out


def rounded(poly, r, n=6):
    """A polygon's corners rounded."""
    out = []
    for i, p in enumerate(poly):
        a, b = Vector(poly[i - 1]) - Vector(p), Vector(poly[(i + 1) % len(poly)]) - Vector(p)
        d = min(r, a.length * 0.45, b.length * 0.45)
        s, e = Vector(p) + a.normalized() * d, Vector(p) + b.normalized() * d
        for k in range(n + 1):
            t = k / n
            q = s * (1 - t) ** 2 + Vector(p) * 2 * t * (1 - t) + e * t * t
            out.append((q.x, q.y))
    return out


def sheet(bm, poly, height, base, mat, grid=4.0, step=2.5, edge=1.0, holes=(), hole_base=None, uv=None, radius=None, more=()):
    """The outline filled and lifted to height(x, y), its edge rounded by `edge`, its skirt down to base (a number or a
    function), radius(x, y): a rounding of its own from place to place; more: points of its own; holes: outlines left out, each with a skirt to hole_base."""
    loops = [dense(poly, step)] + [dense(h, step) for h in holes]
    pts, edges = list(more), []
    for l in loops:
        n = len(pts)
        pts += l
        edges += [(n + i, n + (i + 1) % len(l)) for i in range(len(l))]
    cut = lambda x, y: min([off(poly, x, y)] + [off(h, x, y) for h in holes])
    ok = lambda x, y: inside(poly, x, y) and not any(inside(h, x, y) for h in holes)
    if edge:   # rings of points just inside the edge, for its rounding
        for l in loops:
            for i, p in enumerate(l):
                a, b = l[i - 1], l[(i + 1) % len(l)]
                t = Vector((b[0] - a[0], b[1] - a[1])).normalized()
                for d in (0.12, 0.4, 1.0):
                    for s in (1, -1):
                        x, y = p[0] - t.y * d * edge * s, p[1] + t.x * d * edge * s
                        if ok(x, y) and cut(x, y) > d * edge * 0.8: pts.append((x, y))
    xs, ys = [p[0] for p in poly], [p[1] for p in poly]
    y, row = min(ys), 0
    while y < max(ys):
        x = min(xs) + (row % 2) * grid / 2
        while x < max(xs):
            if ok(x, y) and cut(x, y) > max(grid * 0.45, edge * 1.4): pts.append((x, y))
            x += grid
        y += grid * 0.87; row += 1
    v2, _, tris, *_ = delaunay_2d_cdt([Vector(p) for p in pts], edges, [], 0, 1e-4)
    def z(x, y):
        h = height(x, y)
        e = radius(x, y) if radius else edge
        d = cut(x, y) if e else 9
        return h - (e - math.sqrt(max(0, e * e - (e - d) ** 2)) if d < e else 0)
    vs = [bm.verts.new((p.x, p.y, z(p.x, p.y))) for p in v2]
    lay = bm.loops.layers.uv.verify() if uv else None
    for t in tris:
        c = (v2[t[0]] + v2[t[1]] + v2[t[2]]) / 3
        if not ok(c.x, c.y) : continue
        f = bm.faces.new([vs[i] for i in t]); f.material_index = mat; f.smooth = True
        if f.normal.z < 0 or (f.normal_update() or f.normal.z < 0): f.normal_flip()
        if uv:
            for l in f.loops: l[lay].uv = ((l.vert.co.x - uv[0]) / (uv[1] - uv[0]), (l.vert.co.y - uv[2]) / (uv[3] - uv[2]))
    for k, l in enumerate(loops):
        b = base if k == 0 else hole_base
        if b is None: continue
        fn = b if callable(b) else (lambda x, y, b=b: b)
        hi = [bm.verts.new((x, y, z(x, y))) for x, y in l]
        lo = [bm.verts.new((x, y, fn(x, y))) for x, y in l]
        area = sum(p[0] * q[1] - q[0] * p[1] for p, q in zip(l, l[1:] + l[:1]))
        for i in range(len(l)):
            j = (i + 1) % len(l)
            q = (lo[i], lo[j], hi[j], hi[i])
            if (area > 0) != (k == 0): q = q[::-1]
            f = bm.faces.new(q); f.material_index = mat; f.smooth = True
    for v in [v for v in vs if not v.link_faces]: bm.verts.remove(v)


def box(bm, lo, hi, mat, bevel=0.0):
    r = bmesh.ops.create_cube(bm, size=1.0)
    for v in r["verts"]: v.co = [lo[i] + (v.co[i] + 0.5) * (hi[i] - lo[i]) for i in range(3)]
    faces = {f for v in r["verts"] for f in v.link_faces}
    for f in faces: f.material_index = mat
    if bevel:
        e = list({e for v in r["verts"] for e in v.link_edges})
        for f in bmesh.ops.bevel(bm, geom=e, offset=bevel, segments=2, affect="EDGES", profile=0.6)["faces"]: f.material_index = mat


def plate(bm, x0, x1, prof, mat, r=0.35):
    """An upright plate between x0 and x1: its side view prof, (y, z) round; its rims softened."""
    rings = []
    mid = (sum(p[0] for p in prof) / len(prof), sum(p[1] for p in prof) / len(prof))
    def shrink(k):
        out = []
        for i, p in enumerate(prof):
            a, b = Vector(prof[i - 1]), Vector(prof[(i + 1) % len(prof)])
            t = (b - a).normalized(); n = Vector((-t.y, t.x))
            if n.dot(Vector(mid) - Vector(p)) < 0: n = -n
            out.append((p[0] + n.x * k, p[1] + n.y * k))
        return out
    for x, k in ((x0, r), (x0 + r, 0), (x1 - r, 0), (x1, r)): rings.append([bm.verts.new((x, y, z)) for y, z in shrink(k)])
    fs = [bm.faces.new(rings[0]), bm.faces.new(rings[-1])]
    for a, b in zip(rings, rings[1:]):
        fs += [bm.faces.new((a[i], a[(i + 1) % len(a)], b[(i + 1) % len(a)], b[i])) for i in range(len(a))]
    for f in fs: f.material_index = mat
    bmesh.ops.recalc_face_normals(bm, faces=fs)


def dome(bm, cx, cy, rx, ry, z, h, mat, n=40, skirt=2.0, tilt=lambda x, y: 0.0):
    rows = []
    for t, k in ((1.0, -skirt), (1.0, 0.0), (0.985, 0.18), (0.94, 0.40), (0.82, 0.66), (0.6, 0.86), (0.3, 0.97)):
        rows.append([bm.verts.new((cx + rx * t * math.cos(2 * math.pi * i / n), cy + ry * t * math.sin(2 * math.pi * i / n),
                                   z + (k if k < 0 else k * h) + tilt(rx * t * math.cos(2 * math.pi * i / n), ry * t * math.sin(2 * math.pi * i / n))))
                     for i in range(n)])
    for a, b in zip(rows, rows[1:]):
        for i in range(n):
            f = bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i])); f.material_index = mat; f.smooth = True
    f = bm.faces.new(rows[-1]); f.material_index = mat; f.smooth = True


def material(name, colour, rough, metal=0.0, glow=0.0, image=None):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*colour, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if glow:
        b.inputs["Emission Color"].default_value = (*colour, 1)
        b.inputs["Emission Strength"].default_value = glow
    if image:
        t = m.node_tree.nodes.new("ShaderNodeTexImage")
        t.image = bpy.data.images.load(os.path.join(SRC, image))
        m.node_tree.links.new(t.outputs["Color"], b.inputs["Base Color"])
        m.node_tree.links.new(t.outputs["Alpha"], b.inputs["Alpha"])
        m.surface_render_method = "BLENDED"
    return m


def make(name, bm, mats, angle=32):
    me = bpy.data.meshes.new(name)
    for v in bm.verts: v.co = Vector((v.co.x, v.co.y, v.co.z - FLOOR)) * 0.001
    bm.to_mesh(me); bm.free()
    for m in mats: me.materials.append(m)
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.shade_auto_smooth(angle=math.radians(angle))
    o.select_set(False)
    return o


# --------------------------------------------------------------------------------------------------------- the case
SHELL, DARK, ORANGE, LED, METAL, PLUG, LOGO_M, TEXT_M = range(8)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats = [material("shell", (0.021, 0.0215, 0.023), 0.52), material("dark", (0.004, 0.004, 0.0045), 0.7),
            material("orange", (0.50, 0.072, 0.014), 0.26), material("led", (1.0, 0.05, 0.02), 0.3, 0, 3.0),
            material("metal", (0.26, 0.255, 0.23), 0.4, 1.0), material("plug", (0.012, 0.012, 0.013), 0.5),
            material("logo", (0.55, 0.07, 0.016), 0.45, image="jaguar_logo.png"),
            material("text", (0.75, 0.75, 0.73), 0.45, image="jaguar_text.png")]
    fin_front = lambda x: line(FIN_FRONT, abs(x))
    fin_back = lambda x: line(FIN_BACK, abs(x))

    bm = bmesh.new()
    # the wings and the front in one piece, a bite taken out for the lens at the front and the sunk middle left open
    gap = [(x * 1.02 + (0.4 if x else 0), y + 1.1) for x, y in LENS_UP]
    right = gap[:-1] + [(60.8, -111.2)] + CORNER + [(110, 53.5), (62, 81)]
    wings = right + SEAT[0:1] + SEAT[1:-1] + SEAT[-1:] + mirror(right)[:-1]
    def rim(x, y):   # (against the sunk middle no more than the step down to it: none at its front, where the two run together)
        if abs(x) < 62.4 and y > -70 and math.hypot(x, min(0, y + 4)) < 66: return min(0.6, max(0.01, top(x, y) - ledge(x, y)))
        return 1.6
    sheet(bm, wings, top, 4.4, SHELL, grid=5.0, step=1.6, edge=1.6, radius=rim)
    # the sunk middle, its cartridge slot
    slot = [(-50.5, 66), (50.5, 66)] + [(50.5 * math.cos(a), 95 + 10.5 * math.sin(a)) for a in [math.pi * i / 16 for i in range(17)]]
    middle = [(R_IN + 0.6, y) for y in range(-4, 139, 6)] + [(62, 140.6), (40, 142.2), (0, 142.8)]
    middle = [(x * 1.01, y - 0.6) for x, y in reversed(SEAT)] + middle + mirror(middle)[1:]
    dish = [(r * math.cos(math.radians(a)), -4 + r * math.sin(math.radians(a))) for r in (52.3, 51.9, 50.5, 48) for a in range(0, 360, 3)]
    sheet(bm, middle, ledge, 0.0, SHELL, grid=4.0, step=2.0, edge=0.5, holes=[slot], hole_base=-8.0, more=dish)
    # under the fins, out to the back corners
    for s in (1, -1):
        floor = [(61.8, 79), (110, 51.5), (111.6, line(FIN_BACK, 111.6)), (61.8, 124)]
        corner = [(61.8, 121), (111.8, 93.4), (112.4, 126), (106, 134.6), (85, 138.6), (61.8, 140.6)]
        if s < 0: floor, corner = mirror(floor), mirror(corner)
        sheet(bm, floor, lambda x, y: top(x, y) - 6.0, 0.0, DARK, grid=6.0, edge=0)
        sheet(bm, corner, low, 0.0, SHELL, grid=5.0, step=2.0, edge=1.2)
    make("Case", bm, mats)

    # the fins, eleven a side: thin upright plates whose tops follow the wing; then the two short ones and the side plate
    bm = bmesh.new()
    for s in (1, -1):
        for i in range(11):
            x = 62.2 + i * 4.75
            a, b = fin_front(x) - 3, fin_back(x)
            z1, z0 = top(x + 1.2, 60), top(x, 60) - 9
            prof = [(a, z0), (b, z0), (b, z1 - 1.6), (b - 0.5, z1 - 0.5), (b - 1.6, z1), (a + 2, z1), (a, z1 - 2)]
            lo, hi = sorted((s * x, s * (x + (2.6 if i == 0 else 2.0))))
            plate(bm, lo, hi, prof, SHELL)
        # (these stand wider at the back than at the front, as the case does, and rise a little)
        for x0, x1, y0, y1, zt, zb in ((107.4, 108.6, -47, 95, 9.6, -8.6), (109.4, 110.6, -44.5, 95, 11.0, -9), (112.2, 115.4, -41, 92.5, 13.0, -9.6)):
            new = len(bm.verts)
            prof = [(y0, zb), (y1, zb), (y1, zt + 4), (y0 + 0.6, zt), (y0, zt - 0.6)]
            plate(bm, x0, x1, prof, SHELL)
            bm.verts.ensure_lookup_table()
            for v in bm.verts[new:]: v.co.x = s * (v.co.x + 5.2 * (v.co.y + 41) / 133)
            if s < 0: bmesh.ops.reverse_faces(bm, faces=list({f for v in bm.verts[new:] for f in v.link_faces}))
        new = len(bm.verts)
        box(bm, (100, -39, -7), (113.5, 92, 6), DARK)
        bm.verts.ensure_lookup_table()
        for v in bm.verts[new:]: v.co.x = s * (v.co.x + 5.2 * (v.co.y + 41) / 133)
        if s < 0: bmesh.ops.reverse_faces(bm, faces=list({f for v in bm.verts[new:] for f in v.link_faces}))
    make("Fins", bm, mats)

    # the lens at the front with the power button, its light, the printing
    bm = bmesh.new()
    half = LENS_UP + LENS_FRONT[:-1]
    lens = half + [(0, -120.6)] + mirror(half)[:-1]
    raised = lambda x, y: top(x, y) + 0.5
    sheet(bm, lens, raised, lambda x, y: raised(x, y) - 6.2, SHELL, grid=4.0, step=1.8, edge=1.0)
    slope = lambda x, y: top(x, -82.5 + y) - top(0, -82.5)
    dome(bm, 0, -82.5, 12.7, 6.4, top(0, -82.5) + 0.75, 0.2, DARK, tilt=slope)
    dome(bm, 0, -82.5, 12.0, 5.7, top(0, -82.5) + 0.8, 2.4, ORANGE, tilt=slope)
    slope = lambda x, y: top(x, -95 + y) - top(0, -95)
    dome(bm, 0, -95, 2.5, 2.5, raised(0, -95) + 0.02, 0.12, DARK, 24, tilt=slope)
    dome(bm, 0, -95, 1.75, 1.75, raised(0, -95) + 0.1, 0.8, LED, 24, tilt=slope)
    make("Front", bm, mats)
    for name, rect, lift, mat in (("Logo", LOGO, 0.12, LOGO_M), ("Text", TEXT, 0.62, TEXT_M)):
        bm = bmesh.new()
        x0, x1, y0, y1 = rect
        sheet(bm, [(x0, y0), (x1, y0), (x1, y1), (x0, y1)], lambda x, y: top(x, y) + lift, None, mat, grid=5.0, step=2.5, edge=0, uv=rect)
        make(name, bm, mats)

    # the bottom half: a seam round, straight sides, drawn in to the foot; its front set back under the lens for the sockets
    bm = bmesh.new()
    side = CORNER + [(110, 53.5), (111.6, 95), (111.6, 125.6), (105.4, 134), (84, 138), (61.8, 140), (40, 141.4), (0, 142)]
    base = [(58, -104.5), (30, -108), (0, -109.2)][::-1] + side
    base = base[:-1] + mirror(base)[:-1]
    def ring(k, z):
        out = []
        for i, p in enumerate(base):
            a, b = base[i - 1], base[(i + 1) % len(base)]
            t = Vector((b[0] - a[0], b[1] - a[1])).normalized()
            out.append(bm.verts.new((p[0] - t.y * k, p[1] + t.x * k, z)))
        return out
    rows = [ring(k, z) for k, z in ((1.4, 7), (1.4, 3.3), (0.5, 3.1), (0.5, -3.6), (1.2, -4.6), (10, -18.0), (13, -21.6))]
    for a, b in zip(rows, rows[1:]):
        for i in range(len(a)):
            f = bm.faces.new((b[i], b[(i + 1) % len(a)], a[(i + 1) % len(a)], a[i])); f.material_index = SHELL
    bm.faces.new(rows[-1][::-1]).material_index = SHELL
    # the front under the lens: the sockets' face, a pad at each end, the lip below it
    face = lambda x: -108.6 + (x / 58) ** 2 * 4.2
    n = 24
    for (za, zb, da, db) in ((15, -8, 0.9, 0.9),):
        r = [[bm.verts.new((-60 + 120 * i / n, face(-60 + 120 * i / n) - d, z)) for i in range(n + 1)] for z, d in ((za, da), (zb, db))]
        for i in range(n): bm.faces.new((r[1][i], r[1][i + 1], r[0][i + 1], r[0][i])).material_index = SHELL
    lip = [(-60, -106), (-40, -111.6), (-20, -113.8), (0, -114.6), (20, -113.8), (40, -111.6), (60, -106), (60, -98), (-60, -98)]
    sheet(bm, lip, lambda x, y: -8.0, -17.0, SHELL, grid=9, edge=0.8)
    for s in (1, -1):
        box(bm, (min(s * 47, s * 60), -110.2, -7), (max(s * 47, s * 60), -102, 13.5), SHELL, 0.8)
        cx = s * 21.0
        f0 = face(cx) - 0.9
        box(bm, (cx - 13.2, f0 - 0.25, -4.4), (cx + 13.2, f0 + 2, 9.6), DARK)        # the socket's hole
        box(bm, (cx - 11.4, f0 - 0.9, -2.6), (cx + 11.4, f0 + 2, 7.4), METAL, 0.9)    # its metal shell, the plug's body
        box(bm, (cx - 10.3, f0 - 1.1, -1.6), (cx + 10.3, f0 + 2, 6.4), PLUG, 0.7)
        for row in range(3):
            for k in range(5):
                x = cx - 7.4 + k * 3.7 + (row % 2) * 0.9 - 0.45
                box(bm, (x - 0.5, f0 - 1.2, -0.1 + row * 2.4), (x + 0.5, f0, 0.9 + row * 2.4), DARK)
        for y in (-78, 112): dome(bm, s * 74, y, 6, 6, -24.6, 0.0, PLUG, 20, skirt=-3.4)
    # inside the slot: its floor, the connector
    box(bm, (-52, 64, -9), (52, 108, -7.6), DARK)
    box(bm, (-41, 80, -8), (41, 90, -1.5), PLUG, 0.8)
    box(bm, (-38.5, 83.6, -2), (38.5, 86.4, -1.3), DARK)
    # the back: the plug, the edge connectors' opening, the vents, the switch and the aerial socket
    y = 141.6
    back = lambda x: line([(0, 141.5), (40, 140.9), (62, 139.5), (84, 137.5), (105, 133.5)], abs(x))
    for i in range(30):
        x = -61 + i * 4.2
        for z in (7.4, 3.4): box(bm, (x - 1.0, back(x) - 3, z - 1.0), (x + 1.0, back(x) + 0.12, z + 1.0), DARK)
    box(bm, (-37, 132, -17.0), (37, 142.3, -5.0), DARK)
    box(bm, (-32, 134, -11.4), (-14, 142.7, -10.0), METAL)
    box(bm, (-6, 134, -11.4), (28, 142.7, -10.0), METAL)
    box(bm, (-69, back(65) - 3, -8), (-57, back(65) + 0.7, -3), METAL)
    box(bm, (-65, back(65), -6.6), (-61, back(65) + 1.6, -4.4), PLUG)
    make("Bottom", bm, mats, 25)

    if "--blend" in sys.argv: bpy.ops.wm.save_as_mainfile(filepath=sys.argv[sys.argv.index("--blend") + 1])
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_apply=True)
    print("jaguar: %d faces -> %s" % (sum(len(o.data.polygons) for o in bpy.data.objects if o.type == "MESH"), OUT))


main()
