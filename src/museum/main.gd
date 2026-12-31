# The museum (spikes, 2026-12-15): a white hall of exhibits, each a game played by retro8.exe (exhibit.gd,
# src/exhibit.h):
# - THE SCREENS (screen.gd; the list `screens`): THE WALL, a 50-foot screen with Gridrunner on it - its picture
#   lights the room - and the room's games on medium screens along the west flowing wall (ROOM), each with its
#   mark on the floor: stand on it a moment and its game starts, A / E = pick up the pad;
# - THE LAWN: Hover Bovver as the floor, in voxels (lawn.gd) - you mow it in first person.
# Everything is built here in code for now (the hall's shapes become scenes to edit once the ideas hold).
#
# - THE WAY IN (labyrinth.gd): the museum begins inside 3D Labyrinth - the game itself, then its corridor in real
#   3D and a door into the hall's back wall. Esc / Start skips it; a test that places the visitor has none.
# Walk: left stick / WASD, look: right stick / mouse (the stick's up / down inverted: invert_pad - the owner's way;
# an option once there are menus).
# The wall - at its mark: A / E = pick up the pad (the hall's lights go down, the view drifts in to a seat). Playing:
# click the right stick / Tab = the next seat (SEATS), click the left stick / E = put the pad down.
# The lawn - on it: A / E = mow. A fresh lawn (the game's start state: level 1) and you are the mower's rider: the
# left stick drives (by where you look), the right stick looks, click the right stick / Tab = seen from above and
# back, click the left stick / E = get off.
# The house (the game's scene where the mower is borrowed) is a picture on the flowing wall beside the lawn: with
# nobody mowing the game loops that scene there; while mowing, the view turns to it whenever the game goes there
# (a mower lost, the next lawn).
# F3 = the links' figures. Back (pad) / Esc = the museum's menu (museum_menu.gd: resume, warp to a room, the test
# areas - the stands, their Esc back here - options, quit).
# Tests (after "--"; with --quit-after or --shot no pad, key or mouse of the owner's is read):
#   --wall=<retro8 id> --auto-play --play=N (screen N of the list played) --auto-lawn --seat=N --lawn-view=N --pos=x,z[,yaw]
#   --auto-intro (the way in walked by itself) --x=nointro
#   --shot=<file.png> --shot-frame=N --quit-after=N --userdata=<dir> --x=noroom,noloops,allfilms,lawnawake,...
#   --x=menu (the menu open), menuN (on its Nth page), warpN (to the Nth warp place), standN (the Nth stand, back by itself)
#   --x=effectsN (0 low, 1 medium, 2 high), alllamps (no lights' keeper), threespots (the gallery as it was),
#   climb (up the stairs at a walk from frame 300), prof (the zone's parts' times), nexttrack (room4.gd: a track change)
#   nolamps / noshadow / nowalllamps / noscreenlamps / nohalllamps / noaccentspots / nowashes / lightcount (what lights cost)
extends Node3D
const Paths := preload("res://paths.gd")
const Starter := preload("res://starter.gd")
const SteamWatch := preload("res://steam_watch.gd")   # (what Steam thinks is running)
const SyncNudge := preload("res://sync_nudge.gd")   # (the Steam Deck's logs sent at once)

# (loaded by path: the project runs without Godot's editor ever having indexed it)
const Look := preload("res://look.gd")
const Ui := preload("res://ui.gd")
const SteamGames := preload("res://steam_games.gd")
const PromptStack := preload("res://prompt_stack.gd")
const Exhibit := preload("res://exhibit.gd")
const Lawn := preload("res://lawn.gd")
const HallSet := preload("res://hall_set.gd")
const Screen := preload("res://screen.gd")
const Labyrinth := preload("res://labyrinth.gd")
const Room2 := preload("res://room2.gd")
const Reader := preload("res://reader.gd")
const Boards := preload("res://boards.gd")
const Room3 := preload("res://room3.gd")
const Room4 := preload("res://room4.gd")
const Room5 := preload("res://room5.gd")
const Room6 := preload("res://room6.gd")
const Room7 := preload("res://room7.gd")
const Room8 := preload("res://room8.gd")
const Vita := preload("res://vita.gd")
const PocketPc := preload("res://pocketpc.gd")
const IpadCarry := preload("res://ipad_carry.gd")
const Inventory := preload("res://inventory.gd")
const About := preload("res://about.gd")
const ControlsCard := preload("res://controls_card.gd")
const GuideBook := preload("res://guide_book.gd")
const ComeBack := preload("res://come_back.gd")
const VrTrial := preload("res://vr.gd")
const MuseumMenu := preload("res://museum_menu.gd")

const WALL_PORT := 47800
const WALL_VERSIONS_PORT := 47810   # the wall's versions' links: this + their place in WALL_GAMES
# THE WALL'S GAMES (owner 2026-12-15: "any of the Gridrunner or Matrix games ... cycle them on X"): year, title, id.
# The one the museum starts with (wall_game) comes first, the rest follow in this order.
const WALL_GAMES := [["1982", "GRIDRUNNER  (VIC-20)", "gridrunner_vic20_native"], ["1982", "GRIDRUNNER  (Commodore 64)", "gridrunner_c64_native"],
	["1983", "GRIDRUNNER  (Atari 8-bit)", "gridrunner_a8_native"], ["1983", "MATRIX  (VIC-20)", "matrix_vic20_native"],
	["1983", "MATRIX  (Commodore 64)", "matrix_c64_native"], ["1986", "MATRIX  (C16 / Plus/4)", "matrix_c16_native"]]
const LAWN_PORT := 47801
const LAB_PORT := 47802
const DOOR_W := 1.5                # the door in the back wall (the way in: labyrinth.gd)
const DOOR_H := 2.3
const HALL_W := 44.0            # metres, across (x)
const HALL_L := 64.0            # along (z): the screen's wall at -32
const HALL_H := 16.0
const NAVE := 11.5              # the nave's half width: the piers' line (the overhaul's plan: _build_hall)
const AISLE_H := 7.5            # the aisles' soffit
const CROSS_Z0 := 1.0           # the crossing (the lawn's): from wall to wall, the full height
const CROSS_Z1 := 23.0
const GRID_ORANGE := Color(1.0, 0.3, 0.06)   # the roof grid's neon: Gridrunner's grid ...
# The wall shows the part of its game's picture the game uses (owner 2026-12-15: "a better crop ... off centre
# with lots of wasted black space at the bottom" - Gridrunner VIC-20 leaves the picture's right 4% and a fifth of
# its height empty), and has that part's shape; never stretched. Another game (--wall): its whole picture, black
# beside it.
const WALL_CROP := Rect2(-0.012, 0.058, 0.985, 0.816)   # of gridrunner_vic20_native's picture: from, size
const SCREEN_W := 16.6
const SCREEN_H := SCREEN_W * 3.0 / 4.0 * 0.816 / 0.985
const SCREEN_BOTTOM := 0.9
const SCREEN_Z := -HALL_L / 2.0 + 0.06
const PLAY_SPOT := Vector3(0, 0, SCREEN_Z + 17.0)
const LAWN_AT := Vector3(0, 0, 11.4)   # the lawn's middle
const LAWN_CELL := 0.48         # metres a screen character: the figures a little larger than life
const EYE := 1.7
const ENTER_AT := Vector3(0, 0, HALL_L / 2.0 - 4.5)   # where the way in leaves the visitor
const WAIT_USEC := 6500         # how long a frame waits for its picture before showing the last one
const GRID_X := 3               # the screen's light: one lamp per cell of the picture (3 x 2 - 4 x 3, twelve lamps
const GRID_Y := 2               # reaching the whole hall, cost 0.6 ms a frame: the performance pass, 2026-12-18)

enum Play { NONE, SCREEN, LAWN }
# THE MUSEUM IN PARTS (owner 2026-12-16: "only the room we're in has the videos / machines / sound playing, everything
# else is switched off"): HALL = the way in, the hall and the Sheep in Space corridor; ROOM2 = the second room (and the
# corridor to the bedroom); ST = the bedroom (and the corridor to the stairs); TEMPEST = from the stairs up. Only the
# visitor's part runs its games, films, lawn and music; in ST and TEMPEST the hall and the second room are hidden too.
enum Zone { HALL, ROOM2, ST, TEMPEST, TUBE, POCKET, GRID, NEON, REV, HOLO }   # (TUBE room5.gd: the way down from the Tempest Zone; POCKET, GRID: no longer used (the long room, the Gridrunner++ room - 2026-12-18); NEON room6.gd: the void; REV room7.gd: the far shore, the Tower; HOLO room8.gd: the corridor, the arcade, the holodeck)
const FOG_DENSITY := 0.015          # the Tempest Zone's volumetric fog (_fog)
const ZONE_SETTLE := 0.3            # seconds a new part must hold before the switch (no flapping on a doorstep)
const ZONE_FADE := 1.0              # seconds a part's sound takes to fade out (then it is switched off) and back in

# The other wall games' parts (measured 2026-12-15 from each game's own pictures, --x=walldump with --auto-play:
# the used part + a little margin, grown to the screen's shape - never stretched). Their pictures are used
# edge to edge, so the screen's shape leaves a thin black band at the sides.
const WALL_CROPS := {
	"gridrunner_vic20_native": WALL_CROP,
	"gridrunner_c64_native": Rect2(-0.012, 0.077, 1.019, 0.844),   # used: x 0.000-0.995, y 0.090-0.908
	"gridrunner_a8_native": Rect2(-0.012, 0.077, 1.019, 0.844),    # used: x 0.000-0.995, y 0.147-0.851
	"matrix_vic20_native": Rect2(-0.020, 0.069, 1.039, 0.860),     # used: x 0.000-0.998, y 0.081-0.918
	"matrix_c64_native": Rect2(-0.016, 0.078, 1.017, 0.843),       # used: x 0.001-0.984, y 0.090-0.908
	"matrix_c16_native": Rect2(-0.054, 0.043, 1.102, 0.913),       # used: x 0.001-0.994, y 0.055-0.944
}
var wall_game := "gridrunner_vic20_native"
var userdata := ""
var auto_play := false
var auto_lawn := false
# The stress test (--stress=N [--stress-size=WxH] [--stress-game=id]): N more games, each on a screen of its own in
# the middle of the hall, none played - how many the hall carries (docs/museum/MUSEUM.md has the figures).
var stress_n := 0
var stress_size := ""
var stress_game := "gridrunner_c64_native"
var stress: Array = []
var stress_got := PackedInt32Array()
var stress_from_frame := 0
var stress_from_usec := 0
# SLEEPING SCREENS (owner 2026-12-15: two or three live games are the hall's limit): a screen shows a recorded loop
# of its game (Museum\loops\<game id>.ogv, made by record.bat - the CRT look and the sound in it) and no game runs,
# until the visitor starts it with A on its mark (screen.gd has the rule).
# The lawn sleeps too: its floor is drawn from a kept copy of the game's state (the start lawn - or, with a game left
# paused, that game as it stood), the house and the lawn's screen from kept pictures; no game runs. Within
# LAWN_WAKE_AT of the lawn's middle the game is started (and loops its house scene, as before); LAWN_SLEEP_AFTER
# seconds beyond LAWN_SLEEP_AT with nobody mowing it is closed - a paused game saved first (state 2) and loaded
# again at the next waking. The kept copies are made the first time the lawn is up (the game's userdata folder).
const LAWN_WAKE_AT := 15.0
const LAWN_SLEEP_AT := 20.0
const LAWN_SLEEP_AFTER := 20.0
var lawn_kept := PackedByteArray()  # the state the sleeping lawn is drawn from
var lawn_start_kept := PackedByteArray()   # ... the start lawn's
var lawn_away := 0.0
var lawn_fresh := false             # the start state just loaded: its lawn is the one to keep
var lawn_sleep_in := -1             # frames to the sleep (a paused game's save going out first)
var house_keep: Image               # the house's picture for the sleeping lawn: the scene whole and settled
var house_most := 0                 # ... the most house cells seen, and for how many frames
var house_most_frames := 0
var lawn_screen_keep: Image         # the lawn's screen for it: the start lawn
# THE EXHIBITS LIST (2026-12-15): every game on a screen is a Screen (screen.gd) in `screens` - the big wall first,
# then the room's screens on the west side (six along the flowing wall, two on the outer wall at each end of it), in the order of their years (ROOM). The hall carries
# LIVE_MAX running games (the lawn's among them): a screen is woken at its mark only while there is one to spare -
# the furthest idle one is closed to make room.
const LIVE_MAX := 3
const FILMS_MAX := 6                 # the room's films playing at once: the nearest in front of the visitor
const SCREEN_PORT := 47830          # the medium screens' links: this + their place in ROOM
const ROOM := [                     # year, title, retro8's id, the picture's black left to the wall (, dim: a mostly white picture)
	["1981", "DEFLEX V", "deflex_v_vic20_native", false],
	["1982", "ABDUCTOR", "abductor_vic20_native", false],
	["1982", "DEFENDA", "defenda_vic20_native", false],
	["1982", "BLITZKRIEG", "blitzkrieg_vic20_native", false],
	["1983", "HEADBANGERS HEAVEN", "headbangers_heaven_zx_native", true],
	["1983", "LASER ZONE", "laser_zone_c64_native", false],
	["1982", "TRAXX", "traxx_vic20_native", false],
	["1983", "ATTACK OF THE MUTANT CAMELS", "amc_a8_native", false],   # (the Atari 8-bit's first: owner 2026-12-20)
	["1983", "ROX 64", "rox_64_c64_native", false],
	["1984", "METAGALACTIC LLAMAS BATTLE AT THE EDGE OF TIME", "metagalactic_llamas_c64_native", false],
	["1984", "REVENGE OF THE MUTANT CAMELS", "rmc_c64_native", false],
	["1984", "HELLGATE", "hellgate_c64_native", false],
	["1982", "RATMAN", "ratman_vic20_native", false, 0.45],   # (owner 2026-12-20: "add Ratman ... as the last game" - last here, out of the years' order; its white field turned down as Deflex V's)
]
# A SCREEN'S VERSIONS (owner 2026-12-20: "the option to pick some alternate versions ... on the play spot, press X"):
# by a screen's game (ROOM's, room2.gd GAMES'), its versions - year, title, id (, dim: a mostly white picture, glass
# and lamps turned down), the first the one the museum starts with. Their links past the screens' own: VERSIONS_PORT.
const VERSIONS := {
	"deflex_v_vic20_native": [["1981", "DEFLEX V  (VIC-20)", "deflex_v_vic20_native", 0.45],   # (both white pages: harsh -
		["1982", "SUPER DEFLEX  (ZX Spectrum)", "super_deflex_zx_native", 0.45]],                # Super Deflex's, owner 2026-12-18)
	"laser_zone_c64_native": [["1983", "LASER ZONE  (Commodore 64)", "laser_zone_c64_native"],
		["1983", "LASER ZONE  (VIC-20)", "laser_zone_vic20_native"]],
	"voidrunner_c16_native": [["1987", "VOIDRUNNER  (C16 / Plus/4)", "voidrunner_c16_native"],
		["1987", "VOIDRUNNER  (Commodore 64)", "voidrunner_c64_native"]],
	"defenda_vic20_native": [["1982", "DEFENDA  (VIC-20)", "defenda_vic20_native"],   # (one game: the launcher's tile)
		["1982", "ANDES ATTACK  (VIC-20)", "andes_attack_vic20_native"]],
	"amc_a8_native": [["1983", "ATTACK OF THE MUTANT CAMELS  (Atari 8-bit)", "amc_a8_native"],   # (the Atari's first - owner 2026-12-20)
		["1983", "ATTACK OF THE MUTANT CAMELS  (Commodore 64)", "amc_c64_native"]],
	"rox_64_c64_native": [["1983", "ROX 64  (Commodore 64)", "rox_64_c64_native"],   # (one game: the launcher's tile)
		["1982", "ROX III  (VIC-20)", "rox_iii_vic20_native"]],
	"metagalactic_llamas_c64_native": [["1984", "METAGALACTIC LLAMAS BATTLE AT THE EDGE OF TIME  (Commodore 64)", "metagalactic_llamas_c64_native"],
		["1983", "METAGALACTIC LLAMAS BATTLE AT THE EDGE OF TIME  (VIC-20)", "metagalactic_llamas_vic20_native"]],
	"hellgate_c64_native": [["1984", "HELLGATE  (Commodore 64)", "hellgate_c64_native"],
		["1984", "HELLGATE  (VIC-20)", "hellgate_vic20_native"]],
}
const VERSIONS_PORT := 47910        # (to 47929: clear of the others - 47905-47907 the VR stands, 47984 on Sunshine's)
var versions_port := VERSIONS_PORT
var screens: Array = []             # of Screen
var wall_screen: Screen             # screens[0]: the big wall
var play_screen: Screen             # the one being played (play == Play.SCREEN)
var asked_screen: Screen            # A pressed on its mark: its game is starting - the pad is picked up when it is on
var play_index := 0                 # (tests: --play=N, the screen --auto-play plays)
var floor_shows: Texture2D
var tries := PackedStringArray()    # (measuring: parts switched off - --x=notrees,noshadow,...)
var lab: Labyrinth                  # the way in (3D Labyrinth, then its corridor and door)
var auto_intro := false             # (tests: --auto-intro, the way in walked by itself)
var pos_given := false
var bedroom_quiet := 0.0            # 0..1: the visitor is in the bedroom - every sound but its ST faded out
var hall_bus := -1                  # the hall's sound (the screens' films, the lawn's music): shut out during the way in
var zoom := 1.0                     # LT's zoom while walking (1 .. 2: _place_camera)
var look_pad := 1.0                 # the look's speed, the right stick and the mouse (the menu's Options)
var look_mouse := 1.0
var fov_walk := 72.0                # the view's height while walking (the menu); a game or a seat has 72, as they were framed
var fov_base := 72.0                # the view's height before the zoom, on a 16:9 screen (view_fov: any other)
var hands_off := false             # a test run (--quit-after / --shot): no pad, keys or mouse of the owner's are read
var since_600 := 0                  # (measuring: the clock at frame 600, when everything is up)
var gpu_ms := 0.0
var cpu_ms := 0.0
var shot_file := ""
var shot_frame := -1
var quit_after := -1

var wall: Exhibit
var lawn_game: Exhibit
var lawn: Lawn
var lawn_setup := 0                 # 0 not linked yet, 1 driving the game to its first lawn, 2 ready (looping its intro)
var intro_saved := false            # (setup: the house scene's start is saved)
var setup_wait := 0
var lawn_game_on := false           # a game left where it was (held): A carries on with it
var lawn_elsewhere := 0.0           # mowing: seconds since the game was over
var lawn_loop_frames := 0           # the loop: frames the lawn has been up
var lawn_scene_was := true
var house_mat: ShaderMaterial
var house_cells: ImageTexture       # the cells the house scene draws in: the picture is cut out to them
var house_picture: ImageTexture     # the lawn game's picture, kept from its house scene (the sleeping lawn's)
# THE LAWN WITH THE MUSEUM'S CRT (2026-12-20): the lawn game's picture is crt_look.gd's, on the GPU - so the house's
# live copy is a GPU copy (house_copy: drawn while the game shows the house, held after), and the kept pictures (the
# start lawn's screen, the house) are read back only when their files are missing.
var house_copy: SubViewport
var lawn_mon: ShaderMaterial        # the lawn game's screen: the live picture, or the kept start lawn (asleep)
var lawn_keep_tex: ImageTexture
const HOUSE_Z0 := 2.25              # the house picture along the flowing wall: from here (its left edge) ...
const HOUSE_Z1 := 21.75             # ... to here, as seen from the lawn
const HOUSE_BOTTOM := 0.0            # (it stands on the floor, half as big again - owner 2026-12-15)
# (the house is on the east one - owner 2026-12-15: the lawn's right, "the direction they take the mower in")
const EAST_WALL := [16.5, -8.0, 26.0, 0.0]   # (the overhaul: flat - the crossing's east wall, the house on it)
var hall_set: HallSet                # the hall as a building: structure, fittings, dust, its sound (hall_set.gd)
var lawn_sun: SpotLight3D            # the lawn's own lamp
var lawn_music: AudioStreamPlayer3D   # the recording played over the lawn in place of the game's tune
var lawn_passes := -1
var lawn_moves := 0
var lawn_view := 1                  # 0 the rider's eyes, 1 from above (the default: owner 2026-12-18)
var lawn_lamp_parts: Array[Node3D] = []   # the lamps hanging over the lawn: out of the picture while it is played from above
var lawn_hud: TextureRect
var about: About                     # a game's text, on {Y} where a game is offered (about.gd)
var about_here := ""                 # the tile whose text {Y} shows where the visitor stands ("": none - Y is the handhelds')
var guide: GuideBook                 # the guide book: a page a room, a stamp a game played (guide_book.gd)
var vr: VrTrial                      # the museum in a headset, a trial of the hall (vr.gd; null: the flat museum)
var come_back: ComeBack              # where the visitor was, kept for the next visit (come_back.gd)
var controls_card: ControlsCard      # the museum's controls, once, on a fresh save (controls_card.gd)
var _card_asked := false
var inventory: Inventory             # what the visitor carries (the iPad, later the Vita): Y goes round them (inventory.gd)
var lawn_hud_region: AtlasTexture
var floor_material: ShaderMaterial
var frame_count := 0
var show_stats := false
var invert_pad := false             # the pad's look up / down (owner 2026-12-15: "I play invert"; the menu's Options)
var invert_mouse := false
var effects := 2                    # the menu's Effects: 2 high (all), 1 medium (no SSAO, no MSAA), 0 low (no glow, reflections or shadows either)
var slow_frames: Array[String] = []   # (tests: frames over 40 ms - frame:time@x,y)
var frame_ms := PackedFloat32Array()   # (tests: each frame's time after frame 600 - _print_frame_times)
var lamps: Array = []               # [light, its part, hidden by _lamps_keep] (THE LIGHTS' KEEPER)
var menu: MuseumMenu                # Back / Esc while walking (museum_menu.gd)
var notice := ""                    # a line for the visitor, until notice_until
var notice_until := 0.0

var player_pos := Vector3(0, 0, 27)
var yaw := 0.0
var pitch := 0.0
var camera: Camera3D
var play := Play.NONE
var light_level := 1.0              # the hall's lamps: 1 = gallery, towards 0 while the wall's game is played
var hall_lamps: Array[Light3D] = []
var lamp_glass: Array[StandardMaterial3D] = []   # the hall lamps' lit glasses: dimmed with them (_hall_lights)
var accent_lamps: Array[Light3D] = []        # the coloured accents: red by the big wall, green round the lawn
var accent_energy: Array[float] = []
var accent_neon: Array[StandardMaterial3D] = []
var accent_neon_base: Array[float] = []      # ... each one's full glow (the neon lines 2.6, the machines' light boxes less)
var tree_mats: Array[ShaderMaterial] = []
var accent_now := 1.0
# THE HALL WAKES (owner 2026-12-16): seen from the way in the hall is mostly dark - a few low lights (the neon lines,
# the trees' crowns, the screens' glow) so it isn't scary - and its own lighting comes up as the visitor comes in
var hall_wake := 1.0                # 0 = dark (the way in), 1 = the hall's lighting
var wake_k := 1.0                   # hall_wake eased
const HALL_AMBIENT := 0.022        # (2026-12-19: it was 0.063 - the hall's dark is dark, its light the lamps', the sun's and the screens')
const WAKE_SECS := 5.0              # dark to lit, from the step through the door
var light_turn := 0                # the room screen whose lamp colour is read next
var hall_lamp_energy: Array[float] = []
var glow_lamps: Array[Light3D] = []
var glow_now: Array[Color] = []
var env: Environment
var columns: Array[Vector3] = []    # (x, radius, z): what the visitor can't walk through
var prompt: PromptStack   # what the visitor can do now: buttons stacked bottom left (prompt_stack.gd)
var stats: Label
var prev_buttons := {}
var dbg_take := 0.0

# The wall's seats: where the view sits while its game is played (owner 2026-12-15). It drifts there when the pad is
# picked up and back to the visitor when it is put down.
#   Close           the picture fills most of the view, the lit room around it
#   Full height     as near as it goes with the room still there: 3.5% of the view above and below the picture stays
#                   room, for the colour on the walls and floor
#   Only the game   the picture fills the view's height and the room goes dark: nothing but the game
#   Balcony         high at the back of the hall
#   Where you stand no move at all
const SEATS := ["Close", "Full height", "Only the game", "Balcony", "Where you stand"]
# THE SHEEP IN SPACE CORRIDOR (owner 2026-12-15): out of the hall by an arch left of the Gridrunner screen, a dark
# corridor whose vault IS the game's screen - its two planet surfaces at the feet of the two walls, space over the
# ceiling. Played from the floor (the view pulled down so the whole vault shows), or flat.
const VAULT_GAME := "sheep_in_space_c64_native"
const VAULT_X := -16.0              # the arch's middle in the north wall (its west foot at the hall's west wall)
const VAULT_R := 6.0                # (owner 2026-12-18: bigger - it was 4)
const VAULT_DEEP := 9.0             # the "Under the floor" seat: this far down
const VAULT_L := PI * VAULT_R * 4.0 / 3.0   # (the picture's shape, laid over the half circle)
const VAULT_SEATS := ["Under the floor", "Along the corridor", "Flat", "Where you stand"]
var vault_floor_mat: ShaderMaterial  # its own mirror of the vault (vault_floor.gdshader)
var vault_floor: MeshInstance3D     # (hidden while the view is under it)
var vault_shroud: MeshInstance3D    # ... and black under the hall's floor then, so its underside does not show
var vault: Screen
var wall_crop := Rect2(0, 0, 1, 1)
var room3: Room3                    # the bedroom, through the Psychedelia wall's door (room3.gd)
var room4: Room4                    # the Tempest Zone, through the bedroom's other door: up the stairs (room4.gd)
var room5: Room5                    # the way down from it: the stairs, the VLM2 tunnel - a snake (room5.gd)
var room6: Room6                    # THE VOID: the landing and its handhelds' table, the catwalks, Space Giraffe's living room, Neon all round (room6.gd)
var room7: Room7                    # THE TOWER: Goat Up VR, the ramp (room7.gd)
var room8: Room8                    # off the ramp's top: the corridor, the arcade, the holodeck (room8.gd)
var ipad_carry: IpadCarry           # the iPad, on the handhelds' table (room6.gd): carried once picked up (ipad_carry.gd)
var vita: Vita                      # TxK on a Vita, on the handhelds' table: carried (vita.gd)
var pocketpc: PocketPc              # the Pocket PC (Deflex, Hover Bovver 2, Gridrunner++), on the handhelds' table: carried (pocketpc.gd)
var hall_hidden := false            # the hall and the second room hidden (the visitor is in the bedroom or the Tempest Zone)
var zone := Zone.HALL
var zone_next := Zone.HALL
var zone_held := 0.0
var zone_k: Array[float] = [1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]   # each part's sound level: 1 in it, fading to 0 when left
var room2: Room2                    # the second room, past the corridor (room2.gd)
var boards: Boards                  # the rooms' information boards (boards.gd)
var reader: Reader                  # the magazines' pages and any text hung up: read close (reader.gd)
var have: RefCounted                # what games are here (have.gd: the launcher asked once)
var closed: Array = []              # the out of order signs (out_of_order.gd): a game not here, its rope and sign
var flat_view: TextureRect          # the "Flat" seat: the game's picture as it is
const ROOM_MARGIN := 0.035
const OVER_W := 17.6                # Headbangers Heaven over the way in: this wide (4 : 3; 2.7 m each side to the upper walls)
const OVER_FOOT := 2.65             # ... its foot (over the door's frame; its top 15.85, under the roof)
const OVER_SPOT := 12.0             # ... its mark, this far out from the wall (back far enough to see it whole)
const DOOR_SCREEN_X := HALL_W / 2 - 1.6 - 2.95   # the corner screens on the way in's wall: their middles (1.6 m in from the side walls)
const CORNER_SPOT := 5.6            # a corner's mark: this far out from both walls
var seat := 0
var pose_from_pos := Vector3.ZERO   # the view's move: from here ...
var pose_from_yaw := 0.0
var pose_from_pitch := 0.0
var pose_t := 1.0                   # ... 0..1 through it, over pose_time seconds
var pose_time := 1.0
var room_level := 1.0               # 0 = the room dark (Only the game)
var zone_also := -1                 # a second part kept awake: the one seen through an open portal (room8.gd: the hall and the holodeck)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--wall="): wall_game = a.trim_prefix("--wall=")
		elif a.begins_with("--game="): wall_game = a.trim_prefix("--game=")
		elif a.begins_with("--userdata="): userdata = a.trim_prefix("--userdata=")
		elif a == "--auto-play": auto_play = true
		elif a.begins_with("--play="):
			auto_play = true
			play_index = int(a.substr(7))
		elif a == "--auto-lawn": auto_lawn = true
		elif a == "--auto-intro": auto_intro = true
		elif a.begins_with("--stress="): stress_n = int(a.substr(9))
		elif a.begins_with("--stress-size="): stress_size = a.substr(14)
		elif a.begins_with("--stress-game="): stress_game = a.substr(14)
		elif a.begins_with("--x="):
			tries = a.substr(4).split(",")
			Look.no_textures = tries.has("notex")   # (tests: before anything is loaded - look.gd)
			Look.no_packed = tries.has("nopacked")
			if tries.has("phonetex"): Look.phone = true
			Exhibit.main_launch = tries.has("mainlaunch")
		elif a.begins_with("--seat="): seat = clampi(int(a.trim_prefix("--seat=")), 0, SEATS.size() - 1)
		elif a.begins_with("--lawn-view="): lawn_view = clampi(int(a.trim_prefix("--lawn-view=")), 0, 1)
		elif a.begins_with("--shot="): shot_file = a.trim_prefix("--shot=")
		elif a.begins_with("--shot-frame="): shot_frame = int(a.trim_prefix("--shot-frame="))
		elif a.begins_with("--quit-after="): quit_after = int(a.trim_prefix("--quit-after="))
		elif a.begins_with("--pos="):
			pos_given = true
			var p := a.trim_prefix("--pos=").split(",")
			player_pos = Vector3(float(p[0]), 0, float(p[1]))
			if p.size() > 2: yaw = deg_to_rad(float(p[2]))
	# THE STARTER (starter.gd): opened now, while the museum is small - every program after this is started by it,
	# not by a fork of the whole museum (--x=nostarter: as before)
	SteamWatch.setup(tries, OS.get_environment("SteamGameId"))   # (before a game's id takes its place)
	if not tries.has("nostarter"): Starter.begin()
	on_phone = MuseumMenu.on_phone(tries)
	load("res://crt_look.gd").light = on_phone
	if TouchPad.wanted(tries):
		Input.emulate_mouse_from_touch = false   # (a finger is not a mouse here: it turned the view)
		get_tree().quit_on_go_back = false       # (Android's Back: the pad's Back - _notification)
		touch_pad = TouchPad.new()
		add_child(touch_pad)
	hands_off = quit_after > 0 or shot_file != ""
	if VrTrial.missing(tries, hands_off or userdata != ""):
		set_process(false)
		set_process_input(false)
		set_process_unhandled_input(false)
		get_tree().quit()
		return
	if not tries.has("filmsmain") and not OS.is_debug_build(): get_tree().node_added.connect(_film_thread)   # (before any film is made)
	if tries.has("scaletest"):
		var st: Node = load("res://scale_test.gd").new(self)
		add_child(st)
		st.run.call_deferred()
	if tries.has("novsync"): DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)   # (tests: a frame's true cost)
	for x in tries:   # (tests: perfaudit_0_4 - what each thing costs at those places: perf_audit.gd)
		if (x as String).begins_with("perfaudit"): add_child(load("res://perf_audit.gd").new(self, x))
	if tries.has("trailer"): add_child(load("res://trailer.gd").new(self))   # (the trailer's camera - trailer.gd)
	if tries.has("cornerstress"): add_child(load("res://corner_stress.gd").new(self))   # (tests: corner_stress.gd)
	if tries.has("leavecheck"): add_child(load("res://leave_check.gd").new(self))   # (tests: leave_check.gd)
	if tries.has("theatrecheck"): add_child(load("res://theatre_check.gd").new(self))
	if tries.has("filmcheck"): add_child(load("res://heart_film_check.gd").new(self))
	for x in tries:
		if str(x).begins_with("lawncheck_"): add_child(load("res://lawn_check.gd").new(self, str(x)))
	if tries.has("holokeys"): add_child(load("res://synth_keys_check.gd").new(self))
	if tries.has("holoquitmenu"): add_child(load("res://synth_quit_check.gd").new(self))
	if tries.has("memcheck"): add_child(load("res://mem_check.gd").new())
	get_window().focus_exited.connect(func() -> void: if room8 != null: room8.hands.clear())
	if tries.has("holoneon"): add_child(load("res://neon_pad_check.gd").new(self))
	if tries.has("vlm2pad"): add_child(load("res://vlm2_pad_check.gd").new(self))
	if tries.has("smokewalk"): add_child(load("res://smoke_walk.gd").new(self))   # (tests: every place a moment - smoke_walk.gd)
	for x in tries:   # (tests: --x=win1280x800 - a window that size, whatever the screen: the Steam Deck's view)
		if (x as String).begins_with("win") and (x as String).substr(3).split("x").size() == 2:
			var wh := (x as String).substr(3).split("x")
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_size(Vector2i(int(wh[0]), int(wh[1])))
			if tries.has("aside"): DisplayServer.window_set_position(Vector2i(6000, 200))   # (... off the owner's screen)
	var root := Paths.repo()
	load("res://arcade.gd").prefetch()   # (the arcade's cabinet models read on worker threads while the rest is built)
	# The museum's own folder (its settings, the exhibits' own states): the launcher's userdata\museum. Its games share
	# the launcher's saves (exhibit.gd: owner 2026-12-16) - but not in a run given --userdata (tests: all kept there).
	var ud := userdata if userdata != "" else Exhibit.base_dir().path_join("userdata/museum")
	Exhibit.shared = userdata == ""
	Exhibit.raw_ok = not tries.has("oldlook")   # (tests: the games draw their CRT look, as before the museum drew it)
	Exhibit.readers = not tries.has("noreader")
	Exhibit.slow_reader = tries.has("slowreader")
	Exhibit.no_catch_up = tries.has("nocatchup")
	Exhibit.heavy_test = tries.has("heavytest")
	Screen.RawFilm.copies = tries.has("filmcopies")
	if userdata == "":   # (once: the settings from where the museum kept them before, userdata\museum in the tree)
		var was := Paths.repo().path_join("userdata/museum/museum_settings.cfg")
		DirAccess.make_dir_recursive_absolute(ud)
		if FileAccess.file_exists(was) and not FileAccess.file_exists(ud.path_join("museum_settings.cfg")):
			DirAccess.copy_absolute(was, ud.path_join("museum_settings.cfg"))
	# THE LIGHTER MUSEUM (museum_menu.gd LIGHTER; paths.gd THE SMALL FILMS): known before any film or room is made
	# (tests: smallfilms / bigfilms)
	var cfg_at := MuseumMenu.settings_path(ud, tries)
	var first := FirstStart.wanted(tries, cfg_at, hands_off, MuseumMenu.on_deck(tries))
	Paths.small_films = FirstStart.slow_processor(tries) if first else MuseumMenu.lighter_saved(cfg_at, tries)
	if tries.has("smallfilms"): Paths.small_films = true
	if tries.has("bigfilms"): Paths.small_films = false
	if first: first_start = FirstStart.new(self, cfg_at)
	# (its intros never skipped: the house scene is an exhibit here)
	lawn_game = Exhibit.new("hover_bovver_c64_native", LAWN_PORT, ud.path_join("hover_bovver_lawn"), "640x480",
		PackedStringArray(["--set=skip_intros=off"]))
	lawn_game.use_raw_look()   # (its CRT drawn here - crt_look.gd; the house and the kept pictures from it on the GPU)
	AudioServer.add_bus()
	hall_bus = AudioServer.bus_count - 1
	AudioServer.set_bus_name(hall_bus, "Hall")
	AudioServer.set_bus_send(hall_bus, "Master")
	have = load("res://have.gd").new(tries, str(userdata))   # (before the rooms: they ask it what is here)
	SteamGames.layout_setup(ud)
	load("res://tempest_music.gd").make()   # (Tempest 3000's two copies, made from the player's own game file once)
	reader = Reader.new()   # (before the rooms and the hall's placards: they hang their articles on it)
	reader.main = self
	add_child(reader)
	_build_hall()
	if tries.has("memcheck"): MemCheck.say("_build_hall")
	if not tries.has("plainlights"): _build_accents()
	_build_machines(root)
	if tries.has("memcheck"): MemCheck.say("_build_machines")
	_build_screens(ud)
	if tries.has("memcheck"): MemCheck.say("_build_screens")
	_build_lawn()
	if tries.has("memcheck"): MemCheck.say("_build_lawn")
	_build_house()
	if tries.has("memcheck"): MemCheck.say("_build_house")
	_build_lawn_music()
	if tries.has("memcheck"): MemCheck.say("_build_lawn_music")
	if not tries.has("noset"):
		hall_set = HallSet.new()
		hall_set.build(self)
	for i in stress_n:
		var e = Exhibit.new(stress_game, 47810 + i, Paths.at("logs/museum_stress/%d" % i), stress_size)
		e.start_process()
		stress.append(e)
		stress_got.append(0)
		var m := ShaderMaterial.new()
		m.shader = load("res://screen.gdshader") as Shader
		m.set_shader_parameter("picture", e.picture)
		var q := QuadMesh.new()
		q.size = Vector2(4.0, 3.0)
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = m
		mi.position = Vector3(-12.6 + (i % 6) * 5.04, 2.0 + (i / 6) * 3.3, -8.0)
		add_child(mi)
	_build_player()
	if tries.has("memcheck"): MemCheck.say("_build_player")
	if VrTrial.wanted(tries):
		vr = VrTrial.new()
		add_child(vr)
		vr.setup(self)
		first_start = null
	if Engine.has_meta("museum_return"):   # (back from a stand: the visitor where they left)
		var r: Array = Engine.get_meta("museum_return")
		Engine.remove_meta("museum_return")
		print("museum: back from a stand at %.1f, %.1f" % [r[0].x, r[0].z])
		player_pos = r[0]
		yaw = r[1]
		pitch = r[2]
		pos_given = true
	_build_hud()
	if tries.has("memcheck"): MemCheck.say("_build_hud")
	var menu_layer := CanvasLayer.new()
	menu_layer.layer = 10
	add_child(menu_layer)
	menu = MuseumMenu.new()
	about = About.new()
	menu_layer.add_child(about)
	controls_card = ControlsCard.new()
	menu_layer.add_child(controls_card)
	guide = GuideBook.new()
	menu_layer.add_child(guide)
	menu_layer.add_child(menu)
	menu.setup(self, ud)
	guide.setup(self, ud, userdata != "")
	if vr != null: vr.take_words()
	if userdata != "" or not hands_off:   # (a scripted run on the real saves leaves them be)
		come_back = ComeBack.new()
		come_back.setup(self, ud)
	SyncNudge.setup(tries)   # (the Steam Deck: its Syncthing asked to send the logs as they're written - sync_nudge.gd)
	# THE PERFORMANCE LOG (perf_log.gd): every run's frame rates, part by part, beside the museum's own log
	var vs := DisplayServer.screen_get_size()
	perf = load("res://perf_log.gd").new(userdata.path_join("museum_perf.log") if userdata != "" else Paths.at("userdata/logs/museum_perf.log"), PackedStringArray([
		"Llamasoft Museum - performance, %s" % Time.get_datetime_string_from_system(false, true),
		"machine: %s%s, %d threads; %s (%s); screen %dx%d at %.0f Hz; window %s" % ["Steam Deck: " if MuseumMenu.on_deck(tries) else "",
			OS.get_processor_name(), OS.get_processor_count(), RenderingServer.get_video_adapter_name(),
			RenderingServer.get_video_adapter_api_version(), vs.x, vs.y, DisplayServer.screen_get_refresh_rate(),
			str(get_viewport().get_visible_rect().size)],
		"settings: %s museum, %s preset, 3D resolution %d%%, upscaling %d, vsync %s, frame limit %d, game picture %s, the Zone's light machine %s" % [
			"the lighter" if Paths.small_films else "the full", MuseumMenu.PRESET_NAMES[menu.preset_i], menu.gfx.scale, menu.gfx.upscale, str(menu.vsync), menu.fps_limit,
			"least lag" if menu.play_wait else "smoothest", "on" if menu.zone_vlm else "off"]]))
	# the way in: unless a test put the visitor somewhere (--x=nointro: never)
	lab = Labyrinth.new()
	lab.position = Vector3(0, 0, HALL_L / 2.0 + 0.4)
	add_child(lab)
	lab.setup(LAB_PORT, ud.path_join("3d_labyrinth_way_in"))
	lab.into = ENTER_AT
	lab.auto = auto_intro
	if vr == null and not tries.has("nointro") and (auto_intro or tries.has("labwait") or not (hands_off or auto_play or auto_lawn or pos_given)):
		lab.begin()
		if lab.active(): hall_wake = 0.0
	_lawn_wake_or_sleep_at_start()
	if not auto_play and not auto_lawn and not hands_off:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if auto_play:
		play_screen = screens[clampi(play_index, 0, screens.size() - 1)]
		play_screen.always_live = true
		player_pos = play_screen.spot()
		_set_play(Play.SCREEN)


