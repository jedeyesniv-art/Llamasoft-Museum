# NEON AS A CLOUD, its stand (2026-12-16, spike 3 - not a room of the museum yet): a dark floor, native Neon
# (build\lightsynth\neon\neon.exe --neon_cloud, through the exhibit link) as its own geometry in the air
# (neon_cloud.gd), its flat picture small on the left to compare, and a visitor who walks through it.
#
#   neon_cloud.bat           Neon listens to what the PC plays: put music on.
#
# Walk: left stick / WASD, look: right stick / mouse (INVERT_LOOK, the owner's way), RT / Shift: faster,
# Q / E: down / up. LT held: the whole pad is Neon's (its sticks, A B X Y, LB RB); the d-pad / arrow keys are
# always Neon's (its presets).
# The seat: Y / 1 (Neon's own eye: there the cloud is Neon's picture without its smear); 2: from the side; 3: from
# far behind.
# The knobs: Z / X = how many old frames are drawn, C / V = their strength, B / N = brightness, O / P = the
# strength of the sheets Neon textures with its own layers, G = each camera's
# own shape / all through the plain one, T = across as Neon stretches it (16:9) / as it is, R = the old frames
# grow as Neon's feedback does / stay where they were, H = the words, Esc = out.
# The dome: F = bent round Neon's eye / the flat pictures (the box), K / L = how far round it reaches, , / . = its
# height (the oval), [ / ] = the old frames' push outward, - / = = how much the pulse swells it, U = the autopilot
# (it plays Neon when nobody holds LT: presets, sticks, ramps).
#
# Tests (after "--"): --audio=<file | fake> (Neon listens to it, not the PC), --preset=N, --pose=1|2|3,
# --x=squash,wide,nogrow,box,noauto,shownN (N frames drawn), --shot=<file.png> --shot-frame=N --quit-after=N --userdata=<dir>.
extends Node3D

const Exhibit := preload("res://exhibit.gd")
const NeonCloud := preload("res://neon_cloud.gd")
const INVERT_LOOK := true
const CLOUD_AT := Vector3(0, 3.6, 0)

var exhibit
var cloud
var cam := Camera3D.new()
var words := Label.new()
var flat_view := MeshInstance3D.new()
var pos := Vector3(0, 0, 9)
var eye_h := 3.6
var yaw := 0.0
var pitch := 0.0
var prev := {}
var frame_count := 0
var hands_off := false
var shot_file := ""
var shot_frame := -1
var quit_after := -1
var audio := ""
var preset := -1
var userdata := ""
# THE AUTOPILOT (owner 2026-12-16: "automate the effects ... have them push and pulse"): nobody at Neon's pad, the
# stand plays it - a new preset every AUTO_PRESET seconds (the d-pad: right, now and then a bank down), the sticks
# round slow loops that widen with the pulse, a ramp (A or B held) on a strong pulse. LT held = the visitor's.
const AUTO_PRESET := 18.0
var auto := true
var auto_t := 0.0
var auto_next := AUTO_PRESET
var auto_press := 0                 # the d-pad button being pressed
var auto_press_until := 0.0
var auto_ramp := 0
var auto_ramp_until := 0.0
var seen_presets := {}             # (for the test line)
var pulse_max := 0.0
var pulse_beats := 0
var pulse_was := 0.0


