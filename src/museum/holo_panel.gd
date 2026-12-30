# THE HOLODECK'S PANEL (owner 2026-12-19: "rework the selection panel to have a sci-fi aesthetic. Clicking the panel will
# focus it to step through its options with the dpad, stick and buttons ... The UI for the panel should be sleek and
# Star Trek Next Generation influenced"). A slab of black glass on a foot, its picture the same on both faces (the
# visitor plays with it behind them and walks back to it): a frame of rounded bars and elbows down the left and along
# the top and bottom, the sections as blocks in the frame, the section's rows as pills - flat colour on black, caps,
# nothing shaded. Ours: Inter and the museum's orange with the frame's other colours beside it.
# The room (room8.gd) owns what the rows are and what they do:
#   set_tabs([{title, colour}])      the sections
#   set_rows(tab, rows)              a section's rows: {id, text, note, value, off} (value: shown at the right, changed
#                                    with left / right; off: listed but can't be picked - its note says why)
#   set_status(left, right)          the line under the title
#   on_pick(tab, id)  on_step(tab, id, dir)  on_back(tab) -> bool (true: taken)  on_close()
# and each frame, focused, gives it the pad: step(delta, buttons, axes).
# It draws over a game's picture (the games fill the view with no depth test at priority 100: this is 110 and up).
extends Node3D

const Ui := preload("res://ui.gd")
const Look := preload("res://look.gd")
const PX := Vector2i(1600, 960)
const SIZE := Vector2(1.9, 1.14)        # the glass: across, high
const FOOT := 0.78                      # the glass's foot above the floor
const ROWS := 8                         # rows shown at once
const BLACK := Color(0.0, 0.0, 0.0)
const PEACH := Color(1.0, 0.78, 0.56)
const LAVENDER := Color(0.76, 0.66, 0.98)
const BLUE := Color(0.5, 0.66, 1.0)
const SALMON := Color(0.93, 0.48, 0.4)
const SAND := Color(0.98, 0.9, 0.62)
const A := 0
const B := 1
const LB := 9
const RB := 10
const UP := 11
const DOWN := 12
const LEFT := 13
const RIGHT := 14

var tabs: Array = []
var rows: Array = []                    # per tab
var tab := 0
var row: Array[int] = []                # per tab: the row the cursor is on
var top: Array[int] = []                # per tab: the first row shown
var status := ["", ""]
var focused := false
var ps := false                         # a PlayStation pad's glyphs
var on_pick: Callable
var on_step: Callable
var on_back: Callable
var on_close: Callable
var vp: SubViewport
var face: Control
var _was := 0
var _held := 0.0                        # how long a direction has been held (its repeat)
var _dir := 0
var _dirty := true
var caps: Font
var caps_bold: Font
var light: Font


