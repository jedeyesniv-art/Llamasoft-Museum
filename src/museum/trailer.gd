# trailer.gd - THE TRAILER'S CAMERA (a tool, never in a visit): each shot a path flown at 60 a second, every frame the
# museum draws kept as NV12 (<userdata>\takes\<shot>.nv12, the window's size; tools/museum/trailer.py makes the film of
# them). NV12 worked out on the graphics card: 4K at 60 is 2 GB a second as RGBA, 0.75 so.
#   --x=nointro,trailer,win3840x2160,aside,shot_NAME,shot_NAME... --quit-after=999999 --userdata=<dir>
#   stills: a picture at the start, middle and end of each shot instead (<shot>_0.png ..)      the way in: shot_lab, --auto-intro
# The games run by the clock, so the capture keeps up with it: prints how many frames came late.
extends Node

const FPS := 60.0
const Exhibit := preload("res://exhibit.gd")
const BAR := 240.0 / 138.67       # the music's bar (TxK's Ginswigger), seconds: a shot's `secs` = its bars
const NV12 := """#version 450
layout(local_size_x = 8, local_size_y = 8) in;
layout(set = 0, binding = 0) uniform sampler2D src;
layout(set = 0, binding = 1, std430) writeonly buffer Out { uint d[]; };
vec3 px(ivec2 p) { return texelFetch(src, p, 0).rgb; }
float luma(vec3 c) { return 16.0 + 219.0 * dot(c, vec3(0.2126, 0.7152, 0.0722)); }
uint b(float v) { return uint(clamp(v + 0.5, 0.0, 255.0)); }
void main() {   // (a block of 4 x 2 pixels: a word of luma a row, one of chroma)
	ivec2 size = textureSize(src, 0);
	ivec2 at = ivec2(gl_GlobalInvocationID.xy) * ivec2(4, 2);
	if (at.x >= size.x || at.y >= size.y) return;
	vec3 sum[2] = vec3[2](vec3(0.0), vec3(0.0));
	for (int y = 0; y < 2; y++) {
		uint w = 0u;
		for (int x = 0; x < 4; x++) {
			vec3 c = px(at + ivec2(x, y));
			sum[x / 2] += c * 0.25;
			w |= b(luma(c)) << (8 * x);
		}
		d[((at.y + y) * size.x + at.x) / 4] = w;
	}
	uint uv = 0u;
	for (int i = 0; i < 2; i++) {
		float y = dot(sum[i], vec3(0.2126, 0.7152, 0.0722));
		uv |= b(128.0 + 224.0 * (sum[i].b - y) / 1.8556) << (16 * i);
		uv |= b(128.0 + 224.0 * (sum[i].r - y) / 1.5748) << (16 * i + 8);
	}
	d[(size.x * size.y + at.y / 2 * size.x + at.x) / 4] = uv;
}
"""
var rd: RenderingDevice
var pipe: RID
var shader: RID
var sampler: RID
var out: RID
var size := Vector2i.ZERO
var main: Node
var shots := {}
var cur := {}             # the shot flown
var t := 0.0              # ... seconds into it (below 0: held at its start, things waking)
var held := false
var taking := false
var asked := 0
var got := 0
var late := 0
var bytes := 0
var file: FileAccess
var queue: Array = []
var lock := Mutex.new()
var go := Semaphore.new()
var writer: Thread
var done := false


func _init(main_: Node) -> void:
	main = main_
	process_priority = 1000


func _ready() -> void:
	AudioServer.set_bus_mute(0, true)   # (the owner's speakers)
	RenderingServer.frame_post_draw.connect(_after_draw)
	_run()


