extends Node3D

const Geom := preload("res://geom.gd")
const Look := preload("res://look.gd")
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
const Station := preload("res://station.gd")
# ALL THE TEMPESTS (owner 2026-12-17): Tempest 2000 in the middle as it was; Tempest 3000 to the left (up from room5.gd's
# T3K room) and Tempest 4000 to the right, each its machine on the plain and its own sign above (station.gd); TxK's
# Vita on a plinth in the middle of the plain, on the way to the Jaguar (vita.gd). The dome is the VLM's; at Tempest
# 3000's station its cousin VLM2 takes it over.
const SIDE_ANGLE := 80.0            # the side stations: this far round the dome's middle from Tempest 2000 (degrees;
# owner 2026-12-17 - was 30 m either side, the lightsynths' hand-over too near): as far out as the Jaguar's TV, their
# signs as far as its sign, both facing the middle
const PLINTH_AHEAD := 22.0          # the Vita's plinth: this far from the stair top
const T4K_APP := "688140"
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
const PLAY_FROM := 13.5             # the view while playing: this far in front of the sign (it nearly fills the view;
                                    # owner 2026-12-17: a metre further back than the first 12.5)
# R3 / Tab while played (owner 2026-12-17): the first view; back to take in the whole 21:9 sign; from the ground,
# a little further back still, looking up at it
const VIEWS := ["Close", "The whole screen", "From the ground"]
const WHOLE_MARGIN := 1.04          # (the whole screen: this much more than its width in the view)
const GROUND_BACK := 1.5            # (from the ground: this much further back than the whole screen's view ...)
const GROUND_EYE := 0.45            # (... the eye this high off the plain)
const BACKING := Vector2(1.18, 1.15) # THE BACKING while played (owner 2026-12-17): pure black behind the sign, this much
                                    # wider and taller than it - and down to the plain (no gap under it): the game against
                                    # black, not the dome's edge on the floor
