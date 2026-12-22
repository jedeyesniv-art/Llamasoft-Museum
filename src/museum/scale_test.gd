# scale_test.gd - (tests: --x=nointro,scaletest with warpN) WHAT A CHANGE OF THE 3D PICTURE'S SIZE COSTS AS IT HAPPENS:
# the frames' times just before and after each change, for FSR 1 and FSR 2; the picture's brightness 1, 3 and 60 frames
# on (a flash or a loss of the bounced light shows). Pictures of each at rest, the view turning: <userdata>/scale_*.png
extends Node
var main: Node


func _init(m: Node) -> void: main = m


func _shot() -> Image:
	return main.get_viewport().get_texture().get_image()


func _bright(im: Image) -> float:
	var s := im.duplicate() as Image
	s.convert(Image.FORMAT_RGB8)
	s.resize(64, 36, Image.INTERPOLATE_TRILINEAR)
	var t := 0.0
	for y in 36:
		for x in 64: t += s.get_pixel(x, y).get_luminance()
	return t / (64 * 36) * 255.0


# (scaleflash: everything held, each change's brightness frame by frame; and the GPU's ms at each size)
func flash() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var g0: Dictionary = main.gfx.duplicate()
	get_tree().paused = true
	var rid: RID = main.get_viewport().get_viewport_rid()
	for up in [0, 1]:
		var from := 100
		for to in ([100] if up == 0 else [100, 90, 80, 70, 60, 70, 80, 90, 100]):
			var a := g0.duplicate()
			a.upscale = up
			a.scale = from
			main.apply_graphics(a)
			for i in 60: await get_tree().process_frame
			var row := PackedStringArray(["%.1f |" % _bright(_shot())])
			a = a.duplicate()
			a.scale = to
			main.apply_graphics(a)
			for i in 40:
				await get_tree().process_frame
				if i < 8 or i % 8 == 7: row.append("%.1f" % _bright(_shot()))
			var t := []
			for i in 25:
				await get_tree().process_frame
				t.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
			t.sort()
			print("scaleflash: FSR%d %d -> %d: %s   GPU %.2f" % [up, from, to, " ".join(row), t[12]])
			from = to
	get_tree().quit()


func run() -> void:
	while main.frame_count < 900: await get_tree().process_frame
	if main.tries.has("scaleflash"):
		await flash()
		return
	var g0: Dictionary = main.gfx.duplicate()
	for step in [[0, 100, 1, 100], [1, 100, 1, 90], [1, 90, 1, 77], [1, 77, 1, 90], [1, 90, 1, 100], [1, 100, 2, 100], [2, 100, 2, 90], [2, 90, 2, 67], [2, 67, 2, 100]]:
		var a := g0.duplicate()
		a.upscale = step[0]
		a.scale = step[1]
		main.apply_graphics(a)
		for i in 90: await get_tree().process_frame
		var b := a.duplicate()
		b.upscale = step[2]
		b.scale = step[3]
		var ms := PackedStringArray()
		var t := Time.get_ticks_usec()
		for i in 12:
			if i == 4: main.apply_graphics(b)
			await get_tree().process_frame
			var n := Time.get_ticks_usec()
			ms.append(("| " if i == 4 else "") + "%.1f" % ((n - t) / 1000.0))
			t = n
		# (again, for the picture: reading it back stops the frames)
		main.apply_graphics(a)
		for i in 60: await get_tree().process_frame
		var was := _bright(_shot())
		main.apply_graphics(b)
		var br := []
		for i in 61:
			await get_tree().process_frame
			if i in [1, 3, 60]: br.append("%.1f" % _bright(_shot()))
		print("scaletest: %s %d%% -> %s %d%%: frames %s ms; brightness %.1f -> %s" % [["off", "FSR1", "FSR2"][step[0]], step[1], ["off", "FSR1", "FSR2"][step[2]], step[3], " ".join(ms), was, " ".join(br)])
	for s in [[0, 100], [1, 77], [1, 67], [2, 77], [2, 67]]:
		var c := g0.duplicate()
		c.upscale = s[0]
		c.scale = s[1]
		main.apply_graphics(c)
		var y0: float = main.yaw
		for i in 60: await get_tree().process_frame
		_shot().save_png(main.userdata.path_join("scale_%d_%d_still.png" % s))
		for i in 40:
			main.yaw += deg_to_rad(0.6)
			await get_tree().process_frame
		_shot().save_png(main.userdata.path_join("scale_%d_%d_turn.png" % s))
		main.yaw = y0
	get_tree().quit()
