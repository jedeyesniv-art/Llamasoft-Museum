# The museum (spikes, 2026-12-15): a white hall with two exhibits, each a game played by retro8.exe (exhibit.gd,
# src/exhibit.h):
# - THE WALL: a 50-foot screen with Gridrunner on it - its picture lights the room;
# - THE LAWN: Hover Bovver as the floor, in voxels (lawn.gd) - you mow it in first person.
# Everything is built here in code for now (the hall's shapes become scenes to edit once the ideas hold).
#
# Walk: left stick / WASD, look: right stick / mouse (the stick's up / down inverted: INVERT_LOOK - the owner's way;
# an option once there are menus).
# The wall - at its mark: A / E = pick up the pad (the hall's lights go down, the view drifts in to a seat). Playing:
# click the right stick / Tab = the next seat (SEATS), click the left stick / E = put the pad down.
# The lawn - on it: A / E = mow. A fresh lawn (the game's start state: level 1) and you are the mower's rider: the
# left stick drives (by where you look), the right stick looks, click the right stick / Tab = seen from above and
# back, click the left stick / E = get off.
# The house (the game's scene where the mower is borrowed) is a picture on the flowing wall beside the lawn: with
# nobody mowing the game loops that scene there; while mowing, the view turns to it whenever the game goes there
# (a mower lost, the next lawn).
# F3 = the links' figures. Esc = leave.
# Tests (after "--"): --wall=<retro8 id> --auto-play --auto-lawn --seat=N --lawn-view=N --pos=x,z[,yaw]
#   --shot=<file.png> --shot-frame=N --quit-after=N --userdata=<dir>
extends Node3D

# (loaded by path: the project runs without Godot's editor ever having indexed it)
const Exhibit := preload("res://exhibit.gd")
const Lawn := preload("res://lawn.gd")

const WALL_PORT := 47800
const LAWN_PORT := 47801
const HALL_W := 44.0            # metres, across (x)
const HALL_L := 64.0            # along (z): the screen's wall at -32
const HALL_H := 16.0
const SCREEN_W := 15.24         # 50 feet
const SCREEN_H := SCREEN_W * 3.0 / 4.0
const SCREEN_BOTTOM := 0.9
const SCREEN_Z := -HALL_L / 2.0 + 0.06
const PLAY_SPOT := Vector3(0, 0, SCREEN_Z + 17.0)
const LAWN_AT := Vector3(0, 0, 11.4)   # the lawn's middle
const LAWN_CELL := 0.48         # metres a screen character: the figures a little larger than life
const EYE := 1.7
const WAIT_USEC := 6500         # how long a frame waits for its picture before showing the last one
const GRID_X := 4               # the screen's light: one lamp per cell of the picture
const GRID_Y := 3
const INVERT_LOOK := true       # the pad's look up / down (owner 2026-12-15: "I play invert")

enum Play { NONE, WALL, LAWN }

var wall_game := "gridrunner_c64_native"
var userdata := ""
var auto_play := false
var auto_lawn := false
# The stress test (--stress=N [--stress-size=WxH] [--stress-game=id]): N more games, each on a screen of its own in
# the middle of the hall, none played - how many the hall carries (PLAN.md has the figures).
var stress_n := 0
var stress_size := ""
var stress_game := "gridrunner_c64_native"
var stress: Array = []
var stress_got := PackedInt32Array()
var stress_from_frame := 0
var stress_from_usec := 0
# A SLEEPING SCREEN (owner 2026-12-15: two or three live games are the hall's limit): with nobody near, the wall shows
# a recorded loop of its game (Museum\loops\<game id>.ogv, made by record.bat - the CRT look and the sound in it)
# and no game runs. Coming near starts the game; its first pictures take the loop's place. Left alone, it sleeps again.
const WAKE_AT := 13.0               # metres from the wall's mark: nearer, the real game is started
const SLEEP_AT := 18.0              # ... further for SLEEP_AFTER seconds (nobody playing): the loop again
const SLEEP_AFTER := 20.0
# The lawn sleeps too: its floor is drawn from a kept copy of the game's state (the start lawn - or, with a game left
# paused, that game as it stood), the house and the lawn's screen from kept pictures; no game runs. Within
# LAWN_WAKE_AT of the lawn's middle the game is started (and loops its house scene, as before); LAWN_SLEEP_AFTER
# seconds beyond LAWN_SLEEP_AT with nobody mowing it is closed - a paused game saved first (state 2) and loaded
# again at the next waking. The kept copies are made the first time the lawn is up (the game's userdata folder).
const LAWN_WAKE_AT := 15.0
const LAWN_SLEEP_AT := 20.0
const LAWN_SLEEP_AFTER := 20.0
var lawn_kept := PackedByteArray()  # the state the sleeping lawn is drawn from
var lawn_start_kept := PackedByteArray()   # ... the start lawn's
var lawn_away := 0.0
var lawn_fresh := false             # the start state just loaded: its lawn is the one to keep
var lawn_sleep_in := -1             # frames to the sleep (a paused game's save going out first)
var house_keep: Image               # the house's picture for the sleeping lawn: the scene whole and settled
var house_most := 0                 # ... the most house cells seen, and for how many frames
var house_most_frames := 0
var lawn_screen_keep: Image         # the lawn's screen for it: the start lawn
var wall_loop: VideoStreamPlayer
var wall_live := true               # the wall shows the game itself (not the loop)
var wall_away := 0.0
var tries := PackedStringArray()    # (measuring: parts switched off - --x=notrees,noshadow,...)
var gpu_ms := 0.0
var cpu_ms := 0.0
var shot_file := ""
var shot_frame := -1
var quit_after := -1

var wall: Exhibit
var lawn_game: Exhibit
var lawn: Lawn
var lawn_setup := 0                 # 0 not linked yet, 1 driving the game to its first lawn, 2 ready (looping its intro)
var intro_saved := false            # (setup: the house scene's start is saved)
var setup_wait := 0
var lawn_game_on := false           # a game left where it was (held): A carries on with it
var lawn_elsewhere := 0             # mowing: frames the game has shown neither the lawn nor the house (it is over)
var lawn_loop_frames := 0           # the loop: frames the lawn has been up
var lawn_scene_was := true
var house_mat: ShaderMaterial
var house_cells: ImageTexture       # the cells the house scene draws in: the picture is cut out to them
var house_picture: ImageTexture     # the lawn game's picture, kept from its house scene
const HOUSE_Z0 := 2.25              # the house picture along the flowing wall: from here (its left edge) ...
const HOUSE_Z1 := 21.75             # ... to here, as seen from the lawn
const HOUSE_BOTTOM := 0.0            # (it stands on the floor, half as big again - owner 2026-12-15)
const WEST_WALL := [-15.5, -22.0, 20.0, 3.0]   # the flowing walls: x, z from / to, the sway
# (the house is on the east one - owner 2026-12-15: the lawn's right, "the direction they take the mower in")
const EAST_WALL := [16.5, -8.0, 26.0, -2.4]
var lawn_music: AudioStreamPlayer3D   # the recording played over the lawn in place of the game's tune
var lawn_passes := -1
var lawn_moves := 0
var lawn_view := 0                  # 0 the rider's eyes, 1 from above
var lawn_hud: TextureRect
var lawn_hud_region: AtlasTexture
var picture_material: ShaderMaterial
var floor_material: ShaderMaterial
var frame_count := 0
var show_stats := false
var notice := ""                    # a line for the visitor, until notice_until
var notice_until := 0.0

var player_pos := Vector3(0, 0, 27)
var yaw := 0.0
var pitch := 0.0
var camera: Camera3D
var play := Play.NONE
var light_level := 1.0              # the hall's lamps: 1 = gallery, towards 0 while the wall's game is played
var hall_lamps: Array[Light3D] = []
var hall_lamp_energy: Array[float] = []
var glow_lamps: Array[OmniLight3D] = []
var glow_now: Array[Color] = []
var env: Environment
var columns: Array[Vector3] = []    # (x, radius, z): what the visitor can't walk through
var prompt: Label
var stats: Label
var prev_buttons := {}
var dbg_take := 0.0

