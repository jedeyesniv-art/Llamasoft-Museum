# A VR GAME IN A ROOM OF THE MUSEUM (2026-12-17; from spike 5, vr_stand.gd): Minotaur Arcade Volume 1's VR mode -
# Goat Up VR (B on its game select) or Gridrunner 2018 (A) - with THE MUSEUM AS ITS HEADSET: the game run from its
# Steam install, our stand-in in it (src/vrexhibit; steam_games.gd: no copies since 2026-12-20) is told each frame that the head is the visitor's eye, seen from the game's place in the room
# (`game_space`: the game's origin, its turn, its size), with the museum camera's field of view. The eye picture it
# draws is the game's world as seen from where the visitor stands; a VOLUME in the room (the caller's mesh) shows it
# by place on the screen - a piece of the game's space standing in the room, right from every side.
# Found 2026-12-17: Goat Up follows the head's height too (the spike's note said not - its pictures were the menu's);
# its tower is ~2.9 m across at size 1, its foot ~3.1 m under the game's floor. The game select: the pad reaches the
# game only while the tick says "played" - the pick is sent so, a press a second from its first picture.
# One process per room's use; off: the link dropped (the game closes itself).
# kind "txk" (2026-12-17): TxK's 2015 VR demo instead - the museum's copy made by Frogacuda's TxKLauncher (its VR
# mode writes TxK-Stereo-Capture.exe before it looks for a headset - made by the museum at its first use: _make_txk),
# run alone on its
# bridge's simulated headset; our TxK helper (src/tempest/txkpc, TXKPC_EXHIBIT) gives it the museum's head and field of
# view and sends its left eye's picture. No game select to press.
# kind "moose" (2026-12-17, owner: "I forgot Moose Life and I believe that does have VR"): Moose Life (the same
# engine as Polybius: OpenVR 1.8's interfaces, Polybius's launcher dialog) - the 1.8 stand-in in its Steam folder
# presses its launcher's "VR Mode" itself. No game select to press.
# REPROJECTION (owner 2026-12-18, Goat Up in the Tower: "when approaching it, the parallax can be strange, can we
# really anchor it in space?"; "just the game elements in the room without the black void around it"; "can we show
# stars in the whole Tower?"): by place on the screen, a picture drawn for where the head WAS a few frames ago is
# shown where the head is now - the game swims as one walks. reproject() instead puts each picture back in the room
# from the head it was drawn for (the game sends that head back with every picture: the exhibit's state) - onto the
# game's own tower (a cylinder about its axis; beside it, the plane through the axis) - and the room's camera then
# sees it from where it is now: it stays put. The picture is drawn wider than the view (OVERSCAN), so a turn of the
# head finds picture there. Its black is see-through (the room behind: a real column). `sky_mat`: the same picture
# for a shell round the room - by direction alone (the stars are far away), added to the wall's dark, not where
# the game's own space is.
extends RefCounted
const Paths := preload("res://paths.gd")
const Starter := preload("res://starter.gd")   # (the museum's programs started by it)

const Exhibit := preload("res://exhibit.gd")
const PICK_FROM := 2.0              # the game select's button: pressed every second from this long after the first picture
const PICK_TILL := 14.0             # ... until this long
# GRIDRUNNER: ONE PRESS (owner 2026-12-27: "the automated button pushes are getting us right into play ... only press A
# once to get into Gridrunner so the player can select levels"): A is also what Gridrunner's own screens go on with, so
# the presses after the one that picked it went through its title and its level select. Goat Up's B is pressed on as
# before (B does nothing there). Seen (--x=warp23,holo1,vrsave): the game select's "PRESS 'A' FOR GRIDRUNNER" is up
# 2 s after the first picture and waits; the one press comes at PICK_ONCE_AT, a second later (a slower PC). Should
# it still come too soon, the visitor's own A picks it. Then Gridrunner's title (and, left alone, its demo).
const PICK_ONCE := [0]
const PICK_ONCE_AT := 3.0
const SHADER := """shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never%s;   // (by place on the screen: either face shows the same)
uniform sampler2D eye : source_color, filter_linear;
uniform float see_through = 0.0;
uniform float lit = 0.0;
// (the place on the screen from the camera itself, not SCREEN_UV - owner 2026-12-21 on the Deck, Gridrunner 2018: "the
// screen shrinks down to the lower left side every now and then"; its pictures came whole (the stand-in's FLASH watch:
// none), so it was the museum's drawing - SCREEN_UV there measured against another, smaller view drawn that frame)
varying vec4 clip;
void vertex() {
	clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
}
void fragment() {
	vec3 c = texture(eye, clip.xy / clip.w * 0.5 + 0.5).rgb * lit;
	ALBEDO = c;
	ALPHA = mix(1.0, clamp(max(c.r, max(c.g, c.b)) * 6.0, 0.0, 1.0), see_through) * step(0.001, lit);
}
"""

