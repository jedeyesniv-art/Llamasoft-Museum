# THE LOOK (the overhaul, owner 2026-12-17: "it looks like a 90s videogame and not a real space ... global
# illumination, better materials ... lighting especially is key"): what every room shares.
#   surface(name, ...)   a real surface from Museum\materials\<name> (tools/museum/get_materials.py fetches them: CC0
#                        sets from ambientCG and Poly Haven) - colour, relief, roughness, laid by the METRE over
#                        whatever shape it is on (triplanar: the rooms are boxes made in code, with no UVs of their
#                        own). A plain colour where the museum has not got the set.
#   paint(colour, ...)   a plain painted / plastic / metal surface.
#   environment(...)     the light of the place: global illumination (SDFGI: the rooms are made at run time, so
#                        nothing can be baked), screen-space bounce and shade, the tone curve, by the menu's level.
#   trims: skirting(), frame(), the things that make a box a room.
#   picture(rel)         one of the museum's own pictures (Museum\<rel>), with mipmaps, kept
#   decal(...)           a picture laid over the surfaces under it: paint on a wall, a stain in a carpet
#   tube(...)            a tube along a path: neon, a cable
extends RefCounted
const Paths := preload("res://paths.gd")

static var root := ""               # the repo / release folder (main.gd sets it)
static var _tex := {}
static var _mats := {}


static var no_textures := false     # (tests: --x=notex - none of these loaded: what they hold, measured)
static var no_packed := false       # (tests: --x=nopacked - the pictures as they are, uncompressed, as before)
static var loaded_bytes := 0        # what the surfaces and pictures hold as loaded (the GPU's copy: the same)
static var packed_used := 0         # how many came packed

# THE PACKED TEXTURES (owner 2026-12-21, the Steam Deck: "still a large stutter entering the Neon Void" - its log a
# frame of 3.5 s there, Linux swapping; the museum held 5 GB of textures, every picture as it came, 4 bytes a pixel,
# and the Deck's GPU shares the machine's 16 GB): tools/museum/tex_pack.py compresses them once - the surfaces, the
# pictures, the models' own - into Museum\packed\ (the same path under it, + .dds; a model's pictures <model>.<n>.dds),
# DXT1 / DXT5 (a quarter or an eighth of the size), the normal maps BC5, all with their mipmaps; here each is taken
# from there when it is there. (Godot's exported museum cannot compress: its editor can, so the tool runs that.)
# A PHONE'S (Android): Museum\packed_phone, ETC2 / EAC (.tex: tools/museum/tex_phone.gd), the surfaces and models half as big.
# (tests on a PC: --x=phonetex)
static var phone := OS.get_name() == "Android"
static func packed_of(path: String, suffix := ".dds") -> String:
	if no_packed: return ""
	if phone:
		var top := Paths.at("Museum").trim_suffix("/")
		if not path.begins_with(top + "/"): return ""
		var q := top.path_join("packed_phone") + path.substr(top.length()) + suffix.trim_suffix(".dds") + ".tex"
		return q if FileAccess.file_exists(q) else ""
	var museum := Paths.at("Museum").trim_suffix("/")
	if not path.begins_with(museum + "/"): return ""
	var p := Paths.at("Museum/packed").trim_suffix("/") + path.substr(museum.length()) + suffix
	if not FileAccess.file_exists(p): return ""
	if Paths.exported(): return p   # (a play folder has only this one: tools/museum/ship_pictures.py)
	# (one older than its source - the picture changed since: not used, the source is; tex_pack.py makes it again)
	return p if FileAccess.get_modified_time(p) >= FileAccess.get_modified_time(path) else ""


static func _dds(path: String) -> Image:
	if path.ends_with(".tex"):
		var f := FileAccess.open(path, FileAccess.READ)
		if f == null or f.get_32() != 0x58544D4C: return null
		var w := f.get_32()
		var h := f.get_32()
		var mips := f.get_32() == 1
		var kind := f.get_32()
		return Image.create_from_data(w, h, mips, kind as Image.Format, f.get_buffer(f.get_32()))
	var im := Image.new()
	return im if im.load_dds_from_buffer(FileAccess.get_file_as_bytes(path)) == OK else null