# ---------------------------------------------------------------------------------------------------- the hall

# THE ACCENTS (owner 2026-12-15: "classy, restrained but colourful" - green round Hover Bovver, red round
# Gridrunner, low light elsewhere): coloured washes up the white walls and trees, and thin lines of neon.
const RED := Color(1.0, 0.08, 0.1)
const GREEN := Color(0.15, 1.0, 0.25)

func _accent(at: Vector3, colour: Color, energy: float, reach: float) -> void:
	var o := OmniLight3D.new()
	o.position = at
	o.light_color = colour
	o.light_energy = energy
	o.omni_range = reach
	o.omni_attenuation = 1.6
	o.light_specular = 0.0   # (a wash, no glints on the polished floor)
	add_child(o)
	accent_lamps.append(o)
	accent_energy.append(energy)


func _neon(size: Vector3, at: Vector3, colour: Color) -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = colour
	m.emission_enabled = true
	m.emission = colour
	m.emission_energy_multiplier = 2.6
	accent_neon.append(m)
	accent_neon_base.append(2.6)
	_box(size, at, m)


func _build_accents() -> void:
	# red: washes up the wall each side of the big screen and under it, a line of neon along the wall's foot and
	# up each side of the screen
	var c := _screen_centre()
	var half := SCREEN_W / 2.0
	for sx in [-1.0, 1.0]:
		_accent(Vector3(sx * (half + 4.5), 2.0, SCREEN_Z + 5.0), RED, 5.0, 22.0)
		_accent(Vector3(sx * (half + 3.0), c.y + 4.0, SCREEN_Z + 5.0), RED, 3.0, 22.0)
		_neon(Vector3(0.07, SCREEN_H, 0.07), Vector3(sx * (half + 0.5), c.y, SCREEN_Z + 0.1), RED)
	_neon(Vector3(HALL_W / 2 + half, 0.07, 0.07), Vector3((HALL_W / 2 - half - 1.0) / 2.0, 0.12, SCREEN_Z + 0.1), RED)   # (from the screen's left strip to the east wall)
	# green: the trees' crowns are its lamps (_tree); a line of neon round the lawn's edge
	var w := Lawn.COLS * LAWN_CELL + 0.5
	var l := Lawn.ROWS * LAWN_CELL + 0.5
	for sz in [-1.0, 1.0]:
		_neon(Vector3(w, 0.05, 0.06), LAWN_AT + Vector3(0, 0.03, sz * l / 2.0), GREEN)
	for sx in [-1.0, 1.0]:
		_neon(Vector3(0.06, 0.05, l), LAWN_AT + Vector3(sx * w / 2.0, 0.03, 0), GREEN)


# THE MACHINES (owner 2026-12-16): the VIC-20 and the C64 on plinths in the corner right of the Gridrunner wall, each
# with its placard on the wall behind it (owner 2026-12-20: "look more like a real museum ... classic and clean with a
# hint of retro" - Look.placard: tools/museum/plaques.py, read close with the reader), a spot of white light on each.
# The models are Museum\models\<name>.glb (res/credits.txt names their makers); a plain box where one is missing.
# Walked round, not through (solid).
const MACHINES := [["vic20", 14.4, false], ["c64", 19.2, true]]
const PLACARD_W := 3.6                         # the placards: this wide (3 : 2), their foot PLACARD_FOOT up
const PLACARD_FOOT := 0.95
var placards: Array[int] = []                  # the reader's numbers for the hall's placards (dimmed with its lamps)
# (each: its model and placard, x, turned round - the C64's model file faces away: its badge read upside down (owner
# 2026-12-16))
const PLINTH := Vector3(0.75, 1.0, 0.6)       # w, h (the top's middle), d
const PLINTH_TILT := 20.0                      # degrees: the top slopes down to the front, the machine shown to the visitor
const MACHINES_Z := SCREEN_Z + 1.9             # the plinths' middles
var solid: Array[Rect2] = []                   # places the visitor walks round (x, z)


func _build_machines(root: String) -> void:
	var white := Look.paint(Color(0.9, 0.9, 0.88), 0.55)
	for m in MACHINES:
		var x: float = m[1]
		var rise := PLINTH.z * tan(deg_to_rad(PLINTH_TILT))
		_plinth(Vector3(x, 0, MACHINES_Z), PLINTH.y - rise / 2.0, PLINTH.y + rise / 2.0, white)
		solid.append(Rect2(x - PLINTH.x / 2.0 - 0.35, MACHINES_Z - PLINTH.z / 2.0 - 0.35, PLINTH.x + 0.7, PLINTH.z + 0.7))
		var top := Vector3(x, PLINTH.y, MACHINES_Z)
		var shown := Node3D.new()   # (on the slope: its front down, its keys to the visitor)
		shown.position = top
		shown.rotation.x = deg_to_rad(PLINTH_TILT)
		add_child(shown)
		var made := _hall_model(root, m[0], shown)
		if made == null:   # (a plain box where the museum has not got the model)
			var stand_in := _box(Vector3(0.404, 0.07, 0.2), Vector3(0, 0.035, 0), _mat(Color(0.55, 0.5, 0.42), 0.7))
			stand_in.reparent(shown, false)
		elif m[2]:
			made.rotation.y = PI
		# a spot from above, the machine in its own colours (the red wash is strong in this corner)
		var s := SpotLight3D.new()
		s.position = top + Vector3(0, 3.4, 0.7)
		s.look_at_from_position(s.position, top + Vector3(0, 0.05, 0))
		s.spot_angle = 16.0   # (the plinth whole; the machine's shadow on it)
		s.spot_angle_attenuation = 0.5
		s.spot_range = 6.0
		s.light_color = Color(1.0, 0.95, 0.88)
		s.shadow_enabled = true
		s.shadow_blur = 2.0
		add_child(s)
		accent_lamps.append(s)
		accent_energy.append(4.0)
		s.light_energy = 4.0
		# its placard on the wall behind it
		var art := Look.placard(self, m[0], Vector3(x, PLACARD_FOOT + PLACARD_W / 3.0, SCREEN_Z + 0.03), PLACARD_W)
		if art.size() > 0: placards.append(reader.add(art[0], art[1], art[2]))


# A plinth whose top slopes: front edge at y = front, back edge at y = back (its middle at `at`, its foot on the floor).
func _plinth(at: Vector3, front: float, back: float, mat: Material) -> MeshInstance3D:
	var hw := PLINTH.x / 2.0
	var hd := PLINTH.z / 2.0
	var c := [Vector3(-hw, 0, hd), Vector3(hw, 0, hd), Vector3(hw, 0, -hd), Vector3(-hw, 0, -hd),
		Vector3(-hw, front, hd), Vector3(hw, front, hd), Vector3(hw, back, -hd), Vector3(-hw, back, -hd)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in [[4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]:   # top, front, right, back, left
		var a: Vector3 = c[f[0]]
		var b: Vector3 = c[f[1]]
		var e: Vector3 = c[f[2]]
		var out := (a + e) / 2.0 - Vector3(0, (front + back) / 4.0, 0)   # (the face's middle from the plinth's)
		var n := (b - a).cross(e - a).normalized()
		var order := [0, 1, 2, 0, 2, 3]
		# Godot's front faces wind clockwise seen from outside: (b - a) x (c - a) then points in
		if n.dot(out) > 0.0:
			order = [0, 2, 1, 0, 3, 2]
			n = -n
		for k in order:
			st.set_normal(-n)
			st.add_vertex(c[f[k]])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.position = at
	add_child(mi)
	return mi


# One of the museum's models (Museum\models\<name>.glb: tools/museum_model.py - its middle at the origin, standing on
# y = 0, in metres, its front to +z), put under `parent`; null where the museum has not got it.
func _hall_model(root: String, model: String, parent: Node3D) -> Node3D:
	var path := Paths.at("Museum/models/" + model + ".glb")
	if not FileAccess.file_exists(path): return null
	var made := Look.glb(path)
	if made == null: return null
	parent.add_child(made)
	return made



func _mat(colour: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	m.metallic = metal
	return m


func _box(size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = at
	add_child(mi)
	return mi


func _build_hall() -> void:
	# THE HALL REBUILT (the overhaul, stage 2; owner 2026-12-18: "completely reconceptualise the space ... a wow moment
	# ... a cross between a museum, an arcade and a celebration ... the Gridrunner screen and the HB floor are the
	# stars"): AN ARCADE CATHEDRAL.
	#   THE NAVE     x +-NAVE, the full 16 m, from the door of the way in straight to the Gridrunner wall - nothing
	#                stands between them; a grid of neon under its roof runs to the screen (inside Gridrunner's grid)
	#   THE AISLES   beyond the piers, under a low white soffit (AISLE_H): the room's games on big screens along the
	#                dark outer walls, each lighting its bay; the west aisle ends at the Sheep in Space corridor, the
	#                east one at the machines
	#   THE CROSSING z CROSS_Z0 .. CROSS_Z1, the full height from wall to wall: the Hover Bovver lawn fills it, the
	#                house on its east wall (the right, as in the game's own space), the game as it was on the west
	#                one, the four trees at its corners
	# Dark walls (the pictures and their light are the colour), white structure (it takes every screen's colour),
	# the polished concrete floor with the big screen in it (owner 2026-12-18: the concrete, not boards).
	Look.root = Paths.repo()
	var hw := HALL_W / 2
	var hl := HALL_L / 2
	var wall_tint := Color(0.06, 0.22, 0.25)   # (deep teal - owner 2026-12-18: black swallowed the black-backed games)
	var wall_dark := Look.surface("plaster_white", wall_tint, 3.0, true, 1.0, 0.8)
	var white := Look.surface("wallpaper_a", Color(1.0, 0.99, 0.97), 2.5, true, 1.0, 0.7)
	var steel := Look.paint(Color(0.085, 0.085, 0.095), 0.5, 0.5)
	# the floor: treated concrete, half a mirror for the screen (floor.gdshader; owner 2026-12-15)
	floor_material = ShaderMaterial.new()
	floor_material.shader = load("res://floor.gdshader") as Shader
	floor_material.set_shader_parameter("screen_centre", _screen_centre())
	floor_material.set_shader_parameter("screen_size", Vector2(SCREEN_W, SCREEN_H))
	_box(Vector3(HALL_W, 0.2, HALL_L), Vector3(0, -0.1, 0), floor_material)
	# the Gridrunner wall, round the arch of the Sheep in Space corridor (the pieces lapped: a hairline between boxes
	# let the corridor's light through)
	var a0 := VAULT_X - VAULT_R
	var a1 := VAULT_X + VAULT_R
	Look.box(self, Vector3(-hw - 0.4, 0, -hl - 0.4), Vector3(a0, HALL_H, -hl), wall_dark)
	Look.box(self, Vector3(a1, 0, -hl - 0.4), Vector3(hw + 0.4, HALL_H, -hl), wall_dark)
	Look.box(self, Vector3(a0 - 0.02, VAULT_R, -hl - 0.4), Vector3(a1 + 0.02, HALL_H, -hl), wall_dark)
	var arch := SurfaceTool.new()   # (between the arch's curve and the square it is cut from)
	arch.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ARCH_N := 48
	for i in ARCH_N:
		var q: Array = []
		for k in [i, i + 1]:
			var ang: float = PI * float(k) / ARCH_N
			q.append(Vector3(VAULT_X - VAULT_R * cos(ang), VAULT_R * sin(ang), -HALL_L / 2))
		var pts := [q[0], q[1], Vector3(q[1].x, VAULT_R, q[1].z), Vector3(q[0].x, VAULT_R, q[0].z)]
		for j in [0, 2, 1, 0, 3, 2]:
			arch.set_normal(Vector3(0, 0, 1))
			arch.add_vertex(pts[j])
	var arch_mi := MeshInstance3D.new()
	arch_mi.mesh = arch.commit()
	var arch_mat := wall_dark.duplicate() as StandardMaterial3D
	arch_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	arch_mi.material_override = arch_mat
	add_child(arch_mi)
	# the corridor: a dark floor, a dark wall at its end (the next room, to come)
	var dark := _mat(Color(0.03, 0.03, 0.035), 0.12)   # (polished: the vault shows in it - screen-space reflections past the arch)
	vault_floor = _box(Vector3(VAULT_R * 2.0, 0.2, VAULT_L + 0.4), Vector3(VAULT_X, -0.1, -HALL_L / 2 - (VAULT_L + 0.4) / 2.0), dark)
	if not tries.has("novaultmirror"):
		vault_floor_mat = ShaderMaterial.new()
		vault_floor_mat.shader = load("res://vault_floor.gdshader") as Shader
		vault_floor_mat.set_shader_parameter("axis_at", Vector3(VAULT_X, 0, -HALL_L / 2 - VAULT_L / 2.0))
		vault_floor_mat.set_shader_parameter("radius", VAULT_R)
		vault_floor_mat.set_shader_parameter("len", VAULT_L)
		vault_floor.material_override = vault_floor_mat
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color(0, 0, 0)
	vault_shroud = _box(Vector3(HALL_W + 40.0, 0.05, 40.5), Vector3(0, -0.3, -HALL_L / 2 + 19.75), black)
	# (... and the back of the screen's wall beside and over the arch, seen from below past the vault's feet)
	for part in [[a0 + HALL_W / 2 + 20.0, (a0 - HALL_W / 2 - 20.0) / 2.0, HALL_H / 2, HALL_H],
			[HALL_W / 2 - a1 + 20.0, (a1 + HALL_W / 2 + 20.0) / 2.0, HALL_H / 2, HALL_H],
			[VAULT_R * 2.0, VAULT_X, VAULT_R + (HALL_H - VAULT_R) / 2.0, HALL_H - VAULT_R]]:
		var back := _box(Vector3(part[0], part[3], 0.05), Vector3(part[1], part[2], -HALL_L / 2 - 0.45), black)
		remove_child(back)
		vault_shroud.add_child(back)
		back.position -= vault_shroud.position
	vault_shroud.visible = false
	# the wall of the way in, round its door; the outer walls
	for sx in [-1.0, 1.0]:
		Look.box(self, Vector3(sx * DOOR_W / 2.0, 0, hl), Vector3(sx * (hw + 0.4), HALL_H, hl + 0.4), wall_dark)
		Look.box(self, Vector3(sx * hw, 0, -hl), Vector3(sx * (hw + 0.4), HALL_H, hl), wall_dark)
	Look.box(self, Vector3(-DOOR_W / 2.0 - 0.02, DOOR_H, hl), Vector3(DOOR_W / 2.0 + 0.02, HALL_H, hl + 0.4), wall_dark)
	Look.frame(self, Vector3(0, 0, hl + 0.2), DOOR_W, DOOR_H, 0.4, true, Look.paint(Color(0.05, 0.05, 0.055), 0.5))
	# the house's wall: the crossing's east end (the block behind it closed: walked round, _allowed)
	Look.box(self, Vector3(EAST_WALL[0], 0, CROSS_Z0), Vector3(hw, HALL_H, CROSS_Z1), wall_dark)
	solid.append(Rect2(EAST_WALL[0] - 0.6, CROSS_Z0 - 0.6, hw - EAST_WALL[0] + 1.2, CROSS_Z1 - CROSS_Z0 + 1.2))
	# over the aisles: the upper walls of the nave, dark - THE PARADE on them, the games' own sprites as giant
	# figures of light (the launcher's mosaic icons, pixel for pixel); under them the aisles' white soffits
	const PARADE := [   # side, z, the icon
		[-1, -27.5, "sheep_in_space"], [-1, -19.5, "rmc"], [-1, -11.5, "metagalactic_llamas"], [-1, -3.5, "abductor"],
		[1, -27.5, "gridrunner"], [1, -19.5, "ratman"], [1, -11.5, "amc"], [1, -3.5, "matrix"],
		[-1, 27.5, "laser_zone"], [1, 27.5, "hover_bovver"]]   # (2026-12-20: the figures moved with their screens; Headbangers' none - its screen over the door is figure enough)
	for sx in [-1.0, 1.0]:
		for part in [[-hl, CROSS_Z0], [CROSS_Z1, hl]]:
			Look.box(self, Vector3(sx * NAVE, AISLE_H, part[0]), Vector3(sx * hw, HALL_H, part[1]), wall_dark)
			Look.box(self, Vector3(sx * (NAVE - 0.03), AISLE_H - 0.12, part[0] - 0.03), Vector3(sx * hw, AISLE_H + 0.02, part[1] + 0.03), white)
	for pf in PARADE:
		_figure(pf[2], Vector3(pf[0] * (NAVE - 0.03), (AISLE_H + HALL_H - 1.66) / 2.0, pf[1]), -pf[0] * PI / 2.0, 6.0, 5.2)
	_neon_range()
	# the roof: a dark deck, steel trusses across, purlins along
	# (2026-12-19: open over the crossing - the sun stands over the sky and shines down through it, _build_lawn)
	var deck := Look.surface("concrete_wall", Color(0.3, 0.3, 0.32), 4.0)
	Look.box(self, Vector3(-hw - 0.4, HALL_H, -hl - 0.4), Vector3(hw + 0.4, HALL_H + 0.3, CROSS_Z0), deck)
	Look.box(self, Vector3(-hw - 0.4, HALL_H, CROSS_Z1), Vector3(hw + 0.4, HALL_H + 0.3, hl + 0.4), deck)
	Look.box(self, Vector3(EAST_WALL[0], HALL_H, CROSS_Z0), Vector3(hw + 0.4, HALL_H + 0.3, CROSS_Z1), deck)
	Look.box(self, Vector3(-hw - 0.4, HALL_H, CROSS_Z0), Vector3(-hw, HALL_H + 0.3, CROSS_Z1), deck)
	var z := -hl + 4.0
	while z < hl:
		if z > CROSS_Z0 and z < CROSS_Z1:   # (none over the crossing: the sky is flush with the deck, clear but for its bars)
			z += 8.0
			continue
		_box(Vector3(HALL_W, 0.25, 0.25), Vector3(0, HALL_H - 0.4, z), steel)
		_box(Vector3(HALL_W, 0.18, 0.18), Vector3(0, HALL_H - 1.5, z), steel)
		var x := -hw + 1.0
		var up := true
		while x < hw - 1.0:   # the truss's diagonals
			var d := _box(Vector3(0.1, 1.5, 0.1), Vector3(x + 1.0, HALL_H - 0.95, z), steel)
			d.rotation.z = deg_to_rad(52.0 if up else -52.0)
			up = not up
			x += 2.0
		z += 8.0
	var px := -hw + 2.0
	while px < hw:
		_box(Vector3(0.12, 0.2, HALL_L), Vector3(px, HALL_H - 0.1, 0), steel)
		px += 4.0
	# THE GRID under the roof: neon along the nave and across it at every truss, in the colour of what is under it -
	# Gridrunner's orange towards its screen, the lawn's green over the crossing, warm white over the way in
	const GRID_Y := HALL_H - 1.66
	# - Gridrunner's orange towards its screen, warm white over the way in. Over the crossing no neon: THE SKY, a
	# ceiling of light in the game's own blocks (blue, square clouds), flush with the roof's deck, the purlins and
	# bars across them its glazing bars - and the same sky down the house's wall behind the house: the lawn is a
	# garden in daylight in the middle of the arcade's night
	for zn in [[-hl + 0.3, CROSS_Z0, GRID_ORANGE]]:   # (none over the way in: owner 2026-12-18)
		for gx in range(-9, 10, 3):
			_neon(Vector3(0.05, 0.05, zn[1] - zn[0] - 0.1), Vector3(gx, GRID_Y, (zn[0] + zn[1]) / 2.0), zn[2])
		var gz := -hl + 4.0
		while gz < hl:
			if gz > zn[0] and gz <= zn[1]: _neon(Vector3(NAVE * 2.0 - 0.6, 0.05, 0.05), Vector3(0.0, GRID_Y, gz), zn[2])
			gz += 8.0
	var bz := CROSS_Z0 + 3.0
	while bz < CROSS_Z1:
		_box(Vector3(hw + EAST_WALL[0], 0.2, 0.12), Vector3((EAST_WALL[0] - hw) / 2.0, HALL_H - 0.1, bz), steel)   # (the sun throws its line on the lawn)
		bz += 4.0
	_sky(Vector3((EAST_WALL[0] - hw) / 2.0, HALL_H - 0.006, (CROSS_Z0 + CROSS_Z1) / 2.0), Vector2(hw + EAST_WALL[0], CROSS_Z1 - CROSS_Z0), false)
	_sky(Vector3(EAST_WALL[0] - 0.02, HALL_H / 2, (CROSS_Z0 + CROSS_Z1) / 2.0), Vector2(CROSS_Z1 - CROSS_Z0, HALL_H), true)
	# the lamps down the nave: warm-white spots from the trusses (one a row: owner 2026-12-16, "be efficient"), each
	# seen - a spun shade on a rod, its glass alight - and throwing the piers' and the trees' shadows
	var plain := tries.has("plainlights")   # (the gallery's light as it was, to compare)
	var lz := -hl + 8.0
	while lz < hl:
		if lz > CROSS_Z0 and lz < CROSS_Z1:   # (2026-12-19: none over the crossing - nothing hangs from a sky; its light is the sun's)
			lz += 8.0
			continue
		var s := SpotLight3D.new()
		s.position = Vector3(0, HALL_H - 2.45, lz)
		s.rotation.x = -PI / 2
		s.spot_range = HALL_H + 4.0
		# (2026-12-19, owner: "generally a little bright and too even": POOLS - each lamp a cone of 26 degrees, a pool of
		# light on the floor under it and dusk between; it was 58, the whole nave one wash)
		s.spot_angle = 26.0 if not plain else 58.0
		s.spot_angle_attenuation = 1.4
		s.spot_attenuation = 0.6
		# (owner 2026-12-15: an arcade's ambience - low and warm, the colour from the accents and the games)
		s.light_color = Color(1.0, 0.96, 0.9) if plain else Color(1.0, 0.84, 0.66)
		s.light_energy = 3.2 if plain else 3.4
		s.shadow_enabled = true
		s.shadow_blur = 3.0
		s.shadow_bias = 0.05
		add_child(s)
		hall_lamps.append(s)
		hall_lamp_energy.append(s.light_energy)
		var rod := _box(Vector3(0.05, 2.25, 0.05), Vector3(0, HALL_H - 1.15, lz), steel)   # (its rod, from the deck)
		var shade := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.12
		cone.bottom_radius = 0.42
		cone.height = 0.4
		cone.cap_bottom = false
		shade.mesh = cone
		var shade_mat := Look.paint(Color(0.12, 0.12, 0.13), 0.4, 0.8).duplicate() as StandardMaterial3D
		shade_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		shade.material_override = shade_mat
		shade.position = Vector3(0, HALL_H - 2.4, lz)
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(shade)
		var glass := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = 0.3
		disc.bottom_radius = 0.3
		disc.height = 0.02
		glass.mesh = disc
		var lit := Look.glow(Color(1.0, 0.84, 0.66), 3.0)
		glass.material_override = lit
		glass.position = Vector3(0, HALL_H - 2.38, lz)
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(glass)
		lamp_glass.append(lit)
		lz += 8.0
	# the aisles' own light: a warm line let into each soffit over its screens, and a soft lamp or two under it
	for sx in [-1.0, 1.0]:
		for part in [[-hl, CROSS_Z0, [-24.0, -8.0]], [CROSS_Z1, hl, [27.5]]]:
			var cove := Look.glow(Color(1.0, 0.8, 0.58), 3.0)
			Look.box(self, Vector3(sx * (hw - 1.3), AISLE_H - 0.03, part[0] + 0.5), Vector3(sx * (hw - 1.22), AISLE_H + 0.01, part[1] - 0.5), cove)
			lamp_glass.append(cove)
			for az in part[2]:
				var soft := Look.omni(self, Vector3(sx * (NAVE + hw) / 2.0, AISLE_H - 1.2, az), Color(1.0, 0.8, 0.58), 0.7, 13.0, 0xFFFFF, false)
				soft.light_specular = 0.0
				hall_lamps.append(soft)
				hall_lamp_energy.append(soft.light_energy)
	# the wall of the way in, washed in pools from a track: a gallery wall waiting for its pictures (stage 3)
	_box(Vector3(NAVE * 2.0 - 2.0, 0.06, 0.06), Vector3(0, 9.0, hl - 4.2), steel).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for rx in [-8.0, 0.0, 8.0]: _box(Vector3(0.025, HALL_H - 1.5 - 9.0, 0.025), Vector3(rx, (HALL_H - 1.5 + 9.0) / 2.0, hl - 4.2), steel)
	for wx in [-7.5, -3.5, 3.5, 7.5]:
		var wash := Look.spot(self, Vector3(wx, 8.9, hl - 4.2), Vector3(wx, 3.0, hl), Color(1.0, 0.9, 0.76), 4.5, 14.0, 36.0, 0xFFFFF, false)
		wash.spot_angle_attenuation = 2.2   # (a soft pool, no edge)
		hall_lamps.append(wash)
		hall_lamp_energy.append(wash.light_energy)
		var can := _box(Vector3(0.12, 0.12, 0.28), Vector3(wx, 8.86, hl - 4.2), steel)
		can.look_at_from_position(can.position, Vector3(wx, 3.0, hl))
		can.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# the piers between nave and aisles; the four at the crossing's corners dressed as trees (owner 2026-12-15)
	# (owner 2026-12-18: their nave side flush with the upper walls' face, none across the parade; one pier a side
	# under the north upper wall, to its soffit; the trees' go on up to the sky)
	for sx in [-1.0, 1.0]:
		_column(Vector3(sx * (NAVE + 0.6), 0, -20.0), 0.6, AISLE_H - 0.12)
		for cz in [CROSS_Z0 + 0.6, CROSS_Z1 - 0.6]:
			_column(Vector3(sx * (NAVE + 0.6), 0, cz), 0.6)
			if not tries.has("notrees"):
				_tree(Vector3(sx * (NAVE + 0.6), 0, cz), 0.6)
				columns[-1].y = 1.0
	# the light of the place
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.98, 0.95) if tries.has("plainlights") else Color(0.8, 0.84, 1.0)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.05
	env.ssao_enabled = not tries.has("nossao")
	env.ssr_max_steps = 64
	env.ssr_fade_in = 0.15
	env.ssr_fade_out = 2.0
	env.ssr_depth_tolerance = 0.3
	Look.filmic = not tries.has("agx")
	Look.environment(env, 0 if tries.has("nogi") else 1, not tries.has("nossao"))
	Ui.setup(Look.root)
	if tries.has("noglow"): env.glow_enabled = false
	if tries.has("nomsaa"): get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


# A lamp one can see for a light that had none (owner 2026-12-18: "realistic sources for our lights where we can"): a
# small black can at the light's place, turned the way it shines, its glass alight, on a stem up to `hang_y` (a
# soffit or the roof). Casts no shadow (it sits in its own light).
func _spot_can(at: Vector3, aim: Vector3, hang_y: float, size := 1.0) -> Node3D:
	var steel := Look.paint(Color(0.085, 0.085, 0.095), 0.5, 0.5)
	var holder := Node3D.new()
	add_child(holder)
	holder.position = at
	var head := Node3D.new()
	holder.add_child(head)
	head.look_at_from_position(at, aim, Vector3.UP if absf((aim - at).normalized().y) < 0.99 else Vector3.RIGHT)   # (in the world's terms)
	var parts: Array[MeshInstance3D] = []
	var body := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.07 * size
	c.bottom_radius = 0.09 * size
	c.height = 0.24 * size
	body.mesh = c
	body.material_override = steel
	body.rotation.x = PI / 2.0   # (its axis along the beam, the wide end forward)
	body.position.z = 0.1 * size
	head.add_child(body)
	parts.append(body)
	var glass := MeshInstance3D.new()
	var d := CylinderMesh.new()
	d.top_radius = 0.075 * size
	d.bottom_radius = 0.075 * size
	d.height = 0.01
	glass.mesh = d
	var lit := Look.glow(Color(1.0, 0.93, 0.82), 3.0)
	glass.material_override = lit
	glass.rotation.x = PI / 2.0
	glass.position.z = -0.025 * size
	head.add_child(glass)
	parts.append(glass)
	lamp_glass.append(lit)
	if hang_y > at.y + 0.02:
		var stem := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.03, hang_y - at.y, 0.03)
		stem.mesh = b
		stem.material_override = steel
		stem.position.y = (hang_y - at.y) / 2.0
		holder.add_child(stem)
		parts.append(stem)
	for mi in parts: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return holder


# One of the parade: a game's sprite (art/panels/icons/<icon>.png) as a figure of light on a wall, fitted into w x h
# metres, each of its pixels a square. Dims with the hall's accents.
func _figure(icon: String, at: Vector3, yaw: float, w: float, h: float) -> void:
	var file := Paths.at("art/panels/icons/%s.png" % icon)
	if not FileAccess.file_exists(file): return
	var src := Image.load_from_file(file)
	if src == null: return
	src.convert(Image.FORMAT_RGBA8)
	_cut_out(src)
	# (a clear pixel all round and no wrapping: the far edge's pixels showed as specks along the cut)
	var img := Image.create(src.get_width() + 2, src.get_height() + 2, false, Image.FORMAT_RGBA8)
	img.blit_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), Vector2i(1, 1))
	var k := minf(w / src.get_width(), h / src.get_height())
	var m := StandardMaterial3D.new()
	var tex := ImageTexture.create_from_image(img)
	m.albedo_color = Color(0, 0, 0)
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.texture_repeat = false
	m.emission_enabled = true
	m.emission = Color(1, 1, 1)
	m.emission_texture = tex
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission_energy_multiplier = 1.5
	accent_neon.append(m)
	accent_neon_base.append(1.5)
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(img.get_width() * k, img.get_height() * k)
	mi.mesh = q
	mi.material_override = m
	mi.position = at
	mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


# THE ANDES IN NEON (owner 2026-12-20: "add the vector shape white mountains and stars from Defenda/Andes to dress up
# the dark upper area between the two ceiling overhangs on the left side of the room ... slightly glowing white neon
# pipes and bulbs"): the crossing's west wall over its screens, from overhang to overhang. The shape is the game's own -
# 58 columns of Andes Attack's landscape map (VIC-20, $3200 + row x $B0, rows 1-19; Defenda's the same): its rising
# and falling line characters ($57 / $5F) a white neon tube on clips off the wall, its stars ($49) bulbs. Dims with
# the hall's accents.
const NEON_RANGE := [
	".........*................................................",
	"..........................................................",
	".......................................................*..",
	".................*.*......................................",
	"..........................................................",
	"...............*......................*...................",
	".......*...................................*..............",
	"...*................*.....................................",
	"*.........................................................",
	"..................................*....*..................",
	"..........................................................",
	"........................*.........................*.......",
	"..........*.....*................/\\...*......../\\.........",
	"................................/..\\........../..\\........",
	".............../\\............../....\\...*..../....\\.......",
	"....../\\....../..\\....../\\..../......\\....../......\\......",
	".*.../..\\..../....\\..../..\\../........\\/\\../........\\/\\../",
	"/\\/\\/....\\../......\\../....\\/............\\/............\\/.",
	"..........\\/........\\/....................................",
]
const NEON_CELL := 0.36            # metres a map cell
const NEON_FOOT := 7.6             # the map's bottom edge (the overhangs' soffit)
const NEON_TUBE := 0.032           # the tube's radius
const NEON_OFF := 0.16             # its centre off the wall

# (a star beside the line - the map's left end has one on a peak - left out: a bulb on the tube)
func _neon_near_line(u: int, v: int) -> bool:
	for dv in [-1, 0, 1]:
		for du in [-1, 0, 1]:
			var r: int = v + dv
			var c: int = u + du
			if r < 0 or r >= NEON_RANGE.size() or c < 0 or c >= NEON_RANGE[r].length(): continue
			if NEON_RANGE[r][c] == "/" or NEON_RANGE[r][c] == "\\": return true
	return false

