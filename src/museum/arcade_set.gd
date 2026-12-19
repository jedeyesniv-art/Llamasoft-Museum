# THE ARCADE, RUN DOWN (owner 2026-12-19: "let's give the arcade a visual overhaul ... a realistic, run down arcade ...
# The lighting should be dingy and old but like it was once shining neon and exciting. Now there is rubbish and dirty
# old machines. A few still work, and tucked out of the way is a mysterious Polybius machine with a dubious old
# bloodstain that's been partially cleaned, partially obscured with age if you look close enough. We could get an Atari
# decal for the wall and grime it up a little. Go all out"): the room round arcade.gd's cabinets - everything here is
# scenery, the cabinets and their games are arcade.gd's.
#   THE SHELL    inside room8.gd's black box: the confetti carpet (worn pale where people stood, stained, gum), carpet
#                up the walls to a rail, flaking plum paint over it with the stripes that ran round the room; a
#                suspended ceiling 3 m up - tiles missing, hanging, water-marked - the dark above it, a duct, cables
#   THE LIGHT    what still works: one sick fluorescent over the aisle, a few letters and lengths of neon (real tubes:
#                the sign GAME OVER, TOKENS over the hatch, two bands round the walls, most of it dead grey glass), a
#                work lamp somebody left on by the ladder, the four screens, Polybius's own green. The flicker is slow
#                and small - no strobing, never the room's whole light (the museum has no flash warning)
#   THE STUFF    the token hatch with its shutter down, the change machine (EMPTY), the high score board, bin bags, a
#                bin, cans, boxes, a ladder and a toolbox by a cabinet somebody was working on, a rat
#   POLYBIUS     in a nook behind a partition (polybius(), called with the cabinet wherever arcade.gd stands it): its
#                stain in the carpet, the wet floor sign and the bleach left beside it, tape that once barred the way,
#                a camera on it with its light still on
# Places here are the room's own: X east from the west wall (the doorway's), Z south from the north wall, 10 x 10 m -
# P(X, y, Z). The pictures: tools/museum/arcade_art.py (ours), get_materials.py (CC0 surfaces and decals),
# get_models.py (Poly Haven's props), arcade_sheets.py (the dust sheets: arcade.gd lays them). Without them: plain
# colours, and what is not there is left out.
# Tests: --x=warp24,arclookN (room8.gd: 0 from the doorway, 1 the north row, 2 Polybius's nook, 3 the stain, 4 the
# south side, 5 back to the doorway, 6 the ceiling, 7 the Atari wall, 8 the hatch, 9 the sign from the corridor);
# arcbright (the lamps x4: to see what is there); arcsteady (no flicker: every lamp that works at all, on).
# arcmap (where the visitor may walk, printed); arccostN (a part of the room left out, to see what it costs: update()).
extends Node3D

const Look := preload("res://look.gd")
const VIS := 512 | 1024           # room6.gd's VIS: what the camera draws out here
const SHELL := 1 << 14            # the room's own surfaces (floor, walls, ceiling): what its decals lie on
const IN := 1 << 13               # everything in the room (done() marks it): what its lamps without shadows light -
                                  # so not the corridor through the wall
const LIT := 16 | VIS             # what its lamps with shadows light (room8.gd: LAYER | ROOM_LAYER)
const LIT_IN := 16 | IN | SHELL
const CEIL := 3.0                 # the suspended ceiling
const DADO := 1.0                 # the carpet up the walls: to here
const TILE := 0.625               # a ceiling tile (16 across the room)
const BAND_Y := [2.6, 2.72]       # the two neon bands round the walls
enum {STEADY, BUZZ, DYING, PULSE}

const PINK := Color(1.0, 0.16, 0.6)
const CYAN := Color(0.12, 0.85, 1.0)
const RED := Color(1.0, 0.1, 0.12)
const AMBER := Color(1.0, 0.62, 0.1)
const GREEN := Color(0.25, 1.0, 0.55)
const SICK := Color(0.5, 1.0, 0.62)     # Polybius's light on its floor: green, with red enough in it for a stain to be brown

const DUST_SHADER := """shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_disabled;
uniform sampler2D grime : filter_linear_mipmap, repeat_enable;
uniform float amount = 0.6;
uniform vec3 colour : source_color = vec3(0.36, 0.33, 0.29);
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec3 b = abs(wn);
	b /= (b.x + b.y + b.z);
	float g = texture(grime, wp.zy * 0.9).r * b.x + texture(grime, wp.xz * 0.9).r * b.y + texture(grime, wp.xy * 0.9).r * b.z;
	float fine = texture(grime, wp.xy * 5.0 + wp.z * 3.1).r;
	float up = smoothstep(0.15, 0.85, wn.y);                     // dust lies on what faces up ...
	float a = up * (0.6 + 0.4 * g) + (1.0 - up) * smoothstep(0.38, 0.8, g) * 0.5;   // ... and films the rest in patches
	a += 0.1 * fine;
	ALBEDO = colour * (0.8 + 0.4 * fine);
	ROUGHNESS = 1.0;
	ALPHA = clamp(a * amount, 0.0, 0.9);
}
"""

var arcade: Node3D
var root := ""
var x0 := 0.0
var zs := 0.0
var wide := 10.0
var deep := 10.0
var door_z := 5.0                 # the doorway's middle (Z), its width, its height
var door_w := 1.4
var door_h := 2.2
var dim := 0.0                    # the room's light down (0 .. 1): Polybius pulling the visitor in (haunt.gd)
var bright := 1.0                 # (tests: arcbright)
var steady := false               # (tests: arcsteady - every lamp that works at all, on)
var rng := RandomNumberGenerator.new()
var _lamps: Array = []            # [light, its energy, kind, seed]
var _glows: Array = []            # [material, its emission's energy, kind, seed]
var _chan := {}                   # Vector2i(kind, seed) -> its level now
var _t := 0.0
var _models := {}
var _mats := {}
var _dust := {}
var _glass: StandardMaterial3D    # a dead tube: grey glass
var _missing := PackedStringArray()


func setup(a: Node3D, door_mid_z: float, door: Vector2) -> void:
	arcade = a
	root = a.root
	x0 = a.x0
	zs = a.zs
	wide = a.x1 - a.x0
	deep = a.zn - a.zs
	door_z = door_mid_z - zs
	door_w = door.x
	door_h = door.y
	rng.seed = 1984
	_glass = Look.paint(Color(0.34, 0.34, 0.36), 0.22)
	_shell()
	_ceiling()
	_fittings()
	_neon()
	_fixtures()
	_rubbish()
	_decals()


# (after arcade.gd's cabinets: the models' masters are not in the tree)
func done() -> void:
	for m in _models.values():
		if m != null: (m as Node).free()
	_models.clear()
	_mark(arcade)


func _mark(n: Node) -> void:
	if n is GeometryInstance3D: (n as GeometryInstance3D).layers |= IN
	for c in n.get_children(): _mark(c)
	if not _missing.is_empty():
		print("arcade: not there (left out): %s - python -I tools/museum/get_models.py, get_materials.py, arcade_art.py" % ", ".join(_missing))


func P(X: float, y: float, Z: float) -> Vector3:
	return Vector3(x0 + X, y, zs + Z)


func _art(name: String) -> ImageTexture:
	var t := Look.picture("art/arcade/%s.png" % name)
	if t == null and not _missing.has(name): _missing.append(name)
	return t


func _decal_tex(name: String) -> ImageTexture:
	var t := Look.picture("decals/%s/color.png" % name)
	if t == null and not _missing.has(name): _missing.append(name)
	return t


# ------------------------------------------------------------------------------------------------------ the light

# A lamp of the room's: on the camera's layers, lighting the room's; its energy by its channel (update()).
func lamp(l: Light3D, energy: float, kind := STEADY, seed := 0) -> Light3D:
	l.layers = VIS
	l.light_cull_mask = LIT if l.shadow_enabled else LIT_IN
	l.light_energy = energy
	_lamps.append([l, energy, kind, seed])
	_chan[Vector2i(kind, seed)] = 1.0
	return l


