# A VR GAME IN THE ROOM (the museum's spike 5, 2026-12-16): Goat Up VR (Minotaur Arcade Volume 1, the owner's Steam
# copy) playing INSIDE the museum. The museum is the game's headset: OUR openvr_api.dll beside the museum's copy of
# the game (src/vrexhibit; run from its Steam folder: steam_games.gd) tells it the head is where the visitor's eye is,
# seen from the exhibit's spot, with this camera's own field of view - so the eye picture it draws is its world as
# seen from where the visitor stands. That picture is shown inside the exhibit's VOLUME (a proxy shape, drawn by
# place on the screen): a piece of the game's space standing in the room, right from every side as you walk round.
#   vr.bat
# Pad: left stick = walk, right stick = look; A = play (the pad is the game's; L3 = walk again).
# Keys: W A S D / mouse = walk / look, E = play / walk, B = the game's black is see-through / solid,
#   G = the game over everything in the room (the floor too) / hidden by what is nearer, V = the volume's shape shown, P = the eye's picture as a flat panel too, [ ] = the game's size in the room,
#   I K J L U O = the game's place (forward back left right up down), R = those back, H = the words, Esc = out.
# Tests: -- --shot-dir=DIR --quit-after=N --userdata=DIR --do=FRAME:ACTION,...
#   at/X/Z/YAW/PITCH   off/X/Y/Z (the game's place)   pressN   holdN (until the next hold)   play   walk   shot/NAME   key/NAME (b v p g)
extends Node3D
const Paths := preload("res://paths.gd")
const Starter := preload("res://starter.gd")   # (the museum's programs started by it)

const Exhibit := preload("res://exhibit.gd")
const INVERT_LOOK := true
const EYE := 1.6
const PORT := 47905                 # (47984-48010 are Sunshine's)
const EYE_WIDTH := 1920             # the eye picture's width (its height: the window's shape)
const SPOT := Vector3(0, 0, -4.0)   # where the game's space stands in the room (its floor's middle)
const VOLUME := Vector3(60.0, 60.0, 60.0)   # the game's space shown: all round the spot, above and BELOW the floor
# THE GAME OVER THE ROOM (owner 2026-12-16): the game's picture always wins over the museum's own things - the floor
# too - so the tower's lower levels (where the player's goat is) are seen going down through the floor. No cutout
# to the tower's shape: the whole of the game's space, its stars everywhere.

const PORTAL := "shader_type spatial;\nrender_mode unshaded, cull_front, blend_mix, depth_test_disabled, depth_draw_never;\nuniform sampler2D eye : source_color, filter_linear;\nuniform float see_through = 0.0;\nuniform float lit = 0.0;\nvoid fragment() {\n\tvec3 c = texture(eye, SCREEN_UV).rgb * lit;\n\tALBEDO = c;\n\tALPHA = mix(1.0, clamp(max(c.r, max(c.g, c.b)) * 6.0, 0.0, 1.0), see_through);\n}\n"