static func _texture(path: String) -> ImageTexture:
	if _tex.has(path): return _tex[path]
	var t: ImageTexture = null
	var packed := packed_of(path) if not no_textures else ""
	if (packed != "" or FileAccess.file_exists(path)) and not no_textures:
		var im := _dds(packed) if packed != "" else null
		if im != null: packed_used += 1
		else:
			im = Image.load_from_file(path)
			if im != null: im.generate_mipmaps()
		if im != null:
			loaded_bytes += im.get_data_size()
			t = ImageTexture.create_from_image(im)
	_tex[path] = t
	return t


# A model (.glb / .gltf) as a scene, its pictures packed where they are (THE PACKED TEXTURES) - every model the
# museum loads comes through here. null if it is missing or broken. (Safe on a worker thread: the arcade's.)
static func glb(path: String) -> Node3D:
	if not FileAccess.file_exists(path): return null
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(path, state) != OK: return null
	var imgs := state.get_images()
	for i in imgs.size():
		var packed := packed_of(path, ".%d.dds" % i)
		if packed == "" or not (imgs[i] is ImageTexture): continue
		var im := _dds(packed)
		if im != null:
			(imgs[i] as ImageTexture).set_image(im)
			packed_used += 1
	var scene := doc.generate_scene(state) as Node3D
	if scene != null and (Paths.phone or "phonelods" in " ".join(OS.get_cmdline_user_args())): _lods(scene)
	return scene


# SIMPLER SHAPES FROM FURTHER OFF, on a phone (2026-12-31: the arcade's clutter was 0.73 M triangles - a rat of 28,000 - and most of its 9 ms
# of the card, whatever the picture's size): Godot makes these when it imports a model, not for one loaded as ours are. Made here, for the
# heavy ones alone; Godot picks by the size on the screen (main.gd: mesh_lod_threshold).
const LOD_FROM := 1500               # triangles
static var lod_ms := 0.0
static func _lods(scene: Node3D) -> void:
	var t0 := Time.get_ticks_usec()
	var done := {}
	for n in scene.find_children("*", "MeshInstance3D", true, false):
		var m := n.mesh as ArrayMesh
		if m == null or n.skin != null or m.get_blend_shape_count() > 0: continue
		if not done.has(m):
			var tris := 0
			for i in m.get_surface_count(): tris += maxi(m.surface_get_array_index_len(i), 0) / 3
			done[m] = m
			if tris >= LOD_FROM:
				var im := ImporterMesh.from_mesh(m)
				im.generate_lods(60.0, 25.0, [])
				var lod := im.get_mesh()
				lod.resource_name = m.resource_name
				done[m] = lod
		if done[m] != m:
			var own := []             # (materials put on the node itself: kept)
			for i in m.get_surface_count(): own.append(n.get_surface_override_material(i))
			n.mesh = done[m]
			for i in own.size(): if own[i] != null: n.set_surface_override_material(i, own[i])
	lod_ms += (Time.get_ticks_usec() - t0) / 1000.0


# A real surface. tint multiplies its colour (the white woodchip paper painted magnolia); metres = how much of
# the world one tile covers; world = laid in the world's own squares (walls and floors: neighbours join up) or the
# object's (anything that moves: a door, a drawer); rough scales its roughness; relief its normal map's depth.
static func surface(name: String, tint := Color(1, 1, 1), metres := 1.0, world := true, rough := 1.0, relief := 1.0) -> StandardMaterial3D:
	var key := "%s|%s|%s|%s|%s|%s" % [name, tint, metres, world, rough, relief]
	if _mats.has(key): return _mats[key]
	var m := StandardMaterial3D.new()
	var dir := Paths.at("Museum/materials/" + name)
	var colour := _texture(dir.path_join("color.jpg"))
	m.albedo_color = tint
	m.roughness = rough
	if colour != null:
		m.albedo_texture = colour
		var normal := _texture(dir.path_join("normal.jpg"))
		if normal != null and relief > 0.0:
			m.normal_enabled = true
			m.normal_texture = normal
			m.normal_scale = relief
		var r := _texture(dir.path_join("rough.jpg"))
		if r != null:
			m.roughness_texture = r
			m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		var ao := _texture(dir.path_join("ao.jpg"))
		if ao != null:
			m.ao_enabled = true
			m.ao_texture = ao
			m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		m.uv1_triplanar = true
		m.uv1_world_triplanar = world
		m.uv1_scale = Vector3.ONE / metres
		m.uv1_triplanar_sharpness = 8.0
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	else:
		m.albedo_color = tint * 0.6   # (no set: a plain colour, about as dark as the surface would be)
	_mats[key] = m
	return m


