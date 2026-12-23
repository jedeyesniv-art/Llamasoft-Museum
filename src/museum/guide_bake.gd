# THE GUIDE BOOK'S FLOOR PLANS (guide_book.gd): each page's part of the museum, drawn from where one may walk (main.gd
# _allowed) -> guide_maps.gd, a picture a page with its place and size in metres. Again after a room's shape changes:
#   Godot_..._console.exe --path src/museum -- --x=nointro,aside,guidebake --quit-after=200 --userdata=<under logs>
extends RefCounted

const Book := preload("res://guide_book.gd")
const Paths := preload("res://paths.gd")
const CELLS := 300                    # a plan's longer way, in cells looked at
const WALL := 4                       # its walls, in cells
const FLOOR := Color(0.86, 0.765, 0.6)
const LINE := Color(0.36, 0.2, 0.1)

var m: Node
var mid := Vector2.ZERO
var round := 0.0


func _in(p: int, x: float, z: float) -> bool:
	var ys := [0.0]
	match p:   # (the Zone's plain has no edge: a round of it; Space Giraffe's place without the long way to the shore)
		1: ys = [m.room2.middle.y]
		3:
			ys = [m.room4.TOP]
			if Vector2(x, z).distance_to(mid) > round: return false
		6: if x > m.room6.cx + 9.0: return false
		7: ys = [0.0, m.room7._ramp_y(m.room7._by_ramp(Vector3(x, 3.0, z))[0]), m.room7.LEVEL]
		8, 9: ys = [m.room8.lv]
	for y in ys:
		var at := Vector3(x, y, z)
		if Book.page_at(m, at) == p and m._allowed(at): return true
	return false


func bake(main_: Node) -> void:
	m = main_
	var boards = m.boards
	var spots := ["t2k", "t3k", "t4k"].map(func(k): return m.guide.place(k)) + [Vector3(m.room4.sx1, 0, m.room4.ez), Vector3(m.room5.dn0, 0, m.room5.ez)]
	for s in spots: mid += Vector2(s.x, s.z) / spots.size()
	for s in spots: round = maxf(round, Vector2(s.x, s.z).distance_to(mid) + 5.0)
	print("guidebake: the Zone's places %s" % str(spots))
	m.boards = null   # (their stands are walked round: not walls)
	var out := "# THE GUIDE BOOK'S FLOOR PLANS - made by guide_bake.gd (--x=guidebake), not by hand.\n# page: [x, z (its north-west corner), its width, its depth (metres), the picture (PNG)]\nextends RefCounted\n\nconst MAPS := {\n"
	for p in Book.PAGES.size():
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		var look := Rect2(-90, -125, 215, 195)
		var fine := 0.75
		if p == 2:   # (the bedroom: its ways in are narrow)
			look = Rect2(m.room3.x0 - 3.0, m.room3.z0 - 3.0, 10.0, 10.0)
			fine = 0.1
		var x := look.position.x
		while x < look.end.x:
			var z := look.position.y
			while z < look.end.y:
				if _in(p, x, z):
					lo = lo.min(Vector2(x, z))
					hi = hi.max(Vector2(x, z))
				z += fine
			x += fine
		if lo.x == INF:
			print("guidebake: %s - nowhere to walk" % Book.PAGES[p][0])
			continue
		var edge := maxf(hi.x - lo.x, hi.y - lo.y) * 0.03 + 0.8
		lo -= Vector2(edge, edge)
		hi += Vector2(edge, edge)
		var step := maxf(hi.x - lo.x, hi.y - lo.y) / CELLS
		var w := ceili((hi.x - lo.x) / step)
		var h := ceili((hi.y - lo.y) / step)
		var floor_im := Image.create_empty(w, h, false, Image.FORMAT_L8)
		var wall_im := Image.create_empty(w, h, false, Image.FORMAT_L8)
		var n := 0
		for j in h:
			for i in w:
				if not _in(p, lo.x + (i + 0.5) * step, lo.y + (j + 0.5) * step): continue
				n += 1
				floor_im.set_pixel(i, j, Color.WHITE)
				for b in range(-WALL, WALL + 1):
					for a in range(-WALL, WALL + 1):
						if a * a + b * b <= WALL * WALL + 1 and i + a >= 0 and j + b >= 0 and i + a < w and j + b < h: wall_im.set_pixel(i + a, j + b, Color.WHITE)
		var im := Image.create_empty(w * 4, h * 4, false, Image.FORMAT_RGBA8)
		floor_im.resize(w * 4, h * 4, Image.INTERPOLATE_CUBIC)
		wall_im.resize(w * 4, h * 4, Image.INTERPOLATE_CUBIC)
		for j in h * 4:
			for i in w * 4:
				var f := smoothstep(0.4, 0.6, floor_im.get_pixel(i, j).r)
				var l := smoothstep(0.4, 0.6, wall_im.get_pixel(i, j).r)
				var c := LINE.lerp(FLOOR, f)
				im.set_pixel(i, j, Color(c, maxf(l, f)))
		im.resize(w * 2, h * 2, Image.INTERPOLATE_LANCZOS)
		print("guidebake: %s  x %.1f z %.1f  %.1f x %.1f m, %d cells" % [Book.PAGES[p][0], lo.x, lo.y, w * step, h * step, n])
		im.save_png(Paths.at("logs/guide/map_%s.png" % Book.PAGES[p][0]))
		out += "\t\"%s\": [%.3f, %.3f, %.3f, %.3f, \"%s\"],\n" % [Book.PAGES[p][0], lo.x, lo.y, w * step, h * step, Marshalls.raw_to_base64(im.save_png_to_buffer())]
	m.boards = boards
	var file := FileAccess.open(Paths.repo().path_join("src/museum/guide_maps.gd"), FileAccess.WRITE)
	file.store_string(out + "}\n")
	print("guidebake: done")
