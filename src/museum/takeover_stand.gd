# THE GAME TAKES OVER (the museum's spikes 6 and 7, 2026-12-16; owner: "like a holodeck"): two exhibits whose game
# becomes the whole view - the room fades away - and L3 fades the room back.
#   THE HOLODECK: Minotaur Rescue VR (the owner's copy, Minotaur\MinotaurRescueVR, with our helper - src/minotaur/
#     mrvr: MRVR_EXHIBIT; the pad flies the ship and the camera follows, as from the launcher). A on its ring: the
#     world around the visitor becomes the game's. L3: it fades away.
#   THE HAUNTED CABINET: Polybius (from its Steam folder: steam_games.gd,
#     our OpenVR 1.8 stand-in beside it). A at the cabinet: the game on the cabinet's screen. Stepping inside, the
#     visitor is SUCKED INTO THE SCREEN (the eye rushes at it, the picture warps out round them) and the cabinet and
#     the museum are gone. L3: back at the cabinet.
#     Owner 2026-12-16: on a flat screen it is the game's own 2D VERSION (BLC_VR_FLAT: the game's flat mode, its
#     window's picture); its VR version only when the visitor is really in VR - until the museum has a headset
#     that is --vr (the headset held still at the cabinet; inside, the visitor's look is the head).
#   A game nobody is in is closed after IDLE_OFF seconds (its picture stays on the cabinet until then).
#   holodeck.bat
# Pad: left stick = walk, right stick = look; A = step in / play; L3 = out. In Polybius the right stick stays the
#   visitor's look (the head); T (or R3) = in / out of the game by hand, until play is told from the menus by itself.
# Keys: W A S D / mouse = walk / look, E = as A, Q = as L3, T = Polybius: inside / at the cabinet, H = the words, Esc = out.
# --vr = Polybius's VR version.
# Tests: -- --shot-dir=DIR --quit-after=N --userdata=DIR --do=FRAME:ACTION,...
#   at/X/Z/YAW/PITCH   enter/rescue|polybius   leave   inside/0|1   pressN   holdN (until the next hold)
#   stick/LX/LY (held; SDL's: down positive)   shot/NAME   eye/NAME (the game's own picture saved)
extends Node3D
const Paths := preload("res://paths.gd")
const Starter := preload("res://starter.gd")   # (the museum's programs started by it)

const Exhibit := preload("res://exhibit.gd")
const INVERT_LOOK := true
const EYE := 1.6
const IDLE_OFF := 45.0              # seconds a game nobody is in goes on running
const FADE := 1.6                   # seconds for the room to go / to come back
const MAX_WIDTH := 1920             # the game's picture, at most (its height: the window's shape)
const RING := Vector3(-3.5, 0, -3.0)
const CABINET := Vector3(3.5, 0, -3.0)
const WARP_SHADER := "shader_type canvas_item;\nuniform float t = 0.0;\nvoid fragment() {\n\tvec2 c = UV - 0.5;\n\tfloat k = 1.0 - t;\n\tfloat r = length(c);\n\tvec3 sum = vec3(0.0);\n\tfor (int i = 0; i < 12; i++) {\n\t\tfloat f = float(i) / 11.0;\n\t\tfloat pull = 1.0 - k * (0.55 + 0.9 * r) * f;\n\t\tfloat a = k * k * 2.5 * r * f;\n\t\tvec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * c * pull;\n\t\tsum += texture(TEXTURE, q + 0.5).rgb;\n\t}\n\tvec3 col = sum / 12.0 * (1.0 + k * 1.5);\n\tCOLOR = vec4(col, smoothstep(0.0, 0.45, t) * smoothstep(0.75 * k + 0.02, 0.0, r - t * 0.9));\n}\n"
const SCREEN_SHADER := "shader_type spatial;\nrender_mode unshaded;\nuniform sampler2D pic : source_color, filter_linear;\nuniform float lit = 0.0;\nuniform float part = 0.75;\nvoid fragment() {\n\tvec2 uv = vec2(0.5 + (UV.x - 0.5) * part, UV.y);\n\tALBEDO = texture(pic, uv).rgb * lit;\n}\n"

