extends Node3D
# THE TEMPEST ZONE (owner's design 2026-12-16) - the Jaguar years. Out of the bedroom by its other door (the one that
# stood ajar): a short corridor lit by a bare bulb (the light that came round that door), then stairs going straight
# up. The bulb falls behind, the stairs darken to a low purple light, the music begins (Tempest 2000's own: Museum\
# audio\t2k\, rendered from the game's tunes - not in git, never shipped as is) and grows as one climbs. The stairs
# come up through the floor of A DARK PLAIN: darkness all round, a semi-reflective floor, and THE VLM - the Virtual
# Light Machine in depth (vlm_stack.gd, vlm.exe --exhibit-depth listening to the same music), enormous, its light on
# the ground. Fifty metres ahead, huge in the air and waving, Tempest 2000's own intro logo (a film of the game's
# intro: Museum\loops\t2k_logo.ogv; a dark sheet until it is recorded). Below it a small black 24" CRT television and
# an Atari Jaguar: Tempest 2000 ORIGINAL - no enhancements - in its attract mode. A (or E) by it: the game turns into
# OUR REMASTER on an ultrawide, curved 80" screen before the visitor, and is played there. L3 (E): back to the CRT.
#
# One program does both: tempest\t2k.exe as an exhibit in a 21:9 window; the link's mode (exhibit.gd want_sub: 1
# Original, 2 Remaster - src/tempest/main.cpp sets its `native` setting) switches it live; the CRT shows the 4:3
# middle of the Original picture.
#
# The plain is far above the other rooms' floors and overlaps them: main.gd hides the rest of the museum while the
# visitor is up here (hall_hidden), and this whole node is hidden unless the visitor is in the bedroom or here.
# A block-out: boxes, a curved sheet, Godot particles. Models (Museum\models\jaguar.glb, crt_tv.glb) are used where
# they exist. Tests: --x=zone (the visitor at the stair top), zonetv (at the TV), zoneplay (playing it).

const Exhibit := preload("res://exhibit.gd")
const VlmStack := preload("res://vlm_stack.gd")
const LAYER := 8                    # render layer 4, as a mask (the bedroom is 3)
const H := 2.4                      # the corridor's ceiling
const CORR := 2.4                   # the corridor, door to first step (m)
const STEPS := 40
const RUN := 0.3
const RISE := 0.19
const TOP := STEPS * RISE           # the plain's floor (7.6 m)
const W := 1.3                      # the stairs' width
const TV_AHEAD := 50.0              # the television, this far ahead of the stair top
const BANNER_W := 45.0              # the floating sign: the logo's film, and the game while it is played
const PLAY_FROM := 12.5             # the view while playing: this far in front of the sign (it nearly fills the view)
const RISE_S := 2.5                 # seconds to float up to it, and down
const DOME_AT := 25.0               # the VLM's dome: its middle this far past the stair top (half way to the Jaguar)
const FIRST_TRACK := 0              # the stairs' tune: the first of the sorted tracks (owner 2026-12-16: not tune1)
const WIN := "2048x864"             # t2k.exe's window (21:9)

