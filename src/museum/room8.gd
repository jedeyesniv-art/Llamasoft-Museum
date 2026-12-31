# THE WAY TO THE HOLODECK (owner 2026-12-17; 2026-12-18: at the top of the Tower's ramp, room7.gd - the whole of this
# file's places are LEVEL up, `lv`: the node itself is lifted, what is built is built from 0): off the ramp's landing
# (room7.gd COR_A) a short corridor; halfway along on its right, THE ARCADE (arcade.gd: Akka Arrh, I, Robot and
# Polybius working, the rest dead - "the disused arcade as a side attraction on the way to the holodeck"); at its end
# a sliding door, as on a starship, which opens as one comes near.
# THE HOLODECK: through the door a grid of green lines on black that goes on forever in every direction - the door
# stands in it, floating in the void, and the grid goes on behind it. It is a place of its own (render layer 13,
# HOLO_LAYER): from the corridor it is seen only through the open door (a second camera, the same view, only that
# layer - portal.gdshader, as Space Giraffe's room from the catwalk); inside, the visitor's camera draws only it, and
# the door's opening shows the corridor by a camera of its own. A few metres in, a panel: the VR games, one picked by
# looking at it, A loads it - the game's world then fills the holodeck round the visitor (looking about is the head;
# L3 / E leaves it, the grid comes back):
#   Minotaur Rescue VR   our helper (src/minotaur/mrvr): its picture fills the view (its camera follows the ship)
#   Gridrunner (2018) VR the museum as its headset (vr_game.gd): its cylinder stands in the holodeck
#   TxK (PC VR beta)     the demo's VR exe on its bridge's simulated headset, our TxK helper (src/tempest/txkpc) its
#                        link: the museum's head is its head (from where the visitor stood when it loaded), its eye
#                        picture shown all round (vr_game.gd kind "txk"; 2026-12-17)
#   Moose Life VR        the museum as its headset (vr_game.gd kind "moose": Polybius's engine, the 1.8 stand-in), shown
#                        all round like TxK (2026-12-17, owner: Akka Arrh and I, Robot off the panel - no VR on the PC)
# Tests: --x=warp22 (the corridor), warp23 (the holodeck), warp24 (the arcade); holoN (game N loaded at frame
# 400: 0 Rescue, 1 Gridrunner, 2 TxK, 3 Moose Life); a scripted run starts no game without it.
extends Node3D
const Paths := preload("res://paths.gd")
const Starter := preload("res://starter.gd")   # (the museum's programs started by it)

const Exhibit := preload("res://exhibit.gd")
const VrGame := preload("res://vr_game.gd")
const Arcade := preload("res://arcade.gd")
const Look := preload("res://look.gd")
const CorridorSet := preload("res://corridor_set.gd")
const HoloPanel := preload("res://holo_panel.gd")
const Film := preload("res://heart_film.gd")
const SynthDesk := preload("res://synth_desk.gd")
const TheatreShow := preload("res://theatre_show.gd")
const TheatreMix := preload("res://theatre_mix.gd")
const TheatreEar := preload("res://theatre_ear.gd")
const VlmStack := preload("res://vlm_stack.gd")
const NeonCloud := preload("res://neon_cloud.gd")
const SynthHands := preload("res://synth_hands.gd")
const Theatre := preload("res://theatre.gd")
const TheatreStrip := preload("res://theatre_strip.gd")
const Ui := preload("res://ui.gd")
const Labyrinth := preload("res://labyrinth.gd")
const HOLO := 9                       # main.gd's Zone value
const LAYER := 16                     # (the lights reach it)
const ROOM_LAYER := 512 | 1024        # room6.gd's VIS: as the Tower's (out here the visitor's camera draws layer 11 alone)
const HOLO_LAYER := 4096              # render layer 13: the holodeck
const WALL := 0.2
const COR_L := 11.0                   # the corridor: its length (its width, height: room7.gd COR)
const ANTE_L := 3.6                   # the antechamber at its end (2026-12-19: the door's housing is wider than the corridor)
const ANTE := Vector2(5.6, 3.6)       # ... across, high
const DOOR_SCALE := 1.15              # the door's model (Museum\models\holodeck_door.glb), this much larger than made
const DOOR_DEEP := 1.36               # its housing: this deep, either side of the door's plane
const DOOR_PASS := 0.88               # ... the way through it: this far either side of the middle (the leaves' lips)
# (owner 2026-12-19: "when opening the panels disappear, let's fix that": they went the whole way into the jambs in
# 0.7 s. Now a lip of each stays in the doorway, and they take a second, eased.)
const LEAF_SLIDE := 0.75              # a leaf's way into the housing (the model's own metres)
const BAND := 0.13                    # an eye this near a portal's plane, going through, is through (the camera's near plane is 0.1: the portal's picture would be cut)
# THE DOOR TO THE HALL (owner 2026-12-19: "can we have a door portal that leads back to the first main hall? We could
# come back in through the front door that 3d Laby leads from. We should make it that going into the door from the
# first hall brings us into the holodeck too"): 3D Labyrinth's door in its white brick, standing in the holodeck left
# of the way in; the hall's front door is its other face. Each is seen through the other; the step through is at once.
const HALL_LEAF := 1 << 16            # the hall's leaf: not drawn through the portal from the holodeck
const HOLO_LEAF := 1 << 17            # the holodeck's: not from the hall
const HDOOR := Vector2(1.5, 2.3)      # (main.gd DOOR_W, DOOR_H; labyrinth.gd's)
const HALL_SIDE := 5.0                # the holodeck's: this far left of the way in ...
const HALL_IN := 0.6                  # ... its plane this far in from the door's line
const HALL_NEAR := 3.6                # it opens with the visitor this near
const HALL_TIME := 1.1
const P_ROOM := Vector3(10.0, 4.2, 10.0)   # the arcade (was Polybius's room): across (x), high, along (z)
const P_DOOR := Vector2(1.4, 2.2)
const DOOR := Vector2(2.26, 2.37)     # the sliding door's leaves together (the wall's opening behind them, the portals)
const DOOR_NEAR := 4.2                # it opens with the visitor this near
const DOOR_TIME := 1.0
const HOLO_REACH := 30.0              # the holodeck's floor one may walk (each way across, and in)
const PANEL_IN := 5.5                 # the panel: this far in
const GAMES := [["Minotaur Rescue VR", "rescue"], ["Gridrunner (2018) VR", "gridrunner"], ["TxK  (PC VR beta)", "txk"],
		["Moose Life VR", "moose"]]
const NOT_YET := {}
# THE PANEL AND THE PLAY SPOT (owner 2026-12-19): the panel stands to the right of the way in; a program picked on it
# starts on the middle line PLAY_IN beyond it and the visitor slides there - the panel then "a little way behind us".
const PANEL_SIDE := 1.5
const PLAY_IN := 3.0
const FOCUS_BACK := 1.55              # focused: the view this far before the glass - was; now _focus_back()
const L3_TWICE := 0.45                # two clicks of the left stick within this: the program ended
# THE LIGHTSYNTHS on the holodeck's great screen: the name, the machine, the id here
const SYNTHS := [["THE VLM", "JAGUAR CD", "vlm"], ["VLM-2", "NUON", "vlm2"], ["TRIP-A-TRON", "ATARI ST", "trip"],
		["COLOURSPACE", "ATARI ST", "cspace"], ["PSYCHEDELIA", "COMMODORE 64", "psy"], ["NEON", "XBOX 360", "neon"]]
const GRID_LEVELS := [0.0, 0.25, 0.5, 0.75, 1.0]
const GRID_COLOURS := [["CLASSIC", Color(0.2, 0.46, 0.27)], ["AMBER", Color(0.55, 0.36, 0.1)], ["ICE", Color(0.22, 0.4, 0.6)], ["VIOLET", Color(0.4, 0.24, 0.6)]]
const GR_LIFT := 1.2                       # Gridrunner's space: its floor this far up; its origin where the visitor stands when it
                                           # loads, ahead where they look - its cylinder where the game means it to be from
                                           # the player (owner 2026-12-17: "a little far back ... a lot closer"; it was 3 m
                                           # beyond the panel)


var main: Node
var room7: Node
var root := ""
var lv := 0.0                         # the floor's height here (room7.gd LEVEL): positions that leave this file carry it
var cx := 0.0                         # the corridor's middle line (x)
var z0 := 0.0                         # its south end (in the drum's wall)
var za := 0.0                         # where it opens into the antechamber
var z1 := 0.0                         # the antechamber's north end: the door's plane
var dressing: CorridorSet
var bench := Vector2.ZERO             # the gallery's bench: its z from, to
var pz := 0.0                         # Polybius's door's middle (z)
var px0 := 0.0                        # Polybius's room: its west wall's inside
var arcade: Arcade
var panel_at := Vector3.ZERO
var door_k := 0.0                     # 0 shut .. 1 open
var leaves: Array[MeshInstance3D] = []
var inside := false                   # the visitor's eye in the holodeck
var saved_mask := -1
var cam_z_was := 0.0
var hall_k := 0.0                     # the door to the hall: 0 shut .. 1 open
var hall_at := Vector3.ZERO           # the hall's door: its plane's middle, on the floor (the hall is before it, -z)
var holo_at := Vector3.ZERO           # the holodeck's
var hall_to_holo := Transform3D()
var hall_hinges: Array[Node3D] = []
var hall_door: Node3D                 # the hall's leaf (in place of labyrinth.gd's once the way in is over)
var holo_shut: Node3D                 # the holodeck's face of it, shut
var hall_quads: Array = []            # [quad, viewport, camera] - 0: in the hall (the holodeck seen), 1: in the holodeck
var hall_d_was := 9.0
var hall_near := false
var sees_tower := true                # the Tower's doorway is in sight from here (room7.gd: else it is not drawn)
var tower_hold := 0.0
var arc_hold := 0.0
var _warm := false
var warming := false                  # ... and the visitor's own camera with them (room7.gd shows the Tower for it)
var _warm_mask := -1
var _warm_cover: CanvasLayer
const WARM_VIEWS := 9                # the warming frames: the corridor, the arcade, the Tower (5), the void (4) - after_camera
var env_lit: Environment              # a portal's second camera, a lit place: no bounce pass of its own
var env_dark: Environment             # ... the holodeck: nothing at all
var in_vp: SubViewport                # the holodeck through the door, from the corridor
var in_cam: Camera3D
var in_quad: MeshInstance3D
var out_vp: SubViewport               # the corridor through the door, from the holodeck
var out_cam: Camera3D
var out_quad: MeshInstance3D
var grid_mats: Array[ShaderMaterial] = []
var panel: HoloPanel
var play_at := Vector3.ZERO           # where a program is played from
const INTO_GAME := {"moose": 2.0}    # a round game's start this far in from its origin (m; the play spot faces -z)
var focus := false                    # the panel has the pad
var focus_side := 1.0                 # ... from this side of it (+1: the door's)
var at_panel := 0.0                   # the visitor before the panel (its side; 0: not)
var walk := false                     # a program running, the visitor walking (Rescue, a lightsynth: no pause of their own)
var l3_at := -9.0
var fly := false                        # FLYING (with `walk`): off the floor, about in it all
var fly_at := Vector3.ZERO              # ... the eye's place
var fly_v := Vector3.ZERO
var fly_roll := 0.0
var fly_quiet := 0.0
var fly_was := 0xFFFF                   # the buttons last frame
var seat_flat := 3                      # (in a headset: the flat museum's seat, kept as it was)
var seat_vr := -1                       # (flat: the headset's; -1 never chosen)
var seat_high := 1.7                    # the eye in the seat, above the floor (it rises as the theatre forms)
var show := TheatreShow.new()           # the Lightshow: every lightsynth in turn, mixed (`synth`: the one on air)
var mix: Node                           # its picture (theatre_mix.gd)
var ear := TheatreEar.new()             # the music's beats and moments
var stacks := {}                        # DEPTH: "vlm", "vlm2" -> vlm_stack.gd
var cloud: Node3D                       # ... Neon's neon_cloud.gd
var cloud_pivot: Node3D
var depth_of := ""                      # the synth now running with its depth sent ("": none)
var depth_n := 0
var th_readys := {}                     # synth id -> how long its picture has been fit to be seen (s)
var th_told := {}                       # (the show: given its effect for this turn)
var show_a := true                      # A, B held last frame
var show_b := true
var show_new := 0.0                     # seconds since the show's last change (its name shown)
const Vlm2Hands := preload("res://vlm2_hands.gd")
var vlm2_hands := Vlm2Hands.new()
var told := [0, [0, 0, 0, 0, 0, 0]]   # (the lightsynth's pad as sent: neon_pad_check.gd)
# THE LIGHTSYNTHS' THEATRE (2026-12-29; theatre.gd the room, theatre_strip.gd the controls): X, from anywhere in the
# holodeck while a lightsynth runs, brings up a strip of cells along the foot of the view - the synth, its effect, what
# changes it, the music, the room; A on some opens the other rooms' panel (synth_desk.gd), every effect in its grid (the
# VLMs, Neon) or the albums. A lightsynth's tab there, rested on for TAB_REST s, puts that one on the screen (one runs at
# a time). The music: the holodeck's own (the glass panel's MUSIC); with none chosen, the music box starts by itself with
# the synth and stops with it. The VLMs hear the track's file, the PC's sound with none; the rest hear the PC's sound,
# the museum's music in it.
const DESK_IDS := ["vlm", "vlm2", "neon"]   # (zone_panel.gd WHICH's order)
const DESK_LOOK := {"vlm_effect": -1, "vlm_auto": 30, "vlm_order": 0, "vlm_gain": 100, "vlm2_effect": -1, "vlm2_auto": 2,
	"vlm2_seconds": 60, "vlm2_order": 0, "vlm2_beat": 2, "neon_preset": -1, "neon_auto": 0, "music": 0, "album": "", "track": 0}
const TAB_REST := 0.5
var desk: Node
var desk_rest := 0.0
var desk_ear := "pc"
var theatre: Theatre
var film: Film                          # HEART OF NEON on its screen (heart_film.gd): the panel's last tab
var film_music := {}                    # (the music as it was before it)
var strip: TheatreStrip
var th_view := 0                        # the view chosen (theatre.gd VIEWS)
var th_level := 100                   # the music's level here (%)
var th_music := ""                    # what the visitor last chose to hear with a synth: "" (nothing yet: THE FIRST ALBUM), "silence", "pc", "<album>:<track>"
var th_began := false                 # the music was begun by the theatre: it ends with it
var th_due := false                   # ... to begin once the music box has answered
var th_was := []                      # (the music as it was last frame: a change is the visitor's)
var th_next := -1                     # the synth chosen on the strip, rested on for TAB_REST before it starts
var th_rest := 0.0
var th_press := [0, 0]                # a button of the synth's own pressed for the visitor: [its bit, frames left]
var th_wait := 0.0                    # (how long a VLM has waited for its music's file)
var th_quiet := 0.0                   # (how long it has been played with nothing asked: the prompt goes)
var desk_hold := 0.0                  # (started again for another track: its last picture kept up this long)
var desk_let_go := false              # (the panel just closed: its B is not the lightsynth's)
var neon_told := false
var neon_next := 0.0
var synth := -1                       # the lightsynth on the great screen (SYNTHS' index), -1 none
var synths := {}                      # id -> its Exhibit (made when first asked for)
var grid_over_mesh: MeshInstance3D
var screen_lit := 0.0                 # (the theatre's screen: how far open)
var grid_level := 4
var grid_colour := 0
var grid_over := 1                    # the grid overhead: on
var music: Node
var music_on: bool:                    # (a track chosen, here or on the lightsynths' panel)
	get: return desk != null and str(desk.look.album) != "" and not desk.pc()
var album_open := ""                  # the panel's MUSIC section: inside this album
var cfg_path := ""
var _ud := ""
var _port := 0
var _panel_hash := 0
var _panel_t := 9.0
var loaded := -1                      # the game in the holodeck (GAMES' index), -1 none
var note := ""
var note_until := 0.0
var gridrunner: VrGame
var gr_vol: MeshInstance3D
var round := {}                       # the games shown all round the visitor (id -> VrGame): TxK, Moose Life
var round_vol := {}                   # (id -> the box round the camera that shows it)
var rescue: Exhibit
var rescue_mat: ShaderMaterial
var rescue_vol: MeshInstance3D
var rescue_lit := 0.0
var lamps: Array[Light3D] = []
var prompt := ""
var about := ""   # the tile whose text {Y} shows here (main.gd _about_tile; "": none)
var frames := 0
var cor_k := 0.0


func setup(main_: Node, room7_: Node, ud: String, port: int) -> void:
	main = main_
	room7 = room7_
	root = Paths.repo()
	var d: Vector3 = room7.drum
	cx = d.x
	z0 = d.z - sqrt(room7.DRUM_R * room7.DRUM_R - pow(room7.COR.x / 2.0, 2.0)) + 0.05
	za = z0 - COR_L
	z1 = za - ANTE_L
	pz = z0 - COR_L / 2.0
	bench = Vector2(pz - P_DOOR.x / 2.0 - 3.7, pz - P_DOOR.x / 2.0 - 1.5)
	px0 = cx + room7.COR.x / 2.0 + WALL
	lv = room7.LEVEL
	panel_at = Vector3(cx + PANEL_SIDE, lv, z1 - PANEL_IN)
	play_at = Vector3(cx, lv, z1 - PANEL_IN - PLAY_IN)
	_ud = ud
	_port = port
	cfg_path = ud.path_join("holodeck.cfg")
	var cfg := ConfigFile.new()
	if cfg.load(cfg_path) == OK:
		grid_level = clampi(int(cfg.get_value("room", "grid", 4)), 0, GRID_LEVELS.size() - 1)
		grid_colour = clampi(int(cfg.get_value("room", "colour", 0)), 0, GRID_COLOURS.size() - 1)
		grid_over = clampi(int(cfg.get_value("room", "overhead", 1)), 0, 1)
	dressing = CorridorSet.new()
	add_child(dressing)
	dressing.setup(self)
	_build_arcade()
	arcade = Arcade.new()
	add_child(arcade)
	arcade.setup(self, ud, port + 16, px0, pz, P_ROOM)   # (its five games' links: port + 16 .. 20)
	_build_door()
	_build_holodeck()
	gridrunner = VrGame.new(main, "gridrunner_vr", port, ud.path_join("room8_gridrunner"), 0, true)
	if main.headset(): gridrunner.by_direction()
	gridrunner.mat.set_shader_parameter("see_through", 1.0)   # (its night see-through: the grid stays under it)
	gr_vol = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(120, 120, 120)
	gr_vol.mesh = box
	gr_vol.material_override = gridrunner.mat
	gr_vol.layers = HOLO_LAYER
	gr_vol.position = play_at - Vector3(0, lv, 0)
	gr_vol.visible = false
	add_child(gr_vol)
	for r in [["txk", port + 2], ["moose", port + 3]]:   # (their black see-through: the games hang in the holodeck)
		var g := VrGame.new(main, r[0] + "_vr", r[1], ud.path_join("room8_" + r[0]), -1, true, r[0])
		if main.headset(): g.by_direction()
		g.mat.set_shader_parameter("see_through", 1.0)
		var v := MeshInstance3D.new()
		v.mesh = box
		v.material_override = g.mat
		v.layers = HOLO_LAYER
		v.visible = false
		add_child(v)
		round[r[0]] = g
		round_vol[r[0]] = v
	rescue = Exhibit.new("minotaur_rescue_vr", port + 1, ud.path_join("room8_rescue"))
	rescue.asleep = true
	# (owner 2026-12-26: "a little slow and framey" - its 8 MB pictures were read in the museum's own frame (scripts
	# 3.7 - 4.6 ms, frames of 39 - 45 ms when one came in two halves), its helper waiting on that to send the next: 98 -
	# 110 new pictures of 120. It runs on its own clock at the museum's rate, as the VR games do, so as theirs: the
	# pictures read by a thread - exhibit.gd THE READER - and two kept, one shown a frame - HELD PICTURES, HOLD_MOST 2.)
	rescue.read_thread = not main.tries.has("noreader")
	rescue.start_fn = _start_rescue
	rescue_mat = ShaderMaterial.new()
	var rs := Shader.new()
	rs.code = VrGame.SHADER % ", depth_test_disabled"
	rescue_mat.shader = rs
	if main.headset(): VrGame.direction_look(rescue_mat, "blend_mix")
	rescue_mat.render_priority = 100
	rescue_vol = MeshInstance3D.new()
	rescue_vol.mesh = box
	rescue_vol.material_override = rescue_mat
	rescue_vol.layers = HOLO_LAYER
	rescue_vol.visible = false
	add_child(rescue_vol)
	desk = SynthDesk.new()
	desk.panel_kind = TheatreStrip
	add_child(desk)
	desk.setup(main, main.room4.box, "holodeck_synths", ud, ["vlm", "vlm2", "neon", "music"], DESK_LOOK)
	desk.own_name = ["", "No music"]
	desk.rows = {"neon": SynthDesk.NEON_ROWS}
	desk.can = func(_p: Vector3) -> bool: return inside and synth >= 0 and not focus
	desk.on_pick = _desk_pick
	desk.now_of = _desk_now
	desk.vlm2_on = _vlm2_on
	desk.vlm2_said = func() -> int: return Vlm2Hands.on(synths.get("vlm2"))
	desk.on_random = _desk_random
	desk.on_set = func(key: String, value: int) -> void:
		desk.tell(_awake("vlm"), _awake("vlm2"), key, value)
		if key == "neon_auto": neon_next = _synth_t + float(value)
	desk.on_reset = _desk_all
	strip = desk.panel
	strip.cells = _strip_cells
	strip.on_step = _strip_step
	strip.on_choose = _strip_choose
	strip.on_effect = _strip_effect
	strip.foot = func() -> String: return note if Time.get_ticks_msec() / 1000.0 < note_until else ""
	music = desk.player
	music.bus = ear.bus()
	mix = TheatreMix.new()
	add_child(mix)
	move_child(mix, 0)   # (drawn before the theatre's soft copy of it)
	show.can = func(i: int) -> bool: return _synth_note(SYNTHS[i][2]) == ""
	show.ready = func(i: int) -> bool: return float(th_readys.get(SYNTHS[i][2], 0.0)) > 1.0
	show.on_air = func(i: int) -> void:
		synth = i
		show_new = 0.0
		desk_let_go = true   # (a button held as it changes: not the new one's)
		_panel_fill(true)
	position.y = lv   # (lifted last: all of it was built from 0 - the lamps aimed there too)
	visible = false


