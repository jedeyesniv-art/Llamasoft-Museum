# THE HAUNTED CABINET (owner 2026-12-18: "Polybius is a haunted arcade game, and I want to see if we can morph from 2D
# in the Arcade to be fully inside the game world using its VR mode"): the arcade's Polybius, run in its VR MODE from the
# start (owner: "VR mode from the start" - a running game can't switch, so the warp lands mid-level), the museum its
# headset (vr_game.gd kind "polybius"), its head held at CAB_HEAD - the eye picture on the cabinet's screen.
#   CAB       played at the cabinet: the view further back than the other cabinets', leaning forward from standing
#   WARP_IN   INTO_AFTER s into play: the view leans into the screen until it fills the view, the room's lamps going
#             down round it (no swirl since 2026-12-19: "make the world just fade away"), the rest of the picture
#             comes in round the glass and the head moves from CAB_HEAD to PLAY_HEAD (behind the ship) - then the museum is no
#             longer drawn at all (the viewport's 3D off: no rooms, lights, films), only the game
#   INSIDE    the game the whole view, the pad its own. L3 / E: PAUSE
#   PAUSE     the game's own pause pressed (Start: vr_game.gd); free flight through its world - left stick
#             along the look, right stick the look, LT / RT down / up - the game still drawing from that head. A / L3: BACK.
#   THE WAY OUT (owner 2026-12-26: "a long held back, like 4 seconds with the wobble to exit"), inside or paused: Back
#             held PULL_HOLD s (main.gd _leave_hold, whatever way out the visitor chose) - "POLYBIUS HAS YOU", the sides
#             of the picture warping more the longer it is held; let go, nothing; held to the end - WARP_OUT.
#             The keyboard (no Back to hold): E in the pause, PRESSES of them filling a hidden bar that falls when they stop.
#   BACK      the head eased back behind the ship (a warp's pulse), the game unpaused: INSIDE
#   WARP_OUT  sucked out violently - the picture torn in from its sides and shrunk back into the cabinet's screen, the
#             view pulled back to where it stood; the game unpaused and played on at the cabinet (owner: "Back at the
#             cabinet, still playing"); free of it: no warp again until the cabinet is left
# Everything from the cabinet's own screen and front: it works wherever the cabinet is put (owner: "we should move this
# cab when we do the visual overhaul later, so this effect should work no matter where we put the cabinet").
# Tests: --x=warp24,arcade2,haunt (a scripted visit: pause, fly, presses, back, the way out; shots haunt_*.png in the
# userdata).
extends Node

const VrGame := preload("res://vr_game.gd")
const Ui := preload("res://ui.gd")
const INTO_AFTER := 5.0             # s of play at the cabinet before the warp (owner: 30 - "5 seconds for testing")
const WARP_IN_TIME := 2.6
const WARP_OUT_TIME := 2.2
const BACK_TIME := 0.7
const PULL_HOLD := 4.0              # s of Back held: out
const PRESSES := 7                  # the keyboard's E presses in the pause that fill the bar
const DECAY_AFTER := 0.7            # s after a press before the bar starts to fall ...
const DECAY := 0.22                 # ... this much a second
const FLY_SPEED := 2.5              # the pause's flight, the game's metres a second (the stick right over)
const GAME_FOV := 72.0              # the eye picture's height, degrees (as the museum's own view)
# The heads, in the game's space (its standing space: the holodeck spike's head was 1.2 up, level)
const CAB_HEAD := Vector3(0, 1.2, 0)
const CAB_PITCH := -0.4
const PLAY_HEAD := Vector3(0, 1.2, 0)
const PLAY_PITCH := -0.4   # (was -0.12, the holodeck spike's: in play the ship at the view's bottom edge, its HUD mid-view - 2026-12-18 runs)
# The view at the cabinet (owner: "start further back so we can see more of the cabinet, but like we're leaning forward
# to play from standing"): this far in front of the screen's middle (along the floor) and this high off the floor
const LEAN_OUT := 0.62
const LEAN_EYE := 1.52