var main: Node
var room3: Node
var root := ""
var x1 := 0.0                       # the bedroom's east wall (inner face)
var ez := 0.0                       # the door's middle (z)
var sx0 := 0.0                      # the first step's front, the top step's back
var sx1 := 0.0
var open_x := 0.0                   # the stairwell is open to the plain's sky from here up
var tv_at := Vector3.ZERO           # the CRT's glass, its middle
var spot := Vector3.ZERO            # where the visitor stands to play
var out_door: Node3D                # the bedroom's other door (room3's)
var door_k := 0.0
var t2k: Exhibit
var vlm: Exhibit
var stack: VlmStack
var crt_mat: ShaderMaterial
var play_k := 0.0                   # 0: the sign shows the logo, 1: the game
var logo: MeshInstance3D
var logo_mat: ShaderMaterial
var logo_film: VideoStreamPlayer
var music: AudioStreamPlayer
var tracks: Array[String] = []
var track := -1
# (the tracks load off the main thread - a 160 s WAV is ~30 MB, 156 ms read in one frame: the zone's arrival hitch,
# owner 2026-12-16. The first loads when the museum opens, the next while one plays)
var load_task := -1
var load_index := -1
var load_stream: AudioStream        # (written by the worker; read once its task is done)
var ready_index := -1
var ready_stream: AudioStream
var want_next := false              # a track is wanted and not loaded yet
var vlm_lamp: OmniLight3D
var playing := false
var dome_log_effect := -1          # (tests: --x=domelog)
var prof := {}                      # (tests: --x=prof - each part's time, us, summed: prof_text)
var plain_mat: ShaderMaterial       # the plain's floor (plain.gdshader: the dome in it and its light on it)
var fade := 1.0                     # this part's sound level (main.gd zone_k): fading out as the visitor leaves
var here := false                   # in the corridor, on the stairs or on the plain
var near_tv := false
var prompt := ""
var auto := ""
var frames := 0
var was := 0


func setup(main_: Node, room3_: Node, ud: String, port: int) -> void:
	main = main_
	room3 = room3_
	root = ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
	x1 = room3.x1
	ez = room3.out_z
	out_door = room3.out_door
	sx0 = x1 + 0.2 + CORR
	sx1 = sx0 + STEPS * RUN
	open_x = sx0 + ceilf((TOP - H) / RISE) * RUN
	tv_at = Vector3(sx1 + TV_AHEAD, TOP + 0.55 + 0.26, ez)
	spot = Vector3(tv_at.x - 2.3, TOP, ez)
	t2k = Exhibit.new("t2k", port, ud.path_join("room4_t2k"))
	t2k.program = "tempest/t2k.exe"
	t2k.program_args = PackedStringArray(["--winsize=" + WIN])
	t2k.want_sub = 1
	t2k.asleep = true
	vlm = Exhibit.new("vlm", port + 1, ud.path_join("room4_vlm"))
	vlm.program = "lightsynth/vlm.exe"
	vlm.keep_states = true
	vlm.asleep = true
	_find_music()
	vlm.program_args = PackedStringArray(["--exhibit-depth", "--winsize=640x480", "--set=auto_fx=30", "--set=auto_order=random"])
	if tracks.size() > 0: vlm.program_args.append("--music=" + tracks[FIRST_TRACK % tracks.size()].replace("/", "\\"))
	visible = false
	_build()


