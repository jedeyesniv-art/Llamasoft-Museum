# THE MUSEUM'S UI KIT (the overhaul, owner 2026-12-17: "sophisticated and functional ... a stylish and minimal font ...
# unobtrusive"): one font, one accent colour, the pad's buttons drawn as glyphs - what the menu, the prompts and the
# panels share.
#   setup(root)         loads Inter (res/museum/fonts/InterVariable.ttf, SIL Open Font Licence) and makes it the font
#                       of every Label and Label3D that names no other
#   weight(w)           Inter at a weight (300 light .. 700 bold)
#   glyph(...)          a pad button drawn at a place: A / B / X / Y in a ring (cross, circle, square, triangle on a
#                       PlayStation pad), the others as a small pill with their name
extends RefCounted

const ACCENT := Color(1.0, 0.56, 0.14)      # the museum's orange (the collection's art: tools/steam_art.py)
const TEXT := Color(0.93, 0.93, 0.95)
const DIM := Color(0.6, 0.61, 0.66)
const FAINT := Color(0.4, 0.41, 0.46)

static var font: Font
static var _weights := {}


static func setup(root: String) -> void:
	if font != null: return
	var f := FontFile.new()
	if f.load_dynamic_font(root.path_join("res/museum/fonts/InterVariable.ttf")) != OK:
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
static func playstation(d: int) -> bool:
	if d < 0: return false
	var n := Input.get_joy_name(d).to_lower()
	return n.contains("ps3") or n.contains("ps4") or n.contains("ps5") or n.contains("dualsense") or n.contains("dualshock") or n.contains("sony") or n.contains("playstation")


const PILL := {"lb": ["LB", "L1"], "rb": ["RB", "R1"], "lt": ["LT", "L2"], "rt": ["RT", "R2"], "l3": ["L3", "L3"],
	"r3": ["R3", "R3"], "start": ["START", "OPTIONS"], "back": ["BACK", "SHARE"], "dpad": ["D-PAD", "D-PAD"],
	"stick": ["STICK", "STICK"]}


# A button's glyph, its left edge at `at` (the text's baseline at at.y + size * 0.35, so it sits in a line of text of
# that size); returns its width.
static func glyph(c: CanvasItem, at: Vector2, size: float, button: String, ps := false, colour := TEXT) -> float:
	var r := size * 0.62
	if PILL.has(button):
		var name: String = PILL[button][1 if ps else 0]
		var f := weight(650)
		var fs := int(size * 0.62)
		var w := f.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + size * 0.7
		var box := Rect2(at.x, at.y - r, w, r * 2.0)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0, 0, 0, 0)
		sb.border_color = colour
		sb.set_border_width_all(maxi(1, int(size * 0.07)))
		sb.set_corner_radius_all(int(r * 0.55))
		c.draw_style_box(sb, box)
		c.draw_string(f, Vector2(at.x + size * 0.35, at.y + fs * 0.36), name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, colour)
		return w
	var mid := at + Vector2(r, 0)
	var line := maxf(1.0, size * 0.075)
	c.draw_arc(mid, r - line / 2.0, 0.0, TAU, 40, colour, line, true)
	if ps:
		var k := r * 0.42
		match button:
			"a":
				c.draw_line(mid + Vector2(-k, -k), mid + Vector2(k, k), colour, line, true)
				c.draw_line(mid + Vector2(-k, k), mid + Vector2(k, -k), colour, line, true)
			"b": c.draw_arc(mid, k, 0.0, TAU, 28, colour, line, true)
			"x": c.draw_rect(Rect2(mid - Vector2(k, k), Vector2(k, k) * 2.0), colour, false, line)
			"y":
				var pts := PackedVector2Array([mid + Vector2(0, -k * 1.1), mid + Vector2(k * 1.05, k * 0.75), mid + Vector2(-k * 1.05, k * 0.75), mid + Vector2(0, -k * 1.1)])
				c.draw_polyline(pts, colour, line, true)
	else:
		var f := weight(700)
		var fs := int(size * 0.74)
		var letter := button.to_upper()
		var w := f.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		c.draw_string(f, Vector2(mid.x - w / 2.0, at.y + fs * 0.36), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, colour)
	return r * 2.0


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
