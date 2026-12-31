# perf_audit.gd - WHAT EACH THING COSTS (owner 2026-12-22: the PC at 4K, High, drops under 120): a test, never in a visit.
#   --x=nointro,novsync,perfaudit_0_4_15   the places (main.gd warp_places); perfaudit alone: all the main ones.
# At each place: turned through 8 ways, the heaviest found; there one thing at a time is taken away (or a setting
# changed) and the frame timed, each against a plain run just before it. Times: the frame (the wall clock, no vertical
# sync: the slower of the processor and the graphics card) and the GPU's own, the main view and every other view drawn
# apart. Run with Godot's --gpu-profile for its passes by name too. Prints "audit:" lines, then quits.
extends Node
const Screen := preload("res://screen.gd")

const MAIN_PLACES := [0, 1, 2, 3, 4, 5, 6, 8, 11, 15, 16, 18, 22, 23, 24]
const SETTLE := 50
const TAKE := 45
const TURNS := 8

var main: Node
var places: Array = []
var only := PackedStringArray()       # --x=auditonly_a_b: these changes alone
var at: Array = []
var hold := Callable()                # done again each frame (the rooms set some things themselves)


func _init(main_: Node, arg: String) -> void:
	main = main_
	process_priority = 1000
	for s in arg.split("_", false).slice(1): places.append(int(s))
	for x in main.tries:   # (--x=auditat_X_Z_YAW, degrees: anywhere on the ground floor, that view alone)
		if (x as String).begins_with("auditat_"):
			var v := (x as String).split("_", false)
			at = [["at " + (x as String).substr(8), Vector3(float(v[1]), 0, float(v[2])), deg_to_rad(float(v[3])), 0.0]]
			places = [-1]
	if places.is_empty(): places = MAIN_PLACES
	for x in main.tries:
		if (x as String).begins_with("auditonly_"): only = (x as String).split("_", false).slice(1)


func _ready() -> void:
	_run()


func _process(_d: float) -> void:
	if hold.is_valid(): hold.call()


func _frames(n: int) -> void:
	for i in n: await get_tree().process_frame


static func _mid(a: Array) -> float:
	if a.is_empty(): return 0.0
	a.sort()
	return a[a.size() / 2]


func _views() -> Array:
	return get_tree().root.find_children("*", "SubViewport", true, false)


# [frame, the main view's GPU, the other views' GPU, the main view's CPU] in ms, the middle of TAKE frames
func _time(settle := SETTLE, take := TAKE) -> Array:
	await _frames(settle)
	var root := get_viewport().get_viewport_rid()
	var vs := _views()
	for v in vs: RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(), true)
	await _frames(4)
	var f := []
	var g := []
	var o := []
	var c := []
	var t := Time.get_ticks_usec()
	for i in take:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		f.append((now - t) / 1000.0)
		t = now
		g.append(RenderingServer.viewport_get_measured_render_time_gpu(root))
		c.append(RenderingServer.viewport_get_measured_render_time_cpu(root) + RenderingServer.get_frame_setup_time_cpu())
		var s := 0.0
		for v in vs:
			if is_instance_valid(v) and v.render_target_update_mode != SubViewport.UPDATE_DISABLED: s += RenderingServer.viewport_get_measured_render_time_gpu(v.get_viewport_rid())
		o.append(s)
	return [_mid(f), _mid(g), _mid(o), _mid(c)]


# --x=audittris: what the triangles belong to, of all that is on the visitor's layers and in reach (no camera asked): the 40 most
func tris() -> void:
	print("tris: simpler shapes made in %.0f ms" % load("res://look.gd").lod_ms)
	var rows := {}
	for n in main.find_children("*", "MeshInstance3D", true, false):
		if n.mesh == null or not n.is_visible_in_tree() or (n.layers & main.camera.cull_mask) == 0: continue
		if n.global_position.distance_to(main.camera.global_position) > 30.0: continue
		var t := 0
		for i in n.mesh.get_surface_count():
			var a: Array = n.mesh.surface_get_arrays(i)
			t += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] != null else a[Mesh.ARRAY_VERTEX].size()) / 3
		var who := str(n.get_path()).trim_prefix("/root/Museum/")
		var k := "%s | %s%s" % [who.get_slice("/", 0) + "/.../" + who.get_slice("/", maxi(0, who.count("/") - 1)) + "/" + n.name, n.mesh.resource_path if n.mesh.resource_path != "" else n.mesh.resource_name, " +overlay" if n.material_overlay != null else ""]
		rows[k] = rows.get(k, 0) + t * (2 if n.material_overlay != null else 1)
	var ks := rows.keys()
	ks.sort_custom(func(x, y): return rows[x] > rows[y])
	for k in ks.slice(0, 40): print("tris: %7d %s" % [rows[k], k])
	print("tris: %d in all, %d things" % [rows.values().reduce(func(x, y): return x + y, 0), rows.size()])


