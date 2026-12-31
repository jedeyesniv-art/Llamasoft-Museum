# A SIDE STATION OF THE TEMPEST ZONE (owner 2026-12-17: "since this is the Tempest Zone, why not make it run all the
# Tempests here?"): Tempest 2000 in the middle as it was (room4.gd), Tempest 3000 on the left (moved up from room5.gd's
# T3K room, "the Nuon room"), Tempest 4000 on the right. Each side station is its machine on the plain - a TV and its
# player - with its own sign above and behind it, smaller than the middle's and turned in towards the stair top; the
# station the visitor heads for leads (its sign grows), and played its game takes its sign at full size, the view
# floating up before it, as Tempest 2000's does (room4.gd: the views, the black backing).
#
# Only the station the visitor is at runs its game (within LIVE m, or played): the others show their logo film
# (Museum\loops\<id>_logo.ogv - the game's own intro, filmed from the game; until it is recorded, the game's name).
# Tempest 3000: the disc goes in first (A: it flies to the DVD player's tray - LOAD_SECONDS), then the game starts and
# is played. Tempest 4000: a Steam game (bring your own, 688140), started through Steam with its helper (the museum's
# port left in its folder, port_file), as Space Giraffe and Revolution are.
extends Node3D
const Paths := preload("res://paths.gd")

const Exhibit := preload("res://exhibit.gd")
const LIVE := 16.0                  # the game runs while the visitor is this near its machine (or plays it)
const REACH := 2.6                  # A: this near the machine's front
const SMALL := 0.6                  # a side sign's size while it doesn't lead
const LEAD := 0.85                  # ... while it does; 1 while played
const LOAD_SECONDS := 2.6           # Tempest 3000's disc going in
const T3K_TV := Vector2(0.93, 0.52) # a 42" 16:9 widescreen CRT
const MONITOR := Vector2(0.6, 0.34) # a 27" 16:9 monitor (Tempest 4000, 2018)
const STANDBY := Color(0.03, 0.06, 0.32)

var room4: Node
var main: Node
var id := ""
var title := ""
var kind := ""                      # "t3k" or "t4k": its machine
var ex: Exhibit
var ok := true                      # its program (or its Steam game) is there
var missing := ""
var side := -1.0                    # -1 left (-z), 1 right (+z)
var angle := 0.0                    # its line out from the dome's middle (radians from +x towards +z)
var rig := Node3D.new()             # the machine, built facing +z, turned to face the stair top (-x)
var glass_mat: StandardMaterial3D
var tv_at := Vector3.ZERO           # its glass's middle
var front := Vector3.ZERO           # where one stands to play it
var sign: MeshInstance3D
var sign_mat: ShaderMaterial
var film: VideoStreamPlayer
var film_gain := 1.0                # its film's brightness (Tempest 4000's title is dark in the game)
var film_v1 := 1.0                  # the film's top part shown on the sign (Tempest 4000's: its logo, not "Press A ...")
var name_label: Label3D
var backing: MeshInstance3D
var backing_mat: ShaderMaterial
var sign_at := Vector3.ZERO         # the sign's middle at full size
var lead_k := 0.0                   # its sign: 0 small, 1 leading
var play_k := 0.0
var playing := false
var view := 0
var near := false
var pending := false                # Tempest 4000 asked for: played as soon as its picture comes
var leads := false
var disc_in := false
var load_t := -1.0
var load_from := Transform3D.IDENTITY
var load_disc: Node3D
var tray: MeshInstance3D
var tray_in := Vector3.ZERO
var stand_at := Vector3.ZERO
var stand_yaw := 0.0
var prompt := ""
var about := ""   # the tile whose text {Y} shows here (main.gd _about_tile; "": none)
var frames := 0
var went := false                   # (tests: kind + "go" has pressed A)


