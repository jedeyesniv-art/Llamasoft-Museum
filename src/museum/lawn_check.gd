# lawn_check.gd - a test, never in a visit (--x=nointro,warp2,lawncheck_N with --auto-lawn; tools/museum/lawn_check.py
# makes the save: state 0 = garden N's last cell just mown, or - lawncheck_0 - the last mower about to be lost): the
# next garden comes and stays, its hedges stand; after a game over a fresh lawn. Prints "lawncheck: ok" or what is wrong.
extends Node

var main: Node
var want := 0
var t := 0.0
var gone := false
var over := false
var loads := 0


func _init(m: Node, x: String) -> void:
	main = m
	want = int(x.get_slice("_", 1))


func _process(delta: float) -> void:
	if main.lawn_setup != 2 or main.play != main.Play.LAWN: return
	t += delta
	main.lawn_view = 1
	var l = main.lawn
	if want == 0:   # (the save's fresh lawn is the doomed one again: that it is asked for is what counts)
		if l.scene_over and not over: loads = main.lawn_game.load_count
		over = over or l.scene_over
		if over and main.lawn_game.load_count > loads:
			set_process(false)
			print("lawncheck: after %.1f s, a game over, a fresh lawn" % t)
			get_tree().quit()
	if not l.scene_lawn: gone = true
	elif gone and l.n_lawn_cells >= 230 and t > 5.0 and not l.scene_house and want > 0:
		await get_tree().create_timer(2.0).timeout   # (drawn, the view on it)
		set_process(false)
		var s: PackedByteArray = main.lawn_game.state
		var row := ""
		for i in l.COLS * l.ROWS: row += "%02x" % (s[l.S_SCREEN + i] if not s[l.S_SCREEN + i] in [0x7B, 0x77] else s[l.S_SCREEN + i] - (8 if s[l.S_SCREEN + i] == 0x7B else 1))
		main.get_viewport().get_texture().get_image().save_png(str(main.userdata).path_join("lawn_%02d.png" % (want + 1)))
		print("lawncheck: after %.1f s, garden %s" % [t, row.md5_text()])
		get_tree().quit()
	if t > 45.0:
		print("lawncheck: no garden came")
		get_tree().quit()