class Booth:
	var id := ""
	var title := ""
	var spot := Vector3.ZERO
	var port := 0
	var exhibit
	var running := false
	var engaged := false            # the pad is the game's
	var inside := false             # the game is the whole view (Rescue: whenever engaged)
	var fade := 0.0                 # 0 the room .. 1 the game
	var idle := 0.0
	var note := ""
	var head_yaw := 0.0             # Polybius: the head, from straight ahead
	var head_pitch := 0.0
	var in_play := false            # the game says it is in play (Rescue's state byte)

var booths: Array[Booth] = []
var now: Booth = null               # the one the visitor is in
var cam := Camera3D.new()
var words := Label.new()
var prompt := Label.new()
var full := TextureRect.new()
var shade := ColorRect.new()
var cab_screen := ShaderMaterial.new()
var ring_mat := StandardMaterial3D.new()
var pos := Vector3(0, 0, 2.0)
var yaw := 0.0
var pitch := 0.0
var pic_size := Vector2i(1920, 1080)
var view := PackedByteArray()
var view_seq := 0
var prev := {}
var frame_count := 0
var hands_off := false
var shot_dir := ""
var quit_after := -1
var userdata := ""
var root := ""
var script_at: Array = []
var test_press := -1
var test_press_until := 0
var test_hold := -1
var test_stick := Vector2.ZERO
var let_go := true
var really_vr := false              # --vr: Polybius's VR version (the museum is not in a headset yet: so not by default)
var warp := ShaderMaterial.new()


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot-dir="): shot_dir = a.trim_prefix("--shot-dir=")
		elif a.begins_with("--quit-after="): quit_after = int(a.trim_prefix("--quit-after="))
		elif a == "--vr": really_vr = true
		elif a.begins_with("--userdata="): userdata = a.trim_prefix("--userdata=")
		elif a.begins_with("--do="):
			for part in a.trim_prefix("--do=").split(",", false):
				var fa := part.split(":")
				if fa.size() == 2: script_at.append([int(fa[0]), fa[1]])
	hands_off = quit_after > 0
	root = Paths.repo()
	if userdata == "": userdata = Paths.at("userdata/museum")
	DirAccess.make_dir_recursive_absolute(userdata)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.02, 0.03)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.62, 0.7)
	env.ambient_light_energy = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 3.5, 1.0)
	lamp.omni_range = 14.0
	lamp.light_energy = 1.4
	add_child(lamp)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(30, 30)
	floor_mesh.mesh = plane
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.13, 0.13, 0.14)
	fm.roughness = 0.6
	floor_mesh.material_override = fm
	add_child(floor_mesh)

	# The holodeck's ring on the floor.
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.05
	torus.outer_radius = 1.2
	ring.mesh = torus
	ring_mat.albedo_color = Color(0.1, 0.1, 0.12)
	ring_mat.emission_enabled = true
	ring_mat.emission = Color(0.2, 0.9, 1.0)
	ring_mat.emission_energy_multiplier = 1.5
	ring.material_override = ring_mat
	ring.position = RING + Vector3(0, 0.03, 0)
	ring.scale = Vector3(1, 0.3, 1)
	add_child(ring)
	_sign("MINOTAUR RESCUE VR", RING + Vector3(0, 2.3, 0), Color(0.5, 0.95, 1.0))

	# The cabinet: a body, a screen leaning back, a marquee.
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.03, 0.03, 0.035)
	dark.roughness = 0.5
	for part in [[Vector3(0.75, 1.0, 0.8), Vector3(0, 0.5, -0.1)], [Vector3(0.75, 0.9, 0.5), Vector3(0, 1.45, -0.25)],
			[Vector3(0.75, 0.25, 0.75), Vector3(0, 1.95, -0.12)], [Vector3(0.75, 0.06, 0.45), Vector3(0, 1.02, 0.28)]]:
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = part[0]
		m.mesh = bm
		m.material_override = dark
		m.position = CABINET + part[1]
		add_child(m)
	var screen := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.64, 0.36)
	screen.mesh = quad
	var sh := Shader.new()
	sh.code = SCREEN_SHADER
	cab_screen.shader = sh
	cab_screen.set_shader_parameter("part", 1.0)   # (the whole 16:9 picture on a 16:9 screen)
	screen.material_override = cab_screen
	screen.position = CABINET + Vector3(0, 1.45, 0.045)   # (clear of the body all the way up: leaning back, its top
	                                                       # edge was inside the cabinet and the picture looked cut)
	screen.rotation.x = deg_to_rad(-12.0)
	add_child(screen)
	_sign("POLYBIUS", CABINET + Vector3(0, 1.95, 0.27), Color(0.3, 1.0, 0.4), 0.0035)

	for spec in [["rescue", "Minotaur Rescue VR", RING, 47906], ["polybius", "Polybius", CABINET + Vector3(0, 0, 1.0), 47907]]:
		var b := Booth.new()
		b.id = spec[0]
		b.title = spec[1]
		b.spot = spec[2]
		b.port = spec[3]
		booths.append(b)

	cam.fov = 60.0
	cam.near = 0.05
	cam.far = 100.0
	add_child(cam)
	cam.make_current()
	var size := get_viewport().get_visible_rect().size
	var wide: int = mini(MAX_WIDTH, int(size.x))
	pic_size = Vector2i(wide, int(round(wide * size.y / size.x / 2.0)) * 2)

	var layer := CanvasLayer.new()
	add_child(layer)
	shade.color = Color(0, 0, 0, 0)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(shade)
	full.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	full.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED   # (never stretched: zoomed to fill)
	full.set_anchors_preset(Control.PRESET_FULL_RECT)
	var ws := Shader.new()
	ws.code = WARP_SHADER
	warp.shader = ws
	full.material = warp
	full.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(full)
	words.position = Vector2(24, 20)
	words.add_theme_font_size_override("font_size", 20)
	words.add_theme_color_override("font_color", Color(0.8, 0.85, 0.9))
	words.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	words.add_theme_constant_override("outline_size", 6)
	layer.add_child(words)
	prompt.add_theme_font_size_override("font_size", 30)
	prompt.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	prompt.add_theme_constant_override("outline_size", 8)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.anchor_right = 1.0
	prompt.anchor_top = 1.0
	prompt.anchor_bottom = 1.0
	prompt.offset_top = -90.0
	prompt.offset_bottom = -50.0
	layer.add_child(prompt)
	view.resize(56)
	if not hands_off: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _sign(text: String, at: Vector3, colour: Color, pixel := 0.006) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 64
	l.pixel_size = pixel
	l.modulate = colour
	l.outline_size = 0
	l.shaded = false
	l.position = at
	add_child(l)


