# NEON AS A CLOUD (2026-12-16, a spike): Neon's geometry in the room. neon.exe --neon_cloud sends, with each
# picture, that frame's draw list (src/lightsynth/neon/src/neon_cloud.h): every strip, sprite and solid Neon drew,
# where it stands before Neon's eye, its texture and colours - without the flat "feedback" quads that smear a layer's
# last picture into its next. Here a frame is a mesh, drawn as light; the last HISTORY frames are kept and take the
# feedback's place: older = dimmer (by how much of its layer Neon keeps each frame) and nearer or further (by how
# much Neon grows or shrinks it). Neon's eye is `seat` metres in front of this node, looking at it; the visitor's
# own eye is wherever they walk - inside it.
#
#   var cloud := NeonCloud.new();  add_child(cloud);  cloud.picture = exhibit.picture
#   exhibit.keep_states = true;  each frame:  for s in exhibit.states: cloud.feed(s);  exhibit.states.clear()
extends Node3D

const HISTORY := 24

var seat := 9.0
var unit := 0.018                   # metres for one of Neon's units: its flat things (500 away) at the node
var squash := 0.0
var stretch := 1.0
var grow_gain := 1.0
var trail := 1.0
var brightness := 1.0               # over the exposure below
# THE EXPOSURE (the wash-out's cure): Neon adds its light on 8-bit layers, which stop at white; here it adds without
# end. Each frame says how much light it is (neon_cloud.cpp: screens covered x brightness) and the cloud's
# strength follows it, slowly: a preset of many bright layers is turned down, a sparse one up.
var light_target := 0.06
var exposure := 1.0
var exposure_min := 0.03
var exposure_max := 3.0
var light := 0.0
var hide := 0
var trail_even := 0.7
var graze := 0.0                    # (the stand's Y: surfaces fade as they turn edge-on)
var layer_strength := 0.15          # the surfaces Neon textures with its own layers (big sheets carrying a layer's
                                    # whole picture; here Neon's flat picture stands in for the layer): this much
var shown := 8                      # how many of the kept frames are drawn (at 4K, an RTX 5070 Ti: 12 hold 120
                                    # frames a second, 16 give 87, 24 under 45 - the sheets cover the view)
var dome := 1.0                     # 1: bent round Neon's eye (owner 2026-12-16); 0: the flat pictures (the box)
var span := 1.35                    # radians from straight ahead at a picture's edge
var oval := Vector2(1.0, 0.72)
var edge := 0.35
var push := 0.03
var pulse_size := 0.12
var pulse_light := 0.8
var pulse := 0.0                    # now, 0..1: how far Neon's picture is above its own usual brightness
var level_mean := 0.0
var picture: Texture2D              # Neon's flat picture: stands in where a texture is one of Neon's own layers

var shader := preload("res://neon_cloud.gdshader")
var tint := Color(1, 1, 1)          # (room6.gd: its moods) a colour over it all
var saturation := 1.0               # ... and how much of its own colour it keeps
var over_walls := false             # drawn over everything (no depth test): set_over_walls()
var cut := AABB()                   # (world space) none of it inside this box (size 0: no box)
var textures := {}                  # Neon's texture id -> ImageTexture
var materials := {}                 # texture id * 4 + mode -> ShaderMaterial
var frames: Array[MeshInstance3D] = []
# ALL ROUND (owner 2026-12-17, the catwalk: "The Neon effects appear only in front of us, can this be 360?"): Neon
# draws what is before its eye; the same frames drawn again, turned about the eye by each of `turns` (radians) - set_turns.
var turns: Array[float] = []
var echoes: Array = []              # per turn: its HISTORY mesh instances
var layer_mask := 1                 # the render layers the frames are drawn on (set_layers)
var turns_shown := 3                # the copies' frames drawn (the newest; the front draws `shown`: the copies cost)
var head := -1
var fed := 0
var last := {}


func _ready() -> void:
	for i in HISTORY:
		var mi := MeshInstance3D.new()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-500, -500, -500), Vector3(1000, 1000, 1000))
		mi.visible = false
		add_child(mi)
		frames.append(mi)


