# THE VLM IN DEPTH (2026-12-16, a spike): the Virtual Light Machine's picture taken apart in time. A VLM frame is the
# last picture put through the feedback (zoomed, turned, moved, dimmed) with this frame's live marks drawn over it.
# vlm.exe --exhibit-depth sends each frame's marks alone and the feedback's map (src/lightsynth/vlm_depth.h); here
# the last SLICES frames' marks are kept, each with all the maps run since it was drawn, and drawn as sheets in the
# room: how much a sheet has been zoomed is how far it stands from the seat (zoomed in: nearer; out: further), its
# turn a twist along the stack. From the seat (on the plane's axis, `seat` metres in front) the sheets line up into
# the flat VLM's own picture; from anywhere else the feedback is a thing with depth.
#
#   var stack := VlmStack.new();  add_child(stack)     # the plane at the node's place, facing its +z (the seat)
#   exhibit.keep_states = true;  each frame:  for s in exhibit.states: stack.feed(s);  exhibit.states.clear()
extends Node3D

const SLICES := 96                  # (the shader's N)
# A slice zoomed in this much is gone (2026-12-17, the Tempest Zone's crash): its pixels are a fifth of the picture
# wide by then, and past it the map's numbers run out of float precision. The effects that zoom in every frame (3-8
# Psychedelic Vortex: x1.0-1.66 a frame) had their oldest slices zoomed ~1e12 times; bent over the dome by their
# canvas grid, each triangle wrapped round it thousands of times - single-digit frames, a PC hard-locked in a test.
# The dome's grid is now laid in the view instead (vlm_stack.gdshader "THE DOME'S GRID IS IN THE VIEW").
const ZOOM_GONE := 64.0

var size := Vector2(8.0, 6.0)       # the picture at the plane, metres (4:3)
var seat := 9.0                     # the seat's distance
var depth_gain := 1.0               # 0: flat; 1: the feedback's zoom is distance
var age_step := 0.06                # metres further from the seat for each frame of age (the effects that do
                                    # not zoom - most of them - would have no depth at all)
var clip_window := true
var view_only := true
var black_hides := 0.0
var brightness := 1.6
var level := 1.0                    # times brightness: a fade (room4.gd: down to nothing while a game is played)
# THE DOME (owner 2026-12-16, the Tempest Zone: "the sky a dome ... textured with VLM1 in 3d mode reaching as far to
# the edges on the floor as possible all around"): set before add_child. The picture over a dome round the node
# (its floor): the picture's middle at the top, its edges at the horizon all round; each slice a shell, its depth
# (zoom and age, as on the plane) from near to far. EVENED OUT ("some are more 3d than others"): the slices' spread
# of depth is measured each frame and stretched or squashed to fill near .. far, eased so an effect's change glides.
var dome := false
var dome_near := 40.0               # metres: the nearest shell
var dome_far := 180.0               # ... the furthest
var dome_height := 0.65             # the dome's height for its width (1: a half sphere)
var dome_lo := 0.0                  # the eased spread (log of the depth) - dome_spread()
var dome_hi := 1.0
# THE MIRROR (owner 2026-12-16: the floor's reflection "pinched ... a smear from the centre out" - the floor shader's
# own guess at it): the dome drawn again, upside down below the floor, only where the floor is seen (its stencil:
# plain.gdshader), fainter, the more the lower the angle - a true mirror, sharp. Set with dome before add_child.
var mirror := false
var mirror_instance: MeshInstance3D
var smooth := false                 # the slices sampled smoothly (VLM-2's HD marks; the VLM's: its pixels, sharp) - set before add_child
var mirror_mat: ShaderMaterial
const DOME_GRID := Vector2i(24, 18) # a slice's sheet in cells (bent by the shader)

var tex: Texture2DArray
var cw := 0
var ch := 0
var head := -1                      # the newest slice's layer
var maps: Array[Transform2D] = []   # by layer: where its marks are in the picture now
var shades := PackedInt32Array()    # ... how much dimmer
var gains := PackedFloat32Array()   # ... times this (VLM-2's feedback fades by a factor - vlm2_depth.h; the VLM's: 1)
var xg := PackedFloat32Array()      # (the gains by quad, to the shader)
var alive := PackedByteArray()
var xf := PackedFloat32Array()
var mat := ShaderMaterial.new()
var mesh_instance := MeshInstance3D.new()
var fed := 0                        # slices taken
var last := {}                      # the last slice's header (the stand shows it)
var light := Color(0, 0, 0)         # the newest marks' mean colour (a lamp for the room)


