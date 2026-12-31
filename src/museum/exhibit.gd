# One game program as an exhibit (src/exhibit.h): its process, the link to it, its picture and its state.
# Each museum frame: send_tick (our refresh rate, the pad, the commands), then receive - waiting a moment for the
# picture made from that tick when a visitor is playing it, so what is shown was played with the pad as read in this
# same frame.
extends RefCounted
const Paths := preload("res://paths.gd")
const Starter := preload("res://starter.gd")   # (the museum's programs started by it)
const SteamGames := preload("res://steam_games.gd")

var game_id := ""
var port := 0
var userdata := ""                  # its own folder (settings, saves, the start state) - or, when the museum shares the
                                    # launcher's saves (below), only the museum's own states (retro8 --exhibit-states)

# THE LAUNCHER'S SAVES (owner 2026-12-16: "share saves with the launcher" - the museum is the launcher's companion):
# a game played here has the saves, high scores and settings it has from the launcher. Each program gets the folder
# the launcher gives it (src/launcher.cpp start_program): most none - their own default (retro8: build\userdata; the
# Tempest and Lightsynth programs: their collection's userdata) - the rest from this table (under build\). The
# museum's own states stay in `userdata`. A run given --userdata (tests) keeps everything there instead (main.gd).
static var shared := false
# (tests: --x=cadence) every exhibit's pictures: how many museum frames each was on screen, printed by main every 600
static var cadence := false
static var alone := false            # (Android: TxK in the hands - its emulator needs the memory; the void's own programs rest: vita.gd)
static var everyone: Array = []
var _cad_frame := -1
var _cad_hist := {}
var _cad_late := {}                  # (cadence) ticks between a picture's own tick and the museum's at its coming
var _cad_skip := 0                   # (cadence) ticks no picture was made for
var _cad_fseq := -1
const LAUNCHER_SAVES := {
	"llamatron.exe": "userdata/atari",
	"d2k.exe": "userdata/atari/defender2000",
	"grpp/grpp_enhanced.exe": "userdata/grpp",
	"touchhle/touchHLE.exe": "userdata/minotaur",
}


# Where the launcher and its programs are: the Collection's folder (paths.gd: build\ in the source tree).
static func base_dir() -> String:
	return Paths.collection()


# THE LIGHT SYNTHS KEEP THE MUSEUM'S OWN (2026-12-17): they have no saves to share, only settings - and the
# collection's settings broke the Tempest Zone (its VLM started on the owner's last effect, 3-8, the one that brought
# the dome down - vlm_stack.gd ZOOM_GONE), while the museum's auto changes saved over the owner's choice. So these
# always get the museum's folder.
const OWN_SETTINGS := ["lightsynth/vlm.exe", "lightsynth/vlm2.exe"]


# The --userdata to give this program ("" = none: its own default).
func _saves_arg() -> String:
	if not shared or program in OWN_SETTINGS: return "--userdata=" + userdata.replace("/", "\\")
	if LAUNCHER_SAVES.has(program):
		var d: String = base_dir().path_join(LAUNCHER_SAVES[program])
		DirAccess.make_dir_recursive_absolute(d)
		return "--userdata=" + d.replace("/", "\\")
	return ""
var winsize := ""                   # the picture's size ("" = retro8's exhibit default, 1280x960)
var more_args := PackedStringArray()   # more for retro8's command line

var tcp := StreamPeerTCP.new()
var connected := false
var asleep := false                 # no game running (the museum shows a recorded loop in its place): sleep / wake
# STEADY (owner 2026-12-17, Revolution "framey" at the museum's 120 fps): > 0 - each picture shown this many ticks
# after the tick it answers, not when it comes: its copy back from the GPU takes a varying time, and one a little late
# missed its frame (shown 3 refreshes, the next 1). A frame later on average, every picture held alike.
var steady_ticks := 0
# HOW A PICTURE IS TAKEN (owner 2026-12-17: even pictures, and the least lag where it is felt) - take(playing):
#   played, same_frame (a light game: an 8-bit / Atari machine) - the museum waits (PLAY_WAIT_USEC) for the picture
#     made from this very frame's pad: no frame of lag, and even;
#   played, else (a heavy one - T2K, T3K, Revolution, Space Giraffe, the iPad ...: waiting for each held the museum,
#     66 fps, owner 2026-12-16) - steady 1: shown the tick after its own, a straggler waited for (STRAGGLER_WAIT_USEC);
#   not played - steady 2, never waited for: even, a frame later (nobody's hands on it).
const PLAY_WAIT_USEC := 6500
# A HEAVY ONE AFTER ALL (owner 2026-12-26, Llamatron on the bedroom's ST, enhanced: the frame counter "read strangely" -
# the museum at 100 - 110, scripts 5 - 8 ms, frames of 30 - 47 ms): its smooth picture takes most of a 120 Hz frame to
# make, and the museum sat waiting for each. A same_frame game whose pictures are waited for more than WAIT_SHARE of a
# frame on average (over 120 frames of play) is taken as a heavy one - steady 1 - until it is put down. --x=heavytest:
# every one is.
const WAIT_SHARE := 0.3
static var heavy_test := false
var _heavy := false
var _wait_us := 0
var _wait_n := 0
var _hz := 60.0                      # (the museum's rate, as the last tick said it)
const LOOK_BYTES := 48 * 4           # (src/exhibit.h kLookFloats)
const STRAGGLER_WAIT_USEC := 2000
var same_frame := false
# (take) the delay finds its level: from the least (1 played, 2 not), a tick more when the picture due is missing in
# more than 3 of 120 frames it is due in (a busy GPU makes some games' pictures come 3 ticks after theirs), a tick
# less after 2 such windows without a miss
const STEADY_MOST := 4
var _due := false                    # (receive) a picture was due this frame ...
var _missed := false                 # ... and wasn't there
var _due_n := 0
var _miss_n := 0
var _clean := 0
var _base := -1
# (the way down, 2026-12-18: Polybius's pictures came 2 ticks after theirs, shown 3 after - once a picture is never due
# and missing, the windows above never fill, so a delay put up once stayed up. Counted by pictures as well: a tick less
# when, of 120 come, at most one came too late for it.)
var _late_n := 0
var _late_slow := 0
var _last_fseq := -1                 # the newest picture's own tick
var _deltas: Array[int] = []         # the last few gaps between pictures' ticks: how many ticks a picture is (1: every one)
var period := 1
var _steady: Array = []              # [tick number, pixels, w, h] come, not yet shown
var shown_count := 0                 # pictures put on the screen (with steady_ticks: later than `taken`)
var taken := 0                      # pictures taken since the link came up
var new_pictures := 0               # of those, new ones (not repeats sent as a header alone) - the performance log
var new_bytes := 0                  # ... and their bytes
var lost := false                   # the link has just gone (the game quit): read and cleared by the museum
var next_try := 0.0
var restart_at := -1.0
var seq := 0
var tick := PackedByteArray()