const SHADER := """shader_type canvas_item;
uniform sampler2D pic : source_color, filter_linear;
uniform float fade = 0.0;    // over the room: 0 .. 1
uniform float warp = 0.0;    // the way in / back: a swirl and streaks out from the middle
uniform float suck = 0.0;    // being pulled out: the sides dragged to the middle, torn, split
uniform float t = 0.0;
uniform float aspect = 1.7778;
void fragment() {
	vec2 c = UV - 0.5;
	float r = length(c * vec2(aspect, 1.0));
	float a = warp * warp * 3.2 * r + suck * suck * 0.9 * sin(t * 9.0) * r;
	vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * c;
	q *= 1.0 - warp * 0.55 * (1.0 - r);
	float side = smoothstep(0.12, 0.5, abs(c.x));
	float s = suck * side;
	q.x *= 1.0 - s * 0.55 * (0.85 + 0.15 * sin(t * 31.0 + c.y * 47.0));
	q.y += s * 0.07 * sin(t * 19.0 + c.x * 33.0) + s * 0.03 * sin(t * 61.0 + c.y * 90.0);
	float blur = warp * 0.4 + s * 0.3;
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 10; i++) {
		float f = float(i) / 9.0;
		sum += texture(pic, q * (1.0 - blur * f) + 0.5).rgb;
	}
	vec3 col = sum / 10.0;
	col.r = mix(col.r, texture(pic, q * (1.0 + s * 0.05) + 0.5).r, s);
	col.b = mix(col.b, texture(pic, q * (1.0 - s * 0.05) + 0.5).b, s);
	col *= 1.0 + warp * 1.2 + s * 0.8;
	col = mix(col, col * vec3(1.25, 0.55, 1.35), s * 0.6);
	col *= 1.0 - s * 0.6 * smoothstep(0.38, 0.5, abs(c.x));
	COLOR = vec4(col, fade);
}
"""

enum {CAB, WARP_IN, INSIDE, PAUSE, BACK, WARP_OUT}

var arcade: Node3D
var main: Node
var cab                             # (arcade.gd's Cab)
var vr: VrGame
var state := CAB
var st := 0.0                       # s in this state
var play_t := 0.0                   # s played at the cabinet (pictures coming)
var free := false                   # broken out: no warp again until the cabinet is left
var bar := 0.0                      # the hidden bar (0 .. 1)
var since_press := 99.0
var kick := 0.0                     # a press's jolt
var fly := Transform3D()            # the head in the pause's flight (the game's space)
var head := Transform3D()           # the head sent now
var back_from := Transform3D()
var layer := CanvasLayer.new()
var full := TextureRect.new()
var words := Label.new()
var mat := ShaderMaterial.new()
var prev := 0
var clock := 0.0


func _init(arcade_: Node3D, cab_, port: int, ud: String) -> void:
	arcade = arcade_
	main = arcade_.main
	cab = cab_
	vr = VrGame.new(main, "polybius_arcade", port, ud, -1, false, "polybius")
	vr.fov_override = GAME_FOV
	head = _cab_head()


func _ready() -> void:
	layer.layer = -1   # (over the museum's 3D, under its prompts)
	add_child(layer)
	var sh := Shader.new()
	sh.code = SHADER
	mat.shader = sh
	full.material = mat
	full.set_anchors_preset(Control.PRESET_FULL_RECT)
	full.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	full.stretch_mode = TextureRect.STRETCH_SCALE
	full.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full.visible = false
	layer.add_child(full)
	words.text = "POLYBIUS HAS YOU"
	words.set_anchors_preset(Control.PRESET_FULL_RECT)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.add_theme_font_override("font", Ui.weight(800))
	words.add_theme_font_size_override("font_size", 84)
	words.add_theme_color_override("font_color", Color(1.0, 0.16, 0.12))
	words.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	words.add_theme_constant_override("outline_size", 14)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.modulate.a = 0.0
	layer.add_child(words)


func _cab_head() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, CAB_PITCH), CAB_HEAD)


func _play_head() -> Transform3D:   # (with the right stick's look)
	return Transform3D(Basis(Vector3.UP, look.x) * Basis(Vector3.RIGHT, PLAY_PITCH + look.y), PLAY_HEAD)


