# THE POCKET PC (owner 2026-12-18: "we could make the Pocket PC model we have into a third handheld device. GR++
# could do a trick where it expands to widescreen when playing it"): the third thing carried, with the iPad
# (ipad_carry.gd) and the Vita (vita.gd) - the handhelds' table on the void's landing (room6.gd) is its place; A
# looking at it there picks it up, and it is the visitor's from then on (the inventory: LB / RB walking move its highlight, Y brings it out).
# ITS HOME SCREEN lists its three games - Deflex and Hover Bovver 2 (pcvm: our ptc.dll in their folders, as the
# launcher sets them up - build\userdata\<id>) and Gridrunner++ (grpp_enhanced.exe, Frogacuda's enhanced port: patch
# 0004's museum link): stick / d-pad picks, A starts. In a game the pad is the game's but X (home), the left
# stick's click (away) and the right stick's (VIEWS). The two Pocket PC games are upright, the screen's own shape.
# GRIDRUNNER++ OPENS OUT: its picture is 16:9 with the old upright game in its middle 3:4 - started, the screen's
# sides slide out of the little machine to the whole widescreen (WIDE seconds), a glass wider than the device that
# carries it; home again, they slide back.
# Only the game on the screen runs; put away, it goes on unheard for KEEP s (as the iPad's), then closes.
# The model: tomkranis's "KPK" (Sketchfab, CC BY 4.0: res/credits.txt), made ready by tools/museum/cab_models.py
# pocketpc - an iPAQ's size (84 mm wide); its screen is the model's one flat quad. Missing: a grey slab.
# Tests: --x=ppclook (looked at on its table, A at 700), ppctake (picked up at 300), ppcgameN (game N started at
# 450: 0 Deflex, 1 Hover Bovver 2, 2 Gridrunner++), ppcviewN, ppcstow, ppcback, ppclog.
extends Node3D
const Paths := preload("res://paths.gd")
const Look := preload("res://look.gd")   # (its glb(): THE PACKED TEXTURES)

const Exhibit := preload("res://exhibit.gd")
const Starter := preload("res://starter.gd")
const Ui := preload("res://ui.gd")
const MODEL := "Museum/models/pocketpc/museum/kpk_3d_models_of_high_class.glb"
const BODY_W := 0.084                 # an iPAQ's width
const KEEP := 60.0                    # put away, the game stays on this long
const KEPT := 1 << 7 | 1 << 8 | 1 << 2   # not the game's: the sticks' clicks (away, the view), X (home)
const WIDE := 1.4                     # seconds: Gridrunner++'s sides out, and in
const BIG := 3.0                      # in the hands: this much bigger and further (the camera's near plane - vita.gd)
const VIEWS := ["Held", "Closer", "Filling the view"]
const HOME_SIZE := Vector2i(480, 640) # the home screen's picture (240 x 320, doubled)
const SHADER := """shader_type spatial;
render_mode unshaded, fog_disabled;
uniform sampler2D pic : source_color, filter_linear;
uniform float lit = 0.0;
uniform float crop = 1.0;      // how much of the picture's width shows (its middle)
void fragment() {
	vec2 uv = vec2(0.5 + (UV.x - 0.5) * crop, UV.y);
	ALBEDO = texture(pic, uv).rgb * lit;
}
"""
# The games: its name, its year, its program under build\, what it needs if that isn't there.
const GAMES := [
	["Deflex", "2002", "userdata/deflex/deflex.exe", "play it once from the launcher: it sets the game up"],
	["Hover Bovver 2", "2002", "userdata/hover_bovver_2/HoverBovver.exe", "play it once from the launcher: it sets the game up"],
	["Gridrunner++", "2002", "grpp/grpp_enhanced.exe", "build it (build.bat)"],
]
const IDS := ["deflex", "hover_bovver_2", "grpp"]

