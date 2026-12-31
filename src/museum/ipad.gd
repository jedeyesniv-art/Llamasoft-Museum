# THE iPAD (the museum's spike 4, 2026-12-16): the Minotaur Project's iPad, as a thing in the museum. Its face is
# the Minotaur Project Remastered launcher's iPad (res/minotaur/ipad_face.png, tools/minotaur/make_ipad_face.py):
# iOS 4's home screen with the nine games' icons. The stick picks an icon, A starts it: the game is OUR touchHLE
# (--exhibit=PORT, third_party/patches/touchhle: src/exhibit.rs), its picture laid on the glass - inside the
# screen's own rectangle, turned with the device for a landscape game - and its SOUND played from the device (a
# speaker at the iPad: touchHLE renders its sound into memory and sends it with the pictures). X = HOME: the game
# closes, the home screen is back. The phone page ("phone as touchscreen", touchHLE --touch-remote) is on for every
# game: its address comes with the pictures (touch_url) for a QR code beside the device.
# Whoever holds it calls step() each frame with the pad (SDL's button bits, six axes) and whether it is in the hands.
extends Node3D
const Paths := preload("res://paths.gd")
const Look := preload("res://look.gd")   # (its glb(): THE PACKED TEXTURES)

const Exhibit := preload("res://exhibit.gd")
# Each game's options: the launcher's (src/minotaur/minotaur.cpp), without what dresses the window round the
# picture (bezels, bars, glows) - the model is the device. In the home screen's order (three across).
const COMMON := "--alloc-padding=16 --device-family=ipad --dpi-aware --sharp-scaling --plain-bars --touch-remote"
const GAMES := [
	["mino_rescue", "Minotaur Rescue", "minotaurrescue.ipa", "--fake-classes=OF --audio-resampler=bsinc24 --rescue-pad --rescue-turn-fix --disable-analog-stick-tilt-controls --rescue-direct-stick --rescue-keep-speed --rescue-turn-speed=1.75"],
	["mino_gridrunner", "Gridrunner", "gridrunner.ipa", "--disable-analog-stick-tilt-controls --stick-to-icade --icade-analog=0.12,1.782 --mouse-to-swipe=1 --swipe-origin=384,620 --button-to-touch=A,384,800 --button-to-touch=B,384,432 --button-to-touch=DPadLeft,58,432 --button-to-touch=DPadRight,710,432 --button-to-touch=Start,384,307 --button-to-rotate=RightShoulder --rotate-three-ways --upright-landscape-right --exit-button=Back --landscape-button-to-touch=Start,512,285 --nearest-present --nearest-textures --smooth-render-textures --quit-button=B --speed-adjust --deadzone=0.18"],
	["mino_minotron", "Minotron: 2112", "minotron2112.ipa", "--fake-classes=OF --audio-resampler=bsinc24 --minotron-pad --disable-analog-stick-tilt-controls --speed-adjust"],
	["mino_deflex", "Deflex", "deflex.ipa", "--deflex-pad --disable-analog-stick-tilt-controls --fake-classes=OF"],
	["mino_goatup", "GoatUp", "goatup.ipa", "--fake-classes=OF --goat-pad --deadzone=0.12 --left-stick-tilt=20"],
	["mino_minos", "Caverns of Minos", "cavernsofminos.ipa", "--stick-to-icade --minos-pad --right-stick-tilt --fake-classes=OF --deadzone=0.18"],
	["mino_fiveaday", "Five A Day", "fiveaday.ipa", "--stick-to-icade --button-to-touch=A,384,512 --button-to-touch=Start,384,150 --exit-button=Back --fake-classes=OF --quit-button=B --deadzone=0.18"],
	["mino_superoxwars", "Super Ox Wars", "superoxwars.ipa", "--stick-to-icade --icade-analog=0.18,1.2 --button-to-touch=A,384,748 --button-to-touch=Start,384,135 --exit-button=Back --audio-resampler=bsinc24 --quit-button=B --speed-adjust --deadzone=0.18"],
	["mino_goatup2", "GoatUp 2", "goatup2.ipa", "--audio-resampler=bsinc24 --goat2-pad --trim-edges=2 --deadzone=0.12 --left-stick-tilt=20"],
]
# (Gridrunner's middle touch is B here, not Y as in the launcher: Y puts the iPad away - room7.gd, inventory.gd)
# The device: an iPad 2 is 0.186 x 0.241 m. The model (Museum\models\ipad_2.glb: 0.159 x 0.241 x 0.009 m, standing
# on y = 0) is too narrow: widened by WIDER it is right, and the face's picture (1540 x 2000) fits it.
const BODY := Vector2(0.186, 0.241)
const THICK := 0.009
const WIDER := 1.17
# The face's picture (make_launcher_assets.py): the screen is 768 x 1024 points of 1.6 pixels at 154, 176; the
# icons 150 points across, their middles at GRID_X / GRID_Y points.
const FACE_PX := Vector2(1540, 2000)
const SCREEN_PX := Rect2(154, 176, 1228.8, 1638.4)
const POINT := 1.6
const GRID_X := [128.0, 384.0, 640.0]
const GRID_Y := [175.0, 435.0, 695.0]
const ICON := 150.0
# SDL's pad buttons (the link's bits)
const PAD_A := 1 << 0
const PAD_X := 1 << 2
const PAD_UP := 1 << 11
const PAD_DOWN := 1 << 12
const PAD_LEFT := 1 << 13
const PAD_RIGHT := 1 << 14
const KEPT := PAD_X | 1 << 3 | 1 << 7   # not the game's: X = Home, Y = put away (the inventory), the left stick's click = put down
const FIRST_PORT := 47860
const PORTS := 12                     # (47860-47871: 47875 on is the Tempest Zone's - main.gd SCREEN_PORT + 45; 16 reached it)

