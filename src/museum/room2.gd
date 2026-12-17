# The museum's second room (owner 2026-12-15, a block-out): "Yak's Peruvian years" - the rest of the 8-bit era.
#
# Out of the Sheep in Space corridor the way BENDS LEFT, a quarter turn, into the room. On the bend's outer wall is
# CIPPY (Ancipital's and Syncro's goat-man: Museum\cippy.png, cut out of Batalyx's Cippy on the Run), facing the way
# we go, turning through the rainbow and lighting the bend.
# The room is large, tall and square, with NO ROOF: a starfield. Cool blues and rich purples. Its far wall is one
# screen of PSYCHEDELIA playing by itself (the 1984 program, the stick moved for it).
# Round the walls: Ancipital, Iridis Alpha, Return of the Mutant Camels, and Mama Llama with room about it for the
# Zzap! review and Jeff's answer (placeholders).
#
# THE BATALYX PANOPTICON, the centrepiece. In the middle stands the Batalyx artwork. A on it: the art goes, four
# walls rise out of the floor and a ceiling comes down on wires - a box round the visitor, each of its six faces a
# screen with one of Batalyx's sub-games: Hallucin-O-Bomblets, AMC II, Iridis Base and Cippy on the Run on the walls,
# Syncro II on the ceiling, Psychedelia on the floor. They are ONE GAME (owner: a playthrough is all of them at
# once, each knowing the others' completion): one Batalyx runs; picking a face (A, looking at it) is the game's own
# switch to that sub-game (the key our RB ring types: exhibit.want_sub), the view pulled to that face; L3 is the
# pause (the game held) and leaves that face showing its LAST PICTURE, ready to carry on. L3 twice more, not
# playing: the box goes back into the floor and the ceiling. The far wall's Psychedelia is off while the box is up.
extends Node3D

const Exhibit := preload("res://exhibit.gd")
const Screen := preload("res://screen.gd")

const BEND_H := 9.0                 # the bend's walls
const WALL_H := 20.0                # the room's
const SIZE := 40.0                  # the room, square
const DOOR_W := 1.2                  # the small door in the middle of the Psychedelia wall (room3.gd: the way on)
const DOOR_H := 2.15
const BOX := 12.0                   # the Panopticon: this square, BOX_H high (its walls 4 : 3)
const BOX_H := 9.0
const RISE := 3.5                   # seconds up, and down
const NAMES := ["HALLUCIN-O-BOMBLETS", "AMC II", "IRIDIS BASE", "CIPPY ON THE RUN", "SYNCRO II", "PSYCHEDELIA"]
const DEMOS := [["1986", "SYNCRO", "syncro_c64_native"], ["1986", "TAURUS / TORUS", "torus_c64_native"],
	["1986", "TAURUS / TORUS TWO", "torus_two_c64_native"]]   # (years: to check)
const GAMES := [                    # year, title, retro8's id, the wall (0 north, 1 south, 2 east), along it (0..1)
	["1984", "ANCIPITAL", "ancipital_c64_native", 0, 0.3],
	["1986", "IRIDIS ALPHA", "iridis_alpha_c64_native", 0, 0.7],
	["1987", "RETURN OF THE MUTANT CAMELS", "romc_c64_native", 1, 0.25],
	["1985", "MAMA LLAMA", "mama_llama_c64_native", 1, 0.7],
	["1987", "VOIDRUNNER", "voidrunner_c16_native", 2, 0.0],   # (the wall we come in by, south of the way in)
	["", "", "", 3, 0.0],                                      # (... and north of it: DEMOS, three on one screen - X)
]

enum Pano { DOWN, RISING, UP, DROPPING }

var main: Node
var c := Vector2.ZERO               # the bend's centre (x, z)
var r_in := 4.0
var r_out := 12.0
var east := 0.0                     # the room: its east wall's x, its middle's z
var mid_z := 0.0
var middle := Vector3.ZERO          # ... and the Panopticon's place
var cippy_mat: ShaderMaterial
var cippy_lamp: OmniLight3D
var psy: Exhibit                    # the far wall's Psychedelia
var psy_mat: ShaderMaterial
var psy_away := 0.0
# THE WALL'S LIGHT (owner 2026-12-16: the Psychedelia wall should light the room): PSY_GRID lamps before it, each the
# colour of its part of the picture, read every few frames while the program runs; out with it
const PSY_GRID := Vector2i(4, 2)
const PSY_POWER := 60.0
var psy_lamps: Array[OmniLight3D] = []
var psy_cells: Array[Vector2] = []    # each lamp's place in the picture (u, v)
var psy_now: Array[Color] = []
var bx: Exhibit                     # the Panopticon's Batalyx
var portrait: Node3D
var box: Node3D
var walls: Array[Node3D] = []       # the four that rise
var lid: Node3D                     # the ceiling, on its wires
var face_mat: Array[ShaderMaterial] = []   # the six faces (the sub-game's number - 1)
var face_tex: Array[ImageTexture] = []     # ... each one's last picture
var face_seen: Array[bool] = []
var pulse_tex: Array[ImageTexture] = []    # a face with no picture yet: colour pulsing up it
var pulse_img: Image
var pano := Pano.DOWN
var t := 0.0
var cur := 0                        # the face being played (1-6; 0: none)
var tour := 0                       # (the box coming up: each sub-game visited once for its first picture)
var tour_wait := 0
var leave_until := 0.0              # L3 once: again before this to leave
var prompt := ""
var here := false                   # the visitor is in the bend or the room
var auto := ""                      # (tests: --x=pano, --x=face1..6)
var frames := 0


