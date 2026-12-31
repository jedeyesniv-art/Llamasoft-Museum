# THE VOID (owner 2026-12-18, the back half rebuilt: "condense into two stronger sections"; it was a 30 m catwalk
# from the Gridrunner++ room to Space Giraffe's room, owner 2026-12-16): the VLM2 tunnel (room5.gd) opens onto a
# black void where Neon throbs all round, and the games of 2002 - 2014 stand in it on islands joined by railed
# catwalks (no falling):
#   THE LANDING        the handhelds, each hanging in a column of light (void_set.gd; a table till 2026-12-19) - the Pocket PC (Deflex, Hover Bovver 2, Gridrunner++: pocketpc.gd), the
#                      iPad (the Minotaur Project's nine: ipad_carry.gd), the Vita (TxK: vita.gd) - each picked up
#                      there and carried from then on.
#   THE LIVING ROOM    south down a catwalk: Space Giraffe's room without its walls - the Xbox 360 under a 16:9 TV, the
#                      armchair, a cushion nearer the screen - Neon its wallpaper, as it was the 360's.
#   THE TOWER          east from the living room down a second catwalk: its door (room7.gd).
# THE TWO GAMES ON THE ONE SCREEN (owner 2026-12-18: "move GRR to the same screen as SG - when the screen starts it can
# have two icons on them, we could use the windows icons for SG and GRR. When we play the screen, left or right could
# highlight an icon to play it. In play, L3 will move focus away from the game. After 10 seconds leaving the game
# running, quit back to the icons to choose a game. A double tap of L3 could quit the game right away"): the TV shows
# both games' Windows icons (the launcher's, art/panels/icons) over Space Giraffe's film, dimmed. A in the living room
# takes the screen: left / right pick, A starts the one picked (a Steam game: a few seconds), and it is played once
# its pictures come; B or L3 gives the screen back. Played, L3 steps back - the game left running LEAVE_KEEP s (A in
# the room: back in it), then closed and the icons back; L3 twice within DOUBLE_TAP s: closed at once. Leaving the
# living room closes it too.
# Space Giraffe: the Steam game (app 27800) and our helper's museum mode (src/tempest/sg/d3d9_proxy.cpp, SG_MUSEUM).
# Gridrunner Revolution: the Steam game (app 27810) and the Gridrunner Collection's helper in its museum mode
# (src/gridrunner/grrev/d3d9_proxy.cpp, GRREV_MUSEUM). A scripted run (--quit-after) starts them only with --x=sg /
# --x=grr (a Steam game on the owner's screen: ask first). Played, Neon spills out of the screen all round - the
# game's colours of the moment; L3 and it's sucked back into the TV (GROW seconds). THE SCREEN OVER NEON (owner
# 2026-12-18: "when ... changing camera angles, Neon can display over the screen"): played, the TV's picture is drawn
# last of all, no depth test, never see-through (TV_SHADER's over copy).
#
# One Neon (neon.exe --neon_cloud, neon_cloud.gd): the void's (dark, throbbing) and the played one (round the
# visitor's eye) are the same program, moved. Neon listens to the PC: played, it hears Space Giraffe.
# WHAT IS DRAWN: east of the tunnel's door the visitor's camera draws render layer 11 alone (CAT_LAYER: the void, the
# far shore, the Tower - everything out here is on it), so nothing else of the museum shows in the dark; the way back
# into the tunnel is a portal in its door (a second camera, room5.gd's layer), drawn only from near it.
# A HANDHELD IN THE HANDS OUT HERE (owner 2026-12-17: "TouchHLE, Neon and SG in the same space is too heavy";
# 2026-12-18: "we need to ensure we can run our handhelds in this environment"): THE CHEAP VOID - Neon ticked one
# frame in four and only its newest HAND_SHOWN frames drawn, none behind; Space Giraffe held (its film on the TV
# stops too); room7.gd's wall film paused. All back at once when the handheld goes away.
# THE VOID'S MUSIC (owner 2026-12-17): TxK's menu theme (the TxK PC beta's TAM.ogg), a little reverb; Neon hears the
# PC, so it moves to it. Quiet while anything is played here (its own sound).
# The scenery (the columns, the flat's floor, wall and clutter, the fragments far out): void_set.gd.
# Tests: --x=warp15 (the landing), warp16 (the living room), warp20 (its armchair), voidlookN, voidwalk, neonpad, neonfront,
# nomusic, noneon, sofa, sg, sgplay, grr, grrplay, grrgo, grrlevelN, grrpics, tvmenu, neonplay, allard.
extends Node3D
const Starter := preload("res://starter.gd")   # (the museum's programs started by it)
const Paths := preload("res://paths.gd")
const SteamGames := preload("res://steam_games.gd")

const Exhibit := preload("res://exhibit.gd")
const Geom := preload("res://geom.gd")
const NeonCloud := preload("res://neon_cloud.gd")
const NeonHalf := preload("res://neon_half.gd")
const SynthDesk := preload("res://synth_desk.gd")
const VoidSet := preload("res://void_set.gd")
# THE VOID'S DESK (owner 2026-12-19: "The Neon Void should get this panel style to edit Neon but remove VLM1 and 2
# there, only Neon, and then the music options"; synth_desk.gd, X out in the void): NEON - its presets as a grid
# (Neon's own: 16 slots a bank), a change by the clock - and MUSIC. neon_preset: -1 as Neon has it; neon_auto:
# seconds between presets at random (0: Neon as it is). While the panel is up Neon is the visitor's (its own
# colours, the left stick; the card hidden: the whole pad but X, B and the right stick).
const DEFAULT_LOOK := {"neon_preset": -1, "neon_auto": 0, "music": 0, "album": "", "track": 0}
const Look := preload("res://look.gd")
const Ui := preload("res://ui.gd")

const LAYER := 16                     # render layer 5, as a mask (room5.gd's)
const ROOM_LAYER := 512               # render layer 10: the back half's own (the lamps' reach)
const CAT_LAYER := 1024               # render layer 11: all that is drawn out here (WHAT IS DRAWN)
const CLOUD_LAYER := 2048             # Neon (render layer 12)
const VIS := ROOM_LAYER | CAT_LAYER   # what everything here is drawn on
# ALL ROUND (owner 2026-12-17: "can this be 360?"): the void's Neon drawn again turned about its eye (neon_cloud.gd
# turns) - behind only (owner, later that day: four was overkill - "just have front and back")
const VOID_TURNS: Array[float] = [PI]   # (before and behind: two. All round - 2026-12-19, for the bridge east - was "too expensive": owner)
const NEON := 7                       # main.gd's Zone value: the void
const TUBE := 4                       # (room5.gd's tunnel: its door looks out over the void)
const REV := 8                        # (room7.gd's part: the far shore, the Tower)
const WALL := 0.2
const DOOR := Vector2(1.4, 2.2)
const SIDE_DOOR := 3.4                # the catwalk east to the far shore: this far in from the living room's north edge
const SHORE_GAP := 38.0               # ... and this long (to the Tower's door; owner 2026-12-19: "a longer walk to the
                                      # Goatup drum would give us longer to load GU in when we approach on its bridge" - it was 10)
const CAT_L := 22.0                   # the catwalk from the landing to the living room: long, wide, its rails' height
const CAT_W := 2.0
const RAIL_H := 1.05
const ROOM := Vector3(7.6, 3.0, 10.6) # the living room's island: across (x), (its Neon-free height), along (z)
# THE LIVING ROOM IS TURNED (owner 2026-12-19: "a fragment of a reality floating here in the void", "not totally square
# on the grid"): everything of it is built square, as if ROOM_YAW were 0, under room_node - which turns it about
# room_pivot (where the catwalk from the landing arrives). Its places in this script (tv_at, _spot_z, cx, c1, s1) are
# the room's own; room_world / room_local go between them and the museum's.
const ROOM_YAW := 0.14
const TV := Vector2(1.5625, 0.87890625)   # 16:9 (~71"; owner 2026-12-16: 25% bigger, and 2026-12-17 25% again)
const TV_Y := 1.05                    # the glass's middle
# where one plays from: [its name, metres back from the glass, the eye's height] (owner 2026-12-16: the sofa 30%
# closer - 3.6 m to 2.5 - and between it and the screen, where the cushion is). The sofa's is where one sits.
const SPOTS := [["the back of the room", 7.2, 1.7], ["the sofa", 2.52, 1.15], ["the cushion", 1.3, 0.9]]
# While played, R3 (Tab) goes round the views (owner 2026-12-16): the spots, then up close - the screen with a rim of
# Neon (10% of the view's width each side), then the screen alone (Neon off: its program asleep, to save power).
const CLOSE_RIM := 0.1
const VIEWS := 5                      # SPOTS' 3, the rim, the screen alone
const GROW := 2.5                     # seconds: Neon out of the screen, and back into it
const VOID_SEAT := 30.0               # metres: the void's Neon from its eye (the catwalk's middle)
const PLAY_SEAT := 14.0               # ... the played one's, from the visitor's eye
const VOID_BRIGHT := 0.55
const NEON_PLAY_SHOWN := 4            # the cloud's frames drawn while Space Giraffe is played (else 8)
# THE DECK'S CLOUD (2026-12-21, its log: 50 - 56 fps out here, the museum's thread full and the GPU 12 - 15.5 ms):
# Neon every other frame (30 of its pictures a second), fewer of the kept frames drawn before and behind
# (--x=fullcloud: as on a PC).
const DECK_SHOWN := 5
const DECK_BEHIND := 2
const DECK_BUDGET := 20.0              # screens the kept frames may cover in all (neon_cloud.gd THE BUDGET; --x=nobudget)
const PC_BUDGET := 60.0
const FILM_NEAR := 16.0               # (the Deck: the TV's film plays within this of the glass)
const HAND_SHOWN := 3                 # ... and with a handheld in the hands (THE CHEAP VOID)
const HAND_EVERY := 4                 # ... Neon ticked one frame in this many
const PLAY_BRIGHT := 0.3              # (over the walls every layer adds: 1.0 blew out to magenta and white)
const SG_APP := "27800"
const GRR_APP := "27810"
# THE TWO GAMES ON THE ONE SCREEN: [its name, what and when, its icon]
const GAMES := [["SPACE GIRAFFE", "Xbox 360, 2007", "art/panels/icons/sg.png"],
		["GRIDRUNNER REVOLUTION", "PC, 2009", "art/panels/icons/grrev.png"]]