# A shot: secs, keys [eye, looked at] (a smooth line through them), wait (seconds held at its start), fov, call (once, at the start)
func _shots() -> void:
	var m := main
	var r2: Node = m.room2
	var r4: Node = m.room4
	var r5: Node = m.room5
	var r6: Node = m.room6
	var r7: Node = m.room7
	var r8: Node = m.room8
	var n: float = -m.HALL_L / 2.0
	var ve: float = n - m.VAULT_L
	var mid: Vector3 = r2.middle
	shots.hall = {secs = 3.0 * BAR, keys = [[Vector3(0, 1.7, 27), Vector3(0, 4, 0)], [Vector3(-3, 4.5, 17), Vector3(0, 3.5, -10)], [Vector3(0, 6.5, 3), Vector3(0, 5, -32)], [Vector3(0, 5.5, -12), Vector3(0, 6, -32)]]}
	shots.lawn = {secs = 5.0, keys = [[Vector3(-7, 1.0, 21), Vector3(0, 1, 8)], [Vector3(-3.5, 1.5, 17), Vector3(1, 1.5, 4)], [Vector3(1, 2.4, 14), Vector3(3, 2.5, -8)]]}
	shots.wall = {secs = 1.5 * BAR, keys = [[Vector3(7, 0.6, -14), Vector3(-1, 6, -32)], [Vector3(0, 1.4, -18), Vector3(0, 6, -32)], [Vector3(-5, 2.0, -20), Vector3(0, 6, -32)]]}
	shots.sheep = {secs = 1.5 * BAR, wait = 3.0, fov = 90.0, keys = [[Vector3(m.VAULT_X, 1.5, n + 3), Vector3(m.VAULT_X, 2.4, n - 10)], [Vector3(m.VAULT_X, 1.7, n - 12), Vector3(m.VAULT_X, 2.4, n - 24)], [Vector3(m.VAULT_X, 1.8, ve + 2), Vector3(m.VAULT_X - 2, 2.5, ve - 8)]]}
	shots.bend = {secs = 1.0 * BAR, wait = 3.0, keys = [[Vector3(m.VAULT_X + 1, 1.6, ve + 1), Vector3(m.VAULT_X + 1, 3, ve - 10)], [Vector3(m.VAULT_X - 1.5, 1.6, ve - 6), Vector3(m.VAULT_X - 5, 3.2, ve - 14)], [Vector3(m.VAULT_X - 7, 1.8, ve - 10.5), Vector3(mid.x, 3, mid.z)]]}
	shots.plaza = {secs = 1.5 * BAR, wait = 3.0, keys = [[mid + Vector3(15, 1.2, 9), mid + Vector3(0, 4, 0)], [mid + Vector3(8, 6.5, 15), mid + Vector3(-2, 4, -4)], [mid + Vector3(-2, 7, 14), mid + Vector3(-1, 4, -10)]]}
	var bx: float = r3x()
	shots.bed = {secs = 1.0 * BAR, wait = 3.0, fov = 62.0, keys = [[Vector3(bx, 1.75, m.room3.z0 + 0.9), Vector3(bx + 0.6, 1.2, m.room3.z0 + 5)], [Vector3(bx + 0.1, 1.45, m.room3.z0 + 1.9), Vector3(bx - 0.2, 1.05, m.room3.z0 + 5)]]}
	shots.stairs = {secs = 3.5 * BAR, wait = 4.0, fov = 80.0, floor = true, keys = [[Vector3(r4.sx0 + 1, 1.7, r4.ez), Vector3(r4.sx1 + 6, r4.TOP + 2.5, r4.ez)], [Vector3(lerpf(r4.sx0, r4.sx1, 0.62), r4.TOP * 0.62 + 1.8, r4.ez), Vector3(r4.sx1 + 14, r4.TOP + 5, r4.ez)], [Vector3(r4.sx1 + 0.5, r4.TOP + 1.8, r4.ez), Vector3(r4.sx1 + 25, r4.TOP + 6, r4.ez)], [Vector3(r4.sx1 + 7, r4.TOP + 2.6, r4.ez), Vector3(r4.sx1 + 30, r4.TOP + 9, r4.ez)]]}
	var j: Vector3 = r4.spot
	shots.zone = {secs = 2.5 * BAR, wait = 4.0, fov = 80.0, floor = true, keys = [[j + Vector3(-12, 1.0, 10), j + Vector3(2, 4, 0)], [j + Vector3(-13, 2.0, 0), j + Vector3(4, 6, 0)], [j + Vector3(-9, 4.0, -9), j + Vector3(4, 6, 0)], [j + Vector3(-3, 5.0, -10), j + Vector3(4, 5, 2)]]}
	shots.jag = {secs = 5.0, wait = 4.0, floor = true, keys = [[j + Vector3(-5, 0.7, 1.5), j + Vector3(5, 5, 0)], [j + Vector3(-1.0, 1.5, -0.3), j + Vector3(5, 3.5, 0)]]}
	var tk := []
	for i in 9:
		var x: float = lerpf(r5.tx0 + 0.5, r5.tx1 + 2.0, i / 8.0)
		tk.append([_tube(x), _tube(x + 5.0)])
	shots.tube = {secs = 2.5 * BAR, wait = 4.0, fov = 85.0, keys = tk}
	shots.hands = {secs = 5.0, wait = 4.0, keys = [[Vector3(r6.door_x + 1.0, 1.3, r6.ez + 1.5), Vector3(r6.cx + 2, 2.4, r6.ez)], [Vector3(r6.door_x + 4.2, 1.7, r6.ez - 0.6), Vector3(r6.cx + 3, 1.9, r6.ez)]]}
	shots.cat = {secs = 2.0 * BAR, wait = 5.0, fov = 85.0, keys = [[Vector3(r6.cx, 1.2, r6.c0 - 1), Vector3(r6.cx, 4.5, r6.c1)], [Vector3(r6.cx, 2.2, (r6.c0 + r6.c1) / 2), Vector3(r6.cx, 4.5, r6.c1 + 8)], [Vector3(r6.cx, 2.4, r6.c1 - 2), Vector3(r6.cx, 3, r6.c1 + 10)]]}
	shots.room = {secs = 5.0, wait = 5.0, keys = [[r6.room_world(Vector3(r6.cx - 2.8, 1.0, r6.c1 + 1.0)), r6.room_world(Vector3(r6.cx + 0.6, 1.5, r6.c1 + 9))], [r6.room_world(Vector3(r6.cx - 0.6, 1.8, r6.c1 + 2.6)), r6.room_world(Vector3(r6.cx + 0.3, 1.5, r6.c1 + 9))]]}
	shots.tower = {secs = 6.0, wait = 4.0, keys = [[Vector3(r7.hx0 - 7, 1.7, r7.zd), Vector3(r7.hx0 + 5, 2.5, r7.zd)], [Vector3(r7.hx0 + 3, 1.8, r7.zd), Vector3(r7.goat_at.x, 5, r7.goat_at.z)]]}
	var g: Vector3 = r7.goat_at
	var go_: Vector3 = r7.goat_out
	var gs := Vector3(-go_.z, 0, go_.x)
	shots.goat = {secs = 2.0 * BAR, wait = 27.0, fov = 82.0, keys = [[g + go_ * 5.3 + gs * 2.2 + Vector3(0, 1.3, 0), g + Vector3(0, 4.6, 0)], [g + go_ * 5.3 + gs * 0.6 + Vector3(0, 2.6, 0), g + Vector3(0, 4.7, 0)], [g + go_ * 5.3 - gs * 1.0 + Vector3(0, 3.8, 0), g + Vector3(0, 4.8, 0)]]}
	shots.corr = {secs = 5.0, wait = 4.0, keys = [[Vector3(r8.cx - 0.7, r8.lv + 1.5, r8.z0 - 1.0), Vector3(r8.cx + 0.3, r8.lv + 1.6, r8.z0 - 12)], [Vector3(r8.cx - 0.4, r8.lv + 1.6, r8.z0 - 5.5), Vector3(r8.cx + 1.4, r8.lv + 1.6, r8.z0 - 12)]]}
	shots.arcade = {secs = 1.5 * BAR, wait = 5.0, keys = [[Vector3(r8.px0 + 2.0, r8.lv + 1.7, r8.pz - 0.2), Vector3(r8.px0 + 9, r8.lv + 1.3, r8.pz - 1.5)], [Vector3(r8.px0 + 3.6, r8.lv + 1.5, r8.pz + 0.1), Vector3(r8.px0 + 9, r8.lv + 1.3, r8.pz - 2)], [Vector3(r8.px0 + 5.0, r8.lv + 1.5, r8.pz), Vector3(r8.px0 + 8, r8.lv + 1.3, r8.pz - 5)]]}
	var h: Vector3 = r8.play_at
	shots.moose = {secs = 1.5 * BAR, wait = 27.0, keys = [[h + Vector3(-1.2, 1.5, 1.5), h + Vector3(0, 1.8, -8)], [h + Vector3(0, 1.8, 0), h + Vector3(0, 1.8, -8)], [h + Vector3(0.6, 1.9, -0.8), h + Vector3(0, 1.8, -8)]]}
	shots.synth = {secs = 2.0 * BAR, wait = 16.0, keys = [[h + Vector3(-2, 1.6, 0.5), h + Vector3(0, 6, -100)], [h + Vector3(0, 2.6, -8), h + Vector3(0, 6, -100)], [h + Vector3(1, 4.0, -20), h + Vector3(0, 6, -100)]]}


