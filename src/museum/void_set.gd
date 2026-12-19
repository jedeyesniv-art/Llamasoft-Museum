# THE VOID'S SCENERY (owner 2026-12-19: "The concept is good here but I think we need to expand everything
# conceptually and literally - make it bigger, more impressive ... more strange and immersive"). room6.gd keeps the
# void's games, its Neon and where one may walk; everything here is scenery.
#   THE COLUMNS   the three handhelds hang in the air on the landing, each in a tall column of soft coloured light
#                 (void_column.gdshader) over a ring in the deck, a panel of dark glass beside it: what the device
#                 was, the games on it ("a tasteful information panel"). A column whose handheld has been taken
#                 burns low. The landing's three boards ("Between the consoles") are panels of the same kind.
#   THE FLAT      the living room is a piece of a flat of 2008 torn out of the world ("a fragment of a reality
#                 floating here in the void"): a laminate floor ragged at its edges, boards of it drifting off, the
#                 slab it was laid on under it; a corner of its wall - a window, a blind, a radiator, posters, fairy
#                 lights; and what a 25 year old leaves about ("messy but not dirty"): game cases round the TV, a
#                 plastic guitar, a pizza box, cans, bottles lined up, magazines, a bookcase of films, a bean bag, a
#                 laptop on the coffee table, a plant. At its edges things have begun to lift off the floor.
#   BEYOND        adrift all round, something from every game the visitor has: its sprite built as a model of
#                 blocks, or its picture as a card; the Tempests' webs in lines (WHAT IS ADRIFT OUT THERE).
# Places: landing() and beyond() are in the museum's own; living() in the living room's (room6.gd THE LIVING ROOM IS
# TURNED) - its things go under room_node. The pictures: tools/museum/void_art.py (all made up: no real covers);
# the props: tools/museum/get_models.py (Poly Haven, CC0). Without them: plain colours, or left out.
# Tests: --x=warp14 (the landing), warp16 / warp20 (the living room); voidlookN (room6.gd: a place and a view);
# nofar (BEYOND left out), fewgames (as if only a third of the games were here), noclutter (the flat bare), nowall (its wall left out), nohum (the 360's fan).
extends Node3D

const Look := preload("res://look.gd")
const Ui := preload("res://ui.gd")
const VIS := 512 | 1024
const LAYER := 16
const COLOURS := [Color(0.45, 1.0, 0.62), Color(0.62, 0.8, 1.0), Color(1.0, 0.62, 0.42)]   # the Pocket PC's, the iPad's, the Vita's
const BEAM_TALL := 16.0
const PANEL := Vector2(0.8, 1.316)   # an information panel's face
const PLANK := 0.19                  # a board's width (the laminate set: ten to a tile of 1.9 m)
# The panels' words: from the collection's own notes (catalogue.cpp, NOTES.md, room6.gd BETWEEN) - to be the owner's.
const DEVICES := [
	{"kicker": "HANDHELD   2002", "title": "Pocket PC",
		"body": "A 240 x 320 colour screen in the pocket. Jeff Minter wrote a thin layer for it, the Llamasoft Virtual Machine, and two games on top. Gridrunner++, on the same framework, was too slow for the device and was finished for the PC alone - here it runs on one anyway, and opens out to Frogacuda's widescreen when played.",
		"games": [["Deflex", "2002"], ["Hover Bovver 2: Grand Theft Flymo", "2002"], ["Gridrunner++", "2002"]]},
	{"kicker": "TABLET   2011 - 2013", "title": "iPad",
		"body": "The Minotaur Project: Llamasoft's games for the iPhone and iPad, nine of them in a little over two years, each made in the manner of an older machine.",
		"games": [["Minotaur Rescue", "2011"], ["Minotron: 2112", "2011"], ["Deflex", "2011"], ["GoatUp", "2011"], ["Caverns of Minos", "2012"],
			["Gridrunner", "2012"], ["Five A Day", "2012"], ["Super Ox Wars", "2012"], ["GoatUp 2", "2013"]]},
	{"kicker": "HANDHELD   2014", "title": "PlayStation Vita",
		"body": "TxK: Llamasoft's tube shooter for the Vita and its OLED screen, February 2014. The music out here in the void is its menu's.",
		"games": [["TxK", "2014"]]},
]
const TAKE := "Look at it and press A: it is yours to carry for the rest of the museum."

var room: Node3D                     # room6.gd
var main: Node
var root := ""
var t := 0.0
var columns: Array = []              # each: [its beams' materials, its ring's material, its lamp, its motes]
var floaters: Array = []             # each: [node, where, turn axis, turns a second, rise, phase]
var live: Node3D                     # the flat's things (under room6.gd's room_node)
var hum: AudioStreamPlayer3D
var lights: Array = []               # the fairy lights' material and lamp


func setup(room_: Node3D) -> void:
	room = room_
	main = room.main
	root = room.root


# ------------------------------------------------------------------------------------------------------ the kit

func _box(parent: Node3D, a: Vector3, b: Vector3, mat: Material) -> MeshInstance3D:
	return Look.box(parent, a, b, mat, VIS)


# A box by its middle, its size, a turn about the upright.
func _block(parent: Node3D, mid: Vector3, size: Vector3, mat: Material, yaw := 0.0) -> MeshInstance3D:
	var mi := Look.box(parent, mid - size / 2.0, mid + size / 2.0, mat, VIS)
	mi.rotation.y = yaw
	return mi


func _cyl(parent: Node3D, at: Vector3, r: float, h: float, mat: Material, r_top := -1.0) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = r if r_top < 0.0 else r_top
	m.bottom_radius = r
	m.height = h
	m.radial_segments = 20
	m.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = at + Vector3(0, h / 2.0, 0)
	mi.layers = VIS
	parent.add_child(mi)
	return mi


func _omni(parent: Node3D, at: Vector3, colour: Color, energy: float, reach: float, shadows := false) -> OmniLight3D:
	var o := Look.omni(parent, at, colour, energy, reach, LAYER | VIS, shadows)
	o.layers = VIS
	return o


# One picture of a sheet of them (cols x rows, i counted along the rows): a material.
var _pieces := {}
func _piece(name: String, cols: int, rows: int, i: int, rough := 0.5) -> StandardMaterial3D:
	var key := "%s|%d" % [name, i]
	if _pieces.has(key): return _pieces[key]
	var m := StandardMaterial3D.new()
	var tex := Look.picture("art/void/%s.png" % name)
	if tex != null:
		m.albedo_texture = tex
		m.uv1_scale = Vector3(1.0 / cols, 1.0 / rows, 1.0)
		m.uv1_offset = Vector3(float(i % cols) / cols, float(i / cols) / rows, 0.0)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	else:
		m.albedo_color = Color.from_hsv(fmod(i * 0.37, 1.0), 0.5, 0.5)
	m.roughness = rough
	_pieces[key] = m
	return m


# A printed sheet lying face up: its middle, its size (across, deep), turned about the upright.
func _flat(parent: Node3D, mat: Material, at: Vector3, size: Vector2, yaw := 0.0) -> MeshInstance3D:
	var p := PlaneMesh.new()
	p.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = p
	mi.material_override = mat
	mi.position = at
	mi.rotation.y = yaw
	mi.layers = VIS
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


# ... and one on a wall: its middle, the way it faces (a turn about the upright: 0 faces +z), its size.
func _hung(parent: Node3D, mat: Material, at: Vector3, yaw: float, size: Vector2) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = mat
	mi.position = at
	mi.rotation.y = yaw
	mi.layers = VIS
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


# A Poly Haven prop standing at a place, made `tall` metres high (0: its own size); null where the museum has not got it.
func _prop(parent: Node3D, id: String, at: Vector3, yaw := 0.0, tall := 0.0) -> Node3D:
	var m := Look.model("ph/%s/%s.gltf" % [id, id], VIS)
	if m == null: return null
	var hold := Node3D.new()
	parent.add_child(hold)
	hold.add_child(m)
	var box: AABB = room._box_of(m)
	var k := 1.0 if tall <= 0.0 or box.size.y <= 0.0 else tall / box.size.y
	m.scale = Vector3.ONE * k
	m.position = -Vector3(box.get_center().x, box.position.y, box.get_center().z) * k
	hold.position = at
	hold.rotation.y = yaw
	return hold


# Something adrift: it turns slowly about an axis of its own and rides up and down.
func _adrift(n: Node3D, seed: int, rise := 0.12, speed := 0.05) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var axis := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
	floaters.append([n, n.position, axis, speed * rng.randf_range(0.6, 1.4), rise, rng.randf() * TAU, n.basis])


# ------------------------------------------------------------------------------------------------- the landing