const LEAVE_KEEP := 10.0              # a game left running (L3): closed after this long
const DOUBLE_TAP := 0.5               # L3 again within this: closed at once
const MENU_SIZE := Vector2i(1280, 720)
const TV_SHADER := """shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;
uniform sampler2D pic : source_color, filter_linear;
uniform vec3 col = vec3(1.0);
void fragment() {
	ALBEDO = texture(pic, UV).rgb * col;
}
"""
# The armchair (round SPOTS[1]: the eye over its seat) and the side table at its right arm (-x: the right, facing
# the TV). (owner 2026-12-17: "the new sofa model is to replace the current sofa ... I like the single seater in the
# room. Make it 30% bigger": these its size; the block-out sofa only if it is missing)
const SOFA_HALF := 0.6                # the armchair's half width (CHAIR_W / 2)
const SOFA_BACK := 0.55               # its back's back: this far behind the eye (z)
const SOFA_FRONT := 0.72              # its seat's front: this far before the eye
const TABLE_X := 0.95                 # the side table's middle: this far right of the room's middle (by the chair's arm)
const TABLE_R := 0.25
const TABLE_TOP := 0.565
# THE HANDHELDS' TABLE on the landing: straight ahead out of the tunnel, along z; the three lie on it left to right
# as they came - the Pocket PC (2002), the iPad (2011), the Vita (2014).
# THE HANDHELDS' COLUMNS (owner 2026-12-19: "on a table looks uninteresting ... we need to make an event of it ...
# suspended midair in a column of a soft, subtle coloured glow with a tasteful information panel next, giving context
# on the device and the games for it"; void_set.gd draws them): each one's place on the landing (x, z from its
# middle), how high it hangs, how far it leans back from upright.
const HAND_AT := [Vector2(0.4, -3.9), Vector2(2.6, 0.0), Vector2(0.4, 3.9)]
const HAND_Y := 1.36
const HAND_LEAN := 0.2
const HAND_FACE := Vector2(-5.0, 0.0)  # they face this point of the landing (the way in)
# On the table each is shown HAND_SCALE times its size (owner 2026-12-18: "the models for our handhelds are tiny, let's
# make them bigger on the table"); in the hands, their own size again.
const HAND_SCALE := 3.2
const HOME_COLOUR := Color(0.55, 0.7, 1.0)   # (iOS's blue: the home screen's light)
const BACK_NEAR := 14.0               # the way back's portal is drawn only within this of the tunnel's door (else its glow)
const SG_FILM := "Museum/loops/space_giraffe.ogv"
const SG_FILM_FRAMES := 900           # (--x=sgfilm: this many of Space Giraffe's pictures, every 2nd: 30 s at 30 a second)
const MUSIC := "Tempest/TxK VR Demo/Assets/sounds/tracks/cleaned/TAM.ogg"   # TxK's menu theme
const MUSIC_DB := -10.0
const MUSIC_REVERB := 0.12            # (the reverb's wet level: a tiny bit)
# THE FLASH (owner 2026-12-16): Space Giraffe flashes a picture of J Allard (Xbox) in its first level; walking into
# its room does too. Read from the player's own game (chunk.chunk: a count, then name / data offsets, packed / plain
# sizes, zlib) when the museum starts - never saved anywhere.
const FLASH_PICTURE := "Media/literals/default/lit_13.jpg"
const FLASH_SECONDS := 0.07
const FLASH_AGAIN := 30.0             # (not again for this long)
# The landing's boards (owner 2026-12-16: "a section about the Pocket PC and Llamasoft's struggles in this period";
# they were in the Gridrunner++ room). The words: from the collection's own notes (catalogue.cpp, NOTES.md) - to be
# the owner's.
var main: Node
var room5: Node
var root := ""
var ez := 0.0                         # the landing's middle (z; room5.gd's line)
var cx := 0.0                         # the landing's middle (x) - the catwalk's and the living room's too
var c0 := 0.0                         # the catwalk's start (z: the landing's south edge)
var c1 := 0.0                         # its end: the living room's north edge
var s1 := 0.0                         # the living room's south edge (the TV's)
var side_z := 0.0                     # the catwalk east: its middle (z)
var east_x := 0.0                     # ... its start (the living room's east edge),
var shore_x := 0.0                    # ... its end: the far shore (room7.gd's hall starts here)
var door_x := 0.0                     # the tunnel's door's outside (x): east of it is out here
var tv_at := Vector3.ZERO
var tv_mat: ShaderMaterial
var tv_glass: MeshInstance3D
var tv_plain: Shader                  # (TV_SHADER; and its copy drawn over everything while played: THE SCREEN OVER NEON)
var tv_over: Shader
var bezel_front: MeshInstance3D       # the bezel's face over Neon while played (_tv_on_top)
var sg: Exhibit
var sg_ok := false
var bought := [true, true]          # Space Giraffe, Revolution: on this PC (have.gd) - not: out of order, A their Steam page
var closed: Node3D                  # neither: the TV roped off (out_of_order.gd)
var sg_missing := ""
var sg_allowed := true
var grr: Exhibit
var grr_ok := false
var grr_missing := ""
var grr_allowed := true
var game := -1                        # the game on the screen (0 Space Giraffe, 1 Revolution; -1: the icons)
var pick := 0                         # the icons' pick
var menu := false                     # the screen taken (A): the icons' pick is the pad's - and stays so while played
var menu_let_go := false              # (the A that took it: not a pick till the buttons are let go)
var menu_was := 0                     # (last frame's buttons and stick: presses)
var play_wait := false                # a game started from the screen: played once its pictures come
var left_at := -1.0                   # a game left running (L3): when (closed LEAVE_KEEP s later)
var l3_at := -10.0                    # (the L3 that left it: a second soon after closes it)
var auto_tried := false               # (tests: --x=sg / grr started it once)
var menu_vp: SubViewport              # the icons' picture
var menu_film: TextureRect
var menu_rings: Array[Panel] = []
var menu_notes: Array[Label] = []
var menu_hint: Label
var grr_played_at := -1               # (tests: grrgo's presses count from it)
var neon: Exhibit
var neon_ok := false
var cloud: NeonCloud
var half: NeonHalf                    # ... drawn at half the size, laid over the picture (neon_half.gd)
var pivot: Node3D                     # the cloud's: at the TV when played (it grows out of it, and back)
var placed_play := false
var played := false
var spot := 0
var neon_n := 0
var stand_at := Vector3.ZERO
var stand_yaw := 0.0
var grow := 0.0                       # 0: Neon in the screen; 1: all round
var void_k := 0.0                     # the void's dark Neon shown, 0..1
var t := 0.0
var tint_target := Color(1, 1, 1)
var tint_next := 0.0
var prompt := ""
var about := ""      # the tile whose text {Y} shows here (main.gd; "": none)
var frames := 0
var fade := 0.0
var sg_tried := false
var flash: TextureRect = null
var flash_until := -1.0
var flash_next := 0.0
var was_in_room := false
var last_p := Vector3.ZERO
var back_vp: SubViewport              # the way back: the tunnel through its door, from out here
var back_cam: Camera3D
var back_quad: MeshInstance3D
var back_mat: ShaderMaterial
var back_k := 0.0                     # the portal's picture, 0 (its glow alone) .. 1
var cam_mode := -1                    # the visitor's camera: 0 as main made it, 2 out here (CAT_LAYER alone)
var full_mask := -1                   # its layers as main made them
# NEON'S OWN CONTROLS (owner 2026-12-17: "on the catwalk ... with X the ability to use Neon's own controls, returning
# to our pad with L3"): the whole pad Neon's but L3; the view held where it was; Neon in its own colours.
var desk: Node                      # synth_desk.gd: the panel, the look, the music
var neon_told := false              # (the saved preset given to this run of Neon)
var neon_next := 0.0                # (the clock's next change, seconds of t)
var neon_pad := false
var neon_eye: Array = []
var own_k := 0.0                      # Neon played or its panel up, 0..1: steady and brighter
var sitting := false                  # on the sofa
var sat_from := Vector3.ZERO          # (where one stood: back there when up)
var hand := false                     # a handheld (the Pocket PC, the iPad, the Vita) in the hands out here: THE CHEAP VOID
var hand_was := false
var deck_cloud := false                # THE DECK'S CLOUD
var sg_film: VideoStreamPlayer
var film_saved := 0                   # (--x=sgfilm: frames saved)
var film_last := -1
var music: AudioStreamPlayer
var music_k := 0.0
var dress: Node3D                     # void_set.gd: the scenery
var room_node: Node3D                 # the living room's things (THE LIVING ROOM IS TURNED)
var room_pivot := Vector3.ZERO
var room_solid: Array = []            # the living room's things not walked through: [x, z (the room's own), radius]
var solid: Array[Rect2] = []          # the landing's things (x, z): not walked through


func setup(main_: Node, room5_: Node, ud: String, port: int) -> void:
	main = main_
	room5 = room5_
	root = Paths.repo()
	ez = room5.ez
	cx = room5.void_x
	door_x = room5.tx1 + WALL
	c0 = ez + room5.ISLAND / 2.0
	c1 = c0 + CAT_L
	s1 = c1 + WALL + ROOM.z
	room_pivot = Vector3(cx, 0, c1 + WALL)
	var east := room_world(Vector3(cx + ROOM.x / 2.0 + WALL, 0, c1 + WALL + SIDE_DOOR))   # (where the catwalk east leaves the room)
	side_z = east.z
	east_x = east.x
	shore_x = east_x + SHORE_GAP
	tv_at = Vector3(cx, TV_Y, s1 - 0.36)
	neon = Exhibit.new("neon", port, ud.path_join("room6_neon"))
	neon.program = "lightsynth/neon/neon.exe"
	neon.more_pads = 3
	neon.absent = not main.have.ready("neon")   # (not brought: the void without its cloud - have.gd)
	neon.program_args = PackedStringArray(["--neon_cloud=true", "--fullscreen=false", "--window_width=640",
			"--window_height=360", "--resolution_scale=1"])
	neon.keep_states = true
	neon.read_thread = Exhibit.readers
	neon.asleep = true
	neon_ok = Starter.has(Paths.at("build/lightsynth/neon/neon.exe"))
	desk = SynthDesk.new()
	add_child(desk)
	desk.setup(main, room5.room4.box, "neon_void", ud, ["neon", "music"], DEFAULT_LOOK)
	desk.full_pad = true
	desk.rows = {"neon": SynthDesk.NEON_ROWS}
	desk.own_name = ["TxK", "TAM"]
	desk.can = func(p: Vector3) -> bool: return neon_can(p)
	desk.on_pick = func(_which: int, cell: int) -> void:
		desk.look.neon_preset = cell
		neon.command(1, cell)
	desk.now_of = func(_which: int) -> int: return int(cloud.last.get("preset", -1)) if cloud != null else -1
	desk.on_random = func(_which: int) -> void: _neon_random()
	desk.on_set = func(key: String, _value: int) -> void:
		if key == "neon_auto": neon_next = t + float(int(desk.look.neon_auto))
	desk.player.bus = "Void"
	desk.player.base_db = MUSIC_DB
	if FileAccess.file_exists(Paths.at(MUSIC)): desk.player.own = [Paths.at(MUSIC)] as Array[String]
	sg = Exhibit.new("space_giraffe", port + 1, ud.path_join("room6_sg"))
	sg.asleep = true
	sg_allowed = main.quit_after < 0 or main.tries.has("sg")
	var dir := _steam_dir("Space Giraffe", "SpaceGiraffePC.exe")
	var helper := Paths.at("build/tempest/sg/d3d9.dll")
	bought = [main.have.ready("sg"), main.have.ready("grrev")]
	if not bought[0]: sg_missing = "out of order"
	elif dir == "": sg_missing = "Space Giraffe isn't installed (Steam)"
	elif not FileAccess.file_exists(helper): sg_missing = "build its helper (tools\\tempest\\build_sg_helper.bat)"
	else:
		sg_ok = true
		sg.steam_app = SG_APP
		sg.port_file = dir.path_join("sg_museum.txt")
		_deck_start(sg, dir.path_join("SpaceGiraffePC.exe"), "sg")
		# (our newest helper beside the game - as the launcher puts it there; not while the game runs: it's in use)
		if sg_allowed and FileAccess.get_md5(helper) != FileAccess.get_md5(dir.path_join("d3d9.dll")):
			if DirAccess.copy_absolute(helper, dir.path_join("d3d9.dll")) != OK: push_warning("couldn't put the Space Giraffe helper in " + dir)
	grr = Exhibit.new("gridrunner_revolution", port + 2, ud.path_join("room7_grr"))
	grr.asleep = true
	grr_allowed = main.quit_after < 0 or main.tries.has("grr")
	var gdir := _steam_dir("GridRunner Revolution", "GridRunnerRev_PC.exe")
	var ghelper := Paths.at("build/grrev/d3d9.dll")
	if not bought[1]: grr_missing = "out of order"
	elif gdir == "": grr_missing = "Gridrunner Revolution isn't installed (Steam)"
	elif not FileAccess.file_exists(ghelper): grr_missing = "build its helper (tools\\gridrunner\\build_grrev_helper.bat)"
	else:
		grr_ok = true
		grr.steam_app = GRR_APP
		grr.port_file = gdir.path_join("grrev_museum.txt")
		_deck_start(grr, gdir.path_join("GridRunnerRev_PC.exe"), "grrev")
		# (our newest helper beside the game - as the launcher puts it there; not while the game runs: it's in use)
		if grr_allowed and FileAccess.get_md5(ghelper) != FileAccess.get_md5(gdir.path_join("d3d9.dll")):
			if DirAccess.copy_absolute(ghelper, gdir.path_join("d3d9.dll")) != OK: push_warning("couldn't put the Revolution helper in " + gdir)
	pivot = Node3D.new()
	add_child(pivot)
	cloud = NeonCloud.new()
	pivot.add_child(cloud)
	cloud.picture = neon.picture
	deck_cloud = Paths.small_films and not main.tries.has("fullcloud")
	if deck_cloud: cloud.turns_shown = DECK_BEHIND
	cloud.shown = 8
	cloud.budget = 0.0 if main.tries.has("nobudget") else DECK_BUDGET if deck_cloud else PC_BUDGET
	cloud.set_layers(NeonHalf.CLOUD)
	half = NeonHalf.new(main, cloud, CAT_LAYER)
	half.on = not main.tries.has("neonfull")
	add_child(half)
	_place_void()
	if dir != "": _make_flash(dir.path_join("chunk.chunk"))
	if FileAccess.file_exists(Paths.at(SG_FILM)):
		sg_film = VideoStreamPlayer.new()
		var vs := VideoStreamTheora.new()
		vs.file = Paths.small_of(Paths.at(SG_FILM))   # (the Deck's copy, 960 x 540: tools/museum/film_small.py)
		sg_film.stream = vs
		sg_film.loop = true
		sg_film.volume_db = -80.0
		sg_film.visible = false
		add_child(sg_film)
	_make_music()
	visible = false
	_build()


