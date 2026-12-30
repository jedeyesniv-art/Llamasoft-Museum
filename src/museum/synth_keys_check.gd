# synth_keys_check.gd - a test, never in a visit (--x=warp23,holosynthN,holokeys; N: 2 Trip-A-Tron, 3 Colourspace,
# 4 Psychedelia): an old light synth in the holodeck has the whole pad, every key and the mouse (synth_hands.gd), asked
# of the program itself (exhibit_link.h SynthState); L3 tapped and Esc held are the ways out, and walking the keys are
# the museum's again. Prints each and "synthkeys: N wrong".
extends "res://neon_pad_check.gd"


func _say(what: String, got: bool, want := true) -> void:
	if got != want: wrong += 1
	print("synthkeys: %s: %s%s" % [what, got, "" if got == want else "  WRONG"])


func _key(k: Key, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = k
	ev.keycode = k
	ev.pressed = down
	Input.parse_input_event(ev)


func _type(k: Key, s := 0.06) -> void:
	_key(k, true)
	await _wait(s)
	_key(k, false)
	await _wait(0.12)


func _state() -> PackedByteArray:   # (keys pressed, mouse gone, what is held)
	var e = main.room8._synth(main.room8.SYNTHS[main.room8.synth][2])
	return e.state if e.state.size() >= 56 else PackedByteArray()


func _heard(i: int) -> int:
	var s := _state()
	return s.decode_s32(44 + i * 4) if not s.is_empty() else -1


func _l3(s: float) -> void:
	_button(JOY_BUTTON_LEFT_STICK, true)
	await _wait(s)
	_button(JOY_BUTTON_LEFT_STICK, false)
	await _wait(0.4)


func _run() -> void:
	while main.frame_count < 60: await get_tree().process_frame
	var r8 = main.room8
	while not (r8.synth >= 0 and r8.screen_lit > 0.9): await get_tree().process_frame
	var id: String = r8.SYNTHS[r8.synth][2]
	main.hands_off = false
	await _wait(0.6)
	_say(id + " has it all", r8.synth_all() and r8.hands.on and _heard(2) & 512 != 0)
	for b in 15:
		if b in [JOY_BUTTON_LEFT_STICK, JOY_BUTTON_GUIDE]: continue
		_button(b, true)
		await _wait(0.12)
		_say("button %d reaches it" % b, (int(r8.told[0]) >> b & 1) == 1)
		_button(b, false)
		await _wait(0.1)
		if b == JOY_BUTTON_BACK: await _tap_b()   # (its menu: closed)
	_say("... no strip, no menu", r8.synth_all() and not r8.desk.synth and not main.menu.is_open and not main.guide.is_open)
	var yaw: float = main.yaw
	for a in 6:
		_axis(a, 0.8)
		await _wait(0.12)
		_say("axis %d reaches it" % a, int(r8.told[1][a]) > 20000)
		_axis(a, 0.0)
	# the keys: each once - the museum's own among them - and all of them heard
	var keys: Array = range(KEY_A, KEY_Z + 1) + range(KEY_0, KEY_9 + 1) + range(KEY_KP_0, KEY_KP_9 + 1) + r8.hands.CODES.keys() + range(KEY_F1, KEY_F10) + [KEY_F12]
	keys.erase(KEY_ESCAPE)
	if id == "trip": keys = keys.filter(func(k) -> bool: return k != KEY_F10)
	var had := _heard(0)
	for k in keys:
		_key(k, true)
		await _wait(0.03)
		_key(k, false)
		await _wait(0.03)
	await _wait(0.3)
	print("synthkeys: %d keys pressed, %d heard" % [keys.size(), _heard(0) - had])
	_say("every key heard", _heard(0) - had == keys.size())
	_say("... and it plays on, no strip, no menu", r8.synth_all() and not r8.desk.synth and not main.menu.is_open and not main.guide.is_open and not main.show_stats)
	if id == "psy": _say("Psychedelia itself is still there", r8._syn(id).ready and _program_there())
	# the mouse
	var gone := _heard(1)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for i in 40:
		var m := InputEventMouseMotion.new()
		m.relative = Vector2(6, 3)
		m.screen_relative = Vector2(6, 3)
		Input.parse_input_event(m)
		await get_tree().process_frame
	await _wait(0.2)
	print("synthkeys: mouse %d" % (_heard(1) - gone))
	_say("the mouse moves in it", _heard(1) - gone >= 360)
	for b in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		for down in [true, false]:
			var c := InputEventMouseButton.new()
			c.button_index = b
			c.pressed = down
			Input.parse_input_event(c)
			await _wait(0.15)
			_say("mouse button %d %s" % [b, "down" if down else "up"], (_heard(2) & 7) == ((1 if b == MOUSE_BUTTON_LEFT else 2) if down else 0))
	_say("the view has not turned", is_equal_approx(main.yaw, yaw))
	# Esc: a tap is its own (Trip-A-Tron's Control Panel, there till Esc again)
	had = _heard(0)
	if id == "trip":
		if not r8._syn(id).ready: await _type(KEY_ESCAPE)   # (a key above left it in its panel)
		await _wait(2.0)   # (the panel slides for a second)
		_say("performing", r8._syn(id).ready)
		had = _heard(0)
	await _type(KEY_ESCAPE)
	await _wait(0.3)
	_say("Esc tapped is its Esc", _heard(0) == had + 1 and r8.synth_all())
	if id == "trip":
		await _wait(2.0)
		_say("... its Control Panel stays", not r8._syn(id).ready)
		await _type(KEY_ESCAPE)
		await _wait(2.0)
		_say("... and goes on Esc", r8._syn(id).ready)
	_button(JOY_BUTTON_LEFT_STICK, true)
	await _wait(0.6)
	_say("L3 held is its L3", _heard(2) & 256 != 0 and r8.synth_all())
	_button(JOY_BUTTON_LEFT_STICK, false)
	await _wait(0.3)
	_say("... let go, still playing", _heard(2) & 256 == 0 and r8.synth_all())
	await _l3(0.1)
	_say("L3 tapped is the way out", r8.walking() and r8.running() and not r8.hands.on and _heard(2) == 0)
	had = _heard(0)
	await _type(KEY_J)
	_say("... the keys are the museum's", _heard(0) == had)
	r8._resume()
	await _wait(0.3)
	_say("back in it", r8.synth_all())
	_key(KEY_W, true)
	await _wait(0.1)
	_key(KEY_ESCAPE, true)
	await _wait(1.0)
	_say("Esc held is the way out", r8.walking() and not main.menu.is_open)
	_say("... W let go", _heard(2) == 0)
	_key(KEY_ESCAPE, false)
	_key(KEY_W, false)
	await _wait(0.2)
	await _type(KEY_F)
	await _wait(0.3)
	_say("walking, F opens the strip", r8.desk.synth)
	print("synthkeys: %d wrong" % wrong)
	get_tree().quit()


# (not the C64's BASIC: its blue all over)
func _program_there() -> bool:
	var im: Image = main.room8._synth("psy").picture.get_image()
	var blue := 0
	for i in 100:
		var c := im.get_pixel(int(im.get_width() * (0.05 + 0.1 * (i % 10))), int(im.get_height() * (0.05 + 0.1 * (i / 10))))
		if c.b > 0.4 and c.b > c.g * 2.0 and c.b > c.r * 1.5: blue += 1
	return blue < 60


func _tap_b() -> void:
	await _wait(0.3)
	_button(JOY_BUTTON_B, true)
	await _wait(0.1)
	_button(JOY_BUTTON_B, false)
	await _wait(0.3)