# ------------------------------------------------------------------------------------------------------- building

func _mat(colour: Color, rough := 0.9, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	m.metallic = metal
	return m


func _glow(colour: Color, energy := 1.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0, 0, 0)
	m.emission_enabled = true
	m.emission = colour
	m.emission_energy_multiplier = energy
	return m


func _add(n: Node3D, layers := ROOM_LAYER) -> Node3D:
	add_child(n)
	_set_layers(n, layers)
	return n


func _set_layers(n: Node, layers: int) -> void:
	if n is VisualInstance3D and not n is Light3D: (n as VisualInstance3D).layers = layers
	if n is Light3D:   # (a light has layers too: one not on the camera's is not there for it)
		(n as Light3D).light_cull_mask = LAYER | ROOM_LAYER
		(n as Light3D).layers = ROOM_LAYER
	for c in n.get_children(): _set_layers(c, layers)


func _slab(a: Vector3, b: Vector3, mat: Material, layers := ROOM_LAYER) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = (b - a).abs()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = (a + b) / 2.0
	_add(mi, layers)
	return mi


func _lamp(l: Light3D, energy: float) -> Light3D:
	l.light_energy = energy
	_add(l)
	lamps.append(l)
	return l


func _label(text: String, at: Vector3, yaw: float, size := 48, layers := ROOM_LAYER, colour := Color(0.85, 0.85, 0.95)) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.004
	l.modulate = colour
	l.shaded = false
	l.position = at
	l.rotation.y = yaw
	_add(l, layers)
	return l


# The arcade's shell: black, light-tight, the doorway in its west wall - and its floor, the arcade's carpet (the room
# inside it: arcade_set.gd; its cabinets: arcade.gd).
func _build_arcade() -> void:
	var black := _mat(Color(0.015, 0.015, 0.02), 0.8)
	var x1 := px0 + P_ROOM.x
	var zs := pz - P_ROOM.z / 2.0
	var zn := pz + P_ROOM.z / 2.0
	_slab(Vector3(px0, -0.2, zs), Vector3(x1, 0, zn), Look.surface("arcade_carpet", Color(1, 1, 1), 2.0), ROOM_LAYER | Arcade.ArcadeSet.SHELL)
	_slab(Vector3(px0, P_ROOM.y, zs - WALL), Vector3(x1 + WALL, P_ROOM.y + 0.2, zn + WALL), black)
	_slab(Vector3(px0, 0, zs - WALL), Vector3(x1, P_ROOM.y, zs), black)
	_slab(Vector3(px0, 0, zn), Vector3(x1, P_ROOM.y, zn + WALL), black)
	_slab(Vector3(x1, 0, zs - WALL), Vector3(x1 + WALL, P_ROOM.y, zn + WALL), black)
	# (its west wall: the corridor's east wall, the doorway in it - and above the corridor's height, more black)
	_slab(Vector3(px0 - WALL, room7.COR.y, zs - WALL), Vector3(px0, P_ROOM.y, zn + WALL), black)


# The sliding door (2026-12-19: the owner's model - corridor_set.gd door_model): its housing in the antechamber's end
# is the dressing's; here its leaves, a second housing back to back with the first standing alone in the holodeck
# (the same door from the other side), its leaves too - and the portals in its opening (both ways).
func _build_door() -> void:
	var at := Vector3(cx, dressing.DOOR_UP, z1)
	for side in [[0.0, ROOM_LAYER], [PI, HOLO_LAYER]]:
		var m: Node3D = dressing.door_model(self, at, side[0], side[1], true)
		if m == null: continue
		for mi in Look.meshes(m):
			if not mi.visible: continue
			mi.set_meta("side", -1.0 if str(mi.name).begins_with("leaf_l") else 1.0)
			mi.set_meta("home", mi.position.x)
			leaves.append(mi)
	var holo_housing: Node3D = dressing.door_model(self, at, PI, HOLO_LAYER)
	if leaves.is_empty():   # (no model here: plain leaves, a plain frame in the holodeck)
		var leaf := _mat(Color(0.32, 0.34, 0.37), 0.35, 0.6)
		for s in [-1.0, 1.0]:
			var m := _slab(Vector3(-DOOR.x / 4.0, 0, -0.04), Vector3(DOOR.x / 4.0, DOOR.y, 0.04), leaf, ROOM_LAYER | HOLO_LAYER)
			m.set_meta("side", s)
			m.set_meta("plain", true)
			leaves.append(m)
		var slab := _mat(Color(0.06, 0.07, 0.08), 0.5, 0.4)
		_slab(Vector3(cx - DOOR.x, 0, z1 - 0.2), Vector3(cx - DOOR.x / 2.0, DOOR.y + 0.6, z1), slab, HOLO_LAYER)
		_slab(Vector3(cx + DOOR.x / 2.0, 0, z1 - 0.2), Vector3(cx + DOOR.x, DOOR.y + 0.6, z1), slab, HOLO_LAYER)
		_slab(Vector3(cx - DOOR.x / 2.0, DOOR.y, z1 - 0.2), Vector3(cx + DOOR.x / 2.0, DOOR.y + 0.6, z1), slab, HOLO_LAYER)
	# the holodeck's side of it is lit by its own lamps (nothing else in there takes light: the grid is its own)
	if holo_housing != null:
		for s in [-1.0, 1.0]:
			var l := Look.spot(self, Vector3(cx + s * 2.6, 3.6, z1 - 3.4), Vector3(cx, 1.2, z1 - 0.6), Color(1.0, 0.88, 0.7), 5.0, 9.0, 40.0, HOLO_LAYER, false)
			l.layers = HOLO_LAYER
		var o := Look.omni(self, Vector3(cx, 1.9, z1 - 0.7), Color(1.0, 0.88, 0.7), 0.7, 3.0, HOLO_LAYER, false)
		o.layers = HOLO_LAYER
	_place_leaves()
	# THE PORTALS' SECOND CAMERAS, CHEAP (the performance pass, 2026-12-19): each had the visitor's whole environment
	# at the window's full size - its own bounce-light volumes built from nothing every time a doorway came into view
	# (frames of 30 - 50 ms, then a run of 16 ms). Now: no bounce pass, no screen-space passes, no fog volume; three
	# quarters of the size for the lit places; and none is drawn unless its doorway is on the screen (_in_view).
	var env: Environment = main.env.duplicate() if main.env != null else Environment.new()
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR   # (tone-mapped once, by the visitor's camera)
	env.glow_enabled = false
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0)
	env.sdfgi_enabled = false
	env.ssao_enabled = false
	env.ssil_enabled = false
	env.ssr_enabled = false
	env.volumetric_fog_enabled = false
	env.ambient_light_energy = 0.0   # (with the bounce pass the flat ambient light is not used; without it, it washed the corridor pale - none matches)
	env_lit = env
	env_dark = env.duplicate()
	env_dark.fog_enabled = false
	env_dark.ambient_light_energy = 0.0
	var made := []
	for way in [[HOLO_LAYER | HOLO_LEAF, 0.0, ROOM_LAYER, z1 + 0.0005], [ROOM_LAYER | LAYER | 1 | 8192, PI, HOLO_LAYER, z1 - 0.0005]]:
		var vp := SubViewport.new()
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		vp.size = Vector2i(640, 360)
		add_child(vp)
		var c := Camera3D.new()
		c.cull_mask = way[0]
		c.environment = env_dark if way[0] & HOLO_LAYER else env_lit
		if not (way[0] & HOLO_LAYER): vp.scaling_3d_scale = 0.75
		main.door_view(vp)
		vp.add_child(c)
		var quad := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = DOOR
		quad.mesh = qm
		quad.position = Vector3(cx, DOOR.y / 2.0, way[3])   # (in the wall's opening, behind that side's leaves)
		quad.rotation.y = way[1]
		var m := ShaderMaterial.new()
		m.shader = load("res://portal.gdshader")
		m.set_shader_parameter("view", vp.get_texture())
		quad.material_override = m
		quad.visible = false
		add_child(quad)
		quad.layers = way[2]
		made.append([vp, c, quad])
	in_vp = made[0][0]
	in_cam = made[0][1]
	in_quad = made[0][2]
	out_vp = made[1][0]
	out_cam = made[1][1]
	out_quad = made[1][2]
	_build_hall_door(env)


# A box in a node's own metres.
func _part(parent: Node3D, a: Vector3, b: Vector3, mat: Material, layers: int) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = (b - a).abs()
	m.mesh = bm
	m.material_override = mat
	m.position = (a + b) / 2.0
	m.layers = layers
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


# THE DOOR TO THE HALL, both its faces. Each in its own frame: the plane's middle on the floor, the side one stands
# on before it -z. ONE LEAF, THE HALL'S (owner 2026-12-19: "the door flips locations from the right to left" - each
# face had its own leaf, swinging towards one; and "it is black, but then changes to pixel look ... keep it black on
# the main hall side"): a plain black leaf hinged at the hall's +x, opening into the hall. In the holodeck the
# doorway shows the same black leaf shut, in 3D Labyrinth's white brick, then the hall through it - the leaf
# swinging away, seen from behind.
func _build_hall_door(_env: Environment) -> void:
	var lab_w := 3.0    # (the brick round the holodeck's face of the door: as wide and high as the way in's first corridor was)
	var lab_h := 2.7
	hall_at = Vector3(0, 0, main.HALL_L / 2.0 + 0.43)     # (behind where labyrinth.gd's leaf stood, in its brick wall's thickness)
	holo_at = Vector3(cx - HALL_SIDE, lv, z1 - HALL_IN)
	hall_to_holo = Transform3D(Basis(Vector3.UP, PI), Vector3(holo_at.x + hall_at.x, lv, holo_at.z + hall_at.z))
	var brown := StandardMaterial3D.new()
	brown.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	brown.albedo_color = Labyrinth.BROWN
	var white := brown.duplicate() as StandardMaterial3D
	white.albedo_color = Color(1, 1, 1)
	var brick := ShaderMaterial.new()
	brick.shader = load("res://brick.gdshader") as Shader
	brick.set_shader_parameter("brick", Color(1, 1, 1))
	brick.set_shader_parameter("mortar", Labyrinth.BROWN)
	var black := Look.paint(Color(0.03, 0.03, 0.034), 0.5)
	var black_flat := brown.duplicate() as StandardMaterial3D   # (the holodeck has no light of its own)
	black_flat.albedo_color = Color(0.012, 0.012, 0.014)
	var lw := 0.035
	for i in 2:
		var n := Node3D.new()
		n.position = (hall_at if i == 0 else holo_at) - Vector3(0, lv, 0)
		add_child(n)
		if i == 0:
			# the hall's leaf: black, a small steel handle; hinged at +x, 3 cm before the plane
			var hinge := Node3D.new()
			hinge.position = Vector3(HDOOR.x / 2.0, 0, -0.03)
			n.add_child(hinge)
			_part(hinge, Vector3(-HDOOR.x, 0, -0.025), Vector3(0, HDOOR.y, 0.025), black, 1)
			_part(hinge, Vector3(-HDOOR.x + 0.1, 0.98, -0.07), Vector3(-HDOOR.x + 0.13, 1.12, 0.07), Look.paint(Color(0.35, 0.35, 0.37), 0.35, 0.8), 1)
			hall_hinges.append(hinge)
			hall_door = n
		else:
			# the holodeck's: the door's own white brick round it, the game's white lines at its edges; MAIN HALL over it
			for sx in [-1.0, 1.0]:
				_part(n, Vector3(sx * (HDOOR.x / 2.0 + 0.006), 0, -0.03), Vector3(sx * lab_w / 2.0, lab_h, 0.07), brick, HOLO_LAYER)   # (a hair outside the portal's picture)
				_part(n, Vector3(sx * lab_w / 2.0 - sx * lw, 0, -0.04), Vector3(sx * lab_w / 2.0, lab_h, -0.03), white, HOLO_LAYER)
			_part(n, Vector3(-HDOOR.x / 2.0 - 0.006, HDOOR.y + 0.006, -0.03), Vector3(HDOOR.x / 2.0 + 0.006, lab_h, 0.07), brick, HOLO_LAYER)
			for y in [0.0, lab_h - lw]:
				_part(n, Vector3(-lab_w / 2.0, y, -0.04), Vector3(lab_w / 2.0, y + lw, -0.03), white, HOLO_LAYER)
			# the door shut, from this side: the same black leaf (it does not swing here: the hall's does, seen through)
			holo_shut = Node3D.new()
			n.add_child(holo_shut)
			var hx := HDOOR.x / 2.0
			_part(holo_shut, Vector3(-hx, 0, -0.02), Vector3(hx, HDOOR.y, 0.0), black_flat, HOLO_LAYER)
			_part(holo_shut, Vector3(hx - 0.13, 0.98, -0.07), Vector3(hx - 0.1, 1.12, -0.02), white, HOLO_LAYER)   # the handle
			var l := Label3D.new()
			l.text = "MAIN HALL"
			l.font = Ui.weight(500)
			l.font_size = 96
			l.pixel_size = 0.16 / 96.0
			l.modulate = Color(1, 1, 1)
			l.shaded = false
			l.position = Vector3(0, lab_h + 0.22, -0.03)
			l.rotation.y = PI
			l.layers = HOLO_LAYER
			n.add_child(l)
		# the other place, seen in the doorway: a second camera where the eye would be over there
		var vp := SubViewport.new()
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		vp.size = Vector2i(640, 360)
		if i == 1: vp.scaling_3d_scale = 0.75
		main.door_view(vp)
		add_child(vp)
		var c := Camera3D.new()
		c.cull_mask = (HOLO_LAYER if i == 0 else 0xFFFFF & ~(HOLO_LAYER | HOLO_LEAF | HALL_LEAF | ROOM_LAYER | 8192 | 16384 | 32768))
		c.environment = env_dark if i == 0 else env_lit
		vp.add_child(c)
		var quad := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = HDOOR
		quad.mesh = qm
		quad.position = Vector3(0, HDOOR.y / 2.0, 0)
		quad.rotation.y = PI
		var m := ShaderMaterial.new()
		m.shader = load("res://portal.gdshader")
		m.set_shader_parameter("view", vp.get_texture())
		quad.material_override = m
		quad.visible = false
		quad.layers = 1 if i == 0 else HOLO_LAYER
		n.add_child(quad)
		hall_quads.append([quad, vp, c])
	hall_door.visible = false


# Is any of this doorway on the screen (its corners, its middle; or the eye right at it)? - whether a portal's second
# camera, or the room behind a doorway, need be drawn at all.
func _in_view(mid: Vector3, half: Vector3) -> bool:
	var cam: Camera3D = main.look_cam()
	# (right at it, it may fill the screen with no corner on it - but only when looked at: a doorway just stepped
	# through is behind one, and its second camera starting on that same frame was half of a dropped frame)
	var to := mid - cam.global_position
	if to.length() < maxf(half.x, half.z) + 1.6 and (-cam.global_transform.basis.z).dot(to.normalized()) > -0.3: return true
	for sx in [-1.0, 0.0, 1.0]:
		for sy in [-1.0, 0.0, 1.0]:
			if cam.is_position_in_frustum(mid + Vector3(half.x * sx, half.y * sy, half.z * sx)): return true
	return false


func _place_leaves() -> void:
	for m in leaves:
		var s: float = m.get_meta("side")
		if m.has_meta("plain"): m.position = Vector3(cx + s * (DOOR.x / 4.0 + door_k * DOOR.x / 2.0), 0, z1)
		else: m.position.x = float(m.get_meta("home")) + s * smoothstep(0.0, 1.0, door_k) * LEAF_SLIDE   # (the model's own space: the housing turned, the leaves with it)


# The holodeck: the grid below and above, the panel a few metres in.
func _build_holodeck() -> void:
	var sh := Shader.new()
	sh.code = Theatre.GRID.replace("//AROUND", Theatre.AROUND)
	for y in [0.0, 12.0]:
		var m := MeshInstance3D.new()
		var p := PlaneMesh.new()
		p.size = Vector2(1200, 1200)
		m.mesh = p
		var gm := ShaderMaterial.new()
		gm.shader = sh
		gm.set_shader_parameter("lit", 1.0 if y == 0.0 else 0.45)
		grid_mats.append(gm)
		m.material_override = gm
		m.position = Vector3(cx, y, z1)
		_add(m, HOLO_LAYER)
		if y > 0.0: grid_over_mesh = m
	# THE PANEL (holo_panel.gd): to the right of the way in, its glass facing the door and the play spot alike
	panel = HoloPanel.new()
	add_child(panel)
	panel.position = panel_at - Vector3(0, lv, 0)
	panel.setup(HOLO_LAYER)
	panel.set_tabs([{"title": "PROGRAMS", "name": "VR PROGRAMS", "colour": HoloPanel.PEACH}, {"title": "LIGHT SYNTHS", "name": "LIGHT SYNTHESIZERS", "colour": HoloPanel.LAVENDER},
		{"title": "THE ROOM", "name": "THE ROOM", "colour": HoloPanel.BLUE}, {"title": "MUSIC", "name": "MUSIC", "colour": HoloPanel.SALMON},
		{"title": "HEART OF NEON", "name": "HEART OF NEON", "colour": HoloPanel.SAND}])
	panel.on_pick = _panel_pick
	panel.on_step = _panel_step
	panel.on_back = _panel_back
	panel.on_close = _unfocus
	film = Film.new()
	add_child(film)
	film.setup(main, _port + 40, _ud)
	film.off_word = _off_word
	# THE THEATRE (theatre.gd): the lightsynths' screen, the grid's giving way to it
	theatre = Theatre.new()
	add_child(theatre)
	theatre.setup(Vector3(play_at.x, 0, play_at.z), HOLO_LAYER, grid_mats, Paths.small_films)
	var cfg := ConfigFile.new()
	if cfg.load(cfg_path) == OK:
		theatre.seat = clampi(int(cfg.get_value("theatre", "seat", theatre.seat)), 0, Theatre.SEATS.size() - 1)
		# ("floor": before the liquid one - a mirror chosen then was only how it came)
		var fl := int(cfg.get_value("theatre", "floor", 2))
		seat_vr = int(cfg.get_value("theatre", "seat_vr", -1))
		theatre.floor_look = clampi(int(cfg.get_value("theatre", "floor2", Theatre.LIQUID if fl == 2 else fl)), 0, Theatre.FLOORS.size() - 1)
		theatre.size = clampi(int(cfg.get_value("theatre", "size", 1)), 0, Theatre.SIZES.size() - 1)
		theatre.haze = clampi(int(cfg.get_value("theatre", "haze", theatre.haze)), 0, Theatre.HAZES.size() - 1)
		theatre.sparks.level = clampi(int(cfg.get_value("theatre", "sparks", 1)), 0, Theatre.Sparks.LEVELS.size() - 1)
		th_view = clampi(int(cfg.get_value("theatre", "view", 0)), 0, Theatre.VIEWS.size() - 1)
		theatre.view = th_view
		show.seconds = int(cfg.get_value("theatre", "show", 40))
		th_level = clampi(int(cfg.get_value("theatre", "level", 100)), 10, 100)
		th_music = str(cfg.get_value("theatre", "music", ""))
		film.load_from(cfg)


