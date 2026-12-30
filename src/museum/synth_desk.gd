extends Node
# A ROOM'S LIGHTSYNTH DESK (owner 2026-12-19: "give these controls to our other zones"): what the Tempest Zone's panel
# needs of a room, for any room - the panel itself (zone_panel.gd, the tabs the room names), the room's LOOK (what the
# visitor set: kept while they are there, SAVED for good in <museum's folder>\<name>.cfg, RESET to the room's own),
# and its MUSIC (music_player.gd: the music box's albums, the room's own tune, or the PC's own sound).
# The room gives: tabs ("vlm", "vlm2", "neon", "room", "music"), defaults (the look as the museum has it - with
# "music": 0, "album": "", "track": 0), rows for its tabs, and what to do when something is set:
#   on_set(key, value)       a setting changed (tell the lightsynth)
#   on_pick(which, cell)     an effect chosen in a grid (which: 0 the VLM, 1 VLM-2, 2 Neon)
#   now_of(which) -> int     the effect on now, as the grid's cell (-1: not known)
#   on_random(which)         Y: one at random
#   on_reset()               RESET: every setting told again
# and each frame calls update(delta, here, music_level). main.gd finds the desk by `synth` (X: synth_can /
# synth_begin; B: synth_end). The Tempest Zone (room4.gd) is its own desk, from before this was a module.

const ZonePanel := preload("res://zone_panel.gd")
const MusicPlayer := preload("res://music_player.gd")

var main: Node
var box: Node
var panel: ZonePanel
var panel_kind: GDScript = ZonePanel   # (the holodeck's: theatre_strip.gd, one of its kind; set before setup)
var player: Node
var who := ""
var tabs: Array = []
var room_title := "The room"
var rows := {}                      # a tab's own setting rows: {"room": [[key, name, values, names], ...], "neon": ...}
var defaults := {}
var look := {}
var saved_look := {}
var look_is_saved := false
var cfg_path := ""
var synth := false                  # the panel's mode is on
var synth_sel := 9                  # the tab up: 0 the VLM, 1 VLM-2, 2 Neon, 9 another
var synth_pad: Array = [0, [0, 0, 0, 0, 0, 0]]
var full_pad := false               # (the card hidden: the whole pad is the lightsynth's, not the d-pad and Y alone)
var prompt := ""
var vlm2_count := 0
var neon_count := 0
var own_name: Array = ["", ""]      # the room's own music: [album, track]
var can: Callable                   # (p) -> bool: the panel may open here
var on_set: Callable
var on_pick: Callable
var now_of: Callable
var on_random: Callable
var on_reset: Callable
var vlm2_on: Callable               # () -> bool: VLM-2 is the one the pad plays now (its triggers: vlm2_hands.gd)
var vlm2_said: Callable             # () -> int: ... what they have on (Vlm2Hands.on)
var first_tab := 0                  # (where synth_begin opens the panel)
var _was_here := false
var _pc := false


func setup(main_: Node, box_: Node, name_: String, userdata: String, tabs_: Array, defaults_: Dictionary) -> void:
	main = main_
	box = box_
	who = name_
	tabs = tabs_
	defaults = defaults_
	look = defaults.duplicate()
	saved_look = defaults.duplicate()
	cfg_path = userdata.path_join(name_ + ".cfg")
	var cfg := ConfigFile.new()
	if cfg.load(cfg_path) == OK and cfg.has_section("look"):
		for k in defaults:
			var v: Variant = cfg.get_value("look", k, defaults[k])
			look[k] = str(v) if defaults[k] is String else int(v)
		saved_look = look.duplicate()
		look_is_saved = true
	player = MusicPlayer.new()
	player.box = box
	add_child(player)
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	panel = panel_kind.new()
	layer.add_child(panel)
	panel.setup(self)


# ------------------------------------------------------------------------------------------------- the panel's side

func panel_tabs() -> Array:
	return tabs


func tab_rows(kind: String) -> Array:
	return rows.get(kind, [])


func look_set(key: String, value: int) -> void:
	look[key] = value
	if on_set.is_valid(): on_set.call(key, value)


func pick(which: int, cell: int) -> void:
	if on_pick.is_valid(): on_pick.call(which, cell)


func vlm_now() -> int:
	return int(now_of.call(0)) if now_of.is_valid() else -1


func vlm2_now() -> int:
	return int(now_of.call(1)) if now_of.is_valid() else -1


func vlm2_plays() -> bool:
	return vlm2_on.is_valid() and bool(vlm2_on.call())


func vlm2_hands_on() -> int:
	return int(vlm2_said.call()) if vlm2_said.is_valid() else -1


func neon_now() -> int:
	return int(now_of.call(2)) if now_of.is_valid() else -1


func synth_show(which: int) -> void:
	synth_sel = which


func synth_random() -> void:
	if on_random.is_valid(): on_random.call(synth_sel)


func look_dirty() -> bool:
	return look != saved_look


func look_save() -> void:
	saved_look = look.duplicate()
	look_is_saved = true
	var cfg := ConfigFile.new()
	for k in look: cfg.set_value("look", k, look[k])
	cfg.save(cfg_path)


func look_reset() -> void:
	look = defaults.duplicate()
	saved_look = look.duplicate()
	look_is_saved = false
	if FileAccess.file_exists(cfg_path): DirAccess.remove_absolute(cfg_path)
	if on_reset.is_valid(): on_reset.call()


func music_pick(id: String, n: int) -> void:
	look.album = id
	look.track = n
	look.music = 0


func music_pc() -> void:
	look.music = 1


func music_now() -> Array:
	return player.now()


func music_title() -> Array:
	if int(look.music) == 1: return ["The PC's sound", "Listening"]
	return player.title(own_name)