const RISE_S := 2.5                 # seconds to float up to it, and down
const DOME_AT := 25.0               # the VLM's dome: its middle this far past the stair top (half way to the Jaguar)
const FIRST_TRACK := 0              # the stairs' tune: the first of the sorted tracks (owner 2026-12-16: not tune1)
const WIN := "2048x864"             # t2k.exe's window (21:9)
const TV_TABLE := 1.15              # the CRT's table (owner 2026-12-16: two feet higher than the first 0.55)
const SHELLS := Vector2(54.0, 166.0) # the dome's nearest and furthest shells (owner 2026-12-16: the 3D 20% less, 40..180 before)
# The cartridges on the round table beside the Jaguar (owner 2026-12-16): looked at and pressed (A, E or a click),
# that game on the big sign as Tempest is; otherwise Tempest. [id, its name, the label's colour, the program, its args]
const CARTS := [
	["d2k", "Defender 2000", Color(0.85, 0.25, 0.1), "d2k.exe", ["Atari/Defender 2000 (1996).jag", "--winsize=1152x864"]],
	["t2500", "Tempest 2500, or Space Horse", Color(1.0, 0.16, 0.86), "tempest/t2k_native.exe", ["Tempest/Tempest 2000 (1994).jag", "--t2500"]],
]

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
var carts: Array[Exhibit] = []      # CARTS' programs (asleep until played)
var cart_at: Array[Vector3] = []    # ... their cartridges on the table
var game := -1                      # what is played on the sign: -1 Tempest (t2k), else a CARTS index
var aimed := -1                     # what pressing A would play: -1 Tempest, else a CARTS index
var glow: MeshInstance3D            # the CRT++ sky (vlm_glow.gdshader) and its mirror
var glow_mirror: MeshInstance3D
var glow_mats: Array[ShaderMaterial] = []
var dn0 := 0.0                       # the stairs down (room5.gd): their top step's front, 6 ft behind the TV's table
var dn_open := 0.0                    # ... the plain open over them to here (then their roof is under it)
var round_at := Vector3.ZERO        # the round table's foot
var vlm_k := 1.0                    # the VLM's level: down to nothing while a game is played (owner 2026-12-16)
var stack: VlmStack
var crt_mat: ShaderMaterial
var play_k := 0.0                   # 0: the sign shows the logo, 1: the game
var logo: MeshInstance3D
var logo_mat: ShaderMaterial
var logo_film: VideoStreamPlayer
var tv_film: VideoStreamPlayer      # Tempest 2000's attract mode, filmed (Museum\loops\t2k_attract.ogv): the TV's picture until the game is played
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
var view := 0                       # (VIEWS)
var backing: MeshInstance3D
var backing_mat: ShaderMaterial
var stations: Array = []            # station.gd: Tempest 3000 (left), Tempest 4000 (right)
var plinth_top := Vector3.ZERO      # the Vita's place (vita.gd)
var vlm2: Exhibit                   # THE DOME AT TEMPEST 3000 (owner 2026-12-17: "T3K could take over the dome with its VLM2
var vlm2_dome: MeshInstance3D       # cousin"): VLM2's picture on a hemisphere round the plain, in while T3K's station
var stack2: VlmStack                # VLM-2 IN DEPTH (owner 2026-12-17: "give VLM2 a 3d effect in the dome as well"): its
# slices (vlm2.exe --exhibit-depth, vlm2_depth.h) as the VLM's sky's, the same dome; its CRT++ glow behind them
var glow2: Array[MeshInstance3D] = []
var glow2_mats: Array[ShaderMaterial] = []
var vlm2_mat: ShaderMaterial        # (the flat dome: till its first slice comes, or --x=flatvlm2)
# leads (the VLM out), its effect the tunnel's (room5.gd TUBE_EFFECT)
var vlm2_k := 0.0
var vlm2_idle := 0.0
# THE LIGHTSYNTHS' CONTROL (owner 2026-12-17: "a general control on X anywhere in the room"): X on the plain (1 m past
# the stairs' top) - the visitor stands still (the right stick still looks); the d-pad steps the lightsynth's effects,
# LB / RB which one (the VLM / VLM-2 - the dome shows it while it is set), the left stick plays it, Y an effect at
# random; X again leaves. What was set is that lightsynth's own look from then on (tempest_zone.cfg: vlm / vlm2 chosen -
# no more changes by itself), but WHICH one is up is the place's (owner 2026-12-17: "each machine gets its look"):
# VLM-2 while Tempest 3000's station leads, the VLM everywhere else - never both at once.
# The pad goes to the lightsynth's own controls (vlm_menu.cpp / vlm2_menu.cpp: d-pad, Y = random, the left stick =
# the VLM's interactor / VLM-2's joystick); the right stick is kept from it (VLM-2 adds both sticks).
var synth := false                  # the mode is on
var synth_sel := 0                  # 0 the VLM, 1 VLM-2
var synth_pad: Array = [0, [0, 0, 0, 0, 0, 0]]   # (main.gd: the visitor's d-pad, Y and left stick, while on)
var vlm_chosen := false             # the VLM's look set here: it no longer changes by itself (its saved effect)
var vlm2_chosen := false            # VLM-2's set here: it starts on its own last effect, not the tunnel's 51
var synth_touched := [false, false] # (this time in the mode: the pad has moved that one)
var museum_dir := ""                # the museum's own folder (main.gd's ud: userdata\museum, or a test's --userdata)
var vlm_music := ""                 # the tune the VLM hears (its arguments made again when it starts again)
const VLM2_R := 95.0
const VLM2_SHADER := """shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never, fog_disabled, shadows_disabled;
uniform sampler2D picture : source_color, filter_linear;
uniform float gain = 0.0;
varying vec3 dir;
void vertex() { dir = normalize(VERTEX); }
void fragment() {
	float u = atan(dir.z, dir.x) / 6.2831853 * 3.0;           // (three times round)
	float elev = asin(clamp(dir.y, 0.0, 1.0)) / 1.5707963;    // 0 at the horizon, 1 overhead
	vec2 uv = vec2(abs(fract(u * 0.5) * 2.0 - 1.0), 1.0 - elev);   // (mirrored: no seams)
	vec3 c = texture(picture, uv * vec2(0.86, 0.86) + vec2(0.07)).rgb;   // (the picture's middle: its edges are dark)
	ALBEDO = c * gain * smoothstep(0.0, 0.12, elev) * (1.0 - 0.5 * smoothstep(0.7, 1.0, elev));
}
"""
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
	museum_dir = ud
	root = ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
	x1 = room3.x1
	ez = room3.out_z
	out_door = room3.out_door
	sx0 = x1 + 0.2 + CORR
	sx1 = sx0 + STEPS * RUN
	open_x = sx0 + (TOP - 0.4 - RISE - H) * RUN / RISE   # (where the roof's slope meets the plain's underside)
	tv_at = Vector3(sx1 + TV_AHEAD, TOP + TV_TABLE + 0.26, ez)
	dn0 = tv_at.x + 0.2 + 0.35 + 1.8   # (the TV's table's back, then 6 ft - owner 2026-12-16)
	dn_open = dn0 + (H - RISE + 0.4) * RUN / RISE   # (where the down stairs' roof meets the plain's underside: room5.gd)
	spot = Vector3(tv_at.x - 2.3, TOP, ez)
	t2k = Exhibit.new("t2k", port, ud.path_join("room4_t2k"))
	t2k.program = "tempest/t2k.exe"
	t2k.program_args = PackedStringArray(["--winsize=" + WIN])
	if main.tries.has("t2klog"): t2k.program_args.append("--from-launcher")   # (tests: its stderr to <its userdata>\logs\)
	t2k.want_sub = 1
	t2k.asleep = true
	vlm = Exhibit.new("vlm", port + 1, ud.path_join("room4_vlm"))
	vlm.program = "lightsynth/vlm.exe"
	vlm.keep_states = true
	vlm.asleep = true
	_find_music()
	_load_sky()
	for i in CARTS.size():
		var c: Array = CARTS[i]
		var ex := Exhibit.new(c[0], port + 2 + i, ud.path_join("room4_" + c[0]))
		ex.program = c[3]
		var args := PackedStringArray()
		for a: String in c[4]: args.append(root.path_join(a).replace("/", "\\") if a.contains("/") else a)
		ex.program_args = args
		ex.asleep = true
		carts.append(ex)
	if tracks.size() > 0: vlm_music = tracks[FIRST_TRACK % tracks.size()]
	vlm.program_args = _vlm_args()
	visible = false
	_build()
	_build_stations(ud, port)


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
	# (the overhaul: the house goes on - the bedroom's paper and carpet along the landing and up the stairs, where
	# the bulb's light gives out and the purple takes over)
	var wall := Look.surface("wallpaper_a", Color(0.84, 0.78, 0.64), 1.2, true, 1.0, 1.6)
	var floor_mat := Look.surface("carpet_16", Color(0.5, 0.36, 0.27), 0.9)
	var tread := floor_mat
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
	Look.omni(self, bulb_at + Vector3(0, -0.06, 0), Color(1.0, 0.8, 0.55), 1.4, 6.0, LAYER | 4)   # (the bedroom's too: round the door; shadows - the door's edge cuts it)
	# the stairs: the steps one solid, each wall one piece, the roof one flat slope (H over the steps' fronts) up to
	# where it meets the plain's underside - the opening (open_x) from there (geom.gd; owner 2026-12-16: "a flat
	# diagonal plane rather than the stair pieces")
	Geom.solid(self, Geom.flight(sx0, 0.0, RUN, RISE, STEPS), ez - hz, ez + hz, tread, LAYER)
	var roof0 := RISE + H
	for side in [-1.0, 1.0]:
		var walls := PackedVector2Array([Vector2(sx0, 0), Vector2(sx1, 0), Vector2(sx1, TOP), Vector2(open_x, TOP),
			Vector2(open_x, TOP - 0.4), Vector2(sx0, roof0)])
		var za: float = ez - hz - 0.2 if side < 0 else ez + hz
		Geom.solid(self, walls, za, za + 0.2, wall, LAYER)
	Geom.solid(self, PackedVector2Array([Vector2(sx0, roof0), Vector2(open_x, TOP - 0.4), Vector2(open_x, TOP - 0.2),
		Vector2(sx0, roof0 + 0.2)]), ez - hz - 0.2, ez + hz + 0.2, wall, LAYER)
	# the low purple light, fading as one climbs (the music takes over)
	for k in 3:
		var at := sx0 + (6 + k * 11) * RUN
		_lamp(Vector3(at, (6 + k * 11) * RISE + 2.0, ez), Color(0.5, 0.25, 0.95), [0.3, 0.16, 0.08][k], 5.0)
	# THE PLAIN: a dark floor with a sheen round the stairwell, under the whole dome (main.gd turns screen-space
	# reflections on up here for the sign and the Jaguar; the dome is see-through, so plain.gdshader reflects it itself)
	# (owner 2026-12-16: the VLM's dome in it, like fireworks reflected, and its light on it - plain.gdshader)
	plain_mat = ShaderMaterial.new()
	plain_mat.shader = load("res://plain.gdshader") as Shader
	var plain := plain_mat
	var hole := hz + 0.2
	var rim_down := _mat(Color(0.3, 0.2, 0.45), 0.4)
	var reach := 200.0   # (under the VLM's whole dome)
	_slab(Vector3(sx1 + DOME_AT - reach, TOP - 0.2, ez + hole), Vector3(sx1 + DOME_AT + reach, TOP, ez + reach), plain)
	_slab(Vector3(sx1 + DOME_AT - reach, TOP - 0.2, ez - reach), Vector3(sx1 + DOME_AT + reach, TOP, ez - hole), plain)
	_slab(Vector3(sx1, TOP - 0.2, ez - hole), Vector3(dn0, TOP, ez + hole), plain)
	_slab(Vector3(dn_open, TOP - 0.2, ez - hole), Vector3(sx1 + DOME_AT + reach, TOP, ez + hole), plain)
	_slab(Vector3(dn0, TOP, ez - hole - 0.06), Vector3(dn_open, TOP + 0.05, ez - hole), rim_down)
	_slab(Vector3(dn0, TOP, ez + hole), Vector3(dn_open, TOP + 0.05, ez + hole + 0.06), rim_down)
	_slab(Vector3(dn_open, TOP, ez - hole - 0.06), Vector3(dn_open + 0.06, TOP + 0.05, ez + hole + 0.06), rim_down)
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
	stack.mirror = not main.tries.has("nomirror")   # (the dome in the floor - vlm_stack.gd mirror, plain.gdshader)
	stack.seat = 9.0
	stack.dome_near = SHELLS.x
	stack.dome_far = SHELLS.y
	stack.age_step = 0.06
	stack.position = Vector3(sx1 + DOME_AT, TOP, ez)
	add_child(stack)
	stack.mesh_instance.layers = LAYER
	if stack.mirror_instance != null: stack.mirror_instance.layers = LAYER
	vlm_lamp = _lamp(Vector3(stack.position.x, TOP + 30.0, stack.position.z), Color(0.6, 0.3, 1.0), 0.0, 260.0)
	if main.tries.has("noglow"): return   # (tests: the dome without its CRT++ sky)
	var made := _glow(vlm.picture, glow_mats)
	glow = made[0]
	glow_mirror = made[1]
	vlm_lamp.omni_attenuation = 0.8
	vlm_lamp.light_volumetric_fog_energy = 3.0   # (the zone's fog - main.gd _fog: the VLM's colours in the haze)