var exhibit
var cam := Camera3D.new()
var words := Label.new()
var prompt := Label.new()
var volume := MeshInstance3D.new()
var portal := ShaderMaterial.new()
var outline := MeshInstance3D.new()
var panel := TextureRect.new()
var pos := Vector3(0, 0, 2.0)
var yaw := 0.0
var pitch := 0.0
var playing := false
var see_through := true
var game_scale := 1.0               # game metres to a room metre
var game_offset := Vector3.ZERO     # the game's origin from SPOT, room metres
var over_all := true                # the game's picture over everything of the room's (the floor too)
var portal_behind := ShaderMaterial.new()
var eye_size := Vector2i(1920, 1080)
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
var started := false
var note := ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot-dir="): shot_dir = a.trim_prefix("--shot-dir=")
		elif a.begins_with("--quit-after="): quit_after = int(a.trim_prefix("--quit-after="))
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
	lamp.position = Vector3(2.5, 3.5, 2.0)
	lamp.omni_range = 12.0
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
	for i in 4:   # four posts round the exhibit's spot: the room's own things, to judge the game's place against
		var post := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.06
		pm.bottom_radius = 0.06
		pm.height = 1.0
		post.mesh = pm
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = Color(0.7, 0.6, 0.3)
		post.material_override = pmat
		var a := PI * 0.25 + i * PI * 0.5
		post.position = SPOT + Vector3(cos(a), 0, sin(a)) * 3.2 + Vector3(0, 0.5, 0)
		add_child(post)

	cam.fov = 60.0
	cam.near = 0.05
	cam.far = 100.0
	add_child(cam)
	cam.make_current()

	# The link, and the game: the museum's copy, started in its own folder with the museum in its environment.
	var size := get_viewport().get_visible_rect().size
	eye_size = Vector2i(EYE_WIDTH, int(round(EYE_WIDTH * size.y / size.x / 2.0)) * 2)
	exhibit = Exhibit.new("goatup_vr", PORT, userdata)
	var SteamGames := load("res://steam_games.gd")   # (its Steam folder, our stand-in beside it - no copies)
	var steam: String = SteamGames.dir_of("gr2018")
	var dir := steam.replace("/", "\\")
	if steam != "" and FileAccess.file_exists(dir.path_join("MinotaurArcade.exe")) and SteamGames.ready_game("gr2018", steam, root) == "":
		var genv: Dictionary = SteamGames.env("gr2018", root, userdata)
		for k in genv: Starter.setenv(k, genv[k])
		SteamGames.museum_choice(steam, userdata)   # (left as the museum's: the stand's a test - restored by the museum's next start)
		Starter.setenv("BLC_VR_EXHIBIT", str(PORT))
		Starter.setenv("BLC_VR_VIEW", "%d,%d,%.3f" % [eye_size.x, eye_size.y, cam.fov])
		Starter.setenv("BLC_VR_LOG", userdata.path_join("vrexhibit.log").replace("/", "\\"))
		Starter.setenv("BLC_VR_HIDE", "1")
		Starter.spawn("cmd.exe", PackedStringArray(["/c", "start", "The museum", "/d", dir, dir.path_join("MinotaurArcade.exe")]))
		started = true
	else:
		note = "Minotaur Arcade Volume 1 isn't installed (Steam), or build.bat hasn't made the stand-in"

	# The volume the game's space is seen in.
	var box := BoxMesh.new()
	box.size = VOLUME
	volume.mesh = box
	var sh := Shader.new()
	sh.code = PORTAL
	portal.shader = sh
	volume.material_override = portal
	portal.render_priority = 100
	var behind := Shader.new()          # (the other way, key G: the room's things hide the game where they are nearer)
	behind.code = PORTAL.replace(", depth_test_disabled, depth_draw_never", "")
	portal_behind.shader = behind
	volume.position = SPOT
	add_child(volume)
	outline.mesh = box
	var om := StandardMaterial3D.new()
	om.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	om.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	om.albedo_color = Color(0.3, 0.8, 1.0, 0.08)
	om.cull_mode = BaseMaterial3D.CULL_DISABLED
	outline.material_override = om
	outline.position = volume.position
	outline.visible = false
	add_child(outline)

	var layer := CanvasLayer.new()
	add_child(layer)
	panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	panel.stretch_mode = TextureRect.STRETCH_SCALE
	panel.size = size * 0.25
	panel.position = Vector2(size.x * 0.74, size.y * 0.02)
	panel.visible = false
	layer.add_child(panel)
	words.position = Vector2(24, 20)
	words.add_theme_font_size_override("font_size", 20)
	words.add_theme_color_override("font_color", Color(0.8, 0.85, 0.9))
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


func _pressed(name: String, now: bool) -> bool:
	var was: bool = prev.get(name, false)
	prev[name] = now
	return now and not was


func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not playing:
		yaw -= e.relative.x * 0.0022
		pitch = clampf(pitch - e.relative.y * 0.0022, -1.4, 1.4)


func _act(action: String) -> void:
	if action == "play": playing = true
	elif action == "walk": playing = false
	elif action.begins_with("press"):
		test_press = int(action.trim_prefix("press"))
		test_press_until = frame_count + 20
	elif action.begins_with("hold"): test_hold = int(action.trim_prefix("hold"))
	elif action.begins_with("key/"): _key(action.trim_prefix("key/"))
	elif action.begins_with("shot/"):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot_dir.path_join(action.trim_prefix("shot/") + ".png"))
	elif action.begins_with("off/"):
		var o := action.split("/")
		game_offset = Vector3(float(o[1]), float(o[2]), float(o[3]))
	elif action.begins_with("at/"):
		var p := action.split("/")
		pos = Vector3(float(p[1]), 0, float(p[2]))
		yaw = deg_to_rad(float(p[3]))
		pitch = deg_to_rad(float(p[4]))


func _key(k: String) -> void:
	match k:
		"b": see_through = not see_through
		"v": outline.visible = not outline.visible
		"g":
			over_all = not over_all
			volume.material_override = portal if over_all else portal_behind
		"p": panel.visible = not panel.visible