# THE LOOK IN PLAY (owner 2026-12-19: "always allow look on right stick too, to sell the illusion of being inside that
# world"): inside, the right stick turns the head - the game gets no right stick (it plays on the left stick and the
# buttons); let go, it drifts back behind the ship.
var look := Vector2.ZERO            # (yaw, pitch) from the play head
const LOOK_YAW := 1.3
const LOOK_PITCH := 0.8
func _look(delta: float, pad: Array) -> Array:
	var ax: Array = (pad[1] as Array).duplicate()
	var r: Vector2 = main.stick(Vector2(float(ax[2]), float(ax[3])) / 32767.0)
	if r != Vector2.ZERO:
		look.x = clampf(look.x - r.x * 1.8 * main.look_pad * delta, -LOOK_YAW, LOOK_YAW)
		look.y = clampf(look.y + r.y * 1.3 * main.look_pad * delta * (1.0 if main.invert_pad else -1.0), -LOOK_PITCH, LOOK_PITCH)
	else:
		look = look.lerp(Vector2.ZERO, minf(1.0, delta * 1.6))
	ax[2] = 0
	ax[3] = 0
	return [pad[0], ax]


func _go(s: int) -> void:
	state = s
	st = 0.0
	if s == INSIDE or s == PAUSE: _world(false)
	elif s == CAB or s == WARP_OUT: _world(true)
	print("haunt: %s" % ["at the cabinet", "the warp in", "inside", "paused (flying)", "back behind the ship", "sucked out"][s])


# The museum drawn or not (inside: only the game - no rooms, lights or films drawn).
func _world(on: bool) -> void:
	main.get_viewport().disable_3d = not on


func inside() -> bool:
	return state != CAB


# ------------------------------------------------------------------------------------------------- the view

# The room's view: [position, yaw, pitch] (arcade.gd pose(), in the room: its floor at lv).
func pose() -> Array:
	var lean := _lean_pose()
	var fill := _fill_pose()
	match state:
		WARP_IN:
			var k := smoothstep(0.0, 0.75, st / WARP_IN_TIME)
			k = k * k * (3.0 - 2.0 * k)
			return _mix(lean, fill, k)
		INSIDE, PAUSE, BACK:
			return fill
		WARP_OUT:
			return _mix(fill, lean, smoothstep(0.25, 1.0, st / WARP_OUT_TIME))
	return lean


func _mix(a: Array, b: Array, k: float) -> Array:
	return [(a[0] as Vector3).lerp(b[0], k), lerp_angle(a[1], b[1], k), lerpf(a[2], b[2], k)]


func _lv() -> Vector3:
	return Vector3(0, arcade.room8.lv, 0)


func _lean_pose() -> Array:
	var s: Vector3 = cab.screen.origin
	var f: Vector3 = cab.front()
	var eye := Vector3(s.x, LEAN_EYE, s.z) + f * LEAN_OUT
	var to := s - eye
	return [eye + _lv(), atan2(-to.x, -to.z), atan2(to.y, Vector2(to.x, to.z).length())]


# On the screen's own axis, as far out as the picture fills the view's height (the overlay then takes its place).
func _fill_pose() -> Array:
	var n: Vector3 = cab.screen.basis.z
	var h: float = cab.screen_w / cab.aspect
	var d := h / 2.0 / tan(deg_to_rad(main.camera.fov) / 2.0)
	return [cab.screen.origin + n * d + _lv(), atan2(n.x, n.z), -asin(clampf(n.y, -1.0, 1.0))]


# ------------------------------------------------------------------------------------------------- the pad

func _pause() -> void:
	if vr.exhibit.taken <= 0: return
	vr.pause_to_look()
	fly = head
	look = Vector2.ZERO
	_go(PAUSE)


func _play_on() -> void:
	back_from = fly
	bar = 0.0
	_go(BACK)


# The pad's L3 (arcade.pause): the pause, and out of it again.
func l3() -> void:
	if state == INSIDE: _pause()
	elif state == PAUSE: _play_on()


