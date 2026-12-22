# ABOUT A GAME (owner 2026-12-22: "when we're standing on a game's trigger circle, let's use a button to view the same
# text we have in the launcher ... Y ... a portrait style popup in the museum colourway style showing our per-game
# text"): the tile's own text - docs/games/<tile>.md, in a play folder the Collection's games\ - as the launcher's
# List view shows it (src/games_text.cpp: About, How to play, Controls, Versions, In this collection; never To check
# or Sources; a Controls line with a {BUTTON} only while a pad was used last, a "Keyboard:" line only while the
# keyboard was). A card in the Collection's colours: the rust band with its scanlines, cream words on a dark panel,
# the walk blurred behind it (backdrop.gdshader). The stick scrolls; Y / B / L3 closes.
# main.gd: has(tile) says whether there is a text; open(tile); update(pad, delta) while is_open.
extends Control

const Ui := preload("res://ui.gd")
const Paths := preload("res://paths.gd")

const SHOWN := ["About", "How to play", "Controls", "Versions", "In this collection"]
const RUST := Color(0.62, 0.22, 0.07)      # the key art's field (tools/steam_art.py)
const RUST_LINE := Color(0.5, 0.17, 0.05)
const PANEL := Color(0.075, 0.07, 0.07, 0.97)
const CREAM := Color(0.96, 0.93, 0.86)
const W := 660.0                           # in 1080ths of the view's height
const H := 960.0
const HEAD := 170.0
const FOOT := 62.0
const PAD := 44.0

var is_open := false
var text_scale := 1.0     # (the menu's text size)
var _shown := 0.0
var _title := ""
var _line := ""           # under the title: the year, the machines
var _by := ""
var _blocks: Array = []   # [kind, text]: "h" a part's heading, "s" a small heading, "p" a paragraph, "b" a bullet
var _rows: Array = []     # laid out: [y, x, size, text, colour, font]
var _laid_for := ""       # what the rows were laid out for (the size, pad or keys)
var _height := 0.0
var _scroll := 0.0
var _held := {}
var _back: ColorRect
var _clip: Control
var _page: Control
static var _have := {}


static func file_of(tile: String) -> String:
	var f := Paths.collection().path_join("games").path_join(tile + ".md") if Paths.exported() else Paths.repo().path_join("docs/games").path_join(tile + ".md")
	return f if FileAccess.file_exists(f) else ""


static func has(tile: String) -> bool:
	if tile == "": return false
	if not _have.has(tile): _have[tile] = file_of(tile) != ""
	return _have[tile]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_back = ColorRect.new()
	_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.show_behind_parent = true
	var m := ShaderMaterial.new()
	m.shader = load("res://backdrop.gdshader")
	m.set_shader_parameter("blur", 2.5)
	m.set_shader_parameter("dim", 0.45)
	_back.material = m
	add_child(_back)
	_clip = Control.new()
	_clip.clip_contents = true
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_clip)
	_page = Control.new()
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.draw.connect(_draw_page)
	_clip.add_child(_page)


# Markdown's marks a reader shouldn't see; the texts' stick names as the kit's.
static func _plain(s: String) -> String:
	return s.replace("**", "").replace("`", "").replace("{LS}", "{STICK}").replace("{RS}", "{RSTICK}")


