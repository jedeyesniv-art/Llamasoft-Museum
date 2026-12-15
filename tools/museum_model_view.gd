extends SceneTree
# Pictures of a museum model, to see which way it faces before it is placed:
#   Godot_..._console.exe --path src/museum --script ../../tools/museum_model_view.gd -- MODEL.glb OUT_PREFIX
# -> OUT_PREFIX_top.png (from above: +x right, +z down), _front.png (from +z), _back.png (from -z), then it quits.
var shots := [["top", Vector3(0, 0.9, 0.001)], ["front", Vector3(0, 0.35, 0.7)], ["back", Vector3(0, 0.35, -0.7)]]
var cam: Camera3D
var frame := 0
var args: PackedStringArray

func _initialize() -> void:
	args = OS.get_cmdline_user_args()
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if args.size() < 2 or doc.append_from_file(args[0], state) != OK:
		print("usage: -- MODEL.glb OUT_PREFIX")
		quit(1)
		return
	root.add_child(doc.generate_scene(state))
	cam = Camera3D.new()
	cam.fov = 40
	root.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-1.0, 0.5, 0)
	root.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.2, 0.22, 0.3)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(1, 1, 1)
	env.environment.ambient_light_energy = 0.7
	root.add_child(env)

func _process(_delta: float) -> bool:
	frame += 1
	var k := frame / 20
	if k >= shots.size(): return true
	if frame % 20 == 1: cam.look_at_from_position(shots[k][1], Vector3(0, 0.03, 0))
	if frame % 20 == 15: root.get_texture().get_image().save_png(args[1] + "_" + shots[k][0] + ".png")
	return false
