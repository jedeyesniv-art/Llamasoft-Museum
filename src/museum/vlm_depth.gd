# THE VLM IN DEPTH, its stand (2026-12-16, spike 2 - not a room of the museum yet): a dark floor, the native VLM
# (build\lightsynth\vlm.exe --exhibit-depth, through the exhibit link) as a stack of sheets in the air
# (vlm_stack.gd), its flat picture small on the left to compare, and a visitor who walks round and through it.
#
#   vlm_depth.bat            the VLM listens to what the PC plays: put music on.
#
# Walk: left stick / WASD, look: right stick / mouse (INVERT_LOOK, the owner's way), RT / Shift: faster,
# Q / E or LB / RB: down / up. The VLM: A / B / X = its triggers (keys J / K / L), d-pad left / right = the effect,
# up / down = the bank (the arrow keys), LT held: the sticks are the VLM's (the left one its interactor).
# The seat: Y / 1 (where the sheets line up into the flat picture); 2: from the side; 3: from behind.
# The knobs: Z / X = how much the zoom is depth, C / V = depth for each frame of age, B = the feedback's window
# cut, N = the picture's edges cut, M = black marks hide, F = flat (no depth at all), H = the words, Esc = out.
#
# Tests (after "--"): --music=<file> (the VLM listens to it, not the PC), --fx=N (N effects on from the first),
# --pose=1|2|3, --gain=G --step=S, --x=flat,noclip,all, --shot=<file.png> --shot-frame=N --quit-after=N
# --userdata=<dir>.
extends Node3D

const Exhibit := preload("res://exhibit.gd")
const VlmStack := preload("res://vlm_stack.gd")
const INVERT_LOOK := true
const PLANE_AT := Vector3(0, 3.6, 0)

var exhibit
var stack
var cam := Camera3D.new()
var lamp := OmniLight3D.new()
var words := Label.new()
var flat_view := MeshInstance3D.new()
var pos := Vector3(0, 0, 9)
var eye_h := 3.6
var yaw := 0.0
var pitch := 0.0
var flat := false
var kept_gain := 1.0
var kept_step := 0.06
var prev := {}
var frame_count := 0
var hands_off := false
var shot_file := ""
var shot_frame := -1
var quit_after := -1
var music := ""
var fx_steps := 0
var userdata := ""


func _ready() -> void:
	var tries := PackedStringArray()
	var pose := 1
	var gain := -1.0
	var step := -1.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--music="): music = a.trim_prefix("--music=")
		elif a.begins_with("--fx="): fx_steps = int(a.trim_prefix("--fx="))
		elif a.begins_with("--pose="): pose = int(a.trim_prefix("--pose="))
		elif a.begins_with("--gain="): gain = float(a.trim_prefix("--gain="))
		elif a.begins_with("--step="): step = float(a.trim_prefix("--step="))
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
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_bloom = 0.08
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(120, 240)
	floor_mesh.mesh = plane
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.16, 0.16, 0.17)
	fm.roughness = 0.35
	fm.metallic = 0.2
	floor_mesh.material_override = fm
	add_child(floor_mesh)
	# the seat's mark on the floor
	var mark := MeshInstance3D.new()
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

	lamp.position = PLANE_AT + Vector3(0, 0, 1.5)
	lamp.omni_range = 30.0
	lamp.light_energy = 0.0
	add_child(lamp)

	exhibit = Exhibit.new("vlm", 47840, userdata.path_join("vlm_depth"))
	exhibit.program = "lightsynth/vlm.exe"
	exhibit.program_args = PackedStringArray(["--exhibit-depth", "--winsize=640x480"])
	if music != "": exhibit.program_args.append("--music=" + music.replace("/", "\\"))
	exhibit.keep_states = true
	exhibit.start_process()

	stack = VlmStack.new()
	stack.position = PLANE_AT
	if gain >= 0.0: stack.depth_gain = gain
	if step >= 0.0: stack.age_step = step
	if tries.has("noclip"): stack.clip_window = false
	if tries.has("all"): stack.view_only = false
	add_child(stack)
	kept_gain = stack.depth_gain
	kept_step = stack.age_step
	if tries.has("flat"): _set_flat(true)

	# the flat picture, as vlm.exe draws it (its CRT look in it): to the left of the plane, for comparing
	var quad := QuadMesh.new()
	quad.size = Vector2(3.2, 2.4)
	flat_view.mesh = quad
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.albedo_texture = exhibit.picture
	flat_view.material_override = qm
	flat_view.position = Vector3(-7.5, 1.9, 0)
	add_child(flat_view)

	cam.fov = 70.0
	cam.near = 0.05
	cam.far = 600.0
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
		pos = Vector3(13, 0, 4.5)
		yaw = deg_to_rad(72)
	elif n == 3:    # from behind and to one side
		pos = Vector3(-9, 0, -12)
		yaw = deg_to_rad(205)
	else:           # the seat
		pos = Vector3(0, 0, stack.seat)
		yaw = 0.0
	pitch = 0.0
	eye_h = PLANE_AT.y if n == 1 else 2.4


