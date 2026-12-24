# walk_check.gd - the walk's rules tried all over the ground floor, without walking (--x=walkcheck; the smoke walk runs
# it): from every spot a visitor may stand on, one step each way - an ordinary one, and the longest (main.gd STEP_MAX) -
# through main.gd step_to. A report line for a step that changes the height, goes through a wall, or ends where one is stuck.
extends RefCounted

const GRID := 0.25
const STEPS := [0.05, 0.15]

static func run(main: Node3D) -> Array:
	var bad: Array = []
	var tried := 0
	var x := -100.0
	while x < 30.0:
		var z := -95.0
		while z < 36.0:
			var p := Vector3(x, 0, z)
			z += GRID
			if not main._allowed(p) or main._floor_at(p) > 0.3 or not _clear(main, p): continue
			for s: float in STEPS:
				for k in 8:
					tried += 1
					var to: Vector3 = main.step_to(p, Vector3(s, 0, 0).rotated(Vector3.UP, k * TAU / 8.0))
					var far := Vector2(to.x - p.x, to.z - p.z).length()
					var why := ""
					if absf(to.y - p.y) > 0.5: why = "lifted to %.1f m" % to.y
					elif not main._allowed(to): why = "put where nobody may stand"
					elif far > s + 0.5: why = "thrown %.1f m" % far
					if why != "": bad.append("%.2f, %.2f step %.1f dir %d -> %.2f, %.2f, %.2f: %s" % [p.x, p.z, s, k * 45, to.x, to.y, to.z, why])
		x += GRID
	print("walkcheck geometry: plaza middle %s east %.2f, stairs ez %.2f sx0 %.2f sx1 %.2f open_x %.2f, columns %s" % [main.room2.middle, main.room2.east, main.room4.ez, main.room4.sx0, main.room4.sx1, main.room4.open_x, main.columns])
	print("walkcheck: %d steps tried, %d bad" % [tried, bad.size()])
	return bad

# (tests: --x=walkacross) Straight over the bad strip at real frame rates, from both sides, and along it.
static func across(main: Node3D) -> void:
	for fps in [30.0, 60.0, 120.0]:
		for speed in [4.5, 9.0]:
			for path in [[Vector3(-66, 0, -66), Vector3(0, 0, 1)], [Vector3(-62, 0, -66), Vector3(0, 0, 1)], [Vector3(-66, 0, -59), Vector3(0, 0, -1)], [Vector3(-56, 0, -62.5), Vector3(-1, 0, 0)]]:
				var p: Vector3 = path[0]
				var said := "never lifted, ended %s" % p
				for n in int(8.0 / speed * fps):
					var was := p
					p = main.step_to(p, path[1] * speed / fps)
					said = "never lifted, ended %s" % p
					if p.y > 0.3:
						said = "LIFTED at %s -> %s; can it move after? %s" % [was, p, _moves(main, p)]
						break
				print("across: %.0f fps %.1f m/s from %s: %s" % [fps, speed, path[0], said])

static func _moves(main: Node3D, p: Vector3) -> String:
	var n := 0
	for k in 16:
		var q := p
		for i in 60: q = main.step_to(q, Vector3(0.075, 0, 0).rotated(Vector3.UP, k * TAU / 16.0))
		if Vector2(q.x - p.x, q.z - p.z).length() > 1.0: n += 1
	return "%d of 16 ways" % n

static func _clear(main: Node3D, p: Vector3) -> bool:
	for c in main.columns:
		if Vector2(p.x - c.x, p.z - c.z).length() < c.y + 0.4: return false
	return true