# The void's music: TxK's menu theme on a bus of its own with a little reverb (Neon hears it through the PC).
func _make_music() -> void:
	# (the tune itself: the desk's player - music_player.gd - TxK's theme unless the visitor picks another)
	AudioServer.add_bus()
	var bus := AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, "Void")
	AudioServer.set_bus_send(bus, "Master")
	var rv := AudioEffectReverb.new()
	rv.room_size = 0.6
	rv.damping = 0.5
	rv.spread = 0.8
	rv.dry = 1.0
	rv.wet = MUSIC_REVERB
	AudioServer.add_bus_effect(bus, rv)


# The flash's picture out of the game's chunk, on a layer over the view (hidden till it flashes).
func _make_flash(chunk: String) -> void:
	var f := FileAccess.open(chunk, FileAccess.READ)
	if f == null: return
	var n := f.get_32()
	for i in n:
		f.seek(4 + i * 16)
		var name_at := f.get_32()
		var at := f.get_32()
		var packed := f.get_32()
		var size := f.get_32()
		f.seek(name_at)
		var name := ""
		while true:
			var c := f.get_8()
			if c == 0 or f.eof_reached(): break
			name += char(c)
		if name != FLASH_PICTURE: continue
		f.seek(at)
		var jpg := f.get_buffer(packed).decompress(size, FileAccess.COMPRESSION_DEFLATE)
		var img := Image.new()
		if jpg.size() != size or img.load_jpg_from_buffer(jpg) != OK: return
		var layer := CanvasLayer.new()
		layer.layer = 90
		add_child(layer)
		flash = TextureRect.new()
		flash.texture = ImageTexture.create_from_image(img)
		flash.set_anchors_preset(Control.PRESET_FULL_RECT)
		flash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		flash.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		flash.visible = false
		layer.add_child(flash)
		return


# Walked in through the door (not warped): the flash.
func _flash_check(p: Vector3) -> void:
	var now_in := _in_room(p)
	if now_in and not was_in_room and last_p.z < c1 + WALL + 0.05 and absf(last_p.z - p.z) < 0.5 and t >= flash_next and flash != null:
		flash_until = t + FLASH_SECONDS * (30.0 if main.tries.has("allardhold") else 1.0)
		flash_next = t + FLASH_AGAIN
		if main.tries.has("allard"): print("allard: flashed at frame %d" % frames)
	was_in_room = now_in
	last_p = p
	if flash != null: flash.visible = t < flash_until


# A Steam game's folder: the default library, then those libraryfolders.vdf names ("" if it isn't there).
# The TV's games started from their folders (exhibit.gd steam_exe), their pictures read off the museum's own thread.
# ON A PC TOO (owner 2026-12-22: Space Giraffe asked for with the museum itself started from Steam - Steam put its
# own launch screen over the museum, "it never started"; the game was up behind it): no start through Steam anywhere
# now. The extras (its picture's size, Wine's settings) are the Deck's and any other Proton machine's (have.gd proton). --x=steamstart: Steam's start.
func _deck_start(e: Exhibit, exe: String, tile: String) -> void:
	e.read_thread = not main.tries.has("noreader")
	if main.tries.has("steamstart") and not main.have.proton: return
	e.steam_exe = exe
	if not main.have.proton: return
	e.told_size = SteamGames.DECK_SIZE
	if main.tries.has("told720"): e.told_size = Vector2i(1280, 720)   # (tests)
	if main.tries.has("told800"): e.told_size = Vector2i(1280, 800)
	if SteamGames.wine(): SteamGames.tell_wine([tile])
	SteamGames.unpack_d3dx(tile, exe.get_base_dir())


func _steam_dir(folder: String, exe: String) -> String:
	for r in SteamGames.libraries():   # (steam_games.gd: where Steam says it is)
		var d: String = (r as String).path_join("steamapps/common").path_join(folder)
		if FileAccess.file_exists(d.path_join(exe)): return d
	return ""


# ------------------------------------------------------------------------------------------------------- building

