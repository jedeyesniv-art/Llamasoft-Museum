extends Node3D
const Paths := preload("res://paths.gd")
const SteamGames := preload("res://steam_games.gd")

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
const Rave := preload("res://zone_rave.gd")
const ZonePanel := preload("res://zone_panel.gd")
const MusicBox := preload("res://music.gd")
const ZoneTags := preload("res://zone_tags.gd")
# ALL THE TEMPESTS (owner 2026-12-17): Tempest 2000 in the middle as it was; Tempest 3000 to the left (up from room5.gd's
# T3K room) and Tempest 4000 to the right, each its machine on the plain and its own sign above (station.gd). (TxK's
# Vita went to the handhelds' table in the void, owner 2026-12-18: "legally not tempest lol".) The dome is the VLM's; at Tempest
# 3000's station its cousin VLM2 takes it over.
const SIDE_ANGLE := 80.0            # the side stations: this far round the dome's middle from Tempest 2000 (degrees;
# owner 2026-12-17 - was 30 m either side, the lightsynths' hand-over too near): as far out as the Jaguar's TV, their
# signs as far as its sign, both facing the middle
const MID_SPOT := 22.0              # a pool of the light show's light on the way to the Jaguar: this far from the stair top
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
const WIN_DECK := "1280x540"        # (the Steam Deck: no wider than its screen - each picture read back and sent, 2.6
                                    # times fewer pixels; owner 2026-12-21, T2K slow there)
const TV_TABLE := 1.15              # the CRT's table (owner 2026-12-16: two feet higher than the first 0.55)
# WHICH LIGHTSYNTH HAS THE DOME (owner 2026-12-18: "a circle around the top of the stairs where the trigger is all
# VLM1. Then a zone around T3k that is all VLM2. If the player walks from the stairs directly to T2K then it should all
# be VLM1"): places that set it - VLM-2 within T3K_ZONE of Tempest 3000's machine; the VLM within STAIR_ZONE of the
# stair top and within T2K_ZONE of the Jaguar or of Tempest 4000's machine - and between them it stays as it was set
# (before: whichever side station was nearer than the Jaguar - Tempest 3000's from the stair top on).
const VLM2_GAIN := 2.0              # VLM-2's picture on the dome: this bright
const T3K_ZONE := 16.0
const STAIR_ZONE := 12.0
const T2K_ZONE := 14.0
const TV_SCALE := 1.096             # the CRT model (Museum\models\crt_tv.glb: its picture 0.412 m across) as a 24" set
const CART_SCALE := 1.3             # the cartridges on the round table: a little over life size (their labels read from where one stands)
const RAIL := 0.95                  # the stairwells' rails: this high
# THE ROOM'S LOOK (the panel: zone_panel.gd): what the visitor can set, as the museum has it. vlm_effect: bank * 9 +
# effect - 1 (-1: its own last); vlm_auto: seconds (0 off, 9999 with the music); vlm_gain: percent; vlm2_auto: 0 off,
# 1 its own with the music, 2 a timer; dome: the dome's brightness, percent; show: the light show 0 off, 1 soft, 2 full;
# ice / lasers / beams: the show's dry ice, lasers and spotlights, 0 off 1 on (owner 2026-12-19: "to give the room a
# simpler feel"); THE MUSIC (the panel's MUSIC tab, music.gd): album = a game's id in the music box ("": the Zone's
# own tunes), track = the one it starts on; music: 0 the music plays, 1 it is silent and the lightsynths and the
# show follow THE PC'S OWN SOUND.
const DEFAULT_LOOK := {"vlm_effect": -1, "vlm_auto": 30, "vlm_order": 0, "vlm_gain": 100, "vlm2_effect": 51,
	"vlm2_auto": 0, "vlm2_seconds": 60, "vlm2_order": 0, "vlm2_beat": 2, "dome": 100, "show": 2,
	"ice": 1, "lasers": 1, "beams": 1, "music": 0, "album": "", "track": 0}