var picture: Texture2D              # the game's picture (the same object for good: materials keep it) - the finished one
var full_picture: ImageTexture      # ... a finished picture as it came (`picture` itself, unless the museum draws the look)
var picture_image: Image            # ... its bytes (a finished picture's)
var pixels := PackedByteArray()     # the last picture's bytes (RGBA): a finished one, or the game's own (raw_look)
var pic_w := 0                      # the finished picture's size
var pic_h := 0
var px_w := 0                       # `pixels`' size
var px_h := 0
# THE MUSEUM DRAWS THE LOOK (use_raw_look: retro8 --exhibit-raw, 2026-12-20 - crt_look.gd): the game's own picture
# comes, its CRT drawn here; `picture` is crt_look's finished one, `pixels` the game's own.
const CrtLook := preload("res://crt_look.gd")
var raw_look := false
var crt: Node = null
static var raw_ok := true           # (tests: --x=oldlook - the game draws its look, as before)
var state := PackedByteArray()      # the game's state ("C64S": retro8's ExhibitState), empty if none
var keep_states := false            # every state that comes is kept in `states` (the VLM's slices: none may be
var states: Array[PackedByteArray] = []   # missed) - the museum takes them and clears the list

# the commands that go with each tick
var hold := false                   # the game stands still
var load_count := 0                 # +1: load the start state (userdata/exhibit_start.state)
var save_count := 0                 # +1: save it
var volume := 255
static var master := 1.0           # the menu's master volume (museum_menu.gd), over every exhibit's own
# A played game's picture: waited for in the frame its pad was read (true: the least lag - the museum holds its frame
# up to PLAY_WAIT_USEC for it), or taken as it comes, a museum frame later (false: the museum never waits - the Steam
# Deck's default, owner 2026-12-20: its four cores shared by the museum and the game). The menu's Controls page.
static var play_wait := true
var send_sound := false             # the game's sound comes here with the pictures (`sound`), not out of its speakers
var sound := PackedByteArray()      # ... the samples that came with the last picture taken (stereo int16, 48 kHz)
var mute_voices := 0                # the C64's voices not heard (bit 0: voice 1 ...): a tune replaced by a recording
var original_pace := false          # the original's own pace (3D Labyrinth: its view drawn line by line)
var want_sub := 0                   # Batalyx: the sub-game to be on (1-6; 0: as it is) - sent in place of the slot
var slot := 0                       # which state a load / save means: 0 the start, 1.. the exhibit's others
# COMMANDS (2026-12-18, the Tempest Zone's panel to vlm.exe / vlm2.exe - src/exhibit_link.h Command): command(id, a,
# b) queues one; each goes out on CMD_TICKS ticks in a row (the program takes the newest tick waiting, so one alone
# could be passed over): the save counter stepped once, its number in the slot, its values on the triggers' axes.
const CMD_TICKS := 6
var commands: Array = []
var _cmd: Array = []
# THE OTHER PLAYERS (2026-12-23; four 2026-12-29): more controllers, for the games that take them (more_pads: how many
# besides the first, 1 or - Neon - 3; their programs know the messages - exhibit.h Pad2, Other; never set for another,
# whose link would close on it). main.gd _other_pads says whose they are.
var more_pads := 0
var _more_sent := [false, false, false]
static var more_here := [false, false, false]       # somebody holds it
static var more_buttons := [0, 0, 0]
static var more_axes := [[0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0]]
static var more_played := -1000     # when a game of more than one pad was last played (ms)
static var more_wanted := 0         # ... and its more_pads
var _cmd_left := 0


func command(id: int, a := 0, b := 0) -> void:
	commands.append([id, clampi(a, 0, 32767), clampi(b, 0, 32767)])


# the link's figures
var stat_rt: Array[float] = []      # ms from tick to picture, the same-frame ones
var stat_same := 0
var stat_late := 0
var stat_work_us := 0
var stat_read_us := 0
var stat_show_us := 0


func _init(game: String, tcp_port: int, userdata_dir: String, size := "", more := PackedStringArray()) -> void:
	more_args = more
	game_id = game
	port = tcp_port
	everyone.append(weakref(self))   # (weak: a list of the exhibits must not keep them past their rooms)
	# (every program the museum starts knows its window: the game's windows never take the front from it -
	# src/exhibit_front.h; a Steam game is told in its port file instead)
	Starter.setenv("BLC_MUSEUM_FRONT", str(DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE)))
	userdata = userdata_dir
	winsize = size
	tick.resize(32)
	picture_image = Image.create_empty(16, 12, false, Image.FORMAT_RGBA8)
	picture_image.fill(Color(0, 0, 0))
	full_picture = ImageTexture.create_from_image(picture_image)
	picture = full_picture


