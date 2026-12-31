# THE CARTRIDGES' TAGS (room4.gd; owner 2026-12-18: "a small A prompt with 'Play Defender 2000' etc over each cart"):
# by the Jaguar, a small tag floats over each cartridge on the round table - the pad's A (a keyboard's E) and what it
# plays; the one looked at is lit, the other dim. Drawn over the view at each cartridge's place on screen (ui.gd).
extends Control

const Ui := preload("res://ui.gd")

var main: Node
var places: Array[Vector3] = []     # each cartridge's top
var names: Array[String] = []       # "Play Defender 2000"
var aimed := -1
var want := false
var pad := -1
var _drawn := []
var k := 0.0


func setup(main_: Node) -> void:
	main = main_
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func step(delta: float, on: bool, aimed_: int, pad_: int) -> void:
	want = on
	aimed = aimed_
	pad = pad_
	k = move_toward(k, 1.0 if on else 0.0, delta * 5.0)
	visible = k > 0.001
	if not visible or main.camera == null: return
	var looks := [k, aimed, pad, main.camera.global_transform, main.camera.fov, get_viewport_rect().size, names.duplicate(), main.menu.text_pct if main.menu != null else 100]
	if looks == _drawn: return   # (the eye still, the same words: as they are drawn already)
	_drawn = looks
	queue_redraw()


func _draw() -> void:
	var cam: Camera3D = main.camera
	if cam == null: return
	var view := get_viewport_rect().size
	var text_pct: float = main.menu.text_pct if main.menu != null and "text_pct" in main.menu else 100.0
	var u := view.y / 1080.0 * (0.85 + 0.15 * text_pct / 100.0) * Ui.big
	var ps := Ui.playstation(pad)
	var f := Ui.weight(500)
	for i in places.size():
		var seen: Array = main.to_page(places[i])
		if not seen[0]: continue
		var at: Vector2 = seen[1]
		var lit := i == aimed
		var size := (15.0 if lit else 13.0) * u
		var a := k * (1.0 if lit else 0.55)
		var words: String = names[i]
		var key := "" if pad >= 0 else "E"
		var tw := f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size)).x
		var gw := size * 1.05 * 1.24 if pad >= 0 else f.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size)).x + size * 0.8
		var w := gw + size * 0.45 + tw
		var pad_x := size * 0.75
		var h := size * 2.0
		# (over the cartridge, clear of it; the two side by side on screen: each centred on its own)
		# (two cartridges side by side: the left one's tag reaches left from its stem, the right one's right - they
		# do not cover each other)
		# (three: the middle one's stands a row higher, over its own)
		var side := 0.0
		var lift := 0.0
		for j in places.size():
			var other: Array = main.to_page(places[j])
			if j == i or not other[0]: continue
			var to := signf(at.x - (other[1] as Vector2).x)
			if side * to < 0.0: lift = h * 1.25
			side = to
		if lift > 0.0: side = 0.0
		var bw := w + pad_x * 2.0
		var bx := at.x - bw / 2.0 + side * (bw / 2.0 - h * 0.6)
		var box := Rect2(bx, at.y - h - 26.0 * u - lift, bw, h)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.03, 0.03, 0.045, 0.82 * a)
		sb.border_color = Color(Ui.ACCENT, a) if lit else Color(1, 1, 1, 0.12 * a)
		sb.set_border_width_all(maxi(1, int(u)))
		sb.set_corner_radius_all(int(h / 2.0))
		draw_style_box(sb, box)
		draw_line(Vector2(at.x, box.end.y), Vector2(at.x, at.y - 6.0 * u), Color(1, 1, 1, 0.25 * a), maxf(1.0, u))   # (a stem to its cartridge)
		var x := box.position.x + pad_x
		var y := box.position.y + h / 2.0
		var colour := Color(Ui.TEXT, a)
		if pad >= 0: x += Ui.glyph(self, Vector2(x, y), size * 1.05, "a", ps, Color(Ui.ACCENT, a) if lit else colour) + size * 0.45
		else:
			var kb := Rect2(x, y - size * 0.65, gw, size * 1.3)
			var ks := StyleBoxFlat.new()
			ks.bg_color = Color(0, 0, 0, 0)
			ks.border_color = Color(Ui.ACCENT, a) if lit else colour
			ks.set_border_width_all(maxi(1, int(u)))
			ks.set_corner_radius_all(int(size * 0.3))
			draw_style_box(ks, kb)
			draw_string(f, Vector2(x + size * 0.4, y + size * 0.36), key, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), ks.border_color)
			x += gw + size * 0.45
		draw_string(f, Vector2(x, y + size * 0.36), words, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), colour)