var root := ""
var userdata := ""
var exhibit = null                  # the game running (null: the home screen)
var game := -1
var sel := 0
var touch_url := ""                 # the phone page's address, once a game has said it
var volume := 1.0                   # 0..1 (in a pocket: lower)
var landscape := false
var pictures := 0                   # (taken from the game running)
var launches := 0

var body := Node3D.new()            # turned for a landscape game
var face := MeshInstance3D.new()
var home_quad := MeshInstance3D.new()
var game_quad := MeshInstance3D.new()
var game_mat := ShaderMaterial.new()
# The game's picture: its colours only (what the game left in the picture's alpha is not the glass's business).
const GAME_SHADER := "shader_type spatial;\nrender_mode unshaded;\nuniform sampler2D pic : source_color, filter_linear;\nuniform float lit = 0.0;\nuniform float shown = 0.0;\nvoid fragment() {\n\tALBEDO = texture(pic, UV).rgb * lit;\n\tALPHA = shown;\n}\n"
var ring := MeshInstance3D.new()    # round the icon picked
var labels := Node3D.new()
var speaker := AudioStreamPlayer3D.new()
var playback: AudioStreamGeneratorPlayback
var sound_room := 0                 # the speaker's buffer, in frames (all of it free = it ran dry)
var sound_dry := 0                  # how often it ran dry while a game played (a test's figure)
var turn := 0.0
var shown := 0.0                    # the game's picture coming up
var prev_buttons := 0
var stick_was := Vector2i.ZERO
var time := 0.0


