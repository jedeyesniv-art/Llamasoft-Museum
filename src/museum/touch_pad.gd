# touch_pad.gd - THE MUSEUM BY FINGERS (Android; docs/android/ANDROID.md THE MUSEUM): a pad drawn over the picture, which the
# museum sees as one more controller (number PAD: Input.parse_input_event), so every room, game and prompt works as with
# a real one. There while no real controller is (main.gd joypads). The left half: a stick wherever the thumb lands, walking.
# The right half: the look; a quick tap there is A. The buttons in the corners. As src/android/touch.cpp's in the games.
# Tests on a PC: --x=touchpad (the mouse is a finger).
extends CanvasLayer

const PAD := 6                       # (the tests' pretend pad is 7: neon_pad_check.gd)
const TAP_S := 0.25
const UNIT := 0.115                  # of the picture's short side
# button (or -1 / -2: LT / RT), its letters, its place in units from a corner (+ left / top, - right / bottom), its radius
const PLACES := [
	[JOY_BUTTON_A, "A", -1.5, -1.4, 0.72], [JOY_BUTTON_B, "B", -0.9, -2.95, 0.55], [JOY_BUTTON_X, "X", -2.9, -1.0, 0.55],
	[JOY_BUTTON_Y, "Y", -2.45, -2.5, 0.55], [JOY_BUTTON_LEFT_SHOULDER, "LB", 2.4, 0.9, 0.5], [JOY_BUTTON_RIGHT_SHOULDER, "RB", -2.4, 0.9, 0.5],
	[-1, "LT", 1.0, 0.9, 0.5], [-2, "RT", -1.0, 0.9, 0.5], [JOY_BUTTON_START, "START", -0.95, 2.1, 0.45], [JOY_BUTTON_BACK, "BACK", 0.95, 2.1, 0.45],
	[JOY_BUTTON_LEFT_STICK, "L3", 0.95, 3.4, 0.4], [JOY_BUTTON_RIGHT_STICK, "R3", -0.95, 3.4, 0.4]]
# the d-pad, there only while something on the screen asks for it (main.gd _wants_dpad): right of the panels
const DPAD := [
	[JOY_BUTTON_DPAD_UP, "^", 7.6, -2.6, 0.5], [JOY_BUTTON_DPAD_DOWN, "v", 7.6, -0.9, 0.5],
	[JOY_BUTTON_DPAD_LEFT, "<", 6.75, -1.75, 0.5], [JOY_BUTTON_DPAD_RIGHT, ">", 8.45, -1.75, 0.5]]

var on := false
var dpad := false
var dpad_x := 0.0                    # ... moved along (units): the holodeck's panel is in the middle
var lift := 0.0                      # the lower buttons raised (units): above the theatre's strip
var panel := false                   # a tall panel up on the left: no L3 over it
var fingers := {}                    # index -> {kind, from, at, since, far, button}
var _down := {}                      # what the pretend pad has held
var _axis := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _late := []                      # [seconds, button]: a tap's button let go a moment later
var _face: Control
var _drawn := []                     # how it looked when it was last drawn


func _init() -> void:
	layer = 90
	_face = Control.new()
	_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.draw.connect(_draw_face)
	add_child(_face)


static func wanted(tries: PackedStringArray) -> bool:
	return OS.get_name() == "Android" or tries.has("touchpad")


func _unit() -> float:
	var s := _face.get_viewport_rect().size
	return minf(s.x, s.y) * UNIT


func _place(p: Array) -> Vector2:
	var s := _face.get_viewport_rect().size
	var u := _unit()
	if p[0] >= JOY_BUTTON_DPAD_UP and p[0] <= JOY_BUTTON_DPAD_RIGHT: return Vector2((p[2] + dpad_x) * u, s.y + (p[3] - lift) * u)
	return Vector2(p[2] * u if p[2] > 0 else s.x + p[2] * u, p[3] * u if p[3] > 0 else s.y + (p[3] - lift) * u)


func _input(ev: InputEvent) -> void:
	if ev is InputEventJoypadButton and ev.device != PAD and ev.pressed: _let_go()
	if not on: return
	if ev is InputEventScreenTouch:
		if ev.pressed: _land(ev.index, ev.position)
		else: _lift(ev.index)
		get_viewport().set_input_as_handled()
	elif ev is InputEventScreenDrag:
		if fingers.has(ev.index):
			var f: Dictionary = fingers[ev.index]
			f.at = ev.position
			f.far = maxf(f.far, (f.at - f.from).length())
		get_viewport().set_input_as_handled()


func _places() -> Array:
	var all: Array = PLACES + DPAD if dpad else PLACES
	return all.filter(func(p): return p[0] != JOY_BUTTON_LEFT_STICK) if panel else all


func _land(i: int, at: Vector2) -> void:
	var f := {"kind": "left" if at.x < _face.get_viewport_rect().size.x * 0.5 else "right", "from": at, "at": at, "last": at, "since": Time.get_ticks_msec(), "far": 0.0, "button": 0}
	for p in _places():
		if at.distance_to(_place(p)) <= p[4] * _unit() * 1.25:
			f.kind = "button"
			f.button = p[0]
			_press(p[0], true)
			break
	fingers[i] = f


