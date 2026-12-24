# THE iPAD (owner 2026-12-18: on the handhelds' table on the void's landing, room6.gd, with the Pocket PC and the
# Vita - "an area designed just for them"; before: on a side table by Space Giraffe's sofa, and Revolution's drum
# before that): the iPad (ipad.gd, the museum's spike 4) lying on the table, its screen up, lighting its place
# softly (room6.gd's table lamp: on while it lies there). A (E, or a click) looking at it picks it up. Once picked
# up it is the visitor's for good (owner 2026-12-17: back on the table was confusing): L3 / E or B on the home screen
# put it in the pocket (the inventory, inventory.gd - a small iPad in the screen's corner), Y (highlighted there: LB / RB) brings it back into
# the hands wherever one is. Held out in the void, the void goes cheap (room6.gd THE CHEAP VOID). Its own node, a
# child of main: drawn on room6.gd's layers on its table, on layer 1 as well once picked up.
extends Node3D

const Ipad := preload("res://ipad.gd")
const HOLD := Vector3(0, -0.015, -0.34)   # the iPad before the eyes (ipad_stand.gd's)
# R3 / Tab in the hands: how it is held (owner 2026-12-17) - as it was, a little closer and higher, the whole iPad the
# view's height; turned for a landscape game a little tighter.
const VIEWS := ["Held", "Closer", "Filling the view"]
const KEEP := 60.0                    # in the pocket, the iPad's game stays on this long

var main: Node
var room6: Node
var ipad
var hold := Node3D.new()
var rest := Transform3D.IDENTITY      # on its table
var room_layer := 1
var held := false
var stowed := false                   # carried, out of the hands
var let_go := false                   # (the A / RB that picked it up: not the iPad's till the buttons are let go)
var view := 0
var idle := 0.0
var eye := Vector3.ZERO               # where it was taken: the view held there while it is in the hands
var eye_yaw := 0.0
var prompt := ""
var about := ""      # the tile whose text {Y} shows here (main.gd; "": none)
var frames := 0
var was_b := false


# `at`: the table's top under the iPad's middle; `yaw`: which way its top points (as a Node3D's rotation.y).
func setup(main_: Node, room6_: Node, root: String, ud: String, at: Vector3, yaw: float) -> void:
	main = main_
	room6 = room6_
	room_layer = room6.VIS
	add_child(hold)
	ipad = Ipad.new()
	hold.add_child(ipad)
	ipad.setup(root, ud)
	ipad.sel = 1                      # (Gridrunner picked first)
	ipad._place_ring()
	var k: float = room6.HAND_SCALE   # (bigger on the table: room6.gd)
	# (hanging in its column, upright, leaning back a little: room6.gd THE HANDHELDS' COLUMNS)
	rest = Transform3D((Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -float(room6.HAND_LEAN))).scaled(Vector3.ONE * k), at)
	hold.transform = rest
	_layers(hold, room_layer)


func _layers(n: Node, mask: int) -> void:
	if n is VisualInstance3D and not n is Light3D: (n as VisualInstance3D).layers = mask
	for c in n.get_children(): _layers(c, mask)


func busy() -> bool:
	return held


func on_table() -> bool:
	return not held and not stowed


# The view while it is in the hands: held where it was taken.
func pose() -> Array:
	return [eye, eye_yaw, -0.12]


# Standing near its table and looking at it (within 12 degrees of the view's middle).
func _aimed(p: Vector3) -> bool:
	if not on_table() or not room6.visible or room6.seated() or room6.busy(): return false
	var e: Vector3 = p + Vector3(0, main.EYE, 0)
	var to := rest.origin - e
	if Vector2(to.x, to.z).length() > 1.9: return false
	var ahead := Vector3(-sin(main.yaw) * cos(main.pitch), sin(main.pitch), -cos(main.yaw) * cos(main.pitch))
	return ahead.dot(to.normalized()) > cos(deg_to_rad(12.0))


# A (E, a click) looking at it on its table: picked up.
func use(p: Vector3, _yaw: float, _pitch: float) -> bool:
	if not _aimed(p): return false
	_pick_up()
	return true