# A lightsynth as an exhibit, made when first asked for; null: not here (note says why).
func _synth(id: String) -> Exhibit:
	if synths.has(id): return synths[id]
	var e: Exhibit = null
	var ud := _ud.path_join("room8_synth_" + id)
	var n := 24 + synths.size()
	match id:
		"vlm":
			e = Exhibit.new("vlm", _port + n, ud)
			e.program = "lightsynth/vlm.exe"
		"vlm2":
			e = Exhibit.new("vlm2", _port + n, ud)
			e.program = "lightsynth/vlm2.exe"
		"trip":
			e = Exhibit.new("holo_tripatron", _port + n, ud)
			e.program = "lightsynth/Trip-A-Tron/tripatron.exe"
			e.program_args = PackedStringArray(["--program=TRIP.PRG", "--from-launcher=lightsynth", "--window-size=1280x868", "--showcase", "--trip-music=2", "--trip-lines=0.2"])
		"cspace":
			e = Exhibit.new("holo_colourspace", _port + n, ud)
			e.program = "lightsynth/Trip-A-Tron/tripatron.exe"
			e.program_args = PackedStringArray(["--program=YAK.PRG", "--from-launcher=lightsynth", "--window-size=1280x868", "--showcase"])
		"psy":
			# (the Lightsynth Collection's, with its presets and its pad - until 2026-12-29 the bare C64 program)
			e = Exhibit.new("holo_psychedelia", _port + n, ud)
			e.program = "lightsynth/psychedelia.exe"
			e.program_args = PackedStringArray(["--from-launcher", "--winsize=1280x960", "--set=music_mode=2", "--set=readouts=0"])
		"neon":
			e = Exhibit.new("holo_neon", _port + n, ud)
			e.program = "lightsynth/neon/neon.exe"
			e.more_pads = 3
			e.program_args = PackedStringArray(["--fullscreen=false", "--window_width=1280", "--window_height=720", "--resolution_scale=1"])
	if e != null: e.asleep = true
	synths[id] = e
	return e


# Why a lightsynth can't run here ("": it can).
func _synth_note(id: String) -> String:
	if not _bought(id): return "OUT OF ORDER"
	var e := _synth(id)
	if e == null: return "NOT HERE"
	var exe: String = "retro8.exe" if e.program == "" else e.program
	return "" if Starter.has(Exhibit.base_dir().path_join(exe)) else "NOT BUILT"


func _start_rescue() -> void:
	var dir := Paths.at("Minotaur/MinotaurRescueVR")
	var exe := "Oculus-Minorescue.exe"
	var helper := Paths.at("build/mrvr/d3d9.dll")
	if not FileAccess.file_exists(dir.path_join(exe)) or not FileAccess.file_exists(helper): return
	if FileAccess.get_md5(helper) != FileAccess.get_md5(dir.path_join("d3d9.dll")):
		DirAccess.copy_absolute(helper, dir.path_join("d3d9.dll"))
	var size: Vector2 = main.view_size()
	var w: int = mini(1920, int(size.x))
	Starter.setenv("MRVR_EXHIBIT", str(rescue.port))
	Starter.setenv("MRVR_VIEW", "%d,%d" % [w, int(round(w * size.y / maxf(1.0, size.x) / 2.0)) * 2])
	dir = dir.replace("/", "\\")
	Starter.spawn("cmd.exe", PackedStringArray(["/c", "start", "The museum", "/d", dir, dir.path_join(exe)]))


# ------------------------------------------------------------------------------------------------- the visitor

# (THE WARMING FRAMES: vr.gd black meanwhile)
func warming_up() -> bool:
	return _warm


func in_holodeck() -> bool:
	return inside


func _in_corridor(p: Vector3) -> bool:
	if p.z <= za: return absf(p.x - cx) < ANTE.x / 2.0 + 0.1 and p.z > z1 - 0.1
	return absf(p.x - cx) < room7.COR.x / 2.0 + 0.1 and p.z < z0 + 0.3


func _in_polybius(p: Vector3) -> bool:
	return p.x > px0 - WALL and p.x < px0 + P_ROOM.x and absf(p.z - pz) < P_ROOM.z / 2.0


# (its floor's reach and a margin - 2026-12-17: HOLO_REACH + 5 each way across had taken in the Gridrunner++ room's
# east half, 27 m off: walked to its Pocket PC, the museum thought one in the holodeck)
func _in_holo(p: Vector3) -> bool:
	return p.z < z1 - 0.05 and absf(p.x - cx) < HOLO_REACH / 2.0 + 5.0 and p.z > z1 - HOLO_REACH - 5.0


# This file's places, at their height (room4.gd up(): not the Tempest Zone's plain; main.gd: the feet's height).
func owns(p: Vector3) -> bool:
	return absf(p.y - lv) < 1.2 and (_in_corridor(p) or _in_polybius(p) or _in_holo(p))


func floor_y(p: Vector3) -> float:
	return lv if owns(p) else NAN


func zone_at(p: Vector3) -> int:
	if absf(p.y - lv) > 1.2: return -1
	if _in_corridor(p) or _in_polybius(p) or _in_holo(p): return HOLO
	return -1


func allowed(p: Vector3) -> bool:
	# the hall's front door, open: through it (the step into the holodeck: after_camera)
	if absf(p.y) < 1.0 and hall_k > 0.8 and absf(p.x - hall_at.x) < 0.45 and p.z > hall_at.z - 1.6 and p.z < hall_at.z + 0.9: return true
	if absf(p.y - lv) > 1.2: return false
	var hw: float = room7.COR.x / 2.0 - 0.35
	if absf(p.x - cx) < hw and p.z > za - 0.4 and p.z < z0 + 0.5:                                  # the gallery
		return not (p.x > cx + 0.72 and p.z > bench.x - 0.2 and p.z < bench.y + 0.2)                  # (its bench)
	if absf(p.x - cx) < ANTE.x / 2.0 - 0.35 and p.z <= za - 0.35 and p.z > z1 + DOOR_DEEP + 0.3: return true   # the antechamber
	# the way through the door's housing: its recess either side, the leaves' line only with them open
	if absf(p.x - cx) < DOOR_PASS - 0.3 and absf(p.z - z1) < DOOR_DEEP + 0.35:
		return door_k > 0.8 or absf(p.z - z1) > 0.45
	if p.z < z1 - 0.35 and p.z > z1 - HOLO_REACH and absf(p.x - cx) < HOLO_REACH / 2.0:           # the holodeck
		if p.z > z1 - DOOR_DEEP - 0.3 and absf(p.x - cx) < 2.35: return false                        # (the housing standing in it)
		if p.z > holo_at.z - 0.4 and absf(p.x - holo_at.x) < 1.85:                                    # (the door to the hall: through it when open)
			return hall_k > 0.8 and absf(p.x - holo_at.x) < 0.45
		return not (absf(p.x - panel_at.x) < 1.25 and absf(p.z - panel_at.z) < 0.4)                  # (the panel)
	if absf(p.z - pz) < P_DOOR.x / 2.0 - 0.3 and p.x > cx + hw and p.x < px0 + 0.4: return true    # Polybius's doorway
	if p.x > px0 + 0.35 and p.x < px0 + P_ROOM.x - 0.35 and absf(p.z - pz) < P_ROOM.z / 2.0 - 0.35:   # the arcade
		return not arcade.blocked(p)
	return false


func light_part(_l: Node3D) -> int:
	return HOLO


# The arcade's dust in the air (main.gd _fog): 1 in the room, 0 out of it.
func haze(p: Vector3) -> float:
	return 1.0 if absf(p.y - lv) < 1.2 and arcade.inside(p) else 0.0


# The pad is taken: the panel focused, a cabinet played, or a program in play (not while the visitor walks round it).
func busy() -> bool:
	return focus or arcade.busy() or (running() and (not walking() or fly))


# Neon in play: every button and both sticks are its own (main.gd _neon_all); the strip is up from L3's walk.
# So are the old three's, and the keyboard and the mouse with it (synth_all, synth_hands.gd) - in the Lightshow the mixer's.
func neon_all() -> bool:
	return synth >= 0 and (SYNTHS[synth][2] == "neon" or synth_old()) and inside and not walk and not focus and not desk.synth and not arcade.busy()


const OLD := {"trip": "The right mouse button", "cspace": "Starfield", "psy": "Keep this mix"}   # (what their own L3 is)
var hands := SynthHands.new()
func synth_old() -> bool:
	return synth >= 0 and OLD.has(SYNTHS[synth][2]) and not show.on


func synth_all() -> bool:
	return neon_all() and synth_old() and not (main.menu.is_open or main.guide.is_open or main.about.is_open or main.controls_card.is_open)


func running() -> bool:
	return loaded >= 0 or synth >= 0 or film.on()


# Something on the theatre's screen: a lightsynth, the film.
func on_screen() -> bool:
	return synth >= 0 or film.on()


# A PROGRAM AND THE LEFT STICK (owner 2026-12-19: "L3 pauses the game so we can walk around and view it, double L3
# quits. The panel should always be a little way behind us also, so we could L3, walk over and either quit the game
# there or choose a new one to load"; 2026-12-17: "L3 should pause the game as is and let us walk around the image and
# look at it. Then pressing A will resume play from wherever we have set the view"):
#   one click in play: a VR game's OWN pause pressed (vr_game.gd: Y for Minotaur Arcade's engine, Start for TxK) and
#     the pad is the visitor's - the game still draws its frozen world from wherever they walk. Minotaur Rescue VR
#     (its view follows its ship) and the lightsynths have no such pause: they run on while the visitor walks.
#   one click walking: play goes on from where they stand (A does the same, away from the panel)
#   two clicks within L3_TWICE: the program ended - as END PROGRAM on the panel does.
func _vr() -> VrGame:
	if loaded < 0: return null
	var id: String = GAMES[loaded][1]
	if id == "gridrunner": return gridrunner
	return round.get(id)


func looking() -> bool:
	var g := _vr()
	return g != null and g.looking


func walking() -> bool:
	return looking() or walk


func _name() -> String:
	if loaded >= 0: return GAMES[loaded][0]
	if show.on: return "LIGHTSHOW"
	if synth >= 0: return SYNTHS[synth][0]
	if film.on(): return film.title()
	return ""


func _pause() -> void:
	var g := _vr()
	if g != null and g.exhibit.taken > 0: g.pause_to_look()
	else:
		walk = true
		if on_screen() and seat_high > 6.0: _take_off(main.player_pos + Vector3(0, seat_high, 0))   # (up there one flies)


func _resume() -> void:
	var g := _vr()
	if g != null and g.looking: g.resume()
	walk = false
	if fly:   # (back to the seat)
		fly = false
		if on_screen():
			main.player_pos = play_at
			_look_up()
	if focus: _unfocus()


func _l3() -> void:
	if focus:
		_unfocus()
		return
	if arcade.busy():
		arcade.step_back()
		return
	if not running(): return
	var now := Time.get_ticks_msec() / 1000.0
	if now - l3_at < L3_TWICE:
		l3_at = -9.0
		put_down()
		return
	l3_at = now
	if walking(): _resume()
	else: _pause()


# (main.gd: L3 / E with the pad taken; L3 walking)
func step_back() -> void:
	_l3()


func can_leave() -> bool:
	return inside and running() and walking() and not fly


# The pad's (main.gd): L3 clicked, the way out taken (ui.gd leave_by). Back held ends the program; L3 only pauses then.
# (A cabinet first: the arcade is not the holodeck - with `inside` asked before it, neither L3 nor Back held did
# anything at Akka Arrh or in Polybius, 2026-12-26.) Inside Polybius L3 is its pause, Back held long the way out.
func pad_back(click: bool, leave: bool) -> void:
	if arcade.busy():
		if arcade.haunted():
			if main.back_left: arcade.pull_out()
			elif click: arcade.pause()
		elif leave: arcade.step_back()
		return
	if not inside: return
	if focus:
		if click or leave: _unfocus()
	elif main.Ui.leave_by != main.Ui.HOLD_BACK:
		if click: _l3()
	elif leave: put_down()
	elif click and running():
		if walking(): _resume()
		else: _pause()


func _close_row() -> String:
	return "{LEAVE} Close" if main.Ui.leave_by == main.Ui.HOLD_BACK else "{L3}{L3} Close"


# Where the view is: before the panel's glass when it is focused; else the visitor's own eyes (a game's head).
func pose(yaw: float, pitch: float) -> Array:
	if arcade.busy(): return arcade.pose()
	if focus:
		return [panel_at + Vector3(0, HoloPanel.FOOT + HoloPanel.SIZE.y * 0.5 + 0.02, focus_side * _focus_back()), 0.0 if focus_side > 0.0 else PI, 0.0]
	if fly: return [fly_at, yaw, pitch]
	return [main.player_pos + Vector3(0, seat_high if on_screen() else main.EYE, 0), yaw, pitch]


# Before the panel, turned to it: which side (+1 the door's, -1 the play spot's; 0: not).
func _before_panel(p: Vector3, yaw: float) -> float:
	if not inside: return 0.0
	var d := Vector2(p.x - panel_at.x, p.z - panel_at.z)
	if absf(d.x) > 1.6 or absf(d.y) < 0.3 or absf(d.y) > 3.0: return 0.0
	var ahead := Vector2(-sin(yaw), -cos(yaw))
	if ahead.dot(-d.normalized()) < 0.35: return 0.0
	return signf(d.y)


func use(p: Vector3, yaw: float, _pitch: float) -> bool:
	if not visible: return false
	var side := _before_panel(p, yaw)
	if side != 0.0 and not focus and (not running() or walking()):
		_focus(side)
		return true
	if running() and walking():
		_resume()
		return true
	if running(): return false
	return arcade.use(p)


# Focused, the view this far before the glass (owner 2026-12-21, the Steam Deck: "let's have our view be closer, halfway
# between current view and fullscreen. hard to read the text on the deck"): half way from FOCUS_BACK to where the glass
# would just fill the screen (its shape and the camera's field of view: 1.18 m on the Deck's 16:10, 1.14 on 16:9).
func _focus_back() -> float:
	var size: Vector2 = main.view_size()
	var aspect := size.x / maxf(1.0, size.y)
	var t := tan(deg_to_rad(main.camera.fov) / 2.0)
	var full := maxf(HoloPanel.SIZE.y / 2.0 / t, HoloPanel.SIZE.x / 2.0 / (t * aspect))
	return (FOCUS_BACK + full) / 2.0


func _focus(side: float) -> void:
	focus = true
	focus_side = side
	main.player_pos = Vector3(panel_at.x, lv, panel_at.z + side * _focus_back())
	main.yaw = 0.0 if side > 0.0 else PI
	main.pitch = 0.0
	main._begin_move(0.7)
	var pads: Array[int] = main.joypads()
	panel.ps = Ui.playstation(pads[0]) if not pads.is_empty() else false
	panel.focus(true)
	film.look()   # (a copy put there since)
	_panel_fill(true)


func _unfocus() -> void:
	if not focus: return
	focus = false
	panel.focus(false)
	main.yaw = 0.0 if focus_side > 0.0 else PI
	main.pitch = 0.0
	main._begin_move(0.5)


# To the play spot, looking down the holodeck: the slide into place.
func _to_play(up := 0.0) -> void:
	if focus:
		focus = false
		panel.focus(false)
	walk = false
	main.player_pos = play_at
	main.yaw = 0.0
	main.pitch = up
	main._begin_move(1.6)


# Why a game can't be loaded ("": it can).
# NOT ON THIS PC (have.gd, owner 2026-12-20: "For the holodeck, grey out the unavailable options and allow clicking
# them to launch the steam page"): the launcher's tile for a program here; not here - its row greyed, OUT OF ORDER,
# and picked: its Steam page (a game bought there) or the Game Files folder (one brought: the lightsynths' files).
const TILES := {"gridrunner": "gr2018", "moose": "moose_life", "vlm": "vlm", "vlm2": "vlm2", "neon": "neon"}
func _bought(id: String) -> bool:
	return not TILES.has(id) or main.have.ready(TILES[id])


func _buy(id: String, title: String) -> void:
	var tile: String = TILES[id]
	if main.have.steam(tile) != "" and main.have.deck_closed([tile]):
		_say("%s: not on the Steam Deck yet - play it from Steam" % title)
	elif main.have.steam(tile) != "":
		main.have.open_steam(tile)
		_say("%s: its Steam page" % title)
	else:
		main.have.open_files()
		_say("%s: add your copy to the Game Files folder" % title)


func _game_note(i: int) -> String:
	var id: String = GAMES[i][1]
	if not _bought(id): return "OUT OF ORDER"
	if NOT_YET.has(id): return NOT_YET[id]
	if id == "gridrunner" and not gridrunner.ready(): return gridrunner.note
	if round.has(id) and not round[id].ready(): return round[id].note
	if id == "rescue" and not FileAccess.file_exists(Paths.at("build/mrvr/d3d9.dll")): return "not built (tools\\minotaur\\build_mrvr.bat)"
	if id == "rescue" and not FileAccess.file_exists(Paths.at("Minotaur/MinotaurRescueVR/Oculus-Minorescue.exe")): return "its files aren't here (Minotaur\\MinotaurRescueVR)"
	return ""


func _load(i: int) -> void:
	var id: String = GAMES[i][1]
	if not _bought(id):
		_buy(id, GAMES[i][0])
		return
	var why := _game_note(i)
	if why != "":
		_say(GAMES[i][0] + ": " + why)
		return
	put_down()
	_to_play()
	loaded = i
	if id == "gridrunner":
		gridrunner.played = true
		gridrunner.game_space = Transform3D(Basis(Vector3.UP, 0.0), play_at + Vector3(0, GR_LIFT, 0))
	if round.has(id):   # (its space: its head's home at the play spot's eye, ahead down the holodeck)
		round[id].played = true
		# (Moose Life: the visitor starts INTO_GAME further in - its origin that far behind the play spot; owner
		# 2026-12-20: "let's move the player's starting point about 2 metres forwards into the game")
		var behind := Vector3(0, 0, INTO_GAME.get(id, 0.0))
		round[id].game_space = Transform3D(Basis(Vector3.UP, 0.0), play_at + Vector3(0, main.EYE, 0) + behind)
	_panel_fill(true)


func _load_synth(i: int) -> void:
	if not _bought(SYNTHS[i][2]):
		_buy(SYNTHS[i][2], SYNTHS[i][0])
		return
	var why := _synth_note(SYNTHS[i][2])
	if why != "":
		_say("%s: %s" % [SYNTHS[i][0], why.to_lower()])
		return
	var kept := [desk.look.music, desk.look.album, desk.look.track, th_began] if synth >= 0 else []
	theatre.view = _view_for(SYNTHS[i][2], false)
	put_down()
	_to_play(theatre.pitch())
	synth = i
	th_quiet = 0.0
	th_next = -1
	if kept.is_empty(): _music_begin()
	else:   # (from one synth to another: the music plays on)
		desk.look.music = kept[0]
		desk.look.album = kept[1]
		desk.look.track = kept[2]
		th_began = kept[3]
	_panel_fill(true)


