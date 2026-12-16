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

var size := Vector2(8.0, 6.0)       # the picture at the plane, metres (4:3)
var seat := 9.0                     # the seat's distance
var depth_gain := 1.0               # 0: flat; 1: the feedback's zoom is distance
var age_step := 0.06                # metres further from the seat for each frame of age (the effects that do
                                    # not zoom - most of them - would have no depth at all)
var clip_window := true
var view_only := true
var black_hides := 0.0
var brightness := 1.6

var tex: Texture2DArray
var cw := 0
var ch := 0
var head := -1                      # the newest slice's layer
var maps: Array[Transform2D] = []   # by layer: where its marks are in the picture now
var shades := PackedInt32Array()    # ... how much dimmer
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
	alive.resize(SLICES)
	xf.resize(SLICES * 8)
	mat.shader = preload("res://vlm_stack.gdshader")
	# the quads: oldest first (the newest is drawn last, over the rest - as the VLM draws)
	var pos := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	for q in SLICES:
		for c in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			pos.append(Vector3(c.x, c.y, 0))
			uv.append(c)
			uv2.append(Vector2(q, 0))
		for k in [0, 1, 2, 0, 2, 3]: idx.append(q * 4 + k)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.custom_aabb = AABB(Vector3(-200, -200, -400), Vector3(400, 400, 800))   # (the shader places them)
	mesh_instance.mesh = mesh
	mesh_instance.material_override = mat
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh_instance)
	_clear()
	_push()


func _clear() -> void:
	for i in SLICES:
		alive[i] = 0
		maps[i] = Transform2D.IDENTITY
		shades[i] = 0


# A new canvas size: the sheets' pictures made anew.
func _canvas(w: int, h: int) -> void:
	cw = w
	ch = h
	var blank := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var images: Array[Image] = []
	for i in SLICES: images.append(blank)
	tex = Texture2DArray.new()
	tex.create_from_images(images)
	mat.set_shader_parameter("slices", tex)
	_clear()


# What came with a picture: one or more slices (vlm_depth.h).
func feed(state: PackedByteArray) -> void:
	var at := 0
	while at + 64 <= state.size() and state.decode_u32(at) == 0x444D4C56:   # "VLMD"
		var w := state.decode_u16(at + 8)
		var h := state.decode_u16(at + 10)
		var bytes := w * h * 4
		if at + 64 + bytes > state.size(): break
		if w != cw or h != ch: _canvas(w, h)
		var flags := state.decode_u8(at + 17)
		var shade := state.decode_s16(at + 18)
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
				if shades[i] <= -255: alive[i] = 0
		head = (head + 1) % SLICES
		alive[head] = 1
		maps[head] = Transform2D.IDENTITY
		shades[head] = 0
		var img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, state.slice(at + 64, at + 64 + bytes))
		tex.update_layer(img, head)
		var skale := state.decode_u8(at + 16)
		last = {
			"frame": state.decode_u32(at + 4), "flags": flags, "shade": shade, "skale": skale,
			"scale": sqrt(absf(l.determinant())), "turn": rad_to_deg(l.get_rotation()),
			"bank": state.decode_u8(at + 52), "effect": state.decode_u8(at + 53), "marks": state.decode_u32(at + 56),
		}
		var k := float(1 << skale)
		mat.set_shader_parameter("canvas", Vector2(w, h))
		mat.set_shader_parameter("origin", Vector2(state.decode_s16(at + 12), state.decode_s16(at + 14)))
		mat.set_shader_parameter("view", Vector4(24.0 / k, (70.0 if skale > 0 else 69.0) / k, 326.0 / k, 240.0 / k))
		mat.set_shader_parameter("window", Vector4(state.decode_s16(at + 44), state.decode_s16(at + 46),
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
	mat.set_shader_parameter("xf", xf)
	mat.set_shader_parameter("size", size)
	mat.set_shader_parameter("seat", seat)
	mat.set_shader_parameter("depth_gain", depth_gain)
	mat.set_shader_parameter("age_step", age_step)
	mat.set_shader_parameter("clip_window", clip_window)
	mat.set_shader_parameter("view_only", view_only)
	mat.set_shader_parameter("black_hides", black_hides)
	mat.set_shader_parameter("brightness", brightness)


# The stand's knobs: the settings again without a new slice.
func refresh() -> void:
	_push()