# Paint, plastic, metal: a plain surface.
# OLD STONE (old_stone.gdshader; the second room's plaza): a surface set laid in the world's squares and aged -
# its height map walked for depth, weathered, mossed, dusted. opts: the shader's numbers (depth, joints, age,
# streaks, moss, dust, dust_colour, room, relief, rough_gain).
static var _slow_noise: ImageTexture

static func slow_noise() -> ImageTexture:
	if _slow_noise != null: return _slow_noise
	var chans: Array[Image] = []
	for k in 3:
		var n := FastNoiseLite.new()
		n.seed = 1984 + k * 17
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.024
		n.fractal_octaves = 5
		chans.append(n.get_seamless_image(256, 256))
	var im := Image.create(256, 256, false, Image.FORMAT_RGB8)
	for y in 256:
		for x in 256:
			im.set_pixel(x, y, Color(chans[0].get_pixel(x, y).r, chans[1].get_pixel(x, y).r, chans[2].get_pixel(x, y).r))
	im.generate_mipmaps()
	_slow_noise = ImageTexture.create_from_image(im)
	return _slow_noise


static func old_stone(name: String, tint := Color(1, 1, 1), metres := 3.0, opts := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://old_stone.gdshader") as Shader
	var dir := Paths.at("Museum/materials/" + name)
	for pair in [["colour_map", "color.jpg"], ["normal_map", "normal.jpg"], ["rough_map", "rough.jpg"], ["ao_map", "ao.jpg"], ["height_map", "height.jpg"]]:
		var t := _texture(dir.path_join(pair[1]))
		if t != null: m.set_shader_parameter(pair[0], t)
	m.set_shader_parameter("noise_map", slow_noise())
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("metres", metres)
	for k in opts: m.set_shader_parameter(k, opts[k])
	if "nodepth" in " ".join(OS.get_cmdline_user_args()): m.set_shader_parameter("depth", 0.0)   # (tests: --x=nodepth - no depth walk, to time it)
	return m


static func paint(colour: Color, rough := 0.6, metal := 0.0) -> StandardMaterial3D:
	var key := "paint|%s|%s|%s" % [colour, rough, metal]
	if _mats.has(key): return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	m.metallic = metal
	_mats[key] = m
	return m


# Something that glows (a bulb, a tube, a window's net curtain): seen bright, and its light bounces (the GI takes it).
static func glow(colour: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0, 0, 0)
	m.emission_enabled = true
	m.emission = colour
	m.emission_energy_multiplier = energy
	return m


# A shape turned on a lathe about +y: `profile` is (radius, height) from the top down.
static func lathe(profile: PackedVector2Array, sides := 16) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := profile.size()
	var nrm: Array[Vector2] = []
	for i in n:
		var t: Vector2 = profile[min(i + 1, n - 1)] - profile[max(i - 1, 0)]
		nrm.append(Vector2(-t.y, t.x).normalized())
	for i in n - 1:
		for k in sides:
			var quad := []
			for c in [[i, k + 1], [i, k], [i + 1, k], [i, k + 1], [i + 1, k], [i + 1, k + 1]]:
				var a: float = TAU * c[1] / sides
				var p: Vector2 = profile[c[0]]
				var m: Vector2 = nrm[c[0]]
				quad.append([Vector3(cos(a) * p.x, p.y, sin(a) * p.x), Vector3(cos(a) * m.x, m.y, sin(a) * m.x)])
			for v in quad:
				st.set_normal(v[1])
				st.add_vertex(v[0])
	return st.commit()


# A BARE LIGHT BULB on its flex (owner 2026-12-26: "replace the lightbulb models with a realistic bulb"): a ceiling
# rose at `at`, the flex, a white bayonet lampholder with its skirt, the brass cap, a pearl 60 W bulb - 6 cm across,
# its middle `drop` under the ceiling: the caller's lamp goes there. None of it casts a shadow (the lamp is inside).
static func bulb(parent: Node3D, at: Vector3, drop: float, colour: Color, energy: float, layers := 1) -> void:
	var c := at - Vector3(0, drop, 0)
	var white := paint(Color(0.86, 0.84, 0.78), 0.45)
	var parts := [
		[PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.036, 0.0), Vector2(0.036, -0.008), Vector2(0.03, -0.016), Vector2(0.0, -0.016)]), at, white],                                                    # the rose
		[PackedVector2Array([Vector2(0.0032, 0.0), Vector2(0.0032, -(drop - 0.12))]), at, white],                                                                                                         # the flex
		[PackedVector2Array([Vector2(0.0, 0.125), Vector2(0.011, 0.125), Vector2(0.017, 0.116), Vector2(0.017, 0.086), Vector2(0.0215, 0.084), Vector2(0.0215, 0.07), Vector2(0.0, 0.07)]), c, white],    # the holder and its skirt
		[PackedVector2Array([Vector2(0.0125, 0.072), Vector2(0.0125, 0.06)]), c, paint(Color(0.72, 0.56, 0.25), 0.35, 1.0)],                                                                              # the cap
	]
	var glass := PackedVector2Array([Vector2(0.0125, 0.062), Vector2(0.0135, 0.05), Vector2(0.017, 0.036), Vector2(0.0225, 0.022), Vector2(0.0275, 0.01), Vector2(0.03, 0.0)])
	for k in range(1, 7): glass.append(Vector2(0.03 * cos(k * PI / 12.0), -0.03 * sin(k * PI / 12.0)))
	var pearl := StandardMaterial3D.new()
	pearl.albedo_color = Color(0.92, 0.9, 0.86)
	pearl.roughness = 0.35
	if energy > 0.0:
		pearl.emission_enabled = true
		pearl.emission = colour.lerp(Color(1, 1, 1), 0.35)
		pearl.emission_energy_multiplier = energy
	parts.append([glass, c, pearl])
	for p in parts:
		var mi := MeshInstance3D.new()
		mi.mesh = lathe(p[0], 8 if p[1] == at else 16)
		mi.material_override = p[2]
		mi.position = p[1]
		mi.layers = layers
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)