# The Lightshow from the glass panel: any synth first, the rest in turn.
func _load_show() -> void:
	if show.on: return
	var i := synth
	if i < 0:
		var may := range(SYNTHS.size()).filter(func(k: int) -> bool: return _synth_note(SYNTHS[k][2]) == "")
		if may.is_empty():
			_say("The Lightshow: no lightsynth is here")
			return
		_load_synth(may.pick_random())
	if synth >= 0: _show_begin()


func _show_begin() -> void:
	var trip: Exhibit = _awake("trip")
	if trip != null: trip.command(2)   # (its Control Panel as somebody left it: back to performing)
	show.begin(SYNTHS.size(), synth)
	th_told.clear()
	show_a = true
	show_b = true
	show_new = 0.0
	th_quiet = 0.0
	_panel_fill(true)


# The view for a synth: the one chosen - Depth only where there is one (not in the show).
func _view_for(id: String, in_show: bool) -> int:
	return th_view if th_view != Theatre.DEPTH or (id in DESK_IDS and not in_show) else Theatre.SCREEN_VIEW


func put_down() -> void:
	if not running(): return
	if fly or (on_screen() and seat_high > 2.0): main._begin_move(1.6)
	if fly:
		fly = false
		main.player_pos = play_at
	if synth >= 0: _music_end()
	if film.on(): _film_end()
	show.end()
	if desk.synth: desk.synth_end()
	loaded = -1
	synth = -1
	th_next = -1
	walk = false
	gridrunner.played = false
	gridrunner.looking = false
	for g in round.values():
		g.played = false
		g.looking = false
	_panel_fill(true)


# HEART OF NEON (heart_film.gd): the panel's last tab - its trailer, the film itself where the visitor has it, its music, and
# where to get both.
func _film_rows() -> Array:
	var out: Array = []
	if film.on():
		out.append({"id": "resume", "text": "RETURN TO THE SCREEN", "mark": true})
		out.append({"id": "end", "text": "SCREEN OFF", "mark": true})
	var no: String = film.note("trailer")
	out.append({"id": "trailer", "text": "WATCH THE TRAILER", "note": no if no != "" else "ON THE SCREEN" if film.what == "trailer" else "", "off": no != ""})
	no = film.note("film")
	if film.file == "" and no == "":
		out.append({"id": "film", "text": "WATCH THE FILM", "note": "IT IS STILL IN ITS ZIP: UNPACK IT" if film.zipped else "HAVE IT? ADD IT TO THE FILMS FOLDER", "off": true, "buy": true})
	else:
		var from: String = "FROM " + Film.clock(film.left_at) if film.left_at > 30.0 else ""
		out.append({"id": "film", "text": "WATCH THE FILM", "note": no if no != "" else "ON THE SCREEN" if film.what == "film" else from, "off": no != ""})
		if from != "" and film.what != "film" and no == "": out.append({"id": "again", "text": "WATCH IT FROM THE START"})
	out.append({"id": "site", "text": "RENT OR BUY THE FILM", "note": "HEARTOFNEON.COM"})
	var a: Dictionary = music.box.album("heartofneon")
	if not a.is_empty(): out.append({"id": "tracks", "text": "ITS MUSIC", "note": "%d TRACKS, IN THE MUSIC BOX" % a.tracks.size()})
	out.append({"id": "buy_album", "text": "BUY THE SOUNDTRACK", "note": "TONY LONGWORTH & D0KK, BANDCAMP"})
	return out


func _film_pick(id: String) -> void:
	match id:
		"trailer": _film_begin("trailer")
		"film":
			if film.file != "": _film_begin("film")
			else:
				film.open_folder()
				_say("Heart of Neon: unpack your copy into the Films folder" if film.zipped else "Heart of Neon: put your copy in the Films folder")
		"again": _film_begin("film", true)
		"site":
			Starter.open(Film.FILM_SITE)
			_say("Heart of Neon: its site is open in your browser")
		"buy_album":
			Starter.open(Film.ALBUM_SITE)
			_say("Heart of Neon: its soundtrack is open in your browser")
		"tracks":
			album_open = "heartofneon"
			panel.tab = 3
			panel.row[3] = 0
			panel.top[3] = 0


func _film_begin(which: String, from_start := false) -> void:
	var over_synth := synth >= 0
	put_down()
	film_music = {"music": desk.look.music, "album": desk.look.album, "track": desk.look.track}   # (its own sound alone; after it, as it was)
	desk.look.music = 0
	desk.look.album = ""
	theatre.view = Theatre.SCREEN_VIEW
	if over_synth: theatre.shut()
	film.begin(which, from_start)
	_to_play(theatre.pitch())
	th_quiet = 0.0
	_panel_fill(true)


func _film_end() -> void:
	film.stop()
	if str(desk.look.album) == "" and int(desk.look.music) == 0:
		for k in film_music: desk.look[k] = film_music[k]
	film_music = {}
	theatre.shut()
	_save_room()


# Come to its end by itself (or it can't be played: film.why).
func _film_over() -> void:
	var was: String = film.what
	var why: String = film.why
	put_down()
	if why != "": _say("Heart of Neon: " + why)
	elif was == "trailer": _say("Heart of Neon: the film and its music are on the panel behind you")


func _say(text: String) -> void:
	note = text
	note_until = Time.get_ticks_msec() / 1000.0 + 3.0


# ------------------------------------------------------------------------------------------------- the panel's rows

func _save_room() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("room", "grid", grid_level)
	cfg.set_value("room", "colour", grid_colour)
	cfg.set_value("room", "overhead", grid_over)
	if main.vr != null:   # (each keeps its own)
		cfg.set_value("theatre", "seat", seat_flat)
		cfg.set_value("theatre", "seat_vr", theatre.seat)
	else:
		cfg.set_value("theatre", "seat", theatre.seat)
		if seat_vr >= 0: cfg.set_value("theatre", "seat_vr", seat_vr)
	cfg.set_value("theatre", "floor2", theatre.floor_look)
	cfg.set_value("theatre", "size", theatre.size)
	cfg.set_value("theatre", "haze", theatre.haze)
	cfg.set_value("theatre", "sparks", theatre.sparks.level)
	cfg.set_value("theatre", "level", th_level)
	cfg.set_value("theatre", "view", th_view)
	cfg.set_value("theatre", "show", show.seconds)
	cfg.set_value("theatre", "music", th_music)
	film.save(cfg)
	cfg.save(cfg_path)


func _panel_fill(now := false) -> void:
	if not now and _panel_t < 0.5: return
	_panel_t = 0.0
	var prog: Array = []
	if running():
		prog.append({"id": "resume", "text": ("RESUME  " if walking() else "RETURN TO  ") + _name().to_upper(), "mark": true})
		prog.append({"id": "end", "text": "END PROGRAM", "mark": true})
	for i in GAMES.size():
		var why := _game_note(i)
		var buy := not _bought(GAMES[i][1])
		prog.append({"id": "game%d" % i, "text": (GAMES[i][0] as String).to_upper(), "note": "RUNNING" if i == loaded else _buy_note(GAMES[i][1]) if buy else "NOT INSTALLED" if why != "" else "", "off": why != "", "buy": buy})
	var syn: Array = []
	if synth >= 0: syn.append({"id": "end", "text": "SCREEN OFF", "mark": true})
	syn.append({"id": "show", "text": "LIGHTSHOW", "note": "ON THE SCREEN" if show.on else "ALL OF THEM, MIXED"})
	for i in SYNTHS.size():
		var why := _synth_note(SYNTHS[i][2])
		var sbuy := not _bought(SYNTHS[i][2])
		syn.append({"id": "synth%d" % i, "text": SYNTHS[i][0], "note": ("ON AIR" if show.on else "ON THE SCREEN") if i == synth else _buy_note(SYNTHS[i][2]) if sbuy else why if why != "" else SYNTHS[i][1], "off": why != "", "buy": sbuy})
	var room: Array = [
		{"id": "grid", "text": "GRID", "value": "OFF" if grid_level == 0 else "%d%%" % int(GRID_LEVELS[grid_level] * 100.0)},
		{"id": "colour", "text": "GRID COLOUR", "value": GRID_COLOURS[grid_colour][0]},
		{"id": "over", "text": "GRID OVERHEAD", "value": "ON" if grid_over == 1 else "OFF"},
		{"id": "view", "text": "LIGHT SYNTHS SHOWN AS", "value": Theatre.VIEWS[th_view].to_upper()}]
	var mus: Array = []
	var box: Node = music.box
	var playing: Array = music.now() if music_on else ["", -1]
	if not box.listed: mus.append({"id": "wait", "text": "THE MUSIC BOX IS STARTING", "off": true})
	elif album_open == "":
		mus.append({"id": "stop", "text": "SILENCE", "note": "" if music_on else "NOW", "mark": true})
		for a in box.albums:
			mus.append({"id": "album:" + str(a.id), "text": str(a.title).to_upper(), "note": "PLAYING" if music_on and str(a.id) == str(playing[0]) else "%d TRACKS" % a.tracks.size()})
	else:
		var a: Dictionary = box.album(album_open)
		mus.append({"id": "up", "text": "ALL ALBUMS", "mark": true})
		if not a.is_empty():
			for n in a.tracks.size():
				mus.append({"id": "track:%d" % n, "text": str(a.tracks[n].title).to_upper(), "note": "PLAYING" if music_on and album_open == str(playing[0]) and n == int(playing[1]) else ""})
	var left := "NO PROGRAM RUNNING"
	if running(): left = "%s  -  %s" % [_name().to_upper(), "PAUSED" if looking() else "RUNNING"]
	var right := ""
	if music_on:
		var t: Array = music.title(["", ""])
		right = ("%s  -  %s" % [t[0], t[1]]).to_upper()
	var all := [prog, syn, room, mus, _film_rows(), left, right]
	var h := hash(all)
	if h == _panel_hash: return
	_panel_hash = h
	for i in 5: panel.set_rows(i, all[i])
	panel.set_status(left, right)


# A row not here: what picking it does.
func _buy_note(id: String) -> String:
	return "OUT OF ORDER  -  ON STEAM" if main.have.steam(TILES[id]) != "" else "OUT OF ORDER  -  GAME FILES"


func _panel_pick(tab: int, id: String) -> void:
	if id == "resume":
		if walking(): _resume()
		else: _unfocus()
	elif id == "end": put_down()
	elif id.begins_with("game"): _load(int(id.substr(4)))
	elif id == "show": _load_show()
	elif tab == 4: _film_pick(id)
	elif id.begins_with("synth"): _load_synth(int(id.substr(5)))
	elif id == "stop": desk.look.album = ""
	elif id.begins_with("album:"):
		album_open = id.substr(6)
		panel.row[3] = 0
		panel.top[3] = 0
	elif id == "up":
		var was := album_open
		album_open = ""
		_panel_fill(true)
		panel.go(3, "album:" + was)
	elif id.begins_with("track:"):
		desk.music_pick(album_open, int(id.substr(6)))
	elif tab == 2: _panel_step(tab, id, 1)
	_panel_fill(true)


func _panel_step(_tab: int, id: String, dir: int) -> void:
	if id == "grid": grid_level = clampi(grid_level + dir, 0, GRID_LEVELS.size() - 1)
	elif id == "colour": grid_colour = posmod(grid_colour + dir, GRID_COLOURS.size())
	elif id == "over": grid_over = 1 - grid_over
	elif id == "view": th_view = posmod(th_view + dir, Theatre.VIEWS.size())
	else: return
	_save_room()
	_panel_fill(true)


func _panel_back(tab: int) -> bool:
	if tab == 3 and album_open != "":
		_panel_pick(3, "up")
		return true
	return false


# ------------------------------------------------------------------------------------------------- every frame

func update(delta: float, p: Vector3, pad: Array, zone: int, fade: float) -> void:
	frames += 1
	_dt = delta
	if frames == 1 and main.vr != null:   # (a headset: a seat of its own, on the floor to begin with - the balcony is 34 m up)
		var cfg := ConfigFile.new()
		cfg.load(cfg_path)
		seat_flat = theatre.seat
		theatre.seat = clampi(int(cfg.get_value("theatre", "seat_vr", 1)), 0, Theatre.SEATS.size() - 1)
	_tests()
	var here := zone == HOLO
	# the door to the hall: open with the visitor near either face (the hall's, once the way in is over)
	var lab_over: bool = main.lab != null and not main.lab.active()
	hall_near = lab_over and absf(p.y) < 1.0 and Vector2(p.x - hall_at.x, p.z - hall_at.z).length() < HALL_NEAR and p.z < hall_at.z + 1.0
	var near_holo := inside and Vector2(p.x - holo_at.x, p.z - holo_at.z).length() < HALL_NEAR
	hall_k = move_toward(hall_k, 1.0 if hall_near or near_holo else 0.0, delta / HALL_TIME)
	for hinge in hall_hinges: hinge.rotation.y = -smoothstep(0.0, 1.0, hall_k) * deg_to_rad(100.0)
	# (the way in's own corridor and leaf: put away - the eye over there looks through where they stood; every frame:
	# main.gd shows all its children again when it shows the hall)
	if lab_over:
		hall_door.visible = true
		if main.lab.visible: main.lab.visible = false
	holo_shut.visible = hall_k <= 0.0
	# (the portals' pictures made at the window's size at the start, and each lit place drawn once through its second
	# camera - its surfaces' programs are made for that kind of picture then, not at the first sight of the doorway:
	# that cost a 40 ms frame and three of 16)
	if frames == 8:
		var full := Vector2i(main.get_viewport().get_visible_rect().size)
		for vp in [in_vp, out_vp, hall_quads[0][1], hall_quads[1][1]]: (vp as SubViewport).size = full
		out_cam.global_transform = Transform3D(Basis(Vector3.UP, PI), Vector3(cx, lv + 1.7, za - 1.0))
		(hall_quads[1][2] as Camera3D).global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 1.7, main.HALL_L / 2.0 - 3.0))
		(hall_quads[0][2] as Camera3D).global_transform = Transform3D(Basis.IDENTITY, Vector3(cx, lv + 1.7, z1 - 1.0))
		in_cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(cx, lv + 1.7, z1 - 1.0))
	_warm = frames >= 8 and frames < 8 + WARM_VIEWS
	warming = _warm and not main.tries.has("nowarm")
	if frames == 7 and not main.tries.has("nowarm"):   # (the black cover over the warming frames)
		_warm_cover = CanvasLayer.new()
		_warm_cover.layer = 120
		var black := ColorRect.new()
		black.color = Color(0, 0, 0)
		black.set_anchors_preset(Control.PRESET_FULL_RECT)
		_warm_cover.add_child(black)
		add_child(_warm_cover)
	if frames == 9 + WARM_VIEWS and _warm_cover != null:
		_warm_cover.queue_free()
		_warm_cover = null
	if _warm:
		for vp in [in_vp, out_vp, hall_quads[0][1], hall_quads[1][1]]: (vp as SubViewport).render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var around: bool = here or zone == room7.REV
	visible = around or hall_near or hall_k > 0.0 or _warm
	# WHAT IS DRAWN (the performance pass, 2026-12-19): the door shuts behind one (it stood open the whole time one
	# was inside: the corridor drawn a second time, every frame); inside with it shut, nothing of the corridor;
	# the arcade and the Tower only while their doorways are on the screen (held 1.5 s: no flapping as one turns), and
	# never from inside the holodeck (through its door they are a few pixels; their lamps' shadows, drawn afresh for
	# the portal's camera each time the door opened, were frames of 16 - 33 ms).
	var near := Vector2(p.x - cx, p.z - z1).length() < DOOR_NEAR
	door_k = move_toward(door_k, 1.0 if around and near else 0.0, delta / DOOR_TIME)
	for t in main.tries:   # (tests: doork_N - the door held N% open)
		if str(t).begins_with("doork_"): door_k = float(str(t).substr(6)) / 100.0
	dressing.visible = around or _warm   # (not hidden while one is inside: shown again, it cost a 40 ms frame - its lamps' shadows, the bounce light)
	var in_arc := p.x > px0 - 1.0 and _in_polybius(p)
	if in_arc or (dressing.visible and not inside and _in_view(Vector3(px0 - WALL / 2.0, lv + P_DOOR.y / 2.0, pz), Vector3(0.0, P_DOOR.y / 2.0, P_DOOR.x / 2.0))): arc_hold = 1.5
	else: arc_hold -= delta
	if main.tries.has("seeall"): arc_hold = 1.5
	var _v0 := Time.get_ticks_usec()
	if arcade.visible != ((around and arc_hold > 0.0) or warming): arcade.visible = (around and arc_hold > 0.0) or warming
	_t_arc = Time.get_ticks_usec() - _v0
	if dressing.visible and not inside and (p.z > z0 - 1.5 or _in_view(Vector3(cx, lv + room7.COR.y / 2.0, z0), Vector3(room7.COR.x / 2.0, room7.COR.y / 2.0, 0.0))): tower_hold = 1.5
	else: tower_hold -= delta
	sees_tower = tower_hold > 0.0 or main.tries.has("seeall")
	if main.tries.has("nodress"): dressing.visible = false
	if main.tries.has("noshadow") and frames == 50:
		for l in find_children("*", "Light3D", true, false): (l as Light3D).shadow_enabled = false
	if main.tries.has("noshadow7") and frames == 50:   # (tests: the Tower's lamps without shadows)
		for l in room7.find_children("*", "Light3D", true, false): (l as Light3D).shadow_enabled = false
	if main.tries.has("dressnogi") and frames == 50:   # (tests: the corridor's set out of the bounce light's picture of the place)
		for m in Look.meshes(dressing): m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	if main.tries.has("nolamps") and frames == 50:
		for l in dressing.find_children("*", "Light3D", true, false): (l as Light3D).light_energy = 0.0
		dressing.lamps.clear()
	_place_leaves()
	arcade.update(delta, p, pad, here)
	dressing.film_rest = arcade.filled() or (Paths.phone and arcade.inside(main.player_pos))
	cor_k = move_toward(cor_k, 1.0 if visible else 0.0, delta / 1.5)
	dressing.steady = main.tries.has("corsteady")
	dressing.update(delta, dressing.visible and (not inside or door_k > 0.0), 1.0 if _warm else cor_k)
	if running() and not inside: put_down()   # (walked out with one running: it ends)
	if focus and not inside: _unfocus()
	# the panel: its rows kept up; focused, the pad is its
	_panel_t += delta
	if inside: _panel_fill()
	if focus: panel.step(delta, int(pad[0]), pad[1])
	at_panel = _before_panel(p, main.yaw) if not focus and not fly and (not running() or walking()) else 0.0
	# (a program's pad: the visitor's in play - not while the panel has it, nor while they walk)
	if focus or (walk and not fly): pad = [0, [0, 0, 0, 0, 0, 0]]
	if main.tries.has("holofire") and loaded >= 0 and frames >= 1500:   # (tests: A every third of a second, the left stick swung)
		pad = [(1 << JOY_BUTTON_A) if (frames / 20) % 2 == 0 else 0, [24000 if (frames / 120) % 2 == 0 else -24000, 0, 0, 0, 0, 0]]
		if main.tries.has("holojump") and frames % 240 < 12: pad[0] |= 1 << JOY_BUTTON_X   # (tests: X every 2 s - Moose Life's jump)
	# the games: one at a time, on while loaded
	var gr_on: bool = loaded >= 0 and GAMES[loaded][1] == "gridrunner" and inside
	gridrunner.update(delta, gr_on, pad)
	gr_vol.visible = gr_on or gridrunner.lit > 0.0
	var round_lit := 0.0
	for id in round:
		var g: VrGame = round[id]
		var g_on: bool = loaded >= 0 and GAMES[loaded][1] == id and inside
		g.update(delta, g_on, pad)
		var v: MeshInstance3D = round_vol[id]
		v.visible = g_on or g.lit > 0.0
		if v.visible: v.position = main.camera.global_position - Vector3(0, lv, 0)
		round_lit = maxf(round_lit, g.lit)
	var rs_on: bool = loaded >= 0 and GAMES[loaded][1] == "rescue" and inside
	if rs_on and rescue.asleep: rescue.wake()
	elif not rs_on and not rescue.asleep: rescue.sleep()
	if not rescue.asleep:
		rescue.poll()
		if rescue.lost:
			rescue.lost = false
			rescue.sleep()
			put_down()
		rescue.send_tick(pad[0] & ~(1 << 7), pad[1], true, main.museum_hz)
		if main.tries.has("rescuetake"): rescue.take(true)   # (tests: as it was)
		else:
			rescue.hold_pictures = true
			rescue.hold_most = 2
			rescue.receive(0)
			if rescue.has_held(): rescue.show_held()
		if rescue.taken > 0: rescue_mat.set_shader_parameter("eye", rescue.picture)
	rescue_lit = move_toward(rescue_lit, 1.0 if rs_on and rescue.taken > 0 else 0.0, delta / 1.2)
	rescue_mat.set_shader_parameter("lit", rescue_lit)
	rescue_vol.visible = rescue_lit > 0.0
	if main.vr != null:   # (it knows no head: a great picture ahead of the visitor's body, 95 degrees wide)
		rescue_mat.set_shader_parameter("drawn", main.hold_frame().affine_inverse())
		rescue_mat.set_shader_parameter("tans", Vector2(1.09, 1.09 * 9.0 / 16.0))
	if rescue_vol.visible: rescue_vol.position = main.camera.global_position - Vector3(0, lv, 0)
	_synth_step(delta, pad)
	# the grid: the room's level and colour (the panel's THE ROOM); it dims under a game; none overhead before the screen
	var g := 1.0 - maxf(rescue_lit, maxf(gridrunner.lit, round_lit) * 0.97)   # (a game in play: the grid a hint, 3%)
	g *= GRID_LEVELS[grid_level]
	for i in grid_mats.size():
		grid_mats[i].set_shader_parameter("lit", g * (0.45 if i == 1 else 1.0))
		grid_mats[i].set_shader_parameter("colour", GRID_COLOURS[grid_colour][1])
	grid_over_mesh.visible = grid_over == 1 and theatre.form < 0.999
	# the music (the panel's MUSIC): heard in the holodeck
	var kept := [desk.look.music, desk.look.album, desk.look.track]
	_music_step()
	if desk.update(delta, inside, th_level / 100.0 if music_on and inside else 0.0):   # (left with the look not saved: back - but the music stays as chosen)
		desk.look.music = kept[0]
		desk.look.album = kept[1]
		desk.look.track = kept[2]
		_desk_all()
	_prompt()