func _material(tex_id: int, mode: int) -> ShaderMaterial:
	var key := tex_id * 4 + mode
	if materials.has(key): return materials[key]
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("mode", mode)
	m.set_meta("layer", tex_id == 0)
	materials[key] = m
	_knobs_to(m)
	return m


func _knobs_to(m: ShaderMaterial) -> void:
	m.set_shader_parameter("unit", unit)
	m.set_shader_parameter("seat", seat)
	m.set_shader_parameter("squash", squash)
	m.set_shader_parameter("stretch", stretch)
	m.set_shader_parameter("grow_gain", grow_gain)
	m.set_shader_parameter("trail", trail)
	m.set_shader_parameter("brightness", brightness)
	m.set_shader_parameter("exposure", exposure)
	m.set_shader_parameter("shown", float(drawn))
	m.set_shader_parameter("wanted", float(shown))
	m.set_shader_parameter("trail_even", trail_even)
	m.set_shader_parameter("graze", graze)
	m.set_shader_parameter("dome", dome)
	m.set_shader_parameter("span", span)
	m.set_shader_parameter("oval", oval)
	m.set_shader_parameter("edge", edge)
	m.set_shader_parameter("push", push)
	m.set_shader_parameter("pulse_size", pulse_size)
	m.set_shader_parameter("pulse_light", pulse_light)
	m.set_shader_parameter("strength", layer_strength if m.get_meta("layer") else 1.0)
	m.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	m.set_shader_parameter("saturation", saturation)
	m.set_shader_parameter("cut", cut.size != Vector3.ZERO)
	m.set_shader_parameter("cut_min", cut.position)
	m.set_shader_parameter("cut_max", cut.end)


# The stand's knobs, after a change.
# Drawn over the walls (room6.gd: Neon spills out of the screen - the room stays small, Neon is bigger): the same
# shader, its depth test off - made once from its code.
var _shader_plain: Shader = null
var _shader_over: Shader = null

func set_over_walls(on: bool) -> void:
	if on == over_walls: return
	over_walls = on
	if _shader_plain == null: _shader_plain = shader
	if on and _shader_over == null:
		_shader_over = Shader.new()
		_shader_over.code = _shader_plain.code.replace("render_mode unshaded,", "render_mode unshaded, depth_test_disabled,")
	shader = _shader_over if on else _shader_plain
	for m in materials.values(): (m as ShaderMaterial).shader = shader


func refresh() -> void:
	drawn = mini(drawn, shown) if budget > 0.0 else shown
	for m in materials.values(): _knobs_to(m)
	_ages()


# What changes from frame to frame (room6.gd's moods), alone: refresh() told every material all its knobs and every
# kept frame its age, each frame - most of the void's script time on the Steam Deck (2026-12-21).
var _mood := []
func mood() -> void:
	var now := [tint, saturation, brightness, shown, materials.size()]
	if now == _mood: return
	var reshown: bool = _mood.is_empty() or _mood[3] != shown
	_mood = now
	if reshown:
		drawn = shown
		_weigh(cover)
	for m in materials.values():
		m.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
		m.set_shader_parameter("saturation", saturation)
		m.set_shader_parameter("brightness", brightness)
		if reshown:
			m.set_shader_parameter("shown", float(drawn))
			m.set_shader_parameter("wanted", float(shown))
	if reshown: _ages()


# THE BUDGET (2026-12-21; owner, on the Deck: "some of them are MUCH heavier than others" - one frame of Neon's covers
# 1 screen or 90, by its preset, and each frame kept is drawn whole). Neon says how much each frame covers
# (neon_cloud.cpp); of a heavy look fewer frames are drawn, so that all of them cover `budget` screens at most - one
# at least. The shader gives those drawn the light of all that would have been (`wanted`): no darker for it.
var budget := 0.0                   # screens (0: no budget)
var cover := 0.0                    # a frame's, now
var drawn := 8                      # frames drawn: `shown`, or what the budget leaves of it
func _weigh(c: float) -> void:
	cover = c if c > cover * 1.5 else lerpf(cover, c, 0.1)   # (up at once - a new preset -, down slowly)
	var fit := shown
	if budget > 0.0 and cover > 0.0:
		var f := budget / cover
		# (one more only when it fits with room to spare: no flicker at an edge)
		fit = clampi(int(f), 1, shown)
		if fit > drawn: fit = clampi(int(f * 0.85), drawn, shown)
	if fit == drawn: return
	drawn = fit
	for m in materials.values(): m.set_shader_parameter("shown", float(drawn))