const OVERSCAN := 1.3              # reprojected: the picture's field of view, this much the camera's (120 at most)
const REPRO := """shader_type spatial;
render_mode unshaded, cull_disabled, %s, depth_draw_never, fog_disabled;
uniform sampler2D eye : source_color, filter_linear, repeat_disable;
uniform float lit = 0.0;
uniform mat4 drawn;            // the room -> the head the picture was drawn for
uniform vec2 tans = vec2(1.0); // that picture's half field of view (x, y), as tangents
uniform vec3 axis;             // the game's tower: its axis (x, z) ...
uniform float tower_r = 1.0;   // ... its radius (the picture is put back on it)
uniform float vol_r = 2.0;     // the game's own space round it (the sky: not there)
uniform float key = 6.0;       // see-through: this steep from black
uniform float sky = 0.0;
uniform float eyes = 1.0;      // 2: both eyes' pictures side by side, the left first - each eye its own (TxK in a headset)
varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 o = (INV_VIEW_MATRIX * vec4(EYE_OFFSET, 1.0)).xyz;   // (each eye its own in a headset: vr.gd)
	vec3 d = normalize(world - o);
	vec2 oc = o.xz - axis.xz;
	float a = max(dot(d.xz, d.xz), 1e-5);
	float b = dot(oc, d.xz);
	vec3 v;
	if (sky > 0.5) {   // by direction; not before the game's own space
		float disc = b * b - a * (dot(oc, oc) - vol_r * vol_r);
		if (disc > 0.0) {
			float t = (-b - sqrt(disc)) / a;
			if (t > 0.0 && t < length(world - o)) discard;
		}
		v = mat3(drawn) * d;
	} else {           // on the tower's cylinder; beside it, the plane through its axis
		float disc = b * b - a * (dot(oc, oc) - tower_r * tower_r);
		float t = disc > 0.0 ? (-b - sqrt(disc)) / a : -b / a;
		v = (drawn * vec4(o + d * max(t, 0.05), 1.0)).xyz;
	}
	if (v.z > -0.01) discard;
	vec2 uv = vec2(0.5) + 0.5 * vec2(v.x / (-v.z * tans.x), -v.y / (-v.z * tans.y));
	vec2 e = smoothstep(vec2(0.0), vec2(0.03), uv) * smoothstep(vec2(0.0), vec2(0.03), 1.0 - uv);
	uv.x = (uv.x + (eyes > 1.5 ? float(VIEW_INDEX) : 0.0)) / eyes;
	vec3 c = texture(eye, uv).rgb;
	if (!(e.x * e.y >= 0.0) || !(c.r + c.g + c.b >= 0.0)) discard;   // (no number at all: the glow would spread it white)
	float k = clamp(max(c.r, max(c.g, c.b)) * key, 0.0, 1.0);
	ALBEDO = c * (sky > 0.5 ? lit * e.x * e.y : 1.0);
	ALPHA = sky > 0.5 ? 1.0 : k * lit * e.x * e.y;
}
"""

var main: Node
var root := ""
var repro := false                  # REPROJECTION (reproject())
var sky_mat: ShaderMaterial         # ... the stars' shell's
var eye_tans := Vector2.ONE         # the picture's half field of view as started (tangents)
# (tests: PROBES - fixed heads in the game's space instead of the visitor's, each held PROBE_HOLD s from PROBE_FROM s
# after the first picture, its picture saved as probe_<name>.png: where the game's own things stand in its space)
const PROBE_FROM := 20.0
const PROBE_HOLD := 3.0
var probes: Array = []              # [name, Transform3D in the game's space]
var probe_saved := {}
var exhibit: Exhibit
var pick := 1                       # the game select's button (SDL's: 1 B = Goat Up, 0 A = Gridrunner; -1 none)
var kind := "minotaur"              # "minotaur": Minotaur Arcade's VR; "txk": TxK's VR demo; "moose": Moose Life
var title := ""
var mat := ShaderMaterial.new()
var game_space := Transform3D()     # the game's space in the room (a game metre -> room metres)
var on := false
var played := false                 # the visitor's hands on it
var pics_at := -1.0                 # when its first picture came (s)
var note := ""
var choice_out := false             # Minotaur Arcade's gr2018_launch.txt the museum's (steam_games.gd) until it starts
var view := PackedByteArray()
var view_seq := 0
var lit := 0.0
var fade := 1.0                     # its light (the room's fade)
var retry_at := 0.0                 # (gone by itself: not started again before this)
var looking := false                # paused to look round it (owner 2026-12-17): the visitor's pad not the game's
var tap_bit := -1                   # a button pressed for the game for a moment (the pause / resume)
var tap_until := 0.0
var test_x := 0.0                     # (tests: the left stick held this far across)
var _saved_half := -1
var head_override = null            # (a Transform3D: the head in the game's space, set by its owner - haunt.gd - not the camera's)
var fov_override := 0.0             # the eye picture's field of view (degrees; 0: the camera's)

# Each game's own pause (SDL's buttons): Minotaur Arcade's engine Y ("PRESS 'Y' FOR PAUSE" - a headset's pause events
# it ignores: tried 2026-12-17), TxK's Start. Moose Life: Start too (2026-12-27 - its text says Y, its pauser asks for
# Start, which it never reads in VR: the stand-in's MoosePause, openvr_api.cpp).
func _pause_button() -> int:
	return 6 if kind in ["txk", "polybius", "moose"] else 3   # (Polybius: Start - owner 2026-12-19)


