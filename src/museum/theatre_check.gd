# theatre_check.gd - a test, never in a visit (--x=warp23,holosynth0,theatrecheck): the lightsynths' theatre by its strip
# and with a pretend pad - every view (Depth and back: the synth started again), the Lightshow, its hands, a change, its
# end. Prints each and "theatrecheck: N wrong"; the worst frames of each part with it.
extends "res://neon_pad_check.gd"

var worst := 0.0
var _t := 0


func _process(_d: float) -> void:
	var now := Time.get_ticks_usec()
	if _t > 0: worst = maxf(worst, (now - _t) / 1000.0)
	_t = now


func _part(what: String) -> void:
	print("theatrecheck: -- %s: the worst frame %.0f ms, the card %.2f ms, %d fps" % [what, worst,
		RenderingServer.viewport_get_measured_render_time_gpu(main.get_viewport().get_viewport_rid()), Engine.get_frames_per_second()])
	worst = 0.0


func _until(f: Callable, most: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while not f.call():
		if Time.get_ticks_msec() - t0 > most * 1000.0: return false
		await get_tree().process_frame
	return true


func _tap(b: int) -> void:
	_button(b, true)
	await _wait(0.08)
	_button(b, false)
	await _wait(0.12)


func _run() -> void:
	while main.frame_count < 60: await get_tree().process_frame
	var r8 = main.room8
	RenderingServer.viewport_set_measure_render_time(main.get_viewport().get_viewport_rid(), true)
	_say("the VLM is on the screen", await _until(func() -> bool: return r8.synth == 0 and r8.screen_lit > 0.99, 25.0))
	main.hands_off = false
	await _wait(0.5)
	_part("starting")
	for v in [1, 2, 3, 0]:
		r8._strip_step("view", 1)
		_say("view %d opens" % v, await _until(func() -> bool: return r8.theatre.view_now == v and r8.screen_lit > 0.99, 15.0))
		await _wait(1.0)
		if v == 3: _say("... its depth comes", r8.stacks.has("vlm") and r8.stacks["vlm"].fed > 20 and r8._desk_now(0) >= 0)
		_part("view %d" % v)
	_say("... Depth is let go", r8.depth_of == "")
	r8._strip_step("synth", -1)   # (from the first, back: the Lightshow)
	_say("the Lightshow begins, the VLM on air", await _until(func() -> bool: return r8.show.on, 3.0) and r8.synth == 0)
	r8._strip_step("air", 1)
	_say("the next one is called up", r8.show.next > 0)
	_say("... and warms up", await _until(func() -> bool: return r8.show.ready.call(r8.show.next), 30.0))
	_part("warming up")
	_axis(JOY_AXIS_LEFT_X, -0.9)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.9)
	await _wait(0.5)
	_say("the stick is the size, the trigger the pulse", r8.show.size < -0.5 and r8.show.pulse > 0.5)
	await _tap(JOY_BUTTON_B)
	_axis(JOY_AXIS_LEFT_X, 0.0)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await _wait(1.0)
	_say("B freezes them", r8.show.frozen and r8.show.size < -0.5)
	await _tap(JOY_BUTTON_B)
	await _wait(2.0)
	_say("... and lets them go", not r8.show.frozen and absf(r8.show.size) < 0.1)
	await _tap(JOY_BUTTON_A)
	_say("A holds this one", r8.show.held)
	var was: int = r8.synth
	await _tap(JOY_BUTTON_A)
	_say("... A again: the next comes on", await _until(func() -> bool: return r8.synth != was, 4.0))
	_say("... the last goes, asleep", await _until(func() -> bool: return r8.show.old < 0 and r8.synths[r8.SYNTHS[was][2]].asleep, 25.0))
	_part("a change")
	await _tap(JOY_BUTTON_X)
	_say("X opens the strip", r8.desk.synth)
	await _tap(JOY_BUTTON_X)
	r8.show.end()
	await _wait(0.5)
	_say("the show ended: the synth plays on", r8.synth >= 0 and r8.screen_lit > 0.99)
	r8.put_down()
	_say("all put down: the grid comes back", await _until(func() -> bool: return r8.theatre.form <= 0.0, 6.0))
	_say("... every synth asleep", r8.synths.values().all(func(e) -> bool: return e == null or e.asleep))
	print("theatrecheck: %d wrong" % wrong)
	get_tree().quit()
