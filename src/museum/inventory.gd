# THE INVENTORY (owner 2026-12-17; the Pocket PC 2026-12-18): what the visitor carries - the three handhelds, each
# once it has been picked up off the handhelds' table on the void's landing (room6.gd): the Pocket PC (pocketpc.gd),
# the iPad (ipad_carry.gd), the Vita for TxK (vita.gd). THE SAME FOR ALL THREE (owner 2026-12-18: "let's make how we
# deal with the handhelds more consistent"): in the hands, L3 puts it away. What is carried but not in the hands shows
# as a small icon in the screen's bottom right corner. CHOSEN THERE (owner 2026-12-18: "a yellow lighting highlight
# around the handheld we want to select, and LB/RB move this left and right (it can loop back around too). Then Y can
# pull out the selected handheld"): walking, LB / RB move the highlight (select()), Y brings that one out (take_out());
# on the keyboard I moves it, Y takes it out. Put away, a handheld is the one highlighted.
#
# An item is the node that owns it; it has
#   inv_take_out() -> bool   into the hands where the visitor stands (false: not now)
#   inv_put_away()           out of the hands, into the inventory (it disappears)
#   inv_icon() -> String     which icon to draw: "pocketpc", "ipad", "vita" (ORDER: Y's order, whichever was picked up first)
# and tells the inventory when it changes hands itself: carry() when picked up, put_away() when put away by other
# means, drop() when put back where it came from (no longer carried).
extends Control

const Ui := preload("res://ui.gd")
const ORDER := ["pocketpc", "ipad", "vita"]   # (as they came: 2002, 2011, 2014)
var items: Array = []                # the items carried, in ORDER
var current := -1                    # the one in the hands (-1: none)
var last := -1                       # the one last in the hands
var sel := -1                        # the one highlighted (Y brings it out)
var icon_rects: Array = []           # (_draw) each item's icon on the screen, by index (Rect2; none: in the hands)
var _glow_t := 0.0
var put_by := false:                 # put by where a game is offered (main.gd: Y there is the game's text)
	set(h):
		if h != put_by:
			put_by = h
			queue_redraw()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


# Picked up (from where it was left): carried from now on, and in the hands.
func carry(item: Object) -> void:
	var i := items.find(item)
	if i < 0:
		var rank := ORDER.find(item.inv_icon())
		i = 0
		while i < items.size() and ORDER.find(items[i].inv_icon()) <= rank: i += 1
		items.insert(i, item)
	if current >= 0 and items[current] != item: items[current].inv_put_away()   # (another one in the hands: away first)
	current = i
	last = i
	sel = i
	queue_redraw()


# Put back where it came from: no longer carried (Y doesn't bring it back; picking it up again does).
func drop(item: Object) -> void:
	var i := items.find(item)
	if i < 0: return
	items.remove_at(i)
	if current == i: current = -1
	elif current > i: current -= 1
	last = -1
	sel = -1 if items.is_empty() else clampi(sel - (1 if sel > i else 0), 0, items.size() - 1)
	queue_redraw()


# Put away by the item itself (L3 away from its plinth, say): still carried, out of the hands.
func put_away(item: Object) -> void:
	if current >= 0 and items[current] == item:
		item.inv_put_away()
		last = current
		sel = current
		current = -1
		queue_redraw()


# LB (dir -1) / RB (1) walking: the highlight to the one left / right of it, round and round. False: nothing carried.
func select(dir: int) -> bool:
	if items.is_empty(): return false
	sel = posmod(sel + dir, items.size()) if sel >= 0 else (0 if dir > 0 else items.size() - 1)
	_glow_t = 0.0
	queue_redraw()
	return true


# Y walking: the highlighted one into the hands (one there put away first). False: nothing carried.
func take_out() -> bool:
	if items.is_empty(): return false
	if sel < 0 or sel >= items.size(): sel = clampi(last, 0, items.size() - 1)
	if sel == current: return true
	if current >= 0: items[current].inv_put_away()
	current = -1
	if items[sel].inv_take_out():
		current = sel
		last = sel
	queue_redraw()
	return true


# Y: the next one into the hands (the one there put away first); after the last, empty hands. False: nothing carried.
func cycle() -> bool:
	if items.is_empty(): return false
	var from := current
	if current >= 0: items[current].inv_put_away()
	current = -1
	var i := from + 1
	while i < items.size():
		if items[i].inv_take_out():
			current = i
			last = i
			break
		i += 1
	queue_redraw()
	return true