# A lightsynth's CRT++ sky (vlm_glow.gdshader): its own picture over the dome's far shell, and in the floor. Its
# materials go into mats; returns [the dome's, the mirror's].
func _glow(picture: Texture2D, mats: Array[ShaderMaterial]) -> Array[MeshInstance3D]:
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(1, 1)
	sheet.subdivide_width = 47
	sheet.subdivide_depth = 47
	var shader := load("res://vlm_glow.gdshader") as Shader
	var out: Array[MeshInstance3D] = []
	for mirrored in [false, true]:
		var m := ShaderMaterial.new()
		if mirrored:
			var sh := Shader.new()
			sh.code = shader.code.replace("render_mode unshaded, cull_disabled, depth_draw_never, blend_add;",
					"render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, blend_add;\nstencil_mode read, compare_equal, 1;\n#define MIRROR")
			m.shader = sh
		else:
			m.shader = shader
		m.set_shader_parameter("picture", picture)
		m.set_shader_parameter("radius", SHELLS.y * 1.03)
		m.set_shader_parameter("dome_height", stack.dome_height)
		var mi := MeshInstance3D.new()
		mi.mesh = sheet
		mi.material_override = m
		mi.layers = LAYER
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-1, -1, -1) * SHELLS.y * 1.1, Vector3(2, 2, 2) * SHELLS.y * 1.1)
		mi.position = stack.position
		add_child(mi)
		mats.append(m)
		out.append(mi)
	return out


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
	logo_mat.render_priority = 100   # (after the VLM's marks and sky: on top - logo_sheet.gdshader)
	logo.material_override = logo_mat
	add_child(logo)
	# the backing: pure black, unlit and out of the fog, a little behind the sign; seen only while played
	var bq := PlaneMesh.new()
	var sign_h := BANNER_W * 864.0 / 2048.0
	var b_top := logo.position.y + sign_h * BACKING.y / 2.0
	var b_bottom := TOP - 0.05   # (into the plain: no gap under it)
	bq.size = Vector2(BANNER_W * BACKING.x, b_top - b_bottom)
	bq.orientation = PlaneMesh.FACE_X
	backing = MeshInstance3D.new()
	backing.mesh = bq
	backing.layers = LAYER
	backing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	backing.position = Vector3(logo.position.x + 1.5, (b_top + b_bottom) / 2.0, logo.position.z)
	backing.rotation.y = PI
	backing_mat = ShaderMaterial.new()
	var bs := Shader.new()
	bs.code = "shader_type spatial;\nrender_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;\nuniform float shown = 0.0;\nvoid fragment() {\n\tALBEDO = vec3(0.0);\n\tALPHA = shown;\n}\n"
	backing_mat.shader = bs
	backing_mat.render_priority = 99   # (before the sign: logo_mat's 100)
	backing.material_override = backing_mat
	backing.visible = false
	add_child(backing)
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
	# THE TV'S FILM (owner 2026-12-18: "fake it for all of them with video on the monitor to save on performance, this
	# is a heavy room"): the Jaguar's own attract mode, filmed - t2k.exe runs only while Tempest 2000 is played.
	# Without the film the game runs whenever the visitor is in the zone, as it did.
	#   Godot --path src\museum res://record.tscn --write-movie Museum\loops\t2k_attract.ogv --fixed-fps 60 -- --game=t2k_attract
	#     --program=tempest/t2k.exe --args=--winsize=1280x960 --mode=1 --skip=12 --hz=60 --frames=4200 --still   (640 x 480: override.cfg)
	var attract := root.path_join("Museum/loops/t2k_attract.ogv")
	if FileAccess.file_exists(attract) and not main.tries.has("t2klive"):   # (tests: --x=t2klive - the game on the TV, as before)
		tv_film = VideoStreamPlayer.new()
		var tvs := VideoStreamTheora.new()
		tvs.file = attract
		tv_film.stream = tvs
		tv_film.loop = true
		tv_film.volume_db = -80.0
		tv_film.visible = false
		add_child(tv_film)


# The 24" black CRT on a low table, the Jaguar beside it; its glass shows the Original picture's 4:3 middle.
func _build_tv() -> void:
	var black := _mat(Color(0.03, 0.03, 0.035), 0.5)
	var table_top := TOP + TV_TABLE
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
	_spot(Vector3(tx - 2.2, TOP + 4.2, ez + 0.3), Vector3(tx - 0.2, table_top, ez + 0.15), 0.9)
	# the round table beside it (the visitor's left as they face the TV), the two other cartridges on it
	var rt := Vector3(tx - 0.3, TOP, ez - 1.45)
	round_at = rt
	var leg := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.05
	cyl.bottom_radius = 0.05
	cyl.height = 0.95
	leg.mesh = cyl
	leg.position = rt + Vector3(0, 0.475, 0)
	leg.layers = LAYER
	leg.material_override = black
	add_child(leg)
	var top := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.36
	disc.bottom_radius = 0.36
	disc.height = 0.03
	top.mesh = disc
	top.position = rt + Vector3(0, 0.965, 0)
	top.layers = LAYER
	top.material_override = _mat(Color(0.06, 0.05, 0.06), 0.4)
	add_child(top)
	var foot := MeshInstance3D.new()
	var base := CylinderMesh.new()
	base.top_radius = 0.22
	base.bottom_radius = 0.24
	base.height = 0.03
	foot.mesh = base
	foot.position = rt + Vector3(0, 0.015, 0)
	foot.layers = LAYER
	foot.material_override = black
	add_child(foot)
	for i in CARTS.size():
		var c: Array = CARTS[i]
		var at := rt + Vector3(-0.04, 0.98, (i - 0.5) * 0.24)
		cart_at.append(at)
		var body := _slab(at + Vector3(-0.08, 0.0, -0.065), at + Vector3(0.08, 0.025, 0.065), black)   # (a Jaguar cartridge, lying flat)
		body.rotation.y = 0.15 - i * 0.3
		var label := _slab(at + Vector3(-0.06, 0.025, -0.05), at + Vector3(0.06, 0.027, 0.05), _mat(c[2], 0.5))
		label.rotation.y = body.rotation.y
		var name := Label3D.new()
		name.text = c[1].to_upper()
		name.font_size = 22
		name.pixel_size = 0.0012
		name.modulate = Color(1, 1, 1)
		name.outline_size = 0
		name.position = at + Vector3(0, 0.03, 0)
		name.rotation = Vector3(-PI / 2.0, -PI / 2.0 + body.rotation.y, 0)
		name.width = 90
		name.autowrap_mode = TextServer.AUTOWRAP_WORD
		name.layers = LAYER
		add_child(name)
	_spot(rt + Vector3(-1.6, 4.0, -0.4), rt + Vector3(0, 0.98, 0), 0.8)


