# vr.gd - THE MUSEUM IN A HEADSET (a trial of the hall 2026-12-23, the whole museum the same day - owner: "implement it
# as best we can, and let users tell us of any issues"; no headset here: seen only as two simulated views. MUSEUM.md
# section 16 THE MUSEUM IN VR). The launcher's "Walk the museum in VR", or museum_vr.bat: Godot's --xr-mode on (its
# stereo shaders and OpenXR - neither is there in the ordinary museum) and --x=vr. The head looks.
#   THE HEAD    main.gd's camera stays, one eye in the middle, and is no longer drawn from: what the visitor faces,
#               where a step goes and what is near all come from it as before. This moves the headset's origin so that
#               the visitor's own head is where that camera belongs; a step taken in the real room is one in the museum.
#   COMFORT     nothing moves the view but the visitor. The right stick turns by STEP degrees (or smoothly); walking is
#               slower, the edges of the view darkened meanwhile; a seat, a game's own view, a warp: a blink to black
#               and there; a head put through a wall: dark. The way in (the labyrinth's dolly) is left out, Polybius
#               stays on its cabinet (haunt.gd). The menu's Options > VR headset.
#   PLAYING     a wall's game from its mark, standing, as one would (R3: the seats up in the air, as the flat museum
#               has); a small screen never nearer than CLOSE.
#   THE WORDS   prompts, menus, the guide book, texts and documents: all of the flat museum's 2D drawn on one panel
#               hung in front, which comes along when the head has turned away from it (to_page: a place in the room on it).
#   THE WINDOWS a doorway that shows another place by a second camera (portal.gdshader, room7.gd, neon_half.gd): one
#               camera an eye (window).
#   THE GAMES' OWN HEADSETS (vr_game.gd): their one eye's picture put where the head was that it was drawn for.
#   THE HANDS   a headset's controllers are a pad (PAD): sticks, triggers, A B X Y as they are; the grips LB / RB; the
#               menu button Start, held Back; both grips and Y / X: Start / Back (a controller with no menu button).
# R3 while walking, or the headset's own recentre: stand here, at a standing height if one sits.
# Tests, no headset needed: --x=vrsim (Godot's phone VR: two views, a still head), vrcheck (the sums, the hands),
# vrshot_<frame> (both eyes' pictures -> <userdata>/vr_left.png, vr_right.png), vrwalk (forward from frame 300), vrbig
# (a headset's pixels), vrtour / vrtour2 / vrtour3 / vrtour4 (the hall and the menus; every warp; the seats and the handhelds; the VR games: a
# picture and the card's time of each), vrscale (3D resolution 70 %).
extends Node3D

const STEP := 30.0             # a turn, degrees
const WALK_K := 0.6            # of the flat museum's walking speed
const BLINK := 0.14            # seconds to black, and as long back
const JUMP := 0.6              # metres in a frame: not a step
const PANEL_W := 2.6
const PANEL_AT := 2.0
const PROMPT_K := 2.0          # the prompts' size on the panel
const PAGE := Vector2(1920, 1080)
const CLOSE := 0.55            # metres: a screen no nearer to the eyes
const HOLD_K := 1.7            # the iPad held this much further off than before a flat screen
const PAD := 14                # the hands' pad (its number among Godot's joypads: none real has it)
const OFFER_SECS := 25.0       # Continue offered this long

const HOOD := """
shader_type spatial;
render_mode unshaded, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float black = 0.0;
uniform float edge = 0.0;
varying vec3 dir;
void vertex() { dir = VERTEX; }
void fragment() {
	float off = 1.0 - smoothstep(0.62, 0.9, -normalize(dir).z);
	ALBEDO = vec3(0.0);
	ALPHA = max(black, edge * off);
}
"""
const PANEL := """
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled, blend_premul_alpha;
uniform sampler2D page : source_color, filter_linear, repeat_disable;
void fragment() {
	vec4 c = texture(page, UV);
	ALBEDO = c.rgb;
	ALPHA = c.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
"""

var main: Node
var on := false                # a headset (or the tests' two views) is being drawn
var sim := false
var iface: XRInterface
var origin: XROrigin3D
var eye: XRCamera3D
var page: SubViewport          # the 2D's own picture
var panel: MeshInstance3D
var body := 0.0                # the way the visitor's body faces (yaw); the head's own on top
var held := Vector3.ZERO       # the head's place in the real room that stands for main's camera
var lift := 0.0                # a sitting visitor stood up by this
var _hood: ShaderMaterial
var _owner := ""               # who has the view (_who); another: a blink
var _first := true
var _wall := 0.0               # the head in a wall
var _was := Vector3.ZERO
var _placed := Vector3.INF     # the visitor's feet when the view was last placed
var _dark := 0.0
var _blink := false            # going dark: the view stays where it was until it is
var _settled := false
var _side := false             # the stick is over (one turn a push)
var _edge := 0.0
var _panel_yaw := 0.0
var _panel_going := false
var _hand := {}                # the hands' pad: what was sent last
var _hand_on := false
var _menu_t := -1.0            # the menu button held this long (-1: up)
var _tap := 0.0
var _started := 0.0
var _r3 := true