func _pick_up() -> void:
	held = true
	let_go = true
	_note_eye()
	main.inventory.carry(self)
	_layers(hold, room_layer | 1)
	main._begin_move(0.6)


func _note_eye() -> void:
	eye = room6.seat_eye() if room6.seated() else main.player_pos + Vector3(0, main.EYE, 0)
	eye_yaw = main.yaw


# L3 / E (or B on the home screen) in the hands: into the pocket (a game on it goes on, unheard, for KEEP s).
func put_down() -> void:
	if held: main.inventory.put_away(self)


# The inventory's (inventory.gd): into the hands where the visitor stands - coming up from below the view.
func inv_take_out() -> bool:
	held = true
	stowed = false
	let_go = true
	_note_eye()
	_layers(hold, room_layer | 1)
	hold.global_transform = Transform3D(Basis(Vector3.UP, eye_yaw) * Basis(Vector3.RIGHT, -1.2),
			eye + Vector3(0, -0.55, 0) + Basis(Vector3.UP, eye_yaw) * Vector3(0, 0, -0.3))
	hold.visible = true
	main._begin_move(0.6)
	return true


# Out of the hands, into the inventory: it disappears (a game on it goes on, unheard, as one put down: KEEP).
func inv_put_away() -> void:
	held = false
	stowed = true
	hold.visible = false
	main._begin_move(0.6)


func inv_icon() -> String:
	return "ipad"


# R3 / Tab in the hands: the next way of holding it.
func next_view() -> void:
	view = (view + 1) % VIEWS.size()
	main._say(VIEWS[view], 1.5)


# Where it is held, in the camera's space (VIEWS): portrait, or turned for a landscape game (ipad.turn, 0..1).
func _hold_at() -> Transform3D:
	var at := _hold_flat()
	if main.vr != null: at.origin *= main.vr.HOLD_K   # (no nearer than two eyes like)
	return at


func _hold_flat() -> Transform3D:
	var lk := smoothstep(0.0, 1.0, ipad.turn)
	match view:
		1:
			return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-4)), Vector3(0, 0.01, lerpf(-0.27, -0.235, lk)))
		2:   # (the whole iPad the view's height: its long side, or turned its short one - nearer still)
			var t := tan(deg_to_rad((main.camera as Camera3D).fov) / 2.0)
			var h := lerpf(Ipad.BODY.y, Ipad.BODY.x, lk)
			return Transform3D(Basis.IDENTITY, Vector3(0, 0, -(h / 2.0) / t - Ipad.THICK))
	return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-8)), HOLD * Vector3(1, 1, lerpf(1.0, 0.86, lk)))


# Its picture now (room6.gd: the table's light in the game's colour); null on the home screen.
func screen_image() -> Image:
	if ipad.playing() and ipad.exhibit.taken > 0: return ipad.exhibit.picture_image
	return null


# ------------------------------------------------------------------------------------------------- every frame

func update(delta: float, pad: Array, fade: float) -> void:
	frames += 1
	_tests()
	# on its table it is seen with its room; in the hands, everywhere; away, nowhere
	hold.visible = held or (not stowed and room6.visible)
	# in the pocket, its game stays on for KEEP s, or until another game is played (owner 2026-12-16); then the home
	# screen (the picture), waiting for a pick
	if held or not ipad.playing(): idle = 0.0
	else: idle += delta
	if ipad.playing() and not held and (idle > KEEP or _playing_elsewhere()): ipad.home()
	if held:
		var target: Transform3D = main.hold_frame() * _hold_at()
		hold.global_transform = _ease_to(target, delta)
	elif not stowed:
		var afloat: Transform3D = room6.afloat(rest, 1)
		hold.global_transform = _ease_to(afloat, delta)
		if hold.global_transform.origin.distance_to(afloat.origin) < 0.002: hold.global_transform = afloat
	var buttons: int = pad[0]
	if buttons == 0: let_go = false
	var its := held and not let_go
	# B on the home screen: put it down (in a game B is the game's)
	var b: bool = its and not ipad.playing() and (buttons & 2) != 0
	if b and not was_b: put_down()
	was_b = b
	ipad.volume = 1.0 if held else 0.0 if stowed else fade
	if hold.visible or held or stowed: ipad.step(delta, buttons if its else 0, pad[1] if its else [0, 0, 0, 0, 0, 0], held)
	_prompt()


