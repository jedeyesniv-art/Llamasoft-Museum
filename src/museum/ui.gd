# THE MUSEUM'S UI KIT (the overhaul, owner 2026-12-17: "sophisticated and functional ... a stylish and minimal font ...
# unobtrusive"): one font, one accent colour, the pad's buttons drawn as glyphs - what the menu, the prompts and the
# panels share.
#   setup(root)         loads Inter (res/museum/fonts/InterVariable.ttf, SIL Open Font Licence) and makes it the font
#                       of every Label and Label3D that names no other
#   weight(w)           Inter at a weight (300 light .. 700 bold)
#   glyph(...)          a pad button drawn at a place (owner 2026-12-20: filled, "reminiscent of modern Zelda"): A / B /
#                       X / Y a solid disc, the letter (cross, circle, square, triangle on a PlayStation pad) cut in
#                       dark; the sticks a disc with a cap ring (L / R), the d-pad a cross, the rest a solid pill
#   keycap(...)         a key drawn the same way (a solid rounded square, its name cut in dark)
#   line(...)           a line of text with buttons in it: "{A} Play it", "{LT}{RT} Down / up", "{A:Space} Take it" -
#                       pad glyphs, or the keys (KEYS, or the one after the colon) while the keyboard was used last
#                       (`keyboard`, kept by prompt_stack.gd); the prompts' and panels' one way to say a button
extends RefCounted
const Paths := preload("res://paths.gd")

const ACCENT := Color(1.0, 0.56, 0.14)      # the museum's orange (the collection's art: tools/steam_art.py)
const TEXT := Color(0.93, 0.93, 0.95)
const DIM := Color(0.6, 0.61, 0.66)
const FAINT := Color(0.4, 0.41, 0.46)
const INK := Color(0.06, 0.06, 0.08)        # what is cut in a glyph

static var keyboard := false                # the keyboard / mouse used last (not a pad): keys shown, not glyphs
static var mouse_played := false   # (the mouse is a game's: arcade.gd takes_mouse)
static var ps := false                      # the pad used last is a PlayStation one

static var font: Font
static var _weights := {}


static func setup(root: String) -> void:
	if font != null: return
	var f := FontFile.new()
	if f.load_dynamic_font(Paths.at("res/museum/fonts/InterVariable.ttf")) != OK:
		font = ThemeDB.fallback_font      # (no font file: Godot's own)
		return
	f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	f.hinting = TextServer.HINTING_LIGHT
	f.multichannel_signed_distance_field = false
	f.generate_mipmaps = true                # (Label3D seen from across a room)
	font = f
	ThemeDB.fallback_font = weight(450)


static func weight(w: int) -> Font:
	if font == null or not (font is FontFile): return ThemeDB.fallback_font
	if _weights.has(w): return _weights[w]
	var v := FontVariation.new()
	v.base_font = font
	v.variation_opentype = {"wght": w}
	_weights[w] = v
	return v


# Is pad d a PlayStation one (its buttons are shapes)?
static var big := 1.17 if OS.get_name() == "Android" else 1.0   # (a phone's small screen: the panels and the menu, with its text size at 150 %)


static func playstation(d: int) -> bool:
	if d < 0: return false
	var n := Input.get_joy_name(d).to_lower()
	return n.contains("ps3") or n.contains("ps4") or n.contains("ps5") or n.contains("dualsense") or n.contains("dualshock") or n.contains("sony") or n.contains("playstation")


# LEAVING A GAME (owner 2026-12-24, after Jeff Minter lost runs to a stick pressed by accident): how, the menu's choice
# (Options > Controls; main.gd _leave_step). A prompt says {LEAVE}: drawn as the way chosen.
enum { HOLD_BACK, L3, L3_TWICE }
static var leave_by := HOLD_BACK
static var leave_k := 0.0            # Back held: how far (0..1), filling its glyph

const PILL := {"hold_back": ["HOLD BACK", "HOLD SHARE"], "lb": ["LB", "L1"], "rb": ["RB", "R1"], "lt": ["LT", "L2"], "rt": ["RT", "R2"], "l3": ["L3", "L3"],
	"r3": ["R3", "R3"], "start": ["START", "OPTIONS"], "back": ["BACK", "SHARE"], "dpad": ["D-PAD", "D-PAD"],
	"stick": ["STICK", "STICK"], "rstick": ["R STICK", "R STICK"]}