func _ready() -> void:
	var tries := PackedStringArray()
	var pose := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--audio="): audio = a.trim_prefix("--audio=")
		elif a.begins_with("--preset="): preset = int(a.trim_prefix("--preset="))
		elif a.begins_with("--pose="): pose = int(a.trim_prefix("--pose="))
		elif a.begins_with("--x="): tries = a.substr(4).split(",")
		elif a.begins_with("--shot="): shot_file = a.trim_prefix("--shot=")
		elif a.begins_with("--shot-frame="): shot_frame = int(a.trim_prefix("--shot-frame="))
		elif a.begins_with("--quit-after="): quit_after = int(a.trim_prefix("--quit-after="))
		elif a.begins_with("--userdata="): userdata = a.trim_prefix("--userdata=")
	hands_off = quit_after > 0 or shot_file != ""
	var root := ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
	if userdata == "": userdata = root.path_join("userdata/museum")

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.55, 0.7)
	env.ambient_light_energy = 0.08
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.0             # (light piled up rolls off late, keeping its colour)
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(400, 400)
	floor_mesh.mesh = plane
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.16, 0.16, 0.17)
	fm.roughness = 0.35
	fm.metallic = 0.2
	floor_mesh.material_override = fm
	add_child(floor_mesh)
	var mark := MeshInstance3D.new()   # the seat's mark on the floor
	var disc := CylinderMesh.new()
	disc.top_radius = 0.35
	disc.bottom_radius = 0.35
	disc.height = 0.01
	mark.mesh = disc
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.9, 0.9, 0.9)
	mm.emission_enabled = true
	mm.emission = Color(0.5, 0.5, 0.5)
	mark.material_override = mm
	mark.position = Vector3(0, 0.005, 9)
	add_child(mark)

	# (Neon keeps its settings beside its program; the link's --userdata is not one of its options)
	exhibit = Exhibit.new("neon", 47850, userdata.path_join("neon_cloud"))
	exhibit.program = "lightsynth/neon/neon.exe"
	exhibit.program_args = PackedStringArray(["--neon_cloud=true", "--fullscreen=false", "--window_width=640",
			"--window_height=360", "--resolution_scale=1"])
	if audio != "": exhibit.program_args.append("--neon_audio=" + audio.replace("/", "\\"))
	if preset >= 0: exhibit.program_args.append("--neon_preset=%d" % preset)
	if hands_off: exhibit.program_args.append("--neon_fixed_step=true")
	exhibit.keep_states = true
	exhibit.start_process()

	cloud = NeonCloud.new()
	cloud.position = CLOUD_AT
	cloud.picture = exhibit.picture
	if tries.has("squash"): cloud.squash = 1.0
	if tries.has("wide"): cloud.stretch = 16.0 / 9.0
	if tries.has("nogrow"): cloud.grow_gain = 0.0
	if tries.has("box"): cloud.dome = 0.0
	if tries.has("nograze"): cloud.graze = 0.0
	if tries.has("nolayer"): cloud.hide = 1
	if tries.has("onlylayer"): cloud.hide = 2
	if tries.has("noauto"): auto = false
	for t in tries:
		if t.begins_with("shown"): cloud.shown = clampi(int(t.substr(5)), 1, cloud.HISTORY)
	add_child(cloud)

	# the flat picture, as neon.exe draws it: to the left, for comparing
	var quad := QuadMesh.new()
	quad.size = Vector2(4.27, 2.4)
	flat_view.mesh = quad
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.albedo_texture = exhibit.picture
	flat_view.material_override = qm
	flat_view.position = Vector3(-12, 1.9, 9)
	flat_view.rotation.y = deg_to_rad(50)
	add_child(flat_view)

	cam.fov = 70.0
	cam.near = 0.05
	cam.far = 1000.0
	add_child(cam)
	cam.make_current()
	_pose(pose)

	var layer := CanvasLayer.new()
	add_child(layer)
	words.position = Vector2(24, 20)
	words.add_theme_font_size_override("font_size", 20)
	words.add_theme_color_override("font_color", Color(0.8, 0.85, 0.9))
	layer.add_child(words)
	if not hands_off: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _pose(n: int) -> void:
	if n == 2:      # from the side
		pos = Vector3(16, 0, -4)
		yaw = deg_to_rad(75)
	elif n == 3:    # from far behind Neon's eye, to one side
		pos = Vector3(-14, 0, 30)
		yaw = deg_to_rad(-22)
	else:           # the seat: Neon's eye
		pos = Vector3(0, 0, cloud.seat)
		yaw = 0.0
	pitch = 0.0
	eye_h = CLOUD_AT.y if n == 1 else 2.4