const SHELLS := Vector2(54.0, 166.0) # the dome's nearest and furthest shells (owner 2026-12-16: the 3D 20% less, 40..180 before)
# The cartridges on the round table beside the Jaguar (owner 2026-12-16): looked at and pressed (A, E or a click),
# that game on the big sign as Tempest is; otherwise Tempest. [id, its name, the label's colour, the program, its args,
# its link's port after the room's own, its tile, its tag's words]. THE THIRD (owner 2026-12-30): the Gridrunner Jeff
# left unfinished inside Defender 2000's own cartridge, opened by MoparStephen's patch (src/atari/d2k/d2k_hidden.cpp).
const CARTS := [
	["d2k", "Defender 2000", Color(0.85, 0.25, 0.1), "d2k.exe", ["Atari/Defender 2000 (1996).jag", "--winsize=1536x864"], 2, "defender_2000", "Defender 2000"],
	["t2500", "Tempest 2500, or Space Horse", Color(1.0, 0.16, 0.86), "tempest/t2k_native.exe", ["Tempest/Tempest 2000 (1994).jag", "--t2500"], 3, "t2500", "Space Horse"],
	["gridrunner_d2k", "Hidden Gridrunner", Color(0.75, 0.05, 0.05), "d2k.exe", ["Atari/Defender 2000 (1996).jag", "--gridrunner", "--winsize=1536x864"], 12, "defender_2000", "the hidden Gridrunner"],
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
var tv_glass: VisualInstance3D       # what shows crt_mat (the model's screen, or the block-out's glass): its film held out of sight
var play_k := 0.0                   # 0: the sign shows the logo, 1: the game
var logo: MeshInstance3D
var logo_mat: ShaderMaterial
var logo_film: VideoStreamPlayer
var tv_film: VideoStreamPlayer      # Tempest 2000's attract mode, filmed (Museum\loops\t2k_attract.ogv): the TV's picture until the game is played
var music: AudioStreamPlayer
var tracks: Array[String] = []      # the playlist: files, or "box:<album>:<n>" - a track the music box reads when its turn comes
var own_tracks: Array[String] = []  # the Zone's own tunes (Museum\audio\t2k)
var box: Node                       # THE MUSIC BOX (music.gd): every game's music, read live
var first_track := FIRST_TRACK      # the playlist starts here
var playlist_key := "?"             # what the playlist was made for (look.album : look.track)
var list_gen := 0                   # (a new playlist: a load in flight for the old one is thrown away)
var load_gen := 0
var load_path := ""
var ready_path := ""
var load_fails := 0
var pc_was := false                 # the lightsynths were listening to the PC's own sound
var track := -1
# (the tracks load off the main thread - a 160 s WAV is ~30 MB, 156 ms read in one frame: the zone's arrival hitch,
# owner 2026-12-16. The first loads when the museum opens, the next while one plays)
var load_task := -1
var load_index := -1
var load_stream: AudioStream        # (written by the worker; read once its task is done)
var ready_index := -1
var ready_stream: AudioStream
var want_next := false              # a track is wanted and not loaded yet
var music_stopped := false            # faded out and stopped here (else it ended by itself)
var vlm_lamp: OmniLight3D
var playing := false
var view := 0                       # (VIEWS)
var backing: MeshInstance3D
var backing_mat: ShaderMaterial
var stations: Array = []            # station.gd: Tempest 3000 (left), Tempest 4000 (right)
var not_up: Callable                # (main.gd: the back half's own high places - the Tower's ramp, room8.gd - are not up here)
var vlm2: Exhibit                   # THE DOME AT TEMPEST 3000 (owner 2026-12-17: "T3K could take over the dome with its VLM2
var glow2: Array[MeshInstance3D] = []   # VLM-2's sky: its own picture over the dome, its middle overhead (vlm_glow.gdshader),
var glow2_mats: Array[ShaderMaterial] = []   # and in the floor. FLAT (owner 2026-12-18: "remove the 3d effect from VLM2,
# it hardly works at all. But we will keep its new position in the centre of the dome"): its slices in depth
# (2026-12-17: vlm2.exe --exhibit-depth, a second vlm_stack) are gone from here - the picture alone, where they were.
var vlm2_k := 0.0
var vlm2_idle := 0.0
var vlm2_count := 0                 # how many effects VLM-2 has (its state: the panel's grid)
var vlm2_effect := -1               # ... the one on
var sky_at := 0                     # the dome as the places have set it: 0 the VLM, 1 VLM-2 (WHICH LIGHTSYNTH HAS THE DOME)
# THE LIGHTSYNTHS' PANEL (owner 2026-12-17: "a general control on X anywhere in the room"; the panel 2026-12-18:
# zone_panel.gd): X on the plain (1 m past the stairs' top) - the visitor stands still (the right stick still looks),
# the panel's tabs say which lightsynth the dome shows, its rows set `look`; the left stick plays the lightsynth (the
# VLM's interactor / VLM-2's joystick); the panel hidden, the d-pad and Y are the lightsynth's own too (vlm_menu.cpp /
# vlm2_menu.cpp). What is set is the room's until the visitor leaves the Zone, or for good once saved
# (tempest_zone.cfg [look]); RESET is the museum's own look again.
var synth := false                  # the mode is on
var synth_sel := 0                  # the panel's tab: 0 the VLM, 1 VLM-2, 2 the room (the dome as the place has it)
const Vlm2Hands := preload("res://vlm2_hands.gd")
var vlm2_hands := Vlm2Hands.new()
var synth_pad: Array = [0, [0, 0, 0, 0, 0, 0]]   # (the panel: the d-pad, Y and left stick for the lightsynth)
var look := DEFAULT_LOOK.duplicate()
var saved_look := DEFAULT_LOOK.duplicate()   # (what the room opens with: the saved look, or the default)
var look_is_saved := false
var panel: ZonePanel
var tags: ZoneTags                  # the cartridges' "A: Play ..." tags (zone_tags.gd)
var rave: Rave
var rail_mats: Array[StandardMaterial3D] = []   # the stairwells' glowing rails (the light show's colour)
var was_in := false
var museum_dir := ""                # the museum's own folder (main.gd's ud: userdata\museum, or a test's --userdata)
const VLM_WAIT := 2.0
var vlm_held := -1.0                # (when the VLM began waiting for its first tune; -1: not waiting)
var vlm_music := ""                 # the tune the VLM hears (its arguments made again when it starts again)
var dome_log_effect := -1          # (tests: --x=domelog)
var prof := {}                      # (tests: --x=prof - each part's time, us, summed: prof_text)
var plain_mat: ShaderMaterial       # the plain's floor (plain.gdshader: the dome in it and its light on it)
var fade := 1.0                     # this part's sound level (main.gd zone_k): fading out as the visitor leaves
var here := false                   # in the corridor, on the stairs or on the plain
var near_tv := false
var prompt := ""
var about := ""   # the tile whose text {Y} shows here (main.gd _about_tile; "": none)
var auto := ""
var frames := 0
var was := 0


func setup(main_: Node, room3_: Node, ud: String, port: int) -> void:
	main = main_
	room3 = room3_
	museum_dir = ud
	root = Paths.repo()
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
	# Played: FROGACUDA'S NATIVE PORT, t2k_native.exe - the Collection's own Tempest 2000 (owner 2026-12-20: "We should
	# be running the native port"; the emulated Jaguar, t2k.exe + its Remaster, before - too heavy for the Steam Deck).
	# The CRT shows the Jaguar's own attract mode, filmed (t2k_attract); the program runs only while played.
	t2k.program = "tempest/t2k_native.exe"
	t2k.more_pads = 1
	t2k.program_args = PackedStringArray([Paths.at("Tempest/Tempest 2000 (1994).jag").replace("/", "\\"),
		"--winsize=" + (WIN_DECK if Paths.small_films or main.tries.has("t2ksmall") else WIN)])
	t2k.read_thread = not main.tries.has("noreader")
	t2k.want_sub = 1
	t2k.asleep = true
	t2k.absent = not main.have.ready("t2k", "jaguar")   # (its cartridge image not brought: the Jaguar plays its other cartridges)
	vlm = Exhibit.new("vlm", port + 1, ud.path_join("room4_vlm"))
	vlm.program = "lightsynth/vlm.exe"
	vlm.keep_states = true
	vlm.asleep = true
	vlm.absent = not main.have.ready("vlm")
	box = MusicBox.new()
	add_child(box)
	box.setup(root, ud)
	_find_music()
	_load_look()
	pc_was = int(look.music) == 1
	_playlist()
	for i in CARTS.size():
		var c: Array = CARTS[i]
		var ex := Exhibit.new(c[0], port + c[5], ud.path_join("room4_" + c[0]))
		ex.program = c[3]
		var args := PackedStringArray()
		for a: String in c[4]: args.append(Paths.at(a).replace("/", "\\") if a.contains("/") else a)
		# Space Horse is the same program as Tempest 2000: the sign's own 21:9 too (it came up 4:3, its default window)
		if c[0] == "t2500": args.append("--winsize=" + (WIN_DECK if Paths.small_films or main.tries.has("t2ksmall") else WIN))
		ex.program_args = args
		ex.asleep = true
		carts.append(ex)
	if tracks.size() > 0 and not tracks[first_track].begins_with("box:"): vlm_music = tracks[first_track]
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
	var path := Paths.at("Museum/models/" + model + ".glb")
	if not FileAccess.file_exists(path): return null
	var made := Look.glb(path)
	if made == null: return null
	made.position = at
	made.rotation.y = yaw
	add_child(made)
	for n in made.find_children("*", "MeshInstance3D", true, false): (n as MeshInstance3D).layers = LAYER
	return made


func _find_music() -> void:
	var dir := Paths.at("Museum/audio/t2k")
	if not DirAccess.dir_exists_absolute(dir): return   # (a play folder: none - the music box plays the cartridge's)
	for f in DirAccess.get_files_at(dir):
		if f.get_extension().to_lower() in ["wav", "ogg"]: own_tracks.append(dir.path_join(f))
	own_tracks.sort()


# THE PLAYLIST, kept in step with the room's look (each frame): the album chosen in the panel from its chosen track
# on, else the Zone's own tunes (without those files - a release: Tempest 2000's, read from the cartridge).
func _playlist() -> void:
	var id := str(look.album)
	var key := "%s:%d" % [id, int(look.track)]
	if key == playlist_key: return
	if (id != "" or own_tracks.is_empty()) and not box.listed: return   # (the music box has not answered yet)
	playlist_key = key
	var list: Array[String] = []
	var first := FIRST_TRACK
	var a: Dictionary = box.album(id) if id != "" else {}
	if not a.is_empty():
		for i in a.tracks.size(): list.append("box:%s:%d" % [id, i])
		first = int(look.track)
	if list.is_empty(): list = own_tracks.duplicate()
	if list.is_empty():
		a = box.album("t2k")
		if not a.is_empty():
			for i in a.tracks.size(): list.append("box:t2k:%d" % i)
	if list.is_empty(): return
	first = posmod(first, list.size())
	if list == tracks and first == first_track and track < 0: return
	if list == tracks and first == track and music != null and music.playing: return   # (the one playing: let it play)
	tracks = list
	first_track = first
	track = -1
	ready_index = -1
	ready_stream = null
	load_fails = 0
	list_gen += 1
	want_next = music != null and music.playing   # (playing: over to the new one as soon as it is read)
	_load_track(first_track)


func _load_track(i: int) -> void:
	if load_task >= 0 or i == ready_index: return
	load_index = i
	load_gen = list_gen
	var entry := tracks[i]
	load_task = WorkerThreadPool.add_task(func() -> void:
		var path := entry
		if entry.begins_with("box:"):   # (read out of the game now: ~0.4 s, here on the worker)
			var p := entry.split(":")
			path = box.fetch(p[1], int(p[2]))
		load_path = path
		if path == "": load_stream = null
		else: load_stream = AudioStreamOggVorbis.load_from_file(path) if path.get_extension().to_lower() == "ogg" else AudioStreamWAV.load_from_file(path))


# Each frame: a finished load is taken; a track waiting for it starts.
func _music_loads() -> void:
	if load_task >= 0 and WorkerThreadPool.is_task_completed(load_task):
		WorkerThreadPool.wait_for_task_completion(load_task)
		load_task = -1
		if load_gen != list_gen:   # (for the playlist before this one)
			load_stream = null
			_load_track(first_track if track < 0 else (track + 1) % tracks.size())
			return
		ready_index = load_index
		ready_stream = load_stream
		ready_path = load_path
		load_stream = null
		if ready_stream == null:   # (it could not be read: the one after, unless none can)
			load_fails += 1
			ready_index = -1
			if load_fails < tracks.size():
				track = load_index
				_load_track((load_index + 1) % tracks.size())
			return
		load_fails = 0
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
	var artex := Look.surface("artex", Color(0.9, 0.88, 0.82), 1.2, true, 1.0, 1.0)   # (room3.gd: the house's ceilings)
	_slab(Vector3(x1, H, ez - hz - 0.2), Vector3(sx0, H + 0.2, ez + hz + 0.2), artex)
	_slab(Vector3(x1 + 0.2, 0, ez - hz - 0.2), Vector3(sx0, H, ez - hz), wall)
	_slab(Vector3(x1 + 0.2, 0, ez + hz), Vector3(sx0, H, ez + hz + 0.2), wall)
	var bulb_at := Vector3(x1 + 1.3, H - 0.32, ez)
	Look.bulb(self, Vector3(bulb_at.x, H, bulb_at.z), H - bulb_at.y, Color(1.0, 0.8, 0.55), 3.4, LAYER)   # (a real one: look.gd)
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
		Vector2(sx0, roof0 + 0.2)]), ez - hz - 0.2, ez + hz + 0.2, artex, LAYER)
	# THE STAIRS READ (the overhaul, owner 2026-12-18: "make the stairwell read better"): a rail down each wall with a
	# strip of light along its top - the house's warm white at the foot, the Zone's colours by the top (the top two: the
	# light show's, rail_mats) - a shadowed lamp for each stretch (before: three purple lamps of 0.3 .. 0.08, the
	# steps black), and a brass nosing on every step's edge
	# THE BANNISTERS (owner 2026-12-26: "more realistic and then change into neon tubing by halfway"): the house's own
	# for the lower half - a round wooden handrail on brass brackets, a hand's width off the paper, its ends turned back
	# to the wall -, a brass collar at the half, and from there a glass tube of light on small black stand-offs: the
	# Zone's colours, the light show's (rail_mats). --x=oldrails: the strips before.
	var rail_end := sx0 + (TOP - 0.1 - RAIL) / RISE * RUN   # (where the rail would rise past the walls' tops)
	var dark_rail := Look.paint(Color(0.05, 0.04, 0.04), 0.5)
	var old_rails: bool = main.tries.has("oldrails")
	var rail_wood := Look.surface("wood_66", Color(0.62, 0.4, 0.24), 0.5, false, 0.38)
	var rail_brass := Look.paint(Color(0.78, 0.6, 0.26), 0.32, 1.0)
	var slope := Vector3(RUN, RISE, 0).normalized()
	var rail_y := func(x: float) -> float: return (x - sx0) / RUN * RISE + RAIL + 0.03
	var half := lerpf(sx0, rail_end, 0.5)
	for k in 4:
		var xa := lerpf(sx0, rail_end, k / 4.0)
		var xb := lerpf(sx0, rail_end, (k + 1) / 4.0)
		var ya := (xa - sx0) / RUN * RISE + RAIL
		var yb := (xb - sx0) / RUN * RISE + RAIL
		var colour := Color(1.0, 0.78, 0.5).lerp(Color(0.7, 0.2, 1.0), k / 3.0)
		var strip := Look.glow(colour, [0.9, 0.8, 1.0, 1.2][k] * (1.0 if old_rails else 1.6))
		if k >= 2: rail_mats.append(strip)
		for side in [-1.0, 1.0]:
			if old_rails:
				var z0: float = ez + side * (hz - 0.042)
				var z1: float = ez + side * (hz - 0.012)
				Geom.solid(self, PackedVector2Array([Vector2(xa, ya + 0.042), Vector2(xb, yb + 0.042), Vector2(xb, yb + 0.056), Vector2(xa, ya + 0.056)]), minf(z0, z1), maxf(z0, z1), strip, LAYER)
				var w0: float = ez + side * (hz - 0.05)
				var w1: float = ez + side * (hz - 0.002)
				Geom.solid(self, PackedVector2Array([Vector2(xa, ya), Vector2(xb, yb), Vector2(xb, yb + 0.042), Vector2(xa, ya + 0.042)]), minf(w0, w1), maxf(w0, w1), dark_rail, LAYER)
			elif k >= 2:   # the tube of light, 5 cm off the wall
				var zt: float = ez + side * (hz - 0.05)
				Look.tube(self, PackedVector3Array([Vector3(xa, rail_y.call(xa), zt), Vector3(xb, rail_y.call(xb), zt)]), 0.011, strip, LAYER, 8, Vector3(0, 0, 1)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Look.omni(self, Vector3((xa + xb) / 2.0, (ya + yb) / 2.0 + 0.85, ez), colour, [0.55, 0.5, 0.55, 0.7][k], 5.5, LAYER)
	if not old_rails:
		var wood_st := SurfaceTool.new()
		wood_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var brass_st := SurfaceTool.new()
		brass_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var dark_st := SurfaceTool.new()
		dark_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for side in [-1.0, 1.0]:
			var zr: float = ez + side * (hz - 0.07)      # the handrail's middle: 7 cm off the paper
			var zw: float = ez + side * hz               # the wall
			var foot := Vector3(sx0 - 0.25, rail_y.call(sx0 - 0.25), zr)
			var top := Vector3(half, rail_y.call(half), zr)
			# the wood: its foot turned back to the wall, then the run to the half
			var pts := PackedVector3Array([Vector3(foot.x - 0.05, foot.y - 0.03, zw - side * 0.004), Vector3(foot.x - 0.035, foot.y - 0.02, zr + side * 0.03), foot])
			var n := 10
			for i in range(1, n + 1): pts.append(foot.lerp(top, float(i) / n))
			Look.tube_into(wood_st, pts, 0.022, 12, Vector3(0, 0, 1))
			# the brass collar where the wood stops and the tube of light begins
			Look.tube_into(brass_st, PackedVector3Array([top - slope * 0.03, top + slope * 0.035]), 0.026, 12, Vector3(0, 0, 1))
			Look.tube_into(brass_st, PackedVector3Array([top + slope * 0.035, top + slope * 0.06 + Vector3(0, 0, side * 0.02)]), 0.016, 10, Vector3(0, 1, 0))
			# the brackets: a rose on the wall, an arm out and up under the rail
			var bx := sx0 - 0.1
			while bx < half:
				var under := Vector3(bx, rail_y.call(bx) - 0.022, zr)
				var rose := Vector3(bx, under.y - 0.05, zw)
				Look.tube_into(brass_st, PackedVector3Array([rose, rose - Vector3(0, 0, side * 0.006)]), 0.028, 12, Vector3(0, 1, 0))
				Look.tube_into(brass_st, PackedVector3Array([rose, Vector3(bx, under.y - 0.05, zr + side * 0.012), Vector3(bx, under.y - 0.012, zr), under]), 0.007, 6, Vector3(1, 0, 0))
				Look.tube_into(brass_st, PackedVector3Array([under - slope * 0.035, under + slope * 0.035]), 0.006, 6, Vector3(0, 0, 1))
				bx += 0.95
			# the tube's stand-offs: black, every 0.7 m, and its end caps
			var zt: float = ez + side * (hz - 0.05)
			var tx := half + 0.12
			while tx < rail_end:
				var at := Vector3(tx, rail_y.call(tx), zt)
				Look.tube_into(dark_st, PackedVector3Array([Vector3(tx, at.y, zw), at + Vector3(0, 0, side * 0.012)]), 0.005, 6, Vector3(0, 1, 0))
				Look.tube_into(dark_st, PackedVector3Array([at - slope * 0.012, at + slope * 0.012]), 0.014, 8, Vector3(0, 0, 1))
				tx += 0.7
			var end := Vector3(rail_end, rail_y.call(rail_end), zt)
			Look.tube_into(dark_st, PackedVector3Array([end - slope * 0.02, end + slope * 0.02, Vector3(end.x + 0.03, end.y, zw)]), 0.014, 8, Vector3(0, 1, 0))
		for e in [[wood_st, rail_wood], [brass_st, rail_brass], [dark_st, dark_rail]]:
			var mi := MeshInstance3D.new()
			mi.mesh = (e[0] as SurfaceTool).commit()
			mi.material_override = e[1]
			mi.layers = LAYER
			add_child(mi)
	var nosing := Look.paint(Color(0.55, 0.45, 0.28), 0.35, 0.9)
	for i in STEPS:
		var nx := sx0 + i * RUN
		var ny := (i + 1) * RISE
		Look.box(self, Vector3(nx - 0.004, ny - 0.03, ez - hz + 0.02), Vector3(nx + 0.03, ny + 0.004, ez + hz - 0.02), nosing, LAYER)
	# THE PLAIN: a dark floor with a sheen round the stairwell, under the whole dome (main.gd turns screen-space
	# reflections on up here for the sign and the Jaguar; the dome is see-through, so plain.gdshader reflects it itself)
	# (owner 2026-12-16: the VLM's dome in it, like fireworks reflected, and its light on it - plain.gdshader)
	plain_mat = ShaderMaterial.new()
	plain_mat.shader = load("res://plain.gdshader") as Shader
	var plain := plain_mat
	var hole := hz + 0.2
	var reach := 200.0   # (under the VLM's whole dome)
	_slab(Vector3(sx1 + DOME_AT - reach, TOP - 0.2, ez + hole), Vector3(sx1 + DOME_AT + reach, TOP, ez + reach), plain)
	_slab(Vector3(sx1 + DOME_AT - reach, TOP - 0.2, ez - reach), Vector3(sx1 + DOME_AT + reach, TOP, ez - hole), plain)
	_slab(Vector3(sx1, TOP - 0.2, ez - hole), Vector3(dn0, TOP, ez + hole), plain)
	_slab(Vector3(dn_open, TOP - 0.2, ez - hole), Vector3(sx1 + DOME_AT + reach, TOP, ez + hole), plain)
	_slab(Vector3(sx1 + DOME_AT - reach, TOP - 0.2, ez - hole), Vector3(open_x, TOP, ez + hole), plain)
	_well(open_x, sx1, true)
	_well(dn0, dn_open, false)
	plain_mat.set_shader_parameter("centre", Vector3(sx1 + DOME_AT, TOP, ez))
	_build_vlm()
	_build_logo()
	_build_tv()
	# the light show, and the lightsynths' panel
	rave = Rave.new()
	add_child(rave)
	rave.real_light = not main.tries.has("nobeamlight")
	rave.dry_ice = 0.0 if main.tries.has("nodryice") else 1.0
	rave.setup(Vector3(sx1 + DOME_AT, TOP, ez), LAYER, [Vector3(sx1 + 2.5, TOP, ez), Vector3(sx1 + MID_SPOT, TOP, ez), Vector3(tv_at.x - 1.2, TOP, ez - 0.5)])
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	panel = ZonePanel.new()
	layer.add_child(panel)
	panel.setup(self)
	tags = ZoneTags.new()
	layer.add_child(tags)
	tags.setup(main)
	for i in CARTS.size():
		tags.places.append(cart_at[i] + Vector3(0, 0.07, 0))
		tags.names.append("Play " + (CARTS[i][7] as String))
	if main.tries.has("zonelog"):   # (tests: where things are)
		print("zone: stairs %.2f .. %.2f (open from %.2f), axis z %.2f, top %.2f; tv %s, visitor's spot %s, round table %s; down %.2f .. open %.2f; T3K %s, T4K %s" % [sx0, sx1, open_x, ez, TOP, str(tv_at), str(spot), str(round_at), dn0, dn_open, str(stations[0].front) if stations.size() > 0 else "-", str(stations[1].front) if stations.size() > 1 else "-"])


# A STAIRWELL'S OPENING IN THE PLAIN, finished (the overhaul, owner 2026-12-18: "make the stairwell read better and
# tidy up the polys around the joins"): a dark kerb over the walls' tops round its three closed sides (before: the
# walls' own surface showed as strips level with the plain, inside a 5 cm lip one could not see in the dark), posts on
# it and a rail of light in the light show's colours (rail_mats) - the opening is seen from across the plain.
# x0 .. x1: the opening; closed_low: its closed end is x0 (one walks in at x1), else x1.
func _well(x0: float, x1: float, closed_low: bool) -> void:
	var hz := W / 2.0
	var kerb := Look.paint(Color(0.05, 0.045, 0.065), 0.35, 0.6)
	var post := Look.paint(Color(0.03, 0.03, 0.04), 0.4, 0.7)
	var k0 := hz - 0.02     # (the kerb: from just inside the wall's inner face to past its outer one)
	var k1 := hz + 0.27
	var end0 := x0 - 0.27 if closed_low else x1 - 0.02
	var end1 := x0 + 0.02 if closed_low else x1 + 0.27
	for side in [-1.0, 1.0]:
		Look.box(self, Vector3(minf(x0, end0), TOP, ez + side * k0), Vector3(maxf(x1, end1), TOP + 0.07, ez + side * k1), kerb, LAYER)
	Look.box(self, Vector3(end0, TOP, ez - k0), Vector3(end1, TOP + 0.07, ez + k0), kerb, LAYER)
	# (the open end: a metal threshold where the top step meets the plain)
	var open_at := x1 if closed_low else x0
	Look.box(self, Vector3(open_at - 0.04, TOP, ez - k0), Vector3(open_at + 0.04, TOP + 0.005, ez + k0), kerb, LAYER)
	var rz := hz + 0.12
	var rx := (x0 - 0.12) if closed_low else (x1 + 0.12)
	var light := Look.glow(Color(1.0, 0.1, 0.75), 1.2)
	rail_mats.append(light)
	var line := [Vector3(open_at, 0, ez - rz), Vector3(rx, 0, ez - rz), Vector3(rx, 0, ez + rz), Vector3(open_at, 0, ez + rz)]
	for i in 3:
		var a: Vector3 = line[i]
		var b: Vector3 = line[i + 1]
		var n := maxi(1, int(ceil(a.distance_to(b) / 1.3)))
		for j in range(0 if i == 0 else 1, n + 1):
			var at := a.lerp(b, float(j) / n)
			Look.box(self, Vector3(at.x - 0.016, TOP + 0.07, at.z - 0.016), Vector3(at.x + 0.016, TOP + RAIL - 0.03, at.z + 0.016), post, LAYER)
		var lo := Vector3(minf(a.x, b.x), 0, minf(a.z, b.z))
		var hi := Vector3(maxf(a.x, b.x), 0, maxf(a.z, b.z))
		Look.box(self, lo + Vector3(-0.018, TOP + RAIL - 0.03, -0.018), hi + Vector3(0.018, TOP + RAIL, 0.018), light, LAYER)
		Look.box(self, lo + Vector3(-0.01, TOP + 0.5, -0.01), hi + Vector3(0.01, TOP + 0.52, 0.01), post, LAYER)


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
	if main.tries.has("nostack"):   # (tests: the dome's shells left out - what they cost)
		stack.mesh_instance.visible = false
		if stack.mirror_instance != null: stack.mirror_instance.visible = false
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
	var film := Paths.film("t2k_logo.ogv")   # (the Deck: its small copy - paths.gd)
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
	var attract := Paths.film("t2k_attract.ogv")
	if FileAccess.file_exists(attract) and not main.tries.has("t2klive"):   # (tests: --x=t2klive - the game on the TV, as before)
		tv_film = VideoStreamPlayer.new()
		var tvs := VideoStreamTheora.new()
		tvs.file = attract
		tv_film.stream = tvs
		tv_film.loop = true
		tv_film.volume_db = -80.0
		tv_film.visible = false
		add_child(tv_film)


# The 24" black CRT on its table, the Jaguar beside it; its glass shows the Original picture's 4:3 middle.
# THE OVERHAUL (owner 2026-12-18): the set is a model (Museum\\models\\crt_tv.glb: ours since 2026-12-22, made by
# tools/museum/crt_tv.py in Blender; the picture on its own curved glass, crt_screen.gdshader), a black cloth
# hangs over the table (zone_tv_cloth.glb: tools/museum/cloth.py OUT --sheet 2.5 3.0 --at -1.25 1.5 --boxes
# "-0.35,-0.6,0,0.35,0.6,1.15" --floor 0 --drop 0.03 --cells 0.03 --frames 140 --bend 0.3 --stiff 8 --mass 0.25), and
# the two cartridges on the round table are Jaguar cartridges with their labels (_cart).
func _build_tv() -> void:
	var black := Look.paint(Color(0.03, 0.03, 0.035), 0.5)
	var table_top := TOP + TV_TABLE
	var tx := tv_at.x + 0.2   # (the table's middle, front to back)
	_slab(Vector3(tx - 0.35, TOP, ez - 0.6), Vector3(tx + 0.35, table_top, ez + 0.6), _mat(Color(0.03, 0.03, 0.03), 0.8))
	var cloth := Look.model("zone_tv_cloth.glb", LAYER)
	if cloth != null:
		var cm := Look.paint(Color(0.012, 0.012, 0.014), 0.92).duplicate() as StandardMaterial3D   # (plain: a weave's fine lines shimmered on its folds)
		cm.cull_mode = BaseMaterial3D.CULL_DISABLED   # (one skin: seen from under its hem too)
		for mi in Look.meshes(cloth): mi.material_override = cm
		cloth.position = Vector3(tx, TOP, ez)
		add_child(cloth)
		table_top += 0.014   # (the things stand on the cloth)
	crt_mat = ShaderMaterial.new()
	var tv := Look.model("crt_tv.glb", LAYER)
	var screen: MeshInstance3D = null
	if tv != null:
		tv.scale = Vector3.ONE * TV_SCALE
		tv.rotation.y = PI / 2.0   # (its face, the model's -z, to the stairs: -x)
		tv.position = Vector3(tx - 0.2, table_top, ez)
		add_child(tv)
		var glass_node := tv.find_child("Screen", true, false)
		if glass_node != null:
			for mi in Look.meshes(glass_node): screen = mi
	if screen != null:
		crt_mat.shader = load("res://crt_screen.gdshader") as Shader
		screen.material_override = crt_mat
		tv_glass = screen
		tv_at = Vector3(tx - 0.2, table_top + 0.268 * TV_SCALE, ez)
	else:   # (no model: the block-out's set, a flat glass on its front)
		_slab(Vector3(tx - 0.24, table_top, ez - 0.31), Vector3(tx + 0.24, table_top + 0.5, ez + 0.31), black)
		_slab(Vector3(tx - 0.27, table_top + 0.02, ez - 0.29), Vector3(tx - 0.24, table_top + 0.48, ez + 0.29), black)
		var glass := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.49, 0.3675)
		glass.mesh = q
		glass.layers = LAYER
		glass.position = Vector3(tx - 0.275, table_top + 0.26, ez)
		glass.rotation.y = -PI / 2.0   # (its face to -x)
		crt_mat.shader = load("res://crt_glass.gdshader") as Shader
		glass.material_override = crt_mat
		add_child(glass)
		tv_glass = glass
		tv_at = glass.position
	crt_mat.set_shader_parameter("picture", t2k.picture)
	crt_mat.set_shader_parameter("u0", 0.0)   # (t2k.exe sends the CRT only the Original's 4:3 middle - _crt_crop)
	crt_mat.set_shader_parameter("u1", 1.0)
	var jag := _model("jaguar", Vector3(tx - 0.05, table_top, ez + 0.455), -PI / 2.0)
	if jag == null:
		_slab(Vector3(tx - 0.16, table_top, ez + 0.37), Vector3(tx + 0.07, table_top + 0.065, ez + 0.58), black)
		_slab(Vector3(tx - 0.03, table_top + 0.065, ez + 0.43), Vector3(tx + 0.03, table_top + 0.07, ez + 0.52), _mat(Color(0.4, 0.05, 0.05), 0.4))
	else: jag.scale = Vector3.ONE * TV_SCALE   # (as the set beside it)
	if jag != null and not t2k.absent:   # (tools/museum/jaguar.py: ours, from photos of a real one; the game it plays is in its slot)
		var cart := _cart("t2k", Color(0.75, 0.1, 0.05))
		cart.scale = Vector3.ONE * 0.92
		cart.position = Vector3(0, 0.0235, -0.085)
		jag.add_child(cart)
	Look.omni(self, Vector3(tv_at.x - 0.5, tv_at.y, ez), Color(0.4, 0.5, 1.0), 0.25, 3.0, LAYER).light_specular = 0.0   # (the glass's glow on the cloth and the floor; no bright dot of it in the glass)
	_spot(Vector3(tx - 2.2, TOP + 4.2, ez + 0.3), Vector3(tx - 0.2, table_top, ez + 0.15), 0.9)
	# the round table beside it (the visitor's left as they face the TV), the other cartridges on it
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
	top.material_override = Look.paint(Color(0.05, 0.045, 0.05), 0.3)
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
	# (each stands on the table leaning back on a rest, its label to where the visitor stands at the TV)
	var to_visitor := Vector3(spot.x - rt.x, 0, spot.z - rt.z).normalized()
	var across := to_visitor.cross(Vector3.UP)
	for i in CARTS.size():
		var c: Array = CARTS[i]
		var off := i - (CARTS.size() - 1) / 2.0
		var holder := Node3D.new()
		holder.position = rt + Vector3(0, 0.98, 0) + across * (off * 0.21) + to_visitor * (0.06 - 0.05 * absf(off))
		holder.rotation.y = atan2(to_visitor.x, to_visitor.z) - off * 0.22
		add_child(holder)
		Look.box(holder, Vector3(-0.06, 0, -0.078), Vector3(0.06, 0.058, -0.042), black, LAYER)   # (the rest)
		var cart := _cart(c[0], c[2])
		cart.rotation.x = -0.5
		cart.scale = Vector3.ONE * CART_SCALE
		holder.add_child(cart)
		cart_at.append(holder.position + Vector3(0, 0.045, 0))
	_spot(rt + Vector3(-1.6, 4.0, -0.4), rt + Vector3(0, 0.98, 0), 0.8)