# After main.gd has put the eye where it is this frame (2026-12-19: this ran before, on last frame's eye - walking out
# of the holodeck, one frame was drawn from the corridor with the holodeck's layers, or with every layer at once).
func after_camera(_delta: float) -> void:
	if fly_roll != 0.0 and main.vr == null: main.camera.rotation.z = fly_roll
	# THE WARMING FRAMES, THE VISITOR'S OWN CAMERA TOO (owner 2026-12-19: "fix the hitch stepping from the holodeck
	# into the corridor" - a frame of 16 - 33 ms there, and only for a visitor who came in by the hall's door: the
	# corridor, the arcade and the Tower were then drawn by this camera for the first time ever on that step, and
	# the first drawing of a place makes its surfaces' programs - 30 ms of the drawing's own time, whatever was in
	# it. Now, at the start, behind a black cover, five frames from five places: the corridor both ways, the arcade
	# both ways, the Tower from the landing. --x=nowarm: without.)
	# THE VOID TOO (owner 2026-12-21, the Steam Deck: "Moving from the VLM2 tunnel to the Neon Void gives a distinct
	# loading hitch" - here a frame of 120 ms at the tunnel's door, ~1,100 programs made in it): four more frames, out
	# there as the visitor's camera draws it (room6.gd's layer alone): the landing, the catwalk, Space Giraffe's living
	# room, the Tower's door (room6 shown for them: room6.gd update).
	if _warm and not main.tries.has("nowarm"):
		var cam: Camera3D = main.camera
		if frames == 8: _warm_mask = cam.cull_mask
		var views := [
			[Vector3(cx, lv + 1.7, z1 + 1.5), PI], [Vector3(cx, lv + 1.7, z0 - 1.0), 0.0],
			[Vector3(px0 + 1.0, lv + 1.7, pz), -PI / 2.0], [Vector3(px0 + P_ROOM.x - 1.0, lv + 1.7, pz), PI / 2.0],
			[Vector3(cx, lv + 1.7, z0 + 1.6), PI]]
		var places: Array = main.warp_places()
		for i in [14, 15, 16, 17]:   # (main.gd warp_places: the void's landing, its catwalk, the living room, the Tower's door)
			views.append([(places[i][1] as Vector3) + Vector3(0, main.EYE, 0), places[i][2], true])
		var v: Array = views[frames - 8]
		cam.global_transform = Transform3D(Basis(Vector3.UP, v[1]), v[0])
		cam.cull_mask = main.room6.CAT_LAYER if v.size() > 2 else 0xFFFFF & ~(HOLO_LAYER | HOLO_LEAF)
		if main.vr != null: main.vr.warm()
		out_cam.global_transform = cam.global_transform   # (and the corridor's second camera from the same places)
	if _warm: return
	if frames == 8 + WARM_VIEWS and _warm_mask >= 0:
		main.camera.cull_mask = _warm_mask
		main.room6.cam_mode = -1
		_warm_mask = -1
	_hall_step()
	_portals()
	_hall_show()
	if main.room3 != null: main.room3.test_eye()   # (tests: the bedroom's bedat_ view)
	# (tests: maskflip - standing in the holodeck, the camera's layers switched every second: an unused layer added,
	# the corridor's, the corridor's alone with the holodeck's own kept; each frame over 12 ms printed)
	if main.tries.has("maskflip") and frames >= 600:
		var now_us := Time.get_ticks_usec()
		if _flip_us > 0 and now_us - _flip_us > 12000: print("maskflip: frame %d took %.1f ms (step %d, mask %d)" % [frames, (now_us - _flip_us) / 1000.0, _flip_n, main.camera.cull_mask])
		_flip_us = now_us
		if frames % 120 == 0: _flip_n += 1
		var base := HOLO_LAYER | HOLO_LEAF
		match _flip_n % 4:
			0: main.camera.cull_mask = base
			1: main.camera.cull_mask = base | (1 << 18)
			2: main.camera.cull_mask = main.room6.CAT_LAYER | 8192
			3: main.camera.cull_mask = base | main.room6.CAT_LAYER | 8192
		if frames % 120 == 0: print("maskflip: frame %d step %d -> mask %d" % [frames, _flip_n, main.camera.cull_mask])


# Inside (the eye past the door's line), only the holodeck; outside, never it - but through the open door. The line
# is crossed BAND early, the way the eye is going: within the camera's near plane the portal's picture is cut.
func _portals() -> void:
	var cam: Camera3D = main.camera
	var c := cam.global_position
	var line := z1
	if c.z - cam_z_was > 0.0005: line = z1 - BAND        # (going out)
	elif c.z - cam_z_was < -0.0005: line = z1 + BAND     # (going in)
	elif inside: line = z1 + BAND                         # (still: as it is)
	else: line = z1 - BAND
	cam_z_was = c.z
	var up_here := c.y > lv - 1.5
	var now := visible and c.z < line and (fly or absf(c.x - cx) < HOLO_REACH + 10.0) and up_here
	if now != inside:
		inside = now
		if not inside:   # (out: the corridor's layers - room6.gd's, set here for THIS frame; the hall's are main's own)
			var r6: Node = main.room6
			cam.cull_mask = (r6.CAT_LAYER | 8192) if up_here else (r6.full_mask if r6.full_mask >= 0 else 0xFFFFF)
			r6.cam_mode = -1
	if inside: cam.cull_mask = HOLO_LAYER | HOLO_LEAF
	else: cam.cull_mask &= ~HOLO_LAYER
	if not inside: _out_n += 1
	else: _out_n = 0
	if main.tries.has("exitnomask") and not inside and frames > 900:   # (tests: the camera's layers switched 60 frames after the step out)
		if _out_n < 60: cam.cull_mask = HOLO_LAYER | HOLO_LEAF
		elif _out_n == 60: cam.cull_mask = main.room6.CAT_LAYER | 8192
	var show_in := not inside and dressing.visible and door_k > 0.0
	var show_out := inside and door_k > 0.0
	in_quad.visible = show_in
	out_quad.visible = show_out
	if (show_in or show_out) and not _in_view(Vector3(cx, lv + DOOR.y / 2.0, z1), Vector3(DOOR.x / 2.0, DOOR.y / 2.0, 0.0)):   # (not on the screen: not drawn)
		show_in = false
		show_out = false
	if main.tries.has("keepout") and not inside and _out_n < 60 and frames > 900: show_out = true   # (tests: the corridor's second camera kept on 60 frames past the step out)
	in_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if show_in else SubViewport.UPDATE_DISABLED
	out_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if show_out else SubViewport.UPDATE_DISABLED
	var size := Vector2i(main.get_viewport().get_visible_rect().size)
	for pair in [[in_vp, in_cam, show_in], [out_vp, out_cam, show_out]]:
		if not pair[2]: continue
		var vp: SubViewport = pair[0]
		var pc: Camera3D = pair[1]
		if vp.size != size: vp.size = size
		pc.global_transform = cam.global_transform
		pc.fov = cam.fov
		pc.near = cam.near
		pc.far = cam.far
		if main.vr != null: main.vr.window(vp, pc, (in_quad if pair[2] == show_in and vp == in_vp else out_quad).material_override)


# The door to the hall: the step through it, either way - the eye BAND before its plane and going on.
func _hall_step() -> void:
	var cam: Camera3D = main.camera
	var c := cam.global_position
	var at := holo_at if inside else hall_at
	var d := at.z - c.z                                   # (before the plane)
	var mine: bool = inside or hall_near
	if mine and hall_k > 0.5 and absf(c.x - at.x) < HDOOR.x / 2.0 and c.y - at.y < HDOOR.y + 0.3 and d < BAND and hall_d_was >= BAND and d > -0.5 and not busy():
		main.portal_to(hall_to_holo.affine_inverse() if inside else hall_to_holo)
		visible = true
		hall_d_was = -BAND
		cam_z_was = cam.global_position.z
		main.zone_also = HOLO if inside else 0
		print("room 8: through the door to %s" % ("the hall" if inside else "the holodeck"))
		return
	hall_d_was = d if mine else 9.0


# ... and what is seen through it: the other place from where the eye would be there; that part of the museum kept
# awake (its lamps, its sound) while the door is open.
func _hall_show() -> void:
	var cam: Camera3D = main.camera
	var in_hall: bool = not inside and cam.global_position.y < lv - 1.5
	var open := hall_k > 0.0
	main.zone_also = (0 if inside else HOLO) if open and (inside or in_hall) else -1
	var size := Vector2i(main.get_viewport().get_visible_rect().size)
	for i in 2:
		var on: bool = open and (in_hall if i == 0 else inside)
		var quad: MeshInstance3D = hall_quads[i][0]
		var vp: SubViewport = hall_quads[i][1]
		var pc: Camera3D = hall_quads[i][2]
		quad.visible = on
		var at := hall_at if i == 0 else holo_at
		if on and not _in_view(at + Vector3(0, HDOOR.y / 2.0, 0), Vector3(HDOOR.x / 2.0, HDOOR.y / 2.0, 0.0)): on = false
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
		if not on: continue
		if vp.size != size: vp.size = size
		pc.global_transform = (hall_to_holo if i == 0 else hall_to_holo.affine_inverse()) * cam.global_transform
		pc.fov = cam.fov
		pc.near = cam.near
		pc.far = cam.far
		if main.vr != null: main.vr.window(vp, pc, quad.material_override, 1.0, hall_to_holo if i == 0 else hall_to_holo.affine_inverse())


func _off_word() -> String:   # (what L3 does from here: up in a high seat one flies)
	return "Fly" if on_screen() and seat_high > 6.0 else "Walk"


func _prompt() -> void:
	prompt = ""
	about = ""
	if Time.get_ticks_msec() / 1000.0 < note_until:
		prompt = note
		return
	prompt = arcade.prompt(main.player_pos)
	about = arcade.about(main.player_pos)
	if prompt != "": prompt = main._nice_title(prompt.get_slice("\n", 0)) + prompt.substr(prompt.get_slice("\n", 0).length())
	if prompt != "" or focus: return
	if at_panel != 0.0:
		prompt = "The holodeck's panel\n{A} Use it"
		return
	if not running(): return
	var name := _name()
	var id: String = GAMES[loaded][1] if loaded >= 0 else ""
	var starting: bool = (id == "gridrunner" and gridrunner.exhibit.taken <= 0) or (id == "rescue" and rescue.taken <= 0) or (round.has(id) and round[id].exhibit.taken <= 0)
	if on_screen(): starting = screen_lit <= 0.0
	if film.on() and not walking():   # (a few seconds, then nothing over the picture: a press brings its own bar)
		if not starting: th_quiet += _dt
		if starting: prompt = main._nice_title(name) + ": starting...\n" + _close_row()
		elif film.bar_up(): prompt = ""   # (they are in its bar)
		elif th_quiet < 7.0: prompt = main._nice_title(name) + "\n{A} Pause\n{L3} %s about\n" % _off_word() + _close_row()
		return
	if show.on and show_own() and not walking():
		if not starting: th_quiet += _dt
		var on_it: String = main._nice_title(SYNTHS[synth][0])
		var neon: bool = SYNTHS[synth][2] == "neon"
		if th_quiet < 12.0: prompt = "Lightshow: %s%s\n{STICK} Play it: the controls are its own\n" % [on_it, ": starting..." if starting else ""] + (Vlm2Hands.ROWS + "\n" if _vlm2_on() else "") + ("{L3} %s about, controls and music" % _off_word() if neon else "{X} Controls and music\n{L3} %s about\n" % _off_word() + _close_row())
		elif show_new < 5.0: prompt = on_it + "\n{STICK} Play it"
		return
	if show.on and not walking():   # (its lines a few seconds; then each new synth's name, as it comes)
		if not starting: th_quiet += _dt
		var on_now: String = main._nice_title(SYNTHS[synth][0])
		if th_quiet < 12.0: prompt = "Lightshow: %s%s\n{STICK} Size, glow and trails\n{LT}{RT} Jolts and pulses\n{A} %s\n{B} %s\n{X} Controls and music\n{L3} %s about\n" % [on_now, ": starting..." if starting else "", "On to the next" if show.held else "Hold this one", "Let go" if show.frozen else "Freeze the effects", _off_word()] + _close_row()
		elif show.held: prompt = on_now + ": held\n{A} On to the next"
		elif show_new < 5.0: prompt = on_now + "\n{STICK} Size, glow and trails"
		return
	if fly:
		fly_quiet += _dt
		if fly_quiet < 9.0: prompt = "Flying\n{STICK} Drift\n{LT}{RT} Down and up\n{A} Back to the seat\n{B} Land\n" + ("{X} Controls and music\n" if synth >= 0 else "") + ("{LEAVE} Close" if main.Ui.leave_by == main.Ui.HOLD_BACK else "{L3}{L3} Close")
		return
	if walking():
		th_quiet = 0.0
		prompt = main._nice_title(name) + (": paused" if looking() else "") + "\n{A} Play on\n" + ("{Y} Fly\n" if on_screen() and screen_lit > 0.0 else "") + ("{X} Controls and music\n" if synth >= 0 else "") + _close_row() + "\nThe panel: behind the play spot"
	else:
		# (the theatre: a few seconds, then nothing over the picture)
		if synth >= 0 and not starting: th_quiet += _dt
		if synth >= 0 and th_quiet > 7.0: return
		prompt = main._nice_title(name) + (": starting..." if starting else "") + ("\n{STICK} Play it\n" + Vlm2Hands.ROWS if _vlm2_on() else "") + ("\n{X} Controls and music" if synth >= 0 else "") + "\n{L3} %s\n" % ("Pause" if _vr() != null else _off_word() + " about") + _close_row()
		if synth_all(): prompt = main._nice_title(name) + (": starting..." if starting else "") + "\n{L3:Hold Esc} %s about, controls and music" % _off_word() + ("\n{L3} Held: %s" % OLD[SYNTHS[synth][2]].to_lower() if not main.Ui.keyboard else "\nEvery other key and the mouse are its own")
		elif neon_all(): prompt = "Neon" + (": starting..." if starting else "") + "\n{L3} %s about, controls and music" % _off_word()


# ------------------------------------------------------------------------------------------------- the theatre

# Another synth on the screen, the visitor where they are.
func _switch(i: int) -> void:
	if i == SYNTHS.size():
		_show_begin()
		return
	show.end()
	synth = i
	theatre.shut()
	th_wait = 0.0
	_panel_fill(true)


# The music with a synth: playing already, or the PC's sound asked for - as it is. Else what was chosen last; nothing yet:
# an album of the games' own (Tempest 2000's, where it is).
func _music_begin() -> void:
	th_due = false
	th_wait = 0.0
	if music_on or desk.pc() or th_music == "silence": return
	th_began = true
	if th_music == "pc" and not Starter.small:
		desk.music_pc()
		return
	if not music.box.listed:
		th_due = true
		return
	if music.box.albums.is_empty(): return
	var id := th_music.get_slice(":", 0)
	var n := int(th_music.get_slice(":", 1)) if th_music.contains(":") else 0
	if music.box.album(id).is_empty():
		var a: Dictionary = music.box.album("t2k")
		if a.is_empty(): a = music.box.albums[0]
		id = str(a.id)
		n = randi() % a.tracks.size()
	desk.music_pick(id, n)


func _music_end() -> void:
	th_due = false
	if not th_began: return
	th_began = false
	desk.look.album = ""
	desk.look.music = 0


# Each frame: the music box answered late; a choice made (the strip, the panel, the glass panel) is kept for next time.
func _music_step() -> void:
	if th_due and synth >= 0 and music.box.listed:
		_music_begin()
		th_was = []   # (not the visitor's choice)
	var is_now := [int(desk.look.music), str(desk.look.album), int(desk.look.track), synth >= 0, th_began]
	if th_was.size() == 5 and is_now != th_was and synth >= 0 and th_was[3] and is_now[4] == th_was[4]:
		th_music = "pc" if desk.pc() else "silence" if str(desk.look.album) == "" else "%s:%d" % [desk.look.album, desk.look.track]
		th_began = true
		_save_room()
	th_was = is_now


# A VLM about to start while its music is still being read: a moment more (else it would start twice).
func _music_awaited(id: String, delta: float) -> bool:
	if id != "vlm" and id != "vlm2": return false
	if not th_due and (not music_on or _desk_hears() != "pc"): return false
	th_wait += delta
	return th_wait < 6.0


# The next track's file, left beside this one's for the VLM to read (vlm_main.cpp, vlm2_main.cpp: command 7).
func _tell_track(path: String) -> bool:
	var f := FileAccess.open(desk_ear_dir().path_join("now.txt"), FileAccess.WRITE)
	if f == null: return false
	f.store_line(path.replace("/", "\\"))
	f.close()
	return true


func desk_ear_dir() -> String:
	return desk_ear.get_base_dir()


const EFFECT_WORD := {"psy": "PRESET", "cspace": "PRESET", "trip": "PATTERN"}

const MODES := ["Not at all", "A little", "Fully"]

# What the other three say of themselves with each picture (src/exhibit_link.h SynthState): {ready, mode, name}, {}: nothing yet.
func _syn(id: String) -> Dictionary:
	var e := _awake(id)
	if e == null or e.state.size() < 44 or e.state.slice(0, 4).get_string_from_ascii() != "SYNT": return {}
	return {"ready": e.state.decode_s32(4) != 0, "mode": e.state.decode_s32(8), "name": e.state.slice(12, 44).get_string_from_utf8()}