func _mat(colour: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	return m


func _slab(a: Vector3, b: Vector3, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = (b - a).abs()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = (a + b) / 2.0
	mi.layers = LAYER
	(parent if parent != null else self).add_child(mi)
	return mi


func _lamp(pos: Vector3, colour: Color, energy: float, reach: float, mask := LAYER) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.position = pos
	o.light_color = colour
	o.light_energy = energy
	o.omni_range = reach
	o.omni_attenuation = 1.3
	o.light_cull_mask = mask
	add_child(o)
	return o


func _model(model: String, at: Vector3, yaw: float) -> Node3D:
	var path := root.path_join("Museum/models/" + model + ".glb")
	if not FileAccess.file_exists(path): return null
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(path, state) != OK: return null
	var made := doc.generate_scene(state) as Node3D
	if made == null: return null
	made.position = at
	made.rotation.y = yaw
	add_child(made)
	for n in made.find_children("*", "MeshInstance3D", true, false): (n as MeshInstance3D).layers = LAYER
	return made


func _find_music() -> void:
	var dir := root.path_join("Museum/audio/t2k")
	for f in DirAccess.get_files_at(dir):
		if f.get_extension().to_lower() in ["wav", "ogg"]: tracks.append(dir.path_join(f))
	tracks.sort()
	if tracks.size() > 0: _load_track(FIRST_TRACK % tracks.size())


func _load_track(i: int) -> void:
	if load_task >= 0 or i == ready_index: return
	load_index = i
	var path := tracks[i]
	load_task = WorkerThreadPool.add_task(func() -> void:
		load_stream = AudioStreamOggVorbis.load_from_file(path) if path.get_extension().to_lower() == "ogg" else AudioStreamWAV.load_from_file(path))


# Each frame: a finished load is taken; a track waiting for it starts.
func _music_loads() -> void:
	if load_task >= 0 and WorkerThreadPool.is_task_completed(load_task):
		WorkerThreadPool.wait_for_task_completion(load_task)
		load_task = -1
		ready_index = load_index
		ready_stream = load_stream
		load_stream = null
		if want_next: _next_track()


# ------------------------------------------------------------------------------------------------------ building

func _build() -> void:
	var wall := _mat(Color(0.2, 0.19, 0.22))
	var floor_mat := _mat(Color(0.11, 0.1, 0.1))
	var tread := _mat(Color(0.14, 0.12, 0.15), 0.7)
	var hz := W / 2.0
	# the corridor: from the door to the first step, a bare bulb in its ceiling
	_slab(Vector3(x1, -0.2, ez - hz), Vector3(sx0, 0, ez + hz), floor_mat)
	_slab(Vector3(x1, H, ez - hz - 0.2), Vector3(sx0, H + 0.2, ez + hz + 0.2), wall)
	_slab(Vector3(x1 + 0.2, 0, ez - hz - 0.2), Vector3(sx0, H, ez - hz), wall)
	_slab(Vector3(x1 + 0.2, 0, ez + hz), Vector3(sx0, H, ez + hz + 0.2), wall)
	var bulb_at := Vector3(x1 + 1.3, H - 0.32, ez)
	var flex := _mat(Color(0.05, 0.05, 0.05))
	_slab(bulb_at + Vector3(-0.006, 0.05, -0.006), Vector3(bulb_at.x + 0.006, H, bulb_at.z + 0.006), flex)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.85, 0.6) * 2.2
	var bulb := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.04
	s.height = 0.1
	bulb.mesh = s
	bulb.material_override = glow
	bulb.position = bulb_at
	bulb.layers = LAYER
	add_child(bulb)
	_lamp(bulb_at + Vector3(0, -0.06, 0), Color(1.0, 0.8, 0.55), 0.9, 4.2, LAYER | 4)   # (the bedroom's too: round the door)
	# the stairs: each step a block from the ground, its walls, a ceiling over it until the plain's sky
	for i in STEPS:
		var xa := sx0 + i * RUN
		var top := (i + 1) * RISE
		_slab(Vector3(xa, 0, ez - hz), Vector3(xa + RUN, top, ez + hz), tread)
		var ceil_y := top + H
		var wall_top := minf(ceil_y + 0.2, TOP)
		_slab(Vector3(xa, top - RISE - 0.4, ez - hz - 0.2), Vector3(xa + RUN, wall_top, ez - hz), wall)
		_slab(Vector3(xa, top - RISE - 0.4, ez + hz), Vector3(xa + RUN, wall_top, ez + hz + 0.2), wall)
		if ceil_y + 0.2 < TOP: _slab(Vector3(xa, ceil_y, ez - hz - 0.2), Vector3(xa + RUN, ceil_y + 0.2, ez + hz + 0.2), wall)
	# the low purple light, fading as one climbs (the music takes over)
	for k in 3:
		var at := sx0 + (6 + k * 11) * RUN
		_lamp(Vector3(at, (6 + k * 11) * RISE + 2.0, ez), Color(0.5, 0.25, 0.95), [0.3, 0.16, 0.08][k], 5.0)
	# THE PLAIN: a dark floor with a sheen round the stairwell, under the whole dome (main.gd turns screen-space
	# reflections on up here for the sign and the Jaguar; the dome is see-through, so plain.gdshader reflects it itself)
	# (owner 2026-12-16: the VLM's dome in it, like fireworks reflected, and its light on it - plain.gdshader)
	plain_mat = ShaderMaterial.new()
	plain_mat.shader = load("res://plain.gdshader") as Shader
	plain_mat.set_shader_parameter("picture", vlm.picture)
	plain_mat.set_shader_parameter("dome_centre", Vector3(sx1 + DOME_AT, TOP, ez))
	plain_mat.set_shader_parameter("dome_r", sqrt(stack.dome_near * stack.dome_far) if stack != null else 85.0)
	var plain := plain_mat
	var hole := hz + 0.2
	var reach := 200.0   # (under the VLM's whole dome)
	_slab(Vector3(sx1 + DOME_AT - reach, TOP - 0.2, ez + hole), Vector3(sx1 + DOME_AT + reach, TOP, ez + reach), plain)
	_slab(Vector3(sx1 + DOME_AT - reach, TOP - 0.2, ez - reach), Vector3(sx1 + DOME_AT + reach, TOP, ez - hole), plain)
	_slab(Vector3(sx1, TOP - 0.2, ez - hole), Vector3(sx1 + DOME_AT + reach, TOP, ez + hole), plain)
	_slab(Vector3(sx1 + DOME_AT - reach, TOP - 0.2, ez - hole), Vector3(open_x, TOP, ez + hole), plain)
	var rim := _mat(Color(0.3, 0.2, 0.45), 0.4)   # (a low lip round the opening, so it reads in the dark)
	_slab(Vector3(open_x, TOP, ez - hole - 0.06), Vector3(sx1, TOP + 0.05, ez - hole), rim)
	_slab(Vector3(open_x, TOP, ez + hole), Vector3(sx1, TOP + 0.05, ez + hole + 0.06), rim)
	_slab(Vector3(open_x - 0.06, TOP, ez - hole - 0.06), Vector3(open_x, TOP + 0.05, ez + hole + 0.06), rim)
	_build_vlm()
	_build_logo()
	_build_tv()


# The VLM, the sky: a dome over the plain (vlm_stack.gd's dome), its middle half way to the Jaguar - the picture's
# middle overhead, its edges at the horizon all round, its slices shells from 40 to 180 m.
func _build_vlm() -> void:
	# (owner 2026-12-16: the sky a dome, the VLM over all of it in depth - vlm_stack.gd's dome; before, a sheet
	# 144 x 108 m, 210 m off)
	stack = VlmStack.new()
	stack.dome = true
	stack.seat = 9.0
	stack.age_step = 0.06
	stack.position = Vector3(sx1 + DOME_AT, TOP, ez)
	add_child(stack)
	stack.mesh_instance.layers = LAYER
	vlm_lamp = _lamp(Vector3(stack.position.x, TOP + 30.0, stack.position.z), Color(0.6, 0.3, 1.0), 0.0, 260.0)
	vlm_lamp.omni_attenuation = 0.8


# The logo: Tempest 2000's own intro, filmed from the game (Museum\loops\t2k_logo.ogv), on a sheet that waves.
func _build_logo() -> void:
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(BANNER_W, BANNER_W * 864.0 / 2048.0)   # (21:9, the game's window; the logo shows its top 74% - _sheet)
	sheet.subdivide_width = 48
	sheet.subdivide_depth = 24
	sheet.orientation = PlaneMesh.FACE_X
	logo = MeshInstance3D.new()
	logo.mesh = sheet
	logo.layers = LAYER
	logo.position = Vector3(tv_at.x + 14.0, TOP + 13.0, ez)
	logo.rotation.y = PI   # (its face to the stairs: -x)
	logo.scale.y = 0.74
	logo_mat = ShaderMaterial.new()
	logo_mat.shader = load("res://logo_sheet.gdshader") as Shader
	logo.material_override = logo_mat
	add_child(logo)
	var film := root.path_join("Museum/loops/t2k_logo.ogv")
	if FileAccess.file_exists(film):
		logo_film = VideoStreamPlayer.new()
		var vs := VideoStreamTheora.new()
		vs.file = film
		logo_film.stream = vs
		logo_film.loop = true
		logo_film.volume_db = -80.0
		logo_film.visible = false
		add_child(logo_film)
		logo_mat.set_shader_parameter("lit", 1.0)
	else:
		logo_mat.set_shader_parameter("lit", 0.0)
		logo.visible = false   # (no film yet: nothing - the dark stays dark)


# The 24" black CRT on a low table, the Jaguar beside it; its glass shows the Original picture's 4:3 middle.
func _build_tv() -> void:
	var black := _mat(Color(0.03, 0.03, 0.035), 0.5)
	var table_top := TOP + 0.55
	var tx := tv_at.x + 0.2   # (the TV's middle, front to back)
	_slab(Vector3(tx - 0.35, TOP, ez - 0.6), Vector3(tx + 0.35, table_top, ez + 0.6), _mat(Color(0.06, 0.05, 0.06), 0.6))
	var tv := _model("crt_tv", Vector3(tx, table_top, ez), -PI / 2.0)
	if tv == null:
		_slab(Vector3(tx - 0.24, table_top, ez - 0.31), Vector3(tx + 0.24, table_top + 0.5, ez + 0.31), black)
		_slab(Vector3(tx - 0.27, table_top + 0.02, ez - 0.29), Vector3(tx - 0.24, table_top + 0.48, ez + 0.29), black)
	var jag := _model("jaguar", Vector3(tx - 0.05, table_top, ez + 0.47), -PI / 2.0)
	if jag == null:
		_slab(Vector3(tx - 0.16, table_top, ez + 0.37), Vector3(tx + 0.07, table_top + 0.065, ez + 0.58), black)
		_slab(Vector3(tx - 0.03, table_top + 0.065, ez + 0.43), Vector3(tx + 0.03, table_top + 0.07, ez + 0.52), _mat(Color(0.4, 0.05, 0.05), 0.4))
	var glass := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.49, 0.3675)
	glass.mesh = q
	glass.layers = LAYER
	glass.position = Vector3(tx - 0.275, tv_at.y, ez)
	glass.rotation.y = -PI / 2.0   # (its face to -x)
	crt_mat = ShaderMaterial.new()
	crt_mat.shader = load("res://crt_glass.gdshader") as Shader
	crt_mat.set_shader_parameter("picture", t2k.picture)
	crt_mat.set_shader_parameter("u0", 0.0)   # (t2k.exe sends the CRT only the Original's 4:3 middle - _crt_crop)
	crt_mat.set_shader_parameter("u1", 1.0)
	glass.material_override = crt_mat
	add_child(glass)
	tv_at.x = glass.position.x
	_lamp(Vector3(tv_at.x - 0.5, tv_at.y, ez), Color(0.4, 0.5, 1.0), 0.25, 3.0)   # (the glass's glow on the floor)


