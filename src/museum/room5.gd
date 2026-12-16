# THE WAY DOWN (owner 2026-12-16; a block-out): from the Tempest Zone's plain, 6 ft behind the Jaguar's TV, a second
# flight of stairs goes down through the floor - the same height and length as the climb, mirroring it. At its foot a
# tube tunnel (a flat floor, round walls) whose walls play VLM2 live (TUBE_EFFECT - the owner asked for "scene 91"; the lurid
# yellow and green pattern, repeating along it; tunnel_wall.gdshader), its floor shiny with their colours (SSR). Tempest
# 3000's music fades in along it (Museum\audio\t3k, tools/museum/t3k_music.py: the owner's own disc's tracks). At its
# end a small cosy room: a DVD player and a 16:9 TV a little bigger than the Jaguar's - Tempest 3000 (t3k.exe) in its
# attract mode, silent; A to play it (the view before the TV, filling it). Its other door: a long room, 2:5, the
# doors at its narrow ends, Pocket PC Deflex and Hover Bovver 2 in the middle of its long walls. Then the Gridrunner++
# room: the game on the wall ahead as one comes in, in portrait - started, the sides slide out to the full 16:9 of
# Frogacuda's enhanced port.
#
# Three parts of the museum (main.gd Zone TUBE: the stairs' lower half, the tunnel and the T3K room; POCKET; GRID),
# each on only while the visitor is in it. All at ground level east of the stairs' foot, clear of the hall and the
# second room (main.gd --x=zonemap).
#
# NOT YET (the block-out's placeholders): Deflex and Hover Bovver 2 (pcvm: our ptc.dll would send the museum its
# pictures) and Gridrunner++ (grpp_enhanced.exe) have no museum link yet - their screens are labelled, and A at the
# Gridrunner++ wall slides its sides to show the shape. Tests: --x=warp10 .. (main.gd warp_places), tube, t3kplay.
extends Node3D

const Exhibit := preload("res://exhibit.gd")
const Geom := preload("res://geom.gd")
const LAYER := 16                    # render layer 5, as a mask
const TUBE := 4                      # main.gd's Zone values: the tunnel's part, the long room's, Gridrunner++'s
const POCKET := 5
const GRID := 6
const TUBE_R := 1.9                  # the tunnel: its walls' radius,
const TUBE_CY := 1.0                 # its middle's height (the floor a chord: 3.2 m wide),
const TUBE_L := 30.0                 # its length
const LANDING := 0.8                 # from the stairs' foot to the tunnel
const ROOM_T := Vector3(5.0, 2.6, 5.0)     # the T3K room: x, height, z
const ROOM_P := Vector3(20.0, 4.0, 8.0)    # the long room (2:5, the doors at its narrow ends)
const ROOM_G := Vector3(12.0, 7.0, 14.0)   # the Gridrunner++ room
const DOOR := Vector2(1.4, 2.2)      # a doorway: width, height
const WALL := 0.2
const GRID_SCREEN := Vector2(8.0, 4.5)     # Gridrunner++'s wall: 16:9; in portrait its middle 9:16 shows
const T3K_TV := Vector2(0.93, 0.52)  # a 42" 16:9 TV (the Jaguar's is a 24" 4:3)
const TUBE_EFFECT := 91             # VLM2's effect on the walls (the owner's "91": yellow and green, like oils mixing)
# - but only on very quiet sound (loud: a blue snowflake; silence: flat green): VLM2 hears its own copy of the tunnel's
# tune at x0.0008 (tools/museum/t3k_music.py: trackNN_vlm.wav), round (--music-loop), not the PC's sound.
const T3K_TRACK := 1                 # Museum\audio\t3k\trackNN.ogg: the tunnel's tune

