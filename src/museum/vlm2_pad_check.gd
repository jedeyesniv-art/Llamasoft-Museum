# vlm2_pad_check.gd - a test, never in a visit (--x=vlm2pad with warp23,holosynth1: the theatre; warp9: the Tempest Zone's
# panel; warp11: the tunnel's): RT holds VLM-2's effect and LT freezes its stick there (vlm2_hands.gd), with a pretend pad;
# the panel up and hidden, or the strip up and away. Prints each and "vlm2pad: N wrong".
extends "res://neon_pad_check.gd"

const Vlm2Hands := preload("res://vlm2_hands.gd")


func _tap(b: int) -> void:
	_button(b, true)
	await _wait(0.12)
	_button(b, false)
	await _wait(0.4)


func _pull(a: int) -> void:
	_axis(a, 1.0)
	await _wait(0.3)
	_axis(a, 0.0)
	await _wait(0.6)


func _words(host: Node) -> String:   # (the panel's own foot while it is up)
	return host.panel.note if host.synth and host.panel.shown else str(main.notice)


func _hands(where: String, e: Object, host: Node) -> void:
	await _pull(JOY_AXIS_TRIGGER_RIGHT)
	_say(where + ": RT holds", Vlm2Hands.on(e) == 1)
	_say(where + ": ... and it says so", _words(host) == "VLM-2: holding this effect")
	await _pull(JOY_AXIS_TRIGGER_LEFT)
	_say(where + ": LT freezes", Vlm2Hands.on(e) == 3)
	_say(where + ": ... and it says so", _words(host) == "VLM-2: the stick frozen")
	await _pull(JOY_AXIS_TRIGGER_RIGHT)
	await _pull(JOY_AXIS_TRIGGER_LEFT)
	_say(where + ": both let go", Vlm2Hands.on(e) == 0)


func _run() -> void:
	while main.frame_count < 330: await get_tree().process_frame
	var theatre: bool = main.tries.has("holosynth1")
	var host: Node = main.room8.desk if theatre else main.room4 if main.tries.has("warp9") else main.room5.desk
	if theatre:
		while not (main.room8.synth >= 0 and main.room8.screen_lit > 0.9): await get_tree().process_frame
	main.hands_off = false
	if not theatre:
		host.synth_begin()
		host.panel._go_tab(1)
	var e: Object = main.room8.synths["vlm2"] if theatre else main.room4.vlm2 if host == main.room4 else main.room5.vlm2
	var t := 0.0
	while Vlm2Hands.on(e) < 0 and t < 25.0:
		await _wait(0.25)
		t += 0.25
	_say("VLM-2 answers", Vlm2Hands.on(e) == 0)
	await _wait(1.0)
	await _hands("in the seat" if theatre else "the panel up", e, host)
	await _tap(JOY_BUTTON_X)
	_say("the strip is up" if theatre else "the panel is hidden", host.synth and (theatre or not host.panel.shown))
	await _hands("the strip up" if theatre else "the panel hidden", e, host)
	if main.tries.has("vlm2pic"):
		if not theatre: await _tap(JOY_BUTTON_X)
		await _pull(JOY_AXIS_TRIGGER_RIGHT)   # (held: lit)
		await _wait(0.2 if main.tries.has("vlm2note") else 3.2)
		get_viewport().get_texture().get_image().save_png(str(main.userdata).path_join("vlm2pad.png"))
	if theatre:   # (in depth: its slices come before its words)
		for i in 3: main.room8._strip_step("view", 1)
		t = 0.0
		while not (main.room8.depth_of == "vlm2" and main.room8.screen_lit > 0.99 and Vlm2Hands.on(main.room8.synths["vlm2"]) == 0) and t < 15.0:
			await _wait(0.25)
			t += 0.25
		await _wait(1.0)
		await _hands("in depth", main.room8.synths["vlm2"], host)
	if not theatre:   # (the VLM is given none of it)
		if not host.panel.shown: await _tap(JOY_BUTTON_X)
		host.panel._go_tab(0)
		await _wait(0.5)
		_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
		await _wait(0.3)
		_say("the VLM's tab: no trigger", int(host.synth_pad[1][5]) == 0)
		_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	print("vlm2pad: %d wrong" % wrong)
	get_tree().quit()