static func wanted(tries: PackedStringArray) -> bool:
	return tries.has("vr") or tries.has("vrsim")


# Asked for, and no headset answers: said at once, before the museum is built. True: the museum ends.
static func missing(tries: PackedStringArray, quiet: bool) -> bool:
	if not tries.has("vr") or tries.has("vrsim"): return false
	var x := XRServer.find_interface("OpenXR")
	if x != null and (x.is_initialized() or x.initialize()): return false
	print("vr: no headset")
	if not quiet:
		OS.alert("No VR headset was found.\n\nStart your headset's own software first (SteamVR, Meta Quest Link, ...) and put the headset on, then start this again from the launcher.\n\nSteam Link, or any headset that uses SteamVR: if it still isn't found, open SteamVR's Settings on the PC, turn Advanced Settings on, and under OpenXR choose SteamVR as the OpenXR runtime.", "Llamasoft Museum")
	return true


func setup(main_: Node) -> void:
	main = main_
	sim = main.tries.has("vrsim")
	iface = XRServer.find_interface("Native mobile" if sim else "OpenXR")
	if iface == null or not (iface.is_initialized() or iface.initialize()):
		print("vr: no headset")
		get_tree().quit()
		return
	on = true
	XRServer.primary_interface = iface
	origin = XROrigin3D.new()
	add_child(origin)
	eye = XRCamera3D.new()
	eye.near = 0.05
	eye.far = main.camera.far
	eye.fov = 120.0   # (the headset has its own; this one is what main.gd takes as in view)
	eye.cull_mask = main.camera.cull_mask
	origin.add_child(eye)
	origin.current = true
	eye.make_current()
	get_viewport().use_xr = true
	if iface is OpenXRInterface:
		var x := iface as OpenXRInterface
		x.session_begun.connect(func() -> void: _settled = false)
		x.session_focussed.connect(func() -> void: _settled = false)
		x.pose_recentered.connect(func() -> void: _settled = false)
		x.session_loss_pending.connect(func() -> void: get_tree().quit())
		x.instance_exiting.connect(func() -> void: get_tree().quit())
	iface.set_play_area_mode(XRInterface.XR_PLAY_AREA_ROOMSCALE)   # (the floor is the floor)
	print("vr: %s, %s a view, %.0f Hz" % [iface.get_name(), str(iface.get_render_target_size()), hz()])
	print("vr: headset %s" % str(iface.get_system_info()))   # (for a visitor's report: userdata\logs\museum.log)
	RenderingServer.frame_pre_draw.connect(_before_draw)
	_build()


func _build() -> void:
	var ball := SphereMesh.new()
	ball.radius = 0.4
	ball.height = 0.8
	_hood = ShaderMaterial.new()
	_hood.shader = Shader.new()
	_hood.shader.code = HOOD
	_hood.render_priority = 127
	var hood := MeshInstance3D.new()
	hood.mesh = ball
	hood.material_override = _hood
	hood.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	hood.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eye.add_child(hood)
	page = SubViewport.new()
	page.size = Vector2i(PAGE)
	page.transparent_bg = true
	page.disable_3d = true
	page.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(page)
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = PANEL
	m.set_shader_parameter("page", page.get_texture())
	m.render_priority = 126
	var q := QuadMesh.new()
	q.size = Vector2(PANEL_W, PANEL_W * 9.0 / 16.0)
	panel = MeshInstance3D.new()
	panel.mesh = q
	panel.material_override = m
	panel.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(panel)


# The flat museum's 2D onto the panel's page (main.gd, once it has made all of it).
func take_words() -> void:
	if not on: return
	main.controls_card.vr = true
	for c in main.find_children("*", "CanvasLayer", true, false):
		if c.get_viewport() == get_viewport(): c.reparent(page)   # (not a game's own picture's)


func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton and e.device != PAD: _hand_on = false   # (a real pad taken up)
	if on: page.push_input(e, true)   # (the prompts tell the keyboard from the pad by it)


func hz() -> float:
	var r: float = (iface as OpenXRInterface).display_refresh_rate if iface is OpenXRInterface else 0.0
	return r if r >= 30.0 else 90.0