# The wall's seats: where the view sits while its game is played (owner 2026-12-15). It drifts there when the pad is
# picked up and back to the visitor when it is put down.
#   Close           the picture fills most of the view, the lit room around it
#   Full height     as near as it goes with the room still there: 3.5% of the view above and below the picture stays
#                   room, for the colour on the walls and floor
#   Only the game   the picture fills the view's height and the room goes dark: nothing but the game
#   Balcony         high at the back of the hall
#   Where you stand no move at all
const SEATS := ["Close", "Full height", "Only the game", "Balcony", "Where you stand"]
const ROOM_MARGIN := 0.035
var seat := 0
var pose_from_pos := Vector3.ZERO   # the view's move: from here ...
var pose_from_yaw := 0.0
var pose_from_pitch := 0.0
var pose_t := 1.0                   # ... 0..1 through it, over pose_time seconds
var pose_time := 1.0
var room_level := 1.0               # 0 = the room dark (Only the game)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--wall="): wall_game = a.trim_prefix("--wall=")
		elif a.begins_with("--game="): wall_game = a.trim_prefix("--game=")
		elif a.begins_with("--userdata="): userdata = a.trim_prefix("--userdata=")
		elif a == "--auto-play": auto_play = true
		elif a == "--auto-lawn": auto_lawn = true
		elif a.begins_with("--stress="): stress_n = int(a.substr(9))
		elif a.begins_with("--stress-size="): stress_size = a.substr(14)
		elif a.begins_with("--stress-game="): stress_game = a.substr(14)
		elif a.begins_with("--x="): tries = a.substr(4).split(",")
		elif a.begins_with("--seat="): seat = clampi(int(a.trim_prefix("--seat=")), 0, SEATS.size() - 1)
		elif a.begins_with("--lawn-view="): lawn_view = clampi(int(a.trim_prefix("--lawn-view=")), 0, 1)
		elif a.begins_with("--shot="): shot_file = a.trim_prefix("--shot=")
		elif a.begins_with("--shot-frame="): shot_frame = int(a.trim_prefix("--shot-frame="))
		elif a.begins_with("--quit-after="): quit_after = int(a.trim_prefix("--quit-after="))
		elif a.begins_with("--pos="):
			var p := a.trim_prefix("--pos=").split(",")
			player_pos = Vector3(float(p[0]), 0, float(p[1]))
			if p.size() > 2: yaw = deg_to_rad(float(p[2]))
	var root := ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
	var ud := userdata if userdata != "" else root.path_join("userdata/museum")
	wall = Exhibit.new(wall_game, WALL_PORT, ud.path_join(wall_game))
	# (its intros never skipped: the house scene is an exhibit here)
	lawn_game = Exhibit.new("hover_bovver_c64_native", LAWN_PORT, ud.path_join("hover_bovver_lawn"), "640x480",
		PackedStringArray(["--set=skip_intros=off"]))
	_build_hall()
	_build_screen()
	_build_lawn()
	_build_house()
	_build_lawn_music()
	for i in stress_n:
		var e = Exhibit.new(stress_game, 47810 + i, ProjectSettings.globalize_path("res://").path_join("../../logs/museum_stress/%d" % i).simplify_path(), stress_size)
		e.start_process()
		stress.append(e)
		stress_got.append(0)
		var m := ShaderMaterial.new()
		m.shader = load("res://screen.gdshader") as Shader
		m.set_shader_parameter("picture", e.picture)
		var q := QuadMesh.new()
		q.size = Vector2(4.0, 3.0)
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = m
		mi.position = Vector3(-12.6 + (i % 6) * 5.04, 2.0 + (i / 6) * 3.3, -8.0)
		add_child(mi)
	_build_player()
	_build_hud()
	# (with a loop to show, the wall's game sleeps until somebody comes)
	var loop_file := ProjectSettings.globalize_path("res://").path_join("../../Museum/loops/%s.ogv" % wall_game).simplify_path()
	if FileAccess.file_exists(loop_file) and not auto_play and not tries.has("noloops"):
		var stream := VideoStreamTheora.new()
		stream.file = loop_file
		wall_loop = VideoStreamPlayer.new()
		wall_loop.stream = stream
		wall_loop.loop = true
		wall_loop.visible = false       # (its picture is the wall's, not a rectangle on the glass)
		add_child(wall_loop)
		wall_loop.play()
		wall_live = false
		wall.asleep = true
	else:
		wall.start_process()
	_lawn_wake_or_sleep_at_start()
	if not auto_play and not auto_lawn and shot_file == "":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if auto_play:
		player_pos = PLAY_SPOT
		_set_play(Play.WALL)


# ---------------------------------------------------------------------------------------------------- the hall