# at / sign_middle: on a line out from the dome's middle at angle (radians from +x towards +z); the machine's front and
# the sign's face turned to that middle - played, the visitor looks out at the dome's edge (owner 2026-12-17).
func setup(room4_: Node, kind_: String, title_: String, exhibit: Exhibit, at: Vector3, angle_: float, sign_middle: Vector3) -> void:
	room4 = room4_
	main = room4.main
	kind = kind_
	id = exhibit.game_id
	title = title_
	ex = exhibit
	angle = angle_
	side = signf(angle)
	add_child(rig)
	rig.position = at
	rig.rotation.y = atan2(-cos(angle), -sin(angle))   # (+z, its front, to the dome's middle)
	if kind == "t3k": _build_t3k()
	else: _build_t4k()
	tv_at = rig.to_global(tv_at)
	front = rig.to_global(Vector3(0, 0, 2.0))
	front.y = room4.TOP
	sign_at = sign_middle
	_build_sign()
	_layers(self)


# Not here (have.gd): roped off, its sign before it (out_of_order.gd) - the sign says what to do; the station is dark.
var closed: Node3D
func close_off(tile: String, byo: bool) -> void:
	ok = false
	missing = ""
	var posts := [Vector3(-1.3, 0, 2.3), Vector3(-0.45, 0, 2.6), Vector3(0.45, 0, 2.6), Vector3(1.3, 0, 2.3)]   # (past the play spot)
	closed = load("res://out_of_order.gd").make(rig, posts, Vector3(0.0, 0, 3.0), 0.0, tile, [tile], title, byo, room4.LAYER)
	main.closed.append(closed)


func _layers(n: Node) -> void:
	if n is VisualInstance3D and not n is Light3D: (n as VisualInstance3D).layers = room4.LAYER
	if n is Light3D: (n as Light3D).light_cull_mask = room4.LAYER
	for c in n.get_children(): _layers(c)