# A JAGUAR CARTRIDGE (owner 2026-12-18, his photo of Defender 2000's: "let's make our carts look like this, with a
# Space Horse cover too"): the dark grey shell, the rounded grip across its top, the ribbed foot, and its label -
# Museum\\art\\carts\\<id>.png (tools/museum/cart_labels.py: Defender 2000's own from the photo; Space Horse's made of the
# Tempest Collection's cover in the same layout), a plain colour where the museum has not made them. Standing: its
# foot's middle at the origin, the label facing +z.
func _cart(id: String, colour: Color) -> Node3D:
	var n := Node3D.new()
	var shell := Look.paint(Color(0.085, 0.085, 0.09), 0.62)
	Look.box(n, Vector3(-0.054, 0, -0.009), Vector3(0.054, 0.079, 0.009), shell, LAYER)
	var grip := MeshInstance3D.new()
	var bar := CapsuleMesh.new()
	bar.radius = 0.0115
	bar.height = 0.124
	bar.radial_segments = 20
	grip.mesh = bar
	grip.rotation.z = PI / 2.0
	grip.scale = Vector3(1.0, 1.0, 1.15)
	grip.position = Vector3(0, 0.086, 0)
	grip.layers = LAYER
	grip.material_override = shell
	n.add_child(grip)
	for r in 8:   # (the foot's ribs)
		var y := 0.004 + r * 0.0028
		Look.box(n, Vector3(-0.05, y, 0.009), Vector3(0.05, y + 0.0013, 0.0098), shell, LAYER)
	var sticker := StandardMaterial3D.new()
	sticker.roughness = 0.28
	var picture: ImageTexture = Look._texture(Paths.at("Museum/art/carts/%s.png" % id))
	if picture != null:
		sticker.albedo_texture = picture
		sticker.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	else: sticker.albedo_color = colour
	var label := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.097, 0.0443)
	label.mesh = q
	label.position = Vector3(0, 0.0495, 0.0092)
	label.layers = LAYER
	label.material_override = sticker
	n.add_child(label)
	return n