func landing() -> void:
	var cx: float = room.cx
	var ez: float = room.ez
	var h: float = room.room5.ISLAND / 2.0
	# the deck's own light, low and cool; lines let into the deck toward the columns
	_omni(self, Vector3(cx - 3.0, 3.8, ez), Color(0.55, 0.5, 1.0), 1.5, 12.0)
	_omni(self, Vector3(cx + 2.0, 3.8, ez + 4.5), Color(0.55, 0.5, 1.0), 0.9, 9.0)
	var line := Look.glow(Color(0.3, 0.16, 0.6), 0.9)
	for i in 3:
		var p: Vector3 = room.table_at(i)
		var from := Vector3(room.door_x + 1.2, 0.0, ez)
		var to := Vector3(p.x, 0.0, p.z)
		var dir := (to - from).normalized()
		var len := from.distance_to(to) - 0.95
		var mi := _block(self, from + dir * len / 2.0 + Vector3(0, 0.002, 0), Vector3(0.012, 0.004, len), line, atan2(dir.x, dir.z))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_column(i)
	_boards(cx, ez, h)
	room._on_layers(self)


# A handheld's column: the ring in the deck, the light standing on it, a lamp for the device and the deck, motes
# rising, its panel beside it.
func _column(i: int) -> void:
	var p: Vector3 = room.table_at(i)
	var c: Color = COLOURS[i]
	var foot := Vector3(p.x, 0.0, p.z)
	_cyl(self, foot, 0.82, 0.02, Look.paint(Color(0.03, 0.03, 0.04), 0.25, 0.7))
	var ring_mat := Look.glow(c, 1.6)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.7
	torus.outer_radius = 0.725
	torus.rings = 64
	torus.ring_segments = 6
	ring.mesh = torus
	ring.material_override = ring_mat
	ring.position = foot + Vector3(0, 0.022, 0)
	ring.scale = Vector3(1, 0.3, 1)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	var mats: Array = []
	for b in [[0.6, BEAM_TALL, 0.06, 2.6, 0.04], [0.36, 3.6, 0.06, 1.6, 0.2]]:   # (the column; a brighter heart round the device)
		var m := ShaderMaterial.new()
		m.shader = load("res://void_column.gdshader") as Shader
		m.set_shader_parameter("colour", c)
		m.set_shader_parameter("strength", b[2])
		m.set_shader_parameter("tall", b[1])
		m.set_shader_parameter("soft", b[3])
		m.set_shader_parameter("fade_from", b[4])
		m.set_shader_parameter("drift", Look.slow_noise())
		var cm := CylinderMesh.new()
		cm.top_radius = b[0]
		cm.bottom_radius = b[0]
		cm.height = b[1]
		cm.radial_segments = 48
		cm.rings = 8
		cm.cap_top = false
		cm.cap_bottom = false
		var mi := MeshInstance3D.new()
		mi.mesh = cm
		mi.material_override = m
		mi.position = foot + Vector3(0, float(b[1]) / 2.0 + 0.02, 0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		mats.append([m, float(b[2])])
	# the light it gives: on the deck round it, on the device's edges
	var lamp := _omni(self, p + Vector3(0, 0.9, 0), c, 0.55, 3.6)
	var face_yaw: float = room.hand_yaw(i)   # (and a little white on the device's face, from before it)
	_omni(self, p + Vector3(sin(face_yaw), 0.25, cos(face_yaw)) * 0.75, Color(1.0, 0.97, 0.92), 1.0, 1.7)
	# motes rising in it
	var motes := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.42, 0.1, 0.42)
	pm.direction = Vector3.UP
	pm.spread = 4.0
	pm.gravity = Vector3.ZERO
	pm.initial_velocity_min = 0.1
	pm.initial_velocity_max = 0.22
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	motes.process_material = pm
	var mq := QuadMesh.new()
	mq.size = Vector2(0.014, 0.014)
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mm.albedo_color = c * 0.8
	mq.material = mm
	motes.draw_pass_1 = mq
	motes.amount = 36
	motes.lifetime = 18.0
	motes.preprocess = 18.0
	motes.visibility_aabb = AABB(Vector3(-1, -0.5, -1), Vector3(2, 6, 2))
	motes.position = foot + Vector3(0, 0.15, 0)
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(motes)
	columns.append([mats, ring_mat, lamp, motes])
	room.solid.append(Rect2(p.x - 0.32, p.z - 0.32, 0.64, 0.64))
	# its panel: at the device's side, turned in a little to whoever stands before the column
	var yaw: float = room.hand_yaw(i)
	var face := Vector3(sin(yaw), 0, cos(yaw))
	var right := Vector3(face.z, 0, -face.x)
	var side := -1.0 if i == 0 else 1.0
	var at := foot + right * side * 1.18 + face * 0.1
	var spec: Dictionary = DEVICES[i].duplicate()
	spec["foot"] = TAKE
	_panel(at, yaw - side * 0.32, spec, c)
	room.solid.append(Rect2(at.x - 0.25, at.z - 0.25, 0.5, 0.5))


# The landing's boards along its north edge - the years between the consoles - and the NUON player on its plinth.
func _boards(cx: float, ez: float, h: float) -> void:
	var z := ez - h + 0.9
	var n: int = room.BETWEEN.size()
	for i in n:
		var x := cx + (i - (n - 1) / 2.0) * 2.3 - 1.4
		var words: String = room.BETWEEN[i][0]
		var comma := words.rfind(", ")
		var spec := {"kicker": "BETWEEN THE CONSOLES   " + (words.substr(comma + 2) if comma >= 0 else "2000 - 2014"),
			"title": (words.substr(0, comma) if comma >= 0 else words).capitalize().replace("Nuon", "NUON").replace("Pc", "PC"),
			"body": room.BETWEEN[i][1], "games": [], "foot": ""}
		_panel(Vector3(x, 0, z), 0.0, spec, Color(0.72, 0.6, 1.0))
		room.solid.append(Rect2(x - 0.4, z - 0.2, 0.8, 0.4))
	# the NUON player: a DVD player on a plinth, under a small light of its own
	var at := Vector3(cx - 1.4 - 2.3 * (n - 1) / 2.0 - 1.5, 0, z + 0.1)
	_box(self, at + Vector3(-0.3, 0, -0.3), at + Vector3(0.3, 1.0, 0.3), Look.paint(Color(0.07, 0.07, 0.085), 0.3, 0.6))
	_box(self, at + Vector3(-0.22, 1.0, -0.15), at + Vector3(0.22, 1.07, 0.15), Look.paint(Color(0.03, 0.03, 0.035), 0.3, 0.4))
	_box(self, at + Vector3(0.05, 1.03, 0.15), at + Vector3(0.17, 1.05, 0.152), Look.glow(Color(0.2, 0.6, 1.0), 2.0))
	var l: Label3D = room._label("NUON DVD PLAYER   2000", at + Vector3(0, 0.9, 0.305), 0.0, 20)
	l.font = Ui.weight(550)
	l.modulate = Ui.DIM
	Look.spot(self, at + Vector3(0, 2.6, 0.9), at + Vector3(0, 1.0, 0), Color(1.0, 0.95, 0.9), 2.0, 4.0, 30.0, LAYER | VIS, false).layers = VIS
	room.solid.append(Rect2(at.x - 0.3, at.z - 0.3, 0.6, 0.6))


# AN INFORMATION PANEL: dark glass on two thin posts, a line of the column's colour along its head, its words drawn
# once (a picture made in a viewport of its own, kept with its smaller copies so it reads from across the landing).
# at = its foot's middle on the deck; yaw = the way its face looks (0: +z); spec: kicker, title, body, games, foot.
func _panel(at: Vector3, yaw: float, spec: Dictionary, accent: Color) -> void:
	var hold := Node3D.new()
	hold.position = at
	hold.rotation.y = yaw
	add_child(hold)
	var mid := Vector3(0, 1.22, 0)
	var lean := Basis(Vector3.RIGHT, -0.1)
	var slab := Node3D.new()
	slab.transform = Transform3D(lean, mid)
	hold.add_child(slab)
	var steel := Look.paint(Color(0.1, 0.1, 0.12), 0.3, 0.8)
	_box(slab, Vector3(-PANEL.x / 2.0 - 0.02, -PANEL.y / 2.0 - 0.02, -0.02), Vector3(PANEL.x / 2.0 + 0.02, PANEL.y / 2.0 + 0.02, 0.0), Look.paint(Color(0.012, 0.012, 0.016), 0.12, 0.3))
	_box(slab, Vector3(-PANEL.x / 2.0 - 0.02, PANEL.y / 2.0 + 0.02, -0.02), Vector3(PANEL.x / 2.0 + 0.02, PANEL.y / 2.0 + 0.028, 0.0), Look.glow(accent, 1.4))
	for s in [-1.0, 1.0]:
		_box(hold, Vector3(s * (PANEL.x / 2.0 - 0.06) - 0.012, 0, -0.07), Vector3(s * (PANEL.x / 2.0 - 0.06) + 0.012, mid.y - PANEL.y / 2.0 + 0.1, -0.046), steel)
	_box(hold, Vector3(-PANEL.x / 2.0, 0, -0.14), Vector3(PANEL.x / 2.0, 0.012, 0.06), steel)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0, 0, 0)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var face := _hung(slab, mat, Vector3(0, 0, 0.002), 0.0, PANEL)
	face.layers = VIS
	_words(mat, spec, accent)


