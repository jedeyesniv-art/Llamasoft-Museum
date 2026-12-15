"""A reference model (a scan, usually) made into a museum model: accurate, low poly, one picture. RUN BY BLENDER:

    "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --python tools/museum_model.py --
        IN.glb OUT.glb --width 0.47 [--turn 180] [--flip 1] [--texture 2048] [--tolerance 0.0012] [--normals 0] [--clean 0]

(owner 2026-12-15: "models of all the main systems in the museum ... accurate but low poly versions of these from
reference".) What it does:
1. THE REFERENCE: every mesh joined, its vertices welded, set LEVEL (its underside flat on the floor; a first guess
   by its thinnest direction) and SQUARE (its longest side along x), scaled so that side is --width metres (the real
   machine's), its middle at x = y = 0, its foot at z = 0. --turn degrees about the upright (180 = back to front),
   --flip 1 = it was upside down.
2. THE LOW-POLY SHAPE, "hand-built" by rule: the machine's SIDE PROFILE (its outline seen along its long side: the
   wedge of an ST, a C64's breadbin) measured from the reference, straightened to a few corners (--tolerance, metres),
   and pulled across the width. A few dozen triangles, hard edges, flat ends - how these machines are made.
3. ITS PICTURES BAKED from the reference (Cycles, selected to active): the colours (the scan's own, unlit), and a
   normal map (the keys, the vents, the ports as relief under the room's lamps; --normals 0 leaves it out). A scan's
   holes bake as black streaks: on the faces that look up they are filled in from their edges (--clean 0: left).
4. OUT.glb: one mesh, one material, the reference's credit (author, licence, source) in asset.copyright - it goes in
   res/credits.txt too. OUT_profile.txt: the measured profile, for a look.
A REFERENCE THAT IS A MADE MODEL ALREADY (a modeller's, a few thousand triangles, its own materials):
    ... -- IN.glb OUT.glb --keep 1 --size <its longest side, m> [--turn 90] [--triangles 20000]
keeps its shape, materials (their names too: a screen's, to put a game on) and pictures; only set down, scaled, thinned.
See it: tools/museum_model_view.gd (three pictures). A machine that is not a pulled profile (a monitor, a joystick)
needs its own shape: add a --shape here when one comes.
"""
import json, math, os, struct, sys
import bpy, bmesh
import numpy as np
from mathutils import Matrix


def options():
    a = sys.argv[sys.argv.index('--') + 1:]
    opt = {'width': 0.47, 'turn': 0.0, 'flip': 0.0, 'texture': 2048.0, 'tolerance': 0.0012, 'normals': 1.0, 'clean': 1.0,
           'keep': 0.0, 'size': 0.4, 'triangles': 20000.0}
    files = []
    i = 0
    while i < len(a):
        if a[i].startswith('--'):
            opt[a[i][2:]] = float(a[i + 1]); i += 2
        else:
            files.append(a[i]); i += 1
    return files[0], files[1], opt


def credit(path):
    d = open(path, 'rb').read(20 + 4 * 1024 * 1024)
    n = struct.unpack('<I', d[12:16])[0]
    x = json.loads(d[20:20 + n]).get('asset', {}).get('extras', {})
    return '; '.join('%s: %s' % (k, x[k]) for k in ('title', 'author', 'license', 'source') if k in x)


def rotation_to(a, b):   # the smallest turn taking direction a to direction b
    a = a / np.linalg.norm(a); b = b / np.linalg.norm(b)
    ax = np.cross(a, b); s = np.linalg.norm(ax); c = float(a @ b)
    if s < 1e-9: return np.eye(3) if c > 0 else np.diag([1.0, -1.0, -1.0])
    ax /= s
    K = np.array([[0, -ax[2], ax[1]], [ax[2], 0, -ax[0]], [-ax[1], ax[0], 0]])
    return np.eye(3) + s * K + (1 - c) * K @ K


