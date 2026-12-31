# THE TOWER (owner 2026-12-18, the back half rebuilt; before: Gridrunner Revolution's hall off Space Giraffe's side door
# and a white drum, owner 2026-12-16 / 17). The void's catwalk east from the living room (room6.gd) ends at its door.
# (Gridrunner Revolution's hall stood between them for a day: owner 2026-12-18, "the GRR room looks terrible in the
# void, the walls look incongruous" - Revolution is on Space Giraffe's TV now, room6.gd THE TWO GAMES ON THE ONE
# SCREEN; the Neon Rev film wall went with the hall.)
# A tall dark drum - GOAT UP VR's tower stands against its wall (ahead-left coming in), built round a real column: the
# museum is the game's headset (vr_game.gd), and the game's own things are drawn in the room with nothing round them
# (its black is see-through), held to their place in space (each picture put back where it was drawn from: vr_game.gd
# REPROJECTION); the game's stars are all over the Tower's walls and roof. A ramp climbs like a snake (THE RAMP) from the
# right of the way in, along the south wall and back round, over the Tower's middle in front of the tower, to a landing at
# the tower's left, 5 m up, and from the landing a door: the corridor to the arcade and the holodeck (room8.gd).
# Goat Up VR (the museum's copy: no Steam) starts once the visitor is at the Tower's door, so it is there inside; a
# scripted run starts it only with --x=goat.
#
# Its own part of the museum (main.gd Zone REV); on the void's layers (room6.gd VIS). The Tower's floors are at more
# than one height: floor_y / owns (main.gd: the feet's height; room4.gd up(): not the Tempest Zone's plain).
# Tests: --x=warp17 (its door), warp18 (the Tower), warp21 (before Goat Up), rampwalk, goat, goatlook, goatprobe.
extends Node3D
const Paths := preload("res://paths.gd")

const Look := preload("res://look.gd")

const LAYER := 16                     # render layer 5 (the lights reach it too)
# ONLY ITS DOORWAY FROM OUTSIDE (owner 2026-12-19: "From outside the drum on the catwalk we can see its shape, let's
# hide the shape from outside so it's just the doorway"): the Tower and all in it are on a render layer of their own
# (TOWER), which the visitor's camera draws only from inside (the Tower's zone, the corridor beyond). From the void
# the doorway is a portal (room6.gd's way back to the tunnel, the same way): a second camera with the visitor's own
# view draws the Tower's layer alone, shown in the doorway at the same place on the screen. The doorway's own frame
# stays on the void's layer.
const TOWER := 8192                   # render layer 14
const OUTSIDE := 512 | 1024           # room6.gd's VIS: the void's layers (the doorway's frame)
const VIS := 512 | TOWER              # what everything of the Tower is drawn on
const PORTAL_NEAR := 34.0             # the doorway shows the Tower from this near (further off: its night blue)
const REV := 8                        # main.gd's Zone value
const NEON := 7
const HOLO := 9                       # (room8.gd: the corridor, the arcade, the holodeck)
const WALL := 0.2
const OPEN := Vector2(2.6, 2.9)       # the way into the Tower 
const DRUM_R := 9.0                   # THE TOWER: its radius, its height
const DRUM_H := 16.0
const LEVEL := 5.0                    # the ramp's top: the landing, room8.gd's floor
const RAMP_W := 1.8
const RAMP_OUT := 0.15                # by the wall: its outer edge this far in from it
const RAMP_T := 0.22                  # its thickness
const RAMP_R := DRUM_R - RAMP_OUT - RAMP_W / 2.0   # its middle line, by the wall
# THE RAMP (owner 2026-12-22: "the height of the curved ramp when we're directly in front of Goatup is Perfect (a little
# higher than the doorway in). Can we change the ramp so it curves snake-like on it's way up rather than sticking to the
# wall, with the goal being to pass in front of Goatup at the perfect height/distance to play it? I think this is around
# the centre of the room"): the Tower's middle is 7.4 m from the tower's axis - the game's own place for its player
# (GOAT_BACK) - and there the ramp is level for BAY m either side, BAY_Y up. Its middle line is a curve (path; x, z from the Tower's
# middle), walked by metres along it (s). The way in and the view from it stay clear.
const BAY_Y := 3.1
const BAY := 1.3
const OPEN_BAY := 1.6                 # no rails this far either side of it
const FOOT_A := 145.0                 # its foot, degrees round the Tower (0: +x; 90: +z)
const LAND_A := -102.0                # the landing: flat from here
const END_A := -80.0                  # ... to here
const HEADROOM := 2.1                 # under the ramp: walked only where it is this high
const COR := Vector2(3.0, 3.2)        # the corridor off the landing to the holodeck (room8.gd): width, height
const COR_A := -PI / 2.0              # its place round the Tower (north: the landing's middle)
const GOAT_A := -0.785                # Goat Up's place round the Tower (45 degrees north of east: ahead-left coming in,
                                      # the middle of the ramp's gap)
# THE GAME'S TOWER, MEASURED (2026-12-18, --x=goat,goatprobe: six fixed heads, vr_game.gd PROBES; owner: "the goatup
# pillar itself sits much further back"): its axis is GOAT_BACK in front of the game's own origin (where its player
# stands, looking at it), 5.7 m across with its ledges; its back third is not built (seen from the side: cut flat).
const GOAT_BACK := 7.45               # the game's origin: this far out from the tower's axis
const GOAT_IN := 1.6                  # the axis: this far in from the Tower's wall (the unbuilt back inside the wall)
const GOAT_R := 3.2                   # its space's radius round the axis (the ledges ~2.85: room for the goats' leaps)
const GOAT_TOWER := 2.5               # the tower's own radius (the pictures are put back on it)
const GOAT_COLUMN := 2.2              # the real column inside it (its dark blocks are see-through: the column shows)
const GOAT_LIFT := 5.1                # the game's floor this far up (3.1 put the tower's foot on the Tower's floor; owner
                                     # 2026-12-18: "in the exact right spot but a little too low, let's raise it by 2 metres")
const GoatEye := preload("res://goat_eye.gd")
const GOAT_PITCH := 0.22              # played: the head this far up (radians; "head tilted slightly up")

var main: Node
var room6: Node
var root := ""
var hx0 := 0.0                        # the void's catwalk's end: the Tower's door (x)
var door_vp: SubViewport              # ONLY ITS DOORWAY FROM OUTSIDE: the portal's picture, its camera, its quad
var door_cam: Camera3D
var door_quad: MeshInstance3D
var door_mat: ShaderMaterial
var door_k := 0.0
var hx1 := 0.0                        # (the same: the hall that was between them is gone)
var zd := 0.0                         # the catwalk's line (z)
var drum := Vector3.ZERO              # the Tower's middle (floor)
var lit_k := 0.0
var lamps: Array[Light3D] = []        # [light, its full energy] pairs below
var lamp_energy: Array[float] = []
var goat: RefCounted                  # Goat Up VR (vr_game.gd)
var goat_at := Vector3.ZERO           # its axis on the floor (on the wall's line)
var goat_out := Vector3.ZERO          # its front (into the Tower)
var goat_played := false
var stand_at := Vector3.ZERO
var stand_yaw := 0.0
var prompt := ""
var about := ""   # the tile whose text {Y} shows here (main.gd _about_tile; "": none)
var t_visible := 0
var _down_d := 0.0
var _down_slow := 0
var _win_n := 0
var _win_slow := 0
var _win_worst := 0.0
var _win_sum := 0.0
var _goat_us := 0.0
var _goat_worst := 0.0
var frames := 0


func setup(main_: Node, room6_: Node, ud: String, port: int) -> void:
	main = main_
	room6 = room6_
	root = Paths.repo()
	hx0 = room6.shore_x
	hx1 = hx0
	zd = room6.side_z
	drum = Vector3(hx1 + DRUM_R, 0, zd)
	_build_tower()
	_build_ramp()
	_build_goat(ud, port + 1)
	_build_door()
	visible = false


# ------------------------------------------------------------------------------------------------------- building

