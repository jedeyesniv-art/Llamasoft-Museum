# The museum, first spike (2026-12-15): a white hall, a 50-foot screen, Gridrunner on it - played by retro8.exe as an
# exhibit (src/exhibit.h): each frame we send a tick (our refresh rate + the pad) and wait a moment for the picture
# made from it, so what the wall shows was played with the pad as read in this same frame.
# Everything is built here in code for now (the hall's shapes become scenes to edit once the idea holds).
#
# Walk: left stick / WASD, look: right stick / mouse. At the mark: A / E = pick up the pad (the hall's lights go
# down, the game lights the room, the view drifts in to the seat). Playing: click the right stick / Tab = the next
# seat (SEATS), click the left stick / E = put the pad down. F3 = the link's figures. Esc = leave.
# Tests (after "--"): --game=<retro8 id> --auto-play --seat=N --shot=<file.png> --shot-frame=N --quit-after=N --userdata=<dir>
extends Node3D

const PORT := 47800
const HALL_W := 44.0            # metres, across (x)
const HALL_L := 64.0            # along (z): the screen's wall at -32
const HALL_H := 16.0
const SCREEN_W := 15.24         # 50 feet
const SCREEN_H := SCREEN_W * 3.0 / 4.0
const SCREEN_BOTTOM := 0.9
const SCREEN_Z := -HALL_L / 2.0 + 0.06
const PLAY_SPOT := Vector3(0, 0, SCREEN_Z + 17.0)
const EYE := 1.7
const WAIT_USEC := 6500         # how long a frame waits for its picture before showing the last one
const GRID_X := 4               # the screen's light: one lamp per cell of the picture
const GRID_Y := 3

var game_id := "gridrunner_c64_native"
var userdata := ""
var auto_play := false
var shot_file := ""
var shot_frame := -1
var quit_after := -1

var tcp := StreamPeerTCP.new()
var connected := false
var next_try := 0.0
var restart_at := -1.0              # the game ended (its own menu's Quit, or it fell over): when to start it again
var notice := ""                    # a line for the visitor, until notice_until
var notice_until := 0.0
var seq := 0
var tick := PackedByteArray()
var picture: ImageTexture
var picture_image: Image
var picture_material: ShaderMaterial
var floor_material: ShaderMaterial
var frame_count := 0

# the link's figures
var stat_rt: Array[float] = []      # ms from tick to picture, the same-frame ones
var stat_same := 0
var stat_late := 0
var stat_work_us := 0
var show_stats := false

var player_pos := Vector3(0, 0, 20)
var yaw := 0.0
var pitch := 0.0
var camera: Camera3D
var playing := false
var light_level := 1.0              # the hall's lamps: 1 = gallery, towards 0 while a game is played
var hall_lamps: Array[Light3D] = []
var hall_lamp_energy: Array[float] = []
var glow_lamps: Array[OmniLight3D] = []
var glow_now: Array[Color] = []
var env: Environment
var columns: Array[Vector3] = []    # (x, radius, z): what the visitor can't walk through
var prompt: Label
var stats: Label
var prev_buttons := {}

# The seats: where the view sits while a game is played (owner 2026-12-15). It drifts there when the pad is picked
# up and back to the visitor when it is put down.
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
		if a.begins_with("--game="): game_id = a.trim_prefix("--game=")
		elif a.begins_with("--userdata="): userdata = a.trim_prefix("--userdata=")
		elif a == "--auto-play": auto_play = true
		elif a.begins_with("--seat="): seat = clampi(int(a.trim_prefix("--seat=")), 0, SEATS.size() - 1)
		elif a.begins_with("--shot="): shot_file = a.trim_prefix("--shot=")
		elif a.begins_with("--shot-frame="): shot_frame = int(a.trim_prefix("--shot-frame="))
		elif a.begins_with("--quit-after="): quit_after = int(a.trim_prefix("--quit-after="))
		elif a.begins_with("--pos="):
			var p := a.trim_prefix("--pos=").split(",")
			player_pos = Vector3(float(p[0]), 0, float(p[1]))
			if p.size() > 2: yaw = deg_to_rad(float(p[2]))
	tick.resize(32)
	_build_hall()
	_build_screen()
	_build_player()
	_build_hud()
	_start_game()
	if not auto_play and shot_file == "":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if auto_play:
		player_pos = PLAY_SPOT
		_set_playing(true)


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
	# a flowing wall on each side
	_flowing_wall(-15.5, -22.0, 20.0, 3.0, 9.0, white)
	_flowing_wall(16.5, -8.0, 26.0, -2.4, 7.0, white)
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
	env.ssao_enabled = true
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