func _process(delta: float) -> void:
	frame_count += 1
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
	if not hands_off:
		if _pressed("esc", Input.is_key_pressed(KEY_ESCAPE)):
			exhibit.close()
			preload("res://museum_back.gd").leave(get_tree())   # (back to the museum when opened from its menu)
			return
		if _pressed("h", Input.is_key_pressed(KEY_H)): words.visible = not words.visible
		for k in ["b", "v", "p", "g"]:
			if _pressed(k, Input.is_key_pressed(OS.find_keycode_from_string(k))): _key(k)
		if _pressed("e", Input.is_key_pressed(KEY_E)): playing = not playing
		if Input.is_key_pressed(KEY_BRACKETLEFT): game_scale = maxf(0.05, game_scale * (1.0 - delta))
		if Input.is_key_pressed(KEY_BRACKETRIGHT): game_scale = minf(20.0, game_scale * (1.0 + delta))
		var nudge := Vector3(float(Input.is_key_pressed(KEY_L)) - float(Input.is_key_pressed(KEY_J)),
				float(Input.is_key_pressed(KEY_U)) - float(Input.is_key_pressed(KEY_O)),
				float(Input.is_key_pressed(KEY_K)) - float(Input.is_key_pressed(KEY_I)))
		game_offset += nudge * delta * 1.5
		if Input.is_key_pressed(KEY_R):
			game_offset = Vector3.ZERO
			game_scale = 1.0
	if not playing:
		if _pressed("a", buttons & 1 != 0): playing = true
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
	elif _pressed("l3", buttons & (1 << 7) != 0):
		playing = false
	cam.position = pos + Vector3(0, EYE, 0)
	cam.rotation = Vector3(pitch, yaw, 0)
	prompt.text = "L3  walk" if playing else "A  play"

	# The head the game tracks: the visitor's eye, in the game's space (its origin at SPOT + game_offset on the
	# room's floor, game_scale of its metres to one of the room's).
	var game_space := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE / game_scale), SPOT + game_offset)
	var head := game_space.affine_inverse() * cam.global_transform
	var b := head.basis.orthonormalized()
	view_seq += 1
	view.encode_u32(0, 0x57454956)   # "VIEW"
	view.encode_u32(4, view_seq)
	var rows := [b.x.x, b.y.x, b.z.x, head.origin.x, b.x.y, b.y.y, b.z.y, head.origin.y, b.x.z, b.y.z, b.z.z, head.origin.z]
	for i in 12: view.encode_float(8 + i * 4, rows[i])
	exhibit.poll()
	if exhibit.connected:
		exhibit.send_tick(buttons & ~(1 << 7), axes, playing, maxf(60.0, DisplayServer.screen_get_refresh_rate()))
		exhibit.tcp.put_data(view)
		exhibit.receive(0)
	if exhibit.lost:
		exhibit.lost = false
		exhibit.sleep()
		note = "the game has gone"
	for m in [portal, portal_behind]:
		m.set_shader_parameter("see_through", 1.0 if see_through else 0.0)
		if exhibit.taken > 0:
			m.set_shader_parameter("eye", exhibit.picture)
			m.set_shader_parameter("lit", 1.0)
	if exhibit.taken > 0:
		portal.set_shader_parameter("eye", exhibit.picture)
		portal.set_shader_parameter("lit", 1.0)
		panel.texture = exhibit.picture
	portal.set_shader_parameter("see_through", 1.0 if see_through else 0.0)

	if words.visible:
		words.text = "A VR GAME IN THE ROOM   Goat Up VR (Minotaur Arcade)   %s   %d fps\nthe game's size x%.2f, place %.2f %.2f %.2f   %s\nE = play / walk   B = black see-through   G = over the room / behind it   V = the volume   P = the eye's picture   [ ] = size   I K J L U O = place   R = back   H = these words   Esc = out" % [
			note if note != "" else (("eye %d x %d, %d pictures" % [exhibit.pic_w, exhibit.pic_h, exhibit.taken]) if exhibit.connected else "waiting for the game"),
			Engine.get_frames_per_second(), game_scale, game_offset.x, game_offset.y, game_offset.z,
			"PLAYING" if playing else "walking"]
	if quit_after > 0 and frame_count >= quit_after:
		print("vr_stand: %d pictures, eye %d x %d, %s, %d fps" % [exhibit.taken, exhibit.pic_w, exhibit.pic_h,
				"linked" if exhibit.connected else "not linked", Engine.get_frames_per_second()])
		exhibit.close()
		get_tree().quit()