func _ages() -> void:
	for i in HISTORY:
		var age := posmod(head - i, HISTORY)
		frames[i].set_instance_shader_parameter("age", float(age))
		frames[i].visible = frames[i].mesh != null and age < drawn
		for r in echoes.size():
			var mi: MeshInstance3D = echoes[r][i]
			mi.set_instance_shader_parameter("age", float(age))
			mi.visible = frames[i].mesh != null and age < mini(drawn, turns_shown)
			# (turned about Neon's eye: (0, 0, seat) here)
			mi.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0, seat)) * Transform3D(Basis(Vector3.UP, turns[r]), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -seat))


# THE PULSE, once a frame: Neon's flat picture (its bytes, RGBA) is how loud the show is - a few hundred of its
# pixels' brightness against their own slow mean; quick up, slower down.
func beat(pixels: PackedByteArray, w: int, h: int, delta: float) -> void:
	if w <= 0 or pixels.size() < w * h * 4: return
	var sum := 0.0
	var n := 0
	for y in range(h / 16, h, h / 8):
		for x in range(w / 32, w, w / 16):
			var o := (y * w + x) * 4
			sum += pixels[o] + pixels[o + 1] + pixels[o + 2]
			n += 1
	var level := sum / (n * 765.0)
	level_mean = lerpf(level_mean, level, clampf(delta * 0.8, 0.0, 1.0))
	var over := clampf((level - level_mean) / maxf(0.04, level_mean) * 1.6, 0.0, 1.0)
	pulse = maxf(over, pulse - delta * 2.5)
	var want := clampf(light_target / maxf(light, 0.0001), exposure_min, exposure_max)
	# (down quickly - a flash of white is what this is for - up slowly)
	exposure = lerpf(exposure, want, clampf(delta * (6.0 if want < exposure else 1.2), 0.0, 1.0))
	for m in materials.values():
		m.set_shader_parameter("pulse", pulse)
		m.set_shader_parameter("exposure", exposure)


# What came with a picture: one or more records (neon_cloud.h).
func feed(state: PackedByteArray) -> void:
	var at := 0
	census_n += 1
	var count_it := census == "due" and census_n % 12 == 0
	if count_it: census = ""
	while at + 32 <= state.size() and state.decode_u32(at) == 0x434F454E:   # "NEOC"
		var n_tex := state.decode_u32(at + 8)
		var n_surf := state.decode_u32(at + 12) & 0xffff
		_weigh((state.decode_u32(at + 12) >> 16) / 16.0)
		# (the preset's word: its low half the preset - 0xffff none -, its top half how many there are; a Neon built
		# before the panel says only the preset)
		var pw := state.decode_u32(at + 20)
		var count := (pw >> 16) & 0xffff
		last = {"frame": state.decode_u32(at + 4), "vertices": state.decode_u32(at + 16),
				"preset": -1 if (pw & 0xffff) == 0xffff else int(pw & 0xffff), "count": count if count <= 1024 else 0, "surfaces": n_surf}
		light = state.decode_float(at + 24) + state.decode_float(at + 28) * layer_strength
		at += 32
		for t in n_tex:
			var id := state.decode_u32(at)
			var w := state.decode_u16(at + 4)
			var h := state.decode_u16(at + 6)
			var img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, state.slice(at + 8, at + 8 + w * h * 4))
			textures[id] = ImageTexture.create_from_image(img)
			for mode in 2:
				if materials.has(id * 4 + mode): materials[id * 4 + mode].set_shader_parameter("tex", textures[id])
			at += 8 + w * h * 4
		var mesh := ArrayMesh.new()
		var flags := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
		for s in n_surf:
			var tex_id := state.decode_u32(at)
			var mode := state.decode_u32(at + 4)
			var n := state.decode_u32(at + 8)
			at += 12
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = state.slice(at, at + n * 12).to_vector3_array()
			at += n * 12
			arrays[Mesh.ARRAY_TEX_UV] = state.slice(at, at + n * 8).to_vector2_array()
			at += n * 8
			arrays[Mesh.ARRAY_CUSTOM0] = state.slice(at, at + n * 16).to_float32_array()
			at += n * 16
			arrays[Mesh.ARRAY_CUSTOM1] = state.slice(at, at + n * 4)
			at += n * 4
			if count_it: _count(arrays, tex_id, mode)
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
			if (hide == 1 and tex_id == 0) or (hide == 2 and tex_id != 0):   # (a test: one kind alone)
				continue
			var m := _material(tex_id, mode)
			if tex_id == 0:
				m.set_shader_parameter("no_texture", picture == null)
				if picture != null: m.set_shader_parameter("tex", picture)
			elif textures.has(tex_id):
				m.set_shader_parameter("tex", textures[tex_id])
			mesh.surface_set_material(mesh.get_surface_count() - 1, m)
		head = (head + 1) % HISTORY
		frames[head].mesh = mesh if n_surf > 0 else null
		for ring in echoes: (ring[head] as MeshInstance3D).mesh = frames[head].mesh
		fed += 1
	_ages()