func _pressed(name: String, down: bool) -> bool:
	var was: bool = prev.get(name, false)
	prev[name] = down
	return down and not was


func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if now == null:
			yaw -= e.relative.x * 0.0022
			pitch = clampf(pitch - e.relative.y * 0.0022, -1.4, 1.4)
		elif now.id == "polybius" and now.inside:
			now.head_yaw -= e.relative.x * 0.0022
			now.head_pitch = clampf(now.head_pitch - e.relative.y * 0.0022, -1.4, 1.4)


# The game started: its own folder, the museum in its environment.
func _start(b: Booth) -> void:
	b.note = ""
	var dir := ""
	var exe := ""
	var args := PackedStringArray()
	if b.id == "rescue":
		dir = Paths.at("Minotaur/MinotaurRescueVR")
		exe = "Oculus-Minorescue.exe"
		var helper := Paths.at("build/mrvr/d3d9.dll")
		if not FileAccess.file_exists(dir.path_join(exe)): b.note = "no game: Minotaur\\MinotaurRescueVR"
		elif not FileAccess.file_exists(helper): b.note = "not built: tools\\minotaur\\build_mrvr.bat"
		else:
			if FileAccess.get_md5(helper) != FileAccess.get_md5(dir.path_join("d3d9.dll")):
				DirAccess.copy_absolute(helper, dir.path_join("d3d9.dll"))
			Starter.setenv("MRVR_EXHIBIT", str(b.port))
			Starter.setenv("MRVR_VIEW", "%d,%d" % [pic_size.x, pic_size.y])
	else:
		var SteamGames := load("res://steam_games.gd")   # (its Steam folder, our stand-in beside it - no copies)
		dir = SteamGames.dir_of("polybius")
		exe = "Polybius.exe"
		args = PackedStringArray(["-mode", "1"])
		if dir == "" or not FileAccess.file_exists(dir.path_join(exe)): b.note = "Polybius isn't installed (Steam)"
		else: b.note = SteamGames.ready_game("polybius", dir, root)
		if b.note == "":
			var env: Dictionary = SteamGames.env("polybius", root, userdata)
			for k in env: Starter.setenv(k, env[k])
			Starter.setenv("BLC_VR_EXHIBIT", str(b.port))
			Starter.setenv("BLC_VR_VIEW", "%d,%d,%.3f" % [pic_size.x, pic_size.y, cam.fov])
			Starter.setenv("BLC_VR_LOG", userdata.path_join("vrexhibit_polybius.log").replace("/", "\\"))
			Starter.setenv("BLC_VR_HIDE", "1")
			Starter.setenv("BLC_VR_FLAT", "0" if really_vr else "1")
	if b.note != "": return
	dir = dir.replace("/", "\\")
	var a := PackedStringArray(["/c", "start", "The museum", "/d", dir, dir.path_join(exe)])
	a.append_array(args)
	Starter.spawn("cmd.exe", a)
	b.exhibit = Exhibit.new(b.id, b.port, userdata)
	b.running = true
	b.idle = 0.0