func _ready() -> void:
	maps.resize(SLICES)
	shades.resize(SLICES)
	gains.resize(SLICES)
	xg.resize(SLICES)
	alive.resize(SLICES)
	xf.resize(SLICES * 8)
	mat.shader = preload("res://vlm_stack.gdshader")
	if smooth:
		var sm := Shader.new()
		sm.code = (mat.shader as Shader).code.replace("filter_nearest", "filter_linear")
		mat.shader = sm
	# the quads: oldest first (the newest is drawn last, over the rest - as the VLM draws)
	var pos := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	var g := DOME_GRID if dome else Vector2i(1, 1)
	var per := (g.x + 1) * (g.y + 1)
	for q in SLICES:
		for y in g.y + 1:
			for x in g.x + 1:
				var c := Vector2(float(x) / g.x, float(y) / g.y)
				pos.append(Vector3(c.x, c.y, 0))
				uv.append(c)
				uv2.append(Vector2(q, 0))
		for y in g.y:
			for x in g.x:
				var a := q * per + y * (g.x + 1) + x
				for k in [a, a + 1, a + g.x + 2, a, a + g.x + 2, a + g.x + 1]: idx.append(k)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.custom_aabb = AABB(Vector3(-200, -200, -400), Vector3(400, 400, 800))   # (the shader places them)
	if dome: mesh.custom_aabb = AABB(Vector3(-dome_far, -dome_far, -dome_far) * 1.1, Vector3(dome_far, dome_far, dome_far) * 2.2)   # (the mirror's below)
	mesh_instance.mesh = mesh
	mesh_instance.material_override = mat
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh_instance)
	if dome and mirror:
		var sh := Shader.new()
		var code := (mat.shader as Shader).code
		code = code.replace("render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;",
				"render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, blend_mix;\nstencil_mode read, compare_equal, 1;\n#define MIRROR")
		sh.code = code
		mirror_mat = ShaderMaterial.new()
		mirror_mat.shader = sh
		mirror_instance = MeshInstance3D.new()
		mirror_instance.mesh = mesh
		mirror_instance.material_override = mirror_mat
		mirror_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mirror_instance)
	_clear()
	_push()


func _clear() -> void:
	for i in SLICES:
		alive[i] = 0
		maps[i] = Transform2D.IDENTITY
		shades[i] = 0
		gains[i] = 1.0


# A setting to the shader (and to the mirror's).
func _param(name: StringName, value: Variant) -> void:
	mat.set_shader_parameter(name, value)
	if mirror_mat != null: mirror_mat.set_shader_parameter(name, value)


# A new canvas size: the sheets' pictures made anew.
func _canvas(w: int, h: int) -> void:
	cw = w
	ch = h
	var blank := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var images: Array[Image] = []
	for i in SLICES: images.append(blank)
	tex = Texture2DArray.new()
	tex.create_from_images(images)
	_param("slices", tex)
	_clear()


# What came with a picture: one or more slices (vlm_depth.h).
func feed(state: PackedByteArray) -> void:
	var at := 0
	while at + 64 <= state.size() and state.decode_u32(at) == 0x444D4C56:   # "VLMD"
		var w := state.decode_u16(at + 8)
		var h := state.decode_u16(at + 10)
		var bytes := w * h * 4
		if at + 64 + bytes > state.size(): break
		var flags := state.decode_u8(at + 17)
		var shade := state.decode_s16(at + 18)
		# VLM-2's (vlm2_depth.h: byte 54 = 1): its feedback's fade, a factor (0 from the VLM: none)
		var gain := state.decode_float(at + 60) if state.decode_u8(at + 54) == 1 else 1.0
		var l := Transform2D(
				Vector2(state.decode_float(at + 20), state.decode_float(at + 28)),
				Vector2(state.decode_float(at + 24), state.decode_float(at + 32)),
				Vector2(state.decode_float(at + 36), state.decode_float(at + 40)))
		if flags & 2:      # the feedback cleared the picture: nothing older is left
			for i in SLICES: alive[i] = 0
		elif flags & 1:    # every older sheet goes through this frame's feedback
			for i in SLICES:
				if alive[i] == 0: continue
				maps[i] = l * maps[i]
				shades[i] += shade
				gains[i] *= gain
				if shades[i] <= -255 or gains[i] < 0.006 or absf(maps[i].determinant()) > ZOOM_GONE * ZOOM_GONE: alive[i] = 0
		if flags & 8:      # (VLM-2's fields between its frames: a part of the move, no slice - vlm2_depth.h)
			at += 64
			continue
		if w != cw or h != ch: _canvas(w, h)
		head = (head + 1) % SLICES
		alive[head] = 1
		maps[head] = Transform2D.IDENTITY
		shades[head] = 0
		gains[head] = 1.0
		var img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, state.slice(at + 64, at + 64 + bytes))
		tex.update_layer(img, head)
		var skale := state.decode_u8(at + 16)
		last = {
			"frame": state.decode_u32(at + 4), "flags": flags, "shade": shade, "skale": skale,
			"scale": sqrt(absf(l.determinant())), "turn": rad_to_deg(l.get_rotation()),
			"bank": state.decode_u8(at + 52), "effect": state.decode_u8(at + 53), "marks": state.decode_u32(at + 56),
		}
		var k := float(1 << skale)
		_param("canvas", Vector2(w, h))
		_param("origin", Vector2(state.decode_s16(at + 12), state.decode_s16(at + 14)))
		if state.decode_u8(at + 54) == 1: _param("view", Vector4(0, 0, w, h))   # (VLM-2: the canvas is its view)
		else: _param("view", Vector4(24.0 / k, (70.0 if skale > 0 else 69.0) / k, 326.0 / k, 240.0 / k))
		_param("window", Vector4(state.decode_s16(at + 44), state.decode_s16(at + 46),
				state.decode_s16(at + 48), state.decode_s16(at + 50)))
		_light(state, at + 64, w, h)
		fed += 1
		at += 64 + bytes
	_push()