# ------------------------------------------------------------------------------------------------------- where

# Where the visitor's feet are (y) at a place: the corridor and the bedroom 0, the stairs a smooth slope (the steps
# are drawn; the view glides), the plain TOP. `y` is where they were: the plain lies over the other rooms.
func floor_y(p: Vector3) -> float:
	if absf(p.z - ez) < W / 2.0 + 0.1 and p.x >= sx0 and p.x <= sx1:
		return clampf((p.x - sx0) / RUN * RISE, 0.0, TOP)
	if p.y > TOP - 1.0: return TOP
	return 0.0


# On the stairs or the plain: the Tempest Zone is the part of the museum that runs (main.gd zones).
func stairs_or_up(p: Vector3) -> bool:
	return up(p) or (absf(p.z - ez) < W / 2.0 + 0.1 and p.x >= sx0 - 0.1 and p.x <= sx1 + 1.0)


# Up here: the rest of the museum is hidden, and only this is walked in.
func up(p: Vector3) -> bool:
	return p.y > 1.2


func contains(p: Vector3) -> bool:
	if up(p): return true
	return absf(p.z - ez) < W / 2.0 + 0.3 and p.x > x1 + 0.05 and p.x < sx1 + 0.5


func allowed(p: Vector3) -> bool:
	var hz := W / 2.0 - 0.3
	if p.x >= x1 - 0.35 and p.x <= x1 + 0.4 and absf(p.z - ez) < 0.3: return door_k > 0.6     # (the doorway)
	if p.x > x1 + 0.4 and p.x <= sx1 + 0.6 and absf(p.z - ez) < hz:                           # the corridor, the stairs
		return p.y > TOP - 1.0 or p.x <= sx1
	if not up(p) or p.y < TOP - 1.0: return false
	if p.x < sx1 - 40.0 or p.x > sx1 + 100.0 or absf(p.z - ez) > 50.0: return false             # (the plain's edges)
	if p.x > open_x - 0.6 and p.x < sx1 and absf(p.z - ez) < W / 2.0 + 0.5: return false       # (the stairwell's opening)
	if p.x > tv_at.x - 0.15 and p.x < tv_at.x + 0.9 and absf(p.z - ez) < 0.9: return false     # (the TV's table)
	return true