func _set_flat(on: bool) -> void:
	flat = on
	if on:
		kept_gain = stack.depth_gain
		kept_step = stack.age_step
		stack.depth_gain = 0.0
		stack.age_step = 0.0
	else:
		stack.depth_gain = kept_gain
		stack.age_step = kept_step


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
	var key := func(k: Key) -> bool: return not hands_off and Input.is_key_pressed(k)
	var vlm_sticks := d >= 0 and Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT) > 0.5
	if d >= 0:
		for b in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_BACK, JOY_BUTTON_START, JOY_BUTTON_DPAD_UP,
				JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
			if Input.is_joy_button_pressed(d, b): buttons |= 1 << b
		if vlm_sticks:
			for a in 4: axes[a] = int(clampf(Input.get_joy_axis(d, a), -1.0, 1.0) * 32767.0)
	if key.call(KEY_J): buttons |= 1 << JOY_BUTTON_A
	if key.call(KEY_K): buttons |= 1 << JOY_BUTTON_B
	if key.call(KEY_L): buttons |= 1 << JOY_BUTTON_X
	if key.call(KEY_UP): buttons |= 1 << JOY_BUTTON_DPAD_UP
	if key.call(KEY_DOWN): buttons |= 1 << JOY_BUTTON_DPAD_DOWN
	if key.call(KEY_LEFT): buttons |= 1 << JOY_BUTTON_DPAD_LEFT
	if key.call(KEY_RIGHT): buttons |= 1 << JOY_BUTTON_DPAD_RIGHT
	if key.call(KEY_BACKSPACE): buttons |= 1 << JOY_BUTTON_BACK
	# (tests: --fx=N - the next effect N times, a press every 40 frames once the VLM is up)
	if fx_steps > 0 and exhibit.taken > 30:
		var t: int = exhibit.taken - 30
		if t / 40 < fx_steps and t % 40 < 2: buttons |= 1 << JOY_BUTTON_DPAD_RIGHT

	exhibit.poll()
	exhibit.send_tick(buttons, axes, true, maxf(60.0, DisplayServer.screen_get_refresh_rate()))
	exhibit.receive(0)
	for s in exhibit.states: stack.feed(s)
	exhibit.states.clear()
	if exhibit.lost:
		exhibit.lost = false

	if not hands_off: _knobs(d)
	_walk(d, delta, vlm_sticks)
	cam.position = pos + Vector3(0, eye_h, 0)
	cam.rotation = Vector3(pitch, yaw, 0)
	lamp.light_color = stack.light.lightened(0.15)
	lamp.light_energy = 14.0 * maxf(stack.light.r, maxf(stack.light.g, stack.light.b))
	_words()

	if shot_file != "" and frame_count == shot_frame:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot_file)
	if quit_after > 0 and frame_count >= quit_after:
		print("vlm_depth: %d slices, %s" % [stack.fed, str(stack.last)])
		exhibit.close()
		get_tree().quit()