func _mat(colour: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	m.metallic = metal
	return m


func _box(size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = at
	add_child(mi)
	return mi


func _build_hall() -> void:
	var white := _mat(Color(0.93, 0.93, 0.92), 0.92)
	var steel := _mat(Color(0.07, 0.07, 0.08), 0.55, 0.6)
	# the floor: treated concrete, half a mirror for the screen (floor.gdshader; owner 2026-12-15)
	floor_material = ShaderMaterial.new()
	floor_material.shader = load("res://floor.gdshader") as Shader
	floor_material.set_shader_parameter("screen_centre", _screen_centre())
	floor_material.set_shader_parameter("screen_size", Vector2(SCREEN_W, SCREEN_H))
	_box(Vector3(HALL_W, 0.2, HALL_L), Vector3(0, -0.1, 0), floor_material)
	# white walls
	_box(Vector3(HALL_W, HALL_H, 0.4), Vector3(0, HALL_H / 2, -HALL_L / 2 - 0.2), white)
	_box(Vector3(HALL_W, HALL_H, 0.4), Vector3(0, HALL_H / 2, HALL_L / 2 + 0.2), white)
	_box(Vector3(0.4, HALL_H, HALL_L), Vector3(-HALL_W / 2 - 0.2, HALL_H / 2, 0), white)
	_box(Vector3(0.4, HALL_H, HALL_L), Vector3(HALL_W / 2 + 0.2, HALL_H / 2, 0), white)
	# the industrial ceiling: a dark deck, trusses across, ducts along, lamps on tracks
	_box(Vector3(HALL_W, 0.3, HALL_L), Vector3(0, HALL_H + 0.15, 0), _mat(Color(0.05, 0.05, 0.055), 0.9))
	var z := -HALL_L / 2 + 4.0
	while z < HALL_L / 2:
		_box(Vector3(HALL_W, 0.25, 0.25), Vector3(0, HALL_H - 0.4, z), steel)
		_box(Vector3(HALL_W, 0.18, 0.18), Vector3(0, HALL_H - 1.5, z), steel)
		var x := -HALL_W / 2 + 1.0
		var up := true
		while x < HALL_W / 2 - 1.0:   # the truss's diagonals
			var d := _box(Vector3(0.1, 1.5, 0.1), Vector3(x + 1.0, HALL_H - 0.95, z), steel)
			d.rotation.z = deg_to_rad(52.0 if up else -52.0)
			up = not up
			x += 2.0
		z += 8.0
	for dx in [-13.0, 9.0]:
		var duct := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.55
		c.bottom_radius = 0.55
		c.height = HALL_L - 2.0
		duct.mesh = c
		duct.material_override = _mat(Color(0.32, 0.33, 0.35), 0.35, 0.9)
		duct.rotation.x = PI / 2
		duct.position = Vector3(dx, HALL_H - 2.4, 0)
		add_child(duct)
	# gallery lamps: warm-white spots from the trusses
	var lz := -HALL_L / 2 + 8.0
	while lz < HALL_L / 2:
		for lx in [-14.0, 0.0, 14.0]:
			var s := SpotLight3D.new()
			s.position = Vector3(lx, HALL_H - 1.8, lz)
			s.rotation.x = -PI / 2
			s.spot_range = HALL_H + 4.0
			s.spot_angle = 58.0
			s.spot_attenuation = 0.6
			s.light_color = Color(1.0, 0.96, 0.9)
			s.light_energy = 3.2
			add_child(s)
			hall_lamps.append(s)
			hall_lamp_energy.append(s.light_energy)
			_box(Vector3(0.35, 0.5, 0.35), Vector3(lx, HALL_H - 1.75, lz), steel)
		lz += 8.0
	# smooth white columns, two rows down the hall
	for cz in [-14.0, 2.0, 18.0]:
		for cx in [-9.5, 9.5]:
			_column(Vector3(cx, 0, cz), 0.6)
			if cz > 0.0 and not tries.has("notrees"):   # (the four round the lawn: dressed as trees - owner 2026-12-15)
				_tree(Vector3(cx, 0, cz), 0.6)
				columns[-1].y = 1.0
	# a flowing wall on each side
	# (the east one tall enough for the house's picture - owner 2026-12-15)
	_flowing_wall(WEST_WALL[0], WEST_WALL[1], WEST_WALL[2], WEST_WALL[3], 9.0, white)
	_flowing_wall(EAST_WALL[0], EAST_WALL[1], EAST_WALL[2], EAST_WALL[3], 11.5, white)
	# the light of the place
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.98, 0.95)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.05
	env.ssao_enabled = not tries.has("nossao")
	if tries.has("noglow"): env.glow_enabled = false
	if tries.has("nomsaa"): get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _column(at: Vector3, radius: float) -> void:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = HALL_H
	c.radial_segments = 48
	mi.mesh = c
	mi.material_override = _mat(Color(0.94, 0.94, 0.93), 0.75)
	mi.position = at + Vector3(0, HALL_H / 2, 0)
	add_child(mi)
	columns.append(Vector3(at.x, radius, at.z))


# A column dressed as a tree, in the lawn's voxels: bark round it from the floor, a crown of leaves, and the white
# column going on up out of the top to the ceiling.
func _tree(at: Vector3, radius: float) -> void:
	const V := 0.36                      # a voxel
	const N := 19                        # the grid across (odd: the column down the middle)
	const H := 30                        # ... and up
	const CROWN_Y := 7.6
	var rich := func(c: Color) -> Color: return Color.from_hsv(c.h, minf(1.0, c.s * 1.5), minf(1.0, c.v * 1.12))
	var bark: Array[Color] = [rich.call(Lawn.PAL[9]), rich.call(Lawn.PAL[8]), rich.call(Lawn.PAL[9]).darkened(0.25)]
	var leaf: Array[Color] = [rich.call(Lawn.PAL[5]), rich.call(Lawn.PAL[5]).darkened(0.25), rich.call(Lawn.PAL[13]), rich.call(Lawn.PAL[5])]
	var seed_n := int(at.x * 7.0 + at.z * 13.0)
	var filled := PackedByteArray()      # 0 empty, 1.. a colour (bark 1-3, leaves 4-7)
	filled.resize(N * N * H)
	var mid := (N - 1) / 2.0
	for y in H:
		for z in N:
			for x in N:
				var p := Vector3((x - mid) * V, (y + 0.5) * V, (z - mid) * V)
				var flat := Vector2(p.x, p.z).length()
				var r := float(hash([x, y, z, seed_n]) % 1000) / 1000.0
				var kind := 0
				# the trunk: thick at the foot, roots spreading on the floor
				var trunk := radius + 0.3 + maxf(0.0, 0.9 - p.y) * 0.7
				if p.y < CROWN_Y - 1.0 and flat < trunk + (r - 0.5) * 0.3 and flat > radius - V:
					kind = 1 + int(r * 2.99)
				# the crown: a lumpy ball, flatter underneath
				var d := Vector3(p.x, (p.y - CROWN_Y) * (1.45 if p.y < CROWN_Y else 1.1), p.z).length()
				var lump := sin(p.x * 1.9 + seed_n) * sin(p.z * 2.3) * sin(p.y * 2.1) * 0.55
				if d < 2.9 + lump + (r - 0.5) * 0.5 and flat > radius - V:
					kind = 4 + int(r * 3.99)
				filled[(y * N + z) * N + x] = kind
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dirs := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
	for y in H:
		for z in N:
			for x in N:
				var kind := filled[(y * N + z) * N + x]
				if kind == 0: continue
				var colour: Color = bark[kind - 1] if kind < 4 else leaf[kind - 4]
				var c := Vector3((x - mid) * V, (y + 0.5) * V, (z - mid) * V)
				for dir in dirs:
					var nx: int = x + dir.x
					var ny: int = y + dir.y
					var nz: int = z + dir.z
					if nx >= 0 and nx < N and ny >= 0 and ny < H and nz >= 0 and nz < N and filled[(ny * N + nz) * N + nx] != 0:
						continue
					var n := Vector3(dir)
					var u := Vector3(n.y, n.z, n.x)
					var w := n.cross(u)
					var shade := colour if dir.y > 0 else colour.darkened(0.3 if dir.y < 0 else 0.16)
					var q := [c + (n - u - w) * V / 2.0, c + (n + u - w) * V / 2.0, c + (n + u + w) * V / 2.0, c + (n - u + w) * V / 2.0]
					for i in [0, 2, 1, 0, 3, 2]:
						st.set_normal(n)
						st.set_color(shade)
						st.add_vertex(q[i])
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.position = at
	add_child(mi)


# A flowing wall's line: its x at t (0..1 along it).
func _wall_x(x0: float, sway: float, t: float) -> float:
	return x0 + sway * sin(t * TAU * 0.75) * (0.35 + 0.65 * t)


# A ribbon of wall along z from z0 to z1 around x0, swaying by `sway` metres, `height` tall.
func _flowing_wall(x0: float, z0: float, z1: float, sway: float, height: float, mat: StandardMaterial3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 96
	for i in N + 1:
		var t := float(i) / N
		var zz := lerpf(z0, z1, t)
		var xx := _wall_x(x0, sway, t)
		st.set_uv(Vector2(t, 1))
		st.add_vertex(Vector3(xx, 0, zz))
		st.set_uv(Vector2(t, 0))
		st.add_vertex(Vector3(xx, height, zz))
		if i % 2 == 0:
			columns.append(Vector3(xx, 0.45, zz))
	for i in N:
		var a := i * 2
		st.add_index(a); st.add_index(a + 1); st.add_index(a + 2)
		st.add_index(a + 1); st.add_index(a + 3); st.add_index(a + 2)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := mat.duplicate() as StandardMaterial3D
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	add_child(mi)


# ---------------------------------------------------------------------------------------------------- the wall

func _screen_centre() -> Vector3:
	return Vector3(0, SCREEN_BOTTOM + SCREEN_H / 2, SCREEN_Z)


func _build_screen() -> void:
	var shader := load("res://screen.gdshader") as Shader
	picture_material = ShaderMaterial.new()
	picture_material.shader = shader
	picture_material.set_shader_parameter("picture", wall.picture)
	var centre := _screen_centre()
	var quad := QuadMesh.new()
	quad.size = Vector2(SCREEN_W, SCREEN_H)
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = picture_material
	mi.position = centre
	add_child(mi)
	floor_material.set_shader_parameter("picture", wall.picture)
	# the screen's light: a lamp in front of each cell of the picture, the colour of that cell
	for gy in GRID_Y:
		for gx in GRID_X:
			var o := OmniLight3D.new()
			o.position = Vector3(
				centre.x + (float(gx) + 0.5 - GRID_X / 2.0) * SCREEN_W / GRID_X,
				centre.y + (GRID_Y / 2.0 - float(gy) - 0.5) * SCREEN_H / GRID_Y,
				SCREEN_Z + 2.2)
			o.omni_range = 60.0
			o.omni_attenuation = 1.3
			o.light_energy = 0.0
			o.light_specular = 0.0   # (no lamp-shaped glints on the polished floor: its shader shows the screen itself)
			o.shadow_enabled = gy == 1   # (the middle row casts the columns' shadows)
			add_child(o)
			glow_lamps.append(o)
			glow_now.append(Color(0, 0, 0))
	# the mark on the floor where the pad is
	var mark := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.1
	disc.bottom_radius = 1.1
	disc.height = 0.02
	mark.mesh = disc
	mark.material_override = _mat(Color(0.05, 0.05, 0.055), 0.6)
	mark.position = PLAY_SPOT + Vector3(0, 0.011, 0)
	add_child(mark)


# The room's light from the wall's picture: each cell's average colour to its lamp.
func _light_from(data: PackedByteArray, w: int, h: int) -> void:
	if data.size() < w * h * 4 or w < GRID_X or h < GRID_Y: return
	const S := 6
	for gy in GRID_Y:
		for gx in GRID_X:
			var r := 0.0
			var g := 0.0
			var b := 0.0
			for sy in S:
				var y := int((gy + (sy + 0.5) / S) * h / GRID_Y)
				for sx in S:
					var x := int((gx + (sx + 0.5) / S) * w / GRID_X)
					var i := (y * w + x) * 4
					r += data[i]
					g += data[i + 1]
					b += data[i + 2]
			var n := float(S * S) * 255.0
			var c := Color(pow(r / n, 2.2), pow(g / n, 2.2), pow(b / n, 2.2))
			var k := gy * GRID_X + gx
			glow_now[k] = glow_now[k].lerp(c, 0.5)
			var c2 := glow_now[k]
			var peak := maxf(c2.r, maxf(c2.g, c2.b))
			var lamp := glow_lamps[k]
			if peak < 0.0005:
				lamp.light_energy = 0.0
			else:
				lamp.light_color = Color(c2.r / peak, c2.g / peak, c2.b / peak)
				lamp.light_energy = peak * 26.0 * room_level


# ---------------------------------------------------------------------------------------------------- the lawn

func _build_lawn() -> void:
	lawn = Lawn.new(LAWN_CELL)
	lawn.position = LAWN_AT
	add_child(lawn)
	# the soil it grows from: a dark bed a hand's width proud of the concrete, a pale kerb round it
	var sz := lawn.size()
	_box(Vector3(sz.x + 0.5, 0.05, sz.y + 0.5), LAWN_AT + Vector3(0, 0.02, 0), _mat(Color(0.82, 0.82, 0.8), 0.8))
	_box(Vector3(sz.x, 0.02, sz.y), LAWN_AT + Vector3(0, 0.05, 0), _mat(Color(0.06, 0.045, 0.03), 0.95))
	lawn.position.y = 0.06
	# the game as it was, on a screen standing past the lawn's far edge
	var mon := ShaderMaterial.new()
	mon.shader = load("res://screen.gdshader") as Shader
	mon.set_shader_parameter("picture", lawn_game.picture)
	mon.set_shader_parameter("gain", 1.25)
	var quad := QuadMesh.new()
	quad.size = Vector2(3.6, 2.7)
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = mon
	mi.position = LAWN_AT + Vector3(0, 0.7 + 1.35, -sz.y / 2.0 - 2.4)
	add_child(mi)
	_box(Vector3(3.8, 2.9, 0.12), mi.position + Vector3(0, 0, -0.07), _mat(Color(0.04, 0.04, 0.045), 0.5))
	_box(Vector3(0.25, 0.7, 0.25), Vector3(mi.position.x, 0.35, mi.position.z - 0.07), _mat(Color(0.04, 0.04, 0.045), 0.5))


# The house scene's picture, following the flowing wall's curve: the lawn game's picture (its gauges cut off) as it
# was the last time the game showed the house.
func _build_house() -> void:
	house_picture = ImageTexture.create_from_image(lawn_game.picture_image)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://screen.gdshader") as Shader
	mat.set_shader_parameter("picture", house_picture)
	mat.set_shader_parameter("gain", 1.3)
	# the picture's part to show: the game's screen (as wide as the picture; retro8's fill), its rows 0-20
	var aspect := 384.0 * 0.936 / 272.0 * (320.0 / 384.0) / (200.0 / 272.0)
	house_mat = mat
	_house_crop()
	var width := absf(HOUSE_Z0 - HOUSE_Z1)
	var height := width / (aspect * 25.0 / 21.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 40
	for i in N + 1:
		var u := float(i) / N
		var z := lerpf(HOUSE_Z0, HOUSE_Z1, u)
		var x := _wall_x(EAST_WALL[0], EAST_WALL[3], (z - EAST_WALL[1]) / (EAST_WALL[2] - EAST_WALL[1])) - 0.05
		st.set_uv(Vector2(u, 1))
		st.add_vertex(Vector3(x, HOUSE_BOTTOM, z))
		st.set_uv(Vector2(u, 0))
		st.add_vertex(Vector3(x, HOUSE_BOTTOM + height, z))
	for i in N:
		var a := i * 2
		st.add_index(a); st.add_index(a + 1); st.add_index(a + 2)
		st.add_index(a + 1); st.add_index(a + 3); st.add_index(a + 2)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mat.render_priority = 0
	mi.material_override = mat
	add_child(mi)


# The part of the game's picture on the wall: the house itself (the cells the scene draws in, a little room round
# them), in the wall picture's shape - the game draws it small in the middle of a black screen.
func _house_crop() -> void:
	var aspect := 384.0 * 0.936 / 272.0 * (320.0 / 384.0) / (200.0 / 272.0)
	var shown_h := minf(1.0, (4.0 / 3.0) / aspect)   # (the game's screen in its 4:3 picture: as wide as it)
	var box := lawn.house_box if lawn != null else Rect2i()
	var rows := 21.0
	var cols := 40.0
	var at := Vector2(0, 0)
	if box.size.x > 0:
		var per := 40.0 / 21.0   # (columns per row in the wall picture's shape)
		rows = clampf(maxf(box.size.y + 2.0, (box.size.x + 3.0) / per), 6.0, 21.0)
		cols = rows * per
		at.x = clampf(box.position.x + box.size.x / 2.0 - cols / 2.0, 0.0, 40.0 - cols)
		at.y = clampf(float(box.end.y) - rows, 0.0, 21.0 - rows)   # (the house's foot on the picture's lower edge)
	# (cut out, no black round it - owner 2026-12-15)
	if lawn != null and lawn.house_cells.size() == 1000 and (lawn.house_cells_changed or house_cells == null):
		lawn.house_cells_changed = false
		var img := Image.create_from_data(40, 25, false, Image.FORMAT_R8, lawn.house_cells)
		if house_cells == null:
			house_cells = ImageTexture.create_from_image(img)
			house_mat.set_shader_parameter("cells", house_cells)
		else:
			house_cells.update(img)
		house_mat.set_shader_parameter("cut_out", true)
		house_mat.set_shader_parameter("cells_top", (1.0 - shown_h) / 2.0)
		house_mat.set_shader_parameter("cells_height", shown_h)
	house_mat.set_shader_parameter("uv_at", Vector2(at.x / 40.0, (1.0 - shown_h) / 2.0 + shown_h * at.y / 25.0))
	house_mat.set_shader_parameter("uv_size", Vector2(cols / 40.0, shown_h * rows / 25.0))


# Where the view sits to look at the house: on the lawn, turned to the wall.
func _house_pose() -> Array:
	var z := (HOUSE_Z0 + HOUSE_Z1) / 2.0
	var width := absf(HOUSE_Z0 - HOUSE_Z1)
	var height := width / (384.0 * 0.936 / 272.0 * (320.0 / 384.0) / (200.0 / 272.0) * 25.0 / 21.0)
	var eye := Vector3(-5.0, EYE + 0.4, z)
	var wall_x := _wall_x(EAST_WALL[0], EAST_WALL[3], (z - EAST_WALL[1]) / (EAST_WALL[2] - EAST_WALL[1]))
	return [eye, -PI / 2.0, atan2(HOUSE_BOTTOM + height / 2.0 - eye.y, wall_x - eye.x)]


# The lawn's music: the game's tune ("Country Gardens", round and round on the SID's voices 1 and 2) gives way to a
# recording of it played over the lawn (owner 2026-12-15) - Museum\country-gardens.mp3, when it is there (not in
# git; PLAN.md says which recording). The game's effects (voice 3) stay.
func _build_lawn_music() -> void:
	var root := ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
	var file := root.path_join("Museum/country-gardens.mp3")
	if not FileAccess.file_exists(file):
		file = OS.get_executable_path().get_base_dir().path_join("Museum/country-gardens.mp3")
	if not FileAccess.file_exists(file): return
	var stream := AudioStreamMP3.load_from_file(file)
	if stream == null: return
	stream.loop = true
	lawn_music = AudioStreamPlayer3D.new()
	lawn_music.stream = stream
	lawn_music.position = LAWN_AT + Vector3(0, 3.0, 0)
	lawn_music.unit_size = 9.0
	lawn_music.max_distance = 45.0
	lawn_music.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	lawn_music.volume_db = -3.0
	add_child(lawn_music)
	lawn_music.play()
	lawn_game.mute_voices = 3


func _lawn_loop_restart() -> void:
	lawn_game.slot = 1
	lawn_game.load_count += 1
	lawn_game.hold = false
	lawn_loop_frames = 0


# With nobody mowing, the lawn's game loops its house scene (state 1: the scene's start) - shown on the wall - up
# to the lawn's first moment, which keeps the floor's lawn fresh. A visitor gets state 0: level 1, ready.
# The first time (no states yet) the museum plays the game there itself: fire until the house shows (saved as
# state 1) and on until the main loop runs on the lawn (state 0). A minute, once.
func _lawn_file(name: String) -> String:
	return lawn_game.userdata.path_join(name)


# With the kept copies there, the lawn starts asleep.
func _lawn_wake_or_sleep_at_start() -> void:
	var ready := not auto_lawn and not tries.has("noloops") and not tries.has("lawnawake")   # (lawnawake: tests of the going to sleep)
	for f in ["lawn_start.c64s", "lawn_house.png", "lawn_house.cells", "lawn_screen.png"]:
		if not FileAccess.file_exists(_lawn_file(f)): ready = false
	if not FileAccess.file_exists(lawn_game.state_file(0)) or not FileAccess.file_exists(lawn_game.state_file(1)): ready = false
	if not ready:
		lawn_game.start_process()
		return
	lawn_start_kept = FileAccess.get_file_as_bytes(_lawn_file("lawn_start.c64s"))
	lawn_kept = lawn_start_kept
	lawn.set_house_cells(FileAccess.get_file_as_bytes(_lawn_file("lawn_house.cells")))
	house_keep = Image.load_from_file(_lawn_file("lawn_house.png"))
	if house_keep != null:
		house_keep.convert(Image.FORMAT_RGBA8)
		house_picture.set_image(house_keep)
	lawn_screen_keep = Image.load_from_file(_lawn_file("lawn_screen.png"))
	if lawn_screen_keep != null:
		lawn_screen_keep.convert(Image.FORMAT_RGBA8)
		lawn_game.picture.set_image(lawn_screen_keep)
	_house_crop()
	lawn_game.asleep = true


# The kept copies: the start lawn (state 0 as loaded at each waking, before the loop takes the game to the house) and
# the house (its scene whole and settled); the files written once, while one is missing.
func _lawn_keep() -> void:
	# (only from the start state just loaded - that lawn is whole; the loop's own is still being drawn at this frame)
	if lawn_fresh:
		lawn_fresh = false
		lawn_start_kept = lawn_game.state.duplicate()
		lawn_screen_keep = lawn_game.picture_image.duplicate()
	if lawn_start_kept.size() == 0 or lawn_screen_keep == null: return
	if FileAccess.file_exists(_lawn_file("lawn_screen.png")) or lawn.house_cells.size() != 1000 or house_keep == null:
		return
	var f := FileAccess.open(_lawn_file("lawn_start.c64s"), FileAccess.WRITE)
	if f == null: return
	f.store_buffer(lawn_start_kept)
	f.close()
	f = FileAccess.open(_lawn_file("lawn_house.cells"), FileAccess.WRITE)
	f.store_buffer(lawn.house_cells)
	f.close()
	house_keep.save_png(_lawn_file("lawn_house.png"))
	lawn_screen_keep.save_png(_lawn_file("lawn_screen.png"))


# Asleep and awake by where the visitor is.
func _lawn_sleep_upkeep(delta: float) -> void:
	var d := Vector2(player_pos.x - LAWN_AT.x, player_pos.z - LAWN_AT.z).length()
	if lawn_game.asleep:
		if d < LAWN_WAKE_AT or auto_lawn:
			lawn_game.wake()
			lawn_setup = 0
		return
	if lawn_sleep_in >= 0:
		lawn_sleep_in -= 1
		if lawn_sleep_in < 0:
			lawn_kept = lawn_game.state.duplicate() if lawn_game_on and lawn_game.state.size() > 0 else lawn_start_kept
			# (the house whole, not as the loop left it; the screen the start lawn's, or the paused game's as it is)
			if house_keep != null: house_picture.set_image(house_keep)
			if not lawn_game_on and lawn_screen_keep != null: lawn_game.picture.set_image(lawn_screen_keep)
			lawn_game.pic_w = 0
			lawn_game.sleep()
			lawn_setup = 0
		return
	var can := lawn_setup == 2 and play == Play.NONE and lawn_start_kept.size() > 0 and FileAccess.file_exists(_lawn_file("lawn_screen.png"))
	lawn_away = lawn_away + delta if can and d > LAWN_SLEEP_AT else 0.0
	if lawn_away > LAWN_SLEEP_AFTER:
		lawn_away = 0.0
		if lawn_game_on:   # (a game left paused: kept for the next waking)
			lawn_game.slot = 2
			lawn_game.save_count += 1
			lawn_sleep_in = 12
		else:
			lawn_sleep_in = 0


func _lawn_upkeep() -> void:
	_lawn_sleep_upkeep(get_process_delta_time())
	if lawn_game.asleep: return
	if lawn_game.lost:
		lawn_game.lost = false
		lawn_setup = 0
		if play == Play.LAWN: _set_play(Play.NONE)
		lawn_game_on = false
	if not lawn_game.connected:
		lawn_setup = 0
		return
	if lawn.scene_house and lawn_game.pic_w > 0:   # (the house's picture: kept from the game's while it shows it)
		_house_crop()
		if house_picture.get_width() != lawn_game.pic_w or house_picture.get_height() != lawn_game.pic_h:
			house_picture.set_image(lawn_game.picture_image)
		else:
			house_picture.update(lawn_game.picture_image)
		# (for the sleeping lawn: the scene a second after it is whole)
		if lawn.n_house_cells > house_most:
			house_most = lawn.n_house_cells
			house_most_frames = 0
		elif lawn.n_house_cells == house_most:
			house_most_frames += 1
			if house_most_frames == 120: house_keep = lawn_game.picture_image.duplicate()
	match lawn_setup:
		0:
			lawn_passes = -1
			lawn_moves = 0
			intro_saved = false
			setup_wait = 0
			if lawn_game.seq < 10: return   # (the game takes the counters' first values as they are: a change counts)
			if lawn_game_on and FileAccess.file_exists(lawn_game.state_file(2)):   # (woken with a game paused: it again)
				lawn_setup = 2
				lawn_game.slot = 2
				lawn_game.load_count += 1
				lawn_game.hold = true
			elif FileAccess.file_exists(lawn_game.state_file(0)) and FileAccess.file_exists(lawn_game.state_file(1)):
				lawn_setup = 2
				lawn_game.slot = 0   # (the lawn first, for the floor; the loop goes to the house from it)
				lawn_game.load_count += 1
				lawn_game.hold = false
				lawn_loop_frames = 0
				lawn_fresh = true
			else:
				lawn_game.hold = false
				lawn_setup = 1
		1:
			if setup_wait > 0:
				setup_wait -= 1
			elif lawn.scene_house and not intro_saved:
				intro_saved = true
				lawn_game.slot = 1
				lawn_game.save_count += 1
				setup_wait = 8
			elif lawn.scene_lawn:
				if lawn_passes >= 0 and lawn.passes != lawn_passes: lawn_moves += 1
				lawn_passes = lawn.passes
				if lawn_moves == 3:
					lawn_game.slot = 0
					lawn_game.save_count += 1
					lawn_moves = 4
				elif lawn_moves >= 14:   # (the save has gone with a tick by now)
					lawn_setup = 2
					_lawn_loop_restart()
		2:
			if play == Play.LAWN:
				# (the game over: on its title, neither lawn nor house - a fresh lawn)
				lawn_elsewhere = 0 if lawn.scene_lawn or lawn.scene_house else lawn_elsewhere + 1
				if lawn_elsewhere > 600:
					lawn_elsewhere = 0
					lawn_game.slot = 0
					lawn_game.load_count += 1
					_say("A fresh lawn", 3.0)
			elif not lawn_game_on:
				lawn_loop_frames = lawn_loop_frames + 1 if lawn.scene_lawn else 0
				if lawn_loop_frames == 12: _lawn_keep()
				if lawn_loop_frames > 12: _lawn_loop_restart()


# The pad for the lawn's game: the stick drives by where the visitor looks (forward = away from the eyes).
func _lawn_pad(d: int) -> Array:
	var buttons := 0
	var axes := [0, 0, 0, 0, 0, 0]
	if lawn_setup == 1:   # (the museum bringing the first lawn up: fire, on and off)
		if (frame_count / 40) % 2 == 0: buttons |= 1 << JOY_BUTTON_A
		return [buttons, axes]
	if play != Play.LAWN:
		return [buttons, axes]
	var move := Vector2.ZERO
	if d >= 0:
		for b in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_BACK, JOY_BUTTON_START,
				JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
			if Input.is_joy_button_pressed(d, b): buttons |= 1 << b
		move = Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), Input.get_joy_axis(d, JOY_AXIS_LEFT_Y))
		if move.length() < 0.3: move = Vector2.ZERO
		if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_UP): move.y -= 1
		if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_DOWN): move.y += 1
		if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_LEFT): move.x -= 1
		if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_RIGHT): move.x += 1
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): move.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): move.y += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): move.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): move.x += 1
	if Input.is_key_pressed(KEY_SPACE): buttons |= 1 << JOY_BUTTON_A
	if Input.is_key_pressed(KEY_BACKSPACE): buttons |= 1 << JOY_BUTTON_BACK
	if auto_lawn:   # (tests: round and round)
		var k := (frame_count / 150) % 4
		move = [Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0), Vector2(0, 1)][k]
	if move.length() > 1.0: move = move.normalized()
	# the stick turned by the view: on the lawn the game's right is the hall's +x, its down the hall's +z
	var turned := move.rotated(-yaw if lawn_view == 0 else 0.0)
	axes[0] = int(clampf(turned.x, -1.0, 1.0) * 32767.0)
	axes[1] = int(clampf(turned.y, -1.0, 1.0) * 32767.0)
	return [buttons, axes]