func _mat(colour: Color, rough := 0.9, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	m.metallic = metal
	return m


func _glow(colour: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = colour
	return m


func _slab(a: Vector3, b: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = (b - a).abs()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = (a + b) / 2.0
	mi.layers = VIS
	add_child(mi)
	return mi


func _lamp(pos: Vector3, colour: Color, energy: float, reach: float) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.position = pos
	o.light_color = colour
	o.light_energy = energy
	o.omni_range = reach
	o.omni_attenuation = 1.3
	o.light_cull_mask = LAYER | VIS
	o.layers = VIS
	add_child(o)
	return o


func _label(text: String, at: Vector3, yaw: float, size := 48) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.004
	l.modulate = Color(0.85, 0.85, 0.95)
	l.position = at
	l.rotation.y = yaw
	l.layers = VIS
	add_child(l)
	return l


func _build() -> void:
	var from := get_child_count()
	dress = VoidSet.new()
	dress.setup(self)
	add_child(dress)
	_build_landing()
	# (the catwalks' ends lie on the living room's floor, a gangway's thickness over it)
	_catwalk(Vector3(cx, 0, c0), Vector3(cx, 0, c1 + 0.9), 0.015)
	var first := get_child_count()
	_build_room()
	var kids: Array[Node] = []
	for i in range(first, get_child_count()):
		if get_child(i) is Node3D: kids.append(get_child(i))
	room_node = Node3D.new()
	room_node.transform = Transform3D(Basis(Vector3.UP, ROOM_YAW), room_pivot - room_pivot.rotated(Vector3.UP, ROOM_YAW))
	add_child(room_node)
	for k in kids: k.reparent(room_node, false)
	_catwalk(Vector3(east_x - 1.3, 0, side_z), Vector3(shore_x, 0, side_z), 0.015)
	for i in range(from, get_child_count()): _on_layers(get_child(i))   # (the models' meshes, the lamps: out here's layers)
	dress.living(room_node)
	dress.beyond()
	_build_portal()


# Everything under n drawn on the void's layers; its lamps reach them.
func _on_layers(n: Node) -> void:
	if n is VisualInstance3D and not n is Light3D: (n as VisualInstance3D).layers = VIS
	if n is Light3D:   # (a light has layers too: one not on the camera's is not there for it)
		(n as Light3D).light_cull_mask = LAYER | VIS
		(n as Light3D).layers = VIS
	for c in n.get_children(): _on_layers(c)


# An island's deck from a to b (x, z; y its top), a faint glowing line round its edge.
func _island(a: Vector3, b: Vector3) -> void:
	_slab(Vector3(a.x, -0.12, a.z), Vector3(b.x, 0, b.z), _mat(Color(0.05, 0.05, 0.07), 0.35, 0.6))
	var edge := _glow(Color(0.22, 0.1, 0.4))
	_slab(Vector3(a.x, 0, a.z), Vector3(b.x, 0.012, a.z + 0.04), edge)
	_slab(Vector3(a.x, 0, b.z - 0.04), Vector3(b.x, 0.012, b.z), edge)
	_slab(Vector3(a.x, 0, a.z), Vector3(a.x + 0.04, 0.012, b.z), edge)
	_slab(Vector3(b.x - 0.04, 0, a.z), Vector3(b.x, 0.012, b.z), edge)


# A catwalk from a to b (along x or along z): a deck over nothing, its edges a faint glow, a rail each side (posts, two bars).
func _catwalk(a: Vector3, b: Vector3, lift := 0.0) -> void:
	var deck: Material = _mat(Color(0.05, 0.05, 0.07), 0.35, 0.6)
	if not main.tries.has("noglass"):   # (dark glass: void_glass.gdshader; --x=noglass: the plain deck it was)
		var gm := ShaderMaterial.new()
		gm.shader = load("res://void_glass.gdshader")
		deck = gm
	var rail := _mat(Color(0.12, 0.12, 0.15), 0.3, 0.8)
	var edge := _glow(Color(0.22, 0.1, 0.4))
	var hw := CAT_W / 2.0
	var along_x := absf(b.x - a.x) > absf(b.z - a.z)
	var length := absf(b.x - a.x) if along_x else absf(b.z - a.z)
	# (built along z from the origin, then turned and moved: one piece of code for both ways)
	var hold := Node3D.new()
	add_child(hold)
	var piece := func(p: Vector3, q: Vector3, mat: Material) -> void:
		var mi := _slab(p, q, mat)
		mi.reparent(hold, false)
	piece.call(Vector3(-hw, -0.05 if deck is ShaderMaterial else -0.12, 0), Vector3(hw, 0, length), deck)
	(hold.get_child(0) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side in [-1.0, 1.0]:
		var x: float = side * hw
		piece.call(Vector3(x - 0.02, 0.0, 0), Vector3(x + 0.02, 0.012, length), edge)
		piece.call(Vector3(x - 0.025, RAIL_H - 0.04, 0), Vector3(x + 0.025, RAIL_H, length), rail)     # (the bar)
		piece.call(Vector3(x - 0.015, 0.5, 0), Vector3(x + 0.015, 0.53, length), rail)               # (a lower one)
		var n := maxi(1, int(length / 2.0))
		for i in n + 1:
			var z := 0.1 + (length - 0.2) * float(i) / float(n)
			piece.call(Vector3(x - 0.025, 0, z - 0.025), Vector3(x + 0.025, RAIL_H, z + 0.025), rail)
	hold.position = Vector3(minf(a.x, b.x), lift, a.z) if along_x else Vector3(a.x, lift, minf(a.z, b.z))
	if along_x: hold.rotation.y = PI / 2.0   # (its +z along +x)


# THE LANDING: an island at the tunnel's mouth - the handhelds' table straight ahead under a lamp of its own.
func _build_landing() -> void:
	var h: float = room5.ISLAND / 2.0
	_island(Vector3(cx - h, 0, ez - h), Vector3(cx + h, 0, ez + h))
	# the tunnel's door from out here: a frame of the void's glow (its opening: the portal, _build_portal)
	var trim := _glow(Color(0.22, 0.1, 0.4))
	var fw := 0.06
	_slab(Vector3(door_x, 0, ez - DOOR.x / 2.0 - fw), Vector3(door_x + 0.03, DOOR.y + fw, ez - DOOR.x / 2.0), trim)
	_slab(Vector3(door_x, 0, ez + DOOR.x / 2.0), Vector3(door_x + 0.03, DOOR.y + fw, ez + DOOR.x / 2.0 + fw), trim)
	_slab(Vector3(door_x, DOOR.y, ez - DOOR.x / 2.0 - fw), Vector3(door_x + 0.03, DOOR.y + fw, ez + DOOR.x / 2.0 + fw), trim)
	dress.landing()


# Where a handheld hangs in its column (0 the Pocket PC, 1 the iPad, 2 the Vita): its middle. (The name is the
# table's, which it lay on till 2026-12-19.)
func table_at(i: int) -> Vector3:
	var o: Vector2 = HAND_AT[i]
	return Vector3(cx + o.x, HAND_Y, ez + o.y)


# ... the way its face looks (to the way in), as a turn about the upright,
func hand_yaw(i: int) -> float:
	var o: Vector2 = HAND_AT[i]
	return atan2(HAND_FACE.x - o.x, HAND_FACE.y - o.y)


# ... where one stands to look at it: [the place, the turn, the tilt] (the handhelds' tests),
func hand_stand(i: int) -> Array:
	var at := table_at(i)
	var yaw := hand_yaw(i)
	var from := at + Vector3(sin(yaw), 0, cos(yaw)) * 1.4
	return [Vector3(from.x, 0, from.z), atan2(-(at.x - from.x), -(at.z - from.z)), atan2(at.y - float(main.EYE), 1.4)]


# ... and where it is this moment: it rides up and down a little and turns from side to side (the handhelds'
# scripts ease to this).
func afloat(rest: Transform3D, i: int) -> Transform3D:
	var a := t * 0.55 + i * 2.1
	return Transform3D(Basis(Vector3.UP, sin(a * 0.6) * 0.3) * rest.basis, rest.origin + Vector3(0, sin(a) * 0.035, 0))


# The living room's own places and the museum's (THE LIVING ROOM IS TURNED).
func room_world(p: Vector3) -> Vector3:
	return room_pivot + (p - room_pivot).rotated(Vector3.UP, ROOM_YAW)


func room_local(p: Vector3) -> Vector3:
	return room_pivot + (p - room_pivot).rotated(Vector3.UP, -ROOM_YAW)


# The way back: the tunnel's door, the tunnel through it by a camera of its own (room5.gd's layer) - drawn only from
# near the door (BACK_NEAR); from further off the opening is the tunnel's glow.
func _build_portal() -> void:
	back_vp = SubViewport.new()
	back_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	back_vp.size = Vector2i(640, 360)
	main.door_view(back_vp)
	add_child(back_vp)
	back_cam = Camera3D.new()
	back_cam.cull_mask = LAYER | 1   # (room5.gd's tunnel, and layer 1: its lamps; not Neon's)
	var env: Environment = main.env.duplicate() if main.env != null else Environment.new()
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR   # (tone-mapped once, by the visitor's camera)
	env.glow_enabled = false
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0)
	# (owner 2026-12-21, the Steam Deck: "still a large stutter entering the Neon Void" - this camera's first frame at
	# the tunnel's door made its own bounce-light volumes and screen-space buffers: 314 MB of textures, the Deck's GPU
	# memory full, Linux swapping - a frame of 1 s. As room8.gd's portals (THE PORTALS' SECOND CAMERAS, CHEAP): none
	# of them. --x=portalgi: as before)
	if not main.tries.has("portalgi"):
		env.sdfgi_enabled = false
		env.ssil_enabled = false
		env.ssr_enabled = false
		env.volumetric_fog_enabled = false
	back_cam.environment = env
	back_vp.add_child(back_cam)
	back_quad = MeshInstance3D.new()
	var qb := QuadMesh.new()
	qb.size = DOOR
	back_quad.mesh = qb
	back_quad.position = Vector3(door_x + 0.001, DOOR.y / 2.0, ez)
	back_quad.rotation.y = PI / 2.0   # (facing +x: the landing)
	back_quad.layers = CAT_LAYER
	back_mat = ShaderMaterial.new()
	back_mat.shader = load("res://portal.gdshader")
	back_mat.set_shader_parameter("view", back_vp.get_texture())
	back_quad.material_override = back_mat
	back_quad.visible = false
	add_child(back_quad)


# Each frame: east of the tunnel's door (and in one of the back half's parts) the visitor's camera draws only out
# here's layer; the tunnel is then seen through its door's portal, from near it.
func _portal(zone: int) -> void:
	var cam: Camera3D = main.camera
	var c := cam.global_position
	var out: bool = c.x > door_x and (zone == NEON or zone == REV or zone == TUBE or zone == 9) and not main.tries.has("backstage")
	var mode: int = 2 if out else 0
	if full_mask < 0: full_mask = (cam.cull_mask & 0xFFFFF) | VIS   # (neon_half.gd has its own above)
	if mode != cam_mode or frames <= 2:
		cam_mode = mode
		cam.cull_mask = CAT_LAYER if out else full_mask
	var near: bool = out and visible and Vector2(c.x - door_x, c.z - ez).length() < BACK_NEAR and c.y < 3.0
	back_k = move_toward(back_k, 1.0 if near else 0.0, 0.05)
	back_quad.visible = out and visible
	back_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if back_k > 0.0 else SubViewport.UPDATE_DISABLED
	back_mat.set_shader_parameter("live", back_k)
	back_mat.set_shader_parameter("rest", (room5.tint as Color) * 0.35)
	if back_k <= 0.0: return
	var size := Vector2i(main.get_viewport().get_visible_rect().size)
	var e: Environment = back_cam.environment
	if main.env != null:   # (the museum's ambient light changes as one goes: kept the same)
		e.ambient_light_energy = main.env.ambient_light_energy
		e.ambient_light_color = main.env.ambient_light_color
		e.ssao_enabled = main.env.ssao_enabled
	if back_vp.size != size: back_vp.size = size
	back_cam.global_transform = cam.global_transform
	back_cam.fov = cam.fov
	back_cam.near = cam.near
	back_cam.far = cam.far
	if main.vr != null: main.vr.window(back_vp, back_cam, back_mat)


# THE LIVING ROOM: an island in the void, no walls - the TV at its south end, the armchair before it, a rug, a
# standard lamp at the chair's left arm; Neon all round.
func _build_room() -> void:
	var hw := ROOM.x / 2.0
	# (its floor, its rug, its wall, everything lying about: void_set.gd living())
	# the TV on a low stand, the 360 lying on it
	var wood := _mat(Color(0.18, 0.12, 0.08), 0.6)
	var black := _mat(Color(0.02, 0.02, 0.025), 0.3)
	_slab(Vector3(cx - 0.9, 0, s1 - 0.45), Vector3(cx + 0.9, 0.42, s1 - 0.05), wood)
	_slab(Vector3(cx - 0.06, 0.42, s1 - 0.3), Vector3(cx + 0.06, TV_Y - TV.y / 2.0, s1 - 0.26), black)   # (its neck)
	_slab(tv_at + Vector3(-TV.x / 2.0 - 0.025, -TV.y / 2.0 - 0.025, 0.0), tv_at + Vector3(TV.x / 2.0 + 0.025, TV.y / 2.0 + 0.025, 0.05), black)
	_build_xbox()
	var glass := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = TV
	glass.mesh = q
	glass.position = tv_at + Vector3(0, 0, -0.006)
	glass.rotation.y = PI
	tv_plain = Shader.new()
	tv_plain.code = TV_SHADER
	tv_over = Shader.new()   # (over everything, never see-through: THE SCREEN OVER NEON)
	tv_over.code = TV_SHADER.replace("render_mode unshaded,", "render_mode unshaded, depth_test_disabled, blend_mix,").replace("* col;", "* col;\n\tALPHA = 1.0;")
	tv_mat = ShaderMaterial.new()
	tv_mat.shader = tv_plain
	tv_mat.render_priority = 127
	_build_menu()
	_tv(menu_vp.get_texture(), Color(1, 1, 1))
	glass.material_override = tv_mat
	tv_glass = glass
	add_child(glass)
	# the bezel's face drawn over Neon too while played (owner 2026-12-18: "Neon is still overlapping the screen ...
	# when I change camera angles" - only the glass was over it: Neon ate the frame up to the picture's edge); drawn
	# just before the glass (priority 126)
	bezel_front = MeshInstance3D.new()
	var bq := QuadMesh.new()
	bq.size = TV + Vector2(0.05, 0.05)
	bezel_front.mesh = bq
	bezel_front.position = tv_at + Vector3(0, 0, -0.003)
	bezel_front.rotation.y = PI
	var bm := ShaderMaterial.new()
	bm.shader = Shader.new()
	bm.shader.code = "shader_type spatial;\nrender_mode unshaded, cull_back, fog_disabled, depth_test_disabled, blend_mix;\nvoid fragment() {\n\tALBEDO = vec3(0.02, 0.02, 0.025);\n\tALPHA = 1.0;\n}\n"
	bm.render_priority = 126
	bezel_front.material_override = bm
	bezel_front.visible = false
	add_child(bezel_front)
	var plate := _label("SPACE GIRAFFE  Xbox 360, 2007      GRIDRUNNER REVOLUTION  PC, 2009", Vector3(cx, 0.36, s1 - 0.455), PI, 30)
	plate.pixel_size = 0.0011   # (a small plate on the stand's edge: it was a banner across the room)
	plate.font = Ui.weight(550)
	plate.modulate = Ui.DIM
	if not _build_chair(): _build_sofa(wood)
	_build_table(wood)
	var c := _spot_z(2)
	_slab(Vector3(cx - 0.35, 0.012, c - 0.3), Vector3(cx + 0.35, 0.18, c + 0.4), _mat(Color(0.12, 0.2, 0.3), 0.95)).rotation.y = 0.3
	# the standard lamp: a brass stem, a linen shade, its warm light the room's own (shadowed)
	var lamp_at := Vector3(cx + 1.35, 0, _spot_z(1) - 0.25)
	var brass := Look.paint(Color(0.45, 0.33, 0.14), 0.35, 0.8)
	_slab(lamp_at + Vector3(-0.14, 0, -0.14), lamp_at + Vector3(0.14, 0.03, 0.14), brass)
	_slab(lamp_at + Vector3(-0.015, 0.03, -0.015), lamp_at + Vector3(0.015, 1.42, 0.015), brass)
	var shade := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.15
	sm.bottom_radius = 0.22
	sm.height = 0.3
	shade.mesh = sm
	shade.material_override = Look.glow(Color(1.0, 0.78, 0.5), 1.2)
	shade.position = lamp_at + Vector3(0, 1.55, 0)
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shade)
	Look.omni(self, lamp_at + Vector3(0, 1.3, 0), Color(1.0, 0.75, 0.5), 0.9, 5.5, LAYER | VIS)
	_lamp(tv_at + Vector3(0, 0, -0.7), Color(0.5, 0.6, 1.0), 0.12, 2.5)   # (the TV's glow)


# The TV's icons: Space Giraffe's film (dimmed) behind the two games' icons, a ring round the one picked while the
# screen is taken, a word under each (what it is; "starting..."), the pad's hint along the bottom. Drawn when it
# changes, or every frame while the film plays behind it.
func _build_menu() -> void:
	menu_vp = SubViewport.new()
	menu_vp.size = MENU_SIZE
	menu_vp.disable_3d = true
	menu_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(menu_vp)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.04)
	bg.size = Vector2(MENU_SIZE)
	menu_vp.add_child(bg)
	menu_film = TextureRect.new()
	menu_film.size = Vector2(MENU_SIZE)
	menu_film.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	menu_film.stretch_mode = TextureRect.STRETCH_SCALE
	menu_film.modulate = Color(0.3, 0.3, 0.34)
	menu_vp.add_child(menu_film)
	for i in GAMES.size():
		var mid := Vector2(MENU_SIZE.x * (0.3 + 0.4 * i), 300)
		var ring := Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0, 0, 0, 0.45)
		sb.border_color = Ui.ACCENT
		sb.set_border_width_all(8)
		sb.set_corner_radius_all(28)
		ring.add_theme_stylebox_override("panel", sb)
		ring.size = Vector2(300, 300)
		ring.position = mid - ring.size / 2.0
		menu_vp.add_child(ring)
		menu_rings.append(ring)
		var icon := TextureRect.new()
		var img := Image.load_from_file(Paths.at(GAMES[i][2]))
		if img != null: icon.texture = ImageTexture.create_from_image(img)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		icon.size = Vector2(240, 240)
		icon.position = mid - icon.size / 2.0
		icon.name = "icon%d" % i
		menu_vp.add_child(icon)
		var name_l := _menu_text(GAMES[i][0], 34, Ui.TEXT, mid + Vector2(0, 190), 700)
		name_l.name = "name%d" % i
		menu_notes.append(_menu_text(GAMES[i][1], 26, Ui.DIM, mid + Vector2(0, 236), 500))
	menu_hint = _menu_text("", 28, Ui.DIM, Vector2(MENU_SIZE.x / 2.0, MENU_SIZE.y - 56), 500)
	_menu_draw()