func _read(tile: String) -> bool:
	var f := FileAccess.open(file_of(tile), FileAccess.READ)
	if f == null: return false
	_title = tile
	_line = ""
	_by = ""
	_blocks = []
	var parts := {}
	var head := ""
	var year := ""
	var machines := ""
	for raw in f.get_as_text().replace("\r", "").split("\n"):
		if raw.begins_with("# ") and head == "": _title = raw.substr(2).strip_edges()
		elif raw.begins_with("## "):
			head = raw.substr(3).strip_edges()
			parts[head] = []
		elif head != "": parts[head].append(raw)
		elif raw.begins_with("- year:"): year = raw.get_slice(":", 1).strip_edges()
		elif raw.begins_with("- machines:"): machines = raw.substr(raw.find(":") + 1).strip_edges()
		elif raw.begins_with("- by:"): _by = raw.substr(raw.find(":") + 1).strip_edges()
	_line = " \u00b7 ".join([year, machines].filter(func(s): return s != ""))
	for name in SHOWN:
		if not parts.has(name): continue
		var blocks := []
		var cur := ""
		var kind := "p"
		for raw in parts[name] + [""]:   # (an empty line ends the last block too)
			var t: String = raw.strip_edges()
			var indented: bool = raw.length() > 0 and (raw[0] == " " or raw[0] == "\t")
			if t == "" or (raw.begins_with("- ")) or (kind == "b" and not indented):   # the block so far is whole
				if cur != "": blocks.append([kind, _plain(cur)])
				cur = ""
				kind = "p"
			if t == "": continue
			if raw.begins_with("- "):                                   # a bullet (at the line's start)
				kind = "b"
				cur = t.substr(2)
			elif cur == "" and t.ends_with(":") and t.length() < 60:    # a small heading
				blocks.append(["s", _plain(t.trim_suffix(":"))])
			else: cur += ("" if cur == "" else " ") + t                 # a paragraph's line, a bullet's continuation
		if blocks.is_empty() or (blocks.size() == 1 and blocks[0][1] == "None."): continue
		_blocks.append(["h", name])
		_blocks.append_array(blocks)
	return true


func open(tile: String) -> bool:
	if not _read(tile): return false
	is_open = true
	visible = true
	_shown = 0.0
	_scroll = 0.0
	_laid_for = ""
	for n in ["y", "b", "l3", "a", "e", "esc"]: _held[n] = true   # (the press that opened it is not one here)
	queue_redraw()
	return true


func _process(delta: float) -> void:
	if not is_open: return
	_shown = move_toward(_shown, 1.0, delta / 0.2)
	queue_redraw()
	_page.queue_redraw()   # (asked for here: from inside _draw it is not heard)


func close() -> void:
	is_open = false
	visible = false


func _unit() -> float:
	return get_viewport_rect().size.y / 1080.0


# The card's place.
func _card() -> Rect2:
	var u := _unit()
	var v := get_viewport_rect().size
	return Rect2((v.x - W * u) / 2.0, (v.y - H * u) / 2.0, W * u, H * u)


func _press(name: String, down: bool) -> bool:
	var was: bool = _held.get(name, false)
	_held[name] = down
	return down and not was


# The pad (d < 0: none) and the keys, once a frame while it is open.
func update(d: int, delta: float) -> void:
	var btn := func(b: int) -> bool: return d >= 0 and Input.is_joy_button_pressed(d, b)
	var shut := _press("y", btn.call(JOY_BUTTON_Y) or Input.is_key_pressed(KEY_Y))
	shut = _press("b", btn.call(JOY_BUTTON_B) or Input.is_key_pressed(KEY_BACKSPACE)) or shut
	shut = _press("l3", btn.call(JOY_BUTTON_LEFT_STICK)) or shut
	shut = _press("a", btn.call(JOY_BUTTON_A)) or shut
	shut = _press("e", Input.is_key_pressed(KEY_E)) or shut
	if shut:
		close()
		return
	var move := 0.0
	if d >= 0:
		for axis in [JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_Y]:
			var v := Input.get_joy_axis(d, axis)
			if absf(v) > 0.2 and absf(v) > absf(move): move = v
		if btn.call(JOY_BUTTON_DPAD_DOWN): move = 1.0
		if btn.call(JOY_BUTTON_DPAD_UP): move = -1.0
	if Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S): move = 1.0
	if Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W): move = -1.0
	_scroll += move * absf(move) * 1100.0 * _unit() * delta
	queue_redraw()


# The mouse's wheel (main.gd's _unhandled_input hands it over while this is open).
func wheel(steps: float) -> void:
	_scroll += steps * 90.0 * _unit()
	queue_redraw()