func _stop(b: Booth) -> void:
	if b.exhibit != null: b.exhibit.sleep()   # (the link gone: the game closes itself)
	b.running = false
	b.engaged = false
	b.inside = false


func _enter(b: Booth) -> void:
	if not b.running: _start(b)
	if not b.running: return
	now = b
	b.engaged = true
	b.inside = b.id == "rescue"
	b.head_yaw = 0.0
	b.head_pitch = 0.0
	let_go = false
	if b.id == "polybius":   # (stood square at the cabinet)
		pos = Vector3(CABINET.x, 0, CABINET.z + 1.0)
		yaw = 0.0
		pitch = deg_to_rad(-6.0)


func _leave() -> void:
	if now == null: return
	now.engaged = false
	now.inside = false
	now = null


func _act(action: String) -> void:
	if action.begins_with("enter/"):
		for b in booths:
			if b.id == action.trim_prefix("enter/"): _enter(b)
	elif action == "leave": _leave()
	elif action.begins_with("inside/"):
		if now != null: now.inside = action.ends_with("1")
	elif action.begins_with("press"):
		test_press = int(action.trim_prefix("press"))
		test_press_until = frame_count + 20
	elif action.begins_with("hold"): test_hold = int(action.trim_prefix("hold"))
	elif action.begins_with("stick/"):
		var p := action.split("/")
		test_stick = Vector2(float(p[1]), float(p[2]))
	elif action.begins_with("shot/"):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot_dir.path_join(action.trim_prefix("shot/") + ".png"))
	elif action.begins_with("eye/"):
		for b in booths:
			if b.exhibit != null and b.exhibit.taken > 0 and (now == null or now == b):
				b.exhibit.picture.get_image().save_png(shot_dir.path_join(action.trim_prefix("eye/") + "_" + b.id + ".png"))
	elif action.begins_with("at/"):
		var p := action.split("/")
		pos = Vector3(float(p[1]), 0, float(p[2]))
		yaw = deg_to_rad(float(p[3]))
		pitch = deg_to_rad(float(p[4]))


