# synth_quit_check.gd - a test, never in a visit (--x=warp23,holosynthN,holoquitmenu): a light synth in the holodeck left by
# its own menu (Back, up to the last item "Return to launcher", A) is put down, not started again (GitHub #27). Prints
# each and "synthquit: N wrong".
extends "res://neon_pad_check.gd"


func _say(what: String, got: bool, want := true) -> void:
	if got != want: wrong += 1
	print("synthquit: %s: %s%s" % [what, got, "" if got == want else "  WRONG"])


func _tap(b: int) -> void:
	_button(b, true)
	await _wait(0.12)
	_button(b, false)
	await _wait(0.5)


func _run() -> void:
	while main.frame_count < 60: await get_tree().process_frame
	var r8 = main.room8
	while not (r8.synth >= 0 and r8.screen_lit > 0.9): await get_tree().process_frame
	var id: String = r8.SYNTHS[r8.synth][2]
	main.hands_off = false
	await _wait(0.6)
	await _tap(JOY_BUTTON_BACK)
	await _tap(JOY_BUTTON_DPAD_UP)
	if main.tries.has("quitshot"): get_viewport().get_texture().get_image().save_png(str(main.userdata).path_join("menu.png"))
	await _tap(JOY_BUTTON_A)
	await _wait(3.0)
	_say(id + " is put down", r8.synth < 0 and not r8.running())
	_say(id + " sleeps", r8._synth(id).asleep)
	r8._load_synth(r8.SYNTHS.find(r8.SYNTHS.filter(func(s): return s[2] == id)[0]))   # (... and starts again when asked)
	var t := 0.0
	while t < 20.0 and not (r8.synth >= 0 and r8._synth(id).taken > 0):
		await _wait(0.2)
		t += 0.2
	_say(id + " starts again when picked", r8.synth >= 0 and r8._synth(id).taken > 0)
	print("synthquit: %d wrong" % wrong)
	get_tree().quit()
