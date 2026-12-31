# THE VITA (owner 2026-12-17): TxK on a PlayStation Vita, carried like the iPad (ipad_carry.gd) - one of the
# inventory's three (inventory.gd). It lies on the handhelds' table on the void's landing (room6.gd; owner
# 2026-12-18: "Vita should move to a handheld table ... remove it fully from the tempest zone (legally not tempest
# lol)" - it lay beside the Jaguar there), screen up; looked at there, A (E, or a click) picks it up and
# TxK starts on it (txk.exe --exhibit=PORT: the museum is its display and its pad - src/tempest/txk_main.cpp). In the
# hands the pad is the game's but for the left stick's click (away: the inventory - its for good once picked up, as
# the iPad) and the right stick's (VIEWS). Away, its game goes on unheard for KEEP s (as the iPad's), then closes;
# taken out again, it starts again.
# The model: Museum\models\ps_vita.glb (mxiv; 0.182 x 0.085 m, lying, its screen up at y 0.0168, its top -z). Its
# screen's own material (inner_screen_MAT) is the glass round the picture: the game's picture is a quad of the
# Vita's 960:544 in the body's opening over it.
# THE OPENING (measured 2026-12-18 on a picture of the model from straight above): 103.6 x 66.9 mm, its middle at
# x +0.7 mm, z -3.2 mm (towards the Vita's top) - less wide than the picture's 960:544 wants, so the picture is the
# opening's width and the glass above and below it is black, as a real Vita's is round its screen. (Before: 107.8 mm
# wide and centred on the glass's own middle - over the body's edge at the sides and 3.8 mm low; owner: "the TxK
# screen is not attached to the model in the correct place".)
# ITS LIGHT (owner 2026-12-18: "adjust the Vita model's light response so it doesn't become washed out in an area like
# this"): the model's pictures are pale (the glass a flat 74% grey, the body a mid grey) - right in the dim rooms,
# chalk under the Tempest Zone's lights. Each material is a copy with its colour brought down (BODY_DARK), the
# glass a near-black gloss.
extends Node3D
const Paths := preload("res://paths.gd")
const Look := preload("res://look.gd")   # (its glb(): THE PACKED TEXTURES)

const Exhibit := preload("res://exhibit.gd")
const Starter := preload("res://starter.gd")
const KEEP := 60.0                    # put down or away, the game stays on this long
const KEPT := 1 << 7 | 1 << 8   # not the game's: the sticks' clicks (away, the view) - the rest is TxK's, Back its menu
const SCREEN := Vector2(0.1036, 0.0587)  # the picture in the opening (THE OPENING; 960:544)
const SCREEN_Y := 0.0174              # (just over the body's front, 0.0172, which rims the opening; lower - 0.01695, over the glass's 0.0168 - the model hid it)
const SCREEN_X := 0.0007              # the opening's middle
const SCREEN_Z := -0.0032
const BODY_DARK := 0.4                # the model's colours, times this (ITS LIGHT)
const BODY_W := 0.182
# In the hands it is scaled up and held further off by the same factor - the same to the eye - so the closest view
# stays outside the camera's near plane (main.gd camera.near 0.1; the whole Vita across the view is ~7 cm off).
const BIG := 3.0
# (owner 2026-12-22: the first, smallest one gone; the picture alone, as big as the view takes it, the third)
const VIEWS := ["Held", "Closer", "Full screen"]
const PROMPT_FULL := 4.0               # full screen: the prompt goes after this long
const SHADER := "shader_type spatial;\nrender_mode unshaded, fog_disabled;\nuniform sampler2D pic : source_color, filter_linear;\nuniform float lit = 0.0;\nvoid fragment() {\n\tALBEDO = texture(pic, UV).rgb * lit;\n}\n"

var main: Node
var home: Node                        # the room its table is in (room6.gd)
var exhibit: Exhibit
var rest := Transform3D.IDENTITY       # on its table
var hold := Node3D.new()               # the model and its picture (moved: on the table, in the hands)
var pic := MeshInstance3D.new()
var pic_mat := ShaderMaterial.new()
var held := false
var stowed := false                    # carried, out of the hands (the inventory)
var let_go := false                    # (the A that picked it up: not the game's till the buttons are let go)
var idle := 0.0
var alone_for := 0.0
var view := 0
var view_at := -9.0
var lit := 0.0
var prompt := ""
var about := ""      # the tile whose text {Y} shows here (main.gd; "": none)
var frames := 0
var room_layer := 1


# ITS LIGHT: every surface of the model on a darker copy of its material.
func _darken(n: Node) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if m == null: continue
			var d := m.duplicate() as StandardMaterial3D
			if m.resource_name.begins_with("inner_screen"):
				d.albedo_texture = null
				d.albedo_color = Color(0.006, 0.006, 0.008)
				d.roughness_texture = null
				d.metallic_texture = null
				d.metallic = 0.0
				d.roughness = 0.12
			else:
				d.albedo_color = Color(BODY_DARK, BODY_DARK, BODY_DARK)
				d.metallic_specular = 0.35
			mi.set_surface_override_material(i, d)
	for c in n.get_children(): _darken(c)


