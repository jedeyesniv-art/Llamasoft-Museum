# THE WAY TO THE HOLODECK (owner 2026-12-17; 2026-12-18: at the top of the Tower's ramp, room7.gd - the whole of this
# file's places are LEVEL up, `lv`: the node itself is lifted, what is built is built from 0): off the ramp's landing
# (room7.gd COR_A) a short corridor; halfway along on its right, THE ARCADE (arcade.gd: Akka Arrh, I, Robot and
# Polybius working, the rest dead - "the disused arcade as a side attraction on the way to the holodeck"); at its end
# a sliding door, as on a starship, which opens as one comes near.
# THE HOLODECK: through the door a grid of green lines on black that goes on forever in every direction - the door
# stands in it, floating in the void, and the grid goes on behind it. It is a place of its own (render layer 13,
# HOLO_LAYER): from the corridor it is seen only through the open door (a second camera, the same view, only that
# layer - portal.gdshader, as Space Giraffe's room from the catwalk); inside, the visitor's camera draws only it, and
# the door's opening shows the corridor by a camera of its own. A few metres in, a panel: the VR games, one picked by
# looking at it, A loads it - the game's world then fills the holodeck round the visitor (looking about is the head;
# L3 / E leaves it, the grid comes back):
#   Minotaur Rescue VR   our helper (src/minotaur/mrvr): its picture fills the view (its camera follows the ship)
#   Gridrunner (2018) VR the museum as its headset (vr_game.gd): its cylinder stands in the holodeck
#   TxK (PC VR beta)     the demo's VR exe on its bridge's simulated headset, our TxK helper (src/tempest/txkpc) its
#                        link: the museum's head is its head (from where the visitor stood when it loaded), its eye
#                        picture shown all round (vr_game.gd kind "txk"; 2026-12-17)
#   Moose Life VR        the museum as its headset (vr_game.gd kind "moose": Polybius's engine, the 1.8 stand-in), shown
#                        all round like TxK (2026-12-17, owner: Akka Arrh and I, Robot off the panel - no VR on the PC)
# Tests: --x=warp22 (the corridor), warp23 (the holodeck), warp24 (the arcade); holoN (game N loaded at frame
# 400: 0 Rescue, 1 Gridrunner, 2 TxK, 3 Moose Life); a scripted run starts no game without it.
extends Node3D

const Exhibit := preload("res://exhibit.gd")
const VrGame := preload("res://vr_game.gd")
const Arcade := preload("res://arcade.gd")
const Look := preload("res://look.gd")
const HOLO := 9                       # main.gd's Zone value
const LAYER := 16                     # (the lights reach it)
const ROOM_LAYER := 512 | 1024        # room6.gd's VIS: as the Tower's (out here the visitor's camera draws layer 11 alone)
const HOLO_LAYER := 4096              # render layer 13: the holodeck
const WALL := 0.2
const COR_L := 11.0                   # the corridor: its length (its width, height: room7.gd COR)
const P_ROOM := Vector3(10.0, 4.2, 10.0)   # the arcade (was Polybius's room): across (x), high, along (z)
const P_DOOR := Vector2(1.4, 2.2)
const DOOR := Vector2(2.0, 2.6)       # the sliding door's opening
const DOOR_NEAR := 3.2                # it opens with the visitor this near
const DOOR_TIME := 0.7
const HOLO_REACH := 30.0              # the holodeck's floor one may walk (each way across, and in)
const PANEL_IN := 4.0                 # the panel: this far in
const GAMES := [["Minotaur Rescue VR", "rescue"], ["Gridrunner (2018) VR", "gridrunner"], ["TxK  (PC VR beta)", "txk"],
		["Moose Life VR", "moose"]]
const NOT_YET := {}
const GR_LIFT := 1.2                       # Gridrunner's space: its floor this far up; its origin where the visitor stands when it
                                           # loads, ahead where they look - its cylinder where the game means it to be from
                                           # the player (owner 2026-12-17: "a little far back ... a lot closer"; it was 3 m
                                           # beyond the panel)

const GRID_SHADER := """shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform vec3 colour = vec3(0.2, 0.46, 0.27);   // (owner 2026-12-17: muted, "like the 90s holodeck" - no glow)
uniform float cell = 1.0;
uniform float lit = 1.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 g = wp.xz / cell;
	vec2 w = max(fwidth(g), vec2(1e-4));
	vec2 l = abs(fract(g - 0.5) - 0.5) / (w * 1.2);
	float line = 1.0 - min(min(l.x, l.y), 1.0);
	float far = clamp(max(w.x, w.y) * 1.6, 0.0, 1.0);          // (lines finer than a pixel: their average instead)
	float d = length(wp.xz - CAMERA_POSITION_WORLD.xz);
	float v = mix(line, 0.12, far) * exp(-d * 0.01);
	ALBEDO = colour * v * lit;
}
"""