func _lift(i: int) -> void:
	if not fingers.has(i): return
	var f: Dictionary = fingers[i]
	fingers.erase(i)
	if f.kind == "button": _late.append([0.05, f.button])   # (a tap down and up between two frames counts)
	elif f.kind == "right" and Time.get_ticks_msec() - int(f.since) < TAP_S * 1000 and f.far < _unit() * 0.25:
		_press(JOY_BUTTON_A, true)
		_late.append([0.1, JOY_BUTTON_A])


func _press(b: int, down: bool) -> void:
	if _down.get(b, false) == down: return
	_down[b] = down
	if b < 0:
		_move(JOY_AXIS_TRIGGER_LEFT if b == -1 else JOY_AXIS_TRIGGER_RIGHT, 1.0 if down else 0.0)
		return
	var ev := InputEventJoypadButton.new()
	ev.device = PAD
	ev.button_index = b as JoyButton
	ev.pressed = down
	ev.pressure = 1.0 if down else 0.0
	Input.parse_input_event(ev)


func _move(a: int, v: float) -> void:
	if is_equal_approx(_axis[a], v): return
	_axis[a] = v
	var ev := InputEventJoypadMotion.new()
	ev.device = PAD
	ev.axis = a as JoyAxis
	ev.axis_value = v
	Input.parse_input_event(ev)


# Android's own Back: the pad's, a tap.
func back() -> void:
	_press(JOY_BUTTON_BACK, true)
	_late.append([0.1, JOY_BUTTON_BACK])


func _let_go() -> void:
	fingers.clear()
	_late.clear()
	for b in _down.keys(): _press(b, false)
	for a in 4: _move(a, 0.0)


func step(want: bool, delta: float) -> void:
	if on and not want: _let_go()
	on = want
	visible = on
	for t in _late.duplicate():
		t[0] -= delta
		if t[0] <= 0.0:
			_late.erase(t)
			if not fingers.values().any(func(f): return f.kind == "button" and f.button == t[1]): _press(t[1], false)
	if not on: return
	var u := _unit()
	var left := Vector2.ZERO
	var right := Vector2.ZERO
	for f in fingers.values():
		var d: Vector2 = (f.at - f.from) / u
		if f.kind == "left":
			if d.length() > 1.0: f.from = f.at - d.normalized() * u   # (its centre towed along behind the thumb)
			left = d.limit_length(1.0)
		elif f.kind == "right":
			if d.length() > 1.3: f.from = f.at - d.normalized() * u * 1.3
			right = (d / 1.3).limit_length(1.0)
	_move(JOY_AXIS_LEFT_X, left.x)
	_move(JOY_AXIS_LEFT_Y, left.y)
	_move(JOY_AXIS_RIGHT_X, right.x)
	_move(JOY_AXIS_RIGHT_Y, right.y)
	# (drawn again only when it looks different: its circles and rings, made anew every frame, took 2 ms of a phone's)
	var looks := [_down.values(), dpad, dpad_x, lift, panel, _face.get_viewport_rect().size, fingers.values().map(func(f): return [] if f.kind == "button" else [f.from, f.at])]
	if looks != _drawn:
		_drawn = looks
		_face.queue_redraw()


func _draw_face() -> void:
	var u := _unit()
	var font := ThemeDB.fallback_font
	for p in _places():
		var c := _place(p)
		var held: bool = _down.get(p[0], false)
		_face.draw_circle(c, p[4] * u, Color(1, 1, 1, 0.35 if held else 0.1))
		_face.draw_arc(c, p[4] * u, 0, TAU, 40, Color(1, 1, 1, 0.4), maxf(1.5, u * 0.03), true)
		if p[0] >= JOY_BUTTON_DPAD_UP and p[0] <= JOY_BUTTON_DPAD_RIGHT:   # (an arrow)
			var to: Vector2 = {JOY_BUTTON_DPAD_UP: Vector2.UP, JOY_BUTTON_DPAD_DOWN: Vector2.DOWN, JOY_BUTTON_DPAD_LEFT: Vector2.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2.RIGHT}[p[0]] * u * 0.2
			var side := to.orthogonal()
			_face.draw_colored_polygon(PackedVector2Array([c + to, c - to * 0.7 + side, c - to * 0.7 - side]), Color(1, 1, 1, 0.75))
			continue
		var size := int(u * (0.5 if (p[1] as String).length() == 1 else 0.28))
		var w := font.get_string_size(p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		_face.draw_string(font, c + Vector2(-w / 2, size * 0.36), p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(1, 1, 1, 0.75))
	for f in fingers.values():
		if f.kind == "button": continue
		_face.draw_arc(f.from, u, 0, TAU, 40, Color(1, 1, 1, 0.25), maxf(1.5, u * 0.03), true)
		_face.draw_circle(f.at, u * 0.4, Color(1, 1, 1, 0.25))