# Back held to its end (arcade.pull_out): sucked out.
func pull_out() -> void:
	if state != INSIDE and state != PAUSE and state != BACK: return
	vr.resume()
	_go(WARP_OUT)


# Back being held (0 .. 1): the pull.
func _pull() -> float:
	return Ui.leave_k if state == INSIDE or state == PAUSE or state == BACK else 0.0


# The keyboard's E (arcade.step_back): true when it was ours (not leaving the cabinet).
func step_back() -> bool:
	match state:
		CAB: return false
		INSIDE: _pause()
		PAUSE:
			bar = minf(1.0, bar + 1.0 / PRESSES)
			since_press = 0.0
			kick = 1.0
			words.modulate.a = 1.0
			print("haunt: POLYBIUS HAS YOU (%d of %d)" % [int(round(bar * PRESSES)), PRESSES])
	return true


func prompt() -> String:
	match state:
		CAB: return "Polybius" + ("" if vr.exhibit.taken > 0 else ": starting...") + "\n{LEAVE} Close"
		INSIDE: return "Polybius\n{RSTICK} Look about\n{L3} Pause" + ("" if Ui.keyboard else "\n{HOLD_BACK} Get out")
		PAUSE: return "Polybius: paused\n{STICK} Fly\n{RSTICK} Look\n{LT}{RT} Down / up\n{A} Play on\n{HOLD_BACK:E} Get out"
	return ""


# ------------------------------------------------------------------------------------------------- every frame

func update(delta: float, played: bool, pad: Array) -> void:
	clock += delta
	st += delta
	if not played and state != CAB: _reset()
	if not played: free = false
	if _scripted(): pad = _script_pad(pad)
	var buttons: int = pad[0]
	var a_now := (buttons & 1) != 0 and (prev & 1) == 0
	prev = buttons
	match state:
		CAB:
			head = _cab_head()
			if played and vr.exhibit.taken > 0: play_t += delta
			if played and vr.exhibit.taken > 0 and main.tries.has("arcsave"): arcade._save_start(cab)   # (tests: its start's pace)
			if not played: play_t = 0.0
			if played and not free and main.vr == null and play_t >= (30.0 if main.tries.has("hauntlate") else INTO_AFTER):
				_go(WARP_IN)
		WARP_IN:
			pad = _look(delta, pad)
			var k := smoothstep(0.45, 1.0, st / WARP_IN_TIME)
			head = _cab_head().interpolate_with(_play_head(), k)
			if st >= WARP_IN_TIME: _go(INSIDE)
		INSIDE:
			pad = _look(delta, pad)
			head = _play_head()
		PAUSE:
			_fly(delta, pad)
			head = fly
			if a_now: _play_on()
			since_press += delta
			if since_press > DECAY_AFTER: bar = maxf(0.0, bar - DECAY * delta)
			if bar >= 0.999:
				vr.resume()
				_go(WARP_OUT)
		BACK:
			var k := smoothstep(0.0, 1.0, st / BACK_TIME)
			head = back_from.interpolate_with(_play_head(), k)
			look = Vector2.ZERO
			if st >= BACK_TIME:
				vr.resume()
				_go(INSIDE)
		WARP_OUT:
			var k := smoothstep(0.0, 0.6, st / WARP_OUT_TIME)
			head = _play_head().interpolate_with(_cab_head(), k)
			if st >= WARP_OUT_TIME:
				free = true
				bar = 0.0
				_go(CAB)
	kick = move_toward(kick, 0.0, delta * 2.5)
	vr.head_override = head
	var run: bool = played and not main.tries.has("hauntnogame")   # (tests: the view at the cabinet, the game left off)
	vr.played = run
	vr.update(delta, run, pad)
	vr.exhibit.volume = 255 if played else 0
	_overlay(delta)