# The side stations (station.gd) and the Vita's plinth.
func _build_stations(ud: String, port: int) -> void:
	var t3k := Exhibit.new("t3k", port + 4, ud.path_join("room4_t3k"))
	t3k.program = "tempest/t3k.exe"
	t3k.program_args = PackedStringArray(["--winsize=1280x720"])
	t3k.asleep = true
	var t4k := Exhibit.new("t4k", port + 10, ud.path_join("room4_t4k"))
	t4k.asleep = true
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var st := Station.new()
		st.film_gain = [1.0, 2.4][i]
		st.film_v1 = [1.0, 0.75][i]   # (Tempest 4000's title film: its logo, not the "Press A" lines below it)
		add_child(st)
		var a := deg_to_rad(SIDE_ANGLE) * side
		var mid := Vector3(sx1 + DOME_AT, TOP, ez)
		var out := Vector3(cos(a), 0, sin(a))
		var sign_mid := mid + out * (logo.position.x - mid.x)
		sign_mid.y = logo.position.y
		st.setup(self, ["t3k", "t4k"][i], ["Tempest 3000", "Tempest 4000"][i], [t3k, t4k][i],
				mid + out * (tv_at.x - mid.x), a, sign_mid)
		stations.append(st)
	# Tempest 4000: Steam's (bring your own), its helper beside it - xinput1_4.dll (src/tempest/t4k), which reads the
	# museum's port from t4k_museum.txt there
	var t4 = stations[1]
	var dir := _steam_dir("Tempest 4000", "Win10/Tempest4000.exe")
	var helper := root.path_join("build/tempest/t4k/xinput1_4.dll")
	if dir == "": t4.missing = "Tempest 4000 isn't installed (Steam)"
	elif not FileAccess.file_exists(helper): t4.missing = "build its helper (tools\\tempest\\build_t4k_helper.bat)"
	elif FileAccess.get_file_as_string(root.path_join("src/tempest/t4k/xinput_proxy.cpp")).find("THE MUSEUM") < 0:
		t4.missing = "its helper's museum link (to come)"
	else:
		t4.missing = ""
		t4k.steam_app = T4K_APP
		# (Steam may start either of its builds - Win10 or Win7-8 - so the port is left in the game's own folder, above
		# both, and the helper goes into both as the launcher puts it: xinput1_4 and xinput1_3)
		t4k.port_file = dir.path_join("t4k_museum.txt")
		if main.quit_after < 0 or main.tries.has("t4k"):
			for build in ["Win10", "Win7-8"]:
				for dll in ["xinput1_4.dll", "xinput1_3.dll"]:
					var ours := root.path_join("build/tempest/t4k/" + dll)
					var theirs := dir.path_join(build + "/" + dll)
					if FileAccess.file_exists(ours) and FileAccess.get_md5(ours) != FileAccess.get_md5(theirs):
						if DirAccess.copy_absolute(ours, theirs) != OK: push_warning("couldn't put the Tempest 4000 helper in " + theirs)
		else:
			t4.missing = "a scripted run (--x=t4k to start it)"
	t4.ok = t4.missing == ""
	# the VLM2 dome
	vlm2 = Exhibit.new("vlm2", port + 11, ud.path_join("room4_vlm2"))
	vlm2.program = "lightsynth/vlm2.exe"
	vlm2.program_args = _vlm2_args()
	vlm2.asleep = true
	var sph := SphereMesh.new()
	sph.radius = VLM2_R
	sph.height = VLM2_R * 2.0
	sph.is_hemisphere = true
	sph.radial_segments = 64
	sph.rings = 24
	vlm2_dome = MeshInstance3D.new()
	vlm2_dome.mesh = sph
	vlm2_dome.position = Vector3(sx1 + DOME_AT, TOP, ez)
	vlm2_dome.layers = LAYER
	vlm2_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vlm2_mat = ShaderMaterial.new()
	vlm2_mat.shader = Shader.new()
	vlm2_mat.shader.code = VLM2_SHADER
	vlm2_mat.set_shader_parameter("picture", vlm2.picture)
	vlm2_dome.material_override = vlm2_mat
	vlm2_dome.visible = false
	add_child(vlm2_dome)
	vlm2.keep_states = true
	stack2 = VlmStack.new()
	stack2.dome = true
	stack2.smooth = true
	stack2.mirror = not main.tries.has("nomirror")
	stack2.seat = 9.0
	stack2.dome_near = SHELLS.x
	stack2.dome_far = SHELLS.y
	stack2.age_step = 0.18   # (20 slices a second, the VLM's 60: the same depth for the same age in seconds)
	if main.tries.has("flatdepth2"):   # (tests: its slices at no depth - they should make its own picture again)
		stack2.depth_gain = 0.0
		stack2.age_step = 0.0
	stack2.position = stack.position
	add_child(stack2)
	stack2.mesh_instance.layers = LAYER
	if stack2.mirror_instance != null: stack2.mirror_instance.layers = LAYER
	stack2.mesh_instance.visible = false
	if stack2.mirror_instance != null: stack2.mirror_instance.visible = false
	if not main.tries.has("noglow"):
		glow2 = _glow(vlm2.picture, glow2_mats)
		for g in glow2: g.visible = false
	# the Vita's plinth: on the way from the stairs to the Jaguar
	var at := Vector3(sx1 + PLINTH_AHEAD, TOP, ez)
	var col := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.32
	cyl.bottom_radius = 0.38
	cyl.height = 1.0
	col.mesh = cyl
	col.position = at + Vector3(0, 0.5, 0)
	col.layers = LAYER
	col.material_override = _mat(Color(0.07, 0.06, 0.08), 0.35)
	add_child(col)
	plinth_top = at + Vector3(0, 1.0, 0)
	_spot(at + Vector3(-1.2, 4.5, 0.4), plinth_top, 0.6)


func _steam_dir(folder: String, exe: String) -> String:
	var steam := "C:/Program Files (x86)/Steam"
	var roots := [steam]
	var vdf := FileAccess.get_file_as_string(steam.path_join("steamapps/libraryfolders.vdf"))
	for line in vdf.split("\n"):
		var l := line.strip_edges()
		if l.begins_with("\"path\""):
			var parts := l.split("\"")
			if parts.size() >= 4: roots.append(parts[3].replace("\\\\", "/"))
	for r in roots:
		var d: String = (r as String).path_join("steamapps/common").path_join(folder)
		if FileAccess.file_exists(d.path_join(exe)): return d
	return ""


# The VLM2 dome: in as Tempest 3000's station leads (or is played - dimmed then, as the VLM is for Tempest 2000), the
# VLM out; its program woken as it begins to lead, put to sleep 5 s after it has gone.
func _vlm2_dome(delta: float, hz: float, on: bool) -> void:
	var t3: Node = stations[0] if stations.size() > 0 else null
	# VLM-2 on the dome: while it is being set in the lightsynths' mode, else while Tempest 3000's station leads or is
	# played (its cousin) - never with the VLM (it fades as this comes). Out while Tempest 2000 or 4000 is played (as the VLM goes).
	var mine2: bool = synth_sel == 1 if synth else (t3 != null and (t3.leads or t3.playing))
	var busy := _station_busy()
	var want: bool = on and t3 != null and mine2 and not playing and (busy < 0 or busy == 0) and not main.tries.has("novlm2")   # (tests: novlm2 - kept off)
	if want and vlm2.asleep: vlm2.wake()
	vlm2_idle = 0.0 if want else vlm2_idle + delta
	if not vlm2.asleep and (not on or vlm2_idle > 5.0):
		vlm2.sleep()
		stack2._clear()   # (woken again: no frozen sky from last time)
		stack2.fed = 0
		stack2._push()
	if not vlm2.asleep:
		vlm2.poll()
		vlm2.volume = 0
		# (while Tempest 3000 is played - the dome at a quarter - VLM-2 runs at 60, every other tick at 120 Hz: the
		# graphics card shared by T3K, VLM-2 and the museum held T3K's play to ~94 fps; as Neon behind Space Giraffe)
		var half: bool = t3 != null and t3.playing and hz > 90.0
		if not half or frames % 2 == 0:
			var mine := synth and synth_sel == 1
			var b2: int = int(synth_pad[0]) | (synth_test_buttons(frames) if main.tries.has("synthgo") else 0)
			if mine and (b2 != 0 or synth_pad[1] != [0, 0, 0, 0, 0, 0]): synth_touched[1] = true
			vlm2.send_tick(b2 if mine else 0, synth_pad[1] if mine else [0, 0, 0, 0, 0, 0], mine, hz / 2.0 if half else hz)
			vlm2.take(false)
		for st in vlm2.states: stack2.feed(st)
		vlm2.states.clear()
		if vlm2.pic_w > 0:
			vlm2_mat.set_shader_parameter("picture", vlm2.picture)
			for m in glow2_mats: m.set_shader_parameter("picture", vlm2.picture)
		if main.tries.has("domelog") and frames % 120 == 0 and not stack2.last.is_empty():
			print("dome2: fed %d effect %d scale %.4f turn %.2f  depth %.2f .. %.2f" % [stack2.fed, stack2.last.effect, stack2.last.scale, stack2.last.turn, stack2.dome_lo, stack2.dome_hi])
		if main.tries.has("t3klog") and frames % 300 == 0 and vlm2.picture_image != null and vlm2.pic_w > 0:   # (tests: its own picture)
			vlm2.picture_image.save_png(str(main.userdata).path_join("vlm2_dome_%d.png" % frames))
			print("vlm2 dome: frame %d picture %dx%d taken %d k %.2f" % [frames, vlm2.pic_w, vlm2.pic_h, vlm2.taken, vlm2_k])
	vlm2_k = move_toward(vlm2_k, 1.0 if want and vlm2.pic_w > 0 else 0.0, delta / 2.0)
	var dimmed := 0.25 if t3 != null and t3.playing else 1.0
	var k2 := smoothstep(0.0, 1.0, vlm2_k) * dimmed
	var deep := stack2.fed > 0   # (in depth once its slices come; the flat dome till then)
	vlm2_dome.visible = vlm2_k > 0.001 and not deep
	vlm2_mat.set_shader_parameter("gain", 1.6 * k2)
	stack2.level = k2
	stack2._param("brightness", stack2.brightness * k2)
	stack2.mesh_instance.visible = vlm2_k > 0.001 and deep
	if stack2.mirror_instance != null: stack2.mirror_instance.visible = vlm2_k > 0.001 and deep
	for g in glow2: g.visible = vlm2_k > 0.001 and deep
	for m in glow2_mats: m.set_shader_parameter("gain", 1.2 * k2)   # (its ground - the feedback's fade colour, no mark - is only here)