# A step of the way to `to` (its size too: the table shows it bigger - room6.gd HAND_SCALE).
func _ease_to(to: Transform3D, delta: float) -> Transform3D:
	var t := hold.global_transform.interpolate_with(to, 1.0 - exp(-10.0 * delta))
	return Transform3D(Basis(t.basis.get_rotation_quaternion()).scaled(t.basis.get_scale()), t.origin)


# Another game played in the museum (a screen, a pad, a seat).
func _playing_elsewhere() -> bool:
	if main.play != main.Play.NONE: return true
	if main.vita != null and main.vita.busy(): return true
	if main.pocketpc != null and main.pocketpc.busy(): return true
	for r in [main.room2, main.room3, main.room4, main.room5, main.room6, main.room7]:
		if r != null and r.busy(): return true
	return false


func _prompt() -> void:
	prompt = ""
	about = ipad.GAMES[ipad.sel][0] if held and not ipad.playing() else ""
	if held:
		var next: String = VIEWS[(view + 1) % VIEWS.size()]
		if ipad.playing(): prompt = "The iPad: %s\n{X} Home\n{R3} %s\n{LEAVE} In your pocket" % [ipad.title(), next]
		else: prompt = "The iPad\n{STICK} Pick a game\n{A} Start\n{R3} %s\n{B}{LEAVE} In your pocket" % next
	elif _aimed(main.player_pos):
		prompt = "The iPad\n{A} Pick it up" + ("\n%s is on" % ipad.title() if ipad.playing() else "")


func _tests() -> void:
	var tries: PackedStringArray = main.tries
	if (tries.has("ipadup") or tries.has("ipadstow")) and frames == 400:   # (tests: stood at the handhelds' table, the iPad picked up)
		var st: Array = room6.hand_stand(1)
		main.player_pos = st[0]
		main.yaw = st[1]
		main.pitch = st[2]
		print("ipadup: picked up %s" % str(use(main.player_pos, main.yaw, main.pitch)))
	for v in range(1, VIEWS.size()):   # (tests: --x=ipadup,ipadviewN - R3 N times at 500; with ipadgameG game G started at 450)
		if tries.has("ipadview%d" % v) and frames == 500:
			for k in v: next_view()
			print("ipadview: %s" % VIEWS[view])
	for g in 9:
		if tries.has("ipadgame%d" % g) and frames == 450: ipad.start(g)
	if tries.has("ipaddown") and frames == 900:   # (tests: L3 at 900 - in the pocket, not on the table)
		put_down()
		print("ipaddown: held %s, in the pocket %s, on its table %s" % [str(held), str(stowed), str(on_table())])
	# (tests: --x=ipadstow - picked up at 400, Y at 520: away; walked onto the catwalk; Y at 760: in the hands there)
	if tries.has("ipadstow"):
		if frames == 520: print("ipadstow: away %s, held %s stowed %s" % [str(main.inventory.cycle()), str(held), str(stowed)])
		if frames > 560 and frames < 700: main.player_pos = Vector3(room6.cx, 0, lerpf(room6.c0 - 1.0, room6.c0 + 5.0, float(frames - 560) / 140.0))
		if frames == 640: print("ipadstow: inventory %s at %s, %d carried, in the hands %d, shown %s; prompt '%s'" % [str(main.inventory.size), str(main.inventory.position), main.inventory.items.size(), main.inventory.current, str(main.inventory.is_visible_in_tree()), main.prompt.text])
		if frames == 760: print("ipadstow: out %s, held %s stowed %s at %s" % [str(main.inventory.cycle()), str(held), str(stowed), str(main.player_pos)])


func close() -> void:
	ipad.close()


func state_text() -> String:
	return "the iPad: %s%s" % [ipad.title(), " (held)" if held else " (in the pocket)" if stowed else " (on its table)"]