# After the menu's graphics settings (main.gd apply_graphics): what a headset cannot have, or must.
func settings() -> void:
	if not on: return
	var vp := get_viewport()
	vp.use_taa = false
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	if main.tries.has("vrscale"): vp.scaling_3d_scale = 0.7
	if vp.msaa_3d == Viewport.MSAA_DISABLED and not main.tries.has("nomsaa"): vp.msaa_3d = Viewport.MSAA_2X


# ------------------------------------------------------------------------------------------------------ the head

static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)


static func yaw_of(b: Basis) -> float:
	var f := -b.z
	if Vector2(f.x, f.z).length() < 0.15: f = b.y * (1.0 if f.y < 0.0 else -1.0)   # (looking straight down / up: the head's top)
	return atan2(-f.x, -f.z)


func _head() -> Transform3D:
	return eye.transform


func _world(v: Vector3) -> Vector3:
	return v.rotated(Vector3.UP, body)


# The visitor stands here, facing the way the museum does.
func _settle(yaw: float) -> void:
	var h := _head()
	held = h.origin
	body = wrapf(yaw - yaw_of(h.basis), -PI, PI)


# Before main.gd's walk: its look is the head's, its feet follow the visitor's.
func before_walk(d: int) -> void:
	if not on: return
	var h := _head()
	if not _settled and (sim or h.origin != Vector3.ZERO):
		_settled = true
		_settle(main.yaw)
		lift = main.EYE - h.origin.y if h.origin.y < 1.4 else 0.0
		_panel_yaw = main.yaw
	if _placed.is_finite() and _flat(main.player_pos - _placed).length() > JUMP: _blink = true   # (put somewhere else - a warp: its way to face is main.yaw, kept until the view is there)
	_wall = 0.0
	if not _blink:   # (the look is the head's whoever has the view; the feet are theirs only on the walk)
		main.yaw = wrapf(body + yaw_of(h.basis), -PI, PI)
		main.pitch = clampf(asin(clampf(-h.basis.z.y, -1.0, 1.0)), -1.4, 1.4)
		if _free():
			var to: Vector3 = main.player_pos + _world(_flat(h.origin - held))
			if main._allowed(to):
				main.player_pos = to
				held = h.origin
			else: _wall = clampf((_flat(h.origin - held).length() - 0.12) / 0.2, 0.0, 0.95)   # (the head in a wall)
			var r3 := d >= 0 and Input.is_joy_button_pressed(d, JOY_BUTTON_RIGHT_STICK)
			if r3 and not _r3: _settled = false
			_r3 = r3


# The visitor on their own feet, no game or article having the view.
func _free() -> bool:
	return _owner == ""


# Who has the view (main.gd _target_pose, the same order); "": the visitor.
func _who() -> String:
	if main.play != main.Play.NONE:
		return "play %d %d %s" % [main.play, main.seat, main.lawn.scene_lawn if main.play == main.Play.LAWN else ""]
	if main.reader.busy(): return "reader"
	if main.room2.busy(): return "box %d" % main.room2.cur
	if main.room4.busy(): return "zone"
	if main.room5.busy(): return "tunnel"
	if main.room6.busy(): return "void %d" % main.room6.spot
	if main.room7.busy(): return "tower"
	if main.room8.busy(): return "up there %s %s" % [main.room8.focus, main.room8.arcade.busy()]
	if main.ipad_carry.busy(): return "ipad"
	if main.room3.seated(): return "desk %d" % main.room3.at
	if main.room6.seated(): return "sofa"
	return ""


# The right stick (main.gd _look): a turn a push, about the head.
func turn(x: float, delta: float) -> void:
	var by := 0.0
	var step: int = main.menu.vr_turn
	if step == 0: by = 0.0 if absf(x) < 0.2 else x * 1.7 * delta
	elif absf(x) < 0.4: _side = false
	elif absf(x) > 0.7 and not _side:
		_side = true
		by = deg_to_rad(step) * signf(x)
	if by == 0.0: return
	var h := _head()
	held = Vector3(h.origin.x, held.y, h.origin.z)
	body = wrapf(body - by, -PI, PI)


# Through a door that leads elsewhere (main.gd portal_to): the same step, the same look, another place - no blink.
func through(turned: float) -> void:
	if not on: return
	body = wrapf(body + turned, -PI, PI)
	_panel_yaw = wrapf(_panel_yaw + turned, -PI, PI)
	_placed = main.player_pos
	_was = main.camera.position
	_put(main.camera.position)