var main: Node
var room4: Node
var root := ""
var ez := 0.0
var top := 0.0                       # the plain's floor (room4.TOP)
var run := 0.3
var rise := 0.19
var steps := 40
var hz := 0.65                       # the stairs' half width
var dn0 := 0.0                       # the down stairs: their top step's front, their foot
var dn1 := 0.0
var dn_open := 0.0                   # (room4.gd: the plain open over the stairs to here, their roof from here)
var tx0 := 0.0                       # the tunnel
var tx1 := 0.0
var floor_half := 0.0                # the tunnel floor's half width
var r0 := 0.0                        # the T3K room's west and east walls
var r1 := 0.0
var p0 := 0.0                        # the long room's
var p1 := 0.0
var g0 := 0.0                        # the Gridrunner++ room's
var g1 := 0.0
var tv_at := Vector3.ZERO            # the T3K TV's glass, its middle
var vlm2: Exhibit
var t3k: Exhibit
var wall_mat: ShaderMaterial
var tv_mat: StandardMaterial3D
var tube_lamps: Array[OmniLight3D] = []
var music: AudioStreamPlayer
var shutters: Array[MeshInstance3D] = []
var shutter_k := 0.0
var grid_open := false
var playing := false                 # T3K played (the view before its TV)
var vlm_played := false              # the tunnel's VLM2 played: the pad is its (the owner finding the setting)
var vlm_pose := []                   # ... the view held where it was
var vlm_effect := -1                 # ... its effect, as it says (its state)
var vlm_beat := 0
var near_walls := false
var near_tv := false
var near_grid := false
var prompt := ""
var fades := [0.0, 0.0, 0.0]         # each part's sound level (main.gd zone_k), TUBE POCKET GRID
var frames := 0
var tint := Color(0.5, 0.6, 0.1)     # the tunnel's light, from the VLM2's picture
var auto := ""


func setup(main_: Node, room4_: Node, ud: String, port: int) -> void:
	main = main_
	room4 = room4_
	root = ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
	ez = room4.ez
	top = room4.TOP
	run = room4.RUN
	rise = room4.RISE
	steps = room4.STEPS
	hz = room4.W / 2.0
	dn0 = room4.dn0
	dn1 = dn0 + steps * run
	dn_open = room4.dn_open
	tx0 = dn1 + LANDING
	tx1 = tx0 + TUBE_L
	floor_half = sqrt(TUBE_R * TUBE_R - TUBE_CY * TUBE_CY)
	r0 = tx1
	r1 = r0 + ROOM_T.x
	p0 = r1 + WALL
	p1 = p0 + ROOM_P.x
	g0 = p1 + WALL
	g1 = g0 + ROOM_G.x
	vlm2 = Exhibit.new("vlm2", port, ud.path_join("room5_vlm2"))
	vlm2.program = "lightsynth/vlm2.exe"
	vlm2.program_args = PackedStringArray(["--effect=%d" % TUBE_EFFECT, "--winsize=640x480"])
	var quiet := root.path_join("Museum/audio/t3k/track%02d_vlm.wav" % T3K_TRACK)
	if FileAccess.file_exists(quiet): vlm2.program_args.append_array(["--music=" + quiet, "--music-loop"])
	vlm2.asleep = true
	t3k = Exhibit.new("t3k", port + 1, ud.path_join("room5_t3k"))
	t3k.program = "tempest/t3k.exe"
	t3k.program_args = PackedStringArray(["--winsize=1280x720"])
	t3k.asleep = true
	var tune := root.path_join("Museum/audio/t3k/track%02d.ogg" % T3K_TRACK)
	if FileAccess.file_exists(tune):
		var st := AudioStreamOggVorbis.load_from_file(tune)
		if st != null:
			st.loop = true
			music = AudioStreamPlayer.new()
			music.stream = st
			music.volume_db = -80.0
			add_child(music)
	visible = false
	_build()


# ------------------------------------------------------------------------------------------------------- building