func _menu_text(text: String, size: int, colour: Color, centre: Vector2, w: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", Ui.weight(w))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(620, size * 1.4)
	l.position = centre - Vector2(310, 0)
	menu_vp.add_child(l)
	return l


# The icons' picture now: the ring on the pick while the screen is taken, each one's note, the hint.
func _menu_draw() -> void:
	for i in GAMES.size():
		menu_rings[i].visible = menu and i == pick
		var note: String = GAMES[i][1]
		if not bought[i]: note = "Out of order - A: its Steam page"
		elif not _ok(i): note = "not here yet - " + _missing(i)
		elif not _allowed(i): note = "not started in a scripted run (--x=%s)" % ["sg", "grr"][i]
		elif game == i and play_wait: note = "starting (Steam)..."
		menu_notes[i].text = note
		var grey := Color(0.3, 0.3, 0.3) if not bought[i] else Color.WHITE   # (not here: greyed - have.gd)
		for n in ["icon%d" % i, "name%d" % i]:
			var c: CanvasItem = menu_vp.get_node_or_null(n)
			if c != null: c.modulate = grey
		menu_notes[i].add_theme_color_override("font_color", Ui.ACCENT if game == i and play_wait else Ui.DIM)
	menu_hint.text = "Left / right: pick      A: play      B: back" if menu else "A: choose a game"
	menu_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


# The TV's picture and its colour.
func _tv(tex: Texture2D, colour: Color) -> void:
	tv_mat.set_shader_parameter("pic", tex)
	tv_mat.set_shader_parameter("col", Vector3(colour.r, colour.g, colour.b))


# The TV drawn over everything (played: Neon all round), or as the room's other things.
func _tv_on_top(on: bool) -> void:
	if tv_mat == null: return   # (Neon placed before the TV is built)
	tv_mat.shader = tv_over if on else tv_plain
	if bezel_front != null: bezel_front.visible = on


func _ex(i: int) -> Exhibit:
	return sg if i == 0 else grr


func _ok(i: int) -> bool:
	return sg_ok if i == 0 else grr_ok


func _allowed(i: int) -> bool:
	return sg_allowed if i == 0 else grr_allowed


func _missing(i: int) -> String:
	return sg_missing if i == 0 else grr_missing


# The sofa (owner 2026-12-17: "make the sofa a little nicer"): a three-seater in plum velvet on low walnut feet -
# two seat cushions, three plump back cushions leaning back, rolled arms, a mustard cushion in its left corner; and
# the round side table at its right arm, the iPad's (ipad_carry.gd), its screen's soft light over it.
func _build_sofa(wood: Material) -> void:
	var a := _spot_z(1)
	var velvet := _mat(Color(0.3, 0.11, 0.3), 0.95)
	velvet.rim_enabled = true         # (velvet: light caught at its edges)
	velvet.rim = 0.5
	velvet.rim_tint = 0.6
	var plush: StandardMaterial3D = velvet.duplicate()
	plush.albedo_color = Color(0.36, 0.14, 0.36)
	var feet := _mat(Color(0.12, 0.07, 0.04), 0.5)
	var z0 := a - SOFA_BACK
	var z1 := a + SOFA_FRONT
	for fx in [-SOFA_HALF + 0.08, SOFA_HALF - 0.08]:
		for fz in [z0 + 0.08, z1 - 0.08]:
			_slab(Vector3(cx + fx - 0.03, 0, fz - 0.03), Vector3(cx + fx + 0.03, 0.08, fz + 0.03), feet)
	_slab(Vector3(cx - SOFA_HALF, 0.08, z0), Vector3(cx + SOFA_HALF, 0.3, z1), velvet)            # (the base)
	_slab(Vector3(cx - SOFA_HALF, 0.3, z0), Vector3(cx + SOFA_HALF, 0.86, z0 + 0.18), velvet)     # (the back)
	var inner := SOFA_HALF - 0.17
	for k in 2:   # (the seat cushions, a seam between)
		var x0 := cx - inner + k * inner
		_slab(Vector3(x0 + 0.01, 0.3, z0 + 0.18), Vector3(x0 + inner - 0.01, 0.46, z1), plush)
	for k in 3:   # (the back cushions: plump, leaning back)
		var w := inner * 2.0 / 3.0
		var cap := CapsuleMesh.new()
		cap.radius = 0.13
		cap.height = w - 0.02
		var mi := MeshInstance3D.new()
		mi.mesh = cap
		mi.material_override = plush
		mi.position = Vector3(cx - inner + w * (k + 0.5), 0.64, z0 + 0.3)
		mi.rotation = Vector3(-0.2, 0, PI / 2.0)
		mi.scale = Vector3(1.0, 1.0, 0.6)   # (flattened against the back: its local z after the turn about z)
		mi.layers = LAYER
		add_child(mi)
	for side in [-1.0, 1.0]:   # (the arms, rolled over at the top)
		var xa: float = cx + side * (SOFA_HALF - 0.085)
		_slab(Vector3(xa - 0.085, 0.3, z0), Vector3(xa + 0.085, 0.58, z1), velvet)
		var roll := CylinderMesh.new()
		roll.top_radius = 0.1
		roll.bottom_radius = 0.1
		roll.height = z1 - z0
		var r := MeshInstance3D.new()
		r.mesh = roll
		r.material_override = velvet
		r.position = Vector3(xa, 0.6, (z0 + z1) / 2.0)
		r.rotation.x = PI / 2.0
		r.layers = LAYER
		add_child(r)
	var throw_mat := _mat(Color(0.42, 0.3, 0.1), 0.95)
	throw_mat.rim_enabled = true
	throw_mat.rim = 0.4
	var throw := MeshInstance3D.new()   # (a plump square cushion: a flattened sphere)
	var ball := SphereMesh.new()
	ball.radius = 0.16
	ball.height = 0.32
	throw.mesh = ball
	throw.material_override = throw_mat
	throw.scale = Vector3(1.0, 1.0, 0.4)
	throw.position = Vector3(cx + inner - 0.2, 0.6, z0 + 0.4)   # (the left corner, leaning on the back)
	throw.rotation = Vector3(-0.35, 0.25, 0.0)
	throw.layers = LAYER
	add_child(throw)


# The side table: round, on a stem, at the seat's right arm.
func _build_table(wood: Material) -> void:
	var at := Vector3(cx - TABLE_X, 0, _spot_z(1) + 0.05)
	var top := CylinderMesh.new()
	top.top_radius = TABLE_R
	top.bottom_radius = TABLE_R - 0.01
	top.height = 0.03
	var stem := CylinderMesh.new()
	stem.top_radius = 0.025
	stem.bottom_radius = 0.035
	stem.height = TABLE_TOP - 0.05
	var foot := CylinderMesh.new()
	foot.top_radius = 0.15
	foot.bottom_radius = 0.18
	foot.height = 0.025
	for m in [[top, TABLE_TOP - 0.015], [stem, (TABLE_TOP - 0.03) / 2.0 + 0.01], [foot, 0.0125]]:
		var mi := MeshInstance3D.new()
		mi.mesh = m[0]
		mi.material_override = wood
		mi.position = at + Vector3(0, m[1], 0)
		add_child(mi)


# THE OWNER'S MODELS (2026-12-17: "These two are for the Space Giraffe room - a comfy old chair and an xbox 360"):
# Sketchfab, CC BY 4.0 (res/credits.txt), their pictures made smaller by tools/museum/cab_models.py sg ->
# Museum\models\sg\museum\. Missing, the room keeps its block-outs (the 360 a white box; no chair).
const MODELS := "Museum/models/sg/museum/"
const XBOX_H := 0.309                 # the 360 standing: 309 mm (lying here: its width)
const CHAIR_W := 1.2                  # the armchair's width (a real one's 0.92, 30% bigger: the owner's)


func _glb(file: String) -> Node3D:
	var path := Paths.at(MODELS + file)
	if not FileAccess.file_exists(path): return null
	var made := Look.glb(path)
	if made == null: return null
	for n in made.find_children("*", "MeshInstance3D", true, false): (n as MeshInstance3D).layers = LAYER
	return made


# A node's transform in `top`'s space (not in the tree yet: by its parents).
func _rel(n: Node3D, top: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	while n != null and n != top:
		t = n.transform * t
		n = n.get_parent() as Node3D
	return t


# The box round `top`'s meshes, in its own space.
func _box_of(top: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for n in top.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var b := _rel(mi, top) * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


# `top` under a holder: turned by `basis`, scaled by k, its foot's middle at `foot` (in the room).
func _set_down(top: Node3D, basis: Basis, k: float, foot: Vector3) -> Node3D:
	var holder := Node3D.new()
	add_child(holder)
	holder.add_child(top)
	top.transform = Transform3D(basis.scaled(Vector3(k, k, k)), Vector3.ZERO)
	var b := top.transform * _box_of(top)
	top.position = foot - Vector3(b.get_center().x, b.position.y, b.get_center().z)
	return holder


# The Xbox 360 lying on the TV's stand, its front to the room (the model stands it up, its front to -x: turned to
# face -z, then laid on its side, the ring of light to the right) - and its pad, taken off the model (its meshes are
# the ones at -z), on the low cushion before the seat.
func _build_xbox() -> void:
	var made := _glb("xbox_360_fat_low_poly.glb")
	if made == null:
		_slab(Vector3(cx + 0.18, 0.42, s1 - 0.4), Vector3(cx + 0.49, 0.5, s1 - 0.14), _mat(Color(0.85, 0.86, 0.85), 0.35))
		return
	var pad := Node3D.new()
	for n in made.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var t := _rel(mi, made)
		if (t * mi.get_aabb()).get_center().z < 0.0:
			mi.get_parent().remove_child(mi)
			pad.add_child(mi)
			mi.transform = t
	var k := XBOX_H / _box_of(made).size.y
	_set_down(made, Basis(Vector3.BACK, PI / 2.0) * Basis(Vector3.UP, -PI / 2.0), k, Vector3(cx + 0.36, 0.42, s1 - 0.25))
	_set_down(pad, Basis(Vector3.UP, PI / 2.0 + 0.5), k, Vector3(cx + 0.1, 0.18, _spot_z(2) + 0.05))


# The armchair (the owner's "comfy old chair", brown leather), the seat: where the sofa was, facing the TV, its seat
# under the sitting eye. False if the model is missing (the block-out sofa then).
func _build_chair() -> bool:
	var made := _glb("sofa.glb")
	if made == null: return false
	var a := _spot_z(1)
	var k := CHAIR_W / _box_of(made).size.x
	_set_down(made, Basis(Vector3.UP, -0.13), k, Vector3(cx, 0, a + (SOFA_FRONT - SOFA_BACK) / 2.0))   # (not square to the screen)
	return true


# A spot's z (where one stands or sits, SPOTS: metres back from the glass).
func _spot_z(i: int) -> float:
	return tv_at.z - float(SPOTS[i][1])


# ------------------------------------------------------------------------------------------------ Neon's places

# The void's: its eye the catwalk's middle, looking down it; none of it inside the living room's box.
func _place_void() -> void:
	placed_play = false
	_tv_on_top(false)
	pivot.position = Vector3(cx, 1.7, (c0 + c1) / 2.0)
	pivot.rotation.y = 0.0
	pivot.scale = Vector3.ONE
	cloud.seat = VOID_SEAT
	cloud.unit = VOID_SEAT / 500.0
	cloud.rotation.y = PI                       # (its eye looks along +z: down the catwalk)
	cloud.position = Vector3(0, 0, VOID_SEAT)
	cloud.set_over_walls(false)
	cloud.set_turns([] as Array[float] if main.tries.has("neonfront") or hand else VOID_TURNS)   # (tests: neonfront - only before its eye)
	# (owner 2026-12-16: a beam of it comes down onto the room at the end - "aliens beaming down right where we're
	# going" - kept, but not into the room: the room's box, from just inside its edge, is cut out of it)
	var hw := ROOM.x / 2.0 + WALL + 1.6   # (turned: the box round it is wider)
	cloud.cut = AABB(Vector3(cx - hw, -0.3, c1 + 0.05), Vector3(hw * 2.0, ROOM.y + WALL + 0.35, s1 + WALL - c1 + 0.6))
	cloud.refresh()


# The played one's: its eye the visitor's, the pivot at the TV - grown out of it (pivot scale 0 .. 1).
func _place_play() -> void:
	placed_play = true
	_tv_on_top(true)   # (THE SCREEN OVER NEON: wherever Neon goes over the walls, the TV goes over it)
	var eye: Vector3 = _pose()[0]   # (the room's own places: the pivot is turned with the room)
	pivot.position = room_world(tv_at)
	pivot.rotation.y = ROOM_YAW
	pivot.scale = Vector3.ONE * 0.001
	cloud.seat = PLAY_SEAT
	cloud.unit = PLAY_SEAT / 500.0
	cloud.rotation.y = PI
	cloud.position = (eye - tv_at) + Vector3(0, 0, PLAY_SEAT)
	cloud.set_over_walls(true)
	cloud.cut = AABB()
	cloud.set_turns([] as Array[float])   # (grown out of the screen: before the visitor only)
	cloud.refresh()


# ------------------------------------------------------------------------------------------------- the visitor

func _on_landing(p: Vector3, margin := 0.0) -> bool:
	var h: float = room5.ISLAND / 2.0 + margin
	return absf(p.x - cx) < h and absf(p.z - ez) < h


# On the bridge east to the Tower (the living room's edge left behind), up to the Tower's door and through it:
# room7.gd starts Goat Up from here. (It ended half a metre past the shore, before the Tower counted as entered: Goat
# Up was put away there and started again 10 s later - 2026-12-18's walk test.)
func on_bridge(p: Vector3) -> bool:
	return p.y < 1.2 and p.x >= east_x + 0.3 and p.x < shore_x + 6.0 and absf(p.z - side_z) < CAT_W / 2.0 + 0.3


func zone_at(p: Vector3) -> int:
	if p.y > 1.2: return -1
	if p.x > door_x - WALL / 2.0 and _on_landing(p, 0.3): return NEON
	if absf(p.x - cx) < CAT_W / 2.0 + 0.3 and p.z >= c0 and p.z <= c1 + 1.3: return NEON
	var q := room_local(p)
	if absf(q.x - cx) < ROOM.x / 2.0 + WALL + 0.3 and q.z > c1 + WALL / 2.0 and q.z < s1 + 0.5: return NEON
	if p.x >= east_x - 1.7 and p.x < shore_x and absf(p.z - side_z) < CAT_W / 2.0 + 0.3: return NEON
	return -1


func allowed(p: Vector3) -> bool:
	if p.y > 1.2: return false
	var dx := absf(p.x - cx)
	if _on_landing(p, -0.35) or (p.x > door_x and p.x < cx and absf(p.z - ez) < DOOR.x / 2.0 - 0.3):   # the landing (and in from the door)
		for r in solid:
			if r.grow(0.35).has_point(Vector2(p.x, p.z)): return false
		return true
	var q := room_local(p)   # (the living room's own places)
	var qx := absf(q.x - cx)
	if q.z > c1 + 0.3 and q.z < s1 - 0.6 and qx < ROOM.x / 2.0 - 0.3:                             # the living room
		if sitting: return false                                                               # (on the sofa)
		var a := _spot_z(1)
		if q.z > a - SOFA_BACK - 0.35 and q.z < a + SOFA_FRONT + 0.35 and qx < SOFA_HALF + 0.35: return false   # (the armchair)
		# (owner 2026-12-19: "make the ball-chair, lamp and side table have no clipping here so we don't get stuck on
		# geometry needlessly" - the bean bag, the armchair's side table and the standard lamp are walked through)
		for r in room_solid:
			if Vector2(q.x - float(r[0]), q.z - float(r[1])).length() < float(r[2]) + 0.3: return false
		return true
	if p.z >= c0 - 0.4 and p.z <= c1 + 1.2 and dx < CAT_W / 2.0 - 0.3: return true                # the catwalk south (its end on the room's floor)
	if p.x >= east_x - 1.6 and p.x <= shore_x + 0.4 and absf(p.z - side_z) < CAT_W / 2.0 - 0.3: return true   # the catwalk east
	return false


# A light's part (main.gd _light_part): all of them this one's.
func light_part(_l: Node3D) -> int:
	return NEON


func busy() -> bool:
	return played or menu or neon_pad


func seated() -> bool:
	return sitting


func seat_eye() -> Vector3:
	return room_world(Vector3(cx, float(SPOTS[1][2]), _spot_z(1)))


# Sitting: the view from the sofa, looking where one likes (main.gd _target_pose).
func seat_pose(yaw: float, pitch: float) -> Array:
	return [seat_eye(), yaw, pitch]


# Beside the sofa (not on it): A sits.
func _by_sofa(p: Vector3) -> bool:
	var a := _spot_z(1)
	if not _in_room(p): return false
	p = room_local(p)
	return not sitting and _in_room(p) and p.z > a - SOFA_BACK - 0.9 and p.z < a + SOFA_FRONT + 0.45 \
			and absf(p.x - cx) < SOFA_HALF + 0.7


func sit() -> void:
	if sitting: return
	sitting = true
	sat_from = main.player_pos
	main.player_pos = room_world(Vector3(cx, 0, _spot_z(1)))
	main.yaw = PI + ROOM_YAW
	main.pitch = -0.1
	main._begin_move(0.9)


func can_leave() -> bool:
	return not busy() and (sitting or (game >= 0 and left_at >= 0.0 and _in_room(main.player_pos)))


# L3 walking: a game just left (put_down) - again within DOUBLE_TAP: closed at once; sitting (the pad not a game's):
# up, back where one stood.
func left_click() -> void:
	if game >= 0 and left_at >= 0.0 and (Time.get_ticks_msec() / 1000.0 - l3_at < DOUBLE_TAP or (not sitting and not busy() and _in_room(main.player_pos))):
		main._say("%s closed" % _title(game), 2.0)
		_stop()
		return
	if not sitting or busy(): return
	sitting = false
	main.player_pos = sat_from
	main._begin_move(0.8)


# X out in the void (not in the living room): Neon's own controls (main.gd _walk).
func neon_can(p: Vector3) -> bool:
	return visible and not played and not neon_pad and not neon.asleep and main.zone == NEON and not _in_room(p) and not hand


func neon_begin(eye: Vector3, yaw: float, pitch: float) -> void:
	neon_pad = true
	neon_eye = [eye, yaw, pitch]


func pose() -> Array:
	if neon_pad: return neon_eye
	var v := _pose()
	return [room_world(v[0]), float(v[1]) + ROOM_YAW, v[2]]


# ... in the room's own places.
func _pose() -> Array:
	if spot >= SPOTS.size():   # (up close: the screen filling the view's width, less the rim; eye level with it)
		var fill := 1.0 - 2.0 * CLOSE_RIM if spot == SPOTS.size() else 1.0
		return [Vector3(tv_at.x, TV_Y, tv_at.z - _width_distance(fill)), PI, 0.0]
	var s: Array = SPOTS[spot]
	var d: float = s[1]
	var eye_y: float = s[2]
	return [Vector3(tv_at.x, eye_y, _spot_z(spot)), PI, -atan2(eye_y - TV_Y, d)]


# How far from the glass the TV takes `fill` of the view's width (or its whole height, in a narrow view).
func _width_distance(fill: float) -> float:
	var cam: Camera3D = main.camera
	var tn := tan(deg_to_rad(cam.fov) / 2.0)
	var vs: Vector2 = main.view_size()
	var aspect := vs.x / maxf(1.0, vs.y)
	return maxf(TV.x / (2.0 * fill * tn * aspect), TV.y / (2.0 * tn))


# R3 (Tab) while played: the next view (main.gd).
func next_view() -> void:
	if not played: return   # (Neon's own controls: R3 is Neon's; the icons: no views)
	spot = (spot + 1) % VIEWS
	_place_play()
	grow = minf(grow, 1.0)
	main._say("%s: %s" % [_title(game), view_name()], 2.0)
	main._begin_move(0.8)


func view_name() -> String:
	if spot < SPOTS.size(): return "from " + SPOTS[spot][0]
	return "up close, a rim of Neon" if spot == SPOTS.size() else "the screen alone (Neon off)"


# On the living room's island.
func _in_room(p: Vector3) -> bool:
	p = room_local(p)
	return p.z > c1 + WALL and p.z < s1 and absf(p.x - cx) < ROOM.x / 2.0 + WALL and p.y < 1.2


# The spot nearest where one stands (the back of the room, the sofa, the cushion); sitting, the sofa.
func _nearest_spot(p: Vector3) -> int:
	if sitting: return 1
	p = room_local(p)
	var best := 0
	for i in SPOTS.size():
		if absf(p.z - _spot_z(i)) < absf(p.z - _spot_z(best)): best = i
	return best


# A in the living room: beside the armchair, sat in it; else the screen - a game left running: back in it; else the
# icons (THE TWO GAMES ON THE ONE SCREEN).
func use(p: Vector3, _yaw: float, _pitch: float) -> bool:
	if not visible or played or menu or not _in_room(p): return false
	if closed != null and not _by_sofa(p): return false   # (neither here: the sign before the TV says what to do)
	if _by_sofa(p):
		sit()
		return true
	spot = _nearest_spot(p)
	_take_screen()
	if game >= 0 and left_at >= 0.0 and _ex(game).pic_w > 0: _play(true)
	return true


# The screen taken: the view on it from the spot nearest where one stands; the pad the icons'.
func _take_screen() -> void:
	menu = true
	menu_let_go = true
	stand_at = main.player_pos
	stand_yaw = main.yaw
	_menu_draw()
	main._begin_move(1.2)


# Given back: where one stood.
func _give_screen() -> void:
	menu = false
	main.player_pos = stand_at
	main.yaw = stand_yaw
	main.pitch = 0.0
	_menu_draw()
	main._begin_move(1.2)


# A game started on the screen (it takes the place of the other); played once its pictures come.
func _start(i: int) -> void:
	if not bought[i]:   # (not on this PC: its Steam page - owner: "link to the Steam page to buy a copy")
		main.have.open_steam(["sg", "grrev"][i])
		return
	if not _ok(i) or not _allowed(i):
		main._say("%s: %s" % [_title(i), _missing(i) if not _ok(i) else "not started in a scripted run"], 3.0)
		return
	if game >= 0 and game != i: _stop()
	game = i
	left_at = -1.0
	if _ex(i).asleep: _ex(i).wake()
	play_wait = menu
	_menu_draw()


# The game closed: the icons back.
func _stop() -> void:
	if game < 0: return
	if played: _play(false)
	if not _ex(game).asleep: _ex(game).sleep()
	game = -1
	play_wait = false
	left_at = -1.0
	grr_played_at = -1
	_menu_draw()


func _title(i: int) -> String:
	return "Space Giraffe" if i == 0 else "Gridrunner Revolution"


# L3 / E (main.gd, the screen ours): Neon's own controls left; a game played left running (LEAVE_KEEP s; L3 again at
# once: closed - left_click); the icons given back (a game starting goes on starting, left running).
func put_down() -> void:
	if neon_pad:
		neon_pad = false
		return
	if played:
		_play(false)
		left_at = t
		l3_at = Time.get_ticks_msec() / 1000.0
		main._say("%s left running" % _title(game), 3.0)
		return
	if menu:
		if game >= 0 and play_wait:
			play_wait = false
			left_at = t
		_give_screen()


func _play(on: bool) -> void:
	if on == played: return
	played = on
	play_wait = false
	if on:
		left_at = -1.0
		_place_play()
		grow = 0.0
		_menu_draw()
	else: _give_screen()


# ------------------------------------------------------------------------------------------------- every frame

func update(delta: float, p: Vector3, pad: Array, hz_: float, zone: int, fade_: float) -> void:
	if closed == null and not bought[0] and not bought[1] and room_node != null:   # (neither: the TV roped off, once)
		var z := tv_at.z - 0.8   # (between the TV and the coffee table)
		closed = load("res://out_of_order.gd").make(room_node, [Vector3(cx - 1.5, 0, z + 0.25), Vector3(cx - 0.5, 0, z), Vector3(cx + 0.5, 0, z), Vector3(cx + 1.5, 0, z + 0.25)],
				Vector3(cx, 0, z - 0.3), PI, "tv", ["sg", "grrev"], "The screen", false, VIS)
		main.closed.append(closed)
	frames += 1
	t += delta
	fade = fade_
	_tests()
	var here := zone == NEON
	var on_shore: bool = zone == REV and main.room7 != null and main.room7.in_hall(p)   # (Revolution's hall: open to the void)
	var at_door: bool = zone == TUBE and p.x > door_x - 9.0 and p.y < 1.2                   # (the tunnel's last metres: the void through its door)
	var near := here or on_shore or at_door
	visible = near or zone == REV or (main.room8 != null and main.room8.warming)   # (room8.gd's warming frames: drawn once at the start)
	_portal(zone)
	var in_room := here and _in_room(p)
	if (played or menu) and not in_room:
		if played: _play(false)
		menu = false
	if not in_room and game >= 0: _stop()   # (the screen's game: closed once its room is left)
	elif in_room and game < 0 and not auto_tried and (main.tries.has("sg") or main.tries.has("grr")):   # (tests: started by itself)
		auto_tried = true
		_start(0 if main.tries.has("sg") else 1)
	if sitting and (not here or main.player_pos.distance_to(room_world(Vector3(cx, 0, _spot_z(1)))) > 0.3): sitting = false   # (warped away)
	hand = _handheld(near)
	if hand != hand_was and not placed_play:   # (THE CHEAP VOID: no copy behind)
		hand_was = hand
		cloud.set_turns([] as Array[float] if hand or main.tries.has("neonfront") else VOID_TURNS)
	var spill := played
	dress.update(delta, p, near)
	_music(delta, here)
	var buttons: int = pad[0]
	var still := [0, 0, 0, 0, 0, 0]
	# Neon: on out here, from the tunnel's last metres and from Revolution's hall - but not behind the screen alone
	var neon_on := neon_ok and (near or fade > 0.0) and not (played and spot == VIEWS - 1)
	if Exhibit.alone: neon_on = false
	if main.tries.has("noneon"): neon_on = false   # (tests: Neon kept off - what it costs, measured)
	if neon_on and neon.asleep: neon.wake()
	elif not neon_on and not neon.asleep:
		neon.sleep()
		neon_told = false
	# (THE CHEAPER CLOUD while Space Giraffe is played - owner 2026-12-17: the cloud kept, the museum at 120: Neon ticked
	# every other frame - 60 of its pictures a second - and the cloud's frames drawn halved, NEON_PLAY_SHOWN: over the
	# walls each one covers the view. Measured: MUSEUM.md "SPACE GIRAFFE AT 90". With a handheld: one frame in HAND_EVERY.)
	var every := HAND_EVERY if hand else 2 if spill or on_shore or deck_cloud else 1
	neon_n += 1
	if not neon.asleep and neon_n % every == 0:
		if not _half_held: cloud.beat(neon.pixels, neon.pic_w, neon.pic_h, delta * every)
		neon.poll()
		neon.volume = 0
		if neon_pad and zone != NEON: neon_pad = false
		var tb: int = buttons | (_neon_test_buttons() if main.tries.has("neonpad") else 0)
		if desk.synth: neon.send_tick(int(desk.synth_pad[0]), desk.synth_pad[1], true, hz_ / every)   # (the panel up: Neon is the visitor's)
		else: neon.send_tick(tb if neon_pad else 0, pad[1] if neon_pad else still, neon_pad, hz_ / every)
		_neon_presets()
		if not _half_held: neon.take(false)
		if main.tries.has("neonhalf"): _half_test()
		if _half_held: neon.states.clear()
		for s in neon.states: cloud.feed(s)
		neon.states.clear()
		if neon.lost: neon.lost = false
	_screen(delta, buttons, pad, hz_, still)
	_tv_film(here and p.z > c0)
	_moods(delta, p, near, played)   # (as it is NOW: _screen may just have begun it - `spill`, from before, put the TV back behind Neon, 2026-12-22)
	_flash_check(p)
	if main.tries.has("neonsweep"): _neon_sweep(delta)
	_prompt(p)


# The screen, once a frame: the icons' pick while it is taken; the game on it (held while a handheld is out: THE
# CHEAP VOID) - its pad while played, its pictures; a game left running closed after LEAVE_KEEP s.
func _screen(_delta: float, buttons: int, pad: Array, hz_: float, still: Array) -> void:
	for i in GAMES.size():   # (only the one on the screen runs)
		if i != game and not _ex(i).asleep: _ex(i).sleep()
	if menu and not played:
		if buttons == 0: menu_let_go = false
		var axes: Array = pad[1]
		var dir := 0
		if (buttons & (1 << JOY_BUTTON_DPAD_LEFT)) != 0 or int(axes[0]) < -20000: dir = -1
		elif (buttons & (1 << JOY_BUTTON_DPAD_RIGHT)) != 0 or int(axes[0]) > 20000: dir = 1
		var now := buttons | ((dir + 2) << 20)
		var pressed := (buttons & ~menu_was) if not menu_let_go else 0
		if dir != 0 and (menu_was >> 20) != dir + 2 and not play_wait:
			pick = posmod(pick + dir, GAMES.size())
			_menu_draw()
		menu_was = now
		if (pressed & (1 << JOY_BUTTON_A)) != 0 and not play_wait: _start(pick)
		elif (pressed & (1 << JOY_BUTTON_B)) != 0: put_down()
	if game >= 0 and left_at >= 0.0 and not played and t - left_at > LEAVE_KEEP:
		_stop()
	if game >= 0 and not hand:
		var ex := _ex(game)
		ex.poll()
		ex.volume = int(255.0 * fade) if played else 0
		var b: int = buttons if played else 0
		if played and (game == 1 or main.tries.has("sggo")): b |= _grr_presses()
		ex.send_tick(b, pad[1] if played else still, played, hz_)
		if ex.lost:
			ex.lost = false
			_stop()
			return
		ex.take(played)
		if play_wait and ex.pic_w > 0 and ex.taken > 30: _play(true)
		if game == 0: _film_frames()
		if main.tries.has("grrpics") and ex.pic_w > 0 and frames % 300 == 0:   # (tests: Revolution's own pictures)
			var path: String = str(main.userdata).path_join("grr_%d.png" % frames)
			ex.picture_image.save_png(path)
			print("grrpics: %dx%d -> %s" % [ex.pic_w, ex.pic_h, path])
	if menu_film.visible and sg_film != null and sg_film.is_playing() and not sg_film.paused:
		menu_vp.render_target_update_mode = SubViewport.UPDATE_ONCE   # (the film behind the icons moves)


# (tests: --x=grr,grrplay with grrgo / grrlevelN - into gameplay past the long load: each press 2 s apart, held 0.2 s.
# grrgo: A eight times (level 1). grrlevelN: A five times to the level select (logo, Play Game, Press to begin ...),
# right N - 1 times along the sheep, A - the owner's level 5 is the last green sheep.)
func _grr_presses() -> int:
	var lv := 0
	for k in main.tries:
		if str(k).begins_with("grrlevel"): lv = int(str(k).trim_prefix("grrlevel"))
	if not main.tries.has("grrgo") and not main.tries.has("sggo") and lv <= 0: return 0   # (sggo: the same for Space Giraffe)
	if grr_played_at < 0: grr_played_at = frames
	var at := frames - grr_played_at - 600
	var hz: float = main.museum_hz   # (main.gd THE MUSEUM'S RATE)
	var step := int(2.0 * hz)
	var presses: Array[int] = []
	if lv > 0:
		for k in 5: presses.append(1)            # (A)
		for k in lv - 1: presses.append(1 << 14)   # (d-pad right)
		presses.append(1)
	else:
		for k in 8: presses.append(1)
	var n := at / step if at >= 0 else -1
	if n >= 0 and n < presses.size() and at % step < int(0.2 * hz):
		if at % step == 0: print("grrgo: %s at frame %d" % ["A" if presses[n] == 1 else "right", frames])
		return presses[n]
	return 0


# Neon's moods: the void's (dark, a slow throb) and the played one's (out of the screen, Space Giraffe's
# colours); back into the screen, then to the void.
func _moods(delta: float, _p: Vector3, near: bool, spill: bool) -> void:
	grow = move_toward(grow, 1.0 if spill else 0.0, delta / GROW)
	if not spill and grow <= 0.0 and placed_play:
		_place_void()
	if placed_play:
		var e := ease(grow, -2.0)
		pivot.scale = Vector3.ONE * maxf(0.001, e)
		if played and game >= 0 and _ex(game).picture_image != null and _ex(game).pic_w > 0 and t >= tint_next:
			tint_next = t + 0.2
			tint_target = _colour_of(_ex(game).picture_image)
		cloud.tint = cloud.tint.lerp(tint_target, minf(1.0, delta * 2.0))
		cloud.saturation = 1.0
		cloud.brightness = PLAY_BRIGHT * e
		cloud.visible = e > 0.002 and not neon.asleep
	else:
		void_k = move_toward(void_k, 1.0 if near else 0.0, delta)
		var throb := 0.55 + 0.45 * pow(0.5 + 0.5 * sin(t * TAU * 0.6), 3.0)
		own_k = move_toward(own_k, 1.0 if neon_pad or desk.synth else 0.0, delta)
		# (its own colours always - owner 2026-12-21: "it looks good with its real colour"; it was tinted violet, 0.3 of
		# its colour kept, but for while it was played)
		cloud.tint = Color(1, 1, 1)
		cloud.saturation = 1.0
		cloud.brightness = VOID_BRIGHT * lerpf(throb, 1.2, own_k) * void_k
		cloud.visible = void_k > 0.002
	cloud.shown = NEON_PLAY_SHOWN if spill else HAND_SHOWN if hand else DECK_SHOWN if deck_cloud else 8
	cloud.mood()


# A game's colour of the moment (its picture's average, its brightest channel to 1; partly white).
func _colour_of(img: Image) -> Color:
	var w := img.get_width()
	var h := img.get_height()
	var sum := Color(0, 0, 0)
	for j in 6:
		for i in 10:
			sum += img.get_pixel(int((i + 0.5) * w / 10.0), int((j + 0.5) * h / 6.0))
	sum /= 60.0
	var m := maxf(0.05, maxf(sum.r, maxf(sum.g, sum.b)))
	return Color(1, 1, 1).lerp(Color(sum.r / m, sum.g / m, sum.b / m), 0.6)


func _prompt(p: Vector3) -> void:
	prompt = ""
	about = ""
	if neon_pad:
		prompt = "Neon's own controls\n{LEAVE} Close"
	elif played:
		prompt = "%s (%s)\n{R3} Another view\n{LEAVE} Close" % [_title(game), view_name()]
	elif menu:
		if not play_wait: about = ["sg", "grrev"][pick]
		prompt = ("%s is starting...\n{LEAVE} Close" % _title(game)) if play_wait else "The screen\n{DPAD} Pick a game\n{A} Play it\n{B}{LEAVE} Close"
	elif sitting:
		prompt = "In the armchair\n{A} The screen\n{LEAVE} Leave"
	elif _by_sofa(p):
		prompt = "The armchair\n{A} Sit down"
	elif _in_room(p) and visible:
		if closed != null: prompt = ""   # (the sign's)
		elif game >= 0 and left_at >= 0.0: prompt = "%s is still running\n{A} Back to it\n{LEAVE} Close now\nCloses in %d s" % [_title(game), int(ceil(LEAVE_KEEP - (t - left_at)))]
		else: prompt = "Space Giraffe, Gridrunner Revolution\n{A} Choose a game"
	elif neon_can(p):
		if main.inventory.items.is_empty() and not main.vita._aimed(p): about = "neon"   # (the whole void is its spot: {Y} there is the handhelds' once one is carried)
		prompt = "{X} Neon's presets and the music"


# A handheld (the Pocket PC, the iPad, the Vita) in the visitor's hands out here.
func _handheld(near: bool) -> bool:
	if played or not near: return false
	for h in [main.ipad_carry, main.vita, main.pocketpc]:
		if h != null and h.held: return true
	return false


# The TV: the game's pictures once they come; till then (and with a handheld out: the game held) the icons, Space
# Giraffe's film dimmed behind them. The film plays only while the visitor is out past the landing (Theora is decoded
# on the CPU) and no handheld is out.
func _tv_film(in_view: bool) -> void:
	var showing := game >= 0 and _ex(game).pic_w > 0 and not hand and not play_wait or played
	if showing: _tv(_ex(game).picture, Color(1, 1, 1))
	else: _tv(menu_vp.get_texture(), Color(1, 1, 1))
	menu_film.visible = sg_film != null
	if sg_film == null: return
	# (only where it can be seen - its picture was decoded, 3 - 4 ms of each Deck frame, looking the other way too)
	var run: bool = not showing and visible and in_view and not hand and Geom.in_view(main.look_cam(), tv_glass) \
			and (not deck_cloud or main.camera.global_position.distance_to(tv_glass.global_position) < FILM_NEAR)
	if run and not sg_film.is_playing(): sg_film.play()
	if sg_film.is_playing(): sg_film.paused = not run
	if sg_film.is_playing() and menu_film.texture != sg_film.get_video_texture(): menu_film.texture = sg_film.get_video_texture()


# (--x=sg,sgfilm) Space Giraffe's pictures saved for its film: every 2nd new one, from 10 s after they come, into
# Museum\film\space_giraffe\film_NNNN.png (tools/museum/film_sg.ps1 makes the film).
func _film_frames() -> void:
	if not main.tries.has("sgfilm") or film_saved >= SG_FILM_FRAMES or sg.picture_image == null: return
	if sg.taken < 600 or sg.taken == film_last: return
	film_last = sg.taken
	if sg.taken % 2 != 0: return
	var dir := Paths.at("Museum/film/space_giraffe")
	if film_saved == 0: DirAccess.make_dir_recursive_absolute(dir)
	sg.picture_image.save_png(dir.path_join("film_%04d.png" % film_saved))
	film_saved += 1
	if film_saved % 100 == 0 or film_saved == SG_FILM_FRAMES: print("sgfilm: %d of %d frames" % [film_saved, SG_FILM_FRAMES])
	if film_saved == SG_FILM_FRAMES: FileAccess.open(dir.path_join("done.txt"), FileAccess.WRITE).store_string("done\n")


# The void's music: out here (the part's fade); quiet while something is played or held here.
func _music(delta: float, here: bool) -> void:
	var want := fade if here and not played and not hand and not main.tries.has("nomusic") else 0.0
	desk.update(delta, here, want)   # (the look, the panel, the music: TxK's theme, or the visitor's pick, or the PC's sound)
	music = desk.player.player
	music_k = desk.player.level()
	desk.prompt = "Neon\n{STICK} Play it\n{X} Hide the panel"


# Neon's presets, the desk's side: how many there are (its grid), the saved one given to each run of Neon, the
# clock's changes.
func _neon_presets() -> void:
	desk.neon_count = int(cloud.last.get("count", 0))
	if desk.neon_count <= 0: return
	if not neon_told:
		neon_told = true
		neon_next = t + float(int(desk.look.neon_auto))
		if int(desk.look.neon_preset) >= 0: neon.command(1, int(desk.look.neon_preset))
	if int(desk.look.neon_auto) > 0 and t >= neon_next:
		neon_next = t + float(int(desk.look.neon_auto))
		_neon_random()


# (tests: --x=voidlook5,neonsweep,novsync - every preset in turn: the GPU's ms with it, what it draws (neon_cloud.gd census);
# --x=sweepfromN,sweeptoN: a part of them; sweeponly_71_8: those, 2.5 s each at Neon's own colours, a picture of each into
# --userdata)
const SWEEP_SETTLE := 0.3
const SWEEP_TIME := 0.65
var sweep_i := -1
var sweep_t := 0.0
var sweep_gpu := 0.0
var sweep_n := 0
var sweep_lum := 0.0
var sweep_lums := 0
func _neon_sweep(delta: float) -> void:
	if frames < 260 or desk.neon_count <= 0: return
	var first := 0
	var stop := desk.neon_count as int
	for x in main.tries:
		if (x as String).begins_with("sweepfrom"): first = int((x as String).substr(9))
		if (x as String).begins_with("sweepto"): stop = mini(stop, int((x as String).substr(7)))
	var only: Array = []
	for x in main.tries:
		if (x as String).begins_with("sweeponly_"): only = Array((x as String).substr(10).split("_")).map(func(o): return int(o))
	var long := 2.5 if not only.is_empty() else SWEEP_TIME
	if not only.is_empty():
		own_k = 1.0
		if sweep_i >= 0 and sweep_t > 0.8 and frames % 8 == 0:   # (how bright it is: a moving show's pictures alone mislead)
			var im := get_viewport().get_texture().get_image()
			im.resize(16, 9, Image.INTERPOLATE_TRILINEAR)
			for y in 9:
				for x in 16: sweep_lum += im.get_pixel(x, y).srgb_to_linear().get_luminance() / 144.0
			sweep_lums += 1
		stop = only.size()
	sweep_t += delta
	if sweep_i >= 0 and sweep_t > SWEEP_SETTLE:
		sweep_gpu += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
		sweep_n += 1
	if sweep_i >= 0 and sweep_t < long: return
	if sweep_i >= 0:
		if not only.is_empty(): get_viewport().get_texture().get_image().save_png(main.userdata.path_join("preset_%d.png" % only[sweep_i]))
		if sweep_lums > 0: print("neonsweep: preset %d light %.4f" % [only[sweep_i], sweep_lum / sweep_lums])
		sweep_lum = 0.0
		sweep_lums = 0
		print("neonsweep: %d (now %s) gpu %.3f ms over %d frames, covers %.1f, %d drawn, %s" % [sweep_i, str(cloud.last.get("preset", "?")), sweep_gpu / maxi(1, sweep_n), sweep_n, cloud.cover, cloud.drawn, cloud.census])
	sweep_i = first if sweep_i < 0 else sweep_i + 1
	if sweep_i >= stop:
		print("neonsweep: done, %d presets" % desk.neon_count)
		get_tree().quit()
		return
	neon.command(1, sweep_i if only.is_empty() else only[sweep_i])
	cloud.census = "due"
	sweep_t = 0.0
	sweep_gpu = 0.0
	sweep_n = 0


func _neon_random() -> void:
	if desk.neon_count <= 0: return
	var n: int = randi() % desk.neon_count
	if n == int(cloud.last.get("preset", -1)): n = (n + 1) % desk.neon_count
	neon.command(1, n)


# The iPad's screen lights its place on the table while it lies there (a game on it: its own colours).
# (tests: --x=neonpad - X at frame 400 out in the void; then A, a stick and a trigger now and then for Neon; L3 at 1500)
func _neon_test_buttons() -> int:
	if frames == 400 and neon_can(main.player_pos): neon_begin(main.camera.global_position, main.yaw, main.pitch)
	if frames == 1500 and neon_pad: put_down()
	if frames % 150 == 0: print("neonpad: frame %d own %s preset %s prompt '%s' busy %s" % [frames, str(neon_pad), str(cloud.last.get("preset", "?")), prompt, str(busy())])
	if not neon_pad: return 0
	return (1 << JOY_BUTTON_A) if (frames / 45) % 4 == 0 else (1 << JOY_BUTTON_DPAD_RIGHT) if (frames / 45) % 4 == 2 else 0


func _tests() -> void:
	# (tests: --x=neonplay - Neon out of the screen as if played (no Space Giraffe needed), from spot N: neonplay1)
	for i in SPOTS.size():
		var k := "neonplay" if i == 0 else "neonplay%d" % i
		if main.tries.has(k) and frames == 400:
			spot = i
			main.player_pos = room_world(Vector3(tv_at.x, 0, _spot_z(i)))
			played = true
			stand_at = main.player_pos
			stand_yaw = PI + ROOM_YAW
			_place_play()
			main._begin_move(1.2)
	if main.tries.has("neonback") and frames == 900: _play(false)   # (... and sucked back in)
	# (tests: --x=warp15,voidlookN - stood at a place, looking at something, from frame 200: 0 the landing from the
	# door, 1 - 3 a column and its panel, 4 the boards, 5 down the catwalk, 6 the room from the catwalk's end, 7 the
	# room from its north, 8 its wall from the east, 9 the games before the TV, 10 the bridge from its start, 11 the
	# room from the bridge, 12 the room from above its north-east)
	var tv_w := room_world(tv_at)
	var looks := [[Vector3(door_x + 0.8, 0, ez), table_at(1)], [table_at(0) + Vector3(-2.3, 0, 0.9), table_at(0) + Vector3(0, 0, -0.5)],
		[table_at(1) + Vector3(-2.4, 0, 0.5), table_at(1) + Vector3(0, 0, 0.5)], [table_at(2) + Vector3(-2.3, 0, -0.9), table_at(2) + Vector3(0, 0, 0.5)],
		[Vector3(cx - 1.4, 0, ez - 3.6), Vector3(cx - 1.4, 1.3, ez - 7.0)], [Vector3(cx, 0, c0 - 1.5), Vector3(cx, 1.0, c1)],
		[Vector3(cx, 0, c1 - 4.0), tv_w], [room_world(Vector3(cx + 0.6, 0, c1 + 1.6)), tv_w],
		[room_world(Vector3(cx + 3.2, 0, tv_at.z - 3.4)), room_world(Vector3(cx - 3.8, 1.2, tv_at.z - 2.2))],
		[room_world(Vector3(cx + 0.2, 0, tv_at.z - 2.3)), room_world(Vector3(cx + 0.7, 0.0, tv_at.z - 0.6))],
		[Vector3(east_x + 0.5, 0, side_z), Vector3(shore_x, 1.5, side_z)], [Vector3(east_x + 12.0, 0, side_z), room_world(Vector3(cx, 1.0, tv_at.z - 3.0))],
		[Vector3(east_x + 3.0, 0, side_z), Vector3(east_x + 14.0, -1.5, side_z - 6.0)],
		[room_world(Vector3(cx - ROOM.x / 2.0 + 1.9, 0, s1 - 1.8)), room_world(Vector3(cx - ROOM.x / 2.0 + 0.3, 0.7, s1 - 0.3))],   # (13: the guitar's corner)
		[Vector3(door_x + 2.0, 0, ez), Vector3(door_x - 4.0, 1.4, ez)]]   # (14: back into the tunnel through its door's portal)
	for i in looks.size():
		if main.tries.has("voidlook%d" % i) and frames >= 200 and frames < 204:
			var from: Vector3 = looks[i][0]
			var to: Vector3 = looks[i][1]
			from.y = 0.0
			main.player_pos = from
			main.yaw = atan2(-(to.x - from.x), -(to.z - from.z))
			main.pitch = atan2(to.y - main.EYE, Vector2(to.x - from.x, to.z - from.z).length())
	if main.tries.has("sofa") and frames == 300: sit()   # (tests: --x=warp20,sofa - sat on the sofa at frame 300)
	for v in range(1, VIEWS):   # (tests: --x=neonplay,viewN - R3 pressed N times, at frame 700)
		if main.tries.has("view%d" % v) and frames == 700:
			for k in v: next_view()
	if main.tries.has("allard") and frames >= 300 and frames < 380:   # (tests: walked in off the catwalk: the flash)
		main.player_pos = Vector3(cx, 0, c1 - 1.0 + (frames - 300) * 0.03)
		main.yaw = PI
	for k in ["sgplay", "grrplay"]:   # (with --x=sg / grr: the game played, once its pictures come)
		if main.tries.has(k) and frames >= 900 and not played and not sg_tried and game >= 0 and _ex(game).pic_w > 0:
			sg_tried = true
			print("%s: played at frame %d" % [k, frames])
			spot = 0
			main.player_pos = room_world(Vector3(tv_at.x, 0, _spot_z(0)))
			_take_screen()
			_play(true)
	if main.tries.has("tvmenu"):   # (tests: --x=warp16,tvmenu - the screen taken at 300, right at 420 (Revolution picked);
		# with grr: A at 540 (started from the icons))
		if frames == 300: use(main.player_pos, main.yaw, main.pitch)
		if frames == 420: pick = 1
		if frames == 420: _menu_draw()
		if frames == 540 and main.tries.has("grr"): _start(pick)
		if frames == 540 and main.tries.has("sg"): _start(0)   # (sg: Space Giraffe so, and at 1100 the next view - THE SCREEN OVER NEON by the menu's way)
		if frames == 1100 and main.tries.has("sg"): next_view()
		if frames == 1200 and main.tries.has("sgstop"): _stop()   # (closed: "reaped" in the log)
		if frames % 120 == 0: print("tvmenu: frame %d menu %s pick %d game %d wait %s played %s left %.1f prompt '%s'" % [frames, str(menu), pick, game, str(play_wait), str(played), left_at, prompt])
	if main.tries.has("neondrum"):   # (tests: warp17 - by the Tower's door with Neon on, then just inside, turning: <userdata>/drum_N.png)
		if frames == 800:
			main.warp_to(["in the drum", Vector3(main.room7.hx0 + 1.5, 0, main.room7.zd), PI / 2.0, 0.0])
			void_k = 1.0
		if frames > 800:
			void_k = 1.0   # (Neon held at its full light: none of it may show in here)
			cloud.visible = true
			main.yaw = deg_to_rad(90.0 + 90.0 * int((frames - 801) / 40))
			if (frames - 801) % 40 == 30:
				print("neondrum: %d Neon %s, seen %s, %s" % [(frames - 801) / 40, "off" if neon.asleep else "on", str(cloud.is_visible_in_tree()), half.state_text()])
				main.get_viewport().get_texture().get_image().save_png(main.userdata.path_join("drum_%d.png" % ((frames - 801) / 40)))
			if frames > 965: main.get_tree().quit()
	if main.tries.has("voidwalk") and frames >= 200:   # (tests: the whole walk - the landing, the catwalk, the living room, east to the shore; 3 m a second)
		var path := [Vector3(door_x + 0.6, 0, ez), Vector3(cx, 0, ez), Vector3(cx, 0, c1 + 1.0), Vector3(east_x - 1.0, 0, side_z), Vector3(shore_x + 2.0, 0, side_z)]
		var d := (frames - 200) * 0.05
		for i in path.size() - 1:
			var leg: float = (path[i] as Vector3).distance_to(path[i + 1])
			if d <= leg or i == path.size() - 2:
				main.player_pos = (path[i] as Vector3).lerp(path[i + 1], clampf(d / leg, 0.0, 1.0))
				main.yaw = main._yaw_to(path[i], path[i + 1])
				break
			d -= leg
		if frames % 120 == 0: print("voidwalk: frame %d at %s  zone %d  Neon %s  hand %s  portal %.2f" % [frames, str(main.player_pos), main.zone, "off" if neon.asleep else "on", str(hand), back_k])


# (tests: --x=warp15,voidlook6,neonhalf - at frame 900 Neon held as it is, and the same moment drawn both ways:
# <userdata>/neon_full.png, neon_half.png)
var _half_held := false
var _half_t := 0
func _half_test() -> void:
	if frames < 900: return
	_half_held = true
	_half_t += 1
	t = 100.0   # (the throb and what floats, held)
	if _half_t == 2: half.set_on(false)
	if _half_t == 60: main.get_viewport().get_texture().get_image().save_png(main.userdata.path_join("neon_full.png"))
	if _half_t == 61: half.set_on(true)
	if _half_t == 121: half.set_on(false)
	if _half_t == 180: main.get_viewport().get_texture().get_image().save_png(main.userdata.path_join("neon_full2.png"))
	if _half_t == 120:
		main.get_viewport().get_texture().get_image().save_png(main.userdata.path_join("neon_half.png"))
		print("neonhalf: preset %s, %s" % [str(cloud.last.get("preset", "?")), half.state_text()])
	if _half_t == 181: main.get_tree().quit()


func close() -> void:
	neon.close()
	desk.close()
	sg.close()
	grr.close()


func state_text() -> String:
	return "room 6: Neon %s   Space Giraffe %s%s   Neon grown %.2f, the void's %.2f%s%s   music %s" % [
		"off" if neon.asleep else "on, %d pictures" % neon.taken,
		"not here" if not sg_ok else ("off" if sg.asleep else "on, %d pictures" % sg.taken) + ("   Revolution off" if grr.asleep else "   Revolution on, %d pictures" % grr.taken), " (played)" if played else "",
		grow, void_k, "   sitting" if sitting else "", "   a handheld: the cheap void" if hand else "",
		"none" if music == null else ("%.0f dB" % music.volume_db if music.playing else "quiet")]