# The look drawn by the museum (retro8 only): call before anything takes `picture`.
func use_raw_look() -> void:
	if crt != null or not raw_ok: return
	raw_look = true
	crt = CrtLook.new()
	(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(crt)
	picture = crt.picture


func state_file(n: int) -> String:
	return userdata.path_join("exhibit_start.state" if n == 0 else "exhibit_state%d.state" % n)


# Another program than retro8 (room3.gd: llamatron.exe, the Atari ST games): its name in build\, and its own
# arguments in place of --game= (the link's port and the userdata folder are added).
var program := ""
var program_args := PackedStringArray()
# A Steam game (room6.gd: Space Giraffe, app 27800): started by Steam (steam://rungameid/<app>), so no command line
# reaches it - the link's port goes in port_file (next to its exe: "port = N", "time = <unix seconds>"), which its
# helper reads and deletes.
var steam_app := ""
var port_file := ""
# THE STEAM DECK (2026-12-21): steam_exe - the game started straight from its exe (steam:// would open a Proton of its
# own, without our helper, over the museum); told_size - its own screen setting, made this (exhibit_d3d9.h: 1280 x 720;
# neither game has a 16:10 picture). A PC starts them from their exes too since 2026-12-22 (room6.gd _deck_start: with
# the museum itself started from Steam, Steam's launch screen came up over it), told_size left empty there: the
# game's own settings. --x=steamstart: Steam's start (steam://rungameid), as a PC had it.
var steam_exe := ""
var told_size := Vector2i.ZERO
# While Steam starts it, the museum's window stays on top and in front (owner 2026-12-16: Steam's "launching" note
# must not come up over the walk): from the ask until a moment after the game's first pictures (or STEAM_GUARD s).
const STEAM_GUARD := 30.0
const STEAM_AFTER := 3.0
var guard_until := -1.0
var guard_pics_at := -1.0
# AND WHILE IT QUITS (owner 2026-12-17: "when we leave the room windows always makes Windows Explorer pop up over the
# museum"): put away, a Steam game's helper ends its process at once; Windows then gives the front to the next window
# in line - an Explorer window over the museum. For STEAM_GONE s after, the museum's window is kept on top and taken
# back to the front (main.gd calls front_step() each frame). The VR games' copies too (2026-12-18).
# THE KEYBOARD STAYS HERE (2026-12-18, owner: "When testing SG and GRR, and coming in and out of the Goatup area, we
# get focus loss in the museum ... it was pressing buttons on this terminal window"): the real answer is in the games'
# helpers, src/exhibit_front.h - their windows never take the front, they give it back when one does, and as they end.
# A plain "to the front" from here is often refused by Windows. Each loss and return is printed (front_step), with
# the other programs' games awake then, so a run's log says when it happened.
const STEAM_GONE := 5.0
static var front_until := -1.0
static var guards := 0                # (Steam games starting: their guards hold the window on top too)
static var _had_front := true


# Started some other way (vr_game.gd: a VR game's copy, its environment set first): called in place of the above.
var start_fn := Callable()


# The helper's last three logs kept (.1 the newest): a game that went mid-play is started again, and its log was
# written over with it (2026-12-23, Tempest 4000 on the Deck).
static func _keep_logs(log_path: String) -> void:
	if not FileAccess.file_exists(log_path): return
	var b := log_path.get_basename()
	for i in [2, 1]:
		if FileAccess.file_exists("%s.%d.log" % [b, i]): DirAccess.rename_absolute("%s.%d.log" % [b, i], "%s.%d.log" % [b, i + 1])
	DirAccess.rename_absolute(log_path, b + ".1.log")


func start_process() -> void:
	if start_fn.is_valid():
		start_fn.call()
		return
	if steam_app != "":
		var f := FileAccess.open(port_file, FileAccess.WRITE)
		if f == null:
			push_error("couldn't leave the port for " + steam_app + " in " + port_file)
			return
		f.store_string("port = %d\ntime = %d\nfront = %d\n" % [port, int(Time.get_unix_time_from_system()), DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE)])
		if told_size != Vector2i.ZERO: f.store_string("width = %d\nheight = %d\n" % [told_size.x, told_size.y])
		if steam_exe != "":
			DirAccess.make_dir_recursive_absolute(userdata)
			_keep_logs(userdata.path_join("helper.log"))
			f.store_string("log = %s\n" % userdata.path_join("helper.log").replace("/", "\\"))
		f.close()
		_guard(true)
		if steam_exe != "":   # (the Deck: straight from its folder, in the museum's own Proton - no Steam start)
			Starter.setenv("SteamAppId", steam_app)
			Starter.setenv("SteamGameId", steam_app)
			var tile = SteamGames.APPS.find_key(steam_app)
			Starter.setenv("MUSEUM_SAVES_HOME", SteamGames.saves_home(tile, userdata))
			Starter.setenv("MUSEUM_SAVES_DIR", str(SteamGames.SAVES.get(tile, "")).replace("/", "\\"))
			var dir := steam_exe.get_base_dir().replace("/", "\\")
			Starter.spawn("cmd.exe", PackedStringArray(["/c", "start", "The museum", "/d", dir, steam_exe.replace("/", "\\")]))
			print("exhibit: %s started from its folder, told %d x %d" % [game_id, told_size.x, told_size.y])
			return
		Starter.open("steam://rungameid/" + steam_app)
		return
	Starter.own_id()   # (a Steam game started before this: its id not passed on)
	if program != "":
		var other := Paths.at("build").path_join(program)
		var a := PackedStringArray(program_args)
		a.append("--exhibit=%d" % port)
		var saves := _saves_arg()
		if saves != "": a.append(saves)
		_launch(other.replace("/", "\\"), a)
		return
	var exe := Paths.at("build/retro8.exe")
	var args := PackedStringArray(["--game=" + game_id, "--exhibit=%d" % port])
	if shared: args.append("--exhibit-states=" + userdata.replace("/", "\\"))   # (the launcher's saves: retro8's own default)
	else: args.append("--userdata=" + userdata.replace("/", "\\"))
	if winsize != "": args.append("--winsize=" + winsize)
	if raw_look: args.append("--exhibit-raw")
	args.append_array(more_args)
	_launch(exe.replace("/", "\\"), args)