func _strip_cells() -> Array:
	if synth < 0: return []
	var shown: int = th_next if th_next >= 0 else synth
	var id: String = SYNTHS[synth][2]
	var which := DESK_IDS.find(id)
	var as_show: bool = shown == SYNTHS.size() or (show.on and th_next < 0)
	var out: Array = [{"id": "synth", "name": "LIGHTSYNTH", "value": "Lightshow" if as_show else main._nice_title(SYNTHS[shown][0]), "card": -1}]
	if show.on:
		out.append({"id": "air", "name": "NEXT" if show.next >= 0 else "ON AIR", "value": main._nice_title(SYNTHS[show.next if show.next >= 0 else synth][0]) + ("" if show.next < 0 or show.ready.call(show.next) else " ..."), "card": -1, "a": "Change now"})
		out.append({"id": "every", "name": "CHANGES", "value": "Held" if show.held else "Every %d s" % show.seconds if show.seconds < 60 else "Every minute" if show.seconds == 60 else "Every %d minutes" % (show.seconds / 60), "card": -1, "a": "On to the next" if show.held else "Hold this one"})
	elif which >= 0:
		var c := _desk_now(which)
		var words := "Starting..."
		if c >= 0: words = str(TheatreStrip.VLM_NAMES[c / 9][c % 9]) if which == 0 and c < 90 else ("Effect %d" if which == 1 else "Preset %d") % (c if which == 1 else c + 1)
		out.append({"id": "effect", "name": "EFFECT", "value": words, "card": which, "a": "All of them"})
		out.append({"id": "auto", "name": "CHANGES", "value": _auto_words(which), "card": which, "a": "More settings"})
	else:
		var s := _syn(id)
		out.append({"id": "effect", "name": EFFECT_WORD[id], "value": "Starting..." if s.is_empty() or not s.ready else ("Preset " + s.name if str(s.name).is_valid_int() else main._nice_title(s.name)) if s.name != "" else "Change it", "card": -1, "a": "Next"})
		out.append({"id": "auto", "name": "THE MUSIC PLAYS IT", "value": MODES[clampi(int(s.get("mode", 2)), 0, 2)], "card": -1})
	var t: Array = desk.music_title()
	var pc: bool = desk.pc()
	var hush: bool = not pc and not music_on
	out.append({"id": "album", "name": "MUSIC", "value": "The PC's sound" if pc else "Silence" if hush else str(t[0]), "card": 3, "a": "All the albums"})
	if not pc and not hush: out.append({"id": "track", "name": "TRACK", "value": str(t[1]), "card": 3, "a": "All the albums"})
	if not pc and not hush: out.append({"id": "level", "name": "VOLUME", "value": "%d%%" % th_level, "card": -1})
	out.append({"id": "view", "name": "VIEW", "value": Theatre.VIEWS[theatre.view], "card": -1})
	if theatre.view in [Theatre.DOME, Theatre.TUNNEL]: out.append({"id": "seat", "name": "SIZE", "value": Theatre.SIZES[theatre.size], "card": -1})
	else: out.append({"id": "seat", "name": "SEAT", "value": Theatre.SEATS[theatre.seat][0], "card": -1})
	out.append({"id": "sparks", "name": "SPARKS", "value": Theatre.Sparks.LEVELS[theatre.sparks.level][0], "card": -1})
	out.append({"id": "haze", "name": "HAZE", "value": Theatre.HAZES[theatre.haze][0], "card": -1})
	out.append({"id": "floor", "name": "FLOOR", "value": Theatre.FLOORS[theatre.floor_look][0], "card": -1})
	return out


# What changes the effect by itself (zone_panel.gd's settings, on one line).
const AUTO := [["vlm_auto", [0, 15, 30, 60, 120, 9999], ["By hand", "Every 15 s", "Every 30 s", "Every minute", "Every 2 minutes", "On the beat"]],
	["vlm2_auto", [0, 1, 2], ["By hand", "With the music", "On a timer"]],
	["neon_auto", [0, 30, 60, 120, 300], ["As Neon has it", "Every 30 s", "Every minute", "Every 2 minutes", "Every 5 minutes"]]]

func _auto_words(which: int) -> String:
	var at: int = (AUTO[which][1] as Array).find(int(desk.look[AUTO[which][0]]))
	return AUTO[which][2][at] if at >= 0 else "On a timer"


func _press_own(button: int) -> void:   # (held 6 frames, let go for 4)
	if int(th_press[1]) <= 0: th_press = [1 << button, 10]


func _strip_step(id: String, dir: int) -> void:
	match id:
		"synth":
			var i: int = th_next if th_next >= 0 else synth
			if th_next < 0 and show.on: i = SYNTHS.size()
			for k in SYNTHS.size() + 1:   # (the last of them: the Lightshow)
				i = posmod(i + dir, SYNTHS.size() + 1)
				if i == SYNTHS.size() or _synth_note(SYNTHS[i][2]) == "": break
			th_next = i
			th_rest = 0.0
		"effect": _strip_effect(dir)
		"auto":
			var which := DESK_IDS.find(SYNTHS[synth][2])
			if which < 0:
				var e := _awake(SYNTHS[synth][2])
				var s := _syn(SYNTHS[synth][2])
				if e != null and not s.is_empty(): e.command(1, clampi(int(s.mode) + dir, 0, 2))
			else:
				var vals: Array = AUTO[which][1]
				var at := vals.find(int(desk.look[AUTO[which][0]]))
				desk.look_set(AUTO[which][0], vals[clampi(at + dir, 0, vals.size() - 1)])
		"album":   # (silence, the PC's sound, then the albums)
			var box: Node = music.box
			var at := 1 if desk.pc() else 0
			if music_on:
				for k in box.albums.size():
					if str(box.albums[k].id) == str(desk.look.album): at = k + 2
			at = posmod(at + dir, box.albums.size() + 2)
			if at == 1 and Starter.small: at = posmod(at + signi(dir), box.albums.size() + 2)   # (Android lets no program hear another)
			if at == 0:
				desk.look.album = ""
				desk.look.music = 0
			elif at == 1:
				desk.look.album = ""
				desk.music_pc()
			else: desk.music_pick(str(box.albums[at - 2].id), 0)
		"track":
			var a: Dictionary = music.box.album(str(desk.look.album))
			if not a.is_empty():
				var n: int = int(music.now()[1]) if str(music.now()[0]) == str(a.id) else int(desk.look.track)
				desk.music_pick(str(a.id), posmod(n + dir, a.tracks.size()))
		"level":
			th_level = clampi(th_level + dir * 10, 10, 100)
			_save_room()
		"air":   # (the next one: which)
			var i: int = show.next if show.next >= 0 else synth
			for k in SYNTHS.size():
				i = posmod(i + dir, SYNTHS.size())
				if i != synth and i != show.old and show.can.call(i): break
			show.call_up(i)
		"every":
			var at := maxi(0, TheatreShow.TIMES.find(show.seconds))
			show.seconds = TheatreShow.TIMES[clampi(at + dir, 0, TheatreShow.TIMES.size() - 1)]
			_save_room()
		"view":
			var most: int = 4 if SYNTHS[synth][2] in DESK_IDS and not show.on else 3
			th_view = posmod(theatre.view + dir, most)
			theatre.view = th_view
			_save_room()
			if not walk: _look_up()
		"seat":
			if theatre.view in [Theatre.DOME, Theatre.TUNNEL]: theatre.size = clampi(theatre.size - dir, 0, Theatre.SIZES.size() - 1)
			else:   # (up: nearer; past the front, up in the air: the balcony, then all of the view)
				const UP := [2, 1, 0, 3, 4]
				theatre.seat = UP[clampi(UP.find(theatre.seat) + dir, 0, UP.size() - 1)]
			_save_room()
			if not walk: _look_up()
		"sparks":
			theatre.sparks.level = clampi(theatre.sparks.level + dir, 0, Theatre.Sparks.LEVELS.size() - 1)
			_save_room()
		"haze":
			theatre.haze = clampi(theatre.haze + dir, 0, Theatre.HAZES.size() - 1)
			_save_room()
		"floor":
			theatre.floor_look = clampi(theatre.floor_look + dir, 0, Theatre.FLOORS.size() - 1)
			_save_room()


func _look_up() -> void:   # (another seat: the eye to its place again)
	main.yaw = 0.0
	main.pitch = theatre.pitch()
	main._begin_move(1.4)


func _strip_choose(id: String) -> void:
	if id == "every": show.hold()
	if id == "air":
		show.held = false
		show.moving = true
	if id in ["effect", "auto", "synth"]: _strip_step(id, 1)


# LB / RB, Y: the synth's last / next effect, one at random - told where it takes that, else its own buttons.
func _strip_effect(dir: int) -> void:
	var id: String = SYNTHS[synth][2]
	var which := DESK_IDS.find(id)
	if which < 0:
		if dir == 0: _press_own(JOY_BUTTON_A)
		elif id == "trip": _press_own(JOY_BUTTON_DPAD_RIGHT if dir > 0 else JOY_BUTTON_DPAD_LEFT)
		else: _press_own(JOY_BUTTON_RIGHT_SHOULDER if dir > 0 else JOY_BUTTON_LEFT_SHOULDER)
		return
	if dir == 0:
		_desk_random(which)
		return
	var n: int = [90, desk.vlm2_count, desk.neon_count][which]
	var c := _desk_now(which)
	if n > 0 and c >= 0: _desk_pick(which, posmod(c + dir, n))


# THE LIGHTSYNTH ON THE GREAT SCREEN: the one picked awake, the others asleep; its picture on the screen (the screen
# its picture's shape); the pad its while the visitor is at the play spot - walking, the two that draw only when
# played (Psychedelia, Colourspace) are played for them: the stick round a slow figure, fire held.
var _synth_t := 0.0

func _awake(id: String) -> Exhibit:   # (null: not running)
	var e: Exhibit = synths.get(id)
	return e if e != null and not e.asleep else null


# Its state's number at `at` (tag: its own - vlm_main.cpp, vlm2_main.cpp, neon_native.cpp); -1: not said.
func _said(id: String, tag: String, at: int) -> int:
	var e := _awake(id)
	if e == null or e.state.size() < at + 4 or e.state.slice(0, 4).get_string_from_ascii() != tag: return -1
	return e.state.decode_s32(at)


func _neon_many() -> int:
	if depth_of == "neon" and cloud != null: return int(cloud.last.get("count", 0))
	return _said("neon", "NEON", 8)


func _desk_now(which: int) -> int:
	if depth_of == DESK_IDS[which]:   # (its state is its depth: what that says)
		if which == 2: return int(cloud.last.get("preset", -1)) if cloud != null else -1
		var s: Dictionary = stacks[depth_of].last if stacks.has(depth_of) else {}
		if s.is_empty(): return -1
		return int(s.effect) if which == 1 else clampi(int(s.bank) * 9 + int(s.effect) - 1, 0, 89)
	return _said(DESK_IDS[which], ["VLM1", "VLM2", "NEON"][which], 4)


func _desk_pick(which: int, cell: int) -> void:
	desk.look[["vlm_effect", "vlm2_effect", "neon_preset"][which]] = cell
	var e := _awake(DESK_IDS[which])
	if e == null: desk_rest = TAB_REST   # (not up yet: on the screen now, with it)
	elif which == 0: e.command(1, cell / 9, cell % 9 + 1)
	else: e.command(1, cell)


func _desk_random(which: int) -> void:
	if which > 2: return
	var e := _awake(DESK_IDS[which])
	if e == null: return
	if which < 2:
		desk.look[["vlm_effect", "vlm2_effect"][which]] = -1
		e.command(5)
	elif desk.neon_count > 0:
		var n: int = randi() % desk.neon_count
		if n == _desk_now(2): n = (n + 1) % desk.neon_count
		e.command(1, n)


func _desk_all() -> void:
	desk.tell_all(_awake("vlm"), _awake("vlm2"))
	for w in 3:
		var cell := int(desk.look[["vlm_effect", "vlm2_effect", "neon_preset"][w]])
		if cell >= 0 and _awake(DESK_IDS[w]) != null: _desk_pick(w, cell)


# What the two VLMs hear: the music's own file (a track still being read: as before); none - the PC's sound.
func _desk_hears() -> String:
	if not music_on: return "pc"
	if music.track >= 0 and music.path.get_extension().to_lower() == "wav": return music.path
	return desk_ear


func _synth_args(id: String, e: Exhibit) -> void:
	var deep: bool = depth_of == id
	e.keep_states = deep
	e.states.clear()
	if id == "neon":
		e.program_args = PackedStringArray(["--fullscreen=false", "--resolution_scale=1"])
		e.program_args.append_array(["--neon_cloud=true", "--window_width=640", "--window_height=360"] if deep else ["--window_width=1280", "--window_height=720"])
	# (both VLMs in their widescreen, 16 : 9 as the screen is - owner 2026-12-30; DEPTH stays 4 : 3: _depth_step's size)
	if id == "vlm":
		e.program_args = PackedStringArray(["--exhibit-depth", "--winsize=640x480"] if deep else ["--winsize=1280x720"])
		e.program_args.append_array(desk.vlm_args(desk_ear))
	elif id == "vlm2":
		e.program_args = PackedStringArray(["--exhibit-depth", "--winsize=640x480"] if deep else ["--winsize=" + ("1280x720" if Paths.small_films else "1600x900")])
		e.program_args.append_array(desk.vlm2_args())
		if int(desk.look.vlm2_effect) >= 0: e.program_args.append("--effect=%d" % int(desk.look.vlm2_effect))
		if desk_ear != "pc": e.program_args.append("--music=" + desk_ear.replace("/", "\\"))


# The panel's side, each frame: its tab's lightsynth on the screen, what they hear, Neon's presets.
func _desk_step(delta: float) -> void:
	desk_hold = maxf(0.0, desk_hold - delta)
	if synth < 0: return
	var id: String = SYNTHS[synth][2]
	if desk.synth:
		desk_let_go = true
		th_quiet = 4.0
	if th_next >= 0:   # (the strip: another synth, rested on)
		th_rest += delta
		if th_rest >= TAB_REST:
			if th_next != (SYNTHS.size() if show.on else synth): _switch(th_next)
			th_next = -1
			id = SYNTHS[synth][2]
	if desk.synth:
		if desk.synth_sel < 3 and DESK_IDS[desk.synth_sel] != id and _synth_note(DESK_IDS[desk.synth_sel]) == "":
			desk_rest += delta
			if desk_rest >= TAB_REST:
				for i in SYNTHS.size():
					if SYNTHS[i][2] == DESK_IDS[desk.synth_sel]: _switch(i)
				id = SYNTHS[synth][2]
		else: desk_rest = 0.0
	if not id in DESK_IDS and not show.on: return
	desk.first_tab = maxi(0, DESK_IDS.find(id))
	desk.full_pad = false
	var hears := _desk_hears()
	if hears != desk_ear:
		var told := hears != "pc" and desk_ear != "pc" and _tell_track(hears)
		for v in ["vlm", "vlm2"]:
			var e := _awake(v)
			if e == null: continue
			if told: e.command(7)   # (the next track: it plays on, hearing that)
			else:
				e.sleep()   # (_synth_step starts it again, with it)
				if v == id: desk_hold = 5.0
		desk_ear = hears
	if id == "vlm2" and _said("vlm2", "VLM2", 12) > 0: desk.vlm2_count = _said("vlm2", "VLM2", 12)
	if id != "neon" or _awake("neon") == null: neon_told = false
	elif _neon_many() > 0:
		desk.neon_count = _neon_many()
		if not neon_told:
			neon_told = true
			neon_next = _synth_t + float(int(desk.look.neon_auto))
			if int(desk.look.neon_preset) >= 0 and not show.on: _awake("neon").command(1, int(desk.look.neon_preset))
		if int(desk.look.neon_auto) > 0 and _synth_t >= neon_next:
			neon_next = _synth_t + float(int(desk.look.neon_auto))
			_desk_random(2)

# Is its picture fit to be seen: linked, a picture, past its loading and its title (th_readys).
func _ready_step(id: String, e: Exhibit, delta: float) -> bool:
	var ok := e.taken > 0 and e.pic_w > 0
	if ok and not id in DESK_IDS:
		var s := _syn(id)
		ok = not s.is_empty() and s.ready
	th_readys[id] = float(th_readys.get(id, 0.0)) + delta if ok else 0.0
	return ok and (id in DESK_IDS or float(th_readys[id]) > (1.2 if id == "psy" else 0.4))


# The show's others - the next one warming up, the last one going out: ticked, nobody's pad.
func _show_other(i: int, delta: float) -> void:
	var id: String = SYNTHS[i][2]
	var e := _synth(id)
	if e.asleep:
		if _music_awaited(id, delta): return
		_synth_args(id, e)
		e.wake()
		th_readys[id] = 0.0
		th_told.erase(id)
	e.poll()
	e.lost = false
	_ready_step(id, e, delta)
	e.send_tick(_show_buttons(id, e), _drift(id), true, main.museum_hz)
	e.take(false)


# (its effect for this turn, one at random: told, or by its own button - A held 6 frames, let go for 4)
func _show_buttons(id: String, e: Exhibit) -> int:
	var n := int(th_told.get(id, 0))
	if n >= 10 or float(th_readys.get(id, 0.0)) <= 0.1: return 0
	if id in DESK_IDS:
		th_told[id] = 10
		if id == "neon":
			var many := _said("neon", "NEON", 8)
			if many <= 0: th_told[id] = 0
			else: e.command(1, randi() % many)
		else: e.command(5)
		return 0
	th_told[id] = n + 1
	return 1 << JOY_BUTTON_A if n < 6 else 0


# (Psychedelia, Colourspace with no music to lead them: the stick round a slow figure)
func _drift(id: String) -> Array:
	if (id == "psy" or id == "cspace") and music.level() < 0.01 and not desk.pc():
		return [int(26000.0 * sin(_synth_t * 0.83)), int(26000.0 * sin(_synth_t * 1.31 + 0.7)), 0, 0, 0, 32767]
	return [0, 0, 0, 0, 0, 0]


func _vlm2_on() -> bool:
	return synth >= 0 and SYNTHS[synth][2] == "vlm2"


# The one on air plays from the pad itself (the VLM, VLM-2, Neon: owner 2026-12-29, "the original controls are better
# than ours (ours is still good for Psych, CS and TaT)"): the pad is its own in the show too - Neon the whole of it.
func show_own() -> bool:
	return synth >= 0 and SYNTHS[synth][2] in DESK_IDS


# The visitor's hands on the show, with a synth that has none of its own: the stick and the triggers mix; A holds, B freezes.
func _show_hands(pad: Array, mine: bool) -> void:
	var from: Array = desk.synth_pad if desk.synth else pad
	var axes: Array = from[1] if mine else [0, 0, 0, 0, 0, 0]
	show.play(Vector2(axes[0], axes[1]) / 32767.0, axes[4] / 32767.0, axes[5] / 32767.0)
	var a := int(pad[0]) & (1 << JOY_BUTTON_A) != 0
	var b := int(pad[0]) & (1 << JOY_BUTTON_B) != 0
	if mine and not desk.synth and not desk_let_go:
		if a and not show_a:
			show.hold()
			th_quiet = maxf(th_quiet, 12.0) if show.held else th_quiet
		if b and not show_b: show.frozen = not show.frozen
	show_a = a
	show_b = b


# DEPTH: the synths that say what their picture is made of, taken apart in the room (vlm_stack.gd: the VLMs' last frames,
# each as far off as the feedback has zoomed it; neon_cloud.gd: Neon's own shapes about the visitor). The program has to
# be started to send it, so it starts again as the view changes, behind the shut screen.
func _depth_want(id: String) -> void:
	var want := id if theatre.view_now == Theatre.DEPTH and id in DESK_IDS and not show.on else ""
	if want == depth_of: return
	for k in [want, depth_of]:
		if k != "" and _awake(k) != null: _awake(k).sleep()
	depth_of = want
	if want == "": return
	if want == "neon":
		if cloud == null:
			cloud_pivot = Node3D.new()
			add_child(cloud_pivot)
			cloud = NeonCloud.new()
			cloud_pivot.add_child(cloud)
			cloud.seat = 30.0
			cloud.unit = 30.0 / 500.0
			cloud.position = Vector3(0, 0, -30.0)
			cloud.shown = 6 if Paths.small_films else 8
			cloud.budget = 20.0 if Paths.small_films else 60.0
			cloud.set_layers(HOLO_LAYER)
			cloud.refresh()
		cloud.last = {}
		cloud.fed = 0
	else:
		if not stacks.has(want):
			var st := VlmStack.new()
			st.smooth = want == "vlm2"
			add_child(st)
			st.mesh_instance.layers = HOLO_LAYER
			stacks[want] = st
		stacks[want].last = {}
		stacks[want].fed = 0


