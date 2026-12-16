# THE iPAD'S STAND (the museum's spike 4, 2026-12-16): "literally just an iPad on a table" - the Minotaur Project's
# iPad (ipad.gd: the old launcher's home screen, the nine games on OUR touchHLE, its sound from the device), which
# the visitor PICKS UP, plays in the hands, CARRIES about, PUTS DOWN again or PUTS AWAY to bring out later. Beside
# it a small display with the QR code of the phone page (phone as touchscreen).
#   ipad.bat [game id]      (a game id starts that game at once, in the hands)
# The pad:
#   walking       left stick = walk, right stick = look; at the iPad on its table  A = pick it up
#   in the hands  home screen: stick / d-pad = pick, A = start, B = lower it
#                 in a game: the pad is the game's, but  X = HOME  and  the left stick's click = lower it (the game
#                 goes on: the hall's way of putting a pad down)
#   lowered       (carried at the side, walking)  A = raise it, B = put it away, Y = put it down on a table in view
#   put away      Y = bring it out
# Keys: W A S D / mouse = walk / look, E = A, F = B, R = Y, X = X, Q = the left stick's click, arrows = d-pad,
# H = the words, Esc = out.
# Tests: -- --game=<id> --shot=F.png --shot-frame=N --quit-after=N --userdata=DIR
#   --do=FRAME:ACTION,...   pickup raise lower pocket takeout putdown home startN (N = 0..8)
#                           at/X/Z/YAW/PITCH (the visitor, degrees)   pressN (pad button N held 30 frames)
#                           shot/NAME (a picture into --shot-dir=DIR)
#   --record-sound=F.wav    what the visitor hears
extends Node3D

const Ipad := preload("res://ipad.gd")
const Qr := preload("res://qr.gd")
const INVERT_LOOK := true           # the pad's look up / down (owner 2026-12-15: "I play invert")
const EYE := 1.6
const TABLE_AT := Vector3(0, 0, -1.6)
const TABLE_SIZE := Vector3(1.2, 0.74, 0.65)
enum Where { TABLE, RAISED, LOWERED, POCKET }

var ipad
var cam := Camera3D.new()
var words := Label.new()
var prompt := Label.new()
var hold := Node3D.new()            # where the iPad is
var where := Where.TABLE
var was_where := Where.TABLE
var let_go := false                 # raised just now: the pad is the iPad's once the buttons that raised it are let go
var rest := Transform3D()           # where it lies when put down
var pos := Vector3(0, 0, 0.2)
var yaw := 0.0
var pitch := deg_to_rad(-12.0)
var dist := 0.34
var qr_screen := MeshInstance3D.new()
var qr_words := Label3D.new()
var qr_for := ""
var prev := {}
var frame_count := 0
var hands_off := false
var shot_file := ""
var shot_frame := -1
var shot_dir := ""
var record_file := ""               # a test: what the visitor hears, as a .wav
var recorder: AudioEffectRecord
var quit_after := -1
var userdata := ""
var root := ""
var script_at: Array = []           # [frame, action]
var test_press := -1
var test_press_until := 0
var seen_games := {}
var sound_peak := -200.0


