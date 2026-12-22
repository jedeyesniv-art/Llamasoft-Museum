# THE READER (owner 2026-12-20: "if we click on an article, our camera zooms in to view it full size. We can then have
# freelook controls to push in and look at the article. In this state, the LT and RT can control our height. The
# freelook should be contained to a cone around the article so the user doesn't fly away and can't look away from the
# page too far. L3 will give normal control back like our games. We should keep this as a plan to view any other
# articles or text we add ... When viewing a page we should gently increase the brightness of the page to help with
# reading and fade it back when leaving the view").
#
# ANY ARTICLE: a room hangs its pages, then main.reader.add(node, size, materials) - node: the article's middle, its +z
# out of the page (hung on a wall: upright); size: the article's whole face in metres; materials: the pages' own
# (StandardMaterial3D with emission - the light it is given while read). Walking, looking at one from up to REACH
# away: A (E, a click) reads it - the view goes to where the whole article fills it, then floats free:
#   the left stick (WASD) moves the way one looks - push in, pull out, to the side; the mouse wheel pushes in / out;
#   LT / RT (C / Space) down / up; the right stick (the mouse) looks round - never more than LOOK from straight at it;
#   L3 (E, Esc) back to walking.
# The eye is kept in a cone out from the article: from NEAR in front of the page to a little past where it first stood,
# sideways and up / down over the article's whole face, and SPREAD a metre further for each metre out. Its moves go
# slower near the page (as fine as one needs to read a line). The pages' light comes up over FADE and goes back down
# when left.
extends Node

const NEAR := 0.18       # the eye's closest to the page (the camera sees from 0.1)
const BACK := 1.15       # ... and its furthest: this much past where the whole article fills the view
const SPREAD := 0.3      # the cone: past the article's edges, this much further for each metre out
const LOOK := 0.6        # the look's turn from straight at the article, at most (each way; radians)
const REACH := 9.0       # an article is read from this far at most
const BRIGHT := 0.6      # the pages' own light, added while read (to their emission's energy)
const FADE := 1.2        # ... coming up / going down over this many seconds
const PROMPT_SECS := 6.0 # the controls' line, then it fades

var main: Node
var items: Array = []    # {node, size, mats, base, level}
var cur := -1
var off := Vector3.ZERO  # the eye, in the article's own space (x right, y up, z out of the page)
var dyaw := 0.0          # the look, turned from straight at the article
var dpitch := 0.0
var far := 1.0           # where the whole article fills the view
var since := 0.0         # seconds read
var mouse := Vector2.ZERO
var wheel := 0.0
var prompt := ""


# reach: read from this far (a small one: from near).
func add(node: Node3D, size: Vector2, mats: Array, reach := REACH) -> int:
	var base: Array = []
	for m in mats: base.append((m as StandardMaterial3D).emission_energy_multiplier)
	items.append({"node": node, "size": size, "mats": mats, "base": base, "level": 0.0, "scale": 1.0, "dirty": true, "reach": reach})
	return items.size() - 1


# An article's own light with its room's (main.gd: the hall's placards go down with its lamps): its emission's base
# times k (the light added while read is not scaled: a page read is lit to read).
func set_scale(i: int, k: float) -> void:
	if absf(items[i].scale - k) < 0.002: return
	items[i].scale = k
	items[i].dirty = true


func busy() -> bool:
	return cur >= 0


# The article looked at (from, along dir: the eye), or -1.
func aimed(from: Vector3, dir: Vector3) -> int:
	var best := -1
	var best_t := REACH
	for i in items.size():
		var it: Dictionary = items[i]
		if not (it.node as Node3D).is_visible_in_tree(): continue   # (another room's)
		var tr: Transform3D = (it.node as Node3D).global_transform
		var n := tr.basis.z.normalized()
		var den := dir.dot(n)
		if den > -0.1: continue   # (its back, or edge on)
		var t := (tr.origin - from).dot(n) / den
		if t <= 0.0 or t > best_t or t > it.reach: continue
		var at := tr.affine_inverse() * (from + dir * t)
		var half: Vector2 = it.size / 2.0
		var edge := 0.3 if it.reach >= REACH else 0.12
		if absf(at.x) <= half.x + edge and absf(at.y) <= half.y + edge:
			best = i
			best_t = t
	return best


func open(i: int) -> void:
	cur = i
	far = _fit(items[i].size)
	off = Vector3(0, 0, far)
	dyaw = 0.0
	dpitch = 0.0
	since = 0.0
	mouse = Vector2.ZERO
	wheel = 0.0
	main._begin_move(1.0)


func close() -> void:
	if cur < 0: return
	cur = -1
	prompt = ""
	main._begin_move(1.0)