func _pressed(name: String, now: bool) -> bool:
	var was: bool = prev.get(name, false)
	prev[name] = now
	return now and not was


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= e.relative.x * 0.0022
		pitch = clampf(pitch - e.relative.y * 0.0022, -1.4, 1.4)


func _process(delta: float) -> void:
	frame_count += 1
	preload("res://museum_back.gd").test_leave(get_tree(), frame_count)   # (tests only: the museum's --x=standN)
	var pads := Input.get_connected_joypads()
	var d: int = pads[0] if pads.size() > 0 and not hands_off else -1
	var buttons := 0
	var axes := [0, 0, 0, 0, 0, 0]
	var neons := d >= 0 and Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT) > 0.5
	if d >= 0:
		for b in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_BACK]:
			if Input.is_joy_button_pressed(d, b): buttons |= 1 << b
		if neons:
			for b in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_START,
					JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
				if Input.is_joy_button_pressed(d, b): buttons |= 1 << b
			for a in 4: axes[a] = int(clampf(Input.get_joy_axis(d, a), -1.0, 1.0) * 32767.0)
	if not hands_off:
		if Input.is_key_pressed(KEY_UP): buttons |= 1 << JOY_BUTTON_DPAD_UP
		if Input.is_key_pressed(KEY_DOWN): buttons |= 1 << JOY_BUTTON_DPAD_DOWN
		if Input.is_key_pressed(KEY_LEFT): buttons |= 1 << JOY_BUTTON_DPAD_LEFT
		if Input.is_key_pressed(KEY_RIGHT): buttons |= 1 << JOY_BUTTON_DPAD_RIGHT
		if Input.is_key_pressed(KEY_BACKSPACE): buttons |= 1 << JOY_BUTTON_BACK

	if neons or buttons != 0: auto_next = auto_t + AUTO_PRESET   # (the visitor is choosing: wait)
	if auto and not neons: _autopilot(delta, axes)
	if auto and not neons:
		if auto_t < auto_press_until: buttons |= 1 << auto_press
		if auto_t < auto_ramp_until: buttons |= 1 << auto_ramp
	cloud.beat(exhibit.pixels, exhibit.pic_w, exhibit.pic_h, delta)
	pulse_max = maxf(pulse_max, cloud.pulse)
	if cloud.pulse > 0.5 and pulse_was <= 0.5: pulse_beats += 1
	pulse_was = cloud.pulse
	if not cloud.last.is_empty(): seen_presets[cloud.last.preset] = true

	exhibit.poll()
	exhibit.send_tick(buttons, axes, true, maxf(60.0, DisplayServer.screen_get_refresh_rate()))
	exhibit.receive(0)
	for s in exhibit.states: cloud.feed(s)
	exhibit.states.clear()
	if exhibit.lost: exhibit.lost = false

	if not hands_off: _knobs(d, neons)
	_walk(d, delta, neons)
	cam.position = pos + Vector3(0, eye_h, 0)
	cam.rotation = Vector3(pitch, yaw, 0)
	_words()

	if shot_file != "" and frame_count == shot_frame:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot_file)
	if quit_after > 0 and frame_count >= quit_after:
		print("neon_stand: %d frames fed, %s, %d fps; presets seen %s; pulse max %.2f, %d times over half; light %.4f, exposure %.2f" % [cloud.fed,
				str(cloud.last), Engine.get_frames_per_second(), str(seen_presets.keys()), pulse_max, pulse_beats, cloud.light, cloud.exposure])
		exhibit.close()
		get_tree().quit()