def straighten(P, opt):
    """The reference's points -> level, square, scaled, set down. Returns the new points."""
    w, v = np.linalg.eigh(np.cov((P - P.mean(0)).T))
    up = v[:, 0] * (1 if v[2, 0] >= 0 else -1)
    if opt['flip']: up = -up
    P = P @ rotation_to(up, np.array([0, 0, 1.0])).T
    best = (1e30, 0.0)
    for deg in np.arange(0, 180, 0.25):
        c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg))
        x = P[::9, 0] * c + P[::9, 1] * s; y = -P[::9, 0] * s + P[::9, 1] * c
        if np.ptp(x) >= np.ptp(y) and np.ptp(x) * np.ptp(y) < best[0]: best = (np.ptp(x) * np.ptp(y), deg)
    deg = best[1] - opt['turn']
    c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg))
    P = P @ np.array([[c, s, 0], [-s, c, 0], [0, 0, 1]]).T
    P = P * (opt['width'] / np.ptp(P[:, 0]))
    # level by the underside: the lowest point of each 1 cm square, a plane through them (twice, the odd ones out)
    for _ in range(2):
        cell = np.floor(P[:, :2] / 0.01).astype(np.int64)
        key = cell[:, 0] * 100003 + cell[:, 1]
        order = np.lexsort((P[:, 2], key))
        first = np.ones(len(order), bool); first[1:] = key[order][1:] != key[order][:-1]
        low = P[order][first]
        A = np.column_stack([low[:, 0], low[:, 1], np.ones(len(low))])
        coef = np.linalg.lstsq(A, low[:, 2], rcond=None)[0]
        err = low[:, 2] - A @ coef
        keep = np.abs(err) < max(0.002, 1.5 * np.std(err))
        coef = np.linalg.lstsq(A[keep], low[keep, 2], rcond=None)[0]
        P = P @ rotation_to(np.array([-coef[0], -coef[1], 1.0]), np.array([0, 0, 1.0])).T
    P = P - np.array([(P[:, 0].min() + P[:, 0].max()) / 2, (P[:, 1].min() + P[:, 1].max()) / 2, np.percentile(P[:, 2], 0.2)])
    return P


def simplify(pts, tol):   # Douglas-Peucker on an open line
    if len(pts) < 3: return pts
    a, b = pts[0], pts[-1]
    d = b - a; n = np.linalg.norm(d)
    off = np.abs(d[0] * (pts[:, 1] - a[1]) - d[1] * (pts[:, 0] - a[0])) / n if n > 0 else np.linalg.norm(pts - a, axis=1)
    k = int(off.argmax())
    if off[k] <= tol: return np.array([a, b])
    return np.concatenate([simplify(pts[:k + 1], tol)[:-1], simplify(pts[k:], tol)])


def profile(P, tol):
    """The outline seen along x: (y, z) corners, round it once (the top front to back, the underside back to front)."""
    step = 0.002
    y0, y1 = np.percentile(P[:, 1], 0.1), np.percentile(P[:, 1], 99.9)
    edges = np.arange(y0, y1 + step, step)
    which = np.digitize(P[:, 1], edges)
    top = []; bottom = []
    for k in range(1, len(edges)):
        z = P[which == k, 2]
        if len(z) < 30: continue
        y = (edges[k - 1] + edges[k]) / 2
        top.append((y, np.percentile(z, 99.5))); bottom.append((y, max(0.0, np.percentile(z, 0.5))))
    top = np.array(top); bottom = np.array(bottom)
    top[0, 0] = bottom[0, 0] = y0; top[-1, 0] = bottom[-1, 0] = y1
    t = simplify(top, tol); b = simplify(bottom, tol)
    ring = np.concatenate([t, b[::-1]])
    keep = [0]
    for i in range(1, len(ring)):
        if np.linalg.norm(ring[i] - ring[keep[-1]]) > 0.0005: keep.append(i)
    if np.linalg.norm(ring[keep[-1]] - ring[0]) <= 0.0005: keep.pop()
    return ring[keep]


def image_node(mat, name, size, colour):
    img = bpy.data.images.new(name, size, size, alpha=False)
    if not colour: img.colorspace_settings.name = 'Non-Color'
    node = mat.node_tree.nodes.new('ShaderNodeTexImage')
    node.image = img
    return node