func _neon_range() -> void:
	var cols: int = NEON_RANGE[0].length()
	var rows := NEON_RANGE.size()
	var x := -HALL_W / 2.0 + NEON_OFF
	var z0 := (CROSS_Z0 + CROSS_Z1) / 2.0 + cols * NEON_CELL / 2.0   # (column 0 at the south end: the left, seen from the lawn)
	var at := func(u: float, v: float) -> Vector3:   # a map point (columns, rows down) on the wall
		return Vector3(x, NEON_FOOT + (rows - v) * NEON_CELL, z0 - u * NEON_CELL)
	# the line: each character a diagonal across its cell; runs the same way joined into one straight tube
	var segs: Array = []   # [u0, v0, u1, v1], u0 < u1
	var stars: Array[Vector2] = []
	for v in rows:
		for u in cols:
			var ch: String = NEON_RANGE[v][u]
			if ch == "/": segs.append([u, v + 1, u + 1, v])
			elif ch == "\\": segs.append([u, v, u + 1, v + 1])
			elif ch == "*" and not _neon_near_line(u, v): stars.append(Vector2(u + 0.5, v + 0.5))
	segs.sort_custom(func(a, b): return a[0] < b[0])
	var runs: Array = []
	for sg in segs:
		var last: Array = runs.back() if runs.size() > 0 else []
		if last.size() > 0 and last[2] == sg[0] and last[3] == sg[1] and sign(last[3] - last[1]) == sign(sg[3] - sg[1]):
			last[2] = sg[2]
			last[3] = sg[3]
		else:
			runs.append(sg.duplicate())
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.9, 0.94, 1.0)
	glass.emission_enabled = true
	glass.emission = Color(0.9, 0.95, 1.0)
	glass.emission_energy_multiplier = 2.2
	accent_neon.append(glass)
	accent_neon_base.append(2.2)
	var bulb := StandardMaterial3D.new()
	bulb.albedo_color = Color(1, 1, 1)
	bulb.emission_enabled = true
	bulb.emission = Color(1.0, 0.98, 0.94)
	bulb.emission_energy_multiplier = 3.2
	accent_neon.append(bulb)
	accent_neon_base.append(3.2)
	var clip := Look.paint(Color(0.12, 0.12, 0.13), 0.4)
	var tube := CylinderMesh.new()
	tube.top_radius = NEON_TUBE
	tube.bottom_radius = NEON_TUBE
	tube.height = 1.0
	tube.radial_segments = 10
	tube.rings = 1
	var bend := SphereMesh.new()   # (round at the peaks and valleys, as a bent tube)
	bend.radius = NEON_TUBE
	bend.height = NEON_TUBE * 2.0
	bend.radial_segments = 10
	bend.rings = 5
	var tubes: Array[Transform3D] = []
	var bends: Array[Transform3D] = []
	var clips: Array[Transform3D] = []
	for r in runs:
		var a: Vector3 = at.call(float(r[0]), float(r[1]))
		var b: Vector3 = at.call(float(r[2]), float(r[3]))
		var d := b - a
		var up := d.normalized()
		var side := up.cross(Vector3.RIGHT).normalized()
		tubes.append(Transform3D(Basis(side, up * d.length(), Vector3.RIGHT), (a + b) / 2.0))
		bends.append(Transform3D(Basis(), a))
		bends.append(Transform3D(Basis(), b))
		var n := maxi(1, int(round(d.length() / 1.2)))   # a clip every metre or so
		for k in n:
			var p := a.lerp(b, (k + 0.5) / n)
			clips.append(Transform3D(Basis(Vector3.UP, Vector3.RIGHT * NEON_OFF, Vector3.FORWARD), Vector3(x - NEON_OFF / 2.0, p.y, p.z)))
	var stars_t: Array[Transform3D] = []
	for st in stars:
		var p: Vector3 = at.call(st.x, st.y)
		stars_t.append(Transform3D(Basis(), p))
		clips.append(Transform3D(Basis(Vector3.UP, Vector3.RIGHT * NEON_OFF, Vector3.FORWARD), Vector3(x - NEON_OFF / 2.0, p.y, p.z)))
	var star := SphereMesh.new()
	star.radius = 0.085
	star.height = 0.17
	var stem := CylinderMesh.new()
	stem.top_radius = 0.014
	stem.bottom_radius = 0.014
	stem.height = 1.0
	stem.radial_segments = 6
	stem.rings = 1
	for part in [[tube, glass, tubes], [bend, glass, bends], [star, bulb, stars_t], [stem, clip, clips]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = part[0]
		var list: Array[Transform3D] = part[2]
		mm.instance_count = list.size()
		for i in list.size(): mm.set_instance_transform(i, list[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = part[1]
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)


# An icon with no clear pixels (Ratman's: the game's dark man on its white screen, a whole tile) made a figure: its
# ground (the corners' colour) cleared, the rest white (owner 2026-12-20: "invert the colour here and cut it out so the
# ratman is a clean white sprite").
func _cut_out(img: Image) -> void:
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a < 0.5: return   # (it has its own cut-out)
	var ground := img.get_pixel(0, 0)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			var same := absf(c.r - ground.r) + absf(c.g - ground.g) + absf(c.b - ground.b) < 0.1
			img.set_pixel(x, y, Color(1, 1, 1, 0) if same else Color(1, 1, 1, 1))


# The lawn's sky: a sheet of light, blue with square clouds, half a metre to the block - a ceiling seen from below
# (size: x by z) or a wall facing west (size: z by y), its middle at `at`. Dims with the hall's accents.
# (owner 2026-12-19: "the HB sky element should have a CRT effect on it like the house sprite has": hall_sky.gdshader
# - the same tube as the house's, a block a character cell. THE CLOUDS DRIFT, and the ceiling's throw their shadows:
# the sun stands over the sky (_build_lawn), a box over each cloud's row shades it - _sky_drift.)
const SKY_ENERGY := 0.9
const CLOUD_SPEED := 0.11           # metres a second, eastwards
var sky_mats: Array[ShaderMaterial] = []
var sky_wide: Array[float] = []     # each sky's width in metres (its drift's period)
var sky_shift := 0.0                # metres the clouds have gone
var cloud_boxes: Array = []         # the ceiling's clouds' rows: [x at the start, z, long, wide] in the world
var cloud_mm: MultiMesh
var sun_bias := -1.0
var cloud_mat: ShaderMaterial          # (cloud_shade.gdshader: the drift; --x=cloudsmoved: by the transforms, as before)
var cloud_x0 := 0.0                 # the ceiling's west edge, and its width (the clouds come round)
var cloud_w := 1.0
var cloud_k := 1.0                  # 1 the shadows, 0 none (the lawn being played: nothing crosses the game's picture)

func _sky(at: Vector3, size: Vector2, wall: bool) -> void:
	var w := int(ceil(size.x * 2.0))
	var h := int(ceil(size.y * 2.0))
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	img.fill(Color(0.32, 0.6, 1.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1984 + int(wall)
	for c in w * h / 210:   # (a cloud: a few rows of blocks, each row shorter than the one under it; round the picture's sides)
		var cx := rng.randi_range(0, w - 1)
		var cy := rng.randi_range(2, h - 8)
		var n := rng.randi_range(7, 13)
		for row in 4:
			var cut := row * rng.randi_range(1, 2)
			if n - 2 * cut <= 0: continue
			for i in range(cut, n - cut):
				img.set_pixel((cx + i) % w, cy + 3 - row, Color(1.0, 1.0, 1.0) if row > 0 else Color(0.86, 0.92, 1.0))
			if not wall:
				var bw := size.x / w
				var bh := size.y / h
				cloud_boxes.append([at.x - size.x / 2.0 + (cx + n / 2.0) * bw, at.z - size.y / 2.0 + (cy + 3 - row + 0.5) * bh, (n - 2 * cut) * bw, bh])
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	var m := ShaderMaterial.new()
	m.shader = load("res://hall_sky.gdshader") as Shader
	m.set_shader_parameter("picture", tex)
	m.set_shader_parameter("soft", tex)
	m.set_shader_parameter("blocks", Vector2(w, h))
	m.set_shader_parameter("energy", SKY_ENERGY)
	sky_mats.append(m)
	sky_wide.append(size.x)
	var mi := MeshInstance3D.new()
	if wall:
		var q := QuadMesh.new()
		q.size = size
		mi.mesh = q
		mi.rotation.y = -PI / 2.0
	else:
		var q := PlaneMesh.new()
		q.size = size
		q.flip_faces = true
		mi.mesh = q
		cloud_x0 = at.x - size.x / 2.0
		cloud_w = size.x
		# the clouds' shadows: a box over each row, seen by the sun alone
		cloud_mm = MultiMesh.new()
		cloud_mm.transform_format = MultiMesh.TRANSFORM_3D
		cloud_mm.mesh = BoxMesh.new()
		cloud_mm.instance_count = cloud_boxes.size() * 2
		var shade := MultiMeshInstance3D.new()
		shade.multimesh = cloud_mm
		if not tries.has("cloudsmoved"):
			cloud_mat = ShaderMaterial.new()
			cloud_mat.shader = load("res://cloud_shade.gdshader") as Shader
			cloud_mat.set_shader_parameter("x0", cloud_x0)
			cloud_mat.set_shader_parameter("w", cloud_w)
			shade.material_override = cloud_mat
			for i in cloud_boxes.size():
				var c: Array = cloud_boxes[i]
				var t := Transform3D(Basis.from_scale(Vector3(c[2], 0.1, c[3])), Vector3(c[0], HALL_H + 0.3, c[1]))
				cloud_mm.set_instance_transform(i * 2, t)
				cloud_mm.set_instance_transform(i * 2 + 1, t)
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		shade.custom_aabb = AABB(Vector3(cloud_x0 - 8.0, HALL_H, at.z - size.y / 2.0 - 1.0), Vector3(size.x + 16.0, 1.0, size.y + 2.0))
		shade.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		add_child(shade)
	mi.material_override = m
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


# The sun's shafts in the hall's air (hall_shafts.gdshader): one volume over the crossing.
var shaft_mat: ShaderMaterial
const SHAFT_POWER := 0.0204        # (owner 2026-12-19: "a little strong ... reduce the strength by around 40%": was 0.034)

func _build_shafts() -> void:
	# (one box over the crossing; the shader adds the light up along each line of sight through it)
	var lo := Vector3(-18.0, 0.0, -7.0)
	var hi := Vector3(16.3, HALL_H, 23.0)
	var box := BoxMesh.new()
	box.size = hi - lo
	shaft_mat = ShaderMaterial.new()
	shaft_mat.shader = load("res://hall_shafts.gdshader") as Shader
	shaft_mat.set_shader_parameter("picture", sky_mats[0].get_shader_parameter("picture"))
	shaft_mat.set_shader_parameter("sun", SUN_AT)
	shaft_mat.set_shader_parameter("axis", (SUN_AIM - SUN_AT).normalized())
	shaft_mat.set_shader_parameter("cone_cos", cos(deg_to_rad(SUN_ANGLE)))
	shaft_mat.set_shader_parameter("roof_y", HALL_H)
	shaft_mat.set_shader_parameter("sky_rect", Vector4(cloud_x0, CROSS_Z0, cloud_w, CROSS_Z1 - CROSS_Z0))
	shaft_mat.set_shader_parameter("bay_at", Vector2(-HALL_W / 2 + 2.0, CROSS_Z0 + 3.0))
	shaft_mat.set_shader_parameter("power", SHAFT_POWER)
	# the glass's unevenness - what makes rays of the light: a noise over the sky, made once
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.045
	fn.fractal_type = FastNoiseLite.FRACTAL_FBM
	fn.fractal_octaves = 2
	fn.fractal_lacunarity = 3.6
	fn.fractal_gain = 0.4
	shaft_mat.set_shader_parameter("streaks", ImageTexture.create_from_image(fn.get_seamless_image(512, 256)))
	shaft_mat.set_shader_parameter("box_min", lo)
	shaft_mat.set_shader_parameter("box_max", hi)
	var mi := MeshInstance3D.new()
	mi.mesh = box
	mi.position = (lo + hi) / 2.0
	mi.material_override = shaft_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(mi)


# The sky's clouds drifting east, their shadows under them (once a frame). The wall's sky is the far sky: slower.
func _sky_drift(delta: float) -> void:
	if tries.has("stillsky"): delta = 0.0
	sky_shift += delta * CLOUD_SPEED
	cloud_k = move_toward(cloud_k, 0.0 if play == Play.LAWN or tries.has("noclouds") else 1.0, delta / 2.0)
	for i in sky_mats.size():
		sky_mats[i].set_shader_parameter("shift", -fposmod(sky_shift * (1.0 if i == 0 else 0.35), sky_wide[i]) / sky_wide[i])
	if shaft_mat != null:
		shaft_mat.set_shader_parameter("shift", sky_mats[0].get_shader_parameter("shift"))
		# (with the sun: down for a game on the wall, up as the hall wakes; no gaps while the lawn is played)
		shaft_mat.set_shader_parameter("power", SHAFT_POWER * lawn_sun.light_energy / SUN_ENERGY * lerpf(0.2, 1.0, cloud_k) * (1.0 if gfx.get("haze", true) else 0.0))
	if cloud_mm == null: return
	if cloud_mat != null:
		cloud_mat.set_shader_parameter("shift", fposmod(sky_shift, cloud_w))
		cloud_mat.set_shader_parameter("k", cloud_k)
		# the sun (a spot) alone redraws its shadow - the clouds' drifting in it: Godot keeps a lamp's shadow until a
		# thing in its reach moves or the lamp's shadow settings change; the clouds move in their shader now, so the
		# sun's bias is stirred by a millionth each frame (and the hall's other lamps keep theirs)
		if lawn_sun != null and lawn_sun.shadow_enabled and cloud_k > 0.0:
			if sun_bias < 0.0: sun_bias = lawn_sun.shadow_bias
			lawn_sun.shadow_bias = sun_bias + (0.000001 if frame_count % 2 == 0 else 0.0)
		return
	for i in cloud_boxes.size():
		var c: Array = cloud_boxes[i]
		var x := cloud_x0 + fposmod(c[0] + sky_shift - cloud_x0, cloud_w)
		var basis := Basis.from_scale(Vector3(c[2] * cloud_k, 0.1, c[3] * cloud_k))
		cloud_mm.set_instance_transform(i * 2, Transform3D(basis, Vector3(x, HALL_H + 0.3, c[1])))
		cloud_mm.set_instance_transform(i * 2 + 1, Transform3D(basis, Vector3(x - cloud_w if x > cloud_x0 + cloud_w / 2.0 else x + cloud_w, HALL_H + 0.3, c[1])))


func _column(at: Vector3, radius: float, top := HALL_H) -> void:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = top
	c.radial_segments = 48
	mi.mesh = c
	mi.material_override = Look.surface("wallpaper_a", Color(1.0, 0.99, 0.97), 2.5, true, 1.0, 0.7)
	mi.position = at + Vector3(0, top / 2, 0)
	add_child(mi)
	columns.append(Vector3(at.x, radius, at.z))
	# (a steel shoe at its foot, a collar under what it carries)
	for part in [[0.11, 0.22, 0.11], [0.06, 0.35, top - 0.175]]:
		var ring := MeshInstance3D.new()
		var rc := CylinderMesh.new()
		rc.top_radius = radius + part[0]
		rc.bottom_radius = radius + part[0]
		rc.height = part[1]
		rc.radial_segments = 48
		ring.mesh = rc
		ring.material_override = Look.paint(Color(0.085, 0.085, 0.095), 0.5, 0.5)
		ring.position = at + Vector3(0, part[2], 0)
		add_child(ring)


# A column dressed as a tree, in the lawn's voxels: bark round it from the floor, a crown of leaves, and the white
# column going on up out of the top to the ceiling.
func _tree(at: Vector3, radius: float) -> void:
	const V := 0.36                      # a voxel
	const N := 19                        # the grid across (odd: the column down the middle)
	const H := 30                        # ... and up
	const CROWN_Y := 7.6
	var rich := func(c: Color) -> Color: return Color.from_hsv(c.h, minf(1.0, c.s * 1.5), minf(1.0, c.v * 1.12))
	var bark: Array[Color] = [rich.call(Lawn.PAL[9]), rich.call(Lawn.PAL[8]), rich.call(Lawn.PAL[9]).darkened(0.25)]
	var leaf: Array[Color] = [rich.call(Lawn.PAL[5]), rich.call(Lawn.PAL[5]).darkened(0.25), rich.call(Lawn.PAL[13]), rich.call(Lawn.PAL[5])]
	var seed_n := int(at.x * 7.0 + at.z * 13.0)
	var filled := PackedByteArray()      # 0 empty, 1.. a colour (bark 1-3, leaves 4-7)
	filled.resize(N * N * H)
	var mid := (N - 1) / 2.0
	for y in H:
		for z in N:
			for x in N:
				var p := Vector3((x - mid) * V, (y + 0.5) * V, (z - mid) * V)
				var flat := Vector2(p.x, p.z).length()
				var r := float(hash([x, y, z, seed_n]) % 1000) / 1000.0
				var kind := 0
				# the trunk: thick at the foot, roots spreading on the floor
				var trunk := radius + 0.3 + maxf(0.0, 0.9 - p.y) * 0.7
				if p.y < CROWN_Y - 1.0 and flat < trunk + (r - 0.5) * 0.3 and flat > radius - V:
					kind = 1 + int(r * 2.99)
				# the crown: a lumpy ball, flatter underneath
				var d := Vector3(p.x, (p.y - CROWN_Y) * (1.45 if p.y < CROWN_Y else 1.1), p.z).length()
				var lump := sin(p.x * 1.9 + seed_n) * sin(p.z * 2.3) * sin(p.y * 2.1) * 0.55
				if d < 2.9 + lump + (r - 0.5) * 0.5 and flat > radius - V:
					kind = 4 + int(r * 3.99)
				filled[(y * N + z) * N + x] = kind
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dirs := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
	for y in H:
		for z in N:
			for x in N:
				var kind := filled[(y * N + z) * N + x]
				if kind == 0: continue
				var colour: Color = bark[kind - 1] if kind < 4 else leaf[kind - 4]
				var c := Vector3((x - mid) * V, (y + 0.5) * V, (z - mid) * V)
				for dir in dirs:
					var nx: int = x + dir.x
					var ny: int = y + dir.y
					var nz: int = z + dir.z
					if nx >= 0 and nx < N and ny >= 0 and ny < H and nz >= 0 and nz < N and filled[(ny * N + nz) * N + nx] != 0:
						continue
					var n := Vector3(dir)
					var u := Vector3(n.y, n.z, n.x)
					var w := n.cross(u)
					var shade := colour if dir.y > 0 else colour.darkened(0.3 if dir.y < 0 else 0.16)
					var q := [c + (n - u - w) * V / 2.0, c + (n + u - w) * V / 2.0, c + (n + u + w) * V / 2.0, c + (n - u + w) * V / 2.0]
					for i in [0, 2, 1, 0, 3, 2]:
						st.set_normal(n)
						st.set_color(Color(shade.r, shade.g, shade.b, 1.0 if kind >= 4 else 0.0))   # (alpha: a leaf - it glows)
						st.add_vertex(q[i])
	var mat := ShaderMaterial.new()
	mat.shader = load("res://tree.gdshader") as Shader
	tree_mats.append(mat)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.position = at
	mi.layers = 2   # (the crown's own lamp leaves the tree alone: lit from inside it went pale)
	add_child(mi)
	# the crown is the lawn's green light (owner 2026-12-15: "the green on the trees ... the light source for the
	# green ambience there"): its leaves glow, a lamp in its middle throws their colour down and round
	if not tries.has("plainlights"):
		_accent(at + Vector3(0, CROWN_Y - 0.5, 0), GREEN, 5.0, 17.0)
		accent_lamps[-1].light_cull_mask = 0xFFFFF & ~2


# A flowing wall's line: its x at t (0..1 along it).
func _wall_x(x0: float, sway: float, t: float) -> float:
	return x0 + sway * sin(t * TAU * 0.75) * (0.35 + 0.65 * t)


# ---------------------------------------------------------------------------------------------------- the wall

# A room's screen set up with its game - and that game's other versions, if it has any (VERSIONS: X on its mark).
func set_up_screen(s: Screen, game: String, port: int, ud: String, loops: String) -> void:
	var list: Array = VERSIONS.get(game, [])
	if list.size() < 2:
		s.setup(game, port, ud.path_join(game), loops)
		return
	s.setup_versions(list, port, ud, loops, versions_port)
	versions_port += list.size() - 1


func _screen_centre() -> Vector3:
	return Vector3(0, SCREEN_BOTTOM + SCREEN_H / 2, SCREEN_Z)


# The wall has a game (at the start, and after X picked its next version): its link, the part of its picture
# shown (WALL_CROPS: each game's measured part; a game not there shows its whole picture, its shape kept, black
# either side) - and the floor's mirror with it.
func _wall_changed() -> void:
	wall = wall_screen.exhibit
	wall_screen.always_live = wall_screen.film == null   # (no film yet: its game runs all the time)
	wall_crop = WALL_CROPS.get(wall_screen.game_id, Rect2())
	if wall_crop.size.x <= 0.0:   # (a game with no measured part: its whole picture)
		var wide := (SCREEN_W / SCREEN_H) / (4.0 / 3.0)
		wall_crop = Rect2(-(wide - 1.0) / 2.0, 0.0, wide, 1.0)
	floor_material.set_shader_parameter("picture", wall_screen.shown)
	floor_shows = wall_screen.shown
	for m in [wall_screen.material, floor_material]:
		m.set_shader_parameter("uv_at", wall_crop.position)
		m.set_shader_parameter("uv_size", wall_crop.size)


# Is this the museum in a headset? For a room's setup(): the rooms are made before `vr` is (2026-12-28 - the holodeck
# asked `vr != null` there, so its games kept the flat screen's way of showing: no depth in a headset, eyes that disagree).
func headset() -> bool:
	return VrTrial.wanted(tries)


func _build_screens(ud: String) -> void:
	Screen.raw_films = not tries.has("videofilms")
	if tries.has("testfilms"): Screen.raw_dir = Paths.at("logs/testfilms")
	var root := Paths.repo()
	var loops := "" if auto_play or tries.has("noloops") else Paths.at("Museum/loops")
	# the wall
	wall_screen = Screen.new()
	wall_screen.big = true
	wall_screen.w = SCREEN_W
	wall_screen.h = SCREEN_H
	wall_screen.spot_off = PLAY_SPOT.z - SCREEN_Z
	wall_screen.cased = true
	wall_screen.deep = 0.058
	wall_screen.position = _screen_centre()
	add_child(wall_screen)
	var list := []
	for g in WALL_GAMES:
		if g[2] == wall_game: list.push_front(g)
		else: list.append(g)
	if list[0][2] == wall_game:
		wall_screen.setup_versions(list, WALL_VERSIONS_PORT, ud, loops)
	else:   # (--wall= some other game: that one alone)
		wall_screen.setup(wall_game, WALL_PORT, ud.path_join(wall_game), loops)
	screens.append(wall_screen)
	_breathe()
	wall_screen.loudness = 0.8   # (owner 2026-12-15: Gridrunner's sound down by a fifth - every game on the wall)
	_wall_changed()
	var centre := _screen_centre()
	# the screen's light: a lamp in front of each cell of the picture, the colour of that cell
	for gy in GRID_Y:
		for gx in GRID_X:
			# (the middle row casts the columns' shadows: spots facing into the hall, one shadow pass each - an omni
			# light's shadow is six; owner 2026-12-16, "be efficient": 0.9 ms -> a quarter of it)
			var o: Light3D
			if gy == 1:
				var sp := SpotLight3D.new()
				sp.spot_range = 60.0
				sp.spot_angle = 80.0
				sp.spot_attenuation = 1.3
				sp.spot_angle_attenuation = 0.3
				sp.rotation.y = PI   # (out of the wall, down the hall: +z)
				o = sp
			else:
				var om := OmniLight3D.new()
				om.omni_range = 60.0
				om.omni_attenuation = 1.3
				o = om
			o.position = Vector3(
				centre.x + (float(gx) + 0.5 - GRID_X / 2.0) * SCREEN_W / GRID_X,
				centre.y + (GRID_Y / 2.0 - float(gy) - 0.5) * SCREEN_H / GRID_Y,
				SCREEN_Z + 2.2)
			o.light_energy = 0.0
			o.light_specular = 0.0   # (no lamp-shaped glints on the polished floor: its shader shows the screen itself)
			o.shadow_enabled = gy == 1 and gx == GRID_X / 2   # (one casts the piers' shadows: three, each reaching the whole hall, cost 0.5 ms)
			add_child(o)
			glow_lamps.append(o)
			glow_now.append(Color(0, 0, 0))
	# the room's games, in the order of their years from the big wall's end (owner 2026-12-15: ten on the flowing
	# wall were a lot - four go to the outer wall beside it, and all are bigger): the first two on the outer west
	# wall before the flowing wall begins, six along the flowing wall (hung a little off it, turned as it turns),
	# the last two on the outer wall past its end
	if tries.has("noroom"): return
	# (the overhaul: BIG - 5.9 m across, on the dark outer walls under the aisles' soffits. The three earliest in the
	# east aisle, by the machines; then round from the way in, in the order of their years: the west bay by the door,
	# the crossing's west wall either side of Hover Bovver's own screen, the west aisle up to the Sheep in Space
	# corridor; the last in the east bay by the door)
	# THE PLACES (owner 2026-12-20): Headbangers Heaven OVER THE WAY IN, very large ("centred, leaving about 2 metres
	# to the side next to the hanging wall sections"); Laser Zone in its old place (the west bay by the door); Blitzkrieg
	# and Traxx on the wall of the way in, in its corners at right angles to Laser Zone and Hellgate - each corner ONE
	# MARK for its two screens ("the same spot could work for both games in that corner depending on which game the
	# player faces"); Attack of the Mutant Camels and Abductor swapped.
	# Each: [wall, along, a corner's] - wall 1 east / -1 west (along: z), 0 the way in's (along: -1 its west corner, 1
	# its east, 0 over the door); a corner's: its mark the corner's (CORNER_SPOT out from both walls).
	# (later the same day: AMC to Laser Zone's old place on the west wall, Ratman in AMC's on the east)
	const PLACE := [[1, -24.5], [-1, 2.8], [1, -6.5], [0, -1.0, true], [0, 0.0], [-1, 27.5, true], [0, 1.0, true],
		[-1, 20.0], [-1, -6.5], [-1, -15.5], [-1, -24.5], [1, 27.5, true], [1, -15.5]]
	for i in ROOM.size():
		var s := Screen.new()
		var side: float = PLACE[i][0]
		var along: float = PLACE[i][1]
		var over := side == 0.0 and along == 0.0
		s.w = OVER_W if over else 5.9
		s.h = s.w * 0.75
		s.spot_off = OVER_SPOT if over else 5.6
		s.year = ROOM[i][0]
		s.title = ROOM[i][1]
		s.cut_black = ROOM[i][3]
		if ROOM[i].size() > 4: s.dim = ROOM[i][4]
		if side != 0.0:
			s.position = Vector3(side * (HALL_W / 2 - 0.1), 0.9 + s.h / 2.0, along)
			s.rotation.y = -side * PI / 2.0
		else:
			s.position = Vector3(along * DOOR_SCREEN_X, (OVER_FOOT if over else 0.9) + s.h / 2.0, HALL_L / 2 - 0.1)
			s.rotation.y = PI
		if PLACE[i].size() > 2:   # (a corner's: the mark between its two screens, drawn by the side wall's)
			var cx: float = side if side != 0.0 else along
			s.spot_shared = true
			s.spot_at = Vector3(cx * (HALL_W / 2 - CORNER_SPOT), 0, HALL_L / 2 - CORNER_SPOT)
			s.spot_mark = side != 0.0
		s.deep = 0.098
		s.cased = true
		s.lamp_boost = 1.0 if over else 2.4   # (owner 2026-12-18: the screens to really light the place)
		if over: s.res = "1920x1440"   # (seen big, from the lawn)
		add_child(s)
		# the wall round it washed in warm white (owner 2026-12-18: on a lit wall a black-backed game is a picture, not a
		# hole) - from a can under the aisle's soffit (over the lawn: on an arm from the wall); none over the door
		if not over:
			var n := Vector3(-side, 0, 0) if side != 0.0 else Vector3(0, 0, -1)
			var aim := Vector3(s.position.x, 3.4, s.position.z) - n * 0.1
			var wash := Look.spot(self, Vector3(aim.x, AISLE_H - 0.3, aim.z) + n * 3.4, aim, Color(1.0, 0.93, 0.82), 4.5, 12.0, 62.0, 0xFFFFF, false)
			wash.spot_angle_attenuation = 1.6
			var over_lawn: bool = side != 0.0 and along > CROSS_Z0 and along < CROSS_Z1   # (no soffit there: it hangs from the roof)
			var can := _spot_can(wash.position, aim, 0.0 if over_lawn else AISLE_H - 0.12, 1.5)
			if over_lawn:   # (2026-12-19: on an arm from the wall - it hung 8 m down from the sky)
				Look.box(self, wash.position + Vector3(0, 0.02, -0.02), Vector3(side * HALL_W / 2, wash.position.y + 0.06, along + 0.02), Look.paint(Color(0.085, 0.085, 0.095), 0.5, 0.5)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			wash.light_specular = 0.0
			hall_lamps.append(wash)
			hall_lamp_energy.append(wash.light_energy)
		set_up_screen(s, ROOM[i][2], SCREEN_PORT + i, ud, loops)
		screens.append(s)
		_breathe()
	vault = Screen.new()
	vault.vault_r = VAULT_R
	vault.vault_len = VAULT_L
	vault.film_at = 60.0
	vault.res = "1920x1440"   # (owner 2026-12-18: we stand right under it)
	vault.spot_off = VAULT_L / 2.0 - 3.5   # (its mark: a few steps in from the hall)
	vault.position = Vector3(VAULT_X, 0, -HALL_L / 2 - VAULT_L / 2.0)
	add_child(vault)
	vault.setup(VAULT_GAME, SCREEN_PORT + ROOM.size(), ud.path_join(VAULT_GAME), loops)
	screens.append(vault)
	_tex_step("the hall")
	room2 = Room2.new()
	add_child(room2)
	if tries.has("memcheck"): MemCheck.say("room2")
	var room2_n0 := Exhibit.everyone.size()
	room2.setup(self, VAULT_X, VAULT_R, -HALL_L / 2 - VAULT_L, ud, loops, SCREEN_PORT + 20)
	_room_owns("room2", room2_n0)   # (its games: ROOMS ONLY WHERE NEEDED)
	_tex_step("room2")
	for x in tries:
		if x == "pano" or x == "leave" or x.begins_with("face"): room2.auto = x
	room3 = Room3.new()
	add_child(room3)
	if tries.has("memcheck"): MemCheck.say("room3")
	var room3_n0 := Exhibit.everyone.size()
	room3.setup(self, room2, ud, SCREEN_PORT + 40)
	_room_owns("room3", room3_n0)   # (its games: ROOMS ONLY WHERE NEEDED)
	_tex_step("room3")
	room4 = Room4.new()
	add_child(room4)
	if tries.has("memcheck"): MemCheck.say("room4")
	var room4_n0 := Exhibit.everyone.size()
	room4.setup(self, room3, ud, SCREEN_PORT + 45)   # (and + 46: the VLM; + 47, 48, 57: the cartridges)
	_room_owns("room4", room4_n0)   # (its games: ROOMS ONLY WHERE NEEDED)
	_tex_step("room4")
	room5 = Room5.new()
	add_child(room5)
	if tries.has("memcheck"): MemCheck.say("room5")
	var room5_n0 := Exhibit.everyone.size()
	room5.setup(self, room4, ud, SCREEN_PORT + 50)   # (the tunnel's VLM2)
	_room_owns("room5", room5_n0)   # (its games: ROOMS ONLY WHERE NEEDED)
	_tex_step("room5")
	room6 = Room6.new()
	add_child(room6)
	if tries.has("memcheck"): MemCheck.say("room6")
	var room6_n0 := Exhibit.everyone.size()
	room6.setup(self, room5, ud, SCREEN_PORT + 60)   # (Neon; + 61: Space Giraffe; + 62: Gridrunner Revolution)
	_room_owns("room6", room6_n0)   # (its games: ROOMS ONLY WHERE NEEDED)
	_tex_step("room6")
	room7 = Room7.new()
	add_child(room7)
	if tries.has("memcheck"): MemCheck.say("room7")
	var room7_n0 := Exhibit.everyone.size()
	room7.setup(self, room6, ud, SCREEN_PORT + 62)   # (+ 63: Goat Up VR; + 62: Gridrunner Revolution, room6.gd's screen)
	_room_owns("room7", room7_n0)   # (its games: ROOMS ONLY WHERE NEEDED)
	_tex_step("room7")
	room8 = Room8.new()
	add_child(room8)
	if tries.has("memcheck"): MemCheck.say("room8")
	var room8_n0 := Exhibit.everyone.size()
	room8.setup(self, room7, ud, SCREEN_PORT + 64)   # (the holodeck: Gridrunner 2018 VR; + 65: Minotaur Rescue VR)
	_room_owns("room8", room8_n0)   # (its games: ROOMS ONLY WHERE NEEDED)
	_tex_step("room8")
	room4.not_up = func(p: Vector3) -> bool: return room7.owns(p) or room8.owns(p)   # (the Tower's ramp, the holodeck's level: not the plain)
	boards = Boards.new()
	boards.setup(self)
	# the three handhelds on their table on the void's landing (room6.gd table_at: 0 the Pocket PC, 1 the iPad, 2 the
	# Vita), their tops away from the tunnel's door
	var project := Paths.repo()
	pocketpc = PocketPc.new()
	add_child(pocketpc)
	pocketpc.setup(self, room6, project, ud, SCREEN_PORT + 52, room6.table_at(0), room6.hand_yaw(0))   # (+ 52 .. 54: its three games)
	ipad_carry = IpadCarry.new()
	add_child(ipad_carry)
	ipad_carry.setup(self, room6, project, ud, room6.table_at(1), room6.hand_yaw(1))   # (its own ports, ipad.gd)
	vita = Vita.new()
	add_child(vita)
	vita.setup(self, room6, project, ud, SCREEN_PORT + 70, room6.table_at(2), room6.hand_yaw(2))
	for x in tries:
		if x in ["zone", "zonetv", "zoneplay"]: room4.auto = x
	for x in tries:
		if x in ["sit", "box", "robe"] or (x.begins_with("st") and x.length() == 3): room3.auto = x
		if x == "stmenu": room3.auto_menu = true


# The room's light from the wall's picture: each cell's average colour to its lamp.
func _light_from(data: PackedByteArray, w: int, h: int) -> void:
	if data.size() < w * h * 4 or w < GRID_X or h < GRID_Y: return
	const S := 6
	for gy in GRID_Y:
		for gx in GRID_X:
			var r := 0.0
			var g := 0.0
			var b := 0.0
			for sy in S:
				var y := int((gy + (sy + 0.5) / S) * h / GRID_Y)
				for sx in S:
					var x := int((gx + (sx + 0.5) / S) * w / GRID_X)
					var i := (y * w + x) * 4
					r += data[i]
					g += data[i + 1]
					b += data[i + 2]
			var n := float(S * S) * 255.0
			_glow_cell(gy * GRID_X + gx, Color(pow(r / n, 2.2), pow(g / n, 2.2), pow(b / n, 2.2)))


func _glow_cell(k: int, c: Color) -> void:
	glow_now[k] = glow_now[k].lerp(c, 0.5)
	var c2 := glow_now[k]
	var peak := maxf(c2.r, maxf(c2.g, c2.b))
	var lamp := glow_lamps[k]
	if peak < 0.0005:
		lamp.light_energy = 0.0
	else:
		lamp.light_color = Color(c2.r / peak, c2.g / peak, c2.b / peak)
		lamp.light_energy = peak * 80.0 * room_level * lerpf(0.3, 1.0, wake_k)   # (the hall waking: _hall_lights)


# The wall's film as light, from light_probe.gd: w x h of its picture's light (each the average of its part), into the
# GRID_X x GRID_Y lamps - each the probe's pixels whose middles lie in its part.
func light_read(cols: PackedColorArray, w: int, h: int) -> void:
	if wall_screen == null or wall_screen.live or not wall_screen.filming: return   # (the game has come since it asked)
	for gy in GRID_Y:
		for gx in GRID_X:
			var sum := Color(0, 0, 0)
			var n := 0
			for y in h:
				if int((y + 0.5) * GRID_Y / h) != gy: continue
				for x in w:
					if int((x + 0.5) * GRID_X / w) != gx: continue
					sum += cols[y * w + x]
					n += 1
			if n > 0: _glow_cell(gy * GRID_X + gx, sum / float(n))


# ---------------------------------------------------------------------------------------------------- the lawn

func _build_lawn() -> void:
	lawn = Lawn.new(LAWN_CELL)
	lawn.position = LAWN_AT
	add_child(lawn)
	# the soil it grows from: a dark bed a hand's width proud of the concrete, a pale kerb round it
	var sz := lawn.size()
	_box(Vector3(sz.x + 0.5, 0.05, sz.y + 0.5), LAWN_AT + Vector3(0, 0.02, 0), Look.surface("concrete_wall", Color(0.9, 0.89, 0.86), 2.0))
	_box(Vector3(sz.x, 0.02, sz.y), LAWN_AT + Vector3(0, 0.05, 0), Look.surface("garage_floor", Color(0.22, 0.17, 0.12), 1.5))
	# THE LAWN AS A LIT DIORAMA: daylight from a lamp over it (the trees' crowns shade its corners), green from them
	# (2026-12-19, owner: "make the lighting more natural ... a sense of the space as being filled with air and light":
	# THE SUN STANDS OVER THE SKY, 30 m above the roof, and shines down through the open crossing - the glazing bars'
	# and the purlins' lines on the lawn, the trees' shade, the clouds' shadows drifting over it (_sky_drift), and its
	# shafts standing in the hall's air (_build_shafts).)
	lawn_sun = Look.spot(self, SUN_AT, SUN_AIM, Color(1.0, 0.92, 0.76), SUN_ENERGY, 90.0, SUN_ANGLE)
	lawn_sun.spot_attenuation = 0.01   # (a sun: as bright at the floor as at the roof)
	lawn_sun.spot_angle_attenuation = 1.1   # (a soft-edged shaft: the lawn in it, the concrete round it falling away)
	lawn_sun.shadow_blur = 1.6
	lawn_sun.shadow_bias = 0.08
	lawn_sun.light_volumetric_fog_energy = SUN_SHAFTS
	if not tries.has("noshafts"): _build_shafts()
	hall_lamps.append(lawn_sun)
	hall_lamp_energy.append(lawn_sun.light_energy)
	lawn.position.y = 0.06
	# the game as it was: on the crossing's west wall, facing the lawn and the house across it (the overhaul: it stood
	# past the lawn's far edge, in front of the Gridrunner wall)
	var mon := ShaderMaterial.new()
	mon.shader = load("res://screen.gdshader") as Shader
	mon.set_shader_parameter("picture", lawn_game.picture)
	lawn_mon = mon
	mon.set_shader_parameter("gain", 1.25)
	const MW := 4.8
	const MH := 3.6
	var holder := Node3D.new()
	holder.position = Vector3(-HALL_W / 2 + 0.1, 0.9 + MH / 2.0, LAWN_AT.z)
	holder.rotation.y = PI / 2.0
	add_child(holder)
	var quad := QuadMesh.new()
	quad.size = Vector2(MW, MH)
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = mon
	holder.add_child(mi)
	var case_mat := Look.paint(Color(0.035, 0.035, 0.04), 0.45)
	Look.box(holder, Vector3(-MW / 2.0 - 0.07, -MH / 2.0 - 0.07, -0.098), Vector3(MW / 2.0 + 0.07, MH / 2.0 + 0.07, -0.004), case_mat)
	for side in [-1.0, 1.0]:
		Look.box(holder, Vector3(side * MW / 2.0, -MH / 2.0 - 0.07, -0.004), Vector3(side * (MW / 2.0 + 0.07), MH / 2.0 + 0.07, 0.03), case_mat)
		Look.box(holder, Vector3(-MW / 2.0, side * MH / 2.0, -0.004), Vector3(MW / 2.0, side * (MH / 2.0 + 0.07), 0.03), case_mat)


# The house scene's picture, following the flowing wall's curve: the lawn game's picture (its gauges cut off) as it
# was the last time the game showed the house.
func _build_house() -> void:
	house_picture = ImageTexture.create_from_image(lawn_game.picture_image)
	house_copy = SubViewport.new()
	house_copy.size = Vector2i(640, 480)
	house_copy.disable_3d = true
	house_copy.transparent_bg = false
	house_copy.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var copy := TextureRect.new()
	copy.texture = lawn_game.picture
	copy.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	copy.stretch_mode = TextureRect.STRETCH_SCALE
	copy.size = Vector2(640, 480)
	house_copy.add_child(copy)
	add_child(house_copy)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://screen.gdshader") as Shader
	mat.set_shader_parameter("picture", house_picture)
	mat.set_shader_parameter("gain", 1.3)
	# the picture's part to show: the game's screen (as wide as the picture; retro8's fill), its rows 0-20
	var aspect := 384.0 * 0.936 / 272.0 * (320.0 / 384.0) / (200.0 / 272.0)
	house_mat = mat
	_house_crop()
	var width := absf(HOUSE_Z0 - HOUSE_Z1)
	var height := width / (aspect * 25.0 / 21.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 40
	for i in N + 1:
		var u := float(i) / N
		var z := lerpf(HOUSE_Z0, HOUSE_Z1, u)
		var x := _wall_x(EAST_WALL[0], EAST_WALL[3], (z - EAST_WALL[1]) / (EAST_WALL[2] - EAST_WALL[1])) - 0.05
		st.set_uv(Vector2(u, 1))
		st.add_vertex(Vector3(x, HOUSE_BOTTOM, z))
		st.set_uv(Vector2(u, 0))
		st.add_vertex(Vector3(x, HOUSE_BOTTOM + height, z))
	for i in N:
		var a := i * 2
		st.add_index(a); st.add_index(a + 1); st.add_index(a + 2)
		st.add_index(a + 1); st.add_index(a + 3); st.add_index(a + 2)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mat.render_priority = 0
	mi.material_override = mat
	add_child(mi)


# The part of the game's picture on the wall: the house itself (the cells the scene draws in, a little room round
# them), in the wall picture's shape - the game draws it small in the middle of a black screen.
func _house_crop() -> void:
	var aspect := 384.0 * 0.936 / 272.0 * (320.0 / 384.0) / (200.0 / 272.0)
	var shown_h := minf(1.0, (4.0 / 3.0) / aspect)   # (the game's screen in its 4:3 picture: as wide as it)
	var box := lawn.house_box if lawn != null else Rect2i()
	var rows := 21.0
	var cols := 40.0
	var at := Vector2(0, 0)
	if box.size.x > 0:
		var per := 40.0 / 21.0   # (columns per row in the wall picture's shape)
		rows = clampf(maxf(box.size.y + 2.0, (box.size.x + 3.0) / per), 6.0, 21.0)
		cols = rows * per
		at.x = clampf(box.position.x + box.size.x / 2.0 - cols / 2.0, 0.0, 40.0 - cols)
		at.y = clampf(float(box.end.y) - rows, 0.0, 21.0 - rows)   # (the house's foot on the picture's lower edge)
	# (cut out, no black round it - owner 2026-12-15)
	if lawn != null and lawn.house_cells.size() == 1000 and (lawn.house_cells_changed or house_cells == null):
		lawn.house_cells_changed = false
		var img := Image.create_from_data(40, 25, false, Image.FORMAT_R8, lawn.house_cells)
		if house_cells == null:
			house_cells = ImageTexture.create_from_image(img)
			house_mat.set_shader_parameter("cells", house_cells)
		else:
			house_cells.update(img)
		house_mat.set_shader_parameter("cut_out", true)
		house_mat.set_shader_parameter("cells_top", (1.0 - shown_h) / 2.0)
		house_mat.set_shader_parameter("cells_height", shown_h)
	house_mat.set_shader_parameter("uv_at", Vector2(at.x / 40.0, (1.0 - shown_h) / 2.0 + shown_h * at.y / 25.0))
	house_mat.set_shader_parameter("uv_size", Vector2(cols / 40.0, shown_h * rows / 25.0))


# Where the view sits to look at the house: on the lawn, turned to the wall.
func _house_pose() -> Array:
	var z := (HOUSE_Z0 + HOUSE_Z1) / 2.0
	var width := absf(HOUSE_Z0 - HOUSE_Z1)
	var height := width / (384.0 * 0.936 / 272.0 * (320.0 / 384.0) / (200.0 / 272.0) * 25.0 / 21.0)
	var eye := Vector3(-5.0, EYE + 0.4, z)
	var wall_x := _wall_x(EAST_WALL[0], EAST_WALL[3], (z - EAST_WALL[1]) / (EAST_WALL[2] - EAST_WALL[1]))
	return [eye, -PI / 2.0, atan2(HOUSE_BOTTOM + height / 2.0 - eye.y, wall_x - eye.x)]


# The lawn's music: the game's tune ("Country Gardens", round and round on the SID's voices 1 and 2) gives way to a
# recording of it played over the lawn (owner 2026-12-15) - Museum\audio\lawn\country_gardens.ogg, when it is there
# (not in git; ours since 2026-12-22, a piano on an old record: tools/museum/sounds.py). The game's effects (voice 3) stay.
# (a low afternoon sun from over the west wall, 35 degrees off the vertical: its shafts cross the hall on a slant
# from the upper left as one comes in, the hedges' and the trees' shadows lie long towards the house)
const SUN_AIM := Vector3(0.5, 0.0, 11.4)
const SUN_AT := SUN_AIM + Vector3(-0.665, 1.0, 0.21) * (HALL_H + 30.0)
const SUN_ANGLE := 13.0
const SUN_ENERGY := 3.3
const SUN_SHAFTS := 0.18           # how strongly its shafts stand in the haze
const LAWN_MUSIC_DB := -17.0        # (as loud as the recording before it, which was -0.7 here: owner 2026-12-18)
func _build_lawn_music() -> void:
	var file := Paths.at("Museum/audio/lawn/country_gardens.ogg")
	if not FileAccess.file_exists(file): return
	var stream := AudioStreamOggVorbis.load_from_file(file)
	if stream == null: return
	stream.loop = true
	lawn_music = AudioStreamPlayer3D.new()
	lawn_music.stream = stream
	lawn_music.position = LAWN_AT + Vector3(0, 3.0, 0)
	lawn_music.unit_size = 9.0
	lawn_music.max_distance = 45.0
	lawn_music.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	lawn_music.volume_db = LAWN_MUSIC_DB
	lawn_music.bus = "Hall"
	add_child(lawn_music)
	lawn_music.play()
	lawn_game.mute_voices = 3


func _lawn_loop_restart() -> void:
	lawn_game.slot = 1
	lawn_game.load_count += 1
	lawn_game.hold = false
	lawn_loop_frames = 0


# With nobody mowing, the lawn's game loops its house scene (state 1: the scene's start) - shown on the wall - up
# to the lawn's first moment, which keeps the floor's lawn fresh. A visitor gets state 0: level 1, ready.
# The first time (no states yet) the museum plays the game there itself: fire until the house shows (saved as
# state 1) and on until the main loop runs on the lawn (state 0). A minute, once.
func _lawn_file(name: String) -> String:
	return lawn_game.userdata.path_join(name)


# A NEW SAVE'S LAWN (owner 2026-12-22: it was bare soil for its first half minute): the game's two states and the kept
# copies as a set in Museum\lawn (tools/museum/lawn_seed.py makes it, from a run of --x=lawnmake), put in the save
# when it has not all of them - all six together, they are of one lawn. A paused game (state 2) is left alone.
const LAWN_SET := ["exhibit_start.state", "exhibit_state1.state", "lawn_start.c64s", "lawn_house.png", "lawn_house.cells", "lawn_screen.png"]
func _lawn_seed() -> void:
	if tries.has("lawnmake"): return
	var here := func(f: String) -> bool: return FileAccess.file_exists(_lawn_file(f))
	var from := func(f: String) -> String: return Paths.at("Museum/lawn/" + f)
	if LAWN_SET.all(here) or not LAWN_SET.all(func(f): return FileAccess.file_exists(from.call(f))): return
	DirAccess.make_dir_recursive_absolute(lawn_game.userdata)
	for f in LAWN_SET: DirAccess.copy_absolute(from.call(f), _lawn_file(f))


# With the kept copies there, the lawn starts asleep.
func _lawn_wake_or_sleep_at_start() -> void:
	_lawn_seed()
	var ready := not auto_lawn and not tries.has("noloops") and not tries.has("lawnawake")   # (lawnawake: tests of the going to sleep)
	for f in ["lawn_start.c64s", "lawn_house.png", "lawn_house.cells", "lawn_screen.png"]:
		if not FileAccess.file_exists(_lawn_file(f)): ready = false
	if not FileAccess.file_exists(lawn_game.state_file(0)) or not FileAccess.file_exists(lawn_game.state_file(1)): ready = false
	if not ready:
		lawn_game.start_process()
		return
	lawn_start_kept = FileAccess.get_file_as_bytes(_lawn_file("lawn_start.c64s"))
	lawn_kept = lawn_start_kept
	lawn.set_house_cells(FileAccess.get_file_as_bytes(_lawn_file("lawn_house.cells")))
	house_keep = Image.load_from_file(_lawn_file("lawn_house.png"))
	if house_keep != null:
		house_keep.convert(Image.FORMAT_RGBA8)
		house_picture.set_image(house_keep)
	lawn_screen_keep = Image.load_from_file(_lawn_file("lawn_screen.png"))
	if lawn_screen_keep != null:
		lawn_screen_keep.convert(Image.FORMAT_RGBA8)
		_lawn_screen_kept(true)
	_house_crop()
	lawn_game.asleep = true


# The kept copies: the start lawn (state 0 as loaded at each waking, before the loop takes the game to the house) and
# the house (its scene whole and settled); the files written once, while one is missing.
func _lawn_keep() -> void:
	# (only from the start state just loaded - that lawn is whole; the loop's own is still being drawn at this frame)
	if lawn_fresh:
		lawn_fresh = false
		lawn_start_kept = lawn_game.state.duplicate()
		if lawn_screen_keep == null: lawn_screen_keep = lawn_game.picture.get_image()   # (read back: only without its file)
	if lawn_start_kept.size() == 0 or lawn_screen_keep == null: return
	if FileAccess.file_exists(_lawn_file("lawn_screen.png")) or lawn.house_cells.size() != 1000 or house_keep == null:
		return
	var f := FileAccess.open(_lawn_file("lawn_start.c64s"), FileAccess.WRITE)
	if f == null: return
	f.store_buffer(lawn_start_kept)
	f.close()
	f = FileAccess.open(_lawn_file("lawn_house.cells"), FileAccess.WRITE)
	f.store_buffer(lawn.house_cells)
	f.close()
	house_keep.save_png(_lawn_file("lawn_house.png"))
	lawn_screen_keep.save_png(_lawn_file("lawn_screen.png"))
	if tries.has("lawnmake"): get_tree().quit()


# The lawn game's screen: the kept start lawn (asleep, or before its pictures come) or its own live picture.
var _lawn_showing_kept := false
func _lawn_screen_kept(kept: bool) -> void:
	if kept == _lawn_showing_kept: return
	_lawn_showing_kept = kept and lawn_screen_keep != null
	if kept and lawn_screen_keep != null:
		if lawn_keep_tex == null: lawn_keep_tex = ImageTexture.create_from_image(lawn_screen_keep)
		else: lawn_keep_tex.set_image(lawn_screen_keep)
		lawn_mon.set_shader_parameter("picture", lawn_keep_tex)
	elif not kept:
		lawn_mon.set_shader_parameter("picture", lawn_game.picture)


# Asleep and awake by where the visitor is.
var _lawn_filed := false
func _lawn_sleep_upkeep(delta: float) -> void:
	var d := Vector2(player_pos.x - LAWN_AT.x, player_pos.z - LAWN_AT.z).length()
	if lawn_game.asleep:
		if zone == Zone.HALL and (d < LAWN_WAKE_AT or auto_lawn):
			lawn_game.wake()
			lawn_setup = 0
		return
	if lawn_sleep_in >= 0:
		lawn_sleep_in -= 1
		if lawn_sleep_in < 0:
			lawn_kept = lawn_game.state.duplicate() if lawn_game_on and lawn_game.state.size() > 0 else lawn_start_kept
			# (the house whole, not as the loop left it; the screen the start lawn's, or the paused game's as it is)
			if house_keep != null:
				house_picture.set_image(house_keep)
				house_mat.set_shader_parameter("picture", house_picture)
			if not lawn_game_on and lawn_screen_keep != null: _lawn_screen_kept(true)
			lawn_game.pic_w = 0
			lawn_game.sleep()
			lawn_setup = 0
		return
	var can := lawn_setup == 2 and play == Play.NONE and lawn_start_kept.size() > 0
	if can and not _lawn_filed:   # (looked for till it is there, twice a second: asked every frame it took 2 ms of a phone's)
		if frame_count % 30 == 0: _lawn_filed = FileAccess.file_exists(_lawn_file("lawn_screen.png"))
		can = _lawn_filed
	if zone != Zone.HALL and zone_k[Zone.HALL] <= 0.0:   # (another part of the museum, faded out: the lawn to sleep - kept first where it can be)
		if not can:
			lawn_game.sleep()
			lawn_setup = 0
			return
		lawn_away = LAWN_SLEEP_AFTER + 1.0
	lawn_away = lawn_away + delta if can and d > LAWN_SLEEP_AT else lawn_away if zone != Zone.HALL and zone_k[Zone.HALL] <= 0.0 else 0.0
	if lawn_away > LAWN_SLEEP_AFTER:
		lawn_away = 0.0
		if lawn_game_on:   # (a game left paused: kept for the next waking)
			lawn_game.slot = 2
			lawn_game.save_count += 1
			lawn_sleep_in = 12
		else:
			lawn_sleep_in = 0


func _lawn_upkeep() -> void:
	_lawn_sleep_upkeep(get_process_delta_time())
	if lawn_game.asleep: return
	if lawn_game.lost:
		lawn_game.lost = false
		lawn_setup = 0
		if play == Play.LAWN: _set_play(Play.NONE)
		lawn_game_on = false
	if not lawn_game.connected:
		lawn_setup = 0
		return
	if lawn_game.pic_w > 0: _lawn_screen_kept(false)   # (its own pictures come: the live screen)
	house_copy.render_target_update_mode = SubViewport.UPDATE_DISABLED   # (held: the house as last shown)
	if lawn.scene_house and lawn_game.pic_w > 0:   # (the house's picture: kept from the game's while it shows it)
		_house_crop()
		if house_copy.size != Vector2i(lawn_game.pic_w, lawn_game.pic_h):
			house_copy.size = Vector2i(lawn_game.pic_w, lawn_game.pic_h)
			(house_copy.get_child(0) as TextureRect).size = Vector2(house_copy.size)
		house_copy.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		house_mat.set_shader_parameter("picture", house_copy.get_texture())
		# (for the sleeping lawn: the scene a second after it is whole)
		if lawn.n_house_cells > house_most:
			house_most = lawn.n_house_cells
			house_most_frames = 0
		elif lawn.n_house_cells == house_most:
			house_most_frames += 1
			if house_most_frames == 120 and house_keep == null: house_keep = house_copy.get_texture().get_image()   # (read back: only without its file)
	match lawn_setup:
		0:
			lawn_passes = -1
			lawn_moves = 0
			intro_saved = false
			setup_wait = 0
			if lawn_game.seq < 10: return   # (the game takes the counters' first values as they are: a change counts)
			if lawn_game_on and FileAccess.file_exists(lawn_game.state_file(2)):   # (woken with a game paused: it again)
				lawn_setup = 2
				lawn_game.slot = 2
				lawn_game.load_count += 1
				lawn_game.hold = true
			elif FileAccess.file_exists(lawn_game.state_file(0)) and FileAccess.file_exists(lawn_game.state_file(1)):
				lawn_setup = 2
				lawn_game.slot = 0   # (the lawn first, for the floor; the loop goes to the house from it)
				lawn_game.load_count += 1
				lawn_game.hold = false
				lawn_loop_frames = 0
				lawn_fresh = true
			else:
				lawn_game.hold = false
				lawn_setup = 1
		1:
			if setup_wait > 0:
				setup_wait -= 1
			elif lawn.scene_house and not intro_saved:
				intro_saved = true
				lawn_game.slot = 1
				lawn_game.save_count += 1
				setup_wait = 8
			elif lawn.scene_lawn:
				if lawn_passes >= 0 and lawn.passes != lawn_passes: lawn_moves += 1
				lawn_passes = lawn.passes
				if lawn_moves == 3:
					lawn_game.slot = 0
					lawn_game.save_count += 1
					lawn_moves = 4
				elif lawn_moves >= 14:   # (the save has gone with a tick by now)
					if tries.has("lawnmake"): get_tree().quit()   # (the kept copies: the tool's second run)
					lawn_setup = 2
					_lawn_loop_restart()
		2:
			if play == Play.LAWN:
				# (the game over - a fresh lawn. By what it says, not by the time: a lawn mown is ~12 s without lawn or house
				# before the next garden, and 600 frames of that were once taken for the game's end - always garden 1 again)
				if lawn.scene_lawn or lawn.scene_house: lawn_elsewhere = 0.0
				elif lawn.scene_over or lawn_elsewhere > 0.0: lawn_elsewhere += get_process_delta_time()
				if lawn_elsewhere > 6.0:
					lawn_elsewhere = 0.0
					lawn_game.slot = 0
					lawn_game.load_count += 1
					_say("A fresh lawn", 3.0)
			elif not lawn_game_on:
				lawn_loop_frames = lawn_loop_frames + 1 if lawn.scene_lawn else 0
				if lawn_loop_frames == 12: _lawn_keep()
				if lawn_loop_frames > 12: _lawn_loop_restart()


# The pad for the lawn's game: the stick drives by where the visitor looks (forward = away from the eyes).
func _lawn_pad(d: int) -> Array:
	var buttons := 0
	var axes := [0, 0, 0, 0, 0, 0]
	if lawn_setup == 1:   # (the museum bringing the first lawn up: fire, on and off)
		if (frame_count / 40) % 2 == 0: buttons |= 1 << JOY_BUTTON_A
		return [buttons, axes]
	if play != Play.LAWN:
		return [buttons, axes]
	var move := Vector2.ZERO
	if d >= 0:
		for b in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_START,
				JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
			if Input.is_joy_button_pressed(d, b): buttons |= 1 << b
		move = Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), Input.get_joy_axis(d, JOY_AXIS_LEFT_Y))
		if move.length() < 0.3: move = Vector2.ZERO
		if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_UP): move.y -= 1
		if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_DOWN): move.y += 1
		if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_LEFT): move.x -= 1
		if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_RIGHT): move.x += 1
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): move.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): move.y += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): move.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): move.x += 1
	if Input.is_key_pressed(KEY_SPACE): buttons |= 1 << JOY_BUTTON_A
	if Input.is_key_pressed(KEY_BACKSPACE) or _back_for_game(d): buttons |= 1 << JOY_BUTTON_BACK
	if auto_lawn:   # (tests: round and round)
		var k := (frame_count / 150) % 4
		move = [Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0), Vector2(0, 1)][k]
	if move.length() > 1.0: move = move.normalized()
	# the stick turned by the view: on the lawn the game's right is the hall's +x, its down the hall's +z
	var turned := move.rotated(-yaw if lawn_view == 0 else 0.0)
	axes[0] = int(clampf(turned.x, -1.0, 1.0) * 32767.0)
	axes[1] = int(clampf(turned.y, -1.0, 1.0) * 32767.0)
	return [buttons, axes]


