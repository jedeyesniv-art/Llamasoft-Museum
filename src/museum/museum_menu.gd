extends Control
# THE MUSEUM'S BACK MENU (owner 2026-12-16; rebuilt in the overhaul, 2026-12-17: "improve our Back menu visually and
# functionally. Visual options should have a section ... FSR2 and the ability to lock the framerate ... keep the warp
# options but trim them to one per major area"). Back on the pad (or Esc) while walking.
#   Up / down chooses, left / right changes a setting, A (Enter, Space) does it, B (Backspace, Esc) goes back a page.
#   Resume - Warp (one place per major area) - Options (Display, Graphics, Controls, Sound, Interface) - Credits - Quit.
#   --x=stands adds "Test areas" (the stands: the iPad, Neon as a cloud, the holodeck, the VLM in depth).
# Drawn by hand (_draw) with the UI kit (ui.gd): a column down the left, the walk still seen beside it; every item has
# a line saying what it does. The settings are kept in <userdata>/museum_settings.cfg.

const Paths := preload("res://paths.gd")
const Ui := preload("res://ui.gd")
const Exhibit := preload("res://exhibit.gd")

const WINDOW_SIZES := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160)]
const STANDS := [
	["The iPad (the Minotaur games)", "res://ipad_stand.tscn"],
	["Neon as a cloud", "res://neon_stand.tscn"],
	["The holodeck (Minotaur Rescue VR; the Polybius cabinet needs Steam running)", "res://takeover_stand.tscn"],
	["The VLM in depth (its stand)", "res://vlm_depth.tscn"],
]
# The warps: one per major area - [the name shown, its place in main.gd warp_places (the tests' --x=warpN keep all)]
const WARPS := [
	["THE BIRTH OF LLAMASOFT", 0], ["YAK GOES TO PERU", 4], ["16 BIT EVOLUTION", 6], ["TEMPEST ZONE", 8],
	["VLM2 TUNNEL", 11], ["IN YOUR HANDS", 14], ["COMFY COUCH YEARS", 16], ["SPACE HATS 4 ALL", 18],
	["LOST ARCADE", 24], ["THE VR HOLODECK", 23],
]   # (the spaces' real titles, owner 2026-12-22: the same on the room boards - docs/museum/BOARDS.md)
const DISPLAY_NAMES := ["Windowed", "Fullscreen", "Borderless fullscreen"]
const BORDERLESS_NOTE := "Borderless: Steam's \"launching\" note may now and then show over the museum as a game starts."
const FPS_LIMITS := [0, 30, 60, 90, 120, 144, 165, 240]
const PRESET_NAMES := ["Low", "Medium", "High", "Ultra", "Custom"]
const GI_NAMES := ["Off", "On", "High"]
const AA_NAMES := ["Off", "MSAA 2x", "MSAA 4x", "TAA", "FXAA"]
const UPSCALE_NAMES := ["Off", "FSR 1", "FSR 2"]
const TITLES := {"main": "Paused", "warp": "Warp", "test": "Test areas", "options": "Options", "display": "Display",
	"graphics": "Graphics", "controls": "Controls", "sound": "Sound", "interface": "Interface", "vr": "VR headset", "credits": "Credits"}
const PARENT := {"warp": "main", "test": "main", "credits": "main", "options": "main", "display": "options", "graphics": "options",
	"controls": "options", "sound": "options", "interface": "options", "vr": "options"}


# A graphics preset (0 low .. 3 ultra): what main.gd apply_graphics takes, less the 3D scale.
static func preset(level: int) -> Dictionary:
	match clampi(level, 0, 3):
		0: return {"gi": 0, "ao": false, "glow": false, "haze": false, "shadows": false, "reflections": false, "aa": 0, "upscale": 0, "scale": 100}
		1: return {"gi": 0, "ao": true, "glow": true, "haze": false, "shadows": true, "reflections": false, "aa": 4, "upscale": 0, "scale": 100}
		2: return {"gi": 1, "ao": true, "glow": true, "haze": true, "shadows": true, "reflections": true, "aa": 1, "upscale": 0, "scale": 100}
	return {"gi": 2, "ao": true, "glow": true, "haze": true, "shadows": true, "reflections": true, "aa": 2, "upscale": 0, "scale": 100}


var main: Node
var is_open := false
var page := "main"
var sel := 0
var back_sel := {}                  # the row to come back to, by page
var places: Array = []              # main.gd's warp_places: [name, feet, yaw, pitch]
var cfg := ConfigFile.new()
var cfg_path := ""
var pad := -1                       # the pad that has the menu (its glyphs)
var shown := 0.0                    # 0 .. 1: sliding in
# the settings
var fullscreen := true               # (not windowed: display_mode 1 or 2; fullscreen from the first start - owner
                                     # 2026-12-20: a first start windowed at 1920 x 1080 was a black screen on the Deck)
