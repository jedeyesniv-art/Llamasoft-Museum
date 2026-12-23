# ABOUT A GAME (owner 2026-12-22: "when we're standing on a game's trigger circle, let's use a button to view the same
# text we have in the launcher ... Y ... a portrait style popup in the museum colourway style showing our per-game
# text"): the tile's own text - docs/games/<tile>.md, in a play folder the Collection's games\ - as the launcher's
# List view shows it (src/games_text.cpp: About, How to play, Controls, Versions, In this collection; never To check
# or Sources; a Controls line with a {BUTTON} only while a pad was used last, a "Keyboard:" line only while the
# keyboard was). A card in the Collection's colours: the rust band with its scanlines, cream words on a dark panel,
# the walk blurred behind it (backdrop.gdshader). The stick scrolls; Y / B / L3 closes.
# ITS DOCUMENTS (2026-12-23): a game whose manuals, sheets or articles are in Museum\documents (tools/museum/
# documents.py) has them as a row of small pages under the band - left / right picks, A opens: a scan's pages in
# doc_view.gd, an article's words here in the card. B goes back to the card as it was left.
# Where a game is picked rather than stood at (the bedroom's disk box, the living room's screen, the iPad's and the
# Pocket PC's home screens) {Y} shows the picked one's (main.gd _about_in_hand).
# main.gd: has(tile) says whether there is a text; open(tile); update(pad, delta) while is_open.
extends Control

const Ui := preload("res://ui.gd")
const Paths := preload("res://paths.gd")
const DocView := preload("res://doc_view.gd")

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
const DOCS := 200.0                        # the documents' row, when there are any
const THUMB := 92.0

var is_open := false
var text_scale := 1.0     # (the menu's text size)
var _shown := 0.0
var _title := ""
var _line := ""           # under the title: the year, the machines
var _by := ""
var _blocks: Array = []   # [kind, text]: "h" a part's heading, "s" a small heading, "p" a paragraph, "b" a bullet, "t" an article's chapter
var _rows: Array = []     # laid out: [y, x, size, text, colour, font]
var _laid_for := ""       # what the rows were laid out for (the size, pad or keys)
var _widths := {}          # each word's, at the size laid out
var _height := 0.0
var _scroll := 0.0
var _held := {}
var _back: ColorRect
var _clip: Control
var _page: Control
var _docs: Array = []     # the game's documents (<tile>.json), each with its "thumb" (a texture, or null)
var _doc := 0             # the one picked
var _from := {}           # reading an article: the card it was opened from
var _view: DocView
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
	_view = DocView.new()
	add_child(_view)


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


# The game's documents, as the table has them.
func _find_docs(tile: String) -> void:
	_docs = []
	_doc = 0
	_from = {}
	var dir := Paths.at("Museum/documents")
	var f := FileAccess.open(dir.path_join(tile + ".json"), FileAccess.READ)
	if f == null: return
	var list = JSON.parse_string(f.get_as_text())
	if not (list is Array): return
	for it in list:
		it.path = dir.path_join(it.path)   # (kept once, though several games may list it)
		it.thumb = null
		if it.has("pages"):
			var im := Image.load_from_file(it.path.path_join("thumb.webp"))
			if im == null: continue
			im.generate_mipmaps()
			it.thumb = ImageTexture.create_from_image(im)
		_docs.append(it)


# The picked one opened: a scan's pages over the walk, an article's words in the card.
func open_doc() -> void:
	var it: Dictionary = _docs[_doc]
	if it.has("pages"):
		_view.open(it.path, "%s: %s, %s" % [_title, it.kind, it.about], it.pages)
		return
	var f := FileAccess.open(it.path + ".txt", FileAccess.READ)
	if f == null: return
	_from = {"title": _title, "line": _line, "by": _by, "blocks": _blocks, "scroll": _scroll}
	_line = it.about
	_by = _title
	_title = it.kind
	_blocks = []
	for t in f.get_as_text().replace("\r", "").split("\n", false):
		if t.begins_with("# "): _blocks.append(["t", t.substr(2)])
		elif t.begins_with("## "): _blocks.append(["s", t.substr(3)])
		elif t.begins_with("- "): _blocks.append(["b", t.substr(2)])
		else: _blocks.append(["p", t])
	_scroll = 0.0
	_laid_for = ""