func _lights(shadowed := false) -> Array:
	return main.find_children("*", "Light3D", true, false).filter(func(l): return l.is_visible_in_tree() and (l.shadow_enabled or not shadowed))


func _passes(tag: String) -> void:   # (Godot's own passes, with --gpu-profile)
	var rd := RenderingServer.get_rendering_device()
	var n := rd.get_captured_timestamps_count()
	if n < 3: return
	var sum := {}
	for i in n - 1:
		var ms := (rd.get_captured_timestamp_gpu_time(i + 1) - rd.get_captured_timestamp_gpu_time(i)) / 1e6
		var nm := rd.get_captured_timestamp_name(i)
		if ms > 0.0 and ms < 100.0: sum[nm] = sum.get(nm, 0.0) + ms
	var ks := sum.keys()
	ks.sort_custom(func(a, b): return sum[a] > sum[b])
	var t := PackedStringArray()
	for k in ks.slice(0, 22):
		if sum[k] >= 0.03: t.append("%s %.2f" % [k, sum[k]])
	print("audit: %s passes: %s" % [tag, "; ".join(t)])


# The changes: name -> [do, undo, done again each frame]
func _changes() -> Array:
	var vp := get_viewport()
	var gfx: Dictionary = main.gfx.duplicate()
	var set_g := func(ch: Dictionary) -> void:
		var g: Dictionary = gfx.duplicate()
		g.merge(ch, true)
		main.apply_graphics(g)
	var back := func() -> void: main.apply_graphics(gfx)
	var g := func(name: String, ch: Dictionary) -> Array: return [name, set_g.bind(ch), back, Callable()]
	var lamps := _lights()
	var shadowed := _lights(true)
	var views := _views().filter(func(v): return v.render_target_update_mode != SubViewport.UPDATE_DISABLED)
	var modes := views.map(func(v): return v.render_target_update_mode)
	var films := main.find_children("*", "VideoStreamPlayer", true, false)
	var film_modes := films.map(func(v): return v.process_mode)
	var none := func() -> void: pass
	var reach := func(l: Light3D) -> float: return l.omni_range if l is OmniLight3D else l.spot_range if l is SpotLight3D else 1000.0
	var bare := lamps.filter(func(l): return not l.shadow_enabled)
	var wide := bare.filter(func(l): return reach.call(l) > 30.0)
	var middling := bare.filter(func(l): return reach.call(l) <= 30.0 and reach.call(l) >= 10.0)
	var small := bare.filter(func(l): return reach.call(l) < 10.0)
	# (what fewer lamps would save: each screen's 2 x 2 as one; Psychedelia's 4 x 2 as 2 x 1; the big wall's 3 x 2 as its 3)
	var spare := []
	for n in main.find_children("*", "Node3D", true, false):
		if n is Screen: spare += n.lamps.slice(1)
	var grids: Array = main.room2.psy_lamps.slice(2) + [main.glow_lamps[0], main.glow_lamps[1], main.glow_lamps[2]]
	spare = spare.filter(func(l): return lamps.has(l))
	grids = grids.filter(func(l): return lamps.has(l))
	var stones := []
	for n in main.find_children("*", "MeshInstance3D", true, false):
		var m = n.material_override
		if m is ShaderMaterial and m.shader != null and m.shader.resource_path.ends_with("old_stone.gdshader") and not stones.has(m): stones.append(m)
	var depths := stones.map(func(m): return m.get_shader_parameter("depth"))
	var kinds := func(cls: String) -> Array: return main.find_children("*", cls, true, false).filter(func(n): return n.is_visible_in_tree())
	var parts: Array = kinds.call("GPUParticles3D") + kinds.call("CPUParticles3D")
	var see: Array = main.find_children("*", "FogVolume", true, false).filter(func(n): return n.is_visible_in_tree())
	return [
		g.call("no bounced light (SDFGI)", {"gi": 0}),
		g.call("no ambient occlusion", {"ao": false}),
		g.call("no reflections (SSR)", {"reflections": false}),
		g.call("no haze (volumetric)", {"haze": false}),
		g.call("no glow", {"glow": false}),
		g.call("no shadows", {"shadows": false}),
		["no lamps", none, func() -> void:
			for l in lamps: l.visible = true, func() -> void:
			for l in lamps: l.visible = false],
		["shadows kept, not redrawn (no casters)", func() -> void:
			for l in shadowed: l.shadow_caster_mask = 0, func() -> void:
			for l in shadowed: l.shadow_caster_mask = 0xFFFFFFFF, Callable()],
		["no other views", none, func() -> void:
			for i in views.size(): views[i].render_target_update_mode = modes[i], func() -> void:
			for v in views: v.render_target_update_mode = SubViewport.UPDATE_DISABLED],
		["no films", func() -> void:
			for f in films: f.process_mode = Node.PROCESS_MODE_DISABLED, func() -> void:
			for i in films.size(): films[i].process_mode = film_modes[i], Callable()],
		["no wide lamps (reach over 30 m, no shadows): %d" % wide.size(), none, func() -> void:
			for l in wide: l.visible = true, func() -> void:
			for l in wide: l.visible = false],
		["no mid lamps (10 to 30 m, no shadows): %d" % middling.size(), none, func() -> void:
			for l in middling: l.visible = true, func() -> void:
			for l in middling: l.visible = false],
		["no small lamps (under 10 m, no shadows): %d" % small.size(), none, func() -> void:
			for l in small: l.visible = true, func() -> void:
			for l in small: l.visible = false],
		["fewer lamps: one a screen (%d gone)" % spare.size(), none, func() -> void:
			for l in spare: l.visible = true, func() -> void:
			for l in spare: l.visible = false],
		["fewer lamps: and the walls' grids (%d gone)" % (spare.size() + grids.size()), none, func() -> void:
			for l in spare + grids: l.visible = true, func() -> void:
			for l in spare + grids: l.visible = false],
		["fewer lamps, FXAA, no SSR", set_g.bind({"aa": 4, "reflections": false}), func() -> void:
			back.call()
			for l in spare + grids: l.visible = true, func() -> void:
			for l in spare + grids: l.visible = false],
		["old stone: no depth walk", func() -> void:
			for m in stones: m.set_shader_parameter("depth", 0.0), func() -> void:
			for i in stones.size(): m_depth(stones[i], depths[i]), Callable()],
		["no particles", none, func() -> void:
			for p in parts: p.visible = true, func() -> void:
			for p in parts: p.visible = false],
		["no fog volumes", none, func() -> void:
			for p in see: p.visible = true, func() -> void:
			for p in see: p.visible = false],
		["unshaded", func() -> void: vp.debug_draw = Viewport.DEBUG_DRAW_UNSHADED, func() -> void: vp.debug_draw = Viewport.DEBUG_DRAW_DISABLED, Callable()],
		g.call("no MSAA", {"aa": 0}),
		g.call("FXAA for MSAA 2x", {"aa": 4}),
		g.call("TAA for MSAA 2x", {"aa": 3}),
		g.call("FSR 2 at 67%", {"upscale": 2, "scale": 67}),
		g.call("FSR 1 at 77%, MSAA 2x", {"upscale": 1, "scale": 77}),
		g.call("FSR 1 at 67%, MSAA 2x", {"upscale": 1, "scale": 67}),
		g.call("FSR 1 at 50%, MSAA 2x", {"upscale": 1, "scale": 50}),
		g.call("PRESET Low", main.MuseumMenu.preset(0)),
		g.call("PRESET Medium", main.MuseumMenu.preset(1)),
		g.call("PRESET Ultra", main.MuseumMenu.preset(3)),
	] + _phone_ideas(vp, lamps)