# A station played or busy (the disc going in), or -1.
func _station_busy() -> int:
	for i in stations.size():
		if stations[i].busy(): return i
	return -1


# ------------------------------------------------------------------------------------------------------- where

# A spotlight from above onto a thing (the CRT, the cartridges).
func _spot(from: Vector3, to: Vector3, energy: float) -> SpotLight3D:
	var s := SpotLight3D.new()
	s.light_color = Color(1.0, 0.93, 0.82)
	s.light_energy = energy * 20.0   # (strong: what it lights is near black)
	s.spot_range = from.distance_to(to) + 2.0
	s.spot_angle = 16.0
	s.spot_angle_attenuation = 0.8
	s.light_cull_mask = LAYER
	s.shadow_enabled = true
	add_child(s)
	s.look_at_from_position(from, to, Vector3.UP)
	return s


# Where the visitor's feet are (y) at a place: the corridor and the bedroom 0, the stairs a smooth slope (the steps
# are drawn; the view glides), the plain TOP. `y` is where they were: the plain lies over the other rooms.
# The plain lies over the closed part of the stairs: over them, whichever floor is nearer the feet (owner
# 2026-12-16: "I have clipped through the floor" - walking back over the stairwell, the stairs' slope was taken and
# dropped the visitor under the plain). And never a fall: the feet move at most a step's height a frame (main.gd
# calls this every frame), so a wrong answer can't pull anyone through a floor.
func floor_y(p: Vector3) -> float:
	var y := 0.0
	if absf(p.z - ez) < W / 2.0 + 0.1 and p.x >= sx0 and p.x <= sx1:
		var stair := clampf((p.x - sx0) / RUN * RISE, 0.0, TOP)
		y = TOP if p.y > TOP - 1.0 and absf(p.y - TOP) < absf(p.y - stair) else stair
	elif p.y > TOP - 1.0:
		y = TOP
	if absf(y - p.y) > 0.5 and p.y > 0.05: return p.y   # (a jump of more than a step: not a floor - stay)
	return y


# On the stairs or the plain: the Tempest Zone is the part of the museum that runs (main.gd zones).
func stairs_or_up(p: Vector3) -> bool:
	return up(p) or (absf(p.z - ez) < W / 2.0 + 0.1 and p.x >= sx0 - 0.1 and p.x <= sx1 + 1.0 and on_stairs(p))


# The stairs run under the second room's floor (their walls drawn only from inside): there, only feet on the stairs'
# slope are in here - not a visitor in the second room above or beside them (owner 2026-12-16: the second room's
# lights and sound went off near Mama Llama; main.gd --x=zonemap).
func on_stairs(p: Vector3) -> bool:
	return p.y > clampf((p.x - sx0) / RUN * RISE, 0.0, TOP) - 0.6


# Up here: the rest of the museum is hidden, and only this is walked in.
func up(p: Vector3) -> bool:
	return p.y > 1.2


func contains(p: Vector3) -> bool:
	if up(p): return true
	return absf(p.z - ez) < W / 2.0 + 0.3 and p.x > x1 + 0.05 and p.x < sx1 + 0.5 and on_stairs(p)


func allowed(p: Vector3) -> bool:
	var hz := W / 2.0 - 0.3
	if p.x >= x1 - 0.35 and p.x <= x1 + 0.4 and absf(p.z - ez) < 0.3: return door_k > 0.6     # (the doorway)
	if p.x > x1 + 0.4 and p.x <= sx1 + 0.6 and absf(p.z - ez) < hz and on_stairs(p):          # the corridor, the stairs
		return p.y > TOP - 1.0 or p.x <= sx1
	if not up(p) or p.y < TOP - 1.0: return false
	if p.x < sx1 - 40.0 or p.x > sx1 + 100.0 or absf(p.z - ez) > 50.0: return false             # (the plain's edges)
	if p.x > open_x - 0.6 and p.x < sx1 and absf(p.z - ez) < W / 2.0 + 0.5: return false       # (the stairwell's opening)
	if p.x > tv_at.x - 0.15 and p.x < tv_at.x + 0.9 and absf(p.z - ez) < 0.9: return false     # (the TV's table)
	if Vector2(p.x - round_at.x, p.z - round_at.z).length() < 0.6: return false                 # (the round table)
	if Vector2(p.x - plinth_top.x, p.z - plinth_top.z).length() < 0.65: return false             # (the Vita's plinth)
	for st in stations:   # (a side station's machine: 1.4 m across, 0.7 deep, in its own turn - its front +z)
		var q: Vector3 = st.rig.global_transform.affine_inverse() * p
		if absf(q.x) < 0.95 and q.z > -0.95 and q.z < 0.25: return false
	if p.x > dn0 - 0.1 and p.x < dn_open + 0.4 and absf(p.z - ez) < W / 2.0 + 0.5: return false   # (the stairs down: room5.gd walks them)
	return true


func busy() -> bool:
	return playing or _station_busy() >= 0


# Where the view belongs while playing: [position, yaw, pitch] - up in the air before the sign (main.gd floats it
# there in RISE_S). The camera's spot, not the feet's: main.gd adds no eye height to a pose.
func pose() -> Array:
	var sb := _station_busy()
	if sb >= 0: return stations[sb].pose()
	if view == 0: return [logo.position + Vector3(-PLAY_FROM, 0, 0), -PI / 2.0, 0.0]
	var cam: Camera3D = main.camera
	var vs: Vector2 = main.get_viewport().get_visible_rect().size
	var aspect := vs.x / maxf(1.0, vs.y)
	var whole := (BANNER_W * WHOLE_MARGIN / 2.0) / (tan(deg_to_rad(cam.fov) / 2.0) * aspect)
	if view == 1: return [logo.position + Vector3(-whole, 0, 0), -PI / 2.0, 0.0]
	# from the ground: the eye low on the plain, tilted up to the middle of the sign's span (its top and bottom edges)
	var d := whole + GROUND_BACK
	var eye := Vector3(logo.position.x - d, TOP + GROUND_EYE, logo.position.z)
	var half_h := BANNER_W * 864.0 / 2048.0 / 2.0
	var top := atan2(logo.position.y + half_h - eye.y, d)
	var bottom := atan2(logo.position.y - half_h - eye.y, d)
	return [eye, -PI / 2.0, (top + bottom) / 2.0]