# A box by its corners.
static func box(parent: Node3D, a: Vector3, b: Vector3, mat: Material, layers := 1) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = (b - a).abs()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = (a + b) / 2.0
	mi.layers = layers
	parent.add_child(mi)
	return mi


# A run of trim along a wall's foot (skirting) or head (coving / picture rail): from a to b (the wall's line at the
# floor, y the trim's foot), standing `out` proud of the wall on the side `side` (a unit vector across the wall).
static func trim(parent: Node3D, a: Vector3, b: Vector3, side: Vector3, tall: float, out: float, mat: Material, layers := 1) -> MeshInstance3D:
	var lo := Vector3(minf(a.x, b.x), a.y, minf(a.z, b.z))
	var hi := Vector3(maxf(a.x, b.x), a.y + tall, maxf(a.z, b.z))
	if side.x > 0.0: hi.x += out
	elif side.x < 0.0: lo.x -= out
	if side.z > 0.0: hi.z += out
	elif side.z < 0.0: lo.z -= out
	return box(parent, lo, hi, mat, layers)


# A door's frame (architrave) round an opening in a wall along x (along_x) or z: its middle at the floor, the
# opening's width and height, the wall's thickness; the frame stands 15 mm proud on both faces.
# (2026-12-18, owner: "In the Atari ST room, the polygons around the door frame are glitching": the jambs' inner
# faces lay in the wall's reveals and the head's underside in the soffit - two surfaces in one plane, flickering.
# The frame now stands IN 4 mm on the opening, covering the reveal: no shared plane.)
static func frame(parent: Node3D, mid: Vector3, wide: float, tall: float, thick: float, along_x: bool, mat: Material, layers := 1) -> void:
	const W := 0.07
	const IN := 0.004
	var t := thick / 2.0 + 0.015
	for s in [-1.0, 1.0]:
		var c: float = s * (wide / 2.0 + W / 2.0 - IN / 2.0)
		var hw := W / 2.0 + IN / 2.0
		if along_x: box(parent, mid + Vector3(c - hw, 0, -t), mid + Vector3(c + hw, tall + W, t), mat, layers)
		else: box(parent, mid + Vector3(-t, 0, c - hw), mid + Vector3(t, tall + W, c + hw), mat, layers)
	if along_x: box(parent, mid + Vector3(-wide / 2.0 + IN, tall - IN, -t), mid + Vector3(wide / 2.0 - IN, tall + W, t), mat, layers)
	else: box(parent, mid + Vector3(-t, tall - IN, -wide / 2.0 + IN), mid + Vector3(t, tall + W, wide / 2.0 - IN), mat, layers)