func r3x() -> float: return main.room3.door_x


func _tube(x: float) -> Vector3:
	var r5: Node = main.room5
	return Vector3(x, 1.75, r5.ez + (r5.snake(x) if x > r5.tx0 and x < r5.tx1 else 0.0))


func _at(keys: Array, k: float, i: int) -> Vector3:
	var n := keys.size() - 1
	var f := clampf(k, 0.0, 1.0) * n
	var a := mini(int(f), n - 1)
	var p1: Vector3 = keys[a][i]
	var p2: Vector3 = keys[a + 1][i]
	var p0: Vector3 = keys[a - 1][i] if a > 0 else p1 * 2.0 - p2
	var p3: Vector3 = keys[a + 2][i] if a + 2 <= n else p2 * 2.0 - p1
	return p1.cubic_interpolate(p2, p0, p3, f - a)


func _process(_d: float) -> void:
	if done: return
	for c in main.find_children("*", "CanvasLayer", true, false) if main.frame_count % 30 == 0 else []:
		if cur.get("name", "") != "lab" and (c as CanvasLayer).layer >= 0: c.visible = false
	Exhibit.master = 0.0
	if cur.is_empty() or cur.name == "lab": return
	if t >= 0.0 and taking and _d > 0.022: late += 1
	var k: float = clampf(t / cur.secs, 0.0, 1.0)
	var eye := _at(cur.keys, k, 0)
	var to := _at(cur.keys, k, 1)
	var d := to - eye
	main.player_pos = Vector3(eye.x, 0, eye.z)
	if cur.get("floor", false): main.player_pos.y = main.room4.floor_y(Vector3(eye.x, main.room4.TOP, eye.z))
	elif cur.name in ["corr", "arcade", "moose", "synth"]: main.player_pos.y = main.room8.lv
	main.yaw = atan2(-d.x, -d.z)
	main.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	if cur.get("floor", false): eye.y += 0.0 if cur.name == "stairs" else main.room4.TOP - cur.y0
	main.camera.global_position = eye
	main.camera.rotation = Vector3(main.pitch, main.yaw, 0)
	main.camera.fov = cur.get("fov", 72.0)
	if main.room8 != null: main.room8.after_camera(0.0)
	if held or taking: t += 1.0 / FPS


