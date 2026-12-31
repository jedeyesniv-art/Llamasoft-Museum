# THE ARCADE (2026-12-17, owner: "akka and robot not being VR has thrown a wrench in my plans ... Maybe its room could
# become a more general purpose arcade also hosting machines for Akka and Robot ... now three arcade machines in
# there. we should have Akka and Robot directly in front of us when we enter that room, and then Polybius
# conspicuously by itself to the right. We could have other arcade cabinets in here, some covered in a sheet, some
# gutted and without a screen. The only working machines will be these three ... The cabs should have 16:9 screens.
# Akka should have a trackball and two buttons, Robot and Poly just have one stick and two buttons on the cab. We can
# make cabinet art out of the Steam art for them"). The room off the corridor to the holodeck (room8.gd builds the
# room's shell and owns this node). A block-out: an art pass later.
#
# THE WORKING THREE - each its game's own flat picture on a 16:9 screen, through our VR stand-in's flat mode
# (src/vrexhibit: the picture off SwapBuffers, the window off the screen, the museum's pad):
#   Akka Arrh, I, Robot   flat games of Minotaur Arcade's engine (GLFW, OpenGL; no VR on the PC): our xinput1_4.dll
#                         beside the museum's copy loads our openvr_api.dll, whose flat mode is the exhibit
#                         (run from their Steam folders: steam_games.gd)
#   Polybius              THE HAUNTED CABINET (haunt.gd, 2026-12-18): its VR mode, the museum its headset, the eye
#                         picture on the screen - and after a while of play the visitor is pulled inside it (its
#                         flat version until 2026-12-18) - from its Steam folder (steam_games.gd)
# One runs at a time: the one played - A in front of it starts it (the pad the game's, the view held on its screen;
# its attract film on the screen until its picture comes); L3 / E steps back and puts it away. (Until 2026-12-18
# each started as the visitor came near: owner, the slowdown of games starting and closing along the row.)
# Their art: tools/museum/cab_art.py (from the games' Steam library art: Museum\art\cabs - never shipped).
# THE CABINETS (owner 2026-12-17: "I've found some arcade machine assets we can use ... I have a polybius and I Robot
# machine, and maybe we could adapt the generic arcade_machine.glb to be our Akka cab. I'd like to have the others as
# nods to Jeff's history too and I have a plan for the Pong one so keep that accessible too. Place these instead of our
# bad cabs, add the screens so they're as well placed as possible given the machine size"): the owner's downloaded
# models (Sketchfab, CC BY 4.0 - their authors in res/credits.txt), made ready by tools/museum/cab_models.py ->
# Museum\models\arcade\museum (pictures made smaller; the generic cabinet repainted as Akka Arrh's), loaded at run
# time. MODELS: each one's front, height and screen, measured from front and side views of it (in its own units).
# Akka Arrh's cabinet keeps no controls of its own (its two players' sticks and buttons hidden): a trackball and two
# buttons of ours. Without the models: the block-outs. The others - Pong (by the doorway, free to walk up to), Defender,
# Asteroids, rusty Japanese cabinets, some under dust sheets - are scenery.
#
# RUN DOWN (owner 2026-12-19: "a realistic, run down arcade ... dirty old machines. A few still work, and tucked out of
# the way is a mysterious Polybius machine ... We have better assets with our machines now and can use real sheets on
# the bad machines"): the room itself is arcade_set.gd (`dressing`: its shell, its light, its rubbish - and what
# surrounds Polybius). Here: where each cabinet stands (setup()), the dead ones' state (_other's opts: a real dust
# sheet - Blender's cloth over that very model, tools/museum/arcade_sheets.py - a notice taped to its glass, its
# lamps out or failing, how thick its dust), dust on all of them, each working screen's light on what stands before it.
# POLYBIUS: against the south wall in a nook behind a partition in the south-east corner - not seen from the doorway,
# its green on the nook's walls is.
extends Node3D
const Paths := preload("res://paths.gd")
const Starter := preload("res://starter.gd")   # (the museum's programs started by it)

const Exhibit := preload("res://exhibit.gd")
const Haunt := preload("res://haunt.gd")
const ArcadeSet := preload("res://arcade_set.gd")
const Look := preload("res://look.gd")
const ROOM_LAYER := 512 | 1024        # (room8.gd's)
const PIC := Vector2i(1280, 720)       # the games' pictures (16:9: the screens')
const SCREEN := Vector2(0.62, 0.35)    # the screen (16:9), in the cabinet's face
const NEAR := 2.6                      # (its game's own sound while it runs: louder this near)
const REACH := 1.6                     # a working cabinet is played (its game started) from this near
const REST := 4.0                      # a game put away: not started again for this long (s)
const SCREEN_SHADER := """shader_type spatial;
render_mode unshaded;
uniform sampler2D pic : source_color, filter_linear;
uniform sampler2D idle : source_color, filter_linear;
uniform float lit = 0.0;
uniform float idle_k = 0.3;
uniform vec2 crop = vec2(1.0);       // the game's picture: this much of it across the screen (its middle)
uniform vec2 idle_fit = vec2(1.0);   // the film: 1 / the screen's share it covers (black outside)
uniform float portal = 0.0;          // 1: the glass a window - the picture by place on the view (haunt.gd's way in)
void fragment() {
	vec2 uv = UV;
	vec2 fu = vec2(0.5) + (uv - vec2(0.5)) * idle_fit;
	float inside = step(0.0, fu.y) * step(fu.y, 1.0) * step(0.0, fu.x) * step(fu.x, 1.0);
	vec3 a = texture(idle, fu).rgb * idle_k * inside;
	vec3 b = texture(pic, mix(vec2(0.5) + (uv - vec2(0.5)) * crop, SCREEN_UV, portal)).rgb;
	ALBEDO = mix(a, b, lit);
}
"""