var main: Node
var room7: Node
var root := ""
var lv := 0.0                         # the floor's height here (room7.gd LEVEL): positions that leave this file carry it
var cx := 0.0                         # the corridor's middle line (x)
var z0 := 0.0                         # its south end (in the drum's wall)
var z1 := 0.0                         # its north end: the door's line
var pz := 0.0                         # Polybius's door's middle (z)
var px0 := 0.0                        # Polybius's room: its west wall's inside
var arcade: Arcade
var panel_at := Vector3.ZERO
var door_k := 0.0                     # 0 shut .. 1 open
var leaves: Array[MeshInstance3D] = []
var inside := false                   # the visitor's eye in the holodeck
var saved_mask := -1
var in_vp: SubViewport                # the holodeck through the door, from the corridor
var in_cam: Camera3D
var in_quad: MeshInstance3D
var out_vp: SubViewport               # the corridor through the door, from the holodeck
var out_cam: Camera3D
var out_quad: MeshInstance3D
var grid_mats: Array[ShaderMaterial] = []
var rows: Array[Label3D] = []
var panel_parts: Array[Node3D] = []   # (hidden while a game is loaded)
var aimed := -1                       # the panel's row looked at
var loaded := -1                      # the game in the holodeck (GAMES' index), -1 none
var note := ""
var note_until := 0.0
var gridrunner: VrGame
var gr_vol: MeshInstance3D
var round := {}                       # the games shown all round the visitor (id -> VrGame): TxK, Moose Life
var round_vol := {}                   # (id -> the box round the camera that shows it)
var rescue: Exhibit
var rescue_mat: ShaderMaterial
var rescue_vol: MeshInstance3D
var rescue_lit := 0.0
var lamps: Array[Light3D] = []
var prompt := ""
var frames := 0


func setup(main_: Node, room7_: Node, ud: String, port: int) -> void:
	main = main_
	room7 = room7_
	root = ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
	var d: Vector3 = room7.drum
	cx = d.x
	z0 = d.z - sqrt(room7.DRUM_R * room7.DRUM_R - pow(room7.COR.x / 2.0, 2.0)) + 0.05
	z1 = z0 - COR_L
	pz = (z0 + z1) / 2.0
	px0 = cx + room7.COR.x / 2.0 + WALL
	lv = room7.LEVEL
	panel_at = Vector3(cx, lv, z1 - PANEL_IN)
	_build_corridor()
	_build_arcade()
	arcade = Arcade.new()
	add_child(arcade)
	arcade.setup(self, ud, port + 16, px0, pz, P_ROOM)   # (its four games' links: port + 16 .. 19)
	_build_door()
	_build_holodeck()
	gridrunner = VrGame.new(main, "gridrunner_vr", port, ud.path_join("room8_gridrunner"), 0, true)
	gridrunner.mat.set_shader_parameter("see_through", 1.0)   # (its night see-through: the grid stays under it)
	gr_vol = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(120, 120, 120)
	gr_vol.mesh = box
	gr_vol.material_override = gridrunner.mat
	gr_vol.layers = HOLO_LAYER
	gr_vol.position = panel_at - Vector3(0, lv, 0)
	gr_vol.visible = false
	add_child(gr_vol)
	for r in [["txk", port + 2], ["moose", port + 3]]:   # (their black see-through: the games hang in the holodeck)
		var g := VrGame.new(main, r[0] + "_vr", r[1], ud.path_join("room8_" + r[0]), -1, true, r[0])
		g.mat.set_shader_parameter("see_through", 1.0)
		var v := MeshInstance3D.new()
		v.mesh = box
		v.material_override = g.mat
		v.layers = HOLO_LAYER
		v.visible = false
		add_child(v)
		round[r[0]] = g
		round_vol[r[0]] = v
	rescue = Exhibit.new("minotaur_rescue_vr", port + 1, ud.path_join("room8_rescue"))
	rescue.asleep = true
	rescue.start_fn = _start_rescue
	rescue_mat = ShaderMaterial.new()
	var rs := Shader.new()
	rs.code = VrGame.SHADER % ", depth_test_disabled"
	rescue_mat.shader = rs
	rescue_mat.render_priority = 100
	rescue_vol = MeshInstance3D.new()
	rescue_vol.mesh = box
	rescue_vol.material_override = rescue_mat
	rescue_vol.layers = HOLO_LAYER
	rescue_vol.visible = false
	add_child(rescue_vol)
	position.y = lv   # (lifted last: all of it was built from 0 - the lamps aimed there too)
	visible = false


# ------------------------------------------------------------------------------------------------------- building