# The pause's flight: the left stick along the look, the right stick the look, the triggers down / up.
func _fly(delta: float, pad: Array) -> void:
	var ax: Array = pad[1]
	var v := func(i: int) -> float:
		var x := float(ax[i]) / 32767.0
		return 0.0 if absf(x) < 0.15 else x
	var yaw: float = -v.call(2) * 1.8 * delta
	var pitch: float = v.call(3) * 1.4 * delta * (1.0 if main.invert_pad else -1.0)
	var b := fly.basis
	b = Basis(Vector3.UP, yaw) * b
	b = b * Basis(Vector3.RIGHT, pitch)
	fly.basis = b.orthonormalized()
	var move: Vector3 = b * Vector3(v.call(0), 0.0, v.call(1))
	var lift: float = (maxf(0.0, float(ax[5]) / 32767.0) - maxf(0.0, float(ax[4]) / 32767.0))
	fly.origin += (move + Vector3(0, lift, 0)) * FLY_SPEED * delta


func _overlay(_delta: float) -> void:
	var fade := 0.0
	var warp := 0.0
	var suck := 0.0
	match state:
		WARP_IN:
			var u := st / WARP_IN_TIME
			# (THE WORLD FADES AWAY - owner 2026-12-19: "I don't think we need the warp into 3d, are we able to make the
			# world just fade away as we pull into the VR play position?": the room's lamps go down as the view pulls in
			# (arcade.gd dim) - the screen, lit by itself, stays. No swirl.)
			# THROUGH THE SCREEN (owner 2026-12-19: "very obvious black bars at the side of the screen in the handover ...
			# we just want to feel like we pull in through the screen like an effect in an old movie, and the world beyond
			# has been 3D all along"): the glass turns into a window first (arcade.gd portal: the picture by place on the
			# view - the same picture in the same place as the overlay), then the room round it gives way to the game's
			# world as the view pulls in - no dark sides.
			fade = smoothstep(0.22, 0.68, u)
		INSIDE:
			fade = 1.0
			suck = _pull() * 0.85
		PAUSE:
			fade = 1.0
			suck = clampf(maxf(bar, _pull()) * 0.85 + kick * 0.25, 0.0, 1.0)
		BACK:
			fade = 1.0
			suck = _pull() * 0.85
			warp = sin(PI * clampf(st / BACK_TIME, 0.0, 1.0)) * 0.6
		WARP_OUT:
			var u := st / WARP_OUT_TIME
			fade = 1.0 - smoothstep(0.35, 0.7, u)
			suck = 1.0
			warp = smoothstep(0.1, 0.5, u)
	var dim := 0.0   # (the room's lamps: down as the view pulls in, up again as it is thrown out)
	match state:
		WARP_IN: dim = smoothstep(0.05, 0.6, st / WARP_IN_TIME)
		INSIDE, PAUSE, BACK: dim = 1.0
		WARP_OUT: dim = 1.0 - smoothstep(0.4, 1.0, st / WARP_OUT_TIME)
	arcade.dim = dim
	var portal := 0.0   # (the glass a window onto the game's world: arcade.gd's screen shader)
	match state:
		WARP_IN: portal = smoothstep(0.0, 0.22, st / WARP_IN_TIME)
		INSIDE, PAUSE, BACK: portal = 1.0
		WARP_OUT: portal = 1.0 - smoothstep(0.75, 1.0, st / WARP_OUT_TIME)
	cab.mat.set_shader_parameter("portal", portal)
	full.visible = fade > 0.0
	if full.visible:
		full.texture = vr.exhibit.picture
		var size: Vector2 = main.view_size()
		mat.set_shader_parameter("pic", vr.exhibit.picture)
		mat.set_shader_parameter("fade", fade)
		mat.set_shader_parameter("warp", warp)
		mat.set_shader_parameter("suck", suck)
		mat.set_shader_parameter("t", clock)
		mat.set_shader_parameter("aspect", size.x / maxf(1.0, size.y))
	# the words: while Back is held and on each press, flickering, fading; shaken by the pull
	if _pull() > 0.0: words.modulate.a = 1.0
	elif state == CAB or state == WARP_IN: words.modulate.a = 0.0
	else: words.modulate.a = move_toward(words.modulate.a, 0.0, _delta / 1.4)
	var px := int(main.view_size().y * 0.085)
	if words.get_theme_font_size("font_size") != px: words.add_theme_font_size_override("font_size", px)   # (set anew, the label is laid out anew)
	if words.modulate.a > 0.0:
		var j := 4.0 + 18.0 * maxf(bar, _pull())
		words.position = Vector2(randf_range(-j, j), randf_range(-j, j))
		words.self_modulate.a = 0.7 + 0.3 * randf()