# ---------------------------------------------------------------------------------------------------- the games

# The pad for the wall's game: SDL's buttons and axes (Godot numbers them the same way).
# The rooms' and handhelds' pad: at rest while a game's text is open, and till what closed it is let go.
var _pad_waits := false

# THE OTHER PLAYERS (2026-12-23, owner: "Pong ... begs for two players"; 2026-12-29: "Neon supports up to 4"): a game of
# more pads played (exhibit.gd more_pads), another controller joins once it is used - a button, or a stick well over,
# held 3 frames while none of those in is doing the same (Steam shows some controllers twice). One lying there changes
# nothing: a game may read a second pad as a second player (Laser Zone's right stick). Out again when the game is put
# down, or it is unplugged; the others keep their numbers.
var _more := [-1, -1, -1]            # the pads of players 2, 3, 4
var _more_try := {}
var _pads2_n := 0
const NEON_PARTS := ["Feedback", "Boingy and Psychedelia", "Tunnels"]
func _other_pads(pads: Array[int], d: int) -> void:
	var on: bool = Time.get_ticks_msec() - Exhibit.more_played < 500
	var most: int = Exhibit.more_wanted if on else 0
	if tries.has("pad2"):   # (tests: joins 5 s into the game: up and down in turn)
		Exhibit.more_here[0] = on and frame_count % 1800 > 600
		Exhibit.more_buttons[0] = 1 << (JOY_BUTTON_DPAD_UP if (frame_count / 60) % 2 == 0 else JOY_BUTTON_DPAD_DOWN)
		return
	var off := hands_off
	if tries.has("pads2") or tries.has("pads4"):   # (tests, made-up pads: at 3 s all press the same - nobody joins; from 6 s each one alone, a second apart)
		off = false
		d = 0
		if on: _pads2_n += 1
		for p in pads:
			var ev := InputEventJoypadButton.new()
			ev.device = p
			ev.button_index = JOY_BUTTON_DPAD_UP
			ev.pressed = (_pads2_n >= 180 and _pads2_n < 200) or (p > 0 and _pads2_n >= 300 + p * 60 and _pads2_n < 340 + p * 60)
			Input.parse_input_event(ev)
		if _pads2_n in [170, 210, 350, 380, 440, 500, 560]: print("pads2: %d: the others %s; prompt %s" % [_pads2_n, str(_more), prompt.text.replace("\n", " / ")])
	for i in 3:
		if i >= most or off or not pads.has(_more[i]) or _more[i] == d: _more[i] = -1
	var free: int = _more.slice(0, most).find(-1)
	if free >= 0 and not off and d >= 0:
		var others: Array = [d] + _more.filter(func(p: int) -> bool: return p >= 0)
		for p in pads:
			if p in others: continue
			var used := false
			for b in 15: used = used or (Input.is_joy_button_pressed(p, b) and not others.any(func(o: int) -> bool: return Input.is_joy_button_pressed(o, b)))
			for a in 4: used = used or (absf(Input.get_joy_axis(p, a)) > 0.6 and others.all(func(o: int) -> bool: return absf(Input.get_joy_axis(o, a)) < 0.3))
			_more_try[p] = int(_more_try.get(p, 0)) + 1 if used else 0
			if _more_try[p] >= 3:
				_more[free] = p
				_more_try.clear()
				_say("Controller %d is in: %s" % [free + 2, NEON_PARTS[free]] if most > 1 else "Player 2 is in", 2.5)
				break
	for i in 3:
		var p: int = _more[i]
		Exhibit.more_here[i] = p >= 0
		Exhibit.more_buttons[i] = 0
		if p < 0: continue
		for b in 15:
			if Input.is_joy_button_pressed(p, b): Exhibit.more_buttons[i] |= 1 << b
		for a in 6: Exhibit.more_axes[i][a] = int(clampf(Input.get_joy_axis(p, a), -1.0, 1.0) * 32767.0)


# (another controller there, its player not in yet: a line under the game's own prompt)
const JOIN := "\n{A} %s %d: join in"
func _join_prompt() -> void:
	if Time.get_ticks_msec() - Exhibit.more_played >= 500 or prompt.text == "" or prompt.text.ends_with(": join in"): return
	var in_: int = Exhibit.more_here.count(true)
	if in_ < Exhibit.more_wanted and joypads().size() > in_ + 1:
		prompt.text += JOIN % ["Controller" if Exhibit.more_wanted > 1 else "Player", Exhibit.more_here.find(false) + 2]


func _quiet_pad(d: int) -> Array:
	var pad := _wall_pad(d)
	if about.is_open or guide.is_open: _pad_waits = true
	elif pad[0] == 0: _pad_waits = false
	return [0, [0, 0, 0, 0, 0, 0]] if _pad_waits else pad


func _wall_pad(d: int) -> Array:
	var buttons := 0
	var axes := [0, 0, 0, 0, 0, 0]
	if play != Play.SCREEN and not (room2 != null and room2.busy()) and not (room3 != null and room3.busy()) and not (room4 != null and room4.busy()) and not (room5 != null and room5.busy()) and not (room6 != null and room6.busy()) and not (room7 != null and room7.busy()) and not (room8 != null and room8.busy()) and not (vita != null and vita.busy()) and not (ipad_carry != null and ipad_carry.busy()) and not (pocketpc != null and pocketpc.busy()):
		return [buttons, axes]
	if d >= 0:
		for b in 15:
			if b == JOY_BUTTON_LEFT_STICK: continue   # (ours: the seats, the pad down)
			if b == JOY_BUTTON_BACK: continue         # (_back_for_game)
			if b == JOY_BUTTON_RIGHT_STICK and not (room6 != null and room6.neon_pad) and not _neon_all(): continue   # (ours: the views - Neon's in its own controls)
			if Input.is_joy_button_pressed(d, b): buttons |= 1 << b
		for a in 6:
			axes[a] = int(clampf(Input.get_joy_axis(d, a), -1.0, 1.0) * 32767.0)
	if room8 != null and room8.hands.on:   # (the keyboard is the light synth's own)
		if _back_for_game(d): buttons |= 1 << JOY_BUTTON_BACK
		return [buttons, axes]
	# the keyboard as a pad: arrows = d-pad, Space / Z = A, X = B, Enter = Start, Backspace = Back (the game's menu)
	if Input.is_key_pressed(KEY_UP): buttons |= 1 << JOY_BUTTON_DPAD_UP
	if Input.is_key_pressed(KEY_DOWN): buttons |= 1 << JOY_BUTTON_DPAD_DOWN
	if Input.is_key_pressed(KEY_LEFT): buttons |= 1 << JOY_BUTTON_DPAD_LEFT
	if Input.is_key_pressed(KEY_RIGHT): buttons |= 1 << JOY_BUTTON_DPAD_RIGHT
	if Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_Z): buttons |= 1 << JOY_BUTTON_A
	if Input.is_key_pressed(KEY_X): buttons |= 1 << JOY_BUTTON_B
	if Input.is_key_pressed(KEY_ENTER): buttons |= 1 << JOY_BUTTON_START
	if Input.is_key_pressed(KEY_BACKSPACE) or _back_for_game(d): buttons |= 1 << JOY_BUTTON_BACK
	if auto_play and not tries.has("back"):   # (tests: fire now and then, a little to the right)
		if (frame_count / 20) % 2 == 0: buttons |= 1 << JOY_BUTTON_A
		axes[0] = 14000 if (frame_count / 90) % 2 == 0 else -14000
	if tries.has("back") and frame_count >= 700 and frame_count < 760: buttons |= 1 << JOY_BUTTON_BACK   # (tests: the game's menu)
	if tries.has("padfire") and frame_count >= 600 and frame_count < 3000 and (frame_count / 30) % 2 == 0: buttons |= 1 << JOY_BUTTON_A   # (tests: A again and again for 20 s, whatever is played - into play, then hands off)
	if tries.has("vitapad") and frame_count >= 1000 and (frame_count / 30) % 2 == 0: buttons |= 1 << JOY_BUTTON_A   # (tests: A through this, the way the pad goes - the Vita's)
	return [buttons, axes]


# How loud a game is: the one being played in full, the other hushed; nobody playing, by how near the visitor is.
func _volume(mine: bool, at: Vector3) -> int:
	if mine: return 255
	if bedroom_quiet > 0.0: return int(lerpf(_volume_out(at), 0.0, bedroom_quiet))   # (in the bedroom: only its ST)
	return _volume_out(at)


func _volume_out(at: Vector3) -> int:
	if play != Play.NONE: return 30
	var d := Vector2(player_pos.x - at.x, player_pos.z - at.z).length()
	return int(lerpf(255.0, 45.0, clampf((d - 6.0) / 30.0, 0.0, 1.0)))


# THE FILMS OF THE GAMES' OWN PIXELS (raw_film.gd, 2026-12-22): the nearest FILMS_NEAR with the whole CRT, the others
# the far look (the one near keeps it until another is a metre nearer; the big wall counts as BIG_NEARER closer).
# --x=allnear / nonear: all of them, none.
const FILMS_NEAR := 2
const BIG_NEARER := 12.0
func _films_near(by_far: Array) -> void:
	var l := []
	for e in by_far + [[wall_screen.centre().distance_to(camera.global_position) - BIG_NEARER, wall_screen]]:
		if e[1].film is Screen.RawFilm: l.append([e[0] - (1.0 if e[1].film.near else 0.0), e[1]])
	l.sort_custom(func(a, b): return a[0] < b[0])
	for i in l.size(): l[i][1].film.near = tries.has("allnear") or (i < FILMS_NEAR and not tries.has("nonear") and not on_phone)   # (a phone: the far look for all of them)


# The screens, once a frame: asleep and awake by where the visitor is and what the hall can carry, their links,
# their pads and pictures.
func _screens_exchange(delta: float, d: int, hz: float) -> void:
	var awake := 0 if lawn_game.asleep else 1
	for s in screens:
		if not s.exhibit.asleep: awake += 1
	var woke := false
	# THE SECOND ROOM FROM THE SHEEP CORRIDOR (owner 2026-12-18: "when we walk through the Sheep tunnel, we can see the
	# video screens in Room 2 are not lit yet. Let's turn on the video screens for Room 2 when we enter the sheep
	# tunnel"): in the corridor the second room's screens play their films too (seen down its length: further away
	# than film_at - the corridor's length added), and are not switched off while its part is faded out. Their games
	# still wake only in the room.
	var corridor := _in_sheep_corridor(player_pos)
	# which films play: the nearest FILMS_MAX of the screens in the view (each film is decoded on this thread: 2-3 ms
	# a frame for six; owner 2026-12-19, "performance from the sheep tunnel through to the C64 room". A screen is in
	# the view if any of it is - its middle inside the camera's frustum by half its diagonal; the vault, round the
	# visitor, by the old test: in front. --x=oldfilms: the old test for all)
	var ahead := -camera.global_transform.basis.z
	var frustum := look_cam().get_frustum()
	var by_far: Array = []
	for s in screens:
		var to: Vector3 = s.centre() - camera.global_position
		var seen: bool = s.zone == zone or (corridor and s.zone == Zone.ROOM2)
		var reach: float = s.film_at + (VAULT_L if corridor and s.zone == Zone.ROOM2 else 0.0)
		var in_view: bool = to.normalized().dot(ahead) > 0.15 if s.vault_r > 0.0 or tries.has("oldfilms") else _in_frustum(frustum, s.centre(), 0.5 * Vector2(s.w, s.h).length() + 0.5)
		if seen and not s.big and not s.live and to.length() < reach and in_view:
			by_far.append([to.length(), s])
	by_far.sort_custom(func(a, b): return a[0] < b[0])
	var film_ok := {}
	for i in mini(99 if tries.has("allfilms") else FILMS_MAX, by_far.size()): film_ok[by_far[i][1]] = true   # (allfilms: measuring)
	_films_near(by_far)
	for s in screens:
		if s.zone != zone and zone_k[s.zone] <= 0.0 and not (corridor and s.zone == Zone.ROOM2):   # (another part of the museum, faded out: off)
			s.switch_off()
			continue
		s.fade = zone_k[s.zone]
		var mine: bool = play == Play.SCREEN and play_screen == s
		var sp: Vector3 = s.spot()
		var near := Vector2(player_pos.x - sp.x, player_pos.z - sp.z).length()
		var wants: bool = s.wants_waking()
		if wants and awake >= LIVE_MAX and not woke: awake -= _make_room(s)
		var may: bool = awake < LIVE_MAX and not woke and s.zone == zone
		s.light_scale = accent_now
		s.upkeep(delta, film_ok.has(s), mine, may, play != Play.NONE and not mine)
		if wants and not s.exhibit.asleep:
			woke = true
			awake += 1
		var e: Exhibit = s.exhibit
		e.poll()
		if e.lost:
			# The game is gone - quit from its own menu, most likely. The exhibit carries on: the pad goes down, the
			# hall's lights come back and the game starts again (Exhibit.poll).
			e.lost = false
			if mine: _set_play(Play.NONE)
			_say("The game was closed - starting it again", 4.0)
		e.volume = int(_volume(mine, sp) * s.loudness * s.fade)
		var pad := _wall_pad(d) if mine else [0, [0, 0, 0, 0, 0, 0]]
		e.send_tick(pad[0], pad[1], mine, hz)
		# the game being played is waited for; the others' pictures are taken as they come (nobody playing: no
		# waiting at all - a late picture shows a frame later, and nobody's hands can tell. Waiting cost the walking
		# view its frame rate whenever the wall's game ran slow: Gridrunner's title.)
		e.same_frame = true
		var got: bool = e.take(mine)
		if s.big:
			if got and s.live:
				_light_from(e.pixels, e.px_w, e.px_h)
			elif not s.live and s.filming and frame_count % 6 == 0:   # (the room's light from the film: read back now and then)
				var tex: Texture2D = s.film.get_video_texture()
				# (shrunk on the graphics card and read back without a wait - light_probe.gd: light_read below; the
				# whole picture copied back stopped the frame for up to 18 ms, every sixth one - the old way with
				# --x=oldlight)
				if tex != null and not tries.has("oldlight") and RenderingServer.get_rendering_device() != null:
					Screen.LightProbe.read(self, tex)
					continue
				var img := tex.get_image() if tex != null else null
				if img != null and img.get_width() > 0:
					if img.get_format() != Image.FORMAT_RGBA8: img.convert(Image.FORMAT_RGBA8)
					_light_from(img.get_data(), img.get_width(), img.get_height())
	if wall_screen.shown != floor_shows:
		floor_shows = wall_screen.shown
		floor_material.set_shader_parameter("picture", floor_shows)