func _mat(colour: Color, rough := 0.9, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	m.metallic = metal
	return m


func _glow(colour: Color, energy := 1.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0, 0, 0)
	m.emission_enabled = true
	m.emission = colour
	m.emission_energy_multiplier = energy
	return m


func _add(n: Node3D, layers := ROOM_LAYER) -> Node3D:
	add_child(n)
	_set_layers(n, layers)
	return n


func _set_layers(n: Node, layers: int) -> void:
	if n is VisualInstance3D and not n is Light3D: (n as VisualInstance3D).layers = layers
	if n is Light3D:   # (a light has layers too: one not on the camera's is not there for it)
		(n as Light3D).light_cull_mask = LAYER | ROOM_LAYER
		(n as Light3D).layers = ROOM_LAYER
	for c in n.get_children(): _set_layers(c, layers)


func _slab(a: Vector3, b: Vector3, mat: Material, layers := ROOM_LAYER) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = (b - a).abs()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = (a + b) / 2.0
	_add(mi, layers)
	return mi


func _lamp(l: Light3D, energy: float) -> Light3D:
	l.light_energy = energy
	_add(l)
	lamps.append(l)
	return l


func _label(text: String, at: Vector3, yaw: float, size := 48, layers := ROOM_LAYER, colour := Color(0.85, 0.85, 0.95)) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.004
	l.modulate = colour
	l.shaded = false
	l.position = at
	l.rotation.y = yaw
	_add(l, layers)
	return l


# The corridor: dark grey, a strip of cool light down its ceiling; Polybius's doorway on the right (east) halfway.
func _build_corridor() -> void:
	var w: float = room7.COR.x
	var h: float = room7.COR.y
	var wall := _mat(Color(0.1, 0.1, 0.115), 0.7)
	var floor_mat := ShaderMaterial.new()
	floor_mat.shader = load("res://floor.gdshader") as Shader
	floor_mat.set_shader_parameter("reflect_gain", 0.0)
	floor_mat.set_shader_parameter("rough_gain", 0.6)
	# (its floor a hair under the ramp's landing, which it runs under at the Tower's wall)
	_slab(Vector3(cx - w / 2.0 - WALL, -0.2, z1 - WALL), Vector3(cx + w / 2.0 + WALL, -0.005, z0 + 0.6), floor_mat)
	_slab(Vector3(cx - w / 2.0 - WALL, h, z1 - WALL), Vector3(cx + w / 2.0 + WALL, h + 0.2, z0 + 0.1), wall)
	_slab(Vector3(cx - w / 2.0 - WALL, 0, z1), Vector3(cx - w / 2.0, h, z0 + 0.1), wall)   # (the left, west)
	var e := cx + w / 2.0   # (the right, east: Polybius's doorway in it)
	_slab(Vector3(e, 0, z1), Vector3(e + WALL, h, pz - P_DOOR.x / 2.0), wall)
	_slab(Vector3(e, 0, pz + P_DOOR.x / 2.0), Vector3(e + WALL, h, z0 + 0.1), wall)
	_slab(Vector3(e, P_DOOR.y, pz - P_DOOR.x / 2.0), Vector3(e + WALL, h, pz + P_DOOR.x / 2.0), wall)
	# the end wall round the sliding door (its frame: _build_door)
	_slab(Vector3(cx - w / 2.0, 0, z1 - WALL), Vector3(cx - DOOR.x / 2.0 - 0.15, h, z1), wall)
	_slab(Vector3(cx + DOOR.x / 2.0 + 0.15, 0, z1 - WALL), Vector3(cx + w / 2.0, h, z1), wall)
	_slab(Vector3(cx - DOOR.x / 2.0 - 0.15, DOOR.y + 0.15, z1 - WALL), Vector3(cx + DOOR.x / 2.0 + 0.15, h, z1), wall)
	# the ceiling's strip: a glowing line, lamps along it
	_slab(Vector3(cx - 0.12, h - 0.03, z1 + 0.3), Vector3(cx + 0.12, h, z0 - 0.3), _glow(Color(0.25, 0.35, 0.5), 0.5))
	var n := 4
	for i in n:
		var o := OmniLight3D.new()
		o.position = Vector3(cx, h - 0.4, lerpf(z0 - 2.5, z1 + 2.5, float(i) / (n - 1)))
		o.light_color = Color(0.7, 0.8, 1.0)
		o.omni_range = 6.5
		o.omni_attenuation = 1.4
		_lamp(o, 0.6)
	_label("THE HOLODECK", Vector3(cx, DOOR.y + 0.4, z1 + 0.02), 0.0, 40)
	# (ARCADE over its doorway: in neon now - arcade_set.gd)


# The arcade's shell: black, light-tight, the doorway in its west wall - and its floor, the arcade's carpet (the room
# inside it: arcade_set.gd; its cabinets: arcade.gd).
func _build_arcade() -> void:
	var black := _mat(Color(0.015, 0.015, 0.02), 0.8)
	var x1 := px0 + P_ROOM.x
	var zs := pz - P_ROOM.z / 2.0
	var zn := pz + P_ROOM.z / 2.0
	_slab(Vector3(px0, -0.2, zs), Vector3(x1, 0, zn), Look.surface("arcade_carpet", Color(1, 1, 1), 2.0), ROOM_LAYER | Arcade.ArcadeSet.SHELL)
	_slab(Vector3(px0, P_ROOM.y, zs - WALL), Vector3(x1 + WALL, P_ROOM.y + 0.2, zn + WALL), black)
	_slab(Vector3(px0, 0, zs - WALL), Vector3(x1, P_ROOM.y, zs), black)
	_slab(Vector3(px0, 0, zn), Vector3(x1, P_ROOM.y, zn + WALL), black)
	_slab(Vector3(x1, 0, zs - WALL), Vector3(x1 + WALL, P_ROOM.y, zn + WALL), black)
	# (its west wall: the corridor's east wall, the doorway in it - and above the corridor's height, more black)
	_slab(Vector3(px0 - WALL, room7.COR.y, zs - WALL), Vector3(px0, P_ROOM.y, zn + WALL), black)
	_slab(Vector3(px0 - WALL, 0, zs - WALL), Vector3(px0, room7.COR.y, z1), black)


# The sliding door: a glowing frame, two leaves that part into the walls; the portals in its opening (both ways).
func _build_door() -> void:
	var trim := _glow(Color(0.2, 0.9, 0.45), 2.0)
	var fw := 0.1
	for layers in [ROOM_LAYER, HOLO_LAYER]:   # (the frame: from the corridor, and floating in the holodeck)
		var zz: float = z1 + 0.02 if layers == ROOM_LAYER else z1 - WALL - 0.02
		_slab(Vector3(cx - DOOR.x / 2.0 - fw, 0, zz - 0.03), Vector3(cx - DOOR.x / 2.0, DOOR.y + fw, zz + 0.03), trim, layers)
		_slab(Vector3(cx + DOOR.x / 2.0, 0, zz - 0.03), Vector3(cx + DOOR.x / 2.0 + fw, DOOR.y + fw, zz + 0.03), trim, layers)
		_slab(Vector3(cx - DOOR.x / 2.0 - fw, DOOR.y, zz - 0.03), Vector3(cx + DOOR.x / 2.0 + fw, DOOR.y + fw, zz + 0.03), trim, layers)
	# (in the holodeck the door stands alone: its frame's sides and top as a slab, the opening its own)
	var slab := _mat(Color(0.06, 0.07, 0.08), 0.5, 0.4)
	var side := DOOR.x / 2.0 + 0.1   # (wide enough to hide the open leaves)
	_slab(Vector3(cx - DOOR.x / 2.0 - side, 0, z1 - WALL - 0.01), Vector3(cx - DOOR.x / 2.0, DOOR.y + 0.6, z1 + 0.01), slab, HOLO_LAYER)
	_slab(Vector3(cx + DOOR.x / 2.0, 0, z1 - WALL - 0.01), Vector3(cx + DOOR.x / 2.0 + side, DOOR.y + 0.6, z1 + 0.01), slab, HOLO_LAYER)
	_slab(Vector3(cx - DOOR.x / 2.0, DOOR.y, z1 - WALL - 0.01), Vector3(cx + DOOR.x / 2.0, DOOR.y + 0.6, z1 + 0.01), slab, HOLO_LAYER)
	var leaf := _mat(Color(0.32, 0.34, 0.37), 0.35, 0.6)
	for s in [-1.0, 1.0]:
		var m := _slab(Vector3(-DOOR.x / 4.0, 0, -0.04), Vector3(DOOR.x / 4.0, DOOR.y, 0.04), leaf, ROOM_LAYER | HOLO_LAYER)
		m.set_meta("side", s)
		leaves.append(m)
		var stripe := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(0.04, DOOR.y * 0.8, 0.1)
		stripe.mesh = sb
		stripe.material_override = trim
		stripe.position = Vector3(-s * (DOOR.x / 4.0 - 0.06), DOOR.y / 2.0, 0)
		m.add_child(stripe)
		stripe.layers = ROOM_LAYER | HOLO_LAYER
	_place_leaves()
	var env: Environment = main.env.duplicate() if main.env != null else Environment.new()
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR   # (tone-mapped once, by the visitor's camera)
	env.glow_enabled = false
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0)
	var made := []
	for way in [[HOLO_LAYER, 0.0, ROOM_LAYER, z1 + 0.001], [ROOM_LAYER | LAYER | 1, PI, HOLO_LAYER, z1 - WALL - 0.001]]:
		var vp := SubViewport.new()
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		vp.size = Vector2i(640, 360)
		add_child(vp)
		var c := Camera3D.new()
		c.cull_mask = way[0]
		c.environment = env
		vp.add_child(c)
		var quad := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = DOOR
		quad.mesh = qm
		quad.position = Vector3(cx, DOOR.y / 2.0, way[3])
		quad.rotation.y = way[1]
		var m := ShaderMaterial.new()
		m.shader = load("res://portal.gdshader")
		m.set_shader_parameter("view", vp.get_texture())
		quad.material_override = m
		quad.visible = false
		add_child(quad)
		quad.layers = way[2]
		made.append([vp, c, quad])
	in_vp = made[0][0]
	in_cam = made[0][1]
	in_quad = made[0][2]
	out_vp = made[1][0]
	out_cam = made[1][1]
	out_quad = made[1][2]