func setup(main_: Node, vault_x: float, vault_r: float, ze: float, ud: String, loops: String, port: int) -> void:
	main = main_
	r_in = vault_r
	r_out = vault_r * 3.0
	c = Vector2(vault_x - vault_r * 2.0, ze)
	east = c.x - 2.0
	mid_z = ze - vault_r * 2.0
	middle = Vector3(east - SIZE / 2.0, 0, mid_z)
	_build(vault_x, ze)
	_build_cippy()
	_build_psychedelia(ud, port)
	_build_games(ud, loops, port + 2)
	_build_panopticon(ud, port + 1)


# ------------------------------------------------------------------------------------------------- the building

func _mat(colour: Color, rough := 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	return m


func _box(size: Vector3, at: Vector3, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = at
	(parent if parent != null else self).add_child(mi)
	return mi


# A wall along a quarter circle about the bend's centre, seen from both sides.
func _arc(radius: float, height: float, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 32
	for i in N:
		var q: Array = []
		for k in [i, i + 1]:
			var a: float = PI / 2.0 * float(k) / N
			q.append(Vector3(c.x + radius * cos(a), 0, c.y - radius * sin(a)))
		var n: Vector3 = (Vector3(c.x, 0, c.y) - (q[0] + q[1]) / 2.0).normalized()
		var pts := [q[0], q[1], q[1] + Vector3(0, height, 0), q[0] + Vector3(0, height, 0)]
		for j in [0, 1, 2, 0, 2, 3]:
			st.set_normal(n)
			st.add_vertex(pts[j])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	add_child(mi)


func _lamp(at: Vector3, colour: Color, energy: float, reach: float) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.position = at
	o.light_color = colour
	o.light_energy = energy
	o.omni_range = reach
	o.omni_attenuation = 1.3
	o.light_specular = 0.0   # (no lamp as a point in the polished floor: only the screens show there - owner 2026-12-16)
	add_child(o)
	o.light_cull_mask = 0xFFFFF & ~4   # (not the bedroom's things, render layer 3: room3.gd - lamps shine through walls)
	return o


func _build(vault_x: float, ze: float) -> void:
	var wall := _mat(Color(0.2, 0.17, 0.42))          # rich purple
	wall.cull_mode = BaseMaterial3D.CULL_DISABLED
	var deep := _mat(Color(0.1, 0.12, 0.3))           # the bend: a deeper blue
	deep.cull_mode = BaseMaterial3D.CULL_DISABLED
	# (owner 2026-12-16: the floor showed no light from the screens - it was near black; then a dark blue-grey polish;
	# now the hall's concrete (owner 2026-12-16: "the same as in the first room") - floor.gdshader without its picture
	# of the Gridrunner wall; the screens show in it through main.gd's reflections)
	var floor_mat := ShaderMaterial.new()
	floor_mat.shader = load("res://floor.gdshader") as Shader
	floor_mat.set_shader_parameter("reflect_gain", 0.0)
	floor_mat.set_shader_parameter("albedo_gain", 0.3)   # (this room's lamps are far stronger than the hall's)
	floor_mat.set_shader_parameter("rough_gain", 0.6)
	# the bend and the throat into the room
	# (the joins: the bend's floor from the corridor's floor's end to the room's floor's edge, nothing sharing a plane)
	_box(Vector3(r_out + 2.0, 0.2, r_out - 0.2), Vector3(c.x - 2.0 + (r_out + 2.0) / 2.0, -0.1, ze - 0.4 - (r_out - 0.2) / 2.0), floor_mat)
	_arc(r_out, BEND_H, deep)
	_arc(r_in, BEND_H, deep)
	for z in [ze - r_out - 0.15, ze - r_in + 0.15]:
		_box(Vector3(1.6, BEND_H - 0.02, 0.3), Vector3(c.x - 0.8, BEND_H / 2.0 - 0.01, z), deep)
	# the corridor's end seen from the bend: the wall over its arch
	_box(Vector3(r_in * 2.0, BEND_H - r_in, 0.3), Vector3(vault_x, r_in + (BEND_H - r_in) / 2.0, ze + 0.15), deep)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 32
	for i in N:
		var q: Array = []
		for k in [i, i + 1]:
			var a: float = PI * float(k) / N
			q.append(Vector3(vault_x - r_in * cos(a), r_in * sin(a), ze))
		var pts := [q[0], q[1], Vector3(q[1].x, r_in, ze), Vector3(q[0].x, r_in, ze)]
		for j in [0, 2, 1, 0, 3, 2]:
			st.set_normal(Vector3(0, 0, -1))
			st.add_vertex(pts[j])
	var arch := MeshInstance3D.new()
	arch.mesh = st.commit()
	arch.material_override = deep
	add_child(arch)
	# the room: floor and four walls, the east one open at the throat
	_box(Vector3(SIZE, 0.2, SIZE), Vector3(middle.x, -0.1, mid_z), floor_mat)
	_box(Vector3(SIZE + 0.8, WALL_H, 0.4), Vector3(middle.x, WALL_H / 2.0, mid_z - SIZE / 2.0 - 0.2), wall)
	_box(Vector3(SIZE + 0.8, WALL_H, 0.4), Vector3(middle.x, WALL_H / 2.0, mid_z + SIZE / 2.0 + 0.2), wall)
	# (the far wall, a small door in its middle)
	var half := (SIZE - DOOR_W) / 2.0
	for sgn in [-1.0, 1.0]:
		_box(Vector3(0.4, WALL_H, half), Vector3(east - SIZE - 0.2, WALL_H / 2.0, mid_z + sgn * (DOOR_W / 2.0 + half / 2.0)), wall)
	_box(Vector3(0.4, WALL_H - DOOR_H, DOOR_W), Vector3(east - SIZE - 0.2, DOOR_H + (WALL_H - DOOR_H) / 2.0, mid_z), wall)
	var side := (SIZE - r_in * 2.0) / 2.0
	for s in [-1.0, 1.0]:
		_box(Vector3(0.4, WALL_H, side), Vector3(east + 0.2, WALL_H / 2.0, mid_z + s * (r_in + side / 2.0)), wall)
	_box(Vector3(0.4, WALL_H - BEND_H, r_in * 2.0), Vector3(east + 0.2, BEND_H + (WALL_H - BEND_H) / 2.0, mid_z), wall)
	# no roof: the stars - points at every height from just over the walls to far up (they slide past each other as
	# the visitor walks), each sized to its distance
	var stars := MultiMesh.new()
	stars.transform_format = MultiMesh.TRANSFORM_3D
	stars.use_colors = true
	var dot := QuadMesh.new()
	dot.size = Vector2(1, 1)
	stars.mesh = dot
	const STARS := 3600
	stars.instance_count = STARS
	var rng := RandomNumberGenerator.new()
	rng.seed = 1984
	for i in STARS:
		var up := rng.randf_range(0.12, 1.0)
		var round := rng.randf() * TAU
		var far := rng.randf_range(60.0, 1300.0) * (0.35 + 0.65 * rng.randf())
		var dir := Vector3(cos(round) * sqrt(1.0 - up * up), up, sin(round) * sqrt(1.0 - up * up))
		var size := far * rng.randf_range(0.0016, 0.0042)
		var at := Vector3(middle.x, 0, mid_z) + dir * far
		# (some stray down into the first hall - kept, owner 2026-12-15: "really cool" - but none in the space before
		# the Gridrunner wall: its screen is 16.6 m wide at the hall's north end, z = -32, played from 17 m back)
		if absf(at.x) < 10.5 and at.y < 15.0 and at.z > -33.0 and at.z < 6.0:
			size = 0.0
		stars.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * size), at))
		var tint := Color(0.7, 0.8, 1.0).lerp(Color(1.0, 0.85, 0.95), rng.randf()) * rng.randf_range(0.5, 1.6)
		stars.set_instance_color(i, tint)
	var sky := MultiMeshInstance3D.new()
	sky.multimesh = stars
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.vertex_color_use_as_albedo = true
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.billboard_keep_scale = true
	sm.albedo_color = Color(2.2, 2.2, 2.2)
	sky.material_override = sm
	sky.extra_cull_margin = 4000.0
	add_child(sky)
	# (the hall stands beyond the bend: black before it, so it is no shape against the stars)
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color(0, 0, 0)
	_box(Vector3(52.0, 15.0, 0.2), Vector3(-0.8, r_in + 0.3 + 7.5, ze + r_out + 3.6), black)
	# cool blues and rich purples
	for p in [[-0.3, -0.3, Color(0.25, 0.35, 1.0)], [0.3, -0.3, Color(0.6, 0.2, 1.0)], [-0.3, 0.3, Color(0.6, 0.2, 1.0)], [0.3, 0.3, Color(0.25, 0.35, 1.0)]]:
		_lamp(Vector3(middle.x + p[0] * SIZE, 9.0, mid_z + p[1] * SIZE), p[2], 7.0, 34.0)
	_lamp(Vector3(c.x + 1.0, 6.0, mid_z), Color(0.3, 0.3, 1.0), 2.5, 16.0)
	_lamp(Vector3(middle.x, 15.0, mid_z), Color(0.45, 0.3, 1.0), 5.0, 40.0)