func setup(root_dir: String, userdata_dir: String) -> void:
	root = root_dir
	userdata = userdata_dir
	add_child(body)
	var model := _model()
	if model != null:
		model.position = Vector3(0, -BODY.y * 0.5, 0)   # (its middle at ours)
		model.scale.x = WIDER
		body.add_child(model)
	var z := THICK * 0.5

	# the face: the whole front, lit by the room
	var face_tex := _picture("res/minotaur/ipad_face.png")
	var fq := QuadMesh.new()
	fq.size = BODY
	face.mesh = fq
	var fmat := StandardMaterial3D.new()
	fmat.albedo_texture = face_tex
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	fmat.alpha_scissor_threshold = 0.5
	fmat.roughness = 0.35
	face.material_override = fmat
	face.position.z = z + 0.0002
	body.add_child(face)

	# the screen, alight: the home screen (the face's own screen rectangle), or the game's picture over it
	var at := _spot(SCREEN_PX.get_center())
	var size := Vector2(SCREEN_PX.size.x / FACE_PX.x * BODY.x, SCREEN_PX.size.y / FACE_PX.y * BODY.y)
	var hq := QuadMesh.new()
	hq.size = size
	home_quad.mesh = hq
	var hmat := StandardMaterial3D.new()
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hmat.albedo_texture = face_tex
	hmat.uv1_scale = Vector3(SCREEN_PX.size.x / FACE_PX.x, SCREEN_PX.size.y / FACE_PX.y, 1)
	hmat.uv1_offset = Vector3(SCREEN_PX.position.x / FACE_PX.x, SCREEN_PX.position.y / FACE_PX.y, 0)
	home_quad.material_override = hmat
	home_quad.position = Vector3(at.x, at.y, z + 0.0004)
	body.add_child(home_quad)

	var gq := QuadMesh.new()
	gq.size = size
	game_quad.mesh = gq
	var gs := Shader.new()
	gs.code = GAME_SHADER
	game_mat.shader = gs
	game_quad.material_override = game_mat
	game_quad.position = Vector3(at.x, at.y, z + 0.0010)
	game_quad.visible = false
	body.add_child(game_quad)

	# the sticker's corner that lies over the screen: over the game's picture too
	var sq := QuadMesh.new()
	sq.size = BODY
	var sticker := MeshInstance3D.new()
	sticker.mesh = sq
	var smat := StandardMaterial3D.new()
	smat.albedo_texture = _picture("res/minotaur/ipad_sticker.png")
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.roughness = 0.35
	smat.render_priority = 2
	sticker.material_override = smat
	sticker.position.z = z + 0.0013
	body.add_child(sticker)

	# the icon picked: a soft ring; and the games' names under their icons
	var rq := QuadMesh.new()
	var icon_m := ICON * POINT / FACE_PX.x * BODY.x
	rq.size = Vector2.ONE * icon_m * 1.2
	ring.mesh = rq
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.albedo_texture = _ring_picture()
	rmat.render_priority = 1
	ring.material_override = rmat
	body.add_child(ring)
	body.add_child(labels)
	for i in GAMES.size():
		var l := Label3D.new()
		l.text = GAMES[i][1]
		l.font_size = 40
		l.pixel_size = 0.000085
		l.outline_size = 10
		l.modulate = Color.WHITE
		l.outline_modulate = Color(0, 0, 0, 0.75)
		l.shaded = false
		l.double_sided = false
		l.render_priority = 1
		var p := _spot(_icon_px(i) + Vector2(0, (ICON * 0.5 + 15.0) * POINT))
		l.position = Vector3(p.x, p.y, z + 0.0007)
		labels.add_child(l)

	var gen := AudioStreamGenerator.new()
	gen.mix_rate = 48000.0
	gen.buffer_length = 0.12
	speaker.stream = gen
	speaker.unit_size = 1.2
	speaker.max_distance = 30.0
	speaker.attenuation_filter_cutoff_hz = 20500.0
	add_child(speaker)
	speaker.play()
	playback = speaker.get_stream_playback()
	sound_room = playback.get_frames_available()
	_place_ring()


func _model() -> Node3D:
	var path := Paths.at("Museum/models/ipad_2.glb")
	if not FileAccess.file_exists(path): return null
	return Look.glb(path)