func _ready() -> void:
	var first := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--game="): first = a.trim_prefix("--game=")
		elif a.begins_with("--shot="): shot_file = a.trim_prefix("--shot=")
		elif a.begins_with("--shot-dir="): shot_dir = a.trim_prefix("--shot-dir=")
		elif a.begins_with("--shot-frame="): shot_frame = int(a.trim_prefix("--shot-frame="))
		elif a.begins_with("--quit-after="): quit_after = int(a.trim_prefix("--quit-after="))
		elif a.begins_with("--userdata="): userdata = a.trim_prefix("--userdata=")
		elif a.begins_with("--record-sound="): record_file = a.trim_prefix("--record-sound=")
		elif a.begins_with("--do="):
			for part in a.trim_prefix("--do=").split(",", false):
				var fa := part.split(":")
				if fa.size() == 2: script_at.append([int(fa[0]), fa[1]])
		elif a.begins_with("mino_"): first = a
	hands_off = quit_after > 0 or shot_file != ""
	root = ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
	if userdata == "": userdata = root.path_join("userdata/museum")

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.02, 0.03)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.62, 0.7)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.25
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var lamp := OmniLight3D.new()
	lamp.position = TABLE_AT + Vector3(0.4, 2.1, 0.7)
	lamp.omni_range = 6.0
	lamp.light_energy = 1.5
	add_child(lamp)

	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(14, 14)
	floor_mesh.mesh = plane
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.13, 0.13, 0.14)
	fm.roughness = 0.6
	floor_mesh.material_override = fm
	add_child(floor_mesh)
	var table := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = TABLE_SIZE
	table.mesh = box
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color(0.36, 0.26, 0.18)
	tm.roughness = 0.7
	table.material_override = tm
	table.position = TABLE_AT + Vector3(0, TABLE_SIZE.y * 0.5, 0)
	add_child(table)

	cam.fov = 60.0
	cam.near = 0.02
	cam.far = 50.0
	add_child(cam)
	cam.make_current()
	var fill := OmniLight3D.new()       # (the visitor's own light: the iPad's white front is white in the hands)
	fill.omni_range = 1.5
	fill.light_energy = 0.25
	fill.position = Vector3(0, 0.1, 0.05)
	cam.add_child(fill)
	var ears := AudioListener3D.new()
	cam.add_child(ears)
	ears.make_current()

	add_child(hold)
	ipad = Ipad.new()
	hold.add_child(ipad)
	ipad.setup(root, userdata)
	rest = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), TABLE_AT + Vector3(0, TABLE_SIZE.y + Ipad.THICK * 0.5, 0.08))
	hold.global_transform = rest
	_qr_display()

	var layer := CanvasLayer.new()
	add_child(layer)
	words.position = Vector2(24, 20)
	words.add_theme_font_size_override("font_size", 20)
	words.add_theme_color_override("font_color", Color(0.8, 0.85, 0.9))
	layer.add_child(words)
	prompt.add_theme_font_size_override("font_size", 30)
	prompt.add_theme_color_override("font_color", Color(1, 1, 1))
	prompt.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	prompt.add_theme_constant_override("outline_size", 8)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.anchor_left = 0.0
	prompt.anchor_right = 1.0
	prompt.anchor_top = 1.0
	prompt.anchor_bottom = 1.0
	prompt.offset_top = -90.0
	prompt.offset_bottom = -50.0
	layer.add_child(prompt)
	if record_file != "":
		recorder = AudioEffectRecord.new()
		AudioServer.add_bus_effect(0, recorder)
		recorder.set_recording_active(true)
	if not hands_off: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_place_cam()
	if first != "":
		for i in Ipad.GAMES.size():
			if Ipad.GAMES[i][0] == first:
				where = Where.RAISED
				ipad.start(i)


# The phone page's QR code: a small display standing on the table.
func _qr_display() -> void:
	var stand := Node3D.new()
	stand.position = TABLE_AT + Vector3(0.36, TABLE_SIZE.y, -0.12)
	stand.rotation = Vector3(deg_to_rad(-12), deg_to_rad(-14), 0)
	add_child(stand)
	var frame := MeshInstance3D.new()
	var fb := BoxMesh.new()
	fb.size = Vector3(0.2, 0.25, 0.012)
	frame.mesh = fb
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.03, 0.03, 0.035)
	fmat.roughness = 0.4
	frame.material_override = fmat
	frame.position = Vector3(0, 0.125, 0)
	stand.add_child(frame)
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.16)
	qr_screen.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.albedo_color = Color(0.05, 0.05, 0.06)
	qr_screen.material_override = m
	qr_screen.position = Vector3(0, 0.15, 0.0065)
	stand.add_child(qr_screen)
	qr_words.font_size = 36
	qr_words.pixel_size = 0.0003
	qr_words.shaded = false
	qr_words.modulate = Color(0.85, 0.9, 1.0)
	qr_words.position = Vector3(0, 0.038, 0.0068)
	qr_words.text = "PHONE AS TOUCHSCREEN\nstart a game: its code comes here"
	stand.add_child(qr_words)