# ---------------------------------------------------------------------------------------------------- the games

# The pad for the wall's game: SDL's buttons and axes (Godot numbers them the same way).
func _wall_pad(d: int) -> Array:
	var buttons := 0
	var axes := [0, 0, 0, 0, 0, 0]
	if play != Play.WALL:
		return [buttons, axes]
	if d >= 0:
		for b in 15:
			if b == JOY_BUTTON_RIGHT_STICK or b == JOY_BUTTON_LEFT_STICK: continue   # (ours: the seats, the pad down)
			if Input.is_joy_button_pressed(d, b): buttons |= 1 << b
		for a in 6:
			axes[a] = int(clampf(Input.get_joy_axis(d, a), -1.0, 1.0) * 32767.0)
	# the keyboard as a pad: arrows = d-pad, Space / Z = A, X = B, Enter = Start, Backspace = Back (the game's menu)
	if Input.is_key_pressed(KEY_UP): buttons |= 1 << JOY_BUTTON_DPAD_UP
	if Input.is_key_pressed(KEY_DOWN): buttons |= 1 << JOY_BUTTON_DPAD_DOWN
	if Input.is_key_pressed(KEY_LEFT): buttons |= 1 << JOY_BUTTON_DPAD_LEFT
	if Input.is_key_pressed(KEY_RIGHT): buttons |= 1 << JOY_BUTTON_DPAD_RIGHT
	if Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_Z): buttons |= 1 << JOY_BUTTON_A
	if Input.is_key_pressed(KEY_X): buttons |= 1 << JOY_BUTTON_B
	if Input.is_key_pressed(KEY_ENTER): buttons |= 1 << JOY_BUTTON_START
	if Input.is_key_pressed(KEY_BACKSPACE): buttons |= 1 << JOY_BUTTON_BACK
	if auto_play:   # (tests: fire now and then, a little to the right)
		if (frame_count / 20) % 2 == 0: buttons |= 1 << JOY_BUTTON_A
		axes[0] = 14000 if (frame_count / 90) % 2 == 0 else -14000
	return [buttons, axes]