# The side stations (station.gd).
func _build_stations(ud: String, port: int) -> void:
	var t3k := Exhibit.new("t3k", port + 4, ud.path_join("room4_t3k"))
	t3k.program = "tempest/t3k.exe"
	t3k.program_args = PackedStringArray(["--winsize=1280x720"])
	t3k.asleep = true
	var t4k := Exhibit.new("t4k", port + 10, ud.path_join("room4_t4k"))
	t4k.asleep = true
	# (their 1280 x 720 pictures read off the museum's own thread - exhibit.gd THE READER; owner 2026-12-21, the Deck:
	# T3K played ~55 fps, the museum's scripts 12 ms a frame; --x=noreader the old way)
	t3k.read_thread = not main.tries.has("noreader")
	t4k.read_thread = not main.tries.has("noreader")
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
	var helper := Paths.at("build/tempest/t4k/xinput1_4.dll")
	if dir == "": t4.missing = "Tempest 4000 isn't installed (Steam)"
	elif not FileAccess.file_exists(helper): t4.missing = "build its helper (tools\\tempest\\build_t4k_helper.bat)"
	else:
		t4.missing = ""
		t4k.steam_app = T4K_APP
		# (Steam may start either of its builds - Win10 or Win7-8 - so the port is left in the game's own folder, above
		# both, and the helper goes into both as the launcher puts it: xinput1_4 and xinput1_3)
		t4k.port_file = dir.path_join("t4k_museum.txt")
		if main.have.proton:   # (the Deck and any other Proton machine, as room6.gd _deck_start: from its folder - the Win7-8 build, whose music plays under Proton)
			t4k.steam_exe = dir.path_join("Win7-8/Tempest4000.exe")
			t4k.told_size = SteamGames.DECK_SIZE
			if SteamGames.wine(): SteamGames.tell_wine(["t4k"])
		elif not main.tries.has("steamstart"):   # (a PC: from its folder too - room6.gd _deck_start says why; the build Steam starts there)
			t4k.steam_exe = dir.path_join("Win10/Tempest4000.exe")
		if main.quit_after < 0 or main.tries.has("t4k"):
			for build in ["Win10", "Win7-8"]:
				for dll in ["xinput1_4.dll", "xinput1_3.dll"]:
					var ours := Paths.at("build/tempest/t4k/" + dll)
					var theirs := dir.path_join(build + "/" + dll)
					if FileAccess.file_exists(ours) and FileAccess.get_md5(ours) != FileAccess.get_md5(theirs):
						if DirAccess.copy_absolute(ours, theirs) != OK: push_warning("couldn't put the Tempest 4000 helper in " + theirs)
		else:
			t4.missing = "a scripted run (--x=t4k to start it)"
	t4.ok = t4.missing == ""
	# NOT HERE (have.gd): Tempest 3000's disc image not brought, Tempest 4000 not bought - roped off, a sign
	if not main.have.ready("t3k"): stations[0].close_off("t3k", true)
	if not main.have.ready("t4k"): stations[1].close_off("t4k", false)
	# the VLM2 dome
	vlm2 = Exhibit.new("vlm2", port + 11, ud.path_join("room4_vlm2"))
	vlm2.program = "lightsynth/vlm2.exe"
	vlm2.program_args = _vlm2_args()
	vlm2.asleep = true
	vlm2.absent = not main.have.ready("vlm2")
	if not main.tries.has("noglow"):
		glow2 = _glow(vlm2.picture, glow2_mats)
		for g in glow2: g.visible = false
		for m in glow2_mats: m.set_shader_parameter("contrast", 0.85)