# STARTED OFF THE MUSEUM'S THREAD (owner 2026-12-21, the Steam Deck: "The Sheep corridor dips to around 20 when I
# first go into it" - its log: a frame of ~145 ms each time a game's program started (Hover Bovver, Psychedelia,
# Trip-A-Tron, the VLMs, Neon, Gridrunner++): Wine's process start, the museum held for it. Now on a worker; `pid`
# comes when it has started (_launched, from poll / sleep), and the time it took is printed. --x=mainlaunch: as before)
# BY THE STARTER (starter.gd, the same day: the worker didn't help - Wine fork()s the whole museum to start a program,
# and every thread of it waits while it does): the worker asks the starter, a small process, to start it.
static var main_launch := false
var _launch_task := -1
var _launch_pid := 0
var _launch_us := 0
var _launch_what := ""
var _launch_at := 0                  # (msec: museum.log's times - main.gd THE SLOW FRAMES)

func _launch(exe: String, args: PackedStringArray) -> void:
	_launched()   # (one before still starting: taken first)
	_launch_what = exe.get_file()
	_launch_at = Time.get_ticks_msec()
	if main_launch and OS.get_name() != "Android":
		var t0 := Time.get_ticks_usec()
		pid = OS.create_process(exe, args)
		_launch_us = Time.get_ticks_usec() - t0
		_launch_pid = pid
		_launch_task = -2
		_launched()
		return
	_launch_task = WorkerThreadPool.add_task(func() -> void:
		var t0 := Time.get_ticks_usec()
		_launch_pid = Starter.start(exe, args)
		_launch_us = Time.get_ticks_usec() - t0)


# The started program's pid, once its start is done (waits for it when `wait`).
func _launched(wait := true) -> void:
	if _launch_task == -1: return
	var waited := 0
	if _launch_task >= 0:
		if not wait and not WorkerThreadPool.is_task_completed(_launch_task): return
		var t0 := Time.get_ticks_usec()
		WorkerThreadPool.wait_for_task_completion(_launch_task)
		waited = Time.get_ticks_usec() - t0
	var by := Starter.on and _launch_task >= 0
	_launch_task = -1
	pid = _launch_pid
	if pid <= 0: push_error("couldn't start " + _launch_what)
	else: print("exhibit: %s (%s) started%s in %.0f ms, at %.2f s%s" % [game_id, _launch_what, " by the starter" if by else "", _launch_us / 1000.0, _launch_at / 1000.0,
		(" - the museum waited %.0f ms for it" % (waited / 1000.0)) if waited > 1000 else ""])


# The link's upkeep, once a frame: connects, and starts the game again when it has gone.
# The game put away (its program closes when the link goes) and started again.
func sleep() -> void:
	_guard(false)
	if (steam_app != "" or start_fn.is_valid()) and not asleep:
		front_until = Time.get_ticks_msec() / 1000.0 + STEAM_GONE
		# (on top too - not in borderless fullscreen: switching it drew its border old-style; brought to the front only)
		if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true)
	if steam_exe != "" and not asleep: Starter.reap(steam_exe.get_file())
	elif reap_exe != "" and not asleep: Starter.reap(reap_exe)
	asleep = true
	if crt != null: crt.active = false
	_launched()
	if pid > 0:   # (LET GO: it quits as its link goes - else it is ended, REAP_AFTER s on)
		# (NEVER LINKED - 2026-12-26, the Deck's stairs to the Zone: a program let go before its link was made has no link
		# to see go; it stood listening on the port, the one started after it could not have it, the museum linked to
		# the old one - and lost it 5 s on, when that was ended. Ended at once.)
		_let_go.append([pid, Time.get_ticks_msec() / 1000.0 + (REAP_AFTER if connected else 0.0), connected])
		pid = 0
	connected = false
	commands.clear()
	_cmd = []
	_cmd_left = 0
	state = PackedByteArray()
	restart_at = -1.0
	_reader_end()
	tcp.disconnect_from_host()


# LET GO, AND GONE (owner 2026-12-20, the Steam Deck: Llamatron ran on, heard, after the museum had left it - and after
# the museum had quit): a program the museum started quits when its link goes (src/exhibit.cpp THE MUSEUM GONE
# MID-SEND); one still running REAP_AFTER seconds after it was let go is ended here. (Steam games: started by Steam,
# no process of ours - their helpers end them.)
const REAP_AFTER := 5.0
var pid := 0
static var _let_go: Array = []        # [pid, when to end it if it is still running]


# (the Deck's Steam games, started from their folder: no process id of ours. By name, those running as the game is let
# go: the starter gives their helper a few seconds, then ends what is left - starter.cpp THE REAPER.) A game with
# steam_exe does it by itself; the VR games and the arcade's set reap_exe, under Wine alone.
var reap_exe := ""


static func _reap() -> void:
	if _let_go.is_empty(): return
	var now := Time.get_ticks_msec() / 1000.0
	var keep: Array = []
	for g in _let_go:
		if not Starter.running(g[0]): continue
		if now < g[1]:
			keep.append(g)
			continue
		var t0 := Time.get_ticks_usec()
		Starter.end(g[0])
		if g[2]: print("exhibit: process %d still running %.0f s after it was let go - ended at %.2f s (%.0f ms)" % [g[0], REAP_AFTER, now, (Time.get_ticks_usec() - t0) / 1000.0])
		else: print("exhibit: process %d let go before its link was made - ended at %.2f s" % [g[0], now])
	_let_go = keep


var absent := false                # its game not on this PC (have.gd - the visitor hasn't brought / bought it): never started
func wake() -> void:
	if not asleep or absent: return
	asleep = false
	_steady.clear()
	taken = 0
	start_process()


# The museum's window over Steam's notes while a Steam game starts (on: from now; off: as it was).
func _guard(on: bool) -> void:
	# (borderless fullscreen - the menu's choice - is left as it is: switching on top drew its border old-style)
	if on and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN: return
	if on:
		if guard_until < 0.0: guards += 1
		guard_until = Time.get_ticks_msec() / 1000.0 + STEAM_GUARD
		guard_pics_at = -1.0
	elif guard_until < 0.0: return
	else:
		guard_until = -1.0
		guards -= 1
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, on or guards > 0 or front_until >= 0.0)