func _mat(colour: Color, rough := 0.9, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	m.metallic = metal
	return m


func _slab(a: Vector3, b: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = (b - a).abs()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = (a + b) / 2.0
	mi.layers = LAYER
	add_child(mi)
	return mi


func _lamp(pos: Vector3, colour: Color, energy: float, reach: float) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.position = pos
	o.light_color = colour
	o.light_energy = energy
	o.omni_range = reach
	o.omni_attenuation = 1.3
	o.light_cull_mask = LAYER
	add_child(o)
	return o


func _label(text: String, at: Vector3, yaw: float, size := 48) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.004
	l.modulate = Color(0.85, 0.85, 0.95)
	l.position = at
	l.rotation.y = yaw
	l.layers = LAYER
	add_child(l)
	return l


# A wall across the way (at x, from z0 to z1, h high), with a doorway in its middle (ez) if door.
func _wall_x(x: float, z0: float, z1: float, h: float, mat: Material, door := true) -> void:
	if not door:
		_slab(Vector3(x, 0, z0), Vector3(x + WALL, h, z1), mat)
		return
	_slab(Vector3(x, 0, z0), Vector3(x + WALL, h, ez - DOOR.x / 2.0), mat)
	_slab(Vector3(x, 0, ez + DOOR.x / 2.0), Vector3(x + WALL, h, z1), mat)
	_slab(Vector3(x, DOOR.y, ez - DOOR.x / 2.0), Vector3(x + WALL, h, ez + DOOR.x / 2.0), mat)


# A box room from x0 to x1 (z: ez +- size.z / 2), its walls along x, a floor and a ceiling (the end walls: _wall_x).
func _room(x0: float, x1: float, size: Vector3, wall: Material, floor_mat: Material, ceiling: Material) -> void:
	var hw := size.z / 2.0
	_slab(Vector3(x0 - WALL, -0.2, ez - hw), Vector3(x1, 0, ez + hw), floor_mat)   # (from under its west wall: the doorway's floor)
	_slab(Vector3(x0, size.y, ez - hw - WALL), Vector3(x1, size.y + WALL, ez + hw + WALL), ceiling)
	_slab(Vector3(x0, 0, ez - hw - WALL), Vector3(x1, size.y, ez - hw), wall)
	_slab(Vector3(x0, 0, ez + hw), Vector3(x1, size.y, ez + hw + WALL), wall)


func _build() -> void:
	_build_stairs()
	_build_tube()
	_build_t3k_room()
	_build_long_room()
	_build_grid_room()


# The stairs down, the climb mirrored (geom.gd: the steps one solid, each wall one piece, the roof one flat slope H
# over the steps' backs): open to the plain's sky to dn_open, where the roof meets the plain's underside. Dim lamps
# turning from the plain's purple to the tunnel's yellow-green on the way down.
func _ceiling_y(x: float) -> float:
	return top - (x - dn0) / run * rise + room4.H - rise


func _build_stairs() -> void:
	var wall := _mat(Color(0.16, 0.15, 0.18))
	var tread := _mat(Color(0.13, 0.12, 0.14), 0.7)
	var hole := hz + WALL
	Geom.solid(self, Geom.flight(dn0, top, run, -rise, steps), ez - hz, ez + hz, tread, LAYER)
	var low := _ceiling_y(dn1)   # (the roof at the foot: the landing's ceiling)
	var walls := PackedVector2Array([Vector2(dn0, 0), Vector2(dn1, 0), Vector2(dn1, low), Vector2(dn_open, top - 0.4),
		Vector2(dn_open, top), Vector2(dn0, top)])
	Geom.solid(self, walls, ez - hole, ez - hz, wall, LAYER)
	Geom.solid(self, walls, ez + hz, ez + hole, wall, LAYER)
	Geom.solid(self, PackedVector2Array([Vector2(dn_open, top - 0.4), Vector2(dn1, low), Vector2(dn1, low + WALL),
		Vector2(dn_open, top - 0.2)]), ez - hole, ez + hole, wall, LAYER)
	for k in 3:
		var i := 8 + k * 12
		_lamp(Vector3(dn0 + i * run, top - i * rise + 1.6, ez), [Color(0.5, 0.25, 0.95), Color(0.45, 0.5, 0.6), Color(0.6, 0.8, 0.2)][k], [0.1, 0.12, 0.3][k], 5.0)
	# the landing at the foot, into the tunnel: its ceiling the roof's last height
	_slab(Vector3(dn1, -0.2, ez - hz), Vector3(tx0, 0, ez + hz), tread)
	_slab(Vector3(dn1, low, ez - hole), Vector3(tx0 - WALL, low + WALL, ez + hole), wall)
	_slab(Vector3(dn1, 0, ez - hole), Vector3(tx0 - WALL, low, ez - hz), wall)
	_slab(Vector3(dn1, 0, ez + hz), Vector3(tx0 - WALL, low, ez + hole), wall)


# The tube: round walls over a flat floor (a chord of the circle), VLM2's picture on them; its floor polished.
func _build_tube() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var t0 := -asin(TUBE_CY / TUBE_R)
	var t1 := PI - t0
	var arc := 32
	var along := int(ceilf(TUBE_L))
	for i in along:
		var xa := float(i) * TUBE_L / along
		var xb := float(i + 1) * TUBE_L / along
		for j in arc:
			var ta := lerpf(t0, t1, float(j) / arc)
			var tb := lerpf(t0, t1, float(j + 1) / arc)
			var pa := Vector3(0, TUBE_CY + TUBE_R * sin(ta), TUBE_R * cos(ta))
			var pb := Vector3(0, TUBE_CY + TUBE_R * sin(tb), TUBE_R * cos(tb))
			var va := float(j) / arc
			var vb := float(j + 1) / arc
			var quad := [[Vector3(xa, 0, 0) + pa, va], [Vector3(xb, 0, 0) + pa, va], [Vector3(xb, 0, 0) + pb, vb],
				[Vector3(xa, 0, 0) + pa, va], [Vector3(xb, 0, 0) + pb, vb], [Vector3(xa, 0, 0) + pb, vb]]
			for q in quad:
				var pt: Vector3 = q[0]
				st.set_normal(-Vector3(0, pt.y - TUBE_CY, pt.z).normalized())
				st.set_uv(Vector2(pt.x, q[1]))
				st.add_vertex(pt)
	var tube := MeshInstance3D.new()
	tube.mesh = st.commit()
	tube.position = Vector3(tx0, 0, ez)
	tube.layers = LAYER
	tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wall_mat = ShaderMaterial.new()
	wall_mat.shader = load("res://tunnel_wall.gdshader") as Shader
	wall_mat.set_shader_parameter("picture", vlm2.picture)
	wall_mat.set_shader_parameter("gain", 0.0)
	tube.material_override = wall_mat
	add_child(tube)
	# the floor: dark and polished - the walls' colours in it
	_slab(Vector3(tx0, -0.2, ez - floor_half - 0.1), Vector3(tx1, 0, ez + floor_half + 0.1), _mat(Color(0.03, 0.03, 0.035), 0.06, 0.3))
	# the tunnel's two ends: a wall each with its doorway (the stairs' landing; the T3K room)
	var end := _mat(Color(0.12, 0.12, 0.1))
	_wall_x(tx0 - WALL, ez - TUBE_R - 0.2, ez + TUBE_R + 0.2, TUBE_CY + TUBE_R + 0.2, end)
	# its light: from the walls' colours (update: tint), along its top
	for k in 5:
		tube_lamps.append(_lamp(Vector3(tx0 + (k + 0.5) * TUBE_L / 5.0, TUBE_CY + TUBE_R - 0.5, ez), Color(0.6, 0.8, 0.2), 0.0, 7.0))


# The T3K room: small and warm - a rug, a low sofa facing the TV on the north wall, the DVD player under it.
func _build_t3k_room() -> void:
	var wall := _mat(Color(0.32, 0.22, 0.16))
	var wood := _mat(Color(0.22, 0.13, 0.07), 0.6)
	_room(r0 + WALL, r1, ROOM_T, wall, wood, _mat(Color(0.3, 0.27, 0.24)))
	# one wall between the tunnel and the room (as high as the tunnel), one to the long room (as high as it)
	_wall_x(r0, ez - ROOM_T.z / 2.0 - WALL, ez + ROOM_T.z / 2.0 + WALL, TUBE_CY + TUBE_R + 0.2, wall)
	_wall_x(r1, ez - ROOM_P.z / 2.0 - WALL, ez + ROOM_P.z / 2.0 + WALL, ROOM_P.y, wall)
	var mid := (r0 + WALL + r1) / 2.0
	_slab(Vector3(mid - 1.2, 0, ez - 1.0), Vector3(mid + 1.2, 0.015, ez + 1.0), _mat(Color(0.35, 0.12, 0.1)))   # the rug
	var sofa := _mat(Color(0.2, 0.25, 0.32), 0.95)
	_slab(Vector3(mid - 1.0, 0, ez + 1.6), Vector3(mid + 1.0, 0.42, ez + 2.4), sofa)
	_slab(Vector3(mid - 1.0, 0.42, ez + 2.15), Vector3(mid + 1.0, 0.85, ez + 2.45), sofa)
	var black := _mat(Color(0.02, 0.02, 0.025), 0.4)
	var back := ez - ROOM_T.z / 2.0
	_slab(Vector3(mid - 0.6, 0, back + 0.05), Vector3(mid + 0.6, 0.5, back + 0.45), wood)   # the stand
	_slab(Vector3(mid - 0.22, 0.5, back + 0.12), Vector3(mid + 0.22, 0.56, back + 0.4), black)   # the DVD player
	_slab(Vector3(mid - 0.05, 0.5, back + 0.2), Vector3(mid + 0.05, 0.62, back + 0.26), black)   # the TV's foot
	tv_at = Vector3(mid, 0.62 + T3K_TV.y / 2.0 + 0.04, back + 0.25)
	_slab(tv_at + Vector3(-T3K_TV.x / 2.0 - 0.03, -T3K_TV.y / 2.0 - 0.03, -0.04), tv_at + Vector3(T3K_TV.x / 2.0 + 0.03, T3K_TV.y / 2.0 + 0.03, 0.0), black)
	var glass := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = T3K_TV
	glass.mesh = q
	glass.position = tv_at + Vector3(0, 0, 0.006)
	glass.layers = LAYER
	tv_mat = StandardMaterial3D.new()
	tv_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tv_mat.albedo_texture = t3k.picture
	tv_mat.albedo_color = Color(0, 0, 0)
	glass.material_override = tv_mat
	add_child(glass)
	_lamp(Vector3(mid, ROOM_T.y - 0.4, ez + 0.3), Color(1.0, 0.72, 0.45), 1.2, 6.0)
	_lamp(Vector3(r1 - 0.5, 1.4, ez + 2.0), Color(1.0, 0.6, 0.35), 0.5, 3.0)   # (a lamp in the corner)
	_lamp(tv_at + Vector3(0, 0, 0.6), Color(0.4, 0.5, 1.0), 0.2, 2.5)   # (the TV's glow)


# The long room, 2:5, the doors at its narrow ends; the two Pocket PC games in the middle of its long walls.
func _build_long_room() -> void:
	var wall := _mat(Color(0.18, 0.2, 0.24))
	_room(p0, p1, ROOM_P, wall, _mat(Color(0.12, 0.12, 0.14), 0.3, 0.1), _mat(Color(0.2, 0.2, 0.22)))
	_wall_x(p1, ez - ROOM_G.z / 2.0 - WALL, ez + ROOM_G.z / 2.0 + WALL, ROOM_G.y, wall)   # (as high as Gridrunner++'s room)
	var mid := (p0 + p1) / 2.0
	var pocket := Vector2(2.1, 2.8)   # a Pocket PC's 240 x 320, upright
	for k in 2:
		var side := -1.0 if k == 0 else 1.0
		var z := ez + side * (ROOM_P.z / 2.0 - 0.05)   # (the frame against the wall)
		_slab(Vector3(mid - pocket.x / 2.0 - 0.15, 0.6, z - 0.05), Vector3(mid + pocket.x / 2.0 + 0.15, 0.6 + pocket.y + 0.3, z + 0.05), _mat(Color(0.05, 0.05, 0.06), 0.4))
		var face := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = pocket
		face.mesh = q
		face.position = Vector3(mid, 0.75 + pocket.y / 2.0, z - side * 0.08)
		face.rotation.y = 0.0 if k == 0 else PI
		face.layers = LAYER
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.04, 0.05, 0.09)
		face.material_override = m
		add_child(face)
		var title: String = ["DEFLEX\n(Pocket PC, 2000)", "HOVER BOVVER 2\n(Pocket PC, 2000)"][k]
		_label(title + "\n\nto come: its program\nwith the museum's link", face.position + Vector3(0, 0, -side * 0.03), face.rotation.y, 40)
		_lamp(Vector3(mid, 3.4, z - side * 1.5), Color(0.9, 0.9, 1.0), 0.6, 5.0)
	_lamp(Vector3(p0 + 3.0, 3.5, ez), Color(0.8, 0.85, 1.0), 0.5, 7.0)
	_lamp(Vector3(p1 - 3.0, 3.5, ez), Color(0.8, 0.85, 1.0), 0.5, 7.0)


# The Gridrunner++ room: the screen on the wall ahead, 16:9, its sides shut (portrait) until the game starts.
func _build_grid_room() -> void:
	var wall := _mat(Color(0.06, 0.06, 0.08))
	_room(g0, g1, ROOM_G, wall, _mat(Color(0.05, 0.05, 0.06), 0.25, 0.2), wall)
	_wall_x(g1, ez - ROOM_G.z / 2.0 - WALL, ez + ROOM_G.z / 2.0 + WALL, ROOM_G.y, wall, false)
	var sy := 3.4
	var face := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = GRID_SCREEN
	face.mesh = q
	face.position = Vector3(g1 - 0.02, sy, ez)
	face.rotation.y = -PI / 2.0
	face.layers = LAYER
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.03, 0.06, 0.05)
	face.material_override = m
	add_child(face)
	_label("GRIDRUNNER++\nFrogacuda's enhanced port\n\nto come: its program with the museum's link", face.position + Vector3(-0.03, 0, 0), -PI / 2.0, 56)
	var band := GRID_SCREEN.y * 9.0 / 16.0   # (portrait: the middle 9:16)
	var leaf := (GRID_SCREEN.x - band) / 2.0
	var shut := _mat(Color(0.1, 0.1, 0.12), 0.5, 0.4)
	for k in 2:
		var side := -1.0 if k == 0 else 1.0
		var s := _slab(Vector3(-0.05, -GRID_SCREEN.y / 2.0 - 0.1, -leaf / 2.0), Vector3(0.05, GRID_SCREEN.y / 2.0 + 0.1, leaf / 2.0), shut)
		s.position = Vector3(g1 - 0.12, sy, ez + side * (band / 2.0 + leaf / 2.0))
		shutters.append(s)
	_lamp(Vector3(g1 - 4.0, 5.5, ez), Color(0.5, 0.9, 0.6), 0.6, 10.0)
	_lamp(Vector3(g0 + 2.0, 3.0, ez), Color(0.7, 0.7, 0.8), 0.3, 6.0)