# A FIXED RATE (2026-12-19, owner: Polybius "play feels slow, at least 2x slow"): Polybius's and Moose Life's engine
# takes at most ~1/120 s of the clock a frame - held to a head every second frame (60 a second: the even pace's choice
# for it) it ran at half speed. Told 60 Hz (BLC_VR_HZ, the stand-in's Prop_DisplayFrequency - it asks) it paced
# itself to it but stayed as slow. So every frame shown, never stepped down by the even pace's misses - and its frames
# on the stand-in's own clock (below).
func _fixed_beat() -> int:
	# (GOAT UP / GRIDRUNNER 2018 TOO - owner 2026-12-19: Goat Up "reporting 120fps but the gameplay is slow and not
	# smooth": Minotaur Arcade is the same engine, and the even pace had settled it on a head every second frame.
	# TxK alone keeps the even pace: its own helper, not the stand-in. --x=paced: the old way, to time against.)
	if kind == "txk" or main.tries.has("paced"): return 0
	return 1
# ... and so (2026-12-19, owner: "fluctuating with framerate changes ... 60 and 144 and everything else ... elastic
# game timing is not acceptable") its frames are no longer the museum's: the stand-in starts them on its own clock at
# GAME_HZ (BLC_VR_GAME_HZ); the museum shows the newest picture each of its frames. Timed (its intro, nothing pressed,
# --x=warp24,arcade2,arcsave,hauntlate[,ghz144]; the museum at 120, and held to 60 by --max-fps 60): the same at the
# game's 120 with the museum at 120 or 60, and at the game's 144 - it moves by the clock but takes at most ~1/120 s a
# frame (so at 60 a second it lost half its time; at 120 or more it runs true). With its window's swap no longer
# waiting for the screen (the stand-in's NoVsync) it holds itself to 120 a second - its own limiter, the headset's
# rate but 120 at most - so 144 here is only a ceiling. Seen: its intro the same with the museum held to 60.
# (2026-12-21: that "own limiter" was the owner's 120 Hz monitor. Polybius and Moose Life move a step a frame at any
# rate, as Minotaur Arcade does; the rate they ask for only paces them - Polybius holds each frame to one refresh of
# it. So the clock is 120 itself, and they are told TOLD_HZ, faster: their own wait never on top of ours.)
const GAME_HZ := 120
const TOLD_HZ := 144
# GRIDRUNNER 2018 AT 90 (owner 2026-12-21: "too fast ... I think it might be bugged"; on the Deck's 90 Hz screen it
# "felt more natural"): Minotaur Arcade moves one step a frame, whatever the rate, and never asks the headset's (its
# loop, 0x14009bf6e: 60 frames counted to a second, the beat on by BPM / 3600 a frame) - 60 a second flat, 90 in a
# headset of its day. The 120 above was the owner's monitor's (its window waited for it), never the game's.
# (Owner, played: "90 feels right but goatup is good as is" - Goat Up at GAME_HZ, the 120 it had.)
const GRIDRUNNER_HZ := 90
func _game_hz() -> int:
	return GRIDRUNNER_HZ if kind == "minotaur" and pick == 0 else GAME_HZ


# L3 in play: the game's own pause pressed, the pad then the visitor's (walk round its world - the head still follows);
# A: pressed again, played from where the visitor now stands.
func pause_to_look() -> void:
	if looking: return
	looking = true
	_tap(_pause_button())


func resume() -> void:
	if not looking: return
	looking = false
	_tap(_pause_button())


func _tap(bit: int) -> void:
	tap_bit = bit
	tap_until = Time.get_ticks_msec() / 1000.0 + 0.15


# over_all: the game's picture over everything of the room's (no depth test) - else hidden by what is nearer.
func _init(main_: Node, id: String, port: int, ud: String, pick_button: int, over_all: bool, kind_ := "minotaur") -> void:
	main = main_
	pick = pick_button
	kind = kind_
	title = {"txk": "TxK (PC VR beta)", "moose": "Moose Life VR", "polybius": "Polybius"}.get(kind, "Goat Up VR" if pick == 1 else "Gridrunner (2018) VR")
	root = Paths.repo()
	exhibit = Exhibit.new(id, port, ud)
	if SteamGames.wine(): exhibit.reap_exe = _exe()   # (exhibit.gd: still running a while after it is left: ended)
	exhibit.read_thread = not main_.tries.has("noreader")   # (its 8 MB pictures read off the museum's own thread: exhibit.gd THE READER; --x=noreader the old way)
	exhibit.asleep = true
	exhibit.start_fn = _start
	var sh := Shader.new()
	sh.code = SHADER % (", depth_test_disabled" if over_all else "")
	mat.shader = sh
	mat.render_priority = 100 if over_all else 10
	view.resize(56)
	if kind != "txk":
		steam_dir = SteamGames.dir_of(_tile())
		if steam_dir != "" and kind == "minotaur": SteamGames.restore_choice(steam_dir, exhibit.userdata)   # (one left by a museum that stopped)
	if kind == "txk" and not FileAccess.file_exists(_dir().path_join(_exe())): _make_txk()
	elif not FileAccess.file_exists(_dir().path_join(_exe())):
		note = "not installed (Steam)"
	elif kind == "minotaur" and not _speaks_openvr():
		note = "the museum needs the OpenGL beta (Steam: its Properties > Betas)"
		print("vr_game: %s - its Steam copy is Minotaur Arcade's DirectX 11 version (Oculus only): not started" % title)
	else: _check_txk_helper()


# STEAM'S TWO MINOTAUR ARCADES (owner 2026-12-21, the Steam Deck's Goat Up: "still no load"): the DirectX 11 version
# speaks Oculus alone - started, it put up "Oculus Intialisation Error" and waited; only the OpenGL beta speaks
# OpenVR, the stand-in's. Told apart by its program: the beta's carries OpenVR's VR_InitInternal (and "GL BETA").
func _speaks_openvr() -> bool:
	var f := FileAccess.open(_dir().path_join(_exe()), FileAccess.READ)
	if f == null: return true   # (can't tell: tried)
	var data := f.get_buffer(f.get_length())
	return _find(data, "VR_InitInternal".to_ascii_buffer()) >= 0 if data.size() > 0 else true


