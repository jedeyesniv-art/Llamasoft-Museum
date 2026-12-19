"""Cloth that hangs as cloth does: a sheet dropped over boxes or a model in Blender's cloth simulation, kept as a
museum model. RUN BY BLENDER:

    blender --background --python tools/museum/cloth.py -- OUT.glb --sheet W L [--at X Y] [--drop 0.05]
        [--boxes "x0,y0,z0,x1,y1,z1;..."] [--over MODEL.glb [--over-scale S | --over-height H] [--over-turn DEG]]
        [--floor Z] [--pin u0,v0] [--thick 0.0] [--cells 0.02] [--frames 90] [--stiff 5] [--bend 0.5] [--mass 0.3]
        [--turn DEG] [--preview F.png]

  --sheet W L     the sheet, metres: W along x, L along -y, its first corner (u = 0, v = 0) at --at (default 0 0)
                  - so in the museum (glTF: y up) u runs along +x and v along +z from the model's origin
  --boxes         what it falls on (Blender's axes: z up; the sheet starts --drop over the first one's top); --over: a model to fall on (its foot on z = 0)
                  --over-height H: the model scaled to stand H high (the arcade's cabinets: arcade.gd MODELS' heights);
                  --over-turn: turned about the upright (the cabinet's front to -y: the museum's +z)
  --turn DEG      the sheet itself turned about its middle before it falls (thrown on askew)
  --preview F     a picture of the cloth on what it fell on (to judge it without the museum)
  --floor Z       the floor's height (default: none)
  --pin           edges held where they start (u0 u1 v0 v1): a tucked-in side, a sheet tacked to a wall
  --thick         a duvet's thickness (0: a sheet, one skin - draw it two-sided)
The sheet's UVs are its own 0..1 (u across W, v along L), so a picture made for the flat sheet lies right on it.
(the bedroom's duvet and the arcade's dust sheets: src/museum/room3.gd, arcade.gd say the numbers they use)
"""
import math, sys
import bpy, bmesh, mathutils


def arg(name, n=1, default=None):
    a = sys.argv[sys.argv.index("--") + 1:]
    if name not in a: return default
    i = a.index(name)
    return a[i + 1] if n == 1 else a[i + 1:i + 1 + n]