# ------------------------------------------------------------------------------------------------------- where

func stair_y(x: float) -> float:
	return top - clampf((x - dn0) / run * rise, 0.0, top)


func _in_stairs(p: Vector3) -> bool:
	return absf(p.z - ez) < hz + 0.1 and p.x >= dn0 - 0.3 and p.x <= dn1 + 0.3


# Feet on the down stairs' slope (not on the plain over them, nor below).
func on_stairs(p: Vector3) -> bool:
	return _in_stairs(p) and absf(p.y - stair_y(p.x)) < 0.6


# Which part of the museum (main.gd Zone) a place is in, or -1: none of these. The stairs' upper half is still the
# Tempest Zone's (its sky is above); the ground-level rooms only at ground level (the plain lies over them).
func zone_at(p: Vector3) -> int:
	if on_stairs(p): return TUBE if p.y < top * 0.5 else -1
	if p.y > 1.2: return -1
	if absf(p.z - ez) > 8.0: return -1
	if p.x >= dn1 and p.x < r1 + WALL / 2.0 and absf(p.z - ez) < ROOM_T.z / 2.0 + 0.3: return TUBE
	if p.x >= r1 + WALL / 2.0 and p.x < p1 + WALL / 2.0 and absf(p.z - ez) < ROOM_P.z / 2.0 + 0.3: return POCKET
	if p.x >= p1 + WALL / 2.0 and p.x < g1 + 0.5 and absf(p.z - ez) < ROOM_G.z / 2.0 + 0.3: return GRID
	return -1