# A lamp that throws shadows (with global illumination a lamp without them lights the next room through the wall).
static func spot(parent: Node3D, at: Vector3, aim: Vector3, colour: Color, energy: float, reach: float, angle: float, mask := 0xFFFFF, shadows := true) -> SpotLight3D:
	var s := SpotLight3D.new()
	parent.add_child(s)
	s.position = at
	var up := Vector3.UP if absf((aim - at).normalized().y) < 0.99 else Vector3.RIGHT
	s.look_at_from_position(at, aim, up)
	s.light_color = colour
	s.light_energy = energy
	s.spot_range = reach
	s.spot_angle = angle
	s.spot_angle_attenuation = 0.6
	s.light_cull_mask = mask
	s.shadow_enabled = shadows
	s.shadow_blur = 2.0
	s.shadow_bias = 0.03
	return s


static func omni(parent: Node3D, at: Vector3, colour: Color, energy: float, reach: float, mask := 0xFFFFF, shadows := true) -> OmniLight3D:
	var o := OmniLight3D.new()
	parent.add_child(o)
	o.position = at
	o.light_color = colour
	o.light_energy = energy
	o.omni_range = reach
	o.omni_attenuation = 1.5
	o.light_cull_mask = mask
	o.shadow_enabled = shadows
	o.shadow_blur = 2.0
	o.shadow_bias = 0.03
	return o


# THE LIGHT OF THE PLACE, by the menu's Graphics settings (museum_menu.gd; main.gd apply_graphics):
#   gi   0 off: the ambient colour only; 1 on: global illumination (SDFGI) - light bounces, a lamp on a desk warms
#        the wall, a screen its room; 2 high: a further cascade, and screen-space bounce (SSIL) for the small things
#   ao   screen-space shade in the corners
static var filmic := true           # the tone curve: Filmic (the lightsynths and the signs keep their full colour); --x=agx tries AgX

static func environment(env: Environment, gi: int, ao: bool) -> void:
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC if filmic else Environment.TONE_MAPPER_AGX
	env.tonemap_white = 6.0
	env.sdfgi_enabled = gi >= 1
	env.sdfgi_cascades = 4 if gi >= 2 else 3
	env.sdfgi_min_cell_size = 0.1
	env.sdfgi_use_occlusion = true
	env.sdfgi_read_sky_light = false
	env.sdfgi_bounce_feedback = 0.4
	env.sdfgi_energy = 1.0
	# (the performance pass, 2026-12-18: GI at half resolution and its lights' bounce spread over 4 frames unless
	# "high" - the same picture for about half the cost)
	RenderingServer.gi_set_use_half_resolution(gi < 2)
	RenderingServer.environment_set_sdfgi_frames_to_update_light(RenderingServer.ENV_SDFGI_UPDATE_LIGHT_IN_4_FRAMES if gi < 2 else RenderingServer.ENV_SDFGI_UPDATE_LIGHT_IN_2_FRAMES)
	env.ssil_enabled = gi >= 2
	env.ssil_radius = 3.0
	env.ssao_enabled = ao
	env.ssao_radius = 0.6
	env.ssao_intensity = 2.0
	env.ssao_power = 1.3