# A sphere (its middle, its radius) inside a camera's frustum (Camera3D.get_frustum: the planes face out).
func _in_frustum(planes: Array[Plane], at: Vector3, r: float) -> bool:
	for p in planes:
		if p.distance_to(at) > r: return false
	return true


# The hall is full and `for_screen` wants its game: the idle screen furthest from the visitor is closed. 1 if one was.
func _make_room(for_screen: Screen) -> int:
	var best: Screen = null
	var best_d := 0.0
	for s in screens:
		if s == for_screen or s.exhibit.asleep or s.always_live: continue
		if play == Play.SCREEN and play_screen == s: continue
		var sp: Vector3 = s.spot()
		var dd := Vector2(player_pos.x - sp.x, player_pos.z - sp.z).length()
		if s.asked: continue
		if dd > best_d:
			best_d = dd
			best = s
	if best == null: return 0
	best.sleep()
	return 1


# (tests: --x=mainprof - what each step of a frame costs: every 240 frames, each step's average and worst, the
# heaviest first. _mp_at(name) charges the time since the last mark to `name`.)
var _route2: Array = []
var _route2_slow := 0
var _mp := {}
var _mp_t := 0
var perf: RefCounted                # the performance log (perf_log.gd)
# THE FRAME'S WHOLE TIME (owner 2026-12-21: the Zone ~20 fps on the Deck, the log's scripts and drawing ~12 ms of each
# ~50): the wall clock split at the end of our _process, Godot's frame_pre_draw and frame_post_draw - our scripts,
# the other nodes' work (frame_end.gd: processed last), Godot's sync (deferred calls; its wait for the frames before to
# be drawn), the drawing (its waits for the GPU and the screen included), and between frames (physics, input, the
# rest). Each the frame before's, given to the log with this one's scripts.
var _pf_end := 0                     # our _process ended (usec)
var _pf_pre := 0                     # frame_pre_draw
var _pf_post := 0                    # frame_post_draw
var film_ms: Array = []               # (tests: --x=filmtimes - each frame's wait for the films, printed at the end)
var _pf_last: Node                   # frame_end.gd
# THE FILMS OFF THE MAIN THREAD (owner 2026-12-22: under 120 on a fast PC): Godot decodes a film's Theora in its
# player's own processing, one after another on the main thread - 1 to 4 ms of each frame. Each player is now a thread
# group of its own: Godot runs them side by side on its worker threads, after the main thread's nodes (order 1), and
# goes on when the last is done. A film's `finished` comes from its thread: connect it deferred.
# The Tempest Zone's four, the shipped build: 4.4 -> 2.2 ms a frame, the worst 8.1 -> 4.8. NOT IN GODOT'S DEBUG BUILD
# (museum.bat): it checks a Control's thread and prints an error a film a frame. --x=filmsmain: before.
func _film_thread(n: Node) -> void:
	if not n is VideoStreamPlayer: return
	n.process_thread_group = Node.PROCESS_THREAD_GROUP_SUB_THREAD
	n.process_thread_group_order = 1


var _pf_marks: Array = []             # ... before the films, before the CRTs, after them
var _pf_split := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]   # the last whole frame's: other nodes, sync, the drawing, between, of the other nodes the films, the CRTs (ms)


func _pf_pre_draw() -> void:
	_pf_pre = Time.get_ticks_usec()


func _pf_post_draw() -> void:
	_pf_post = Time.get_ticks_usec()
var _mp_on := false
var _mp_taken := {}   # (mainprof: each game's pictures at the last print)
var _mp_hist := {}


func _mp_at(label: String) -> void:
	if not _mp_on: return
	var now := Time.get_ticks_usec()
	var e: Array = _mp.get(label, [0, 0])
	var d := now - _mp_t
	_mp[label] = [e[0] + d, maxi(e[1], d)]
	_mp_t = now


func _mp_draw(label: String) -> void:
	_mp_at(label)


func _mp_print() -> void:
	var rows: Array = []
	for k in _mp: rows.append([k, _mp[k][0] / 240.0 / 1000.0, _mp[k][1] / 1000.0])
	rows.sort_custom(func(a, b): return a[1] > b[1])
	var s := PackedStringArray()
	for r in rows.slice(0, 10): s.append("%s %.2f (%.1f)" % r)
	print("mainprof: frame %d  %.0f fps  ms a frame (worst): %s" % [frame_count, Engine.get_frames_per_second(), ", ".join(s)])
	print("mainprof: godot - process %.2f ms, physics %.2f ms, nodes %d, objects %d, physics bodies %d active, %d pairs, %d islands" % [
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT),
		Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS), Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS),
		Performance.get_monitor(Performance.PHYSICS_3D_ISLAND_COUNT)])
	_mp.clear()
	var heard := PackedStringArray()
	for a in find_children("*", "AudioStreamPlayer", true, false) + find_children("*", "AudioStreamPlayer3D", true, false):
		if a.playing and not a.stream_paused: heard.append("%s %s (%s) %.0f dB" % [a.get_parent().name, a.stream.get_class().trim_prefix("AudioStream") if a.stream != null else "-", a.bus, a.volume_db])
	print("mainprof: %d sounds playing: %s" % [heard.size(), ", ".join(heard)])
	var films := PackedStringArray()   # (the films being decoded - on this thread, by Godot)
	for v in find_children("*", "VideoStreamPlayer", true, false):
		if (v as VideoStreamPlayer).is_playing() and not (v as VideoStreamPlayer).paused: films.append("%s%s" % [(v as VideoStreamPlayer).stream.file.get_file() if v.stream != null else "?", "" if v.is_visible_in_tree() else " (hidden)"])
	print("mainprof: %d films playing: %s" % [films.size(), ", ".join(films)])
	print("mainprof: rooms updated: %s" % ", ".join(rooms_run))
	var awake := PackedStringArray()
	for w in Exhibit.everyone:
		var e = (w as WeakRef).get_ref()
		if e != null and not e.asleep:   # (its picture's size, and how many came since the last print: what the link carries)
			var got: int = e.taken - int(_mp_taken.get(e.game_id, 0))
			_mp_taken[e.game_id] = e.taken
			awake.append("%s %dx%d %d/s %.0f MB/s" % [e.game_id, e.pic_w, e.pic_h, got / 2, got / 2.0 * e.pic_w * e.pic_h * 4 / 1e6])
	print("mainprof: at %.1f, %.1f, %.1f, zone %s - games awake: %s" % [player_pos.x, player_pos.y, player_pos.z, Zone.keys()[zone], ", ".join(awake)])


# ROOMS ONLY WHERE NEEDED (owner 2026-12-21: "make every room's update only run when nearby" - each room's update ran
# every frame wherever the visitor was: ~0.45 of the hall's 0.9 ms of scripts here, ~2 ms on the Steam Deck). A room's
# update runs while the visitor is in one of its parts below (its own, and those it is seen or walked into from: the
# corridor's door to the hall, the Tower from the holodeck, the bedroom's sky from the Zone's stairs); then
# ROOM_GRACE seconds more, and on while any game it made is awake, so that it puts its own things away (its games
# asleep, its sounds faded, itself hidden) as it always has; then not at all. Every room for the first ROOM_START
# frames (each sets itself up: room8's warming frames, the out of order signs). A room stopped says nothing (its
# prompt cleared). Tests: --x=allrooms - every room every frame, as before.
const ROOM_GRACE := 8.0
const ROOM_START := 120
const ROOM_PARTS := {
	"room2": [Zone.HALL, Zone.ROOM2, Zone.ST],        # (the Sheep corridor's bend and its mirror floor are the hall's)
	"room3": [Zone.ROOM2, Zone.ST, Zone.TEMPEST],     # (its sky seen from the Zone's stairs)
	"room4": [Zone.ST, Zone.TEMPEST, Zone.TUBE],
	"room5": [Zone.TEMPEST, Zone.TUBE, Zone.NEON],
	"room6": [Zone.TUBE, Zone.NEON, Zone.REV],
	"room7": [Zone.NEON, Zone.REV, Zone.HOLO],        # (the Tower from the holodeck - room8.sees_tower)
	"room8": [Zone.HALL, Zone.REV, Zone.HOLO],        # (its door to the hall; the ramp's top)
}
var _room_away := {}                 # room -> seconds since the visitor was in one of its parts
var _room_games := {}                # room -> the exhibits it made (weak refs)
var rooms_run := PackedStringArray() # (mainprof) the rooms updated this frame


# The exhibits made since Exhibit.everyone had n0 are this room's.
func _room_owns(key: String, n0: int) -> void:
	if Exhibit.everyone.size() <= n0: return
	var a: Array = _room_games.get(key, [])
	a.append_array(Exhibit.everyone.slice(n0))
	_room_games[key] = a


# Whether the room's update runs this frame (ROOMS ONLY WHERE NEEDED).
func _room_due(key: String, r: Node, delta: float) -> bool:
	var due := true
	var parts: Array = ROOM_PARTS[key]
	if frame_count >= ROOM_START and not tries.has("allrooms") and not (zone in parts or zone_also in parts):
		var away: float = float(_room_away.get(key, 0.0)) + delta
		_room_away[key] = away
		if away >= ROOM_GRACE:
			due = false
			for w in _room_games.get(key, []):
				var e = (w as WeakRef).get_ref()
				if e != null and not e.asleep:
					due = true
					break
	else:
		_room_away[key] = 0.0
	if not due and "prompt" in r and str(r.get("prompt")) != "": r.set("prompt", "")
	if due and _mp_on: rooms_run.append(key)
	return due


# ROOM 8 FROM FAR DOWN THE HALL (a phone): all of it that shows there is its shut door - its 1 ms of a frame every eighth frame alone,
# with the time since. By the door, on the ramp, in it: every frame, as ever.
var _room8_dt := 0.0
var _room8_since := 0.0
func _room8_turn(delta: float) -> bool:
	_room8_since += delta
	var far: bool = on_phone and frame_count > 600 and zone == Zone.HALL and zone_also == Zone.HALL and not room8.hall_near and room8.hall_k <= 0.0 \
		and Vector2(player_pos.x - room8.hall_at.x, player_pos.z - room8.hall_at.z).length() > room8.HALL_NEAR + 3.0
	if far and frame_count % 8 != 0: return false
	_room8_dt = _room8_since
	_room8_since = 0.0
	return true


func _exchange(delta: float) -> void:
	_mp_at("before")
	rooms_run.clear()
	lawn_game.poll()
	_lawn_upkeep()
	if frame_count == 900:   # (counted once they are all up)
		stress_from_frame = frame_count
		stress_from_usec = Time.get_ticks_usec()
		stress_got.fill(0)
	for i in stress.size():
		stress[i].poll()
		stress[i].send_tick(0, [0, 0, 0, 0, 0, 0], false, DisplayServer.screen_get_refresh_rate())
		if stress[i].receive(0): stress_got[i] += 1
	var pads := joypads()
	var d: int = pads[0] if pads.size() > 0 and not hands_off else -1
	_other_pads(pads, d)
	var hz := museum_hz   # (THE MUSEUM'S RATE: what the games are ticked at - not the screen's refresh)
	lawn_game.volume = 0 if lawn_setup == 1 else int(_volume(play == Play.LAWN, LAWN_AT) * zone_k[Zone.HALL])
	var lp := _lawn_pad(d)
	lawn_game.send_tick(lp[0], lp[1], play == Play.LAWN or lawn_setup == 1, hz)
	lawn_game.same_frame = true
	lawn_game.take(play == Play.LAWN)
	_mp_at("lawn, stress")
	_screens_exchange(delta, d, hz)
	_mp_at("screens")
	var pad := _quiet_pad(d)
	if _room_due("room2", room2, delta):
		var n0 := Exhibit.everyone.size()
		room2.update(delta, player_pos, yaw, pitch, pad, hz)
		_room_owns("room2", n0)
	_mp_at("room2")
	if _room_due("room3", room3, delta):
		var n0 := Exhibit.everyone.size()
		room3.update(delta, player_pos, yaw, pitch, pad, hz)
		_room_owns("room3", n0)
	_mp_at("room3")
	room4.fade = zone_k[Zone.TEMPEST]
	if _room_due("room4", room4, delta):
		var n0 := Exhibit.everyone.size()
		room4.update(delta, player_pos, pad, hz, zone == Zone.TEMPEST or zone_k[Zone.TEMPEST] > 0.0, zone == Zone.TEMPEST)
		_room_owns("room4", n0)
	_mp_at("room4")
	if _room_due("room5", room5, delta):
		var n0 := Exhibit.everyone.size()
		room5.update(delta, player_pos, pad, hz, zone, zone_k[Zone.TUBE])
		_room_owns("room5", n0)
	_mp_at("room5")
	if _room_due("room6", room6, delta):
		var n0 := Exhibit.everyone.size()
		room6.update(delta, player_pos, pad, hz, zone, zone_k[Zone.NEON])
		_room_owns("room6", n0)
	_mp_at("room6")
	if _room_due("room7", room7, delta):
		var n0 := Exhibit.everyone.size()
		room7.update(delta, player_pos, pad, zone, zone_k[Zone.REV])
		_room_owns("room7", n0)
	_mp_at("room7")
	if _room_due("room8", room8, delta) and _room8_turn(delta):
		var n0 := Exhibit.everyone.size()
		room8.update(_room8_dt, player_pos, pad, zone, zone_k[Zone.HOLO])
		_room_owns("room8", n0)
	_mp_at("room8")
	vita.update(delta, pad, hz)
	pocketpc.update(delta, pad, hz)
	ipad_carry.update(delta, pad, zone_k[Zone.NEON])
	_mp_at("handhelds")
	_hide_hall(zone >= Zone.ST and zone_also != Zone.HALL and not room2.in_sight(player_pos))   # (not from just behind the plaza's doorway: room2.gd in_sight)
	_mp_at("hide hall")
	# THE SECOND ROOM'S FLOOR REFLECTS (owner 2026-12-16: "is the floor not reflecting?"): screen-space reflections
	# while the visitor is past the Sheep in Space corridor - the Psychedelia wall, the screens and the stars in its
	# polish. Not in the hall (its floor has its own mirror: floor.gdshader) nor the bedroom (nothing glossy).
	env.ssr_enabled = gfx.get("reflections", true) and not tries.has("nossr") and (room4.up(player_pos) or _zone_of(player_pos) == Zone.ROOM2 or (zone >= Zone.TUBE and zone != Zone.HOLO))   # (the second room's floor - all of it: _zone_of)
	# (the Sheep corridor's floor has its own mirror of the vault - vault_floor.gdshader - seen from the hall too: no
	# reflections switched on at the arch any more. Its picture and brightness are the vault's of the moment.)
	if vault_floor_mat != null and vault != null and vault.shown != null:
		vault_floor_mat.set_shader_parameter("picture", vault.shown)
		vault_floor_mat.set_shader_parameter("screen_gain", vault.material.get_shader_parameter("gain"))
		if room2 != null and room2.bend_floor != null:   # (the bend's floor is the same mirror: Colourspace and Cippy in both)
			if room2.bend_floor.material_override != vault_floor_mat:
				room2.bend_floor.material_override = vault_floor_mat
				vault_floor_mat.set_shader_parameter("bend", true)
				vault_floor_mat.set_shader_parameter("bend_c", room2.c)
				vault_floor_mat.set_shader_parameter("bend_out", room2.r_out - 0.04)
				vault_floor_mat.set_shader_parameter("bend_in", room2.r_in)
				vault_floor_mat.set_shader_parameter("bend_h", room2.BEND_H)
				vault_floor_mat.set_shader_parameter("noise_map", Look.slow_noise())   # (the plaza's dust, blown and trodden in)
				vault_floor_mat.set_shader_parameter("dust_from", room2.east)
				vault_floor_mat.set_shader_parameter("dust", 0.0 if tries.has("nodust") else 1.0)
				vault_floor_mat.set_shader_parameter("cs_tiles", room2.cs_mat.get_shader_parameter("tiles"))
				if room2.cippy_tex != null:
					vault_floor_mat.set_shader_parameter("cippy", true)
					vault_floor_mat.set_shader_parameter("cippy_shape", room2.cippy_tex)
					vault_floor_mat.set_shader_parameter("cippy_at", room2.cippy_at)
					vault_floor_mat.set_shader_parameter("cippy_out", room2.cippy_out)
					vault_floor_mat.set_shader_parameter("cippy_size", room2.cippy_size)
			vault_floor_mat.set_shader_parameter("cs_picture", room2.cs_mat.get_shader_parameter("picture"))
			if room2.cippy_mat != null: vault_floor_mat.set_shader_parameter("cippy_colour", room2.cippy_mat.get_shader_parameter("colour"))
	_fog(delta)
	_sky_drift(delta)
	lawn.hide_rider = play == Play.LAWN and lawn_view == 0 and pose_t >= 0.6
	for part in lawn_lamp_parts: part.visible = not (play == Play.LAWN and lawn_view == 1)   # (their light stays)
	lawn.show_figures = play == Play.LAWN or lawn_game_on
	var t_take := Time.get_ticks_usec()
	# (asleep, or just woken with no state of its own yet: the kept one)
	lawn.take(lawn_game.state if lawn_game.state.size() > 0 else lawn_kept, delta)
	dbg_take = maxf(dbg_take * 0.99, float(Time.get_ticks_usec() - t_take))
	_mp_at("fog, lawn")


# ---------------------------------------------------------------------------------------------------- the visitor

func _build_player() -> void:
	camera = Camera3D.new()
	camera.fov = 72.0
	camera.near = 0.1
	camera.far = 1600.0   # (the second room's stars go way up)
	add_child(camera)
	camera.make_current()
	camera.position = player_pos + Vector3(0, EYE, 0)
	camera.rotation = Vector3(pitch, yaw, 0)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	# the corridor's "Flat" seat: the game's picture as it is, on black
	flat_view = TextureRect.new()
	flat_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	flat_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	flat_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	flat_view.modulate.a = 0.0
	flat_view.visible = false
	var flat_back := ColorRect.new()
	flat_back.color = Color(0, 0, 0)
	flat_back.set_anchors_preset(Control.PRESET_FULL_RECT)
	flat_back.show_behind_parent = true
	flat_view.add_child(flat_back)
	layer.add_child(flat_view)
	# the lawn's gauges (the game's last four rows, from its picture) along the bottom while mowing
	lawn_hud_region = AtlasTexture.new()
	lawn_hud_region.atlas = lawn_game.picture
	lawn_hud = TextureRect.new()
	lawn_hud.texture = lawn_hud_region
	lawn_hud.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lawn_hud.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lawn_hud.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	lawn_hud.anchor_top = 0.875
	lawn_hud.anchor_bottom = 0.99
	lawn_hud.offset_top = 0
	lawn_hud.offset_bottom = 0
	lawn_hud.visible = false
	layer.add_child(lawn_hud)
	inventory = Inventory.new()
	layer.add_child(inventory)
	prompt = PromptStack.new()
	var over := CanvasLayer.new()   # (over the way in's picture too: labyrinth.gd's layers 4 and 5)
	over.layer = 6
	add_child(over)
	over.add_child(prompt)
	if tries.has("keys"): Ui.keyboard = true   # (tests: the prompts as the keyboard's)
	if tries.has("psglyphs"): Ui.ps = true     # (... as a PlayStation pad's)
	stats = Label.new()
	stats.position = Vector2(16, 12)
	stats.add_theme_font_size_override("font_size", 16)
	stats.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	stats.add_theme_constant_override("outline_size", 5)
	stats.visible = false
	layer.add_child(stats)


# A caption in capitals as a prompt's title: "GRIDRUNNER  (VIC-20)" -> "Gridrunner (VIC-20)", "TRIP-A-TRON" ->
# "Trip-A-Tron"; roman numerals, words with a digit and short names (VLM, VR, TXK) kept. Not in capitals: as it is.
static func _nice_title(t: String) -> String:
	if t != t.to_upper(): return t
	var name := t.get_slice("  (", 0)
	var words := []
	for w in name.split(" ", false):
		var parts := []
		for p in w.split("-"):
			var keep := p.length() <= 3 and not p in ["THE", "OF", "AND", "IN", "ON", "A", "AN", "TO", "UP", "OUT"]
			var roman := p != ""
			for ch in p:
				if not ch in "IVX": roman = false
				if ch in "0123456789": keep = true
			parts.append(p if keep or roman else p.left(1) + p.substr(1).to_lower())
		words.append("-".join(parts))
	return " ".join(words) + ((" (" + t.get_slice("  (", 1)) if t.contains("  (") else "")


# The out of order sign looked at, from near (out_of_order.gd seen), or null.
func _closed_sign() -> Node:
	var eye := camera.global_position
	var look := -camera.global_transform.basis.z
	for o in closed:
		if is_instance_valid(o) and o.seen(eye, look): return o
	return null


func _say(text: String, seconds: float) -> void:
	notice = text
	notice_until = Time.get_ticks_msec() / 1000.0 + seconds
	prompt.notice = text   # (the prompts' title for now)
	prompt.notice_until = notice_until


# THE VIEW, FLAT OR IN A HEADSET (vr.gd): the 2D's own size (there its page's); the camera that says what is in sight;
# where a held thing hangs from; a place in the museum on the 2D: [ahead, where]; the pads.
func view_size() -> Vector2:
	return VrTrial.PAGE if vr != null else get_viewport().get_visible_rect().size


func look_cam() -> Camera3D:
	return vr.eye if vr != null and vr.on else camera


func hold_frame() -> Transform3D:
	return vr.hold_frame() if vr != null and vr.on else camera.global_transform


func to_page(p: Vector3) -> Array:
	if vr != null and vr.on: return vr.to_page(p)
	return [not camera.is_position_behind(p), camera.unproject_position(p)]


const TouchPad := preload("res://touch_pad.gd")
var on_phone := false                # (Android: museum_menu.gd on_phone)
const MemCheck := preload("res://mem_check.gd")
var touch_pad: TouchPad

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and touch_pad != null: touch_pad.back()


func _touch_step(delta: float) -> void:
	if touch_pad != null:
		touch_pad.dpad = _wants_dpad()
		var strip: bool = room8 != null and room8.desk.synth and not room8.strip.card   # (the theatre's, along the foot)
		touch_pad.dpad_x = -5.4 if strip or (room8 != null and room8.focus) else 0.0
		touch_pad.lift = 1.2 if strip else 0.0
		touch_pad.panel = _synth_host() != null and not strip
	if touch_pad != null: touch_pad.step(Input.get_connected_joypads().is_empty(), delta)


# Something on the screen is worked by the d-pad: a light synth's panel, the theatre's strip, a prompt that names it.
func _wants_dpad() -> bool:
	return _synth_host() != null or (room8 != null and room8.focus) or prompt.text.contains("{DPAD")


func joypads() -> Array[int]:
	var real := Input.get_connected_joypads()
	if tries.has("pads2"): real = [0, 1]   # (tests: _other_pads)
	if tries.has("pads4"): real = [0, 1, 2, 3]
	if tries.has("holoneon") or tries.has("vlm2pad") or tries.has("holokeys") or tries.has("holoquitmenu") or tries.has("theatrecheck") or tries.has("filmcheck"): real = [7]
	if real.is_empty() and touch_pad != null: real = [TouchPad.PAD]   # (the fingers' own: touch_pad.gd)
	return vr.pads(real) if vr != null and vr.on else real


# The view's height (degrees, before the zoom) on this screen: a screen narrower than 16:9 (the Steam Deck's 16:10)
# sees TALLER, not narrower - the 16:9 view's width kept, more above and below (owner 2026-12-20). Wider: as it is.
func view_fov() -> float:
	if vr != null: return fov_base
	var vs := view_size()
	var k := maxf(1.0, (16.0 / 9.0) / (vs.x / maxf(1.0, vs.y)))
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(fov_base) / 2.0) * k))


# How far from the screen the picture takes `fill` of the view (of its height; of its width in a narrow view).
func _fill_distance(fill: float) -> float:
	var t := tan(deg_to_rad(camera.fov) / 2.0)
	var vs := view_size()
	var aspect := vs.x / maxf(1.0, vs.y)
	var s: Screen = play_screen if play_screen != null else wall_screen
	return maxf(s.h / (2.0 * fill * t), s.w / (2.0 * fill * t * aspect))


# Where the view belongs now: [position, yaw, pitch] - a seat, the mower, else the visitor's own eyes.
func _target_pose() -> Array:
	if play == Play.NONE and reader.busy(): return reader.pose()   # (an article read: the eye floats before it)
	if play == Play.NONE and room2.busy(): return room2.pose()
	if play == Play.NONE and room4.busy(): return room4.pose()   # (the Tempest Zone: before the big screen)
	if play == Play.NONE and room5.busy(): return room5.pose()   # (Tempest 3000: before its TV)
	if play == Play.NONE and room6.busy(): return room6.pose()   # (Space Giraffe: from a spot in its room)
	if play == Play.NONE and room7.busy(): return room7.pose()   # (Goat Up VR played)
	if play == Play.NONE and room8.busy(): return room8.pose(yaw, pitch)   # (a game in the holodeck: one's look its head)
	if play == Play.NONE and ipad_carry.busy(): return ipad_carry.pose()   # (the iPad in the hands)
	if play == Play.NONE and room3.seated(): return room3.pose(yaw, pitch)   # (at the desk: sitting, the disk box, the ST)
	if play == Play.NONE and room6.seated(): return room6.seat_pose(yaw, pitch)   # (on Space Giraffe's sofa)
	if play == Play.SCREEN and play_screen == vault:
		var mid := vault.global_position
		match seat % VAULT_SEATS.size():
			# (owner 2026-12-15: "from under the floor, looking through it so we get a better view")
			# from well under the middle, straight up, the head to the west: the whole picture, the right way up
			0: return [mid + Vector3(0, -VAULT_DEEP, 0), -PI / 2.0, PI / 2.0 - 0.001]
			# from under the hall's end of the corridor, looking along it and up
			1: return [mid + Vector3(0, -1.6, VAULT_L / 2.0 - 0.4), 0.0, 0.42]
			2: return [mid + Vector3(0, -VAULT_DEEP, 0), -PI / 2.0, PI / 2.0 - 0.001]
		return [player_pos + Vector3(0, EYE, 0), yaw, pitch]
	if play == Play.SCREEN:
		var c: Vector3 = play_screen.centre()
		var n: Vector3 = play_screen.normal()
		var to := play_screen.global_rotation.y
		match seat:
			0: return [c + n * _fill_distance(0.72), to, 0.0]
			1: return [c + n * _fill_distance(1.0 - 2.0 * ROOM_MARGIN), to, 0.0]
			2: return [c + n * _fill_distance(1.0), to, 0.0]
			3:
				if not play_screen.big:   # (no balcony for a hung screen: a few steps back)
					return [c + n * _fill_distance(0.4), to, 0.0]
				var p := Vector3(0, 11.5, HALL_L / 2 - 6.0)
				return [p, 0.0, atan2(c.y - p.y, p.z - c.z)]
	elif play == Play.LAWN:
		if not lawn.scene_lawn:   # (the game is at the house: so are the eyes)
			return _house_pose()
		if lawn_view == 1:   # from above, the lawn as the game's screen has it
			return [LAWN_AT + Vector3(0, 12.0, 4.6) * (LAWN_CELL / 0.4), 0.0, -1.2]
		return [lawn.rider() + Vector3(0, EYE + 0.12, 0), yaw, pitch]
	return [player_pos + Vector3(0, EYE, 0), yaw, pitch]


func _begin_move(seconds: float) -> void:
	pose_from_pos = camera.position
	pose_from_pitch = camera.rotation.x
	pose_from_yaw = camera.rotation.y
	pose_t = 0.0
	pose_time = seconds


func _place_camera(delta: float) -> void:
	pose_t = minf(1.0, pose_t + delta / pose_time)
	var s := smoothstep(0.0, 1.0, pose_t)
	var to := _target_pose()
	if vr != null:   # (at once: the headset blinks - vr.gd)
		to = vr.pose(to)
		s = 1.0
	camera.position = pose_from_pos.lerp(to[0], s)
	camera.rotation = Vector3(lerp_angle(pose_from_pitch, to[2], s), lerp_angle(pose_from_yaw, to[1], s), 0)
	room_level = move_toward(room_level, 0.0 if play == Play.SCREEN and seat == 2 else 1.0, delta / 1.4)
	# the corridor's seats see wide (the vault is all round); "Flat" lays the game's picture over the view
	var on_vault := play == Play.SCREEN and play_screen == vault
	var vs := seat % VAULT_SEATS.size()
	fov_base = move_toward(fov_base, (80.0 if vs == 0 else 100.0 if vs == 1 else 72.0) if on_vault else 72.0 if play != Play.NONE or _pad_ours() else fov_walk, delta * 60.0)
	# THE ZOOM (owner 2026-12-18: "a 2x analog camera zoom on the LT so we can look at things more closely"): while
	# walking, LT's pull is the zoom - 1x to 2x, eased (the right mouse button: 2x); a game being played keeps its LT
	var pull := 0.0
	var pads := joypads()
	if not hands_off and not _pad_ours() and not menu.is_open and not guide.is_open:
		if pads.size() > 0: pull = clampf((Input.get_joy_axis(pads[0], JOY_AXIS_TRIGGER_LEFT) - 0.05) / 0.9, 0.0, 1.0)
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT): pull = 1.0
	if tries.has("zoom"): pull = 1.0   # (tests)
	if vr != null: pull = 0.0
	zoom = lerpf(zoom, 1.0 + pull, minf(1.0, delta * 12.0))
	camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(view_fov()) / 2.0) / zoom))
	vault_floor.visible = not (on_vault and vs < 3) and camera.position.y > 0.0
	vault_shroud.visible = not vault_floor.visible
	var flat_on := on_vault and vs == 2
	flat_view.modulate.a = move_toward(flat_view.modulate.a, 1.0 if flat_on else 0.0, delta * 1.5)
	flat_view.visible = flat_view.modulate.a > 0.0
	if flat_view.visible: flat_view.texture = vault.shown


# The screen whose mark the visitor is on, or null. (On the ground floor: the Tempest Zone's plain lies over the hall
# and the second room - their marks and the lawn reached up there, 2026-12-17.) A corner's mark is two screens': the
# one the visitor faces most (owner 2026-12-20: "depending on which game the player faces when starting").
func _mark_screen() -> Screen:
	if player_pos.y >= 3.0: return null
	var at: Screen = null
	var facing := -2.0
	var look := Vector2(-sin(yaw), -cos(yaw))
	for s in screens:
		var sp: Vector3 = s.spot()
		if Vector2(player_pos.x - sp.x, player_pos.z - sp.z).length() < (2.5 if s.big else 1.5):
			var f := look.dot(Vector2(s.global_position.x - player_pos.x, s.global_position.z - player_pos.z).normalized())
			if f > facing:
				facing = f
				at = s
	return at


# May the visitor stand at p: the hall, the Sheep in Space corridor (where a head fits under its vault), the
# second room's places.
# A game or a room's thing has the pad (its Back is the game's): the museum's menu does not open.
func _pad_ours() -> bool:
	return lab.active() or play != Play.NONE or reader.busy() or room2.busy() or room3.busy() or room4.busy() or room5.busy() or room6.busy() or room7.busy() or room8.busy() or vita.busy() or ipad_carry.busy() or pocketpc.busy()


# The menu's Effects (owner 2026-12-16: "most PCs won't have nearly this level of performance"). On the 5070 Ti each
# costs about half a millisecond of the hall's GPU time: SSAO 0.5, MSAA 2x 0.6, glow 0.4, the wall's shadows 0.2-0.4.
func set_effects(level: int) -> void:   # (tests: --x=effectsN - a preset, 0 low .. 3 ultra)
	apply_graphics(MuseumMenu.preset(level))


# THE MENU'S GRAPHICS (museum_menu.gd, the overhaul): each item on its own - gi (0 off, 1 on, 2 high), ao, glow, haze
# (the volumetric fog), shadows, reflections, aa (0 off, 1 MSAA 2x, 2 MSAA 4x, 3 TAA, 4 FXAA), upscale (0 off, 1 FSR 1,
# 2 FSR 2 - which is its own anti-aliasing), scale (the 3D picture's size, %).
const FirstStart := preload("res://first_start.gd")
var first_start: FirstStart           # a first start, its graphics card not judged yet (first_start.gd)
var gfx := {}
var auto_res: RefCounted = preload("res://auto_res.gd").new()   # (the menu's "Automatic resolution")

# A PHONE'S LIGHT (2026-12-31, the S24's own times - perf_audit.gd's phone ideas: 43 lamps in reach of the hall's lawn took 4-5 ms of
# its card, the highlights 0.8): a lamp fades out once all it lights is well away, and the highlights go but on what is polished.
const PHONE_LAMP := 20.0             # metres past its reach: where it starts to fade (nearer: the lawn went dark, seen from the door)
func _phone_light() -> void:
	if tries.has("nophonelight"): return
	for l in find_children("*", "Light3D", true, false):
		if l is DirectionalLight3D: continue
		l.distance_fade_enabled = true
		var reach: float = l.omni_range if l is OmniLight3D else l.spot_range
		l.distance_fade_begin = reach + PHONE_LAMP
		l.distance_fade_length = 8.0
	for n in find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var all: Array = [mi.material_override]
		if mi.mesh != null: for i in mi.mesh.get_surface_count(): all.append(mi.get_active_material(i))
		for m in all:
			if m is StandardMaterial3D and m.roughness > 0.25: m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED


func apply_graphics(g: Dictionary) -> void:
	gfx = g
	effects = 2 if g.haze else (1 if g.glow else 0)
	Look.environment(env, 0 if tries.has("nogi") else int(g.gi), g.ao and not tries.has("nossao"))
	env.glow_enabled = g.glow and not tries.has("noglow")
	var vp := get_viewport()
	var fsr2: bool = g.upscale == 2
	var msaa := Viewport.MSAA_DISABLED
	if not fsr2 and not tries.has("nomsaa"):
		if g.aa == 1: msaa = Viewport.MSAA_2X
		elif g.aa == 2: msaa = Viewport.MSAA_4X
	vp.msaa_3d = msaa
	vp.use_taa = g.aa == 3 and not fsr2
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if g.aa == 4 and not fsr2 else Viewport.SCREEN_SPACE_AA_DISABLED
	# (a test run keeps its size unless told: --x=autores)
	var self_res: bool = menu != null and menu.auto_scale and (not hands_off or tries.has("autores"))
	vp.scaling_3d_mode = [Viewport.SCALING_3D_MODE_FSR if self_res else Viewport.SCALING_3D_MODE_BILINEAR, Viewport.SCALING_3D_MODE_FSR, Viewport.SCALING_3D_MODE_FSR2][g.upscale]
	auto_res.reset(self_res, int(g.scale), vp)
	vp.fsr_sharpness = 0.2
	if vr != null: vr.settings()
	glow_lamps[GRID_X + GRID_X / 2].set_meta("shadow_wanted", true)
	for l in find_children("*", "Light3D", true, false):
		if not l.has_meta("shadow_wanted"): l.set_meta("shadow_wanted", l.shadow_enabled)
		l.shadow_enabled = l.get_meta("shadow_wanted") and g.shadows
	if on_phone:
		_phone_light()
		vp.mesh_lod_threshold = 2.0   # (look.gd _lods)


# THE TEMPEST ZONE'S FOG (owner 2026-12-16: "some light fog ... for atmospherics"): thickening up the stairs, full on
# the plain, none anywhere else. High effects: volumetric - it catches the lights, so the CRT's and the cartridges'
# spots stand as beams and the VLM's lamp (the colours it draws) tints the haze; the sign stays out of it
# (logo_sheet.gdshader fog_disabled). Medium and low: a plain depth haze (almost free). --x=nofog: none.
# THE ARCADE'S DUST (2026-12-19, the run-down arcade - arcade_set.gd): a thin haze in that room alone - its lamps'
# light hangs in it. The same switch (haze); a faint plain haze without it.
# THE HALL'S AIR (2026-12-19, owner: "atmospherics and a sense of the space as being filled with air and light"): a
# thin haze through the whole hall - the sun's shafts stand in it over the lawn, each lamp's cone hangs under it,
# the big wall's orange and the screens' colours glow into the room, the far end is softer than the near.
var fog_k := 0.0
var arcade_k := 0.0
var hall_k := 0.0
const ARCADE_HAZE := 0.022
var plaza_k := 0.0
var plaza_air := 0.0
const PLAZA_HAZE := 0.0024
const HALL_HAZE := 0.002
const HALL_HAZE_GI := 0.05          # the bounced light in it (the sky's blue, the wall's orange)