# R3 / Tab while played: the next view.
func next_view() -> void:
	var sb := _station_busy()
	if sb >= 0:
		stations[sb].next_view()
		return
	if not playing: return
	view = (view + 1) % VIEWS.size()
	main._say(VIEWS[view], 1.5)
	main._begin_move(1.2)


func use(p: Vector3, _yaw: float, _pitch: float) -> bool:
	if not visible or busy(): return false
	for st in stations:
		if st.near: return st.use(p)
	if not near_tv: return false
	game = aimed
	_play(true)
	return true


# What the visitor looks at by the TV: a cartridge (its CARTS index), else -1 - Tempest, the screen's own game.
func _aim(p: Vector3) -> int:
	var eye := p + Vector3(0, 1.7, 0)
	var ahead := Vector3(-sin(main.yaw) * cos(main.pitch), sin(main.pitch), -cos(main.yaw) * cos(main.pitch))
	var best := -1
	var best_dot := cos(deg_to_rad(9.0))
	for i in cart_at.size():
		var d := ahead.dot((cart_at[i] - eye).normalized())
		if d > best_dot:
			best_dot = d
			best = i
	return best


# The game being played on the sign: Tempest's program, or a cartridge's.
func _game() -> Exhibit:
	return t2k if game < 0 else carts[game]


func put_down() -> void:
	var sb := _station_busy()
	if sb >= 0: stations[sb].put_down()
	if playing: _play(false)


func _play(on: bool) -> void:
	playing = on
	t2k.want_sub = 2 if on and game < 0 else 1
	if on and game >= 0: carts[game].wake()
	if not on:
		for c in carts:
			if not c.asleep: c.sleep()
	if on:
		main.player_pos = spot
		main.yaw = -PI / 2.0
		main.pitch = 0.0
		main._begin_move(RISE_S)
	else:
		if game < 0:
			t2k.sleep()   # (back to its attract mode: the film - or, without one, the program started again)
			if tv_film == null: t2k.wake()
		game = -1
		main.player_pos = spot
		main.pitch = 0.15
		main._begin_move(RISE_S)


# ------------------------------------------------------------------------------------------------- every frame

# active: the zone's part is the museum's (or fading out: the VLM and the music go with it); in_part: the visitor is in
# it - the games run only then (owner 2026-12-16: "as soon as we leave a room those games should stop").
func update(delta: float, p: Vector3, pad: Array, hz: float, active := true, in_part := true) -> void:
	frames += 1
	_tests()
	here = contains(p)
	visible = here or room3.inside(p)
	# the bedroom's other door opens as the visitor comes (either side)
	var near_door := Vector2(p.x - x1, p.z - ez).length() < 2.2 and p.y < 1.0
	door_k = move_toward(door_k, 1.0 if near_door else 0.0, delta * 1.6)
	out_door.rotation.y = -PI / 2.0 + lerpf(0.32, 1.65, smoothstep(0.0, 1.0, door_k))
	# the programs: on only while this is the museum's running part (main.gd zones: from the stairs up)
	if active and not in_part and not t2k.asleep:   # (left: the games off at once; they're silent unless played)
		t2k.sleep()
		for c in carts:
			if not c.asleep: c.sleep()
	if active:
		var tw := Time.get_ticks_usec()
		var t2k_wanted: bool = in_part and (tv_film == null or (playing and game < 0))
		if not t2k_wanted and not t2k.asleep: t2k.sleep()
		if t2k.asleep and t2k_wanted:
			t2k.wake()
			if main.tries.has("prof"): print("prof: t2k wake %.1f ms" % ((Time.get_ticks_usec() - tw) / 1000.0))
		tw = Time.get_ticks_usec()
		if vlm.asleep and tracks.size() > 0:
			vlm.wake()
			if main.tries.has("prof"): print("prof: vlm wake %.1f ms" % ((Time.get_ticks_usec() - tw) / 1000.0))
	elif not t2k.asleep or not vlm.asleep:
		if not t2k.asleep: t2k.sleep()
		vlm.sleep()
		for c in carts:
			if not c.asleep: c.sleep()
	near_tv = up(p) and Vector2(p.x - tv_at.x, p.z - ez).length() < 3.2 and _station_busy() < 0
	aimed = _aim(p) if near_tv and not playing else -1
	# the side stations: the one the visitor is nearer than to the Jaguar leads (its sign grows)
	var to_mid := Vector2(p.x - tv_at.x, p.z - ez).length()
	var ts := Time.get_ticks_usec()
	for st in stations:
		var lead: bool = up(p) and not playing and Vector2(p.x - st.front.x, p.z - st.front.z).length() < to_mid
		st.update(delta, p, pad, hz, lead, active and in_part)
	if frames > 600: prof.stations = prof.get("stations", 0) + Time.get_ticks_usec() - ts
	prompt = ""
	if playing and game < 0 and tv_film != null and not _t2k_live(): prompt = "Tempest 2000 is starting..."
	elif playing: prompt = ("Tempest 2000 - our Remaster" if game < 0 else CARTS[game][1]) + "      Back (Backspace): its menu      Click the right stick (Tab): %s      Click the left stick (E): back to the Jaguar" % VIEWS[(view + 1) % VIEWS.size()].to_lower()
	elif near_tv and aimed >= 0: prompt = CARTS[aimed][1] + "      A (E, or a click): play it on the big screen"
	elif near_tv: prompt = "Tempest 2000 on the Jaguar, as it was      A (E, or a click): play it      (look at a cartridge on the table to play that)"
	for st in stations:
		if st.prompt != "": prompt = st.prompt
	# the music: from the stairs' middle up, louder as one climbs; down while the game is played (it has its own)
	# (owner 2026-12-16: one track, very quietly from just through the bedroom's door, full by the top of the stairs)
	var want := lerpf(0.03, 1.0, smoothstep(0.0, TOP, p.y)) * fade if contains(p) and active else 0.0
	if playing or _station_busy() >= 0: want *= 0.0
	_music(delta, want)
	# the Jaguar's program
	var t0 := Time.get_ticks_usec()
	var buttons: int = pad[0]
	was = buttons
	if not t2k.asleep:
		t2k.poll()
		# (owner 2026-12-16: the stairs' tune is the only music until the game is played - then the game's sound, the
		# tune gone; t2k.exe applies this - volume.cpp SetMuseum)
		var mine := playing and game < 0
		t2k.volume = int(255.0 * fade) if mine else 0
		# (a side station played: no ticks - t2k.exe waits, the CRT keeps its last picture; it ran on at 120 a second
		# behind the visitor, 2026-12-17)
		if _station_busy() < 0:
			t2k.send_tick(buttons if mine else 0, pad[1] if mine else [0, 0, 0, 0, 0, 0], mine, hz)
		if t2k.lost:
			t2k.lost = false
			if mine: _play(false)
		# (never waited for a whole frame, even while played - owner 2026-12-16, "performance is super rough": waiting
		# for each picture held the museum ~8 ms a frame, 66 fps on average with dips to 11. Now exhibit.gd's take():
		# played, steady 1 with a short wait for a straggler; else steady 2)
		if _station_busy() < 0: t2k.take(playing and game < 0)
	_crt_crop()
	# a cartridge's game on the sign
	if playing and game >= 0 and not carts[game].asleep:
		var cx := carts[game]
		cx.poll()
		cx.volume = int(255.0 * fade)
		cx.send_tick(buttons, pad[1], true, hz)
		if cx.lost:
			cx.lost = false
			_play(false)
		else:
			cx.take(true)
	var t1 := Time.get_ticks_usec()
	# the VLM: its slices to the stack, its light to the floor and the particles
	# (faded out to nothing - a game on a sign, or the VLM-2 dome in: no ticks, so vlm.exe waits and draws nothing;
	# it ran on unseen before, its pictures and slices thrown away - 2026-12-17, T3K's station at ~94 fps)
	if not vlm.asleep:
		vlm.poll()
	if not vlm.asleep and stack.level > 0.0:
		var mine := synth and synth_sel == 0
		var b1: int = int(synth_pad[0]) | (synth_test_buttons(frames) if main.tries.has("synthgo") else 0)
		if mine and (b1 != 0 or synth_pad[1] != [0, 0, 0, 0, 0, 0]): synth_touched[0] = true
		vlm.send_tick(b1 if mine else 0, synth_pad[1] if mine else [0, 0, 0, 0, 0, 0], mine, hz)
		vlm.take(false)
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
	# (owner 2026-12-16: the VLM fades down to nothing while a game is played on the sign, and back after)
	vlm_k = move_toward(vlm_k, 0.0 if playing or _station_busy() >= 0 or (synth and synth_sel == 1) else 1.0, delta / 1.5)
	var td := Time.get_ticks_usec()
	_vlm2_dome(delta, hz, active and in_part)
	if frames > 600: prof.vlm2 = prof.get("vlm2", 0) + Time.get_ticks_usec() - td
	var vk := smoothstep(0.0, 1.0, vlm_k) * (1.0 - smoothstep(0.0, 1.0, vlm2_k))
	stack.level = vk
	stack._param("brightness", stack.brightness * vk)
	for m in glow_mats: m.set_shader_parameter("gain", 0.7 * vk)
	stack.mesh_instance.visible = vk > 0.001
	if stack.mirror_instance != null: stack.mirror_instance.visible = vk > 0.001
	if glow != null:
		glow.visible = vk > 0.001
		glow_mirror.visible = vk > 0.001
	vlm_lamp.light_energy = lerpf(vlm_lamp.light_energy, (2.5 + 10.0 * c.get_luminance()) * vk, minf(1.0, delta * 8.0))
	# THE SIGN: the logo's film, or - while played (owner 2026-12-16) - the game itself, cut out the same way (its
	# black left out); the logo's crop opens to the whole picture and the waving calms (it is hard to play on a flag)
	play_k = move_toward(play_k, 1.0 if playing else 0.0, delta / 1.2)
	var k := smoothstep(0.0, 1.0, play_k)
	backing.visible = k > 0.001 and not main.tries.has("noback")   # (tests: --x=noback, the backing left out)
	backing_mat.set_shader_parameter("shown", k)
	logo_mat.set_shader_parameter("v1", lerpf(0.74, 1.0, k))
	logo.scale.y = lerpf(0.74, 1.0, k)   # (the sheet's height)
	logo_mat.set_shader_parameter("wave", lerpf(1.0, 0.15, k))
	logo.visible = logo_film != null or playing
	var g := _game()
	if playing and g.pic_w > 0 and (g != t2k or tv_film == null or _t2k_live()):
		logo_mat.set_shader_parameter("picture", g.picture)
		logo_mat.set_shader_parameter("lit", 1.0)
		logo_mat.set_shader_parameter("fill_w", clampf(float(g.pic_w) / float(g.pic_h) / (2048.0 / 864.0), 0.05, 1.0))
	elif playing:
		logo_mat.set_shader_parameter("lit", 0.0)   # (a cartridge's game starting: the sign dark till its first picture)
	elif logo_film != null:
		if active and not logo_film.is_playing(): logo_film.play()
		elif not active and logo_film.is_playing(): logo_film.stop()
		var tex := logo_film.get_video_texture()
		if tex != null: logo_mat.set_shader_parameter("picture", tex)
		logo_mat.set_shader_parameter("lit", 1.0)
		logo_mat.set_shader_parameter("fill_w", 1.0)
	logo_mat.set_shader_parameter("time", frames / 60.0)
	if synth and not (active and in_part): synth = false   # (gone from the zone - the menu's warp: the mode left, nothing kept)
	if synth: prompt = synth_prompt()
	elif prompt == "" and active and in_part and synth_can(p): prompt = "X (F): the lightsynths"
	_synth_tests()
	var t3 := Time.get_ticks_usec()
	if main.tries.has("prof") and music != null and music.playing and frames % 60 == 0: print("prof: music %.0f dB at frame %d, x %.1f y %.1f%s" % [music.volume_db, frames, p.x, p.y, " (played)" if playing else ""])
	if frames > 600:
		prof.t2k = prof.get("t2k", 0) + t1 - t0
		prof.vlm = prof.get("vlm", 0) + t2 - t1
		prof.sign = prof.get("sign", 0) + t3 - t2
		prof.n = prof.get("n", 0) + 1