func _steam_dir(folder: String, exe: String) -> String:
	for r in SteamGames.libraries():   # (steam_games.gd: where Steam says it is)
		var d: String = (r as String).path_join("steamapps/common").path_join(folder)
		if FileAccess.file_exists(d.path_join(exe)): return d
	return ""


# Which lightsynth the places give the dome (WHICH LIGHTSYNTH HAS THE DOME): set where the visitor is, kept between.
func _sky_place(p: Vector3) -> void:
	if not up(p) or stations.size() < 2: return
	var at := Vector2(p.x, p.z)
	if at.distance_to(Vector2(stations[0].front.x, stations[0].front.z)) < T3K_ZONE: sky_at = 1
	elif at.distance_to(Vector2(sx1, ez)) < STAIR_ZONE or at.distance_to(Vector2(tv_at.x, ez)) < T2K_ZONE \
			or at.distance_to(Vector2(stations[1].front.x, stations[1].front.z)) < T2K_ZONE: sky_at = 0


# The lightsynth the dome shows now: the panel's tab while it is up, else the place's.
func _sky() -> int:
	return synth_sel if synth and synth_sel < 2 else sky_at


# VLM-2's sky: in while it has the dome (dimmed while Tempest 3000 is played, as the VLM is for Tempest 2000), the
# VLM out; its program woken as it comes, put to sleep 5 s after it has gone.
func _vlm2_dome(delta: float, hz: float, on: bool) -> void:
	var t3: Node = stations[0] if stations.size() > 0 else null
	# never with the VLM (it fades as this comes); out while Tempest 2000 or 4000 is played (as the VLM goes)
	var busy := _station_busy()
	var want: bool = on and t3 != null and _sky() == 1 and not playing and (busy < 0 or busy == 0) and not main.tries.has("novlm2")   # (tests: novlm2 - kept off)
	if want and vlm2.asleep: vlm2.wake()
	vlm2_idle = 0.0 if want else vlm2_idle + delta
	if not vlm2.asleep and (not on or vlm2_idle > 5.0):
		vlm2.sleep()
		vlm2_effect = -1
	if not vlm2.asleep:
		vlm2.poll()
		vlm2.volume = 0
		# (while Tempest 3000 is played - the dome at a quarter - VLM-2 runs at 60, every other tick at 120 Hz: the
		# graphics card shared by T3K, VLM-2 and the museum held T3K's play to ~94 fps; as Neon behind Space Giraffe)
		# THE DECK (owner 2026-12-21: T3K played ~55 fps, the museum's scripts 12 ms a frame - T3K's picture and VLM-2's
		# 960 x 720 both read and uploaded each frame): played there, VLM-2 at about 30 a second; walking, everywhere,
		# at about the Jaguar's 60 (as the VLM: every round(hz / 60) frames - at the Deck's 90 it ran every frame)
		var played: bool = t3 != null and t3.playing
		var every := maxi(1, roundi(hz / 30.0)) if played and main.have.deck else (2 if played and hz > 90.0 else maxi(1, roundi(hz / 60.0)))
		if frames % every == 0:
			var mine := synth and _sky() == 1
			var b2: int = int(synth_pad[0]) if mine else 0
			vlm2.send_tick(b2, synth_pad[1] if mine else [0, 0, 0, 0, 0, 0], mine, hz / every)
			vlm2.take(false)
		if vlm2.state.size() >= 16 and vlm2.state.slice(0, 4).get_string_from_ascii() == "VLM2":   # (vlm2_main.cpp: its state)
			vlm2_effect = vlm2.state.decode_s32(4)
			vlm2_count = vlm2.state.decode_s32(12)
			vlm2_hands.step(main, vlm2, self)
		if vlm2.pic_w > 0:
			for m in glow2_mats: m.set_shader_parameter("picture", vlm2.picture)
		if main.tries.has("t3klog") and frames % 300 == 0 and vlm2.picture_image != null and vlm2.pic_w > 0:   # (tests: its own picture)
			vlm2.picture_image.save_png(str(main.userdata).path_join("vlm2_dome_%d.png" % frames))
			print("vlm2 dome: frame %d picture %dx%d taken %d k %.2f" % [frames, vlm2.pic_w, vlm2.pic_h, vlm2.taken, vlm2_k])
	vlm2_k = move_toward(vlm2_k, 1.0 if want and vlm2.pic_w > 0 else 0.0, delta / 2.0)
	var dimmed := 0.25 if t3 != null and t3.playing else 1.0
	var k2 := smoothstep(0.0, 1.0, vlm2_k) * dimmed * (int(look.dome) / 100.0)
	for g in glow2: g.visible = vlm2_k > 0.001
	for i in glow2_mats.size(): glow2_mats[i].set_shader_parameter("gain", VLM2_GAIN * k2)


# Whether a film's screen is in the camera's view (its film decoded only then: Geom.in_view).
# (a phone: low on the stairs only the plain's glow is seen, and the Zone's films were 7 ms of its frame: they start half way up)
func _below(p: Vector3) -> bool:
	return Paths.phone and here and on_stairs(p) and p.y < TOP * 0.45


func in_sight(vi: VisualInstance3D) -> bool:
	return Geom.in_view(get_viewport().get_camera_3d(), vi)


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
		# (the open part - past open_x - has no plain over it: always the stairs. 2026-12-18, the owner could climb but
		# not walk back down: feet on the plain were always nearer TOP than the step below, so the visitor walked out
		# over the opening at TOP)
		y = TOP if p.x <= open_x and p.y > TOP - 1.0 and absf(p.y - TOP) < absf(p.y - stair) else stair
	elif p.y > TOP - 1.0:
		y = TOP
	# (a jump of more than a step: not a floor - stay. From the ground too, 2026-12-24: the stairs pass over the plaza
	# beside an ox head, and a visitor on its floor was lifted into them and stuck - Jeff Minter; walk_check.gd)
	if absf(y - p.y) > 0.5: return p.y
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
	return p.y > 1.2 and not (not_up.is_valid() and not_up.call(p))


func contains(p: Vector3) -> bool:
	if up(p): return true
	return absf(p.z - ez) < W / 2.0 + 0.3 and p.x > x1 + 0.05 and p.x < sx1 + 0.5 and on_stairs(p)