var main: Node
var home: Node                         # the room its table is in (room6.gd): seen with it while it lies there
var root := ""
var games: Array[Exhibit] = []
var ok: Array[bool] = []
var rest := Transform3D.IDENTITY       # on its table
var hold := Node3D.new()               # the model and its screen (moved: on the table, in the hands)
var glass := MeshInstance3D.new()      # the wide screen's black glass (behind the picture: seen as its rim)
var pic := MeshInstance3D.new()
var pic_mat := ShaderMaterial.new()
var screen_mid := Vector3(0, 0.012, 0) # the screen in the device's space (lying: +y its face, -z its top)
var screen_size := Vector2(0.058, 0.077)
var body_len := 0.135
var body: Node3D                       # the device's model (hidden while Gridrunner++ is opened out)
var body_top := 0.012                 # the model's highest point over its back (its edges stand over the screen)
var home_vp: SubViewport
var rows: Array[Label] = []
var bar: ColorRect
var sel := 0                           # the home screen's pick
var game := -1                         # the game on the screen (-1: the home screen)
var wide := 0.0                        # Gridrunner++'s sides, 0 in .. 1 out
var held := false
var stowed := false                    # carried, out of the hands (the inventory)
var let_go := false                    # (the A that picked it up: not the game's till the buttons are let go)
var was := 0                           # (last frame's buttons: the home screen's presses)
var stick_was := 0
var idle := 0.0
var view := 0
var lit := 0.0
var prompt := ""
var about := ""      # the tile whose text {Y} shows here (main.gd; "": none)
var frames := 0
var room_layer := 1
var hand_light := OmniLight3D.new()


func setup(main_: Node, home_: Node, root_: String, ud: String, port: int, at: Vector3, yaw: float) -> void:
	main = main_
	home = home_
	root = root_
	room_layer = home.VIS
	# (hanging in its column, upright, leaning back a little, bigger than life: room6.gd THE HANDHELDS' COLUMNS)
	rest = Transform3D((Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI / 2.0 - home.HAND_LEAN)).scaled(Vector3.ONE * home.HAND_SCALE), at)
	for i in GAMES.size():
		var ex := Exhibit.new(IDS[i], port + i, ud.path_join("pocketpc_" + IDS[i]))
		ex.program = GAMES[i][2]
		ex.read_thread = Exhibit.readers
		if i == 2: ex.program_args = PackedStringArray(["--window-size", "1280", "720"])
		ex.asleep = true
		games.append(ex)
		var there: bool = Starter.has(Paths.at("build").path_join(GAMES[i][2])) and (OS.get_name() != "Android" or main.have.ready(IDS[i]))
		ok.append(there)
		if there and i < 2 and OS.get_name() != "Android":   # (our newest ptc.dll in its folder: the launcher copies it at each start too)
			var folder: String = Paths.at("build").path_join(GAMES[i][2]).get_base_dir()
			var dll := Paths.at("build/pcvm/ptc.dll")
			if FileAccess.file_exists(dll) and FileAccess.get_modified_time(dll) != FileAccess.get_modified_time(folder.path_join("ptc.dll")):
				DirAccess.copy_absolute(dll, folder.path_join("ptc.dll"))
	add_child(hold)
	_build_body()
	_build_home()
	# the screen: the black glass (as wide as the picture gets, behind it), the picture over it
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.004, 0.004, 0.006)
	gm.roughness = 0.12
	var gq := QuadMesh.new()
	gq.size = Vector2(1, 1)
	glass.mesh = gq
	glass.material_override = gm
	glass.rotation.x = -PI / 2.0
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hold.add_child(glass)
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	pic.mesh = q
	pic.rotation.x = -PI / 2.0   # (facing up, its top to -z: the device's top)
	pic_mat.shader = Shader.new()
	pic_mat.shader.code = SHADER
	pic.material_override = pic_mat
	pic.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hold.add_child(pic)
	_shape_screen()
	hold.transform = rest
	_layers(hold, room_layer)
	# in the hands: a little light of its own on its body (the void is dark; on every layer - whichever the camera draws)
	hand_light.omni_range = 0.2
	hand_light.omni_attenuation = 1.0
	hand_light.light_color = Color(0.9, 0.92, 1.0)
	hand_light.light_specular = 0.2
	hand_light.position = Vector3(0, 0.12, 0.05)
	hand_light.layers = 0xFFFFF
	hand_light.light_energy = 0.0
	hold.add_child(hand_light)