# Where the view belongs, over main.gd's _target_pose.
func pose(to: Array) -> Array:
	if main.play == main.Play.SCREEN and main.seat == 0:
		var c: Vector3 = main.play_screen.centre()
		return [main.player_pos + Vector3(0, main.EYE, 0), main._yaw_to(main.player_pos, c), 0.0]
	if main.play == main.Play.LAWN and main.lawn.scene_lawn:
		return [main.LAWN_AT + Vector3(0, 6.5, 10.5) * (main.LAWN_CELL / 0.4), 0.0, 0.0]
	return to


# After main.gd's camera has its place: the headset's origin, the hood, the panel.
func place(delta: float) -> void:
	if not on: return
	var at: Vector3 = main.camera.position
	var key := _who()
	if _first:
		_first = false
		_owner = key
		_was = at
	if not _blink and (key != _owner or at.distance_to(_was) > JUMP): _blink = true
	_was = at
	_placed = main.player_pos
	_dark = move_toward(_dark, 1.0 if _blink else 0.0, delta / BLINK)
	if _blink and _dark >= 1.0:   # (dark: there, faced the right way)
		_blink = false
		_owner = key
		_settle(main.camera.rotation.y)
		_panel_yaw = main.camera.rotation.y
		if key != "" and absf(main.camera.rotation.x) > 0.9: main._say("Look up" if main.camera.rotation.x > 0.0 else "Look down", 4.0)   # (the flat museum turns the view there)
	if not _blink: _put(at)
	_hood.set_shader_parameter("black", 1.0 if main.room8.warming_up() else maxf(_dark, _wall))
	_hood.set_shader_parameter("edge", _edge if main.menu.vr_edges else 0.0)
	_edge = move_toward(_edge, 0.0, delta / 0.35)
	_hang(delta)


# The origin, for the visitor's head to be at `at`.
func _put(at: Vector3) -> void:
	var foot: float = main.player_pos.y + lift   # (standing: the real floor is the museum's)
	if not _free() and not (main.play == main.Play.SCREEN and main.seat == 0): foot = at.y - held.y
	origin.transform = Transform3D(Basis(Vector3.UP, body), Vector3(at.x, 0, at.z) - _world(_flat(held)) + Vector3(0, foot, 0))


# The distance between the visitor's eyes, metres (the headset's own; 64 mm until it says something likely).
func eyes_apart() -> float:
	var a := iface.get_transform_for_view(0, Transform3D()).origin
	var b := iface.get_transform_for_view(1, Transform3D()).origin
	var d := a.distance_to(b) / maxf(0.01, XRServer.world_scale)
	return d if d > 0.05 and d < 0.08 else 0.064


# Just before the drawing, after every room has said what the camera sees (its layers): the eyes the same.
func _before_draw() -> void:
	if not is_instance_valid(eye) or not is_instance_valid(main) or main.camera == null: return
	if eye.cull_mask != main.camera.cull_mask: eye.cull_mask = main.camera.cull_mask
	if eye.attributes != main.camera.attributes: eye.attributes = main.camera.attributes


# (room8.gd THE WARMING FRAMES: the eyes from where the camera was put, behind the black)
func warm() -> void:
	if on: origin.global_transform = main.camera.global_transform * _head().affine_inverse()


# --------------------------------------------------------------------------------- the windows, the held, the page

var _windows := {}             # a window's viewport -> [[viewport, camera] an eye]

# A window onto another place: `vp` and `cam`, the flat museum's own, are the left eye's; the right eye has its own
# pair. Once a frame while it is drawn, after the flat one's settings. `way`: this place -> the one seen.
func window(vp: SubViewport, cam: Camera3D, m: ShaderMaterial, part := 1.0, way := Transform3D()) -> void:
	if not on: return
	if not _windows.has(vp):
		var v2 := SubViewport.new()
		for p in ["use_hdr_2d", "transparent_bg", "msaa_3d", "positional_shadow_atlas_size", "own_world_3d", "world_3d"]: v2.set(p, vp.get(p))
		var c2 := Camera3D.new()
		c2.environment = cam.environment
		v2.add_child(c2)
		vp.get_parent().add_child(v2)
		m.set_shader_parameter("view_r", v2.get_texture())
		_windows[vp] = [[vp, cam], [v2, c2]]
	var px := iface.get_render_target_size() * part
	for i in 2:
		var v: SubViewport = _windows[vp][i][0]
		var c: Camera3D = _windows[vp][i][1]
		var p := iface.get_projection_for_view(i, px.x / maxf(1.0, px.y), 0.1, 1000.0)
		# (its half angles as tangents: left, right, bottom, top - a headset's are not even)
		var wide := 2.0 / p.x.x
		var tall := 2.0 / p.y.y
		var near: float = main.camera.near
		var size := Vector2i(maxi(64, int(px.y * wide / tall)), maxi(64, int(px.y)))
		if v.size != size: v.size = size
		v.scaling_3d_scale = clampf(get_viewport().scaling_3d_scale, 0.5, 1.0)
		c.cull_mask = cam.cull_mask
		c.global_transform = way * iface.get_transform_for_view(i, origin.global_transform)
		c.set_frustum(tall * near, Vector2(p.z.x * wide, p.z.y * tall) * 0.5 * near, near, main.camera.far)
	var twin: SubViewport = _windows[vp][1][0]
	twin.render_target_update_mode = SubViewport.UPDATE_ONCE   # (asked again every frame it is wanted)