# The panel's words, drawn into a picture: 1.3 mm a pixel.
func _words(mat: StandardMaterial3D, spec: Dictionary, accent: Color) -> void:
	var size := Vector2i(620, 1020)
	var vp := SubViewport.new()
	vp.size = size
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var back := ColorRect.new()
	back.color = Color(0.02, 0.02, 0.026)
	back.size = Vector2(size)
	vp.add_child(back)
	var margin := MarginContainer.new()
	margin.size = Vector2(size)
	for side in ["left", "right"]: margin.add_theme_constant_override("margin_" + side, 44)
	margin.add_theme_constant_override("margin_top", 46)
	margin.add_theme_constant_override("margin_bottom", 40)
	vp.add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	margin.add_child(col)
	var text := func(words: String, px: int, weight: int, colour: Color, wrap := false) -> Label:
		var l := Label.new()
		l.text = words
		l.add_theme_font_override("font", Ui.weight(weight))
		l.add_theme_font_size_override("font_size", px)
		l.add_theme_color_override("font_color", colour)
		if wrap:
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.add_theme_constant_override("line_spacing", 7)
		return l
	var gap := func(px: int) -> void:
		var c := Control.new()
		c.custom_minimum_size = Vector2(0, px)
		col.add_child(c)
	col.add_child(text.call(spec.kicker, 19, 600, accent.lerp(Color(1, 1, 1), 0.25)))
	gap.call(10)
	var title: Label = text.call(spec.title, 62 if str(spec.title).length() < 13 else 50, 650, Ui.TEXT, true)
	title.add_theme_constant_override("line_spacing", -4)
	col.add_child(title)
	gap.call(18)
	var rule := ColorRect.new()
	rule.color = accent * 0.8
	rule.custom_minimum_size = Vector2(64, 3)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(rule)
	gap.call(24)
	col.add_child(text.call(spec.body, 24, 430, Color(0.8, 0.81, 0.85), true))
	var games: Array = spec.games
	if not games.is_empty():
		gap.call(30)
		col.add_child(text.call("GAMES" if games.size() > 1 else "GAME", 17, 650, Ui.DIM))
		gap.call(10)
		for g in games:
			var row := HBoxContainer.new()
			var name: Label = text.call(g[0], 25 if games.size() < 6 else 23, 560, Ui.TEXT)
			name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			name.clip_text = true
			row.add_child(name)
			row.add_child(text.call(g[1], 21, 450, Ui.DIM))
			col.add_child(row)
			gap.call(5 if games.size() < 6 else 2)
	if str(spec.foot) != "":
		var spring := Control.new()
		spring.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(spring)
		col.add_child(text.call(spec.foot, 19, 450, Ui.FAINT.lerp(Ui.DIM, 0.6), true))
	_bake(vp, mat)


# The viewport's picture taken once it has been drawn, kept as a texture with its smaller copies; the viewport freed.
func _bake(vp: SubViewport, mat: StandardMaterial3D) -> void:
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	if img != null:
		img.convert(Image.FORMAT_RGB8)
		img.generate_mipmaps()
		mat.albedo_texture = ImageTexture.create_from_image(img)
		mat.albedo_color = Color(0.9, 0.9, 0.9)
	vp.queue_free()


# -------------------------------------------------------------------------------------------------- the flat

func living(room_node: Node3D) -> void:
	live = Node3D.new()
	room_node.add_child(live)
	_floor()
	if not main.tries.has("nowall"): _wall()
	if not main.tries.has("noclutter"): _clutter()
	if not main.tries.has("nohum"): _hum()
	room._on_layers(live)


# The floor: laminate, its boards running to the TV, each row its own length at the ends (ragged); the outer rows in
# pieces; under it the screed and the slab it was laid on, broken off short of the boards' ends.
func _floor() -> void:
	var cx: float = room.cx
	var hx: float = room.ROOM.x / 2.0 + 0.2
	var z0: float = room.c1 - 0.15
	var z1: float = room.s1 + 0.25
	var rng := RandomNumberGenerator.new()
	rng.seed = 2008
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := int(ceil(hx * 2.0 / PLANK))
	var strip := func(xa: float, za: float, zb: float) -> void:
		var q := [Vector3(xa, 0, za), Vector3(xa + PLANK, 0, za), Vector3(xa + PLANK, 0, zb), Vector3(xa, 0, zb)]
		for k in [0, 1, 2, 0, 2, 3]:
			var v: Vector3 = q[k]
			st.set_normal(Vector3.UP)
			st.set_tangent(Plane(0, 0, 1, 1))
			st.set_uv(Vector2(v.z, v.x) / (PLANK * 10.0))   # (the set's boards run along its u: along z here)
			st.add_vertex(v)
	for r in range(-4, rows + 4):
		var xa := cx - hx + r * PLANK
		if r >= 0 and r < rows:
			strip.call(xa, z0 - rng.randf_range(0.0, 0.7) * (0.3 if absf(xa + PLANK / 2.0 - cx) < 1.2 else 1.0), z1 + rng.randf_range(0.0, 0.9))
		else:   # (beyond the room's sides: lengths of board still joined on)
			var z := z0 + rng.randf_range(0.0, 2.0)
			var depth: int = (-r if r < 0 else r - rows + 1)
			while z < z1:
				var len := rng.randf_range(0.6, 2.6) / depth
				if rng.randf() < 0.75 / depth: strip.call(xa, z, minf(z + len, z1))
				z += len + rng.randf_range(0.3, 1.6) * depth
	var mat: StandardMaterial3D = Look.surface("laminate", Color(1, 1, 1), 1.9).duplicate()
	mat.uv1_triplanar = false
	mat.uv1_scale = Vector3.ONE
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	live.add_child(mi)
	# what it lay on: a thin screed, the slab (short of the boards' ends all round), lumps of it still hanging on
	var screed := Look.surface("concrete_smooth", Color(0.75, 0.74, 0.72), 2.0, false)
	var slab := Look.surface("concrete_wall", Color(0.6, 0.6, 0.6), 2.4, false)
	_box(live, Vector3(cx - hx + 0.03, -0.05, z0 + 0.05), Vector3(cx + hx - 0.03, -0.004, z1 - 0.05), screed)
	_box(live, Vector3(cx - hx + 0.25, -0.4, z0 + 0.3), Vector3(cx + hx - 0.2, -0.05, z1 - 0.3), slab)
	for i in 14:
		var along := rng.randf()
		var side := i % 4
		var p := Vector3(cx + lerpf(-hx, hx, along), -0.24, z0 + 0.2) if side == 0 else Vector3(cx + lerpf(-hx, hx, along), -0.24, z1 - 0.2) if side == 1 \
			else Vector3(cx - hx + 0.15, -0.24, lerpf(z0, z1, along)) if side == 2 else Vector3(cx + hx - 0.12, -0.24, lerpf(z0, z1, along))
		var m := _block(live, p, Vector3(rng.randf_range(0.3, 0.9), rng.randf_range(0.18, 0.4), rng.randf_range(0.3, 0.9)), slab, rng.randf() * PI)
		m.rotation.x = rng.randf_range(-0.2, 0.2)
	# the steel that was in it, bent where it tore; a pipe and a cable hanging under
	var rust := Look.paint(Color(0.25, 0.13, 0.08), 0.8, 0.5)
	for i in 9:
		var x := cx + rng.randf_range(-hx + 0.4, hx - 0.4)
		var end := z1 - 0.3 if i % 2 == 0 else z0 + 0.3
		var out := 1.0 if i % 2 == 0 else -1.0
		Look.tube(live, PackedVector3Array([Vector3(x, -0.22, end - out * 0.3), Vector3(x, -0.22, end + out * 0.25),
			Vector3(x + rng.randf_range(-0.15, 0.15), -0.22 - rng.randf_range(0.05, 0.4), end + out * rng.randf_range(0.4, 0.8))]), 0.008, rust, VIS, 5)
	Look.tube(live, PackedVector3Array([Vector3(cx + 1.2, -0.4, z0 + 2.0), Vector3(cx + 1.3, -1.0, z0 + 2.2), Vector3(cx + 1.25, -1.9, z0 + 2.1),
		Vector3(cx + 1.4, -2.5, z0 + 2.4)]), 0.012, Look.paint(Color(0.03, 0.03, 0.03), 0.6), VIS, 6)
	# the rug before the TV, not square to anything
	var rug := _block(live, Vector3(cx + 0.1, 0.008, room.tv_at.z - 2.1), Vector3(3.3, 0.014, 2.5), Look.surface("carpet_08", Color(0.5, 0.2, 0.22), 1.2, false), 0.09)
	rug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# boards that have come away: adrift off the floor's ends and sides, further and further
	var board_mat: StandardMaterial3D = Look.surface("laminate", Color(1, 1, 1), 1.9, false)
	for i in 13:
		var far := 0.5 + i * 0.42
		var a := rng.randf() * TAU
		var edge := Vector3(cx + cos(a) * (hx + far), rng.randf_range(-0.5, 0.9) * (0.3 + far * 0.25), (z0 + z1) / 2.0 + sin(a) * ((z1 - z0) / 2.0 + far))
		var b := _block(live, edge, Vector3(PLANK, 0.008, rng.randf_range(0.5, 1.3)), board_mat, rng.randf() * PI)
		b.rotation.x = rng.randf_range(-0.5, 0.5)
		_adrift(b, 300 + i, 0.1 + far * 0.03, 0.03)