# The model, lying: its back on y = 0, its screen up, its top to -z, its middle over the origin. (The model stands:
# 20 wide, its screen facing +z - laid back about x.) Its screen: the one flat quad - where the picture goes.
func _build_body() -> void:
	var path := Paths.at(MODEL)
	var made: Node3D = null
	if FileAccess.file_exists(path):
		made = Look.glb(path)
	if made == null:   # (no model: a slab of its size)
		var slab := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(BODY_W, 0.012, body_len)
		slab.mesh = bm
		slab.position.y = 0.006
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.55, 0.57, 0.6)
		m.metallic = 0.6
		m.roughness = 0.35
		slab.material_override = m
		hold.add_child(slab)
		body = slab
		return
	var lie := Node3D.new()
	hold.add_child(lie)
	body = lie
	lie.add_child(made)
	lie.basis = Basis(Vector3.RIGHT, -PI / 2.0)
	var box := AABB()
	var screen := AABB()
	var first := true
	for n in made.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var b := _within(mi, made) * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
		if mi.get_aabb().size.z < 0.01 or b.size.z < 0.01:   # (the screen: a flat quad, facing +z)
			screen = b
			mi.visible = false
	var k := BODY_W / box.size.x
	made.scale = Vector3(k, k, k)
	made.position = -Vector3(box.get_center().x, box.get_center().y, box.position.z) * k   # (its back on the lying plane)
	body_len = box.size.y * k
	body_top = box.size.z * k
	if screen.size.x > 0.0:
		var c := (screen.get_center() - Vector3(box.get_center().x, box.get_center().y, box.position.z)) * k
		screen_mid = Vector3(c.x, c.z + 0.0004, -c.y)   # (stood up -> lying: its y to -z, its z to y)
		screen_size = Vector2(screen.size.x, screen.size.y) * k


# A node's transform in `top`'s space (not in the tree yet: by its parents).
func _within(n: Node3D, top: Node3D) -> Transform3D:
	var tr := Transform3D.IDENTITY
	while n != null and n != top:
		tr = n.transform * tr
		n = n.get_parent() as Node3D
	return tr


# The home screen: a small picture of its own (drawn when it changes) - a title bar, the three games, the one picked
# under a bar.
func _build_home() -> void:
	home_vp = SubViewport.new()
	home_vp.size = HOME_SIZE
	home_vp.disable_3d = true
	home_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(home_vp)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.09, 0.2)
	bg.size = Vector2(HOME_SIZE)
	home_vp.add_child(bg)
	var top := ColorRect.new()
	top.color = Color(0.08, 0.25, 0.6)
	top.size = Vector2(HOME_SIZE.x, 52)
	home_vp.add_child(top)
	var title := _text("Llamasoft", 30, Color(1, 1, 1), Vector2(16, 8))
	title.add_theme_font_override("font", Ui.weight(700))
	_text("Pocket PC", 22, Color(0.75, 0.85, 1.0), Vector2(HOME_SIZE.x - 136, 14))
	bar = ColorRect.new()
	bar.color = Color(0.95, 0.75, 0.2)
	bar.size = Vector2(HOME_SIZE.x - 24, 96)
	home_vp.add_child(bar)
	for i in GAMES.size():
		rows.append(_text(GAMES[i][0], 38, Color(1, 1, 1), Vector2(28, 96 + i * 120)))
		rows[i].add_theme_font_override("font", Ui.weight(600))
		_text(GAMES[i][1] if ok[i] else "not here yet", 22, Color(0.6, 0.72, 0.9), Vector2(30, 146 + i * 120))
	_text("Stick: pick    A: start", 22, Color(0.6, 0.72, 0.9), Vector2(28, HOME_SIZE.y - 108))
	_text("In a game  X: back here", 22, Color(0.6, 0.72, 0.9), Vector2(28, HOME_SIZE.y - 72))
	_home_pick()