static func _find(hay: PackedByteArray, needle: PackedByteArray) -> int:
	var first := needle[0]
	var at := hay.find(first)
	while at >= 0 and at + needle.size() <= hay.size():
		if hay.slice(at, at + needle.size()) == needle: return at
		at = hay.find(first, at + 1)
	return -1


# REPROJECTION: the picture put back on the game's tower - its axis in the room, its radius, the radius of the
# game's own space round it. Before the first update.
func reproject(axis: Vector3, tower_r: float, vol_r: float) -> void:
	repro = true
	sky_mat = ShaderMaterial.new()
	var kinds := [[mat, "blend_mix", 0.0], [sky_mat, "blend_add", 1.0]]
	for k in kinds:
		var sh := Shader.new()
		sh.code = REPRO % k[1]
		var m: ShaderMaterial = k[0]
		m.shader = sh
		m.render_priority = 10 if k[2] < 0.5 else 5
		m.set_shader_parameter("axis", axis)
		m.set_shader_parameter("tower_r", tower_r)
		m.set_shader_parameter("vol_r", vol_r)
		m.set_shader_parameter("sky", k[2])
		m.set_shader_parameter("drawn", Transform3D())


# IN A HEADSET (vr.gd): no place on the screen to show a picture by - it is put back by direction alone, where the head
# was that it was drawn for (the stars' way: far off, the same for both eyes). Before the first update.
func by_direction() -> void:
	repro = true
	direction_look(mat, "blend_add")


static func direction_look(m: ShaderMaterial, blend: String) -> void:
	var sh := Shader.new()
	sh.code = (REPRO % blend).replace("unshaded, cull_disabled,", "unshaded, cull_disabled, depth_test_disabled,")
	m.shader = sh
	m.render_priority = 10
	m.set_shader_parameter("vol_r", 0.0)
	m.set_shader_parameter("sky", 1.0)
	m.set_shader_parameter("drawn", Transform3D())


const VR_FOV := 110.0               # the picture's width and height for a headset, degrees
const VR_SIZE := 1600


const SteamGames := preload("res://steam_games.gd")
var steam_dir := ""                 # the game's Steam folder (steam_games.gd; TxK's demo: our own files)


func _tile() -> String:
	return {"moose": "moose_life", "polybius": "polybius"}.get(kind, "gr2018")


func _dir() -> String:
	if kind == "txk": return Paths.at("Museum/vr/txk/txk_pc/Game")
	return steam_dir


func _check_txk_helper() -> void:
	if kind == "txk" and not FileAccess.file_exists(Paths.at("build/tempest/txkpc/xinput1_3.dll")):
		note = "build its helper: tools\\tempest\\build_txkpc_helper.bat"


# TxK's VR demo (shipped: Tempest\TxK VR Demo, Frogacuda's) - its patched copy made by its own TxKLauncher the first
# time (it writes TxK-Stereo-Capture.exe, then looks for a headset and stops); the note until it is there.
var txk_making := false
func _make_txk() -> void:
	var src := Paths.at("Tempest/TxK VR Demo")
	var launcher := src.path_join("TxKLauncher.exe")
	if not FileAccess.file_exists(launcher):
		note = "not here: Tempest\\TxK VR Demo"
		return
	note = "being made ready (the first time only)..."
	txk_making = true
	# (no headset for it, whatever the PC has: one found, it would play there itself instead of stopping)
	Starter.setenv("XR_RUNTIME_JSON", "C:\\no-headset.json")
	Starter.spawn(launcher.replace("/", "\\"), PackedStringArray(["--launch", "vr", "--source", src.replace("/", "\\"),
			"--data-dir", Paths.at("Museum/vr/txk/txk_pc").replace("/", "\\")]))


func _exe() -> String:
	return {"txk": "TxK-Stereo-Capture.exe", "moose": "MooselifeGL.exe", "polybius": "Polybius.exe"}.get(kind, "MinotaurArcade.exe")


func ready() -> bool:
	return note == ""


# The stand-in writes its log anew at each start: the last three kept (2026-12-22: Goat Up started three times in 20 s,
# only the last one's log left to say why).
func _keep_logs() -> void:
	var base := exhibit.userdata.path_join("vrexhibit")
	for i in [2, 1, 0]:
		var from := base + (".%d.log" % i if i > 0 else ".log")
		if FileAccess.file_exists(from): DirAccess.rename_absolute(from, base + ".%d.log" % (i + 1))