func _knobs(d: int) -> void:
	if _pressed("esc", Input.is_key_pressed(KEY_ESCAPE)):
		exhibit.close()
		preload("res://museum_back.gd").leave(get_tree())   # (back to the museum when opened from its menu)
		return
	var changed := false
	var rate := 0.02
	if not flat:
		if Input.is_key_pressed(KEY_Z): stack.depth_gain = maxf(0.0, stack.depth_gain - rate); changed = true
		if Input.is_key_pressed(KEY_X): stack.depth_gain = minf(3.0, stack.depth_gain + rate); changed = true
		if Input.is_key_pressed(KEY_C): stack.age_step = maxf(0.0, stack.age_step - 0.002); changed = true
		if Input.is_key_pressed(KEY_V): stack.age_step = minf(1.0, stack.age_step + 0.002); changed = true
	if _pressed("b", Input.is_key_pressed(KEY_B)): stack.clip_window = not stack.clip_window; changed = true
	if _pressed("n", Input.is_key_pressed(KEY_N)): stack.view_only = not stack.view_only; changed = true
	if _pressed("m", Input.is_key_pressed(KEY_M)): stack.black_hides = 1.0 - stack.black_hides; changed = true
	if _pressed("f", Input.is_key_pressed(KEY_F)): _set_flat(not flat); changed = true
	if _pressed("h", Input.is_key_pressed(KEY_H)): words.visible = not words.visible
	if _pressed("1", Input.is_key_pressed(KEY_1) or (d >= 0 and Input.is_joy_button_pressed(d, JOY_BUTTON_Y))): _pose(1)
	if _pressed("2", Input.is_key_pressed(KEY_2)): _pose(2)
	if _pressed("3", Input.is_key_pressed(KEY_3)): _pose(3)
	if changed: stack.refresh()


func _walk(d: int, delta: float, vlm_sticks: bool) -> void:
	if hands_off: return
	var move := Vector2.ZERO
	var rise := 0.0
	var fast := Input.is_key_pressed(KEY_SHIFT)
	if d >= 0:
		if not vlm_sticks:
			move = Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), Input.get_joy_axis(d, JOY_AXIS_LEFT_Y))
			if move.length() < 0.18: move = Vector2.ZERO
			var look := Vector2(Input.get_joy_axis(d, JOY_AXIS_RIGHT_X), Input.get_joy_axis(d, JOY_AXIS_RIGHT_Y))
			if look.length() >= 0.15:
				yaw -= look.x * 2.4 * delta
				pitch = clampf(pitch + look.y * 1.8 * delta * (1.0 if INVERT_LOOK else -1.0), -1.4, 1.4)
		if Input.is_joy_button_pressed(d, JOY_BUTTON_LEFT_SHOULDER): rise -= 1
		if Input.is_joy_button_pressed(d, JOY_BUTTON_RIGHT_SHOULDER): rise += 1
		fast = fast or Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT) > 0.5
	if Input.is_key_pressed(KEY_W): move.y -= 1
	if Input.is_key_pressed(KEY_S): move.y += 1
	if Input.is_key_pressed(KEY_A): move.x -= 1
	if Input.is_key_pressed(KEY_D): move.x += 1
	if Input.is_key_pressed(KEY_Q): rise -= 1
	if Input.is_key_pressed(KEY_E): rise += 1
	if move.length() > 1.0: move = move.normalized()
	var speed := 9.0 if fast else 4.0
	pos += Vector3(move.x, 0, move.y).rotated(Vector3.UP, yaw) * speed * delta
	eye_h = clampf(eye_h + rise * 3.0 * delta, 0.4, 30.0)


func _words() -> void:
	if not words.visible: return
	var l: Dictionary = stack.last
	var t := "THE VLM IN DEPTH   %s" % ("linked" if exhibit.connected else "waiting for vlm.exe")
	if not l.is_empty():
		t += "\neffect %d-%d   this frame's feedback: zoom x%.3f, turn %.1f deg, dimmer by %d%s   marks %d pixels" % [
			l.bank, l.effect, l.scale, l.turn, -l.shade, "  (cleared: no feedback)" if l.flags & 2 else "", l.marks]
	t += "\nzoom as depth %.2f (Z / X)   depth per frame of age %.3f m (C / V)   window cut %s (B)   edges cut %s (N)   black hides %s (M)%s" % [
		stack.depth_gain, stack.age_step, "on" if stack.clip_window else "off", "on" if stack.view_only else "off",
		"on" if stack.black_hides > 0.5 else "off", "   FLAT (F)" if flat else ""]
	t += "\n%d fps   1 / Y = the seat, 2 = the side, 3 = behind   d-pad / arrows = effect, bank   A B X / J K L = triggers   H = these words" % Engine.get_frames_per_second()
	words.text = t