func allowed(p: Vector3) -> bool:
	var hz := W / 2.0 - 0.3
	if p.x >= x1 - 0.35 and p.x <= x1 + 0.4 and absf(p.z - ez) < 0.3: return door_k > 0.6     # (the doorway)
	if p.x > x1 + 0.4 and p.x <= sx1 + 0.6 and absf(p.z - ez) < hz and on_stairs(p):          # the corridor, the stairs
		if p.x > sx1: return p.y > TOP - 1.0                                                     # (the plain's edge at the top step)
		return p.x <= open_x or p.y < (p.x - sx0) / RUN * RISE + 0.6                               # (the open part: only on the steps - not out over the opening from the plain)
	if not up(p) or p.y < TOP - 1.0: return false
	if p.x < sx1 - 40.0 or p.x > sx1 + 100.0 or absf(p.z - ez) > 50.0: return false             # (the plain's edges)
	if p.x > open_x - 0.6 and p.x < sx1 and absf(p.z - ez) < W / 2.0 + 0.5: return false       # (the stairwell's opening)
	if p.x > tv_at.x - 0.15 and p.x < tv_at.x + 0.9 and absf(p.z - ez) < 0.9: return false     # (the TV's table)
	if Vector2(p.x - round_at.x, p.z - round_at.z).length() < 0.6: return false                 # (the round table)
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
	var vs: Vector2 = main.view_size()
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
	if aimed < 0 and t2k.absent:   # (Tempest 2000 not brought: the Game Files folder - have.gd; the cartridges still play)
		main.have.open_files()
		main._say("Tempest 2000: add your copy to the Game Files folder", 3.0)
		return true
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
		var vlm_on: bool = main.menu == null or main.menu.zone_vlm   # (the menu's "Tempest Zone light machine": off -
		var leaving: bool = main.room5 != null and main.room5.coming_down   # (on the way down: the tunnel's on instead - room5.gd)
		if leaving: vlm_on = false
		if not vlm_on and not vlm.asleep: vlm.sleep()               # the dome stands still - museum_menu.gd)
		# (ONE START - 2026-12-26, the Deck: 30 - 67 frames over 20 ms on the stairs. The VLM was started as the visitor
		# came, without its tune, and again 70 ms on as the first track began; on the Deck the first stayed, was ended
		# 5 s on and a third started. Now it waits for the tune it will hear - VLM_WAIT s at the most.)
		var tune_known: bool = vlm_music != "" or int(look.music) == 1
		if vlm.asleep and tracks.size() > 0 and vlm_on and not tune_known and vlm_held < 0.0: vlm_held = Time.get_ticks_msec() / 1000.0
		if vlm.asleep and tracks.size() > 0 and vlm_on and (tune_known or main.tries.has("vlmtwice") or Time.get_ticks_msec() / 1000.0 - vlm_held > VLM_WAIT):
			vlm_held = -1.0
			vlm.wake()
			if main.tries.has("prof"): print("prof: vlm wake %.1f ms" % ((Time.get_ticks_usec() - tw) / 1000.0))
	elif not t2k.asleep or not vlm.asleep:
		if not t2k.asleep: t2k.sleep()
		vlm.sleep()
		for c in carts:
			if not c.asleep: c.sleep()
	_sky_place(p)
	if was_in and not in_part and look != saved_look:   # (left the Zone: what was set and not saved is gone)
		look = saved_look.duplicate()
		vlm.program_args = _vlm_args()
		vlm2.program_args = _vlm2_args()
	was_in = in_part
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
	about = "" if not near_tv or playing else ("t2k" if aimed < 0 else CARTS[aimed][6] as String)
	if playing and game < 0 and tv_film != null and not _t2k_live(): prompt = "Tempest 2000 is starting..."
	elif playing: prompt = ("Tempest 2000" if game < 0 else CARTS[game][1]) + "\n{BACK} Its menu\n{R3} %s\n{LEAVE} Close" % VIEWS[(view + 1) % VIEWS.size()]
	elif near_tv and aimed >= 0: prompt = ""   # (its tag over the cartridge says it: zone_tags.gd)
	elif near_tv and t2k.absent: prompt = "Tempest 2000 on the Jaguar: out of order\n{A} Open the Game Files folder\nMore cartridges on the table"
	elif near_tv: prompt = "Tempest 2000 on the Jaguar\n{A} Play it\nMore cartridges on the table"
	var joypads: Array[int] = main.joypads()
	tags.step(delta, near_tv and not playing and not synth and active and in_part, aimed, joypads[0] if not joypads.is_empty() else -1)
	for st in stations:
		if st.prompt != "": prompt = st.prompt
		if st.about != "": about = st.about
	# the music: from the stairs' middle up, louder as one climbs; down while the game is played (it has its own)
	# (owner 2026-12-16: one track, very quietly from just through the bedroom's door, full by the top of the stairs)
	var want := lerpf(0.03, 1.0, smoothstep(0.0, TOP, p.y)) * fade if contains(p) and active else 0.0
	if playing or _station_busy() >= 0: want *= 0.0
	# THE PC'S OWN SOUND instead (the panel's MUSIC tab): the music silent, the VLM started again without its tune (it
	# listens to the PC then, as VLM-2 always does), the light show on the music box's ears
	var pc := int(look.music) == 1
	if pc: want = 0.0
	if pc != pc_was:
		pc_was = pc
		vlm.program_args = _vlm_args()
		if not vlm.asleep:
			vlm.sleep()
			vlm.wake()
	box.listen(pc and active and in_part, "zone")
	_music(delta, want)
	# the Jaguar's program
	var t0 := Time.get_ticks_usec()
	var buttons: int = pad[0]
	if main.tries.has("zonefire") and playing and frames >= 900 and (frames / 20) % 2 == 0: buttons |= 1 << JOY_BUTTON_A   # (tests: A for the played game)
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
	# THE ZONE ON THE DECK (2026-12-20, owner: "around 20fps"): the museum and vlm.exe shared the Deck's four cores, the
	# VLM ticked at the screen's rate (90 / 120 a second), its finished picture 640 x 480 - the Zone ran at the VLM's
	# pace (18 fps, the VLM 12-18 pictures a second). Held to two cores here: 86 fps; no VLM 118; the VLM ticked at
	# about the Jaguar's 60 (every other frame at 120 Hz; 45 at the Deck's 90) and its picture 320 x 240: 115.
	var every := maxi(1, roundi(hz / 60.0))
	if not vlm.asleep and stack.level > 0.0 and frames % every == 0:
		var mine := synth and _sky() == 0
		vlm.send_tick(int(synth_pad[0]) if mine else 0, synth_pad[1] if mine else [0, 0, 0, 0, 0, 0], mine, hz / every)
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
	vlm_k = move_toward(vlm_k, 0.0 if playing or _station_busy() >= 0 or (synth and synth_sel == 1) or (main.room5 != null and main.room5.coming_down) else 1.0, delta / 1.5)
	var dome_k := int(look.dome) / 100.0   # (the panel: the dome's brightness)
	var td := Time.get_ticks_usec()
	_vlm2_dome(delta, hz, active and in_part and not (main.room5 != null and main.room5.coming_down))
	if frames > 600: prof.vlm2 = prof.get("vlm2", 0) + Time.get_ticks_usec() - td
	var vk := smoothstep(0.0, 1.0, vlm_k) * (1.0 - smoothstep(0.0, 1.0, vlm2_k))
	stack.level = vk
	stack._param("brightness", stack.brightness * vk * dome_k)
	for m in glow_mats: m.set_shader_parameter("gain", 0.7 * vk * dome_k)
	stack.mesh_instance.visible = vk > 0.001
	if stack.mirror_instance != null: stack.mirror_instance.visible = vk > 0.001
	if glow != null:
		glow.visible = vk > 0.001
		glow_mirror.visible = vk > 0.001
	vlm_lamp.light_energy = lerpf(vlm_lamp.light_energy, (2.5 + 10.0 * c.get_luminance()) * vk * dome_k, minf(1.0, delta * 8.0))
	_show(delta, p, active and in_part, c)
	# THE SIGN: the logo's film, or - while played (owner 2026-12-16) - the game itself, cut out the same way (its
	# black left out); the logo's crop opens to the whole picture and the waving calms (it is hard to play on a flag)
	play_k = move_toward(play_k, 1.0 if playing else 0.0, delta / 1.2)
	var k := smoothstep(0.0, 1.0, play_k)
	backing.visible = k > 0.001 and not main.tries.has("noback")   # (tests: --x=noback, the backing left out)
	backing_mat.set_shader_parameter("shown", k)
	logo_mat.set_shader_parameter("v1", lerpf(0.74, 1.0, k))
	logo.scale.y = lerpf(0.74, 1.0, k)   # (the sheet's height)
	logo_mat.set_shader_parameter("wave", lerpf(1.0, 0.15, k))
	logo_mat.set_shader_parameter("solid", 0.0 if main.tries.has("noback") else k)   # (played: no cutout - the backing is black)
	logo_mat.set_shader_parameter("true_k", 0.0 if main.tries.has("oldgain") else k)   # (played: the game's own colours; tests: --x=oldgain)
	logo_mat.set_shader_parameter("top", 1.5)   # (the closest to the game's own: logs\t4k\d2k_cmp.png - 1.0 dimmed its whites, 6 bloomed them)
	logo.visible = logo_film != null or playing
	# (under the game's picture, or not looked at; OUT OF SIGHT, held too - owner 2026-12-21, the Deck: the Zone's films
	# decoded on the main thread took 33-44 ms of each frame; Geom.in_view)
	if logo_film != null: logo_film.paused = game_played() or not in_sight(logo) or _below(p)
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
	if synth and not (active and in_part): synth_end()   # (gone from the zone - the menu's warp: the mode left)
	if synth: prompt = ""   # (the panel says it all; hidden, nothing)
	elif prompt == "" and active and in_part and synth_can(p): prompt = "{X} The lightsynths' panel"
	_synth_tests()
	var t3 := Time.get_ticks_usec()
	if main.tries.has("prof") and music != null and music.playing and frames % 60 == 0: print("prof: music %.0f dB at frame %d, x %.1f y %.1f%s" % [music.volume_db, frames, p.x, p.y, " (played)" if playing else ""])
	if frames > 600:
		prof.t2k = prof.get("t2k", 0) + t1 - t0
		prof.vlm = prof.get("vlm", 0) + t2 - t1
		prof.sign = prof.get("sign", 0) + t3 - t2
		prof.n = prof.get("n", 0) + 1