# The window: 0 windowed, 1 fullscreen (Godot's exclusive: the museum kept over Steam's notes, owner 2026-12-17),
# 2 borderless fullscreen (Godot's plain fullscreen, as it first was: no keeping on top - its border drew old-style
# when that switched - so Steam's "launching" note may come up over the walk now and then: the menu says so)
var display_mode := 1
var size_i := 2
var vsync := true
var fps_limit := 0
var preset_i := 2
var gfx := preset(2)
var invert_pad := false             # (a fresh install looks the usual way - owner 2026-12-22; the owner's own setting is saved)
var invert_mouse := false
# THE LOOK (owner 2026-12-23): how fast the stick and the mouse turn the head (100 = as the museum was tuned), and the
# view's height while walking, in degrees on a 16:9 screen (main.gd fov_base; a seat or a game keeps its own framing)
var look_pad := 100
var look_mouse := 100
var stick_dead := 20   # (% of a full push that does nothing: main.gd stick)
var fov := 72
var master := 100
var text_pct := 150 if OS.get_name() == "Android" else 100   # (a phone: ui.gd big)
var stats_on := false
var prompts_on := true
var controls_seen := false          # the controls card was shown and dismissed (controls_card.gd: once, on a fresh save)
const LEAVE_NAMES := ["Hold Back", "L3", "L3 twice"]
var leave_by := 0                   # how a game is left (ui.gd leave_by, main.gd _leave_step)
var play_wait := true               # (a played game's picture in the same frame: Exhibit.play_wait)
# THE ZONE'S LIGHT MACHINE (owner 2026-12-21: the Tempest Zone ~20 fps on the Steam Deck - which part costs it?): off,
# room4.gd never starts vlm.exe and the dome stands still. A way to measure it on the Deck in one walk (the
# performance log marks the Zone's lines "VLM off").
var zone_vlm := true
# IN A HEADSET (vr.gd)
const VR_TURNS := [30, 45, 0]
const VR_PACES := ["Slow", "Normal", "Fast"]
var vr_turn := 30                   # degrees a push; 0: smoothly
var vr_edges := true
var vr_pace := 1
var auto_scale := true               # AUTOMATIC RESOLUTION (auto_res.gd); off on the Steam Deck unless asked for: tuned at a fixed 85%

var held := {}
var repeat_at := 0.0


func setup(main_: Node, userdata: String) -> void:
	main = main_
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	# (the Deck keeps its own: a play folder synced between a PC and a Deck - the owner's, by Syncthing - would else
	# share one, the Deck's Low settings on the PC and the PC's High on the Deck)
	cfg_path = settings_path(userdata, main.tries)
	lighter = Paths.small_films   # (as it is, for a file without it or a first start; _load: the file's)
	_load()
	apply()


# The Steam Deck (Steam tells its games: SteamDeck=1; --x=deck in tests): a first start there - no settings saved
# yet - starts from what suits it: Medium at 85 % 3D resolution (owner 2026-12-21: "looking and running well"; Low at
# 65 % the day before), and a played game's picture taken as it comes (the museum never waits for it: with the wait,
# Gridrunner played at 35 fps).
# THE DECK IS HELD TO 60 (owner 2026-12-21: "a rule for Steam Deck mode, capped at 60 for simplicity and overhead"): the
# frame limit there is 60 unless the visitor picks another, and the menu warns of any other. A file from before the
# rule (no "deck_rule") is brought to 60 once. How the hold is done: main.gd _museum_rate.
const DECK_FPS := 60
# A PHONE'S PACE (2026-12-31: 39.5 C after two walks, and slower for it): 30 a second to start with, or 60. The games keep their own
# speed at both (their sound timed over the link: the same).
const PHONE_PACES := {30: "Cooler: 30 fps", 60: "Smoother: 60 fps"}
const DECK_FPS_NOTE := "The Steam Deck is best at 60. Other limits can make games uneven or the wrong speed, and use more battery."
# A PHONE (Android; tests: --x=phone) is a Deck with less memory: all of the above, but Low at 50 % to start from.
static func on_phone(tries: Array) -> bool:
	return OS.get_name() == "Android" or tries.has("phone")
static func on_deck(tries: Array) -> bool:
	return OS.get_environment("SteamDeck") == "1" or tries.has("deck") or on_phone(tries)


static func settings_path(userdata: String, tries: Array) -> String:
	return userdata.path_join("museum_settings_deck.cfg" if on_deck(tries) else "museum_settings.cfg")


# THE LIGHTER MUSEUM (owner 2026-12-22: the Deck's own fixes offered to any PC, "regardless of Graphics preset"): the
# small films (paths.gd), Neon every other picture and with fewer layers in the void (room6.gd THE DECK'S CLOUD), the
# arcade's other cabinets still while one is played, the bedroom's sky and Tempest 2000 in smaller windows. On for the
# Deck unless turned off there; a slow PC's first start turns it on (first_start.gd). The films and rooms are made
# with it, so a change counts from the next start (main.gd reads it before them: lighter_saved).
var lighter := false


static func lighter_saved(path: String, tries: Array) -> bool:
	var c := ConfigFile.new()
	c.load(path)
	return c.get_value("graphics", "lighter", on_deck(tries))