func _mat(colour: Color, rough := 0.9, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	m.metallic = metal
	return m


func _slab(a: Vector3, b: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = (b - a).abs()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = (a + b) / 2.0
	rig.add_child(mi)
	return mi


func _glass(at: Vector3, size: Vector2) -> void:
	var glass := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	glass.mesh = q
	glass.position = at
	glass_mat = StandardMaterial3D.new()
	glass_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass_mat.albedo_color = STANDBY
	glass.material_override = glass_mat
	rig.add_child(glass)
	tv_at = at
	var glow := OmniLight3D.new()   # (the glass's glow on the stand and the floor)
	glow.position = at + Vector3(0, -0.4, 0.8)
	glow.light_color = Color(0.4, 0.5, 1.0)
	glow.light_energy = 0.35
	glow.omni_range = 3.0
	rig.add_child(glow)
	var spot := SpotLight3D.new()   # (a light from above, as the Jaguar's)
	spot.light_color = Color(1.0, 0.93, 0.82)
	spot.light_energy = 14.0
	spot.spot_range = 7.0
	spot.spot_angle = 18.0
	spot.shadow_enabled = true
	rig.add_child(spot)
	spot.look_at_from_position(Vector3(0.3, 4.4, 2.4), Vector3(0, 0.6, 0.2), Vector3.UP)


# Tempest 3000's machine (as it was in room5.gd's T3K room): a black ash AV stand, the silver DVD player on its low
# shelf (its tray slides out to the room), the 42" widescreen CRT on top - all on the plain.
func _build_t3k() -> void:
	var ash := _mat(Color(0.05, 0.045, 0.045), 0.5)
	var sd := Vector2(-0.67, 0.0)   # (the stand's depth: z, its front at 0)
	_slab(Vector3(-0.65, 0.52, sd.x), Vector3(0.65, 0.56, sd.y), ash)
	_slab(Vector3(-0.65, 0.06, sd.x), Vector3(0.65, 0.09, sd.y), ash)
	_slab(Vector3(-0.65, 0, sd.x), Vector3(-0.61, 0.52, sd.y), ash)
	_slab(Vector3(0.61, 0, sd.x), Vector3(0.65, 0.52, sd.y), ash)
	var silver := _mat(Color(0.55, 0.56, 0.58), 0.35, 0.6)
	var pf := sd.y - 0.08
	_slab(Vector3(-0.215, 0.09, pf - 0.3), Vector3(0.215, 0.17, pf), silver)
	_slab(Vector3(0.06, 0.12, pf), Vector3(0.18, 0.14, pf + 0.002), _mat(Color(0.1, 0.5, 0.9), 0.3))   # (its display)
	var dark := _mat(Color(0.03, 0.03, 0.035), 0.3)
	_slab(Vector3(-0.19, 0.145, pf), Vector3(0.02, 0.158, pf + 0.002), dark)   # (the tray's slot)
	tray_in = Vector3(-0.085, 0.151, pf - 0.12)
	tray = _slab(tray_in + Vector3(-0.1, -0.005, -0.12), tray_in + Vector3(0.1, 0.005, 0.12), dark)
	var plastic := _mat(Color(0.07, 0.07, 0.075), 0.55)
	var by := 0.56
	var bh := T3K_TV.y + 0.2
	_slab(Vector3(-T3K_TV.x / 2.0 - 0.1, by, sd.x + 0.3), Vector3(T3K_TV.x / 2.0 + 0.1, by + bh, sd.y - 0.02), plastic)
	_slab(Vector3(-T3K_TV.x / 2.0 + 0.05, by + 0.05, sd.x + 0.03), Vector3(T3K_TV.x / 2.0 - 0.05, by + bh - 0.06, sd.x + 0.31), plastic)
	_slab(Vector3(-0.3, by + 0.02, sd.y - 0.02), Vector3(0.3, by + 0.06, sd.y - 0.01), _mat(Color(0.5, 0.5, 0.52), 0.4, 0.5))
	_glass(Vector3(0, by + 0.12 + T3K_TV.y / 2.0, sd.y - 0.008), T3K_TV)
	load_disc = _disc()
	load_disc.visible = false


# Tempest 4000's: a 27" monitor on a desk (2018), its stand and foot.
func _build_t4k() -> void:
	var desk := _mat(Color(0.08, 0.08, 0.09), 0.5)
	_slab(Vector3(-0.7, 0.72, -0.7), Vector3(0.7, 0.75, 0.0), desk)
	for x in [-0.66, 0.66]:
		_slab(Vector3(x - 0.03, 0, -0.66), Vector3(x + 0.03, 0.72, -0.04), desk)
	var black := _mat(Color(0.03, 0.03, 0.035), 0.4)
	_slab(Vector3(-0.14, 0.75, -0.42), Vector3(0.14, 0.76, -0.2), black)            # (the foot)
	_slab(Vector3(-0.03, 0.76, -0.38), Vector3(0.03, 1.02, -0.34), black)            # (the stand)
	_slab(Vector3(-MONITOR.x / 2.0 - 0.012, 0.98, -0.36), Vector3(MONITOR.x / 2.0 + 0.012, 0.98 + MONITOR.y + 0.03, -0.33), black)
	_glass(Vector3(0, 0.995 + MONITOR.y / 2.0, -0.329), MONITOR)


# A disc (as room5.gd's were): silver, its printed face, the hub, the hole.
func _disc() -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.06
	c.bottom_radius = 0.06
	c.height = 0.0012
	c.radial_segments = 40
	c.rings = 1
	mi.mesh = c
	mi.material_override = _mat(Color(0.8, 0.82, 0.86), 0.12, 0.9)
	mi.position.y = 0.0006
	n.add_child(mi)
	for ring in [[0.054, 0.0013, Color(0.55, 0.2, 0.75), 0.5, 0.0], [0.019, 0.0016, Color(0.8, 0.82, 0.86), 0.12, 0.9], [0.0075, 0.0019, Color(0.01, 0.01, 0.01), 0.9, 0.0]]:
		var part := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = ring[0]
		cm.bottom_radius = ring[0]
		cm.height = 0.0004
		cm.radial_segments = 40
		cm.rings = 1
		part.mesh = cm
		part.material_override = _mat(ring[2], ring[3], ring[4])
		part.position.y = ring[1]
		n.add_child(part)
	rig.add_child(n)
	return n


# Its sign: the same waving sheet as Tempest 2000's (logo_sheet.gdshader), 21:9, turned in; its logo film or its name.
func _build_sign() -> void:
	var w: float = room4.BANNER_W
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(w, w * 864.0 / 2048.0)
	sheet.subdivide_width = 48
	sheet.subdivide_depth = 24
	sheet.orientation = PlaneMesh.FACE_X
	sign = MeshInstance3D.new()
	sign.mesh = sheet
	sign.rotation.y = PI - angle   # (its face to the dome's middle)
	sign_mat = ShaderMaterial.new()
	sign_mat.shader = load("res://logo_sheet.gdshader") as Shader
	sign_mat.render_priority = 100
	sign_mat.set_shader_parameter("v1", 1.0)
	sign_mat.set_shader_parameter("lit", 0.0)
	sign.material_override = sign_mat
	add_child(sign)
	var path: String = Paths.film("%s_logo.ogv" % id)   # (the Deck: its small copy - paths.gd)
	if FileAccess.file_exists(path):
		film = VideoStreamPlayer.new()
		var vs := VideoStreamTheora.new()
		vs.file = path
		film.stream = vs
		film.loop = true
		film.volume_db = -80.0
		film.visible = false
		add_child(film)
	else:   # (until the film is recorded: the game's name, big, where the sign will be)
		name_label = Label3D.new()
		name_label.text = title.to_upper()
		name_label.font_size = 256
		name_label.pixel_size = 0.02
		name_label.outline_size = 0
		name_label.modulate = Color(0.55, 0.75, 1.0) if kind == "t3k" else Color(1.0, 0.45, 0.2)
		name_label.shaded = false
		name_label.double_sided = true
		add_child(name_label)
	var bq := PlaneMesh.new()
	bq.size = Vector2(w * room4.BACKING.x, 1.0)   # (its height set each frame: the plain up past the sign's top)
	bq.orientation = PlaneMesh.FACE_X
	backing = MeshInstance3D.new()
	backing.mesh = bq
	backing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	backing.rotation.y = sign.rotation.y
	backing_mat = ShaderMaterial.new()
	backing_mat.shader = (room4.backing_mat as ShaderMaterial).shader
	backing_mat.render_priority = 99
	backing.material_override = backing_mat
	backing.visible = false
	add_child(backing)


# The sign's face direction (towards the visitor): its normal.
func _normal() -> Vector3:
	var t := sign.rotation.y
	return Vector3(cos(t), 0, -sin(t))


func busy() -> bool:
	return playing or load_t >= 0.0


# Where the view belongs while played (room4.gd's views, before this sign): [position, yaw, pitch].
func pose() -> Array:
	if load_t >= 0.0 and not playing:   # (the disc going in: the eyes down to the tray)
		var eye: Vector3 = main.player_pos + Vector3(0, main.EYE, 0)
		var aim := rig.to_global(tray_in + Vector3(0, 0.12, 0.12)) - eye
		return [eye, atan2(-aim.x, -aim.z), atan2(aim.y, Vector2(aim.x, aim.z).length())]
	var n := _normal()
	var yaw := atan2(n.x, n.z)
	var cam: Camera3D = main.camera
	var vs: Vector2 = main.view_size()
	var aspect := vs.x / maxf(1.0, vs.y)
	var w: float = room4.BANNER_W
	if view == 0: return [sign_at + n * room4.PLAY_FROM, yaw, 0.0]
	var whole: float = (w * room4.WHOLE_MARGIN / 2.0) / (tan(deg_to_rad(cam.fov) / 2.0) * aspect)
	if view == 1: return [sign_at + n * whole, yaw, 0.0]
	var d: float = whole + room4.GROUND_BACK
	var eye := sign_at + n * d
	eye.y = room4.TOP + room4.GROUND_EYE
	var half_h := w * 864.0 / 2048.0 / 2.0
	var top := atan2(sign_at.y + half_h - eye.y, d)
	var bottom := atan2(sign_at.y - half_h - eye.y, d)
	return [eye, yaw, (top + bottom) / 2.0]


func next_view() -> void:
	if not playing: return
	view = (view + 1) % room4.VIEWS.size()
	main._say(room4.VIEWS[view], 1.5)
	main._begin_move(1.2)


# A by the machine: Tempest 3000's disc in first; then played.
func use(p: Vector3) -> bool:
	if busy() or not near or not ok: return false
	if kind == "t3k" and not disc_in:
		load_t = 0.0
		load_from = main.camera.global_transform
		stand_at = main.player_pos
		stand_yaw = main.yaw
		load_disc.visible = true
		main._begin_move(0.9)
		return true
	if kind == "t4k" and not disc_in:   # (asked for: only now is Steam's game started - owner 2026-12-18; played when its picture comes)
		disc_in = true
		pending = true
		return true
	if ex.asleep or ex.pic_w <= 0: return false
	_play(true)
	return true


func put_down() -> void:
	if load_t >= 0.0: return
	if playing: _play(false)


func _play(on: bool) -> void:
	if on == playing: return
	playing = on
	if on:
		if load_t < 0.0:
			stand_at = main.player_pos
			stand_yaw = main.yaw
		view = 0
		main._begin_move(room4.RISE_S)
	else:
		main.player_pos = stand_at
		main.yaw = stand_yaw
		main.pitch = 0.15
		main._begin_move(room4.RISE_S)


# Each frame (room4.gd): p the visitor; lead: this station leads (the visitor heads for it); active / in_part as room4's.
func update(delta: float, p: Vector3, pad: Array, hz: float, lead: bool, in_part: bool) -> void:
	frames += 1
	if main.tries.has(kind + "go") and frames >= 300 and frames % 60 == 0 and not busy() and not went:   # (tests: --x=warp12,t3kgo - A at
		near = true                                                                                # its machine from frame 300, till it takes)
		went = use(p)
		print("%s: A at frame %d -> %s" % [kind, frames, str(went)])
	if main.tries.has(kind + "stop") and frames == 2100 and playing:   # (tests: --x=<kind>stop - played till frame 2100, then L3)
		print("%s: stopped at frame %d" % [kind, frames])
		put_down()
	for v in [1, 2]:   # (tests: --x=<kind>viewN - that view once its game plays)
		if main.tries.has(kind + "view%d" % v) and playing and view != v: view = v
	if main.tries.has(kind + "log") and frames % 300 == 0:
		print("%s: frame %d at %.2f s near %s leads %s playing %s disc %s asleep %s picture %dx%d taken %d sign %.2f" % [kind, frames, Time.get_ticks_msec() / 1000.0, str(near), str(leads), str(playing), str(disc_in), str(ex.asleep), ex.pic_w, ex.pic_h, ex.taken, sign.scale.y])
	leads = lead
	var dist := Vector2(p.x - front.x, p.z - front.z).length()
	near = in_part and room4.up(p) and dist < REACH
	# its game: on while the visitor is at it (Tempest 3000: once its disc is in)
	var want := ok and in_part and (playing or load_t >= 0.0 or dist < LIVE)
	if main.tries.has(kind + "leave") and frames > 1100: disc_in = false   # (tests: walked away from it)
	if not disc_in: want = false   # (neither runs until asked: Tempest 3000's disc in, Tempest 4000's A)
	if want and ex.asleep: ex.wake()
	elif not want and not ex.asleep:
		ex.sleep()
		if playing: _play(false)
	if not in_part or dist > LIVE: disc_in = false
	if not disc_in or not near: pending = false   # (walked off while it started: it waits, and A plays it)
	var buttons: int = pad[0]
	if main.tries.has(kind + "fire") and playing and (frames / 20) % 2 == 0: buttons |= 1 << JOY_BUTTON_A   # (tests: --x=<kind>fire)
	if main.tries.has(kind + "rb") and playing and frames % 480 < 12: buttons |= 1 << JOY_BUTTON_RIGHT_SHOULDER   # (tests: --x=<kind>rb: RB every 480 frames)
	if not ex.asleep:
		ex.poll()
		ex.volume = int(255.0 * room4.fade) if playing else 0
		ex.send_tick(buttons if playing else 0, pad[1] if playing else [0, 0, 0, 0, 0, 0], playing, hz)
		if ex.lost:
			ex.lost = false
			if playing: _play(false)
		ex.take(playing)
		if pending and ex.pic_w > 0 and not busy():
			pending = false
			_play(true)
	# the glass: the game, or standby
	if not ex.asleep and ex.pic_w > 0:
		if glass_mat.albedo_texture != ex.picture:
			glass_mat.albedo_texture = ex.picture
			glass_mat.albedo_color = Color(1, 1, 1)
	elif glass_mat.albedo_texture != null:
		glass_mat.albedo_texture = null
		glass_mat.albedo_color = STANDBY
	_loading(delta)
	# the sign: small, leading, or played - its film (or name), or the game
	lead_k = move_toward(lead_k, 1.0 if lead or playing else 0.0, delta / 1.5)
	play_k = move_toward(play_k, 1.0 if playing else 0.0, delta / 1.2)
	var k := smoothstep(0.0, 1.0, play_k)
	var s := lerpf(lerpf(SMALL, LEAD, smoothstep(0.0, 1.0, lead_k)), 1.0, k)
	var w: float = room4.BANNER_W
	var full_h := w * 864.0 / 2048.0
	var bottom := sign_at.y - full_h / 2.0   # (its bottom edge kept where the full sign's is)
	var mid := Vector3(sign_at.x, bottom + full_h * s / 2.0, sign_at.z)
	sign.position = mid
	sign.scale = Vector3(1, s, s)
	# the backing: from into the plain up past the sign's top as it is now (as Tempest 2000's), as wide as it
	var b_top: float = mid.y + full_h * s * room4.BACKING.y / 2.0
	var b_bottom: float = room4.TOP - 0.05
	backing.position = mid - _normal() * 1.5
	backing.position.y = (b_top + b_bottom) / 2.0
	backing.scale = Vector3(1, b_top - b_bottom, s)
	backing.visible = k > 0.001
	backing_mat.set_shader_parameter("shown", k)
	sign_mat.set_shader_parameter("wave", lerpf(1.0, 0.15, k))
	sign_mat.set_shader_parameter("solid", k)   # (played: no cutout - the backing is black; logo_sheet.gdshader)
	sign_mat.set_shader_parameter("time", frames / 60.0)
	var dim := lerpf(0.55, 1.0, smoothstep(0.0, 1.0, lead_k))   # (not leading: dimmer)
	if playing and ex.pic_w > 0:
		if film != null: film.paused = true   # (its game on the sign: the film under it not decoded)
		sign_mat.set_shader_parameter("picture", ex.picture)
		sign_mat.set_shader_parameter("lit", 1.0)
		sign_mat.set_shader_parameter("fill_w", clampf(float(ex.pic_w) / float(ex.pic_h) / (2048.0 / 864.0), 0.05, 1.0))
		sign_mat.set_shader_parameter("v1", 1.0)
		sign_mat.set_shader_parameter("gain", 1.6)
		sign.visible = true
	elif film != null:
		if in_part and not film.is_playing(): film.play()
		elif not in_part and film.is_playing(): film.stop()
		film.paused = room4.game_played() or not room4.in_sight(sign)   # (another game played in the zone - not looked at:
		# room4.game_played; or its sign out of sight - room4.in_sight)
		var tex := film.get_video_texture()
		if tex != null: sign_mat.set_shader_parameter("picture", tex)
		sign_mat.set_shader_parameter("lit", dim)
		# (a 16:9 film on the 21:9 sheet, its top film_v1 only: never stretched - the width the shown part's shape gives)
		sign_mat.set_shader_parameter("v1", film_v1)
		sign_mat.set_shader_parameter("gain", 1.6 * dim * film_gain)
		sign_mat.set_shader_parameter("fill_w", clampf(16.0 / 9.0 / film_v1 / (2048.0 / 864.0), 0.05, 1.0))
		sign.visible = true
	else:
		sign.visible = playing
		sign_mat.set_shader_parameter("lit", 0.0)
	if name_label != null:
		name_label.visible = not playing
		name_label.position = mid + _normal() * 0.2
		name_label.rotation.y = sign.rotation.y + PI / 2.0   # (its face, +z, along the sign's normal)
		name_label.scale = Vector3.ONE * s
		name_label.modulate.a = dim
	# the prompt
	prompt = ""
	about = kind if near and not playing and load_t < 0.0 else ""
	if playing: prompt = title + ("\n{BACK} Its menu" if kind == "t3k" else "") + "\n{R3} %s\n{LEAVE} Close" % (room4.VIEWS[(view + 1) % room4.VIEWS.size()] as String)
	elif load_t >= 0.0: prompt = title
	elif near:
		if not ok: prompt = "" if closed != null else "%s: out of order" % title   # (closed: its sign says)
		elif kind == "t3k" and not disc_in: prompt = title + " on the Nuon (2000)\n{A} Put the disc in"
		elif kind == "t4k" and not disc_in: prompt = title + "\n{A} Start it, on the big screen"
		elif ex.asleep or ex.pic_w <= 0: prompt = title + " is starting..."
		else: prompt = title + "\n{A} Play it on the big screen"


# The disc going in (room5.gd's, as the owner asked for it 2026-12-16: "a DVD smoothly flies up in front of us, lands in
# the DVD tray and slides into the player, no more than 3 seconds"); at LOAD_SECONDS the game starts and is played.
func _loading(delta: float) -> void:
	if load_t < 0.0: return
	load_t += delta
	var t := load_t
	var out := smoothstep(0.0, 0.45, t) * (1.0 - smoothstep(1.85, 2.35, t))
	tray.position = tray_in + Vector3(0, 0, 0.2 * out)
	var on_tray := tray.position + Vector3(0, 0.006, 0)
	var fwd := -load_from.basis.z
	var start := rig.to_local(load_from.origin + fwd * 0.45 - load_from.basis.y * 0.08)
	var a := smoothstep(0.1, 1.7, t)
	var above := on_tray + Vector3(0, 0.05, 0)
	var ctrl := (start + above) / 2.0 + Vector3(0, 0.25, 0)
	var pos := start.lerp(ctrl, a).lerp(ctrl.lerp(above, a), a)
	if t > 1.7: pos = above.lerp(on_tray, smoothstep(1.7, 1.85, t))
	if t > 1.85: pos = on_tray
	var facing := Quaternion(Vector3.UP, (rig.global_transform.basis.inverse() * -fwd).normalized())
	var q := facing.slerp(Quaternion.IDENTITY, smoothstep(0.0, 0.85, a))
	q = q * Quaternion(Vector3.UP, (1.0 - a) * 6.0)
	if t >= 1.7: q = Quaternion.IDENTITY
	load_disc.position = pos
	load_disc.quaternion = q
	load_disc.scale = Vector3.ONE * smoothstep(0.0, 0.12, t)
	if t >= LOAD_SECONDS:
		load_t = -1.0
		load_disc.visible = false
		tray.position = tray_in
		disc_in = true
		_play(true)


func close() -> void:
	ex.close()