# How loud a game is: the one being played in full, the other hushed; nobody playing, by how near the visitor is.
func _volume(mine: Play, at: Vector3) -> int:
	if play == mine: return 255
	if play != Play.NONE: return 30
	var d := Vector2(player_pos.x - at.x, player_pos.z - at.z).length()
	return int(lerpf(255.0, 45.0, clampf((d - 6.0) / 30.0, 0.0, 1.0)))


# The wall asleep and awake (see WAKE_AT).
func _wall_upkeep(delta: float) -> void:
	if wall_loop == null: return
	var d := Vector2(player_pos.x - PLAY_SPOT.x, player_pos.z - PLAY_SPOT.z).length()
	if wall.asleep:
		if d < WAKE_AT: wall.wake()
	elif not wall_live:
		if wall.taken > 6:   # (the game is up: its picture for the loop's)
			wall_live = true
			wall_loop.paused = true
			picture_material.set_shader_parameter("picture", wall.picture)
			floor_material.set_shader_parameter("picture", wall.picture)
	else:
		wall_away = wall_away + delta if play == Play.NONE and d > SLEEP_AT else 0.0
		if wall_away > SLEEP_AFTER:
			wall_away = 0.0
			wall.sleep()
			wall_live = false
			wall_loop.paused = false
			wall_loop.stream_position = 0.0
	if not wall_live:
		var tex := wall_loop.get_video_texture()
		if tex != null:
			picture_material.set_shader_parameter("picture", tex)
			floor_material.set_shader_parameter("picture", tex)
			if frame_count % 6 == 0:   # (the room's light from the loop: its picture read back now and then)
				var img := tex.get_image()
				if img != null and img.get_width() > 0:
					if img.get_format() != Image.FORMAT_RGBA8: img.convert(Image.FORMAT_RGBA8)
					_light_from(img.get_data(), img.get_width(), img.get_height())
		wall_loop.volume_db = linear_to_db(_volume(Play.WALL, PLAY_SPOT) / 255.0)