# (main.gd, each frame) After a Steam game is put away: the museum's window kept in front, then left as it was.
static func front_step() -> void:
	_reap()
	var has := DisplayServer.window_is_focused()
	if has != _had_front:
		_had_front = has
		var awake: Array[String] = []
		for r in everyone:
			var e = r.get_ref()
			if e != null and (e.steam_app != "" or e.start_fn.is_valid()) and not e.asleep: awake.append(e.game_id)
		print("museum: the keyboard %s at %.1f s (other programs' games awake: %s)" % ["back" if has else "LOST", Time.get_ticks_msec() / 1000.0, ", ".join(awake) if not awake.is_empty() else "none"])
	if front_until < 0.0: return
	if Time.get_ticks_msec() / 1000.0 > front_until:
		front_until = -1.0
		if guards <= 0 and DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, false)
		return
	if not DisplayServer.window_is_focused(): DisplayServer.window_move_to_foreground()


func _guard_step() -> void:
	if guard_until < 0.0: return
	var now := Time.get_ticks_msec() / 1000.0
	if taken > 0 and guard_pics_at < 0.0: guard_pics_at = now
	if now > guard_until or (guard_pics_at >= 0.0 and now > guard_pics_at + STEAM_AFTER):
		_guard(false)
		return
	if not DisplayServer.window_is_focused(): DisplayServer.window_move_to_foreground()   # (a note took the front)


func poll() -> void:
	_guard_step()
	if _launch_task >= 0: _launched(false)
	if asleep: return
	# (with the reader running the link is not polled here: the poll takes "readable, nothing to read" for the other
	# side's goodbye - and the reader has just read it. The reader ends when the link does: that is the sign.)
	if _reader != null:
		if _reader.is_alive(): return
		_reader_end()
		tcp.disconnect_from_host()
	tcp.poll()
	var st := tcp.get_status()
	if st == StreamPeerTCP.STATUS_CONNECTED:
		if not connected:
			connected = true
			_more_sent = [false, false, false]
			taken = 0
			tcp.set_no_delay(true)
			_reader_end()
			_reader_start()
		return
	var now := Time.get_ticks_msec() / 1000.0
	if connected:
		connected = false
		lost = true
		print("exhibit: %s - its link went at %.1f s: started again" % [game_id, now])
		_reader_end()
		tcp.disconnect_from_host()
		restart_at = now + 0.6
		return
	if restart_at >= 0.0:
		if now < restart_at: return
		restart_at = -1.0
		start_process()
	if st != StreamPeerTCP.STATUS_CONNECTING and now >= next_try:
		next_try = now + 0.25
		tcp.disconnect_from_host()
		tcp.connect_to_host("127.0.0.1", port)


# buttons: bit n = SDL's gamepad button n; axes: six, SDL's order (-32767..32767; the triggers 0..32767).
func send_tick(buttons: int, axes: Array, playing: bool, hz: float) -> void:
	if not connected: return
	if crt != null: crt.played = playing
	_hz = hz
	seq += 1
	tick.encode_u32(0, 0x4B434954)
	tick.encode_u32(4, seq)
	tick.encode_float(8, hz)
	tick.encode_u32(12, buttons)
	for a in 6:
		tick.encode_s16(16 + a * 2, axes[a])
	if _cmd_left > 0: _cmd_left -= 1
	else: _cmd = []
	if _cmd.is_empty() and not commands.is_empty():
		_cmd = commands.pop_front()
		_cmd_left = CMD_TICKS - 1
		save_count += 1
	if not _cmd.is_empty():
		tick.encode_s16(24, _cmd[1])
		tick.encode_s16(26, _cmd[2])
	tick.encode_u16(28, (1 if playing else 0) | (2 if hold else 0) | (mute_voices & 7) << 2 | (32 if send_sound else 0) | (64 if original_pace else 0) | (128 if want_sub > 0 else 0) | (load_count & 15) << 8 | (save_count & 15) << 12)
	tick.encode_u8(30, clampi(int(volume * master), 0, 255))
	tick.encode_u8(31, int(_cmd[0]) if not _cmd.is_empty() else want_sub if want_sub > 0 else slot)
	if more_pads > 0 and playing:
		more_played = Time.get_ticks_msec()
		more_wanted = more_pads
	for i in more_pads:
		var here: bool = playing and more_here[i]
		if here or _more_sent[i]:   # (... and once when they have gone)
			var m := PackedByteArray()
			m.resize(24)
			m.encode_u32(0, 0x32444150 + (i << 24))   # "PAD2", "PAD3", "PAD4"
			if here:
				m.encode_u32(4, more_buttons[i])
				for a in 6: m.encode_s16(8 + a * 2, more_axes[i][a])
				m.encode_u32(20, 1)
			tcp.put_data(m)
		_more_sent[i] = here
	tcp.put_data(tick)   # (a failure shows in the link's status: poll sees to it)


# The museum's mouse, for a flat game played with it (arcade.gd MOUSE; src/vrexhibit/told_mouse.h).
func send_mouse(by: Vector2i, buttons: int, wheel: int) -> void:
	if not connected: return
	var m := PackedByteArray()
	m.resize(16)
	m.encode_u32(0, 0x53554F4D)   # "MOUS"
	m.encode_s32(4, by.x)
	m.encode_s32(8, by.y)
	m.encode_u8(12, buttons)
	m.encode_s8(13, clampi(wheel, -100, 100))
	tcp.put_data(m)


# The visitor's keyboard and mouse, for the synths that take them (synth_hands.gd; src/exhibit.h Hands): ahead of the
# tick. keys: 64 bytes, a bit for each of SDL's scancodes.
func send_keys(keys: PackedByteArray, by: Vector2i, mouse: int, here: bool, l3: bool) -> void:
	if not connected: return
	var m := PackedByteArray()
	m.resize(4)
	m.encode_u32(0, 0x5359454B)   # "KEYS"
	m.append_array(keys)
	m.resize(80)
	m.encode_s32(68, by.x)
	m.encode_s32(72, by.y)
	m.encode_u8(76, mouse)
	m.encode_u8(77, 1 if here else 0)
	m.encode_u8(78, 1 if l3 else 0)
	tcp.put_data(m)