func _show_qr(url: String) -> void:
	if url == qr_for: return
	qr_for = url
	var img: Image = Qr.image(url)
	if img == null: return
	var m := qr_screen.material_override as StandardMaterial3D
	m.albedo_color = Color.WHITE
	m.albedo_texture = ImageTexture.create_from_image(img)
	qr_words.text = "PHONE AS TOUCHSCREEN\n" + url


func _pressed(name: String, now: bool) -> bool:
	var was: bool = prev.get(name, false)
	prev[name] = now
	return now and not was


func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and where != Where.RAISED:
		yaw -= e.relative.x * 0.0022
		pitch = clampf(pitch - e.relative.y * 0.0022, -1.4, 1.4)


func _place_cam() -> void:
	cam.position = pos + Vector3(0, EYE, 0)
	cam.rotation = Vector3(pitch, yaw, 0)


# Where the visitor's look meets the table's top (a place to put the iPad down), or nothing.
func _table_spot() -> Variant:
	var from := cam.global_position
	var dir := -cam.global_transform.basis.z
	if dir.y > -0.05: return null
	var t := (TABLE_SIZE.y - from.y) / dir.y
	var hit := from + dir * t
	if t > 2.2: return null
	var half := Vector2(TABLE_SIZE.x, TABLE_SIZE.z) * 0.5 - Vector2(0.11, 0.13)
	var local := Vector2(hit.x - TABLE_AT.x, hit.z - TABLE_AT.z)
	if absf(local.x) > half.x + 0.2 or absf(local.y) > half.y + 0.2: return null
	local = Vector2(clampf(local.x, -half.x, half.x), clampf(local.y, -half.y, half.y))
	return Vector3(TABLE_AT.x + local.x, TABLE_SIZE.y + Ipad.THICK * 0.5, TABLE_AT.z + local.y)


# The iPad lying in reach and in view.
func _can_pick_up() -> bool:
	var to := hold.global_position - cam.global_position
	return to.length() < 1.7 and (-cam.global_transform.basis.z).angle_to(to) < deg_to_rad(28.0)