func _exchange(delta: float) -> void:
	_wall_upkeep(delta)
	wall.poll()
	lawn_game.poll()
	if wall.lost:
		# The game is gone - quit from its own menu, most likely. The exhibit carries on: the pad goes down, the
		# hall's lights come back and the game starts again (Exhibit.poll).
		wall.lost = false
		if play == Play.WALL: _set_play(Play.NONE)
		_say("The game was closed - starting it again", 4.0)
	_lawn_upkeep()
	if frame_count == 900:   # (counted once they are all up)
		stress_from_frame = frame_count
		stress_from_usec = Time.get_ticks_usec()
		stress_got.fill(0)
	for i in stress.size():
		stress[i].poll()
		stress[i].send_tick(0, [0, 0, 0, 0, 0, 0], false, DisplayServer.screen_get_refresh_rate())
		if stress[i].receive(0): stress_got[i] += 1
	var pads := Input.get_connected_joypads()
	var d: int = pads[0] if pads.size() > 0 else -1
	var hz := DisplayServer.screen_get_refresh_rate()
	if hz < 1.0: hz = 60.0
	wall.volume = _volume(Play.WALL, PLAY_SPOT)
	lawn_game.volume = 0 if lawn_setup == 1 else _volume(Play.LAWN, LAWN_AT)
	var wp := _wall_pad(d)
	var lp := _lawn_pad(d)
	wall.send_tick(wp[0], wp[1], play == Play.WALL, hz)
	lawn_game.send_tick(lp[0], lp[1], play == Play.LAWN or lawn_setup == 1, hz)
	# the game being played is waited for; the other's pictures are taken as they come
	if play == Play.LAWN:
		lawn_game.receive(WAIT_USEC)
		if wall.receive(0): _light_from(wall.pixels, wall.pic_w, wall.pic_h)
	else:
		# (nobody playing: no waiting at all - a late picture shows a frame later, and nobody's hands can tell.
		# Waiting cost the walking view its frame rate whenever the wall's game ran slow: Gridrunner's title.)
		if wall.receive(WAIT_USEC if play == Play.WALL else 0): _light_from(wall.pixels, wall.pic_w, wall.pic_h)
		lawn_game.receive(0)
	lawn.hide_rider = play == Play.LAWN and lawn_view == 0 and pose_t >= 0.6
	lawn.show_figures = play == Play.LAWN or lawn_game_on
	var t_take := Time.get_ticks_usec()
	# (asleep, or just woken with no state of its own yet: the kept one)
	lawn.take(lawn_game.state if lawn_game.state.size() > 0 else lawn_kept, delta)
	dbg_take = maxf(dbg_take * 0.99, float(Time.get_ticks_usec() - t_take))