# The newest marks' colour, roughly (a few hundred of the canvas's pixels): a lamp for the room.
func _light(state: PackedByteArray, at: int, w: int, h: int) -> void:
	var sum := Vector3.ZERO
	for y in range(8, h, 16):
		for x in range(8, w, 16):
			var o := at + (y * w + x) * 4
			var a := state[o + 3] / 255.0
			sum += Vector3(state[o], state[o + 1], state[o + 2]) * (a / 255.0)
	var n := float((w / 16) * (h / 16))
	light = light.lerp(Color(sum.x / n, sum.y / n, sum.z / n), 0.25)


# The sheets' numbers to the shader: quad q shows the slice of age SLICES - 1 - q.
func _push() -> void:
	for q in SLICES:
		var age := SLICES - 1 - q
		var layer := posmod(head - age, SLICES) if head >= 0 else 0
		var o := q * 8
		xg[q] = gains[layer]
		if head < 0 or alive[layer] == 0:
			xf[o + 7] = -1.0
			continue
		var m := maps[layer]
		xf[o] = m.x.x
		xf[o + 1] = m.y.x
		xf[o + 2] = m.x.y
		xf[o + 3] = m.y.y
		xf[o + 4] = m.origin.x
		xf[o + 5] = m.origin.y
		xf[o + 6] = shades[layer]
		xf[o + 7] = layer
	if dome: _dome_spread()
	_param("xf", xf)
	_param("xg", xg)
	_param("dome", dome)
	_param("dome_near", dome_near)
	_param("dome_far", dome_far)
	_param("dome_height", dome_height)
	_param("dome_lo", dome_lo)
	_param("dome_hi", dome_hi)
	_param("size", size)
	_param("seat", seat)
	_param("depth_gain", depth_gain)
	_param("age_step", age_step)
	_param("clip_window", clip_window)
	_param("view_only", view_only)
	_param("black_hides", black_hides)
	_param("brightness", brightness * level)


# The dome's evening out: the live slices' depths (the shader's zr, as a log) - their 10th and 90th percentiles,
# eased - become the shader's near and far: an effect with little depth is stretched to fill it, one with much
# squashed into it.
func _dome_spread() -> void:
	var ds := PackedFloat32Array()
	for q in SLICES:
		var o := q * 8
		if xf[o + 7] < 0.0: continue
		var s := sqrt(absf(xf[o] * xf[o + 3] - xf[o + 1] * xf[o + 2]))
		var age := float(SLICES - 1 - q)
		ds.append(log(pow(maxf(s, 0.0005), -depth_gain) + age_step * age / seat))
	if ds.size() < 4: return
	ds.sort()
	var lo := ds[int(ds.size() * 0.1)]
	var hi := ds[int(ds.size() * 0.9)]
	if hi - lo < 0.02:   # (only a spread of nothing is held: the stretch keeps the slices' order, so a flat effect fills it all)
		var mid := (lo + hi) * 0.5
		lo = mid - 0.01
		hi = mid + 0.01
	dome_lo = lerpf(dome_lo, lo, 0.06)
	dome_hi = lerpf(dome_hi, hi, 0.06)


# The stand's knobs: the settings again without a new slice.
func refresh() -> void:
	_push()