func allowed(p: Vector3) -> bool:
	var dz := absf(p.z - ez)
	if on_stairs(p) and dz < hz - 0.3: return true
	if p.y > 1.2: return false
	if p.x >= dn1 - 0.1 and p.x <= tx0 + 0.3 and dz < hz - 0.3: return true                         # the landing
	if p.x >= tx0 and p.x <= tx1 - 0.3 and dz < floor_half - 0.45: return true                         # the tunnel
	if dz < DOOR.x / 2.0 - 0.3 and (absf(p.x - r0 - WALL / 2.0) < 0.6 or absf(p.x - r1 - WALL / 2.0) < 0.6 or absf(p.x - p1 - WALL / 2.0) < 0.6): return true   # the doorways
	if p.x > r0 + WALL + 0.3 and p.x < r1 - 0.3 and dz < ROOM_T.z / 2.0 - 0.3:                          # the T3K room
		if p.z < tv_at.z + 0.5 and absf(p.x - tv_at.x) < 0.9: return false                             # (the stand)
		if p.z > ez + 1.4 and absf(p.x - tv_at.x) < 1.25: return false                                 # (the sofa)
		return true
	if p.x > p0 + 0.3 and p.x < p1 - 0.3 and dz < ROOM_P.z / 2.0 - 0.4: return true                    # the long room
	if p.x > g0 + 0.3 and p.x < g1 - 0.6 and dz < ROOM_G.z / 2.0 - 0.4: return true                    # Gridrunner++'s
	return false