# RB (dir 1) / LB (-1) walking: the next one carried into the hands (the one there put away first), from the one last
# in the hands, round and round. False: nothing carried.
func step(dir: int) -> bool:
	if items.is_empty(): return false
	var from := current if current >= 0 else last
	if current >= 0:
		items[current].inv_put_away()
		current = -1
	var n := items.size()
	var i := posmod(from + dir, n) if from >= 0 else (0 if dir > 0 else n - 1)
	for k in n:   # (one that can't come out now: the next)
		if items[i].inv_take_out():
			current = i
			last = i
			break
		i = posmod(i + dir, n)
	queue_redraw()
	return true


# That one into the hands (tests; owner 2026-12-17 had LB / RB each bring one) (the one there put away first). False: not carried, or
# already in the hands.
func take(icon: String) -> bool:
	for i in items.size():
		if items[i].inv_icon() != icon: continue
		if i == current: return false
		if current >= 0: items[current].inv_put_away()
		current = -1
		if items[i].inv_take_out():
			current = i
			last = i
			sel = i
		queue_redraw()
		return true
	return false


func holding() -> bool:
	return current >= 0


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED: queue_redraw()


func _process(delta: float) -> void:
	if sel >= 0 and sel != current and not items.is_empty():   # (the highlight breathes)
		_glow_t += delta
		queue_redraw()


# The icons, right to left from the bottom right corner: each item carried but not in the hands; the highlighted one
# in a yellow glow.
func _draw() -> void:
	if put_by: return
	var h := get_viewport_rect().size.y
	var unit := h / 1080.0
	var x := size.x - 40.0 * unit
	var y := size.y - 40.0 * unit
	icon_rects.resize(items.size())
	icon_rects.fill(null)
	for i in range(items.size() - 1, -1, -1):
		if i == current: continue
		var w := 0.0
		match items[i].inv_icon():
			"pocketpc": w = _pocketpc(Vector2(x, y), unit)
			"ipad": w = _ipad(Vector2(x, y), unit)
			"vita": w = _vita(Vector2(x, y), unit)
		var hgt := 40.0 * unit if items[i].inv_icon() == "vita" else 60.0 * unit
		icon_rects[i] = Rect2(x - w, y - hgt, w, hgt)
		x -= w + 16.0 * unit
	if sel >= 0 and sel < icon_rects.size() and icon_rects[sel] is Rect2:
		var r: Rect2 = icon_rects[sel]
		var breathe := 0.75 + 0.25 * sin(_glow_t * 4.0)
		for k in 4:   # (a soft glow: wider, fainter rings out from a bright one)
			var grow := (4.0 + k * 3.0) * unit
			var ring := StyleBoxFlat.new()
			ring.draw_center = false
			ring.border_color = Color(1.0, 0.82, 0.15, (0.9 if k == 0 else 0.35 / k) * breathe)
			ring.set_border_width_all(maxi(1, int(round((2.5 if k == 0 else 3.0) * unit))))
			ring.set_corner_radius_all(int(round((8.0 + k * 3.0) * unit)))
			draw_style_box(ring, r.grow(grow))
	# what moves the highlight and brings one out, quietly over the icons (owner 2026-12-22: "a subtle LB/RB text")
	var shown := 0
	var top := size.y
	for r in icon_rects:
		if r is Rect2:
			shown += 1
			top = minf(top, (r as Rect2).position.y)
	if shown > 0:
		var hint := "{LB}{RB}  {Y}" if items.size() > 1 else "{Y}"
		var w := Ui.line(self, Vector2.ZERO, 13.0 * unit, hint, Color(Ui.TEXT, 0.5), null, 0.0, false)
		Ui.line(self, Vector2(size.x - 40.0 * unit - w, top - 22.0 * unit), 13.0 * unit, hint, Color(Ui.TEXT, 0.5))