func _depth_step(delta: float, cur: Exhibit) -> void:
	depth_n += 1
	var k := smoothstep(0.0, 1.0, theatre.opened)
	var eye := Vector3(play_at.x, main.EYE if depth_of == "neon" else theatre.eye_high(), play_at.z)
	for id in stacks:
		var st: Node3D = stacks[id]
		st.visible = depth_of == id and k > 0.0
		if not st.visible: continue
		# (hung where the screen's picture is, square to the play spot's eye, swaying a little: its depth seen from a chair too)
		var mid := Vector3(play_at.x, Theatre.FOOT + Theatre.HIGH * 0.5, play_at.z - theatre.far_off)
		var off := eye - mid
		st.size = Vector2(Theatre.HIGH * 4.0 / 3.0, Theatre.HIGH)
		st.seat = off.length()
		st.age_step = 0.012 * st.seat
		st.position = mid
		st.basis = Basis(Vector3.UP, 0.16 * sin(_synth_t * 0.21)) * Basis(Vector3.RIGHT, -asin(off.normalized().y) + 0.05 * sin(_synth_t * 0.16))
		st.refresh()
		st._param("brightness", st.brightness * k)
	if cloud != null:
		cloud.visible = depth_of == "neon" and k > 0.0
		if cloud.visible:
			cloud_pivot.position = eye
			cloud_pivot.rotation.x = deg_to_rad(14.0)
			cloud.brightness = 1.3 * k
			if cur != null: cloud.beat(cur.pixels, cur.pic_w, cur.pic_h, delta)
			cloud.mood()
	theatre.around_floor = depth_of == "neon"


# FLYING (2026-12-29: "Let go of the floor and drift through it all with the sticks"): Y from the walk, L3 from a high
# seat. The stick goes where one looks, the triggers down and up; it coasts, and leans into its turns (not in VR). The
# room is as big as the view it is in; the synth, the show and the sparks go on.
func fly_off() -> bool:   # (main.gd: Y walking)
	if not on_screen() or not inside or not walk or fly or focus or screen_lit <= 0.0 or arcade.busy(): return false
	_take_off(main.camera.global_position)
	fly_v = Vector3(0, 5.0, 0)
	return true


func _take_off(from: Vector3) -> void:
	fly = true
	fly_at = from
	fly_v = Vector3.ZERO
	fly_quiet = 0.0
	fly_was = 0xFFFF
	main.player_pos = play_at   # (the feet: where the room looks for them)


func _land() -> void:
	fly = false
	walk = true
	main.player_pos = Vector3(clampf(fly_at.x, cx - HOLO_REACH / 2.0 + 1.0, cx + HOLO_REACH / 2.0 - 1.0), lv, clampf(fly_at.z, z1 - HOLO_REACH + 1.0, play_at.z))
	main.pitch = clampf(main.pitch, -0.3, 0.6)
	main._begin_move(clampf((fly_at.y - lv) / 14.0, 0.9, 2.6))


func _fly_step(delta: float, pad: Array) -> void:
	var strip: bool = desk.synth or focus
	var axes: Array = pad[1]
	var buttons := int(pad[0])
	var on := buttons & ~fly_was if not strip else 0
	fly_was = buttons if not strip else 0xFFFF
	if on & (1 << JOY_BUTTON_A):
		_resume()
		return
	if on & (1 << JOY_BUTTON_B):
		_land()
		return
	var st: Vector2 = main.stick(Vector2(axes[0], axes[1]) / 32767.0)
	var up := float(axes[5] - axes[4]) / 32767.0
	if Input.is_key_pressed(KEY_W): st.y -= 1.0
	if Input.is_key_pressed(KEY_S): st.y += 1.0
	if Input.is_key_pressed(KEY_A): st.x -= 1.0
	if Input.is_key_pressed(KEY_D): st.x += 1.0
	if Input.is_key_pressed(KEY_PAGEUP): up += 1.0
	if Input.is_key_pressed(KEY_PAGEDOWN): up -= 1.0
	if strip or main.hands_off or main.menu.is_open:
		st = Vector2.ZERO
		up = 0.0
	if st != Vector2.ZERO or absf(up) > 0.1: fly_quiet = maxf(fly_quiet, 4.0)
	var look := Basis(Vector3.UP, main.yaw) * Basis(Vector3.RIGHT, main.pitch)
	if main.vr != null: look = Basis(main.look_cam().global_transform.basis.get_rotation_quaternion())
	var pace := 9.0 if main.vr != null else 16.0
	var want: Vector3 = (look * Vector3(st.x, 0, st.y) + Vector3(0, up * 0.7, 0)) * pace
	fly_v = fly_v.lerp(want, 1.0 - exp(-delta * 1.8))
	fly_roll = lerpf(fly_roll, -st.x * 0.13, 1.0 - exp(-delta * 2.0))
	if main.vr != null: main.vr.walking(fly_v.length() * 0.3, delta)

	var p := fly_at + fly_v * delta
	# (kept inside the view it is in)
	var low := Vector3(-70.0, 0.9, -theatre.far_off + 12.0)
	var high := Vector3(70.0, 64.0, 12.0)
	if theatre.view_now == Theatre.TUNNEL:
		var r: float = Theatre.TUBE_R[theatre.size] * 0.6
		low = Vector3(-r, 0.9, -Theatre.TUBE_R[theatre.size] * 3.4)   # (it fades out not far beyond)
		high = Vector3(r, 4.0 + r, 12.0)
	elif theatre.view_now == Theatre.DOME or theatre.around_floor:
		low = Vector3(-62.0, 0.9, -80.0)
		high.y = 60.0
	high.z = minf(high.z, z1 - 3.0 - play_at.z)
	var rel := p - play_at
	for i in 3:   # (a soft edge: slower into it, eased back when the view changes round one)
		if rel[i] < low[i]:
			rel[i] = minf(low[i], lerpf(rel[i], low[i], 1.0 - exp(-delta * 3.0)) + 0.01)
			fly_v[i] = maxf(fly_v[i], 0.0)
		elif rel[i] > high[i]:
			rel[i] = maxf(high[i], lerpf(rel[i], high[i], 1.0 - exp(-delta * 3.0)) - 0.01)
			fly_v[i] = minf(fly_v[i], 0.0)
	fly_at = play_at + rel


func _air_step(delta: float, pad: Array) -> void:
	var vs: Vector2 = main.view_size()
	var shape := vs.x / maxf(1.0, vs.y)
	theatre.wide = Vector2(0.7265 * maxf(shape, 16.0 / 9.0), 0.7265 * maxf(1.0, (16.0 / 9.0) / shape))   # (main.gd view_fov)
	if synth >= 0 and inside:
		if ear.moment == TheatreEar.DROP: theatre.drop()
		elif ear.beat: theatre.beat(ear.strength)
	seat_high = lerpf(main.EYE, theatre.eye_high(), smoothstep(0.3, 1.0, theatre.form)) if theatre.opened <= 0.0 else lerpf(seat_high, theatre.eye_high(), 1.0 - exp(-delta * 2.5))
	if fly: _fly_step(delta, pad)
	else: fly_roll = move_toward(fly_roll, 0.0, delta * 0.3)
	# (the left stick: a wind through the sparks - whoever has it, but the feet)
	var from: Array = desk.synth_pad if desk.synth else pad
	var push := Vector2(from[1][0], from[1][1]) / 32767.0 if synth >= 0 and not focus and (not walk or desk.synth) else Vector2.ZERO
	if push.length() < 0.15: push = Vector2.ZERO
	theatre.step_air(delta, main.look_cam().global_position, push, 0.0 if fly else 1.0)


func _synth_step(delta: float, pad: Array) -> void:
	_synth_t += delta
	show_new += delta
	if synth >= 0 and inside:
		theatre.view = _view_for(SYNTHS[synth][2], show.on)
		_depth_want(SYNTHS[synth][2])
	elif depth_of != "": depth_of = "" if theatre.opened <= 0.0 else depth_of
	_desk_step(delta)
	ear.step(delta, music.level(), [music.box.bass, music.box.level] if desk.pc() else [])
	var cur: Exhibit = null
	if synth >= 0 and inside: cur = _synth(SYNTHS[synth][2])
	for i in SYNTHS.size():
		var e: Exhibit = synths.get(SYNTHS[i][2])
		if e != null and e != cur and not (inside and show.awake(i)) and not e.asleep: e.sleep()
	var have := false
	if cur != null:
		var id: String = SYNTHS[synth][2]
		if cur.asleep and not _music_awaited(id, delta):
			_synth_args(id, cur)
			cur.wake()
			th_readys[id] = 0.0
		cur.poll()
		if cur.lost:
			cur.lost = false
			if cur.taken > 0 and (not show.on or show_own()):   # (it has gone - "quit" in its own menu: the screen off, as on the way out)
				cur.sleep()
				put_down()
				return
		var mine: bool = (not walk or desk.synth) and not focus
		var buttons := int(pad[0]) & ~(1 << 7)
		var axes: Array = pad[1]
		if not mine:
			buttons = 0
			axes = _drift(id)
		if mine and id == "vlm2" and not desk.synth:   # (the keyboard's hold and freeze, beside the pad's triggers)
			var pull: Array = Vlm2Hands.axes(-1)
			axes = axes.duplicate()
			for i in 2: axes[4 + i] = maxi(int(axes[4 + i]), int(pull[i]))
		if not neon_all(): buttons &= ~(1 << JOY_BUTTON_X)   # (X: the strip, never the lightsynth's - but Neon's)
		if desk.synth:
			buttons = int(desk.synth_pad[0])
			axes = desk.synth_pad[1]
		elif desk_let_go:
			if int(pad[0]) == 0: desk_let_go = false
			buttons = 0
		if show.on and show_own():   # (its own controls: the mixer keeps its hands off)
			show.frozen = false
			_show_hands(pad, false)
		elif show.on:   # (the pad is the mixer's; the synth follows the music)
			_show_hands(pad, mine)
			buttons = 0
			axes = _drift(id)
		if int(th_press[1]) > 0:   # (one of its own buttons, pressed from the strip)
			th_press[1] -= 1
			if int(th_press[1]) >= 4: buttons |= int(th_press[0])
		told = [buttons, axes]
		if OLD.has(id): hands.send(cur)
		if depth_of == id:   # (every slice kept: none may be missed. The VLMs some 60 a second - room4.gd THE ZONE ON THE DECK)
			var every := maxi(1, roundi(main.museum_hz / 60.0)) if id != "neon" else 1
			if depth_n % every == 0:
				cur.send_tick(buttons, axes, true, main.museum_hz / every)
				cur.take(false)
			var into: Node3D = cloud if id == "neon" else stacks[id]
			if id == "neon": cloud.picture = cur.picture
			for st in cur.states: into.feed(st)
			cur.states.clear()
			have = cur.taken > 0 and cur.pic_w > 0 and into.fed > 8
		else:
			cur.send_tick(buttons, axes, true, main.museum_hz)
			cur.take(mine and not show.on)
			var fit := _ready_step(id, cur, delta)
			if cur.taken <= 0 and desk_hold > 0.0 and screen_lit > 0.0: have = true
			if cur.taken > 0 and cur.pic_w > 0: have = fit or theatre.opened > 0.0   # (its loading and its title: the screen stays shut)
	if cur != null and SYNTHS[synth][2] == "vlm2": vlm2_hands.step(main, cur, desk)
	else: vlm2_hands.was = -1
	var source: Object = cur
	if show.on and cur != null:
		for i in [show.next, show.old]:
			if i >= 0: _show_other(i, delta)
		show.step(delta, ear)
		cur = _synth(SYNTHS[synth][2])
		mix.step(delta, show, _synth(SYNTHS[show.old][2]) if show.old >= 0 else null, cur)
		source = mix
	_depth_step(delta, cur)
	if film.on() and inside:
		theatre.view = Theatre.SCREEN_VIEW
		var hers: bool = not walk and not focus
		if not film.step(delta, int(pad[0]), pad[1], hers): _film_over()
		have = film.ready_()
		source = film.exhibit
	theatre.plain = film.on()
	theatre.step(delta, on_screen() and inside, have, source)
	screen_lit = theatre.opened
	_air_step(delta, pad)


var _gpu_vps: Array = []
var _route: Array = []
var _route_inside := false
var _route_slow := 0
var _spin_t := 0.0
var _out_n := 0
var _flip_us := 0
var _flip_n := 0
var _set_was := {}
var _t_frame_was := 0
var _t_arc := 0
var _t_up := 0
var _t_frame := 0
var _dt := 0.0
var _gpu_sum: PackedFloat64Array = []

func _seq_save(n: int) -> void:
	await RenderingServer.frame_post_draw
	main.get_viewport().get_texture().get_image().save_png(_ud.path_join("seq/%04d.png" % n))
	print("seq %d: door %.2f hall door %.2f inside %s zone %d eye %s mask %x" % [n, door_k, hall_k, inside, main.zone, main.camera.global_position, main.camera.cull_mask])