# One of the museum's models, by its path under Museum\models (a .glb of ours, or "ph/<id>/<id>.gltf": Poly Haven's,
# tools/museum/get_models.py); null where the museum has not got it. Its meshes on the given layers.
static func model(rel: String, layers := 1) -> Node3D:
	var scene := glb(Paths.at("Museum/models/" + rel))
	if scene == null: return null
	for mi in meshes(scene): mi.layers = layers
	return scene


# A Poly Haven prop set down at a place; null where the museum has not got it.
static func prop(parent: Node3D, id: String, at: Vector3, yaw := 0.0, layers := 1, scale := 1.0) -> Node3D:
	var m := model("ph/%s/%s.gltf" % [id, id], layers)
	if m == null: return null
	parent.add_child(m)
	m.position = at
	m.rotation.y = yaw
	m.scale = Vector3.ONE * scale
	return m


static func meshes(n: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if n is MeshInstance3D: out.append(n)
	for c in n.get_children(): out.append_array(meshes(c))
	return out


# One of the museum's own pictures, by its path under Museum\ (null where it is not there).
static func picture(rel: String) -> ImageTexture:
	return _texture(Paths.at("Museum/" + rel))


# A PLACARD (owner 2026-12-20: the museum's info panels "classic and clean with a hint of retro", the key art's look -
# drawn by tools/museum/plaques.py): Museum\art\plaques\<name>.png hung in parent at `at` (its middle), facing the
# parent's +z turned by `turn`, `width` across (its height by the picture's shape), in a slim dark frame; lit from
# within like a light box (its true colours whatever the room's coloured light). Returns the article for
# main.reader.add - [node, size, materials] - or [] when the picture is not there.
static func placard(parent: Node3D, name: String, at: Vector3, width: float, turn := 0.0) -> Array:
	var tex := picture("art/plaques/%s.png" % name)
	if tex == null: return []
	var size := Vector2(width, width * float(tex.get_height()) / tex.get_width())
	var node := Node3D.new()
	node.position = at
	node.rotation.y = turn
	parent.add_child(node)
	box(node, Vector3(-size.x / 2.0 - 0.035, -size.y / 2.0 - 0.035, -0.06), Vector3(size.x / 2.0 + 0.035, size.y / 2.0 + 0.035, 0.0), paint(Color(0.05, 0.045, 0.04), 0.5))
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = Color(0.2, 0.2, 0.2)   # (a little of the room's light; the rest its own)
	m.roughness = 0.9
	m.emission_enabled = true
	m.emission_texture = tex
	m.emission_energy_multiplier = 0.75
	var quad := QuadMesh.new()
	quad.size = size
	var q := MeshInstance3D.new()
	q.mesh = quad
	q.material_override = m
	q.position.z = 0.004
	node.add_child(q)
	return [node, size, [m]]


# A decal: a picture laid over whatever surfaces lie under it (a painted sign on a wall, a stain in a carpet) - it
# takes the surface's own relief and light. at = its middle, on the surface; normal = out of the surface; right = the
# picture's right as one faces the surface; size = across and tall, in metres; deep = how far in and out of the
# surface it reaches (thin: a thing standing against the wall is not painted too). mask = the layers of the surfaces
# it lies on (give the room's shell a layer of its own and nothing else takes it).
static func decal(parent: Node3D, tex: Texture2D, at: Vector3, normal: Vector3, right: Vector3, size: Vector2, mask := 0xFFFFF, layers := 1, deep := 0.08, tint := Color(1, 1, 1, 1)) -> Decal:
	var d := Decal.new()
	d.texture_albedo = tex
	d.size = Vector3(size.x, deep, size.y)
	var y := normal.normalized()
	var x := (right - y * right.dot(y)).normalized()
	d.basis = Basis(x, y, x.cross(y))
	d.position = at
	d.modulate = tint
	d.cull_mask = mask
	d.layers = layers
	d.upper_fade = 0.01
	d.lower_fade = 0.01
	parent.add_child(d)
	return d


# A tube along a path (neon, a cable, a pipe): round, `sides` round it; ref = a direction the path never runs along
# (a sign's tubes lie in its plane: its normal). Into `st` (several tubes, one mesh), or as a mesh of its own.
static func tube_into(st: SurfaceTool, points: PackedVector3Array, radius: float, sides := 6, ref := Vector3(0, 0, 1)) -> void:
	var n := points.size()
	if n < 2: return
	var rings: Array = []
	for i in n:
		var t: Vector3 = (points[mini(i + 1, n - 1)] - points[maxi(i - 1, 0)]).normalized()
		var a := ref - t * ref.dot(t)
		if a.length() < 0.05: a = t.cross(Vector3.UP)
		if a.length() < 0.05: a = t.cross(Vector3.RIGHT)
		a = a.normalized()
		var b := t.cross(a)
		var ring: Array = []
		for k in sides:
			var ang := TAU * k / sides
			ring.append(a * cos(ang) + b * sin(ang))
		rings.append(ring)
	for i in n - 1:
		for k in sides:
			var k2 := (k + 1) % sides
			for v in [[i, k], [i + 1, k], [i + 1, k2], [i, k], [i + 1, k2], [i, k2]]:
				var nrm: Vector3 = rings[v[0]][v[1]]
				st.set_normal(nrm)
				st.add_vertex(points[v[0]] + nrm * radius)
	for e in [[0, -1.0], [n - 1, 1.0]]:      # (its ends closed)
		var i: int = e[0]
		var t: Vector3 = (points[mini(i + 1, n - 1)] - points[maxi(i - 1, 0)]).normalized() * float(e[1])
		for k in sides:
			var k2 := (k + 1) % sides
			var order := [k2, k] if e[1] > 0.0 else [k, k2]
			st.set_normal(t)
			st.add_vertex(points[i] + t * radius * 0.5)
			for o in order:
				st.set_normal(rings[i][o])
				st.add_vertex(points[i] + (rings[i][o] as Vector3) * radius)


static func tube(parent: Node3D, points: PackedVector3Array, radius: float, mat: Material, layers := 1, sides := 6, ref := Vector3(0, 0, 1)) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	tube_into(st, points, radius, sides, ref)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.layers = layers
	parent.add_child(mi)
	return mi


# A cushion or pillow: soft, fat in the middle, pinched at its seams. size = across (x), thick (y), deep (z);
# its middle at the origin.
static func cushion(size: Vector3, mat: Material, layers := 1) -> MeshInstance3D:
	const N := 20
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for side in [1.0, -1.0]:
		for j in N:
			for i in N:
				var q := []
				for c in [[0, 0], [1, 0], [1, 1], [0, 1]]:
					var u: float = (i + c[0]) / float(N) * 2.0 - 1.0
					var v: float = (j + c[1]) / float(N) * 2.0 - 1.0
					var fat := pow(maxf(0.0, (1.0 - u * u) * (1.0 - v * v)), 0.3)
					var pinch := 1.0 - 0.06 * (1.0 - fat)          # (the corners draw in a little)
					q.append([Vector3(u * size.x / 2.0 * pinch, side * fat * size.y / 2.0, v * size.z / 2.0 * pinch), Vector2(u * 0.5 + 0.5, v * 0.5 + 0.5)])
				var order := [0, 1, 2, 0, 2, 3] if side < 0.0 else [0, 2, 1, 0, 3, 2]
				for k in order:
					st.set_uv(q[k][1])
					st.add_vertex(q[k][0])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.layers = layers
	return mi
