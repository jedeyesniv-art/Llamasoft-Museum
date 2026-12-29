# theatre_check.gd - a test, never in a visit (--x=warp23,holosynth0,theatrecheck; the air and the seats: ,thair; the Lightshow: ,thmix): the lightsynths' theatre by its strip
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
	if main.tries.has("thair"): await _air(r8)
	elif main.tries.has("thmix"): await _mix(r8)
	else: await _views(r8)
	r8.put_down()
	_say("all put down: the grid comes back", await _until(func() -> bool: return r8.theatre.form <= 0.0, 6.0))
	_say("... every synth asleep", r8.synths.values().all(func(e) -> bool: return e == null or e.asleep))
	print("theatrecheck: %d wrong" % wrong)
	get_tree().quit()


# The views.
func _views(r8) -> void:
	for v in [1, 2, 3, 0]:
		r8._strip_step("view", 1)
		_say("view %d opens" % v, await _until(func() -> bool: return r8.theatre.view_now == v and r8.screen_lit > 0.99, 15.0))
		await _wait(1.0)
		if v == 3: _say("... its depth comes", r8.stacks.has("vlm") and r8.stacks["vlm"].fed > 20 and r8._desk_now(0) >= 0)
		_part("view %d" % v)
	_say("... Depth is let go", r8.depth_of == "")


# (with thmix) The Lightshow: the pad the synth's own where it has controls, else the mixer's.
func _bring(r8, i: int) -> bool:   # (that one on air, by the strip)
	r8.show.call_up(i)
	if not await _until(func() -> bool: return r8.show.ready.call(i), 30.0): return false
	r8._strip_choose("air")
	return await _until(func() -> bool: return r8.synth == i, 6.0) and await _until(func() -> bool: return r8.show.old < 0, 25.0)


func _own(r8, what: String) -> void:
	_axis(JOY_AXIS_LEFT_X, -0.9)
	_button(JOY_BUTTON_A, true)
	await _wait(0.4)
	_say(what + " has the stick and the buttons, the mixer neither", int(r8.told[1][0]) < -20000 and int(r8.told[0]) & 1 != 0 and absf(r8.show.size) < 0.05 and not r8.show.held)
	_axis(JOY_AXIS_LEFT_X, 0.0)
	_button(JOY_BUTTON_A, false)
	await _wait(0.2)


func _mix(r8) -> void:
	r8._strip_step("synth", -1)   # (from the first, back: the Lightshow)
	_say("the Lightshow begins, the VLM on air", await _until(func() -> bool: return r8.show.on, 3.0) and r8.synth == 0)
	r8.show.seconds = 120
	r8.show.forced = 2
	await _own(r8, "the VLM")
	_say("Colourspace comes on", await _bring(r8, 3))
	_part("to Colourspace")
	await _wait(0.3)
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
	_say("... A again: the next comes on", await _until(func() -> bool: return r8.synth != was, 20.0))
	_say("... the last goes, asleep", await _until(func() -> bool: return r8.show.old < 0 and r8.synths[r8.SYNTHS[was][2]].asleep, 25.0))
	_part("a change")
	_say("Neon comes on", r8.synth == 5 or await _bring(r8, 5))
	await _own(r8, "Neon")
	_say("... all of the pad", r8.neon_all())
	await _tap(JOY_BUTTON_LEFT_STICK)
	await _tap(JOY_BUTTON_X)
	_say("X opens the strip", r8.desk.synth)
	await _tap(JOY_BUTTON_X)
	r8.show.end()
	await _wait(0.5)
	_say("the show ended: the synth plays on", r8.synth >= 0 and r8.screen_lit > 0.99)


# (with thair) The high seats, flying, the sparks and the haze at their most.
func _air(r8) -> void:
	for s in [[3, "the balcony"], [4, "the full view"]]:
		r8.theatre.seat = s[0]
		r8._look_up()
		await _wait(3.0)
		_say(s[1] + " is up at the screen's middle", absf(main.camera.global_position.y - r8.lv - 34.4) < 1.0)
	_part("the high seats")
	await _tap(JOY_BUTTON_LEFT_STICK)
	_say("L3 up there flies", r8.fly and r8.busy())
	r8.theatre.sparks.level = 3
	r8.theatre.haze = 2
	var from: Vector3 = main.camera.global_position
	_axis(JOY_AXIS_LEFT_Y, -1.0)
	await _wait(2.0)
	_say("the stick goes ahead", main.camera.global_position.z < from.z - 10.0)
	_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await _wait(5.0)
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	_say("... no further than the screen, nor the floor", main.camera.global_position.z > r8.play_at.z - r8.theatre.far_off + 11.0 and main.camera.global_position.y > r8.lv + 0.8 and r8.inside)
	_part("flying in a storm")
	await _tap(JOY_BUTTON_X)
	_say("X opens the strip in the air", r8.desk.synth and r8.fly)
	var strip = r8.desk.panel
	var last: int = r8._strip_cells().size() - 1
	strip.at = 0
	await _tap(JOY_BUTTON_DPAD_LEFT)
	_say("left of the first is the last", strip.at == last)
	await _tap(JOY_BUTTON_DPAD_RIGHT)
	_say("... and right of the last the first", strip.at == 0)
	await _tap(JOY_BUTTON_X)
	await _tap(JOY_BUTTON_B)
	await _wait(2.8)
	_say("B lands, to walk", r8.walk and not r8.fly and absf(main.camera.global_position.y - r8.lv - 1.7) < 0.1)
	await _tap(JOY_BUTTON_Y)
	await _wait(0.5)
	_say("Y walking flies", r8.fly)
	await _tap(JOY_BUTTON_A)
	_say("A goes back to the seat", not r8.fly and not r8.walk)
	r8.theatre.seat = 1
	r8.theatre.haze = 1
	r8.theatre.sparks.level = 1
	await _wait(1.0)