# A corner of the flat's wall: along the room's west side and round behind the TV's left, torn to a ragged line -
# highest at the corner, down to nothing at its ends. Painted plaster inside, block outside; a window (the void in
# it), a blind half down, a radiator under it, the skirting, a socket and a switch, posters, fairy lights.
func _wall() -> void:
	var cx: float = room.cx
	var xw: float = cx - room.ROOM.x / 2.0 - 0.02          # its inner face
	var zc: float = room.s1 + 0.12                       # the corner: the south wall's inner face
	var z_from: float = room.c1 + 4.4
	var paint := Look.surface("plaster_painted", Color(0.93, 0.9, 0.82), 2.0, false, 1.0, 0.6)
	var block := Look.surface("concrete_wall", Color(0.62, 0.58, 0.55), 1.6, false)
	var white := Look.paint(Color(0.86, 0.86, 0.84), 0.35)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var win_z := zc - 3.1                                # the window's middle
	var win := Vector2(1.25, 1.15)                       # its opening, across and tall
	var sill := 0.95
	# the west wall, in slices: each as high as the tear leaves it
	var w := 0.3
	var n := int((zc - z_from) / w)
	for i in n:
		var za := zc - (i + 1) * w
		var from_corner := (i + 0.5) * w
		var tall := 2.5 - maxf(0.0, from_corner - 2.6) * 0.62 + rng.randf_range(-0.14, 0.14) - (0.0 if from_corner < 5.0 else rng.randf_range(0.0, 0.5))
		tall = clampf(tall, 0.12, 2.5)
		var in_window := absf(za + w / 2.0 - win_z) < win.x / 2.0
		for part in ([[0.0, minf(tall, sill)], [sill + win.y, tall]] if in_window else [[0.0, tall]]):
			if part[1] <= part[0]: continue
			_box(live, Vector3(xw - 0.018, part[0], za), Vector3(xw, part[1], za + w), paint)
			_box(live, Vector3(xw - 0.2, part[0], za), Vector3(xw - 0.018, float(part[1]) - rng.randf_range(0.0, 0.07), za + w), block)
	# the south wall, from the corner to short of the TV
	var s_n := 6
	for i in s_n:
		var xa := xw + i * w
		var tall := clampf(2.5 - i * 0.32 + rng.randf_range(-0.12, 0.12), 0.2, 2.5)
		_box(live, Vector3(xa, 0, zc), Vector3(xa + w, tall, zc + 0.018), paint)
		_box(live, Vector3(xa, 0, zc + 0.018), Vector3(xa + w, tall - rng.randf_range(0.0, 0.07), zc + 0.2), block)
	_box(live, Vector3(xw - 0.2, 0, zc), Vector3(xw, 2.5, zc + 0.2), block)   # (the corner's own post)
	# the skirting
	_box(live, Vector3(xw, 0, z_from + 0.6), Vector3(xw + 0.016, 0.1, zc), white)
	_box(live, Vector3(xw, 0, zc - 0.016), Vector3(xw + s_n * w - 0.3, 0.1, zc), white)
	# the window: its frame, a bar across, the blind half down, the sill; the radiator under it
	var fz0 := win_z - win.x / 2.0
	var fz1 := win_z + win.x / 2.0
	for f in [[fz0, sill, fz0 + 0.05, sill + win.y], [fz1 - 0.05, sill, fz1, sill + win.y], [fz0, sill, fz1, sill + 0.05],
			[fz0, sill + win.y - 0.05, fz1, sill + win.y], [win_z - 0.02, sill, win_z + 0.02, sill + win.y]]:
		_box(live, Vector3(xw - 0.12, f[1], f[0]), Vector3(xw - 0.06, f[3], f[2]), white)
	_box(live, Vector3(xw - 0.06, sill - 0.03, fz0 - 0.04), Vector3(xw + 0.09, sill, fz1 + 0.04), white)
	var slat := Look.paint(Color(0.8, 0.79, 0.74), 0.5)
	for i in 14:
		var y := sill + win.y - 0.06 - i * 0.04
		var s := _box(live, Vector3(xw - 0.05, y - 0.002, fz0 + 0.06), Vector3(xw - 0.015, y + 0.002, fz1 - 0.06), slat)
		s.rotation.z = 0.5
	_box(live, Vector3(xw + 0.03, 0.16, win_z - 0.5), Vector3(xw + 0.09, 0.74, win_z + 0.5), white)
	for i in 12: _box(live, Vector3(xw + 0.09, 0.2, win_z - 0.46 + i * 0.08), Vector3(xw + 0.1, 0.7, win_z - 0.43 + i * 0.08), white)
	Look.tube(live, PackedVector3Array([Vector3(xw + 0.06, 0.2, win_z + 0.5), Vector3(xw + 0.06, 0.06, win_z + 0.56), Vector3(xw + 0.06, 0.0, win_z + 0.56)]), 0.009, Look.paint(Color(0.7, 0.45, 0.3), 0.3, 0.9), VIS, 6)
	# a double socket and a light switch
	_box(live, Vector3(xw, 0.28, zc - 0.9), Vector3(xw + 0.012, 0.365, zc - 0.75), white)
	_box(live, Vector3(xw, 1.2, z_from + 2.25), Vector3(xw + 0.012, 1.285, z_from + 2.335), white)
	# the posters and the calendar (the west wall's inner face looks east: +x)
	var east := PI / 2.0
	_hung(live, _piece("posters", 3, 1, 0, 0.8), Vector3(xw + 0.004, 1.55, zc - 1.25), east, Vector2(0.59, 0.84)).rotation.z = 0.012
	_hung(live, _piece("posters", 3, 1, 1, 0.8), Vector3(xw + 0.004, 1.5, win_z - 1.35), east, Vector2(0.5, 0.7)).rotation.z = -0.02
	_hung(live, _piece("calendar", 1, 1, 0, 0.8), Vector3(xw + 0.004, 1.45, win_z - 2.05), east, Vector2(0.3, 0.42))
	_hung(live, _piece("posters", 3, 1, 2, 0.8), Vector3(xw + 0.75, 1.5, zc - 0.004), PI, Vector2(0.59, 0.84)).rotation.z = 0.02
	# fairy lights: a sagging line of small warm bulbs along the wall's head, round the corner
	var bulb := Look.glow(Color(1.0, 0.72, 0.4), 3.0)
	var pts := PackedVector3Array()
	for i in 34:
		var k := i / 33.0
		var sag := 0.12 * absf(sin(k * PI * 4.0))
		var p := Vector3(xw + 0.03, 2.25 - sag - k * 0.5, zc - 0.1 - k * 4.6)
		pts.append(p)
		if i % 2 == 1:
			var b := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.012
			sm.height = 0.024
			sm.radial_segments = 8
			sm.rings = 4
			b.mesh = sm
			b.material_override = bulb
			b.position = p + Vector3(0.008, -0.02, 0)
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			live.add_child(b)
	Look.tube(live, pts, 0.003, Look.paint(Color(0.05, 0.08, 0.05), 0.6), VIS, 4)
	var glow := _omni(live, Vector3(xw + 0.5, 1.9, zc - 2.3), Color(1.0, 0.7, 0.4), 0.45, 4.0)
	lights = [bulb, glow]