func _place_leaves() -> void:
	for m in leaves:
		var s: float = m.get_meta("side")
		m.position = Vector3(cx + s * (DOOR.x / 4.0 + door_k * DOOR.x / 2.0), 0, z1 - WALL / 2.0)


# The holodeck: the grid below and above, the panel a few metres in.
func _build_holodeck() -> void:
	var sh := Shader.new()
	sh.code = GRID_SHADER
	for y in [0.0, 12.0]:
		var m := MeshInstance3D.new()
		var p := PlaneMesh.new()
		p.size = Vector2(1200, 1200)
		m.mesh = p
		var gm := ShaderMaterial.new()
		gm.shader = sh
		gm.set_shader_parameter("lit", 1.0 if y == 0.0 else 0.45)
		grid_mats.append(gm)
		m.material_override = gm
		m.position = Vector3(cx, y, z1)
		_add(m, HOLO_LAYER)
	var pl := panel_at - Vector3(0, lv, 0)
	# the panel: a dark slab on a stem, facing the door; the games as rows of glowing words
	var dark := _mat(Color(0.03, 0.04, 0.04), 0.4, 0.3)
	var from := get_child_count()
	_slab(pl + Vector3(-0.06, 0, -0.06), pl + Vector3(0.06, 0.9, 0.06), dark, HOLO_LAYER)
	var face := _slab(pl + Vector3(-0.8, 0.85, -0.04), pl + Vector3(0.8, 2.15, 0.04), dark, HOLO_LAYER)
	face.material_override = _mat(Color(0.02, 0.03, 0.025), 0.3, 0.2)
	_label("THE HOLODECK", pl + Vector3(0, 2.0, 0.05), 0.0, 40, HOLO_LAYER, Color(0.3, 1.0, 0.5))
	for i in GAMES.size():
		rows.append(_label(GAMES[i][0], pl + Vector3(0, 1.75 - i * 0.18, 0.05), 0.0, 36, HOLO_LAYER, Color(0.5, 0.8, 0.6)))
	for i in range(from, get_child_count()): panel_parts.append(get_child(i) as Node3D)