# The Jaguar's game is running and has sent pictures since it was started (its last picture from before stays in the
# link while it sleeps).
func _t2k_live() -> bool:
	return not t2k.asleep and t2k.taken > 2


# The CRT shows the Original's 4:3: t2k.exe sends just that, at half size, while the game is on the CRT (main.cpp,
# THE MUSEUM: 1 MB a frame, not 7); a wide picture (Remaster, while played or for a moment after) its 4:3 middle.
func _crt_crop() -> void:
	if tv_film != null:
		var film_on: bool = here and not _t2k_live()
		if film_on and not tv_film.is_playing(): tv_film.play()
		elif not film_on and tv_film.is_playing(): tv_film.stop()
		if film_on:
			var tex := tv_film.get_video_texture()
			if tex != null: crt_mat.set_shader_parameter("picture", tex)
			crt_mat.set_shader_parameter("u0", 0.0)
			crt_mat.set_shader_parameter("u1", 1.0)
			return
		crt_mat.set_shader_parameter("picture", t2k.picture)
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
	if vlm != null and not vlm.asleep and path != vlm_music:   # (the VLM listens to the same tune: started again on it -
		# not when it already hears this one: the first track's start made a second vlm.exe 4 ms after the first, which
		# lingered a few seconds after a run - 2026-12-17)
		vlm_music = path
		vlm.program_args = _vlm_args()
		vlm.sleep()
		vlm.wake()


func _tests() -> void:
	if main.tries.has("nexttrack") and frames == 900 and music != null: _next_track()   # (tests: a track change)
	if main.tries.has("overstairs") and frames == 300:   # (tests: on the plain over the closed stairs, walking back over them)
		main.player_pos = Vector3(sx1 - 1.0, TOP, ez + W)
	if main.tries.has("overstairs") and frames >= 300 and frames < 700:
		main.player_pos.x -= 0.05
		main.player_pos.z = ez
		if frames % 50 == 0: print("overstairs: x %.1f (stairs %.1f .. %.1f) y %.2f" % [main.player_pos.x - sx0, 0.0, sx1 - sx0, main.player_pos.y])
	if auto == "": return
	if frames == 2:
		main.player_pos = Vector3(sx1 + 1.0, TOP, ez) if auto == "zone" else Vector3(tv_at.x - 2.5, TOP, ez)
		main.yaw = -PI / 2.0
		main.pitch = 0.05
	if auto == "zoneplay" and frames == 240: _play(true)
	if main.tries.has("zoneview") and frames % 600 == 0 and _game().picture_image != null:   # (tests: the game's own picture)
		_game().picture_image.save_png(str(main.userdata).path_join("t2k_%d.png" % frames))
	if main.tries.has("zoneview") and frames % 150 == 0 and frames >= 300:   # (tests: where the view is while played)
		var cam: Camera3D = main.camera
		print("zoneview: frame %d playing %s view %d  camera %s yaw %.2f pitch %.2f  pose %s  sign at %s  picture %dx%d  play_k %.2f" % [frames, str(playing), view, str(cam.global_position), main.yaw, main.pitch, str(pose()), str(logo.global_position), _game().pic_w, _game().pic_h, play_k])
	for v in range(1, VIEWS.size()):   # (tests: --x=zoneplay,zoneviewN - R3 N times at frame 600)
		if main.tries.has("zoneview%d" % v) and frames == 600:
			for i in v: next_view()
	for i in CARTS.size():   # (tests: --x=aim0 / aim1 - the view turned to that cartridge at 300, what is aimed at printed)
		if main.tries.has("aim%d" % i) and frames == 300:
			var d: Vector3 = cart_at[i] - (main.player_pos + Vector3(0, 1.7, 0))
			main.yaw = atan2(-d.x, -d.z)
			main.pitch = atan2(d.y, Vector2(d.x, d.z).length())
		if main.tries.has("aim%d" % i) and frames == 310: print("aim: %d (%s)" % [aimed, "Tempest" if aimed < 0 else CARTS[aimed][1]])
	for i in CARTS.size():   # (tests: --x=cart0 / cart1 - that cartridge played at frame 240)
		if main.tries.has("cart%d" % i) and frames == 240:
			game = i
			_play(true)


