# neon_half.gd - THE VOID'S NEON AT HALF RESOLUTION (owner 2026-12-22, after the audit: at 4K the void's GPU time was
# Neon's see-through sheets, 4.7 of 6.5 ms - each covers the view again, at every pixel and every MSAA sample). Neon is
# soft light: it is drawn by a second camera, the visitor's own view at half the size, and laid over the visitor's
# picture as one sheet of light (neon_half.gdshader) - before the glow and the tone curve, which take it as they did.
#   WHAT STANDS BEFORE IT: the second view has no depth of the museum's, so it draws the solid things out here too, as
#   black shapes (no light worked out: nearly free) - copies sharing their meshes, each a child of the thing itself, so
#   it moves and hides with it. Played (Neon over the walls: neon_cloud.gd set_over_walls) they are left out.
#   LAYERS: Neon and the copies are on layers over the twentieth, which no other camera draws ("all" is 0xFFFFF).
# --x=neonfull: as before, in the visitor's own picture. --x=neonhalf: the test at the end.
extends Node

const CLOUD := 1 << 24                # Neon's own frames
const SOLID := 1 << 25                # the black shapes
const SHEET := 1 << 26                # the sheet over the visitor's picture
const PART := 0.5                     # the view's size, of the visitor's 3D picture

var main: Node
var cloud: Node3D
var out_here := 0                     # the layer all out here is on (room6.gd CAT_LAYER)
var on := true
var vp: SubViewport
var cam: Camera3D
var sheet: MeshInstance3D
var copies: Array[GeometryInstance3D] = []
var _new: Array = []                  # nodes come since: looked at a frame later (their layers set by then)
var _seen := {}                       # shader -> is it solid
var _blacks := {}
var _scanned := false
var _n := 0


func _init(main_: Node, cloud_: Node3D, layer: int) -> void:
	main = main_
	cloud = cloud_
	out_here = layer
	process_priority = 1 << 20        # (after main.gd has put the visitor's camera: no frame behind the solid things)


func _ready() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(960, 540)
	vp.use_hdr_2d = true              # (light over 1 kept, and no colour curve: the visitor's picture does that once)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp.positional_shadow_atlas_size = 0
	vp.msaa_3d = Viewport.MSAA_DISABLED if main.on_phone else Viewport.MSAA_2X   # (the black shapes' edges against a bright beam: stepped without)
	add_child(vp)
	cam = Camera3D.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	cam.environment = env
	vp.add_child(cam)
	sheet = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	sheet.mesh = q
	var m := ShaderMaterial.new()
	m.shader = load("res://neon_half.gdshader")
	m.set_shader_parameter("view", vp.get_texture())
	sheet.material_override = m
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	sheet.custom_aabb = AABB(Vector3(-500, -500, -500), Vector3(1000, 1000, 1000))   # (as Neon's frames: the same place among the see-through things)
	sheet.layers = SHEET
	sheet.visible = false
	cloud.add_child(sheet)
	get_tree().node_added.connect(func(n: Node) -> void:
		if _scanned and (n is MeshInstance3D or n is MultiMeshInstance3D): _new.append(weakref(n)))


# Neon in the visitor's picture (false) or by the half view.
func set_on(yes: bool) -> void:
	on = yes


func _process(_delta: float) -> void:
	_n += 1
	if _n == 6: _scan()               # (with the museum's own loading, not at the void's door)
	var eye: Camera3D = main.camera
	var sees: bool = (eye.cull_mask & out_here) != 0 and cloud.is_visible_in_tree()
	# IN THE VOID ALONE (owner 2026-12-22: "Neon showed through the walls of the VLM2 room ... and continued in the
	# Goatup drum"): only the void's own things have black shapes. A camera drawing any other part too (the tunnel's
	# last metres, the drum) takes Neon in its own picture, as before: every wall hides it by its depth.
	var half: bool = on and sees and (eye.cull_mask & 0xFFFFF) == out_here
	eye.cull_mask = (eye.cull_mask & 0xFFFFF) | ((SHEET if half else CLOUD) if sees else 0)
	sheet.visible = half
	# (drawn once as the museum starts: its buffers and programs made then - room8.gd THE WARMING FRAMES)
	if not half:
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE if _n == 12 else SubViewport.UPDATE_DISABLED
		return
	if not _new.is_empty():
		for w in _new:
			var n = (w as WeakRef).get_ref()
			if n != null: _copy(n)
		_new.clear()
	if _n % 60 == 0: _keep()
	var view: Viewport = main.get_viewport()
	var want := Vector2i((view.get_visible_rect().size * view.scaling_3d_scale * PART).ceil()).max(Vector2i(64, 64))
	if vp.size != want: vp.size = want
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	cam.cull_mask = CLOUD | (0 if cloud.over_walls else SOLID)
	cam.global_transform = eye.global_transform
	cam.fov = eye.fov
	cam.near = eye.near
	cam.far = eye.far
	if main.vr != null: main.vr.window(vp, cam, sheet.material_override, PART)