# A line of the text: its words as they are written, its buttons the GAME's - so always the pad's glyphs (the museum's
# own keys would be wrong for it; ui.gd line is for prompts: it starts a button's words with a capital). Its width.
static func _glyph_line(c: CanvasItem, at: Vector2, size: float, s: String, colour: Color, font: Font, draw: bool) -> float:
	var x := at.x
	var fs := int(size)
	for p in Ui.parse(s):
		if p[0]:
			var g := size * 0.86
			if draw: Ui.glyph(c, Vector2(x, at.y), g, p[1], Ui.ps, colour)
			x += Ui.glyph_width(g, p[1], Ui.ps)
		else:
			if draw: c.draw_string(font, Vector2(x, at.y + fs * 0.36), p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, colour)
			x += font.get_string_size(p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	return x - at.x


# s in lines no wider than `width` (its buttons measured as they are drawn).
func _wrap(s: String, size: float, width: float, font: Font) -> PackedStringArray:
	var out := PackedStringArray()
	var cur := ""
	for word in s.split(" ", false):
		var tried := word if cur == "" else cur + " " + word
		if cur != "" and _glyph_line(self, Vector2.ZERO, size, tried, CREAM, font, false) > width:
			out.append(cur)
			cur = word
		else: cur = tried
	if cur != "": out.append(cur)
	return out


# The rows of the body, from the blocks (again when the size or the pad / keys change).
func _lay_out() -> void:
	var u := _unit()
	var k := 0.85 + 0.15 * text_scale
	var key := "%f %f %s" % [u, k, str(Ui.keyboard)]
	if key == _laid_for: return
	_laid_for = key
	_rows = []
	var width := (W - PAD * 2.0 - 14.0) * u
	var size := 19.5 * u * k
	var step := size * 1.5
	var y := 0.0
	var controls := false
	var pending_small: Array = []   # a small heading waits for something under it
	for b in _blocks:
		var kind: String = b[0]
		var text: String = b[1]
		if kind == "h":
			controls = text == "Controls"
			pending_small = []
			y += (0.0 if _rows.is_empty() else 26.0 * u * k)
			_rows.append([y, 0.0, 13.5 * u * k, text.to_upper(), Ui.ACCENT, Ui.weight(650), true])
			y += 34.0 * u * k
			continue
		if kind == "s":
			pending_small = [text]
			continue
		if controls and kind == "b":   # the pad's lines or the keyboard's: one or the other
			if text.begins_with("Keyboard:"):
				if not Ui.keyboard: continue
			elif text.contains("{") and Ui.keyboard: continue
		if not pending_small.is_empty():
			y += 6.0 * u * k
			_rows.append([y, 0.0, size * 0.92, pending_small[0], Color(CREAM, 0.62), Ui.weight(600), false])
			y += step
			pending_small = []
		var indent := 20.0 * u * k if kind == "b" else 0.0
		var lines := _wrap(text, size, width - indent, Ui.weight(420))
		for i in lines.size():
			_rows.append([y, indent, size, lines[i], CREAM, Ui.weight(420), false, kind == "b" and i == 0])
			y += step
		y += (5.0 if kind == "b" else 13.0) * u * k
	_height = y


func _draw() -> void:
	if not is_open: return
	var u := _unit()
	var e := smoothstep(0.0, 1.0, _shown)
	(_back.material as ShaderMaterial).set_shader_parameter("k", e)
	_lay_out()
	var card := _card()
	card.position.y += (1.0 - e) * 18.0 * u
	modulate.a = 1.0
	# the panel, the band over it
	var body := StyleBoxFlat.new()
	body.bg_color = Color(PANEL, PANEL.a * e)
	body.set_corner_radius_all(int(10.0 * u))
	body.shadow_color = Color(0, 0, 0, 0.5 * e)
	body.shadow_size = int(26.0 * u)
	draw_style_box(body, card)
	var band := StyleBoxFlat.new()
	band.bg_color = Color(RUST, e)
	band.corner_radius_top_left = int(10.0 * u)
	band.corner_radius_top_right = int(10.0 * u)
	var head := Rect2(card.position, Vector2(card.size.x, HEAD * u))
	draw_style_box(band, head)
	var gap := maxf(3.0, round(4.0 * u))   # (its scanlines, as the key art's)
	var ly := head.position.y + 10.0 * u
	while ly < head.end.y:
		draw_rect(Rect2(head.position.x, ly, head.size.x, maxf(1.0, gap * 0.4)), Color(RUST_LINE, 0.75 * e))
		ly += gap
	var left := card.position.x + PAD * u
	var cream := Color(CREAM, e)
	var tsize := 44.0
	var tf := Ui.weight(700)
	while tsize > 24.0 and tf.get_string_size(_title, HORIZONTAL_ALIGNMENT_LEFT, -1, int(tsize * u)).x > card.size.x - PAD * 2.0 * u: tsize -= 2.0
	draw_string(tf, Vector2(left, head.position.y + 84.0 * u), _title, HORIZONTAL_ALIGNMENT_LEFT, -1, int(tsize * u), cream)
	draw_string(Ui.weight(600), Vector2(left, head.position.y + 120.0 * u), _line, HORIZONTAL_ALIGNMENT_LEFT, card.size.x - PAD * 2.0 * u, int(16.0 * u), cream)
	draw_string(Ui.weight(450), Vector2(left, head.position.y + 146.0 * u), _by, HORIZONTAL_ALIGNMENT_LEFT, card.size.x - PAD * 2.0 * u, int(14.5 * u), Color(CREAM, 0.8 * e))
	# the body (clipped: _draw_page), its scroll
	var top := head.end.y + 26.0 * u
	var bottom := card.end.y - FOOT * u
	_clip.position = Vector2(card.position.x, top)
	_clip.size = Vector2(card.size.x, bottom - top)
	_clip.modulate.a = e
	var most := maxf(0.0, _height - _clip.size.y)
	_scroll = clampf(_scroll, 0.0, most)
	_page.position = Vector2(PAD * u, 0.0)   # (the rows are drawn moved by the scroll: a page moved far up drew nothing)
	if most > 0.0:   # (where one is in it)
		var track := Rect2(card.end.x - 18.0 * u, top, 3.0 * u, bottom - top)
		draw_rect(track, Color(CREAM, 0.1 * e))
		var part := track.size.y * _clip.size.y / _height
		draw_rect(Rect2(track.position.x, track.position.y + (track.size.y - part) * _scroll / most, track.size.x, part), Color(Ui.ACCENT, 0.9 * e))
	# the foot
	var fy := card.end.y - FOOT * u * 0.5
	draw_rect(Rect2(card.position.x, bottom + 4.0 * u, card.size.x, 1.0), Color(CREAM, 0.12 * e))
	var hint := ("{STICK} Scroll   " if most > 0.0 else "") + "{Y} Close"
	Ui.line(self, Vector2(left, fy), 17.0 * u, hint, Color(Ui.DIM, e), Ui.weight(450))


func _draw_page() -> void:
	var u := _unit()
	var from := _scroll - 60.0 * u
	var to := _scroll + _clip.size.y + 60.0 * u
	for r in _rows:
		var y: float = r[0]
		if y < from or y > to: continue
		var size: float = r[2]
		var mid := y - _scroll + size * 0.6
		if r.size() > 7 and r[7]: _page.draw_circle(Vector2(r[1] - 11.0 * u, mid), 2.6 * u, Color(Ui.ACCENT, 0.9), true, -1.0, true)
		if r[6]: _page.draw_string(r[5], Vector2(r[1], mid + size * 0.36), r[3], HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), r[4])
		else: _glyph_line(_page, Vector2(r[1], mid), size, r[3], r[4], r[5], true)