# (a phone's: --x=auditonly_phone. Each material there is changed and changed back)
func _phone_ideas(vp: Viewport, lamps: Array) -> Array:
	if not main.on_phone: return []
	var mats := {}
	for n in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.material_override is StandardMaterial3D: mats[mi.material_override] = true
		elif mi.mesh != null:
			for i in mi.mesh.get_surface_count():
				if mi.get_active_material(i) is StandardMaterial3D: mats[mi.get_active_material(i)] = true
	var set_all := func(what: String, v) -> void:
		for m in mats: if (m as StandardMaterial3D).shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED: m.set(what, v)
	var was := {}
	for w in ["specular_mode", "normal_enabled", "shading_mode"]:
		was[w] = {}
		for m in mats: was[w][m] = m.get(w)
	var back := func(w: String) -> void:
		for m in mats: m.set(w, was[w][m])
	var far := func(d: float) -> Callable: return func() -> void:
		var cam: Vector3 = main.camera.global_position
		for l in lamps: if l.global_position.distance_to(cam) > d: l.visible = false
	var all_on := func() -> void: for l in lamps: l.visible = true
	var size := vp.scaling_3d_scale
	return [
		["phone: nothing 3D drawn", func() -> void: vp.disable_3d = true, func() -> void: vp.disable_3d = false, Callable()],
		["phone: 3D at 30 %", func() -> void: vp.scaling_3d_scale = 0.3, func() -> void: vp.scaling_3d_scale = size, Callable()],
		["phone: no fingers' pad", func() -> void: main.touch_pad._face.modulate.a = 0.0, func() -> void: main.touch_pad._face.modulate.a = 1.0, Callable()],
		["phone: no specular (%d materials)" % mats.size(), set_all.bind("specular_mode", BaseMaterial3D.SPECULAR_DISABLED), back.bind("specular_mode"), Callable()],
		["phone: no normal maps", set_all.bind("normal_enabled", false), back.bind("normal_enabled"), Callable()],
		["phone: lit at the corners (per vertex)", set_all.bind("shading_mode", BaseMaterial3D.SHADING_MODE_PER_VERTEX), back.bind("shading_mode"), Callable()],
		["phone: no decals", func() -> void: for d in main.find_children("*", "Decal", true, false): d.cull_mask = 0, func() -> void: for d in main.find_children("*", "Decal", true, false): d.cull_mask = main.room8.arcade.dressing.SHELL, Callable()],
		["phone: no dust (material overlays)", func() -> void:
			for n in main.find_children("*", "MeshInstance3D", true, false):
				if n.material_overlay != null:
					n.set_meta("dust", n.material_overlay)
					n.material_overlay = null, func() -> void:
			for n in main.find_children("*", "MeshInstance3D", true, false):
				if n.has_meta("dust"): n.material_overlay = n.get_meta("dust"), Callable()],
		["phone: lamps within 20 m alone", func() -> void: pass, all_on, far.call(20.0)],
		["phone: lamps within 12 m alone", func() -> void: pass, all_on, far.call(12.0)],
	]