# How far out the whole article fills the view (a little margin round it).
func _fit(size: Vector2) -> float:
	var view: Vector2 = main.get_viewport().get_visible_rect().size
	var aspect := view.x / maxf(1.0, view.y)
	var th := tan(deg_to_rad(main.view_fov()) / 2.0)
	return maxf(size.y / 2.0 / th, size.x / 2.0 / (th * aspect)) * 1.08


# Where the view belongs: [position, yaw, pitch] (an upright article: its turn is the view's).
func pose() -> Array:
	var tr: Transform3D = (items[cur].node as Node3D).global_transform
	var n := tr.basis.z
	return [tr * off, atan2(n.x, n.z) + dyaw, dpitch]


# The mouse's moves and wheel while reading (main.gd _unhandled_input).
func mouse_moved(rel: Vector2) -> void:
	mouse += rel


func wheel_turned(clicks: float) -> void:
	wheel += clicks


# One frame of the pad and the keys while reading (main.gd _walk; L3 / E are main's: close).
func step(d: int, delta: float) -> void:
	since += delta
	var move := Vector2.ZERO
	var look := Vector2.ZERO
	var rise := 0.0
	if d >= 0:
		move = Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), Input.get_joy_axis(d, JOY_AXIS_LEFT_Y))
		if move.length() < 0.18: move = Vector2.ZERO
		look = Vector2(Input.get_joy_axis(d, JOY_AXIS_RIGHT_X), Input.get_joy_axis(d, JOY_AXIS_RIGHT_Y))
		if look.length() < 0.15: look = Vector2.ZERO
		rise = _trigger(d, JOY_AXIS_TRIGGER_RIGHT) - _trigger(d, JOY_AXIS_TRIGGER_LEFT)
	if Input.is_key_pressed(KEY_W): move.y -= 1.0
	if Input.is_key_pressed(KEY_S): move.y += 1.0
	if Input.is_key_pressed(KEY_A): move.x -= 1.0
	if Input.is_key_pressed(KEY_D): move.x += 1.0
	if Input.is_key_pressed(KEY_SPACE): rise += 1.0
	if Input.is_key_pressed(KEY_C): rise -= 1.0
	if move.length() > 1.0: move = move.normalized()
	rise = clampf(rise, -1.0, 1.0)
	# the look (the pad's up / down the owner's way round, as walking)
	dyaw -= look.x * 1.6 * delta + mouse.x * 0.0022
	dpitch += look.y * 1.2 * delta * (1.0 if main.invert_pad else -1.0) - mouse.y * 0.0022 * (-1.0 if main.invert_mouse else 1.0)
	mouse = Vector2.ZERO
	dyaw = clampf(dyaw, -LOOK, LOOK)
	dpitch = clampf(dpitch, -LOOK, LOOK)
	# the moves: the way one looks; slower near the page
	var speed := clampf(off.z * 0.9, 0.25, 2.5)
	var b := Basis.from_euler(Vector3(dpitch, dyaw, 0))
	off += (b * Vector3(1, 0, 0) * move.x + b * Vector3(0, 0, 1) * move.y) * speed * delta
	off += b * Vector3(0, 0, -1) * wheel * maxf(0.06, off.z * 0.12)
	wheel = 0.0
	off.y += rise * speed * delta
	_keep_in()
	var fade := clampf((since - PROMPT_SECS) / 2.0, 0.0, 1.0)
	prompt = "" if fade >= 1.0 else "{STICK} Move, push in\n{LT}{RT} Down / up\n{L3} Close"


func _trigger(d: int, axis: JoyAxis) -> float:
	return clampf((Input.get_joy_axis(d, axis) - 0.05) / 0.9, 0.0, 1.0)


# The eye kept in the article's cone.
func _keep_in() -> void:
	var half: Vector2 = items[cur].size / 2.0
	off.z = clampf(off.z, NEAR, far * BACK)
	var lim := half + Vector2.ONE * off.z * SPREAD
	off.x = clampf(off.x, -lim.x, lim.x)
	off.y = clampf(off.y, -lim.y, lim.y)


# Tests (main.gd --x=readN[_X_Y_Z]): the eye put straight at a place in the article's space.
func test_at(at: Vector3) -> void:
	off = at
	_keep_in()


# The pages' light: up while read, back down after.
func _process(delta: float) -> void:
	for i in items.size():
		var it: Dictionary = items[i]
		var to := 1.0 if i == cur else 0.0
		if it.level == to and not it.dirty: continue
		it.dirty = false
		it.level = move_toward(it.level, to, delta / FADE)
		var k := smoothstep(0.0, 1.0, it.level)
		for j in it.mats.size():
			(it.mats[j] as StandardMaterial3D).emission_energy_multiplier = it.base[j] * it.scale + BRIGHT * k