# A ribbon of wall along z from z0 to z1 around x0, swaying by `sway` metres, `height` tall.
func _flowing_wall(x0: float, z0: float, z1: float, sway: float, height: float, mat: StandardMaterial3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 96
	for i in N + 1:
		var t := float(i) / N
		var zz := lerpf(z0, z1, t)
		var xx := x0 + sway * sin(t * TAU * 0.75) * (0.35 + 0.65 * t)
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


# ---------------------------------------------------------------------------------------------------- the screen

func _build_screen() -> void:
	picture_image = Image.create_empty(16, 12, false, Image.FORMAT_RGBA8)
	picture_image.fill(Color(0, 0, 0))
	picture = ImageTexture.create_from_image(picture_image)
	var shader := load("res://screen.gdshader") as Shader
	picture_material = ShaderMaterial.new()
	picture_material.shader = shader
	picture_material.set_shader_parameter("picture", picture)
	var centre := Vector3(0, SCREEN_BOTTOM + SCREEN_H / 2, SCREEN_Z)
	var quad := QuadMesh.new()
	quad.size = Vector2(SCREEN_W, SCREEN_H)
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = picture_material
	mi.position = centre
	add_child(mi)
	floor_material.set_shader_parameter("picture", picture)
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
	var mm := _mat(Color(0.2, 0.2, 0.22), 0.6)
	mark.material_override = mm
	mark.position = PLAY_SPOT + Vector3(0, 0.011, 0)
	add_child(mark)


# The room's light from the picture: each cell's average colour to its lamp.
func _light_from(data: PackedByteArray, w: int, h: int) -> void:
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


# ---------------------------------------------------------------------------------------------------- the game

func _root_dir() -> String:
	return ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()


func _start_game() -> void:
	var root := _root_dir()
	var exe := root.path_join("build/retro8.exe")
	if not FileAccess.file_exists(exe):
		exe = OS.get_executable_path().get_base_dir().path_join("retro8.exe")
	var ud := userdata if userdata != "" else root.path_join("userdata/museum")
	var args := PackedStringArray(["--game=" + game_id, "--exhibit=%d" % PORT, "--userdata=" + ud.replace("/", "\\")])
	var pid := OS.create_process(exe.replace("/", "\\"), args)
	if pid <= 0:
		push_error("couldn't start " + exe)


func _poll_link() -> void:
	tcp.poll()
	var st := tcp.get_status()
	if st == StreamPeerTCP.STATUS_CONNECTED:
		if not connected:
			connected = true
			tcp.set_no_delay(true)
		return
	var now := Time.get_ticks_msec() / 1000.0
	if connected:
		# The game is gone - quit from its own menu, most likely. The exhibit carries on: the pad goes down, the
		# hall's lights come back and the game starts again.
		connected = false
		tcp.disconnect_from_host()
		if playing: _set_playing(false)
		restart_at = now + 0.6
		notice = "The game was closed - starting it again"
		notice_until = now + 4.0
		return
	if restart_at >= 0.0:
		if now < restart_at: return
		restart_at = -1.0
		_start_game()
	if st != StreamPeerTCP.STATUS_CONNECTING and now >= next_try:
		next_try = now + 0.25
		tcp.disconnect_from_host()
		tcp.connect_to_host("127.0.0.1", PORT)


# The pad for the game: SDL's buttons and axes (Godot numbers them the same way).
func _pad_state() -> Array:
	var buttons := 0
	var axes := [0, 0, 0, 0, 0, 0]
	if not playing:
		return [buttons, axes]
	var pads := Input.get_connected_joypads()
	if pads.size() > 0:
		var d: int = pads[0]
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


func _send_tick() -> void:
	seq += 1
	var ps := _pad_state()
	var hz := DisplayServer.screen_get_refresh_rate()
	if hz < 1.0: hz = 60.0
	tick.encode_u32(0, 0x4B434954)
	tick.encode_u32(4, seq)
	tick.encode_float(8, hz)
	tick.encode_u32(12, ps[0])
	for a in 6:
		tick.encode_s16(16 + a * 2, ps[1][a])
	tick.encode_u16(28, 1 if playing else 0)
	tcp.put_data(tick)   # (a failure shows in the link's status: _poll_link sees to it)


# One picture off the link, if a whole header is there (the rest follows at once). Returns its tick number, or -1.
func _take_frame() -> int:
	if tcp.get_status() != StreamPeerTCP.STATUS_CONNECTED or tcp.get_available_bytes() < 16:
		return -1
	var head: Array = tcp.get_data(16)
	if head[0] != OK: return -1
	var hb: PackedByteArray = head[1]
	if hb.decode_u32(0) != 0x4D415246:
		push_error("the link is out of step")
		tcp.disconnect_from_host()
		return -1
	var w := hb.decode_u16(4)
	var h := hb.decode_u16(6)
	stat_work_us = hb.decode_u32(8)
	var fseq := hb.decode_u32(12)
	var body: Array = tcp.get_data(w * h * 4)
	if body[0] != OK: return -1
	var data: PackedByteArray = body[1]
	if picture_image.get_width() != w or picture_image.get_height() != h:
		picture_image = Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, data)
		picture = ImageTexture.create_from_image(picture_image)
		picture_material.set_shader_parameter("picture", picture)
		floor_material.set_shader_parameter("picture", picture)
	else:
		picture_image.set_data(w, h, false, Image.FORMAT_RGBA8, data)
		picture.update(picture_image)
	_light_from(data, w, h)
	return fseq