func _autopilot(delta: float, axes: Array) -> void:
	auto_t += delta
	if preset < 0 and auto_t >= auto_next:   # (--preset=N: that one stays)
		auto_next = auto_t + AUTO_PRESET
		auto_press = JOY_BUTTON_DPAD_DOWN if randf() < 0.2 else JOY_BUTTON_DPAD_RIGHT
		auto_press_until = auto_t + 0.12
	var reach: float = 0.35 + 0.65 * cloud.pulse
	axes[0] = int(sin(auto_t * 0.37) * reach * 32767.0)
	axes[1] = int(sin(auto_t * 0.23 + 1.3) * reach * 32767.0)
	axes[2] = int(sin(auto_t * 0.31 + 2.1) * reach * 32767.0)
	axes[3] = int(sin(auto_t * 0.19 + 0.4) * reach * 32767.0)
	if cloud.pulse > 0.85 and auto_t > auto_ramp_until + 1.5:
		auto_ramp = JOY_BUTTON_A if randf() < 0.5 else JOY_BUTTON_B
		auto_ramp_until = auto_t + 0.6


func _knobs(d: int, neons: bool) -> void:
	if _pressed("esc", Input.is_key_pressed(KEY_ESCAPE)):
		exhibit.close()
		preload("res://museum_back.gd").leave(get_tree())   # (back to the museum when opened from its menu)
		return
	var changed := false
	if _pressed("z", Input.is_key_pressed(KEY_Z)): cloud.shown = maxi(1, cloud.shown - 1); changed = true
	if _pressed("x", Input.is_key_pressed(KEY_X)): cloud.shown = mini(cloud.HISTORY, cloud.shown + 1); changed = true
	if Input.is_key_pressed(KEY_C): cloud.trail = maxf(0.0, cloud.trail - 0.01); changed = true
	if Input.is_key_pressed(KEY_V): cloud.trail = minf(2.0, cloud.trail + 0.01); changed = true
	if Input.is_key_pressed(KEY_B): cloud.brightness = maxf(0.05, cloud.brightness - 0.01); changed = true
	if _pressed("y", Input.is_key_pressed(KEY_Y)): cloud.graze = 0.35 if cloud.graze < 0.01 else 0.0; changed = true
	if _pressed("j", Input.is_key_pressed(KEY_J)): cloud.trail_even = 0.7 if cloud.trail_even < 0.1 else 0.0; changed = true
	if Input.is_key_pressed(KEY_N): cloud.brightness = minf(4.0, cloud.brightness + 0.01); changed = true
	if _pressed("g", Input.is_key_pressed(KEY_G)): cloud.squash = 1.0 - cloud.squash; changed = true
	if _pressed("t", Input.is_key_pressed(KEY_T)): cloud.stretch = 1.0 if cloud.stretch > 1.0 else 16.0 / 9.0; changed = true
	if _pressed("r", Input.is_key_pressed(KEY_R)): cloud.grow_gain = 1.0 - cloud.grow_gain; changed = true
	if Input.is_key_pressed(KEY_O): cloud.layer_strength = maxf(0.0, cloud.layer_strength - 0.005); changed = true
	if Input.is_key_pressed(KEY_P): cloud.layer_strength = minf(1.0, cloud.layer_strength + 0.005); changed = true
	if _pressed("u", Input.is_key_pressed(KEY_U)): auto = not auto
	if _pressed("f", Input.is_key_pressed(KEY_F)): cloud.dome = 1.0 - cloud.dome; changed = true
	if Input.is_key_pressed(KEY_K): cloud.span = maxf(0.3, cloud.span - 0.01); changed = true
	if Input.is_key_pressed(KEY_L): cloud.span = minf(3.0, cloud.span + 0.01); changed = true
	if Input.is_key_pressed(KEY_COMMA): cloud.oval.y = maxf(0.3, cloud.oval.y - 0.005); changed = true
	if Input.is_key_pressed(KEY_PERIOD): cloud.oval.y = minf(1.5, cloud.oval.y + 0.005); changed = true
	if Input.is_key_pressed(KEY_BRACKETLEFT): cloud.push = maxf(0.0, cloud.push - 0.001); changed = true
	if Input.is_key_pressed(KEY_BRACKETRIGHT): cloud.push = minf(0.3, cloud.push + 0.001); changed = true
	if Input.is_key_pressed(KEY_MINUS): cloud.pulse_size = maxf(0.0, cloud.pulse_size - 0.004); changed = true
	if Input.is_key_pressed(KEY_EQUAL): cloud.pulse_size = minf(1.0, cloud.pulse_size + 0.004); changed = true
	if _pressed("h", Input.is_key_pressed(KEY_H)): words.visible = not words.visible
	if _pressed("1", Input.is_key_pressed(KEY_1) or (d >= 0 and not neons and Input.is_joy_button_pressed(d, JOY_BUTTON_Y))): _pose(1)
	if _pressed("2", Input.is_key_pressed(KEY_2)): _pose(2)
	if _pressed("3", Input.is_key_pressed(KEY_3)): _pose(3)
	if changed: cloud.refresh()