func _start_rescue() -> void:
	var dir := root.path_join("Minotaur/MinotaurRescueVR")
	var exe := "Oculus-Minorescue.exe"
	var helper := root.path_join("build/mrvr/d3d9.dll")
	if not FileAccess.file_exists(dir.path_join(exe)) or not FileAccess.file_exists(helper): return
	if FileAccess.get_md5(helper) != FileAccess.get_md5(dir.path_join("d3d9.dll")):
		DirAccess.copy_absolute(helper, dir.path_join("d3d9.dll"))
	var size: Vector2 = main.get_viewport().get_visible_rect().size
	var w: int = mini(1920, int(size.x))
	OS.set_environment("MRVR_EXHIBIT", str(rescue.port))
	OS.set_environment("MRVR_VIEW", "%d,%d" % [w, int(round(w * size.y / maxf(1.0, size.x) / 2.0)) * 2])
	dir = dir.replace("/", "\\")
	OS.create_process("cmd.exe", PackedStringArray(["/c", "start", "", "/d", dir, dir.path_join(exe)]))


# ------------------------------------------------------------------------------------------------- the visitor

func in_holodeck() -> bool:
	return inside


func _in_corridor(p: Vector3) -> bool:
	return absf(p.x - cx) < room7.COR.x / 2.0 + 0.1 and p.z > z1 - 0.1 and p.z < z0 + 0.3


func _in_polybius(p: Vector3) -> bool:
	return p.x > px0 - WALL and p.x < px0 + P_ROOM.x and absf(p.z - pz) < P_ROOM.z / 2.0


# (its floor's reach and a margin - 2026-12-17: HOLO_REACH + 5 each way across had taken in the Gridrunner++ room's
# east half, 27 m off: walked to its Pocket PC, the museum thought one in the holodeck)
func _in_holo(p: Vector3) -> bool:
	return p.z < z1 - 0.05 and absf(p.x - cx) < HOLO_REACH / 2.0 + 5.0 and p.z > z1 - HOLO_REACH - 5.0


# This file's places, at their height (room4.gd up(): not the Tempest Zone's plain; main.gd: the feet's height).
func owns(p: Vector3) -> bool:
	return absf(p.y - lv) < 1.2 and (_in_corridor(p) or _in_polybius(p) or _in_holo(p))


func floor_y(p: Vector3) -> float:
	return lv if owns(p) else NAN


func zone_at(p: Vector3) -> int:
	if absf(p.y - lv) > 1.2: return -1
	if _in_corridor(p) or _in_polybius(p) or _in_holo(p): return HOLO
	return -1


func allowed(p: Vector3) -> bool:
	if absf(p.y - lv) > 1.2: return false
	var hw: float = room7.COR.x / 2.0 - 0.35
	if absf(p.x - cx) < hw and p.z > z1 + 0.35 and p.z < z0 + 0.5: return true                       # the corridor
	if absf(p.x - cx) < DOOR.x / 2.0 - 0.3 and absf(p.z - (z1 - WALL / 2.0)) < 0.5 and door_k > 0.8: return true   # the door
	if p.z < z1 - 0.35 and p.z > z1 - HOLO_REACH and absf(p.x - cx) < HOLO_REACH / 2.0:           # the holodeck
		return Vector2(p.x - panel_at.x, p.z - panel_at.z).length() > 0.45
	if absf(p.z - pz) < P_DOOR.x / 2.0 - 0.3 and p.x > cx + hw and p.x < px0 + 0.4: return true    # Polybius's doorway
	if p.x > px0 + 0.35 and p.x < px0 + P_ROOM.x - 0.35 and absf(p.z - pz) < P_ROOM.z / 2.0 - 0.35:   # the arcade
		return not arcade.blocked(p)
	return false


func light_part(_l: Node3D) -> int:
	return HOLO


# The arcade's dust in the air (main.gd _fog): 1 in the room, 0 out of it.
func haze(p: Vector3) -> float:
	return 1.0 if absf(p.y - lv) < 1.2 and arcade.inside(p) else 0.0


func busy() -> bool:
	return (loaded >= 0 and not looking()) or arcade.busy()