# Each model: its file; its front's way in its own space; its height (m); its meshes hidden (by their materials'
# names); its screen in its own space [the middle, up, the face's normal, the 16:9 screen's width, the black behind
# it (w, h): the old picture covered]. The screen's place: from orthographic views of the model (front and side).
const MODEL_DIR := "Museum/models/arcade/museum"
const MODELS := {
	"akka": {"file": "arcade_machine.glb", "front": "+z", "height": 1.85, "hide": ["palanque", "buttons"],
		"screen": [Vector3(-0.14, 4.992, 0.11), Vector3(0, 0.828, -0.560), Vector3(0, 0.560, 0.828), 2.05, Vector2(2.24, 2.1)]},
	"irobot": {"file": "i_robot_-_atari_arcade_machine.glb", "front": "+z", "height": 1.83, "hide": ["Robotron-CRT"],
		"screen": [Vector3(-0.3035, 88.122, -134.76), Vector3(0, 0.9888, -0.1496), Vector3(0, 0.1496, 0.9888), 8.75, Vector2(8.9, 9.2)]},
	# (Polybius's screen lies nearly flat, set into the cabinet - owner 2026-12-18: "The model's screen is actually
	# almost horizontal, set into the machine"; it stood upright before, in front of it. Measured from the model's own
	# faces: its glass a portrait 0.35 x 0.475 in a bevelled well 0.047 under the panel, the panel tipped 14.5 degrees
	# to the front (normal 0.25, 0.97). The game's 16:9 across its width, its top to the back; the rest of the glass black.)
	"polybius": {"file": "polybius_arcade_cabinet.glb", "front": "+x", "height": 1.83, "hide": ["surfaceShader4SG"], "over_glass": true, "fill_glass": true,
		"screen": [Vector3(0.0527, 0.1666, 0), Vector3(-0.9684, 0.2495, 0), Vector3(0.2495, 0.9684, 0), 0.345, Vector2(0.352, 0.476)]},   # (the middle just over its glass's bulge, 0.1733 along the normal)
	"pong": {"file": "pong_arcade_cabin.glb", "front": "-x", "height": 1.7, "hide": [], "aspect": 4.0 / 3.0,
		"screen": [Vector3(177.1, 184.3, -327.15), Vector3(-0.211, 0.977, 0), Vector3(-0.977, -0.211, 0), 430.0, Vector2(460, 448)]},
	# (its glass, from the model's own faces: 62 wide, 40 of it showing under its trim, leaning back 15 degrees - the
	# game's picture 4:3 in it)
	"defender": {"file": "defender_arcade.glb", "front": "+x", "height": 1.78, "hide": [], "aspect": 4.0 / 3.0,
		"screen": [Vector3(52.7, 128.55, 4.15), Vector3(-0.259, 0.966, 0), Vector3(0.966, 0.259, 0), 52.0, Vector2(61.5, 51.0)]},
	"asteroids": {"file": "asteroids_arcade.glb", "front": "+x", "height": 1.8, "hide": []},
	"rusty": {"file": "rusty_japanese_arcade.glb", "front": "+z", "height": 1.68, "hide": []},
	# (owner 2026-12-19: "some new arcade machines to add more variation to the arcade. Replace some doubles with these")
	"cabinet": {"file": "arcade_cabinet.glb", "front": "+z", "height": 1.8, "hide": []},
	"ticket": {"file": "ticket_machine.glb", "front": "+z", "height": 1.7, "hide": []},
}
const FRONTS := {"+z": 0.0, "-z": PI, "+x": -PI / 2.0, "-x": PI / 2.0}   # (the turn that brings it to +z)

class Cab:
	var id := ""
	var title := ""
	var at := Vector3.ZERO           # its foot (the middle of its base)
	var yaw := 0.0                   # its front's way (the front: +z turned by yaw)
	var controls := "stick"          # "stick" | "trackball"
	var exhibit: Exhibit
	var mat: ShaderMaterial
	var lit := 0.0
	var note := ""
	var retry_at := 0.0
	var screen := Transform3D()      # the screen's middle and way (its face +z), in the room
	var screen_w := 0.62
	var aspect := 16.0 / 9.0
	var size := Vector3(0.7, 1.9, 0.78)   # its box
	var film: VideoStreamPlayer      # its attract mode's film, while the game isn't on (none: its marquee's art, dim)
	var sound: AudioStreamPlayer3D   # ... and the film's sound, from its screen
	var haunt: Haunt                 # Polybius: the haunted cabinet (haunt.gd - its VR mode, the museum its headset)
	var closed: Node3D               # its game not on this PC (have.gd): roped off, out of order (out_of_order.gd)

	func front() -> Vector3:
		return Vector3(sin(yaw), 0, cos(yaw))

var room8: Node3D
var main: Node
var root := ""
var cabs: Array[Cab] = []
var feet: Array = []                 # every cabinet's footprint [at, yaw, half its width, its front, its back]
var played: Cab = null
var near: Cab = null                 # the working cabinet the visitor is at (the one running)
var dressing: ArcadeSet              # the room round the cabinets (arcade_set.gd)
var dim := 0.0                        # the room's lamps down (0 .. 1): Polybius pulling the visitor in (haunt.gd)
var x0 := 0.0
var x1 := 0.0
var zs := 0.0
var zn := 0.0
var body: StandardMaterial3D
var sheet_mats: Array[StandardMaterial3D] = []


func setup(r8: Node3D, ud: String, port: int, room_x0: float, room_mid_z: float, size: Vector3) -> void:
	room8 = r8
	main = r8.main
	root = r8.root
	x0 = room_x0
	x1 = room_x0 + size.x
	zs = room_mid_z - size.z / 2.0
	zn = room_mid_z + size.z / 2.0
	var t0 := Time.get_ticks_msec()
	body = r8._mat(Color(0.035, 0.035, 0.04), 0.55)
	dressing = ArcadeSet.new()
	add_child(dressing)
	dressing.setup(self, room_mid_z, r8.P_DOOR)
	var sheet_pic := dressing._art("sheet")
	for tint in [Color(1, 1, 1), Color(0.86, 0.84, 0.8), Color(0.95, 0.9, 0.82)]:
		var sm := StandardMaterial3D.new()
		sm.albedo_color = tint if sheet_pic != null else Color(0.42, 0.41, 0.38)
		sm.albedo_texture = sheet_pic
		sm.roughness = 0.95
		sm.cull_mode = BaseMaterial3D.CULL_DISABLED
		sheet_mats.append(sm)
	var pz := room_mid_z
	# THE WORKING FOUR. Akka Arrh and I, Robot ahead of the doorway, against the far (east) wall, side by side (Akka on
	# the left) - Atari's two, the Atari sign painted over them. Plazma Pong first along the north wall, by the doorway.
	# Polybius in its nook: against the south wall behind the partition, facing north.
	var face_door := -PI / 2.0   # (facing -x: back toward the doorway; their backs to the wall)
	_working("akka", "Akka Arrh", Vector3(x1, 0, pz - 0.5), face_door, "trackball", port, ud)
	_working("irobot", "I, Robot", Vector3(x1, 0, pz + 0.5), face_door, "stick", port + 1, ud)
	_working("polybius", "Polybius", Vector3(x0 + 8.75, 0, zn), PI, "stick", port + 2, ud)
	# PLAZMA PONG on the Pong cabinet (owner 2026-12-17: "there's a secret version of Pong Jeff made inside Defender
	# 2000 ... Can we made a hook to load right into that mode and have it on the pong machine?"): d2k.exe --plazma-pong
	# (src/atari/d2k/d2k_pong.cpp: the name NOLAN's flag set, the title's selector driven to it) - first along the north
	# wall, by the doorway; its own saves (the flag reaches the game's EEPROM: never the player's Defender 2000)
	_working("pong", "Plazma Pong", Vector3(x0 + 1.3, 0, zs), 0.0, "own", port + 3, ud)
	# CLASSIC DEFENDER on a Defender cabinet (owner 2026-12-27: "in Defender 2000, Jeff ported the original Defender.
	# Let's hook up one of the Defender cabs ... it boots right into classic Defender, skipping the intros"): d2k.exe
	# --classic (d2k_pong.cpp: the selector driven to Classic; between games it stays on its "Classic Defender" page) -
	# the north row's second Defender; the player's own Defender 2000 saves and settings (its high scores are Classic's).
	_working("defender", "Defender", Vector3(x0 + 5.35, 0, zs), 0.0, "own", port + 4, ud)
	# THE DEAD. The north row (their backs to the wall, Pong first): two bare, a candy cabinet whose marquee still
	# tries, (the working Defender,) three under sheets, one more bare at the end.
	var row := [["defender", 2.5, {"notice": "notice_a", "dust": 0.75}], ["asteroids", 3.4, {"dust": 0.85}],
			["rusty", 4.3, {"glow": ArcadeSet.DYING, "dust": 0.6}],
			["rusty", 6.45, {"sheet": "rusty", "tint": 1}], ["cabinet", 7.55, {"dust": 0.8}],
			["ticket", 8.6, {"dust": 0.8}]]
	for r in row: _other(r[0], Vector3(x0 + r[1], 0, zs), 0.0, true, r[2])
	# the east wall: north of Akka Arrh a cabinet of its own kind under a sheet and a dead candy cabinet; south of
	# I, Robot one with a sheet thrown over it askew
	_other("akka", Vector3(x1, 0, pz - 1.8), face_door, true, {"sheet": "generic", "tint": 2})
	_other("rusty", Vector3(x1, 0, pz - 2.85), face_door, true, {"dust": 0.9})
	# (owner 2026-12-19: the north row's Defender and Asteroids bare - their sheets cut through them; the Defender
	# south of I, Robot, its sheet askew and through it, gone altogether)
	# out on the floor, north: one whose sheet slid off it to the carpet
	_other("asteroids", Vector3(x0 + 5.3, 0, zs + 2.75), -0.35, false, {"sheet": "fallen", "dust": 0.7})
	# THE SOUTH ROW, facing the aisle: a dead candy cabinet, one under a sheet - and the third pulled out of line and
	# turned, by the ladder: somebody was working on it
	_other("rusty", Vector3(x0 + 3.3, 0, zs + 7.35), PI, false, {"notice": "notice_b", "dust": 0.8})
	_other("defender", Vector3(x0 + 4.3, 0, zs + 7.35), PI + 0.06, false, {"sheet": "defender", "tint": 2})
	_other("asteroids", Vector3(x0 + 5.55, 0, zs + 8.0), PI + 0.6, false, {"dust": 0.5})
	# a sheet nobody put back, on the floor by the hatch
	_other("", Vector3(x0 + 2.2, 0, zs + 8.2), 0.5, false, {"sheet": "dropped", "tint": 1})
	solid(Vector3(x0 + 2.2, 0, zs + 8.2), 0.5, 0.2, 0.2, 0.2)
	for ms in _masters.values():
		if ms != null: (ms.scene as Node).free()
	_masters.clear()
	dressing.done()
	print("arcade: the room and its cabinets in %d ms%s" % [Time.get_ticks_msec() - t0, "" if _missing.is_empty() else
			" - no models (block-outs instead): %s - python -I tools/museum/cab_models.py" % ", ".join(_missing)])