func _picture(file: String) -> Texture2D:
	var img := Image.load_from_file(Paths.at(file))
	if img == null: return null
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _ring_picture() -> Texture2D:
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var half := n * 0.5
	var r := half * 0.36
	for y in n:
		for x in n:
			# a rounded square's edge
			var q := Vector2(absf(x + 0.5 - half), absf(y + 0.5 - half)) - Vector2.ONE * (half * 0.86 - r)
			var d := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - r
			var edge := clampf(1.0 - absf(d + 3.0) / 3.5, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, edge * 0.9))
	return ImageTexture.create_from_image(img)


func _icon_px(i: int) -> Vector2:
	return SCREEN_PX.position + Vector2(GRID_X[i % 3], GRID_Y[i / 3]) * POINT


# A place in the face's picture (pixels) as a place on the device (metres from its middle).
func _spot(px: Vector2) -> Vector2:
	return Vector2((px.x / FACE_PX.x - 0.5) * BODY.x, (0.5 - px.y / FACE_PX.y) * BODY.y)


func _place_ring() -> void:
	var p := _spot(_icon_px(sel))
	ring.position = Vector3(p.x, p.y, THICK * 0.5 + 0.0006)


func playing() -> bool:
	return exhibit != null


func title() -> String:
	return GAMES[game][1] if game >= 0 else "the home screen"


func start(i: int) -> void:
	if exhibit != null: home()
	game = clampi(i, 0, GAMES.size() - 1)
	sel = game
	var info: Array = GAMES[game]
	# (a port of its own each time: the game before may still be closing on the last one)
	exhibit = Exhibit.new(info[0], FIRST_PORT + launches % PORTS, userdata.path_join("minotaur"))
	launches += 1
	exhibit.program = "touchhle/touchHLE.exe"
	var args := PackedStringArray([Paths.at("Minotaur").path_join(info[2]).replace("/", "\\")])
	args.append_array((COMMON + " " + info[3]).split(" ", false))
	# a square window, hidden: the picture is whole in it whichever way up the game holds the device
	args.append("--window-rect=0,0,1024,1024")
	if ("," + " ".join(OS.get_cmdline_user_args()) + ",").contains(",ipadfps"): args.append("--print-fps")   # (tests: the game's own frames a second, in its log)
	exhibit.program_args = args
	exhibit.send_sound = true
	exhibit.read_thread = Exhibit.readers   # (exhibit.gd THE READER: 6 ms of each frame on the Deck, read in the frame's own time)
	exhibit.start_process()
	game_mat.set_shader_parameter("lit", 0.0)
	shown = 0.0
	pictures = 0
	landscape = false


# The Home button: the game closes (its program goes when the link does), the home screen is back.
func home() -> void:
	if exhibit != null: exhibit.sleep()
	exhibit = null
	game = -1
	landscape = false
	_place_ring()


func close() -> void:
	home()


# The rate the museum tells the game it ticks at. touchHLE holds each picture till the tick round(hz / 60) after the
# last picture's (patch 0066 send_frame: even pictures at 120 Hz) - so a game draws no faster than the museum's ticks
# over that. Told the SCREEN's rate, the Steam Deck's 90 made it every 2nd tick: 45 pictures a second at best, ~30 with
# the museum at 60 - the game at half speed (owner 2026-12-21: "iPad plays slow still, Gridrunner plays at around
# half speed"; its games keep pace by their frames). Now what the museum really does: 120 only when it really runs
# that fast, else 60 - a picture at every tick, the game on its own pace. (tests: --x=hz90 - the screen's 90 told,
# as before on the Deck)
static var _hz90 := -1
func tick_hz() -> float:
	var screen := DisplayServer.screen_get_refresh_rate()
	if _hz90 < 0:
		_hz90 = 0
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--x=") and "hz90" in a.trim_prefix("--x=").split(","): _hz90 = 1
	if _hz90 == 1: return 90.0
	if Engine.max_fps > 0 and Engine.max_fps < 45: return float(Engine.max_fps)   # (a phone at 30: the game keeps its own 60, a picture sent each tick - it ran at half speed)
	return 120.0 if Engine.get_frames_per_second() >= 110.0 and screen >= 110.0 else 60.0