# The feet's height on the stairs (main.gd: in place of room4.gd floor_y there) - never more than a step a frame.
func floor_y(p: Vector3) -> float:
	var y := stair_y(p.x)
	if absf(y - p.y) > 0.5: return p.y
	return y


# A light's part (main.gd _light_part): where it is.
func light_part(l: Node3D) -> int:
	var at := l.global_position
	if _in_stairs(at): return TUBE
	var z := zone_at(Vector3(at.x, 0, at.z))
	return z if z >= 0 else TUBE


func busy() -> bool:
	return playing or vlm_played


func pose() -> Array:
	if vlm_played: return vlm_pose
	return [tv_at + Vector3(0, 0, 0.5), 0.0, 0.0]


func use(p: Vector3, _yaw: float, _pitch: float) -> bool:
	if not visible or playing: return false
	if near_tv:
		_play(true)
		return true
	if near_grid:
		grid_open = not grid_open
		return true
	if near_walls and not vlm2.asleep:
		vlm_played = true
		vlm_pose = [main.player_pos + Vector3(0, main.EYE, 0), main.yaw, main.pitch]
		return true
	return false


func put_down() -> void:
	if playing: _play(false)
	if vlm_played: vlm_played = false


func _play(on: bool) -> void:
	playing = on
	main.player_pos = Vector3(tv_at.x, 0, tv_at.z + 1.3)
	main.yaw = 0.0
	main.pitch = -0.1 if not on else 0.0
	main._begin_move(1.2)