func m_depth(m: ShaderMaterial, d) -> void:
	m.set_shader_parameter("depth", d if d != null else 0.0)


# What stands in the view: each of main's own children taken away in turn (its GPU time), the dearest listed.
func _by_node(tag: String, base: float, of: Node = null) -> void:
	var rows := []
	var list := []
	for n in (of if of != null else main).get_children():
		if n is Node3D and not n is Camera3D and n.visible and not n is Light3D: list.append(n)
	var plain := {}                    # (main's own loose meshes: as one)
	for n in list.duplicate():
		if n.get_script() == null and (of == null or list.size() > 110):
			plain[n] = true
			list.erase(n)
	for what in list + [null]:
		var put: Array = plain.keys() if what == null else [what]
		hold = func() -> void:
			for p in put: p.visible = false
		var r: Array = await _time(12, 30)
		hold = Callable()
		for p in put: p.visible = true
		rows.append([base - (r[1] + r[2]), ("loose meshes (%d)" % put.size()) if what == null else _say(what), what])
	rows.sort_custom(func(a, b): return a[0] > b[0])
	var t := PackedStringArray()
	for r in rows.slice(0, 10):
		if r[0] > 0.08: t.append("%s %.2f" % [r[1], r[0]])
	print("audit: %s by node%s: %s" % [tag, " in " + _say(of) if of != null else "", "; ".join(t)])
	if of == null and rows.size() > 0 and rows[0][2] != null and rows[0][0] > 0.5: await _by_node(tag, base, rows[0][2])