func _tests() -> void:
	for n in arcade.cabs.size():   # (tests: arcadeN - at frame 60 the visitor at the working cabinet N (0 Akka Arrh, 1 I, Robot, 2 Polybius, 3 Plazma Pong, 4 Classic Defender), playing it)
		if main.tries.has("arcade%d" % n) and frames == 60:
			var c = arcade.cabs[n]
			main.player_pos = c.at + c.front() * 0.75 + Vector3(0, lv, 0)
			arcade.use(main.player_pos)
			print("arcade: playing %s at frame %d" % [c.title, frames])
		if main.tries.has("arcade%d" % n) and main.tries.has("arcfull") and frames == 500: arcade.next_view()   # (R3: full screen)
		if main.tries.has("arcade%d" % n) and main.tries.has("arcleave") and frames == 1000: arcade.step_back()   # (left: the films go on)
		if main.tries.has("arcade%d" % n) and frames % 600 == 0: print(arcade.state_text())
		if main.tries.has("arcade%d" % n) and frames in [600, 1200] and arcade.cabs[n].exhibit.taken > 0:   # (its own picture)
			arcade.cabs[n].exhibit.picture.get_image().save_png(main.userdata.path_join("arcade_%d.png" % frames))
	for n in arcade.cabs.size():   # (--x=arcfilmN: cabinet N's attract mode filmed - arcade.gd film_tick)
		if main.tries.has("arcfilm%d" % n) and frames >= 30: arcade.film_tick(n)
	# (tests: arclookN - the arcade looked at, from a place in the room's own metres (east of its west wall, south of its
	# north wall), a turn and a tilt: 0 from the doorway, 1 the north row, 2 Polybius's nook, 3 its stain, 4 the south
	# side, 5 back to the doorway, 6 the ceiling, 7 the Atari wall, 8 the hatch, 9 the sign from the corridor)
	var looks := [[0.5, 5.0, -PI / 2.0, -0.04], [4.2, 4.2, 0.2, -0.02], [8.45, 6.9, PI, -0.12], [8.75, 8.05, PI, -0.95], [2.2, 5.6, -PI * 0.72, -0.08],
			[8.6, 5.0, PI / 2.0, -0.03], [5.0, 5.4, 0.3, 0.75], [6.9, 5.0, -PI / 2.0, 0.2], [2.9, 7.0, PI * 0.82, -0.05], [-2.4, 3.2, -PI * 0.68, 0.12],
			[7.0, 3.0, 0.0, -0.05], [8.2, 3.2, -0.9, -0.05]]   # (10, 11: the north row's east half, face on and along it)
	for n in looks.size():
		if main.tries.has("arclook%d" % n) and frames >= 30 and frames < 4000:
			main.player_pos = Vector3(arcade.x0 + looks[n][0], lv, arcade.zs + looks[n][1])
			main.yaw = looks[n][2]
			main.pitch = looks[n][3]
	if main.tries.has("arcmap") and frames == 40:   # (tests: where the visitor may walk in the arcade - # may not; 4 cells a metre, north at the top)
		for j in 40:
			var line := ""
			for i in 40: line += "." if allowed(Vector3(arcade.x0 + (i + 0.5) * 0.25, lv, arcade.zs + (j + 0.5) * 0.25)) else "#"
			print("arcade map: ", line)
	if main.tries.has("arcbright"): arcade.dressing.bright = 4.0   # (tests: the room's lamps x4 - to see what is there)
	arcade.dressing.steady = main.tries.has("arcsteady")           # (tests: no flicker)
	# (tests: a game loaded at 400, paused at 2630, walked to one side, resumed at 3630 - frames at which holofire's A
	# is up: at 2600 it was down, and Moose Life's pauser, called for A, paused in the test alone - 2026-12-27)
	if main.tries.has("holopause"):
		if frames == 2630: _pause()
		if frames > 2630 and frames < 3000:
			main.player_pos += Vector3(0.006, 0, 0.004)
			main.yaw -= 0.0016
		if frames == 3630: _resume()
		if frames in [2500, 3100, 3500, 4000]:
			print("holodeck: frame %d  looking %s  at %s" % [frames, looking(), main.player_pos])
			if _vr() != null and _vr().exhibit.picture != null:   # (the game's own eye)
				_vr().exhibit.picture.get_image().save_png(main.userdata.path_join("holopause_%d.png" % frames))
	if main.tries.has("holoturn") and frames == 1600:   # (tests: a game loaded, the look turned - its head follows)
		main.yaw = 0.6
		main.pitch = 0.25
		print("holodeck: the look turned at frame %d" % frames)
	if main.tries.has("holoback") and frames == 200:   # (tests: in the holodeck, looking back at the door)
		main.player_pos = Vector3(cx + 2.5, lv, z1 - 7.0)
		main.yaw = main._yaw_to(main.player_pos, Vector3(cx, 0, z1))
	# (tests: corlookN - the corridor looked at, from a place across from its middle and north of the landing's door, a
	# turn and a tilt: 0 from the landing's door, 1 the video wall, 2 the arcade's doorway, 3 the antechamber and the
	# door, 4 back from the door, 5 the door from close, it open)
	var cor_looks := [[0.0, 0.2, 0.0, -0.03], [1.05, 5.6, 1.15, 0.0], [-0.95, 2.9, -0.62, -0.1], [0.0, 9.9, 0.0, 0.02], [0.3, 12.6, PI, -0.02], [0.4, 12.2, -0.1, 0.0]]
	for n in cor_looks.size():
		if main.tries.has("corlook%d" % n) and frames >= 30 and frames < 4000:
			main.player_pos = Vector3(cx + cor_looks[n][0], lv, z0 - cor_looks[n][1])
			main.yaw = cor_looks[n][2]
			main.pitch = cor_looks[n][3]
	# (tests: spin - from frame 300 turned on the spot, a turn in 3 s, for 9 s; its frames over 9.5 ms counted)
	if main.tries.has("spin") and frames > 300:
		if _spin_t < 9.0:
			_spin_t += _dt
			main.yaw = wrapf(main.yaw + _dt * TAU / 3.0, -PI, PI)
			if _dt > 0.0095:
				_route_slow += 1
				if _route_slow < 25: print("route: frame %d %.1f ms, yaw %.0f, arcade %s tower %s" % [frames, _dt * 1000.0, rad_to_deg(main.yaw), arcade.visible, sees_tower])
			if _spin_t >= 9.0: print("route: done at frame %d, %d frames over 9.5 ms of %d" % [frames, _route_slow, frames - 300])
	# (tests: route - from frame 300 walked at 3 m/s from the hall's middle through its front door into the holodeck,
	# round to the way out, down the corridor and onto the Tower's landing; every frame over 9.5 ms printed with
	# where it was, and how many there were)
	# (tests: arcwalk - in the corridor before the arcade's door at frame 60, walked in at 1.4 m/s from 400; every frame
	# over 9.5 ms printed with the time, and the step through the door)
	# (arcwalkfar: from the Tower's landing, Goat Up running, at 2400 down the corridor to the arcade's door first)
	if main.tries.has("arcwalkfar") and frames == 60:
		main.player_pos = Vector3(cx, lv, z0 + 1.6)
		main.yaw = 0.0
	if main.tries.has("arcwalkfar") and frames >= 2400 and main.player_pos.z > pz:
		main.player_pos = Vector3(cx, lv, maxf(pz, main.player_pos.z - 1.4 * minf(_dt, 0.05)))
		if main.player_pos.z <= pz:
			main.yaw = -PI / 2.0
			print("arcwalk: at the arcade's door at frame %d, %d ms" % [frames, Time.get_ticks_msec()])
		if _dt > 0.0095: print("arcwalk: frame %d %.1f ms at z %.1f (corridor), %d ms" % [frames, _dt * 1000.0, main.player_pos.z, Time.get_ticks_msec()])
	if main.tries.has("arcwalk") or (main.tries.has("arcwalkfar") and frames >= 2400 and main.player_pos.z <= pz):
		if frames == 60 and main.tries.has("arcwalk"):
			main.player_pos = Vector3(cx, lv, pz)
			main.yaw = -PI / 2.0
		if frames >= 400 and main.player_pos.z <= pz + 0.01 and main.player_pos.x < px0 + P_ROOM.x / 2.0:
			var was: float = main.player_pos.x
			main.player_pos = Vector3(main.player_pos.x + 1.4 * minf(_dt, 0.05), main.player_pos.y, main.player_pos.z)
			if was < px0 and main.player_pos.x >= px0: print("arcwalk: through the door at frame %d, %d ms" % [frames, Time.get_ticks_msec()])
		if frames >= 300 and _dt > 0.0095: print("arcwalk: frame %d %.1f ms at x %.1f (door %.1f), %d ms" % [frames, _dt * 1000.0, main.player_pos.x, px0, Time.get_ticks_msec()])
	if main.tries.has("route"):
		if frames == 60:
			main.player_pos = Vector3(0.0, 0.0, hall_at.z - 9.0)
			main.yaw = PI
		if frames == 300:
			_route = [Vector3(0, 0, hall_at.z + 0.6), Vector3(cx - 1.5, lv, z1 - 5.0), Vector3(cx, lv, z1 - 2.5), Vector3(cx, lv, z1 + 2.0),
				Vector3(cx, lv, za + 1.0), Vector3(cx, lv, z0 - 0.5), Vector3(cx, lv, z0 + 1.6)]
		if frames > 300 and not _route.is_empty():
			var was_inside := _route_inside
			_route_inside = inside
			if inside and not was_inside and _route.size() == 7: _route.pop_front()   # (through the hall's door)
			var to: Vector3 = _route[0]
			var d := Vector3(to.x - main.player_pos.x, 0, to.z - main.player_pos.z)
			if d.length() < 0.2:
				_route.pop_front()
				print("route: reached %s at frame %d" % [to, frames])
				if _route.is_empty(): print("route: done at frame %d, %d frames over 9.5 ms of %d" % [frames, _route_slow, frames - 300])
			else:
				main.yaw = lerp_angle(main.yaw, atan2(-d.x, -d.z), 0.12)
				var step: Vector3 = main.player_pos + d.normalized() * 3.0 * minf(_dt, 0.05)
				main.player_pos = Vector3(step.x, main.player_pos.y, step.z)
			if _dt > 0.0095:
				_route_slow += 1
				if _route_slow < 60: print("route: frame %d %.1f ms at %.1f %.1f %.1f (leg %d)" % [frames, _dt * 1000.0, main.player_pos.x, main.player_pos.y, main.player_pos.z, 7 - _route.size()])
	# (tests, for timing: novsync - frames as fast as they come; nodress / noarc / no7 / no6 - the corridor's set, the
	# arcade, the Tower, the void not drawn; noport - no portal's second camera; holofar - at the play spot)
	# gpums: the GPU's and CPU's time for each view drawn (the visitor's, and every second camera's), averaged over
	# frames 700 .. 1400 and printed
	# (tests: route,frameparts - round the step out of the holodeck, each frame's parts: the scripts' time, each
	# view's CPU and GPU time, what was switched)
	if main.tries.has("frameparts"):
		# (what changed since the last frame: the environment's, the camera's and the window's own settings)
		var now_set := {}
		for o in [main.env, main.camera, main.get_viewport(), main.camera.attributes]:
			if o == null: continue
			for pr in (o as Object).get_property_list():
				if int(pr.usage) & PROPERTY_USAGE_STORAGE == 0: continue
				var v = (o as Object).get(pr.name)
				if v is float or v is int or v is bool or v is Color or v is Object or v == null: now_set[str(o.get_class()) + "." + str(pr.name)] = v
		if frames > 1000 and _out_n in range(0, 5):
			for k in now_set:
				if _set_was.has(k) and not (_set_was[k] is Object) and str(_set_was[k]) != str(now_set[k]): print("changed: frame %d out_n %d  %s: %s -> %s" % [frames, _out_n, k, str(_set_was[k]), str(now_set[k])])
				if _set_was.has(k) and _set_was[k] is Object and _set_was[k] != now_set[k]: print("changed: frame %d out_n %d  %s (another object)" % [frames, _out_n, k])
		_set_was = now_set
		_t_frame_was = _t_frame
		if frames == 600:
			_gpu_vps = [main.get_viewport()]
			for v in main.find_children("*", "SubViewport", true, false): _gpu_vps.append(v)
			for v in _gpu_vps: RenderingServer.viewport_set_measure_render_time((v as Viewport).get_viewport_rid(), true)
		if frames > 1000 and _out_n in range(1, 7):
			var t := "parts: frame %d dt %.1f | out_n %d | since last tests %.1f ms | arcade %s (%.2f ms to switch) tower %s (%.2f ms) |" % [frames, _dt * 1000.0, _out_n, (Time.get_ticks_usec() - _t_frame) / 1000.0, arcade.visible, _t_arc / 1000.0, sees_tower, room7.t_visible / 1000.0]
			for n in _gpu_vps.size():
				var v: Viewport = _gpu_vps[n]
				if n > 0 and (v as SubViewport).render_target_update_mode == SubViewport.UPDATE_DISABLED: continue
				t += " %s cpu %.2f gpu %.2f" % ["MAIN" if n == 0 else str(v.name).right(4), RenderingServer.viewport_get_measured_render_time_cpu(v.get_viewport_rid()), RenderingServer.viewport_get_measured_render_time_gpu(v.get_viewport_rid())]
			print(t)
		_t_frame = Time.get_ticks_usec()
	if main.tries.has("gpums"):
		if frames == 600:
			_gpu_vps = [main.get_viewport()]
			for v in main.find_children("*", "SubViewport", true, false): _gpu_vps.append(v)
			for v in _gpu_vps: RenderingServer.viewport_set_measure_render_time((v as Viewport).get_viewport_rid(), true)
			_gpu_sum.resize(_gpu_vps.size() * 2)
			_gpu_sum.fill(0.0)
		if frames > 700 and frames <= 1400:
			for n in _gpu_vps.size():
				var v: Viewport = _gpu_vps[n]
				var on: bool = n == 0 or (v as SubViewport).render_target_update_mode != SubViewport.UPDATE_DISABLED
				if not on: continue
				_gpu_sum[n * 2] += RenderingServer.viewport_get_measured_render_time_gpu(v.get_viewport_rid())
				_gpu_sum[n * 2 + 1] += RenderingServer.viewport_get_measured_render_time_cpu(v.get_viewport_rid())
		if frames == 1400:
			var total := 0.0
			var parts: Array = []
			for n in _gpu_vps.size():
				var g: float = _gpu_sum[n * 2] / 700.0
				total += g
				if g > 0.05:
					var v: Viewport = _gpu_vps[n]
					parts.append("%s %dx%d %.2f (cpu %.2f)" % ["MAIN" if n == 0 else str(v.get_parent().name) + "/" + str(v.name), v.size.x if n > 0 else v.get_visible_rect().size.x, v.size.y if n > 0 else v.get_visible_rect().size.y, g, _gpu_sum[n * 2 + 1] / 700.0])
			print("gpums: total %.2f ms | %s" % [total, " | ".join(parts)])
	if main.tries.has("holofar") and frames == 60: main.player_pos = play_at
	if main.tries.has("nofilm") and frames == 20 and dressing.film != null:
		dressing.film.stop()
		dressing.film = null
	if main.tries.has("nolive") and frames == 20: dressing.wash.clear()
	if main.tries.has("noarc"): arcade.visible = false
	if main.tries.has("no7"): main.room7.visible = false
	if main.tries.has("no6"): main.room6.visible = false
	# (tests: fwd_A_B - walked forward 2 m/s from frame A to B; halldoor - in the hall before its front door;
	# holohall - in the holodeck before the door to the hall; holoexit - in the holodeck before the way out)
	if main.tries.has("halldoor") and frames == 60:
		main.player_pos = Vector3(hall_at.x + 0.2, 0, hall_at.z - 3.0)
		main.yaw = PI
		main.pitch = 0.0
	if main.tries.has("holohall") and frames == 60:
		main.player_pos = Vector3(holo_at.x + 0.2, lv, holo_at.z - 3.0)
		main.yaw = PI
		main.pitch = 0.0
	if main.tries.has("holoexit") and frames == 60:
		main.player_pos = Vector3(cx + 0.2, lv, z1 - 3.0)
		main.yaw = PI
		main.pitch = 0.0
	for t in main.tries:
		if str(t).begins_with("fwd_"):
			var v := str(t).split("_")
			if frames >= int(v[1]) and frames <= int(v[2]):
				var to: Vector3 = main.player_pos + Vector3(-sin(main.yaw), 0, -cos(main.yaw)) * 2.0 / 120.0
				if main._allowed(to): main.player_pos = to
	# (tests: seq_A_B_N - the picture saved every N frames from A to B: userdata\seq\NNNN.png)
	for t in main.tries:
		if str(t).begins_with("seq_"):
			var v := str(t).split("_")
			if frames >= int(v[1]) and frames <= int(v[2]) and (frames - int(v[1])) % int(v[3]) == 0:
				DirAccess.make_dir_recursive_absolute(_ud.path_join("seq"))
				_seq_save.call_deferred(frames)
	# (tests: corat_X_Z_YAW_PITCH - stood X east of the middle line and Z north of the landing's door, turned YAW and
	# tilted PITCH degrees; m for minus: corat_m0.9_5.5_m90_m10)
	for t in main.tries:
		if str(t).begins_with("corat_") and frames >= 30:
			var v := str(t).replace("m", "-").split("_")
			main.player_pos = Vector3(cx + float(v[1]), lv, z0 - float(v[2]))
			main.yaw = deg_to_rad(float(v[3]))
			main.pitch = deg_to_rad(float(v[4]))
	if main.tries.has("doorlook") and frames == 200:   # (tests: in the corridor before the door, it open)
		main.player_pos = Vector3(cx - 0.5, lv, z1 + 2.6)
		main.yaw = 0.0
	# (tests: holopanelN - the panel focused at 200 on its section N, from the door's side; holopanelback: from the
	# play spot's side; holodown: the cursor stepped down every 40 frames from 260; holosynthN - lightsynth N on the
	# great screen at 300; holowalk - a click of the left stick at 1500, then walked back and turned to the panel;
	# holoquit - two clicks at 1700 and 1710; holomusic - the first album's second track at 300)
	for n in 4:
		if main.tries.has("holopanel%d" % n) and frames == 200:
			_focus(-1.0 if main.tries.has("holopanelback") else 1.0)
			panel.tab = n
			panel.redraw()
	if main.tries.has("holodown") and focus and frames >= 260 and frames % 40 == 0: panel._move(HoloPanel.DOWN)
	for n in SYNTHS.size():
		if main.tries.has("holosynth%d" % n) and frames == 300:
			_load_synth(n)
			print("holodeck: lightsynth %d at frame %d (%s)" % [synth, frames, note])
		if main.tries.has("holosynth%d" % n) and frames > 300 and frames % 300 == 0 and synth >= 0:
			var e := _synth(SYNTHS[synth][2])
			print("holodeck: frame %d  %s  %s, %d pictures %d x %d  screen %.2f at %s, %s" % [frames, SYNTHS[synth][0], "linked" if e.connected else "starting", e.taken, e.pic_w, e.pic_h, screen_lit, str(theatre.screen.global_position), str(theatre.pic)])
			if e.picture_image != null and not main.tries.has("thclean"): e.picture_image.save_png(str(main.userdata).path_join("synth_%d.png" % frames))
	if main.tries.has("holowalk"):
		if frames == 1500: _l3()
		if frames > 1500 and frames < 1700 and walking():
			main.player_pos = play_at.lerp(Vector3(panel_at.x - 0.3, lv, panel_at.z - 2.3), minf(1.0, (frames - 1500) / 150.0))
			main.yaw = lerp_angle(0.0, PI * 0.93, minf(1.0, (frames - 1500) / 150.0))
		if frames in [1499, 1720]: print("holodeck: frame %d  running %s  walking %s  looking %s  at the panel %.0f" % [frames, running(), walking(), looking(), at_panel])
	# (tests: thstrip - the strip up at 900; thcell_N - on its cell N; thcard_N - the panel's tab N from it at 950;
	# thstep_<id> - that cell stepped up every 120 frames from 1000; thwalk - the visitor walking (L3 at 850); thend_F - ended at F)
	if main.tries.has("thwalk") and frames == 850: _l3()
	if main.tries.has("thstrip") and frames == 900: desk.synth_begin()
	if main.tries.has("thhush") and frames == 1000 and desk_ear != "pc":   # (thhush: the VLM told of a silent file - its picture dies, the music plays on)
		var still := AudioStreamWAV.new()
		still.format = AudioStreamWAV.FORMAT_16_BITS
		still.mix_rate = 44100
		still.stereo = true
		var none := PackedByteArray()
		none.resize(44100 * 4 * 20)
		still.data = none
		var quiet := ProjectSettings.globalize_path(desk_ear_dir().path_join("hush.wav"))
		still.save_to_wav(quiet)
		if _tell_track(quiet): _awake(SYNTHS[synth][2]).command(7)
	# (tests: thview_N - that view; thshow_S - the Lightshow at 700, a change every S seconds; thway_N - every change that way
	# (theatre_show.gd Way); thfx_X_Y_LT_RT - the mixer's sticks held there, in hundredths)
	if show.on and main.tries.has("thlog") and frames % 120 == 0:
		print("theatre show: frame %d  air %d next %d old %d way %s %.1f  beats %d moment %d low %.1f level %.2f silent %.0f readys %s" % [frames, show.air, show.next, show.old, TheatreShow.WAY_NAMES[show.way], show.way_t, ear.beats, ear.moment, ear._low, ear._long, ear.silent_for, str(th_readys)])
	for t in main.tries:
		var th := str(t)
		if th.begins_with("thseat_") and frames == 200: theatre.seat = int(th.substr(7))
		if th.begins_with("thsize_") and frames == 200: theatre.size = int(th.substr(7))
		if th.begins_with("thhaze_") and frames == 200: theatre.haze = int(th.substr(7))
		if th.begins_with("thsparks_") and frames == 200: theatre.sparks.level = int(th.substr(9))
		if th.begins_with("thfloor_") and frames == 200: theatre.floor_look = int(th.substr(8))
		if th == "thdrop" and frames % 300 == 0: theatre.drop()
		if th.begins_with("thfly_") and frames == 1000:   # (thfly_X_Y_Z_YAW_PITCH: metres from the play spot, degrees)
			var v := th.substr(6).split("_")
			walk = true
			_take_off(play_at + Vector3(float(v[0]), float(v[1]), float(v[2])))
			main.yaw = deg_to_rad(float(v[3]))
			main.pitch = deg_to_rad(float(v[4]))
			main._begin_move(0.5)
		if th.begins_with("thview_") and frames == 200: th_view = int(th.substr(7))
		if th.begins_with("thway_"): show.forced = int(th.substr(6))
		if th.begins_with("thgo_") and frames == int(th.substr(5)) and show.on and show.next >= 0:   # (thgo_F: changed at F, the way thway says)
			show._wipe_in(TheatreShow.IRIS, 3.0, "a test")
		if th.begins_with("thshow_") and frames == 700:
			_show_begin()
			show.seconds = int(th.substr(7))
		if th.begins_with("thfx_") and show.on:
			var v := th.substr(5).split("_")
			show._hands = [int(v[0]) / 100.0, int(v[1]) / 100.0, int(v[3]) / 100.0, int(v[2]) / 100.0]
		if th.begins_with("thcell_") and frames == 901: strip.at = int(th.substr(7))
		if th.begins_with("thcard_") and frames == 950: strip.open_card(int(th.substr(7)))
		if th.begins_with("thstep_") and frames >= 1000 and frames % 120 == 0:
			_strip_step(th.substr(7).trim_prefix("dn_"), -1 if th.contains("_dn_") else 1)
			print("theatre: frame %d  %s" % [frames, str(_strip_cells().map(func(c): return "%s=%s" % [c.id, c.value]))])
		if th.begins_with("thend_") and frames == int(th.substr(6)): put_down()
	# (tests: holostroll - L3 at 1500, then 12 m to the right and 15 m on, still facing the great screen, by 2100)
	if main.tries.has("holostroll"):
		if frames == 1500: _l3()
		if frames > 1500 and frames <= 2100 and walking():
			var k := (frames - 1500) / 600.0
			main.player_pos = play_at + Vector3(12.0 * k, 0, -15.0 * k)
			var to: Vector3 = theatre.screen.global_position - (main.player_pos + Vector3(0, main.EYE, 0))
			main.yaw = atan2(-to.x, -to.z)
			main.pitch = 0.0
		if frames in [1499, 1600, 1800, 2100]: print("holodeck: stroll frame %d  walking %s  synth %d  screen %.2f visible %s" % [frames, walking(), synth, screen_lit, theatre.screen.visible])
	for n in 4:   # (tests: holosynthA,holodeskN - its panel at 700, on tab N; a cell picked at 1000; holodeskmusic: a track at 1100, the end of it at 1500)
		if main.tries.has("holodesk%d" % n):
			if frames == 700:
				print("holodesk: can %s" % desk.synth_can(main.player_pos))
				desk.synth_begin()
				strip.open_card(n)
			if frames == 1000 and n < 3: desk.pick(n, 37)
			if frames == 1100 and main.tries.has("holodeskmusic"): desk.music_pick("polybius", 3)
			if frames == 1500 and main.tries.has("holodeskmusic"): desk.look.album = ""
			if frames >= 690 and frames % 100 == 0:
				print("holodesk: frame %d  %s  now %s  counts %d %d  screen %.2f  hears %s  music %s %.2f  prompt '%s'" % [frames, SYNTHS[synth][0] if synth >= 0 else "-", str([_desk_now(0), _desk_now(1), _desk_now(2)]), desk.vlm2_count, desk.neon_count, screen_lit, desk_ear.get_file(), str(desk.music_title()), music.level(), prompt.replace("\n", " / ")])
	if main.tries.has("holoquit") and frames in [1700, 1710]: _l3()
	if main.tries.has("holoquit") and frames == 1760: print("holodeck: frame 1760  running %s  loaded %d" % [running(), loaded])
	if main.tries.has("holomusic") and frames == 300 and music.box.listed and not music.box.albums.is_empty():
		desk.music_pick(str(music.box.albums[0].id), 1)
	for t in main.tries:
		var s := str(t)
		if s.begins_with("holo") and s.length() == 5 and frames == 400:
			_load(int(s.substr(4)))
			print("holodeck: loaded %d at frame %d (%s)" % [loaded, frames, prompt])
		if s.begins_with("holo") and s.length() == 5 and frames > 400 and frames % 600 == 0:
			print("holodeck: frame %d  %s   %s   Rescue %d pictures" % [frames, gridrunner.state_text(), _round_text(), rescue.taken])


func close() -> void:
	if film.on(): _film_end()   # (where it was left)
	film.close()
	arcade.close()
	gridrunner.close()
	desk.close()
	for e in synths.values():
		if e != null: e.close()
	for g in round.values(): g.close()
	rescue.close()


func state_text() -> String:
	return "room 8: door %.2f  %s  loaded %s   %s   Rescue %s" % [door_k, "INSIDE" if inside else "outside",
		("-" if loaded < 0 else GAMES[loaded][0]) + ("  synth %s" % SYNTHS[synth][0] if synth >= 0 else "") + ("  PANEL" if focus else "") + ("  walking" if walking() else ""), gridrunner.state_text() + "   " + _round_text(), "off" if rescue.asleep else "%d pictures" % rescue.taken] + "\n" + arcade.state_text()


func _round_text() -> String:
	var t := PackedStringArray()
	for g in round.values(): t.append(g.state_text())
	return "   ".join(t)