# A game's case lying face up (cover i of the sheet): its green plastic, its cover; `open` = how far it is turned.
func _case(parent: Node3D, at: Vector3, yaw: float, i: int, film := false) -> Node3D:
	var hold := Node3D.new()
	hold.position = at
	hold.rotation.y = yaw
	parent.add_child(hold)
	var plastic := Look.paint(Color(0.02, 0.02, 0.022), 0.35) if film else Look.paint(Color(0.36, 0.62, 0.12), 0.25)
	var c := _box(hold, Vector3(-0.0675, 0, -0.095), Vector3(0.0675, 0.014, 0.095), plastic)
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flat(hold, _piece("dvds", 4, 2, i % 8) if film else _piece("cases", 4, 4, i % 16), Vector3(0.002, 0.0146, 0), Vector2(0.129, 0.186))
	return hold


func _can(parent: Node3D, at: Vector3, kind: int, lying := false) -> MeshInstance3D:
	var m: StandardMaterial3D = _piece("cans", 3, 1, kind, 0.3).duplicate()
	m.metallic = 0.6
	m.uv1_scale = Vector3(1.0 / 3.0, 2.0, 1.0)   # (a cylinder's side is the upper half of its picture)
	var slim := kind == 0
	var c := _cyl(parent, at, 0.027 if slim else 0.033, 0.135 if slim else 0.115, m)
	if lying:
		c.rotation = Vector3(PI / 2.0, 0.7, 0)
		c.position.y = at.y + (0.027 if slim else 0.033)
	return c


func _bottle(parent: Node3D, at: Vector3, glass: Material) -> void:
	_cyl(parent, at, 0.03, 0.15, glass)
	_cyl(parent, at + Vector3(0, 0.15, 0), 0.03, 0.04, glass, 0.013)
	_cyl(parent, at + Vector3(0, 0.19, 0), 0.013, 0.05, glass)


# What lies about: nothing dirty, nothing put away.
func _clutter() -> void:
	var cx: float = room.cx
	var tv: Vector3 = room.tv_at
	var chair_z: float = room._spot_z(1)
	var hx: float = room.ROOM.x / 2.0
	var xw := cx - hx - 0.02
	var zc: float = room.s1 + 0.12
	var rng := RandomNumberGenerator.new()
	rng.seed = 360
	# the games: a slew of them before the TV's stand, to the right of the way up to the screen; a few more left of
	# it; a neat stack on the stand that the rest came off
	var n := 0
	for i in 9:
		var p := Vector3(cx + 0.62 + rng.randf_range(0.0, 0.85), 0.016 + (0.0145 if i % 4 == 3 else 0.0), tv.z - 0.62 - rng.randf_range(0.0, 0.95))
		_case(live, p, rng.randf_range(-1.2, 1.2), n)
		n += 1
	for i in 4:
		_case(live, Vector3(cx - 0.7 - rng.randf_range(0.0, 0.5), 0.016, tv.z - 0.7 - rng.randf_range(0.0, 0.6)), rng.randf_range(-1.0, 1.0), n)
		n += 1
	for i in 5:
		_case(live, Vector3(cx - 0.55 + rng.randf_range(-0.01, 0.01), 0.42 + i * 0.0147, room.s1 - 0.25 + rng.randf_range(-0.01, 0.01)), PI / 2.0 + rng.randf_range(-0.12, 0.12), n)
		n += 1
	_case(live, Vector3(cx + 0.05, 0.196, room._spot_z(2) + 0.22), 0.5, 9)   # (the one being played: on the cushion by the pad)
	# films: a stack by the stand's left foot, slipping
	for i in 6: _case(live, Vector3(cx - 1.25 + i * 0.012, i * 0.0152, room.s1 - 0.3 + rng.randf_range(-0.015, 0.015)), rng.randf_range(-0.1, 0.1), i, true)
	# the coffee table, off to the left of the chair's view: a laptop, a pad, cans, a mug, a magazine, a game
	var table_at := Vector3(cx - 1.95, 0, chair_z + 1.25)
	var table_top := 0.42
	var table := _prop(live, "modern_coffee_table_01", table_at, 0.3, table_top)
	if table == null:
		_block(live, table_at + Vector3(0, table_top - 0.025, 0), Vector3(0.9, 0.05, 0.55), Look.paint(Color(0.1, 0.07, 0.05), 0.4), 0.3)
		for s in [Vector2(-0.38, -0.2), Vector2(0.38, -0.2), Vector2(-0.38, 0.2), Vector2(0.38, 0.2)]:
			var leg := Vector3(s.x, 0, s.y).rotated(Vector3.UP, 0.3)
			_block(live, table_at + leg + Vector3(0, (table_top - 0.05) / 2.0, 0), Vector3(0.05, table_top - 0.05, 0.05), Look.paint(Color(0.1, 0.07, 0.05), 0.4), 0.3)
	room.room_solid.append([table_at.x, table_at.z, 0.6])
	var on := func(dx: float, dz: float) -> Vector3: return table_at + Vector3(dx, table_top, dz).rotated(Vector3.UP, 0.3) * Vector3(1, 1, 1)
	if _prop(live, "classic_laptop", on.call(-0.12, 0.0), 2.1, 0.0) == null:
		_block(live, on.call(-0.12, 0.0) + Vector3(0, 0.012, 0), Vector3(0.33, 0.024, 0.23), Look.paint(Color(0.85, 0.85, 0.86), 0.3), 2.1)
	_prop(live, "gamepad", on.call(0.25, -0.12), 0.9, 0.0)
	_can(live, on.call(0.3, 0.12), 0)
	_can(live, on.call(0.22, 0.2), 0)
	_cyl(live, on.call(0.08, 0.2), 0.04, 0.095, Look.paint(Color(0.85, 0.3, 0.15), 0.3))   # (a mug)
	# beside the chair: the pizza's box, a magazine pile, bottles in a row (drunk and stood up tidily), a can on its side
	var box_at := Vector3(cx + 1.05, 0, chair_z + 0.95)
	_block(live, box_at + Vector3(0, 0.022, 0), Vector3(0.33, 0.04, 0.33), Look.paint(Color(0.62, 0.5, 0.36), 0.9), 0.5)
	_flat(live, _piece("pizza", 1, 1, 0, 0.9), box_at + Vector3(0, 0.0425, 0), Vector2(0.325, 0.325), 0.5)
	for i in 4:
		var m := Vector3(cx - 0.98 + rng.randf_range(-0.02, 0.02), 0.014 + i * 0.006, chair_z + 0.85 + rng.randf_range(-0.02, 0.02))
		var yaw := 0.2 + rng.randf_range(-0.25, 0.25)
		_block(live, m, Vector3(0.21, 0.005, 0.28), Look.paint(Color(0.9, 0.9, 0.88), 0.7), yaw)
		_flat(live, _piece("mags", 2, 2, i, 0.55), m + Vector3(0, 0.0031, 0), Vector2(0.21, 0.28), yaw)
	_flat(live, _piece("mags", 2, 2, 3, 0.55), Vector3(cx + 2.05, 0.004, chair_z - 0.2), Vector2(0.21, 0.28), -0.8)
	var brown := Look.paint(Color(0.2, 0.09, 0.02), 0.08, 0.2)
	var green := Look.paint(Color(0.05, 0.22, 0.08), 0.08, 0.2)
	for i in 4: _bottle(live, Vector3(cx + 0.82 + i * 0.075, 0.014, chair_z - 0.42 + i * 0.012), brown if i != 2 else green)
	_can(live, Vector3(cx + 1.5, 0.014, chair_z + 0.3), 1, true)
	_can(live, Vector3(cx - room.TABLE_X + 0.08, room.TABLE_TOP, chair_z + 0.0), 1)       # (on the side table: a cola, a phone, a remote)
	_block(live, Vector3(cx - room.TABLE_X - 0.08, room.TABLE_TOP + 0.008, chair_z + 0.12), Vector3(0.048, 0.016, 0.1), Look.paint(Color(0.07, 0.07, 0.08), 0.3), 0.4)
	_block(live, Vector3(cx - room.TABLE_X - 0.02, room.TABLE_TOP + 0.01, chair_z - 0.1), Vector3(0.045, 0.02, 0.17), Look.paint(Color(0.04, 0.04, 0.04), 0.5), -0.5)
	_can(live, Vector3(cx + 0.55, 0.42, room.s1 - 0.33), 2)                               # (on the TV's stand)
	# a bean bag, right of the rug
	var bag := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	bag.mesh = ball
	bag.material_override = Look.surface("fabric_26", Color(0.75, 0.16, 0.12), 0.6, false)
	bag.scale = Vector3(1.0, 0.52, 1.05)
	bag.position = Vector3(cx + 2.35, 0.25, tv.z - 2.3)
	bag.rotation.y = 0.4
	live.add_child(bag)   # (walked through: owner 2026-12-19)
	# a plant in the corner by the TV's right; boxes never unpacked at the wall's north end
	if _prop(live, "potted_plant_01", Vector3(cx + 3.1, 0, room.s1 - 0.75), 0.6, 1.25) != null: room.room_solid.append([cx + 3.1, room.s1 - 0.75, 0.35])
	if _prop(live, "cardboard_box_01", Vector3(xw + 0.5, 0, room.c1 + 5.3), 0.25, 0.45) != null:
		_prop(live, "cardboard_box_01", Vector3(xw + 0.55, 0.45, room.c1 + 5.35), -0.3, 0.38)
		room.room_solid.append([xw + 0.5, room.c1 + 5.3, 0.45])
	# the bookcase against the west wall by the corner: films, games, books, a router's lights
	var bz := zc - 2.05
	var birch := Look.surface("wood_26", Color(0.95, 0.9, 0.8), 1.0, false, 0.8)
	var bw := 0.8
	var bd := 0.28
	_box(live, Vector3(xw + 0.005, 0, bz - bw / 2.0), Vector3(xw + 0.02, 1.9, bz + bw / 2.0), birch)
	for s in [-1.0, 1.0]: _box(live, Vector3(xw + 0.005, 0, bz + s * bw / 2.0 - 0.009), Vector3(xw + bd, 1.9, bz + s * bw / 2.0 + 0.009), birch)
	for k in 6:
		var y := 0.06 + k * 0.365
		_box(live, Vector3(xw + 0.02, y, bz - bw / 2.0 + 0.009), Vector3(xw + bd, y + 0.018, bz + bw / 2.0 - 0.009), birch)
		if k == 5: break
		var z := bz - bw / 2.0 + 0.02
		while z < bz + bw / 2.0 - 0.05:   # (spines: films black, games green, books anything)
			var kind := 0 if k >= 3 else 1 if k == 2 else 2
			var thick := 0.0145 if kind < 2 else rng.randf_range(0.018, 0.045)
			var tall := 0.19 if kind < 2 else rng.randf_range(0.17, 0.26)
			if rng.randf() < 0.1:
				z += 0.05
				continue
			var colour := Color(0.03, 0.03, 0.035) if kind == 0 else Color(0.36, 0.62, 0.12) if kind == 1 else Color.from_hsv(rng.randf(), rng.randf_range(0.2, 0.7), rng.randf_range(0.25, 0.8))
			if kind == 0 and rng.randf() < 0.5: colour = Color.from_hsv(rng.randf(), 0.5, 0.4)
			_box(live, Vector3(xw + bd - 0.02 - 0.135 - rng.randf_range(0.0, 0.02), y + 0.018, z), Vector3(xw + bd - 0.02 - rng.randf_range(0.0, 0.02), y + 0.018 + tall, z + thick), Look.paint(colour, 0.45))
			z += thick + 0.0015
	_box(live, Vector3(xw + 0.06, 1.903, bz - 0.14), Vector3(xw + 0.22, 1.93, bz + 0.1), Look.paint(Color(0.9, 0.9, 0.9), 0.3))   # (the router on top)
	for i in 4: _box(live, Vector3(xw + 0.221, 1.912, bz - 0.1 + i * 0.03), Vector3(xw + 0.223, 1.918, bz - 0.09 + i * 0.03), Look.glow(Color(0.3, 1.0, 0.4), 3.0))
	room.room_solid.append([xw + 0.15, bz, 0.45])
	# the plastic guitar, leaning in the corner
	_guitar(Vector3(xw + 0.3, 0, zc - 0.42))
	room.room_solid.append([xw + 0.3, zc - 0.5, 0.4])
	# the leads: the TV's and the console's, across the floor to the socket
	var lead := Look.paint(Color(0.03, 0.03, 0.03), 0.6)
	var strip := Vector3(cx - 1.75, 0.02, room.s1 - 0.2)
	_block(live, strip, Vector3(0.3, 0.035, 0.06), Look.paint(Color(0.85, 0.85, 0.83), 0.4), 0.2)
	Look.tube(live, PackedVector3Array([Vector3(cx - 0.5, 0.2, room.s1 - 0.1), Vector3(cx - 0.75, 0.01, room.s1 - 0.08), Vector3(cx - 1.2, 0.006, room.s1 - 0.14),
		strip + Vector3(0.15, 0, 0)]), 0.006, lead, VIS, 5)
	Look.tube(live, PackedVector3Array([Vector3(cx + 0.35, 0.2, room.s1 - 0.08), Vector3(cx + 0.1, 0.01, room.s1 - 0.06), Vector3(cx - 0.9, 0.006, room.s1 - 0.05),
		strip + Vector3(0.15, 0, 0.02)]), 0.006, lead, VIS, 5)
	Look.tube(live, PackedVector3Array([strip + Vector3(-0.15, 0, 0), Vector3(cx - 2.6, 0.006, room.s1 - 0.3), Vector3(xw + 0.05, 0.006, zc - 0.82), Vector3(xw + 0.012, 0.3, zc - 0.82)]), 0.006, lead, VIS, 5)
	# AT THE EDGES, THINGS HAVE BEGUN TO LIFT: a few of the room's own, a hand's breadth to a few metres up
	var east := cx + hx
	for f in [[Vector3(east - 0.3, 0.35, tv.z - 1.2), 3], [Vector3(east + 0.5, 0.9, tv.z - 0.4), 12], [Vector3(east + 1.3, 1.7, tv.z + 0.6), 7],
			[Vector3(cx + 1.9, 2.6, room.s1 + 1.4), 14], [Vector3(east + 2.4, 3.2, tv.z - 2.5), 1]]:
		var c := _case(live, f[0], rng.randf() * TAU, f[1])
		c.rotation.x = rng.randf_range(-0.6, 0.6)
		_adrift(c, 500 + int(f[1]), 0.07, 0.06)
	var can := _can(live, Vector3(east + 0.2, 0.6, chair_z + 1.6), 0)
	_adrift(can, 611, 0.06, 0.08)
	var mag_hold := Node3D.new()
	mag_hold.position = Vector3(east + 0.9, 1.3, chair_z + 0.4)
	live.add_child(mag_hold)
	_flat(mag_hold, _piece("mags", 2, 2, 0, 0.55), Vector3.ZERO, Vector2(0.21, 0.28)).material_override = _two_sided(_piece("mags", 2, 2, 0, 0.55))
	mag_hold.rotation = Vector3(0.5, 0.3, 0.2)
	_adrift(mag_hold, 612, 0.08, 0.07)