# Something that stands in the way (arcade_set.gd's partition, counter, bin ...): as a cabinet's footprint - its
# middle, the way it faces, half its width, how far it reaches to its front and its back.
func solid(at: Vector3, yaw: float, half: float, front: float, back: float) -> void:
	feet.append([at, yaw, half, front, back])


func _box(parent: Node3D, size: Vector3, at: Vector3, mat: Material, tilt := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = mat
	m.position = at
	m.rotation.x = tilt
	m.layers = ROOM_LAYER
	parent.add_child(m)
	return m


func _quad(parent: Node3D, size: Vector2, at: Vector3, mat: Material, yaw := 0.0, tilt := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	m.mesh = q
	m.material_override = mat
	m.position = at
	m.rotation = Vector3(tilt, yaw, 0)
	m.layers = ROOM_LAYER
	parent.add_child(m)
	return m


func _art(file: String, energy := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var path := Paths.at("Museum/art/cabs").path_join(file)
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img != null: m.albedo_texture = ImageTexture.create_from_image(img)
	else:
		m.albedo_color = Color(0.2, 0.2, 0.22)
	m.roughness = 0.6
	if energy > 0.0:   # (lit from inside: the marquee - its own picture at this brightness, not the room's light)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(energy, energy, energy)
	return m


# A model, its foot (the middle of its base) at `at`, its front +z turned by yaw - or with `to_wall`, `at` is on the
# wall behind it (its back to the wall). Returns {rig, inner (the model's own space -> the rig's), k (its scale), size
# (its box, in metres)}; no rig's "inner" without the model (the block-out instead).
var _missing := PackedStringArray()
var _masters := {}   # id -> {scene, xf (the model's own space -> the rig's), k, size}: read once, a copy for each cabinet
# THE MODELS READ AHEAD (owner 2026-12-20, the Steam Deck: the start took 20 s, the arcade 6.4 of it - its models read
# one after another, 3 s on the PC): prefetch() at the museum's start reads every cabinet's file on its own worker
# thread while the other rooms are built; _read takes the scene when it is done (waiting only for what isn't).
static var _ahead := {}      # path -> [task id, the scene (or null)]


static func prefetch() -> void:
	var seen := {}
	for id in MODELS:
		var path := Paths.at(MODEL_DIR).path_join(MODELS[id].file)
		if seen.has(path) or not FileAccess.file_exists(path): continue
		seen[path] = true
		var slot := [-1, null]
		slot[0] = WorkerThreadPool.add_task(func(): slot[1] = Look.glb(path))
		_ahead[path] = slot


static func _scene_of(path: String) -> Node3D:
	if _ahead.has(path):
		var slot: Array = _ahead[path]
		_ahead.erase(path)
		WorkerThreadPool.wait_for_task_completion(slot[0])
		return slot[1]
	return Look.glb(path)
func _model(id: String, at: Vector3, yaw: float, to_wall := false) -> Dictionary:
	var rig := Node3D.new()
	rig.rotation.y = yaw
	add_child(rig)
	if not _masters.has(id): _masters[id] = _read(id)
	var ms = _masters[id]
	if ms == null:
		var size := Vector3(0.7, 1.9, 0.78)
		rig.position = at + Vector3(sin(yaw), 0, cos(yaw)) * (size.z / 2.0 if to_wall else 0.0)
		return {"rig": rig, "size": size}
	var inner := Node3D.new()
	rig.add_child(inner)
	inner.add_child((ms.scene as Node).duplicate())
	inner.transform = ms.xf
	var size: Vector3 = ms.size
	rig.position = at + Vector3(sin(yaw), 0, cos(yaw)) * (size.z / 2.0 + 0.04 if to_wall else 0.0)
	return {"rig": rig, "inner": inner, "k": ms.k, "size": size}


func _read(id: String):
	var spec: Dictionary = MODELS[id]
	var path := Paths.at(MODEL_DIR).path_join(spec.file)
	var scene := _scene_of(path)
	if scene == null:
		if not _missing.has(spec.file): _missing.append(spec.file)
		return null
	var turn := Basis(Vector3.UP, FRONTS[spec.front])
	var box := AABB()
	var first := true
	var mips := {}
	for n in scene.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		mi.layers = ROOM_LAYER
		var hide := false
		for k in mi.mesh.get_surface_count():
			var m := mi.get_active_material(k)
			if m != null and (spec.hide as Array).has(m.resource_name): hide = true
			if m is BaseMaterial3D: _mipmaps(m, mips)
		if hide:
			mi.visible = false
			continue
		var t := Transform3D(turn) * _within(mi, scene)
		var b := t * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var k: float = spec.height / box.size.y
	return {"scene": scene, "k": k, "size": box.size * k,
			"xf": Transform3D(turn.scaled(Vector3(k, k, k)), -Vector3(box.get_center().x, box.position.y, box.get_center().z) * k)}


# (a node's transform within the model, before it is in the tree)
func _within(n: Node3D, top: Node) -> Transform3D:
	var t := Transform3D()
	var c: Node = n
	while c != null and c != top.get_parent():
		if c is Node3D: t = (c as Node3D).transform * t
		c = c.get_parent()
	return t


# (pictures loaded at run time have no mipmaps: shimmering at a distance - made once per picture)
func _mipmaps(m: BaseMaterial3D, done: Dictionary) -> void:
	for i in BaseMaterial3D.TEXTURE_MAX:
		var t := m.get_texture(i)
		if t == null or not (t is ImageTexture): continue
		if done.has(t):
			m.set_texture(i, done[t])
			continue
		var img := t.get_image()
		if img == null: continue
		if not img.has_mipmaps():
			if img.is_compressed(): img.decompress()
			img.generate_mipmaps()
		var nt := ImageTexture.create_from_image(img)
		done[t] = nt
		m.set_texture(i, nt)


func _foot_of(rig: Node3D, size: Vector3) -> void:
	feet.append([rig.position, rig.rotation.y, size.x / 2.0, size.z / 2.0, size.z / 2.0])


func _working(id: String, title: String, at: Vector3, yaw: float, controls: String, port: int, ud: String,
		to_wall := true) -> void:
	var c := Cab.new()
	c.id = id
	c.title = title
	c.controls = controls
	var md := _model(id, at, yaw, to_wall)
	var rig: Node3D = md.rig
	c.at = rig.position
	c.yaw = yaw
	c.size = md.size
	_foot_of(rig, md.size)
	if md.has("inner"): dressing.dusty(md.inner, 0.42 if id == "polybius" else 0.3)   # (they work; nobody has wiped them)
	# the screen (16:9) where the cabinet's own was: its old picture covered in black
	var mid := Vector3(0, 1.37, 0.085)
	var up := Vector3(0, cos(deg_to_rad(10.0)), -sin(deg_to_rad(10.0)))
	var face := Vector3(0, sin(deg_to_rad(10.0)), cos(deg_to_rad(10.0)))
	var w := 0.62
	var back := Vector2(0.68, 0.41)
	if md.has("inner"):
		var inner: Node3D = md.inner
		var k: float = md.k
		var sc: Array = MODELS[id].screen
		mid = inner.transform * (sc[0] as Vector3)
		up = (inner.basis * (sc[1] as Vector3)).normalized()
		face = (inner.basis * (sc[2] as Vector3)).normalized()
		w = sc[3] * k
		back = (sc[4] as Vector2) * k
		c.aspect = MODELS[id].get("aspect", 16.0 / 9.0)
	else:
		_blockout(rig, controls)
	var right := up.cross(face).normalized()
	var at_face := Transform3D(Basis(right, up, face), mid)
	var holder := Node3D.new()
	holder.transform = at_face
	rig.add_child(holder)
	# (over_glass: the model's own screen is see-through and drawn after everything solid - Polybius's glass and marquee
	# are one blended, glowing material - so ours go in that pass too, after it, or its glass washes them out)
	var over: bool = md.has("inner") and MODELS[id].get("over_glass", false)
	var back_mat: StandardMaterial3D = room8._mat(Color(0.004, 0.004, 0.005), 0.35)
	if over:
		back_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		back_mat.render_priority = 9
	_quad(holder, back, Vector3(0, 0, 0.003), back_mat)
	c.mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SCREEN_SHADER.replace("ALBEDO = mix(a, b, lit);", "ALBEDO = mix(a, b, lit);\n\tALPHA = 1.0;") if over else SCREEN_SHADER
	c.mat.shader = sh
	if over: c.mat.render_priority = 10
	var idle: StandardMaterial3D = _art(id + "_marquee.png")
	if idle.albedo_texture != null: c.mat.set_shader_parameter("idle", idle.albedo_texture)
	if md.has("inner") and MODELS[id].get("fill_glass", false):
		# (THE WHOLE GLASS - Polybius, owner 2026-12-19: "the screen is small and placed seemingly standing up inside the
		# machine": a 16:9 strip across its portrait glass. Now the glass is the screen: the middle of the game's picture
		# across it, its attract film fitted in. The view leaning in then fills with the glass - the middle of the
		# picture, where the overlay's middle comes: haunt.gd)
		var g := back * 0.985
		c.mat.set_shader_parameter("crop", Vector2((g.x / g.y) / c.aspect, 1.0))
		c.mat.set_shader_parameter("idle_fit", Vector2(1.0, g.y / (g.x / c.aspect)))
		c.aspect = g.x / g.y
		w = g.x
	_quad(holder, Vector2(w, w / c.aspect), Vector3(0, 0, 0.006), c.mat)
	c.screen = Transform3D(rig.basis, rig.position) * at_face
	c.screen_w = w
	var tile: String = TILES.get(id, "")
	var bought: bool = tile == "" or room8.main.have.ready(tile)
	if bought: _film(c)   # (out of order: no attract mode - its marquee's art, dim)
	if id == "polybius": dressing.polybius(c.at, c.front(), c.screen.origin, c.size)
	else: dressing.screen_glow(c.screen.origin, c.screen.basis.z, {"akka": Color(0.5, 0.45, 1.0), "irobot": Color(1.0, 0.55, 0.85), "pong": Color(0.35, 0.75, 1.0), "defender": Color(1.0, 0.35, 0.2)}[id], 0.55, 80 + cabs.size())
	if controls == "trackball" and md.has("inner"):   # (Akka Arrh's: on its cabinet's panel, in its own units)
		var inner: Node3D = md.inner
		_controls(rig, inner.transform * Vector3(-0.45, 4.13, 1.15), inner.transform * Vector3(0.3, 4.12, 1.2), controls)
	if id == "polybius":   # (THE HAUNTED CABINET: its VR mode, the museum its headset - haunt.gd)
		c.haunt = Haunt.new(self, c, port, ud.path_join("arcade_" + id))
		add_child(c.haunt)
		c.exhibit = c.haunt.vr.exhibit
		c.note = c.haunt.vr.note
		cabs.append(c)
		if not bought: _close_off(c, tile)
		return
	c.exhibit = Exhibit.new(id + "_arcade", port, ud.path_join("arcade_" + id))
	if not id in D2K and SteamGames.wine(): c.exhibit.reap_exe = _exe(c)   # (exhibit.gd)
	c.exhibit.read_thread = not main.tries.has("noreader")   # (exhibit.gd THE READER: on the Deck its pictures were read in the frame's own time)
	c.exhibit.asleep = true
	c.exhibit.start_fn = _start.bind(c)
	var dir := _dir(c)
	if id in D2K:
		# (its CRT drawn here, from its own small picture: crt_look.gd - but filmed (arcfilmN), the game's finished
		# picture: the film is made of the exhibit's picture_image, which the raw look never fills)
		var filmed := false
		for t in main.tries: if str(t).begins_with("arcfilm"): filmed = true
		if not filmed: c.exhibit.use_raw_look()
		c.exhibit.more_pads = int(id == "pong")
		if not Starter.has(dir.path_join(_exe(c))): c.note = "no d2k.exe (build.bat)"
		elif not FileAccess.file_exists(Paths.at(D2K_CART)): c.note = "no Defender 2000 cartridge (" + D2K_CART + ")"
	elif dir == "" or not FileAccess.file_exists(dir.path_join(_exe(c))):
		c.note = "not installed (Steam)"
	cabs.append(c)
	if not bought: _close_off(c, tile)


# The cabinets' games as the launcher's tiles (have.gd); Plazma Pong's is ours (Defender 2000's, shipped).
const TILES := {"akka": "akka_arrh", "irobot": "i_robot", "polybius": "polybius", "defender": "defender_2000"}


# Not on this PC: never started (its note), brass posts round its front and the out of order sign before them.
func _close_off(c: Cab, tile: String) -> void:
	c.note = "out of order"
	var f := c.front()
	var side := Vector3(f.z, 0, -f.x)
	var d := c.size.z / 2.0 + 0.55
	var posts := [c.at + f * (d - 0.5) - side * 0.62, c.at + f * d - side * 0.62, c.at + f * d + side * 0.62, c.at + f * (d - 0.5) + side * 0.62]
	c.closed = load("res://out_of_order.gd").make(self, posts, c.at + f * (d + 0.4), c.yaw, tile, [tile], c.title, false, ROOM_LAYER, 0.5, 0.95)
	room8.main.closed.append(c.closed)


# THE ATTRACT FILMS (owner 2026-12-17: "Let's also make a video for them to play as an attract mode so it's lively
# when we go in, with sound too"): Museum\loops\arcade_<id>.ogv + .wav (tools/museum/film_arcade.py: the game's own
# attract mode, its pictures and its sound recorded together) - on the screen while the visitor is in the room and the
# game's own picture isn't (the film fades into the game's as it comes), its sound from the screen; the film and the
# sound started together each time round (no drift between them).
const FILM_DB := -7.0
func _film(c: Cab) -> void:
	var file := Paths.at("Museum/loops/arcade_%s" % c.id)
	if not FileAccess.file_exists(file + ".ogv"): return
	c.film = VideoStreamPlayer.new()
	var vs := VideoStreamTheora.new()
	vs.file = Paths.small_of(file + ".ogv")   # (a phone's smaller copy: tools/museum/film_small.py)
	c.film.stream = vs
	c.film.volume_db = -80.0
	c.film.visible = false
	add_child(c.film)
	var ogg := FileAccess.file_exists(file + ".ogg")   # (tools/museum/sounds_ogg.py)
	if ogg or FileAccess.file_exists(file + ".wav"):
		c.sound = AudioStreamPlayer3D.new()
		if ogg: c.sound.stream = AudioStreamOggVorbis.load_from_file(file + ".ogg")
		else: c.sound.stream = AudioStreamWAV.load_from_file(file + ".wav")
		c.sound.position = c.screen.origin
		c.sound.unit_size = 2.0
		c.sound.max_distance = 14.0
		c.sound.attenuation_filter_cutoff_hz = 20500.0
		c.sound.volume_db = FILM_DB
		add_child(c.sound)
	c.film.finished.connect(func() -> void:   # (round again: both from the start)
		c.film.play()
		if c.sound != null: c.sound.play(), CONNECT_DEFERRED)   # (from the film's thread: main.gd _film_thread)


# A game played fills the view (the lighter museum alone: a quick PC has the time to spare).
func filled() -> bool:
	return Paths.small_films and played != null and played.lit > 0.999 and not main.tries.has("allcabs")


# A PHONE (2026-12-31: five films at once were 15 ms of its frame's processor, more than all the rest of the museum): the two nearest
# cabinets in view move; the others stand at their last picture, their sound going on.
const PHONE_FILMS := 2
var _moving := []
func _pick_moving(p: Vector3) -> void:
	if not Paths.phone: return
	var cam := get_viewport().get_camera_3d()
	var l := []
	for c in cabs:
		if c.film == null or cam == null or not cam.is_position_in_frustum(global_transform * c.screen.origin): continue
		var d := Vector2(p.x - c.at.x, p.z - c.at.z).length()
		l.append([d - (0.6 if _moving.has(c) else 0.0), c])   # (kept on a little: not in turns at the same distance)
	l.sort_custom(func(a, b): return a[0] < b[0])
	_moving = l.slice(0, PHONE_FILMS).map(func(a): return a[1])


func _film_update(c: Cab, in_room: bool) -> void:
	if c.film == null: return
	# (THE DECK, 2026-12-22: a game played fills the view, and the other cabinets' films, unseen, took 5 of each frame's
	# 16.7 ms: they stand still meanwhile, their sound going on - put back in step after)
	var unseen := (filled() and played != c) or (Paths.phone and played != c and not _moving.has(c))
	if in_room and unseen and c.lit < 0.999 and c.film.is_playing():
		c.film.paused = true
		c.film.set_meta("stood", true)
		if c.sound != null: c.sound.volume_db = FILM_DB + linear_to_db(0.35)
	elif in_room and c.lit < 0.999:
		if c.film.has_meta("stood"):
			c.film.remove_meta("stood")
			c.film.paused = false
			if c.sound != null: c.sound.play(c.film.stream_position)
		if not c.film.is_playing():
			c.film.play()
			if c.sound != null: c.sound.play()
			c.mat.set_shader_parameter("idle", c.film.get_video_texture())
			c.mat.set_shader_parameter("idle_k", 0.95)
		if c.film.paused:
			c.film.paused = false
			if c.sound != null: c.sound.stream_paused = false
		if c.sound != null:   # (quieter as the game's own picture comes, and while another is played)
			var k := (1.0 - c.lit) * (0.35 if played != null and played != c else 1.0)
			c.sound.volume_db = FILM_DB + linear_to_db(maxf(k, 0.001))
	elif c.film.is_playing() and not c.film.paused:
		c.film.paused = true
		if c.sound != null: c.sound.stream_paused = true


# A trackball (or a stick) at `main_at`, two buttons from `buttons_at` (to its right), on a panel.
func _controls(rig: Node3D, main_at: Vector3, buttons_at: Vector3, controls: String) -> void:
	var red: StandardMaterial3D = room8._mat(Color(0.75, 0.08, 0.06), 0.35)
	var yellow: StandardMaterial3D = room8._mat(Color(0.85, 0.7, 0.1), 0.35)
	if controls == "trackball":
		var ball := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.04
		sm.height = 0.08
		ball.mesh = sm
		ball.material_override = room8._mat(Color(0.15, 0.2, 0.55), 0.15, 0.2)
		ball.position = main_at + Vector3(0, 0.012, 0)
		ball.layers = ROOM_LAYER
		rig.add_child(ball)
	else:
		_box(rig, Vector3(0.016, 0.09, 0.016), main_at + Vector3(0, 0.045, 0), room8._mat(Color(0.6, 0.6, 0.62), 0.3, 0.8))
		var knob := MeshInstance3D.new()
		var km := SphereMesh.new()
		km.radius = 0.024
		km.height = 0.048
		knob.mesh = km
		knob.material_override = red
		knob.position = main_at + Vector3(0, 0.1, 0)
		knob.layers = ROOM_LAYER
		rig.add_child(knob)
	for b in [[0.0, red], [0.09, yellow]]:
		var btn := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.022
		cm.bottom_radius = 0.022
		cm.height = 0.02
		btn.mesh = cm
		btn.material_override = b[1]
		btn.position = buttons_at + Vector3(b[0], 0.006, 0)
		btn.layers = ROOM_LAYER
		rig.add_child(btn)


# (the block-out cabinet, with no model: its body, its panel and controls, its marquee and sides)
func _blockout(rig: Node3D, controls: String) -> void:
	_box(rig, Vector3(0.7, 0.95, 0.72), Vector3(0, 0.475, -0.06), body)
	_box(rig, Vector3(0.7, 0.8, 0.5), Vector3(0, 1.35, -0.17), body)
	_box(rig, Vector3(0.7, 0.26, 0.52), Vector3(0, 1.88, -0.12), body)
	_box(rig, Vector3(0.7, 0.06, 0.34), Vector3(0, 0.98, 0.22), body)
	_controls(rig, Vector3(-0.1, 1.02, 0.22), Vector3(0.08, 1.02, 0.24), controls)


# A dead cabinet (id: MODELS'; "" - no cabinet, a sheet alone). opts: sheet = a dust sheet over it (the name of one of
# tools/museum/arcade_sheets.py's, made over this very model), tint = which of the sheets' shades; notice = a paper
# taped to its glass (arcade_art.py's); glow = its own lamps failing on that channel (without: out); dust = how thick.
var _dead_mats := {}
func _other(id: String, at: Vector3, yaw: float, to_wall := false, opts := {}) -> void:
	var rig: Node3D
	if id == "":
		rig = Node3D.new()
		rig.rotation.y = yaw
		rig.position = at
		add_child(rig)
	else:
		var md := _model(id, at, yaw, to_wall)
		rig = md.rig
		_foot_of(rig, md.size)
		if not md.has("inner"):
			_box(rig, Vector3(0.7, 1.9, 0.75), Vector3(0, 0.95, 0), body)
		else:
			_lamps_of(md.inner, opts.get("glow", -1), 200 + feet.size())
			dressing.dusty(md.inner, opts.get("dust", 0.6))
			if opts.has("notice"): _notice(rig, md.inner, md.size, opts.notice)
	if opts.has("sheet"):
		var sh := Look.model("arcade/sheets/%s.glb" % opts.sheet, ROOM_LAYER)
		if sh == null:
			if not _missing.has(opts.sheet + " (sheet)"): _missing.append(opts.sheet + " (sheet)")
		else:
			for mi in Look.meshes(sh): mi.material_override = sheet_mats[opts.get("tint", 0)]
			rig.add_child(sh)


# A dead cabinet's own lamps (its marquee, its coin door's): out - or failing, on a channel of the room's.
func _lamps_of(n: Node, kind: int, seed: int) -> void:
	for mi in Look.meshes(n):
		for k in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(k) as BaseMaterial3D
			if m == null or not m.emission_enabled: continue
			var key := [m, kind, seed if kind >= 0 else 0]
			if not _dead_mats.has(key):
				var d := m.duplicate() as BaseMaterial3D
				if kind < 0: d.emission_enabled = false
				else: dressing.follow(d, d.emission_energy_multiplier, kind, seed)
				_dead_mats[key] = d
			mi.set_surface_override_material(k, _dead_mats[key])


# A notice taped to a dead cabinet's glass: on whatever its front is at screen height (found by a ray into the model
# from before it), lying as that surface lies, a little off true.
func _notice(rig: Node3D, inner: Node3D, size: Vector3, name: String) -> void:
	var tex := dressing._art(name)
	if tex == null: return
	var from := Vector3(0.02, size.y * 0.7, size.z)
	var best := INF
	var normal := Vector3(0, 0, 1)
	for mi in Look.meshes(inner):
		if not mi.visible: continue
		var xf := Transform3D()
		var c: Node = mi
		while c != rig:
			xf = (c as Node3D).transform * xf
			c = c.get_parent()
		var inv := xf.affine_inverse()
		var lf := inv * from
		var ld := inv.basis * Vector3(0, 0, -1)
		var faces := mi.mesh.get_faces()
		for i in range(0, faces.size(), 3):
			var hit = Geometry3D.ray_intersects_triangle(lf, ld, faces[i], faces[i + 1], faces[i + 2])
			if hit == null: continue
			var d: float = from.z - (xf * (hit as Vector3)).z
			if d < best:
				best = d
				normal = (xf.basis * (faces[i + 1] - faces[i]).cross(faces[i + 2] - faces[i])).normalized()
	if best == INF: return
	if normal.z < 0.0: normal = -normal
	if normal.z < 0.3: normal = Vector3(0, 0, 1)   # (an edge-on face: flat to the front instead)
	dressing.card(rig, dressing.pic_mat(tex), from + Vector3(0, 0, -best) + normal * 0.005, normal, Vector3(1, 0.07, 0), Vector2(0.3, 0.225))


# (Akka Arrh, I, Robot: their Steam folders - steam_games.gd, no copies since 2026-12-20)
const SteamGames := preload("res://steam_games.gd")
const Ui := preload("res://ui.gd")
func _dir(c: Cab) -> String:
	if c.id in D2K: return Exhibit.base_dir()
	return SteamGames.dir_of(TILES[c.id])


func _exe(c: Cab) -> String:
	return {"akka": "Project-A.exe", "irobot": "Project-I.exe", "polybius": "Polybius.exe", "pong": "d2k.exe", "defender": "d2k.exe"}[c.id]


const D2K_CART := "Atari/Defender 2000 (1996).jag"
const D2K := {"pong": "--plazma-pong", "defender": "--classic"}   # (the cabinets of d2k.exe: Defender 2000 straight into ...)


# Classic Defender's saves: the launcher's Defender 2000 (its settings, its high scores - exhibit.gd LAUNCHER_SAVES;
# tests given --userdata keep theirs apart). Plazma Pong keeps its own (NOLAN's flag: never the player's cartridge).
func _saves(c: Cab) -> String:
	if c.id == "defender" and Exhibit.shared: return Exhibit.base_dir().path_join(Exhibit.LAUNCHER_SAVES["d2k.exe"])
	return c.exhibit.userdata


# The game started: its copy's own folder, the museum in its environment (the stand-in's flat mode).
func _start(c: Cab) -> void:
	if c.note != "": return
	if c.id in D2K:   # (Defender 2000 straight into Plazma Pong / Classic, its picture 4:3)
		DirAccess.make_dir_recursive_absolute(_saves(c))
		Starter.spawn(_dir(c).path_join("d2k.exe").replace("/", "\\"), PackedStringArray([
				Paths.at(D2K_CART).replace("/", "\\"), "--winsize=1152x864", D2K[c.id],
				"--exhibit=%d" % c.exhibit.port, "--userdata=" + _saves(c).replace("/", "\\")]
				+ (["--exhibit-raw"] if c.exhibit.raw_look else [])))
		return
	var dir := _dir(c).replace("/", "\\")
	DirAccess.make_dir_recursive_absolute(c.exhibit.userdata)
	var why := SteamGames.ready_game(TILES[c.id], _dir(c), root)   # (our stand-in beside it: its pad, its flat picture)
	if why != "":
		c.note = why
		return
	var env := SteamGames.env(TILES[c.id], root, c.exhibit.userdata)
	for k in env: Starter.setenv(k, env[k])
	Starter.setenv("BLC_VR_EXHIBIT", str(c.exhibit.port))
	Starter.setenv("BLC_VR_FRONT", str(DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE)))   # (the museum keeps the keyboard: src/exhibit_front.h)
	Starter.setenv("BLC_VR_VIEW", "%d,%d,60" % [PIC.x, PIC.y])
	Starter.setenv("BLC_VR_LOG", c.exhibit.userdata.path_join("vrexhibit.log").replace("/", "\\"))
	Starter.setenv("BLC_VR_HIDE", "1")
	Starter.setenv("BLC_VR_FLAT", "2")   # (the game's own size kept, its picture scaled: they draw at the screen's)
	# (the Deck: the screen it is told of, the cabinet's 16:9 - they draw at the screen's size, told_screen.h; "" on a PC:
	# the starter keeps what was set for the last game)
	var small: bool = main.have.deck and not main.tries.has("ownsize")
	# (Akka Arrh, I, Robot: a little more than the picture - they list only modes of 1280 x 768 and up, at 60, and with
	# none their menu's resolution does nothing; 2026-12-22)
	var told := ("%dx%d" % [PIC.x, PIC.y] if c.id == "polybius" else "1366x768") if small else ""
	for t in main.tries: if str(t).begins_with("toldscreen"): told = str(t).trim_prefix("toldscreen")   # (tests: --x=toldscreen1366x768)
	Starter.setenv("BLC_VR_SCREEN", told)
	var a := PackedStringArray(["/c", "start", "The museum", "/d", dir, dir.path_join(_exe(c))])
	if c.id == "polybius": a.append_array(PackedStringArray(["-mode", "1"]))
	Starter.spawn("cmd.exe", a)


# ------------------------------------------------------------------------------------------------- the visitor

func inside(p: Vector3) -> bool:
	return p.x > x0 and p.x < x1 and p.z > zs and p.z < zn


# Cabinets in the way (the working ones and the others).
func blocked(p: Vector3) -> bool:
	for f in feet:
		var d := Basis(Vector3.UP, -(f[1] as float)) * (p - (f[0] as Vector3))
		if absf(d.x) < f[2] + 0.25 and d.z > -(f[4] as float) - 0.25 and d.z < f[3] + 0.25: return true
	return false


# The working cabinet in front of the visitor, within `reach` (null: none).
func _at(p: Vector3, reach: float) -> Cab:
	var best: Cab = null
	var best_d := reach
	for c in cabs:
		var v := p - c.at
		v.y = 0.0
		if v.dot(c.front()) < 0.2: continue   # (in front of it, not behind or beside)
		if v.length() < best_d:
			best_d = v.length()
			best = c
	return best


func busy() -> bool:
	return played != null


# Played: the eye on the screen's own axis, as far out as fills FILL of the view's height with it, looking at it.
const FILL := 0.8
# FULL SCREEN (owner 2026-12-22: "the default arcade view is good but let's add an R3 option for it to be fullscreen too"):
# Akka Arrh, I, Robot (MOUSE); the prompt goes after PROMPT_FULL s of it.
const PROMPT_FULL := 4.0
var full := false
var full_at := 0.0
func next_view() -> void:
	if not takes_mouse(): return
	full = not full
	full_at = Time.get_ticks_msec() / 1000.0
	main._begin_move(0.6)


func pose() -> Array:
	var c := played
	if c.haunt != null: return c.haunt.pose()
	var n := c.screen.basis.z
	var h := c.screen_w / c.aspect
	var t := tan(deg_to_rad(main.camera.fov) / 2.0)
	var d := h / 2.0 / t / FILL
	if full:   # (all of the picture, as big as the view takes it)
		var vs: Vector2 = main.view_size()
		d = maxf(h / 2.0 / t, c.screen_w / 2.0 / (t * vs.x / maxf(1.0, vs.y)))
	if main.vr != null: d = maxf(d, main.vr.CLOSE)
	return [c.screen.origin + n * d + Vector3(0, room8.lv, 0), atan2(n.x, n.z), -asin(clampf(n.y, -1.0, 1.0))]


func use(p: Vector3) -> bool:
	if played != null: return false
	var c := _at(p, REACH)
	if c == null: return false
	if c.note != "":
		room8._say(c.title + ": " + c.note)
		return true
	played = c
	full = false
	return true


# THE MOUSE (owner 2026-12-22: "For Akka I use the trackpads as a mouse"): while one of these is played the museum's mouse is
# the game's (main.gd _unhandled_input); gathered here, sent once a frame after the pad.
const MOUSE := ["akka", "irobot"]
var mouse_by := Vector2.ZERO
var mouse_buttons := 0
var mouse_wheel := 0
var mouse_new := false
func takes_mouse() -> bool:
	return played != null and played.id in MOUSE


func mouse_event(e: InputEvent) -> void:
	if e is InputEventMouseMotion: mouse_by += e.screen_relative
	elif e is InputEventMouseButton:
		var bit := {MOUSE_BUTTON_LEFT: 1, MOUSE_BUTTON_RIGHT: 2, MOUSE_BUTTON_MIDDLE: 4}
		if bit.has(e.button_index):
			if e.pressed: mouse_buttons |= bit[e.button_index]
			else: mouse_buttons &= ~int(bit[e.button_index])
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP: mouse_wheel += 1
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN: mouse_wheel -= 1
		else: return
	else: return
	mouse_new = true


# (tests: --x=arcadeN,mousetest) From picture 420 on: the mouse round in a circle, a click every 2 s.
func _mouse_test(c: Cab) -> void:
	if c.exhibit.taken < 420: return
	var t := Time.get_ticks_msec() / 1000.0
	var m := InputEventMouseMotion.new()
	m.screen_relative = Vector2(cos(t * 2.0), sin(t * 2.0)) * 12.0
	mouse_event(m)
	var b := InputEventMouseButton.new()
	b.button_index = MOUSE_BUTTON_LEFT
	b.pressed = fmod(t, 2.0) < 0.15
	mouse_event(b)


func _send_mouse(c: Cab) -> void:
	if not mouse_new: return
	var whole := Vector2i(mouse_by)   # (the part of a dot left over: kept)
	c.exhibit.send_mouse(whole, mouse_buttons, mouse_wheel)
	mouse_by -= Vector2(whole)
	mouse_wheel = 0
	mouse_new = false


# Inside Polybius: L3 is its pause and its pull, whatever leaves a game.
func haunted() -> bool:
	return played != null and played.haunt != null and played.haunt.state != played.haunt.CAB


func pause() -> void:   # (inside it, L3: its pause, and out of it again)
	if haunted(): played.haunt.l3()


func pull_out() -> void:   # (inside it, Back held its long while: out)
	if haunted(): played.haunt.pull_out()


func step_back() -> void:
	if played != null and played.haunt != null and played.haunt.step_back(): return   # (inside Polybius: its pause, its pull)
	played = null


# The tile whose text {Y} shows at a cabinet (main.gd _about_tile; Plazma Pong is Defender 2000's own secret: none;
# Classic Defender: Defender 2000's).
func about(p: Vector3) -> String:
	if played != null: return ""
	var c := _at(p, REACH)
	return "" if c == null else TILES.get(c.id, "")


func prompt(p: Vector3) -> String:
	if played != null and played.haunt != null: return played.haunt.prompt()
	if played != null:
		var on: bool = played.exhibit.taken > 0
		if full and on and Time.get_ticks_msec() / 1000.0 > full_at + PROMPT_FULL: return ""
		return played.title + ("" if on else ": starting...") + (("\n{R3} " + ("The cabinet" if full else "Full screen")) if takes_mouse() else "") + "\n{LEAVE} Close"
	var c := _at(p, REACH)
	if c == null: return ""
	if c.closed != null: return c.title + ": out of order"   # (its sign, looked at, says what to do)
	if c.note != "": return c.title + "\n" + c.note
	return c.title + "\n{A} Play"


func update(delta: float, p: Vector3, pad: Array, here: bool) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var in_room := here and inside(p)
	if not in_room: played = null
	# ONLY THE ONE PLAYED RUNS (owner 2026-12-18: "a lot of steam games in a small space ... when I go near them the
	# game launches background processes it can't close so we get a lot of slowdown. We should only run video on the
	# screens of the arcade games until we start them"): each screen shows its attract film until A starts its game;
	# stepping back puts it away (it was started by coming within NEAR, so walking the row started and closed them in
	# turn). Put away, not started again for REST s - the stand-in takes up to 3 to close it, and its engine allows one
	# copy at a time.
	near = played
	if not takes_mouse():
		mouse_by = Vector2.ZERO
		mouse_buttons = 0
		mouse_wheel = 0
		mouse_new = false
	Ui.mouse_played = takes_mouse()
	SteamGames.layout(TILES[played.id] if takes_mouse() else "")
	dressing.dim = dim   # (Polybius: the room going dark round its screen)
	dressing.update(delta, here and not room8.inside)
	if in_room: _pick_moving(p)
	var trapped := played != null and played.haunt != null and played.haunt.inside()   # (inside Polybius: the room not drawn)
	for c in cabs:
		if c.haunt != null:   # (Polybius: haunt.gd runs its game, its head and the way in and out)
			c.haunt.update(delta, c == played and c.note == "", pad)
			if c.exhibit.taken > 0: c.mat.set_shader_parameter("pic", c.exhibit.picture)
			c.lit = move_toward(c.lit, 1.0 if not c.exhibit.asleep and c.exhibit.taken > 0 else 0.0, delta / 0.6)
			c.mat.set_shader_parameter("lit", c.lit)
			_film_update(c, in_room and not trapped)
			continue
		var want := c == played and c.note == "" and now >= c.retry_at
		if want and c.exhibit.asleep: c.exhibit.wake()
		elif not want and not c.exhibit.asleep:
			c.exhibit.sleep()   # (the link gone: the game closes itself)
			c.retry_at = maxf(c.retry_at, now + REST)
		if not c.exhibit.asleep:
			c.exhibit.poll()
			if c.exhibit.lost:   # (it went by itself: tried again in a while)
				c.exhibit.lost = false
				c.exhibit.sleep()
				c.retry_at = now + 10.0
				if played == c: played = null
			elif c.exhibit.connected:
				var mine := played == c
				c.exhibit.send_tick(pad[0] & ~(1 << 7 | (1 << 8 if c.id in MOUSE else 0)) if mine else 0, pad[1] if mine else [0, 0, 0, 0, 0, 0], mine,
						main.museum_hz)
				if mine and main.tries.has("mousetest"): _mouse_test(c)
				if mine and c.id in MOUSE: _send_mouse(c)
				c.exhibit.take(true)
				if c.exhibit.taken > 0: c.mat.set_shader_parameter("pic", c.exhibit.picture)
				if mine and c.exhibit.taken > 0 and main.tries.has("arcsave"): _save_start(c)
		c.lit = move_toward(c.lit, 1.0 if not c.exhibit.asleep and c.exhibit.taken > 0 else 0.0, delta / 0.6)
		c.mat.set_shader_parameter("lit", c.lit)
		# (the game's own sound: all of it played; a little, by how near, while it only runs - the stand-in sets it)
		var d := Vector2(p.x - c.at.x, p.z - c.at.z).length()
		c.exhibit.volume = 255 if played == c else int(255.0 * 0.4 * clampf((NEAR + 1.0 - d) / (NEAR + 1.0), 0.0, 1.0))
		_film_update(c, in_room and not trapped)


# (tests: --x=arcadeN,arcsave) The played game's start: its picture every half second for its first 40 s, from its
# first picture -> logs\shots\arcsave_<id>\t_NNN.jpg (NNN: tenths of a second).
var _save_t0 := 0.0
var _save_next := 0.0
func _save_start(c: Cab) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if _save_t0 == 0.0: _save_t0 = now
	var t := now - _save_t0
	if t > 40.0 or t < _save_next: return
	_save_next += 0.5
	var dir := Paths.at("logs/shots/arcsave_" + c.id)
	DirAccess.make_dir_recursive_absolute(dir)
	var img: Image = c.exhibit.picture_image.duplicate()
	img.resize(480, 270)
	img.save_jpg(dir.path_join("t_%03d.jpg" % int(t * 10.0)), 0.8)


# THE FILMS (--x=arcfilmN, tools/museum/film_arcade.ps1): the visitor by cabinet N (not playing: its attract mode
# runs), its pictures saved FILM_FPS a second by the clock (each slot the newest picture: in step with the sound
# recorded beside it) for FILM_SECONDS from its first picture -> Museum\film\arcade_<id>\film_NNNN.jpg, start.txt
# (the wall clock of slot 0, ms), done.txt.
const FILM_FPS := 30
# (each game's stretch of its attract mode, s from its first picture [from, how long] - where it plays by itself, with
# its sound: Akka Arrh's menu and score tables are silent, its demo from 84 s; I, Robot's title, its level and its
# demo; Polybius's title and its music; --x=arcprobe: the first 150 s, to see)
const FILM_WINDOW := {"akka": [84.0, 45.0], "irobot": [76.0, 48.0], "polybius": [20.0, 40.0], "pong": [22.0, 40.0], "defender": [6.0, 40.0]}
var film_cab: Cab = null
var film_t0 := 0.0
var film_slot := 0
var film_dir := ""
func film_tick(n: int) -> void:
	var c := cabs[n]
	if film_cab == null:
		film_cab = c
		film_dir = Paths.at("Museum/film/arcade_" + c.id)
		DirAccess.make_dir_recursive_absolute(film_dir)
		for f in DirAccess.get_files_at(film_dir): DirAccess.remove_absolute(film_dir.path_join(f))
	if film_t0 == 0.0: main.player_pos = c.at + c.front() * 1.3 + Vector3(0, room8.lv, 0)   # (held there: the warp puts the visitor at the door)
	if film_slot >= 0: played = c   # (only the one played runs since 2026-12-18: filmed, it is played - nobody's pad on it)
	if film_slot < 0 or c.exhibit.asleep or c.exhibit.taken == 0: return
	var now := Time.get_unix_time_from_system()
	var win: Array = [0.0, 150.0] if main.tries.has("arcprobe") else FILM_WINDOW[c.id]
	if film_t0 == 0.0:
		film_t0 = now + win[0]
		FileAccess.open(film_dir.path_join("start.txt"), FileAccess.WRITE).store_string("%d\n" % int(film_t0 * 1000.0))
		print("arcfilm: %s - its first picture: %d s of it, from %d s" % [c.title, win[1], win[0]])
	var total := int(win[1] * FILM_FPS)
	while film_slot < total and now >= film_t0 + float(film_slot) / FILM_FPS:
		c.exhibit.picture_image.save_jpg(film_dir.path_join("film_%05d.jpg" % film_slot), 0.92)
		film_slot += 1
		if film_slot % 300 == 0: print("arcfilm: %d of %d" % [film_slot, total])
	if film_slot >= total:
		FileAccess.open(film_dir.path_join("done.txt"), FileAccess.WRITE).store_string("done\n")
		film_slot = -1


func close() -> void:
	SteamGames.layout("")
	for c in cabs:
		if c.haunt != null: c.haunt.close()
		else: c.exhibit.close()


func state_text() -> String:
	var t := PackedStringArray()
	for c in cabs:
		t.append("%s %s" % [c.title, c.note if c.note != "" else ("off" if c.exhibit.asleep else "%d pictures%s" % [c.exhibit.taken, " (played)" if played == c else ""])])
		if c.haunt != null: t[t.size() - 1] = c.haunt.state_text()
		if c.film != null: t[t.size() - 1] +=" [film %s%s]" % ["playing" if c.film.is_playing() and not c.film.paused else "paused", ", sound %.0f dB" % c.sound.volume_db if c.sound != null and c.sound.playing else ""]
	return "arcade: " + ",  ".join(t)