func _build_cippy() -> void:
	var file := _museum_file("cippy.png")
	var img := Image.load_from_file(file) if FileAccess.file_exists(file) else null
	if img == null: return
	var quad := QuadMesh.new()
	var high := 5.2
	quad.size = Vector2(high * img.get_width() / img.get_height(), high)
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	cippy_mat = ShaderMaterial.new()
	cippy_mat.shader = load("res://sprite.gdshader") as Shader
	cippy_mat.set_shader_parameter("shape", ImageTexture.create_from_image(img))
	mi.material_override = cippy_mat
	# on the outer wall, half way round, facing the bend's middle
	var out := Vector3(cos(PI / 4.0), 0, -sin(PI / 4.0))
	mi.position = Vector3(c.x, 4.6, c.y) + out * (r_out - 0.25)
	mi.rotation.y = atan2(-out.x, -out.z)
	add_child(mi)
	cippy_lamp = _lamp(Vector3(c.x, 4.6, c.y) + out * (r_out - 3.0), Color(1, 1, 1), 4.0, 16.0)


func _museum_file(name: String) -> String:
	return ProjectSettings.globalize_path("res://").path_join("../../Museum").simplify_path().path_join(name)


# The far wall: PSYCHEDELIA over all of it - the 1984 program itself (owner 2026-12-15: "the main full-fat psych
# with the cool pixels", not Batalyx's sub-game), retro8's psychedelia_c64_native, the stick moved for it. The wall
# is wider than the picture's shape: the picture's middle band, as wide as the wall, never stretched.
func _build_psychedelia(ud: String, port: int) -> void:
	# (owner 2026-12-15: more of CRT++'s trails on this wall - the look's shared defaults are length 0.2, trails 0.2)
	psy = Exhibit.new("psychedelia_c64_native", port, ud.path_join("room2_psychedelia"), "1280x960",
		PackedStringArray(["--set=crt_psy_length=0.75", "--set=crt_psy_trails=0.85"]))
	psy.asleep = true
	psy_mat = ShaderMaterial.new()
	psy_mat.shader = load("res://screen.gdshader") as Shader
	psy_mat.set_shader_parameter("picture", psy.picture)
	psy_mat.set_shader_parameter("uv_at", Vector2(0, 0.15))
	psy_mat.set_shader_parameter("uv_size", Vector2(1, 0.7))
	psy_mat.set_shader_parameter("gain", 1.8)
	# the picture in three parts round the door (each its own part of the picture; psy_mat is the first's)
	var w := SIZE - 2.0
	var h := w * 0.75 * 0.7
	var top := 0.05 + h
	var frame := 0.12   # (the door's dark frame, in the picture's place)
	var parts := [[mid_z + DOOR_W / 2.0 + frame, mid_z + w / 2.0, 0.05, top], [mid_z - w / 2.0, mid_z - DOOR_W / 2.0 - frame, 0.05, top],
		[mid_z - DOOR_W / 2.0 - frame, mid_z + DOOR_W / 2.0 + frame, DOOR_H + frame, top]]
	for k in parts.size():
		var z0: float = parts[k][0]
		var z1: float = parts[k][1]
		var y0: float = parts[k][2]
		var y1: float = parts[k][3]
		var m := psy_mat if k == 0 else psy_mat.duplicate() as ShaderMaterial
		# (the wall faces east: the picture's left is at the south end, z = mid_z + w / 2 ... its right at the north)
		var u0 := (mid_z + w / 2.0 - z1) / w
		var v0 := (top - y1) / h
		m.set_shader_parameter("uv_at", Vector2(u0, 0.15 + 0.7 * v0))
		m.set_shader_parameter("uv_size", Vector2((z1 - z0) / w, 0.7 * (y1 - y0) / h))
		var quad := QuadMesh.new()
		quad.size = Vector2(z1 - z0, y1 - y0)
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = m
		mi.position = Vector3(east - SIZE + 0.05, (y0 + y1) / 2.0, (z0 + z1) / 2.0)
		mi.rotation.y = PI / 2.0
		add_child(mi)
	for gy in PSY_GRID.y:
		for gx in PSY_GRID.x:
			var u := (float(gx) + 0.5) / PSY_GRID.x
			var fy := (float(gy) + 0.5) / PSY_GRID.y
			var o := _lamp(Vector3(east - SIZE + 3.5, top - fy * h, mid_z + w / 2.0 - u * w), Color(1, 1, 1), 0.0, 26.0)
			o.light_specular = 0.0
			psy_lamps.append(o)
			psy_cells.append(Vector2(u, 0.15 + 0.7 * fy))
			psy_now.append(Color(0, 0, 0))
	var dark := _mat(Color(0.02, 0.02, 0.03), 0.6)
	for sgn in [-1.0, 1.0]:
		_box(Vector3(0.5, DOOR_H + frame, frame), Vector3(east - SIZE - 0.16, (DOOR_H + frame) / 2.0, mid_z + sgn * (DOOR_W / 2.0 + frame / 2.0)), dark)
	_box(Vector3(0.5, frame, DOOR_W), Vector3(east - SIZE - 0.16, DOOR_H + frame / 2.0, mid_z), dark)