# One step back: a document to the card, the card to the walk (main.gd: Esc).
func back() -> void:
	if _view.is_open: _view.close()
	elif not _from.is_empty():
		_title = _from.title
		_line = _from.line
		_by = _from.by
		_blocks = _from.blocks
		_scroll = _from.scroll
		_from = {}
		_laid_for = ""
	else: close()


func _docs_shown() -> bool:
	return not _docs.is_empty() and _from.is_empty()


func open(tile: String) -> bool:
	if not _read(tile): return false
	_find_docs(tile)
	is_open = true
	visible = true
	_shown = 0.0
	_scroll = 0.0
	_laid_for = ""
	for n in ["y", "b", "l3", "a", "e", "esc", "left", "right"]: _held[n] = true   # (the press that opened it is not one here)
	queue_redraw()
	return true


func _process(delta: float) -> void:
	if not is_open: return
	_shown = move_toward(_shown, 1.0, delta / 0.2)
	queue_redraw()
	_page.queue_redraw()   # (asked for here: from inside _draw it is not heard)


func close() -> void:
	if _view.is_open: _view.close()
	_docs = []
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
	if _view.is_open:   # (a document's pages have the pad)
		_view.update(d, delta)
		if not _view.is_open:
			for n in ["y", "b", "l3", "a", "e", "left", "right"]: _held[n] = true   # (the press that closed it)
		return
	var shut := _press("y", btn.call(JOY_BUTTON_Y) or Input.is_key_pressed(KEY_Y))
	shut = _press("b", btn.call(JOY_BUTTON_B) or Input.is_key_pressed(KEY_BACKSPACE)) or shut
	shut = _press("l3", btn.call(JOY_BUTTON_LEFT_STICK)) or shut
	var go := _press("a", btn.call(JOY_BUTTON_A))
	go = _press("e", Input.is_key_pressed(KEY_E)) or go
	if shut or (go and not _docs_shown()):   # (A opens a document where there are any, else it is done with the card)
		back()
		return
	if _docs_shown():
		var side := Input.get_joy_axis(d, JOY_AXIS_LEFT_X) if d >= 0 else 0.0
		if d >= 0 and absf(side) < 1.5 * absf(Input.get_joy_axis(d, JOY_AXIS_LEFT_Y)): side = 0.0   # (scrolling)
		if _press("left", btn.call(JOY_BUTTON_DPAD_LEFT) or side < -0.6 or Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A)): _doc = maxi(_doc - 1, 0)
		if _press("right", btn.call(JOY_BUTTON_DPAD_RIGHT) or side > 0.6 or Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)): _doc = mini(_doc + 1, _docs.size() - 1)
		if go:
			open_doc()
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
	if _view.is_open:
		_view.wheel(steps)
		return
	_scroll += steps * 90.0 * _unit()
	queue_redraw()


# The mouse moved (main.gd): a document's page goes with it.
func mouse_moved(by: Vector2) -> void:
	if _view.is_open: _view.pan(by * _unit())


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


func _width(word: String, size: float, font: Font) -> float:
	var w = _widths.get(word)
	if w == null:
		w = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size)).x
		_widths[word] = w
	return w


# s in lines no wider than `width` (its buttons measured as they are drawn).
func _wrap(s: String, size: float, width: float, font: Font) -> PackedStringArray:
	var out := PackedStringArray()
	var cur := ""
	if not s.contains("{"):   # (plain words: each measured once - an article may have fifteen thousand)
		var space := _width(" ", size, font)
		var x := 0.0
		for word in s.split(" ", false):
			var w := _width(word, size, font)
			if cur != "" and x + space + w > width:
				out.append(cur)
				cur = word
				x = w
			else:
				x += w if cur == "" else space + w
				cur = word if cur == "" else cur + " " + word
		if cur != "": out.append(cur)
		return out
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
	_widths = {}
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
		if kind == "t":
			pending_small = []
			y += (0.0 if _rows.is_empty() else 20.0 * u * k)
			for l in _wrap(text, size, width / 1.4, Ui.weight(420)):   # (it is larger and bolder than measured)
				_rows.append([y, 0.0, size * 1.25, l, Ui.ACCENT, Ui.weight(650), false])
				y += step * 1.25
			y += 6.0 * u * k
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
			for l in _wrap(pending_small[0], size, width / 1.05, Ui.weight(420)):
				_rows.append([y, 0.0, size * 0.92, l, Color(CREAM, 0.62), Ui.weight(600), false])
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
	_clip.visible = not _view.is_open
	if _view.is_open: return   # (its page alone, over the blur)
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
	if _docs_shown(): _draw_docs(Rect2(card.position.x, head.end.y, card.size.x, DOCS * u), u, e)
	var top := head.end.y + (26.0 + (DOCS if _docs_shown() else 0.0)) * u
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
	var hint := ("{STICK} Scroll   " if most > 0.0 else "")
	if _docs_shown(): hint += "{DPAD} Pick   {A} Open   "
	hint += "{Y} Close" if _from.is_empty() else "{B:Backspace} Back"
	Ui.line(self, Vector2(left, fy), 17.0 * u, hint, Color(Ui.DIM, e), Ui.weight(450))