func _fog(delta: float) -> void:
	var want := 0.0
	if room4 != null and zone == Zone.TEMPEST and not tries.has("nofog"):
		want = smoothstep(room4.TOP * 0.4, room4.TOP, player_pos.y)
	var drum := false   # (the drum's white beams went with it: the Tower is dark - owner 2026-12-18)
	fog_k = move_toward(fog_k, want, delta / 1.5)
	arcade_k = move_toward(arcade_k, room8.haze(player_pos) if room8 != null and zone == Zone.HOLO and not tries.has("nofog") else 0.0, delta / 1.5)
	var in_hall: bool = zone == Zone.HALL and player_pos.z > -HALL_L / 2 - 1.0 and not tries.has("nofog") and not tries.has("nohaze") and (lab == null or not lab.active() or lab.phase == Labyrinth.Phase.THROUGH)
	hall_k = move_toward(hall_k, 1.0 if in_hall else 0.0, delta / 1.5)
	# (the second room: the night's mist is a fog volume there - room2.gd - over a thin haze everywhere)
	var in_plaza: bool = room2 != null and zone == Zone.ROOM2 and not tries.has("nofog") and not tries.has("nomist")
	plaza_k = move_toward(plaza_k, 1.0 if in_plaza else 0.0, delta / 1.5)
	if room2 != null:
		room2.mist(plaza_k if gfx.get("haze", true) else 0.0)
		plaza_air = move_toward(plaza_air, 1.0 if zone == Zone.ROOM2 and not tries.has("nojungle") else 0.0, delta / 3.0)
		room2.air(plaza_air)
	var any := fog_k > 0.001 or arcade_k > 0.001 or hall_k > 0.001 or plaza_k > 0.001
	var vol: bool = gfx.get("haze", true) and any
	env.volumetric_fog_enabled = vol
	env.fog_enabled = not vol and any
	if plaza_k > fog_k and plaza_k > arcade_k and plaza_k > hall_k:
		if vol:
			env.volumetric_fog_density = PLAZA_HAZE * plaza_k
			env.volumetric_fog_albedo = Color(0.78, 0.84, 1.0)
			env.volumetric_fog_emission = Color(0, 0, 0)
			env.volumetric_fog_length = 72.0
			env.volumetric_fog_detail_spread = 1.6
			env.volumetric_fog_anisotropy = 0.5
			env.volumetric_fog_gi_inject = 0.0
			env.volumetric_fog_ambient_inject = 0.0
			env.volumetric_fog_sky_affect = plaza_k   # (the night sky is behind it too: no edge along the walls' tops)
		else:
			env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
			env.fog_light_color = Color(0.03, 0.035, 0.07)
			env.fog_light_energy = 1.0
			env.fog_density = 0.012 * plaza_k
			env.fog_sky_affect = 0.0
			env.fog_height_density = 0.0
	elif hall_k > fog_k and hall_k > arcade_k:
		if vol:
			env.volumetric_fog_density = HALL_HAZE * hall_k
			env.volumetric_fog_albedo = Color(0.86, 0.9, 1.0)
			env.volumetric_fog_emission = Color(0, 0, 0)
			env.volumetric_fog_length = 80.0
			env.volumetric_fog_detail_spread = 1.6
			env.volumetric_fog_anisotropy = 0.55
			env.volumetric_fog_gi_inject = HALL_HAZE_GI
			env.volumetric_fog_ambient_inject = 0.0
			env.volumetric_fog_sky_affect = 0.0
		else:
			env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
			env.fog_light_color = Color(0.035, 0.04, 0.05)
			env.fog_light_energy = 1.0
			env.fog_density = 0.006 * hall_k
			env.fog_sky_affect = 0.0
			env.fog_height_density = 0.0
	elif arcade_k > fog_k:
		if vol:
			env.volumetric_fog_density = ARCADE_HAZE * arcade_k
			env.volumetric_fog_albedo = Color(0.8, 0.82, 0.78)
			env.volumetric_fog_emission = Color(0, 0, 0)
			env.volumetric_fog_length = 24.0
			env.volumetric_fog_detail_spread = 2.0
			env.volumetric_fog_anisotropy = 0.5
			env.volumetric_fog_gi_inject = 0.0
			env.volumetric_fog_ambient_inject = 0.0
			env.volumetric_fog_sky_affect = 0.0
		else:
			env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
			env.fog_light_color = Color(0.03, 0.035, 0.03)
			env.fog_light_energy = 1.0
			env.fog_density = 0.02 * arcade_k
			env.fog_sky_affect = 0.0
			env.fog_height_density = 0.0
	elif vol:
		env.volumetric_fog_density = FOG_DENSITY * fog_k
		env.volumetric_fog_albedo = Color(0.9, 0.9, 0.92) if drum else Color(0.75, 0.65, 0.95)
		env.volumetric_fog_emission = Color(0, 0, 0) if drum else Color(0.02, 0.01, 0.04) * fog_k
		env.volumetric_fog_emission_energy = 1.0
		env.volumetric_fog_length = 96.0
		env.volumetric_fog_detail_spread = 2.0
		env.volumetric_fog_anisotropy = 0.3
		env.volumetric_fog_gi_inject = 0.0
		env.volumetric_fog_ambient_inject = 0.0
		env.volumetric_fog_sky_affect = 0.0
	elif env.fog_enabled:
		env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
		env.fog_light_color = Color(0.1, 0.1, 0.11) if drum else Color(0.09, 0.05, 0.16)
		env.fog_light_energy = 1.0
		env.fog_density = 0.003 * fog_k
		env.fog_sky_affect = 0.0
		env.fog_height_density = 0.0


# The text's size (the menu's Options): the prompt and the stats line.
func set_text_scale(k: float) -> void:
	if about != null: about.text_scale = k
	if controls_card != null: controls_card.text_scale = k
	if vr != null: k *= VrTrial.PROMPT_K
	else: k *= maxf(1.0, get_viewport().get_visible_rect().size.y / 1080.0)   # (the window's height: 4K reads as 1080p)
	prompt.scale_k = k
	stats.add_theme_font_size_override("font_size", int(16 * k))


# The menu's "Warp to a room" (for testing): [name, the feet, yaw, pitch] for every part of the museum.
func warp_places() -> Array:
	var w: Vector3 = wall_screen.spot()
	var vault_end := -HALL_L / 2 - VAULT_L
	return [
		["The hall, as you come in", ENTER_AT, 0.0, 0.0],
		["The hall: the Gridrunner wall", Vector3(w.x, 0, w.z), 0.0, 0.1],
		["The hall: the Hover Bovver lawn", LAWN_AT + Vector3(0, 0, 5.0), 0.0, -0.2],
		["The Sheep in Space corridor", Vector3(VAULT_X, 0, -HALL_L / 2 - VAULT_L / 2.0), 0.0, 0.0],
		["The second room", Vector3(VAULT_X, 0, vault_end - 2.5), _yaw_to(Vector3(VAULT_X, 0, vault_end - 2.5), room2.middle), 0.0],
		["The second room: the Batalyx Panopticon", Vector3(room2.middle.x, 0, room2.middle.z + 5.0), 0.0, 0.0],
		["The bedroom", Vector3(room3.door_x, 0, room3.z0 + 1.0), PI, -0.1],
		["The Tempest Zone: the foot of the stairs", Vector3(room4.sx0 - 1.2, 0, room4.ez), -PI / 2.0, 0.2],
		["The Tempest Zone: the top of the stairs", Vector3(room4.sx1 + 1.0, room4.TOP, room4.ez), -PI / 2.0, 0.05],
		["The Tempest Zone: the Jaguar", room4.spot, -PI / 2.0, 0.0],
		["The way down: the stairs' top", Vector3(room5.dn0 - 0.8, room4.TOP, room5.ez), -PI / 2.0, -0.2],
		["The way down: the VLM2 tunnel", room5.warp_spot(room5.tx0 + 1.0), room5.warp_yaw(room5.tx0 + 1.0), 0.0],   # (on the snake's middle line: at the entrance's z one stood in its wall)
		["The Tempest Zone: Tempest 3000", room4.stations[0].front, room4.stations[0].rig.rotation.y, 0.0],
		["The way down: the tunnel's far end", room5.warp_spot(room5.tx1 - 5.0), room5.warp_yaw(room5.tx1 - 5.0), 0.0],   # (warp13)
		["The void: the landing, the handhelds' table", Vector3(room6.door_x + 1.2, 0, room6.ez), -PI / 2.0, -0.1],   # (warp14)
		["The void: the catwalk", Vector3(room6.cx, 0, room6.c0 + 1.0), PI, 0.0],
		["The void: Space Giraffe's living room", Vector3(room6.cx, 0, room6.c1 + 1.2), PI + room6.ROOM_YAW, 0.0],
		["The void: the Tower's door", Vector3(room7.hx0 - 3.0, 0, room7.zd), -PI / 2.0, 0.15],   # (warp17: the far shore's hall was here)
		["The Tower", room7.drum - Vector3(room7.DRUM_R - 1.5, 0, 0), -PI / 2.0, 0.1],
		["The Tempest Zone: Tempest 4000", room4.stations[1].front, room4.stations[1].rig.rotation.y, 0.0],   # (warp19: kept last, the others' numbers as they were)
		["Space Giraffe: the armchair", room6.room_world(Vector3(room6.cx + 0.4, 0, room6._spot_z(1) - 1.6)), PI + room6.ROOM_YAW, -0.2],   # (warp20)
		["Goat Up VR: its tower in the Tower", room7.goat_at + room7.goat_out * 6.0, atan2(room7.goat_out.x, room7.goat_out.z), 0.1],   # (warp21)
		["The corridor to the holodeck", Vector3(room8.cx, room8.lv, room8.z0 - 1.0), 0.0, 0.0],   # (warp22)
		["The holodeck", Vector3(room8.cx, room8.lv, room8.z1 - 3.0), 0.0, 0.0],   # (warp23)
		["The arcade (Akka Arrh, I, Robot, Polybius)", Vector3(room8.px0 + 1.0, room8.lv, room8.pz), -PI / 2.0, -0.05],   # (warp24)
		["The Tower: the top of the ramp", room7.landing(), room7.landing_yaw(), -0.1],   # (warp25)
	]


# THE LIGHTS' KEEPER (owner 2026-12-16: "high GPU numbers in the first big room, strangely high in the second"):
# Forward+ pays for every light shown, lit or not, wherever its reach overlaps the view - the lights were most of the
# rooms' GPU time (hall 5.9 ms, 1.8 with none). Shown: the lights of the visitor's part (and of a part still fading
# out), the bedroom's from the second room (seen through its door), the bedroom's and the zone's from either; never
# one at no brightness. Lights the rooms hide themselves are left alone. --x=alllamps: every light as before.
const LAMP_SEEN := [[0], [1, 2], [2, 3], [3, 2, 4], [4, 3, 7], [5], [6], [7, 4, 8], [8, 7, 9], [9, 8]]   # per part: the parts whose lights are shown


var merge: Node                      # FEWER LAMPS (lamp_merge.gd)

func _merge_lamps() -> void:
	merge = load("res://lamp_merge.gd").new(self)
	add_child(merge)
	for n in find_children("*", "Node3D", true, false):
		if n is Screen and n.lamps.size() == 4: merge.add(n.lamps, Vector3(0, 0, 1), SCREEN_LAMP_OUT, 0.8)
	if room2 != null:   # (Psychedelia's 4 x 2: its two halves, as its beams)
		var half := [[], []]
		for i in room2.psy_lamps.size(): half[0 if i % room2.PSY_GRID.x < room2.PSY_GRID.x / 2 else 1].append(room2.psy_lamps[i])
		for h in half: merge.add(h, Vector3(1, 0, 0), 0.0, 0.55)
	merge.add(glow_lamps.slice(0, GRID_X), Vector3(0, 0, 1), 0.0)   # (the wall's upper row)
	merge.set_on(not tries.has("alllights"))
	if tries.has("lamptest"):
		merge.process_mode = Node.PROCESS_MODE_ALWAYS
		merge.test()


const SCREEN_LAMP_OUT := 0.0         # metres (0.9: the floor 5% brighter)


var _lamps_zone := -1
func _lamps_keep() -> void:
	if merge == null: _merge_lamps()
	if on_phone and zone == _lamps_zone and frame_count % 4 != 0: return   # (a phone: two hundred lamps gone through every fourth frame, at once in a new place)
	_lamps_zone = zone
	if tries.has("alllamps"): return
	if lamps.is_empty():
		for l in find_children("*", "Light3D", true, false):
			if l is DirectionalLight3D: continue
			lamps.append([l, _light_part(l), false])
	for e in lamps:
		var l: Light3D = e[0]
		if l.has_meta("stood_in"): continue   # (lamp_merge.gd: another lamp has its light)
		var part: int = e[1]
		var show: bool = l.light_energy > 0.02 and (part in LAMP_SEEN[zone] or zone_k[part] > 0.0)
		if not show and l.visible:
			l.visible = false
			e[2] = true
		elif show and e[2]:
			l.visible = true
			e[2] = false


# Which part of the museum a light belongs to: its room's, its screen's, or (the hall's own) the floor's under it.
func _light_part(l: Node) -> int:
	var n := l.get_parent()
	while n != null and n != self:
		if n == room2: return Zone.ROOM2
		if n == room3: return Zone.ST
		if n == room4: return Zone.TEMPEST
		if n == room5: return room5.light_part(l as Node3D)
		if n == room6: return room6.light_part(l as Node3D)
		if n == room7: return room7.light_part(l as Node3D)
		if n == room8: return room8.light_part(l as Node3D)
		if n is Screen: return Zone.HALL if n.zone == 0 else Zone.ROOM2
		n = n.get_parent()
	var p := (l as Node3D).global_position
	return _zone_of(Vector3(p.x, 0, p.z))


# (tests) The frames' times after frame 600: the middle one, the slowest 5% and 1%, the worst.
func _print_frame_times() -> void:
	if not film_ms.is_empty():
		film_ms.sort()
		var n := film_ms.size()
		print("films: %.2f ms a frame; half under %.2f, 95%% under %.2f, 99%% %.2f, worst %.2f" % [film_ms.reduce(func(a, b): return a + b) / n, film_ms[n / 2], film_ms[int(n * 0.95)], film_ms[int(n * 0.99)], film_ms[-1]])
	if not slow_frames.is_empty(): print("slow: " + " ".join(slow_frames))
	if frame_ms.size() < 20: return
	var t := frame_ms.duplicate()
	t.sort()
	var at := func(f: float) -> float: return t[mini(t.size() - 1, int(t.size() * f))]
	print("frames: median %.1f ms, 95%% %.1f, 99%% %.1f, worst %.1f (%d frames)" % [at.call(0.5), at.call(0.95), at.call(0.99), t[t.size() - 1], t.size()])


# The yaw that looks from a to b.
func _yaw_to(a: Vector3, b: Vector3) -> float:
	return atan2(-(b.x - a.x), -(b.z - a.z))


func warp_to(place: Array) -> void:
	player_pos = place[1]
	yaw = place[2]
	pitch = place[3]
	zone = _zone_of(player_pos)   # (straight into its part: no fade)
	zone_next = zone
	for z in zone_k.size(): zone_k[z] = 1.0 if z == zone else 0.0
	camera.position = player_pos + Vector3(0, EYE, 0)
	camera.rotation = Vector3(pitch, yaw, 0)
	_begin_move(0.01)
	_say(place[0], 2.0)


# (tests: --x=texsteps - the GPU's texture memory after each part is built, and what each part added)
var _tex_was := 0.0
# WHAT IS THROWN AWAY WHILE THE MUSEUM IS BUILT (2026-12-31, the museum on a phone: Android closed it at 3 GB, before its first
# picture): a view given another size, a picture replaced - the old one's memory goes when a frame has been drawn, and
# everything here is built before the first. So a few frames in between, nothing in them. (Tests: --x=nobreath)
func _breathe() -> void:
	if not MuseumMenu.on_phone(tries) or tries.has("nobreath"): return
	var vp := get_viewport()
	vp.disable_3d = true
	for i in 3: RenderingServer.force_draw(false)
	vp.disable_3d = false


func _tex_step(what: String) -> void:
	_breathe()
	if not tries.has("texsteps"): return
	var now := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0
	print("texsteps: %s +%.0f MB (textures %.0f MB; the surfaces and pictures %.0f MB)" % [what, now - _tex_was, now, Look.loaded_bytes / 1048576.0])
	_tex_was = now


# (tests: texsteps) Every texture the scene's nodes and their materials hold - its size as the GPU keeps it (by its
# format; mipmaps counted), the biggest listed with a node that holds it, and the sum by the room the node is in.
func _tex_inventory() -> void:
	var seen := {}
	var by_part := {}
	var rows: Array = []
	var stack: Array = [get_tree().root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children(true))
		var objs: Array = [n]
		if n is GeometryInstance3D:
			var g := n as GeometryInstance3D
			if g.material_override != null: objs.append(g.material_override)
			if g.material_overlay != null: objs.append(g.material_overlay)
			if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
				var mi := n as MeshInstance3D
				for i in mi.mesh.get_surface_count():
					if mi.get_surface_override_material(i) != null: objs.append(mi.get_surface_override_material(i))
					if mi.mesh.surface_get_material(i) != null: objs.append(mi.mesh.surface_get_material(i))
		var part := str(n.get_path()).substr(0, 40)
		var top := n
		while top.get_parent() != null and top.get_parent() != self and top.get_parent() != get_tree().root: top = top.get_parent()
		if top.get_script() != null: part = (top.get_script() as Script).resource_path.get_file()
		elif top != n: part = top.get_class()
		var i := 0
		while i < objs.size():
			var o: Object = objs[i]
			i += 1
			var vals: Array = []
			if o is ShaderMaterial and (o as ShaderMaterial).shader != null:
				for u in (o as ShaderMaterial).shader.get_shader_uniform_list(): vals.append((o as ShaderMaterial).get_shader_parameter(u.name))
			for pr in o.get_property_list():
				if pr.type == TYPE_OBJECT and pr.usage & PROPERTY_USAGE_STORAGE: vals.append(o.get(pr.name))
			for v in vals:
				if v is Material and not seen.has(v):
					seen[v] = true
					objs.append(v)
				elif v is Texture2D and not seen.has(v):
					seen[v] = true
					var t := v as Texture2D
					var fmt := RenderingServer.texture_get_format(t.get_rid()) if t.get_rid().is_valid() else -1
					var bpp := 4.0
					match fmt:
						Image.FORMAT_DXT1, Image.FORMAT_RGTC_R, Image.FORMAT_ETC2_RGB8, Image.FORMAT_ETC2_R11: bpp = 0.5
						Image.FORMAT_ETC2_RGBA8, Image.FORMAT_ETC2_RG11: bpp = 1.0
						Image.FORMAT_DXT3, Image.FORMAT_DXT5, Image.FORMAT_RGTC_RG, Image.FORMAT_BPTC_RGBA: bpp = 1.0
						Image.FORMAT_L8, Image.FORMAT_R8: bpp = 1.0
						Image.FORMAT_RGBAH: bpp = 8.0
						Image.FORMAT_RGBAF: bpp = 16.0
					var mb := t.get_width() * t.get_height() * bpp * (4.0 / 3.0) / 1048576.0
					by_part[part] = float(by_part.get(part, 0.0)) + mb
					var kind := "all %s of format %d" % [t.get_class(), fmt]
					by_part[kind] = float(by_part.get(kind, 0.0)) + mb
					rows.append([mb, "%s %dx%d fmt %d %s, at %s" % [t.get_class(), t.get_width(), t.get_height(), fmt, t.resource_path.get_file(), str(n.get_path()).substr(0, 90)]])
	rows.sort_custom(func(x, y): return x[0] > y[0])
	var total := 0.0
	for r in rows: total += float(r[0])
	print("texsteps: %d textures found, %.0f MB" % [rows.size(), total])
	for r in rows.slice(0, 40): print("texsteps:   %6.1f MB  %s" % r)
	var parts: Array = []
	for k in by_part: parts.append([by_part[k], k])
	parts.sort_custom(func(x, y): return x[0] > y[0])
	for p in parts.slice(0, 32): print("texsteps: part %6.0f MB  %s" % p)


