# corner_stress.gd - a test, never in a visit (--x=cornerstress): in at the door, right, to Hellgate's and Traxx's corner,
# their games woken, their versions changed, the graphics' quality changed under them; and again. A crash is what it
# looks for (Jeff Minter, 2026-12-24: one there, shortly after coming in). --x=cornerfast: the quality every half second.
extends Node

var main: Node


func _init(m: Node) -> void:
	main = m


func _ready() -> void:
	_run()


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _run() -> void:
	var fast: bool = main.tries.has("cornerfast")
	while main.frame_count < 40: await get_tree().process_frame
	var corner := Vector3(main.HALL_W / 2 - main.CORNER_SPOT, 0, main.HALL_L / 2 - main.CORNER_SPOT)
	var round_ := 0
	while true:
		main.warp_to(["the door", main.ENTER_AT, 0.0, 0.0])
		await _wait(0.4)
		for i in 40:   # (right, and over to the corner)
			main.yaw = lerpf(0.0, -PI * 0.75, i / 39.0)
			main.player_pos = main.ENTER_AT.lerp(corner, i / 39.0)
			if i % (6 if fast else 20) == 5: main.menu.first_choice(randi() % 3, false)
			await get_tree().process_frame
		for s in main.screens:
			if s.spot().distance_to(corner) < 0.5:
				if s.versions.size() > 1 and randf() < 0.5: s.next_version()
				await _wait(randf() * 0.8)
				main.yaw = main._yaw_to(corner, s.global_position)
				if fast: main.menu.first_choice(randi() % 3, false)
		await _wait(0.6 if fast else 1.5)
		round_ += 1
		print("cornerstress: round %d, awake %d" % [round_, main.screens.filter(func(s) -> bool: return not s.exhibit.asleep).size()])