func busy() -> bool:
	return playing


# Where the view belongs while playing: [position, yaw, pitch] - up in the air before the sign (main.gd floats it
# there in RISE_S). The camera's spot, not the feet's: main.gd adds no eye height to a pose.
func pose() -> Array:
	return [logo.position + Vector3(-PLAY_FROM, 0, 0), -PI / 2.0, 0.0]


func use(p: Vector3, _yaw: float, _pitch: float) -> bool:
	if not visible or playing or not near_tv: return false
	_play(true)
	return true


func put_down() -> void:
	if playing: _play(false)


func _play(on: bool) -> void:
	playing = on
	t2k.want_sub = 2 if on else 1
	if on:
		main.player_pos = spot
		main.yaw = -PI / 2.0
		main.pitch = 0.0
		main._begin_move(RISE_S)
	else:
		t2k.sleep()   # (back to its attract mode: the program starts again)
		t2k.wake()
		main.player_pos = spot
		main.pitch = 0.15
		main._begin_move(RISE_S)


# ------------------------------------------------------------------------------------------------- every frame

func update(delta: float, p: Vector3, pad: Array, hz: float, active := true) -> void:
	frames += 1
	_tests()
	here = contains(p)
	visible = here or room3.inside(p)
	# the bedroom's other door opens as the visitor comes (either side)
	var near_door := Vector2(p.x - x1, p.z - ez).length() < 2.2 and p.y < 1.0
	door_k = move_toward(door_k, 1.0 if near_door else 0.0, delta * 1.6)
	out_door.rotation.y = -PI / 2.0 + lerpf(0.32, 1.65, smoothstep(0.0, 1.0, door_k))
	# the programs: on only while this is the museum's running part (main.gd zones: from the stairs up)
	if active:
		var tw := Time.get_ticks_usec()
		if t2k.asleep:
			t2k.wake()
			if main.tries.has("prof"): print("prof: t2k wake %.1f ms" % ((Time.get_ticks_usec() - tw) / 1000.0))
		tw = Time.get_ticks_usec()
		if vlm.asleep and tracks.size() > 0:
			vlm.wake()
			if main.tries.has("prof"): print("prof: vlm wake %.1f ms" % ((Time.get_ticks_usec() - tw) / 1000.0))
	elif not t2k.asleep:
		t2k.sleep()
		vlm.sleep()
	near_tv = up(p) and Vector2(p.x - tv_at.x, p.z - ez).length() < 3.2
	prompt = ""
	if playing: prompt = "Tempest 2000 - our Remaster      Back (Backspace): its menu      Click the left stick (E): back to the Jaguar"
	elif near_tv: prompt = "Tempest 2000 on the Jaguar, as it was      A (or E): play it"
	# the music: from the stairs' middle up, louder as one climbs; down while the game is played (it has its own)
	# (owner 2026-12-16: one track, very quietly from just through the bedroom's door, full by the top of the stairs)
	var want := lerpf(0.03, 1.0, smoothstep(0.0, TOP, p.y)) * fade if contains(p) and active else 0.0
	if playing: want *= 0.0
	_music(delta, want)
	# the Jaguar's program
	var t0 := Time.get_ticks_usec()
	var buttons: int = pad[0]
	was = buttons
	if not t2k.asleep:
		t2k.poll()
		# (owner 2026-12-16: the stairs' tune is the only music until the game is played - then the game's sound, the
		# tune gone; t2k.exe applies this - volume.cpp SetMuseum)
		t2k.volume = int(255.0 * fade) if playing else 0
		t2k.send_tick(buttons if playing else 0, pad[1] if playing else [0, 0, 0, 0, 0, 0], playing, hz)
		if t2k.lost:
			t2k.lost = false
			if playing: _play(false)
		# (never waited for, even while played - owner 2026-12-16, "performance is super rough": waiting for each picture
		# held the museum ~8 ms a frame, 66 fps on average with dips to 11; taking the newest picture that has come, 109.
		# The picture is at most one museum frame later. --x=t2kwait: the old way, to compare)
		t2k.receive(6500 if playing and main.tries.has("t2kwait") else 0)
	_crt_crop()
	var t1 := Time.get_ticks_usec()
	# the VLM: its slices to the stack, its light to the floor and the particles
	if not vlm.asleep:
		vlm.poll()
		vlm.send_tick(0, [0, 0, 0, 0, 0, 0], false, hz)
		vlm.receive(0)
		var tf := Time.get_ticks_usec()
		for st in vlm.states: stack.feed(st)
		prof.feed = prof.get("feed", 0) + Time.get_ticks_usec() - tf
		vlm.states.clear()
		if main.tries.has("domelog") and not stack.last.is_empty() and (stack.fed % 90 == 0 or stack.last.effect != dome_log_effect):   # (tests: the dome's evening out)
			dome_log_effect = stack.last.effect
			print("dome: effect %d bank %d  its depth %.2f .. %.2f (spread %.2f) -> near .. far" % [stack.last.effect, stack.last.bank, stack.dome_lo, stack.dome_hi, stack.dome_hi - stack.dome_lo])
	var t2 := Time.get_ticks_usec()
	var c: Color = stack.light
	vlm_lamp.light_color = Color(c.r, c.g, c.b).lerp(Color(0.6, 0.3, 1.0), 0.2)
	vlm_lamp.light_energy = lerpf(vlm_lamp.light_energy, 2.5 + 10.0 * c.get_luminance(), minf(1.0, delta * 8.0))
	# THE SIGN: the logo's film, or - while played (owner 2026-12-16) - the game itself, cut out the same way (its
	# black left out); the logo's crop opens to the whole picture and the waving calms (it is hard to play on a flag)
	play_k = move_toward(play_k, 1.0 if playing else 0.0, delta / 1.2)
	var k := smoothstep(0.0, 1.0, play_k)
	logo_mat.set_shader_parameter("v1", lerpf(0.74, 1.0, k))
	logo.scale.y = lerpf(0.74, 1.0, k)   # (the sheet's height)
	logo_mat.set_shader_parameter("wave", lerpf(1.0, 0.15, k))
	logo.visible = logo_film != null or playing
	if playing and t2k.pic_w > 0:
		logo_mat.set_shader_parameter("picture", t2k.picture)
		logo_mat.set_shader_parameter("lit", 1.0)
	elif logo_film != null:
		if active and not logo_film.is_playing(): logo_film.play()
		elif not active and logo_film.is_playing(): logo_film.stop()
		var tex := logo_film.get_video_texture()
		if tex != null: logo_mat.set_shader_parameter("picture", tex)
	logo_mat.set_shader_parameter("time", frames / 60.0)
	var t3 := Time.get_ticks_usec()
	if main.tries.has("prof") and music != null and music.playing and frames % 60 == 0: print("prof: music %.0f dB at frame %d, x %.1f y %.1f%s" % [music.volume_db, frames, p.x, p.y, " (played)" if playing else ""])
	if frames > 600:
		prof.t2k = prof.get("t2k", 0) + t1 - t0
		prof.vlm = prof.get("vlm", 0) + t2 - t1
		prof.sign = prof.get("sign", 0) + t3 - t2
		prof.n = prof.get("n", 0) + 1