func _exchange() -> void:
	_poll_link()
	if not connected:
		return
	var t0 := Time.get_ticks_usec()
	_send_tick()
	var got := false
	while true:
		tcp.poll()
		var fseq := _take_frame()
		if fseq == seq:
			got = true
			break
		if fseq < 0:
			if tcp.get_status() != StreamPeerTCP.STATUS_CONNECTED:
				break   # (gone: _poll_link sees to it next frame)
			if Time.get_ticks_usec() - t0 > WAIT_USEC:
				break
			OS.delay_usec(50)
	if got:
		stat_same += 1
		stat_rt.append((Time.get_ticks_usec() - t0) / 1000.0)
		if stat_rt.size() > 600: stat_rt.pop_front()
	else:
		stat_late += 1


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


func _screen_centre() -> Vector3:
	return Vector3(0, SCREEN_BOTTOM + SCREEN_H / 2, SCREEN_Z)


# How far from the screen the picture takes `fill` of the view (of its height; of its width in a narrow view).
func _fill_distance(fill: float) -> float:
	var t := tan(deg_to_rad(camera.fov) / 2.0)
	var vs := get_viewport().get_visible_rect().size
	var aspect := vs.x / maxf(1.0, vs.y)
	return maxf(SCREEN_H / (2.0 * fill * t), SCREEN_W / (2.0 * fill * t * aspect))


# Where the view belongs now: [position, yaw, pitch] - the seat while playing, else the visitor's own eyes.
func _target_pose() -> Array:
	var c := _screen_centre()
	if playing:
		match seat:
			0: return [c + Vector3(0, 0, _fill_distance(0.72)), 0.0, 0.0]
			1: return [c + Vector3(0, 0, _fill_distance(1.0 - 2.0 * ROOM_MARGIN)), 0.0, 0.0]
			2: return [c + Vector3(0, 0, _fill_distance(1.0)), 0.0, 0.0]
			3:
				var p := Vector3(0, 11.5, HALL_L / 2 - 6.0)
				return [p, 0.0, atan2(c.y - p.y, p.z - c.z)]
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
	room_level = move_toward(room_level, 0.0 if playing and seat == 2 else 1.0, delta / 1.4)