func _walk(d: int, delta: float, neons: bool) -> void:
	if hands_off: return
	var move := Vector2.ZERO
	var rise := 0.0
	var fast := Input.is_key_pressed(KEY_SHIFT)
	if d >= 0 and not neons:
		move = Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), Input.get_joy_axis(d, JOY_AXIS_LEFT_Y))
		if move.length() < 0.18: move = Vector2.ZERO
		var look := Vector2(Input.get_joy_axis(d, JOY_AXIS_RIGHT_X), Input.get_joy_axis(d, JOY_AXIS_RIGHT_Y))
		if look.length() >= 0.15:
			yaw -= look.x * 2.4 * delta
			pitch = clampf(pitch + look.y * 1.8 * delta * (1.0 if INVERT_LOOK else -1.0), -1.4, 1.4)
		fast = fast or Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT) > 0.5
	if Input.is_key_pressed(KEY_W): move.y -= 1
	if Input.is_key_pressed(KEY_S): move.y += 1
	if Input.is_key_pressed(KEY_A): move.x -= 1
	if Input.is_key_pressed(KEY_D): move.x += 1
	if Input.is_key_pressed(KEY_Q): rise -= 1
	if Input.is_key_pressed(KEY_E): rise += 1
	if move.length() > 1.0: move = move.normalized()
	var speed := 14.0 if fast else 4.0
	pos += Vector3(move.x, 0, move.y).rotated(Vector3.UP, yaw) * speed * delta
	eye_h = clampf(eye_h + rise * 3.0 * delta, 0.4, 60.0)


func _words() -> void:
	if not words.visible: return
	var l: Dictionary = cloud.last
	var t := "NEON AS A CLOUD   %s" % ("linked" if exhibit.connected else "waiting for neon.exe")
	if not l.is_empty():
		t += "\npreset %d   this frame: %d vertices in %d surfaces" % [l.preset, l.vertices, l.surfaces]
	t += "\nold frames drawn %d (Z / X), their strength %.2f (C / V)   brightness %.2f x exposure %.2f (B / N), of the layer sheets %.2f (O / P)   cameras %s (G)   across %s (T)   old frames %s (R)" % [
		cloud.shown - 1, cloud.trail, cloud.brightness, cloud.exposure, cloud.layer_strength, "all through the plain one" if cloud.squash > 0.5 else "their own shape",
		"stretched 16:9" if cloud.stretch > 1.0 else "as it is", "grow as the feedback" if cloud.grow_gain > 0.5 else "stay"]
	t += "\n%s (F), reaching %d degrees (K / L), up and down x%.2f (, / .)   push %.3f a frame ([ / ])   pulse %.2f, swelling x%.2f (- / =)   autopilot %s (U)" % [
		"round Neon's eye" if cloud.dome > 0.5 else "flat pictures (the box)", int(rad_to_deg(cloud.span)), cloud.oval.y, cloud.push,
		cloud.pulse, cloud.pulse_size, "on" if auto else "off"]
	t += "\n%d fps   1 / Y = Neon's eye, 2 = the side, 3 = far behind   d-pad / arrows = Neon's presets   LT held = the pad is Neon's   H = these words" % Engine.get_frames_per_second()
	words.text = t