func setup(main_: Node, home_: Node, root: String, ud: String, port: int, at: Vector3, yaw: float) -> void:
	main = main_
	home = home_
	room_layer = home.VIS
	# (hanging in its column, upright, leaning back a little, bigger than life: room6.gd THE HANDHELDS' COLUMNS)
	rest = Transform3D((Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI / 2.0 - home.HAND_LEAN)).scaled(Vector3.ONE * home.HAND_SCALE), at)
	exhibit = Exhibit.new("txk", port, ud.path_join("vita_txk"))
	exhibit.program = "tempest/txk.exe"
	exhibit.read_thread = Exhibit.readers
	exhibit.asleep = true   # (an exhibit is made awake: TxK starts only when the Vita is first picked up - wake())
	exhibit.absent = not main.have.ready("txk", "vita")   # (TxK's Vita files not brought: out of order - have.gd)
	add_child(hold)
	var path := Paths.at("Museum/models/ps_vita.glb")
	if FileAccess.file_exists(path):
		var made := Look.glb(path)
		if made != null:
			hold.add_child(made)
			_darken(made)
	if hold.get_child_count() == 0:   # (no model: a black slab of its size)
		var slab := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(BODY_W, 0.017, 0.085)
		slab.mesh = bm
		slab.position.y = 0.0085
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.03, 0.03, 0.035)
		slab.material_override = m
		hold.add_child(slab)
	var q := QuadMesh.new()
	q.size = SCREEN
	pic.mesh = q
	pic.rotation.x = -PI / 2.0   # (facing up, its top to -z: the Vita's top)
	pic.position = Vector3(SCREEN_X, SCREEN_Y, SCREEN_Z)
	pic_mat.shader = Shader.new()
	pic_mat.shader.code = SHADER
	pic.material_override = pic_mat
	pic.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hold.add_child(pic)
	hold.transform = rest
	_layers(hold, room_layer)


func _layers(n: Node, mask: int) -> void:
	if n is VisualInstance3D and not n is Light3D: (n as VisualInstance3D).layers = mask
	for c in n.get_children(): _layers(c, mask)


func busy() -> bool:
	return held


# Looked at on its table, near enough (the Jaguar's cartridges' way: within 9 degrees of the view's middle).
func _aimed(p: Vector3) -> bool:
	if held or stowed or not home.visible or home.busy(): return false
	var eye := p + Vector3(0, main.EYE, 0)
	var to := rest.origin - eye
	if to.length() > 2.2: return false
	var ahead := Vector3(-sin(main.yaw) * cos(main.pitch), sin(main.pitch), -cos(main.yaw) * cos(main.pitch))
	return ahead.dot(to.normalized()) > cos(deg_to_rad(9.0))


# A on its table: picked up (carried from now on), and TxK starts.
func use(p: Vector3, _yaw: float, _pitch: float) -> bool:
	if not _aimed(p): return false
	if exhibit.absent:   # (TxK's Vita files not brought - have.gd: out of order; A, the Game Files folder)
		main.have.open_files()
		main._say("TxK: add your copy to the Game Files folder", 3.0)
		return true
	main.inventory.carry(self)
	_take(true)
	return true


func _take(on: bool) -> void:
	held = on
	if on:
		stowed = false
		let_go = true
		idle = 0.0
		if exhibit.asleep and not Starter.small: exhibit.wake()
		_layers(hold, room_layer | 1)
	main._begin_move(0.6)


# L3 / E in the hands: away (the inventory).
func put_down() -> void:
	if held: main.inventory.put_away(self)


# The inventory's (inventory.gd): into the hands where the visitor stands, coming up from below the view.
func inv_take_out() -> bool:
	var cam: Camera3D = main.camera
	hold.global_transform = Transform3D(cam.global_transform.basis.scaled(Vector3.ONE * BIG),
			cam.global_position + cam.global_transform.basis * Vector3(0, -0.6 * BIG, -0.3 * BIG))
	hold.visible = true
	_take(true)
	return true


func inv_put_away() -> void:
	held = false
	stowed = true
	hold.visible = false
	if not exhibit.asleep: exhibit.sleep()   # (owner 2026-12-17: put away, TxK is off - taken out, it starts again)
	main._begin_move(0.6)


func inv_icon() -> String:
	return "vita"


func next_view() -> void:
	view = (view + 1) % VIEWS.size()
	view_at = Time.get_ticks_msec() / 1000.0
	main._say(VIEWS[view], 1.5)


# Where it is held, in the camera's space (screen to the eye, its top up), BIG times as far and as big.
func _hold_at() -> Transform3D:
	var face := Basis(Vector3.RIGHT, PI / 2.0)   # (its screen, +y, to the eye; its top, -z, up)
	var at := Vector3(0, 0.0, -0.19)
	if view > 0:
		var cam: Camera3D = main.camera
		var vs: Vector2 = main.view_size()
		var ty := tan(deg_to_rad(cam.fov) / 2.0)
		var tx := ty * vs.x / maxf(1.0, vs.y)
		if view == 1: at = Vector3(0, 0, -(BODY_W / 2.0) / tx - 0.02)   # (the whole Vita the view's width)
		else: at = -(face * Vector3(SCREEN_X, SCREEN_Y, SCREEN_Z)) + Vector3(0, 0, -maxf(SCREEN.x / 2.0 / tx, SCREEN.y / 2.0 / ty))   # (its picture the view's: all of it, never stretched)
	return Transform3D(face.scaled(Vector3.ONE * BIG), at * BIG)