func _build_games(ud: String, loops: String, port: int) -> void:
	for i in GAMES.size():
		var g: Array = GAMES[i]
		var s := Screen.new()
		s.w = 8.0
		s.h = 6.0
		s.spot_off = 7.0
		s.year = g[0]
		s.title = g[1]
		var north: bool = g[3] == 0
		s.position = Vector3(east - SIZE + SIZE * float(g[4]), 1.0 + s.h / 2.0, mid_z + (-1.0 if north else 1.0) * (SIZE / 2.0 - 0.1))
		s.rotation.y = 0.0 if north else PI
		if g[3] >= 2:
			s.position = Vector3(east - 0.1, 1.0 + s.h / 2.0, mid_z + (1.0 if g[3] == 2 else -1.0) * (r_in + (SIZE / 2.0 - r_in) / 2.0))
			s.rotation.y = -PI / 2.0
		add_child(s)
		if g[3] == 3: s.setup_versions(DEMOS, port + i, ud, loops)   # (the last of GAMES: its versions' links after it)
		else: s.setup(g[2], port + i, ud.path_join(g[2]), loops)
		s.zone = 1   # (main.gd Zone.ROOM2)
		main.screens.append(s)
		if g[2] == "mama_llama_c64_native":   # its special exhibit: room either side for the Zzap! review and the answer
			for k in 2:
				var card := Label3D.new()
				card.text = ["ZZAP! 64 - THE REVIEW\n(pictures and text: to come)", "JEFF'S ANSWER\n(to come)"][k]
				card.font_size = 64
				card.pixel_size = 0.004
				card.modulate = Color(0.8, 0.8, 0.95)
				card.position = s.position + Vector3((-1.0 if k == 0 else 1.0) * 6.6, 0.3, -0.05)
				card.rotation.y = PI
				add_child(card)
				_box(Vector3(3.6, 4.6, 0.06), card.position + Vector3(0, 0, 0.1), _mat(Color(0.07, 0.07, 0.16)))