# Paused to look round it (owner 2026-12-17: "L3 should pause the game as is and let us walk around the image and look
# at it. Then pressing A will resume play from wherever we have set the view"): the game's own pause pressed (Start),
# the visitor walks the holodeck - the game still draws its world from where they are; A presses it again and play
# goes on from there (its space stays put: the head is simply somewhere else now); L3 again leaves it. Minotaur
# Rescue VR (its view follows its ship, not the visitor) has no such pause: L3 leaves it.
func _vr() -> VrGame:
	if loaded < 0: return null
	var id: String = GAMES[loaded][1]
	if id == "gridrunner": return gridrunner
	return round.get(id)


func looking() -> bool:
	var g := _vr()
	return g != null and g.looking


# L3 in play: a VR game paused to look round it; Rescue left.
func step_back() -> void:
	if arcade.busy():
		arcade.step_back()
		return
	var g := _vr()
	if g != null and g.exhibit.taken > 0: g.pause_to_look()
	else: put_down()


# L3 walking: left, if paused.
func left_click() -> void:
	if looking(): put_down()


# Played: where one stands, the look one's own (the game's head).
func pose(yaw: float, pitch: float) -> Array:
	if arcade.busy(): return arcade.pose()
	return [main.player_pos + Vector3(0, main.EYE, 0), yaw, pitch]


# The panel's row the view points at (-1: none): from in front of it, within reach.
func _aim(p: Vector3, yaw: float, pitch: float) -> int:
	if not inside: return -1
	var eye := p + Vector3(0, main.EYE, 0)
	var dz := eye.z - panel_at.z
	if dz < 0.6 or dz > 4.5: return -1
	var dir := Basis.from_euler(Vector3(pitch, yaw, 0)) * Vector3(0, 0, -1)
	if dir.z > -0.2: return -1
	var t := -dz / dir.z
	var hit := eye + dir * t
	if absf(hit.x - panel_at.x) > 0.8: return -1
	var i := int(round((panel_at.y + 1.75 - hit.y) / 0.18))
	return i if i >= 0 and i < GAMES.size() else -1


func use(p: Vector3, yaw: float, pitch: float) -> bool:
	if looking():
		_vr().resume()
		return true
	if not visible or loaded >= 0: return false
	if arcade.use(p): return true
	var i := _aim(p, yaw, pitch)
	if i < 0: return false
	_load(i)
	return true


func _load(i: int) -> void:
	var id: String = GAMES[i][1]
	if NOT_YET.has(id):
		_say(GAMES[i][0] + ": " + NOT_YET[id])
		return
	if id == "gridrunner" and not gridrunner.ready():
		_say(gridrunner.note)
		return
	if round.has(id) and not round[id].ready():
		_say(GAMES[i][0] + ": " + round[id].note)
		return
	if id == "rescue" and not FileAccess.file_exists(root.path_join("build/mrvr/d3d9.dll")):
		_say("Minotaur Rescue VR: not built (tools\\minotaur\\build_mrvr.bat)")
		return
	if id == "rescue" and not FileAccess.file_exists(root.path_join("Minotaur/MinotaurRescueVR/Oculus-Minorescue.exe")):
		_say("Minotaur Rescue VR: its files aren't here (Minotaur\\MinotaurRescueVR)")
		return
	loaded = i
	if id == "gridrunner":
		gridrunner.played = true
		gridrunner.game_space = Transform3D(Basis(Vector3.UP, main.yaw), main.player_pos + Vector3(0, GR_LIFT, 0))
	if round.has(id):   # (its space: its head's home where the visitor's eye is now, ahead where they look)
		round[id].played = true
		round[id].game_space = Transform3D(Basis(Vector3.UP, main.yaw), main.player_pos + Vector3(0, main.EYE, 0))


func put_down() -> void:
	if loaded < 0: return
	loaded = -1
	gridrunner.played = false
	gridrunner.looking = false
	for g in round.values():
		g.played = false
		g.looking = false


func _say(text: String) -> void:
	note = text
	note_until = Time.get_ticks_msec() / 1000.0 + 3.0


# ------------------------------------------------------------------------------------------------- every frame