func _text(text: String, size: int, colour: Color, at: Vector2) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", Ui.weight(500))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	l.position = at
	home_vp.add_child(l)
	return l


func _home_pick() -> void:
	bar.position = Vector2(12, 84 + sel * 120)
	for i in rows.size(): rows[i].add_theme_color_override("font_color", Color(0.05, 0.05, 0.1) if i == sel else Color(1, 1, 1))
	home_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


# The screen's shape now: the device's own, or (Gridrunner++) its sides out to 16:9 - the picture's middle 3:4 first.
func _shape_screen() -> void:
	var k := smoothstep(0.0, 1.0, wide)
	var w := lerpf(screen_size.x, screen_size.y * 16.0 / 9.0, k)
	pic.scale = Vector3(w, screen_size.y, 1.0)
	# (opening out, the wide glass rises over the device's highest point - its sides stood through the picture,
	# owner 2026-12-18: "the sides of the device overlap the image, let's hide them")
	var lift := maxf(0.0, body_top + 0.0008 - screen_mid.y) * smoothstep(0.0, 0.15, k)
	pic.position = screen_mid + Vector3(0, 0.0006 + lift, 0)
	glass.scale = Vector3(w + 0.004 * k, screen_size.y + 0.004 * k, 1.0)
	glass.position = screen_mid + Vector3(0, 0.0003 + lift, 0)
	glass.visible = k > 0.0
	if body != null: body.visible = k < 0.3   # (opened out: the device under it hidden - only the wide screen held)
	# (Gridrunner++'s picture: how much of its width shows - the screen's own shape of it, out to all of it)
	var own := (screen_size.x / screen_size.y) / (16.0 / 9.0)
	pic_mat.set_shader_parameter("crop", lerpf(own, 1.0, k) if game == 2 else 1.0)


func _layers(n: Node, mask: int) -> void:
	if n is VisualInstance3D and not n is Light3D: (n as VisualInstance3D).layers = mask
	for c in n.get_children(): _layers(c, mask)


func busy() -> bool:
	return held


func on_table() -> bool:
	return not held and not stowed


# Looked at on its table, near enough (within 10 degrees of the view's middle).
func _aimed(p: Vector3) -> bool:
	if not on_table() or not home.visible or home.busy(): return false
	var eye := p + Vector3(0, main.EYE, 0)
	var to := rest.origin - eye
	if to.length() > 2.2: return false
	var ahead := Vector3(-sin(main.yaw) * cos(main.pitch), sin(main.pitch), -cos(main.yaw) * cos(main.pitch))
	return ahead.dot(to.normalized()) > cos(deg_to_rad(10.0))


# A on its table: picked up - carried from now on.
func use(p: Vector3, _yaw: float, _pitch: float) -> bool:
	if not _aimed(p): return false
	main.inventory.carry(self)
	_take()
	return true


func _take() -> void:
	held = true
	stowed = false
	let_go = true
	idle = 0.0
	_layers(hold, room_layer | 1)
	main._begin_move(0.6)


# L3 / E in the hands (or B on the home screen): into the pocket.
func put_down() -> void:
	if held: main.inventory.put_away(self)


# The inventory's (inventory.gd): into the hands where the visitor stands, coming up from below the view.
func inv_take_out() -> bool:
	var cam: Camera3D = main.camera
	hold.global_transform = Transform3D(cam.global_transform.basis.scaled(Vector3.ONE * BIG),
			cam.global_position + cam.global_transform.basis * Vector3(0, -0.6 * BIG, -0.3 * BIG))
	hold.visible = true
	_take()
	return true


func inv_put_away() -> void:
	held = false
	stowed = true
	hold.visible = false
	main._begin_move(0.6)


func inv_icon() -> String:
	return "pocketpc"


func next_view() -> void:
	view = (view + 1) % VIEWS.size()
	main._say(VIEWS[view], 1.5)