# (tests: --x=hallaudit - every 240 frames from 300, what is at work in this view: the drawing's objects and draw
# calls (the view, the shadows), the lamps casting shadows within their reach, the films playing, the views
# (SubViewports) drawn, the CRTs drawing, the games awake)
func _audit() -> void:
	var vp := get_viewport().get_viewport_rid()
	var ri := func(kind: int, what: int) -> int: return RenderingServer.viewport_get_render_info(vp, kind, what)
	var V := RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE
	var S := RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW
	var line := "hallaudit: frame %d at %.1f,%.1f yaw %.0f zone %s: view %d objects %d draws %dk tris; shadows %d objects %d draws" % [frame_count,
		player_pos.x, player_pos.z, rad_to_deg(yaw), Zone.keys()[zone],
		ri.call(V, RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME), ri.call(V, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
		ri.call(V, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000,
		ri.call(S, RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME), ri.call(S, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)]
	var cam := camera.global_position
	var lamps := {"omni": 0, "spot": 0, "omni shadowed": 0, "spot shadowed": 0, "directional": 0}
	for l in find_children("*", "Light3D", true, false):
		var li := l as Light3D
		if not li.is_visible_in_tree() or li.light_energy <= 0.0: continue
		if li is DirectionalLight3D:
			lamps["directional"] += 1
			continue
		var reach: float = (li as OmniLight3D).omni_range if li is OmniLight3D else (li as SpotLight3D).spot_range
		if li.global_position.distance_to(cam) > reach + 40.0: continue
		var k := "omni" if li is OmniLight3D else "spot"
		lamps[k + (" shadowed" if li.shadow_enabled else "")] += 1
	line += "; lamps near " + str(lamps)
	var films := PackedStringArray()
	for f in find_children("*", "VideoStreamPlayer", true, false):
		var v := f as VideoStreamPlayer
		if v.is_playing() and not v.paused and v.can_process():
			var t := v.get_video_texture()
			films.append("%s %dx%d" % [(v.stream as VideoStreamTheora).file.get_file() if v.stream is VideoStreamTheora else "?", t.get_width() if t else 0, t.get_height() if t else 0])
	line += "; films %d %s" % [films.size(), str(films)]
	var views := PackedStringArray()
	for v in get_tree().root.find_children("*", "SubViewport", true, false):
		var sv := v as SubViewport
		if sv.render_target_update_mode == SubViewport.UPDATE_ALWAYS and sv.is_inside_tree():   # (UPDATE_ONCE reads the same after its one drawing)
			var owner_s := ""
			var o: Node = sv
			while o != null and owner_s == "":
				if o.get_script() != null: owner_s = (o.get_script() as Script).resource_path.get_file()
				o = o.get_parent()
			views.append("%s %dx%d%s" % [owner_s, sv.size.x, sv.size.y, " 3D" if sv.get_camera_3d() != null and not sv.disable_3d else ""])
	line += "; views drawn %d %s" % [views.size(), str(views)]
	var awake := PackedStringArray()
	var crts := 0
	for w in Exhibit.everyone:
		var e = (w as WeakRef).get_ref()
		if e == null: continue
		if not e.asleep: awake.append(e.game_id)
		if e.crt != null and e.crt.active: crts += 1
	line += "; CRTs drawing %d; games awake %s" % [crts, str(awake)]
	print(line)


# Through a portal (room8.gd: the hall's front door and the holodeck's): the visitor and the eye carried by `t` at
# once, a half turn with them; the part they come out in is theirs from this frame.
func portal_to(t: Transform3D) -> void:
	player_pos = t * player_pos
	yaw = wrapf(yaw + PI, -PI, PI)
	camera.global_transform = t * camera.global_transform
	zone = _zone_of(player_pos)
	zone_next = zone
	zone_held = 0.0
	_begin_move(0.01)
	if vr != null: vr.through(PI)


# The menu's "Test areas": a stand's own scene; its Esc comes back here, to this place (museum_back.gd).
func go_stand(scene: String) -> void:
	Engine.set_meta("museum_return", [player_pos, yaw, pitch])
	get_tree().change_scene_to_file.call_deferred(scene)   # (after this frame: the swap takes the museum out of the scene at once)


# In the Sheep in Space corridor (between the hall's north wall and the second room).
func _in_sheep_corridor(p: Vector3) -> bool:
	return p.z < -HALL_L / 2 and p.z > -HALL_L / 2 - VAULT_L - 0.5 and absf(p.x - VAULT_X) < VAULT_R + 0.5 and p.y < 1.2


# Which part of the museum the visitor is in (enum Zone); a new one holds ZONE_SETTLE seconds before the switch.
func _zone_of(p: Vector3) -> Zone:
	# (the Tempest Zone from just through the bedroom's other door: its music starts there - owner 2026-12-16)
	if room7 != null:   # (Gridrunner Revolution's hall and the drum)
		var z7: int = room7.zone_at(p)
		if z7 >= 0: return z7 as Zone
	if room8 != null:   # (the corridor, Polybius's room, the holodeck)
		var z8: int = room8.zone_at(p)
		if z8 >= 0: return z8 as Zone
	if room6 != null:   # (the catwalk, Space Giraffe's room)
		var z6: int = room6.zone_at(p)
		if z6 >= 0: return z6 as Zone
	if room5 != null:   # (the way down: before the Tempest Zone - its stairs' upper half is the Tempest Zone's: -1 there)
		var z5: int = room5.zone_at(p)
		if z5 >= 0: return z5 as Zone
	if room4 != null and (room4.stairs_or_up(p) or room4.contains(p)): return Zone.TEMPEST
	if room3 != null and room3.inside(p): return Zone.ST
	if p.z < -HALL_L / 2 - VAULT_L: return Zone.ROOM2   # (out of the Sheep in Space corridor; the bedroom's corridor too)
	# (the second room's square reaches further south than the corridor's end, beside it: Mama Llama's wall - owner
	# 2026-12-16: its lights and sound went off there; --x=zonemap shows each part over the floor plan)
	if room2 != null and p.x > room2.east - room2.SIZE - 0.5 and p.x < room2.east + 0.5 and p.z < room2.mid_z + room2.SIZE / 2.0 + 0.5: return Zone.ROOM2
	return Zone.HALL


# (tests: --x=zonemap) Each part of the museum over the floor plan, a metre a letter: H the hall, 2 the second room, S
# the bedroom, T the Tempest Zone, U the tunnel, P the Pocket PC gallery, G Gridrunner++, N Neon, R Revolution; # where
# one can't walk; the second room's screens as their first letter.
func _zone_map(x0: float, x1: float, z0: float, z1: float, step := 1.0) -> String:
	var rows := PackedStringArray()
	var z := z0
	while z <= z1:
		var row := "%7.1f " % z
		if step > 0.6: row = "%6.0f " % z
		var x := x0
		while x <= x1:
			var p := Vector3(x, 0, z)
			var c: String = ["H", "2", "S", "T", "U", "P", "G", "N", "R", "V"][_zone_of(p)]
			if not _allowed(p): c = "#" if c == "2" or c == "H" else c.to_lower()
			row += c
			x += step
		rows.append(row)
		z += step
	return "x from %.1f to %.1f, %.1f m a letter\n" % [x0, x1, step] + "\n".join(rows)


func _zone_update(delta: float) -> void:
	var now := _zone_of(player_pos)
	if now == zone:
		zone_held = 0.0
		return
	if now != zone_next:
		zone_next = now
		zone_held = 0.0
	zone_held += delta
	if zone_held < ZONE_SETTLE: return
	zone = now
	zone_held = 0.0


# Each part's sound level, every frame: the visitor's part up, the others down (ZONE_FADE); the lawn's music with
# the hall's, paused once silent.
func _zone_fades(delta: float) -> void:
	for z in zone_k.size():
		zone_k[z] = move_toward(zone_k[z], 1.0 if z == zone or z == zone_also else 0.0, delta / ZONE_FADE)
	if lawn_music != null:
		var k := zone_k[Zone.HALL]
		lawn_music.volume_db = LAWN_MUSIC_DB + linear_to_db(maxf(k, 0.0001))
		lawn_music.stream_paused = k <= 0.0


# The Tempest Zone's plain lies over the other rooms (room4.gd): up there, every part of the museum but the bedroom
# and the zone is hidden.
func _hide_hall(up: bool) -> void:
	if up == hall_hidden: return
	var th := Time.get_ticks_usec()
	_hide_hall_now(up)
	if tries.has("prof"): print("prof: hide hall %.1f ms" % ((Time.get_ticks_usec() - th) / 1000.0))


func _hide_hall_now(up: bool) -> void:
	hall_hidden = up
	for c in get_children():
		if c == room3 or c == room4 or c == room5 or c == room6 or c == room7 or c == room8 or c == vita or c == ipad_carry or c == pocketpc or c == camera or not (c is Node3D): continue
		(c as Node3D).visible = not up


func _allowed(p: Vector3) -> bool:
	if boards != null and boards.blocks(p): return false   # (the room boards' stands)
	if room5 != null and room5.allowed(p): return true   # (the way down: its stairs from the plain, its rooms)
	if room6 != null and room6.allowed(p): return true   # (the catwalk, Space Giraffe's room)
	if room7 != null and room7.allowed(p): return true   # (Gridrunner Revolution's hall, the drum)
	if room8 != null and room8.allowed(p): return true   # (the corridor, Polybius's room, the holodeck)
	if room4 != null and room4.up(p): return room4.allowed(p)   # (up there the plain overlaps the other rooms)
	if room4 != null and room4.allowed(p): return true
	for r in solid:
		if r.has_point(Vector2(p.x, p.z)): return false
	if absf(p.x) <= HALL_W / 2 - 0.6 and p.z >= SCREEN_Z + 1.0 and p.z <= HALL_L / 2 - 0.6: return true
	if absf(p.x - VAULT_X) <= VAULT_R - 1.0 and p.z <= SCREEN_Z + 1.2 and p.z >= -HALL_L / 2 - VAULT_L - 0.4: return true
	if room3 != null and room3.allowed(p): return true
	return room2 != null and room2.allowed(p) and not (room3 != null and room3.seated())


func _next_seat() -> void:
	if play_screen == vault:
		seat = (seat + 1) % VAULT_SEATS.size()
		_begin_move(1.3)
		_say(VAULT_SEATS[seat], 2.0)
		return
	seat = (seat + 1) % SEATS.size()
	_begin_move(1.3)
	_say(SEATS[seat], 2.0)


func _set_play(to: Play) -> void:
	if play == Play.LAWN and to != Play.LAWN:
		# off the mower where it stands, the game held as it is (owner 2026-12-15: A carries on "like a savestate")
		var at := lawn.rider()
		player_pos = Vector3(at.x, 0, at.z)
		lawn_game.hold = true
		lawn_game_on = true
	if to == Play.LAWN:
		if not lawn_game_on:
			lawn_game.slot = 0      # (a fresh lawn)
			lawn_game.load_count += 1
			lawn_scene_was = true
		lawn_game_on = false
		lawn_elsewhere = 0.0
		lawn_game.hold = false
	play = to
	var big: bool = to == Play.SCREEN and play_screen.big
	_begin_move(2.2 if big else 1.3)
	var tw := create_tween()
	# (the hall's lights go down for the wall; half down for a hung screen)
	tw.tween_property(self, "light_level", 0.0 if big else 0.4 if to == Play.SCREEN else 1.0, 1.6 if big else 0.9).set_trans(Tween.TRANS_SINE)


func _pressed(name: String, now: bool) -> bool:
	var was: bool = prev_buttons.get(name, false)
	prev_buttons[name] = now
	return now and not was


func _unhandled_input(e: InputEvent) -> void:
	if room8 != null and not hands_off and room8.hands.takes(e): return   # (an old light synth's: all but F11)
	if e is InputEventMouse and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and room8 != null and room8.arcade.takes_mouse():
		room8.arcade.mouse_event(e)   # (Akka Arrh, I, Robot: the mouse is the game's)
	elif e is InputEventMouseButton and e.pressed and about.is_open and (e.button_index == MOUSE_BUTTON_WHEEL_UP or e.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		about.wheel(-1.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0)   # (a game's text: the wheel scrolls it)
	elif e is InputEventMouseButton and e.pressed and menu.is_open:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP or e.button_index == MOUSE_BUTTON_WHEEL_DOWN: menu.wheel(-1.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0)
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and about.is_open:
		about.mouse_moved(e.relative)   # (a game's text: the look stands still; a document's page moves)
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and guide.is_open: pass   # (the book: the look stands still)
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and reader.busy():
		reader.mouse_moved(e.relative)   # (reading: the look is the reader's)
	elif e is InputEventMouseButton and e.pressed and reader.busy() and (e.button_index == MOUSE_BUTTON_WHEEL_UP or e.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		reader.wheel_turned(1.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0)
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= e.relative.x * 0.0022 * look_mouse / zoom
		pitch = clampf(pitch - e.relative.y * 0.0022 * look_mouse * (-1.0 if invert_mouse else 1.0) / zoom, -1.4, 1.4)
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ESCAPE:
			if lab.active():   # (the way in skipped: straight into the hall)
				lab.skip()
				_lab_lens()
			elif play != Play.NONE: _set_play(Play.NONE)
			elif reader.busy(): reader.close()
			elif controls_card.is_open: pass   # (its own: Esc is one of the keys that dismiss it)
			elif about.is_open: about.back()
			elif guide.is_open: guide.close()
			elif menu.is_open: menu.back()
			elif not _pad_ours(): menu.open()
		elif e.keycode == KEY_F3:
			show_stats = not show_stats
		elif e.keycode == KEY_F11:
			var full := DisplayServer.window_get_mode() >= DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else menu.full_mode())


# A stick of the museum's own - walking, looking; never a game's: nothing inside the dead zone (the menu's Options),
# and from its edge on from zero to a full push. (GitHub #4: 0.15 with the raw value past it - a worn stick's drift
# walked and turned the visitor, and the first touch was a jolt.)
var stick_dead := 0.2
func stick(v: Vector2) -> Vector2:
	var n := v.length()
	if n <= stick_dead: return Vector2.ZERO
	return v / n * minf(1.0, (n - stick_dead) / (0.95 - stick_dead))


# The right stick's look (up / down the owner's way round when invert_pad: the menu's Options).
func _look(d: int, delta: float) -> void:
	if d < 0: return
	var look := Vector2(Input.get_joy_axis(d, JOY_AXIS_RIGHT_X), Input.get_joy_axis(d, JOY_AXIS_RIGHT_Y))
	if vr != null:
		vr.turn(look.x, delta)
		return
	look = stick(look) * look_pad
	if look == Vector2.ZERO: return
	yaw -= look.x * 2.4 * delta / zoom   # (zoomed in: the look slower alike)
	pitch = clampf(pitch + look.y * 1.8 * delta * (1.0 if invert_pad else -1.0) / zoom, -1.4, 1.4)


# The lightsynths' panel (room4.gd synth, zone_panel.gd): the visitor stands still and looks round (the right stick,
# the mouse); the rest of the pad and the keys are the panel's, the left stick the lightsynth's. B (Backspace): done.
func _synth_pad(d: int, delta: float, host: Node) -> void:
	if not host.panel.step(d):
		host.synth_end()
		return
	_look(d, delta)


# The rooms with a lightsynth panel (zone_panel.gd): the Tempest Zone (its own desk), the VLM-2 tunnel's and the
# void's (synth_desk.gd). X where one can open opens it; while one is on, the pad is its.
func _synth_hosts() -> Array:
	return [room4, room5.desk, room6.desk, room8.desk]


func _synth_host() -> Node:
	for h in _synth_hosts():
		if h != null and h.synth: return h
	return null


# THE CONTROLS CARD, ONCE: the first time the visitor stands in the hall on a fresh save (the menu's settings have no
# "controls_seen"), not in a scripted run or one that starts somewhere else. Tests: --x=controlscard shows it;
# --x=about_<tile> opens that tile's text at frame 200 (with prompts,keys_...: those keys pressed in it).
func _cards_auto() -> void:
	if tries.has("controlscard"):
		if not _card_asked and frame_count > 150:
			_card_asked = true
			controls_card.open()
		return
	for x in tries:
		if x.begins_with("about_") and frame_count == 200: about.open(x.substr(6))
		if x.begins_with("keys_") and frame_count > 260:   # (keys_Right_E_PageDown: those keys pressed, one a third of a second)
			var ks: PackedStringArray = x.substr(5).split("_")
			var k: int = (frame_count - 261) / 20
			if k < ks.size() and (frame_count - 261) % 20 in [0, 10]:
				var ev := InputEventKey.new()
				ev.keycode = OS.find_keycode_from_string(ks[k])
				ev.pressed = (frame_count - 261) % 20 == 0
				Input.parse_input_event(ev)
	if tries.has("aboutdown") and frame_count == 230: about.wheel(14.0)   # (... and scrolled down: its Controls)
	if _card_asked or menu.controls_seen or hands_off or quit_after >= 0 or pos_given or tries.has("nointro"): return
	if lab.active() or play != Play.NONE or menu.is_open or guide.is_open: return
	_card_asked = true
	controls_card.open()


# The tile whose text {Y} shows here: the screen's whose mark the visitor is on, the lawn's, else the room's whose
# prompt is up (a room's `about`) - "" where there is none, or no text for it.
func _about_tile(at_screen: Screen, on_lawn: bool) -> String:
	var tile := ""
	if at_screen != null:
		if asked_screen != null: return ""
		var id: String = at_screen.game_id
		if at_screen.versions.size() > at_screen.version and at_screen.version >= 0: id = at_screen.versions[at_screen.version][2]
		tile = have.tile_of(id)
	elif on_lawn: tile = "hover_bovver"
	else:
		for r in [room2, room4, room5, room6, room7, room8, vita]:
			if r != null and r.about != "":
				tile = r.about
				break
	return tile if About.has(tile) else ""


# The same where the pad is a spot's own while a game is picked (the bedroom's disk box, the living room's screen, the
# handhelds' home screens): their `about` follows the pick; {Y} shows it, and the spot stands still meanwhile.
func _about_in_hand(tile: String, d: int) -> void:
	var y := _pressed("y_walk", (d >= 0 and Input.is_joy_button_pressed(d, JOY_BUTTON_Y)) or Input.is_key_pressed(KEY_Y))
	if not About.has(tile): return
	prompt.text = _with_row(prompt.text, "{Y} About it")
	if y: about.open(tile)


# A row added to a prompt's rows (before its notes; after its title when it has no rows).
static func _with_row(text: String, row: String) -> String:
	if text == "": return row
	var lines := text.split("\n")
	var at := 0
	for i in lines.size():
		if lines[i].begins_with("{"): at = i + 1
	if at == 0: at = 1
	lines.insert(at, row)
	return "\n".join(lines)


# LEAVING A GAME (owner 2026-12-24; Jeff Minter: a vigorous left stick clicks, "and then BAM I'm out of the game"): one
# way for every game and seat, the visitor's choice (museum_menu.gd leave_by) -
#   HOLD BACK (the default): held LEAVE_HOLD s. The game hears Back only when it is let go sooner (its own menu, a tap);
#   L3: one click, as it was;   L3 TWICE: two within LEAVE_TWICE s.
# E on the keyboard always. The holodeck's and Polybius's L3 pause stays L3 (room8.gd pad_back). Tests: leave_check.gd.
# HOW LONG, BY PLACE (owner 2026-12-26, _leave_hold): the Panopticon 0.4 s; inside Polybius 4 s, whatever the way chosen -
# the picture wobbling as it fills (haunt.gd).
const LEAVE_HOLD := 1.0
const LEAVE_HOLD_QUICK := 0.4
const LEAVE_TWICE := 0.45
const BACK_TAP := 0.12               # a tap, as the game gets it
var leaving := false                 # this frame: leave
var back_left := false               # ... by Back held (not L3)
var l3_click := false                # this frame: L3 went down
var back_tapped := false             # this frame: Back was let go before LEAVE_HOLD
var _back_t := -1.0                  # Back down for this long (-1: up)
var _back_spent := false             # ... and it has had its answer
var _back_hold := LEAVE_HOLD         # ... how long this press is to be held (_leave_hold, as it went down)
var _back_pulse := 0.0
var _l3_was := -9.0
var sim_pad := {}                    # (leave_check.gd: the buttons down)

func _joy(d: int, b: JoyButton) -> bool:
	return sim_pad.get(b, false) or (d >= 0 and Input.is_joy_button_pressed(d, b))


# Walking about, not a game's: is there something here to leave (a seat, the Panopticon, a game left running)?
func _walk_leaves() -> bool:
	return Ui.leave_by == Ui.HOLD_BACK and (room2.can_leave() or room3.can_leave() or room6.can_leave() or room8.can_leave())


func _haunted() -> bool:   # (inside Polybius: Back held is the way out, whatever the way chosen)
	return room8 != null and room8.arcade.haunted()


func _leave_hold() -> float:
	if _haunted(): return room8.arcade.Haunt.PULL_HOLD
	if room2 != null and room2.quick_leave(): return LEAVE_HOLD_QUICK
	return LEAVE_HOLD


func _leave_step(d: int, delta: float) -> void:
	leaving = false
	back_left = false
	back_tapped = false
	_back_pulse = maxf(0.0, _back_pulse - delta)
	l3_click = _pressed("down", _joy(d, JOY_BUTTON_LEFT_STICK))
	if room8 != null:   # (an old light synth played: a tap of L3 or Esc held is the way out of it - synth_hands.gd)
		var had: bool = room8.hands.on
		var tapped: bool = room8.hands.step(delta, play == Play.NONE and room8.synth_all(), _joy(d, JOY_BUTTON_LEFT_STICK))
		if had: l3_click = tapped or room8.hands.out
	var now := Time.get_ticks_msec() / 1000.0
	var step := minf(delta, 0.1)   # (a long frame is not a long press)
	if not _joy(d, JOY_BUTTON_BACK):
		back_tapped = _back_t >= 0.0 and not _back_spent
		if back_tapped: _back_pulse = BACK_TAP
		_back_t = -1.0
	elif _back_t < 0.0:
		_back_t = 0.0
		_back_hold = _leave_hold()
		_back_spent = (Ui.leave_by != Ui.HOLD_BACK and not _haunted()) or menu.is_open or guide.is_open or about.is_open or controls_card.is_open or _neon_all() or not (_pad_ours() or _walk_leaves())
	else:
		_back_t += step
		if not _back_spent and _back_t >= _back_hold:
			leaving = true
			back_left = true
			_back_spent = true
	Ui.leave_k = clampf(_back_t / _back_hold, 0.0, 1.0) if not _back_spent and _back_t > 0.12 else 0.0
	if not l3_click: return
	if Ui.leave_by == Ui.L3: leaving = true
	elif Ui.leave_by == Ui.L3_TWICE:
		leaving = now - _l3_was < LEAVE_TWICE
		_l3_was = -9.0 if leaving else now


# Neon played in the holodeck has the whole pad (owner 2026-12-29: "takes complete control of both sticks and all buttons
# in play mode. We can then L3 out to move around"): X, Back and the right stick too. L3 alone is the museum's.
func _neon_all() -> bool:
	return room8 != null and play == Play.NONE and room8.neon_all()


# Back as the game gets it: held back while it may yet be the way out.
func _back_for_game(d: int) -> bool:
	if _neon_all(): return _joy(d, JOY_BUTTON_BACK)
	return _back_pulse > 0.0 if Ui.leave_by == Ui.HOLD_BACK or _haunted() else _joy(d, JOY_BUTTON_BACK)


func _walk(delta: float) -> void:
	_cards_auto()
	if hands_off and not tries.has("prompts"):   # (tests: --x=prompts - the walk's prompts made, no pad)
		lawn_hud.visible = play == Play.LAWN
		return
	var pads := joypads()
	var d: int = pads[0] if pads.size() > 0 and not hands_off else -1
	if menu.is_open:   # (the museum's menu has the pad: nobody walks)
		menu.update(d)
		prompt.text = ""
		return
	if controls_card.is_open:   # (the controls, once: A and on)
		if controls_card.update(d, delta): menu.saw_controls()
		prompt.text = ""
		return
	if about.is_open:   # (a game's text: the stick scrolls, Y closes)
		about.update(d, delta)
		if not about.is_open:
			for n in ["a", "e", "x", "y_walk"]: prev_buttons[n] = true   # (the press that closed it is not one for the walk)
		prompt.text = ""
		return
	if guide.is_open:   # (the guide book: LB / RB turn, A goes there, B / Start closes)
		guide.update(d, delta)
		if not guide.is_open:
			for n in ["a", "e", "x", "y_walk", "menu", "guide", "lb_walk", "rb_walk"]: prev_buttons[n] = true
		prompt.text = ""
		return
	var about_was := about_here   # (where the visitor stood a frame ago: Y there is the text's, not the handhelds')
	about_here = ""
	inventory.put_by = false
	var back_now := _pressed("menu", _joy(d, JOY_BUTTON_BACK))
	if _walk_leaves(): back_now = back_tapped   # (something to leave here: a tap of Back alone is the menu)
	if back_now and not _pad_ours() and play == Play.NONE:
		menu.open()
		return
	if _pressed("guide", (d >= 0 and Input.is_joy_button_pressed(d, JOY_BUTTON_START)) or Input.is_key_pressed(KEY_G)) and not _pad_ours() and play == Play.NONE and asked_screen == null:
		guide.open()
		return
	if guide.note != "" and not _pad_ours() and play == Play.NONE:   # (a game put down that has had its stamp)
		_say(guide.note, 4.0)
		guide.note = ""
	var showing := Time.get_ticks_msec() / 1000.0 < notice_until
	var its_keys: bool = room8 != null and room8.hands.on   # (the keyboard and the mouse are a light synth's)
	var use := _pressed("e", Input.is_key_pressed(KEY_E)) and not its_keys
	var click := _pressed("click", Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))   # (a click: the same as E)
	if click and not its_keys and not (room8 != null and room8.arcade.takes_mouse()): use = true   # (but the game's in Akka Arrh, I, Robot)
	# the sticks' clicks are the museum's while a game is played (owner 2026-12-15): right = the view, left = the pad down
	var right_click := _pressed("seat", d >= 0 and Input.is_joy_button_pressed(d, JOY_BUTTON_RIGHT_STICK)) or _pressed("tab", Input.is_key_pressed(KEY_TAB))
	var left_click := leaving   # (_leave_step: the way out the visitor chose)
	lawn_hud.visible = play == Play.LAWN
	prompt.bottom = 0.875 if play == Play.LAWN else 1.0
	if play == Play.NONE and reader.busy():   # (an article read - reader.gd: the pad floats the eye; L3 / E back)
		if left_click or l3_click or use or _pressed("b_read", d >= 0 and Input.is_joy_button_pressed(d, JOY_BUTTON_B)): reader.close()
		else: reader.step(d, delta)
		prompt.text = reader.prompt
		prompt.modulate.a = 1.0
		return
	if play == Play.NONE and room3.busy():   # (the bedroom's disk box or its ST: L3 / E puts it down)
		if left_click or use: room3.put_down()
		prompt.text = room3.prompt
		_about_in_hand(room3.about, d)
		prompt.modulate.a = 1.0
		return
	var desk := _synth_host()
	if play == Play.NONE and desk != null:   # (a room's lightsynths: standing still, the pad theirs - room4.gd, synth_desk.gd)
		_synth_pad(d, delta, desk)
		var hidden: String = desk.panel.hidden_prompt() if desk.panel != null else ""
		prompt.text = desk.prompt if desk.prompt != "" or hidden == "" else hidden
		prompt.modulate.a = 1.0
		return
	if play == Play.NONE and room4.busy():   # (the Tempest Zone's big screen: L3 / E back to the Jaguar; R3 / Tab its views)
		if left_click or use: room4.put_down()
		elif right_click: room4.next_view()
		prompt.text = room4.prompt
		prompt.modulate.a = 1.0
		return
	if play == Play.NONE and room7.busy():   # (Goat Up VR: L3 / E steps back)
		if left_click or use: room7.put_down()
		prompt.text = room7.prompt
		prompt.modulate.a = 1.0
		return
	if play == Play.NONE and room8.busy():   # (a game in the holodeck: looking about is its head; L3 / E pauses a VR game
		# to walk round it - A plays on, L3 leaves - and leaves Rescue)
		if use: room8.step_back()
		elif l3_click or left_click: room8.pad_back(l3_click, left_click)
		elif right_click: room8.arcade.next_view()   # (Akka Arrh, I, Robot: full screen)
		elif _pressed("x", (d >= 0 and Input.is_joy_button_pressed(d, JOY_BUTTON_X) and not _neon_all()) or (Input.is_key_pressed(KEY_F) and not its_keys)) and room8.desk.synth_can(player_pos):
			room8.desk.synth_begin()   # (a lightsynth on the great screen: its panel)
			return
		_look(-1 if _neon_all() else d, delta)
		prompt.text = room8.prompt
		prompt.modulate.a = 1.0
		return
	if play == Play.NONE and ipad_carry.busy():   # (the iPad in the hands: L3 / E puts it down - on its table if there,
		# else away; Y away (the inventory's next); R3 / Tab another view)
		if left_click or use: ipad_carry.put_down()
		elif right_click: ipad_carry.next_view()
		prompt.text = ipad_carry.prompt
		_about_in_hand(ipad_carry.about, d)
		prompt.modulate.a = 1.0
		return
	if play == Play.NONE and vita.busy():   # (the Vita in the hands: the pad is TxK's - Back its menu - but L3 / E away
		# (the inventory: TxK closed) and R3 / Tab a view; owner 2026-12-17)
		if left_click or use: inventory.put_away(vita)
		elif right_click: vita.next_view()
		prompt.text = vita.prompt
		prompt.modulate.a = 1.0
		return
	if play == Play.NONE and pocketpc.busy():   # (the Pocket PC in the hands: the pad its home screen's or its game's but
		# L3 / E (away) and R3 / Tab (a view); X in a game is its home - pocketpc.gd)
		if left_click or use: pocketpc.put_down()
		elif right_click: pocketpc.next_view()
		prompt.text = pocketpc.prompt
		_about_in_hand(pocketpc.about, d)
		prompt.modulate.a = 1.0
		return
	if play == Play.NONE and room6.busy():   # (the screen - Space Giraffe, Revolution: L3 / E back; R3 / Tab another view)
		if left_click or use: room6.put_down()
		elif right_click: room6.next_view()
		prompt.text = room6.prompt
		_about_in_hand(room6.about, d)
		prompt.modulate.a = 1.0
		return
	if play == Play.NONE and room5.busy():   # (Tempest 3000: L3 / E back to the sofa; R3 / Tab its views)
		if left_click or use: room5.put_down()
		elif right_click: room5.next_view()
		prompt.text = room5.prompt
		prompt.modulate.a = 1.0
		return
	if play == Play.NONE and room2.busy():   # (a face of the Panopticon is played: L3 / E pauses and steps back)
		if left_click or use: room2.put_down()
		prompt.text = room2.prompt
		prompt.modulate.a = 1.0
		return
	if play == Play.SCREEN:
		if right_click: _next_seat()
		if left_click or use:
			_set_play(Play.NONE)
			return
		showing = Time.get_ticks_msec() / 1000.0 < notice_until
		prompt.text = "{R3} Another seat\n{LEAVE} Close"
		prompt.modulate.a = 1.0 if showing else move_toward(prompt.modulate.a, 0.0 if light_level < 0.05 else 1.0, delta * 0.5)
		return
	if play == Play.LAWN:
		if right_click:
			lawn_view = 1 - lawn_view
			_begin_move(1.2)
			_say("From above" if lawn_view == 1 else "The rider's eyes", 2.0)
		if left_click or use:
			_set_play(Play.NONE)
			return
		_look(d, delta)
		showing = Time.get_ticks_msec() / 1000.0 < notice_until
		prompt.text = "{R3} " + ("The rider's eyes" if lawn_view == 1 else "From above") + "\n{LEAVE} Leave"
		prompt.modulate.a = 1.0 if showing else move_toward(prompt.modulate.a, 0.0, delta * 0.25)
		return
	prompt.modulate.a = 1.0
	# Walking: LB / RB move the yellow highlight along the handhelds carried, Y brings the highlighted one out (owner
	# 2026-12-18; inventory.gd select / take_out); the keyboard's I moves it, its Y takes it out
	var lb_now := _pressed("lb_walk", d >= 0 and Input.is_joy_button_pressed(d, JOY_BUTTON_LEFT_SHOULDER))
	var rb_now := _pressed("rb_walk", d >= 0 and Input.is_joy_button_pressed(d, JOY_BUTTON_RIGHT_SHOULDER))
	# (where a game is offered the handhelds are put by - owner 2026-12-22: Y there shows the game's text, about.gd)
	if lb_now and about_was == "" and inventory.select(-1): return
	if rb_now and about_was == "" and inventory.select(1): return
	var i_now := _pressed("i", Input.is_key_pressed(KEY_I))
	if i_now and about_was == "" and inventory.select(1): return
	var y_now := _pressed("y_walk", (d >= 0 and Input.is_joy_button_pressed(d, JOY_BUTTON_Y)) or Input.is_key_pressed(KEY_Y))
	if y_now and room8 != null and room8.fly_off(): return   # (the theatre: off the floor)
	if y_now and about_was != "" and about.open(about_was): return
	if y_now and about_was == "" and inventory.take_out(): return
	var a_now := _pressed("a", d >= 0 and Input.is_joy_button_pressed(d, JOY_BUTTON_A))
	var article := reader.aimed(camera.global_position, -camera.global_transform.basis.z)   # (an article looked at: A reads it)
	if (a_now or use) and article >= 0:
		reader.open(article)
		return
	var x_now := _pressed("x", (d >= 0 and Input.is_joy_button_pressed(d, JOY_BUTTON_X)) or Input.is_key_pressed(KEY_F))
	var sign := _closed_sign()   # (an out of order sign looked at: A its Steam page / the Game Files folder, X the second)
	if sign != null and (a_now or use or (x_now and sign.tiles.size() > 1)):
		sign.act(have, x_now and not (a_now or use))
		return
	if (a_now or use) and room2.use(player_pos, yaw, pitch): return   # (the Panopticon: its artwork, its faces)
	if left_click: room2.left_click()
	if (a_now or use) and room3.use(player_pos, yaw, pitch): return   # (the bedroom: the chair, the wardrobe, the desk)
	if left_click: room3.left_click()
	if left_click: room6.left_click()   # (up from Space Giraffe's sofa)
	if left_click or l3_click: room8.pad_back(l3_click, left_click)   # (the holodeck: a paused VR game left)
	if (a_now or use) and vita.use(player_pos, yaw, pitch): return   # (the handhelds' table: the Vita picked up,
	if (a_now or use) and pocketpc.use(player_pos, yaw, pitch): return   # ... the Pocket PC)
	if (a_now or use) and room4.use(player_pos, yaw, pitch): return   # (the Tempest Zone: the Jaguar)
	if (a_now or use) and room5.use(player_pos, yaw, pitch): return   # (the way down: Tempest 3000, Gridrunner++'s wall)
	if (a_now or use) and ipad_carry.use(player_pos, yaw, pitch): return   # (the iPad on its side table)
	if (a_now or use) and room6.use(player_pos, yaw, pitch): return   # (the screen: Space Giraffe, Revolution; the armchair)
	if (a_now or use) and room7.use(player_pos, yaw, pitch): return   # (Goat Up VR)
	if (a_now or use) and room8.use(player_pos, yaw, pitch): return   # (the holodeck's panel)
	var at_screen := _mark_screen()   # the screen whose mark the visitor is on
	var ground := player_pos.y < 3.0
	var on_lawn := ground and lawn.holds(player_pos, 0.3) and lawn_setup == 2
	# A on a mark: the game picked up if it is on (within 5 s of the pad being put down), else started - and picked
	# up when its first pictures come, if the visitor is still there
	if asked_screen != null and (asked_screen != at_screen or not asked_screen.asked):
		asked_screen = null
	if asked_screen != null and asked_screen.live:
		play_screen = asked_screen
		asked_screen.asked = false
		asked_screen = null
		_set_play(Play.SCREEN)
		return
	if at_screen != null and asked_screen == null and (a_now or use):
		if at_screen.live:
			play_screen = at_screen
			_set_play(Play.SCREEN)
			return
		at_screen.asked = true
		asked_screen = at_screen
	if x_now:   # (the Tempest Zone, the VLM-2 tunnel, the void: the lightsynths' panel)
		for h in _synth_hosts():
			if h != null and h.synth_can(player_pos):
				h.synth_begin()
				return
	if at_screen != null and x_now and at_screen.versions.size() > 1 and asked_screen == null:   # the next version
		at_screen.next_version()
		if at_screen == wall_screen: _wall_changed()
	if on_lawn and lawn_game_on and x_now:
		lawn_game_on = false
		_set_play(Play.LAWN)
		return
	if on_lawn and (a_now or use):
		_set_play(Play.LAWN)
		return
	prompt.text = ""
	if at_screen != null:   # (a screen's mark: its game, and its versions on X)
		var name := _nice_title(at_screen.title)   # (static: rooms call main._nice_title too)
		prompt.text = (name + " is starting...") if asked_screen != null else name + "\n{A} Play" + ("\n{X} Next version" if at_screen.versions.size() > 1 else "")
	elif on_lawn: prompt.text = "Hover Bovver\n{A} Carry on mowing\n{X} A fresh lawn" if lawn_game_on else "Hover Bovver\n{A} Mow the lawn"
	if lawn.holds(player_pos, 0.3) and lawn_setup != 2: prompt.text = "The lawn is being laid..."
	if article >= 0 and asked_screen == null: prompt.text = "{A} Read"
	if sign != null: prompt.text = sign.prompt_text()
	if prompt.text == "" and vr != null: prompt.text = vr.offer_row(d, delta)   # (Continue: no way in to offer it)
	if prompt.text == "" and room2.prompt != "": prompt.text = room2.prompt
	if prompt.text == "" and room3.prompt != "": prompt.text = room3.prompt
	if prompt.text == "" and vita.prompt != "": prompt.text = vita.prompt
	if prompt.text == "" and pocketpc.prompt != "": prompt.text = pocketpc.prompt
	if prompt.text == "" and room4.prompt != "": prompt.text = room4.prompt
	if prompt.text == "" and room5.prompt != "": prompt.text = room5.prompt
	if prompt.text == "" and ipad_carry.prompt != "": prompt.text = ipad_carry.prompt
	if prompt.text == "" and room6.prompt != "": prompt.text = room6.prompt
	if prompt.text == "" and room7.prompt != "": prompt.text = room7.prompt
	if prompt.text == "" and room8.prompt != "": prompt.text = room8.prompt
	about_here = _about_tile(at_screen, on_lawn)
	if about_here != "": prompt.text = _with_row(prompt.text, "{Y} About it")
	inventory.put_by = about_here != ""
	var move := Vector2.ZERO
	if d >= 0:
		move = stick(Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), Input.get_joy_axis(d, JOY_AXIS_LEFT_Y)))
	_look(d, delta)
	if Input.is_key_pressed(KEY_W): move.y -= 1
	if Input.is_key_pressed(KEY_S): move.y += 1
	if Input.is_key_pressed(KEY_A): move.x -= 1
	if Input.is_key_pressed(KEY_D): move.x += 1
	if move.length() > 1.0: move = move.normalized()
	var speed := 9.0 if Input.is_key_pressed(KEY_SHIFT) or (d >= 0 and Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT) > 0.5) else 4.5
	if room5 != null and room5.near_walls: speed *= room5.WALK_K   # (the VLM2 tunnel: slower - room5.gd)
	if vr != null:
		speed *= VrTrial.WALK_K * [0.65, 1.0, 1.5][menu.vr_pace]
		vr.walking(speed * move.length(), delta)
	var step := Vector3(move.x, 0, move.y).rotated(Vector3.UP, yaw) * speed * delta
	step = step.limit_length(speed * 0.1)   # (a stutter is not a leap)
	var parts := maxi(1, ceili(step.length() / STEP_MAX))
	for n in parts: player_pos = step_to(player_pos, step / parts)


const STEP_MAX := 0.15   # (m: a long step is walked in parts, so none goes over a wall)
# One step of the walk from `p`: where it ends (walk_check.gd tries it all over the floor).
func step_to(p: Vector3, step: Vector3) -> Vector3:
	var stood := p
	p += step
	if room7 != null: p = room7.keep_on_ramp(p)   # (along its rails, not caught on them)
	# (the museum's places: a step that leaves them slides along the wall, or is not taken)
	if not _allowed(p):
		var from := p - step
		if _allowed(Vector3(p.x, p.y, from.z)): p.z = from.z
		elif _allowed(Vector3(from.x, p.y, p.z)): p.x = from.x
		else: p = from
	p.y = _floor_at(p)
	for c in columns if p.y < 3.0 else []:   # (round things: pushed out of them - the ground floor's: not up on the plain)
		var off := Vector2(p.x - c.x, p.z - c.z)
		var min_d: float = c.y + 0.4
		if off.length() < min_d and off.length() > 0.001:
			off = off.normalized() * min_d
			p.x = c.x + off.x
			p.z = c.z + off.y
			if not _allowed(p): return stood   # (not pushed through a wall)
	return p


# The floor under `p`.
func _floor_at(p: Vector3) -> float:
	var high: float = room7.floor_y(p)   # (the Tower: its floor, its ramp; then room8.gd's level off the ramp's top)
	if is_nan(high): high = room8.floor_y(p)
	if not is_nan(high): return high
	return room5.floor_y(p) if room5.on_stairs(p) else room4.floor_y(p)   # (the Tempest Zone's stairs and plain; the stairs down)


var _audit_was := {}
var _slow_said := 0


# THE MUSEUM'S RATE (owner 2026-12-21, the Steam Deck: Tempest 2000 slow, its sound broken up, with the Deck held to
# 60): the games were told the screen's refresh - 90 on the Deck - while the museum ticked them 60 times a second
# (gamescope's limit, which Godot never sees). T2K planned 90 pictures a second, fell behind, and gave up game time
# every 100 ms late. Now: the standard rate nearest what the museum really does (no faster than the screen), held for
# 2 s before it changes. --x=hzlog prints each change.
var museum_hz := 60.0
var _hz_next := 0.0
var _hz_votes := 0
# A DOORWAY'S OWN VIEW (room6 - room8: a second camera's picture, the window's size) on a phone: its 3D no finer than the visitor's own
# (50 %: museum_menu.gd) - full size it cost the holodeck twice what the holodeck did.
func door_view(vp: SubViewport) -> void:
	if not on_phone: return
	vp.scaling_3d_scale = minf(vp.scaling_3d_scale, 0.5)
	_door_views.append([vp, 0.0])


# ... and shut a while, it gives its pictures back (2026-12-31: ~35 MB each, five of them; its room sets the size again when it draws).
const DOOR_KEEP := 5.0
var _door_views := []                # [the view, how long it has not drawn]
func _door_views_rest(delta: float) -> void:
	for d in _door_views:
		var vp: SubViewport = d[0]
		if vp.render_target_update_mode != SubViewport.UPDATE_DISABLED: d[1] = 0.0
		elif d[1] < DOOR_KEEP:
			d[1] += delta
			if d[1] >= DOOR_KEEP: vp.size = Vector2i(2, 2)


var _screen_hz := 0.0
# The rate to hold: the screen's, or the frame limit's if that is lower.
func _rate_wanted() -> float:
	if tries.has("autotest") and frame_count > 1500 and frame_count < 2400: return 240.0   # (tests: too much asked, then not)
	if vr != null and vr.on: return vr.hz()
	if _screen_hz <= 0.0 or frame_count % 60 == 0: _screen_hz = DisplayServer.screen_get_refresh_rate()   # (the system asked: not every frame)
	var hz := _screen_hz
	if hz < 1.0: hz = 60.0
	if menu != null and menu.deck_held(): hz = minf(hz, float(MuseumMenu.DECK_FPS))
	return minf(hz, float(Engine.max_fps)) if Engine.max_fps > 0 else hz


func _museum_rate() -> void:
	if frame_count % 30 != 0 or frame_count < 120: return   # (not while it starts: its first frames are slow)
	# (THE DECK IS HELD TO 60 - museum_menu.gd: gamescope mostly holds it already, and two limiters on one rate beat
	# against each other - so ours comes on only when the museum is seen to run faster)
	if menu != null and menu.deck_held() and Engine.max_fps == 0 and (not hands_off or tries.has("deckcap")) and Engine.get_frames_per_second() > 63.0:
		Engine.max_fps = MuseumMenu.DECK_FPS
		print("the Deck: held to %d (it ran at %.0f)" % [Engine.max_fps, Engine.get_frames_per_second()])
	var screen := DisplayServer.screen_get_refresh_rate()
	if screen < 1.0: screen = 60.0
	if vr != null and vr.on: screen = vr.hz()
	if Engine.max_fps > 0: screen = minf(screen, float(Engine.max_fps))
	elif menu != null and menu.deck_held() and not hands_off: screen = minf(screen, float(MuseumMenu.DECK_FPS))
	var fps := Engine.get_frames_per_second()
	var best := 60.0 if screen >= 59.0 else screen
	for r in [30.0, 60.0, 72.0, 75.0, 90.0, 100.0, 120.0, 144.0, 165.0, 240.0]:
		if r <= screen + 1.0 and absf(r - fps) < absf(best - fps): best = r
	if best == museum_hz:
		_hz_votes = 0
		return
	if best != _hz_next: _hz_votes = 0
	_hz_next = best
	_hz_votes += 1
	if _hz_votes >= 8 or frame_count <= 240:
		print("the museum's rate: %.0f a second (screen %.0f Hz, %.0f fps)" % [best, DisplayServer.screen_get_refresh_rate(), fps])
		museum_hz = best
		_hz_votes = 0