func _two_sided(m: StandardMaterial3D) -> StandardMaterial3D:
	var d: StandardMaterial3D = m.duplicate()
	d.cull_mode = BaseMaterial3D.CULL_DISABLED
	return d


# The plastic guitar of the day: a small white body, a black neck, five coloured buttons at its head, a strum bar -
# leaning against the wall on its end.
func _guitar(foot: Vector3) -> void:
	var hold := Node3D.new()
	hold.position = foot
	hold.rotation = Vector3(-0.2, PI - 0.7, 0.0)   # (owner 2026-12-19: its face to the room - it faced the wall; its head leans back into the corner)
	live.add_child(hold)
	var body := Look.paint(Color(0.88, 0.88, 0.86), 0.25)
	var black := Look.paint(Color(0.03, 0.03, 0.035), 0.35)
	var b := _cyl(hold, Vector3(0, 0.02, 0), 0.15, 0.035, body)
	b.rotation.x = PI / 2.0
	b.position = Vector3(0, 0.17, 0)
	b.scale = Vector3(1.0, 1.0, 1.25)
	var b2 := _cyl(hold, Vector3.ZERO, 0.11, 0.035, body)
	b2.rotation.x = PI / 2.0
	b2.position = Vector3(0, 0.36, 0)
	_box(hold, Vector3(-0.024, 0.4, -0.012), Vector3(0.024, 0.86, 0.012), black)
	_box(hold, Vector3(-0.035, 0.86, -0.012), Vector3(0.035, 0.98, 0.012), body)
	for i in 5:
		_box(hold, Vector3(-0.02, 0.74 + i * 0.022, 0.012), Vector3(0.02, 0.757 + i * 0.022, 0.02),
			Look.paint([Color(0.9, 0.5, 0.1), Color(0.15, 0.35, 0.9), Color(0.9, 0.85, 0.1), Color(0.85, 0.1, 0.1), Color(0.15, 0.7, 0.2)][i], 0.3))
	_box(hold, Vector3(-0.035, 0.2, 0.018), Vector3(0.035, 0.215, 0.03), black)


