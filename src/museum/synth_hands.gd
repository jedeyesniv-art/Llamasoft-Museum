# synth_hands.gd - the old light synths' whole keyboard and mouse (Psychedelia, Colourspace, Trip-A-Tron in the holodeck).
# (Owner 2026-12-29: "all of our pad controls and full keyboard and mouse control since that's how they were originally
# designed. I wouldn't want someone who really knows these feeling like they're limited here".)
# While one is played (room8.gd synth_all) every key, the mouse and the pad are its own. The museum keeps:
#   L3 tapped, Esc held HOLD s: out of it, to walk about. L3 held longer is the synth's own L3, Esc tapped its Esc;
#   F11: the museum's window.
# main.gd _unhandled_input hands the events over; room8.gd sends them on (exhibit.gd send_keys). Test: synth_keys_check.gd.
extends RefCounted

const HOLD := 0.7                    # Esc held: out
const L3_TAP := 0.3                  # L3 let go sooner: the museum's
const SHORTEST := 0.05               # a key is down this long at least: the programs look 50 times a second

# Godot's physical key -> SDL's scancode (letters, digits, F-keys and the keypad's digits: scancode())
const CODES := {KEY_ENTER: 40, KEY_ESCAPE: 41, KEY_BACKSPACE: 42, KEY_TAB: 43, KEY_SPACE: 44, KEY_MINUS: 45, KEY_EQUAL: 46,
	KEY_BRACKETLEFT: 47, KEY_BRACKETRIGHT: 48, KEY_BACKSLASH: 49, KEY_SEMICOLON: 51, KEY_APOSTROPHE: 52, KEY_QUOTELEFT: 53,
	KEY_COMMA: 54, KEY_PERIOD: 55, KEY_SLASH: 56, KEY_CAPSLOCK: 57, KEY_INSERT: 73, KEY_HOME: 74, KEY_PAGEUP: 75,
	KEY_DELETE: 76, KEY_END: 77, KEY_PAGEDOWN: 78, KEY_RIGHT: 79, KEY_LEFT: 80, KEY_DOWN: 81, KEY_UP: 82,
	KEY_KP_DIVIDE: 84, KEY_KP_MULTIPLY: 85, KEY_KP_SUBTRACT: 86, KEY_KP_ADD: 87, KEY_KP_ENTER: 88, KEY_KP_PERIOD: 99,
	KEY_SECTION: 100, KEY_CTRL: 224, KEY_SHIFT: 225, KEY_ALT: 226}

var on := false                      # a visitor has one now
var out := false                     # this frame: Esc held long enough
var l3 := false                      # L3 as the synth has it
var esc_t := -1.0
var down := {}                       # scancode -> [when it went down, when it is to come up (-1: held)]
var mouse := 0
var by := Vector2.ZERO
var _l3_t := -1.0
var _l3_wait := true                 # (down as the synth was taken: not its press)
var _sent := {}                      # exhibit -> true: told that a visitor has it


static func scancode(e: InputEventKey) -> int:
	var k := int(e.physical_keycode if e.physical_keycode != KEY_NONE else e.keycode)
	if k >= KEY_A and k <= KEY_Z: return 4 + k - KEY_A
	if k == KEY_0: return 39
	if k >= KEY_1 and k <= KEY_9: return 30 + k - KEY_1
	if k >= KEY_F1 and k <= KEY_F12: return 58 + k - KEY_F1
	if k == KEY_KP_0: return 98
	if k >= KEY_KP_1 and k <= KEY_KP_9: return 89 + k - KEY_KP_1
	var c: int = CODES.get(k, 0)
	if c >= 224 and e.location == KEY_LOCATION_RIGHT: c += 4   # (the right Ctrl, Shift, Alt)
	return c


static func _now() -> float:
	return Time.get_ticks_usec() / 1000000.0


# An event while a visitor has the synth. True: it was the synth's.
func takes(e: InputEvent) -> bool:
	if not on: return false
	if e is InputEventMouseMotion:
		by += e.screen_relative
		return true
	if e is InputEventMouseButton:
		var bit: int = {MOUSE_BUTTON_LEFT: 1, MOUSE_BUTTON_RIGHT: 2, MOUSE_BUTTON_MIDDLE: 4}.get(e.button_index, 0)
		if e.pressed: mouse |= bit
		else: mouse &= ~bit
		return true
	if not e is InputEventKey: return false
	var c := scancode(e)
	if c == 68: return false   # (F11)
	if e.echo or c == 0: return true
	if c == 41:
		if e.pressed: esc_t = 0.0
		elif esc_t >= 0.0:
			esc_t = -1.0
			down[41] = [_now(), _now() + SHORTEST]   # (a tap: the synth's)
	elif e.pressed: down[c] = [_now(), -1.0]
	elif down.has(c): down[c][1] = maxf(_now(), down[c][0] + SHORTEST)
	return true


# Each frame, before the walk (main.gd _leave_step). l3_now: the stick's click is down. True: L3 was tapped.
func step(delta: float, own: bool, l3_now: bool) -> bool:
	out = false
	if own != on:
		on = own
		clear()
		_l3_wait = l3_now
	if not on: return false
	if esc_t >= 0.0:
		esc_t += minf(delta, 0.1)
		if esc_t >= HOLD:
			esc_t = -1.0
			out = true
	for c in down.keys():
		if down[c][1] >= 0.0 and _now() >= down[c][1]: down.erase(c)
	if _l3_wait:
		_l3_wait = l3_now
		return false
	var tapped := false
	if l3_now: _l3_t = maxf(_l3_t, 0.0) + minf(delta, 0.1)
	else:
		tapped = _l3_t >= 0.0 and not l3
		_l3_t = -1.0
	l3 = _l3_t >= L3_TAP
	return tapped


func clear() -> void:   # (left, or the window left: everything let go)
	down.clear()
	mouse = 0
	by = Vector2.ZERO
	esc_t = -1.0
	l3 = false
	_l3_t = -1.0


func bits() -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(64)
	for c in down: b[c >> 3] |= 1 << (c & 7)
	return b


# To the synth on the screen, just before its tick; once more when it is let go.
func send(e: Object) -> void:
	if not on and not _sent.get(e, false): return
	var whole := Vector2i(by)
	e.send_keys(bits(), whole if on else Vector2i.ZERO, mouse, on, l3)
	by -= Vector2(whole)
	_sent[e] = on