func _process(delta: float) -> void:
	var perf_t0 := Time.get_ticks_usec()
	_museum_rate()
	if on_phone: _door_views_rest(delta)
	_touch_step(delta)
	if first_start != null:   # (the whole size kept until it has decided)
		if zone == Zone.HALL and not lab.active() and frame_count > 120 and not menu.is_open and not controls_card.is_open and not guide.is_open and first_start.step(get_viewport(), hall_wake >= 1.0, _rate_wanted()): first_start = null
	elif frame_count > 600: auto_res.step(get_viewport(), _rate_wanted())   # (not while the museum starts: its late frames are loading)
	if not RenderingServer.frame_pre_draw.is_connected(_pf_pre_draw):
		RenderingServer.frame_pre_draw.connect(_pf_pre_draw)
		RenderingServer.frame_post_draw.connect(_pf_post_draw)
		var FrameEnd: GDScript = load("res://frame_end.gd")
		_pf_last = FrameEnd.new()
		_pf_last.process_thread_group = Node.PROCESS_THREAD_GROUP_MAIN_THREAD
		_pf_last.process_thread_group_order = 2   # (after the films' threads: _film_thread)
		add_child(_pf_last)
		for pr in [FrameEnd.FILMS - 1, (FrameEnd.FILMS + FrameEnd.CRTS) / 2, FrameEnd.CRTS + 1]:
			var m: Node = FrameEnd.new(pr)
			add_child(m)
			_pf_marks.append(m)
	if _pf_end > 0 and _pf_pre > _pf_end and _pf_post > _pf_pre:
		var last: int = clampi(_pf_last.at, _pf_end, _pf_pre)
		var m0: int = clampi(_pf_marks[0].at, _pf_end, last)
		var m1: int = clampi(_pf_marks[1].at, m0, last)
		var m2: int = clampi(_pf_marks[2].at, m1, last)
		_pf_split = [(last - _pf_end) / 1000.0, (_pf_pre - last) / 1000.0, (_pf_post - _pf_pre) / 1000.0, (perf_t0 - _pf_post) / 1000.0,
			(m1 - m0 + last - m2) / 1000.0, (m2 - m1) / 1000.0]   # (the films: here on the main thread, or their threads after the rest)
	if tries.has("filmtimes") and frame_count > 900: film_ms.append(_pf_split[4])
	_mp_on = tries.has("mainprof")
	if _mp_on:
		if tries.has("filmsoff") and frame_count % 30 == 0:   # (tests: what the films cost - every film stopped; not by
			# .paused: the Zone sets that every frame, so a test's pause never held - 2026-12-21)
			for v in find_children("*", "VideoStreamPlayer", true, false): v.process_mode = Node.PROCESS_MODE_DISABLED
		if not RenderingServer.frame_pre_draw.is_connected(_mp_draw):   # (Godot's own part split: to its drawing, the drawing, after it)
			RenderingServer.frame_pre_draw.connect(_mp_draw.bind("(godot: to the drawing)"))
			RenderingServer.frame_post_draw.connect(_mp_draw.bind("(godot: the drawing)"))
		var now := Time.get_ticks_usec()
		if _mp_t > 0:   # (from the end of the last _process to now: Godot's own work - the drawing, the rest)
			var e: Array = _mp.get("(godot: after the drawing)", [0, 0])
			_mp["(godot: after the drawing)"] = [e[0] + now - _mp_t, maxi(e[1], now - _mp_t)]
		_mp_t = now
		var bin := "frames <7.5 ms" if delta < 0.0075 else ("frames 7.5-9" if delta < 0.009 else ("frames 9-12" if delta < 0.012 else ("frames 12-15.5" if delta < 0.0155 else ("frames 15.5-18" if delta < 0.018 else "frames >18"))))
		_mp_hist[bin] = _mp_hist.get(bin, 0) + 1
		if frame_count % 240 == 0 and frame_count > 0:
			_mp_print()
			print("mainprof: %s" % str(_mp_hist))
			_mp_hist.clear()
	if quit_after > 0 and frame_count > 600: frame_ms.append(delta * 1000.0)   # (tests: the frames' times)
	# THE SLOW FRAMES (2026-12-21, the Deck: worst frames of 112-133 ms in the Zone and the tunnel - games starting
	# then, 130-230 ms each, off this thread?): each frame over 50 ms in museum.log, timed as exhibit.gd's starts
	if delta > 0.05 and frame_count > 120 and Time.get_ticks_msec() - _slow_said > 250:
		_slow_said = Time.get_ticks_msec()
		print("slow frame: %.0f ms, ended at %.2f s, %s at %.1f, %.1f, %.1f" % [delta * 1000.0, _slow_said / 1000.0, Zone.keys()[zone], player_pos.x, player_pos.y, player_pos.z])
	if quit_after > 0 and delta > 0.04 and frame_count > 5: slow_frames.append("%d:%.0fms@%.0f,%.1f" % [frame_count, delta * 1000.0, player_pos.x, player_pos.y])
	# (tests: route2 - from frame 300 walked at 3 m/s from the hall, through the Sheep corridor and round the bend into
	# the second room, across it and back to its door; every frame over 9.5 ms printed with where it was, and how many)
	if tries.has("route2"):
		if frame_count == 60:
			player_pos = Vector3(VAULT_X, 0, -HALL_L / 2 + 12.0)
			yaw = 0.0
		if frame_count == 300:
			var ze := -HALL_L / 2 - VAULT_L
			var bc := Vector2(VAULT_X - VAULT_R * 2.0, ze)
			_route2 = [Vector3(VAULT_X, 0, -HALL_L / 2 + 1.0), Vector3(VAULT_X, 0, ze)]
			for k in range(1, 7):   # (round the bend's middle line, radius 12)
				var a := k / 6.0 * PI / 2.0
				_route2.append(Vector3(bc.x + VAULT_R * 2.0 * cos(a), 0, bc.y - VAULT_R * 2.0 * sin(a)))
			_route2.append_array([Vector3(room2.middle.x + 6.0, 0, room2.middle.z), Vector3(room2.middle.x + 4.0, 0, room2.middle.z + 9.0),
				Vector3(room2.middle.x - 8.0, 0, room2.middle.z + 9.0), Vector3(room2.middle.x - 8.0, 0, room2.middle.z - 9.0),
				Vector3(room2.east - 3.0, 0, room2.mid_z)])
		if frame_count > 300 and not _route2.is_empty():
			var to: Vector3 = _route2[0]
			var d := Vector3(to.x - player_pos.x, 0, to.z - player_pos.z)
			if d.length() < 0.25:
				_route2.pop_front()
				print("route2: reached %s at frame %d" % [str(to), frame_count])
				if _route2.is_empty(): print("route2: done at frame %d, %d frames over 9.5 ms of %d" % [frame_count, _route2_slow, frame_count - 300])
			else:
				yaw = lerp_angle(yaw, atan2(-d.x, -d.z), 0.12)
				var step: Vector3 = player_pos + d.normalized() * 3.0 * minf(delta, 0.05)
				player_pos = Vector3(step.x, player_pos.y, step.z)
			if delta > 0.0095:
				_route2_slow += 1
				if _route2_slow < 3000: print("route2: frame %d %.1f ms at %.1f %.1f (%s, leg %d)" % [frame_count, delta * 1000.0, player_pos.x, player_pos.z, Zone.keys()[zone], 14 - _route2.size()])
	if tries.has("throughdoor") and frame_count == 40: player_pos = Vector3(room4.x1 - 1.5, 0, room4.ez)   # (tests: in the bedroom by its other door; climb walks through it)
	if tries.has("tomama") and frame_count >= 200 and frame_count < 900:   # (tests: the second room's middle south to Mama Llama's wall, the part logged)
		if frame_count == 200: player_pos = Vector3(room2.east - room2.SIZE * 0.3, 0, room2.mid_z)
		player_pos.z = minf(player_pos.z + 0.03, room2.mid_z + room2.SIZE / 2.0 - 1.0)
		if frame_count % 100 == 0: print("tomama: z %.1f  zone %s  lights on %d" % [player_pos.z, Zone.keys()[zone], find_children("*", "Light3D", true, false).filter(func(l: Light3D) -> bool: return l.is_visible_in_tree()).size()])
	if tries.has("zonemap") and frame_count == 5:
		print("room2: east %.1f mid_z %.1f bend c %s r_out %.1f   room3: x %.1f..%.1f z %.1f..%.1f   room4: x1 %.1f ez %.1f sx1 %.1f" % [room2.east, room2.mid_z, room2.c, room2.r_out, room3.x0, room3.x1, room3.z0, room3.z1, room4.x1, room4.ez, room4.sx1])
		for s in room2.find_children("*", "", true, false):
			if s.has_method("setup") and "game" in s: print("screen %s at %s" % [s.game, (s as Node3D).global_position])
		print(_zone_map(minf(room3.x0, room2.east - room2.SIZE) - 2.0, room6.cx + 6.0, room2.mid_z - room2.SIZE / 2.0 - 2.0, HALL_L / 2.0 + 2.0))
		print(_zone_map(room6.door_x - 4.0, room7.drum.x + room7.DRUM_R + 3.0, room8.z1 - 4.0, room6.s1 + 4.0, 0.5))   # (the void, the far shore and the Tower: their ground floor)
		for l in find_children("*", "Light3D", true, false):   # each light: the part it is kept with, and where it is
			if l is DirectionalLight3D: continue
			var at: Vector3 = (l as Node3D).global_position
			print("light %s %s at %.1f %.1f %.1f: part %s, its floor's part %s, energy %.2f" % [l.get_class(), l.name, at.x, at.y, at.z, Zone.keys()[_light_part(l)], Zone.keys()[_zone_of(Vector3(at.x, room4.TOP if (l as Node).get_parent() == room4 or room4.is_ancestor_of(l) else 0.0, at.z))], l.light_energy])
	for x in tries:   # (tests: --x=maxfps60 - the museum held to that many frames a second, as a slower machine; hz90 - it says
		# its screen is 90 Hz, the Steam Deck's)
		if (x as String).begins_with("maxfps") and frame_count == 20: Engine.max_fps = int((x as String).substr(6))
		# (jitterN: each frame up to N ms late at random - the Steam Deck's uneven frames, as a test)
		if (x as String).begins_with("jitter") and frame_count > 20: OS.delay_usec(randi() % (int((x as String).substr(6)) * 1000 + 1))
	if tries.has("hallaudit") and frame_count >= 300 and frame_count % 240 == 60: _audit()
	if tries.has("hallaudit") and frame_count >= 300 and frame_count % 240 in [61, 62]:   # (what moved between frames:
		# the lamps' shadows are redrawn whenever a thing in their reach moves)
		var now := {}
		for n in find_children("*", "VisualInstance3D", true, false):
			var v := n as VisualInstance3D
			if v.is_visible_in_tree(): now[v] = v.global_transform
		if frame_count % 240 == 62:
			var moved := PackedStringArray()
			for v in now:
				if _audit_was.has(v) and not _audit_was[v].is_equal_approx(now[v]): moved.append(str(v.get_path()).replace("/root/Main/", "") + (" (lamp)" if v is Light3D else ""))
			print("hallaudit: %d of %d moved in a frame: %s" % [moved.size(), now.size(), str(moved.slice(0, 25))])
		_audit_was = now
	if tries.has("vpsmall") and frame_count >= 600:   # (tests: every 3D SubViewport 2 x 2 from frame 600 - what their buffers hold)
		for v in find_children("*", "SubViewport", true, false):
			if (v as SubViewport).get_camera_3d() != null: (v as SubViewport).size = Vector2i(2, 2)
	if tries.has("texsteps") and frame_count == 600:   # (tests: every SubViewport - its size, whether it draws 3D, how it updates)
		var n := 0
		for v in find_children("*", "SubViewport", true, false):
			var sv := v as SubViewport
			var cam := sv.get_camera_3d()
			n += 1
			print("texsteps: viewport %s %dx%d %s update %d, in %s" % [sv.name, sv.size.x, sv.size.y, "3D" if cam != null else "2D", sv.render_target_update_mode, str(sv.get_parent().get_path()).substr(0, 80)])
		print("texsteps: %d viewports; textures %.0f MB" % [n, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])
		_tex_inventory()
	if tries.has("fpslog") and frame_count % 240 == 0: print("fpslog: frame %d  %.0f fps  zone %s" % [frame_count, Engine.get_frames_per_second(), Zone.keys()[zone]])   # (tests)
	if tries.has("pingpong") and frame_count >= 200 and frame_count % 240 == 0:   # (tests: in and out of the Tempest Zone every 2 s, the frame rate logged)
		warp_to(warp_places()[9 if (frame_count / 240) % 2 == 0 else 10])
		print("pingpong: frame %d  %.0f fps  zone %s" % [frame_count, Engine.get_frames_per_second(), Zone.keys()[zone]])
	var wd_at := -1   # (walkdown@F: the walk from frame F - after the rooms out of reach have stopped: ROOMS ONLY WHERE NEEDED)
	for x in tries:
		if x == "walkdown": wd_at = 200
		elif (x as String).begins_with("walkdown@"): wd_at = int((x as String).get_slice("@", 1))
	if wd_at >= 0 and frame_count >= wd_at and room5 != null:   # (tests: the tunnel's last metres out onto the landing and down the catwalk; who's awake)
		if frame_count == wd_at: player_pos = Vector3(room5.tx1 - 6.0, 0, room5.ez)
		if delta > 0.025: print("walkdown: slow frame %d, %.0f ms, at %.1f,%.1f zone %s; pipelines made - draw %d, mesh %d, surface %d, specialization %d" % [frame_count, delta * 1000.0, player_pos.x, player_pos.z, Zone.keys()[zone],
			Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH),
			Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION)])
		if player_pos.x < room6.cx - 0.05: player_pos = Vector3(minf(player_pos.x + 0.05, room6.cx), 0, room5.ez + (room5.snake(player_pos.x) if player_pos.x < room5.tx1 else 0.0))
		elif player_pos.z < room6.c0 + 6.0: player_pos.z += 0.05
		if frame_count % 30 == 0:
			var awake := []
			if not room5.vlm2.asleep: awake.append("VLM2")
			if not room6.neon.asleep: awake.append("Neon")
			if not room6.sg.asleep: awake.append("SG")
			print("walkdown: frame %d at %.1f,%.1f zone %d awake %s; memory %.0f MB, the GPU's textures %.0f MB, buffers %.0f MB" % [frame_count, player_pos.x, player_pos.z, zone, awake, OS.get_static_memory_usage() / 1048576.0,
				Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0])
	if tries.has("walkcheck") and frame_count == 60:   # (tests: walk_check.gd)
		for l in preload("walk_check.gd").run(self): print("walkcheck: " + l)
	if tries.has("walkacross") and frame_count == 60: preload("walk_check.gd").across(self)
	if tries.has("reclimb") and frame_count == 1000: player_pos = warp_places()[7][1]   # (tests: back to the stairs' foot, and up again)
	if tries.has("climb") and frame_count >= 300 and room4 != null and player_pos.x < room4.sx1 + 30.0:   # (tests: up the stairs, on to the plain, at a walk)
		player_pos.x += 1.5 * delta
		player_pos.y = room4.floor_y(player_pos)
		yaw = -PI / 2.0
	if tries.has("walkback") and frame_count >= 300 and room4 != null and player_pos.x > room4.sx0 - 1.0:   # (tests: --x=warp8,walkback - from the plain back down the stairs, by the walk's own rules)
		var to := player_pos + Vector3(-3.0 * delta, 0, 0)
		if _allowed(to): player_pos = to
		player_pos.y = room4.floor_y(player_pos)
		yaw = PI / 2.0
		if frame_count % 60 == 0: print("walkback: frame %d at x %.2f y %.2f" % [frame_count, player_pos.x, player_pos.y])
	if auto_lawn and play == Play.NONE and lawn_setup == 2 and frame_count > 30:
		player_pos = LAWN_AT
		_set_play(Play.LAWN)
	var vp := get_viewport().get_viewport_rid()
	if frame_count == 600: since_600 = Time.get_ticks_usec()
	gpu_ms = lerpf(gpu_ms, RenderingServer.viewport_get_measured_render_time_gpu(vp), 0.02)
	cpu_ms = lerpf(cpu_ms, RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu(), 0.02)
	guide.tick(delta)
	if lab.active():
		_way_in(delta)
		_hall_lights(delta)
		_zone_update(delta)
		_zone_fades(delta)
		_lamps_keep()
		_exchange(delta)
		_way_in_view()
		return
	if come_back != null: come_back.tick(delta)
	if frame_count == 30 and tries.has("nowalllamps"):   # (tests: what the wall's lamps / the screens' lamps cost)
		for l in glow_lamps: l.visible = false
	if frame_count == 30 and tries.has("nohalllamps"):
		for l in hall_lamps: l.visible = false
		print("lights: %d gallery spots" % hall_lamps.size())
	if frame_count == 30 and tries.has("noaccentspots"):
		for l in accent_lamps: l.visible = false
		print("lights: %d accent spots" % accent_lamps.size())
	if frame_count == 30 and tries.has("nowashes"):
		var n := 0
		for l in get_children():
			if l is OmniLight3D and not glow_lamps.has(l):
				l.visible = false
				n += 1
		print("lights: %d washes" % n)
	if frame_count == 30 and tries.has("noscreenlamps"):
		for sc in screens:
			for l in sc.find_children("*", "Light3D", true, false): l.visible = false
	if frame_count == 600 and tries.has("lightcount"):
		var by := {}
		for l in find_children("*", "Light3D", true, false):
			var k := "%s %s %s" % [Zone.keys()[_light_part(l)], "dark" if l.light_energy < 0.02 else "lit", "shown" if l.is_visible_in_tree() else "hidden"]
			by[k] = by.get(k, 0) + 1
		print("lights: " + str(by))
	if frame_count == 30 and (tries.has("noshadow") or tries.has("nolamps")):   # (tests: what the lights cost)
		var n := [0, 0]
		for l in find_children("*", "Light3D", true, false):
			if l.shadow_enabled: n[1] += 1
			n[0] += 1
			if tries.has("noshadow"): l.shadow_enabled = false
			if tries.has("nolamps"): l.visible = false
		print("lights: %d, %d with shadows" % n)
	for x in tries:   # (tests: --x=menu the museum's menu open, menuN on its Nth page; warpN to the menu's Nth place)
		if x.begins_with("effects") and frame_count == 30: set_effects(int(x.substr(7)))
		if x.begins_with("fsr") and frame_count == 32:   # (tests: --x=fsr2_67 - FSR 1 / 2 at a 3D resolution, %)
			var g := gfx.duplicate()
			g.upscale = int(x.substr(3, 1))
			g.scale = int(x.get_slice("_", 1)) if x.contains("_") else 100
			apply_graphics(g)
		if x.begins_with("stop") and frame_count == 300:   # (tests: --x=stopCPUParticles3D - Godot's nodes of a kind not processed)
			for nd in find_children("*", x.substr(4), true, false): nd.process_mode = Node.PROCESS_MODE_DISABLED
		if x == "proclist" and frame_count == 600:   # (tests: the nodes Godot processes each frame, by kind - "other nodes")
			var kinds := {}
			for nd in find_children("*", "", true, false):
				if nd.is_processing() or nd.is_processing_internal() or nd.is_physics_processing() or nd.is_physics_processing_internal():
					var sc: Script = nd.get_script()
					var kind: String = nd.get_class() + (" " + sc.resource_path.get_file() if sc != null else "")
					kind += " [%s%s%s%s]" % ["p" if nd.is_processing() else "", "i" if nd.is_processing_internal() else "", "P" if nd.is_physics_processing() else "", "I" if nd.is_physics_processing_internal() else ""]
					kinds[kind] = int(kinds.get(kind, 0)) + 1
			var ks := kinds.keys()
			ks.sort_custom(func(p1, p2): return kinds[p1] > kinds[p2])
			for kk in ks: print("proclist: %5d %s" % [kinds[kk], kk])
		if x.begins_with("warp") and frame_count == (int(x.get_slice("@", 1)) if x.contains("@") else 30):   # (warpN@F: at frame F)
			var place: Array = warp_places()[int(x.substr(4).get_slice("@", 0))]
			warp_to(place)
			print("warp: %s - %s, may walk there: %s" % [place[0], Zone.keys()[zone], str(_allowed(player_pos))])
		if (x == "guidecheck" or x == "smokewalk") and frame_count == 100: load("res://guide_check.gd").new().run(self)
		if x == "smokewalk" and frame_count == 101 and come_back != null: come_back.check()
		if x == "guidebake" and frame_count == 60: load("res://guide_bake.gd").new().bake(self)   # (the guide book's floor plans)
		if x.begins_with("guide_") and frame_count == 200: guide.open(int(x.substr(6)))
		if x.begins_with("pitch") and frame_count >= 40:   # (tests: --x=pitchN - after a warp, the eyes N degrees up)
			pitch = deg_to_rad(float(x.substr(5)))
		if x.begins_with("view_") and frame_count == 30:   # (tests: --x=view_X_Y_Z_YAW_PITCH - anywhere, degrees)
			var v := x.split("_")
			warp_to(["view", Vector3(float(v[1]), float(v[2]), float(v[3])), deg_to_rad(float(v[4])), deg_to_rad(float(v[5]))])
			print("warp: view at %s - %s" % [str(player_pos), Zone.keys()[zone]])
		if x == "printprompt" and frame_count % 60 == 0: print("prompt at %d: '%s'" % [frame_count, prompt.text.replace("\n", " | ")])   # (tests)
		if x.begins_with("atclosed") and frame_count == 90 and closed.size() > 0:   # (tests: --x=atclosedN / atclosed_NAME - 2.2 m before out of order sign N / NAME, facing it)
			var o: Node3D = closed[clampi(int(x.substr(8)), 0, closed.size() - 1)]
			for c in closed:
				if x == "atclosed_" + str(c.sign_name): o = c
			var at: Vector3 = o.face + o.face_dir * 2.2
			warp_to(["The out of order sign: " + str(o.sign_name), Vector3(at.x, o.face.y - 1.2, at.z), atan2(o.face_dir.x, o.face_dir.z), -0.12])
			print("warp: before the out of order sign %s (%d of %d) at %s" % [o.sign_name, closed.find(o), closed.size(), str(o.face)])
		if x.begins_with("atscreen") and frame_count == 30:   # (tests: --x=atscreenN[_V] - on screens[N]'s mark, facing it[, its version V])
			var nv := x.substr(8).split("_")
			var sc: Screen = screens[clampi(int(nv[0]), 0, screens.size() - 1)]
			var back := (sc.spot() - Vector3(sc.global_position.x, 0, sc.global_position.z)).normalized() * (2.5 if tries.has("markview") else 0.0)   # (tests: a few steps back, the mark in view)
			warp_to(["screen", sc.spot() + back, _yaw_to(sc.spot(), sc.global_position), 0.0])
			if nv.size() > 1:
				for k in int(nv[1]): sc.next_version()
				if sc == wall_screen: _wall_changed()
			print("warp: on the mark of %s (%s) at %s, the screen at %s" % [sc.title, sc.game_id, str(sc.spot()), str(sc.global_position)])
		if x.begins_with("read") and frame_count == 60:   # (tests: --x=readN[_X_Y_Z] - article N read[, the eye at X Y Z in its space])
			var rv := x.substr(4).split("_")
			reader.open(clampi(int(rv[0]), 0, reader.items.size() - 1))
			if rv.size() >= 4: reader.test_at(Vector3(float(rv[1]), float(rv[2]), float(rv[3])))
			print("read: article %d of %d, its size %s, the eye at %s (full: %.2f m out)" % [reader.cur, reader.items.size(), str(reader.items[reader.cur].size), str(reader.off), reader.far])
		if x.begins_with("pitch_") and frame_count == 45: pitch = deg_to_rad(float(x.substr(6)))   # (tests: --x=warpN,pitch_DEG - look up / down from a warp)
		if x.begins_with("menu") and frame_count == 60:
			menu.open()
			if x.contains("_"): menu._go(x.get_slice("_", 1))   # (tests: --x=menu_graphics - a page of it)
			elif x.length() > 4: menu._do(int(x.substr(4)))
		if x.begins_with("stand") and frame_count == 90 and not Engine.has_meta("museum_was_away"):
			Engine.set_meta("museum_was_away", true)
			go_stand(MuseumMenu.STANDS[int(x.substr(5))][1])
	if tries.has("probetest") and frame_count == 100: Screen.LightProbe.selftest(self)   # (tests: light_probe.gd)
	if tries.has("walldump") and frame_count % 150 == 0 and wall.pic_w > 0:   # (tests: the wall game's own picture, to measure its crop)
		wall.picture_image.save_png(userdata.path_join("walldump_%s_%05d.png" % [wall_screen.game_id, frame_count]))
	if tries.has("lookdump") and frame_count % 300 == 0:   # (tests: each live screen's finished picture - crt_look.gd, or the game's own)
		for sc in screens:
			var e: Exhibit = sc.exhibit
			if not e.asleep and e.pic_w > 0 and e.picture != null:
				var im: Image = e.picture.get_image()
				if im != null: im.save_png(userdata.path_join("look_%s_%05d.png" % [e.game_id, frame_count]))
				if e.crt != null and frame_count == 1200:   # (and the look's passes, their numbers)
					for pair in [["mix", e.crt._mix], ["l0", e.crt._levels[0]], ["l1", e.crt._levels[1]], ["l5", e.crt._levels[5]], ["cur", e.crt._cur]]:
						var pi: Image = (pair[1] as SubViewport).get_texture().get_image()
						var mx := 0.0
						var sum := 0.0
						for y in range(0, pi.get_height(), maxi(1, pi.get_height() / 40)):
							for x in range(0, pi.get_width(), maxi(1, pi.get_width() / 40)):
								var c := pi.get_pixel(x, y)
								sum += c.r + c.g + c.b
								mx = maxf(mx, maxf(c.r, maxf(c.g, c.b)))
						print("lookpass %s %dx%d mean %.4f max %.3f corner %s mid %s" % [pair[0], pi.get_width(), pi.get_height(), sum / (41.0 * 41.0 * 3.0), mx, pi.get_pixel(2, pi.get_height() - 3), pi.get_pixel(pi.get_width() / 2, pi.get_height() / 2)])
					print("lookpass look ", e.crt.look.slice(16, 44))
	if tries.has("nextver") and frame_count in [200, 500]:   # (tests: X on the mark the visitor stands on)
		for s in screens:
			var sp: Vector3 = s.spot()
			if Vector2(player_pos.x - sp.x, player_pos.z - sp.z).length() < 1.5:
				s.next_version()
				if s == wall_screen: _wall_changed()
	if tries.has("facing") and frame_count == 250:   # (tests: the screen A would start - a corner's mark: the one faced)
		var fs := _mark_screen()
		print("facing: %s" % (fs.game_id if fs != null else "none"))
	if boards != null: boards.tests(frame_count)
	if tries.has("aim") and frame_count == 250:   # (tests: the article the eyes are on - A would read it)
		print("aim: article %d" % reader.aimed(camera.global_position, -camera.global_transform.basis.z))
	if tries.has("ask") and frame_count == 300:   # (tests: A on the mark the visitor stands on)
		for s in screens:
			var sp: Vector3 = s.spot()
			if Vector2(player_pos.x - sp.x, player_pos.z - sp.z).length() < 1.5: s.asked = true
	if tries.has("putdown") and frame_count == 600 and play == Play.SCREEN:   # (tests: the pad put down - the game closes in 5 s)
		play_screen.always_live = false
		_set_play(Play.NONE)
	_mp_at("tests")
	if vr != null:
		var vd := joypads()
		vr.before_walk(vd[0] if vd.size() > 0 and not hands_off else -1)
		if vr.walk_on_now() and _allowed(player_pos + Vector3(-sin(yaw), 0, -cos(yaw)) * 2.5 * delta):
			player_pos += Vector3(-sin(yaw), 0, -cos(yaw)) * 2.5 * delta
			vr.walking(2.5, delta)
	var ld := joypads()
	_leave_step(ld[0] if ld.size() > 0 and not hands_off else -1, delta)
	_walk(delta)
	if Ui.leave_k > 0.0: prompt.modulate.a = 1.0
	_join_prompt()
	_mp_at("walk")
	_zone_update(delta)
	_zone_fades(delta)
	_mp_at("zones")
	_lamps_keep()
	_mp_at("lamps keep")
	_exchange(delta)
	if play == Play.LAWN and lawn.scene_lawn != lawn_scene_was and lawn.have_state:
		lawn_scene_was = lawn.scene_lawn
		_begin_move(1.6)   # (to the house and back)
	_place_camera(delta)
	if vr != null: vr.place(delta)
	if room8 != null: room8.after_camera(delta)   # (its portals: by where the eye is NOW)
	# the lawn's gauges: the game's rows 21-24 out of its picture - retro8 shows the 320 x 200 screen alone (its fill
	# setting's default), as wide or as tall as the picture allows
	if lawn_game.pic_w > 0:
		var pw := float(lawn_game.pic_w)
		var ph := float(lawn_game.pic_h)
		var aspect := 384.0 * 0.936 / 272.0 * (320.0 / 384.0) / (200.0 / 272.0)
		var shown := Vector2(minf(pw, ph * aspect), minf(ph, pw / aspect))
		var at := Vector2((pw - shown.x) / 2.0, (ph - shown.y) / 2.0)
		lawn_hud_region.region = Rect2(at.x, at.y + shown.y * 21.0 / 25.0, shown.x, shown.y * 4.0 / 25.0)
	_mp_at("camera, lawn hud")
	_hall_lights(delta)
	_mp_at("hall lights")
	stats.visible = show_stats
	if show_stats:
		stats.text = _stats_text()
	_mp_at("stats")
	var pvp := get_viewport().get_viewport_rid()
	var part: String = Zone.keys()[zone]
	if zone == Zone.TEMPEST and not menu.zone_vlm: part += " (VLM off)"   # (the menu's switch: a line of its own)
	perf.frame(part, delta, Time.get_ticks_usec() - perf_t0,
		RenderingServer.viewport_get_measured_render_time_cpu(pvp) + RenderingServer.get_frame_setup_time_cpu(),
		RenderingServer.viewport_get_measured_render_time_gpu(pvp), _pf_split)
	_pf_end = Time.get_ticks_usec()
	frame_count += 1
	SteamWatch.step()
	Exhibit.front_step()   # (a Steam game just put away: the museum's window kept in front - exhibit.gd)
	if tries.has("cadence"):   # (tests: every live screen's pictures - how many frames each was on screen)
		Exhibit.cadence = true
		if frame_count % 600 == 0:
			var ct := Exhibit.cadence_text()
			if ct != "": print("cadence: frame %d%s" % [frame_count, ct])
	if shot_file != "" and frame_count == shot_frame:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot_file)
	if quit_after > 0 and frame_count >= quit_after:
		_print_frame_times()
		if room4 != null and room4.prof.has("n"): print(room4.prof_text())
		print("godot: process %.2f ms, physics %.2f, nav %.2f" % [Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_NAVIGATION_PROCESS) * 1000.0])
		print(_stats_text())
		get_tree().quit()


# THE PICTURE IN PLAY IS CLEAN (screen_clean.gdshader): the haze and the shafts of light lie over every screen of the
# hall and the second room as over the walls, and fade off the one being played (the Panopticon's face too).
const CLEAN_SECS := 1.2
const CLEAN_COPIES := ["picture", "gain", "flip_v", "uv_at", "uv_size", "cut_out", "cells", "cells_top", "cells_height", "cut_black"]
var clean_k := {}                    # a screen's material: how clean, 0 .. 1 (only those above 0)
var clean_warm: ShaderMaterial       # (the first frames: on the wall at nothing, so its shader is ready before a game is)

func _clean_play(delta: float) -> void:
	if tries.has("noclean"): return
	if frame_count == 2:
		clean_warm = wall_screen.material
		clean_k[clean_warm] = 0.0
	elif frame_count == 20: clean_warm = null
	var played: ShaderMaterial = null
	if play == Play.SCREEN: played = play_screen.material
	elif room2 != null and room2.cur > 0: played = room2.face_mat[room2.cur - 1]
	if played != null and not clean_k.has(played): clean_k[played] = 0.0
	for m: ShaderMaterial in clean_k.keys():
		var k: float = move_toward(clean_k[m], 1.0 if m == played else 0.0, delta / CLEAN_SECS)
		clean_k[m] = k
		if k <= 0.0 and m != played and m != clean_warm:
			m.next_pass = null
			clean_k.erase(m)
			continue
		var over := m.next_pass as ShaderMaterial
		if over == null:
			over = ShaderMaterial.new()
			over.shader = load("res://screen_clean.gdshader") as Shader
			over.render_priority = 20   # (after the shafts and the dust)
			m.next_pass = over
		for p in CLEAN_COPIES: over.set_shader_parameter(p, m.get_shader_parameter(p))
		over.set_shader_parameter("clean", smoothstep(0.0, 1.0, k))
	if tries.has("cleandrop") and frame_count == 240: _set_play(Play.NONE)   # (tests, with --play=N: the pad put down)
	if tries.has("cleanplay") and frame_count % 30 == 0: print("cleanplay: frame %d %s" % [frame_count, str(clean_k.values())])


# The hall's light, once a frame (the way in too). The hall's lamps follow light_level (a trace of them stays so the
# room never quite vanishes); the accents stay a little when the lamps go down for a game, and go with the room for
# "only the game". THE HALL WAKES: from the way in it is dark but for low lights; its lighting comes up from the
# step through the door (the way in's THROUGH; at once if it is skipped), WAKE_SECS in all.
func _hall_lights(delta: float) -> void:
	_clean_play(delta)
	if not lab.active() or lab.phase == Labyrinth.Phase.THROUGH:
		hall_wake = move_toward(hall_wake, 1.0, delta / WAKE_SECS)
	wake_k = smoothstep(0.0, 1.0, hall_wake)
	var level := lerpf(0.035, 1.0, light_level) * wake_k
	for i in hall_lamps.size():
		hall_lamps[i].light_energy = hall_lamp_energy[i] * level * room_level
	for g in lamp_glass: g.emission_energy_multiplier = 3.0 * level * room_level
	# (dark, a little ambient stays: the white shapes are just there)
	env.ambient_light_energy = (0.3 if tries.has("plainlights") else HALL_AMBIENT) * lerpf(0.035, 1.0, light_level) * room_level * lerpf(0.15, 1.0, wake_k) * (0.1 if room4.up(player_pos) or zone >= Zone.TUBE else 1.0)
	var accent := lerpf(0.3, 1.0, light_level) * room_level
	accent_now = accent * lerpf(0.3, 1.0, wake_k)
	# the room screens' lamps: one picture read every sixth frame, each screen in its turn
	# (not a screen switched off - its part of the museum left: each read is a copy back from the graphics card, ~1.5 ms
	# a frame on average and up to 13 at once; they went on upstairs in the Tempest Zone, 2026-12-18 --x=mainprof)
	if frame_count % 6 == 0 and screens.size() > 1 and not tries.has("plainlights"):
		for n in screens.size():
			light_turn = (light_turn + 1) % screens.size()
			if not screens[light_turn].off:
				screens[light_turn].read_light()
				break
	# the low lights in the dark: the neon lines and the trees' crowns, dimmed; their washes on the walls fainter
	for i in accent_lamps.size():
		accent_lamps[i].light_energy = accent_energy[i] * accent * lerpf(0.15, 1.0, wake_k)
	for m in tree_mats:
		m.set_shader_parameter("glow", 0.0 if tries.has("plainlights") else 0.55 * accent * lerpf(0.4, 1.0, wake_k))
	for i in accent_neon.size():
		accent_neon[i].emission_energy_multiplier = accent_neon_base[i] * accent * lerpf(0.45, 1.0, wake_k)
	for i in placards: reader.set_scale(i, accent * lerpf(0.45, 1.0, wake_k))   # (the placards: as the light boxes were)
	for m in sky_mats: m.set_shader_parameter("energy", SKY_ENERGY * accent * lerpf(0.45, 1.0, wake_k))
	if hall_set != null: hall_set.update(zone_k[Zone.HALL], lawn_sun.light_energy / SUN_ENERGY)
	env.glow_intensity = 0.7 * room_level


# The way in (labyrinth.gd): its pushes from the pad and keys, the view where it says, the hall's sound behind the door.
var lab_mask := -1   # (the camera's layers while the way in draws its corridor alone)


func _way_in(delta: float) -> void:
	# any button steps on (owner 2026-12-20): any key, mouse button, pad button, d-pad, stick or trigger - but Start
	# (and Esc) skips, Back and the pad's own button are the system's
	var go := Input.is_anything_pressed() and not Input.is_key_pressed(KEY_ESCAPE)
	var start := false
	for d in joypads():
		start = start or Input.is_joy_button_pressed(d, JOY_BUTTON_START)
		for bt in [JOY_BUTTON_START, JOY_BUTTON_BACK, JOY_BUTTON_GUIDE]:
			if Input.is_joy_button_pressed(d, bt): go = false
		for ax in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y, JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
			if absf(Input.get_joy_axis(d, ax)) > 0.5: go = true
	if _pressed("skip", start): lab.skip()
	# (the last visit's place offered beside the first push: {X} goes there)
	if come_back != null and not come_back.offer.is_empty() and lab.active() and lab.steps == 0:
		var x := Input.is_key_pressed(KEY_F) or (tries.has("labcontinue") and frame_count == 400)
		for d in joypads(): x = x or Input.is_joy_button_pressed(d, JOY_BUTTON_X)
		if x and lab.prompt == "": go = false   # (held before the offer is up: not a push on)
		elif x:
			lab.skip()
			_lab_lens()
			prev_buttons["x"] = true   # (the press is not one there too)
			come_back.go()
			return
	if hands_off and not auto_intro: go = false
	var hz := DisplayServer.screen_get_refresh_rate()
	lab.step(delta, go, hz if hz >= 1.0 else 60.0, get_viewport().get_visible_rect().size)
	player_pos = Vector3(lab.foot.x, 0, lab.foot.z)
	if not lab.active():   # through the door: the visitor's own feet from here
		player_pos = ENTER_AT
		yaw = 0.0
		pitch = 0.0
		_begin_move(0.01)


# The takeover's lens (a frustum: the game's view, then the dolly), else the plain one; until the door opens the
# corridor alone is drawn (the dolly's eye starts far down it, through whatever stands out there).
func _lab_lens() -> void:
	if lab.frustum.size() == 4:
		camera.set_frustum(lab.frustum[0], Vector2(lab.frustum[1], lab.frustum[2]), lab.frustum[3], camera.far)
	elif camera.projection != Camera3D.PROJECTION_PERSPECTIVE:
		camera.set_perspective(view_fov(), 0.1, camera.far)
	if lab.active() and lab.alone:
		if lab_mask < 0: lab_mask = camera.cull_mask
		camera.cull_mask = Labyrinth.LAYER
		env.glow_intensity = 0.0   # (the hall's bloom: a white haze over the game's brick; _hall_lights sets it again)
	elif lab_mask >= 0:
		camera.cull_mask = lab_mask
		lab_mask = -1


func _way_in_view() -> void:
	camera.position = lab.view_pos
	camera.rotation = Vector3(0, lab.view_yaw, 0)
	_lab_lens()
	# in the bedroom nothing of the museum is heard (owner 2026-12-15): the hall's sound fades out past its door
	bedroom_quiet = move_toward(bedroom_quiet, 1.0 if room3 != null and (room3.inside(player_pos) or room4.contains(player_pos)) else 0.0, get_process_delta_time() / 1.2)
	AudioServer.set_bus_volume_db(hall_bus, minf(lab.hall_db, linear_to_db(maxf(0.0001, 1.0 - bedroom_quiet))))
	prompt.text = lab.prompt + (come_back.row() if come_back != null and lab.prompt != "" else "")
	prompt.modulate.a = 1.0
	lawn_hud.visible = false
	stats.visible = show_stats
	if show_stats: stats.text = _stats_text()
	frame_count += 1
	if tries.has("labseq") and frame_count % 10 == 0:   # (tests: the way in, a picture every 10 frames -> <userdata>/labseq)
		DirAccess.make_dir_recursive_absolute(userdata.path_join("labseq"))
		var im := get_viewport().get_texture().get_image()
		im.resize(960, 540)
		im.save_jpg(userdata.path_join("labseq/%05d_%s.jpg" % [frame_count, lab.Phase.keys()[lab.phase]]), 0.85)
	if shot_file != "" and frame_count == shot_frame:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot_file)
	if quit_after > 0 and frame_count >= quit_after:
		_print_frame_times()
		if room4 != null and room4.prof.has("n"): print(room4.prof_text())
		print("godot: process %.2f ms, physics %.2f, nav %.2f" % [Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_NAVIGATION_PROCESS) * 1000.0])
		print(_stats_text())
		get_tree().quit()


func _stress_text() -> String:
	if stress.size() == 0 or stress_from_usec == 0: return ""
	var secs := (Time.get_ticks_usec() - stress_from_usec) / 1e6
	var rates := PackedFloat32Array()
	var linked := 0
	for i in stress.size():
		rates.append(stress_got[i] / secs)
		if stress[i].connected: linked += 1
	rates.sort()
	return "STRESS %d games (%s, %s; %d linked; %d logical processors): the museum %.1f fps over %.0f s; pictures a second per game: least %.1f, median %.1f, most %.1f\n" % [
		stress.size(), stress_game, stress_size if stress_size != "" else "1280x960", linked, OS.get_processor_count(),
		(frame_count - stress_from_frame) / secs, secs, rates[0], rates[rates.size() / 2], rates[-1]]


func _stats_text() -> String:
	return _stress_text() + ("at %.1f, %.1f (%s)   the lawn: %s   the wall: %s\n" % [player_pos.x, player_pos.z, Zone.keys()[zone], "asleep" if lawn_game.asleep else "awake", _screens_text()]) + "%d fps (%.1f since frame 600)   render: gpu %.2f ms, cpu %.2f ms   lawn music %s   lawn setup %d   lawn take peak %.0f us, glyphs %d, sprite shapes %d, draw calls %d, primitives %d\n%s\n%s" % [
		Engine.get_frames_per_second(), (frame_count - 600) * 1e6 / maxf(1.0, Time.get_ticks_usec() - since_600) if frame_count > 600 else 0.0, gpu_ms, cpu_ms, ("playing" if lawn_music.playing else "stopped") if lawn_music != null else "none", lawn_setup, dbg_take, lawn.glyphs.size(), lawn.sprite_meshes.size(),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		wall.stats_text(), lawn_game.stats_text()] + "\n" + lab.state_text() + "\n" + room2.state_text() + "\n" + room3.state_text() + "\n" + room4.state_text() + "\n" + room5.state_text() + "\n" + room6.state_text() + "\n" + room7.state_text() + "\n" + room8.state_text() + "\n" + ipad_carry.state_text() + "   " + pocketpc.state_text()


func _screens_text() -> String:
	var t := wall_screen.state_text()
	var n := {}
	for i in range(1, screens.size()):
		var st: String = screens[i].state_text()
		n[st] = n.get(st, 0) + 1
	for k in n: t += "   %d x %s" % [n[k], k]
	return t


func _exit_tree() -> void:
	if come_back != null: come_back.save()
	if perf != null: perf.close(Time.get_ticks_msec() / 1000.0)
	_exit_rest()
	SteamWatch.finish()
	SyncNudge.nudge(true)   # (the logs as the museum leaves them; the rest 15 s on - sync_nudge.gd)
	Starter.finish()   # (last: the rooms' programs let go first)


func _exit_rest() -> void:
	if lawn_game == null: return   # (no headset: nothing was made)
	for s in screens: s.close()
	if lab != null: lab.exhibit.close()
	if room2 != null: room2.close()
	if room3 != null: room3.close()
	if room4 != null: room4.close()
	if room5 != null: room5.close()
	if room6 != null: room6.close()
	if room7 != null: room7.close()
	if room8 != null: room8.close()
	if ipad_carry != null: ipad_carry.close()
	if vita != null: vita.exhibit.close()
	if pocketpc != null: pocketpc.close()
	lawn_game.close()
	for e in stress: e.close()