# A first start's findings (first_start.gd), kept as the settings.
func first_choice(preset_: int, lighter_: bool) -> void:
	preset_i = preset_
	gfx = preset(preset_)
	lighter = lighter or lighter_
	_save()
	apply()


func _load() -> void:
	if cfg.load(cfg_path) != OK:
		if on_deck(main.tries):
			preset_i = 1
			gfx = preset(1)
			gfx.scale = 85
			if on_phone(main.tries):
				preset_i = 0
				gfx = preset(0)
				gfx.scale = 50
				fps_limit = 30
			fps_limit = DECK_FPS
			play_wait = false
			auto_scale = false
			_save()
		return
	fullscreen = cfg.get_value("display", "fullscreen", fullscreen)
	display_mode = clampi(cfg.get_value("display", "display_mode", 1 if fullscreen else 0), 0, 2)
	fullscreen = display_mode != 0
	size_i = clampi(cfg.get_value("display", "window_size", size_i), 0, WINDOW_SIZES.size() - 1)
	vsync = cfg.get_value("display", "vsync", vsync)
	fps_limit = cfg.get_value("display", "fps_limit", fps_limit)
	if not fps_limit in FPS_LIMITS: fps_limit = 0
	if on_deck(main.tries) and not cfg.get_value("display", "deck_rule", false): fps_limit = DECK_FPS
	if on_phone(main.tries) and (not cfg.get_value("display", "phone_pace", false) or not PHONE_PACES.has(fps_limit)): fps_limit = 30
	# (the settings before the overhaul: Effects low / medium / high, the 3D resolution under "display")
	preset_i = clampi(cfg.get_value("graphics", "preset", cfg.get_value("display", "effects", 2)), 0, 4)
	if preset_i < 4: gfx = preset(preset_i)
	else:
		for k in gfx.keys(): gfx[k] = cfg.get_value("graphics", k, gfx[k])
	gfx.upscale = clampi(cfg.get_value("graphics", "upscale", 0), 0, 2)
	gfx.scale = clampi(cfg.get_value("graphics", "scale", cfg.get_value("display", "resolution_3d", 100)), 50, 100)
	invert_pad = cfg.get_value("controls", "invert_pad", invert_pad)
	invert_mouse = cfg.get_value("controls", "invert_mouse", invert_mouse)
	look_pad = clampi(cfg.get_value("controls", "look_pad", look_pad), 30, 250)
	look_mouse = clampi(cfg.get_value("controls", "look_mouse", look_mouse), 30, 250)
	stick_dead = clampi(cfg.get_value("controls", "stick_dead", stick_dead), 5, 50)
	fov = clampi(cfg.get_value("view", "fov", fov), 56, 92)
	master = clampi(cfg.get_value("sound", "master", master), 0, 100)
	text_pct = clampi(cfg.get_value("view", "text_size", text_pct), 75, 200)
	stats_on = cfg.get_value("view", "stats", stats_on)
	prompts_on = cfg.get_value("view", "prompts", prompts_on)
	controls_seen = cfg.get_value("view", "controls_seen", false)
	leave_by = clampi(cfg.get_value("controls", "leave_by", leave_by), 0, LEAVE_NAMES.size() - 1)
	play_wait = cfg.get_value("controls", "play_wait", play_wait)
	zone_vlm = cfg.get_value("graphics", "zone_vlm", zone_vlm)
	lighter = cfg.get_value("graphics", "lighter", on_deck(main.tries))
	auto_scale = cfg.get_value("graphics", "auto_scale", not on_deck(main.tries))
	vr_turn = cfg.get_value("vr", "turn", vr_turn)
	if not vr_turn in VR_TURNS: vr_turn = 30
	vr_edges = cfg.get_value("vr", "edges", vr_edges)
	vr_pace = clampi(cfg.get_value("vr", "pace", vr_pace), 0, 2)


func deck_held() -> bool:
	return on_deck(main.tries) and fps_limit == DECK_FPS


func _save() -> void:
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.set_value("display", "display_mode", display_mode)
	cfg.set_value("display", "window_size", size_i)
	cfg.set_value("display", "vsync", vsync)
	cfg.set_value("display", "fps_limit", fps_limit)
	if on_deck(main.tries): cfg.set_value("display", "deck_rule", true)
	if on_phone(main.tries): cfg.set_value("display", "phone_pace", true)
	cfg.set_value("graphics", "preset", preset_i)
	for k in gfx.keys(): cfg.set_value("graphics", k, gfx[k])
	cfg.set_value("controls", "invert_pad", invert_pad)
	cfg.set_value("controls", "invert_mouse", invert_mouse)
	cfg.set_value("controls", "look_pad", look_pad)
	cfg.set_value("controls", "look_mouse", look_mouse)
	cfg.set_value("controls", "stick_dead", stick_dead)
	cfg.set_value("view", "fov", fov)
	cfg.set_value("sound", "master", master)
	cfg.set_value("view", "text_size", text_pct)
	cfg.set_value("view", "stats", stats_on)
	cfg.set_value("view", "prompts", prompts_on)
	cfg.set_value("view", "controls_seen", controls_seen)
	cfg.set_value("controls", "leave_by", leave_by)
	cfg.set_value("controls", "play_wait", play_wait)
	cfg.set_value("graphics", "zone_vlm", zone_vlm)
	cfg.set_value("graphics", "lighter", lighter)
	cfg.set_value("graphics", "auto_scale", auto_scale)
	cfg.set_value("vr", "turn", vr_turn)
	cfg.set_value("vr", "edges", vr_edges)
	cfg.set_value("vr", "pace", vr_pace)
	DirAccess.make_dir_recursive_absolute(cfg_path.get_base_dir())
	cfg.save(cfg_path)