func _gpu() -> void:
	rd = RenderingServer.get_rendering_device()
	size = Vector2i(get_viewport().get_texture().get_size())
	var src := RDShaderSource.new()
	src.language = RenderingDevice.SHADER_LANGUAGE_GLSL
	src.source_compute = NV12
	var sp := rd.shader_compile_spirv_from_source(src)
	if sp.compile_error_compute != "": print("trailer: ERROR " + sp.compile_error_compute)
	shader = rd.shader_create_from_spirv(sp)
	pipe = rd.compute_pipeline_create(shader)
	sampler = rd.sampler_create(RDSamplerState.new())
	out = rd.storage_buffer_create(size.x * size.y * 3 / 2)
	print("trailer: the picture %s" % str(size))


func _after_draw() -> void:
	if not taking: return
	var tex := RDUniform.new()
	tex.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
	tex.binding = 0
	tex.add_id(sampler)
	tex.add_id(RenderingServer.texture_get_rd_texture(get_viewport().get_texture().get_rid()))
	var buf := RDUniform.new()
	buf.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
	buf.binding = 1
	buf.add_id(out)
	var us := rd.uniform_set_create([tex, buf], shader, 0)
	var cl := rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(cl, pipe)
	rd.compute_list_bind_uniform_set(cl, us, 0)
	rd.compute_list_dispatch(cl, ceili(size.x / 32.0), ceili(size.y / 16.0), 1)
	rd.compute_list_end()
	if rd.buffer_get_data_async(out, _got) == OK: asked += 1
	rd.free_rid(us)