def main():
    out = sys.argv[sys.argv.index("--") + 1]
    W, L = [float(v) for v in arg("--sheet", 2)]
    at = [float(v) for v in arg("--at", 2, ["0", "0"])]
    drop = float(arg("--drop", 1, "0.05"))
    cells = float(arg("--cells", 1, "0.02"))
    frames = int(arg("--frames", 1, "90"))
    thick = float(arg("--thick", 1, "0"))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    top = 0.0
    colliders = []
    for b in (arg("--boxes", 1, "") or "").split(";"):
        if not b.strip(): continue
        x0, y0, z0, x1, y1, z1 = [float(v) for v in b.split(",")]
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2))
        o = bpy.context.object
        o.scale = (abs(x1 - x0), abs(y1 - y0), abs(z1 - z0))
        colliders.append(o)
        if len(colliders) == 1: top = max(z0, z1)      # (the sheet starts over the FIRST box: the others may be walls)
    over = arg("--over")
    if over:
        bpy.ops.import_scene.gltf(filepath=over)
        meshes = [o for o in bpy.context.selected_objects if o.type == "MESH"]
        bpy.context.view_layer.objects.active = meshes[0]
        for o in meshes: o.select_set(True)
        if len(meshes) > 1: bpy.ops.object.join()
        o = bpy.context.object
        bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)   # (the import's own turn and scale: into the mesh)
        s = float(arg("--over-scale", 1, "1"))
        tall = arg("--over-height")
        if tall is not None:      # (stood this high)
            zs0 = [v.co.z for v in o.data.vertices]
            s = float(tall) / (max(zs0) - min(zs0))
        o.scale = (s, s, s)
        o.rotation_euler = (0, 0, math.radians(float(arg("--over-turn", 1, "0"))))
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        zs = [v.co.z for v in o.data.vertices]
        xs = [v.co.x for v in o.data.vertices]
        ys = [v.co.y for v in o.data.vertices]
        o.location = (-(min(xs) + max(xs)) / 2, -(min(ys) + max(ys)) / 2, -min(zs))
        bpy.ops.object.transform_apply(location=True)
        top = max(top, max(zs) - min(zs))
        print("over: %.3f x %.3f x %.3f m" % (max(xs) - min(xs), max(ys) - min(ys), max(zs) - min(zs)))
        colliders.append(o)
    floor = arg("--floor")
    if floor is not None:
        bpy.ops.mesh.primitive_plane_add(size=30.0, location=(0, 0, float(floor)))
        colliders.append(bpy.context.object)
    for o in colliders:
        m = o.modifiers.new("collide", "COLLISION")
        o.collision.thickness_outer = 0.012
        o.collision.thickness_inner = 0.05
        o.collision.cloth_friction = 12.0
    # the sheet: a grid, its UVs its own 0..1
    nx = max(2, int(round(W / cells)))
    ny = max(2, int(round(L / cells)))
    mesh = bpy.data.meshes.new("sheet")
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    spin = math.radians(float(arg("--turn", 1, "0")))
    mid = (at[0] + W / 2, at[1] - L / 2)
    def place(i, j):
        x, y = at[0] + W * i / nx - mid[0], at[1] - L * j / ny - mid[1]
        return (mid[0] + x * math.cos(spin) - y * math.sin(spin), mid[1] + x * math.sin(spin) + y * math.cos(spin), top + drop)
    grid = [[bm.verts.new(place(i, j)) for i in range(nx + 1)] for j in range(ny + 1)]
    for j in range(ny):
        for i in range(nx):
            f = bm.faces.new((grid[j][i], grid[j + 1][i], grid[j + 1][i + 1], grid[j][i + 1]))
            for loop, (a, b) in zip(f.loops, ((i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j))):
                loop[uv].uv = (a / nx, 1.0 - b / ny)      # (glTF flips v: the museum sees v = j / ny)
            f.smooth = True
    bm.to_mesh(mesh)
    bm.free()
    sheet = bpy.data.objects.new("sheet", mesh)
    scene.collection.objects.link(sheet)
    pins = (arg("--pin", 1, "") or "").split(",")
    held = [j * (nx + 1) + i for j in range(ny + 1) for i in range(nx + 1)
            if ("u0" in pins and i == 0) or ("u1" in pins and i == nx) or ("v0" in pins and j == 0) or ("v1" in pins and j == ny)]
    if held:
        vg = sheet.vertex_groups.new(name="pin")
        vg.add(held, 1.0, "REPLACE")
    bpy.context.view_layer.objects.active = sheet
    c = sheet.modifiers.new("cloth", "CLOTH")
    s = c.settings
    s.quality = 8
    s.mass = float(arg("--mass", 1, "0.3"))
    stiff = float(arg("--stiff", 1, "5"))
    s.tension_stiffness = stiff
    s.compression_stiffness = stiff
    s.shear_stiffness = stiff
    s.bending_stiffness = float(arg("--bend", 1, "0.5"))
    s.tension_damping = 5
    s.compression_damping = 5
    s.air_damping = 2
    if held: s.vertex_group_mass = "pin"
    c.collision_settings.collision_quality = 4
    c.collision_settings.distance_min = 0.012
    c.collision_settings.use_self_collision = True
    c.collision_settings.self_distance_min = 0.008
    c.point_cache.frame_start = 1
    c.point_cache.frame_end = frames
    scene.frame_start = 1
    scene.frame_end = frames
    for f in range(1, frames + 1): scene.frame_set(f)
    deps = bpy.context.evaluated_depsgraph_get()
    done = bpy.data.meshes.new_from_object(sheet.evaluated_get(deps))
    final = bpy.data.objects.new("cloth", done)
    scene.collection.objects.link(final)
    preview = arg("--preview")
    if preview:   # (the cloth on what it fell on, from the front and one side)
        for p in done.polygons: p.use_smooth = True
        cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
        scene.collection.objects.link(cam)
        cam.location = (2.6, -3.4, 1.9)
        cam.rotation_euler = (math.radians(76), 0, math.radians(37))
        cam.data.lens = 48
        scene.camera = cam
        sheet.hide_render = True
        scene.render.engine = "BLENDER_WORKBENCH"
        scene.display.shading.light = "STUDIO"
        scene.display.shading.color_type = "OBJECT"
        scene.display.shading.show_cavity = True
        final.color = (0.8, 0.76, 0.66, 1)
        for o in colliders: o.color = (0.25, 0.3, 0.45, 1)
        scene.render.resolution_x = 900
        scene.render.resolution_y = 900
        scene.render.filepath = preview
        try: bpy.ops.render.render(write_still=True)
        except Exception as e: print("preview: no picture -", e)
    for o in colliders + [sheet]: bpy.data.objects.remove(o, do_unlink=True)
    bpy.context.view_layer.objects.active = final
    final.select_set(True)
    if thick > 0.0:
        m = final.modifiers.new("thick", "SOLIDIFY")
        m.thickness = thick
        m.offset = 1.0
        bpy.ops.object.modifier_apply(modifier="thick")
    m = final.modifiers.new("smooth", "CORRECTIVE_SMOOTH")
    m.iterations = 4
    bpy.ops.object.modifier_apply(modifier="smooth")
    for p in final.data.polygons: p.use_smooth = True
    zs = [v.co.z for v in final.data.vertices]
    print("cloth: %d faces, z %.3f .. %.3f" % (len(final.data.polygons), min(zs), max(zs)))
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", use_selection=True, export_materials="NONE", export_apply=True)


main()
