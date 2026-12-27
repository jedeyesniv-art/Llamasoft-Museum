# leave_check.gd - a test, never in a visit (--x=prompts,leavecheck): the three ways out of a game (main.gd _leave_step),
# with a pretend pad: a game on the wall, the bedroom's chair, the living room's armchair. Prints each and "leavecheck: N wrong".
# --x=leavehold: Back held at the wall and kept there, for a picture; --x=leavecard: the controls card.
extends Node

const Ui := preload("res://ui.gd")
var main: Node
var wrong := 0
var heard := false                   # the game heard Back


func _init(m: Node) -> void:
	main = m


func _ready() -> void:
	_run()


func _process(_d: float) -> void:
	if main._wall_pad(-1)[0] & (1 << JOY_BUTTON_BACK): heard = true


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _press(b: JoyButton, s: float) -> void:
	main.sim_pad = {b: true}
	await _wait(s)
	main.sim_pad = {}
	await _wait(0.06)


func _say(what: String, got: bool, want: bool) -> void:
	if got != want: wrong += 1
	print("leavecheck: %s: %s%s" % [what, got, "" if got == want else "  WRONG"])


func _game() -> void:
	main.sim_pad = {}
	await _wait(0.6)
	main.play_screen = main.wall_screen
	if main.play != main.Play.SCREEN: main._set_play(main.Play.SCREEN)
	heard = false
	await _wait(0.1)


func _run() -> void:
	while main.frame_count < 60: await get_tree().process_frame
	Ui.keyboard = false
	if main.tries.has("leavecard"):
		main.controls_card.open()
		return
	if main.tries.has("leavehold"):
		await _game()
		main.sim_pad = {JOY_BUTTON_BACK: true}
		while true:   # (kept at two thirds of the way)
			await get_tree().process_frame
			main._back_t = minf(main._back_t, main.LEAVE_HOLD * 0.66)
	for way in 3:
		Ui.leave_by = way
		var w: String = main.menu.LEAVE_NAMES[way]
		await _game()
		await _press(JOY_BUTTON_LEFT_STICK, 0.08)
		_say(w + ", one L3 leaves", main.play == main.Play.NONE, way == 1)
		await _game()
		await _press(JOY_BUTTON_LEFT_STICK, 0.08)
		await _press(JOY_BUTTON_LEFT_STICK, 0.08)
		_say(w + ", L3 twice leaves", main.play == main.Play.NONE, way != 0)
		await _game()
		await _press(JOY_BUTTON_LEFT_STICK, 0.08)
		await _wait(0.6)
		await _press(JOY_BUTTON_LEFT_STICK, 0.08)
		_say(w + ", L3, a while, L3 leaves", main.play == main.Play.NONE, way == 1)
		await _game()
		await _press(JOY_BUTTON_BACK, main.LEAVE_HOLD * 0.7)
		_say(w + ", a tap of Back leaves", main.play == main.Play.NONE, false)
		_say(w + ", a tap of Back reaches the game", heard, true)
		await _game()
		await _press(JOY_BUTTON_BACK, main.LEAVE_HOLD + 0.3)
		_say(w + ", Back held leaves", main.play == main.Play.NONE, way == 0)
		_say(w + ", Back held reaches the game", heard, way != 0)
		_say(w + ", the museum's menu came up with it", main.menu.is_open, false)
	if main.play != main.Play.NONE: main._set_play(main.Play.NONE)
	Ui.leave_by = 0
	await _wait(1.0)
	main.room3.at = main.room3.At.SEATED
	await _press(JOY_BUTTON_BACK, main.LEAVE_HOLD * 0.7)
	_say("in the chair, a tap of Back opens the menu", main.menu.is_open, true)
	main.menu.close()
	await _wait(0.3)
	await _press(JOY_BUTTON_BACK, main.LEAVE_HOLD + 0.3)
	_say("in the chair, Back held gets up", main.room3.at == main.room3.At.WALK, true)
	_say("... and no menu", main.menu.is_open, false)
	# the holodeck: a lightsynth on (no pause of its own - L3 walks), walked about, then left
	var r8 = main.room8
	var was: bool = r8.inside
	r8.inside = true
	r8.synth = 0
	r8.pad_back(true, false)
	_say("in the holodeck, L3 lets one walk about", r8.walking() and r8.running(), true)
	r8.pad_back(true, false)
	_say("... again at once: played on, not closed", r8.running() and not r8.walking(), true)
	r8.pad_back(false, true)
	_say("... Back held closes it", not r8.running(), true)
	r8.inside = was
	# the arcade is not the holodeck: a cabinet played there (nothing started: put down again within the frame)
	var arc = r8.arcade
	for c in arc.cabs:
		if c.id == "akka": arc.played = c
	r8.pad_back(true, false)
	_say("at a cabinet, L3 stays", arc.played != null, true)
	r8.pad_back(false, true)
	_say("at a cabinet, Back held leaves", arc.played == null, true)
	# inside Polybius (no game started: its state set by hand): L3 its pause, Back held 4 s the way out
	for c in arc.cabs:
		if c.haunt == null: continue
		arc.played = c
		c.haunt.state = c.haunt.INSIDE
		_say("inside Polybius, Back is held 4 s", is_equal_approx(main._leave_hold(), 4.0), true)
		r8.pad_back(true, true)
		_say("... L3 does not leave it", arc.played == c and c.haunt.state == c.haunt.INSIDE, true)
		main.back_left = true
		r8.pad_back(false, true)
		main.back_left = false
		_say("... Back held to its end pulls out", c.haunt.state == c.haunt.WARP_OUT, true)
		c.haunt._reset()
		arc.played = null
	var pano_was = main.room2.pano
	main.room2.pano = main.room2.Pano.UP
	_say("in the Panopticon, Back is held 0.4 s", is_equal_approx(main._leave_hold(), 0.4), true)
	main.room2.pano = pano_was
	_say("elsewhere, 1 s", is_equal_approx(main._leave_hold(), 1.0), true)
	main.room6.sitting = true
	await _wait(0.6)
	await _press(JOY_BUTTON_LEFT_STICK, 0.08)
	_say("in the armchair, L3 gets up", not main.room6.sitting, false)
	await _press(JOY_BUTTON_BACK, main.LEAVE_HOLD + 0.3)
	_say("in the armchair, Back held gets up", not main.room6.sitting, true)
	await _wait(0.3)
	main.sim_pad = {JOY_BUTTON_BACK: true}
	await _wait(0.05)
	_say("walking, Back opens the menu at once", main.menu.is_open, true)
	main.sim_pad = {}
	print("leavecheck: %d wrong" % wrong)
	get_tree().quit()