func _mat(colour: Color, rough := 0.9, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	m.metallic = metal
	return m


func _add(n: Node3D) -> Node3D:
	add_child(n)
	_set_layers(n)
	return n


func _set_layers(n: Node) -> void:
	if n is VisualInstance3D and not n is Light3D: (n as VisualInstance3D).layers = VIS
	if n is Light3D:   # (a light has layers too: one not on the camera's is not there for it)
		(n as Light3D).light_cull_mask = LAYER | VIS
		(n as Light3D).layers = VIS
	for c in n.get_children(): _set_layers(c)


func _slab(a: Vector3, b: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = (b - a).abs()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = (a + b) / 2.0
	_add(mi)
	return mi


# A bar from a to b (a box that long, `thick` square).
func _bar(a: Vector3, b: Vector3, thick: float, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(thick, thick, a.distance_to(b))
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	_add(mi)
	var up := Vector3.UP if absf((b - a).normalized().y) < 0.99 else Vector3.RIGHT
	mi.look_at_from_position((a + b) / 2.0, b, up)
	return mi


func _lamp(l: Light3D, energy: float) -> void:
	l.light_energy = 0.0
	_add(l)
	l.light_specular = 0.04   # (its glint on the polished floor, just inside the door from the bridge, was a white glare - owner 2026-12-22: "a bright bloomed out light")
	lamps.append(l)
	lamp_energy.append(energy)


func _label(text: String, at: Vector3, yaw: float, size := 48) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.004
	l.modulate = Color(0.85, 0.85, 0.95)
	l.position = at
	l.rotation.y = yaw
	_add(l)
	return l


func _omni(at: Vector3, colour: Color, reach: float) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.position = at
	o.light_color = colour
	o.omni_range = reach
	o.omni_attenuation = 1.3
	return o


# THE TOWER: a tall dark drum - night-blue walls (the game's stars are drawn over them: _build_goat), a dark shining
# floor; the way in from the hall on the catwalk's line, the corridor's door off the ramp's landing (room8.gd). From
# the void it is a black shape against Neon (its outside: unshaded black).
func _build_tower() -> void:
	var night := _mat(Color(0.07, 0.08, 0.16), 0.95)
	var n := 72
	# (the way in; the corridor off the landing: the wall's segments within this of their angle are open between
	# these heights)
	var gaps := [[PI, asin((OPEN.x / 2.0 + 0.05) / DRUM_R), 0.0, OPEN.y], [COR_A, asin((COR.x / 2.0 + 0.05) / DRUM_R), LEVEL, LEVEL + COR.y]]
	for face in 2:   # (0: the inside; 1: the outside, a little bigger, black)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var r := DRUM_R + face * 0.25
		for i in n:
			var a0 := TAU * float(i) / n
			var a1 := TAU * float(i + 1) / n
			var mid := (a0 + a1) / 2.0
			var spans := [[0.0, DRUM_H]]
			for g in gaps:
				if absf(angle_difference(mid, g[0])) < g[1]: spans = [[0.0, g[2]], [g[3], DRUM_H]]
			var p0 := drum + Vector3(cos(a0), 0, sin(a0)) * r
			var p1 := drum + Vector3(cos(a1), 0, sin(a1)) * r
			var nm := -Vector3(cos(mid), 0, sin(mid)) * (1.0 if face == 0 else -1.0)
			for sp in spans:
				if sp[1] - sp[0] < 0.01: continue
				for v in [[p0, sp[0]], [p1, sp[0]], [p1, sp[1]], [p0, sp[0]], [p1, sp[1]], [p0, sp[1]]]:
					st.set_normal(nm)
					st.add_vertex(Vector3(v[0].x, v[1], v[0].z))
		var walls := MeshInstance3D.new()
		walls.mesh = st.commit()
		var wm: StandardMaterial3D = night.duplicate()
		wm.cull_mode = BaseMaterial3D.CULL_DISABLED
		if face == 1:
			wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			wm.albedo_color = Color(0, 0, 0)
		walls.material_override = wm
		_add(walls)
	for k in 2:   # the floor, the roof
		var disc := MeshInstance3D.new()
		var c := CylinderMesh.new()
		# (the floor: its top 5 mm down - at y 0 its rim under the wall lay in the catwalk's deck across the doorway,
		# fighting it: owner 2026-12-18, "another vertex fight in the doorway in the floor"; the deck now covers it)
		c.top_radius = DRUM_R + 0.25
		c.bottom_radius = DRUM_R + 0.25
		c.height = 0.2
		c.radial_segments = n
		disc.mesh = c
		disc.material_override = _mat(Color(0.1, 0.1, 0.13), 0.18, 0.3) if k == 0 else night
		disc.position = drum + Vector3(0, -0.105 if k == 0 else DRUM_H + 0.1, 0)
		_add(disc)
	# the way in's sides (the end wall to the Tower's) and its lintel, a glowing line round its mouth
	var dark := _mat(Color(0.04, 0.04, 0.05), 0.7)
	var x1 := drum.x - sqrt(DRUM_R * DRUM_R - OPEN.x * OPEN.x / 4.0) + 0.05
	for s in [-1.0, 1.0]:
		var z: float = zd + s * OPEN.x / 2.0
		_slab(Vector3(hx1 - 0.01, 0, z - 0.02 + s * 0.02), Vector3(x1, OPEN.y, z + 0.02 + s * 0.02), dark)
	_slab(Vector3(hx1 - 0.01, OPEN.y, zd - OPEN.x / 2.0), Vector3(drum.x - DRUM_R + 0.3, OPEN.y + 0.04, zd + OPEN.x / 2.0), dark)
	# the doorway's frame out in the void: all of the Tower that is seen from outside
	var frame := Look.glow(Color(0.3, 0.36, 0.9), 1.2)
	for f in [[Vector3(hx0 - 0.04, 0, zd - OPEN.x / 2.0 - 0.05), Vector3(hx0, OPEN.y + 0.05, zd - OPEN.x / 2.0)],
			[Vector3(hx0 - 0.04, 0, zd + OPEN.x / 2.0), Vector3(hx0, OPEN.y + 0.05, zd + OPEN.x / 2.0 + 0.05)],
			[Vector3(hx0 - 0.04, OPEN.y, zd - OPEN.x / 2.0 - 0.05), Vector3(hx0, OPEN.y + 0.05, zd + OPEN.x / 2.0 + 0.05)]]:
		var bar := _slab(f[0], f[1], frame)
		bar.layers = OUTSIDE
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# a soft fill, low: the floor and the ramp read, the walls stay night
	_lamp(_omni(drum + Vector3(0, 3.0, 0), Color(0.45, 0.5, 0.9), DRUM_H), 3.0)
	_lamp(_omni(drum + Vector3(0, DRUM_H - 4.0, 0), Color(0.4, 0.42, 0.9), DRUM_H), 1.2)
	_build_stars()


# The Tower's own stars (owner 2026-12-18: "can we show stars in the whole Tower?"): on its walls and roof until
# Goat Up's own are there (they fade as the game's picture comes) - and when the game isn't.
const STARS := """shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled;
uniform float lit = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 g = UV * vec2(260.0, 90.0);
	vec2 c = floor(g);
	float h = hash(c);
	vec2 at = vec2(hash(c + 3.1), hash(c + 7.7)) * 0.7 + 0.15;
	float d = length((fract(g) - at) * vec2(1.0, 1.6));
	float star = step(0.93, h) * smoothstep(0.13, 0.0, d) * (0.55 + 0.45 * sin(TIME * (0.6 + h * 2.0) + h * 40.0));
	ALBEDO = mix(vec3(0.7, 0.8, 1.0), vec3(1.0, 0.9, 0.75), hash(c + 1.3)) * star * lit * (0.4 + 1.6 * hash(c + 5.5));
}
"""
var stars_mat: ShaderMaterial

func _build_stars() -> void:
	var sky := MeshInstance3D.new()
	var sc := CylinderMesh.new()
	sc.top_radius = DRUM_R - 0.07
	sc.bottom_radius = DRUM_R - 0.07
	sc.height = DRUM_H - 0.1
	sc.radial_segments = 72
	sc.flip_faces = true
	sc.cap_bottom = false
	sc.cap_top = false   # (the caps' own UVs: the stars would be huge there)
	sky.mesh = sc
	stars_mat = ShaderMaterial.new()
	stars_mat.shader = Shader.new()
	stars_mat.shader.code = STARS
	sky.material_override = stars_mat
	sky.position = drum + Vector3(0, DRUM_H / 2.0, 0)
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add(sky)


var path := Curve2D.new()
var path_len := 0.0
var bay_s := 0.0                      # (metres along: the Tower's middle, the landing's start)
var land_s := 0.0
var legs: Array[Vector2] = []         # its posts' places on the floor


# A place on the floor beside it: s metres along, `off` to the right (boards.gd).
func ramp_side(s: float, off: float) -> Vector3:
	var p := _ramp_at(s, off)
	return Vector3(p.x, 0, p.z)


# Its height `s` metres from its foot.
func _ramp_y(s: float) -> float:
	if s < bay_s - BAY: return BAY_Y * clampf(s / (bay_s - BAY), 0.0, 1.0)
	if s < bay_s + BAY: return BAY_Y
	return lerpf(BAY_Y, LEVEL, clampf((s - bay_s - BAY) / (land_s - bay_s - BAY), 0.0, 1.0))


# On it: s metres along, `off` metres to the right of its middle line, y up from its deck.
func _ramp_at(s: float, off := 0.0, y := 0.0) -> Vector3:
	var at := path.sample_baked(s)
	var dir := (path.sample_baked(minf(s + 0.1, path_len)) - path.sample_baked(maxf(s - 0.1, 0.0))).normalized()
	return drum + Vector3(at.x - dir.y * off, _ramp_y(s) + y, at.y + dir.x * off)


func _lay_path() -> void:
	path.bake_interval = 0.05
	var pts := []   # ([the place, the way it goes, the handle before, the handle after])
	var arc := func(a0: float, a1: float) -> void:
		var n := 2
		var part := deg_to_rad(a1 - a0) / n
		var k := 4.0 / 3.0 * tan(absf(part) / 4.0) * RAMP_R
		for i in n + 1:
			var a := deg_to_rad(a0) + part * i
			pts.append([Vector2(cos(a), sin(a)) * RAMP_R, Vector2(-sin(a), cos(a)) * signf(part), k, k])
	arc.call(FOOT_A, 75.0)                                    # along the south wall
	pts[-1][3] = 2.1
	pts.append([Vector2(6.0, 3.9), Vector2(0, -1), 2.1, 1.65])     # back round
	pts.append([Vector2(3.0, 0.9), Vector2(-1, 0), 1.65, 1.1])
	pts.append([Vector2.ZERO, Vector2(-1, -1).normalized(), 1.1, 2.2])   # before Goat Up: across the way to it
	pts.append([Vector2(-4.4, -4.6), Vector2(0, -1), 2.0, 1.2])
	var at := pts.size()
	arc.call(-112.0, END_A)                                   # the north wall, the landing
	pts[at][2] = 1.2
	for p in pts: path.add_point(p[0], -p[1] * p[2], p[1] * p[3])
	path_len = path.get_baked_length()
	bay_s = path.get_closest_offset(Vector2.ZERO)
	var l := deg_to_rad(LAND_A)
	land_s = path.get_closest_offset(Vector2(cos(l), sin(l)) * RAMP_R)


# THE RAMP, built: a ribbon RAMP_W wide - solid under its low end (no walking under it there), on thin posts from where
# one can, on brackets by the wall; rails and a line of light down its free edges, small lamps over it.
func _build_ramp() -> void:
	_lay_path()
	var tools := []   # (the deck, the rails, the lines of light: a mesh each)
	for i in 3:
		var t := SurfaceTool.new()
		t.begin(Mesh.PRIMITIVE_TRIANGLES)
		tools.append(t)
	var quad := func(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3) -> void:
		var nm := (b - a).cross(c - a).normalized()
		var order := [a, c, b, a, d, c]   # (clockwise from outside)
		if nm.dot(out) < 0.0:
			nm = -nm
			order = [a, b, c, a, c, d]
		for v in order:
			st.set_normal(nm)
			st.add_vertex(v)
	var bar := func(st: SurfaceTool, a: Vector3, b: Vector3, w: float) -> void:
		var z := (b - a).normalized()
		var x := (Vector3.UP if absf(z.y) < 0.9 else Vector3.RIGHT).cross(z).normalized() * w / 2.0
		var y := z.cross(x)
		for side in [[x, y], [y, x], [-x, y], [-y, x]]:
			quad.call(st, a + side[0] - side[1], a + side[0] + side[1], b + side[0] + side[1], b + side[0] - side[1], side[0])
	var count := int(ceil(path_len / 0.3))
	var step := path_len / count
	var h := RAMP_W / 2.0
	var lifted := false   # (it stands clear of the floor from here on)
	for i in count:
		var s0 := i * step
		var s1 := s0 + step
		var solid := _ramp_y(s0) - RAMP_T < HEADROOM
		var l0 := _ramp_at(s0, -h)
		var r0 := _ramp_at(s0, h)
		var l1 := _ramp_at(s1, -h)
		var r1 := _ramp_at(s1, h)
		var under := func(v: Vector3) -> Vector3: return Vector3(v.x, 0.0 if solid else v.y - RAMP_T, v.z)
		quad.call(tools[0], l0, r0, r1, l1, Vector3.UP)
		quad.call(tools[0], l0, l1, under.call(l1), under.call(l0), l0 - r0)
		quad.call(tools[0], r0, r1, under.call(r1), under.call(r0), r0 - l0)
		if not solid:
			quad.call(tools[0], under.call(l0), under.call(r0), under.call(r1), under.call(l1), Vector3.DOWN)
			if not lifted:   # (the solid part's last face)
				lifted = true
				quad.call(tools[0], Vector3(l0.x, 0, l0.z), Vector3(r0.x, 0, r0.z), under.call(r0), under.call(l0), _ramp_at(s1) - _ramp_at(s0))
		if i % 3 == 0:   # the rails' posts, the rails and the lines of light to the next ones
			var s2 := minf(s0 + 3.0 * step, path_len)
			for e in [-h + 0.04, h - 0.04]:
				var a := _ramp_at(s0, e)
				var b := _ramp_at(s2, e)
				if _walled(a): continue
				bar.call(tools[2], a + Vector3(0, 0.02, 0), b + Vector3(0, 0.02, 0), 0.03)
				# (no rails at the bay, nothing before the game: owner 2026-12-22 - still kept on it, keep_on_ramp)
				if s2 > bay_s - OPEN_BAY and s0 < bay_s + OPEN_BAY: continue
				if s2 + 3.0 * step > bay_s - OPEN_BAY and s2 < bay_s: bar.call(tools[1], b, b + Vector3(0, 1.05, 0), 0.045)   # (the last one's end)
				bar.call(tools[1], a, a + Vector3(0, 1.05, 0), 0.045)
				bar.call(tools[1], a + Vector3(0, 1.03, 0), b + Vector3(0, 1.03, 0), 0.05)
				bar.call(tools[1], a + Vector3(0, 0.52, 0), b + Vector3(0, 0.52, 0), 0.03)
		if not solid and i % 14 == 5:   # held up: a post, or by the wall a bracket
			var mid := _ramp_at(s0, 0.0, -RAMP_T)
			if _walled(l0): bar.call(tools[1], _ramp_at(s0, -h - 0.1, -RAMP_T - 0.9), _ramp_at(s0, h - 0.3, -RAMP_T), 0.09)
			else:
				bar.call(tools[1], Vector3(mid.x, 0, mid.z), mid, 0.1)
				legs.append(Vector2(mid.x, mid.z))
	# the landing's end, its rail
	var el := _ramp_at(path_len, -h)
	var er := _ramp_at(path_len, h - 0.04)
	var low := Vector3(0, -RAMP_T, 0)
	quad.call(tools[0], el, er, er + low, el + low, _ramp_at(path_len) - _ramp_at(path_len - 0.2))
	for y in [1.03, 0.52]: bar.call(tools[1], el + Vector3(0, y, 0), er + Vector3(0, y, 0), 0.05 if y > 1.0 else 0.03)
	bar.call(tools[1], er, er + Vector3(0, 1.05, 0), 0.045)
	var mats := [Look.paint(Color(0.3, 0.3, 0.36), 0.5, 0.3), Look.paint(Color(0.3, 0.3, 0.36), 0.3, 0.8), Look.glow(Color(0.35, 0.45, 1.0), 1.4)]
	for i in 3:
		var mesh := MeshInstance3D.new()
		mesh.mesh = tools[i].commit()
		mesh.material_override = mats[i]
		if i == 2: mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_add(mesh)
	# its lamps: small, cool, six along it (every other one shadowed: the rail's bars)
	for k in 6:
		var l := Look.omni(self, _ramp_at(path_len * (k + 0.5) / 6.0, -h + 0.25, 2.3), Color(0.6, 0.7, 1.0), 0.0, 6.5, LAYER | VIS, k % 2 == 0)
		_set_layers(l)
		lamps.append(l)
		lamp_energy.append(3.5)
	if main.tries.has("rampwalk"):
		var line := ""
		for i in count + 1: line += "%.2f,%.2f,%.2f " % [_ramp_at(i * step).x - drum.x, _ramp_at(i * step).z - drum.z, _ramp_y(i * step)]
		print("ramp: %.1f m, the bay at %.1f, the landing from %.1f; legs %s\nramppath: %s" % [path_len, bay_s, land_s, str(legs), line])


# An edge this close to the Tower's wall needs no rail.
func _walled(v: Vector3) -> bool:
	return Vector2(v.x - drum.x, v.z - drum.z).length() > DRUM_R - 0.45


# Goat Up VR's tower against the Tower's wall: a real dark column at the game's own tower's axis, its back in the wall
# (the game's tower is built round it - its dark parts show the column, never a hole), a low plinth at its foot; the
# game's space a cylinder round the axis (the wall hides its back), its black see-through; the game's stars on a shell
# just inside the Tower's walls and roof (the same picture, where the game's own space isn't).
func _build_goat(ud: String, port: int) -> void:
	var out := Vector3(cos(GOAT_A), 0, sin(GOAT_A))   # (from the middle to the wall)
	goat_at = drum + out * (DRUM_R - GOAT_IN)
	goat_out = -out
	var basis := Basis.looking_at(out, Vector3.UP)   # (+z: the column's front, into the Tower)
	var stone := Look.paint(Color(0.05, 0.05, 0.07), 0.7)
	var side_v := Vector3(-out.z, 0, out.x)
	for s in [-1.0, 1.0]:   # the column lit from its foot, either side
		var at: Vector3 = goat_at + goat_out * (GOAT_R + 0.6) + side_v * float(s) * 2.4 + Vector3(0, 0.15, 0)
		var up := Look.spot(self, at, goat_at + Vector3(0, 9.0, 0), Color(0.55, 0.6, 1.0), 0.0, 20.0, 30.0, LAYER | VIS, false)
		_set_layers(up)
		lamps.append(up)
		lamp_energy.append(4.0)
	var disc := func(r: float, h: float, y: float, mat: Material) -> void:
		var m := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = r
		cm.bottom_radius = r
		cm.height = h
		cm.radial_segments = 48
		m.mesh = cm
		m.material_override = mat
		m.position = goat_at + Vector3(0, y, 0)
		_add(m)
	disc.call(GOAT_COLUMN, DRUM_H, DRUM_H / 2.0, stone)
	disc.call(GOAT_R + 0.16, 0.065, 0.0325, Look.glow(Color(0.35, 0.45, 1.0), 1.4))   # (the plinth's glowing lip,
	disc.call(GOAT_R + 0.12, 0.07, 0.035, Look.paint(Color(0.06, 0.06, 0.08), 0.4, 0.4))   # ... and its top)
	var VrGame := load("res://vr_game.gd")
	goat = VrGame.new(main, "goatup_vr", port, ud.path_join("room7_goatup"), 1, false)
	goat.reproject(goat_at, GOAT_TOWER, GOAT_R)
	goat.game_space = Transform3D(basis, goat_at + goat_out * GOAT_BACK + Vector3(0, GOAT_LIFT, 0))
	if main.tries.has("goatprobe"):   # (tests: the game's tower seen from fixed heads round its origin - vr_game.gd PROBES)
		var D := 20.0
		var y := 3.0
		goat.probes = [["front", Transform3D(Basis.looking_at(Vector3(0, 0, -1)), Vector3(0, y, D))],
				["right", Transform3D(Basis.looking_at(Vector3(-1, 0, 0)), Vector3(D, y, 0))],
				["back", Transform3D(Basis.looking_at(Vector3(0, 0, 1)), Vector3(0, y, -D))],
				["left", Transform3D(Basis.looking_at(Vector3(1, 0, 0)), Vector3(-D, y, 0))],
				["origin", Transform3D(Basis.looking_at(Vector3(0, 0, -1)), Vector3(0, y, 0))],
				["high", Transform3D(Basis.looking_at(Vector3(0, -1, 0), Vector3(0, 0, -1)), Vector3(0, 40, 0))]]
	var vol := MeshInstance3D.new()
	var vm := CylinderMesh.new()
	vm.top_radius = GOAT_R
	vm.bottom_radius = GOAT_R
	vm.height = DRUM_H - 0.12
	vm.radial_segments = 48
	vol.mesh = vm
	vol.material_override = goat.mat
	vol.position = goat_at + Vector3(0, 0.07 + vm.height / 2.0, 0)
	vol.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add(vol)
	# THE GAME'S STARS: on a shell just inside the walls and roof - AND ACROSS THE FLOOR (owner 2026-12-19: from the
	# bridge "the floor inside is transparent and we can see Goatup through the floor. It actually looks really cool
	# and consistent. When we enter the room, the real floor pops in. Let's make it so the floor always keeps that
	# semi transparent look"). What that was: the shell was a whole drum, so from outside one looked in through its
	# near face - the stars (added, by direction) lay over everything seen through the doorway, the floor too; a
	# step inside the shell they left the floor. Now the shell is open at the doorways (nothing of it between the
	# visitor and the room, from anywhere) and has a floor of its own: the stars lie in the floor always.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 72
	var r := DRUM_R - 0.04
	var gaps := [[PI, asin((OPEN.x / 2.0 + 0.3) / DRUM_R), 0.0, OPEN.y + 0.1], [COR_A, asin((COR.x / 2.0 + 0.3) / DRUM_R), LEVEL - 0.1, LEVEL + COR.y + 0.1]]
	var top := DRUM_H - 0.03
	for i in n:
		var a0 := TAU * float(i) / n
		var a1 := TAU * float(i + 1) / n
		var mid := (a0 + a1) / 2.0
		var spans := [[0.0, top]]
		for g in gaps:
			if absf(angle_difference(mid, g[0])) < g[1]: spans = [[0.0, g[2]], [g[3], top]]
		var p0 := drum + Vector3(cos(a0), 0, sin(a0)) * r
		var p1 := drum + Vector3(cos(a1), 0, sin(a1)) * r
		for sp in spans:
			if sp[1] - sp[0] < 0.01: continue
			for v in [[p0, sp[0]], [p1, sp[0]], [p1, sp[1]], [p0, sp[0]], [p1, sp[1]], [p0, sp[1]]]:
				st.add_vertex(Vector3(v[0].x, v[1], v[0].z))
		for y in [0.004, top]:   # the floor (just over the real one), the roof
			for v in [drum, p0, p1]: st.add_vertex(Vector3(v.x, y, v.z))
	var sky := MeshInstance3D.new()
	sky.mesh = st.commit()
	sky.material_override = goat.sky_mat
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sky.extra_cull_margin = 4.0
	_add(sky)
	_label("GOAT UP VR  (2018)", goat_at + goat_out * (GOAT_R + 0.45) + Vector3(0, 0.08, 0), atan2(goat_out.x, goat_out.z), 32).rotation.x = -PI / 2.0


# ONLY ITS DOORWAY FROM OUTSIDE: the portal in the way in.
func _build_door() -> void:
	door_vp = SubViewport.new()
	door_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	door_vp.size = Vector2i(640, 360)
	main.door_view(door_vp)
	door_vp.use_hdr_2d = true   # (the picture as the camera's own, before its glow and tone: the same light either side of the doorstep)
	add_child(door_vp)
	door_cam = Camera3D.new()
	door_cam.cull_mask = TOWER
	var env: Environment = main.env.duplicate() if main.env != null else Environment.new()
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR   # (tone-mapped once, by the visitor's camera)
	env.glow_enabled = false
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0)
	env.ssr_enabled = true                              # (the floor's mirror)
	# (owner 2026-12-21, the Steam Deck: room6.gd's back portal - its bounce-light volumes 314 MB, made at its first
	# frame: here the same. --x=portalgi: as before)
	if not main.tries.has("portalgi"):
		env.sdfgi_enabled = false
		env.ssil_enabled = false
		env.volumetric_fog_enabled = false
	door_cam.environment = env
	door_vp.add_child(door_cam)
	door_quad = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = OPEN
	door_quad.mesh = q
	door_quad.position = Vector3(hx0 - 0.02, OPEN.y / 2.0, zd)
	door_quad.rotation.y = -PI / 2.0   # (facing -x: the bridge)
	door_quad.layers = 1024            # (the void's camera's layer)
	door_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	door_mat = ShaderMaterial.new()
	door_mat.shader = Shader.new()
	door_mat.shader.code = """shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;
uniform sampler2D view : filter_linear;   // (linear light: the viewport's use_hdr_2d)
uniform sampler2D view_r : filter_linear;   // (a headset's right eye: vr.gd)
uniform float live = 1.0;
uniform vec3 rest = vec3(0.0);
void fragment() {
	vec3 c = VIEW_INDEX == 0 ? texture(view, SCREEN_UV).rgb : texture(view_r, SCREEN_UV).rgb;
	c = mix(vec3(0.0), min(c, vec3(4.0)), vec3(greaterThanEqual(c, vec3(0.0))));   // (what is no number: black - the void's glow spread it over the doorway)
	ALBEDO = mix(rest, c, live);
}
"""
	door_mat.set_shader_parameter("view", door_vp.get_texture())
	door_mat.set_shader_parameter("rest", Color(0.012, 0.014, 0.035))
	door_quad.material_override = door_mat
	door_quad.visible = false
	add_child(door_quad)


# Each frame: inside (the Tower's zone, the corridor beyond - not the holodeck, whose camera is its own) the
# visitor's camera draws the Tower's layer; from the void it does not, and the doorway is the portal - drawn from
# PORTAL_NEAR, by a camera with the visitor's own view.
func _door(zone: int) -> void:
	var cam: Camera3D = main.camera
	# (INSIDE BY WHERE THE CAMERA IS, not by the zone - the zone follows 0.3 s after the doorstep, and for that long
	# the camera was past the portal with the Tower's layer still off: "a distinct pop as we load into the room",
	# owner 2026-12-19. The switch is 0.3 m before the doorway's line, where the portal fills the view: the same
	# picture by the other way.)
	var c := cam.global_position
	var in_door: bool = c.x > hx0 - 0.3 and c.x < drum.x and absf(c.z - zd) < OPEN.x / 2.0 + 0.2
	var inside: bool = zone == HOLO or in_door or Vector2(c.x - drum.x, c.z - drum.z).length() < DRUM_R + 0.25
	if main.tries.has("towershape"): inside = true   # (tests: the Tower's shape seen from outside, as it was)
	if inside: cam.cull_mask |= TOWER
	else: cam.cull_mask &= ~TOWER
	var near: bool = not inside and visible and c.x < hx0 and c.distance_to(Vector3(hx0, 1.5, zd)) < PORTAL_NEAR
	door_k = move_toward(door_k, 1.0 if near else 0.0, 0.04)
	door_quad.visible = not inside and visible
	door_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if door_k > 0.0 and not inside else SubViewport.UPDATE_DISABLED
	door_mat.set_shader_parameter("live", door_k)
	if door_k <= 0.0 or inside: return
	var size := Vector2i(main.get_viewport().get_visible_rect().size)
	var e: Environment = door_cam.environment
	if main.env != null:   # (the museum's ambient light changes as one goes: kept the same)
		e.ambient_light_energy = main.env.ambient_light_energy
		e.ambient_light_color = main.env.ambient_light_color
		e.ssao_enabled = main.env.ssao_enabled
	if door_vp.size != size: door_vp.size = size
	door_cam.global_transform = cam.global_transform
	door_cam.fov = cam.fov
	door_cam.near = cam.near
	door_cam.far = cam.far
	if main.vr != null: main.vr.window(door_vp, door_cam, door_mat)


# A half-cylinder, its flat side on z = 0, its round side towards +z: sides, the flat back, the caps (all faces out).
func _half_column(r: float, h: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 32
	var tri := func(a: Vector3, b: Vector3, c: Vector3) -> void:
		var nm := (b - a).cross(c - a).normalized()
		for v in [a, b, c]:
			st.set_normal(nm)
			st.add_vertex(v)
	for i in n:
		var a0 := PI * float(i) / n
		var a1 := PI * float(i + 1) / n
		var p0 := Vector3(cos(a0) * r, 0, sin(a0) * r)
		var p1 := Vector3(cos(a1) * r, 0, sin(a1) * r)
		var up := Vector3(0, h, 0)
		tri.call(p0, p0 + up, p1 + up)   # (the round side, facing out)
		tri.call(p0, p1 + up, p1)
		tri.call(Vector3(0, h, 0), p1 + up, p0 + up)   # (the top, facing up)
	return st.commit()


# A flat half-ring (r0..r1, its round side towards +z), t thick.
func _half_ring(r0: float, r1: float, t: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 32
	for i in n:
		var a0 := PI * float(i) / n
		var a1 := PI * float(i + 1) / n
		var q := [Vector3(cos(a0) * r0, t, sin(a0) * r0), Vector3(cos(a0) * r1, t, sin(a0) * r1), Vector3(cos(a1) * r1, t, sin(a1) * r1), Vector3(cos(a1) * r0, t, sin(a1) * r0)]
		for k in [0, 2, 1, 0, 3, 2]:
			st.set_normal(Vector3.UP)
			st.add_vertex(q[k])
		var side := [Vector3(cos(a0) * r1, 0, sin(a0) * r1), Vector3(cos(a1) * r1, 0, sin(a1) * r1), q[2], q[1]]   # (its outer edge)
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3(cos(a0), 0, sin(a0)))
			st.add_vertex(side[k])
	return st.commit()


# ------------------------------------------------------------------------------------------------- the visitor

# (the hall is gone: room6.gd still asks)
func in_hall(_p: Vector3) -> bool:
	return false


# In the Tower (any of its floors).
func in_drum(p: Vector3) -> bool:
	return Vector2(p.x - drum.x, p.z - drum.z).length() < DRUM_R and p.y < LEVEL + 1.5


# By the ramp: [metres along it, metres off its middle line (right: +), whether past an end].
func _by_ramp(p: Vector3) -> Array:
	var v := Vector2(p.x - drum.x, p.z - drum.z)
	var s := path.get_closest_offset(v)
	var a := _ramp_at(s)
	var b := _ramp_at(s, 1.0)
	var right := Vector2(b.x - a.x, b.z - a.z)
	var to := v - Vector2(a.x - drum.x, a.z - drum.z)
	return [s, to.dot(right), absf(to.dot(Vector2(right.y, -right.x))) > 0.06 and (s < 0.05 or s > path_len - 0.05)]


# The corridor's door off the landing: on through the wall there (room8.gd's from there).
func _at_cor(p: Vector3) -> bool:
	return p.y > LEVEL - 0.3 and p.z < drum.z - RAMP_R and Vector2(p.x - drum.x, p.z - drum.z).length() < DRUM_R + 0.4 and absf(p.x - drum.x) < COR.x / 2.0 - 0.35


# Feet on the ramp (or its landing): over its ribbon, at its height there.
func on_ramp(p: Vector3) -> bool:
	if _at_cor(p): return true
	var q := _by_ramp(p)
	return not q[2] and absf(q[1]) < RAMP_W / 2.0 + 0.1 and absf(p.y - _ramp_y(q[0])) < 0.45


# A step on it that would cross its rails: kept to them, so one slides along (main.gd _walk).
func keep_on_ramp(p: Vector3) -> Vector3:
	if p.y > LEVEL + 1.0 or not owns(p) or _at_cor(p) or not on_ramp(p): return p
	var q := _by_ramp(p)
	var most := RAMP_W / 2.0 - 0.31
	if absf(q[1]) <= most or (p.y <= 0.2 and absf(q[1]) > most + 0.3): return p   # (low: not one on the floor beside it)
	var at := _ramp_at(q[0], clampf(q[1], -most, most))
	return Vector3(at.x, p.y, at.z)


# The ramp's top (main.gd's warp): on the landing, looking at Goat Up's tower.
func landing() -> Vector3:
	return _ramp_at(path_len - 1.7)


func landing_yaw() -> float:
	return main._yaw_to(landing(), goat_at)


# The Tower's (and its ramp's) places, whatever their height: not the Tempest Zone's plain above (room4.gd up()).
func owns(p: Vector3) -> bool:
	return Vector2(p.x - drum.x, p.z - drum.z).length() < DRUM_R + 0.6 and p.y < LEVEL + 1.5


# The feet's height in the Tower (NAN: not in it - main.gd asks the others).
func floor_y(p: Vector3) -> float:
	if not owns(p): return NAN
	if on_ramp(p): return LEVEL if _at_cor(p) else _ramp_y(_by_ramp(p)[0])
	return p.y if p.y > 1.2 else 0.0


func zone_at(p: Vector3) -> int:
	if owns(p): return REV
	if p.y > 1.2: return -1
	if p.x > hx0 - WALL / 2.0 and p.x < drum.x and absf(p.z - zd) < OPEN.x / 2.0 + 0.3: return REV   # (the way in)
	return -1


func allowed(p: Vector3) -> bool:
	var r := Vector2(p.x - drum.x, p.z - drum.z).length()
	if r > DRUM_R + 3.0: return false
	var q := _by_ramp(p)
	var on := on_ramp(p)
	if on and p.y > 0.2:                                                                         # up the ramp, the landing
		return _at_cor(p) or (absf(q[1]) < RAMP_W / 2.0 - 0.3 and q[0] < path_len - 0.3)
	if p.y > 1.2: return false
	var dz := absf(p.z - zd)
	if p.x > hx0 - 0.5 and p.x <= hx0 + 0.3 and dz < room6.CAT_W / 2.0 - 0.3: return true        # off the catwalk
	if p.x >= hx1 - 0.45 and p.x < drum.x - DRUM_R + 0.6 and dz < OPEN.x / 2.0 - 0.3: return true # the way in
	if r >= DRUM_R - 0.4: return false
	if Vector2(p.x - goat_at.x, p.z - goat_at.z).length() < GOAT_R + 0.4: return false           # Goat Up's tower
	if not q[2] and absf(q[1]) < RAMP_W / 2.0 + 0.3:                                             # under the ramp: its foot, or where it is high
		if on: return absf(q[1]) < RAMP_W / 2.0 - 0.3
		if _ramp_y(q[0]) - RAMP_T <= HEADROOM: return false
	for l in legs:
		if Vector2(p.x - drum.x, p.z - drum.z).distance_to(l - Vector2(drum.x, drum.z)) < 0.35: return false
	return true                                                                                  # the Tower's floor


func light_part(_l: Node3D) -> int:
	return REV


func busy() -> bool:
	return goat_played


func pose() -> Array:
	if goat_played:   # (where one stood, turned to the tower, the head following the goat up and down it: _follow)
		return [stand_at + Vector3(0, main.EYE, 0), main._yaw_to(stand_at, goat_at), tilt]
	return [stand_at + Vector3(0, main.EYE, 0), stand_yaw, 0.0]


# A facing Goat Up: played.
func use(p: Vector3, yaw: float, _pitch: float) -> bool:
	if not visible or goat_played or closed != null: return false
	if _at_goat(p, yaw) and goat.on and goat.exhibit.taken > 0:
		goat_played = true
		goat.played = true
		stand_at = main.player_pos
		stand_yaw = main.yaw
		main._begin_move(1.0)
		return true
	return false


# Left: back where one stood.
func put_down() -> void:
	if goat_played:
		goat_played = false
		goat.played = false
		main.yaw = main._yaw_to(stand_at, goat_at)
		main.pitch = 0.1
		main._begin_move(0.6)


# Anywhere in the Tower (the floor, the ramp, its landing), whichever way one faces (owner 2026-12-18: "allow the
# player to start or resume play from anywhere in this Drum"; it was within 12 m, facing it): played, the view turns
# to the tower from there.
func _at_goat(p: Vector3, _yaw: float) -> bool:
	return in_drum(p)


# ------------------------------------------------------------------------------------------------- every frame

# NOT HERE (have.gd: Minotaur Arcade Volume 1, Goat Up VR's, not on this PC): never started; brass posts in an arc
# before the tower, the out of order sign in front of them (out_of_order.gd) - A its Steam page.
var closed: Node3D
func _close_off() -> void:
	var side := Vector3(goat_out.z, 0, -goat_out.x)
	var posts := []
	for k in 5:
		var a := (k - 2) * 0.32
		posts.append(goat_at + (goat_out * cos(a) + side * sin(a)) * (GOAT_R + 1.0))
	var sign_at := goat_at + goat_out * (GOAT_R + 1.9)
	closed = load("res://out_of_order.gd").make(self, posts, sign_at, atan2(goat_out.x, goat_out.z), "goatup", ["gr2018"], "Goat Up VR", false, VIS)
	main.closed.append(closed)


func update(delta: float, p: Vector3, pad: Array, zone: int, fade: float) -> void:
	frames += 1
	if frames == 1 and not main.have.ready("gr2018"): _close_off()
	_tests()
	var here := zone == REV
	# (from the corridor and the holodeck: only while its doorway is in sight - room8.gd sees_tower, 2026-12-19)
	var r8: Node = main.get("room8")
	var _v0 := Time.get_ticks_usec()
	visible = here or zone == NEON or (zone == HOLO and (r8 == null or r8.sees_tower)) or (r8 != null and r8.warming)
	t_visible = Time.get_ticks_usec() - _v0   # (tests: what showing / hiding the Tower costs)
	_door(zone)
	lit_k = move_toward(lit_k, 1.0 if visible else 0.0, delta / 2.0)
	var e := smoothstep(0.0, 1.0, lit_k)
	for i in lamps.size(): lamps[i].light_energy = lamp_energy[i] * e
	# Goat Up: on from the bridge out of Space Giraffe's room (owner 2026-12-18: "the trigger for goatupVR to start as
	# when the player starts on the bridge to the GoatDrum, leaving the sofa area. That should be enough time to prime
	# that game"), in the Tower and in the corridor beyond; off out in the void and in the holodeck (room8.gd: its own
	# VR games)
	var holo: Node = main.get("room8")
	# (OFF A METRE THROUGH THE LANDING'S DOOR - owner 2026-12-19: "goatup seems to run when we're in the arcade, let's
	# stop Goatup's processes 1 metre through the exit door from the drum": it ran all down the corridor and in the
	# arcade, a second game drawing 120 pictures a second beside the cabinets'. Now only the corridor's first metre.)
	var goat_on: bool = here or room6.on_bridge(p) or (zone == HOLO and holo != null and p.z > holo.z0 - 1.0)
	# (and kept on until out of all that for 2 s: a seam between places, a step back, never closes it - a start costs
	# its loading, and closing then starting again waits for the last copy to go: vr_game.gd ONE COPY AT A TIME)
	goat_off_t = 0.0 if goat_on else goat_off_t + delta
	goat.fade = e
	stars_mat.set_shader_parameter("lit", e * (1.0 - goat.lit))
	var _t0 := Time.get_ticks_usec()
	goat.update(delta, closed == null and goat_off_t < 2.0 and (main.quit_after < 0 or main.tries.has("goat")), pad)
	var _el := float(Time.get_ticks_usec() - _t0)
	_goat_us += _el
	_goat_worst = maxf(_goat_worst, _el)
	if goat_played and not goat.on: put_down()
	_follow(delta)
	_prompt(p)


# THE HEAD FOLLOWS THE GOAT (owner 2026-12-18: "have the player head track the goat with a slow follow ... head tilted
# slightly up"). In play the screen scrolls up and the goat jumps to keep on it; goat_eye.gd finds it in the game's
# pictures, anywhere across the tower -> the tilt that looks at it, a little over it, down as well as up; eased there
# slowly. DOWN AT ONCE (2026-12-22, owner: "Play starts and we should look down immediately, currently the player is
# off-screen when we start ... the low tracking is too slow"): with no goat of the player's for 2 s (between games) the
# head waits where one will start (STARTS); and the further below the view the goat is, the faster the head goes down.
const GOAT_FACE := 2.65               # the goats' line: this far out from the tower's axis
const LOOK_OVER := 0.05               # (radians)
const CALM := 0.12
const STARTS := 3.3                   # where a game's goat starts (m)
const PLAYS := Vector2(1.2, 9.5)      # the heights it plays at (m): below, it is falling to its death - not followed
var _sig_next := 0.0
var _sig_file: FileAccess = null
var goat_off_t := 9.0               # how long Goat Up has not been wanted (s): put away after 2
var tilt := GOAT_PITCH
var tilt_want := GOAT_PITCH
var eye := GoatEye.new()
var _look_t := 0.0
var _seen_y := -1.0
var _lost_t := 0.0


# The tilt that looks at this place on the tower, from where one stands (turned to the tower's middle).
func _tilt_to(on: Vector3, from: Vector3) -> float:
	var ahead := Vector3(goat_at.x - from.x, 0, goat_at.z - from.z).normalized()
	return clampf(atan2(on.y - from.y - main.EYE, maxf(0.5, (on - from).dot(ahead))) + LOOK_OVER, -0.6, 0.8)


func _start_tilt(from: Vector3) -> float:
	return _tilt_to(goat_at + goat_out * GOAT_FACE + Vector3(0, STARTS - goat_at.y, 0), from)


func _follow(delta: float) -> void:
	var news := eye.take()
	if not goat_played or goat.looking:
		tilt = _start_tilt(main.player_pos)
		tilt_want = tilt
		_seen_y = -1.0
		_lost_t = 0.0
		eye.forget()
		return
	_look_t += delta
	_lost_t += delta
	if _look_t >= 0.1 and not eye.busy():
		_look_t = 0.0
		var drawn = goat.mat.get_shader_parameter("drawn")   # (the room -> the head this picture was drawn for)
		if drawn is Transform3D: eye.look(goat.exhibit.picture_image, goat.exhibit.pic_w, goat.exhibit.pic_h, drawn, goat.eye_tans, goat_at, goat_out)
	if news and eye.seen and eye.at.y >= PLAYS.x and eye.at.y <= PLAYS.y:
		_seen_y = eye.at.y
		_lost_t = 0.0
		# (within CALM of where it looks: left be - the head doesn't chase every hop)
		var off := _tilt_to(eye.at, stand_at) - tilt
		tilt_want = tilt + signf(off) * maxf(0.0, absf(off) - CALM)
	if _lost_t > 2.0:
		tilt_want = _start_tilt(stand_at)
		_seen_y = -1.0
	var slow := lerpf(1.2, 0.2, smoothstep(0.04, 0.25, tilt - tilt_want))   # (up: ~2 s to most of the way; down: at once when it's far)
	tilt = lerpf(tilt, tilt_want, 1.0 - exp(-delta / slow))


func _exit_tree() -> void:
	eye.stop()


func _prompt(p: Vector3) -> void:
	prompt = ""
	about = "gr2018" if visible and not goat_played and _at_goat(p, main.yaw) else ""
	if closed != null:   # (not bought: the sign before the tower says what to do)
		if visible and _at_goat(p, main.yaw): prompt = "Goat Up VR: out of order"
		return
	if goat_played:
		prompt = "Goat Up VR\n{LEAVE} Close"
		return
	if visible and _at_goat(p, main.yaw):
		if goat.note != "": prompt = "Goat Up VR: " + goat.note
		elif not goat.on: prompt = "Goat Up VR: not started in a scripted run (--x=goat starts it)" if main.quit_after >= 0 else "Goat Up VR"
		elif goat.exhibit.taken <= 0: prompt = "Goat Up VR: starting..."
		else: prompt = "Goat Up VR\n{A} Play it from here"
		return


# (main.gd's fog: none here now - the drum's white beams went with it.)
func fog_want(_p: Vector3) -> float:
	return 0.0


func _tests() -> void:
	if main.tries.has("topflip") and frames >= 240 and frames % 180 == 0:   # (tests: the window's always-on-top switched)
		var on := (frames / 180) % 2 == 0
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, on)
		print("topflip: frame %d on %s" % [frames, on])
	# (tests: rampdown - from frame 300: off the landing's top, down the ramp to its foot, across to the middle, 3 m a
	# second by the clock; every frame over 9.5 ms printed. With `goat`: Goat Up running, as in a real visit.)
	if main.tries.has("rampdown") and frames >= 300:   # (per 120 frames: how many were slow, the worst, what the exhibit's exchange took)
		var ft: float = main.get_process_delta_time()
		_win_n += 1
		if ft > 0.0095: _win_slow += 1
		_win_worst = maxf(_win_worst, ft)
		_win_sum += ft
		if _win_n == 120:
			print("route: frames %d-%d: %d slow, mean %.1f ms, worst %.1f | goat update %.2f ms mean, %.1f worst | pics %d (%dx%d), read %.2f ms a frame, show %.2f" % [frames - 119, frames, _win_slow, _win_sum / 120.0 * 1000.0, _win_worst * 1000.0, _goat_us / 120.0 / 1000.0, _goat_worst / 1000.0, goat.exhibit.taken, goat.exhibit.pic_w, goat.exhibit.pic_h, goat.exhibit.stat_read_us / 120000.0, goat.exhibit.stat_show_us / 120000.0])
			goat.exhibit.stat_read_us = 0
			goat.exhibit.stat_show_us = 0
			_win_n = 0; _win_slow = 0; _win_worst = 0.0; _win_sum = 0.0; _goat_us = 0.0; _goat_worst = 0.0
	if main.tries.has("rampdown") and frames >= 300 and _down_d >= 0.0:
		var dt: float = main.get_process_delta_time()
		_down_d += dt * 3.0
		var s := path_len - 0.5 - _down_d
		if s > 0.2:
			main.player_pos = _ramp_at(s)
			main.yaw = main._yaw_to(main.player_pos, _ramp_at(maxf(s - 0.8, 0.0)))
		else:
			var foot := _ramp_at(0.2)
			var k := -s / foot.distance_to(drum)
			main.player_pos = foot.lerp(drum + Vector3(0, 0, 3.0), minf(k, 1.0))
			main.yaw = main._yaw_to(foot, drum)
			if k >= 1.0:
				print("route: done at frame %d, %d frames over 9.5 ms of %d" % [frames, _down_slow, frames - 300])
				_down_d = -1.0
		if dt > 0.0095:
			_down_slow += 1
			if _down_slow < 12: print("route: frame %d %.1f ms at %.1f m, y %.1f" % [frames, dt * 1000.0, s, main.player_pos.y])
	if main.tries.has("rampwalk") and frames >= 200:   # (tests: in by the hall's end, across to the ramp's foot, up it to the landing; 3 m a second)
		var d := (frames - 200) * 0.05
		var start := drum - Vector3(DRUM_R - 1.0, 0, 0)
		var before := _ramp_at(0.0) - (_ramp_at(0.5) - _ramp_at(0.0)).normalized() * 1.0   # (a metre before its foot)
		before.y = 0.0
		var leg := start.distance_to(before)
		if d <= leg:
			main.player_pos = start.lerp(before, d / leg)
			main.yaw = main._yaw_to(start, before)
		else:
			var s := minf(d - leg - 1.0, path_len - 0.5)
			main.player_pos = _ramp_at(s) if s >= 0.0 else before.lerp(_ramp_at(0.0), s + 1.0)
			if s < path_len - 1.0: main.yaw = main._yaw_to(main.player_pos, _ramp_at(maxf(s, 0.0) + 0.8))
		if not allowed(main.player_pos) or absf(floor_y(main.player_pos) - main.player_pos.y) > 0.05: print("rampwalk: BAD at %s, floor %.2f" % [str(main.player_pos - drum), floor_y(main.player_pos)])
		if frames % 120 == 0: print("rampwalk: frame %d at %s  zone %d  allowed %s  on the ramp %s" % [frames, str(main.player_pos), main.zone, str(allowed(main.player_pos)), str(on_ramp(main.player_pos))])
	# (tests: --x=goat,goatpics - played once its pictures come; then the game's own picture, and a view of the room,
	# saved every 2 s into the userdata - to find the goat in them)
	if main.tries.has("goatpics"):
		if not goat_played and goat.on and goat.exhibit.taken > 30 and frames > 220 and frames % 60 == 0:
			print("goatpics: played at frame %d -> %s" % [frames, str(use(main.player_pos, main.yaw, main.pitch))])
		# (its intro is a scroll round the level - the goats there are pickups; A gets into play: owner 2026-12-18. Only
		# once the game select is over: there A is Gridrunner - vr_game.gd presses B until PICK_TILL)
		var since: float = Time.get_ticks_msec() / 1000.0 - goat.pics_at if goat.pics_at >= 0.0 else -1.0
		# In play the screen scrolls up and the goat must jump to stay on it: a long A jumps two floors (owner) - held 0.45 s
		# every 1.25 s from then on; every press 0.6 s (owner: "make the taps 4x longer")
		var now_s := Time.get_ticks_msec() / 1000.0
		if goat_played and since > 16.0 and since < 22.0 and now_s > goat.tap_until + 1.5:
			goat._tap(0)
			goat.tap_until = now_s + 0.6
			print("goatpics: A pressed %.1f s after the first picture" % since)
		elif goat_played and since >= 22.0 and now_s > goat.tap_until + 0.65:
			goat._tap(0)
			goat.tap_until = now_s + 0.6
		# (goatside: the goat run right, left, right ... 1.6 s each way from the first jump on)
		if goat_played and since > 20.0 and main.tries.has("goatside"): goat.test_x = [1.0, 0.0, -1.0, -1.0, 0.0, 1.0][int(since / 0.8) % 6]
		# (pictures saved only with goatsave: two 1920 x 1080 PNGs every half second hold the museum up - its pace
		# tests ran with it on at first and blamed the game)
		if goat_played and since > 22.0 and frames % 60 == 0 and goat.exhibit.picture_image != null and goat.exhibit.pic_w > 0 and not main.tries.has("goatsave"):
			print("goatpics: frame %d  goat at %.2f m  tilt %.2f -> %.2f" % [frames, _seen_y, tilt, tilt_want])
		elif goat_played and since > (14.0 if main.tries.has("goatstart") else 22.0) and frames % (6 if main.tries.has("goatdense") else 30 if main.tries.has("goatstart") else 60) == 0 and goat.exhibit.picture_image != null and goat.exhibit.pic_w > 0:
			goat.exhibit.picture_image.save_png(str(main.userdata).path_join("goat_%05d.png" % frames))
			var dr = goat.mat.get_shader_parameter("drawn")
			if dr is Transform3D: print("goateye: %d %s" % [frames, JSON.stringify([eye.seen, eye.at.x, eye.at.y, eye.at.z, tilt, tilt_want, eye.spy_ms])]); print("goatview: %d %s" % [frames, JSON.stringify([dr.basis.x.x, dr.basis.y.x, dr.basis.z.x, dr.origin.x, dr.basis.x.y, dr.basis.y.y, dr.basis.z.y, dr.origin.y, dr.basis.x.z, dr.basis.y.z, dr.basis.z.z, dr.origin.z, goat.eye_tans.x, goat.eye_tans.y, goat_at.x, goat_at.y, goat_at.z, goat_out.x, goat_out.z])])
			if not main.tries.has("goatdense"): main.get_viewport().get_texture().get_image().save_png(str(main.userdata).path_join("room_%05d.png" % frames))
			print("goatpics: frame %d picture %dx%d  goat at %.2f m  tilt %.2f -> %.2f" % [frames, goat.exhibit.pic_w, goat.exhibit.pic_h, _seen_y, tilt, tilt_want])
	# (tests: --x=warp21,goat,goatsig[,paced] - THE GAME'S SPEED, timed: nothing pressed past the game select, its
	# picture shrunk to 32 x 18 greys every 0.1 s of the clock into the userdata's goatsig.bin - a float of seconds
	# since the first picture, then 576 bytes; how fast its intro moves is read from them)
	if main.tries.has("goatsig") and goat.pics_at >= 0.0 and goat.exhibit.pic_w >= 64:
		var now_t := Time.get_ticks_usec() / 1000000.0
		if now_t >= _sig_next:
			_sig_next = now_t + 0.1
			var img: Image = goat.exhibit.picture_image
			if img != null and img.get_width() == goat.exhibit.pic_w:
				var small := img.duplicate() as Image
				small.resize(32, 18, Image.INTERPOLATE_BILINEAR)
				small.convert(Image.FORMAT_L8)
				if _sig_file == null: _sig_file = FileAccess.open(str(main.userdata).path_join("goatsig.bin"), FileAccess.WRITE)
				_sig_file.store_float(now_t - goat.pics_at)
				_sig_file.store_buffer(small.get_data())
				_sig_file.flush()
	# (tests: --x=goat,goatwalk - from the living room's side door east over the bridge into the Tower at a walk,
	# 4.5 m/s; then stood 20 s: when Goat Up wakes, its first picture, ready to play)
	if main.tries.has("goatwalk") and frames >= 120 and not (main.tries.has("goatpeek") and frames >= 1900):
		var t := (frames - 120) / 120.0
		var from := Vector3(room6.east_x - 2.0, 0, room6.side_z)
		var to := drum - Vector3(DRUM_R - 2.0, 0, 0)
		main.player_pos = from.lerp(to, minf(1.0, t * 4.5 / from.distance_to(to)))
		main.yaw = -PI / 2.0
		if frames % 30 == 0:
			print("goatwalk: %.2f s  x %.1f  bridge %s  drum %s  zone %d  goat on %s  connected %s  pictures %d" % [t, main.player_pos.x, str(room6.on_bridge(main.player_pos)), str(in_drum(main.player_pos)), main.zone, str(goat.on), str(goat.exhibit.connected), goat.exhibit.taken])
	# (tests: --x=goat,goatwalk,goatpeek - after the walk in: back out on the bridge 5 m before the door from frame
	# 1900, looking in; goatpeek2: just inside the door instead)
	if main.tries.has("goatpeek") and frames >= 1900:
		main.player_pos = Vector3(hx0 + (1.2 if main.tries.has("goatpeek2") else -5.0), 0, zd)
		main.yaw = -PI / 2.0
		main.pitch = -0.12
		for t in main.tries:   # (peekx<N> / peekxm<N>: N tenths of a metre past / before the doorway's line, looking lower)
			if String(t).begins_with("peekx"):
				var v := String(t).substr(5)
				main.player_pos.x = hx0 + (-float(v.substr(1)) if v.begins_with("m") else float(v)) / 10.0
				main.pitch = -0.3
	if main.tries.has("rampslide") and frames == 200:   # (tests: up and down it by the visitor's own steps, steered up to 50 degrees wrong: into the rails)
		for wrong in [-50.0, -25.0, 0.0, 25.0, 50.0]:
			for up in [true, false]:
				var at := _ramp_at(0.5 if up else path_len - 0.6)
				var n := 0
				while n < 4000 and (_by_ramp(at)[0] < path_len - 0.8 if up else at.y > 0.02) and on_ramp(at):
					var s: float = _by_ramp(at)[0]
					var way := (_ramp_at(clampf(s + (0.3 if up else -0.3), 0.0, path_len)) - _ramp_at(s)) * Vector3(1, 0, 1)
					var from := at
					at = keep_on_ramp(at + way.normalized().rotated(Vector3.UP, deg_to_rad(wrong)) * 0.075)
					if not allowed(at): at = from
					at.y = floor_y(at)
					n += 1
				print("rampslide: %s %.0f wrong: %d steps, at %.1f m of %.1f, y %.2f" % ["up" if up else "down", wrong, n, _by_ramp(at)[0], path_len, at.y])
		# the floor: what can be walked to from the way in (25 cm squares)
		var seen := {Vector2i(-32, 0): true}
		var open := [Vector2i(-32, 0)]
		while not open.is_empty():
			var o: Vector2i = open.pop_back()
			for w in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var t: Vector2i = o + w
				if not seen.has(t) and absi(t.x) < 36 and absi(t.y) < 36 and allowed(drum + Vector3(t.x, 0, t.y) * 0.25):
					seen[t] = true
					open.append(t)
		for z in range(-35, 36, 2):
			var row := ""
			for x in range(-35, 36): row += "." if seen.has(Vector2i(x, z)) else "o" if allowed(drum + Vector3(x, 0, z) * 0.25) else "#"
			print(row)
	if main.tries.has("goatbay") and frames == 200:   # (tests: on the ramp before Goat Up, facing it)
		main.player_pos = _ramp_at(bay_s)
		main.yaw = main._yaw_to(main.player_pos, goat_at)
		main.pitch = GOAT_PITCH
	if main.tries.has("goatlook") and frames == 200:   # (tests: on the landing, looking at Goat Up's tower)
		main.player_pos = landing()
		main.yaw = main._yaw_to(main.player_pos, goat_at)
		main.pitch = -0.05


func close() -> void:
	goat.close()


func state_text() -> String:
	return "room 7: lit %.2f   " % lit_k + goat.state_text()
