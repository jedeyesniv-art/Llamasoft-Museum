# smoke_walk.gd - THE SMOKE WALK (tools/smoke_all.py runs it: museum/walk): every place a warp goes to, stood in for a
# moment - a test, never in a visit. At each: SETTLE seconds let go (its games wake, its pictures come), then the
# frames timed for TAKE seconds and a picture kept.
#   --x=nointro,smokewalk --quit-after=999999 --userdata=<dir>     (walk_4_8: those places alone; the pictures: <dir>\walk)
# Prints a "walk:" line a place and "walk: done" at the end, then quits; the tool judges (the errors Godot prints too).
extends Node

const SETTLE := 1.1
const TAKE := 0.8

var main: Node


func _init(main_: Node) -> void:
	main = main_
	process_priority = 1000


func _ready() -> void:
	_run()


# The frames' times (ms) over so many seconds.
func _frames(secs: float) -> Array:
	var ms := []
	var t := Time.get_ticks_usec()
	var t0 := t
	while t - t0 < secs * 1e6:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		ms.append((now - t) / 1000.0)
		t = now
	return ms


func _run() -> void:
	while main.frame_count < 30: await get_tree().process_frame
	var all: Array = main.warp_places()
	var places := range(all.size())
	for x in main.tries:
		if (x as String).begins_with("walk_"): places = Array((x as String).split("_", false).slice(1)).map(func(s): return int(s))
	var dir: String = main.userdata.path_join("walk")
	DirAccess.make_dir_recursive_absolute(dir)
	await _frames(2.0)   # (the first pictures, the shaders)
	for i in places:
		main.warp_to(all[i])
		var came: Array = await _frames(SETTLE)
		var may: bool = main._allowed(main.player_pos)
		var part: String = main.Zone.keys()[main.zone]
		var ms: Array = await _frames(TAKE)
		var worst_in: float = came.max()
		var worst: float = ms.max()
		ms.sort()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(dir.path_join("%02d.png" % i))
		print("walk: %d\t%s\t%s\tstands %s\tmedian %.1f\tworst %.1f\tarriving %.1f" % [i, all[i][0], part, "yes" if may else "NO", ms[ms.size() / 2], worst, worst_in])
	print("walk: done")
	get_tree().quit()