# THE READER (read_thread; vr_game.gd's games, 2026-12-19 - owner, the Tower with Goat Up running: "framerates around
# 80-90"): a VR game's picture is 1920 x 1080, 8 MB, and more than one a frame; read on the museum's own thread that
# was 2.3 - 3.5 ms of every 8.3 ms frame, and a wait of 20 - 60 ms whenever a picture's header had come and its body
# had not. With read_thread the link's reading is a thread of its own: whole pictures land in _inbox, _take_frame
# takes them from there. (The thread only reads; sending, the link's upkeep and its closing stay with the museum.
# It never waits inside the socket - a closed link ends it within a moment. Whoever owns the exhibit calls close()
# or sleep() before letting it go.)
var read_thread := false
static var readers := true           # (tests: --x=noreader)
var _reader: Thread
var _reader_stop := false
var _inbox: Array = []               # each [w, h, the game's work, tick number, pixels, state, sound]
var _inbox_lock := Mutex.new()


func _reader_start() -> void:
	if not read_thread or _reader != null: return
	_reader_stop = false
	_reader = Thread.new()
	_reader.start(_reader_run)


func _reader_end() -> void:
	if _reader == null: return
	_reader_stop = true
	_reader.wait_to_finish()
	_reader = null
	_inbox.clear()


# (the reader's) n bytes off the link; none: stopped, or the link gone.
func _reader_get(n: int) -> PackedByteArray:
	var out := PackedByteArray()
	while out.size() < n:
		if _reader_stop: return PackedByteArray()
		var r: Array = tcp.get_partial_data(n - out.size())
		if r[0] != OK: return PackedByteArray()
		var got: PackedByteArray = r[1]
		if got.is_empty(): OS.delay_usec(150)
		elif out.is_empty() and got.size() == n: return got
		else: out.append_array(got)
	return out


# (the reader's) the same for what follows a header - it is on its way: waited for inside the socket, in one piece.
# (2026-12-23, the Deck: "the link 18 ms a picture", a third of Space Giraffe's pictures dropped, TxK at 57. _reader_get
# sleeps when it finds nothing, and a "150 us" sleep takes 1 - 2 ms: a picture of 3.7 MB came through SteamOS's small
# socket buffer in a dozen pieces and more, a sleep after each. Here the buffer holds a whole one: 1 ms.)
# A game that ends in the middle closes the link, which ends the wait. --x=slowreader: as before.
static var slow_reader := false
static var no_catch_up := false     # (tests: --x=nocatchup - a picture a frame whatever waits, as before 2026-12-26)
func _reader_rest(n: int) -> PackedByteArray:
	if slow_reader: return _reader_get(n)
	var r: Array = tcp.get_data(n)
	return r[1] if r[0] == OK else PackedByteArray()


func _reader_run() -> void:
	while not _reader_stop:
		var hb := _reader_get(24)
		if hb.size() < 24: return
		var magic := hb.decode_u32(0)
		if magic != 0x4D415246 and magic != 0x57415246:
			push_error("the link is out of step")
			return
		var lk := PackedFloat32Array()
		if magic == 0x57415246:   # ("FRAW": the game's own picture and its look - src/exhibit.h SendRaw)
			var lb := _reader_rest(LOOK_BYTES)
			if lb.size() < LOOK_BYTES: return
			lk = lb.to_float32_array()
		var w := hb.decode_u16(4)
		var h := hb.decode_u16(6)
		var px := _reader_rest(w * h * 4) if w * h > 0 else PackedByteArray()
		if px.size() < w * h * 4: return
		var st := PackedByteArray()
		if hb.decode_u32(16) > 0:
			st = _reader_rest(hb.decode_u32(16))
			if st.is_empty(): return
		var snd := PackedByteArray()
		if hb.decode_u32(20) > 0:
			snd = _reader_rest(hb.decode_u32(20))
			if snd.is_empty(): return
		_inbox_lock.lock()
		_inbox.append([w, h, hb.decode_u32(8), hb.decode_u32(12), px, st, snd, lk])
		while _inbox.size() > 4 and not keep_states: _inbox.pop_front()   # (the museum stalled: the oldest never shown - but a state that must not be missed)
		_inbox_lock.unlock()


