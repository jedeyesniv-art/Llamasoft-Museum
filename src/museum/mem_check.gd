# mem_check.gd - a test, never in a visit (--x=memcheck): what the museum holds in memory, by kind, as it starts and then every
# second (the textures one by one: --x=texsteps). (Android closes the museum over about 2 GB: docs/android/ANDROID.md THE MUSEUM)
extends Node
var _t := 0.0
var _n := 0
var _said := false
static func say(where: String) -> void:
	var rd := RenderingServer.get_rendering_device()
	if rd != null: print("mem: %-26s the card: %5.0f MB, textures %5.0f, buffers %5.0f" % [where, rd.get_memory_usage(RenderingDevice.MEMORY_TOTAL) / 1e6, rd.get_memory_usage(RenderingDevice.MEMORY_TEXTURES) / 1e6, rd.get_memory_usage(RenderingDevice.MEMORY_BUFFERS) / 1e6])
	print("mem: %-26s program %5.0f MB (peak %5.0f)  textures %5.0f  buffers %4.0f  video %5.0f  objects %d nodes %d" % [where, OS.get_static_memory_usage() / 1e6, OS.get_static_memory_peak_usage() / 1e6,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1e6, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1e6,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1e6, Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
func _process(delta: float) -> void:
	_t += delta
	_n += 1
	if _n > 3 and _t < 1.0: return
	_t = 0.0
	say("frame %d" % _n)
	if _n > 500 and not _said:
		_said = true
		views(get_tree().root)
		if get_parent().get("tries").has("memparts"): apart(get_parent())


# Every view (SubViewport), by its maker (the nearest script above it) and size: how many, does it have 3D buffers, its share.
# What a view holds: its picture (4 bytes a pixel, 8 with hdr_2d), and unless disable_3d the 3D picture and depth too (8 + 4).
static func views(top: Node) -> void:
	var rows := {}
	var all := 0.0
	for v: SubViewport in top.find_children("*", "SubViewport", true, false):
		var n: Node = v
		while n != null and n.get_script() == null: n = n.get_parent()
		var px := float(v.size.x * v.size.y)
		var mb := px * (8 if v.use_hdr_2d else 4) / 1e6
		var d3 := 0.0 if v.disable_3d else px * 12 * v.scaling_3d_scale * v.scaling_3d_scale / 1e6
		var k := "%s %dx%d%s%s" % [n.get_script().resource_path.get_file() if n != null else "?", v.size.x, v.size.y, " 3D" if not v.disable_3d else "", " (a camera)" if v.get_camera_3d() != null else ""]
		var r: Array = rows.get(k, [0, 0.0, 0.0])
		rows[k] = [r[0] + 1, r[1] + mb, r[2] + d3]
		all += mb + d3
	var ks := rows.keys()
	ks.sort_custom(func(a, b): return rows[a][1] + rows[a][2] > rows[b][1] + rows[b][2])
	print("views: %.0f MB in all, about" % all)
	for k in ks.slice(0, 45): print("views: %3d x %-46s %6.1f MB + 3D %6.1f" % [rows[k][0], k, rows[k][1], rows[k][2]])


# --x=memcheck,memparts: the museum stopped, then taken apart - a node with much in it is gone into first -: what each part gives back.
var _rows := []
func apart(main: Node) -> void:
	main.process_mode = Node.PROCESS_MODE_DISABLED
	for i in 5: await get_tree().process_frame
	await _take(main, "", 0)
	var env: Environment = main.get("env")
	_rows.sort_custom(func(a, b): return a[0] > b[0])
	for r in _rows.slice(0, 60): print("parts: %7.1f MB (buffers %5.1f)  %s" % r)
	var rd := RenderingServer.get_rendering_device()
	print("parts: left: the card %.0f MB, textures %.0f, buffers %.0f; gi %s fog %s" % [rd.get_memory_usage(RenderingDevice.MEMORY_TOTAL) / 1e6, rd.get_memory_usage(RenderingDevice.MEMORY_TEXTURES) / 1e6, rd.get_memory_usage(RenderingDevice.MEMORY_BUFFERS) / 1e6, env.sdfgi_enabled if env else "?", env.volumetric_fog_enabled if env else "?"])
	get_tree().quit()


func _take(n: Node, path: String, deep: int) -> void:   # (its children, by kind: a kind goes at once)
	var rd := RenderingServer.get_rendering_device()
	var kinds := {}
	for c in n.get_children(true):
		if c == self: continue
		var what: String = path + "/" + (c.get_script().resource_path.get_file() if c.get_script() != null else c.get_class())
		if deep < 1 and c.get_child_count(true) > 20 and c.get_script() != null and what.contains("room"): await _take(c, what, deep + 1)
		if not kinds.has(what): kinds[what] = []
		kinds[what].append(c)
	for k in kinds:
		var a := rd.get_memory_usage(RenderingDevice.MEMORY_TOTAL)
		var b := rd.get_memory_usage(RenderingDevice.MEMORY_BUFFERS)
		for c in kinds[k]:
			n.remove_child(c)
			c.free()
		for i in 3: await get_tree().process_frame
		var d := (a - rd.get_memory_usage(RenderingDevice.MEMORY_TOTAL)) / 1e6
		if absf(d) > 2.0: _rows.append([d, (b - rd.get_memory_usage(RenderingDevice.MEMORY_BUFFERS)) / 1e6, "%d x %s" % [kinds[k].size(), k]])