# (tests) Each part's time per frame, on average after frame 600.
func prof_text() -> String:
	var n: int = maxi(1, prof.get("n", 0))
	var t := "zone parts (ms a frame):"
	for k in ["t2k", "vlm", "feed", "vlm2", "stations", "sign"]: t += " %s %.2f" % [k, prof.get(k, 0) / 1000.0 / n]
	return t


# ------------------------------------------------------------------------------------------------- the lightsynths

func _vlm_args() -> PackedStringArray:
	var a := PackedStringArray(["--exhibit-depth", "--winsize=640x480"])
	# (the museum's own changes, every 30 s at random - till the visitor chooses one here: then it stays)
	a.append_array(["--set=auto_fx=0"] if vlm_chosen else ["--set=auto_fx=30", "--set=auto_order=random"])
	if vlm_music != "": a.append("--music=" + vlm_music.replace("/", "\\"))
	if main.tries.has("synthlog"): a.append("--from-launcher")   # (tests: its log - "effect: ..." - in its userdata)
	return a


func _vlm2_args() -> PackedStringArray:
	var a := PackedStringArray(["--winsize=640x480", "--set=auto_change=off"])
	if not main.tries.has("flatvlm2"): a.append("--exhibit-depth")   # (its slices: the sky in depth - tests: flatvlm2, the flat dome)
	if not vlm2_chosen: a.append("--effect=51")   # (the tunnel's; chosen here: VLM-2 starts on its own last effect)
	for x in main.tries:   # (tests: vlm2fxN - that effect)
		if (x as String).begins_with("vlm2fx"): a.append("--effect=" + (x as String).substr(6))
	var quiet := root.path_join("Museum/audio/t3k/track01_vlm.wav")
	if FileAccess.file_exists(quiet): a.append_array(["--music=" + quiet, "--music-loop"])
	if main.tries.has("synthlog"): a.append("--from-launcher")
	return a


func _sky_path() -> String:
	return museum_dir.path_join("tempest_zone.cfg")   # (the museum's own folder: userdata\museum, or a test's --userdata)


func _load_sky() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(_sky_path()) != OK: return
	vlm_chosen = bool(cfg.get_value("lightsynths", "vlm_chosen", false))
	vlm2_chosen = bool(cfg.get_value("lightsynths", "vlm2_chosen", false))
	if bool(cfg.get_value("lightsynths", "chosen", false)):   # (the first way, 2026-12-17: one "sky" chosen)
		if int(cfg.get_value("lightsynths", "sky", 0)) == 1: vlm2_chosen = true
		else: vlm_chosen = true


# X here: on the plain, a step past the stairs' top, nothing played.
func synth_can(p: Vector3) -> bool:
	return up(p) and p.y >= TOP - 0.05 and p.x > sx1 + 1.0 and not playing and _station_busy() < 0


func synth_begin() -> void:
	synth = true
	synth_touched = [false, false]
	var t3: Node = stations[0] if stations.size() > 0 else null
	synth_sel = 1 if t3 != null and t3.leads else 0   # (the one up here now)
	main._say(["The VLM", "VLM-2"][synth_sel], 1.5)


func synth_switch(step: int) -> void:
	synth_sel = (synth_sel + step + 2) % 2
	main._say(["The VLM", "VLM-2"][synth_sel], 1.5)


# X again: each lightsynth the pad moved keeps its look from here on (the place still says which one is up).
func synth_end() -> void:
	synth = false
	synth_pad = [0, [0, 0, 0, 0, 0, 0]]
	var newly_vlm: bool = synth_touched[0] and not vlm_chosen
	if synth_touched[0]: vlm_chosen = true
	if synth_touched[1]: vlm2_chosen = true
	var cfg := ConfigFile.new()
	cfg.set_value("lightsynths", "vlm_chosen", vlm_chosen)
	cfg.set_value("lightsynths", "vlm2_chosen", vlm2_chosen)
	cfg.save(_sky_path())
	if synth_touched[0] and synth_touched[1]: main._say("The VLM's and VLM-2's looks kept", 1.5)
	elif synth_touched[0]: main._say("The VLM's look kept", 1.5)
	elif synth_touched[1]: main._say("VLM-2's look kept (at Tempest 3000)", 1.5)
	vlm.program_args = _vlm_args()
	vlm2.program_args = _vlm2_args()
	if newly_vlm and not vlm.asleep:   # (made again without its own changes: it starts on the effect it has saved)
		vlm.sleep()
		vlm.wake()


# (tests: --x=warp9,synthgo - the mode on at 300; the VLM: d-pad right at 420 and 540, down at 660; LB/RB to VLM-2 at
# 780, d-pad right at 900, Y at 1020; done at 1200 (logged, zone.cfg written). A second run starts on VLM-2.)
func synth_test_buttons(f: int) -> int:
	var b := 0
	if f in range(420, 426) or f in range(540, 546) or f in range(900, 906): b |= 1 << JOY_BUTTON_DPAD_RIGHT
	if f in range(660, 666): b |= 1 << JOY_BUTTON_DPAD_DOWN
	if f in range(1020, 1026): b |= 1 << JOY_BUTTON_Y
	return b


func _synth_tests() -> void:
	if not main.tries.has("synthgo"): return
	if frames == 300 and synth_can(main.player_pos): synth_begin()
	if frames == 780 and synth: synth_switch(1)
	if frames == 1200 and synth: synth_end()
	if frames % 60 == 0 and frames >= 240 and frames <= 1500:
		print("synth: frame %d on %s sel %d chosen %s %s  vlm %s  vlm2 asleep %s k %.2f  vk %.2f  prompt '%s'" % [frames, str(synth), synth_sel, str(vlm_chosen), str(vlm2_chosen), ("%d-%d" % [int(stack.last.bank) + 1, int(stack.last.effect)]) if not stack.last.is_empty() else "-", str(vlm2.asleep), vlm2_k, stack.level, prompt])


func synth_prompt() -> String:
	var which := "The VLM"
	if synth_sel == 0 and not stack.last.is_empty(): which += " %d-%d" % [int(stack.last.bank) + 1, int(stack.last.effect)]
	if synth_sel == 1: which = "VLM-2"
	return which + "      D-pad: effects      Left stick: play it      Y: at random      LB / RB: " + ("VLM-2" if synth_sel == 0 else "the VLM") + "      X (F): done"


func close() -> void:
	t2k.close()
	vlm.close()
	for c in carts: c.close()
	for st in stations: st.close()
	vlm2.close()


func state_text() -> String:
	return "room 4: %s   the Jaguar %s%s   the VLM %s, %d slices   music %s" % ["here" if here else "away",
		"off" if t2k.asleep else "on, %d pictures" % t2k.taken, " (played)" if playing else "",
		"off" if vlm.asleep else "on", stack.fed, "none" if tracks.is_empty() else "%d / %d" % [track + 1, tracks.size()]] + ("\n  the Jaguar's link: " + t2k.stats_text() if not t2k.asleep else "")