# Where a held thing hangs from (the handhelds, before main.gd's camera in the flat museum): the visitor's head as it
# was when they took it up, turned only when they have turned away - not stuck to the face.
func hold_frame() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, _panel_yaw), origin.transform * held + Vector3(0, -0.1, 0))


# A place in the museum on the panel's page, seen from the head: [it is ahead, where].
func to_page(p: Vector3) -> Array:
	var from: Vector3 = (origin.transform * _head()).origin
	var inv := panel.global_transform.affine_inverse()
	var a := inv * from
	var b := inv * p
	if a.z <= 0.0 or b.z >= a.z - 0.05: return [false, Vector2.ZERO]
	var on_it := a.lerp(b, a.z / (a.z - b.z))
	var size := (panel.mesh as QuadMesh).size
	return [true, Vector2(0.5 + on_it.x / size.x, 0.5 - on_it.y / size.y) * PAGE]


# (main.gd _walk: the visitor walks at v m/s)
func walking(v: float, delta: float) -> void:
	if v > 0.2: _edge = move_toward(_edge, 0.85, delta / 0.12 + delta / 0.35)


# The panel: before the head, left where it hangs until the head has turned well away from it.
func _hang(delta: float) -> void:
	var h := origin.transform * _head()
	var y := yaw_of(h.basis)
	var off := absf(wrapf(y - _panel_yaw, -PI, PI))
	if off > deg_to_rad(32.0): _panel_going = true
	elif off < deg_to_rad(3.0): _panel_going = false
	if _panel_going: _panel_yaw = lerp_angle(_panel_yaw, y, minf(1.0, delta * 7.0))
	var whole: bool = main.menu.is_open or main.guide.is_open or main.about.is_open or main.controls_card.is_open or main._synth_host() != null
	var b := Basis(Vector3.UP, _panel_yaw)
	var side := Vector3.ZERO if whole else b * Vector3(0.55, 0.12, 0)   # (the prompts are its lower left: nearer the middle)
	panel.transform = Transform3D(b, h.origin + b * Vector3(0, -0.08, -PANEL_AT) + side)


# --------------------------------------------------------------------------------------------------- the hands

# The pads (main.gd joypads): the hands' first while they are what was last touched.
func pads(real: Array[int]) -> Array[int]:
	if not _hand_on: return real
	var all: Array[int] = [PAD]
	all.append_array(real)
	return all


static func _of(side: XRPositionalTracker, what: String, none: Variant) -> Variant:
	if side == null: return none
	var v: Variant = side.get_input(what)
	return v if v != null and typeof(v) == typeof(none) else none


# Both controllers -> the pad's sticks, triggers and buttons.
func _read_hands(delta: float) -> void:
	var l := XRServer.get_tracker("left_hand") as XRPositionalTracker
	var r := XRServer.get_tracker("right_hand") as XRPositionalTracker
	if l == null and r == null: return
	hands([_of(l, "primary", Vector2.ZERO), _of(l, "trigger", 0.0), _of(l, "grip", 0.0), _of(l, "ax_button", false), _of(l, "by_button", false), _of(l, "primary_click", false), _of(l, "menu_button", false)],
		[_of(r, "primary", Vector2.ZERO), _of(r, "trigger", 0.0), _of(r, "grip", 0.0), _of(r, "ax_button", false), _of(r, "by_button", false), _of(r, "primary_click", false), _of(r, "menu_button", false)], delta)