# A small iPad, upright, its bottom right corner at `at`: returns its width.
func _ipad(at: Vector2, unit: float) -> float:
	var s := Vector2(46, 60) * unit
	var r := Rect2(at - s, s)
	var body := StyleBoxFlat.new()
	body.bg_color = Color(0.08, 0.08, 0.09, 0.9)
	body.border_color = Color(0.78, 0.8, 0.84, 0.95)
	body.set_border_width_all(maxi(1, int(round(2.0 * unit))))
	body.set_corner_radius_all(int(round(7.0 * unit)))
	draw_style_box(body, r)
	var glass := Rect2(r.position + Vector2(6, 7) * unit, r.size - Vector2(12, 19) * unit)
	draw_rect(glass, Color(0.22, 0.42, 0.78, 0.95))
	for k in 3:   # (three rows of app icons)
		for j in 3:
			var c := glass.position + Vector2((j + 0.5) * glass.size.x / 3.0, (k + 0.5) * glass.size.y / 3.0)
			draw_rect(Rect2(c - Vector2(3, 3) * unit, Vector2(6, 6) * unit), Color(1, 1, 1, 0.75))
	draw_arc(Vector2(r.get_center().x, r.end.y - 6.0 * unit), 2.6 * unit, 0, TAU, 16, Color(0.78, 0.8, 0.84, 0.95), maxf(1.0, unit))
	return s.x


# A small Pocket PC, upright, its bottom right corner at `at`: returns its width.
func _pocketpc(at: Vector2, unit: float) -> float:
	var s := Vector2(36, 60) * unit
	var r := Rect2(at - s, s)
	var body := StyleBoxFlat.new()
	body.bg_color = Color(0.3, 0.31, 0.34, 0.9)
	body.border_color = Color(0.78, 0.8, 0.84, 0.95)
	body.set_border_width_all(maxi(1, int(round(2.0 * unit))))
	body.set_corner_radius_all(int(round(5.0 * unit)))
	draw_style_box(body, r)
	var glass := Rect2(r.position + Vector2(5, 6) * unit, Vector2(26, 35) * unit)
	draw_rect(glass, Color(0.05, 0.15, 0.4, 0.95))
	draw_rect(Rect2(glass.position, Vector2(glass.size.x, 5.0 * unit)), Color(0.15, 0.4, 0.85, 0.95))   # (its title bar)
	for k in 3: draw_rect(Rect2(glass.position + Vector2(3, 9 + k * 8) * unit, Vector2(16, 3) * unit), Color(1, 1, 1, 0.75))
	var key := Color(0.78, 0.8, 0.84, 0.95)
	draw_circle(Vector2(r.get_center().x, r.end.y - 10.0 * unit), 4.5 * unit, key)   # (its pad, a button each side)
	for o in [-11.0, 11.0]: draw_circle(Vector2(r.get_center().x + o * unit, r.end.y - 9.0 * unit), 2.0 * unit, key)
	return s.x


# A small Vita, lying landscape, its bottom right corner at `at`: returns its width.
func _vita(at: Vector2, unit: float) -> float:
	var s := Vector2(86, 40) * unit
	var r := Rect2(at - s, s)
	var body := StyleBoxFlat.new()
	body.bg_color = Color(0.06, 0.06, 0.07, 0.9)
	body.border_color = Color(0.78, 0.8, 0.84, 0.95)
	body.set_border_width_all(maxi(1, int(round(2.0 * unit))))
	body.set_corner_radius_all(int(round(18.0 * unit)))   # (its rounded ends)
	draw_style_box(body, r)
	var glass := Rect2(r.position + Vector2(22, 7) * unit, Vector2(42, 26) * unit)
	draw_rect(glass, Color(0.1, 0.55, 0.85, 0.95))
	for k in 3:   # (a web, TxK's way)
		var c := glass.get_center()
		draw_arc(c, (4.0 + k * 4.0) * unit, 0, TAU, 6, Color(0.6, 1.0, 1.0, 0.8), maxf(1.0, unit))
	var stick := Color(0.78, 0.8, 0.84, 0.95)
	draw_circle(r.position + Vector2(12, 26) * unit, 3.0 * unit, stick)   # (the sticks)
	draw_circle(r.position + Vector2(74, 26) * unit, 3.0 * unit, stick)
	draw_rect(Rect2(r.position + Vector2(8, 11) * unit, Vector2(8, 3) * unit), stick)    # (the d-pad, the buttons)
	draw_rect(Rect2(r.position + Vector2(10.5, 8.5) * unit, Vector2(3, 8) * unit), stick)
	for o in [Vector2(74, 8), Vector2(70, 12), Vector2(78, 12), Vector2(74, 16)]: draw_circle(r.position + o * unit, 1.6 * unit, stick)
	return s.x