# The copy started in its own folder, the museum in its environment (the eye picture the museum's window's shape).
func _start() -> void:
	if note != "": return
	var cam: Camera3D = main.camera
	var size: Vector2 = main.view_size()
	# (no wider than the museum's window, 1920 at most: on the Steam Deck 1280 - its 1920 x 1200 eyes made TxK draw and
	# read back 2.25 times the pixels its screen shows, 13 pictures a second, owner 2026-12-21 "play is very slow")
	var w := clampi(int(size.x), 960, 1920)
	# (the Steam Deck: the stand-in's games 960 wide - their pictures read and sent at half the cost, toward the 120
	# frames a second their engine needs for its true speed - owner 2026-12-21; stand-in THIN in openvr_api.cpp)
	if kind != "txk" and (main.have.deck or main.tries.has("vrsmall")): w = 960
	if kind == "txk" and main.tries.has("txksmall"): w = 1280   # (tests: the Deck's)
	var eye := Vector2i(w, int(round(w * size.y / maxf(1.0, size.x) / 2.0)) * 2)
	var fov := cam.fov if fov_override <= 0.0 else fov_override
	if repro: fov = minf(cam.fov * OVERSCAN, 120.0)
	if main.vr != null and fov_override <= 0.0:   # (a headset sees as much up and down as to the sides)
		eye = Vector2i(VR_SIZE, VR_SIZE)
		fov = VR_FOV
	eye_tans.y = tan(deg_to_rad(fov) / 2.0)
	eye_tans.x = eye_tans.y * float(eye.x) / float(eye.y)
	DirAccess.make_dir_recursive_absolute(exhibit.userdata)
	_keep_logs()
	launch_env = {}
	if kind == "txk":
		var helper := Paths.at("build/tempest/txkpc/xinput1_3.dll")   # (our newest helper beside the game)
		if FileAccess.get_md5(helper) != FileAccess.get_md5(_dir().path_join("xinput1_3.dll")):
			DirAccess.copy_absolute(helper, _dir().path_join("xinput1_3.dll"))
		launch_env["TXKPC_EXHIBIT"] = str(exhibit.port)
		launch_env["TXKPC_VIEW"] = "%d,%d,%.3f" % [eye.x, eye.y, fov]
		launch_env["TXK_CAPTURE_EYE_SIZE"] = "%dx%d" % [eye.x, eye.y]
		# (in a headset both its eyes' pictures, each from its own place: real depth - the helper's BOTH EYES)
		var apart: float = main.vr.eyes_apart() if main.vr != null and not main.tries.has("oneeye") else 0.0
		launch_env["TXKPC_EYES"] = "%.4f" % (apart / game_space.basis.get_scale().x)
		mat.set_shader_parameter("eyes", 2.0 if apart > 0.0 else 1.0)
	else:
		# (our newest stand-in beside the game in its Steam folder, its runtime and Steam id in its environment)
		var why := SteamGames.ready_game(_tile(), steam_dir, root)
		if why != "":
			note = why
			return
		launch_env = SteamGames.env(_tile(), root, exhibit.userdata)
		if kind == "minotaur":
			SteamGames.museum_choice(steam_dir, exhibit.userdata)
			choice_out = true
		launch_env["BLC_VR_EXHIBIT"] = str(exhibit.port) if not main.tries.has("nolink") else ""   # (tests: nolink - never linked: _end_unlinked)
		launch_env["BLC_VR_FRONT"] = str(DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE))   # (the museum keeps the keyboard: src/exhibit_front.h)
		launch_env["BLC_VR_VIEW"] = "%d,%d,%.3f" % [eye.x, eye.y, fov]
		launch_env["BLC_VR_LOG"] = exhibit.userdata.path_join("vrexhibit.log").replace("/", "\\")
		launch_env["BLC_VR_HIDE"] = "1"
		launch_env["BLC_VR_FLAT"] = "0"
		launch_env["BLC_VR_SCREEN"] = ""   # (the arcade's, on the Deck: arcade.gd)
		if main.tries.has("vrdiscard"): launch_env["BLC_VR_DISCARD"] = "1"   # (tests: the frames not read not drawn from the start - the stand-in's THIN ON THE DECK)
		var fixed := _fixed_beat()
		if fixed > 0:   # (THE GAME'S OWN CLOCK: its frames at GAME_HZ by the stand-in's clock, whatever the screen's)
			beat_every = 1
			exhibit.hold_most = 1 if main.tries.has("hold1") else 2   # (two clocks: exhibit.gd HOLD_MOST 2; --x=hold1 the old way)
			var hz := _game_hz()
			for t in [60, 90, 100, 120, 144]:
				if main.tries.has("ghz%d" % t): hz = t   # (tests: its speed timed at other rates)
			launch_env["BLC_VR_GAME_HZ"] = str(hz)
			launch_env["BLC_VR_HZ"] = str(maxi(hz, TOLD_HZ))
		else:
			launch_env["BLC_VR_GAME_HZ"] = "0"
			launch_env["BLC_VR_HZ"] = "90"
	pics_at = -1.0
	launch_wait = true   # (started by _launch_step once no copy of it runs)
	launch_asked = Time.get_ticks_msec() / 1000.0
	check_next = 0.0
	wait_said = false


# ONE COPY AT A TIME (2026-12-18: eleven "Minotaur Arcade already running" boxes left after test runs stopped
# part-way - the engine allows one copy; started while the last was still up or closing, each new one put up that box
# and stayed). Before a start, tasklist (on a worker thread) lists the program's copies: its "already running" boxes
# are closed; any other copy (the last one closing, or one the owner runs from Steam: never ended by us) is waited
# for, every half second. Then it starts, its environment set just then.
var launch_wait := false
var launch_env := {}
var launch_asked := 0.0
var check_next := 0.0
var check_task := -1
var check_rows: Array = []          # [pid, window title] of each copy running (_scan)
var wait_said := false
var fails := 0                      # starts in a row that went before a picture: 3 = given up (note)
const FAILS_MAX := 3