# A game onto the screen (-1: the home screen - the game closed).
func start(i: int) -> void:
	if i == game: return
	if game >= 0 and not games[game].asleep: games[game].sleep()
	game = i
	lit = 0.0
	if i >= 0:
		if not ok[i]:
			main._say("%s: not here yet - %s" % [GAMES[i][0], GAMES[i][3]], 3.0)
			game = -1
			return
		games[i].wake()


func title() -> String:
	return "its home screen" if game < 0 else str(GAMES[game][0])


# Where it is held, in the camera's space (its screen to the eye, its top up), BIG times as far and as big. With
# Gridrunner++'s sides out, a little further off: the wide glass in the view.
func _hold_at() -> Transform3D:
	var face := Basis(Vector3.RIGHT, PI / 2.0)   # (its screen, +y, to the eye; its top, -z, up)
	var out := 1.0 + 0.45 * smoothstep(0.0, 1.0, wide)
	var at := Vector3(0, -0.01, -0.24 * out)
	match view:
		0: face = Basis(Vector3.RIGHT, deg_to_rad(-8)) * face
		1: at = Vector3(0, 0.0, -0.17 * out)
		2:   # (the whole machine the view's height - or, opened out, its wide screen the view's width)
			var cam: Camera3D = main.camera
			var vs: Vector2 = main.view_size()
			var th := tan(deg_to_rad(cam.fov) / 2.0)
			var tw := th * vs.x / maxf(1.0, vs.y)
			var d_tall := (body_len / 2.0) / th + 0.02
			# (opened out: the wide screen fills the view - owner 2026-12-20, Gridrunner++: "when we zoom to maximum
			# level, we lose the top of the screen in the crop". The screen sits above the device's middle and nearer
			# than it: the view is centred on the screen and measured to its face. Device -> camera: (x, -z, y).)
			var k := smoothstep(0.0, 1.0, wide)
			var sc: Vector3 = pic.position
			var d_fill := maxf((screen_size.y * 16.0 / 9.0 / 2.0) / tw, (screen_size.y / 2.0) / th) + sc.y
			at = Vector3(-sc.x * k, sc.z * k, -lerpf(d_tall, d_fill, k))
	return Transform3D(face.scaled(Vector3.ONE * BIG), at * BIG)