# A game is played in the zone (the Jaguar's, a cartridge's, or a side station's): the view is on it, and the zone's
# films are paused - they are decoded on the museum's own thread, ~1.2 ms a frame each, and played T3K / T2K ran at
# ~100 fps with the four going (owner 2026-12-18: "only getting around 100fps, but cpu and gpu are low"; the museum's
# thread was at a whole core: --x=mainprof).
func game_played() -> bool:
	return playing or _station_busy() >= 0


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
		# (a station's or a cartridge's game played: the CRT not looked at, its film held; the Jaguar's own starting:
		# the film on till its picture comes)
		tv_film.paused = _station_busy() >= 0 or (playing and game >= 0) or not in_sight(tv_glass) or _below(main.player_pos)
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
	_playlist()
	if tracks.is_empty(): return
	_music_loads()
	if music == null:
		music = AudioStreamPlayer.new()
		if rave != null: music.bus = rave.bus()   # (its own bus: the light show listens to it - zone_rave.gd)
		add_child(music)
		music.finished.connect(func() -> void:
			if main.tries.has("prof"): print("prof: track finished at frame %d" % frames)
			if not music.playing and not music_stopped: _next_track())
	if want > 0.001 and not music.playing and not want_next:
		# (ended by itself: the next one - music_player.gd step says why it is asked here)
		if track >= 0 and music.stream != null and music_stopped:   # (back again: the same track from its start, not the next)
			music_stopped = false
			music.volume_db = -80.0   # (from silence: _music brings it up)
			music.play()
		else: _next_track()
	var now := db_to_linear(music.volume_db) if music.playing else 0.0
	now = move_toward(now, want, delta * (2.0 if playing else 0.5))   # (out in half a second when the game starts)
	music.volume_db = linear_to_db(maxf(now, 0.0001))
	if want <= 0.001 and now <= 0.001 and music.playing:
		music.stop()
		music_stopped = true


func _next_track() -> void:
	var next := (first_track % tracks.size()) if track < 0 else (track + 1) % tracks.size()
	if ready_index != next:   # (not loaded yet: it starts when it is - _music_loads)
		want_next = true
		_load_track(next)
		return
	want_next = false
	music_stopped = false
	track = next
	if main.tries.has("prof"): print("prof: track %d starts at frame %d, x %.2f (the door %.2f), y %.2f" % [next, frames, main.player_pos.x, x1, main.player_pos.y])
	var path := ready_path
	music.stream = ready_stream
	if not music.playing: music.volume_db = -80.0   # (from silence, not a loud first frame: _music brings it up)
	music.play()
	if tracks.size() > 1:   # (the one after, while this plays)
		_load_track((track + 1) % tracks.size())
	if vlm != null and path != vlm_music:   # (the VLM listens to the same tune: started again on it -
		# not when it already hears this one: the first track's start made a second vlm.exe 4 ms after the first, which
		# lingered a few seconds after a run - 2026-12-17)
		vlm_music = path
		vlm.program_args = _vlm_args()
		if not vlm.asleep and int(look.music) == 0:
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
	# (320 x 240: its finished picture is only the soft glow behind the dome - _glow; the shells are its marks, sent
	# apart. 640 x 480 was 147 MB/s at 120 Hz - THE ZONE ON THE DECK, below)
	var a := PackedStringArray(["--exhibit-depth", "--winsize=320x240"])
	# (the room's look: the museum's own - a change every 30 s at random - or the visitor's)
	var auto := int(look.vlm_auto)
	a.append("--set=auto_fx=" + ("beats" if auto >= 9999 else str(auto)))
	a.append("--set=auto_order=" + ("next" if int(look.vlm_order) == 1 else "random"))
	a.append("--set=music_gain=%.2f" % (int(look.vlm_gain) / 100.0))
	if int(look.vlm_effect) >= 0:   # (else: the one it was on last)
		a.append("--set=fx_bank=%d" % (int(look.vlm_effect) / 9))
		a.append("--set=fx_effect=%d" % (int(look.vlm_effect) % 9 + 1))
	if vlm_music != "" and int(look.music) == 0: a.append("--music=" + vlm_music.replace("/", "\\"))   # (else: the PC's own sound)
	if main.tries.has("synthlog"): a.append("--from-launcher")   # (tests: its log - "effect: ..." - in its userdata)
	return a


func _vlm2_args() -> PackedStringArray:
	var a := PackedStringArray(["--winsize=960x720",   # (its picture alone is its sky now: 640 x 480 was soft over a whole dome)
		"--set=auto_change=" + ["off", "music", "timer"][clampi(int(look.vlm2_auto), 0, 2)],
		"--set=auto_seconds=%d" % int(look.vlm2_seconds),
		"--set=auto_order=" + ("next" if int(look.vlm2_order) == 1 else "random"),
		"--set=beat_detect=%d" % int(look.vlm2_beat),
		"--effect=%d" % int(look.vlm2_effect)])   # (the default: the tunnel's 51)
	for x in main.tries:   # (tests: vlm2fxN - that effect)
		if (x as String).begins_with("vlm2fx"): a.append("--effect=" + (x as String).substr(6))
	var quiet := Paths.at("Museum/audio/t3k/track01_vlm.wav")
	if FileAccess.file_exists(quiet): a.append_array(["--music=" + quiet, "--music-loop"])
	if main.tries.has("synthlog"): a.append("--from-launcher")
	return a


func _look_path() -> String:
	return museum_dir.path_join("tempest_zone.cfg")   # (the museum's own folder: userdata\museum, or a test's --userdata)


# The room's look as it was saved ([look]; the first ways' [lightsynths] - "this one's look kept" - are not read: they
# held no effect, only that one had been chosen).
func _load_look() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(_look_path()) != OK or not cfg.has_section("look"): return
	for k in DEFAULT_LOOK:
		var v: Variant = cfg.get_value("look", k, DEFAULT_LOOK[k])
		look[k] = str(v) if DEFAULT_LOOK[k] is String else int(v)
	saved_look = look.duplicate()
	look_is_saved = true


# The effects on now, as the panel's cells: the VLM's bank * 9 + effect - 1, VLM-2's number (-1: not known yet).
func vlm_now() -> int:
	if stack == null or stack.last.is_empty(): return -1
	return clampi(int(stack.last.bank) * 9 + int(stack.last.effect) - 1, 0, 89)


func vlm2_plays() -> bool:   # (the panel: its triggers are VLM-2's - vlm2_hands.gd)
	return _sky() == 1 and not vlm2.absent


func vlm2_hands_on() -> int:
	return Vlm2Hands.on(vlm2)


func vlm2_now() -> int:
	return vlm2_effect


# The look as SAVE would keep it: the effects on now in it (an effect that changes by itself is not kept: the
# lightsynth starts where it likes).
func _look_now() -> Dictionary:
	var l := look.duplicate()
	if int(l.vlm_auto) != 0: l.vlm_effect = -1
	elif vlm_now() >= 0 and int(l.vlm_effect) < 0: l.vlm_effect = vlm_now()
	if int(l.vlm2_auto) != 0: l.vlm2_effect = saved_look.vlm2_effect
	return l


func look_dirty() -> bool:
	return _look_now() != saved_look


# The panel: a setting changed - the room's from now (until the Zone is left, or saved), and the lightsynth's at once.
func look_set(key: String, value: int) -> void:
	look[key] = value
	match key:
		"vlm_auto":
			vlm.command(2, value)
			if value == 0 and vlm_now() >= 0: look.vlm_effect = vlm_now()   # (it stays on this one)
		"vlm_order": vlm.command(3, value)
		"vlm_gain": vlm.command(4, value)
		"vlm2_auto": vlm2.command(2, value)
		"vlm2_seconds": vlm2.command(3, value)
		"vlm2_order": vlm2.command(6, value)
		"vlm2_beat": vlm2.command(4, value)
	vlm.program_args = _vlm_args()
	vlm2.program_args = _vlm2_args()


# The panel: that effect (which: 0 the VLM, 1 VLM-2; cell: the panel's).
func pick(which: int, cell: int) -> void:
	if which == 0:
		look.vlm_effect = cell
		vlm.command(1, cell / 9, cell % 9 + 1)
	else:
		look.vlm2_effect = cell
		vlm2.command(1, cell)
	vlm.program_args = _vlm_args()
	vlm2.program_args = _vlm2_args()


# The panel's tabs here, and THE ROOM tab's own settings (zone_panel.gd: any room's panel - synth_desk.gd is the
# other rooms' side of it).
var room_title := "The room"
func panel_tabs() -> Array:
	return ["vlm", "vlm2", "room", "music"]


func tab_rows(kind: String) -> Array:
	if kind != "room": return []
	var pcts := []
	var pct_names := []
	for p in range(40, 170, 10):
		pcts.append(p)
		pct_names.append("%d%%" % p)
	return [["dome", "The dome's brightness", pcts, pct_names], ["show", "Light show", [0, 1, 2], ["Off", "Soft", "Full"]],
		["ice", "Dry ice", [0, 1], ["Off", "On"]], ["lasers", "Lasers", [0, 1], ["Off", "On"]], ["beams", "Spotlights", [0, 1], ["Off", "On"]]]


# THE PANEL'S MUSIC TAB: that track of that album (the album plays on from it); the PC's own sound instead; what is
# playing ([album id, track number]: ["", n] the Zone's own tunes); its name ([album, track]).
func music_pick(id: String, n: int) -> void:
	look.album = id
	look.track = n
	look.music = 0


func music_pc() -> void:
	look.music = 1