func _got(data: PackedByteArray) -> void:
	bytes = data.size()
	lock.lock()
	queue.append(data)
	lock.unlock()
	go.post()


func _write() -> void:
	while true:
		go.wait()
		lock.lock()
		var d = queue.pop_front()
		lock.unlock()
		if d == null: return
		file.store_buffer(d)
		got += 1


func _secs(s: float) -> void:
	var e := Time.get_ticks_msec() + int(s * 1000)
	while Time.get_ticks_msec() < e: await get_tree().process_frame


func _still(f: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(f)


func _run() -> void:
	while main.frame_count < 30: await get_tree().process_frame
	Engine.max_fps = int(FPS)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var dir: String = main.userdata.path_join("takes")
	DirAccess.make_dir_recursive_absolute(dir)
	_shots()
	_gpu()
	for x in main.tries:
		if not (x as String).begins_with("shot_"): continue
		var name := (x as String).substr(5)
		if name == "lab": shots.lab = {secs = 14.0}
		var s: Dictionary = shots[name]
		s.name = name
		s.y0 = 0.0
		t = 0.0
		held = false
		if name != "lab":
			main.warp_to([name, Vector3(s.keys[0][0].x, main.room8.lv if name in ["corr", "arcade", "moose", "synth"] else (main.room4.TOP if name in ["zone", "jag"] else 0.0), s.keys[0][0].z), 0.0, 0.0])
			cur = s
			await _secs(minf(s.get("wait", 2.0), 1.8) if main.tries.has("stills") else s.get("wait", 2.0))
		else: cur = s
		if main.tries.has("stills"):
			for i in 3:
				t = s.secs * i / 2.0
				await _secs(0.45)
				await _still(dir.path_join("%s_%d.png" % [name, i]))
			print("trailer: %s stills, %s" % [name, main.Zone.keys()[main.zone]])
			continue
		file = FileAccess.open(dir.path_join(name + ".nv12"), FileAccess.WRITE)
		asked = 0
		got = 0
		late = 0
		writer = Thread.new()
		writer.start(_write)
		taking = true
		var t0 := Time.get_ticks_msec()
		var want := int(s.secs * FPS) + 4   # (a few over: the cut rounds to frames)
		while asked < want: await get_tree().process_frame
		taking = false
		var took := (Time.get_ticks_msec() - t0) / 1000.0
		await _secs(0.5)   # (the last pictures back from the card)
		while not queue.is_empty(): await get_tree().process_frame
		go.post()
		writer.wait_to_finish()
		file.close()
		print("trailer: %s %d frames asked, %d kept of %d bytes, %.2f s (%.2f wanted), %d late" % [name, asked, got, bytes, took, s.secs, late])
	print("trailer: done")
	get_tree().quit()
