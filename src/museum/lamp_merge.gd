# lamp_merge.gd - FEWER LAMPS (owner 2026-12-22, after the audit: at 4K the lamps were 3.2 of the second room's 7 ms).
# A big picture lights its room through a grid of lamps, each the colour of its part (screen.gd 2 x 2, room2.gd's
# Psychedelia 4 x 2, main.gd's wall 3 x 2), and every one of them was worked out at every pixel in its reach. Now a
# group of them has one lamp standing in: the group's light added up, at its middle, a little further out from the
# picture (one lamp is a harder spot than four on what is close to it). The grids' own lamps stay as they were,
# unlit: their colours are still read and eased one by one, and the stand-in follows them, once a frame.
#   LEFT AS THEY ARE: lamps with shadows; the wall's lower row (its middle one throws the piers' shadows).
# --x=alllights: as before. --x=lamptest: the test at the end.
extends Node

var main: Node
var on := true
var groups: Array = []                # [the group's lamps, its stand-in]


func _init(main_: Node) -> void:
	main = main_
	process_priority = 1 << 19        # (after the rooms have set their lamps)


# One lamp for these (omnis of a kind: one parent, one reach), `out` metres further along `way` (their parent's terms).
func add(of: Array, way: Vector3, out: float, air := 1.0) -> void:
	var first: OmniLight3D = of[0]
	var one := OmniLight3D.new()
	var mid := Vector3.ZERO
	for l in of: mid += l.position
	one.position = mid / of.size() + way * out
	one.omni_range = first.omni_range + out
	one.omni_attenuation = first.omni_attenuation
	one.light_specular = first.light_specular
	one.light_cull_mask = first.light_cull_mask
	one.layers = first.layers
	one.light_volumetric_fog_energy = first.light_volumetric_fog_energy * air   # (its light in the haze: one bright spot where four were faint)
	one.light_energy = 0.0
	first.get_parent().add_child(one)
	groups.append([of, one])


func set_on(yes: bool) -> void:
	on = yes
	for g in groups:
		for l in g[0]: _stand(l, yes)
		_stand(g[1], not yes)


# (main.gd's lights' keeper leaves alone what has "stood_in")
func _stand(l: Light3D, down: bool) -> void:
	if down: l.set_meta("stood_in", true)
	elif l.has_meta("stood_in"): l.remove_meta("stood_in")
	l.visible = not down


func _process(_delta: float) -> void:
	for g in groups:
		var r := 0.0
		var gr := 0.0
		var b := 0.0
		for l in g[0]:
			var c: Color = l.light_color.srgb_to_linear()
			r += c.r * l.light_energy
			gr += c.g * l.light_energy
			b += c.b * l.light_energy
		var peak := maxf(r, maxf(gr, b))
		var one: OmniLight3D = g[1]
		one.light_energy = peak
		if peak > 0.0001: one.light_color = Color(r / peak, gr / peak, b / peak).linear_to_srgb()


# (tests: --x=lamptest with warp5 or warp2 - at frame 900 everything held (the tree paused), then from each view the
# same moment with the grids' own lamps, the stand-ins, the grids' again: <userdata>/lamps_<view>_a / b / c.png and the
# GPU's ms of each)
func test() -> void:
	while main.frame_count < 900: await get_tree().process_frame
	var hall: bool = main.zone == 0
	var m: Vector3 = main.room2.middle
	var views := [[Vector3(-49, 0, -74.7), -110.0, 0.0], [m + Vector3(0, 0, 5), 90.0, 5.0], [m + Vector3(3, 0, 0), 0.0, 5.0], [m + Vector3(-4, 0, 0), 180.0, 5.0], [m + Vector3(4, 0, -6), -60.0, 5.0]]
	if hall: views = [[main.LAWN_AT + Vector3(0, 0, 5), 0.0, -5.0], [main.LAWN_AT + Vector3(0, 0, 12), 0.0, 5.0], [Vector3(0, 0, -22), 180.0, 0.0], [Vector3(6, 0, -20), 60.0, 0.0]]
	get_tree().paused = true
	var eye: Camera3D = main.camera
	var rid: RID = main.get_viewport().get_viewport_rid()
	for i in views.size():
		eye.position = views[i][0] + Vector3(0, main.EYE, 0)
		eye.rotation = Vector3(deg_to_rad(views[i][2]), deg_to_rad(views[i][1]), 0)
		var ms := PackedStringArray()
		for k in 3:
			set_on(k == 1)
			for f in 50: await get_tree().process_frame
			var t := []
			for f in 31:
				await get_tree().process_frame
				t.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
			t.sort()
			ms.append("%.2f" % t[15])
			main.get_viewport().get_texture().get_image().save_png(main.userdata.path_join("lamps_%d_%s.png" % [i, "abc"[k]]))
		print("lamptest: view %d, GPU ms: the grids %s, the stand-ins %s, the grids again %s" % [i, ms[0], ms[1], ms[2]])
	get_tree().quit()