# The settings into the museum (at start, and after each change).
func apply() -> void:
	if not main.hands_off:   # (a test run keeps its window and its pace as it was started)
		var want := full_mode() if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want: DisplayServer.window_set_mode(want)
		if not fullscreen and DisplayServer.window_get_size() != WINDOW_SIZES[size_i]:
			DisplayServer.window_set_size(WINDOW_SIZES[size_i])
			var screen := DisplayServer.screen_get_usable_rect()
			DisplayServer.window_set_position(screen.position + (screen.size - WINDOW_SIZES[size_i]) / 2)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
		# (the Deck's 60: only held here if the Deck itself doesn't - main.gd _museum_rate)
		Engine.max_fps = 0 if deck_held() else fps_limit
	main.apply_graphics(gfx)
	main.invert_pad = invert_pad
	main.invert_mouse = invert_mouse
	main.look_pad = look_pad / 100.0
	main.look_mouse = look_mouse / 100.0
	main.stick_dead = stick_dead / 100.0
	main.fov_walk = float(fov)
	main.show_stats = stats_on
	main.set_text_scale(text_pct / 100.0)
	main.prompt.modulate.a = 1.0 if prompts_on else 0.0
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(master / 100.0, 0.0001)))
	AudioServer.set_bus_mute(0, master == 0)
	Exhibit.master = master / 100.0
	Exhibit.play_wait = play_wait
	Ui.leave_by = leave_by
	queue_redraw()


# The controls card dismissed: never by itself again.
func saw_controls() -> void:
	if controls_seen: return
	controls_seen = true
	_save()


func open() -> void:
	is_open = true
	visible = true
	page = "main"
	sel = 0
	shown = 0.0
	held.clear()
	held["a"] = true   # (the press that opened it is not also a choice)
	held["b"] = true
	queue_redraw()


func close() -> void:
	is_open = false
	visible = false


# Esc (main.gd's key events) - one page back, or closed.
func back() -> void:
	if page == "main":
		close()
		return
	page = PARENT.get(page, "main")
	sel = back_sel.get(page, 0)
	queue_redraw()


func _go(to: String) -> void:
	back_sel[page] = sel
	page = to
	if to == "credits": _credits_read()
	sel = 0
	queue_redraw()


# The fullscreen this menu means (F11 too): exclusive, or the plain (borderless) one.
func full_mode() -> int:
	return DisplayServer.WINDOW_MODE_FULLSCREEN if display_mode == 2 else DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


func _on(b: bool) -> String:
	return "On" if b else "Off"