# (tests: room6.gd neonsweep) What one frame draws, in screens covered (Neon's own view: its picture's area = 1): all
# of it, what of it is black or nearly (its colour), what is wholly outside the faded rim, how much stays each frame.
var census := ""
var census_n := 0
func _count(arrays: Array, tex_id: int, mode: int) -> void:
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var k: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM0]
	var c: PackedByteArray = arrays[Mesh.ARRAY_CUSTOM1]
	var all := 0.0
	var dim := 0.0
	var dim4 := 0.0
	var out := 0.0
	var stays := 0.0
	for i in range(0, v.size() - 2, 3):
		var q := []
		var lum := 0.0
		var far := true
		for j in 3:
			var p := Vector2(v[i + j].x * k[(i + j) * 4], v[i + j].y * k[(i + j) * 4 + 1]) / maxf(v[i + j].z, 1.0) * 1.5625
			if p.length() < 1.0: far = false
			q.append(p.clamp(Vector2(-1, -1), Vector2(1, 1)))
			var o := (i + j) * 4
			lum = maxf(lum, (1.0 if mode == 1 else maxi(c[o], maxi(c[o + 1], c[o + 2])) / 255.0) * c[o + 3] / 255.0)
		var area := absf((q[1] - q[0]).cross(q[2] - q[0])) / 8.0
		all += area
		stays += area * k[i * 4 + 2]
		if far: out += area
		elif lum < 0.02: dim += area
		elif lum < 0.08: dim4 += area
	census += "[tex %d mode %d verts %d cover %.2f dim2%% %.2f dim8%% %.2f out %.2f stays %.2f] " % [mini(tex_id, 1), mode, v.size(), all, dim, dim4, out, stays / maxf(all, 0.0001)]


# The copies all round (see turns): one ring of HISTORY instances a turn, sharing the frames' meshes.
func set_turns(t: Array[float]) -> void:
	for ring in echoes:
		for mi in ring: (mi as MeshInstance3D).queue_free()
	echoes.clear()
	turns = t
	for a in turns:
		var ring: Array[MeshInstance3D] = []
		for i in HISTORY:
			var mi := MeshInstance3D.new()
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# (only before its eye - local z under seat: a copy behind the visitor is culled)
			mi.custom_aabb = AABB(Vector3(-300, -300, seat - 300), Vector3(600, 600, 300))
			mi.layers = layer_mask
			mi.mesh = frames[i].mesh
			add_child(mi)
			ring.append(mi)
		echoes.append(ring)
	_ages()


func set_layers(mask: int) -> void:
	layer_mask = mask
	for mi in frames: mi.layers = mask
	for ring in echoes:
		for mi in ring: (mi as MeshInstance3D).layers = mask

