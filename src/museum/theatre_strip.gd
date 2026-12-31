# THE THEATRE'S CONTROLS (2026-12-29: "We should be able to control the lightsynth and music from anywhere once
# playing"): a slim strip along the foot of the view, over the picture - X, from wherever one stands in the holodeck.
# One row of cells: left / right a cell, up / down its value, at once; the left stick and the triggers go on playing the
# synth, LB / RB its last / next effect, Y one at random; A opens the cell's own card where there is one - the other
# rooms' panel (zone_panel.gd, which this is: every effect in a grid, the settings, the albums), B back to the strip.
# X or B: the strip away.
# The room fills it (room8.gd), through its desk (synth_desk.gd):
#   cells() -> [{id, name, value, card}]   card: the panel's tab A opens (-1: none)
#   on_step(id, dir)    up (+1) / down (-1) in a cell
#   on_choose(id)       A on a cell with no card
#   on_effect(dir)      LB / RB (-1, 1), Y (0: at random)
extends "res://zone_panel.gd"

var cells: Callable
var on_step: Callable
var on_choose: Callable
var on_effect: Callable
var foot: Callable                  # () -> String: a note in place of the buttons ("": none)
var card := false                   # the panel itself is up (A), the strip away
var at := 1                         # the cell
var _wide := {}                     # each cell's share of the strip, easing


func open(first_tab: int) -> void:
	super.open(first_tab)
	card = false
	host.synth_show(9)


func close() -> void:
	super.close()
	card = false


func _press_all() -> void:          # (what is held now is not a press in what comes next)
	for n in ["x", "a", "b", "y", "lb", "rb", "up", "down", "left", "right"]: _held[n] = true


func step(d: int) -> bool:
	if card:
		var stay := super.step(d)
		if stay and shown: return true
		card = false
		shown = true
		_press_all()
		host.synth_show(9)
		return true
	pad = d
	var jb := func(b: int) -> bool: return d >= 0 and Input.is_joy_button_pressed(d, b)
	var key := func(k: int) -> bool: return Input.is_key_pressed(k)
	if _hit("b", jb.call(JOY_BUTTON_B) or key.call(KEY_BACKSPACE)): return false
	if _hit("x", jb.call(JOY_BUTTON_X) or key.call(KEY_F)): return false
	var list: Array = cells.call()
	at = clampi(at, 0, list.size() - 1)
	if _hit("left", jb.call(JOY_BUTTON_DPAD_LEFT) or key.call(KEY_LEFT), true): at = posmod(at - 1, list.size())   # (round from the end)
	if _hit("right", jb.call(JOY_BUTTON_DPAD_RIGHT) or key.call(KEY_RIGHT), true): at = posmod(at + 1, list.size())
	if _hit("up", jb.call(JOY_BUTTON_DPAD_UP) or key.call(KEY_UP), true): on_step.call(list[at].id, 1)
	if _hit("down", jb.call(JOY_BUTTON_DPAD_DOWN) or key.call(KEY_DOWN), true): on_step.call(list[at].id, -1)
	if _hit("lb", jb.call(JOY_BUTTON_LEFT_SHOULDER) or key.call(KEY_PAGEUP), true): on_effect.call(-1)
	if _hit("rb", jb.call(JOY_BUTTON_RIGHT_SHOULDER) or key.call(KEY_PAGEDOWN), true): on_effect.call(1)
	if _hit("y", jb.call(JOY_BUTTON_Y) or key.call(KEY_R)): on_effect.call(0)
	if _hit("a", jb.call(JOY_BUTTON_A) or key.call(KEY_ENTER) or key.call(KEY_SPACE)):
		if int(list[at].card) >= 0: open_card(int(list[at].card))
		else: on_choose.call(list[at].id)
	var stick := Vector2.ZERO
	var lt := 0.0
	var rt := 0.0
	if d >= 0:
		stick = Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), Input.get_joy_axis(d, JOY_AXIS_LEFT_Y))
		lt = Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT)
		rt = Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT)
	if host.vlm2_plays():
		var pull: Array = Vlm2Hands.axes(d)
		lt = pull[0] / 32767.0
		rt = pull[1] / 32767.0
	stick += Vector2(float(key.call(KEY_D)) - float(key.call(KEY_A)), float(key.call(KEY_S)) - float(key.call(KEY_W)))
	stick = stick.limit_length(1.0)
	host.synth_pad = [0, [int(stick.x * 32767.0), int(stick.y * 32767.0), 0, 0, int(lt * 32767.0), int(rt * 32767.0)]]
	return true


func open_card(t: int) -> void:
	card = true
	shown = true
	_press_all()
	_go_tab(t)


func hidden_prompt() -> String:
	return ""