# A button's glyph, its left edge at `at` (the text's baseline at at.y + size * 0.35, so it sits in a line of text of
# that size); returns its width. Solid, in `colour`, what it says cut in INK.
static func glyph(c: CanvasItem, at: Vector2, size: float, button: String, ps := false, colour := TEXT) -> float:
	var r := size * 0.62
	var ink := Color(INK, colour.a)
	var mid := at + Vector2(r, 0)
	if button == "dpad":   # a cross
		var arm := r * 0.36
		c.draw_rect(Rect2(mid.x - r, mid.y - arm, r * 2.0, arm * 2.0), colour)
		c.draw_rect(Rect2(mid.x - arm, mid.y - r, arm * 2.0, r * 2.0), colour)
		c.draw_circle(mid, arm * 0.45, ink, true, -1.0, true)
		return r * 2.0
	if button == "stick" or button == "rstick":   # a stick: its cap, its side's letter
		c.draw_circle(mid, r, colour, true, -1.0, true)
		c.draw_arc(mid, r * 0.72, 0.0, TAU, 40, ink, maxf(1.0, size * 0.06), true)
		_cut(c, mid, at.y, size * 0.5, "L" if button == "stick" else "R", ink)
		return r * 2.0
	if PILL.has(button):
		var name: String = PILL[button][1 if ps else 0]
		var f := weight(700)
		var fs := int(size * 0.56)
		var w := maxf(r * 2.0, f.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + size * 0.62)
		var sb := StyleBoxFlat.new()
		sb.bg_color = colour
		sb.set_corner_radius_all(int(r))
		sb.anti_aliasing = true
		c.draw_style_box(sb, Rect2(at.x, at.y - r, w, r * 2.0))
		if button == "hold_back" and leave_k > 0.0:
			var full := sb.duplicate() as StyleBoxFlat
			full.bg_color = Color(ACCENT, colour.a)
			c.draw_style_box(full, Rect2(at.x, at.y - r, maxf(r * 2.0, w * leave_k), r * 2.0))
		_cut(c, Vector2(at.x + w / 2.0, at.y), at.y, fs, name, ink)
		return w
	c.draw_circle(mid, r, colour, true, -1.0, true)
	if ps:
		var k := r * 0.4
		var line := maxf(1.2, size * 0.085)
		match button:
			"a":
				c.draw_line(mid + Vector2(-k, -k), mid + Vector2(k, k), ink, line, true)
				c.draw_line(mid + Vector2(-k, k), mid + Vector2(k, -k), ink, line, true)
			"b": c.draw_arc(mid, k, 0.0, TAU, 28, ink, line, true)
			"x": c.draw_rect(Rect2(mid - Vector2(k, k), Vector2(k, k) * 2.0), ink, false, line)
			"y":
				var pts := PackedVector2Array([mid + Vector2(0, -k * 1.1), mid + Vector2(k * 1.05, k * 0.75), mid + Vector2(-k * 1.05, k * 0.75), mid + Vector2(0, -k * 1.1)])
				c.draw_polyline(pts, ink, line, true)
	else:
		_cut(c, mid, at.y, size * 0.74, button.to_upper(), ink)
	return r * 2.0


# Text centred on mid.x, sat on the line through y (what a glyph says).
static func _cut(c: CanvasItem, mid: Vector2, y: float, fs: float, s: String, ink: Color) -> void:
	var f := weight(700)
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs)).x
	c.draw_string(f, Vector2(mid.x - w / 2.0, y + fs * 0.36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs), ink)


# The keys the museum takes for the pad's buttons (main.gd's walk; a line can name another: "{A:Space}").
const KEYS := {"a": "E", "b": "E", "x": "F", "y": "Y", "l3": "E", "r3": "Tab", "back": "Backspace", "start": "Esc",
	"lt": "C", "rt": "Space", "stick": "WASD", "rstick": "Mouse", "dpad": "\u2190 \u2192", "lb": "I", "rb": "I"}


# A glyph's width, a key's (glyph, keycap: what they would draw).
static func glyph_width(size: float, button: String, ps := false) -> float:
	if not PILL.has(button) or button in ["dpad", "stick", "rstick"]: return size * 1.24
	var name: String = PILL[button][1 if ps else 0]
	return maxf(size * 1.24, weight(700).get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size * 0.56)).x + size * 0.62)


static func keycap_width(size: float, key: String) -> float:
	var fs := int(size * (0.62 if key.length() <= 2 else 0.52))
	return maxf(size * 1.24, weight(700).get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + size * 0.6)