# ---------------------------------------------------------------------------------------------------- the visitor

func _build_player() -> void:
	camera = Camera3D.new()
	camera.fov = 72.0
	camera.near = 0.1
	camera.far = 200.0
	add_child(camera)
	camera.make_current()
	camera.position = player_pos + Vector3(0, EYE, 0)
	camera.rotation = Vector3(pitch, yaw, 0)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	# the lawn's gauges (the game's last four rows, from its picture) along the bottom while mowing
	lawn_hud_region = AtlasTexture.new()
	lawn_hud_region.atlas = lawn_game.picture
	lawn_hud = TextureRect.new()
	lawn_hud.texture = lawn_hud_region
	lawn_hud.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lawn_hud.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lawn_hud.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	lawn_hud.anchor_top = 0.875
	lawn_hud.anchor_bottom = 0.99
	lawn_hud.offset_top = 0
	lawn_hud.offset_bottom = 0
	lawn_hud.visible = false
	layer.add_child(lawn_hud)
	prompt = Label.new()
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt.position.y -= 70
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_size_override("font_size", 22)
	prompt.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	prompt.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	prompt.add_theme_constant_override("outline_size", 6)
	layer.add_child(prompt)
	stats = Label.new()
	stats.position = Vector2(16, 12)
	stats.add_theme_font_size_override("font_size", 16)
	stats.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	stats.add_theme_constant_override("outline_size", 5)
	stats.visible = false
	layer.add_child(stats)


func _say(text: String, seconds: float) -> void:
	notice = text
	notice_until = Time.get_ticks_msec() / 1000.0 + seconds


# How far from the screen the picture takes `fill` of the view (of its height; of its width in a narrow view).
func _fill_distance(fill: float) -> float:
	var t := tan(deg_to_rad(camera.fov) / 2.0)
	var vs := get_viewport().get_visible_rect().size
	var aspect := vs.x / maxf(1.0, vs.y)
	return maxf(SCREEN_H / (2.0 * fill * t), SCREEN_W / (2.0 * fill * t * aspect))


# Where the view belongs now: [position, yaw, pitch] - a seat, the mower, else the visitor's own eyes.
func _target_pose() -> Array:
	var c := _screen_centre()
	if play == Play.WALL:
		match seat:
			0: return [c + Vector3(0, 0, _fill_distance(0.72)), 0.0, 0.0]
			1: return [c + Vector3(0, 0, _fill_distance(1.0 - 2.0 * ROOM_MARGIN)), 0.0, 0.0]
			2: return [c + Vector3(0, 0, _fill_distance(1.0)), 0.0, 0.0]
			3:
				var p := Vector3(0, 11.5, HALL_L / 2 - 6.0)
				return [p, 0.0, atan2(c.y - p.y, p.z - c.z)]
	elif play == Play.LAWN:
		if not lawn.scene_lawn:   # (the game is at the house: so are the eyes)
			return _house_pose()
		if lawn_view == 1:   # from above, the lawn as the game's screen has it
			return [LAWN_AT + Vector3(0, 12.0, 4.6) * (LAWN_CELL / 0.4), 0.0, -1.2]
		return [lawn.rider() + Vector3(0, EYE + 0.12, 0), yaw, pitch]
	return [player_pos + Vector3(0, EYE, 0), yaw, pitch]


func _begin_move(seconds: float) -> void:
	pose_from_pos = camera.position
	pose_from_pitch = camera.rotation.x
	pose_from_yaw = camera.rotation.y
	pose_t = 0.0
	pose_time = seconds


func _place_camera(delta: float) -> void:
	pose_t = minf(1.0, pose_t + delta / pose_time)
	var s := smoothstep(0.0, 1.0, pose_t)
	var to := _target_pose()
	camera.position = pose_from_pos.lerp(to[0], s)
	camera.rotation = Vector3(lerp_angle(pose_from_pitch, to[2], s), lerp_angle(pose_from_yaw, to[1], s), 0)
	room_level = move_toward(room_level, 0.0 if play == Play.WALL and seat == 2 else 1.0, delta / 1.4)


func _next_seat() -> void:
	seat = (seat + 1) % SEATS.size()
	_begin_move(1.3)
	_say(SEATS[seat], 2.0)


func _set_play(to: Play) -> void:
	if play == Play.LAWN and to != Play.LAWN:
		# off the mower where it stands, the game held as it is (owner 2026-12-15: A carries on "like a savestate")
		var at := lawn.rider()
		player_pos = Vector3(at.x, 0, at.z)
		lawn_game.hold = true
		lawn_game_on = true
	if to == Play.LAWN:
		if not lawn_game_on:
			lawn_game.slot = 0      # (a fresh lawn)
			lawn_game.load_count += 1
			lawn_scene_was = true
		lawn_game_on = false
		lawn_elsewhere = 0
		lawn_game.hold = false
	play = to
	_begin_move(2.2 if to == Play.WALL else 1.3)
	var tw := create_tween()
	tw.tween_property(self, "light_level", 0.0 if to == Play.WALL else 1.0, 1.6 if to == Play.WALL else 0.9).set_trans(Tween.TRANS_SINE)


func _pressed(name: String, now: bool) -> bool:
	var was: bool = prev_buttons.get(name, false)
	prev_buttons[name] = now
	return now and not was


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= e.relative.x * 0.0022
		pitch = clampf(pitch - e.relative.y * 0.0022, -1.4, 1.4)
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ESCAPE:
			if play != Play.NONE: _set_play(Play.NONE)
			else: get_tree().quit()
		elif e.keycode == KEY_F3:
			show_stats = not show_stats
		elif e.keycode == KEY_F11:
			var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


# The right stick's look (up / down the owner's way round when INVERT_LOOK).
func _look(d: int, delta: float) -> void:
	if d < 0: return
	var look := Vector2(Input.get_joy_axis(d, JOY_AXIS_RIGHT_X), Input.get_joy_axis(d, JOY_AXIS_RIGHT_Y))
	if look.length() < 0.15: return
	yaw -= look.x * 2.4 * delta
	pitch = clampf(pitch + look.y * 1.8 * delta * (1.0 if INVERT_LOOK else -1.0), -1.4, 1.4)