# The documents' row: a small page each, the picked one ringed, its name under them.
func _draw_docs(r: Rect2, u: float, e: float) -> void:
	var left := r.position.x + PAD * u
	var wide := r.size.x - PAD * 2.0 * u
	draw_string(Ui.weight(650), Vector2(left, r.position.y + 28.0 * u), "DOCUMENTS", HORIZONTAL_ALIGNMENT_LEFT, -1, int(13.5 * u), Color(Ui.ACCENT, e))
	if _docs.size() > 1: draw_string(Ui.weight(450), Vector2(left, r.position.y + 28.0 * u), "%d / %d" % [_doc + 1, _docs.size()], HORIZONTAL_ALIGNMENT_RIGHT, wide, int(13.5 * u), Color(CREAM, 0.6 * e))
	var h := THUMB * u
	var gap := 16.0 * u
	var ws: Array = []
	var x := 0.0
	var mid := 0.0   # the picked one's middle
	for i in _docs.size():
		var t: Texture2D = _docs[i].thumb
		ws.append(clampf(h * t.get_width() / t.get_height(), h * 0.38, h * 1.5) if t != null else h * 0.72)
		if i == _doc: mid = x + ws[i] / 2.0
		x += ws[i] + gap
	var off := clampf(mid - wide / 2.0, 0.0, maxf(0.0, x - gap - wide))   # (more than fit: the row moves under the pick)
	x = left - off
	var y := r.position.y + 42.0 * u
	for i in _docs.size():
		var b := Rect2(x, y, ws[i], h)
		x += ws[i] + gap
		if b.position.x < left - 2.0 * u or b.end.x > left + wide + 2.0 * u: continue
		var on := i == _doc
		var shade := Color(1, 1, 1, e) if on else Color(0.62, 0.62, 0.62, e)
		if _docs[i].thumb != null: draw_texture_rect(_docs[i].thumb, b, false, shade)
		else:   # (an article: a page of lines)
			draw_rect(b, Color(CREAM, 1.0) * shade)
			for k in 8: draw_rect(Rect2(b.position.x + b.size.x * 0.16, b.position.y + h * (0.16 + 0.09 * k), b.size.x * (0.4 if k == 0 or k == 7 else 0.68), maxf(1.0, h * (0.035 if k == 0 else 0.02))), Color(0.3, 0.26, 0.23) * shade)
		if on: draw_rect(b.grow(4.0 * u), Color(Ui.ACCENT, e), false, maxf(1.0, 2.5 * u))
	var it: Dictionary = _docs[_doc]
	var ny := y + h + 26.0 * u
	var f := Ui.weight(600)
	draw_string(f, Vector2(left, ny), it.kind, HORIZONTAL_ALIGNMENT_LEFT, -1, int(16.0 * u), Color(CREAM, e))
	var more: String = it.about + (" \u00b7 %d pages" % it.pages.size() if it.has("pages") and it.pages.size() > 1 else "")
	draw_string(Ui.weight(450), Vector2(left, ny + 22.0 * u), more, HORIZONTAL_ALIGNMENT_LEFT, wide, int(15.0 * u), Color(CREAM, 0.7 * e))
	draw_rect(Rect2(r.position.x, r.end.y + 4.0 * u, r.size.x, 1.0), Color(CREAM, 0.12 * e))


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
