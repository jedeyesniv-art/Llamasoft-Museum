extends Control
# THE MUSEUM'S BACK MENU (owner 2026-12-16): Back on the pad (or Esc) while walking. Up / down chooses, left / right
# changes a setting, A (Enter, Space) does it, B (Backspace, Esc) goes back a page / closes.
#   Resume - Warp to a room (main.gd warp_places: every part, for testing) - Test areas (the stands: the iPad, Neon
#   as a cloud, the holodeck, the VLM in depth; Esc there comes back here) - Options - Quit the museum.
# Options are kept in <userdata>/museum_settings.cfg: the window (windowed / fullscreen / borderless fullscreen, its
# size), the 3D picture's
# resolution, the effects (high / medium / low), the pad's and the mouse's look up / down, the text size, the stats line.

const WINDOW_SIZES := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160)]
const STANDS := [
	["The iPad (the Minotaur games)", "res://ipad_stand.tscn"],
	["Neon as a cloud", "res://neon_stand.tscn"],
	["The holodeck (Minotaur Rescue VR; the Polybius cabinet needs Steam running)", "res://takeover_stand.tscn"],
	["The VLM in depth (its stand)", "res://vlm_depth.tscn"],
]

var main: Node
var is_open := false
var page := "main"
var sel := 0
var places: Array = []              # [name, feet, yaw, pitch]
var cfg := ConfigFile.new()
var cfg_path := ""
# the settings
var fullscreen := false              # (not windowed: display_mode 1 or 2)
# The window: 0 windowed, 1 fullscreen (Godot's exclusive: the museum kept over Steam's notes, owner 2026-12-17),
# 2 borderless fullscreen (Godot's plain fullscreen, as it first was: no keeping on top - its border drew old-style
# when that switched - so Steam's "launching" note may come up over the walk now and then: the menu says so)
var display_mode := 0
const DISPLAY_NAMES := ["Windowed", "Fullscreen", "Borderless fullscreen"]
const BORDERLESS_NOTE := "Borderless: Steam's \"launching\" note may now and then show over the museum as a game starts"
var size_i := 2
var scale_pct := 100
var effects := 2                    # 2 high, 1 medium, 0 low (main.gd set_effects)
var invert_pad := true              # (the owner's way: "I play invert")
var invert_mouse := false
var text_pct := 100
var stats_on := false

var dim: ColorRect
var box: VBoxContainer
var title: Label
var rows: Array[Label] = []
var hint: Label
var held := {}
var repeat_at := 0.0


func setup(main_: Node, userdata: String) -> void:
	main = main_
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	centre.add_child(box)
	title = _label(Color(1.0, 0.85, 0.45))
	box.add_child(title)
	for i in 14:
		var l := _label(Color(0.8, 0.8, 0.8))
		box.add_child(l)
		rows.append(l)
	hint = _label(Color(0.55, 0.55, 0.6))
	box.add_child(hint)
	visible = false
	cfg_path = userdata.path_join("museum_settings.cfg")
	_load()
	apply()


func _label(colour: Color) -> Label:
	var l := Label.new()
	l.add_theme_color_override("font_color", colour)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _load() -> void:
	if cfg.load(cfg_path) != OK: return
	fullscreen = cfg.get_value("display", "fullscreen", fullscreen)
	display_mode = clampi(cfg.get_value("display", "display_mode", 1 if fullscreen else 0), 0, 2)
	fullscreen = display_mode != 0
	size_i = clampi(cfg.get_value("display", "window_size", size_i), 0, WINDOW_SIZES.size() - 1)
	scale_pct = clampi(cfg.get_value("display", "resolution_3d", scale_pct), 50, 100)
	effects = clampi(cfg.get_value("display", "effects", effects), 0, 2)
	invert_pad = cfg.get_value("controls", "invert_pad", invert_pad)
	invert_mouse = cfg.get_value("controls", "invert_mouse", invert_mouse)
	text_pct = clampi(cfg.get_value("view", "text_size", text_pct), 75, 200)
	stats_on = cfg.get_value("view", "stats", stats_on)


func _save() -> void:
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.set_value("display", "display_mode", display_mode)
	cfg.set_value("display", "window_size", size_i)
	cfg.set_value("display", "resolution_3d", scale_pct)
	cfg.set_value("display", "effects", effects)
	cfg.set_value("controls", "invert_pad", invert_pad)
	cfg.set_value("controls", "invert_mouse", invert_mouse)
	cfg.set_value("view", "text_size", text_pct)
	cfg.set_value("view", "stats", stats_on)
	DirAccess.make_dir_recursive_absolute(cfg_path.get_base_dir())
	cfg.save(cfg_path)


# The settings into the museum (at start, and after each change).
func apply() -> void:
	if not main.hands_off:   # (a test run keeps its window as it was started)
		var want := full_mode() if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want: DisplayServer.window_set_mode(want)
		if not fullscreen and DisplayServer.window_get_size() != WINDOW_SIZES[size_i]:
			DisplayServer.window_set_size(WINDOW_SIZES[size_i])
			var screen := DisplayServer.screen_get_usable_rect()
			DisplayServer.window_set_position(screen.position + (screen.size - WINDOW_SIZES[size_i]) / 2)
	get_viewport().scaling_3d_scale = scale_pct / 100.0
	main.set_effects(effects)
	main.invert_pad = invert_pad
	main.invert_mouse = invert_mouse
	main.show_stats = stats_on
	main.set_text_scale(text_pct / 100.0)
	var big := int(34.0 * text_pct / 100.0 * maxf(1.0, get_viewport().get_visible_rect().size.y / 1080.0))   # (the window's height: 4K reads as 1080p)
	title.add_theme_font_size_override("font_size", int(big * 1.3))
	for l in rows: l.add_theme_font_size_override("font_size", big)
	hint.add_theme_font_size_override("font_size", int(big * 0.7))