func _next_seat() -> void:
	seat = (seat + 1) % SEATS.size()
	_begin_move(1.3)
	notice = SEATS[seat]
	notice_until = Time.get_ticks_msec() / 1000.0 + 2.0


func _set_playing(on: bool) -> void:
	playing = on
	_begin_move(2.2 if on else 1.3)
	var tw := create_tween()
	tw.tween_property(self, "light_level", 0.0 if on else 1.0, 1.6 if on else 0.9).set_trans(Tween.TRANS_SINE)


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
			if playing: _set_playing(false)
			else: get_tree().quit()
		elif e.keycode == KEY_F3:
			show_stats = not show_stats
		elif e.keycode == KEY_F11:
			var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _walk(delta: float) -> void:
	var pads := Input.get_connected_joypads()
	var d: int = pads[0] if pads.size() > 0 else -1
	var near := Vector2(player_pos.x - PLAY_SPOT.x, player_pos.z - PLAY_SPOT.z).length() < 2.5
	var use := _pressed("e", Input.is_key_pressed(KEY_E))
	if playing:
		# the sticks' clicks are the museum's (owner 2026-12-15): right = the next seat, left = the pad down
		var seat_click := d >= 0 and Input.is_joy_button_pressed(d, JOY_BUTTON_RIGHT_STICK)
		var down_click := d >= 0 and Input.is_joy_button_pressed(d, JOY_BUTTON_LEFT_STICK)
		if _pressed("seat", seat_click) or _pressed("tab", Input.is_key_pressed(KEY_TAB)): _next_seat()
		if _pressed("down", down_click) or use:
			_set_playing(false)
			return
		var showing := Time.get_ticks_msec() / 1000.0 < notice_until
		prompt.text = notice if showing else "Click the right stick (Tab): another seat      Click the left stick (E): put the pad down"
		prompt.modulate.a = 1.0 if showing else move_toward(prompt.modulate.a, 0.0 if light_level < 0.05 else 1.0, delta * 0.5)
		return
	_pressed("seat", false)
	_pressed("down", false)
	prompt.modulate.a = 1.0
	var a_now := d >= 0 and Input.is_joy_button_pressed(d, JOY_BUTTON_A)
	if near and (_pressed("a", a_now) or use):
		_set_playing(true)
		return
	prompt.text = "A (or E): pick up the pad" if near else ""
	if Time.get_ticks_msec() / 1000.0 < notice_until: prompt.text = notice
	var move := Vector2.ZERO
	if d >= 0:
		move = Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), Input.get_joy_axis(d, JOY_AXIS_LEFT_Y))
		if move.length() < 0.18: move = Vector2.ZERO
		var look := Vector2(Input.get_joy_axis(d, JOY_AXIS_RIGHT_X), Input.get_joy_axis(d, JOY_AXIS_RIGHT_Y))
		if look.length() > 0.15:
			yaw -= look.x * 2.4 * delta
			pitch = clampf(pitch - look.y * 1.8 * delta, -1.4, 1.4)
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
	_walk(delta)
	_exchange()
	_place_camera(delta)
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


func _stats_text() -> String:
	var sorted := stat_rt.duplicate()
	sorted.sort()
	var med: float = sorted[sorted.size() / 2] if sorted.size() > 0 else 0.0
	var p95: float = sorted[int(sorted.size() * 0.95)] if sorted.size() > 0 else 0.0
	var total := maxi(1, stat_same + stat_late)
	return "%d fps   %s\npad to picture: median %.2f ms, 95%% under %.2f ms   the game's own work %.2f ms\nsame-frame pictures %.1f%% (%d late)" % [
		Engine.get_frames_per_second(), "linked to " + game_id if connected else "waiting for the game",
		med, p95, stat_work_us / 1000.0, 100.0 * stat_same / total, stat_late]


func _exit_tree() -> void:
	tcp.disconnect_from_host()