# The CRT shows the Original's 4:3: t2k.exe sends just that, at half size, while the game is on the CRT (main.cpp,
# THE MUSEUM: 1 MB a frame, not 7); a wide picture (Remaster, while played or for a moment after) its 4:3 middle.
func _crt_crop() -> void:
	if t2k.pic_w <= 0: return
	var f := clampf(float(t2k.pic_h) * 4.0 / 3.0 / float(t2k.pic_w), 0.0, 1.0)
	crt_mat.set_shader_parameter("u0", 0.5 - f / 2.0)
	crt_mat.set_shader_parameter("u1", 0.5 + f / 2.0)


func _music(delta: float, want: float) -> void:
	if tracks.is_empty(): return
	_music_loads()
	if music == null:
		music = AudioStreamPlayer.new()
		add_child(music)
		music.finished.connect(func() -> void:
			if main.tries.has("prof"): print("prof: track finished at frame %d" % frames)
			_next_track())
	if want > 0.001 and not music.playing and not want_next:
		if track >= 0 and music.stream != null:   # (back again: the same track from its start, not the next)
			music.volume_db = -80.0   # (from silence: _music brings it up)
			music.play()
		else: _next_track()
	var now := db_to_linear(music.volume_db) if music.playing else 0.0
	now = move_toward(now, want, delta * (2.0 if playing else 0.5))   # (out in half a second when the game starts)
	music.volume_db = linear_to_db(maxf(now, 0.0001))
	if want <= 0.001 and now <= 0.001 and music.playing: music.stop()