func update(delta: float, pad: Array, hz: float) -> void:
	frames += 1
	_tests()
	# on its table, it is seen with its room; in the hands, everywhere
	hold.visible = held or (not stowed and home.visible)
	var target: Transform3D = home.afloat(rest, 2)
	if held: target = main.hold_frame() * _hold_at()
	if held or not stowed:
		hold.global_transform = hold.global_transform.interpolate_with(target, 1.0 - exp(-12.0 * delta))
	if not held and not stowed and hold.global_transform.origin.distance_to(target.origin) < 0.003: hold.global_transform = target
	# its game: on while held, then KEEP s more; unheard when not in the hands
	idle = 0.0 if held else idle + delta
	if not exhibit.asleep and not held and idle > KEEP: exhibit.sleep()
	if Starter.small:   # (a phone: the void's own programs first put to rest, a second and a half to be gone)
		Exhibit.alone = held or not exhibit.asleep
		alone_for = alone_for + delta if Exhibit.alone else 0.0
		if held and exhibit.asleep and alone_for > 1.5: exhibit.wake()
	var buttons: int = pad[0]
	if buttons == 0: let_go = false
	var its := held and not let_go
	if not exhibit.asleep:
		exhibit.poll()
		exhibit.volume = 1.0 if held else 0
		exhibit.send_tick((buttons & ~KEPT) if its else 0, pad[1] if its else [0, 0, 0, 0, 0, 0], its, hz)
		exhibit.take(held)
	var showing: bool = not exhibit.asleep and exhibit.pic_w > 0
	lit = move_toward(lit, 1.0 if showing else 0.0, delta * 3.0)
	if showing: pic_mat.set_shader_parameter("pic", exhibit.picture)
	pic_mat.set_shader_parameter("lit", lit)
	pic.visible = lit > 0.001
	# the prompts
	prompt = ""
	about = "txk" if not held and _aimed(main.player_pos) else ""
	if held:
		var what := "TxK on the PlayStation Vita" if showing else "TxK is starting..."
		prompt = what + "\n{R3} %s\n{LEAVE} In your pocket" % VIEWS[(view + 1) % VIEWS.size()]
		if view == 2 and showing and Time.get_ticks_msec() / 1000.0 > view_at + PROMPT_FULL: prompt = ""
	elif _aimed(main.player_pos) and exhibit.absent:
		prompt = "TxK on the PlayStation Vita: out of order\n{A} Open the Game Files folder\nAdd your copy there"
	elif _aimed(main.player_pos):
		prompt = "TxK on the PlayStation Vita\n{A} Pick it up"


func _tests() -> void:
	var tries: PackedStringArray = main.tries
	if tries.has("vitatake") and frames == 300:   # (tests: --x=vitatake - picked up at frame 300, as if A at its table)
		main.inventory.carry(self)
		_take(true)
	if tries.has("vitastow") and frames == 1500 and held: main.inventory.put_away(self)   # (... and away at 1500, as L3)
	if tries.has("vitalook") and frames == 120:   # (tests: --x=vitalook - stood 0.9 m from its table, looking down at it ...)
		var st: Array = home.hand_stand(2)
		main.player_pos = st[0]
		main.yaw = st[1]
		main.pitch = st[2]
	if tries.has("vitalook") and frames == 700:   # (... and A at 700, through the aim: use())
		print("vita: aimed %s, picked up %s, prompt '%s'" % [str(_aimed(main.player_pos)), str(use(main.player_pos, main.yaw, main.pitch)), prompt])
	if tries.has("vitaback") and frames == 1800 and stowed: main.inventory.take("vita")   # (... and out again at 1800, as LB)
	for v in range(1, VIEWS.size()):   # (tests: vitaviewN - R3 N times at frame 1200)
		if tries.has("vitaview%d" % v) and frames == 1200:
			for i in v: next_view()
	if tries.has("vitalog") and frames in [900, 1200, 1500, 1800] and exhibit.picture_image != null:   # (the game's own picture)
		exhibit.picture_image.save_png(str(main.userdata).path_join("vita_%d.png" % frames))
	if tries.has("vitalog") and frames % 300 == 0:
		print("vita: frame %d held %s stowed %s asleep %s picture %dx%d taken %d lit %.2f" % [frames, str(held), str(stowed), str(exhibit.asleep), exhibit.pic_w, exhibit.pic_h, exhibit.taken, lit])
		var cam: Camera3D = main.camera
		print("vita: at %s (camera %s, %.2f m) visible: hold %s, vita %s, parent %s (%s)" % [str(hold.global_position), str(cam.global_position), hold.global_position.distance_to(cam.global_position), str(hold.visible), str(visible), str(get_parent().name), get_parent().get_class()])