func _process(delta: float) -> void:
	super._process(delta)
	if not visible or not cells.is_valid(): return
	var list: Array = cells.call()
	for i in list.size():
		_wide[i] = lerpf(float(_wide.get(i, 1.0)), 1.75 if i == at else 1.0, 1.0 - exp(-delta * 14.0))


# As much of `s` as fits in w ("..." where it is cut).
func _fit(f: Font, s: String, fs: int, w: float) -> String:
	if f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= w: return s
	while s.length() > 1 and f.get_string_size(s + "...", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w: s = s.left(s.length() - 1)
	return s.strip_edges() + "..."


func _draw() -> void:
	if card:
		super._draw()
		return
	if ease_k <= 0.001 or not cells.is_valid(): return
	var list: Array = cells.call()
	if list.is_empty(): return
	var view := get_viewport_rect().size
	var text_pct: float = main.menu.text_pct if main.menu != null and "text_pct" in main.menu else 100.0
	var u := maxf(view.y / 1080.0, 0.86) * (0.85 + 0.15 * text_pct / 100.0) * Ui.big
	var e := 1.0 - pow(1.0 - ease_k, 3.0)
	var white := Color(Ui.TEXT, e)
	var dim := Color(Ui.DIM, e)
	var faint := Color(Ui.DIM, e * 0.8)
	var accent := Color(Ui.ACCENT, e)
	var w := minf(view.x - 64.0 * u, 1640.0 * u)
	var h := 122.0 * u
	var x0 := (view.x - w) / 2.0
	var y0 := view.y - h - 30.0 * u + (1.0 - e) * 30.0 * u
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.012, 0.012, 0.02, 0.8 * e)
	sb.border_color = Color(1, 1, 1, 0.07 * e)
	sb.set_border_width_all(maxi(1, int(u)))
	sb.set_corner_radius_all(int(16.0 * u))
	sb.anti_aliasing = true
	draw_style_box(sb, Rect2(x0, y0, w, h))
	var inset := 26.0 * u
	var all := 0.0
	for i in list.size(): all += float(_wide.get(i, 1.0))
	var x := x0 + inset
	var room := w - inset * 2.0
	for i in list.size():
		var c: Dictionary = list[i]
		var cw := room * float(_wide.get(i, 1.0)) / all
		var sel := i == at
		var tw := cw - 20.0 * u
		if sel:
			draw_rect(Rect2(x, y0, cw - 20.0 * u, 3.0 * u), accent)
			tw -= 20.0 * u
		var name_fs := int(14.0 * u)
		var val_fs := int(20.0 * u)
		var nf := Ui.weight(500)
		var vf := Ui.weight(600 if sel else 420)
		draw_string(nf, Vector2(x, y0 + 32.0 * u), _fit(nf, c.name, name_fs, tw), HORIZONTAL_ALIGNMENT_LEFT, -1, name_fs, accent if sel else faint)
		draw_string(vf, Vector2(x, y0 + 60.0 * u), _fit(vf, c.value, val_fs, tw), HORIZONTAL_ALIGNMENT_LEFT, -1, val_fs, white if sel else dim)
		if sel:                         # (up / down change it)
			var ax := x + cw - 28.0 * u
			var k := 5.5 * u
			draw_polyline(PackedVector2Array([Vector2(ax - k, y0 + 41.0 * u), Vector2(ax, y0 + 41.0 * u - k), Vector2(ax + k, y0 + 41.0 * u)]), accent, 2.0 * u, true)
			draw_polyline(PackedVector2Array([Vector2(ax - k, y0 + 53.0 * u), Vector2(ax, y0 + 53.0 * u + k), Vector2(ax + k, y0 + 53.0 * u)]), accent, 2.0 * u, true)
		x += cw
	var fy := y0 + h - 25.0 * u
	draw_rect(Rect2(x0 + inset, fy - 19.0 * u, room, maxf(1.0, u)), Color(1, 1, 1, 0.07 * e))
	var note_: String = note if note_t > 0.0 else foot.call() if foot.is_valid() else ""
	if note_ != "":
		draw_string(Ui.weight(500), Vector2(x0 + inset, fy + 6.0 * u), note_, HORIZONTAL_ALIGNMENT_LEFT, -1, int(15.0 * u), accent)
		return
	var more: String = list[at].get("a", "")
	var line := "{DPAD:Arrows} Choose and change      " + ("{A:Enter} %s      " % more if more != "" else "") + "{LB:PgUp}{RB:PgDn} Effect      {Y:R} Surprise      {STICK} Play it      " + (Vlm2Hands.LINE + "      " if host.vlm2_plays() else "") + "{X:F} Hide"
	Ui.line(self, Vector2(x0 + inset, fy), 15.0 * u, line, dim)
