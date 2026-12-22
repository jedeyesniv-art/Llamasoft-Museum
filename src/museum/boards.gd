# THE ROOM BOARDS (owner 2026-12-22: "Each room we should have an information board briefly talking about what's in the
# room ... roughly A3 size with our Museum colourway. We should be able to click it to zoom in and read more like our
# other text pieces. Each piece should give information about the era covered in the room for context"): an A3 board
# each, on a slim stand or on the wall, the visitor's way in before it. Their words: docs/museum/BOARDS.md, drawn by
# boards.bat (tools/museum/plaques.py --boards) into Museum\art\plaques\board_<name>.png; read close with the reader.
# One table for all the rooms (_places); a stand is walked round (blocks: main.gd _allowed).
# Tests: --x=warpN,board_<name> (stood before it from frame 200), + boardread (read from frame 320).
extends RefCounted

const Look := preload("res://look.gd")

const WIDE := 0.66                    # the picture's width (A3 across and half as much again: owner 2026-12-22, "too small ... an extra 50%")
const SMALL := 0.44                   # ... the bedroom's: A3 ("keep the bedroom one as is because it's cramped in there")
const MIDDLE := 1.4                   # its middle over the floor, on a stand
const REACH := 4.0                    # read from this near
const ROUND := 0.5                    # a stand: walked round this far from it
const DIM := 0.6                      # its own light, this much of a placard's (small, in dark rooms)

var main: Node
var stands: Array[Vector3] = []       # the stands' feet
var at := {}                          # each board: name -> [its foot (on a wall: the floor under it), its turn, its article]


func _toward(from: Vector3, to: Vector3) -> float:
	return atan2(to.x - from.x, to.z - from.z)


# [name, the room it belongs to, its foot, its turn (0: it faces +z), the render layers, how high on a wall (0: a stand)]
func _places() -> Array:
	var m := main
	var r2: Node = m.room2
	var r3: Node = m.room3
	var r4: Node = m.room4
	var r6: Node = m.room6
	var r7: Node = m.room7
	var r8: Node = m.room8
	var plaza := Vector3(r2.east - 3.4, r2.middle.y, r2.mid_z - 3.6)
	var top := Vector3(r4.sx1 + 1.9, r4.TOP, r4.ez - 1.9)
	var land := Vector3(r6.door_x + 3.0, 0, r6.ez - 2.35)
	var flat: Vector3 = r6.room_world(Vector3(r6.cx - 2.1, 0, r6.c1 + 1.9))
	var foot: Vector3 = r7.ramp_side(0.15, -1.4)
	var holo := Vector3(r8.cx - 2.05, r8.lv, r8.z1 + r8.DOOR_DEEP + 0.55)
	var coin := Vector3(r8.px0 + 2.3, r8.lv, r8.pz + 1.15)
	return [
		["hall", m, Vector3(0, 0, -6.0), 0.0, 1, 0.0],                                                      # between the garden and the Gridrunner wall
		["room2", r2, plaza, _toward(plaza, Vector3(r2.east + 1.0, 0, r2.mid_z)), 1, 0.0],                   # the plaza: on the right, coming in
		["bedroom", r3, Vector3(r3.desk.x + 1.085, 0, r3.z1 - 0.008), PI, r3.LAYER, 1.5],                     # on the wall between the desk and the bed
		["tempest", r4, top, _toward(top, Vector3(r4.sx1 - 0.6, 0, r4.ez)), r4.LAYER, 0.0],                   # the top of the stairs, on the left
		["void", r6, land, _toward(land, Vector3(r6.door_x + 0.2, 0, r6.ez)), r6.VIS, 0.0],                   # in from the tunnel, before the handhelds
		["giraffe", r6, flat, _toward(flat, Vector3(r6.cx, 0, r6.c1 - 0.6)), r6.VIS, 0.0],                    # off the catwalk, on the right
		["tower", r7, foot, _toward(foot, Vector3(r7.hx0 + 0.5, 0, r7.zd)), r7.VIS, 0.0],                     # left of the ramp's foot
		["arcade", r8.arcade, coin, _toward(coin, Vector3(r8.px0 - 0.4, 0, r8.pz)), r8.ROOM_LAYER, 0.0],                # in the door, on the right
		["holodeck", r8, holo, _toward(holo, Vector3(r8.cx, 0, r8.za + 0.5)), r8.ROOM_LAYER, 0.0],            # left of the holodeck's door
	]


func setup(main_: Node) -> void:
	main = main_
	for p in _places():
		var node := Node3D.new()
		(p[1] as Node).add_child(node)
		node.global_transform = Transform3D(Basis(Vector3.UP, p[3]), p[2])
		var stand: bool = p[5] <= 0.0
		var art := Look.placard(node, "board_" + p[0], Vector3(0, MIDDLE if stand else p[5], 0.06 if not stand else 0.03), WIDE if stand else SMALL)
		if art.is_empty():
			node.queue_free()
			continue
		for m in art[2]: m.emission_energy_multiplier *= DIM
		if stand:
			var steel := Look.paint(Color(0.07, 0.07, 0.08), 0.35, 0.7)
			var low: float = MIDDLE - art[1].y / 2.0
			Look.box(node, Vector3(-0.018, 0.012, -0.05), Vector3(0.018, low + 0.12, -0.03), steel)
			Look.box(node, Vector3(-0.22, 0, -0.2), Vector3(0.22, 0.014, 0.13), steel)
			stands.append(p[2])
		for v in node.find_children("*", "VisualInstance3D", true, false): (v as VisualInstance3D).layers = p[4]
		at[p[0]] = [p[2], p[3], main.reader.add(art[0], art[1], art[2], REACH)]


func blocks(p: Vector3) -> bool:
	for s in stands:
		if absf(p.y - s.y) < 1.0 and Vector2(p.x - s.x, p.z - s.z).length() < ROUND: return true
	return false


func tests(frame: int) -> void:
	for name in at:
		if not main.tries.has("board_" + name): continue
		var b: Array = at[name]
		var out := Vector3(sin(b[1]), 0, cos(b[1]))
		var far := 3.0 if main.tries.has("boardfar") else 1.3
		if frame >= 200 and frame < 204:
			main.player_pos = b[0] + out * far
			main.yaw = atan2(out.x, out.z)
			main.pitch = -0.1 if far > 2.0 else -0.24
		if frame == 280: print("board: %s  stood at %s  allowed %s, on the stand %s  read here %s  visible %s" % [name, str(main.player_pos), str(main._allowed(main.player_pos)),
				str(main._allowed(b[0])), str(main.reader.aimed(main.camera.global_position, -main.camera.global_transform.basis.z) == b[2]), str(main.reader.items[b[2]].node.is_visible_in_tree())])
		if frame == 320 and main.tries.has("boardread"): main.reader.open(b[2])