# The console's fan and the room's stillness: a low breath of noise by the TV, heard only in the room.
func _hum() -> void:
	const RATE := 22050
	var n := RATE * 6
	var rng := RandomNumberGenerator.new()
	rng.seed = 360
	var data := PackedByteArray()
	var fade := RATE / 2
	var samples := PackedFloat32Array()
	samples.resize(n)
	var v := 0.0
	var low := 0.0
	for i in n:
		v = clampf(v * 0.99 + rng.randf_range(-1.0, 1.0) * 0.08, -1.0, 1.0)
		low += (v - low) * 0.3
		samples[i] = low * 0.8 + sin(i * TAU * 97.0 / RATE) * 0.05 + sin(i * TAU * 194.0 / RATE) * 0.025
	data.resize((n - fade) * 2)
	for i in n - fade:
		var s := samples[i]
		if i < fade:
			var k := float(i) / fade
			s = s * k + samples[n - fade + i] * (1.0 - k)
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = n - fade
	hum = AudioStreamPlayer3D.new()
	hum.stream = wav
	hum.volume_db = -30.0
	hum.unit_size = 1.5
	hum.max_distance = 9.0
	hum.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	hum.position = Vector3(room.cx + 0.36, 0.5, room.s1 - 0.25)
	live.add_child(hum)


# ----------------------------------------------------------------------------------------------------- beyond

# WHAT IS ADRIFT OUT THERE - a few (ADRIFT) of the games the visitor has, by lot, spread wide. (owner 2026-12-19: "The things floating in the void is fun but they're a little generic.
# How about we make them sprites and 3d models from all the games? Here we have access to the full library - if a user
# doesn't have all the games then they'll not be shown any elements from those games"; they were a street lamp, a
# phone box, a bed ...): one thing for every game the visitor has, made from the game's own sprite (the launcher's
# mosaic picture, art/panels/icons/<tile>.png):
#   a small sprite (up to SPRITE_MAX pixels) is built as a MODEL - every pixel a block of its colour, two deep, its
#     sides shaded - and tumbles slowly;
#   a larger picture (the iOS games' icons, the later games' art) is a card with two faces, turning;
#   the Tempests add their webs, drawn in lines as the games draw them - a tube to fly down, turning.
# WHICH GAMES: the launcher says (llamasoft.exe --list-tiles: each tile and whether it can be played here); a tile
# that cannot is left out. No launcher to ask (a bare checkout): every sprite there is.
# Scattered all round the walks, never within NEAR of them at walking height nor inside the Tower, larger the
# further off. --x=fewgames: as if only every third game were here (tests).
const SPRITE_MAX := 64
const NEAR := 5.0
const ADRIFT := 14                    # how many games' things at most
const WEBS := {"t2k": [0, Color(0.25, 0.45, 1.0)], "t2500": [3, Color(1.0, 0.3, 0.75)], "t3k": [1, Color(0.3, 1.0, 0.55)],
	"txk": [2, Color(1.0, 0.85, 0.2)], "t4k": [4, Color(0.3, 0.95, 1.0)]}
var games_shown := 0
var games_left_out := 0
var _block_mat: StandardMaterial3D


# The tiles that can be played here: id -> true. Empty: nobody to ask (everything is shown).
func _owned() -> Dictionary:
	var out := {}
	var exe := ""
	for e in ["build/llamasoft.exe", "llamasoft.exe"]:
		if FileAccess.file_exists(root.path_join(e)):
			exe = root.path_join(e)
			break
	if exe == "": return out
	var ud := str(main.userdata)
	if ud == "" or ud.is_relative_path(): ud = OS.get_user_data_dir()   # (never beside the scripts)
	var file: String = ud.path_join("tiles.txt")
	if FileAccess.file_exists(file): DirAccess.remove_absolute(file)
	OS.execute(exe, PackedStringArray(["--list-tiles=" + file]))
	var f := FileAccess.open(file, FileAccess.READ)
	if f == null: return out
	var n := 0
	while not f.eof_reached():
		var cols := f.get_line().split("\t")
		if cols.size() < 2 or cols[0] == "": continue
		var status := cols[4].strip_edges() if cols.size() > 4 else ""
		# (ready, or only our helper to set up: the visitor has the game)
		if status == "" or status.begins_with("helper missing") or status.begins_with("setup needed"):
			if not main.tries.has("fewgames") or n % 3 == 0: out[cols[0]] = true
		n += 1
	out["?"] = true   # (asked: an empty answer means none, not "nobody to ask")
	return out


func beyond() -> void:
	if main.tries.has("nofar"): return
	var owned := _owned()
	var ids: Array[String] = []
	var dir := DirAccess.open(root.path_join("art/panels/icons"))
	if dir != null:
		for f in dir.get_files():
			if f.get_extension().to_lower() == "png": ids.append(f.get_basename())
	ids.sort()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1982
	if main.quit_after < 0: rng.randomize()   # (a visit: others each time; a test: the same)
	var have: Array[String] = []
	for id in ids:
		if not owned.is_empty() and not owned.has(id): games_left_out += 1
		else: have.append(id)
	# (A FEW, SPREAD OUT - owner 2026-12-19, of one for every game: "far too many icons in the void, let's reduce
	# this by around 80% and spread them out more": ADRIFT of them at most, drawn by lot from the games here; at
	# most one of the Tempests' webs)
	for i in range(have.size() - 1, 0, -1):
		var k := rng.randi_range(0, i)
		var t := have[i]
		have[i] = have[k]
		have[k] = t
	var things: Array = []
	var web := false
	for id in have:
		if games_shown >= ADRIFT: break
		var n := _game_thing(id)
		if n == null: continue
		games_shown += 1
		things.append(n)
		if WEBS.has(id) and not web:
			web = true
			things.append(_web(int(WEBS[id][0]), WEBS[id][1]))
	# their places: of 80 clear of the walks and the Tower, each takes the one furthest from those placed before
	for i in things.size():
		var n: Node3D = things[i]
		var at := Vector3.ZERO
		var far := 0.0
		var best := -1.0
		var found := 0
		for attempt in 2000:
			if found >= 80: break
			var c := Vector3(rng.randf_range(room.door_x - 6.0, room.shore_x + 4.0), rng.randf_range(-8.0, 12.0), rng.randf_range(room.ez - 30.0, room.s1 + 30.0))
			var cf := _walk_distance(c)
			var drum := Vector2(c.x - (room.shore_x + 9.0), c.z - room.side_z).length()
			if drum < 12.5 or cf > 30.0: continue
			if cf < NEAR + 2.0 or (cf < NEAR + 6.0 and absf(c.y - 1.0) < 2.5): continue
			if c.x < room.door_x + 1.0 and absf(c.z - room.ez) < 6.0: continue   # (not before the tunnel's door)
			found += 1
			var apart := 1000.0
			for f in floaters: apart = minf(apart, (f[1] as Vector3).distance_to(c))
			if apart > best:
				best = apart
				at = c
				far = cf
		var is_web: bool = n.has_meta("web")
		var size := clampf(lerpf(1.1, 4.2, (far - NEAR) / 26.0), 1.1, 4.2) * (1.6 if is_web else 1.0) * rng.randf_range(0.8, 1.2)
		n.position = at
		n.scale = Vector3.ONE * size
		n.rotation = Vector3(rng.randf_range(-0.25, 0.25), rng.randf() * TAU, rng.randf_range(-0.25, 0.25))
		add_child(n)
		var axis := Vector3(rng.randf_range(-0.3, 0.3), 1.0, rng.randf_range(-0.3, 0.3)).normalized()
		if n.has_meta("model") or is_web: axis = Vector3(rng.randf_range(-1, 1), rng.randf_range(0.4, 1.0), rng.randf_range(-1, 1)).normalized()
		floaters.append([n, at, axis, rng.randf_range(0.012, 0.03) * (1.0 if rng.randf() < 0.5 else -1.0), 0.25 + size * 0.08, rng.randf() * TAU, n.basis])
	room._on_layers(self)
	print("void: %d games' things adrift of %d here, %d left out (not here)%s" % [games_shown, have.size(), games_left_out, "" if not owned.is_empty() else "  (no launcher to ask: all shown)"])