func _face(parent: Node3D, n: int, size: Vector2, at: Vector3, turn: Vector3, crop := Rect2(0, 0, 1, 1)) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://screen.gdshader") as Shader
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.02, 0.02, 0.05))
	var tex := ImageTexture.create_from_image(img)
	m.set_shader_parameter("picture", tex)
	m.set_shader_parameter("uv_at", crop.position)
	m.set_shader_parameter("uv_size", crop.size)
	face_mat[n - 1] = m
	face_tex[n - 1] = tex
	var quad := QuadMesh.new()
	quad.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = m
	mi.position = at
	mi.rotation = turn
	parent.add_child(mi)


func _build_panopticon(ud: String, port: int) -> void:
	bx = Exhibit.new("batalyx_c64_native", port, ud.path_join("room2_batalyx"), "960x720")
	bx.asleep = true
	face_mat.resize(6)
	face_tex.resize(6)
	face_seen.resize(6)
	pulse_img = Image.create(1, 24, false, Image.FORMAT_RGBA8)
	for i in 6: pulse_tex.append(ImageTexture.create_from_image(pulse_img))
	# the artwork in the middle, facing the way in
	portrait = Node3D.new()
	portrait.position = middle
	add_child(portrait)
	var art := _museum_file("../art/panels/batalyx.png").simplify_path()
	var img := Image.load_from_file(art) if FileAccess.file_exists(art) else null
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if img != null: pm.albedo_texture = ImageTexture.create_from_image(img)
	else: pm.albedo_color = Color(0.5, 0.2, 0.7)
	var pq := QuadMesh.new()
	pq.size = Vector2(3.3, 4.4)
	var pmi := MeshInstance3D.new()
	pmi.mesh = pq
	pmi.material_override = pm
	pmi.position = Vector3(0.08, 3.0, 0)
	pmi.rotation.y = PI / 2.0
	portrait.add_child(pmi)
	var dark := _mat(Color(0.03, 0.03, 0.06), 0.4)
	_box(Vector3(0.12, 4.7, 3.6), Vector3(0, 3.0, 0), dark, portrait)
	_box(Vector3(0.5, 0.65, 2.0), Vector3(0, 0.325, 0), dark, portrait)
	# the box: four walls (their screens inside), the ceiling on four wires, the floor's screen
	box = Node3D.new()
	box.position = middle
	box.visible = false
	add_child(box)
	var shell := _mat(Color(0.04, 0.04, 0.08), 0.5)
	var h := BOX / 2.0
	# (north: Hallucin-O-Bomblets, east: AMC II, south: Iridis Base, west: Cippy on the Run)
	var sides := [[Vector3(0, 0, -h), 0.0], [Vector3(h, 0, 0), -PI / 2.0], [Vector3(0, 0, h), PI], [Vector3(-h, 0, 0), PI / 2.0]]
	for i in 4:
		var w := Node3D.new()
		w.position = sides[i][0]
		w.rotation.y = sides[i][1]
		box.add_child(w)
		walls.append(w)
		_box(Vector3(BOX + 0.3, BOX_H, 0.14), Vector3(0, BOX_H / 2.0, -0.08), shell, w)
		_face(w, i + 1, Vector2(BOX, BOX_H), Vector3(0, BOX_H / 2.0, 0), Vector3.ZERO)
	lid = Node3D.new()
	box.add_child(lid)
	_box(Vector3(BOX + 0.3, 0.14, BOX + 0.3), Vector3(0, 0.08, 0), shell, lid)
	# (Syncro II overhead: its top to the north; the picture whole, 4 : 3, in the square)
	_face(lid, 5, Vector2(BOX, BOX_H), Vector3(0, -0.01, 0), Vector3(PI / 2.0, 0, 0))
	var wire := _mat(Color(0.5, 0.5, 0.6), 0.3)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box(Vector3(0.03, 60.0, 0.03), Vector3(sx * (h - 0.4), 30.1, sz * (h - 0.4)), wire, lid)
	# (Psychedelia underfoot: the pattern's middle square)
	_face(box, 6, Vector2(BOX, BOX), Vector3(0, 0.02, 0), Vector3(-PI / 2.0, 0, 0), Rect2(0.2375, 0.0, 0.525, 0.7))
	_place_box(0.0)