func _reset() -> void:
	if vr.looking: vr.looking = false
	bar = 0.0
	kick = 0.0
	play_t = 0.0
	full.visible = false
	words.modulate.a = 0.0
	head = _cab_head()
	look = Vector2.ZERO
	_go(CAB)


func close() -> void:
	_world(true)
	vr.close()


func state_text() -> String:
	return "%s [%s, bar %.2f]" % [vr.state_text(), ["cab", "warp in", "inside", "pause", "back", "warp out"][state], bar]


# ------------------------------------------------------------------------------------------------- tests

# --x=haunt: from the moment it is inside - paused at 4 s, flown 4.5-7.5, three presses 9-10 (left to decay), A at 13
# (back), paused at 16, seven presses from 17 (out); shots of the view at each stage (haunt_*.png in the userdata).
var _shots := {}
var _in_at := -1.0
func _scripted() -> bool:
	return main.tries.has("haunt")


func _script_pad(pad: Array) -> Array:
	var buttons: int = pad[0]
	var axes: Array = (pad[1] as Array).duplicate()
	if state == CAB and play_t > 3.0 and not free: _shot("haunt_cab")
	if state == CAB and main.tries.has("hauntlate") and play_t > 2.0 and fmod(play_t, 1.5) < 0.2: buttons |= 1   # (into a level)
	if state == CAB and main.tries.has("hauntlate") and play_t > 26.0: _shot("haunt_cab_play")
	if state == WARP_IN and st > WARP_IN_TIME * 0.25: _shot("haunt_window")
	if state == WARP_IN and st > WARP_IN_TIME * 0.4: _shot("haunt_lean")
	if state == WARP_IN and st > WARP_IN_TIME * 0.55: _shot("haunt_through")
	if state == WARP_IN and st > WARP_IN_TIME * 0.75: _shot("haunt_morph")
	if state == WARP_OUT and st > WARP_OUT_TIME * 0.3: _shot("haunt_out_mid")
	if free and state == CAB and play_t > 0.0: _shot_later("haunt_out", 2.0)
	if state == INSIDE and _in_at < 0.0: _in_at = clock
	if _in_at < 0.0: return pad
	var t := clock - _in_at
	if t > 2.0: _shot("haunt_inside")
	if t > 2.2 and t < 3.4: axes[2] = 20000   # (the look: turned right)
	if t > 3.3: _shot("haunt_look")
	if t < 4.0 and main.tries.has("hauntlate") and fmod(t, 0.5) < 0.1: buttons |= 1
	if _at(t, 4.0): step_back()
	if t > 4.5 and t < 7.5:
		axes[1] = -20000
		axes[2] = 9000
	if t > 8.0: _shot("haunt_flown")
	for i in 3:
		if _at(t, 9.0 + i * 0.35): step_back()
	if t > 9.8: _shot("haunt_three")
	if t > 13.0 and t < 13.2: buttons |= 1
	if t > 14.0: _shot("haunt_back")
	if _at(t, 16.0): step_back()
	for i in PRESSES:
		if _at(t, 17.0 + i * 0.3): step_back()
	if t > 18.6: _shot("haunt_six")
	_last_t = t
	return [buttons, axes]


var _last_t := -1.0
func _at(t: float, when: float) -> bool:   # (crossed `when` this frame)
	return _last_t < when and t >= when


var _later := {}
func _shot_later(name: String, after: float) -> void:
	if not _later.has(name): _later[name] = clock + after
	elif clock >= _later[name]: _shot(name)


func _shot(name: String) -> void:
	if _shots.has(name): return
	_shots[name] = true
	var img := main.get_viewport().get_texture().get_image()
	img.save_png(str(main.userdata).path_join(name + ".png"))
	if vr.exhibit.picture_image != null:
		vr.exhibit.picture_image.save_png(str(main.userdata).path_join(name + "_game.png"))
	print("haunt: shot %s (%s)" % [name, state_text()])
