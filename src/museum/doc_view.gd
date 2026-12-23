# A DOCUMENT'S PAGES, READ (2026-12-23): a scanned manual or instruction sheet over the blurred walk, one page at a
# time - about.gd opens it from a game's info panel and hands it the pad while it is open. The pages are pictures
# (tools/museum/documents.py: Museum\documents\<tile>\<id>\01.webp ...), read off the main thread; the page shown and
# its neighbours are kept, no more.
#   LB / RB (or the d-pad)  the page before / after       RT / LT  closer / further out
#   the stick               moves the page                B, L3    back to the panel
# A page opens whole in the view; one much taller than wide (an instruction strip) as wide as is good to read, from its
# top. main.gd: the mouse moves the page, its wheel comes closer.
extends Control

const Ui := preload("res://ui.gd")

const TOP := 34.0        # the page's room, in 1080ths of the view's height
const FOOT := 74.0
const STRIP_W := 820.0   # a tall strip's width at first
const TALL := 2.0        # ... for a page this much taller than wide
const SHARP := 2.5       # the closest: a page's dot this many of the screen's (or CLOSEST times the first size)
const CLOSEST := 3.0

var is_open := false
var _dir := ""
var _title := ""
var _sizes: Array = []   # each page's [w, h]
var _page := 0
var _zoom := 1.0         # over the first size
var _at := Vector2.ZERO  # what the view's middle looks at, on the page (0 .. 1 each way)
var _tex := {}           # page -> ImageTexture
var _jobs := {}          # page -> [the thread pool's task, a box for its Image]
var _fade := 0.0
var _held := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visible = false


func open(dir: String, title: String, sizes: Array) -> void:
	_dir = dir
	_title = title
	_sizes = sizes
	is_open = true
	visible = true
	for n in ["prev", "next", "back"]: _held[n] = true   # (the press that opened it is not one here)
	_go(0)


func close() -> void:
	is_open = false
	visible = false
	_tex.clear()
	for p in _jobs: WorkerThreadPool.wait_for_task_completion(_jobs[p][0])
	_jobs.clear()


func _exit_tree() -> void:
	close()


func _go(p: int) -> void:
	_page = p
	_fade = 0.0
	var tall := _is_tall()
	if _tex.is_empty() or tall: _zoom = 1.0   # (else as close as the page before)
	_at = Vector2(0.5, 0.0)                   # (its top: _hold keeps the page in the view)
	for k in _tex.keys():
		if absi(k - p) > 1: _tex.erase(k)
	for k in [p, p + 1, p - 1]: _fetch(k)


func _fetch(p: int) -> void:
	if p < 0 or p >= _sizes.size() or _tex.has(p) or _jobs.has(p): return
	var file := _dir.path_join("%02d.webp" % (p + 1))
	var box := [null]
	_jobs[p] = [WorkerThreadPool.add_task(func() -> void:
		var im := Image.load_from_file(file)
		if im != null: im.generate_mipmaps()
		box[0] = im), box]


func _process(delta: float) -> void:
	if not is_open: return
	for p in _jobs.keys():
		if not WorkerThreadPool.is_task_completed(_jobs[p][0]): continue
		WorkerThreadPool.wait_for_task_completion(_jobs[p][0])
		var im: Image = _jobs[p][1][0]
		_jobs.erase(p)
		if im != null and absi(p - _page) <= 1: _tex[p] = ImageTexture.create_from_image(im)
		break   # (one a frame: each is a copy to the card)
	if _tex.has(_page): _fade = move_toward(_fade, 1.0, delta / 0.15)
	queue_redraw()


func _unit() -> float:
	return get_viewport_rect().size.y / 1080.0


func _is_tall() -> bool:
	return float(_sizes[_page][1]) / float(_sizes[_page][0]) > TALL


func _area() -> Rect2:
	var u := _unit()
	var v := get_viewport_rect().size
	return Rect2(24.0 * u, TOP * u, v.x - 48.0 * u, v.y - (TOP + FOOT) * u)


# The page's scale (the screen's dots for one of its own) whole in the view; as it first opens.
func _whole() -> float:
	var a := _area().size
	return minf(a.x / _sizes[_page][0], a.y / _sizes[_page][1])


func _first() -> float:
	return minf(STRIP_W * _unit(), _area().size.x) / _sizes[_page][0] if _is_tall() else _whole()


func _set_zoom(z: float) -> void:
	var first := _first()
	_zoom = clampf(z, _whole() / first, maxf(CLOSEST, SHARP / first))