func music_random() -> void:
	if box.albums.is_empty(): return
	var now: Array = player.now()
	var a: Dictionary = box.album(now[0]) if now[0] != "" else {}
	if a.is_empty(): a = box.albums[randi() % box.albums.size()]
	var n: int = randi() % a.tracks.size()
	if a.tracks.size() > 1 and a.id == now[0] and n == int(now[1]): n = (n + 1) % a.tracks.size()
	music_pick(a.id, n)


# ------------------------------------------------------------------------------------------------- main.gd's side

func synth_can(p: Vector3) -> bool:
	return not synth and can.is_valid() and can.call(p)


func synth_begin() -> void:
	synth = true
	synth_pad = [0, [0, 0, 0, 0, 0, 0]]
	panel.open(first_tab)


func synth_end() -> void:
	synth = false
	synth_pad = [0, [0, 0, 0, 0, 0, 0]]
	synth_sel = 9
	panel.close()


# ------------------------------------------------------------------------------------------------- the lightsynths' side

# A Neon that changes preset by the clock (the void's and the holodeck's tab).
const NEON_ROWS := [["neon_auto", "Change preset", [0, 30, 60, 120, 300], ["As Neon has it", "Every 30 s", "Every minute", "Every 2 minutes", "Every 5 minutes"]]]


# The look as each program's command line (vlm.exe, vlm2.exe); ear: the file it hears ("pc" / "": the PC's sound).
func vlm_args(ear: String) -> PackedStringArray:
	var auto := int(look.vlm_auto)
	var a := PackedStringArray(["--set=show_names=0", "--set=auto_fx=" + ("beats" if auto >= 9999 else str(auto)),
		"--set=auto_order=" + ("next" if int(look.vlm_order) == 1 else "random"),
		"--set=music_gain=%.2f" % (int(look.vlm_gain) / 100.0)])
	if int(look.vlm_effect) >= 0:
		a.append("--set=fx_bank=%d" % (int(look.vlm_effect) / 9))
		a.append("--set=fx_effect=%d" % (int(look.vlm_effect) % 9 + 1))
	if ear != "" and ear != "pc": a.append("--music=" + ear.replace("/", "\\"))
	return a


func vlm2_args() -> PackedStringArray:
	return PackedStringArray(["--set=auto_change=" + ["off", "music", "timer"][clampi(int(look.vlm2_auto), 0, 2)],
		"--set=auto_seconds=%d" % int(look.vlm2_seconds),
		"--set=auto_order=" + ("next" if int(look.vlm2_order) == 1 else "random"),
		"--set=beat_detect=%d" % int(look.vlm2_beat)])


# A setting told to its lightsynth while it runs (null: not there).
func tell(vlm: Object, vlm2: Object, key: String, value: int) -> void:
	var c: int = {"vlm_auto": 2, "vlm_order": 3, "vlm_gain": 4, "vlm2_auto": 2, "vlm2_seconds": 3, "vlm2_order": 6, "vlm2_beat": 4}.get(key, 0)
	var e: Object = vlm2 if key.begins_with("vlm2") else vlm
	if c > 0 and e != null: e.command(c, value)


func tell_all(vlm: Object, vlm2: Object) -> void:
	for key in ["vlm_auto", "vlm_order", "vlm_gain", "vlm2_auto", "vlm2_seconds", "vlm2_order", "vlm2_beat"]: tell(vlm, vlm2, key, int(look[key]))


# ------------------------------------------------------------------------------------------------- the room's side

# The lightsynths hear the PC's own sound (the music here silent).
func pc() -> bool:
	return int(look.music) == 1


# Each frame. here: the visitor is in this room's part; level: the room's music as it would have it now, 0 .. 1.
# Returns true when the look went back to the saved one (the visitor left with unsaved changes): tell the lightsynths.
func update(delta: float, here: bool, level: float) -> bool:
	var back := false
	if _was_here and not here:
		if synth: synth_end()
		if look != saved_look:
			look = saved_look.duplicate()
			back = true
	_was_here = here
	_tests()
	player.album = str(look.album)
	player.first = int(look.track)
	player.step(delta, 0.0 if pc() else level)
	box.listen(pc() and here, who)
	return back


# (tests: --x=<name>_panelN - the panel opened at frame 300 on its tab N; <name>_pickN - a cell of its grid picked; <name>_music - a track picked at 420, the
# PC's sound at 900; <name>_log - a line every two seconds)
var _frames := 0
func _tests() -> void:
	_frames += 1
	for t in tabs.size():
		if main.tries.has("%s_panel%d" % [who, t]) and _frames == 300 and synth_can(main.player_pos):
			synth_begin()
			panel._go_tab(t)
	if main.tries.has(who + "_music"):
		if _frames == 420: music_pick("polybius", 3)
		if _frames == 900: music_pc()
	for t in tabs.size():   # (<name>_pickN: cell 37 of tab N's grid picked at 420)
		if main.tries.has("%s_pick%d" % [who, t]) and _frames == 420: pick(int(ZonePanel.WHICH.get(tabs[t], 0)), 37)
	if main.tries.has(who + "_log") and _frames % 120 == 0:
		print("%s: now vlm %d vlm2 %d neon %d" % [who, vlm_now(), vlm2_now(), neon_now()])
		print("%s: frame %d  panel %s tab %d  can %s  look %s  music %s track %d of %d level %.2f path '%s'  vlm2 %d neon %d" % [who, _frames, str(synth), panel.tab,
			str(synth_can(main.player_pos)), str(look), str(music_title()), player.track, player.tracks.size(), player.level(), player.path.get_file(), vlm2_count, neon_count])


func close() -> void:
	player.close()