func _walk(delta: float) -> void:
	var pads := Input.get_connected_joypads()
	var d: int = pads[0] if pads.size() > 0 else -1
	var showing := Time.get_ticks_msec() / 1000.0 < notice_until
	var use := _pressed("e", Input.is_key_pressed(KEY_E))
	# the sticks' clicks are the museum's while a game is played (owner 2026-12-15): right = the view, left = the pad down
	var right_click := _pressed("seat", d >= 0 and Input.is_joy_button_pressed(d, JOY_BUTTON_RIGHT_STICK)) or _pressed("tab", Input.is_key_pressed(KEY_TAB))
	var left_click := _pressed("down", d >= 0 and Input.is_joy_button_pressed(d, JOY_BUTTON_LEFT_STICK))
	lawn_hud.visible = play == Play.LAWN
	prompt.position.y = get_viewport().get_visible_rect().size.y * (0.875 if play == Play.LAWN else 1.0) - 80.0
	if play == Play.WALL:
		if right_click: _next_seat()
		if left_click or use:
			_set_play(Play.NONE)
			return
		showing = Time.get_ticks_msec() / 1000.0 < notice_until
		prompt.text = notice if showing else "Click the right stick (Tab): another seat      Click the left stick (E): put the pad down"
		prompt.modulate.a = 1.0 if showing else move_toward(prompt.modulate.a, 0.0 if light_level < 0.05 else 1.0, delta * 0.5)
		return
	if play == Play.LAWN:
		if right_click:
			lawn_view = 1 - lawn_view
			_begin_move(1.2)
			_say("From above" if lawn_view == 1 else "The rider's eyes", 2.0)
		if left_click or use:
			_set_play(Play.NONE)
			return
		_look(d, delta)
		showing = Time.get_ticks_msec() / 1000.0 < notice_until
		prompt.text = notice if showing else "Click the right stick (Tab): from above      Click the left stick (E): get off"
		prompt.modulate.a = 1.0 if showing else move_toward(prompt.modulate.a, 0.0, delta * 0.25)
		return
	prompt.modulate.a = 1.0
	var a_now := _pressed("a", d >= 0 and Input.is_joy_button_pressed(d, JOY_BUTTON_A))
	var at_wall := Vector2(player_pos.x - PLAY_SPOT.x, player_pos.z - PLAY_SPOT.z).length() < 2.5
	var on_lawn := lawn.holds(player_pos, 0.3) and lawn_setup == 2
	if at_wall and wall_live and (a_now or use):
		_set_play(Play.WALL)
		return
	var x_now := _pressed("x", (d >= 0 and Input.is_joy_button_pressed(d, JOY_BUTTON_X)) or Input.is_key_pressed(KEY_F))
	if on_lawn and lawn_game_on and x_now:
		lawn_game_on = false
		_set_play(Play.LAWN)
		return
	if on_lawn and (a_now or use):
		_set_play(Play.LAWN)
		return
	prompt.text = "A (or E): pick up the pad" if at_wall else "" if not on_lawn else "A (or E): carry on mowing      X (or F): a fresh lawn" if lawn_game_on else "A (or E): mow the lawn"
	if lawn.holds(player_pos, 0.3) and lawn_setup != 2: prompt.text = "The lawn is being laid (a minute, the first time)..."
	if showing: prompt.text = notice
	var move := Vector2.ZERO
	if d >= 0:
		move = Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), Input.get_joy_axis(d, JOY_AXIS_LEFT_Y))
		if move.length() < 0.18: move = Vector2.ZERO
	_look(d, delta)
	if Input.is_key_pressed(KEY_W): move.y -= 1
	if Input.is_key_pressed(KEY_S): move.y += 1
	if Input.is_key_pressed(KEY_A): move.x -= 1
	if Input.is_key_pressed(KEY_D): move.x += 1
	if move.length() > 1.0: move = move.normalized()
	var speed := 9.0 if Input.is_key_pressed(KEY_SHIFT) or (d >= 0 and Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT) > 0.5) else 4.5
	var step := Vector3(move.x, 0, move.y).rotated(Vector3.UP, yaw) * speed * delta
	player_pos += step
	player_pos.x = clampf(player_pos.x, -HALL_W / 2 + 0.6, HALL_W / 2 - 0.6)
	player_pos.z = clampf(player_pos.z, SCREEN_Z + 1.0, HALL_L / 2 - 0.6)
	for c in columns:   # (round things: pushed out of them)
		var off := Vector2(player_pos.x - c.x, player_pos.z - c.z)
		var min_d: float = c.y + 0.4
		if off.length() < min_d and off.length() > 0.001:
			off = off.normalized() * min_d
			player_pos.x = c.x + off.x
			player_pos.z = c.z + off.y


func _process(delta: float) -> void:
	if auto_lawn and play == Play.NONE and lawn_setup == 2 and frame_count > 30:
		player_pos = LAWN_AT
		_set_play(Play.LAWN)
	var vp := get_viewport().get_viewport_rid()
	gpu_ms = lerpf(gpu_ms, RenderingServer.viewport_get_measured_render_time_gpu(vp), 0.02)
	cpu_ms = lerpf(cpu_ms, RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu(), 0.02)
	_walk(delta)
	_exchange(delta)
	if play == Play.LAWN and lawn.scene_lawn != lawn_scene_was and lawn.have_state:
		lawn_scene_was = lawn.scene_lawn
		_begin_move(1.6)   # (to the house and back)
	_place_camera(delta)
	# the lawn's gauges: the game's rows 21-24 out of its picture - retro8 shows the 320 x 200 screen alone (its fill
	# setting's default), as wide or as tall as the picture allows
	if lawn_game.pic_w > 0:
		var pw := float(lawn_game.pic_w)
		var ph := float(lawn_game.pic_h)
		var aspect := 384.0 * 0.936 / 272.0 * (320.0 / 384.0) / (200.0 / 272.0)
		var shown := Vector2(minf(pw, ph * aspect), minf(ph, pw / aspect))
		var at := Vector2((pw - shown.x) / 2.0, (ph - shown.y) / 2.0)
		lawn_hud_region.region = Rect2(at.x, at.y + shown.y * 21.0 / 25.0, shown.x, shown.y * 4.0 / 25.0)
	# the hall's lamps follow the level; a trace of them stays so the room never quite vanishes
	var level := lerpf(0.035, 1.0, light_level)
	for i in hall_lamps.size():
		hall_lamps[i].light_energy = hall_lamp_energy[i] * level * room_level
	env.ambient_light_energy = 0.3 * level * room_level
	env.glow_intensity = 0.7 * room_level
	stats.visible = show_stats
	if show_stats:
		stats.text = _stats_text()
	frame_count += 1
	if shot_file != "" and frame_count == shot_frame:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot_file)
	if quit_after > 0 and frame_count >= quit_after:
		print(_stats_text())
		get_tree().quit()


func _stress_text() -> String:
	if stress.size() == 0 or stress_from_usec == 0: return ""
	var secs := (Time.get_ticks_usec() - stress_from_usec) / 1e6
	var rates := PackedFloat32Array()
	var linked := 0
	for i in stress.size():
		rates.append(stress_got[i] / secs)
		if stress[i].connected: linked += 1
	rates.sort()
	return "STRESS %d games (%s, %s; %d linked; %d logical processors): the museum %.1f fps over %.0f s; pictures a second per game: least %.1f, median %.1f, most %.1f\n" % [
		stress.size(), stress_game, stress_size if stress_size != "" else "1280x960", linked, OS.get_processor_count(),
		(frame_count - stress_from_frame) / secs, secs, rates[0], rates[rates.size() / 2], rates[-1]]


func _stats_text() -> String:
	return _stress_text() + ("at %.1f, %.1f   the lawn: %s   the wall: %s\n" % [player_pos.x, player_pos.z, "asleep" if lawn_game.asleep else "awake", "no loop" if wall_loop == null else "its game" if wall_live else "the loop, the game starting" if not wall.asleep else "the loop at %.2f s (the hall %.2f s up)" % [wall_loop.stream_position, Time.get_ticks_msec() / 1000.0]]) + "%d fps   render: gpu %.2f ms, cpu %.2f ms   lawn music %s   lawn setup %d   lawn take peak %.0f us, glyphs %d, sprite shapes %d, draw calls %d, primitives %d\n%s\n%s" % [
		Engine.get_frames_per_second(), gpu_ms, cpu_ms, ("playing" if lawn_music.playing else "stopped") if lawn_music != null else "none", lawn_setup, dbg_take, lawn.glyphs.size(), lawn.sprite_meshes.size(),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		wall.stats_text(), lawn_game.stats_text()]


func _exit_tree() -> void:
	wall.close()
	lawn_game.close()
	for e in stress: e.close()