# The box at k (0 down .. 1 up): the walls out of the floor, the ceiling down its wires.
func _place_box(k: float) -> void:
	var s := smoothstep(0.0, 1.0, k)
	for w in walls: w.position.y = -(BOX_H + 0.2) * (1.0 - s)
	lid.position.y = lerpf(46.0, BOX_H, s)
	portrait.position.y = -5.6 * s   # (the artwork down into the floor as the walls come up)
	portrait.visible = k < 1.0
	box.visible = k > 0.0


# -------------------------------------------------------------------------------------------------- the walking

# May the visitor stand at p? (main.gd asks, with the hall's and the corridor's own places.)
func allowed(p: Vector3) -> bool:
	if pano != Pano.DOWN:
		return absf(p.x - middle.x) < BOX / 2.0 - 0.7 and absf(p.z - middle.z) < BOX / 2.0 - 0.7
	var d := Vector2(p.x - c.x, p.z - c.y)
	if d.x >= 0.0 and d.y <= 0.3 and d.length() > r_in + 0.6 and d.length() < r_out - 0.6: return true   # the bend
	if p.x <= c.x + 0.3 and p.x >= east - 0.7 and absf(p.z - mid_z) < r_in - 0.6: return true          # the throat
	if p.x <= east - SIZE + 0.8 and p.x >= east - SIZE - 0.6 and absf(p.z - mid_z) < DOOR_W / 2.0 - 0.25: return true   # the far wall's door
	if p.x < east - 0.6 and p.x > east - SIZE + 0.7 and absf(p.z - mid_z) < SIZE / 2.0 - 0.7:           # the room
		return Vector2(p.x - middle.x, p.z - middle.z).length() > 1.5   # (round the artwork)
	return false


# (on its own floor: the Tempest Zone lies over it - Tempest 3000's station, 80 degrees round, stands above it, and
# its Psychedelia wall ran there unseen: T3K played at ~90 fps, 2026-12-17)
func contains(p: Vector3) -> bool:
	return absf(p.y - middle.y) < 3.0 and p.x < c.x + r_out and p.z < c.y + 0.5 and p.z > mid_z - SIZE / 2.0 - 1.0 and p.x > east - SIZE - 1.0


func busy() -> bool:
	return cur > 0


# Near the Panopticon's box, on this room's floor (owner 2026-12-17: its prompt showed up in the Tempest Zone above -
# the floor's distance alone was checked).
func _at_box(p: Vector3) -> bool:
	return Vector2(p.x - middle.x, p.z - middle.z).length() < 4.0 and absf(p.y - middle.y) < 1.0


# ----------------------------------------------------------------------------------------------- the Panopticon

# The face the visitor looks at (1-6), by the view's turn and tilt.
func _looked(yaw: float, pitch: float) -> int:
	if pitch > 0.75: return 5
	if pitch < -0.75: return 6
	var a := fposmod(yaw, TAU)   # (0 looks north, then west, south, east)
	return 1 if a < PI / 4.0 or a >= TAU - PI / 4.0 else 4 if a < PI * 0.75 else 3 if a < PI * 1.25 else 2


# A (or E), walking: starts the Panopticon at the artwork, or picks the face looked at. True: taken.
func use(p: Vector3, yaw: float, pitch: float) -> bool:
	if pano == Pano.DOWN:
		if not _at_box(p) or not contains(p): return false
		open()
		return true
	if pano != Pano.UP or tour > 0: return pano != Pano.DOWN
	_play(_looked(yaw, pitch))
	return true