func music_now() -> Array:
	if track < 0 or track >= tracks.size(): return [str(look.album), int(look.track)]
	if tracks[track].begins_with("box:"):
		var p := tracks[track].split(":")
		return [p[1], int(p[2])]
	return ["", track]


func music_title() -> Array:
	if int(look.music) == 1: return ["The PC's sound", "Listening"]
	var now := music_now()
	var a: Dictionary = box.album(now[0]) if now[0] != "" else {}
	if not a.is_empty() and int(now[1]) < a.tracks.size():
		var waiting: bool = track < 0 or tracks[track] != "box:%s:%d" % [now[0], int(now[1])]
		return [a.title, a.tracks[int(now[1])].title + ("  ..." if waiting else "")]
	if int(now[1]) >= 0 and int(now[1]) < tracks.size() and now[0] == "": return ["Tempest 2000", tracks[int(now[1])].get_file().get_basename().capitalize()]
	return ["", "..."]


func music_random() -> void:
	if box.albums.is_empty(): return
	var now := music_now()
	var a: Dictionary = box.album(now[0]) if now[0] != "" else {}
	if a.is_empty(): a = box.albums[randi() % box.albums.size()]
	var n: int = randi() % a.tracks.size()
	if a.tracks.size() > 1 and a.id == now[0] and n == int(now[1]): n = (n + 1) % a.tracks.size()
	music_pick(a.id, n)


# Y in the panel: an effect at random on the lightsynth that has the dome.
func synth_random() -> void:
	if _sky() == 0:
		vlm.command(5)
		look.vlm_effect = -1
	else: vlm2.command(5)


func look_save() -> void:
	look = _look_now()
	if vlm2_now() >= 0 and int(look.vlm2_auto) == 0: look.vlm2_effect = vlm2_now()
	saved_look = look.duplicate()
	look_is_saved = true
	var cfg := ConfigFile.new()
	cfg.load(_look_path())
	if cfg.has_section("lightsynths"): cfg.erase_section("lightsynths")
	for k in look: cfg.set_value("look", k, look[k])
	cfg.save(_look_path())
	vlm.program_args = _vlm_args()
	vlm2.program_args = _vlm2_args()


func look_reset() -> void:
	look = DEFAULT_LOOK.duplicate()
	saved_look = look.duplicate()
	look_is_saved = false
	var cfg := ConfigFile.new()
	cfg.load(_look_path())
	for section in ["look", "lightsynths"]:
		if cfg.has_section(section): cfg.erase_section(section)
	cfg.save(_look_path())
	vlm.command(2, int(look.vlm_auto))
	vlm.command(3, int(look.vlm_order))
	vlm.command(4, int(look.vlm_gain))
	vlm2.command(1, int(look.vlm2_effect))
	vlm2.command(2, int(look.vlm2_auto))
	vlm2.command(3, int(look.vlm2_seconds))
	vlm2.command(6, int(look.vlm2_order))
	vlm2.command(4, int(look.vlm2_beat))
	vlm.program_args = _vlm_args()
	vlm2.program_args = _vlm2_args()


# X here: on the plain, a step past the stairs' top, nothing played.
func synth_can(p: Vector3) -> bool:
	return up(p) and p.y >= TOP - 0.05 and p.x > sx1 + 1.0 and not playing and _station_busy() < 0


func synth_begin() -> void:
	synth = true
	synth_pad = [0, [0, 0, 0, 0, 0, 0]]
	panel.open(sky_at)   # (the one up here now)


# The panel's tab: the dome shows that lightsynth (2, the room: the place's).
func synth_show(tab: int) -> void:
	synth_sel = tab


# B: done - what was set stays the room's while the visitor is in the Zone (saved: for good).
func synth_end() -> void:
	synth = false
	synth_pad = [0, [0, 0, 0, 0, 0, 0]]
	panel.close()


# (tests: --x=warp9,synthgo - the panel at 300; the VLM's effect 3-5 at 420, its auto change off at 540; VLM-2's tab at
# 660, its effect 73 at 780; the room's tab at 900, the light show soft at 930, saved at 960; done at 1200. A second run
# with the same --userdata opens with that look. --x=warp9,panelN: the panel on tab N from 300, left up - pictures;
# --x=panelhide: hidden at 420.)
func _synth_tests() -> void:
	for t in 4:
		if main.tries.has("panel%d" % t) and frames == 300 and synth_can(main.player_pos):
			synth_begin()
			panel._go_tab(t)
	if main.tries.has("panelalbum") and frames == 330 and synth:   # (tests: the MUSIC tab, its fourth album open)
		panel.menu.back()
		panel.menu.move(3)
		panel.menu.choose()
		panel.menu.move(4)
	if main.tries.has("simple") and frames == 200:   # (tests: the show without its dry ice, lasers and spotlights)
		for k in ["ice", "lasers", "beams"]: look_set(k, 0)
	if main.tries.has("musicgo"):   # (tests: the music box - a track of one game, of another, the PC's sound, back)
		if frames == 300 and synth_can(main.player_pos):
			synth_begin()
			panel._go_tab(3)
		match frames:
			420: music_pick("t4k", 2)
			720: music_pick("polybius", 0)
			1020: music_pc()
			1320: music_pick("t2k", 3)
		if frames % 60 == 0 and frames >= 240:
			print("music: frame %d  albums %d  %s  track %d of %d  playing %s  %.0f dB  vlm hears '%s'%s  pc %s bass %.4f  beats %d" % [frames, box.albums.size(), str(music_title()), track, tracks.size(),
				str(music != null and music.playing), music.volume_db if music != null else -99.0, vlm_music.get_file(), "" if int(look.music) == 0 else " (not: the PC)", str(int(look.music) == 1), box.bass, rave.beats if rave != null else 0])
	if main.tries.has("musicevery") and frames == 400:   # (tests: each album's first and last track made)
		WorkerThreadPool.add_task(func() -> void:
			while not box.listed: OS.delay_msec(50)
			for al in box.albums:
				for n in [0, al.tracks.size() - 1]:
					var t0 := Time.get_ticks_msec()
					var made: String = box.fetch(al.id, n)
					var f := FileAccess.open(made, FileAccess.READ) if made != "" else null
					print("musicevery: %s %d of %d '%s' %s %d KB in %d ms" % [al.id, n, al.tracks.size(), al.tracks[n].title if n >= 0 else "-", "made" if f != null else "NOT MADE", f.get_length() / 1024 if f != null else 0, Time.get_ticks_msec() - t0])
			print("musicevery: done"))
	if main.tries.has("panelhide") and frames == 420 and synth:
		panel.shown = false
		panel.hint_t = 5.0
	if main.tries.has("panelrow") and frames == 330 and synth: panel.row = 2
	if main.tries.has("zoneuse") and frames == 400:   # (tests: A by the Jaguar - its game played; zonefire then presses A)
		near_tv = true
		print("zoneuse: played %s" % str(use(main.player_pos, 0.0, 0.0)))
	if not main.tries.has("synthgo"): return
	if frames == 300 and synth_can(main.player_pos): synth_begin()
	if synth:
		match frames:
			420: pick(0, 2 * 9 + 4)
			540: look_set("vlm_auto", 0)
			660: panel._go_tab(1)
			780: pick(1, 73)
			900: panel._go_tab(2)
			930: look_set("show", 1)
			960: panel.row = 2
			961: panel.choose()
			1200: synth_end()
	if frames % 60 == 0 and frames >= 240 and frames <= 1500:
		print("synth: frame %d on %s tab %d  sky %d (place %d)  vlm %s  vlm2 %d of %d, asleep %s k %.2f  vk %.2f  saved %s dirty %s  look %s" % [frames, str(synth), synth_sel, _sky(), sky_at, ("%d-%d" % [int(stack.last.bank) + 1, int(stack.last.effect)]) if not stack.last.is_empty() else "-", vlm2_effect, vlm2_count, str(vlm2.asleep), vlm2_k, stack.level, str(look_is_saved), str(look_dirty()), str(look)])


# THE LIGHT SHOW (zone_rave.gd) and what follows it: the floor's web, the stairwells' rails. Off while a game is
# played (the dome goes too) and by the panel's "Light show".
func _show(delta: float, p: Vector3, on: bool, vlm_light: Color) -> void:
	if rave == null: return
	var want := 0.0
	if on and up(p) and not main.tries.has("noshow"):
		want = [0.0, 0.5, 1.0][clampi(int(look.show), 0, 2)] * smoothstep(0.0, 1.0, vlm_k if _sky() == 0 else maxf(vlm_k, vlm2_k))
		if playing or _station_busy() >= 0: want = 0.0
	var gain := db_to_linear(music.volume_db) if music != null and music.playing else 0.0
	rave.heard = box.bass * 8.0 if int(look.music) == 1 else -1.0   # (x 8: the PC's sound comes in lower than the bus's spectrum reads)
	rave.want_ice = float(int(look.ice))
	rave.want_lasers = float(int(look.lasers))
	rave.want_beams = float(int(look.beams))
	rave.update(delta, want, gain, p, vlm_light)
	plain_mat.set_shader_parameter("web", rave.level * (0.2 + 0.55 * rave.pulse))
	plain_mat.set_shader_parameter("phase", rave.phase)
	plain_mat.set_shader_parameter("web_colour", rave.tint)
	for i in rail_mats.size():
		var c: Color = rave.tint if i % 2 == 0 else rave.tint2
		rail_mats[i].emission = c
		rail_mats[i].emission_energy_multiplier = 1.1 + 1.6 * rave.pulse * rave.level


func close() -> void:
	box.close()
	t2k.close()
	vlm.close()
	for c in carts: c.close()
	for st in stations: st.close()
	vlm2.close()


func state_text() -> String:
	return "room 4: %s   the Jaguar %s%s   the VLM %s, %d slices   music %s" % ["here" if here else "away",
		"off" if t2k.asleep else "on, %d pictures" % t2k.taken, " (played)" if playing else "",
		"off" if vlm.asleep else "on", stack.fed, "none" if tracks.is_empty() else "%d / %d" % [track + 1, tracks.size()]] + ("\n  the Jaguar's link: " + t2k.stats_text() if not t2k.asleep else "")