# How far a place is (across the ground) from where one can walk out here: the landing, the catwalk, the living room,
# the bridge.
func _walk_distance(p: Vector3) -> float:
	var q := Vector2(p.x, p.z)
	var h: float = room.room5.ISLAND / 2.0
	var d := Vector2(maxf(0.0, absf(p.x - room.cx) - h), maxf(0.0, absf(p.z - room.ez) - h)).length()
	var seg := func(a: Vector2, b: Vector2) -> float:
		var t := clampf((q - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		return q.distance_to(a + (b - a) * t)
	d = minf(d, seg.call(Vector2(room.cx, room.c0), Vector2(room.cx, room.c1)))
	d = minf(d, seg.call(Vector2(room.east_x, room.side_z), Vector2(room.shore_x, room.side_z)))
	var mid: Vector3 = room.room_world(Vector3(room.cx, 0, (room.c1 + room.s1) / 2.0))
	d = minf(d, maxf(0.0, q.distance_to(Vector2(mid.x, mid.z)) - 7.0))
	return d


# A game's thing, a metre across: its sprite as a model of blocks, or its picture as a card.
func _game_thing(id: String) -> Node3D:
	var file := root.path_join("art/panels/icons/%s.png" % id)
	var img := Image.load_from_file(file)
	if img == null: return null
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	var hold := Node3D.new()
	hold.name = id
	var mi := MeshInstance3D.new()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hold.add_child(mi)
	if maxi(w, h) <= SPRITE_MAX:
		var mesh := _blocks(img)
		if mesh == null: return null
		mi.mesh = mesh
		if _block_mat == null:
			_block_mat = StandardMaterial3D.new()
			_block_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_block_mat.vertex_color_use_as_albedo = true
			_block_mat.vertex_color_is_srgb = true
			_block_mat.albedo_color = Color(0.9, 0.9, 0.9)
		mi.material_override = _block_mat
		hold.set_meta("model", true)
		return hold
	# a card: the picture on both faces, a hand's breadth apart
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.albedo_color = Color(0.8, 0.8, 0.8)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC if maxi(w, h) > 128 else BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	var k := 1.0 / maxi(w, h)
	var q := QuadMesh.new()
	q.size = Vector2(w, h) * k
	mi.mesh = q
	mi.material_override = m
	mi.position.z = 0.02
	var back := MeshInstance3D.new()
	back.mesh = q
	back.material_override = m
	back.rotation.y = PI
	back.position.z = -0.02
	back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hold.add_child(back)
	return hold


# A sprite as a model: every pixel that is not clear a block of its colour, the whole a metre across its longer
# side and two pixels deep; only the faces that show are made (the front, the back, the sides at its outline),
# the sides darker.
func _blocks(img: Image) -> ArrayMesh:
	var w := img.get_width()
	var h := img.get_height()
	var u := 1.0 / maxi(w, h)
	var d := u
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var solid := func(x: int, y: int) -> bool:
		return x >= 0 and y >= 0 and x < w and y < h and img.get_pixel(x, y).a > 0.5
	var quad := func(a: Vector3, b: Vector3, c: Vector3, e: Vector3, colour: Color, nm: Vector3) -> void:
		for v in [a, b, c, a, c, e]:
			st.set_normal(nm)
			st.set_color(colour)
			st.add_vertex(v)
	var any := false
	for y in h:
		for x in w:
			if not solid.call(x, y): continue
			any = true
			var c := img.get_pixel(x, y)
			c.a = 1.0
			var x0 := (x - w / 2.0) * u
			var x1 := x0 + u
			var y1 := (h / 2.0 - y) * u
			var y0 := y1 - u
			quad.call(Vector3(x0, y1, d), Vector3(x0, y0, d), Vector3(x1, y0, d), Vector3(x1, y1, d), c, Vector3.BACK)
			quad.call(Vector3(x1, y1, -d), Vector3(x1, y0, -d), Vector3(x0, y0, -d), Vector3(x0, y1, -d), c, Vector3.FORWARD)
			var side := c.darkened(0.45)
			var top := c.darkened(0.2)
			if not solid.call(x - 1, y): quad.call(Vector3(x0, y1, -d), Vector3(x0, y0, -d), Vector3(x0, y0, d), Vector3(x0, y1, d), side, Vector3.LEFT)
			if not solid.call(x + 1, y): quad.call(Vector3(x1, y1, d), Vector3(x1, y0, d), Vector3(x1, y0, -d), Vector3(x1, y1, -d), side, Vector3.RIGHT)
			if not solid.call(x, y - 1): quad.call(Vector3(x0, y1, -d), Vector3(x0, y1, d), Vector3(x1, y1, d), Vector3(x1, y1, -d), top, Vector3.UP)
			if not solid.call(x, y + 1): quad.call(Vector3(x0, y0, d), Vector3(x0, y0, -d), Vector3(x1, y0, -d), Vector3(x1, y0, d), side.darkened(0.3), Vector3.DOWN)
	if not any: return null
	return st.commit()


# A Tempest's web in lines: a shape near, the same shape small and far, a line from each corner to its fellow -
# a tube to fly down (0 a circle, 1 a square, 2 a V, 3 a cross, 4 a triangle).
func _web(shape: int, colour: Color) -> Node3D:
	var pts := PackedVector2Array()
	match shape:
		0:
			for i in 16: pts.append(Vector2(cos(i * TAU / 16.0), sin(i * TAU / 16.0)) * 0.5)
		1:
			for i in 16:
				var k := i % 4 / 4.0
				var corners := [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]
				pts.append((corners[i / 4] as Vector2).lerp(corners[(i / 4 + 1) % 4], k))
		2:
			for i in 15: pts.append(Vector2((i - 7) / 14.0, absf(i - 7) / 7.0 * 0.6 - 0.3))
		3:
			for v in [Vector2(-1, -3), Vector2(1, -3), Vector2(1, -1), Vector2(3, -1), Vector2(3, 1), Vector2(1, 1), Vector2(1, 3), Vector2(-1, 3),
					Vector2(-1, 1), Vector2(-3, 1), Vector2(-3, -1), Vector2(-1, -1)]: pts.append(v / 6.0)
		_:
			for i in 15:
				var corners := [Vector2(0, 0.55), Vector2(0.5, -0.35), Vector2(-0.5, -0.35)]
				pts.append((corners[i / 5] as Vector2).lerp(corners[(i / 5 + 1) % 3], (i % 5) / 5.0))
	var closed := shape != 2
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := pts.size()
	var near := func(i: int) -> Vector3: return Vector3(pts[i].x, pts[i].y, 0.6)
	var far := func(i: int) -> Vector3: return Vector3(pts[i].x * 0.22, pts[i].y * 0.22, -1.0)
	for i in n:
		_line(st, near.call(i), far.call(i), 0.006)
		if i + 1 < n or closed:
			_line(st, near.call(i), near.call((i + 1) % n), 0.008)
			_line(st, far.call(i), far.call((i + 1) % n), 0.004)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = colour
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hold := Node3D.new()
	hold.add_child(mi)
	hold.set_meta("web", true)
	return hold


# A line as a thin bar of three sides, from a to b.
func _line(st: SurfaceTool, a: Vector3, b: Vector3, r: float) -> void:
	var along := (b - a).normalized()
	var ref := Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT
	var s := along.cross(ref).normalized()
	var t := along.cross(s)
	var ring: Array[Vector3] = []
	for k in 3: ring.append((s * cos(k * TAU / 3.0) + t * sin(k * TAU / 3.0)) * r)
	for k in 3:
		var p := ring[k]
		var q := ring[(k + 1) % 3]
		for v in [a + p, a + q, b + q, a + p, b + q, b + p]:
			st.set_normal((p + q).normalized())
			st.add_vertex(v)


# ----------------------------------------------------------------------------------------------- each frame

func update(delta: float, _p: Vector3, near: bool) -> void:
	if not near: return
	t += delta
	# the columns: one whose handheld is gone burns low
	var there := [main.pocketpc != null and main.pocketpc.on_table(), main.ipad_carry != null and main.ipad_carry.on_table(),
		main.vita != null and not main.vita.held and not main.vita.stowed]
	for i in columns.size():
		var c: Array = columns[i]
		var lamp: OmniLight3D = c[2]
		var want := 1.0 if there[i] else 0.3
		var k := move_toward(lamp.light_energy / 0.55, want, delta * 0.6)
		lamp.light_energy = 0.55 * k
		for m in c[0]: (m[0] as ShaderMaterial).set_shader_parameter("strength", float(m[1]) * k * (0.92 + 0.08 * sin(t * 0.7 + i * 2.0)))
		(c[1] as StandardMaterial3D).emission_energy_multiplier = 1.6 * k
	# what is adrift
	for f in floaters:
		var n: Node3D = f[0]
		var a: float = t * float(f[3]) * TAU + float(f[5])
		n.basis = Basis(f[2] as Vector3, a) * (f[6] as Basis)
		n.position = (f[1] as Vector3) + Vector3(0, sin(t * 0.21 + float(f[5])) * float(f[4]), 0)
	if hum != null and not hum.playing and room.visible: hum.play()