# The page's rows: [id, label, value ("" = none: an action or a way in), what it does].
func _items() -> Array:
	match page:
		"credits": return []   # (words, not rows: _draw_credits)
		"warp":
			var list := []
			for w in WARPS: list.append(["warp", w[0], "", "Go straight there."])
			return list
		"test":
			var list := []
			for s in STANDS: list.append(["stand", s[0], "", "A test area on its own; Esc there comes back."])
			return list
		"options":
			var vr_row := [["vr", "VR headset", "", "Turning, and the darkened edges while walking."]] if main.vr != null else []
			return vr_row + [
				["display", "Display", "", "How often the picture is drawn." if on_phone(main.tries) else "The window, vertical sync, the frame limit."],
				["graphics", "Graphics", "", "Lighting, shadows, anti-aliasing, upscaling."],
				["controls", "Controls", "", "Look speed, field of view, the game picture's lag."],
				["sound", "Sound", "", "The master volume."],
				["interface", "Interface", "", "Text size, prompts, the stats line."]]
		"display":
			if on_phone(main.tries):
				return [["fps", "Pace", PHONE_PACES.get(fps_limit, ""), "Cooler keeps the phone cooler and its battery longer; Smoother draws twice as often. The games run at their own speed either way."]]
			return [
				["mode", "Display mode", DISPLAY_NAMES[display_mode], BORDERLESS_NOTE if display_mode == 2 else "Fullscreen keeps the museum in front while a Steam game starts."],
				["size", "Window size", "%d x %d" % [WINDOW_SIZES[size_i].x, WINDOW_SIZES[size_i].y], "The window's size when windowed." if not fullscreen else "Used when windowed."],
				["vsync", "Vertical sync", _on(vsync), "Each frame waits for the screen: no tearing."],
				["fps", "Frame limit", "Off" if fps_limit == 0 else "%d fps" % fps_limit, DECK_FPS_NOTE if on_deck(main.tries) else "The most frames a second. The games keep their own speed at any limit."]]
		"graphics":
			var fsr2: bool = gfx.upscale == 2
			return [
				["preset", "Quality", PRESET_NAMES[preset_i], "Low for an old PC; Medium for a Steam Deck; High is how the museum is meant to look; Ultra adds finer bounced light."],
				["lighter", "Lighter museum", _on(lighter) + ("" if lighter == Paths.small_films else " (next start)"), "Smaller films, a simpler Neon and arcade cabinets that rest while you play: easier on the processor, at any quality. Changes the next time the museum starts."],
				["gi", "Global illumination", GI_NAMES[gfx.gi], "Light bounces: a lamp warms its wall, a screen lights its room. The biggest change to how real it looks."],
				["shadows", "Shadows", _on(gfx.shadows), "Lamps throw shadows. Off, light also passes through walls."],
				["ao", "Ambient occlusion", _on(gfx.ao), "Soft shade where surfaces meet."],
				["glow", "Glow", _on(gfx.glow), "Bright screens and lamps bloom."],
				["reflections", "Reflections", _on(gfx.reflections), "Shiny floors mirror what is on screen."],
				["haze", "Haze", _on(gfx.haze), "Fog that catches light beams (the Tempest Zone, the drum)."],
				["aa", "Anti-aliasing", "FSR 2's own" if fsr2 else AA_NAMES[gfx.aa], "Smooths edges. FSR 2 does its own." if fsr2 else "Smooths edges. MSAA is the sharpest; TAA and FXAA cost less."],
				["upscale", "Upscaling", UPSCALE_NAMES[gfx.upscale], "Draws the 3D picture smaller and scales it up: FSR 1 is quick, FSR 2 is sharper and steadier. At 100% FSR 2 is anti-aliasing only."],
				["scale", "3D resolution", "%d%%" % gfx.scale, "The 3D picture's size before upscaling. The games' own screens stay sharp."],
				["auto_scale", "Automatic resolution", _on(auto_scale), "Lowers the 3D resolution for a moment when the graphics card can't keep up, and raises it again after."],
				["zone_vlm", "Tempest Zone light machine", _on(zone_vlm), "The Virtual Light Machine over the Zone's dome, a program of its own. Off, the dome stands still: lighter on a Steam Deck."]]
		"controls":
			var look := [] if main.vr != null else [   # (a headset has its own turning and its own view)
				["look_pad", "Pad look speed", "%d%%" % look_pad, "How fast the right stick turns you."],
				["look_mouse", "Mouse look speed", "%d%%" % look_mouse, "How fast the mouse turns you."],
				["fov", "Field of view", "%d degrees" % fov, "How much you see as you walk, top to bottom: 72 is the museum's own. Games and seats keep their own view."]]
			return look + [
				["stick_dead", "Stick dead zone", "%d%%" % stick_dead, "How far a stick moves before you walk or turn. Raise it if you drift. The games keep their own."],
				["leave_by", "Leave a game", LEAVE_NAMES[leave_by], "Hold Back: a tap still opens the game's own menu. L3: a click of the left stick, easy to do by accident. L3 twice: two quick clicks."],
				["invert_pad", "Pad look up / down", "Inverted" if invert_pad else "Normal", "Which way the right stick looks."],
				["invert_mouse", "Mouse look up / down", "Inverted" if invert_mouse else "Normal", "Which way the mouse looks."],
				["show_controls", "Museum controls", "", "What the museum's own buttons do, on one page."],
				["play_wait", "Game picture", "Least lag" if play_wait else "Smoothest", "Least lag: the museum waits for each picture of the game you play. Smoothest: it never waits, a frame behind - best on a Steam Deck."]]
		"sound":
			return [["master", "Master volume", "%d%%" % master, "The museum and every game in it."]]
		"vr":
			return [
				["vr_turn", "Turning", "Smooth" if vr_turn == 0 else "%d degree steps" % vr_turn, "Steps are easier on the stomach."],
				["vr_edges", "Darken the edges while walking", _on(vr_edges), "Helps if walking makes you feel unwell."],
				["vr_pace", "Walking speed", VR_PACES[vr_pace], "Slower is more comfortable."]]
		"interface":
			return [
				["text", "Text size", "%d%%" % text_pct, "Prompts, panels and this menu."],
				["prompts", "Prompts", _on(prompts_on), "The line that says what a button does when you are near something."],
				["stats", "Stats (F3)", _on(stats_on), "Frame rate and timings, top left."]]
	var m := [["resume", "Resume", "", "Back to the walk."], ["warp", "Warp", "", "Jump to any area of the museum."]]
	if main.tries.has("stands"): m.append(["test", "Test areas", "", "The stands, each on its own."])
	m.append(["options", "Options", "", "Display, graphics, controls, sound."])
	m.append(["credits", "Credits", "", "Who made the games, the museum, and everything in it."])
	m.append(["quit", "Quit the museum", "", "Back to the Collection, or the desktop."])
	return m