func _scan() -> void:
	var out := []
	Starter.run("tasklist", PackedStringArray(["/FI", "IMAGENAME eq " + _exe(), "/V", "/FO", "CSV", "/NH"]), out)
	var rows: Array = []
	for line in "\n".join(out).split("\n"):
		var t := line.strip_edges()
		if not t.begins_with("\""): continue
		var f := t.trim_prefix("\"").trim_suffix("\"").split("\",\"")
		if f.size() >= 9: rows.append([int(f[1]), f[8]])
	check_rows = rows


func _launch_step(now: float) -> void:
	if not launch_wait: return
	if check_task >= 0:
		if not WorkerThreadPool.is_task_completed(check_task): return
		WorkerThreadPool.wait_for_task_completion(check_task)
		check_task = -1
		var others: Array = []
		for r in check_rows:
			if str(r[1]).to_lower().contains("already running"):
				OS.kill(r[0])
				print("vr_game: %s - closed a leftover \"already running\" box (pid %d)" % [title, r[0]])
			else: others.append(r)
		if others.is_empty():
			for k in launch_env: Starter.setenv(k, launch_env[k])
			var dir := _dir().replace("/", "\\")
			var args := PackedStringArray(["/c", "start", "The museum", "/d", dir, dir.path_join(_exe())])
			if kind == "polybius": args.append_array(PackedStringArray(["-mode", "1"]))   # (its VR mode: Steam's second launch option)
			# (TxK: the game clock Frogacuda's headset host gives it - 60 ticks a second whatever the frame rate; started
			# alone it took its time from its frames, and on the Steam Deck at 30 frames a second played slow - owner
			# 2026-12-21. Trailing words after it: the bridge looks for " --txk-fixed-clock " with a space each side)
			if kind == "txk": args.append_array(PackedStringArray(["--txk-fixed-clock", "--txk-gameplay-hz", "60", "--museum"]))
			Starter.spawn("cmd.exe", args)
			started_once = true
			linked_once = false
			launch_wait = false
			print("vr_game: %s started%s" % [title, (" after waiting %.1f s for the last copy to close" % (now - launch_asked)) if wait_said else ""])
			return
		if not wait_said:
			wait_said = true
			print("vr_game: %s - a copy of %s is still running (pid %s): waiting for it to close" % [title, _exe(), str(others[0][0])])
		check_next = now + 0.5
		return
	if now >= check_next: check_task = WorkerThreadPool.add_task(_scan)