# The page's place on the screen, the view kept on it (a side that fits stands in the middle).
func _hold() -> Rect2:
	var a := _area()
	var size := Vector2(_sizes[_page][0], _sizes[_page][1]) * _first() * _zoom
	for i in 2:
		var half := a.size[i] / size[i] / 2.0
		_at[i] = 0.5 if half >= 0.5 else clampf(_at[i], half, 1.0 - half)
	return Rect2(a.position + a.size / 2.0 - _at * size, size)


func _press(name: String, down: bool) -> bool:
	var was: bool = _held.get(name, false)
	_held[name] = down
	return down and not was


# The pad (d < 0: none) and the keys, once a frame while it is open.
func update(d: int, delta: float) -> void:
	var btn := func(b: int) -> bool: return d >= 0 and Input.is_joy_button_pressed(d, b)
	var key := func(k: int) -> bool: return Input.is_key_pressed(k)
	if _press("back", btn.call(JOY_BUTTON_B) or btn.call(JOY_BUTTON_LEFT_STICK) or key.call(KEY_BACKSPACE) or key.call(KEY_E)):
		close()
		return
	if _press("prev", btn.call(JOY_BUTTON_LEFT_SHOULDER) or btn.call(JOY_BUTTON_DPAD_LEFT) or key.call(KEY_PAGEUP) or key.call(KEY_LEFT)) and _page > 0: _go(_page - 1)
	if _press("next", btn.call(JOY_BUTTON_RIGHT_SHOULDER) or btn.call(JOY_BUTTON_DPAD_RIGHT) or key.call(KEY_PAGEDOWN) or key.call(KEY_RIGHT)) and _page < _sizes.size() - 1: _go(_page + 1)
	var closer := 0.0
	var move := Vector2.ZERO
	if d >= 0:
		closer = Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT) - Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT)
		for s in [[JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y], [JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]]:
			var v := Vector2(Input.get_joy_axis(d, s[0]), Input.get_joy_axis(d, s[1]))
			if v.length() > 0.2 and v.length() > move.length(): move = v.normalized() * minf((v.length() - 0.2) / 0.8, 1.0)
	if btn.call(JOY_BUTTON_DPAD_DOWN) or key.call(KEY_DOWN) or key.call(KEY_S): move.y = 1.0
	if btn.call(JOY_BUTTON_DPAD_UP) or key.call(KEY_UP) or key.call(KEY_W): move.y = -1.0
	if key.call(KEY_D): move.x = 1.0
	if key.call(KEY_A): move.x = -1.0
	if key.call(KEY_SPACE): closer = 1.0
	if key.call(KEY_C): closer = -1.0
	if absf(closer) > 0.08: _set_zoom(_zoom * exp(closer * 1.5 * delta))
	if move != Vector2.ZERO: pan(-move * move.length() * 1300.0 * _unit() * delta)


# The page moved by so much of the screen (the mouse: main.gd).
func pan(by: Vector2) -> void:
	var r := _hold()
	_at -= by / r.size


func wheel(steps: float) -> void:
	_set_zoom(_zoom * pow(1.15, -steps))


func _draw() -> void:
	if not is_open: return
	var u := _unit()
	var v := get_viewport_rect().size
	var r := _hold()
	draw_rect(r.grow(1.0), Color(0, 0, 0, 0.5))
	draw_rect(r, Color(0.2, 0.19, 0.18))   # (the paper to come)
	if _tex.has(_page): draw_texture_rect(_tex[_page], r, false, Color(1, 1, 1, _fade))
	# the foot: its name and page, what the buttons do (over a page come close, too)
	draw_rect(Rect2(0, v.y - (FOOT - 14.0) * u, v.x, (FOOT - 14.0) * u), Color(0.04, 0.035, 0.035, 0.97))
	var fy := v.y - (FOOT - 14.0) * u * 0.5
	var fs := int(18.0 * u)
	var name := _title + ("   %d / %d" % [_page + 1, _sizes.size()] if _sizes.size() > 1 else "")
	draw_string(Ui.weight(600), Vector2(40.0 * u, fy + fs * 0.36), name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.96, 0.93, 0.86))
	var hint := ("{LB:Page Up}{RB:Page Down} Page    " if _sizes.size() > 1 else "") + "{LT}{RT} Zoom    {STICK} Move    {B:Backspace} Back"
	var w := Ui.line(self, Vector2.ZERO, 18.0 * u, hint, Ui.DIM, Ui.weight(450), 0.0, false)
	Ui.line(self, Vector2(v.x - 40.0 * u - w, fy), 18.0 * u, hint, Ui.DIM, Ui.weight(450))