func open() -> void:
	if pano != Pano.DOWN: return
	pano = Pano.RISING
	t = 0.0
	tour = 1
	tour_wait = 0
	for i in 6:
		face_seen[i] = false
		face_mat[i].set_shader_parameter("picture", pulse_tex[i])
		face_mat[i].set_shader_parameter("gain", 1.0)
	pulse_img.fill(Color(0.01, 0.01, 0.02))   # (the floor: dark until Psychedelia's picture)
	pulse_tex[5].update(pulse_img)
	bx.want_sub = 0
	bx.hold = false
	bx.wake()
	main.player_pos = middle


func _play(n: int) -> void:
	cur = n
	bx.want_sub = n
	bx.hold = false
	face_mat[n - 1].set_shader_parameter("picture", bx.picture)
	main._begin_move(1.2)


# The pad put down (L3): the game paused, the face keeps its last picture.
func put_down() -> void:
	if cur == 0: return
	_keep(cur)
	cur = 0
	bx.hold = true
	leave_until = 0.0
	main._begin_move(1.0)


func _keep(n: int) -> void:
	if bx.picture_image == null or bx.pic_w <= 0: return
	face_tex[n - 1] = ImageTexture.create_from_image(bx.picture_image)
	face_mat[n - 1].set_shader_parameter("picture", face_tex[n - 1])
	face_seen[n - 1] = true


# L3, not playing: once asks, twice leaves.
func left_click() -> void:
	if pano != Pano.UP or cur > 0: return
	var now := Time.get_ticks_msec() / 1000.0
	if now < leave_until:
		pano = Pano.DROPPING
		t = 0.0
		bx.sleep()
	else:
		leave_until = now + 3.0


# Where the view belongs while a face is played: [position, yaw, pitch].
func pose() -> Array:
	var far := BOX_H / (2.0 * tan(deg_to_rad(72.0) / 2.0)) / 0.96
	match cur:
		1: return [middle + Vector3(0, BOX_H / 2.0, -BOX / 2.0 + far), 0.0, 0.0]
		2: return [middle + Vector3(BOX / 2.0 - far, BOX_H / 2.0, 0), -PI / 2.0, 0.0]
		3: return [middle + Vector3(0, BOX_H / 2.0, BOX / 2.0 - far), PI, 0.0]
		4: return [middle + Vector3(-BOX / 2.0 + far, BOX_H / 2.0, 0), PI / 2.0, 0.0]
		5: return [middle + Vector3(0, BOX_H - far, 0), 0.0, PI / 2.0 - 0.001]
	return [middle + Vector3(0, far * 1.25, 0), 0.0, -PI / 2.0 + 0.001]


func _sub() -> int:   # the sub-game the game says is up (1-6; 0: the title or none)
	var s := bx.state
	if s.size() >= 5 and s.decode_u32(0) == 0x31535842 and s[4] < 6: return s[4] + 1
	return 0