# ------------------------------------------------------------------------------------------------- every frame

# zone: the visitor's part (main.gd); fade_: each of TUBE, POCKET, GRID's sound level.
func update(delta: float, p: Vector3, pad: Array, hz_: float, zone: int, fade_: Array) -> void:
	frames += 1
	fades = fade_
	_tests()
	var mine := zone == TUBE or zone == POCKET or zone == GRID or zone == 3   # (3: the Tempest Zone - the stairs' top)
	visible = mine
	# the tunnel's programs: on while its part is (or fading out)
	var tube_on: bool = zone == TUBE or fades[0] > 0.0
	if tube_on:
		if vlm2.asleep: vlm2.wake()
		if t3k.asleep: t3k.wake()
	elif not vlm2.asleep:
		vlm2.sleep()
		t3k.sleep()
		if playing: _play(false)
		vlm_played = false
	var buttons: int = pad[0]
	if not vlm2.asleep:
		vlm2.poll()
		vlm2.send_tick(buttons if vlm_played else 0, pad[1] if vlm_played else [0, 0, 0, 0, 0, 0], vlm_played, hz_)
		vlm2.receive(0)
		if vlm2.state.size() >= 12 and vlm2.state.slice(0, 4).get_string_from_ascii() == "VLM2":
			var e := vlm2.state.decode_s32(4)
			vlm_beat = vlm2.state.decode_s32(8)
			if e != vlm_effect and vlm_played: main._say("VLM2: Effect %d" % e, 2.5)
			vlm_effect = e
		if vlm2.pic_w > 0: wall_mat.set_shader_parameter("gain", 1.0)
		if frames % 6 == 0 and vlm2.picture_image != null and vlm2.pic_w > 0: _tint()
	if not t3k.asleep:
		t3k.poll()
		t3k.volume = int(255.0 * fades[0]) if playing else 0
		t3k.send_tick(buttons if playing else 0, pad[1] if playing else [0, 0, 0, 0, 0, 0], playing, hz_)
		if t3k.lost:
			t3k.lost = false
			if playing: _play(false)
		t3k.receive(0)
		if t3k.pic_w > 0: tv_mat.albedo_color = Color(1, 1, 1)
	for l in tube_lamps:
		l.light_color = tint
		l.light_energy = lerpf(l.light_energy, 0.4 + 1.6 * tint.get_luminance() if vlm2.pic_w > 0 else 0.0, minf(1.0, delta * 4.0))
	# the tune: in along the tunnel, full in the T3K room, gone while T3K is played (it has its own)
	if music != null:
		var want := 0.0
		if zone == TUBE and p.y < 1.2: want = lerpf(0.05, 1.0, smoothstep(tx0, tx0 + TUBE_L * 0.8, p.x))
		if playing: want = 0.0
		want *= fades[0]
		var now := db_to_linear(music.volume_db) if music.playing else 0.0
		now = move_toward(now, want, delta * (2.0 if playing else 0.4))
		if want > 0.001 and not music.playing:
			music.volume_db = -80.0
			music.play()
		music.volume_db = linear_to_db(maxf(now, 0.0001))
		if want <= 0.001 and now <= 0.001 and music.playing: music.stop()
	# Gridrunner++'s sides: out when started (the 16:9), in again
	shutter_k = move_toward(shutter_k, 1.0 if grid_open else 0.0, delta / 1.6)
	var k := smoothstep(0.0, 1.0, shutter_k)
	var band := GRID_SCREEN.y * 9.0 / 16.0
	var leaf := (GRID_SCREEN.x - band) / 2.0
	for i in shutters.size():
		var side := -1.0 if i == 0 else 1.0
		shutters[i].position.z = ez + side * (band / 2.0 + leaf / 2.0 + k * leaf)
	near_tv = zone == TUBE and p.x > r0 and p.x < r1 and Vector2(p.x - tv_at.x, p.z - tv_at.z).length() < 2.6
	near_grid = zone == GRID and p.x > g1 - 7.0
	near_walls = zone == TUBE and p.x > tx0 and p.x < tx1 and p.y < 1.2
	prompt = ""
	if vlm_played: prompt = "VLM2: Effect %d   (beat detection: %s)      D-pad left / right: the effect -1 / +1, up / down: -10 / +10      Back (Backspace): its menu      Click the left stick (E): stop" % [vlm_effect, ["off", "RAQ 1", "RAQ 2"][clampi(vlm_beat, 0, 2)]]
	elif playing: prompt = "Tempest 3000      Back (Backspace): its menu      Click the left stick (E): back to the sofa"
	elif near_tv: prompt = "Tempest 3000 on the DVD player      A (E, or a click): play it"
	elif near_walls: prompt = "VLM2 on the walls: Effect %d      A (E, or a click): play it" % vlm_effect
	elif near_grid: prompt = "Gridrunner++ - Frogacuda's enhanced port      A (E, or a click): " + ("close it to portrait" if grid_open else "start it (the sides slide out to 16:9)") + "      (the game itself: to come)"