func _scan() -> void:
	_scanned = true
	for kind in ["MeshInstance3D", "MultiMeshInstance3D"]:
		for n in main.find_children("*", kind, true, false): _copy(n)


# (a room that puts its own layers on everything under it reaches the copies too: put back, the lost ones let go)
func _keep() -> void:
	for i in range(copies.size() - 1, -1, -1):
		if not is_instance_valid(copies[i]): copies.remove_at(i)
		elif copies[i].layers != SOLID: copies[i].layers = SOLID


# A solid thing's black shape (nothing for see-through ones, and what is not out here).
func _copy(n: GeometryInstance3D) -> void:
	if (n.layers & out_here) == 0 or n.has_meta("neon_solid") or n == sheet or cloud.is_ancestor_of(n): return
	if n.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: return
	var mesh: Mesh = n.mesh if n is MeshInstance3D else n.multimesh.mesh if n.multimesh != null else null
	if mesh == null or mesh.get_surface_count() == 0: return
	if n is MeshInstance3D and n.skin != null: return
	var blacks: Array = []
	var any := false
	for i in mesh.get_surface_count():
		var m: Material = n.material_override
		if m == null and n is MeshInstance3D: m = n.get_surface_override_material(i)
		if m == null: m = mesh.surface_get_material(i)
		var b := _black(m)
		blacks.append(b)
		if b != null: any = true
	if not any: return
	var c: GeometryInstance3D
	if n is MeshInstance3D:
		c = MeshInstance3D.new()
		c.mesh = mesh
		for i in blacks.size(): c.set_surface_override_material(i, blacks[i] if blacks[i] != null else _nothing())
	else:
		if blacks.has(null): return
		c = MultiMeshInstance3D.new()
		c.multimesh = n.multimesh
		c.material_override = blacks[0]
	c.set_meta("neon_solid", true)
	c.layers = SOLID
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	c.custom_aabb = n.custom_aabb
	n.add_child(c, false, Node.INTERNAL_MODE_BACK)
	copies.append(c)


# The black for a material: null if light goes through it. Cut-outs (leaves, grilles) keep their holes.
func _black(m: Material) -> Material:
	var cull := BaseMaterial3D.CULL_BACK
	var cut: Texture2D = null
	if m is BaseMaterial3D:
		if m.no_depth_test or m.blend_mode != BaseMaterial3D.BLEND_MODE_MIX: return null
		cull = m.cull_mode
		if m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR or m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_HASH: cut = m.albedo_texture
		elif m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED: return null
	elif m is ShaderMaterial and m.shader != null:
		if not _seen.has(m.shader):
			var code: String = m.shader.code
			_seen[m.shader] = [not ("ALPHA" in code or "blend_add" in code or "blend_mul" in code or "depth_draw_never" in code or "depth_test_disabled" in code), "cull_disabled" in code]
		if not _seen[m.shader][0]: return null
		if _seen[m.shader][1]: cull = BaseMaterial3D.CULL_DISABLED
	var key := [cull, cut]
	if _blacks.has(key): return _blacks[key]
	var b := StandardMaterial3D.new()
	b.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	b.albedo_color = Color(0, 0, 0)
	b.disable_fog = true
	b.cull_mode = cull
	if cut != null:
		b.albedo_texture = cut
		b.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_blacks[key] = b
	return b


# (a see-through surface of a mesh that is solid elsewhere: not drawn)
func _nothing() -> Material:
	if not _blacks.has("nothing"):
		var s := ShaderMaterial.new()
		s.shader = Shader.new()
		s.shader.code = "shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, shadows_disabled;\nvoid vertex() { VERTEX = vec3(0.0); }\nvoid fragment() { ALBEDO = vec3(0.0); }\n"
		_blacks["nothing"] = s
	return _blacks["nothing"]


func state_text() -> String:
	return "Neon %s, %d solid shapes" % ["at %d x %d" % [vp.size.x, vp.size.y] if on else "at full size", copies.size()]