# One picture off the link, if a whole header is there (the rest follows at once). Returns its tick number, or -1.
func _take_frame() -> int:
	var w := 0
	var h := 0
	var fseq := 0
	var st := PackedByteArray()
	var lk := PackedFloat32Array()      # (the game's own picture: its look - empty for a finished one)
	if read_thread:   # (read already, by the reader: the oldest waiting)
		_inbox_lock.lock()
		var f: Array = _inbox.pop_front() if not _inbox.is_empty() else []
		_inbox_lock.unlock()
		if f.is_empty(): return -1
		w = f[0]
		h = f[1]
		stat_work_us = f[2]
		fseq = f[3]
		if w * h > 0: pixels = f[4]   # (0 x 0: a repeat - the last picture's bytes kept)
		lk = f[7]
		st = f[5]
		if not st.is_empty() and keep_states: states.append(st)
		if not (f[6] as PackedByteArray).is_empty(): sound.append_array(f[6])
	else:
		if tcp.get_status() != StreamPeerTCP.STATUS_CONNECTED or tcp.get_available_bytes() < 24:
			return -1
		var head: Array = tcp.get_data(24)
		if head[0] != OK: return -1
		var hb: PackedByteArray = head[1]
		var magic := hb.decode_u32(0)
		if magic != 0x4D415246 and magic != 0x57415246:
			push_error("the link is out of step")
			tcp.disconnect_from_host()
			return -1
		if magic == 0x57415246:
			var lb: Array = tcp.get_data(LOOK_BYTES)
			if lb[0] != OK: return -1
			lk = (lb[1] as PackedByteArray).to_float32_array()
		w = hb.decode_u16(4)
		h = hb.decode_u16(6)
		stat_work_us = hb.decode_u32(8)
		fseq = hb.decode_u32(12)
		var state_bytes := hb.decode_u32(16)
		if w * h > 0:   # (0 x 0: the same picture as the last - src/exhibit.cpp)
			var _r0 := Time.get_ticks_usec()
			var body: Array = tcp.get_data(w * h * 4)
			stat_read_us += Time.get_ticks_usec() - _r0   # (tests: what the picture's bytes cost to read ...)
			if body[0] != OK: return -1
			pixels = body[1]
		if state_bytes > 0:
			var sb: Array = tcp.get_data(state_bytes)
			if sb[0] != OK: return -1
			st = sb[1]
			if keep_states: states.append(st)
		var sound_bytes := hb.decode_u32(20)
		if sound_bytes > 0:
			var ab: Array = tcp.get_data(sound_bytes)
			if ab[0] != OK: return -1
			sound.append_array(ab[1])
	if not hold_pictures: state = st
	taken += 1
	if steady_ticks > 0:
		_late_n += 1
		if seq - fseq >= steady_ticks: _late_slow += 1   # (too late for a tick less)
	if _last_fseq >= 0 and fseq > _last_fseq:
		_deltas.append(mini(fseq - _last_fseq, 8))
		if _deltas.size() > 9: _deltas.pop_front()
		var sorted := _deltas.duplicate()
		sorted.sort()
		period = sorted[sorted.size() / 2]
	_last_fseq = fseq
	if cadence:
		var late := mini(seq - fseq, 9)
		_cad_late[late] = int(_cad_late.get(late, 0)) + 1
		if _cad_fseq >= 0 and fseq > _cad_fseq + 1: _cad_skip += fseq - _cad_fseq - 1
		_cad_fseq = fseq
	if hold_pictures:   # (kept, not shown: show_held - the newest hold_most of them, the older ones never shown)
		_held.append([fseq, pixels, w, h, st, lk])
		while _held.size() > hold_most: _held.pop_front()
		return fseq
	if steady_ticks > 0:
		_steady.append([fseq, pixels, w, h, lk])
		return fseq
	_show(pixels, w, h, lk)
	return fseq


func _show(px: PackedByteArray, w: int, h: int, lk := PackedFloat32Array()) -> void:
	shown_count += 1
	if crt != null: crt.active = true
	if cadence and w > 0 and h > 0:
		var f := Engine.get_process_frames()
		if _cad_frame >= 0 and f > _cad_frame:
			var gap := mini(f - _cad_frame, 9)   # (9: nine or more - a pause, a load)
			_cad_hist[gap] = int(_cad_hist.get(gap, 0)) + 1
		_cad_frame = f
	if lk.size() > 0:   # (the game's own picture: its look drawn here - crt_look.gd)
		if w > 0 and h > 0:
			new_pictures += 1
			new_bytes += w * h * 4
			px_w = w
			px_h = h
		if crt != null: crt.put_raw(px, w, h, lk)
		pic_w = int(lk[0])
		pic_h = int(lk[1])
		return
	if w <= 0 or h <= 0: return   # (THE SAME PICTURE AGAIN: src/exhibit.cpp sends a repeat as its header alone - kept)
	new_pictures += 1
	new_bytes += w * h * 4
	px_w = w
	px_h = h
	var _s0 := Time.get_ticks_usec()
	var resized := picture_image.get_width() != w or picture_image.get_height() != h
	picture_image.set_data(w, h, false, Image.FORMAT_RGBA8, px)
	if resized: full_picture.set_image(picture_image)
	else: full_picture.update(picture_image)
	pic_w = w
	pic_h = h
	if crt != null: crt.put_full(full_picture, w, h)
	stat_show_us += Time.get_ticks_usec() - _s0   # (... and to put on its texture)


# (tests: --x=cadence) Each exhibit shown since the last call: "<id>: <frames>x<count> ..." (9 = nine or more).
static func cadence_text() -> String:
	var out := ""
	for w in everyone:
		var e = w.get_ref()
		if e == null or e._cad_hist.is_empty(): continue
		var keys: Array = e._cad_hist.keys()
		keys.sort()
		var n := 0
		var t := ""
		for k in keys:
			t += " %dx%d" % [k, e._cad_hist[k]]
			n += int(e._cad_hist[k])
		var lk: Array = e._cad_late.keys()
		lk.sort()
		var lt := ""
		for k in lk: lt += " %dx%d" % [k, e._cad_late[k]]
		out += "\n  %s (%s%s):%s   come, ticks after their own:%s   ticks without a picture: %d" % [e.game_id, "steady %d, " % e.steady_ticks if e.steady_ticks > 0 else "", "%d pictures" % n, t, lt, e._cad_skip]
		e._cad_hist.clear()
		e._cad_late.clear()
		e._cad_skip = 0
	return out


# HELD PICTURES (vr_game.gd's even pace, 2026-12-18): with hold_pictures on, the newest picture come (and the state
# it came with) is kept, not shown, until show_held() - its owner shows one on each of its beats.
# HOLD_MOST 2 (2026-12-19, owner: Goat Up "not smooth"; the games on their own clock - vr_game.gd THE GAME'S OWN CLOCK):
# a game making 120 pictures a second by its own clock beside a museum drawing 120 frames by the screen's sends them
# now two inside one museum frame, now none (measured, Goat Up: of the museum's frames 40% had no new picture, the
# rest took the newer of two - 120 made, ~85 shown, each 1 or 2 frames). With two kept, the frame with none shows the
# one left over: a new picture every frame, at most a frame older; only a third in one frame drops the oldest.
var hold_pictures := false
var hold_most := 1
var _held: Array = []                # each [tick number, pixels, w, h, state], the oldest first


func has_held() -> bool:
	return not _held.is_empty()