func _say(n: Node) -> String:   # (what a node is: its script, or its mesh's size and material)
	if n.get_script() != null: return n.get_script().resource_path.get_file()
	if n is MeshInstance3D and n.mesh != null:
		var m: Material = n.get_active_material(0) if n.mesh.get_surface_count() > 0 else null
		var mt: String = "" if m == null else (m.shader.resource_path.get_file() if m is ShaderMaterial and m.shader != null else m.get_class())
		return "%s %s at %s" % [mt, str(n.mesh.get_aabb().size.snapped(Vector3.ONE * 0.1)), str(n.global_position.snapped(Vector3.ONE * 0.1))]
	return "%s at %s" % [n.get_class(), str((n as Node3D).global_position.snapped(Vector3.ONE * 0.1)) if n is Node3D else ""]


func _run() -> void:
	while main.frame_count < 400 or main.lab.active(): await get_tree().process_frame
	print("audit: %s, window %s, %s" % [RenderingServer.get_video_adapter_name(), str(DisplayServer.window_get_size()), str(main.gfx)] + "; mode %d at %s, vsync %d, max fps %d" % [DisplayServer.window_get_mode(), str(DisplayServer.window_get_position()), DisplayServer.window_get_vsync_mode(), Engine.max_fps])
	for p in places:
		var place: Array = at[0] if p < 0 else main.warp_places()[p]
		main.warp_to(place)
		await _frames(240)   # (its games linked, its fades done, its shaders made)
		var worst := [-1.0, 0.0]
		var row := PackedStringArray()
		for k in (1 if p < 0 else TURNS):
			main.yaw = place[2] + TAU * k / TURNS
			main.pitch = 0.0
			var r: Array = await _time(24, 24)
			row.append("%d: %.1f+%.1f" % [k * 360 / TURNS, r[1], r[2]])
			if r[1] + r[2] > worst[0]: worst = [r[1] + r[2], main.yaw]
		var tag := "%d %s" % [p, place[0]]
		print("audit: == %s: turned (GPU main+other views, ms): %s" % [tag, "  ".join(row)])
		main.yaw = worst[1]
		var b: Array = await _time()
		print("audit: %s HEAVIEST frame %.2f, GPU main %.2f, other views %.2f, CPU drawing %.2f; %d draw calls, %.2f M primitives; lamps %d, with shadows %d; views %d" % [tag, b[0], b[1], b[2], b[3],
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, _lights().size(), _lights(true).size(),
			_views().filter(func(v): return v.render_target_update_mode != SubViewport.UPDATE_DISABLED).size()])
		_passes(tag)
		if main.tries.has("audittris"): tris()
		if main.tries.has("auditlamps"):   # (each lamp lit: whose, what, its reach, its strength, where)
			for l in _lights():
				print("audit: LAMP %s | %s range %.0f energy %.2f at %s" % [_say(l.get_parent()), l.get_class(), l.omni_range if l is OmniLight3D else l.spot_range if l is SpotLight3D else 0.0, l.light_energy, str(l.global_position.snapped(Vector3.ONE * 0.1))])
		for v in _views():
			var ms: float = RenderingServer.viewport_get_measured_render_time_gpu(v.get_viewport_rid())
			if v.render_target_update_mode != SubViewport.UPDATE_DISABLED and ms > 0.05: print("audit:    view %s %s %.2f ms" % [str(v.get_path()).replace("/root/Main/", ""), str(v.size), ms])
		if not main.tries.has("auditquick"):
			for ch in _changes():
				if not only.is_empty() and not Array(only).any(func(o): return ch[0].contains(o)): continue
				var b0: Array = await _time(24, 30)
				ch[1].call()
				hold = ch[3]
				var r: Array = await _time()
				hold = Callable()
				ch[2].call()
				print("audit:    %-40s GPU %6.2f -> %6.2f (%+.2f)   other views %.2f -> %.2f   frame %.2f -> %.2f   cpu %.2f -> %.2f" % [ch[0], b0[1], r[1], r[1] - b0[1], b0[2], r[2], b0[0], r[0], b0[3], r[3]])
		if main.tries.has("auditnodes"): await _by_node(tag, b[1] + b[2])
	print("audit: done")
	get_tree().quit()
