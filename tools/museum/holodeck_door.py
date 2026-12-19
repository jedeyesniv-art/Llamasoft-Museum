"""The holodeck's door: the owner's download (Sketchfab "Scifi-door" by Icefyre24, CC BY 4.0 - res/credits.txt) made
into the museum's model. RUN BY BLENDER:

    blender --background --python tools/museum/holodeck_door.py -- [SOURCE.glb]

The source (kept as Museum\\models\\src\\scifi-door.glb; given once, copied there) is one mesh of 73 loose pieces: a
tapered housing with a recess, two door leaves at the recess's back that are part of it and can't move, a closed back
wall, a floor slab and a ground plane. Out of it, Museum\\models\\holodeck_door.glb (metres, y up, the door's plane at
z = 0, the recess towards +z, the floor at y = 0):

    housing   the front half only - everything behind the door's plane cut away (the museum stands a second copy
              back to back with it: the same housing seen from the holodeck), the back wall, slab and plane gone
    leaf_l / leaf_r   the two leaves, each its own node: the museum slides them apart (x)

and its surfaces by name, for src/museum/room8.gd to dress (the model has no textures): body (the shell), inner (the
recess's jambs and lintel), sill (the recess's floor), panel (the small control panel in the left jamb), leaf.
"""
import os, shutil, sys
import bpy, bmesh, mathutils

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, "Museum", "models", "src", "scifi-door.glb")
OUT = os.path.join(ROOT, "Museum", "models", "holodeck_door.glb")
DOOR_Y = 0.207          # the door's plane in the source (Blender: y into the recess)
FLOOR_Z = 0.032         # the jambs' feet: the museum's floor


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if args and os.path.abspath(args[0]) != os.path.abspath(SRC):
        os.makedirs(os.path.dirname(SRC), exist_ok=True)
        shutil.copyfile(args[0], SRC)
    if not os.path.exists(SRC):
        sys.exit("no source: give the download's path once (it is kept as %s)" % SRC)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=SRC)
    src = max((o for o in bpy.data.objects if o.type == "MESH"), key=lambda o: len(o.data.polygons))
    world = src.matrix_world.copy()
    bm = bmesh.new()
    bm.from_mesh(src.data)
    bm.transform(world)
    bm.verts.ensure_lookup_table()

    # the loose pieces, each named by where it is
    seen, pieces = set(), []
    for v in bm.verts:
        if v.index in seen: continue
        seen.add(v.index)
        stack, comp = [v], []
        while stack:
            a = stack.pop()
            comp.append(a)
            for e in a.link_edges:
                b = e.other_vert(a)
                if b.index not in seen:
                    seen.add(b.index)
                    stack.append(b)
        pieces.append(comp)

    def kind(comp):
        lo = [min(v.co[k] for v in comp) for k in range(3)]
        hi = [max(v.co[k] for v in comp) for k in range(3)]
        mid_x = (lo[0] + hi[0]) / 2.0
        if lo[1] > 0.85 and hi[1] - lo[1] < 0.01: return "back"                       # the closed back wall
        if lo[1] > 0.12 and hi[1] < 0.215 and hi[2] < 2.1 and max(-lo[0], hi[0]) < 0.99:  # the leaves, the seam's strips
            return "leaf_l" if mid_x < 0.02 else "leaf_r"
        if hi[0] < -0.9 and lo[0] > -0.96 and lo[2] > 0.95 and hi[2] < 1.35 and hi[1] < 0: return "panel"
        if max(-lo[0], hi[0]) < 1.17 and hi[2] < 0.05 and hi[1] < 0.26: return "sill"
        if max(-lo[0], hi[0]) < 1.04 and hi[1] < 0.26: return "inner"
        return "body"

    groups = {}
    for comp in pieces:
        faces = set(f for v in comp for f in v.link_faces)
        groups.setdefault(kind(comp), set()).update(faces)
    print("holodeck_door: %d pieces -> %s" % (len(pieces), {k: len(v) for k, v in groups.items()}))

    mats = {n: bpy.data.materials.new(n) for n in ["body", "inner", "sill", "panel", "leaf"]}
    made = []

    def make(name, parts, cut):
        nb = bmesh.new()
        slots = []
        for part in parts:
            faces = groups.get(part, set())
            if not faces: continue
            slot_name = "leaf" if part.startswith("leaf") else part
            if slot_name not in slots: slots.append(slot_name)
            vmap = {}
            for f in faces:
                vs = []
                for v in f.verts:
                    if v not in vmap: vmap[v] = nb.verts.new(v.co)
                    vs.append(vmap[v])
                try:
                    nf = nb.faces.new(vs)
                except ValueError:
                    continue
                nf.material_index = slots.index(slot_name)
                nf.smooth = False
        if cut:   # behind the door's plane: gone
            geom = nb.verts[:] + nb.edges[:] + nb.faces[:]
            bmesh.ops.bisect_plane(nb, geom=geom, plane_co=(0, DOOR_Y, 0), plane_no=(0, 1, 0), clear_outer=True)
        # the museum's axes: the door's plane at z = 0, the recess to +z, y up, the floor at 0
        for v in nb.verts: v.co = mathutils.Vector((v.co.x, v.co.y - DOOR_Y, v.co.z - FLOOR_Z))
        me = bpy.data.meshes.new(name)
        nb.to_mesh(me)
        nb.free()
        for s in slots: me.materials.append(mats[s])
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        made.append(ob)
        lo = [min(v.co[k] for v in me.vertices) for k in range(3)]
        hi = [max(v.co[k] for v in me.vertices) for k in range(3)]
        print("holodeck_door: %-8s %5d faces  x %.3f .. %.3f  depth %.3f .. %.3f  up %.3f .. %.3f" % (name, len(me.polygons), lo[0], hi[0], lo[1], hi[1], lo[2], hi[2]))

    make("housing", ["body", "inner", "sill", "panel"], True)
    make("leaf_l", ["leaf_l"], False)
    make("leaf_r", ["leaf_r"], False)
    for o in list(bpy.data.objects):
        if o not in made: bpy.data.objects.remove(o, do_unlink=True)
    bpy.ops.object.select_all(action="SELECT")
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    # (Blender's -y is the recess's mouth: exported y up, that is +z - towards whoever walks up to it)
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=True, export_yup=True, export_apply=True)
    print("holodeck_door: wrote", OUT)


main()