func show_held() -> void:
	if _held.is_empty(): return
	var f: Array = _held.pop_front()
	state = f[4]
	_show(f[1], f[2], f[3], f[5])


# (steady_ticks) The newest picture come whose time is here; the ones before it never shown.
func _steady_show() -> void:
	var pick := -1
	for i in _steady.size():
		if int(_steady[i][0]) <= seq - steady_ticks: pick = i
	if pick < 0 and _steady.size() > 6: pick = _steady.size() - 1   # (never due - the numbers out of step: shown anyway)
	if pick < 0: return
	var f: Array = _steady[pick]
	_steady = _steady.slice(pick + 1)
	_show(f[1], f[2], f[3], f[4])


# The pictures that have come, taken the way that suits (HOW A PICTURE IS TAKEN): `playing` - a visitor's hands on it.
func take(playing: bool) -> bool:
	if not playing: _heavy = false   # (put down: tried again the next time)
	if playing and same_frame and period <= 1 and play_wait and not _heavy:
		steady_ticks = 0
		_base = 0
		var t0 := Time.get_ticks_usec()
		var got := receive(PLAY_WAIT_USEC)
		_wait_us += Time.get_ticks_usec() - t0
		_wait_n += 1
		if _wait_n >= 120:
			var most := (0.0 if heavy_test else WAIT_SHARE) * 1000000.0 / maxf(30.0, _hz)
			if float(_wait_us) / _wait_n > most:
				_heavy = true
				print("exhibit: %s - waited for %.1f ms a frame (a frame is %.1f): a heavy one, its pictures taken a frame later" % [game_id, _wait_us / 1000.0 / _wait_n, 1000.0 / maxf(30.0, _hz)])
			_wait_us = 0
			_wait_n = 0
		return got
	_wait_us = 0
	_wait_n = 0
	var base := 1 if playing else 2
	if base != _base or steady_ticks < base:   # (played / put down: from the least again)
		_base = base
		steady_ticks = base
		_due_n = 0
		_miss_n = 0
		_clean = 0
		_late_n = 0
		_late_slow = 0
	var any := receive(STRAGGLER_WAIT_USEC if playing else 0)
	if _late_n >= 120:
		if _late_slow <= 1 and steady_ticks > base:
			steady_ticks -= 1
			_due_n = 0
			_miss_n = 0
			_clean = 0
		_late_n = 0
		_late_slow = 0
	if _due:
		_due_n += 1
		if _missed: _miss_n += 1
		if _due_n >= 120:
			if _miss_n > 3 and steady_ticks < STEADY_MOST:
				steady_ticks += 1
				_clean = 0
			elif _miss_n == 0:
				_clean += 1
				if _clean >= 2 and steady_ticks > base:
					steady_ticks -= 1
					_clean = 0
			else:
				_clean = 0
			_due_n = 0
			_miss_n = 0
	return any


# Takes the pictures that have come; with wait_usec > 0 waits that long for the one made from the last tick.
# True: a new picture (and state) is here.
func receive(wait_usec: int) -> bool:
	if not connected: return false
	if steady_ticks == 0 and not _steady.is_empty():   # (steady just turned off: the newest waiting shown now)
		var f: Array = _steady.back()
		_steady.clear()
		_show(f[1], f[2], f[3])
	var t0 := Time.get_ticks_usec()
	var got := false
	var any := false
	# steady with a wait: the picture due now (the one after the last come, `period` ticks on) - waited for if its
	# time is here and it hasn't come; nothing due, no wait
	var want := seq if steady_ticks == 0 else (_last_fseq + period if _last_fseq + period <= seq - steady_ticks else -1)
	if hold_pictures: want = -1   # (held: everything come taken, the newest kept)
	# (a miss counts only while pictures are coming: not before the first, nor across a load or a pause)
	_due = steady_ticks > 0 and want >= 0 and _last_fseq >= 0 and seq - _last_fseq <= 8
	while true:
		if _reader == null: tcp.poll()
		var fseq := _take_frame()
		if fseq >= 0: any = true
		if want >= 0 and fseq >= want:
			got = true
			# (2026-12-26, Space Giraffe at a full 60 from its helper: every picture came 3 ticks after its own, for good -
			# one taken a frame, the two that had once come together never caught up.) Further behind than the steady
			# wait asks: the ones already here taken too, the newest due shown (_steady_show).
			if seq - fseq <= steady_ticks or no_catch_up: break
			wait_usec = 0
		if steady_ticks > 0 and want < 0: wait_usec = 0
		if fseq < 0:
			if tcp.get_status() != StreamPeerTCP.STATUS_CONNECTED: break
			if wait_usec <= 0 or Time.get_ticks_usec() - t0 > wait_usec: break
			OS.delay_usec(50)
	if wait_usec > 0:
		if got:
			stat_same += 1
			stat_rt.append((Time.get_ticks_usec() - t0) / 1000.0)
			if stat_rt.size() > 600: stat_rt.pop_front()
		else:
			stat_late += 1
	_missed = _due and not got
	if steady_ticks > 0: _steady_show()
	return any


func stats_text() -> String:
	var sorted := stat_rt.duplicate()
	sorted.sort()
	var med: float = sorted[sorted.size() / 2] if sorted.size() > 0 else 0.0
	var p95: float = sorted[int(sorted.size() * 0.95)] if sorted.size() > 0 else 0.0
	var total := maxi(1, stat_same + stat_late)
	return "%s: %s   pad to picture: median %.2f ms, 95%% under %.2f ms   the game's own work %.2f ms   same-frame pictures %.1f%% (%d late)" % [
		game_id, "linked" if connected else "waiting for the game", med, p95, stat_work_us / 1000.0,
		100.0 * stat_same / total, stat_late]


func close() -> void:
	if not asleep and (steam_exe != "" or reap_exe != ""): Starter.reap(steam_exe.get_file() if steam_exe != "" else reap_exe)
	_launched()
	if crt != null:
		crt.queue_free()
		crt = null
	_reader_end()
	tcp.disconnect_from_host()
