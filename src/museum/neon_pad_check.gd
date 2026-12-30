# neon_pad_check.gd - a test, never in a visit (--x=warp23,holosynth5,holoneon): Neon in the holodeck has the whole pad
# (main.gd _neon_all), with a pretend one: every button and both sticks reach it and do nothing else, L3 walks, and there
# the strip opens. Prints each and "neonpad: N wrong".
extends Node

const PAD := 7                       # (no real one: a stick at rest would write over the pretend)

var main: Node
var wrong := 0


func _init(m: Node) -> void:
	main = m


func _ready() -> void:
	_run()


func _say(what: String, got: bool, want := true) -> void:
	if got != want: wrong += 1
	print("%s: %s: %s%s" % ["neonpad" if get_script().resource_path.ends_with("neon_pad_check.gd") else "vlm2pad" if get_script().resource_path.ends_with("vlm2_pad_check.gd") else "theatrecheck", what, got, "" if got == want else "  WRONG"])


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _button(b: int, down: bool) -> void:
	var ev := InputEventJoypadButton.new()
	ev.device = PAD
	ev.button_index = b as JoyButton
	ev.pressed = down
	Input.parse_input_event(ev)


func _axis(a: int, v: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.device = PAD
	ev.axis = a as JoyAxis
	ev.axis_value = v
	Input.parse_input_event(ev)


func _run() -> void:
	while main.frame_count < 60: await get_tree().process_frame
	var r8 = main.room8
	while not (r8.synth >= 0 and r8.screen_lit > 0.9): await get_tree().process_frame
	main.hands_off = false
	await _wait(0.5)
	_say("Neon has the pad", r8.neon_all())
	for b in 15:
		if b in [JOY_BUTTON_LEFT_STICK, JOY_BUTTON_GUIDE]: continue
		_button(b, true)
		await _wait(1.5 if b == JOY_BUTTON_BACK else 0.12)
		_say("button %d reaches it" % b, (int(r8.told[0]) >> b & 1) == 1)
		_button(b, false)
		await _wait(0.08)
		_say("... and it plays on, no strip, no menu", r8.neon_all() and not main.menu.is_open and not main.guide.is_open)
	var yaw: float = main.yaw
	for a in 6:
		_axis(a, 0.8)
		await _wait(0.15)
		_say("axis %d reaches it" % a, int(r8.told[1][a]) > 20000)
		_axis(a, 0.0)
	_say("the view has not turned", is_equal_approx(main.yaw, yaw))
	_button(JOY_BUTTON_LEFT_STICK, true)
	await _wait(0.1)
	_button(JOY_BUTTON_LEFT_STICK, false)
	await _wait(0.6)
	_say("L3 walks", r8.walking() and r8.running())
	_axis(JOY_AXIS_RIGHT_X, 0.8)
	await _wait(0.2)
	_axis(JOY_AXIS_RIGHT_X, 0.0)
	_say("... the right stick looks round", not is_equal_approx(main.yaw, yaw))
	_say("... and Neon doesn't hear it", int(r8.told[1][2]) == 0)
	_button(JOY_BUTTON_X, true)
	await _wait(0.1)
	_button(JOY_BUTTON_X, false)
	await _wait(0.3)
	_say("... X opens the strip", r8.desk.synth)
	_button(JOY_BUTTON_X, true)
	await _wait(0.1)
	_button(JOY_BUTTON_X, false)
	await _wait(0.3)
	_say("... X puts it away, still walking", not r8.desk.synth and r8.walking())
	_button(JOY_BUTTON_A, true)
	await _wait(0.1)
	_button(JOY_BUTTON_A, false)
	await _wait(0.3)
	_say("A plays on", r8.neon_all())
	print("neonpad: %d wrong" % wrong)
	get_tree().quit()