func _process(delta: float) -> void:
	frame_count += 1
	preload("res://museum_back.gd").test_leave(get_tree(), frame_count)   # (tests only: the museum's --x=standN)
	for s in script_at:
		if s[0] == frame_count: _act(s[1])
	var pads := Input.get_connected_joypads()
	var d: int = pads[0] if pads.size() > 0 and not hands_off else -1
	var buttons := 0
	var axes := [0, 0, 0, 0, 0, 0]
	if d >= 0:
		for b in 15:
			if Input.is_joy_button_pressed(d, b): buttons |= 1 << b
		for a in 6: axes[a] = int(clampf(Input.get_joy_axis(d, a), -1.0, 1.0) * 32767.0)
	if test_press >= 0 and frame_count < test_press_until: buttons |= 1 << test_press
	if test_hold >= 0: buttons |= 1 << test_hold
	if test_stick != Vector2.ZERO:
		axes[0] = int(test_stick.x * 32767.0)
		axes[1] = int(test_stick.y * 32767.0)
	var key_in := false
	var key_out := false
	var key_t := false
	if not hands_off:
		if _pressed("esc", Input.is_key_pressed(KEY_ESCAPE)):
			for b in booths: _stop(b)
			preload("res://museum_back.gd").leave(get_tree())   # (back to the museum when opened from its menu)
			return
		if _pressed("h", Input.is_key_pressed(KEY_H)): words.visible = not words.visible
		key_in = _pressed("e", Input.is_key_pressed(KEY_E))
		key_out = _pressed("q", Input.is_key_pressed(KEY_Q))
		key_t = _pressed("t", Input.is_key_pressed(KEY_T))
	var a_now := _pressed("a", buttons & 1 != 0) or key_in
	var l3_now := _pressed("l3", buttons & (1 << 7) != 0) or key_out
	var r3_now := _pressed("r3", buttons & (1 << 8) != 0) or key_t
	if buttons == 0: let_go = true

	# Which exhibit the visitor stands at.
	var near: Booth = null
	for b in booths:
		if Vector2(pos.x - b.spot.x, pos.z - b.spot.z).length() < 1.3: near = b
	if now == null:
		if near != null and a_now: _enter(near)
		var walk := Vector2.ZERO
		if d >= 0:
			walk = Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), Input.get_joy_axis(d, JOY_AXIS_LEFT_Y))
			if walk.length() < 0.15: walk = Vector2.ZERO
			var look := Vector2(Input.get_joy_axis(d, JOY_AXIS_RIGHT_X), Input.get_joy_axis(d, JOY_AXIS_RIGHT_Y))
			if look.length() >= 0.15:
				yaw -= look.x * 2.4 * delta
				pitch = clampf(pitch + look.y * 1.8 * delta * (1.0 if INVERT_LOOK else -1.0), -1.4, 1.4)
		if not hands_off:
			walk += Vector2(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)),
					float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W)))
		pos += Basis(Vector3.UP, yaw) * Vector3(walk.x, 0, walk.y) * 2.5 * delta
		pos = Vector3(clampf(pos.x, -14.0, 14.0), 0, clampf(pos.z, -14.0, 14.0))
	else:
		if l3_now: _leave()
		elif now.id == "polybius":
			if r3_now: now.inside = not now.inside
			if now.inside and d >= 0:   # the right stick: the head
				var look := Vector2(Input.get_joy_axis(d, JOY_AXIS_RIGHT_X), Input.get_joy_axis(d, JOY_AXIS_RIGHT_Y))
				if look.length() >= 0.15:
					now.head_yaw -= look.x * 2.4 * delta
					now.head_pitch = clampf(now.head_pitch + look.y * 1.8 * delta * (1.0 if INVERT_LOOK else -1.0), -1.4, 1.4)
			if not now.inside:
				now.head_yaw = lerpf(now.head_yaw, 0.0, minf(1.0, delta * 6.0))
				now.head_pitch = lerpf(now.head_pitch, 0.0, minf(1.0, delta * 6.0))
	cam.position = pos + Vector3(0, EYE, 0)
	cam.rotation = Vector3(pitch, yaw, 0)
	cam.fov = 60.0
	for b in booths:   # SUCKED IN: the eye rushes at the cabinet's screen (the ring: the view pulled wide), then the warp
		if b.fade <= 0.0: continue
		var e := b.fade * b.fade * (3.0 - 2.0 * b.fade)
		if b.id == "polybius":
			var centre := CABINET + Vector3(0, 1.45, 0.045)
			var close := centre + Vector3(0, 0.06, 0.28)
			cam.position = cam.position.lerp(close, e)
			cam.rotation = Vector3(lerp_angle(pitch, deg_to_rad(-12.0), e), lerp_angle(yaw, 0.0, e), sin(e * PI) * 0.25)
		cam.fov = 60.0 + 45.0 * sin(e * PI)

	# Each game: its link, its pad, its fade, its sleep.
	var top: Booth = null
	for b in booths:
		b.fade = move_toward(b.fade, 1.0 if (b.inside and b.exhibit != null and b.exhibit.taken > 0) else 0.0, delta / FADE)
		if not b.running: continue
		var ex = b.exhibit
		ex.poll()
		if ex.connected:
			var mine := b.engaged and let_go
			var send_buttons := buttons & ~((1 << 7) | (1 << 8)) if mine else 0
			var send_axes := axes.duplicate() if mine else [0, 0, 0, 0, 0, 0]
			if b.id == "polybius":
				if really_vr:   # (the right stick: the head)
					send_axes[2] = 0
					send_axes[3] = 0
				ex.volume = 255
			else:
				ex.volume = int(b.fade * 255.0)   # (the holodeck's sound comes and goes with its picture)
			ex.send_tick(send_buttons, send_axes, mine, maxf(60.0, DisplayServer.screen_get_refresh_rate()))
			if b.id == "polybius" and really_vr:
				var hb := Basis(Vector3.UP, b.head_yaw) * Basis(Vector3.RIGHT, b.head_pitch)
				view_seq += 1
				view.encode_u32(0, 0x57454956)   # "VIEW"
				view.encode_u32(4, view_seq)
				var rows := [hb.x.x, hb.y.x, hb.z.x, 0.0, hb.x.y, hb.y.y, hb.z.y, 1.2, hb.x.z, hb.y.z, hb.z.z, 0.0]
				for i in 12: view.encode_float(8 + i * 4, rows[i])
				ex.tcp.put_data(view)
			ex.receive(0)
			if b.id == "rescue" and ex.state.size() == 1: b.in_play = ex.state[0] != 0
		if ex.lost:
			ex.lost = false
			_stop(b)
			if now == b: now = null
			b.note = "the game has gone"
			continue
		b.idle = 0.0 if b.engaged else b.idle + delta
		if b.idle > IDLE_OFF:
			_stop(b)
			b.note = "put away (nobody in it for %d s)" % int(IDLE_OFF)
		if b.fade > 0.0 and (top == null or b.fade > top.fade): top = b
	var polybius: Booth = booths[1]
	cab_screen.set_shader_parameter("lit", 1.0 if polybius.running and polybius.exhibit.taken > 0 else 0.0)
	if polybius.running: cab_screen.set_shader_parameter("pic", polybius.exhibit.picture)
	if top != null:
		full.texture = top.exhibit.picture
		full.visible = true
		warp.set_shader_parameter("t", smoothstep(0.3, 1.0, top.fade))
		shade.color.a = smoothstep(0.7, 1.0, top.fade)
	else:
		full.visible = false
		shade.color.a = 0.0
	ring_mat.emission_energy_multiplier = 1.5 + 1.5 * sin(frame_count * 0.05) if booths[0].running else 1.0

	if now != null:
		prompt.text = "L3  out" if now.inside else "L3  walk away        R3  step inside"
		prompt.modulate.a = 0.35 if now.inside else 1.0
	else:
		prompt.modulate.a = 1.0
		prompt.text = ("A  " + ("step in" if near.id == "rescue" else "play")) if near != null else ""
		if near != null and near.note != "": prompt.text += "     (" + near.note + ")"
	if words.visible:
		var lines := ("THE GAME TAKES OVER   (Polybius: its VR version)" if really_vr else "THE GAME TAKES OVER   (Polybius: its 2D version; --vr = its VR one)") + "   %d fps   E = in / play   Q = out   T = Polybius: inside / cabinet   H = these words   Esc = out" % Engine.get_frames_per_second()
		for b in booths:
			lines += "\n%s: %s%s" % [b.title, ("%d x %d, %d pictures%s%s" % [b.exhibit.pic_w, b.exhibit.pic_h, b.exhibit.taken,
					", IN PLAY" if b.in_play else "", ", closes in %d s" % int(IDLE_OFF - b.idle) if not b.engaged else ""]) if b.running and b.exhibit.connected
					else ("starting" if b.running else "off"), ("   " + b.note) if b.note != "" else ""]
		words.text = lines
	if quit_after > 0 and frame_count >= quit_after:
		for b in booths:
			if b.exhibit != null:
				print("takeover_stand: %s %d pictures, %d x %d, %s" % [b.id, b.exhibit.taken, b.exhibit.pic_w, b.exhibit.pic_h, b.note])
		print("takeover_stand: %d fps" % Engine.get_frames_per_second())
		for b in booths: _stop(b)
		get_tree().quit()