func update(delta: float, pad: Array, hz: float) -> void:
	frames += 1
	_tests()
	# on its table, it is seen with its room; in the hands, everywhere
	hold.visible = held or (not stowed and home.visible)
	var target: Transform3D = home.afloat(rest, 0)
	if held: target = main.hold_frame() * _hold_at()
	if held or not stowed:
		hold.global_transform = hold.global_transform.interpolate_with(target, 1.0 - exp(-12.0 * delta))
	if not held and not stowed and hold.global_transform.origin.distance_to(target.origin) < 0.003: hold.global_transform = target
	# its game: on while held, then KEEP s more; unheard when not in the hands
	idle = 0.0 if held else idle + delta
	if game >= 0 and not held and idle > KEEP: start(-1)
	var buttons: int = pad[0]
	if buttons == 0: let_go = false
	var its := held and not let_go
	var pressed: int = (buttons & ~was) if its else 0
	was = buttons
	if game < 0 and its:   # the home screen: stick / d-pad picks, A starts, B away
		var axes: Array = pad[1]
		var dir := 0
		# (the axes come as the link's, -32767 .. 32767: read as -1 .. 1 any drift of the stick held the pick, and the
		# d-pad's presses were never seen - owner 2026-12-18: "the dpad does not work on the menu")
		if (buttons & (1 << 11)) != 0 or int(axes[1]) < -20000: dir = -1
		elif (buttons & (1 << 12)) != 0 or int(axes[1]) > 20000: dir = 1
		if dir != 0 and stick_was == 0:
			sel = posmod(sel + dir, GAMES.size())
			_home_pick()
		stick_was = dir
		if (pressed & 1) != 0:
			start(sel)
			let_go = true   # (that A: not the game's)
		elif (pressed & 2) != 0: put_down()
	elif game >= 0 and its and (pressed & (1 << 2)) != 0:   # X: home
		start(-1)
	if game >= 0:
		var ex := games[game]
		ex.poll()
		ex.volume = 255 if held else 0
		ex.send_tick((buttons & ~KEPT) if its else 0, pad[1] if its else [0, 0, 0, 0, 0, 0], its, hz)
		if ex.lost:
			ex.lost = false
			start(-1)
		else: ex.take(held)
	var showing: bool = game >= 0 and games[game].pic_w > 0
	if game < 0: pic_mat.set_shader_parameter("pic", home_vp.get_texture())
	elif showing: pic_mat.set_shader_parameter("pic", games[game].picture)
	lit = move_toward(lit, 1.0 if game < 0 or showing else 0.0, delta * 3.0)
	pic_mat.set_shader_parameter("lit", lit)
	# Gridrunner++: its sides out once its pictures come, in again at home
	wide = move_toward(wide, 1.0 if game == 2 and showing and held else 0.0, delta / WIDE)
	_shape_screen()
	hand_light.light_energy = move_toward(hand_light.light_energy, 0.5 if held else 0.0, delta * 2.0)
	hand_light.visible = hand_light.light_energy > 0.0
	prompt = ""
	about = IDS[sel] if held and game < 0 else ""
	if held:
		var next: String = VIEWS[(view + 1) % VIEWS.size()]
		if game < 0: prompt = "The Pocket PC\n{STICK} Pick a game\n{A} Start\n{R3} %s\n{B}{LEAVE} In your pocket" % next
		else: prompt = "The Pocket PC: %s%s\n{X} Its home screen\n{R3} %s\n{LEAVE} In your pocket" % [GAMES[game][0], "" if showing else " is starting...", next]
	elif _aimed(main.player_pos):
		prompt = "The Pocket PC\n{A} Pick it up"


func _tests() -> void:
	var tries: PackedStringArray = main.tries
	if tries.has("ppctake") and frames == 300:   # (tests: picked up at frame 300, as if A at its table)
		main.inventory.carry(self)
		_take()
	for g in GAMES.size():   # (ppcgameN: game N started at 450)
		if tries.has("ppcgame%d" % g) and frames == 450:
			sel = g
			_home_pick()
			start(g)
	if tries.has("ppcstow") and frames == 1500 and held: main.inventory.put_away(self)   # (... away at 1500, as L3)
	if tries.has("ppcback") and frames == 1800 and stowed: main.inventory.take("pocketpc")   # (... and out again at 1800, as Y)
	if tries.has("ppclook") and frames == 120:   # (tests: stood before its table, looking down at it ...)
		var st: Array = home.hand_stand(0)
		main.player_pos = st[0]
		main.yaw = st[1]
		main.pitch = st[2]
	if tries.has("ppclook") and frames == 700:   # (... and A at 700, through the aim: use())
		print("pocketpc: aimed %s, picked up %s, prompt '%s'" % [str(_aimed(main.player_pos)), str(use(main.player_pos, main.yaw, main.pitch)), prompt])
	for v in range(1, VIEWS.size()):   # (ppcviewN: R3 N times at frame 500)
		if tries.has("ppcview%d" % v) and frames == 500:
			for i in v: next_view()
	if tries.has("ppclog") and frames % 300 == 0:
		print("pocketpc: frame %d held %s stowed %s game %d (%s) wide %.2f lit %.2f screen %s at %s" % [frames, str(held), str(stowed), game,
				"-" if game < 0 else "%dx%d, %d pictures" % [games[game].pic_w, games[game].pic_h, games[game].taken], wide, lit, str(screen_size), str(screen_mid)])


func close() -> void:
	for ex in games: ex.close()


func state_text() -> String:
	return "the Pocket PC: %s%s" % [title(), " (held)" if held else " (in the pocket)" if stowed else " (on its table)"]