# A button's press, once (held: no repeat); up / down / left / right repeat while held.
func _press(name: String, now: bool, repeats := false) -> bool:
	var was: bool = held.get(name, false)
	held[name] = now
	if now and not was:
		repeat_at = Time.get_ticks_msec() / 1000.0 + 0.4
		return true
	if repeats and now and Time.get_ticks_msec() / 1000.0 >= repeat_at:
		repeat_at = Time.get_ticks_msec() / 1000.0 + 0.09
		return true
	return false


# Sliding in (and drawn every frame while open: a test run opens it without the pad's update).
func _process(delta: float) -> void:
	if not is_open: return
	shown = minf(1.0, shown + delta * 7.0)
	queue_redraw()


func update(d: int) -> void:
	pad = d
	var ax := Input.get_joy_axis(d, JOY_AXIS_LEFT_X) if d >= 0 else 0.0
	var ay := Input.get_joy_axis(d, JOY_AXIS_LEFT_Y) if d >= 0 else 0.0
	var btn := func(b: int) -> bool: return d >= 0 and Input.is_joy_button_pressed(d, b)
	var up := _press("up", btn.call(JOY_BUTTON_DPAD_UP) or ay < -0.6 or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W), true)
	var down := _press("down", btn.call(JOY_BUTTON_DPAD_DOWN) or ay > 0.6 or Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S), true)
	var left := _press("left", btn.call(JOY_BUTTON_DPAD_LEFT) or ax < -0.6 or Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A), true)
	var right := _press("right", btn.call(JOY_BUTTON_DPAD_RIGHT) or ax > 0.6 or Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D), true)
	var a := _press("a", btn.call(JOY_BUTTON_A) or Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_SPACE))
	var b := _press("b", btn.call(JOY_BUTTON_B) or btn.call(JOY_BUTTON_BACK) or Input.is_key_pressed(KEY_BACKSPACE))
	if page == "credits":
		var by := (ay if absf(ay) > 0.2 else 0.0) + (1.0 if held.down and ay < 0.2 else 0.0) - (1.0 if held.up and ay > -0.2 else 0.0)
		credits_at = clampf(credits_at + by * 900.0 * get_process_delta_time(), 0.0, credits_max)
		if b: back()
		queue_redraw()
		return
	var items := _items()
	var n := items.size()
	if up: sel = posmod(sel - 1, n)
	if down: sel = posmod(sel + 1, n)
	if b:
		back()
		return
	if n > 0:
		var it: Array = items[clampi(sel, 0, n - 1)]
		if it[2] != "" and (left or right or a): _change(it[0], -1 if left else 1)
		elif a: _do(sel)
	queue_redraw()


func _custom() -> void:
	preset_i = 4


func _change(id: String, by: int) -> void:
	match id:
		"mode":
			display_mode = posmod(display_mode + by, 3)
			fullscreen = display_mode != 0
		"size": size_i = posmod(size_i + by, WINDOW_SIZES.size())
		"vsync": vsync = not vsync
		"fps" when on_phone(main.tries): fps_limit = 90 - fps_limit   # (30 or 60)
		"fps": fps_limit = FPS_LIMITS[posmod(FPS_LIMITS.find(fps_limit) + by, FPS_LIMITS.size())]
		"preset":
			preset_i = posmod(mini(preset_i, 3) + by, 4) if preset_i < 4 else (2 if by > 0 else 1)
			var keep_up: int = gfx.upscale
			var keep_scale: int = gfx.scale
			gfx = preset(preset_i)
			gfx.upscale = keep_up       # (the preset is about the picture's quality: the upscaling stays as chosen)
			gfx.scale = keep_scale
		"gi":
			gfx.gi = posmod(gfx.gi + by, 3)
			_custom()
		"shadows", "ao", "glow", "reflections", "haze":
			gfx[id] = not gfx[id]
			_custom()
		"aa":
			if gfx.upscale != 2:
				gfx.aa = posmod(gfx.aa + by, AA_NAMES.size())
				_custom()
		"upscale": gfx.upscale = posmod(gfx.upscale + by, 3)
		"scale": gfx.scale = clampi(gfx.scale + by * 5, 50, 100)
		"invert_pad": invert_pad = not invert_pad
		"invert_mouse": invert_mouse = not invert_mouse
		"look_pad": look_pad = clampi(look_pad + by * 10, 30, 250)
		"look_mouse": look_mouse = clampi(look_mouse + by * 10, 30, 250)
		"stick_dead": stick_dead = clampi(stick_dead + by * 5, 5, 50)
		"fov": fov = clampi(fov + by * 2, 56, 92)
		"master": master = clampi(master + by * 5, 0, 100)
		"text": text_pct = clampi(text_pct + by * 25, 75, 200)
		"prompts": prompts_on = not prompts_on
		"leave_by": leave_by = posmod(leave_by + by, LEAVE_NAMES.size())
		"play_wait": play_wait = not play_wait
		"zone_vlm": zone_vlm = not zone_vlm
		"lighter": lighter = not lighter
		"auto_scale": auto_scale = not auto_scale
		"stats": stats_on = not stats_on
		"vr_turn": vr_turn = VR_TURNS[posmod(VR_TURNS.find(vr_turn) + by, VR_TURNS.size())]
		"vr_edges": vr_edges = not vr_edges
		"vr_pace": vr_pace = posmod(vr_pace + by, VR_PACES.size())
	_save()
	apply()