def clean(me, col, nrm):
    """A scan's holes bake as black streaks: on the faces that look up (where a machine has nothing black - its
    ports and slots are on its sides), pixels far darker than what is round them are filled in from their edges,
    and the normal map made flat there."""
    size = col.size[0]
    uv = np.empty(len(me.loops) * 2); me.uv_layers.active.data.foreach_get('uv', uv); uv = uv.reshape(-1, 2) * size
    top = np.zeros((size, size), bool)
    yy, xx = np.mgrid[0:size, 0:size]
    height = max(v.co.z for v in me.vertices)
    for poly in me.polygons:   # (and its low front edge: no ports there)
        low_side = poly.normal.z > -0.3 and max(me.vertices[v].co.z for v in poly.vertices) < 0.45 * height
        if poly.normal.z < 0.3 and not low_side: continue
        ls = list(poly.loop_indices)
        for k in range(1, len(ls) - 1):
            a, b, c = uv[ls[0]], uv[ls[k]], uv[ls[k + 1]]
            x0, x1 = int(max(0, min(a[0], b[0], c[0]))), int(min(size - 1, max(a[0], b[0], c[0])) + 1)
            y0, y1 = int(max(0, min(a[1], b[1], c[1]))), int(min(size - 1, max(a[1], b[1], c[1])) + 1)
            X = xx[y0:y1, x0:x1] + 0.5; Y = yy[y0:y1, x0:x1] + 0.5
            d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
            if abs(d) < 1e-9: continue
            w0 = ((b[1] - c[1]) * (X - c[0]) + (c[0] - b[0]) * (Y - c[1])) / d
            w1 = ((c[1] - a[1]) * (X - c[0]) + (a[0] - c[0]) * (Y - c[1])) / d
            top[y0:y1, x0:x1] |= (w0 >= 0) & (w1 >= 0) & (w0 + w1 <= 1)
    px = np.empty(size * size * 4, np.float32); col.pixels.foreach_get(px); px = px.reshape(size, size, 4)
    lum = px[:, :, :3].max(2)
    def box(a, r):   # the sum over a (2r+1) square
        c = np.pad(a, ((r + 1, r), (r + 1, r))).cumsum(0).cumsum(1)
        return c[2 * r + 1:, 2 * r + 1:] - c[:-2 * r - 1, 2 * r + 1:] - c[2 * r + 1:, :-2 * r - 1] + c[:-2 * r - 1, :-2 * r - 1]
    r = max(8, size // 40)
    near = box(np.where(top, lum, 0.0).astype(np.float64), r) / np.maximum(1.0, box(top.astype(np.float64), r))
    bad = top & (lum < 0.6 * near) & (lum < 0.42)
    bad = top & (box(bad.astype(np.float64), max(2, size // 500)) > 0)   # (and their soft edges)
    print('cleaned: %.2f%% of the top' % (100.0 * bad.sum() / max(1, top.sum())))
    known = top & ~bad
    rgb = px[:, :, :3].copy()
    for _ in range(size):
        todo = bad & ~known
        if not todo.any(): break
        acc = np.zeros_like(rgb); cnt = np.zeros((size, size), np.float32)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            k = np.roll(known, (dy, dx), (0, 1)); v = np.roll(rgb, (dy, dx), (0, 1))
            acc += v * k[:, :, None]; cnt += k
        got = todo & (cnt > 0)
        rgb[got] = acc[got] / cnt[got][:, None]
        known = known | got
    px[:, :, :3] = rgb
    col.pixels.foreach_set(px.ravel())
    if nrm is not None:
        px = np.empty(size * size * 4, np.float32); nrm.pixels.foreach_get(px); px = px.reshape(size, size, 4)
        px[bad, 0] = 0.5; px[bad, 1] = 0.5; px[bad, 2] = 1.0
        nrm.pixels.foreach_set(px.ravel())


def keep(obj, dst, opt, who):
    """--keep 1: a reference that is ALREADY a made model (not a scan) keeps its own shape, materials and pictures:
    only set down as the museum wants it - --turn degrees about the upright, scaled so its LONGEST side is --size
    metres, its middle at x = y = 0, its foot at z = 0 - and thinned to --triangles where it has far more."""
    world = obj.matrix_world.copy()
    obj.parent = None
    me = obj.data
    P = np.empty(len(me.vertices) * 3); me.vertices.foreach_get('co', P)
    w = np.array(world)
    c, s = math.cos(math.radians(opt['turn'])), math.sin(math.radians(opt['turn']))
    turn = np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])
    P = (P.reshape(-1, 3) @ w[:3, :3].T + w[:3, 3]) @ turn.T
    lo, hi = P.min(0), P.max(0)
    k = opt['size'] / (hi - lo).max()
    M = Matrix.Diagonal((k, k, k, 1.0)) @ Matrix.Translation((-(lo[0] + hi[0]) / 2, -(lo[1] + hi[1]) / 2, -lo[2])) @ Matrix.Rotation(math.radians(opt['turn']), 4, 'Z')
    obj.matrix_world = M @ world
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    me.calc_loop_triangles()
    before = len(me.loop_triangles)
    if opt['triangles'] and before > opt['triangles'] * 1.2:
        mod = obj.modifiers.new('thin', 'DECIMATE')
        mod.ratio = opt['triangles'] / before
        bpy.ops.object.modifier_apply(modifier=mod.name)
        me.calc_loop_triangles()
    obj.name = me.name = 'model'
    print('kept: %d -> %d triangles, %s m; materials: %s' % (before, len(me.loop_triangles), np.round((hi - lo) * k, 3),
                                                              ', '.join(m.name for m in me.materials if m)))
    bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB', use_selection=True, export_yup=True,
                              export_image_format='AUTO', export_copyright=who)
    print('saved', dst, os.path.getsize(dst) // 1024, 'KB')


def main():
    src, dst, opt = options()
    who = credit(src)
    print('credit:', who)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src)
    scene = bpy.context.scene
    meshes = [o for o in scene.objects if o.type == 'MESH']
    bpy.ops.object.select_all(action='DESELECT')
    for o in meshes: o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.join()
    high = bpy.context.view_layer.objects.active
    if opt['keep']:
        keep(high, dst, opt, who)
        return
    world = np.array(high.matrix_world)
    me = high.data
    P = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get('co', P)
    P = P.reshape(-1, 3) @ world[:3, :3].T + world[:3, 3]
    P = straighten(P, opt)
    me.vertices.foreach_set('co', P.ravel())
    high.parent = None
    high.matrix_world = Matrix.Identity(4)
    if 'custom_normal' in me.attributes: me.attributes.remove(me.attributes['custom_normal'])
    bm = bmesh.new(); bm.from_mesh(me)   # (a scan's triangles each have their own corners: weld them, shade smooth)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    for f in bm.faces: f.smooth = True
    bm.to_mesh(me); bm.free(); me.update()
    print('reference: %d triangles, %s m' % (len(me.polygons), np.round(P.max(0) - P.min(0), 3)))
    for mat in me.materials:   # the scan's colours as light of their own (they are photographs): baked as EMIT
        tree = mat.node_tree
        tex = next((n for n in tree.nodes if n.type == 'TEX_IMAGE' and n.image), None)
        out = next(n for n in tree.nodes if n.type == 'OUTPUT_MATERIAL')
        glow = tree.nodes.new('ShaderNodeEmission')
        if tex: tree.links.new(tex.outputs['Color'], glow.inputs['Color'])
        tree.links.new(glow.outputs['Emission'], out.inputs['Surface'])

    # the low-poly shape: the side profile pulled across the width
    ring = profile(P, opt['tolerance'])
    with open(os.path.splitext(dst)[0] + '_profile.txt', 'w') as f:
        for y, z in ring: f.write('%.4f %.4f\n' % (y, z))
    x0, x1 = np.percentile(P[:, 0], 0.1), np.percentile(P[:, 0], 99.9)
    bm = bmesh.new()
    left = [bm.verts.new((x0, y, z)) for y, z in ring]
    right = [bm.verts.new((x1, y, z)) for y, z in ring]
    n = len(ring)
    for i in range(n):
        k = (i + 1) % n
        bm.faces.new((left[i], left[k], right[k], right[i]))
    bm.faces.new(left[::-1]); bm.faces.new(right)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
    lowme = bpy.data.meshes.new('model')
    bm.to_mesh(lowme); bm.free()
    low = bpy.data.objects.new('model', lowme)
    scene.collection.objects.link(low)
    print('the shape: %d corners in its profile, %d faces' % (n, len(lowme.polygons)))
    bpy.ops.object.select_all(action='DESELECT')
    low.select_set(True)
    bpy.context.view_layer.objects.active = low
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(50), island_margin=0.01)
    bpy.ops.object.mode_set(mode='OBJECT')

    mat = bpy.data.materials.new('model')
    mat.use_nodes = True
    lowme.materials.append(mat)
    size = int(opt['texture'])
    col = image_node(mat, 'colour', size, True)
    nrm = image_node(mat, 'normal', size, False) if opt['normals'] else None
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 4
    scene.cycles.device = 'CPU'
    high.select_set(True)
    bpy.context.view_layer.objects.active = low
    for node, kind in ((col, 'EMIT'), (nrm, 'NORMAL')):
        if node is None: continue
        for other in mat.node_tree.nodes: other.select = False
        node.select = True
        mat.node_tree.nodes.active = node
        bpy.ops.object.bake(type=kind, use_selected_to_active=True, cage_extrusion=0.006, max_ray_distance=0.05,
                            margin=8, use_clear=True)
        print('baked', kind)
    if opt['clean']: clean(lowme, col.image, nrm.image if nrm else None)
    for node in (col, nrm):
        if node is None: continue
        node.image.filepath_raw = os.path.splitext(dst)[0] + '_' + node.image.name + '.png'
        node.image.file_format = 'PNG'
        node.image.save()
    bsdf = next(n for n in mat.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    bsdf.inputs['Roughness'].default_value = 0.8
    bsdf.inputs['Metallic'].default_value = 0.0
    mat.node_tree.links.new(col.outputs['Color'], bsdf.inputs['Base Color'])
    if nrm is not None:
        bump = mat.node_tree.nodes.new('ShaderNodeNormalMap')
        mat.node_tree.links.new(nrm.outputs['Color'], bump.inputs['Color'])
        mat.node_tree.links.new(bump.outputs['Normal'], bsdf.inputs['Normal'])
    bpy.ops.object.select_all(action='DESELECT')
    low.select_set(True)
    bpy.context.view_layer.objects.active = low
    bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB', use_selection=True, export_yup=True,
                              export_image_format='JPEG', export_copyright=who)
    print('saved', dst, os.path.getsize(dst) // 1024, 'KB')


main()