func open() -> void:
	is_open = true
	visible = true
	page = "main"
	sel = 0
	held.clear()
	held["a"] = true   # (the press that opened it is not also a choice)
	held["b"] = true
	_draw_rows()


func close() -> void:
	is_open = false
	visible = false


# Esc (main.gd's key events) - one page back, or closed.
func back() -> void:
	if page == "main": close()
	else:
		page = "main"
		sel = 0
		_draw_rows()


# The fullscreen this menu means (F11 too): exclusive, or the plain (borderless) one.
func full_mode() -> int:
	return DisplayServer.WINDOW_MODE_FULLSCREEN if display_mode == 2 else DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


func _items() -> Array:
	match page:
		"warp":
			var list := []
			for p in places: list.append(p[0])
			return list + ["Back"]
		"test":
			var list := []
			for s in STANDS: list.append(s[0])
			return list + ["Back"]
		"options":
			return [
				"Display:  < %s >" % DISPLAY_NAMES[display_mode],
				"Window size:  < %d x %d >%s" % [WINDOW_SIZES[size_i].x, WINDOW_SIZES[size_i].y, "  (windowed)" if fullscreen else ""],
				"3D resolution:  < %d%% >" % scale_pct,
				"Effects:  < %s >" % ["Low", "Medium", "High"][effects],
				"Pad look up / down:  < %s >" % ("Inverted" if invert_pad else "Normal"),
				"Mouse look up / down:  < %s >" % ("Inverted" if invert_mouse else "Normal"),
				"Text size:  < %d%% >" % text_pct,
				"Stats (F3):  < %s >" % ("On" if stats_on else "Off"),
				"Back"]
	return ["Resume", "Warp to a room  >", "Test areas  >", "Options  >", "Quit the museum"]


func _draw_rows() -> void:
	var items := _items()
	sel = clampi(sel, 0, items.size() - 1)
	title.text = {"main": "THE MUSEUM", "warp": "WARP TO A ROOM", "test": "TEST AREAS", "options": "OPTIONS"}[page]
	for i in rows.size():
		rows[i].visible = i < items.size()
		if i >= items.size(): continue
		rows[i].text = ("> " + items[i]) if i == sel else items[i]
		rows[i].add_theme_color_override("font_color", Color(1, 1, 1) if i == sel else Color(0.62, 0.62, 0.66))
	hint.text = "Up / down: choose      Left / right: change      A (Enter): do it      B (Esc): back"
	if page == "options" and sel == 0 and display_mode == 2: hint.text = BORDERLESS_NOTE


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


func update(d: int) -> void:
	var ax := Input.get_joy_axis(d, JOY_AXIS_LEFT_X) if d >= 0 else 0.0
	var ay := Input.get_joy_axis(d, JOY_AXIS_LEFT_Y) if d >= 0 else 0.0
	var pad := func(b: int) -> bool: return d >= 0 and Input.is_joy_button_pressed(d, b)
	var up := _press("up", pad.call(JOY_BUTTON_DPAD_UP) or ay < -0.6 or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W), true)
	var down := _press("down", pad.call(JOY_BUTTON_DPAD_DOWN) or ay > 0.6 or Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S), true)
	var left := _press("left", pad.call(JOY_BUTTON_DPAD_LEFT) or ax < -0.6 or Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A), true)
	var right := _press("right", pad.call(JOY_BUTTON_DPAD_RIGHT) or ax > 0.6 or Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D), true)
	var a := _press("a", pad.call(JOY_BUTTON_A) or Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_SPACE))
	var b := _press("b", pad.call(JOY_BUTTON_B) or pad.call(JOY_BUTTON_BACK) or Input.is_key_pressed(KEY_BACKSPACE))
	var n := _items().size()
	if up: sel = posmod(sel - 1, n)
	if down: sel = posmod(sel + 1, n)
	if b:
		back()
		return
	if page == "options" and (left or right or a):
		_change(sel, -1 if left else 1)
	elif a:
		_do(sel)
	if is_open: _draw_rows()


func _change(i: int, by: int) -> void:
	match i:
		0:
			display_mode = posmod(display_mode + by, 3)
			fullscreen = display_mode != 0
		1: size_i = posmod(size_i + by, WINDOW_SIZES.size())
		2: scale_pct = clampi(scale_pct + by * 10, 50, 100)
		3: effects = clampi(effects + by, 0, 2)
		4: invert_pad = not invert_pad
		5: invert_mouse = not invert_mouse
		6: text_pct = clampi(text_pct + by * 25, 75, 200)
		7: stats_on = not stats_on
		8:
			if by > 0: back()
			return
	_save()
	apply()


func _do(i: int) -> void:
	match page:
		"main":
			match i:
				0: close()
				1:
					places = main.warp_places()
					page = "warp"
					sel = 0
				2:
					page = "test"
					sel = 0
				3:
					page = "options"
					sel = 0
				4: main.get_tree().quit()
		"warp":
			if i >= places.size():
				back()
				return
			close()
			main.warp_to(places[i])
		"test":
			if i >= STANDS.size():
				back()
				return
			close()
			main.go_stand(STANDS[i][1])
	if is_open: _draw_rows()