func setup(layers: int) -> void:
	caps = _font(600, 2)
	caps_bold = _font(700, 1)
	light = _font(300, 6)
	vp = SubViewport.new()
	vp.size = PX
	vp.transparent_bg = false
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	face = Face.new()
	face.panel = self
	face.size = Vector2(PX)
	vp.add_child(face)
	# the glass, both faces; a thin dark body between them, a foot
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, depth_draw_always, cull_back;
uniform sampler2D view : source_color, filter_linear_mipmap;
uniform float gain = 1.0;
void fragment() { ALBEDO = texture(view, UV).rgb * gain; ALPHA = 1.0; }
"""
	var glass := ShaderMaterial.new()
	glass.shader = sh
	glass.set_shader_parameter("view", vp.get_texture())
	glass.render_priority = 112
	var body := StandardMaterial3D.new()
	body.albedo_color = Color(0.02, 0.022, 0.028)
	body.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	body.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	body.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
	body.render_priority = 110
	var edge := body.duplicate() as StandardMaterial3D
	edge.albedo_color = Color(0.55, 0.32, 0.1)
	edge.render_priority = 111
	for s in [1.0, -1.0]:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = SIZE
		q.mesh = qm
		q.material_override = glass
		q.position = Vector3(0, FOOT + SIZE.y / 2.0, s * 0.026)
		q.rotation.y = 0.0 if s > 0.0 else PI
		q.layers = layers
		add_child(q)
	Look.box(self, Vector3(-SIZE.x / 2.0 - 0.03, FOOT - 0.03, -0.024), Vector3(SIZE.x / 2.0 + 0.03, FOOT + SIZE.y + 0.03, 0.024), body, layers)
	Look.box(self, Vector3(-SIZE.x / 2.0 - 0.03, FOOT - 0.045, -0.03), Vector3(SIZE.x / 2.0 + 0.03, FOOT - 0.03, 0.03), edge, layers)
	Look.box(self, Vector3(-0.07, 0.05, -0.05), Vector3(0.07, FOOT - 0.045, 0.05), body, layers)
	Look.box(self, Vector3(-0.42, 0.0, -0.22), Vector3(0.42, 0.05, 0.22), body, layers)
	Look.box(self, Vector3(-0.42, 0.05, -0.22), Vector3(0.42, 0.058, 0.22), edge, layers)


func _font(w: int, spacing: int) -> Font:
	var v := FontVariation.new()
	v.base_font = Ui.font if Ui.font != null else ThemeDB.fallback_font
	if Ui.font is FontFile: v.variation_opentype = {"wght": w}
	v.spacing_glyph = spacing
	return v


func set_tabs(t: Array) -> void:
	tabs = t
	rows.resize(t.size())
	row.resize(t.size())
	top.resize(t.size())
	for i in t.size():
		if rows[i] == null: rows[i] = []
	redraw()


func set_rows(i: int, r: Array) -> void:
	if i < 0 or i >= rows.size(): return
	rows[i] = r
	row[i] = clampi(row[i], 0, maxi(0, r.size() - 1))
	_keep(i)
	redraw()


func set_status(left: String, right: String) -> void:
	if status[0] == left and status[1] == right: return
	status = [left, right]
	redraw()


func focus(on: bool) -> void:
	if focused == on: return
	focused = on
	_was = 0xFFFF            # (the press that opened it is not a press here)
	_dir = 0
	redraw()


func redraw() -> void:
	_dirty = true


# The cursor on a row by its id (the room: where the visitor's last choice is).
func go(i: int, id: String) -> void:
	if i < 0 or i >= rows.size(): return
	for k in rows[i].size():
		if str(rows[i][k].get("id", "")) == id:
			row[i] = k
			_keep(i)
			redraw()
			return


func _keep(i: int) -> void:
	top[i] = clampi(top[i], maxi(0, row[i] - ROWS + 1), row[i])
	top[i] = clampi(top[i], 0, maxi(0, rows[i].size() - ROWS))


func _process(_delta: float) -> void:
	if _dirty:
		_dirty = false
		face.queue_redraw()
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE


# The pad, while focused: the d-pad or the left stick steps (held: it repeats), A picks, B back, LB / RB the sections.
func step(delta: float, buttons: int, axes: Array) -> void:
	if not focused or tabs.is_empty(): return
	var dir := 0
	if (buttons & (1 << UP)) != 0 or int(axes[1]) < -18000: dir = UP
	elif (buttons & (1 << DOWN)) != 0 or int(axes[1]) > 18000: dir = DOWN
	elif (buttons & (1 << LEFT)) != 0 or int(axes[0]) < -18000: dir = LEFT
	elif (buttons & (1 << RIGHT)) != 0 or int(axes[0]) > 18000: dir = RIGHT
	var go_dir := 0
	if dir != _dir:
		_dir = dir
		_held = 0.0
		go_dir = dir
	elif dir != 0:
		_held += delta
		if _held > 0.42:
			_held -= 0.11
			go_dir = dir
	var pressed := buttons & ~_was
	_was = buttons
	if go_dir != 0: _move(go_dir)
	if (pressed & (1 << LB)) != 0: _tab(-1)
	if (pressed & (1 << RB)) != 0: _tab(1)
	if (pressed & (1 << A)) != 0:
		var r := _row()
		# (an off row can't be picked - unless it is one to buy: greyed, but A opens its Steam page - room8.gd)
		if not r.is_empty() and (not bool(r.get("off", false)) or bool(r.get("buy", false))) and on_pick.is_valid(): on_pick.call(tab, str(r.get("id", "")))
	if (pressed & (1 << B)) != 0:
		if not (on_back.is_valid() and on_back.call(tab)) and on_close.is_valid(): on_close.call()


func _row() -> Dictionary:
	if tab >= rows.size() or rows[tab].is_empty(): return {}
	return rows[tab][clampi(row[tab], 0, rows[tab].size() - 1)]


func _tab(d: int) -> void:
	var n := clampi(tab + d, 0, tabs.size() - 1)
	if n == tab: return
	tab = n
	redraw()


func _move(dir: int) -> void:
	var n: int = rows[tab].size()
	if dir == UP or dir == DOWN:
		if n == 0: return
		row[tab] = clampi(row[tab] + (1 if dir == DOWN else -1), 0, n - 1)
		_keep(tab)
		redraw()
		return
	var r := _row()
	if r.has("value") and on_step.is_valid():   # (a setting: left / right change it)
		on_step.call(tab, str(r.get("id", "")), 1 if dir == RIGHT else -1)
		return
	_tab(1 if dir == RIGHT else -1)


# ------------------------------------------------------------------------------------------------- the picture

class Face extends Control:
	var panel: Node3D

	func _bar(r: Rect2, c: Color, tl := 0.0, tr := 0.0, br := 0.0, bl := 0.0) -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = c
		sb.corner_radius_top_left = int(tl)
		sb.corner_radius_top_right = int(tr)
		sb.corner_radius_bottom_right = int(br)
		sb.corner_radius_bottom_left = int(bl)
		sb.corner_detail = 12
		sb.anti_aliasing = true
		draw_style_box(sb, r)

	func _words(f: Font, at: Vector2, text: String, size: int, c: Color, right := false, width := -1.0) -> void:
		if right:
			while width > 0.0 and size > 12 and f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width: size -= 1   # (a long name: smaller)
			var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			draw_string(f, at - Vector2(w, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)
		else:
			draw_string(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, width, size, c)

	func _draw() -> void:
		var p := panel
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0))
		if p.tabs.is_empty(): return
		var accent: Color = Ui.ACCENT
		var cur: Dictionary = p.tabs[p.tab]
		var col: Color = cur.colour
		var dim := 1.0 if p.focused else 0.62
		var L := 28.0
		var W := 222.0                       # the frame's column
		var X := L + W                       # the content's left
		var R := size.x - 28.0
		# THE FRAME: the top elbow and its bar, the sections down the column, a spacer, the bottom elbow and its bar
		_bar(Rect2(L, 28, W + 60, 124), accent * dim, 76)
		_bar(Rect2(X, 66, 120, 100), Color(0, 0, 0), 42)
		_bar(Rect2(X + 60, 28, 500, 38), accent * dim)
		_bar(Rect2(X + 568, 28, 150, 38), SAND * dim)
		_bar(Rect2(X + 726, 28, 54, 38), LAVENDER * dim)
		_bar(Rect2(X + 788, 28, 110, 38), BLUE * dim, 0, 19, 19, 0)
		_words(p.caps_bold, Vector2(L + W - 16, 138), "01-%03d" % (47 + p.tab * 113), 24, Color(0, 0, 0), true)
		_words(p.light, Vector2(R, 68), "HOLODECK", 60, accent * dim, true)
		var y := 160.0
		for i in p.tabs.size():
			var t: Dictionary = p.tabs[i]
			var on: bool = i == p.tab
			var c: Color = (t.colour as Color) * (dim if on else dim * 0.72)
			_bar(Rect2(L, y, W + (26.0 if on else 0.0), 92), c, 0, 0, (46.0 if on else 0.0), 0)
			_words(p.caps_bold, Vector2(L + W - 16, y + 80), str(t.title), 25, Color(0, 0, 0), true, W - 28)
			y += 100.0
		_bar(Rect2(L, y, W, 824 - y), accent * 0.42 * dim)
		_bar(Rect2(L, 832, W + 60, 100), accent * dim, 0, 0, 0, 70)
		_bar(Rect2(X, 824, 120, 72), Color(0, 0, 0), 0, 0, 0, 40)
		_bar(Rect2(X + 60, 896, 240, 36), accent * dim)
		_bar(Rect2(X + 308, 896, 90, 36), LAVENDER * dim)
		_bar(Rect2(X + 406, 896, R - X - 406, 36), col * dim, 0, 18, 18, 0)
		# the section's name, the status line
		_words(p.caps, Vector2(X + 62, 128), str(cur.get("name", cur.title)), 40, col * dim)
		if str(p.status[0]) != "": _words(p.caps, Vector2(X + 62, 170), str(p.status[0]), 22, SAND * dim)
		if str(p.status[1]) != "": _words(p.caps, Vector2(R, 170), str(p.status[1]), 22, accent * dim, true)
		# THE ROWS: pills - a cap with the row's number, the name, the value at the right; the cursor's is lit
		var list: Array = p.rows[p.tab]
		var first: int = p.top[p.tab]
		var ry := 196.0
		var rh := 66.0
		for k in range(first, mini(list.size(), first + ROWS)):
			var r: Dictionary = list[k]
			var sel: bool = k == p.row[p.tab]
			var off := bool(r.get("off", false))
			var base: Color = col * (0.32 if off else 0.8)
			if bool(r.get("mark", false)): base = SAND * 0.8
			var c: Color = (Color(1.0, 0.96, 0.86) if sel and p.focused else base.lerp(Color(1, 1, 1), 0.25) if sel else base) * (1.0 if p.focused else 0.7)
			var x0 := X + 62.0
			var has_value := r.has("value")
			var x1 := R - (330.0 if has_value else 0.0)
			_bar(Rect2(x0, ry, 84, rh - 8), c, 29, 0, 0, 29)
			_bar(Rect2(x0 + 92, ry, x1 - x0 - 92, rh - 8), c, 0, (0.0 if has_value else 29.0), (0.0 if has_value else 29.0), 0)
			_words(p.caps_bold, Vector2(x0 + 72, ry + 41), "%02d" % (k + 1), 22, Color(0, 0, 0), true)
			_words(p.caps_bold, Vector2(x0 + 112, ry + 42), str(r.get("text", "")), 27, Color(0, 0, 0), false, x1 - x0 - 130)
			var note := str(r.get("note", ""))
			if note != "": _words(p.caps, Vector2(x1 - 24, ry + 40), note, 19, Color(0, 0, 0, 0.78), true)
			if has_value:
				_bar(Rect2(x1 + 8, ry, R - x1 - 8, rh - 8), (Color(1.0, 0.96, 0.86) if sel and p.focused else col * 0.9) * (1.0 if p.focused else 0.7), 0, 29, 29, 0)
				var v := str(r.value)
				var vw: float = p.caps_bold.get_string_size(v, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
				_words(p.caps_bold, Vector2(x1 + 8 + (R - x1 - 8 - vw) / 2.0, ry + 41), v, 25, Color(0, 0, 0))
				if sel and p.focused:
					_words(p.caps_bold, Vector2(x1 + 30, ry + 41), "<", 25, Color(0, 0, 0))
					_words(p.caps_bold, Vector2(R - 30, ry + 41), ">", 25, Color(0, 0, 0), true)
			if sel and p.focused: _bar(Rect2(X + 28, ry + 8, 18, rh - 24), accent, 9, 9, 9, 9)
			ry += rh
		# more above / below
		if first > 0: _words(p.caps, Vector2(R, 190), "MORE  ^", 18, col * dim, true)
		if first + ROWS < list.size(): _words(p.caps, Vector2(R, 742), "MORE  v   %d OF %d" % [p.row[p.tab] + 1, list.size()], 18, col * dim, true)
		# what the pad does, along the bottom
		var hy := 790.0
		if p.focused:
			var r2: Dictionary = p._row()
			var parts := ["dpad", "Choose", "a", "Select"]
			if r2.has("value"): parts = ["dpad", "Choose, change", "a", "Select"]
			parts.append_array(["lb", "", "rb", "Section", "b", "Step back"])
			Ui.hints(self, Vector2(X + 62, hy), 24.0, parts, p.ps, Color(0.78, 0.78, 0.82))
		else:
			_words(p.caps, Vector2(X + 62, hy + 8), "STAND BEFORE THE PANEL TO USE IT", 22, Color(0.55, 0.55, 0.6))