func update(delta: float, p: Vector3, pad: Array, zone: int, fade: float) -> void:
	frames += 1
	_tests()
	var here := zone == HOLO
	visible = here or zone == room7.REV
	# the door: open with the visitor near (either side), or inside
	var near := Vector2(p.x - cx, p.z - (z1 - WALL / 2.0)).length() < DOOR_NEAR
	door_k = move_toward(door_k, 1.0 if visible and (near or inside) else 0.0, delta / DOOR_TIME)
	_place_leaves()
	_portals()
	arcade.update(delta, p, pad, here)
	if loaded >= 0 and not inside: put_down()   # (walked out while paused: the game ends)
	# the games: one at a time, on while loaded
	var gr_on: bool = loaded >= 0 and GAMES[loaded][1] == "gridrunner" and inside
	gridrunner.update(delta, gr_on, pad)
	gr_vol.visible = gr_on or gridrunner.lit > 0.0
	var round_lit := 0.0
	for id in round:
		var g: VrGame = round[id]
		var g_on: bool = loaded >= 0 and GAMES[loaded][1] == id and inside
		g.update(delta, g_on, pad)
		var v: MeshInstance3D = round_vol[id]
		v.visible = g_on or g.lit > 0.0
		if v.visible: v.position = main.camera.global_position - Vector3(0, lv, 0)
		round_lit = maxf(round_lit, g.lit)
	var rs_on: bool = loaded >= 0 and GAMES[loaded][1] == "rescue" and inside
	if rs_on and rescue.asleep: rescue.wake()
	elif not rs_on and not rescue.asleep: rescue.sleep()
	if not rescue.asleep:
		rescue.poll()
		if rescue.lost:
			rescue.lost = false
			rescue.sleep()
			put_down()
		rescue.send_tick(pad[0] & ~(1 << 7), pad[1], true, maxf(60.0, DisplayServer.screen_get_refresh_rate()))
		rescue.take(true)
		if rescue.taken > 0: rescue_mat.set_shader_parameter("eye", rescue.picture)
	rescue_lit = move_toward(rescue_lit, 1.0 if rs_on and rescue.taken > 0 else 0.0, delta / 1.2)
	rescue_mat.set_shader_parameter("lit", rescue_lit)
	rescue_vol.visible = rescue_lit > 0.0
	if rescue_vol.visible: rescue_vol.position = main.camera.global_position - Vector3(0, lv, 0)
	# the grid dims under a game
	var g := 1.0 - maxf(rescue_lit, maxf(gridrunner.lit, round_lit) * 0.97)   # (a game in play: the grid a hint, 3%)
	for i in grid_mats.size(): grid_mats[i].set_shader_parameter("lit", g * (1.0 if i == 0 else 0.45))
	if loaded >= 0 and not inside: put_down()
	for n in panel_parts: n.visible = loaded < 0
	aimed = _aim(p, main.yaw, main.pitch) if loaded < 0 else -1
	for i in rows.size():
		rows[i].modulate = Color(1.0, 1.0, 0.6) if i == aimed else (Color(0.3, 0.45, 0.35) if NOT_YET.has(GAMES[i][1]) else Color(0.5, 0.8, 0.6))
	_prompt()


# Inside (the eye past the door's line), only the holodeck; outside, never it - but through the open door.
func _portals() -> void:
	var cam: Camera3D = main.camera
	var c := cam.global_position
	var now := visible and c.z < z1 - WALL / 2.0 and absf(c.x - cx) < HOLO_REACH + 10.0 and c.y > lv - 1.5
	if now != inside:
		inside = now
		if inside:
			saved_mask = cam.cull_mask
		elif saved_mask >= 0:
			cam.cull_mask = saved_mask
			main.room6.cam_mode = -1   # (room6.gd sets the mask afresh)
	if inside: cam.cull_mask = HOLO_LAYER
	else: cam.cull_mask &= ~HOLO_LAYER
	var show_in := not inside and visible and door_k > 0.0
	var show_out := inside and door_k > 0.0
	in_quad.visible = show_in
	out_quad.visible = show_out
	in_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if show_in else SubViewport.UPDATE_DISABLED
	out_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if show_out else SubViewport.UPDATE_DISABLED
	var size := Vector2i(main.get_viewport().get_visible_rect().size)
	for pair in [[in_vp, in_cam, show_in], [out_vp, out_cam, show_out]]:
		if not pair[2]: continue
		var vp: SubViewport = pair[0]
		var pc: Camera3D = pair[1]
		if vp.size != size: vp.size = size
		pc.global_transform = cam.global_transform
		pc.fov = cam.fov
		pc.near = cam.near
		pc.far = cam.far


func _prompt() -> void:
	prompt = ""
	if Time.get_ticks_msec() / 1000.0 < note_until:
		prompt = note
		return
	prompt = arcade.prompt(main.player_pos)
	if prompt != "": return
	if loaded >= 0:
		var id: String = GAMES[loaded][1]
		var starting: bool = (id == "gridrunner" and gridrunner.exhibit.taken <= 0) or (id == "rescue" and rescue.taken <= 0) or (round.has(id) and round[id].exhibit.taken <= 0)
		if looking():
			prompt = GAMES[loaded][0] + ": paused - walk round it      A (E): play on from here      Click the left stick: leave it"
		elif _vr() != null and not starting:
			prompt = GAMES[loaded][0] + "      Click the left stick (E): pause, to walk round it"
		else:
			prompt = GAMES[loaded][0] + (": starting..." if starting else "") + "      Click the left stick (E): leave it"
		return
	if aimed >= 0:
		var id: String = GAMES[aimed][1]
		prompt = GAMES[aimed][0] + "      " + (NOT_YET[id] if NOT_YET.has(id) else "A (E, or a click): load it")