# Each frame: on / off, the head sent, the pad (played: the visitor's; before that the game select's press), the picture.
func update(delta: float, want: bool, pad: Array) -> void:
	if exhibit.connected: linked_once = true
	var now := Time.get_ticks_msec() / 1000.0
	if txk_making and Engine.get_process_frames() % 30 == 0 and FileAccess.file_exists(_dir().path_join(_exe())):
		txk_making = false   # (TxK's copy made: _make_txk)
		note = ""
		_check_txk_helper()
	var should := want and note == "" and now >= retry_at
	if should and exhibit.asleep:
		on = true
		exhibit.wake()
	elif not should and not exhibit.asleep:
		on = false
		played = false
		_say_left("let go")
		_end_unlinked()
		exhibit.sleep()   # (the link gone: the game closes itself)
	lit = move_toward(lit, 1.0 if on and exhibit.taken > 0 else 0.0, delta / 0.8)
	mat.set_shader_parameter("lit", lit * fade)
	if sky_mat != null: sky_mat.set_shader_parameter("lit", lit * fade)
	if exhibit.asleep:
		launch_wait = false
		return
	_launch_step(now)
	exhibit.poll()
	if exhibit.lost:   # (it went by itself: tried again in a while - three times running before a picture: given up)
		exhibit.lost = false
		_say_left("GONE BY ITSELF")
		exhibit.sleep()
		on = false
		played = false
		retry_at = now + (2.0 if pics_at < 0.0 else 10.0)   # (before a picture: soon again - the visitor is on the way to it; its last copy is waited for)
		fails = fails + 1 if pics_at < 0.0 else 0
		if fails >= FAILS_MAX:
			note = "didn't start (%d tries) - its log: %s" % [fails, exhibit.userdata.path_join("vrexhibit.log")]
			print("vr_game: %s gave up: %s" % [title, note])
		return
	if not exhibit.connected: return
	if exhibit.taken > 0 and pics_at < 0.0:
		pics_at = now
		print("vr_game: %s - its first picture at %.1f s, %.1f s after its start" % [title, now, now - launch_asked])
	_too_bright(now)
	if choice_out and (pics_at >= 0.0 or not on):   # (Minotaur Arcade has read the museum's start: the owner's back)
		choice_out = false
		SteamGames.restore_choice(steam_dir, exhibit.userdata)

	var live := played and not looking and now > tap_until + 0.2   # (the press that resumed not seen as the game's A)
	var buttons: int = pad[0] if live else 0
	var axes: Array = pad[1] if live else [0, 0, 0, 0, 0, 0]
	if test_x != 0.0: axes = [int(test_x * 32767.0), 0, 0, 0, 0, 0]
	var pressing := false
	if tap_bit >= 0 and now < tap_until: buttons |= 1 << tap_bit
	var pick_from := PICK_ONCE_AT if pick in PICK_ONCE else PICK_FROM
	var pick_till := PICK_ONCE_AT + 0.25 if pick in PICK_ONCE else PICK_TILL
	if pick >= 0 and pics_at >= 0.0 and now - pics_at > pick_from and now - pics_at < pick_till and fmod(now - pics_at - pick_from, 1.0) < 0.25:
		buttons |= 1 << pick
		pressing = true
	if main.tries.has("vrsave") and pics_at >= 0.0 and exhibit.picture_image != null and int((now - pics_at) * 2.0) != _saved_half:
		_saved_half = int((now - pics_at) * 2.0)   # (tests: the game's own picture every half second -> the userdata's vrsave_<tenths>.jpg)
		if _saved_half < 60: exhibit.picture_image.save_jpg(str(main.userdata).path_join("vrsave_%03d.jpg" % (_saved_half * 5)), 0.8)
	exhibit.send_tick(buttons & ~(1 << 7), axes, played or pressing, main.museum_hz)
	# the head: the visitor's eye in the game's space
	var cam: Camera3D = main.camera
	var head: Transform3D = game_space.affine_inverse() * main.look_cam().global_transform if head_override == null else head_override
	if not probes.is_empty() and pics_at >= 0.0 and now - pics_at > PROBE_FROM:
		var k := int((now - pics_at - PROBE_FROM) / PROBE_HOLD)
		if k < probes.size():
			head = probes[k][1]
			var into := fmod(now - pics_at - PROBE_FROM, PROBE_HOLD)
			if into > PROBE_HOLD * 0.8 and not probe_saved.has(k) and exhibit.picture_image != null:
				probe_saved[k] = true
				var path: String = str(main.userdata).path_join("probe_%s.png" % probes[k][0])
				exhibit.picture_image.save_png(path)
				print("probe: %s at %s -> %s (fov tans %s)" % [probes[k][0], str(head.origin), path, str(eye_tans)])
	# THE EVEN PACE (owner 2026-12-18, Goat Up: "I could feel skips"): its pictures were shown as they came, and they
	# came now one frame, now two apart (the game ~8.5 ms a picture against a 120 Hz frame's 8.3). Now held
	# (exhibit.gd HELD PICTURES) and shown on a BEAT, one picture each: every frame (the picture of the head sent the
	# frame before), or every second frame when the game can't keep that (the misses) - each picture on screen as long
	# as the last. The head goes on the beat too. Back to every frame when its pictures come well inside one.
	exhibit.hold_pictures = true
	exhibit.receive(0)
	beat_at += 1
	if beat_at < beat_every: return
	beat_at = 0
	if exhibit.has_held():
		exhibit.show_held()
		if main.tries.has("vrjump"): _jump_check()
	elif pics_at >= 0.0:
		beat_missed += 1
		if kind == "txk" and beat_every > 1:   # (its picture a frame late: the beat moves to it - shown next frame, not a whole beat on)
			beat_at = beat_every - 1
			return
	beat_count += 1
	if beat_count >= 240: _pace_step()
	var b := head.basis.orthonormalized()
	view_seq += 1
	view.encode_u32(0, 0x57454956)   # "VIEW"
	view.encode_u32(4, view_seq)
	var rows := [b.x.x, b.y.x, b.z.x, head.origin.x, b.x.y, b.y.y, b.z.y, head.origin.y, b.x.z, b.y.z, b.z.z, head.origin.z]
	for i in 12: view.encode_float(8 + i * 4, rows[i])
	exhibit.tcp.put_data(view)
	if exhibit.taken > 0: mat.set_shader_parameter("eye", exhibit.picture)
	if repro and exhibit.taken > 0:   # the head this picture was drawn for (its state; none: the one just sent)
		var was := head
		var st := exhibit.state
		if st.size() >= 48 and absf(st.decode_float(0)) + absf(st.decode_float(4)) + absf(st.decode_float(8)) > 0.001:   # (no head yet: all noughts)
			var r: Array[float] = []
			for i in 12: r.append(st.decode_float(i * 4))
			var sent := Transform3D(Basis(Vector3(r[0], r[4], r[8]), Vector3(r[1], r[5], r[9]), Vector3(r[2], r[6], r[10])), Vector3(r[3], r[7], r[11]))
			if sent.is_finite() and absf(sent.basis.determinant() - 1.0) < 0.1: was = sent   # (a true head, or its inverse is no number)
		var to_head := (game_space * was).affine_inverse()
		for m in [mat, sky_mat]:
			if m == null: continue
			m.set_shader_parameter("eye", exhibit.picture)
			m.set_shader_parameter("drawn", to_head)
			m.set_shader_parameter("tans", eye_tans)


