# heart_film_check.gd - a test, never in a visit (--x=warp23,filmcheck): Heart of Neon in the holodeck's theatre with a
# pretend pad - its tab on the panel, the trailer to its end, and the film (Game Files\Films' own; FILM_CHECK=<file> in the
# environment: that one; ,trailer1: the trailer alone; ,filmonly: the film alone): its sound tracks, its subtitles, sought through, left and gone back to.
# Prints each and "filmcheck: N wrong".
extends "res://theatre_check.gd"


func _say(what: String, got: bool, want := true) -> void:
	if got != want: wrong += 1
	print("filmcheck: %s: %s%s" % [what, got, "" if got == want else "  WRONG"])


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	main.get_viewport().get_texture().get_image().save_png(str(main.userdata).path_join("film_%s.png" % n))


func _run() -> void:
	while main.frame_count < 120 or not main.room8.inside: await get_tree().process_frame
	var r8 = main.room8
	var film = r8.film
	RenderingServer.viewport_set_measure_render_time(main.get_viewport().get_viewport_rid(), true)
	main.hands_off = false
	r8.desk.look.music = 1
	film.look()
	var mine := OS.get_environment("FILM_CHECK")
	# the tab
	r8._focus(-1.0)
	await _wait(1.2)
	if mine != "": film.file = mine
	elif film.file == "":   # (the source tree's own copy)
		for f in film._files(ProjectSettings.globalize_path("res://").path_join("../../quarantine/heartofneon").simplify_path(), 1):
			if f.ends_with(".mkv"): film.file = f
	r8.panel.tab = 4
	r8._panel_fill(true)
	await _wait(0.8)
	await _shot("panel")
	var ids: Array = r8._film_rows().map(func(r) -> String: return r.id)
	print("filmcheck: the tab: ", r8._film_rows().map(func(r) -> String: return "%s (%s)" % [r.text, r.get("note", "")]))
	_say("the tab has the trailer, the film, where to buy both", "trailer" in ids and "film" in ids and "site" in ids and "buy_album" in ids)
	r8._panel_pick(4, "tracks")
	_say("its music is in the music tab", r8.panel.tab == 3 and r8.album_open == "heartofneon")
	if not main.tries.has("filmonly"): await _trailer(r8, film)
	if main.tries.has("trailer1"): pass
	elif film.file == "": print("filmcheck: no film here: its part not run")
	else: await _film(r8, film)
	r8.put_down()
	_say("the grid comes back", await _until(func() -> bool: return r8.theatre.form <= 0.0, 6.0))
	print("filmcheck: %d wrong" % wrong)
	get_tree().quit()


func _trailer(r8, film) -> void:
	r8._panel_pick(4, "trailer")
	_say("the trailer comes on", await _until(func() -> bool: return film.ready_() and r8.screen_lit > 0.99, 20.0))
	_say("... the theatre's music is still", int(r8.desk.look.music) == 0)
	await _wait(1.0)
	var t0: float = film.num("at")
	var w0 := Time.get_ticks_msec()
	worst = 0.0
	await _wait(8.0)
	var ran: float = film.num("at") - t0
	var clock := (Time.get_ticks_msec() - w0) / 1000.0
	print("filmcheck: %.2f s of it in %.2f s" % [ran, clock])
	_say("it runs at its own speed", absf(ran - clock) < 0.35)
	_part("the trailer")
	await _shot("trailer")
	await _tap(JOY_BUTTON_A)
	await _wait(0.4)
	t0 = film.num("at")
	await _wait(1.0)
	_say("A pauses it", film._paused and absf(film.num("at") - t0) < 0.05)
	await _shot("paused")
	await _tap(JOY_BUTTON_A)
	await _tap(JOY_BUTTON_DPAD_RIGHT)
	await _wait(1.0)
	_say("right: ten seconds on", film.num("at") > t0 + 9.5 and film.num("at") < t0 + 13.0)
	await _tap(JOY_BUTTON_DPAD_DOWN)
	_say("down: quieter", film.level == 95)
	await _tap(JOY_BUTTON_DPAD_UP)
	await _tap(JOY_BUTTON_LEFT_STICK)
	await _wait(0.8)
	_say("L3 walks, and it plays on", r8.walking() and film.on() and not film._paused)
	await _tap(JOY_BUTTON_LEFT_STICK)
	await _wait(0.5)
	await _tap(JOY_BUTTON_RIGHT_SHOULDER)
	_say("at its end it goes by itself", await _until(func() -> bool: return not film.on(), 25.0))
	_say("... and the theatre's music is as it was", int(r8.desk.look.music) == 1)
	_say("... the player asleep", film.exhibit.asleep)


func _film(r8, film) -> void:
	film.left_at = 0.0
	film.audio = 0
	film.subs = -1
	r8._panel_pick(4, "film")
	_say("the film comes on", await _until(func() -> bool: return film.ready_() and r8.screen_lit > 0.99, 20.0))
	await _wait(1.0)
	print("filmcheck: %s long; %s; %s; %d x %d" % [film.clock(film.num("long")), film.tracks, film.subtitles, film.exhibit.pic_w, film.exhibit.pic_h])
	for i in 5: await _tap(JOY_BUTTON_RIGHT_SHOULDER)
	await _wait(1.5)
	_say("RB five times: five minutes on", film.num("at") > 300.0 and film.num("at") < 312.0)
	if film.subtitles.size() > 0:
		await _tap(JOY_BUTTON_Y)
		await _wait(6.0)
		_say("Y: subtitles", int(film.num("subs")) == 0)
		await _shot("film")
	if film.tracks.size() > 1:
		await _tap(JOY_BUTTON_X)
		await _wait(1.0)
		_say("X: the commentary", int(film.num("audio")) == 1)
	var t0: float = film.num("at")
	var w0 := Time.get_ticks_msec()
	worst = 0.0
	await _wait(10.0)
	var clock := (Time.get_ticks_msec() - w0) / 1000.0
	print("filmcheck: %.2f s of it in %.2f s" % [film.num("at") - t0, clock])
	_say("it runs at its own speed", absf(film.num("at") - t0 - clock) < 0.35)
	_part("the film")
	var at: float = film.num("at")
	r8.put_down()
	await _wait(1.0)
	_say("put down: where it was is kept", absf(film.left_at - at) < 3.0)
	r8._panel_pick(4, "film")
	_say("... and it goes on from there, as it was", await _until(func() -> bool: return film.ready_() and film.num("at") > at - 6.0, 20.0) and film.num("at") < at + 6.0)
	await _wait(0.5)
	_say("... its commentary and subtitles too", film.tracks.size() < 2 or (int(film.num("audio")) == 1 and int(film.num("subs")) == 0))
	film.seek(film.num("long"))
	_say("at its end it goes by itself", await _until(func() -> bool: return not film.on(), 20.0))
	_say("... to start from its beginning", film.left_at == 0.0)