# Row i of the page, done (A; the tests' --x=menuN does row N of the first page).
func _do(i: int) -> void:
	var items := _items()
	if i < 0 or i >= items.size(): return
	var id: String = items[i][0]
	match id:
		"resume": close()
		"quit": main.get_tree().quit()
		"warp":
			if page == "main":
				places = main.warp_places()
				_go("warp")
			else:
				close()
				main.warp_to(places[WARPS[i][1]])
				main._say(WARPS[i][0], 2.5)   # (the space's title, not the place's working name)
		"stand":
			close()
			main.go_stand(STANDS[i][1])
		"test", "options", "display", "graphics", "controls", "sound", "interface", "vr": _go(id)
		"credits":
			_go("credits")
		"show_controls":
			close()
			main.controls_card.open()
	queue_redraw()


# ------------------------------------------------------------------------------------------------- the credits
# The launcher's own page (res/credits.txt, beside the programs): "# ", "## ", "### " headings, "- " points, the rest
# paragraphs, their lines joined. credits_at: how far down, in 1080ths of the window's height.
var credits: Array = []             # [kind, words]: "h1" "h2" "h3" "li" "p"
var credits_at := 0.0
var credits_max := 0.0


func _credits_read() -> void:
	credits_at = 0.0
	if not credits.is_empty(): return
	var open_now := false   # (the block above still takes lines)
	for line in FileAccess.get_file_as_string(Paths.at("build/credits.txt")).replace("\r", "").split("\n"):
		var t := line.strip_edges()
		var kind := "h3" if t.begins_with("### ") else "h2" if t.begins_with("## ") else "h1" if t.begins_with("# ") else "li" if t.begins_with("- ") else "p"
		if t == "": open_now = false
		elif kind == "p" and open_now: credits[-1][1] += " " + t
		else:
			if kind != "h1": credits.append([kind, t if kind == "p" else t.substr(t.find(" ") + 1)])   # (h1: the page's own title)
			open_now = kind == "p" or kind == "li"
	if credits.is_empty(): credits = [["p", "credits.txt is missing beside the Collection's programs."]]


func wheel(by: float) -> void:
	if page == "credits": credits_at = clampf(credits_at + by * 90.0, 0.0, credits_max)


func _draw_credits(left: float, u: float, view: Vector2) -> void:
	var wide := minf(1000.0 * u, view.x - left - 80.0 * u)
	var top := 300.0 * u
	var foot := 950.0 * u
	var y := top - credits_at * u
	for c in credits:
		var h: bool = c[0].begins_with("h")
		var f: Font = Ui.weight(600 if h else 400)
		var fs := int((30 if c[0] == "h2" else 22 if c[0] == "h3" else 20) * u)
		var x := left + (24.0 * u if c[0] == "li" else 0.0)
		var w := wide - (x - left)
		if h: y += (34.0 if c[0] == "h2" else 14.0) * u
		var tall := f.get_multiline_string_size(c[1], HORIZONTAL_ALIGNMENT_LEFT, w, fs).y
		if y + tall > top - 40.0 * u and y < foot + 40.0 * u:
			if c[0] == "li": draw_rect(Rect2(left + 4.0 * u, y + tall * 0.0 + fs * 0.62, 5.0 * u, 5.0 * u), Ui.ACCENT)
			draw_multiline_string(f, Vector2(x, y + f.get_ascent(fs)), c[1], HORIZONTAL_ALIGNMENT_LEFT, w, fs, -1, Ui.ACCENT if c[0] == "h3" else Ui.TEXT if h else Ui.DIM)
		y += tall + (12.0 if c[0] != "li" else 8.0) * u
	credits_max = maxf(0.0, (y - foot) / u + credits_at + 20.0)
	# (the head and the foot over the words, and how far down it is)
	var dark := Color(0.02, 0.02, 0.03)
	draw_rect(Rect2(0, 0, view.x, top - 20.0 * u), dark)
	draw_rect(Rect2(0, foot, view.x, view.y - foot), dark)
	if credits_max > 0.0:
		var track := foot - top
		var k := track / (track + credits_max * u)
		draw_rect(Rect2(left + wide + 26.0 * u, top, 3.0 * u, track), Color(Ui.DIM, 0.2))
		draw_rect(Rect2(left + wide + 26.0 * u, top + (track - track * k) * credits_at / credits_max, 3.0 * u, track * k), Ui.ACCENT)