func _act(action: String) -> void:
	match action:
		"pickup", "raise", "takeout": where = Where.RAISED
		"lower": where = Where.LOWERED
		"pocket": where = Where.POCKET
		"putdown":
			var spot = _table_spot()
			if spot != null:
				rest = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -PI * 0.5), spot)
				where = Where.TABLE
		"home": ipad.home()
		_:
			if action.begins_with("start"): ipad.start(int(action.trim_prefix("start")))
			elif action.begins_with("press"):
				test_press = int(action.trim_prefix("press"))
				test_press_until = frame_count + 30
			elif action.begins_with("shot/"):
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(shot_dir.path_join(action.trim_prefix("shot/") + ".png"))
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
	if not hands_off:
		if Input.is_key_pressed(KEY_E): buttons |= 1 << 0
		if Input.is_key_pressed(KEY_F): buttons |= 1 << 1
		if Input.is_key_pressed(KEY_X): buttons |= 1 << 2
		if Input.is_key_pressed(KEY_R): buttons |= 1 << 3
		if Input.is_key_pressed(KEY_Q): buttons |= 1 << 7
		if Input.is_key_pressed(KEY_UP): buttons |= 1 << 11
		if Input.is_key_pressed(KEY_DOWN): buttons |= 1 << 12
		if Input.is_key_pressed(KEY_LEFT): buttons |= 1 << 13
		if Input.is_key_pressed(KEY_RIGHT): buttons |= 1 << 14
		if _pressed("esc", Input.is_key_pressed(KEY_ESCAPE)):
			ipad.close()
			preload("res://museum_back.gd").leave(get_tree())   # (back to the museum when opened from its menu)
			return
		if _pressed("h", Input.is_key_pressed(KEY_H)): words.visible = not words.visible
	if test_press >= 0 and frame_count < test_press_until: buttons |= 1 << test_press
	var a_now := _pressed("a", buttons & 1 != 0)
	var b_now := _pressed("b", buttons & 2 != 0)
	var y_now := _pressed("y", buttons & 8 != 0)
	var l3_now := _pressed("l3", buttons & (1 << 7) != 0)

	# The visitor: walking whenever the iPad is not up before the eyes.
	var raised := where == Where.RAISED
	if not raised:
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
		var step := Basis(Vector3.UP, yaw) * Vector3(walk.x, 0, walk.y) * 2.2 * delta
		var next := pos + step
		# (not through the table)
		var half := Vector2(TABLE_SIZE.x, TABLE_SIZE.z) * 0.5 + Vector2(0.28, 0.28)
		if absf(next.x - TABLE_AT.x) < half.x and absf(next.z - TABLE_AT.z) < half.y: next = pos
		pos = Vector3(clampf(next.x, -6.5, 6.5), 0, clampf(next.z, -6.5, 6.5))
	_place_cam()

	# What the buttons mean here.
	var say := ""
	match where:
		Where.TABLE:
			if _can_pick_up():
				say = "A  pick up the iPad"
				if a_now: where = Where.RAISED
		Where.RAISED:
			if ipad.playing():
				say = "X  Home        L3  lower the iPad"
				if l3_now: where = Where.LOWERED
			else:
				say = "A  start        B  lower the iPad"
				if b_now or l3_now: where = Where.LOWERED
		Where.LOWERED:
			var spot = _table_spot()
			say = "A  raise the iPad        B  put it away" + ("        Y  put it down" if spot != null else "")
			if a_now: where = Where.RAISED
			elif b_now: where = Where.POCKET
			elif y_now and spot != null: _act("putdown")
		Where.POCKET:
			say = "Y  bring out the iPad"
			if y_now: where = Where.RAISED
	prompt.text = say

	# The iPad: before the eyes (tipped back a little), carried low at the side, in the pocket, or lying where it
	# was put - it goes from one to the next.
	var eye := cam.global_transform
	var target := rest
	match where:
		Where.RAISED: target = eye * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-8)), Vector3(0, -0.015, -dist))
		Where.LOWERED: target = eye * Transform3D(Basis(Vector3.UP, deg_to_rad(-16)) * Basis(Vector3.RIGHT, deg_to_rad(-58)), Vector3(0.21, -0.27, -0.46))
		Where.POCKET: target = eye * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-80)), Vector3(0.3, -0.75, -0.25))
	var k := 1.0 - exp(-10.0 * delta)
	var t := hold.global_transform.interpolate_with(target, k)
	hold.global_transform = Transform3D(t.basis.orthonormalized(), t.origin)
	hold.visible = where != Where.POCKET or hold.global_position.distance_to(target.origin) > 0.05
	ipad.volume = 0.25 if where == Where.POCKET else 1.0
	if where != was_where:
		was_where = where
		let_go = true
	if buttons == 0: let_go = false
	var its := where == Where.RAISED and not let_go
	ipad.step(delta, buttons if its else 0, axes if its else [0, 0, 0, 0, 0, 0], where == Where.RAISED)
	if ipad.touch_url != "": _show_qr(ipad.touch_url)
	if ipad.playing():
		seen_games[ipad.title()] = ipad.pictures
		sound_peak = maxf(sound_peak, AudioServer.get_bus_peak_volume_left_db(0, 0))

	if words.visible:
		var ex = ipad.exhibit
		words.text = "THE iPAD   %s   %s   %d fps\nwalk: left stick / WASD   look: right stick / mouse   E = A   F = B   R = Y   X = X (Home)   Q = L3   arrows = d-pad   H = these words   Esc = out" % [
			ipad.title(), "" if ex == null else ("picture %d x %d" % [ex.pic_w, ex.pic_h] if ex.connected else "waiting for touchHLE"),
			Engine.get_frames_per_second()]

	if shot_file != "" and frame_count == shot_frame:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot_file)
	if quit_after > 0 and frame_count >= quit_after:
		print("ipad_stand: games %s, now %s, touch page '%s', sound peak %.1f dB (ran dry %d times), %d fps" % [seen_games,
				ipad.title(), ipad.touch_url, sound_peak, ipad.sound_dry, Engine.get_frames_per_second()])
		if recorder != null:
			recorder.set_recording_active(false)
			recorder.get_recording().save_to_wav(record_file)
		ipad.close()
		get_tree().quit()