# A hand: [the stick (up +), the trigger, the grip, A / X, B / Y, the stick's click, the menu button].
func hands(l: Array, r: Array, delta: float) -> void:
	var both: bool = l[2] > 0.6 and r[2] > 0.6
	var chord: bool = both and (l[3] or l[4])
	var menu_down: bool = l[6] or r[6]
	var start: bool = both and l[4]
	var back: bool = both and l[3]
	if menu_down:
		_menu_t = maxf(0.0, _menu_t) + delta
		if _menu_t > 0.5: back = true
	else:
		if _menu_t >= 0.0 and _menu_t <= 0.5: _tap = 0.12   # (let go soon: Start, for a moment)
		_menu_t = -1.0
	_tap = maxf(0.0, _tap - delta)
	if _tap > 0.0: start = true
	_axis(JOY_AXIS_LEFT_X, l[0].x)
	_axis(JOY_AXIS_LEFT_Y, -l[0].y)
	_axis(JOY_AXIS_RIGHT_X, r[0].x)
	_axis(JOY_AXIS_RIGHT_Y, -r[0].y)
	_axis(JOY_AXIS_TRIGGER_LEFT, l[1])
	_axis(JOY_AXIS_TRIGGER_RIGHT, r[1])
	_button(JOY_BUTTON_LEFT_SHOULDER, l[2] > 0.6 and not both)
	_button(JOY_BUTTON_RIGHT_SHOULDER, r[2] > 0.6 and not both)
	_button(JOY_BUTTON_X, l[3] and not chord)
	_button(JOY_BUTTON_Y, l[4] and not chord)
	_button(JOY_BUTTON_A, r[3])
	_button(JOY_BUTTON_B, r[4])
	_button(JOY_BUTTON_LEFT_STICK, l[5])
	_button(JOY_BUTTON_RIGHT_STICK, r[5])
	_button(JOY_BUTTON_START, start)
	_button(JOY_BUTTON_BACK, back)


func _axis(a: JoyAxis, v: float) -> void:
	if absf(v - float(_hand.get("a%d" % a, 0.0))) < 0.004: return
	_hand["a%d" % a] = v
	if absf(v) > 0.3: _hand_on = true
	var e := InputEventJoypadMotion.new()
	e.device = PAD
	e.axis = a
	e.axis_value = v
	Input.parse_input_event(e)


func _button(b: JoyButton, now: bool) -> void:
	if now == bool(_hand.get("b%d" % b, false)): return
	_hand["b%d" % b] = now
	if now: _hand_on = true
	var e := InputEventJoypadButton.new()
	e.device = PAD
	e.button_index = b
	e.pressed = now
	e.pressure = 1.0 if now else 0.0
	Input.parse_input_event(e)


# Continue, with no way in to offer it: in the hall, at the start.
func offer_row(d: int, delta: float) -> String:
	var c = main.come_back
	if not on or c == null or c.offer.is_empty(): return ""
	_started += delta
	if _started > OFFER_SECS or main.player_pos.distance_to(main.ENTER_AT) > 4.0:
		c.offer = []
		return ""
	if (d >= 0 and Input.is_joy_button_pressed(d, JOY_BUTTON_X)) or Input.is_key_pressed(KEY_F):
		main.prev_buttons["x"] = true   # (the press is not one there too)
		c.go()
		return ""
	return c.row().strip_edges()


# ----------------------------------------------------------------------------------------------------- the tests

func _process(delta: float) -> void:
	if not on: return
	if not main.hands_off: _read_hands(delta)
	if main.frame_count % 30 == 0:   # (the headset has the pace, whatever the menu sets for a monitor)
		if DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED: DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		if not sim: Engine.max_fps = 0
	for x in main.tries:
		if (x as String).begins_with("vrshot_") and main.frame_count == int((x as String).substr(7)): _shoot()
	if sim and main.tries.has("vrbig"): iface.oversample = 2160.0 / maxf(1.0, DisplayServer.window_get_size().y)   # (a headset's pixels)
	for n in ["vrtour", "vrtour2", "vrtour3", "vrtour4", "vrtour5", "vrtour6"]:
		if main.tries.has(n): _tour()
	if main.tries.has("vrcheck") and main.frame_count == 150: _check()


# The tours: [name, what is done, for how many frames] - its picture and the graphics card's time at the end of each.
var _steps: Array = []
var _step := -1
var _step_t := 0
func _tour() -> void:
	if main.frame_count < 300: return
	if _steps.is_empty(): _steps = _tour_steps()
	_step_t -= 1
	if _step_t == 10:
		var vp := get_viewport().get_viewport_rid()
		print("vr tour: %s - gpu %.2f ms, cpu %.2f, %.0f fps, at %.1f, %.1f, %.1f facing %.2f, eye %s, owner '%s', dark %.2f" % [_steps[_step][0], RenderingServer.viewport_get_measured_render_time_gpu(vp),
			RenderingServer.viewport_get_measured_render_time_cpu(vp), Engine.get_frames_per_second(), main.player_pos.x, main.player_pos.y, main.player_pos.z, main.yaw, eye.global_position, _owner, _dark])
		_shoot("%02d_%s_" % [_step, _steps[_step][0]])
	if _step_t > 0: return
	_step += 1
	if _step >= _steps.size():
		get_tree().quit()
		return
	_step_t = _steps[_step][2]
	(_steps[_step][1] as Callable).call()