# ------------------------------------------------------------------------------------------------- the picture
# Everything in 1080ths of the window's height, times the text size.
func _draw() -> void:
	if not is_open: return
	var view := get_viewport_rect().size
	var u := view.y / 1080.0 * (0.85 + 0.15 * text_pct / 100.0) * Ui.big
	var ease := 1.0 - pow(1.0 - shown, 3.0)
	var x0 := (-40.0 + 40.0 * ease) * u
	var ps := Ui.playstation(pad)
	# the walk dimmed a little, a dark column down the left fading out to the right
	draw_rect(Rect2(Vector2.ZERO, view), Color(0, 0, 0, 0.3 * ease))
	var solid := 640.0 * u
	var fade := 1100.0 * u
	var dark := Color(0.02, 0.02, 0.03, 0.94 * ease)
	draw_rect(Rect2(0, 0, solid, view.y), dark)
	draw_polygon(PackedVector2Array([Vector2(solid, 0), Vector2(fade, 0), Vector2(fade, view.y), Vector2(solid, view.y)]),
		PackedColorArray([dark, Color(dark, 0.0), Color(dark, 0.0), dark]))
	var left := x0 + 110.0 * u
	var right := x0 + 700.0 * u
	var white := Color(Ui.TEXT, ease)
	var dim := Color(Ui.DIM, ease)
	var accent := Color(Ui.ACCENT, ease)
	if page == "credits":
		draw_rect(Rect2(Vector2.ZERO, view), Color(0.02, 0.02, 0.03))
		_draw_credits(left, u, view)
	# the head: the museum's name small, the page's large; the way here above it
	var brand := "LLAMASOFT MUSEUM"
	var trail := ""
	var p := page
	while PARENT.has(p):
		p = PARENT[p]
		if p != "main": trail = TITLES[p].to_upper() + "   /   " + trail
	draw_string(Ui.weight(600), Vector2(left, 150.0 * u), brand if trail == "" else trail.trim_suffix("   /   "), HORIZONTAL_ALIGNMENT_LEFT, -1, int(15 * u), accent)
	draw_string(Ui.weight(300), Vector2(left - 3.0 * u, 215.0 * u), TITLES[page], HORIZONTAL_ALIGNMENT_LEFT, -1, int(56 * u), white)
	draw_rect(Rect2(left, 245.0 * u, 44.0 * u, 2.0 * u), accent)
	# the rows
	var items := _items()
	sel = clampi(sel, 0, maxi(0, items.size() - 1))
	var row := 52.0 * u
	if items.size() > 11: row = 46.0 * u
	var y := 320.0 * u
	for i in items.size():
		var it: Array = items[i]
		var on := i == sel
		var f := Ui.weight(600 if on else 400)
		var fs := int(25 * u)
		if on: draw_rect(Rect2(left - 26.0 * u, y - 21.0 * u, 3.0 * u, 28.0 * u), accent)
		draw_string(f, Vector2(left, y), it[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, white if on else dim)
		if it[2] != "":
			var vw := f.get_string_size(it[2], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(f, Vector2(right - vw, y), it[2], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, white if on else dim)
			if on:   # (the arrows: left / right changes it)
				var ay := y - 8.5 * u
				var k := 6.0 * u
				draw_polyline(PackedVector2Array([Vector2(right - vw - 16.0 * u, ay - k), Vector2(right - vw - 16.0 * u - k, ay), Vector2(right - vw - 16.0 * u, ay + k)]), accent, 2.0 * u, true)
				draw_polyline(PackedVector2Array([Vector2(right + 16.0 * u, ay - k), Vector2(right + 16.0 * u + k, ay), Vector2(right + 16.0 * u, ay + k)]), accent, 2.0 * u, true)
		elif on and not it[0] in ["resume", "quit", "warp", "stand", "show_controls"] or (on and it[0] == "warp" and page == "main"):
			var ay := y - 8.5 * u   # (a way in: a small arrow)
			var k := 6.0 * u
			draw_polyline(PackedVector2Array([Vector2(right - k, ay - k), Vector2(right, ay), Vector2(right - k, ay + k)]), dim, 2.0 * u, true)
		y += row
	# the foot: what the chosen row does, then the buttons
	if items.size() > 0:
		draw_multiline_string(Ui.weight(400), Vector2(left, 920.0 * u), items[sel][3], HORIZONTAL_ALIGNMENT_LEFT, 590.0 * u, int(18 * u), 3, dim)
	var parts := ["a", "Change" if items.size() > 0 and items[sel][2] != "" else "Select", "b", "Back" if page != "main" else "Resume"]
	if page == "credits": parts = ["b", "Back"]
	if pad < 0: parts = ["Esc: back", "Arrows, wheel: up and down"] if page == "credits" else ["Enter", "Esc: back", "Arrows: choose and change"]
	Ui.hints(self, Vector2(left, 1010.0 * u), 18.0 * u, parts, ps, dim)