# (tests: --x=vrjump - each picture shown, shrunk to 32 x 18 greys, against the one before: a picture far from both
# its neighbours - a flash - saved with them (vrjump_<n>_a/b/c.png) and counted; the owner 2026-12-21 on the Deck:
# Gridrunner 2018 "flashes where the screen would go flat and small, sometimes upside down")
var _jump_prev: Array = []          # the last two: [small greys, the picture]
var _jump_n := 0
var _jump_seen := 0
func _jump_check() -> void:
	var img: Image = exhibit.picture_image
	if img == null or img.get_width() < 64: return
	var small := img.duplicate() as Image
	small.resize(32, 18, Image.INTERPOLATE_BILINEAR)
	small.convert(Image.FORMAT_L8)
	var d := small.get_data()
	_jump_seen += 1
	if _jump_prev.size() == 2:
		var a: PackedByteArray = _jump_prev[0][0]
		var b: PackedByteArray = _jump_prev[1][0]
		var ab := 0
		var bc := 0
		var ac := 0
		for i in d.size():
			ab += absi(a[i] - b[i])
			bc += absi(b[i] - d[i])
			ac += absi(a[i] - d[i])
		if ab > 3 * ac + 2000 and bc > 3 * ac + 2000 and _jump_n < 20:   # (the middle one far from both, they near each other)
			_jump_n += 1
			var base: String = str(main.userdata).path_join("vrjump_%d_" % _jump_n)
			(_jump_prev[0][1] as Image).save_png(base + "a.png")
			(_jump_prev[1][1] as Image).save_png(base + "b.png")
			img.save_png(base + "c.png")
			print("vrjump: %s picture %d far from both neighbours (%d, %d against %d)" % [title, _jump_seen, ab, bc, ac])
		_jump_prev.pop_front()
	_jump_prev.append([d, img.duplicate()])
	if _jump_seen % 600 == 0: print("vrjump: %s %d pictures, %d flashes" % [title, _jump_seen, _jump_n])


func _say_left(what: String) -> void:
	print("vr_game: %s %s at %.1f s, %d pictures" % [title, what, Time.get_ticks_msec() / 1000.0, exhibit.taken])


# (owner 2026-12-22, the Deck: Goat Up's door "a bright bloomed out light" from the void - not seen here: the game's
# picture looked at once a second for its first 20 s; one nearly all bright is said, and kept as bright.png)
var _bright_at := 0.0
var _bright_said := false
func _too_bright(now: float) -> void:
	if _bright_said or pics_at < 0.0 or now < _bright_at or now - pics_at > 20.0 or exhibit.picture_image == null: return
	_bright_at = now + 1.0
	var img: Image = exhibit.picture_image
	if img.get_width() < 64: return
	var sum := 0.0
	for y in 6:
		for x in 10: sum += img.get_pixel((x * 2 + 1) * img.get_width() / 20, (y * 2 + 1) * img.get_height() / 12).get_luminance()
	if sum / 60.0 < 0.6: return
	_bright_said = true
	img.save_png(exhibit.userdata.path_join("bright.png"))
	print("vr_game: %s - a bright picture (%.2f on average) %.1f s after its first: bright.png" % [title, sum / 60.0, now - pics_at])


var beat_every := 1                 # THE EVEN PACE: a picture shown (and a head sent) every this many frames
var beat_at := 0
var beat_count := 0
var beat_missed := 0
var beat_spare := 0                 # windows in a row with time to spare at every second frame


# Every 240 beats: more than 2% missed - every second frame; at every second frame with the game's own work (its
# drawing and our read, exhibit.stat_work_us) under 70% of a frame twice running - every frame again.
func _pace_step() -> void:
	var frame_ms := 1000.0 / maxf(30.0, main.museum_hz)
	var work_ms := exhibit.stat_work_us / 1000.0
	var was := beat_every
	if main.tries.has("beat1") or _fixed_beat() > 0: pass   # (tests: held at every frame, its misses seen; a fixed rate)
	elif main.museum_hz < 90.0: beat_every = 1   # (the Deck's 60: every second frame is 30 pictures - TxK at 57 a second showed 36, 2026-12-23. A miss there: that picture shown twice)
	elif kind == "txk": beat_every = maxi(1, roundi(main.museum_hz / 60.0))   # (its frames are 60 a second - a step a frame, its helper's THE GAME'S SPEED: at 120 a picture every second frame, for good)
	elif beat_every == 1 and beat_missed > beat_count / 50:
		beat_every = 2
		beat_spare = 0
	elif beat_every == 2:
		beat_spare = beat_spare + 1 if work_ms < frame_ms * 0.7 else 0
		if beat_spare >= 2:
			beat_every = 1
			beat_spare = 0
	if beat_every != was or main.tries.has("cadence"):
		print("vr_game: %s - %d of %d beats without a new picture, the game's work %.1f ms (a frame %.1f): a picture every %d frame%s" % [title, beat_missed, beat_count, work_ms, frame_ms, beat_every, "" if beat_every == 1 else "s"])
	beat_count = 0
	beat_missed = 0


func close() -> void:
	_end_unlinked()
	exhibit.close()


# A copy started that never linked (no stand-in in it, or stopped before its VR start) has no link to lose, so it
# never closes itself: under Wine (the Steam Deck) it is ended - every copy in the museum's prefix is the museum's
# (Steam's own start has its own prefix). Owner 2026-12-21: Goat Up "didn't load", the Deck "took some time to close".
# On Windows a copy may be the owner's, from Steam: left alone, as ever.
var started_once := false
var linked_once := false          # (it linked: closed by the link's end, not by us - the Deck's 19:16 log said "never linked" of both)
func _end_unlinked() -> void:
	if kind == "txk" or not started_once or exhibit.connected or linked_once or not SteamGames.wine(): return
	started_once = false
	var out := []
	Starter.run("taskkill", PackedStringArray(["/F", "/IM", _exe()]), out)
	print("vr_game: %s never linked - %s ended (%s)" % [title, _exe(), "\n".join(out).strip_edges().replace("\n", " ")])


func state_text() -> String:
	if note != "": return "%s: %s" % [title, note]
	if exhibit.asleep: return "%s: off" % title
	return "%s: %s, %d pictures%s" % [title, "linked" if exhibit.connected else "starting", exhibit.taken, " (played)" if played else ""]