func _tests() -> void:
	for n in 4:   # (tests: arcadeN - at frame 60 the visitor at the working cabinet N (0 Akka Arrh, 1 I, Robot, 2 Polybius, 3 Plazma Pong), playing it)
		if main.tries.has("arcade%d" % n) and frames == 60:
			var c = arcade.cabs[n]
			main.player_pos = c.at + c.front() * 0.75 + Vector3(0, lv, 0)
			arcade.use(main.player_pos)
			print("arcade: playing %s at frame %d" % [c.title, frames])
		if main.tries.has("arcade%d" % n) and frames % 600 == 0: print(arcade.state_text())
		if main.tries.has("arcade%d" % n) and frames in [600, 1200] and arcade.cabs[n].exhibit.taken > 0:   # (its own picture)
			arcade.cabs[n].exhibit.picture.get_image().save_png(main.userdata.path_join("arcade_%d.png" % frames))
	for n in 4:   # (--x=arcfilmN: cabinet N's attract mode filmed - arcade.gd film_tick)
		if main.tries.has("arcfilm%d" % n) and frames >= 30: arcade.film_tick(n)
	# (tests: arclookN - the arcade looked at, from a place in the room's own metres (east of its west wall, south of its
	# north wall), a turn and a tilt: 0 from the doorway, 1 the north row, 2 Polybius's nook, 3 its stain, 4 the south
	# side, 5 back to the doorway, 6 the ceiling, 7 the Atari wall, 8 the hatch, 9 the sign from the corridor)
	var looks := [[0.5, 5.0, -PI / 2.0, -0.04], [4.2, 4.2, 0.2, -0.02], [8.45, 6.9, PI, -0.12], [8.75, 8.05, PI, -0.95], [2.2, 5.6, -PI * 0.72, -0.08],
			[8.6, 5.0, PI / 2.0, -0.03], [5.0, 5.4, 0.3, 0.75], [6.9, 5.0, -PI / 2.0, 0.2], [2.9, 7.0, PI * 0.82, -0.05], [-2.4, 3.2, -PI * 0.68, 0.12]]
	for n in looks.size():
		if main.tries.has("arclook%d" % n) and frames >= 30 and frames < 4000:
			main.player_pos = Vector3(arcade.x0 + looks[n][0], lv, arcade.zs + looks[n][1])
			main.yaw = looks[n][2]
			main.pitch = looks[n][3]
	if main.tries.has("arcmap") and frames == 40:   # (tests: where the visitor may walk in the arcade - # may not; 4 cells a metre, north at the top)
		for j in 40:
			var line := ""
			for i in 40: line += "." if allowed(Vector3(arcade.x0 + (i + 0.5) * 0.25, lv, arcade.zs + (j + 0.5) * 0.25)) else "#"
			print("arcade map: ", line)
	if main.tries.has("arcbright"): arcade.dressing.bright = 4.0   # (tests: the room's lamps x4 - to see what is there)
	arcade.dressing.steady = main.tries.has("arcsteady")           # (tests: no flicker)
	if main.tries.has("holopause"):   # (tests: a game loaded at 400, paused at 2600, walked to one side, resumed at 3600)
		if frames == 2600: step_back()
		if frames > 2600 and frames < 3000:
			main.player_pos += Vector3(0.006, 0, 0.004)
			main.yaw -= 0.0016
		if frames == 3600: use(main.player_pos, main.yaw, main.pitch)
		if frames in [2500, 3100, 3500, 4000]:
			print("holodeck: frame %d  looking %s  at %s" % [frames, looking(), main.player_pos])
			if _vr() != null and _vr().exhibit.picture != null:   # (the game's own eye)
				_vr().exhibit.picture.get_image().save_png(main.userdata.path_join("holopause_%d.png" % frames))
	if main.tries.has("holoturn") and frames == 1600:   # (tests: a game loaded, the look turned - its head follows)
		main.yaw = 0.6
		main.pitch = 0.25
		print("holodeck: the look turned at frame %d" % frames)
	if main.tries.has("holoback") and frames == 200:   # (tests: in the holodeck, looking back at the door)
		main.player_pos = Vector3(cx + 2.5, lv, z1 - 7.0)
		main.yaw = main._yaw_to(main.player_pos, Vector3(cx, 0, z1))
	if main.tries.has("doorlook") and frames == 200:   # (tests: in the corridor before the door, it open)
		main.player_pos = Vector3(cx - 0.5, lv, z1 + 2.6)
		main.yaw = 0.0
	for t in main.tries:
		var s := str(t)
		if s.begins_with("holo") and s.length() == 5 and frames == 400:
			main.player_pos = panel_at + Vector3(0, 0, 2.2)
			main.yaw = 0.0
			main.pitch = 0.0
			_load(int(s.substr(4)))
			print("holodeck: loaded %d at frame %d (%s)" % [loaded, frames, prompt])
		if s.begins_with("holo") and s.length() == 5 and frames > 400 and frames % 600 == 0:
			print("holodeck: frame %d  %s   %s   Rescue %d pictures" % [frames, gridrunner.state_text(), _round_text(), rescue.taken])


func close() -> void:
	arcade.close()
	gridrunner.close()
	for g in round.values(): g.close()
	rescue.close()


func state_text() -> String:
	return "room 8: door %.2f  %s  loaded %s   %s   Rescue %s" % [door_k, "INSIDE" if inside else "outside",
		"-" if loaded < 0 else GAMES[loaded][0], gridrunner.state_text() + "   " + _round_text(), "off" if rescue.asleep else "%d pictures" % rescue.taken] + "\n" + arcade.state_text()


func _round_text() -> String:
	var t := PackedStringArray()
	for g in round.values(): t.append(g.state_text())
	return "   ".join(t)