# Something that glows with a lamp's channel (a tube, a bulb): a material of its own.
func glow(colour: Color, energy: float, kind := STEADY, seed := 0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(colour.r * 0.12, colour.g * 0.12, colour.b * 0.12)
	m.emission_enabled = true
	m.emission = colour
	m.emission_energy_multiplier = energy
	m.roughness = 0.3
	follow(m, energy, kind, seed)
	return m


func follow(m: BaseMaterial3D, energy: float, kind := STEADY, seed := 0) -> void:
	_glows.append([m, energy, kind, seed])
	_chan[Vector2i(kind, seed)] = 1.0


func _hash(x: float, seed: int) -> float:
	return fposmod(sin(x * 127.1 + float(seed) * 311.7) * 43758.5453, 1.0)


# A channel's level now. BUZZ: on, uneven, a dip now and then. DYING: dark, then it tries to strike - a few slow
# blinks, a while on, and gives up. PULSE: a slow swell. (Slow and small on purpose: see the top.)
func _target(kind: int, seed: int, t: float) -> float:
	match kind:
		BUZZ:
			var v := 0.88 + 0.12 * _hash(floor(t * 9.0), seed)
			if _hash(floor(t * 1.7), seed + 7) > 0.88: v *= 0.55 + 0.25 * _hash(floor(t * 6.0), seed + 3)
			return v
		DYING:
			if _hash(floor(t / 1.6), seed + 11) < 0.58: return 0.05
			return 1.0 if _hash(floor(t * 4.0), seed + 5) >= 0.38 else 0.3
		PULSE:
			var s := sin(t * (0.6 + 0.25 * _hash(1.0, seed)) + float(seed))
			return 0.45 + 0.55 * s * s
	return 1.0


func _cost_walk(n: Node, what: int) -> void:
	if n is GeometryInstance3D:
		var g := n as GeometryInstance3D
		if what == 5: g.material_overlay = null
		if what == 6 and (g.layers & SHELL) != 0: g.material_override = Look.paint(Color(0.2, 0.2, 0.22), 0.8)
		if what == 7 and (g.layers & SHELL) == 0: g.visible = false
	for c in n.get_children(): _cost_walk(c, what)


var _cost_test := ""
func update(delta: float, active: bool) -> void:
	_t += delta
	if _cost_test == "":   # (tests: arccostN - what a part of the room costs: 1 no decals, 2 no lamps without shadows, 3 no shadows, 4 no props)
		_cost_test = "-"
		var m: Node = arcade.main
		if m.tries.has("arccost1"):
			for c in get_children():
				if c is Decal: (c as Decal).visible = false
		if m.tries.has("arccost2"):
			for e in _lamps:
				if not (e[0] as Light3D).shadow_enabled: e[1] = 0.0
		if m.tries.has("arccost3"):
			for e in _lamps: (e[0] as Light3D).shadow_enabled = false
		if m.tries.has("arccost5"): _cost_walk(arcade, 5)
		if m.tries.has("arccost6"): _cost_walk(arcade.get_parent(), 6)
		if m.tries.has("arccost7"): _cost_walk(arcade, 7)
		if m.tries.has("arccost4"):
			for c in get_children():
				if c is Node3D and c.get_child_count() > 0 and not (c is MeshInstance3D): (c as Node3D).visible = false
	var k := 1.0 - exp(-delta / 0.07)
	for key in _chan:
		_chan[key] = 1.0 if steady else lerpf(_chan[key], _target(key.x, key.y, _t), k)
	var live := (1.0 - dim) * bright if active else 0.0
	for e in _lamps:
		(e[0] as Light3D).light_energy = (e[1] as float) * (_chan[Vector2i(e[2], e[3])] as float) * live
	for e in _glows:
		(e[0] as BaseMaterial3D).emission_energy_multiplier = (e[1] as float) * (0.04 + 0.96 * (_chan[Vector2i(e[2], e[3])] as float)) * (1.0 - dim * 0.92)


# -------------------------------------------------------------------------------------------------------- building

func _box(a: Vector3, b: Vector3, mat: Material, layers := VIS) -> MeshInstance3D:
	return Look.box(self, a, b, mat, layers)


# A flat picture standing on a surface (a notice, a board, a strip of tape): at = its middle, normal = out of the
# surface, right = its right as one faces it.
func card(parent: Node3D, mat: Material, at: Vector3, normal: Vector3, right: Vector3, size: Vector2) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = mat
	var z := normal.normalized()
	var x := (right - z * right.dot(z)).normalized()
	mi.transform = Transform3D(Basis(x, z.cross(x), z), at)
	mi.layers = VIS
	parent.add_child(mi)
	return mi


# A picture as a card's material: cut out by its alpha; piece = [column, row, columns, rows] of an atlas.
func pic_mat(tex: Texture2D, piece := [], rough := 0.9, shade := 1.0) -> StandardMaterial3D:
	var key := "%s|%s|%s|%s" % [tex, piece, rough, shade]
	if _mats.has(key): return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = Color(shade, shade, shade)
	m.roughness = rough
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.4
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if piece.size() == 4:
		m.uv1_scale = Vector3(1.0 / piece[2], 1.0 / piece[3], 1.0)
		m.uv1_offset = Vector3(float(piece[0]) / piece[2], float(piece[1]) / piece[3], 0.0)
	_mats[key] = m
	return m


# One of Poly Haven's props set down: at its place, turned (yaw), tipped (tilt: about its own x and z, before the
# turn), its own origin moved by shift first (a model with several things in it: `only` keeps the parts so named).
func prop(id: String, at: Vector3, yaw := 0.0, scale := 1.0, tilt := Vector2.ZERO, shift := Vector3.ZERO, only := "") -> Node3D:
	if not _models.has(id):
		_models[id] = Look.model("ph/%s/%s.gltf" % [id, id], VIS)
		if _models[id] == null: _missing.append(id)
	var master: Node3D = _models[id]
	if master == null: return null
	var holder := Node3D.new()
	holder.position = at
	holder.rotation = Vector3(tilt.x, yaw, tilt.y)
	holder.scale = Vector3.ONE * scale
	add_child(holder)
	var n: Node3D = master.duplicate()
	n.position += shift
	holder.add_child(n)
	if only != "":
		for mi in Look.meshes(n):
			if not str(mi.name).begins_with(only): mi.visible = false
	return holder


# Dust over a thing (a material_overlay): thick on what faces up, a film in patches on the rest.
func dust(amount: float) -> ShaderMaterial:
	var key := snappedf(amount, 0.05)
	if _dust.has(key): return _dust[key]
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = DUST_SHADER
	m.shader = sh
	m.set_shader_parameter("amount", key)
	var g := _art("grime")
	if g != null: m.set_shader_parameter("grime", g)
	_dust[key] = m
	return m


func dusty(n: Node, amount: float) -> void:
	var m := dust(amount)
	for mi in Look.meshes(n): mi.material_overlay = m


# ------------------------------------------------------------------------------------------------------ the shell

func _shell() -> void:
	var wall_carpet := Look.surface("carpet_12", Color(0.62, 0.55, 0.95), 0.6)
	var plaster := Look.surface("paint_peeling", Color(0.5, 0.4, 0.86), 1.9)
	var nook := Look.surface("plaster_damaged", Color(0.5, 0.48, 0.56), 2.2)
	var rail := Look.paint(Color(0.03, 0.03, 0.035), 0.3, 0.5)
	var skirt := Look.paint(Color(0.018, 0.018, 0.02), 0.7)
	var d0 := door_z - door_w / 2.0
	var d1 := door_z + door_w / 2.0
	# each wall: from, to (X, Z), the way into the room, its upper surface
	var runs := [
		[Vector2(0, 0), Vector2(wide, 0), Vector3(0, 0, 1), plaster],                    # north
		[Vector2(0, deep), Vector2(7.38, deep), Vector3(0, 0, -1), plaster],             # south
		[Vector2(7.5, deep), Vector2(wide, deep), Vector3(0, 0, -1), nook],              # ... the nook's end
		[Vector2(wide, 0), Vector2(wide, 7.7), Vector3(-1, 0, 0), plaster],              # east
		[Vector2(wide, 7.7), Vector2(wide, deep), Vector3(-1, 0, 0), nook],              # ... the nook's side
		[Vector2(0, 0), Vector2(0, d0), Vector3(1, 0, 0), plaster],                      # west, north of the doorway
		[Vector2(0, d1), Vector2(0, deep), Vector3(1, 0, 0), plaster],                   # ... south of it
	]
	for r in runs:
		var a := P(r[0].x, 0, r[0].y)
		var b := P(r[1].x, 0, r[1].y)
		var n: Vector3 = r[2]
		Look.trim(self, a, b, n, DADO, 0.03, wall_carpet, VIS | SHELL)
		Look.trim(self, a + Vector3(0, DADO, 0), b + Vector3(0, DADO, 0), n, CEIL + 0.03 - DADO, 0.015, r[3], VIS | SHELL)
		Look.trim(self, a + Vector3(0, DADO - 0.03, 0), b + Vector3(0, DADO - 0.03, 0), n, 0.06, 0.045, rail, VIS)
		Look.trim(self, a, b, n, 0.1, 0.042, skirt, VIS)
	# over the doorway, and its frame
	Look.trim(self, P(0, door_h, d0), P(0, door_h, d1), Vector3(1, 0, 0), CEIL + 0.03 - door_h, 0.015, plaster, VIS | SHELL)
	Look.frame(self, P(-0.085, 0, door_z), door_w, door_h, 0.23, false, Look.paint(Color(0.025, 0.025, 0.03), 0.35, 0.4), VIS)
	_box(P(-0.2, -0.002, d0), P(0.03, 0.006, d1), Look.paint(Color(0.3, 0.3, 0.31), 0.35, 0.9))   # (the threshold's strip)
	# THE NOOK'S PARTITION: a stud wall from the south wall, the room's side painted as the room, the nook's as the nook
	_box(P(7.38, 0, 7.7), P(7.5, 4.2, deep), nook, VIS | SHELL)
	Look.trim(self, P(7.38, 0, 7.7), P(7.38, 0, deep), Vector3(-1, 0, 0), DADO, 0.03, wall_carpet, VIS | SHELL)
	Look.trim(self, P(7.38, DADO, 7.7), P(7.38, DADO, deep), Vector3(-1, 0, 0), CEIL + 0.03 - DADO, 0.015, plaster, VIS | SHELL)
	Look.trim(self, P(7.38, DADO - 0.03, 7.7), P(7.38, DADO - 0.03, deep), Vector3(-1, 0, 0), 0.06, 0.045, rail, VIS)
	Look.trim(self, P(7.38, 0, 7.7), P(7.38, 0, deep), Vector3(-1, 0, 0), 0.1, 0.042, skirt, VIS)
	Look.trim(self, P(7.5, 0, 7.7), P(7.5, 0, deep), Vector3(1, 0, 0), 0.1, 0.02, skirt, VIS)
	_box(P(7.33, 0, 7.68), P(7.52, CEIL, 7.7), Look.paint(Color(0.05, 0.045, 0.06), 0.5), VIS)   # (its end: a painted post)
	arcade.solid(P(7.44, 0, 8.85), 0.0, 0.09, 1.17, 1.17)


# The suspended ceiling: a grid of bars, a tile in each square - some gone, one hanging by an edge, some sagging,
# each its own shade of old - and what is over it: the dark, a duct, cables down through the holes.
const GONE := [Vector2i(9, 12), Vector2i(10, 12), Vector2i(10, 13), Vector2i(4, 4), Vector2i(5, 4), Vector2i(14, 14), Vector2i(1, 12)]
const HANGING := [Vector2i(4, 5), Vector2i(9, 13)]
func _ceiling() -> void:
	var m := StandardMaterial3D.new()
	var t := _art("tile")
	if t != null:
		m.albedo_texture = t
		var tn := _art("tile_n")
		if tn != null:
			m.normal_enabled = true
			m.normal_texture = tn
			m.normal_scale = 0.8
	else:
		m.albedo_color = Color(0.7, 0.68, 0.62)
	m.roughness = 0.95
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := TILE / 2.0 - 0.006
	var corners := [Vector3(-h, 0, -h), Vector3(h, 0, h), Vector3(h, 0, -h), Vector3(-h, 0, -h), Vector3(-h, 0, h), Vector3(h, 0, h)]
	for c in corners:
		st.set_normal(Vector3(0, -1, 0))
		st.set_uv(Vector2(c.x / (2.0 * h) + 0.5, c.z / (2.0 * h) + 0.5))
		st.add_vertex(c)
	st.generate_tangents()
	var quad := st.commit()
	var places: Array = []
	var n := int(round(wide / TILE))
	for j in n:
		for i in n:
			var id := Vector2i(i, j)
			if GONE.has(id): continue
			var at := P((i + 0.5) * TILE, CEIL + 0.004, (j + 0.5) * TILE)
			var basis := Basis()
			if HANGING.has(id):      # (dropped at one edge: hanging down into the room)
				basis = Basis(Vector3(0, 0, 1), deg_to_rad(52.0))
				at += Vector3(TILE * 0.2, -TILE * 0.39, 0)
			elif rng.randf() < 0.12:   # (sagging in its square)
				basis = Basis(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized(), deg_to_rad(rng.randf_range(1.5, 4.0)))
				at.y -= 0.012
			var shade := rng.randf_range(0.5, 0.82)
			var col := Color(shade, shade * rng.randf_range(0.93, 1.0), shade * rng.randf_range(0.8, 0.95))
			if rng.randf() < 0.1: col = Color(0.42, 0.36, 0.26)      # (one gone brown with damp)
			places.append([Transform3D(basis, at), col])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quad
	mm.instance_count = places.size()
	for i in places.size():
		mm.set_instance_transform(i, places[i][0])
		mm.set_instance_color(i, places[i][1])
	var tiles := MultiMeshInstance3D.new()
	tiles.multimesh = mm
	tiles.material_override = m
	tiles.layers = VIS | SHELL
	add_child(tiles)
	# the grid's bars
	var bar := Look.paint(Color(0.4, 0.38, 0.34), 0.55, 0.3)
	for i in n + 1:
		_box(P(i * TILE - 0.012, CEIL - 0.008, 0), P(i * TILE + 0.012, CEIL + 0.02, deep), bar)
		_box(P(0, CEIL - 0.006, i * TILE - 0.012), P(wide, CEIL + 0.018, i * TILE + 0.012), bar)
	# over it: a duct across the big hole, hangers, cables down through the holes
	var duct := Look.paint(Color(0.2, 0.21, 0.22), 0.45, 0.85)
	_box(P(4.6, 3.42, 7.75), P(7.3, 3.8, 8.3), duct)
	_box(P(6.1, 3.42, 8.3), P(6.6, 3.8, 9.9), duct)
	for x in [5.0, 6.9]: _box(P(x, 3.8, 8.0), P(x + 0.02, 4.2, 8.02), duct)
	var rubber := Look.paint(Color(0.02, 0.02, 0.022), 0.6)
	var grey := Look.paint(Color(0.16, 0.15, 0.14), 0.6)
	_cable(P(5.9, 3.4, 8.05), 1.15, Vector3(0.25, 0, 0.1), rubber, 0.006)
	_cable(P(6.5, 3.4, 7.75), 0.75, Vector3(-0.12, 0, 0.2), grey, 0.005)
	_cable(P(6.7, 3.4, 8.4), 1.6, Vector3(0.05, 0, -0.3), rubber, 0.004)
	_cable(P(2.9, 3.5, 2.7), 0.9, Vector3(0.2, 0, 0.15), grey, 0.005)
	_cable(P(3.3, 3.5, 2.85), 0.6, Vector3(-0.1, 0, -0.1), rubber, 0.006)
	# (where a tile came down: its pieces on the carpet under the hole)
	for piece in [[P(3.1, 0.012, 3.0), 0.4, Vector2(0.36, 0.3)], [P(3.55, 0.012, 2.6), 1.3, Vector2(0.22, 0.26)], [P(2.75, 0.012, 2.5), 2.2, Vector2(0.15, 0.2)],
			[P(6.2, 0.012, 7.7), 0.7, Vector2(0.4, 0.34)], [P(6.75, 0.012, 8.0), 2.6, Vector2(0.2, 0.22)]]:
		var b := Look.box(self, Vector3(-piece[2].x / 2.0, -0.01, -piece[2].y / 2.0), Vector3(piece[2].x / 2.0, 0.008, piece[2].y / 2.0), Look.paint(Color(0.5, 0.47, 0.4), 0.95), VIS)
		b.position = piece[0]
		b.rotation.y = piece[1]


# A cable hanging from `from`, `drop` long, drifting `sway` off the upright by its end, which curls.
func _cable(from: Vector3, drop: float, sway: Vector3, mat: Material, r: float) -> void:
	var pts := PackedVector3Array()
	for i in 13:
		var f := i / 12.0
		var p := from + Vector3(0, -drop * f, 0) + sway * (f * f)
		if f > 0.82: p += Vector3(sway.z, 0.0, -sway.x).normalized() * (f - 0.82) * 0.35 + Vector3(0, (f - 0.82) * drop * 0.5, 0)
		pts.append(p)
	Look.tube(self, pts, r, mat, VIS, 5, Vector3(1, 0, 0.3))


# THE FLUORESCENT FITTINGS: Poly Haven's battens in pairs under the grid, three by three and one in the nook. One
# works (sick: green-white, buzzing), one is dying, the rest are dead; one hangs by an end.
func _fittings() -> void:
	var row := [2.2, 5.0, 7.8]
	for j in 3:
		for i in 3:
			var X: float = row[i]
			var Z: float = row[j]
			if i == 1 and j == 1: _fitting(P(X, CEIL - 0.008, Z), 0.0, BUZZ, 3, Color(0.8, 1.0, 0.78), 2.6, 2.4)
			elif i == 0 and j == 0: _fitting(P(X, CEIL - 0.008, Z), 0.0, DYING, 9, Color(0.86, 0.95, 1.0), 1.6, 0.7)
			elif i == 1 and j == 2: _fitting(P(X + 0.25, CEIL - 0.008, Z - 0.15), 0.3, -1, 0, Color.WHITE, 0.0, 0.0, true)
			else: _fitting(P(X, CEIL - 0.008, Z), 0.0, -1, 0, Color.WHITE, 0.0, 0.0)


# One fitting: two battens side by side; kind -1 = dead; hanging = one batten dropped at an end.
func _fitting(at: Vector3, yaw: float, kind: int, seed: int, colour: Color, tube_energy: float, light: float, hanging := false, single := false) -> void:
	var lit: StandardMaterial3D = null
	for s in ([0.0] if single else [-0.07, 0.07]):
		var holder := prop("mounted_fluorescent_lights", at, yaw, 1.0, Vector2.ZERO, Vector3.ZERO, "mounted_fluorescent_lights_d")
		if holder == null:      # (no model: a plain tube)
			var t := _box(at + Vector3(-0.46, -0.03, s - 0.015), at + Vector3(0.46, 0.0, s + 0.015), _glass)
			if kind >= 0: t.material_override = glow(colour, tube_energy, kind, seed)
			continue
		(holder.get_child(0) as Node3D).position += Vector3(0, 0, s)
		if hanging and s > 0.0:
			holder.rotation.z = deg_to_rad(-38.0)
			holder.position += Vector3(0.1, -0.29, 0)
		for mi in Look.meshes(holder):
			for k in mi.mesh.get_surface_count():
				var m := mi.mesh.surface_get_material(k) as BaseMaterial3D
				if m == null or not m.emission_enabled: continue
				var d := m.duplicate() as BaseMaterial3D
				if kind < 0:      # (dead: its glass grey, its ends black)
					d.emission_enabled = false
					d.albedo_color = Color(0.5, 0.5, 0.5)
				else:
					if lit == null:
						lit = d as StandardMaterial3D
						lit.emission = colour
						lit.emission_energy_multiplier = tube_energy
						follow(lit, tube_energy, kind, seed)
					d = lit
				mi.set_surface_override_material(k, d)
	if kind >= 0 and light > 0.0:
		var sp := Look.spot(self, at + Vector3(0, -0.06, 0), at + Vector3(0, -3.0, 0), colour, light, 6.5, 76.0, LIT)
		sp.spot_angle_attenuation = 0.8
		sp.light_volumetric_fog_energy = 0.7
		lamp(sp, light, kind, seed)


# ------------------------------------------------------------------------------------------------------- the neon

# A glyph's strokes, in a box 1 wide and 1.6 tall.
func _arc(cx: float, cy: float, rx: float, ry: float, a0: float, a1: float, n := 14) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n + 1:
		var a := deg_to_rad(lerpf(a0, a1, float(i) / n))
		out.append(Vector2(cx + rx * cos(a), cy + ry * sin(a)))
	return out


func _line(pts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts: out.append(Vector2(p[0], p[1]))
	return out


func _glyph(ch: String) -> Array:
	match ch:
		"A": return [_line([[0, 0], [0.5, 1.6], [1, 0]]), _line([[0.2, 0.55], [0.8, 0.55]])]
		"R":
			var s := _line([[0, 0], [0, 1.6], [0.55, 1.6]])
			s.append_array(_arc(0.55, 1.2, 0.45, 0.4, 90, -90, 10))
			s.append(Vector2(0, 0.8))
			return [s, _line([[0.45, 0.8], [1, 0]])]
		"C": return [_arc(0.52, 0.8, 0.5, 0.8, 48, 312, 20)]
		"D":
			var s := _line([[0, 0], [0, 1.6], [0.35, 1.6]])
			s.append_array(_arc(0.35, 0.8, 0.65, 0.8, 90, -90, 16))
			s.append(Vector2(0, 0))
			return [s]
		"E": return [_line([[1, 1.6], [0, 1.6], [0, 0], [1, 0]]), _line([[0, 0.82], [0.72, 0.82]])]
		"G":
			var s := _arc(0.52, 0.8, 0.5, 0.8, 48, 360, 22)
			s.append(Vector2(0.55, 0.8))
			return [s]
		"M": return [_line([[0, 0], [0, 1.6], [0.5, 0.65], [1, 1.6], [1, 0]])]
		"O": return [_arc(0.5, 0.8, 0.5, 0.8, 90, 450, 24)]
		"V": return [_line([[0, 1.6], [0.5, 0], [1, 1.6]])]
		"T": return [_line([[0, 1.6], [1, 1.6]]), _line([[0.5, 1.6], [0.5, 0]])]
		"K": return [_line([[0, 0], [0, 1.6]]), _line([[1, 1.6], [0.06, 0.72]]), _line([[0.32, 0.96], [1, 0]])]
		"N": return [_line([[0, 0], [0, 1.6], [1, 0], [1, 1.6]])]
		"S":
			var s := _arc(0.5, 1.2, 0.48, 0.4, 25, 270, 14)
			s.append_array(_arc(0.5, 0.4, 0.48, 0.4, 90, -155, 14))
			return [s]
		"I": return [_line([[0.5, 0], [0.5, 1.6]])]
		"*":      # a star
			var s := PackedVector2Array()
			for i in 11:
				var r := 0.8 if i % 2 == 0 else 0.34
				s.append(Vector2(0.5 + r * sin(i * TAU / 10.0), 0.8 + r * cos(i * TAU / 10.0)))
			return [s]
		"!":      # a lightning bolt
			return [_line([[0.7, 1.6], [0.15, 0.7], [0.55, 0.7], [0.3, 0], [0.9, 0.95], [0.5, 0.95], [0.7, 1.6]])]
	return []


# Glass bends: a path's corners rounded.
func _rounded(pts: PackedVector2Array, rad := 0.13) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := pts.size()
	for i in n:
		if i == 0 or i == n - 1:
			out.append(pts[i])
			continue
		var a := pts[i - 1] - pts[i]
		var b := pts[i + 1] - pts[i]
		if a.normalized().dot(b.normalized()) < -0.94:      # (hardly a corner)
			out.append(pts[i])
			continue
		var ra := minf(rad, a.length() * 0.45)
		var rb := minf(rad, b.length() * 0.45)
		var p0 := pts[i] + a.normalized() * ra
		var p2 := pts[i] + b.normalized() * rb
		for k in 5:
			var f := k / 4.0
			out.append(p0.lerp(pts[i], f).lerp(pts[i].lerp(p2, f), f))
	return out


# A word in neon on a wall: at = its middle; normal = out of the wall; right = its right as one reads it; tall = its
# letters' height. states: one mark a letter - o lit, b buzzing, f dying, p pulsing, . dead. A lamp of its colour
# before it by what is lit (light: its energy with every letter lit; 0 none).
func _word(text: String, states: String, at: Vector3, normal: Vector3, right: Vector3, tall: float, colour: Color, energy: float, light: float, seed: int, shadows := false, board := true) -> void:
	var k := tall / 1.6
	var gap := 0.34 * k
	var widths: Array[float] = []
	var total := -gap
	for ch in text:
		var w := (0.55 if ch == " " else (0.4 if ch == "I" else 1.0)) * k
		widths.append(w)
		total += w + gap
	var up := normal.cross(right).normalized()
	var basis := Basis(right.normalized(), up, normal.normalized())
	if board:      # (its backing board, and the box its transformer sits in)
		var bm := Look.paint(Color(0.02, 0.02, 0.024), 0.5)
		var b := Look.box(self, Vector3(-total / 2.0 - 0.1, -tall / 2.0 - 0.09, 0.016), Vector3(total / 2.0 + 0.1, tall / 2.0 + 0.09, 0.03), bm, VIS)
		b.transform = Transform3D(basis, at + basis * b.position)
		var tb := Look.box(self, Vector3(total / 2.0 - 0.22, -tall / 2.0 - 0.2, 0.016), Vector3(total / 2.0 + 0.02, -tall / 2.0 - 0.09, 0.09), bm, VIS)
		tb.transform = Transform3D(basis, at + basis * tb.position)
	var x := -total / 2.0
	var lit_sum := Vector3.ZERO
	var lit_n := 0
	var lit_kind := STEADY
	var lit_seed := seed
	for i in text.length():
		var ch := text[i]
		var state := states[i] if i < states.length() else "."
		if ch != " ":
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for stroke in _glyph(ch):
				var pts := PackedVector3Array()
				# (the stroke's ends turn back into the board, as glass does)
				var path := _rounded(stroke as PackedVector2Array)
				pts.append(Vector3(x + path[0].x * k, path[0].y * k - tall / 2.0, 0.03))
				for p in path: pts.append(Vector3(x + p.x * k, p.y * k - tall / 2.0, 0.055))
				pts.append(Vector3(x + path[path.size() - 1].x * k, path[path.size() - 1].y * k - tall / 2.0, 0.03))
				Look.tube_into(st, pts, 0.0085, 6, Vector3(0.31, 0.17, 0.93))
			var mi := MeshInstance3D.new()
			mi.mesh = st.commit()
			mi.transform = Transform3D(basis, at)
			mi.layers = VIS
			var kind := {"o": STEADY, "b": BUZZ, "f": DYING, "p": PULSE}.get(state, -1) as int
			if kind < 0:
				mi.material_override = _glass
			else:
				var s := seed + (i if kind != STEADY else 0)
				mi.material_override = glow(colour, energy, kind, s)
				lit_sum += Vector3(x + widths[i] / 2.0, 0, 0)
				lit_n += 1
				if lit_n == 1 or kind == BUZZ:
					lit_kind = kind
					lit_seed = s
			add_child(mi)
		x += widths[i] + gap
	if lit_n > 0 and light > 0.0:
		var o := Look.omni(self, at + basis * (lit_sum / lit_n) + normal.normalized() * 0.4, colour, light, 5.5, LIT, shadows)
		o.light_specular = 0.3
		lamp(o, light * lit_n / maxf(1.0, text.replace(" ", "").length()) * 1.6, lit_kind, lit_seed)


# A band of neon along a wall from a to b (the wall's line, at the tube's height): lengths of tube with gaps at
# their brackets, most dead; gaps = stretches left out [from, to] (m along it: a sign, the doorway's frame).
func _band(a: Vector3, b: Vector3, normal: Vector3, colour: Color, seed: int, gaps := []) -> void:
	var along := (b - a).normalized()
	var total := (b - a).length()
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var d := 0.12
	var n := 0
	while d < total - 0.3:
		var l := minf(r.randf_range(1.05, 1.5), total - 0.12 - d)
		var skip := false
		for g in gaps:
			if d < g[1] and d + l > g[0]: skip = true
		var roll := r.randf()
		if not skip:
			var out := normal * 0.05
			var p0 := a + along * d
			var p1 := a + along * (d + l)
			var pts := PackedVector3Array([p0 + normal * 0.012, p0 + out + along * 0.02, p0 + out + along * 0.06, p1 + out - along * 0.06, p1 + out - along * 0.02, p1 + normal * 0.012])
			var mat: Material = _glass
			var kind := -1
			if roll < 0.13: kind = STEADY
			elif roll < 0.19: kind = BUZZ
			elif roll < 0.25: kind = DYING
			if kind >= 0:
				var s := seed * 10 + n if kind != STEADY else seed
				mat = glow(colour, 3.2, kind, s)
				if kind != DYING or r.randf() < 0.5:
					var o := Look.omni(self, (p0 + p1) / 2.0 + normal * 0.3 + Vector3(0, -0.1, 0), colour, 0.4, 3.4, LIT, false)
					o.light_specular = 0.2
					lamp(o, 0.4, kind, s)
			Look.tube(self, pts, 0.009, mat, VIS, 6, Vector3.UP)
			# (its brackets)
			for p in [p0 + along * 0.1, p1 - along * 0.1]:
				Look.box(self, p + Vector3(-0.012, -0.02, -0.012), p + Vector3(0.012, 0.02, 0.012) + normal * 0.045, Look.paint(Color(0.05, 0.05, 0.05), 0.5), VIS)
		d += l + 0.09
		n += 1


func _neon() -> void:
	# GAME OVER, high on the north wall over the row: GAME dead; OVER red, its V on its way out
	_word("GAME OVER", "....obfo.", P(5.2, 2.26, 0.016), Vector3(0, 0, 1), Vector3(1, 0, 0), 0.44, RED, 4.0, 1.5, 21, true)
	# TOKENS, over the change machine on the south wall: one letter left, one trying
	_word("TOKENS", ".o.f..", P(3.75, 2.1, deep - 0.016), Vector3(0, 0, -1), Vector3(-1, 0, 0), 0.26, AMBER, 3.6, 0.9, 31)
	# a bolt and two stars by the doorway, inside: the bolt still buzzes
	_word("*!*", ".b.", P(0.016, 2.25, 7.55), Vector3(1, 0, 0), Vector3(0, 0, -1), 0.46, CYAN, 3.6, 0.9, 41, false, false)
	# ARCADE, over the doorway on the corridor's side: what brings one in
	_word("ARCADE", "oob.oo", P(-0.2 - 0.016, door_h + 0.5, door_z), Vector3(-1, 0, 0), Vector3(0, 0, 1), 0.34, Color(1.0, 0.3, 0.12), 4.0, 1.1, 51, true)
	# THE BANDS round the room: pink over cyan; left out behind the signs, the Atari paint, over the doorway
	var e := 0.016
	for i in 2:
		var y: float = BAND_Y[i]
		var col: Color = [PINK, CYAN][i]
		_band(P(0, y, e), P(wide, y, e), Vector3(0, 0, 1), col, 100 + i)
		_band(P(wide - e, y, 0), P(wide - e, y, 7.6), Vector3(-1, 0, 0), col, 110 + i, [[4.3, 5.7]])
		_band(P(7.3, y, deep - e), P(0, y, deep - e), Vector3(0, 0, -1), col, 120 + i, [[4.5, 7.1]])
		_band(P(e, y, deep), P(e, y, 0), Vector3(1, 0, 0), col, 130 + i, [[1.8, 3.1]])


# --------------------------------------------------------------------------------------------- what stands in it

func _fixtures() -> void:
	# THE TOKEN HATCH (the south wall, west end): a counter out from the wall, its shutter down on it for good
	var front := Look.surface("wood_51", Color(0.5, 0.48, 0.5), 0.9)
	var top := Look.surface("plastic", Color(0.42, 0.36, 0.3), 1.0)
	_box(P(0.4, 0, 9.5), P(2.6, 0.98, deep - 0.03), front)
	_box(P(0.34, 0.98, 9.42), P(2.66, 1.02, deep - 0.03), top)
	_box(P(0.4, 0.0, 9.49), P(2.6, 0.1, 9.5), Look.paint(Color(0.02, 0.02, 0.02), 0.6))
	var sh := prop("rollershutter_window_01", P(4.5, 1.02, deep - 0.03), PI, 1.0, Vector2.ZERO, Vector3.ZERO, "rollershutter_window_01_graffiti")
	if sh == null: _box(P(0.45, 1.02, deep - 0.12), P(2.55, 2.87, deep - 0.03), Look.surface("shutter", Color(0.5, 0.5, 0.52), 1.0))
	else: dusty(sh, 0.45)
	arcade.solid(P(1.5, 0, deep), PI, 1.2, 0.62, 0.0)
	var reg := prop("CashRegister_01", P(2.1, 1.02, 9.72), PI + 0.25)
	if reg != null: dusty(reg, 0.7)
	var n := _art("notice_b")
	if n != null: card(self, pic_mat(n), P(1.2, 1.75, deep - 0.12), Vector3(0, 0.05, -1), Vector3(-1, 0.06, 0), Vector2(0.36, 0.27))
	# THE CHANGE MACHINE: a steel box on a plinth, its face a picture
	var steel := Look.paint(Color(0.17, 0.18, 0.19), 0.45, 0.7)
	_box(P(3.3, 0.0, 9.56), P(3.92, 1.6, deep - 0.03), steel)
	var cf := _art("change")
	if cf != null:
		var cm := pic_mat(cf, [], 0.5)
		card(self, cm, P(3.61, 0.86, 9.555), Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector2(0.6, 1.2))
	arcade.solid(P(3.61, 0, deep), PI, 0.34, 0.5, 0.0)
	# THE HIGH SCORE BOARD, on the west wall south of the doorway, hanging a little off true
	var sc := _art("scores")
	if sc != null: card(self, pic_mat(sc, [], 0.35), P(0.05, 1.68, 6.9), Vector3(1, 0, 0), Vector3(0, 0.035, -1), Vector2(0.92, 0.63))
	# on the walls: a clock that stopped, the alarm's call point, the fuse box, cameras
	prop("wall_clock", P(0.02, 2.2, 3.4), PI / 2.0, 1.15)
	prop("fire_alarm", P(0.02, 1.4, 4.05), PI / 2.0)
	prop("power_box_01", P(6.75, 1.5, deep - 0.07), PI)
	var cam := prop("security_camera_01", P(9.72, 2.78, 0.3), -PI * 0.75)
	if cam != null: dusty(cam, 0.6)
	prop("korean_fire_extinguisher_01", P(0.28, 0, 3.9), PI / 2.0)


func _rubbish() -> void:
	# by the doorway: the bin, its lid off, what missed it
	prop("metal_trash_can", P(0.5, 0, 6.25), 0.6, 1.0, Vector2.ZERO, Vector3(0.495, 0, 0), "metal_trash_can_rust")
	arcade.solid(P(0.5, 0, 6.25), 0.0, 0.3, 0.3, 0.3)
	for c in [[1.05, 6.6, 0.4], [1.3, 6.1, 2.0], [0.9, 5.95, 4.1], [4.1, 4.2, 1.0], [6.4, 5.9, 2.7], [8.3, 6.4, 5.0], [2.0, 1.25, 3.3], [5.1, 6.55, 0.2]]:
		prop("can_rusted", P(c[0], 0.06, c[1]), c[2], 1.0, Vector2(PI / 2.0, 0.0))
	# the corner past the row's end: bags, boxes, a crate
	prop("trashbag", P(9.45, 0, 0.55), 0.3)
	prop("trashbag", P(9.0, 0, 1.1), 2.1, 0.9)
	prop("trashbag", P(9.62, 0, 1.25), 4.0, 0.8)
	prop("cardboard_box_01", P(9.55, 0.0, 1.75), 0.2, 1.0)
	arcade.solid(P(9.35, 0, 1.0), 0.0, 0.62, 1.0, 1.0)
	# behind the south row: the back of the shop - boxes, crates, a bag, a stool on its side, the dropped sheet
	prop("cardboard_box_01", P(4.35, 0, 9.55), 0.15, 1.2)
	prop("cardboard_box_01", P(4.4, 0.41, 9.58), -0.3, 1.0)
	prop("cardboard_box_01", P(4.95, 0, 9.5), 1.2, 1.1)
	prop("plastic_crate_01", P(5.55, 0, 9.6), 0.1, 1.15)
	prop("plastic_crate_01", P(5.56, 0.3, 9.6), 0.5, 1.15)
	prop("trashbag", P(6.1, 0, 9.55), 1.0)
	prop("plastic_bottle_gallon", P(5.2, 0.07, 9.0), 0.6, 1.0, Vector2(0, PI / 2.0))
	arcade.solid(P(5.2, 0, deep), PI, 1.25, 0.85, 0.0)
	prop("metal_stool_01", P(2.9, 0.18, 8.6), 0.9, 1.0, Vector2(0, PI / 2.0))
	prop("bar_chair_round_01", P(0.75, 0, 8.95), 0.5)
	arcade.solid(P(0.75, 0, 8.95), 0.0, 0.28, 0.28, 0.28)
	# the cabinet somebody was working on (arcade.gd stands it by the ladder): the ladder, the toolbox, a board out
	# of it, the sack truck that brought it there
	prop("wooden_ladder", P(6.35, 0, 8.55), 0.35, 1.45)
	arcade.solid(P(6.35, 0, 8.55), 0.35, 0.5, 0.4, 0.4)
	prop("metal_toolbox", P(5.75, 0, 8.75), -0.7)
	prop("screwdriver", P(5.5, 0.012, 8.45), 1.9, 1.0, Vector2(PI / 2.0, 0.0))
	prop("circuit_board", P(5.25, 0.012, 8.72), 0.5, 0.8)
	prop("hand_truck", P(6.95, 0, 6.95), -2.2)
	arcade.solid(P(6.95, 0, 6.95), -2.2, 0.32, 0.5, 0.2)
	prop("cigarette_pack", P(5.95, 0.01, 8.3), 1.1, 1.0, Vector2(PI / 2.0, 0.0))
	# THE WORK LAMP: a bulb on a flex down through the hole, left on
	var hang := P(6.05, 3.4, 8.05)
	var bulb := hang + Vector3(0.25, -1.3, 0.1)
	var warm := Color(1.0, 0.7, 0.4)
	_box(bulb + Vector3(-0.018, 0.035, -0.018), bulb + Vector3(0.018, 0.09, 0.018), Look.paint(Color(0.03, 0.03, 0.03), 0.5))
	var b := MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = 0.032
	bm.height = 0.075
	b.mesh = bm
	b.material_override = glow(warm, 9.0, BUZZ, 71)
	b.position = bulb
	b.layers = VIS
	add_child(b)
	var wl := Look.omni(self, bulb + Vector3(0, -0.05, 0), warm, 1.1, 5.5, LIT)
	wl.light_volumetric_fog_energy = 0.8
	lamp(wl, 1.1, BUZZ, 71)
	# a rat, where the bags are
	prop("street_rat", P(8.55, 0, 1.35), 2.4, 1.5)
	# the tokens that rolled under things and stayed: by the change machine
	var tok := _art("token")
	var gold := Look.paint(Color(0.55, 0.42, 0.14), 0.4, 0.9)
	for i in 9:
		var at := P(3.2 + rng.randf_range(-0.5, 1.1), 0.0015, 9.25 - rng.randf_range(0.0, 0.9))
		var c := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0125
		cm.bottom_radius = 0.0125
		cm.height = 0.003
		cm.radial_segments = 12
		c.mesh = cm
		c.material_override = gold
		c.position = at
		c.layers = VIS
		add_child(c)
		if tok != null: card(self, pic_mat(tok, [], 0.4), at + Vector3(0, 0.002, 0), Vector3.UP, Vector3(cos(i * 1.7), 0, sin(i * 1.7)), Vector2(0.025, 0.025))
	# paper on the floor: old notices, flat cardboard
	var papers := [["notice_a", 2.3, 3.6, 0.5, 0.26], ["notice_c", 7.1, 4.4, 2.0, 0.25], ["notice_b", 4.6, 6.3, 3.6, 0.24]]
	for p in papers:
		var t := _art(p[0])
		if t != null: card(self, pic_mat(t), P(p[1], 0.004, p[2]), Vector3.UP, Vector3(cos(p[3]), 0, sin(p[3])), Vector2(p[4], p[4] * 0.75))
	var cb := _decal_tex("cardboard")
	if cb != null:
		for p in [[0, 0, 1.7, 7.9, 0.3, 0.42], [3, 1, 8.9, 2.3, 1.4, 0.38], [1, 2, 5.9, 9.2, 2.6, 0.45], [2, 0, 4.3, 8.9, 4.0, 0.34], [3, 3, 9.2, 6.9, 5.2, 0.3]]:
			card(self, pic_mat(cb, [p[0], p[1], 4, 4]), P(p[2], 0.003 + 0.0005 * p[0], p[3]), Vector3.UP, Vector3(cos(p[4]), 0, sin(p[4])), Vector2(p[5], p[5]))


# ----------------------------------------------------------------------------------------------------- the decals

# A decal on the room's own surfaces: on = "floor", "ceil", or a wall ("n", "s", "e", "w"); at = (X, Z) on the floor
# or ceiling, (along the wall, height) on a wall - along a wall: its X (n, s) or Z (e, w); turn = about the surface's
# normal (floor and ceiling).
func mark(tex: Texture2D, on: String, at: Vector2, size: Vector2, turn := 0.0, tint := Color(1, 1, 1, 1)) -> Decal:
	if tex == null: return null
	var pos := Vector3.ZERO
	var normal := Vector3.UP
	var right := Vector3.RIGHT
	match on:
		"floor":
			pos = P(at.x, 0.0, at.y)
			right = Vector3(cos(turn), 0, sin(turn))
		"ceil":
			pos = P(at.x, CEIL, at.y)
			normal = Vector3.DOWN
			right = Vector3(cos(turn), 0, sin(turn))
		"n":
			pos = P(at.x, at.y, 0.015)
			normal = Vector3(0, 0, 1)
			right = Vector3(1, 0, 0)
		"s":
			pos = P(at.x, at.y, deep - 0.015)
			normal = Vector3(0, 0, -1)
			right = Vector3(-1, 0, 0)
		"e":
			pos = P(wide - 0.015, at.y, at.x)
			normal = Vector3(-1, 0, 0)
			right = Vector3(0, 0, 1)
		"w":
			pos = P(0.015, at.y, at.x)
			normal = Vector3(1, 0, 0)
			right = Vector3(0, 0, -1)
	return Look.decal(self, tex, pos, normal, right, size, SHELL, VIS, 0.09, tint)


func _decals() -> void:
	# THE CARPET: worn pale down the aisle from the doorway and where people stood at the machines that mattered
	var wear := _art("wear")
	mark(wear, "floor", Vector2(2.9, door_z), Vector2(5.6, 1.5), 0.0)
	mark(wear, "floor", Vector2(7.6, door_z), Vector2(4.4, 1.7), 0.05)
	mark(wear, "floor", Vector2(8.85, 5.0), Vector2(2.6, 1.3), PI / 2.0)          # before Akka Arrh and I, Robot
	mark(wear, "floor", Vector2(5.0, 1.45), Vector2(7.2, 1.1), 0.0)               # along the north row
	mark(wear, "floor", Vector2(1.3, 1.5), Vector2(1.5, 1.0), 0.3, Color(1, 1, 1, 0.85))   # before Pong
	mark(wear, "floor", Vector2(4.3, 6.3), Vector2(3.4, 1.0), 0.0, Color(1, 1, 1, 0.8))    # along the south row
	# spills, long dried
	var sa := _art("stain_a")
	var sb := _art("stain_b")
	var sc := _art("stain_c")
	for s in [[sa, 3.6, 4.6, 0.9, 0.4], [sb, 6.2, 5.6, 1.3, 2.0], [sc, 1.9, 2.2, 0.7, 4.0], [sa, 7.6, 2.9, 1.1, 5.2], [sb, 2.6, 7.6, 1.4, 1.1],
			[sc, 5.0, 8.4, 1.0, 3.0], [sb, 8.7, 3.9, 0.8, 0.2], [sa, 0.9, 6.2, 1.0, 2.5], [sc, 6.4, 1.4, 0.6, 1.7], [sa, 4.6, 2.0, 0.8, 3.9]]:
		mark(s[0], "floor", Vector2(s[1], s[2]), Vector2(s[3], s[3]), s[4], Color(1, 1, 1, 0.85))
	# gum, trodden flat: thickest where people queued
	var g1 := _decal_tex("gum_01")
	var g2 := _decal_tex("gum_02")
	mark(g1, "floor", Vector2(1.6, 5.0), Vector2(2.6, 2.6), 0.3, Color(0.62, 0.6, 0.56, 0.9))
	mark(g2, "floor", Vector2(8.4, 5.1), Vector2(2.4, 2.4), 1.2, Color(0.55, 0.52, 0.5, 0.85))
	mark(g1, "floor", Vector2(4.8, 1.6), Vector2(3.0, 3.0), 2.4, Color(0.6, 0.58, 0.55, 0.8))
	mark(g2, "floor", Vector2(4.6, 7.0), Vector2(2.8, 2.8), 4.0, Color(0.5, 0.48, 0.46, 0.8))
	# THE WALLS: the stripes that ran round the room (where the walls are bare enough to carry them)
	var mural := _art("mural")
	mark(mural, "s", Vector2(3.7, 1.72), Vector2(7.3, 1.82), 0.0, Color(1, 1, 1, 0.9))
	mark(mural, "w", Vector2(8.0, 1.72), Vector2(4.4, 1.5), 0.0, Color(1, 1, 1, 0.9))
	mark(mural, "w", Vector2(2.1, 1.72), Vector2(4.2, 1.5), 0.0, Color(1, 1, 1, 0.9))
	mark(mural, "e", Vector2(1.1, 2.0), Vector2(2.2, 0.75), 0.0, Color(1, 1, 1, 0.8))
	# ATARI, painted on the east wall over its two machines
	mark(_art("atari"), "e", Vector2(5.0, 2.4), Vector2(0.92, 1.15))
	# damp down the walls from the ceiling, rust from the fixings, the corners worst
	var leaks := [_decal_tex("leak_01"), _decal_tex("leak_03"), _decal_tex("leak_04"), _decal_tex("leak_08")]
	var k := 0
	for l in [["n", 1.0, 2.0, 1.1], ["n", 4.4, 2.2, 1.0], ["n", 7.9, 2.0, 1.0], ["n", 9.3, 1.9, 1.3], ["e", 0.9, 2.0, 1.2], ["e", 3.3, 2.2, 0.9], ["e", 6.7, 2.2, 0.9],
			["e", 8.3, 2.1, 1.6], ["e", 9.4, 1.9, 1.3], ["s", 8.2, 2.1, 1.5], ["s", 9.3, 1.9, 1.4], ["s", 5.2, 2.2, 1.0], ["s", 0.6, 2.1, 1.2], ["w", 9.2, 2.0, 1.2],
			["w", 7.9, 2.2, 0.9], ["w", 1.4, 2.1, 1.1], ["w", 0.5, 2.0, 1.3]]:
		var tall: float = l[3]
		mark(leaks[k % leaks.size()], l[0], Vector2(l[1], CEIL - tall / 2.0), Vector2(2.0, tall), 0.0, Color(0.85, 0.8, 0.7, 0.9))
		k += 1
	var rust := _decal_tex("leak_06")
	for l in [["n", 3.0, 1.9], ["e", 2.6, 1.9], ["s", 6.9, 1.25], ["w", 3.4, 1.75], ["s", 4.1, 2.0]]:
		mark(rust, l[0], Vector2(l[1], l[2] - 0.05), Vector2(0.24, 0.95), 0.0, Color(1, 1, 1, 0.8))
	# tags, in marker, where nobody was looking
	var tags := _decal_tex("graffiti")
	if tags != null:
		card(self, pic_mat(tags, [1, 0, 4, 4], 0.9, 0.42), P(wide - 0.032, 1.45, 8.9), Vector3(-1, 0, 0), Vector3(0, 0.12, 1), Vector2(0.7, 0.7))
		card(self, pic_mat(tags, [3, 2, 4, 4], 0.9, 0.42), P(7.345, 1.5, 9.0), Vector3(-1, 0, 0), Vector3(0, -0.08, 1), Vector2(0.6, 0.6))
		card(self, pic_mat(tags, [0, 3, 4, 4], 0.9, 0.42), P(0.032, 1.5, 1.2), Vector3(1, 0, 0), Vector3(0, 0.05, -1), Vector2(0.75, 0.75))
	# THE CEILING: water marks across the tiles, worst round the holes
	var ra := _art("ring_a")
	var rb := _art("ring_b")
	for c in [[ra, 5.3, 8.6, 1.5, 0.4], [rb, 7.2, 7.4, 1.2, 2.0], [ra, 3.3, 3.6, 1.3, 3.1], [rb, 2.2, 2.9, 1.0, 1.0], [ra, 8.6, 8.4, 1.3, 5.0], [rb, 9.3, 9.5, 0.9, 0.7],
			[ra, 1.2, 8.1, 1.1, 2.2], [rb, 7.9, 1.3, 1.2, 4.4], [ra, 4.7, 4.7, 0.9, 1.6], [rb, 0.9, 4.2, 0.8, 5.5]]:
		mark(c[0], "ceil", Vector2(c[1], c[2]), Vector2(c[3], c[3]), c[4], Color(1, 1, 1, 0.9))


# ------------------------------------------------------------------------------------------------------- Polybius

# What surrounds Polybius, from where its cabinet stands: foot = the middle of its base, front = the way it faces,
# screen = its screen's middle, size = its box.
func polybius(foot: Vector3, front: Vector3, screen: Vector3, size: Vector3) -> void:
	var side := Vector3.UP.cross(front).normalized()      # (its left, as one faces it: the picture's right)
	var before := foot + front * (size.z / 2.0)           # the foot of its front
	# THE STAIN: under the cabinet's foot and out before it. Its picture's top lies at the cabinet.
	var worn := _art("wear")
	if worn != null: Look.decal(self, worn, before + front * 0.55, Vector3.UP, front, Vector2(1.5, 1.05), SHELL, VIS, 0.09, Color(1, 1, 1, 0.6))
	var blood := _art("blood")
	if blood != null:
		var d := Look.decal(self, blood, before + front * 0.6 + side * 0.1, Vector3.UP, side, Vector2(1.7, 1.7), SHELL, VIS, 0.09, Color(1, 1, 1, 0.96))
		d.sorting_offset = 1.0
	# what the cleaner left: the sign, the bleach on its side, the spray
	prop("WetFloorSign_01", before + front * 1.5 - side * 0.75, atan2(front.x, front.z) + 0.5)
	arcade.solid(before + front * 1.5 - side * 0.75, 0.0, 0.05, 0.05, 0.05)
	prop("bleach_bottle", before + front * 0.5 + side * 1.0 + Vector3(0, 0.035, 0), 0.8, 1.0, Vector2(0, PI / 2.0))
	prop("all_purpose_cleaner", before + front * 0.15 + side * 0.98, 2.2)
	prop("plastic_broom", before + front * 0.1 - side * 0.68, atan2(side.x, side.z))
	prop("dustpan", before + front * 0.35 - side * 0.9, 1.0)
	arcade.solid(before + front * 0.1 - side * 0.9, 0.0, 0.2, 0.3, 0.6)      # (the broom's side of the cabinet)
	arcade.solid(before + front * 0.3 + side * 0.98, 0.0, 0.1, 0.3, 0.8)     # (the bottles')
	# the notice that fell off it
	var note := _art("notice_d")
	if note != null: card(self, pic_mat(note), before + front * 0.95 - side * 0.5 + Vector3(0, 0.004, 0), Vector3.UP, (front * 0.4 + side).normalized(), Vector2(0.3, 0.225))
	# the tape that barred the way: a length still stuck to the partition's post, the rest on the floor
	var tape := _decal_tex("tape_hazard")
	if tape != null:
		var tm := pic_mat(tape, [], 0.6)
		var post := P(7.42, 0, 7.665)
		var hang := card(self, tm, post + Vector3(0.02, 0.72, 0), Vector3(0, 0, -1), Vector3(0.09, -1, 0), Vector2(0.62, 0.075))
		hang.rotation.z += 0.0
		card(self, tm, post + Vector3(0.42, 0.005, -0.12), Vector3.UP, Vector3(1, 0, -0.35), Vector2(0.9, 0.075))
		card(self, tm, P(9.5, 0.005, 7.62), Vector3.UP, Vector3(1, 0, 0.5), Vector2(0.7, 0.075))
		card(self, tm, P(wide - 0.034, 0.9, 7.66), Vector3(-1, 0, 0), Vector3(0.1, -1, 0.06), Vector2(0.38, 0.075))
	# ITS LIGHT: its own green before it; over it one batten, dying, cold; a hole in the ceiling, cables down
	var og := Look.omni(self, screen + front * 0.45 + Vector3(0, 0.25, 0), SICK, 0.8, 4.6, LIT)
	og.light_specular = 0.4
	og.light_volumetric_fog_energy = 1.4
	lamp(og, 0.75, PULSE, 61)
	_fitting(Vector3(before.x, CEIL - 0.008, before.z) + front * 0.75 - side * 0.3, atan2(side.x, side.z) + PI / 2.0, DYING, 63, Color(0.75, 0.95, 1.0), 1.5, 0.9, false, true)
	var rubber := Look.paint(Color(0.02, 0.02, 0.022), 0.6)
	_cable(P(9.05, 3.4, 9.1), 1.5, Vector3(0.12, 0, -0.2), rubber, 0.006)
	_cable(P(9.2, 3.4, 8.95), 0.8, Vector3(-0.15, 0, 0.1), rubber, 0.004)
	_cable(P(8.95, 3.4, 9.3), 1.1, Vector3(0.2, 0, 0.05), Look.paint(Color(0.3, 0.05, 0.04), 0.5), 0.004)
	# THE CAMERA on it: high on the partition, its light still on
	var cam_at := P(7.56, 2.72, 8.0)
	var to := screen - cam_at
	var cam := prop("security_camera_01", cam_at, atan2(to.x, to.z) + PI)
	var led := MeshInstance3D.new()
	var lm := SphereMesh.new()
	lm.radius = 0.006
	lm.height = 0.012
	led.mesh = lm
	led.material_override = glow(Color(1.0, 0.05, 0.03), 8.0, PULSE, 67)
	led.position = cam_at + to.normalized() * 0.2 + Vector3(0, 0.1, 0)
	led.layers = VIS
	add_child(led)
	if cam != null: dusty(cam, 0.35)


# A working cabinet's screen lights what stands before it.
func screen_glow(screen: Vector3, front: Vector3, colour: Color, energy: float, seed: int) -> void:
	var o := Look.omni(self, screen + front * 0.4, colour, energy, 3.2, LIT, false)
	o.light_specular = 0.3
	lamp(o, energy, PULSE, seed)