func _next_track() -> void:
	var next := (FIRST_TRACK % tracks.size()) if track < 0 else (track + 1) % tracks.size()
	if ready_index != next:   # (not loaded yet: it starts when it is - _music_loads)
		want_next = true
		_load_track(next)
		return
	want_next = false
	track = next
	if main.tries.has("prof"): print("prof: track %d starts at frame %d, x %.2f (the door %.2f), y %.2f" % [next, frames, main.player_pos.x, x1, main.player_pos.y])
	var path := tracks[track]
	music.stream = ready_stream
	if not music.playing: music.volume_db = -80.0   # (from silence, not a loud first frame: _music brings it up)
	music.play()
	if tracks.size() > 1:   # (the one after, while this plays)
		_load_track((track + 1) % tracks.size())
	if vlm != null and not vlm.asleep:   # (the VLM listens to the same tune: started again on it)
		vlm.program_args = PackedStringArray(["--exhibit-depth", "--winsize=640x480", "--set=auto_fx=30", "--set=auto_order=random", "--music=" + path.replace("/", "\\")])
		vlm.sleep()
		vlm.wake()


func _tests() -> void:
	if main.tries.has("nexttrack") and frames == 900 and music != null: _next_track()   # (tests: a track change)
	if auto == "": return
	if frames == 2:
		main.player_pos = Vector3(sx1 + 1.0, TOP, ez) if auto == "zone" else Vector3(tv_at.x - 2.5, TOP, ez)
		main.yaw = -PI / 2.0
		main.pitch = 0.05
	if auto == "zoneplay" and frames == 240: _play(true)


# (tests) Each part's time per frame, on average after frame 600.
func prof_text() -> String:
	var n: int = maxi(1, prof.get("n", 0))
	var t := "zone parts (ms a frame):"
	for k in ["t2k", "vlm", "feed", "sign"]: t += " %s %.2f" % [k, prof.get(k, 0) / 1000.0 / n]
	return t


func close() -> void:
	t2k.close()
	vlm.close()


func state_text() -> String:
	return "room 4: %s   the Jaguar %s%s   the VLM %s, %d slices   music %s" % ["here" if here else "away",
		"off" if t2k.asleep else "on, %d pictures" % t2k.taken, " (played)" if playing else "",
		"off" if vlm.asleep else "on", stack.fed, "none" if tracks.is_empty() else "%d / %d" % [track + 1, tracks.size()]] + ("\n  the Jaguar's link: " + t2k.stats_text() if not t2k.asleep else "")