# Once a frame. pad: [buttons, axes] for the face being played.
func update(delta: float, p: Vector3, yaw: float, pitch: float, pad: Array, hz: float) -> void:
	frames += 1
	t += delta
	here = contains(p)
	if cippy_mat != null:
		var col := Color.from_hsv(fposmod(Time.get_ticks_msec() / 1000.0 * 0.12, 1.0), 0.85, 1.0)
		cippy_mat.set_shader_parameter("colour", col)
		cippy_lamp.light_color = col
	if auto == "leave" and frames == 500 and pano == Pano.UP:   # (tests: the box left)
		pano = Pano.DROPPING
		t = 0.0
		bx.sleep()
	if auto == "pano" or auto == "leave" or auto.begins_with("face"):   # (tests)
		if frames == 60: open()
		if auto.begins_with("face") and pano == Pano.UP and tour == 0 and cur == 0 and frames < 2000: _play(int(auto.substr(4)))
	# the far wall's Psychedelia: on while the visitor is here and the box is down
	var want := here and pano == Pano.DOWN
	psy_away = 0.0 if want else psy_away + delta
	if want and psy.asleep: psy.wake()
	elif not psy.asleep and (psy_away > 8.0 or pano != Pano.DOWN): psy.sleep()
	if not psy.asleep:
		var k := Time.get_ticks_msec() / 1000.0
		var axes := [int(sin(k * 0.83) * 30000.0), int(sin(k * 1.31 + 1.0) * 30000.0), 0, 0, 0, 0]
		psy.poll()
		psy.volume = 0
		psy.send_tick(1 << JOY_BUTTON_A, axes, true, hz)   # (the stick moved for it, fire held: the pattern draws itself)
		psy.take(false)
	_psy_light(delta)
	# the box
	prompt = ""
	match pano:
		Pano.DOWN:
			if here and _at_box(p): prompt = "A (or E): the Batalyx Panopticon"
			if main.tries.has("boxprompt") and Engine.get_process_frames() % 120 == 0: print("boxprompt: at %s (the box %s, %.1f m) here %s -> '%s'" % [str(p), str(middle), Vector2(p.x - middle.x, p.z - middle.z).length(), str(here), prompt])   # (tests: the box's prompt, where one stands)
		Pano.RISING:
			_place_box(clampf(t / RISE, 0.0, 1.0))
			if t >= RISE: pano = Pano.UP
		Pano.DROPPING:
			_place_box(1.0 - clampf(t / RISE, 0.0, 1.0))
			if t >= RISE: pano = Pano.DOWN
		Pano.UP:
			if cur > 0:
				prompt = NAMES[cur - 1] + "      Click the left stick (E): pause, and step back"
			elif tour > 0:
				prompt = "Batalyx is starting..."
			elif Time.get_ticks_msec() / 1000.0 < leave_until:
				prompt = "Click the left stick again to leave the Panopticon"
			else:
				prompt = "A (or E): " + NAMES[_looked(yaw, pitch) - 1] + "      Click the left stick twice: leave"
	if pano != Pano.DOWN:   # the walls and the ceiling with no picture yet THROB: the whole face one colour, swelling
		# and fading together like a slow heartbeat (owner 2026-12-15: a throb, not a ripple; the floor stays dark)
		var now := Time.get_ticks_msec() / 1000.0
		var beat := pow(0.5 + 0.5 * sin(now * 2.6), 2.0)
		for i in 5:
			if face_seen[i]: continue
			pulse_img.fill(Color.from_hsv(fposmod(now * 0.05 + i / 5.0, 1.0), 0.85, 0.04 + 0.5 * beat))
			pulse_tex[i].update(pulse_img)
	elif here:   # (the box down: nobody stands in the artwork - pushed out the way they came in)
		var off := Vector2(p.x - middle.x, p.z - middle.z)
		if off.length() < 1.7:
			var dir := off.normalized() if off.length() > 0.05 else Vector2(1, 0)
			var to := off + dir * minf(1.75 - off.length(), delta * 3.5)
			main.player_pos = Vector3(middle.x + to.x, p.y, middle.z + to.y)
	if not bx.asleep:
		# the box coming up: each sub-game visited once, its first picture kept for its face, then the game held
		if tour > 0 and bx.connected:
			bx.want_sub = tour
			if _sub() == tour:
				tour_wait += 1
				if tour_wait > 24:
					_keep(tour)
					tour_wait = 0
					tour += 1
					if tour > 6:
						tour = 0
						bx.want_sub = 0
						bx.hold = true
		var buttons: int = pad[0] & ~(1 << JOY_BUTTON_LEFT_SHOULDER | 1 << JOY_BUTTON_RIGHT_SHOULDER) if cur > 0 else 0
		bx.poll()
		bx.volume = 255 if cur > 0 else 0
		bx.send_tick(buttons, pad[1] if cur > 0 else [0, 0, 0, 0, 0, 0], cur > 0, hz)
		bx.same_frame = true
		bx.take(cur > 0)


# The wall's lamps from its picture: each part's average colour (a few samples of the picture), eased.
func _psy_light(delta: float) -> void:
	var on := not psy.asleep and psy.pic_w > 0 and psy.picture_image != null
	if on and frames % 4 != 0:
		for i in psy_lamps.size(): _psy_lamp(i, psy_now[i])   # (between reads: as it was)
		return
	const S := 6
	for i in psy_lamps.size():
		var c := Color(0, 0, 0)
		if on:
			var img := psy.picture_image
			var cell := psy_cells[i]
			for sy in S:
				for sx in S:
					var px := clampi(int((cell.x + ((sx + 0.5) / S - 0.5) / PSY_GRID.x) * img.get_width()), 0, img.get_width() - 1)
					var py := clampi(int((cell.y + ((sy + 0.5) / S - 0.5) * 0.7 / PSY_GRID.y) * img.get_height()), 0, img.get_height() - 1)
					var p := img.get_pixel(px, py)
					c += Color(pow(p.r, 2.2), pow(p.g, 2.2), pow(p.b, 2.2))
			c = c / float(S * S)
		psy_now[i] = psy_now[i].lerp(c, minf(1.0, delta * 6.0))
		_psy_lamp(i, psy_now[i])


func _psy_lamp(i: int, c: Color) -> void:
	var peak := maxf(c.r, maxf(c.g, c.b))
	if peak < 0.001:
		psy_lamps[i].light_energy = 0.0
		return
	psy_lamps[i].light_color = c / peak
	psy_lamps[i].light_energy = sqrt(peak) * PSY_POWER / float(PSY_GRID.x * PSY_GRID.y)


func close() -> void:
	psy.close()
	bx.close()


func state_text() -> String:
	return "room 2: %s   the box %s   face %d   sub-game %d   Psychedelia %s" % ["here" if here else "away", Pano.keys()[pano], cur, _sub(), "off" if psy.asleep else "on"]