var _walk_on := 0              # (tests: forward this many frames more)
func walk_on_now() -> bool:
	_walk_on = maxi(0, _walk_on - 1)
	return _walk_on > 0 or (main.tries.has("vrwalk") and main.frame_count >= 300)


func _load_game(i: int) -> void:
	if i == 0: _at(23)
	else: main.room8.put_down()
	main.room8._load(i)


func _at(i: int) -> void:
	main.warp_to(main.warp_places()[i])


func _tour_steps() -> Array:
	var out := []
	if main.tries.has("vrtour2"):
		for i in main.warp_places().size(): out.append(["warp%d" % i, _at.bind(i), 125])
	elif main.tries.has("vrtour3"):
		out = [["bedroom", _at.bind(5), 120],
			["desk", func() -> void: main.room3.at = main.room3.At.BROWSE, 160],
			["box", func() -> void:
				main.room3.put_down()
				main.room3.at = main.room3.At.WALK
				_at(4), 100],
			["box_wall", func() -> void: main.room2._play(2), 160],
			["box_up", func() -> void: main.room2._play(5), 160],
			["zone_tv", func() -> void:
				main.room2.put_down()
				_at(8), 160],
			["zone_sign", func() -> void: main.room4._play(true), 240],
			["zone_sign_far", func() -> void: main.room4.next_view(), 200],
			["handhelds", func() -> void:
				main.room4.put_down()
				_at(14), 160],
			["ipad", func() -> void: main.ipad_carry._pick_up(), 200],
			["ipad_big", func() -> void: main.ipad_carry.next_view(), 160],
			["vita", func() -> void:
				main.ipad_carry.put_down()
				main.vita._take(true)
				main.inventory.carry(main.vita), 200],
			["pocketpc", func() -> void:
				main.vita.put_down()
				main.pocketpc._take()
				main.inventory.carry(main.pocketpc), 200],
			["sofa", func() -> void:
				main.pocketpc.put_down()
				_at(20)
				main.room6.sit(), 160],
			["panel", func() -> void:
				main.room6.put_down()
				_at(23)
				main.room8._focus(1.0), 200],
			["hall_door", func() -> void:
				main.room8._unfocus()
				main.warp_to(["", Vector3(main.room8.hall_at.x, 0.0, main.room8.hall_at.z - 2.2), PI, 0.0]), 260],
			["through", func() -> void: _walk_on = 130, 200]]
	elif main.tries.has("vrtour5"):   # (Minotaur Rescue VR: slow to start)
		out = [["there", _at.bind(23), 100], ["rescue", func() -> void: main.room8._load(0), 1800], ["rescue_late", func() -> void: pass, 1500]]
	elif main.tries.has("vrtour6"):   # (TxK alone: both its eyes - no Steam)
		out = [["there", _at.bind(23), 100], ["txk", func() -> void: main.room8._load(2), 1500], ["txk_late", func() -> void: pass, 600]]
	elif main.tries.has("vrtour4"):   # (the VR games: Steam must be running)
		out = [["goat", func() -> void: _at(21), 1900]]
		for i in 4: out.append(["holo%d" % i, _load_game.bind(i), 1500])
	else:
		out = [["wall", func() -> void: pass, 130],
			["turned", func() -> void:
				for i in 3:
					turn(1.0, 0.0)
					turn(0.0, 0.0), 130],
			["lawn_side", _at.bind(0), 130],
			["playing", func() -> void:
				_at(1)
				main.play_screen = main.wall_screen
				main._set_play(main.Play.SCREEN), 200],
			["after", func() -> void: main._set_play(main.Play.NONE), 130],
			["menu", func() -> void: main.menu.open(), 130],
			["guide", func() -> void:
				main.menu.close()
				main.guide.open(), 130],
			["about", func() -> void:
				main.guide.close()
				main.about.open("gridrunner"), 130],
			["mowing", func() -> void:
				main.about.close()
				main._set_play(main.Play.LAWN), 200]]
	return out