# The tunnel's light: the VLM2 picture's colour, a few points of it.
func _tint() -> void:
	var img: Image = vlm2.picture_image
	var sum := Vector3.ZERO
	var n := 0
	for i in 5:
		for j in 4:
			var c := img.get_pixel(int((i + 0.5) * img.get_width() / 5.0), int((j + 0.5) * img.get_height() / 4.0))
			sum += Vector3(c.r, c.g, c.b)
			n += 1
	var c := Color(sum.x / n, sum.y / n, sum.z / n)
	var m := maxf(c.r, maxf(c.g, c.b))
	if m > 0.02: c = c / m   # (its hue, full: the brightness is the lamps' energy)
	tint = tint.lerp(c, 0.3)


func _tests() -> void:
	if main.tries.has("t3kplay") and frames == 400:
		main.player_pos = Vector3(tv_at.x, 0, tv_at.z + 1.3)
		_play(true)
	if main.tries.has("gridopen") and frames == 300: grid_open = true
	if main.tries.has("vlmplay") and frames == 300:   # (tests: the VLM2 played, the effect stepped on by the museum's pad)
		near_walls = true
		use(main.player_pos, 0.0, 0.0)
	if main.tries.has("vlmplay") and frames == 700: print("vlmplay: played %s, the overlay: %s" % [str(vlm_played), prompt])
	if main.tries.has("descend") and frames >= 300 and main.player_pos.x < r0 + 2.0:   # (tests: down the stairs and along the tunnel at a walk)
		main.player_pos.x += 0.025
		main.player_pos.z = ez
		if on_stairs(main.player_pos): main.player_pos.y = floor_y(main.player_pos)
		main.yaw = -PI / 2.0
		if frames % 120 == 0: print("descend: x %.1f y %.2f  zone %d  music %s  tunnel VLM2 %s" % [main.player_pos.x - dn0, main.player_pos.y, main.zone, "%.0f dB" % music.volume_db if music != null and music.playing else "quiet", "on" if not vlm2.asleep else "off"])
	if main.tries.has("vlm2shot") and frames % 150 == 0 and vlm2.picture_image != null and vlm2.pic_w > 0:   # (tests: the VLM2's own picture)
		vlm2.picture_image.save_png(main.userdata.path_join("vlm2_%d.png" % frames))


func close() -> void:
	vlm2.close()
	t3k.close()


func state_text() -> String:
	return "room 5: the tunnel's VLM2 %s   T3K %s%s   music %s" % ["off" if vlm2.asleep else "on, %d pictures" % vlm2.taken,
		"off" if t3k.asleep else "on, %d pictures" % t3k.taken, " (played)" if playing else "",
		"none" if music == null else ("%.0f dB" % music.volume_db if music.playing else "quiet")]