func step(delta: float, buttons: int, axes: Array, in_hands: bool) -> void:
	time += delta
	var pressed := buttons & ~prev_buttons
	prev_buttons = buttons
	if exhibit == null:
		if in_hands: _pick(pressed, axes)
	else:
		if in_hands and pressed & PAD_X != 0:
			home()
		else:
			exhibit.poll()
			exhibit.send_tick(buttons & ~KEPT, axes, in_hands, tick_hz())
			exhibit.take(in_hands)
			pictures = exhibit.taken
			if exhibit.lost:                    # the game closed itself (its own Quit): home
				home()
			else:
				if exhibit.state.size() > 6 and exhibit.state.slice(0, 6).get_string_from_ascii() == "touch=":
					touch_url = exhibit.state.slice(6).get_string_from_ascii()
				_sound()
				if exhibit.taken > 0:
					landscape = exhibit.pic_w > exhibit.pic_h   # which way up: the picture's own shape
					game_mat.set_shader_parameter("pic", exhibit.picture)

	# the game's picture comes up over the home screen (black first, as an app opening)
	shown = move_toward(shown, 1.0 if exhibit != null else 0.0, delta * 4.0)
	game_quad.visible = shown > 0.0
	game_mat.set_shader_parameter("lit", 1.0 if exhibit != null and exhibit.taken > 0 else 0.0)
	game_mat.set_shader_parameter("shown", shown)
	ring.visible = exhibit == null and in_hands
	(ring.material_override as StandardMaterial3D).albedo_color = Color(1, 1, 1, 0.75 + 0.25 * sin(time * 4.0))
	labels.visible = shown < 1.0

	# turned for a landscape game; the picture keeps to the glass
	turn = move_toward(turn, 1.0 if landscape else 0.0, delta * 3.0)
	body.rotation.z = smoothstep(0.0, 1.0, turn) * PI * 0.5
	var size := Vector2(SCREEN_PX.size.x / FACE_PX.x * BODY.x, SCREEN_PX.size.y / FACE_PX.y * BODY.y)
	(game_quad.mesh as QuadMesh).size = Vector2(size.y, size.x) if landscape else size
	game_quad.rotation.z = -PI * 0.5 if landscape else 0.0
	speaker.volume_db = linear_to_db(maxf(volume, 0.001))


# The home screen: the stick or the d-pad moves over the icons, A starts one.
func _pick(pressed: int, axes: Array) -> void:
	var stick := Vector2i(signi(int(axes[0]) / 16000), signi(int(axes[1]) / 16000))
	var move := Vector2i.ZERO
	if stick != stick_was: move = stick
	stick_was = stick
	if pressed & PAD_LEFT != 0: move.x = -1
	if pressed & PAD_RIGHT != 0: move.x = 1
	if pressed & PAD_UP != 0: move.y = -1
	if pressed & PAD_DOWN != 0: move.y = 1
	if move != Vector2i.ZERO:
		sel = clampi(sel / 3 + move.y, 0, 2) * 3 + clampi(sel % 3 + move.x, 0, 2)
		_place_ring()
	if pressed & PAD_A != 0: start(sel)


# The game's sound (48 kHz stereo, 16-bit) out of the device's speaker.
func _sound() -> void:
	var s: PackedByteArray = exhibit.sound
	if s.is_empty(): return
	var free := playback.get_frames_available()
	if free >= sound_room:              # dry: a little silence first, so the pictures' uneven pace is not heard
		if pictures > 30: sound_dry += 1
		var lead := PackedVector2Array()
		lead.resize(1920)
		playback.push_buffer(lead)
		free -= 1920
	var frames := mini(s.size() / 4, free)
	if frames > 0:
		var buf := PackedVector2Array()
		buf.resize(frames)
		for i in frames:
			buf[i] = Vector2(s.decode_s16(i * 4), s.decode_s16(i * 4 + 2)) / 32768.0
		playback.push_buffer(buf)
	exhibit.sound = PackedByteArray()