func _shoot(name_ := "") -> void:
	await RenderingServer.frame_post_draw
	var rd := RenderingServer.get_rendering_device()
	var tex := RenderingServer.texture_get_rd_texture(RenderingServer.viewport_get_texture(get_viewport().get_viewport_rid()))
	var f := rd.texture_get_format(tex)
	if name_ == "": print("vr: a view %dx%d, %d of them, format %d" % [f.width, f.height, f.array_layers, f.format])
	var both: Image = null
	for i in f.array_layers:
		var data := rd.texture_get_data(tex, i)
		var kind := Image.FORMAT_RGBAH if data.size() == f.width * f.height * 8 else Image.FORMAT_RGBA8
		var im := Image.create_from_data(f.width, f.height, false, kind, data)
		if kind != Image.FORMAT_RGBA8: im.convert(Image.FORMAT_RGBA8)
		im.convert(Image.FORMAT_RGB8)
		if name_ == "": im.save_png(main.userdata.path_join(["vr_left.png", "vr_right.png"][mini(i, 1)]))
		else:   # (a tour: the two side by side)
			im.resize(480, 540)
			if both == null: both = Image.create_empty(960, 540, false, Image.FORMAT_RGB8)
			both.blit_rect(im, Rect2i(0, 0, 480, 540), Vector2i(i * 480, 0))
	if both != null: both.save_jpg(main.userdata.path_join(name_ + "vr.jpg"), 0.9)


# The sums: wherever the head is in the real room, it stands where the museum's camera belongs and looks that way.
func _check() -> void:
	var was := [body, held, lift]
	var wrong := 0
	for yaw: float in [0.0, 1.0, -2.5]:
		for h: Transform3D in [Transform3D(Basis(Vector3.UP, 0.7), Vector3(0.4, 1.6, -0.3)), Transform3D(Basis.from_euler(Vector3(-0.5, 2.9, 0.1)), Vector3(-1, 1.2, 0.8))]:
			held = h.origin
			body = wrapf(yaw - yaw_of(h.basis), -PI, PI)
			for turned: float in [0.0, deg_to_rad(STEP)]:
				body += turned
				var at := Vector3(3, 1.7, 4)
				var o := Transform3D(Basis(Vector3.UP, body), Vector3(at.x, 0, at.z) - _world(_flat(held)))
				var e: Transform3D = o * h
				if _flat(e.origin - at).length() > 0.001 or absf(wrapf(yaw_of(e.basis) - yaw - turned, -PI, PI)) > 0.001:
					wrong += 1
					push_error("vr: the head is at %s facing %.2f, not %s facing %.2f" % [e.origin, yaw_of(e.basis), at, yaw + turned])
				# half a metre to the head's own front in the real room: the same in the hall
				var fwd := Vector3(0, 0, -0.5).rotated(Vector3.UP, yaw_of(h.basis))
				if (_world(fwd) - Vector3(0, 0, -0.5).rotated(Vector3.UP, yaw + turned)).length() > 0.001:
					wrong += 1
					push_error("vr: a step goes the wrong way")
	# the hands: a push, a button, a tap of the menu button, a chord - as the pad says them
	var none := [Vector2.ZERO, 0.0, 0.0, false, false, false, false]
	var tries_was := [_menu_t, _tap]
	var steps := [["the stick", [Vector2(0.3, 0.9), 0.0, 0.0, false, false, false, false], none, func() -> bool: return Input.get_joy_axis(PAD, JOY_AXIS_LEFT_Y) < -0.8],
		["A", none, [Vector2.ZERO, 0.0, 0.0, true, false, false, false], func() -> bool: return Input.is_joy_button_pressed(PAD, JOY_BUTTON_A)],
		["LB", [Vector2.ZERO, 0.0, 1.0, false, false, false, false], none, func() -> bool: return Input.is_joy_button_pressed(PAD, JOY_BUTTON_LEFT_SHOULDER)],
		["both grips and Y: Start", [Vector2.ZERO, 0.0, 1.0, false, true, false, false], [Vector2.ZERO, 0.0, 1.0, false, false, false, false], func() -> bool: return Input.is_joy_button_pressed(PAD, JOY_BUTTON_START) and not Input.is_joy_button_pressed(PAD, JOY_BUTTON_Y)],
		["all let go", none, none, func() -> bool: return not Input.is_joy_button_pressed(PAD, JOY_BUTTON_A) and absf(Input.get_joy_axis(PAD, JOY_AXIS_LEFT_Y)) < 0.01]]
	for t in steps:
		hands(t[1], t[2], 0.01)
		Input.flush_buffered_events()
		if not t[3].call():
			wrong += 1
			push_error("vr: the hands: %s not seen on the pad" % t[0])
	if pads([] as Array[int]) != ([PAD] as Array[int]): wrong += 1
	_hand_on = false
	_menu_t = tries_was[0]
	_tap = tries_was[1]
	body = was[0]
	held = was[1]
	lift = was[2]
	print("vr: checked - %d wrong" % wrong)