# A key, drawn as a glyph is; returns its width.
static func keycap(c: CanvasItem, at: Vector2, size: float, key: String, colour := TEXT) -> float:
	var r := size * 0.62
	var f := weight(700)
	var fs := int(size * (0.62 if key.length() <= 2 else 0.52))
	var w := maxf(r * 2.0, f.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + size * 0.6)
	var sb := StyleBoxFlat.new()
	sb.bg_color = colour
	sb.set_corner_radius_all(int(r * 0.34))
	sb.anti_aliasing = true
	c.draw_style_box(sb, Rect2(at.x, at.y - r, w, r * 2.0))
	_cut(c, Vector2(at.x + w / 2.0, at.y), at.y, fs, key, Color(INK, colour.a))
	return w


# A line's parts: [true, button, key] for a button ("{A}", "{A:Space}"), [false, words] for text.
static func parse(s: String) -> Array:
	var out := []
	var i := 0
	while i < s.length():
		var o := s.find("{", i)
		var e := s.find("}", o) if o >= 0 else -1
		if o < 0 or e < 0:
			out.append([false, s.substr(i)])
			break
		if o > i: out.append([false, s.substr(i, o - i)])
		var t := s.substr(o + 1, e - o - 1).to_lower()
		var key := ""
		if t.contains(":"):
			key = s.substr(o + 1, e - o - 1).get_slice(":", 1)
			t = t.get_slice(":", 0)
		if t == "leave":   # (its key E, once)
			out.append([true, "hold_back" if leave_by == HOLD_BACK else "l3", "E"])
			if leave_by == L3_TWICE: out.append([true, "l3", "E", true])
			i = e + 1
			continue
		if key == "": key = KEYS.get(t, "")
		out.append([true, t, key])
		i = e + 1
	return out


# A line of text with buttons in it (parse), its left at `at` (at.y the middle of its glyphs); the keys while the
# keyboard was used last (a button with no key: its glyph). The text in `font`, a soft dark edge under all of it
# (`edge`: over a game's picture). Returns its width.
static func line(c: CanvasItem, at: Vector2, size: float, s: String, colour := TEXT, font: Font = null, edge := 0.0, draw := true) -> float:
	var f := font if font != null else weight(450)
	var fs := int(size)
	var x := at.x
	var last_key := ""
	var last_button := ""
	var parts := parse(s)
	for i in parts.size():
		var p: Array = parts[i]
		if p[0]:
			var keyed: bool = keyboard and p[2] != ""
			if keyed and p.size() > 3: continue
			if keyed and p[2] == last_key and p[1] != last_button: continue   # ({B}{L3}: both E - one key)
			if not draw: x += (keycap_width(size, p[2]) if keyed else glyph_width(size, p[1], ps)) + size * 0.22
			else:
				x += (keycap(c, Vector2(x, at.y), size, p[2], colour) if keyed else glyph(c, Vector2(x, at.y), size, p[1], ps, colour)) + size * 0.22
			last_key = p[2] if keyed else ""
			last_button = p[1]
		else:
			var w: String = p[1]
			if i > 0 and parts[i - 1][0]:
				w = w.strip_edges(true, false)
				x += size * 0.28
				if w != "": w = w.left(1).to_upper() + w.substr(1)   # (a button's words start with a capital)
			if w == "": continue
			var pos := Vector2(x, at.y + fs * 0.36)
			if not draw: pass
			elif edge > 0.0: c.draw_string_outline(f, pos, w, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(edge), Color(0, 0, 0, 0.45 * colour.a))
			if draw: c.draw_string(f, pos, w, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, colour)
			x += f.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			last_key = ""
	return x - at.x


# A line of glyphs and words: parts = ["a", "Select", "b", "Back"] (a button's name, then its words). Drawn from
# `at` (left); returns the width. Words that are not a button's name are drawn as text.
static func hints(c: CanvasItem, at: Vector2, size: float, parts: Array, ps := false, colour := DIM) -> float:
	var x := at.x
	var f := weight(450)
	var fs := int(size)
	for i in parts.size():
		var p: String = parts[i]
		if PILL.has(p) or p in ["a", "b", "x", "y"]:
			x += glyph(c, Vector2(x, at.y), size * 1.05, p, ps, colour) + size * 0.45
		else:
			c.draw_string(f, Vector2(x, at.y + fs * 0.36), p, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, colour)
			x += f.get_string_size(p, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + size * 1.5
	return x - at.x
