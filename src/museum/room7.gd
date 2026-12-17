# GRIDRUNNER REVOLUTION (owner 2026-12-16; a block-out): the same era as Space Giraffe, so out of its room - by a
# door in its left wall (+x, as one comes in facing the TV), dark at first so it isn't noticed before Space Giraffe.
# Heading for the sofa, or straight for that door, lights the way on: a long hallway, 1.5 x the long room's width
# (room5.gd ROOM_P), its right wall not flat but a quarter-pipe curving from the floor over to the top of the left
# wall - a video wall showing Neon Rev's scene 25 (sedate: filmed forwards then backwards, so it loops without a
# seam). Halfway along on the left wall a big screen plays Gridrunner Revolution. At its end a large white drum, high
# spotlights round its sides pointing down at a white plinth: on it the iPad (ipad.gd, the museum's spike 4), to
# pick up and play.
#
# Why a film for Neon: Neon Rev runs INSIDE the player's own Gridrunner Revolution (one game, one process, our
# d3d9.dll) - it can't be on the curve while Revolution itself runs on the screen. So the curve is a film
# (Museum\loops\neonrev_25.ogv, taken from the owner's own copy: never shipped) and the screen is free for the game.
# Until the film is made: the curve shows a stand-in pattern.
# Gridrunner Revolution itself: the Steam game (app 27810) and the Gridrunner Collection's helper in its museum mode
# (src/gridrunner/grrev/d3d9_proxy.cpp, GRREV_MUSEUM): started by Steam once the visitor is in this part (Space Giraffe
# has stopped by then: one Steam game at a time), the link's port left beside it (exhibit.gd steam_app / port_file).
# A facing its screen: played, the view before it. A scripted run (--quit-after) starts it only with --x=grr.
#
# Its own part of the museum (main.gd Zone REV); everything on room6.gd's ROOM_LAYER, so from the catwalk it is seen
# only through Space Giraffe's doorway (and then its side door). Tests: --x=warp17 / warp18, revwalk, ipadup.
extends Node3D

const Ipad := preload("res://ipad.gd")
const Exhibit := preload("res://exhibit.gd")
const GRR_APP := "27810"
const SCREEN_FILL := 0.92             # played: the screen this much of the view

const LAYER := 16                     # render layer 5 (the lights reach it too)
const ROOM_LAYER := 512               # room6.gd's: hidden from the catwalk, but through the door
const REV := 8                        # main.gd's Zone value
const NEON := 7
const WALL := 0.2
const DOOR := Vector2(1.4, 2.2)       # (room6.gd's side door)
const HALL_W := 12.0                  # 1.5 x the long room's 8 m
const HALL_H := 7.5                   # the left wall's height, where the curve meets it
const DOOR_U := 5.0                   # the doors' line: this far from the left wall
const FILM_ASPECT := 16.0 / 9.0       # the hall's length = the curve's length x this: the film unstretched
const ARC_N := 48
const SCREEN := Vector2(7.2, 4.05)    # Gridrunner Revolution's screen (16:9)
const SCREEN_Y := 3.6
const OPEN := Vector2(2.6, 3.6)       # the way into the drum
const DRUM_R := 6.5
const DRUM_H := 11.0
const SPOTS := 8
const PLINTH := Vector2(0.42, 1.0)    # radius, height
const LIGHT_UP := 2.0                 # seconds: the hall coming on
const HOLD := Vector3(0, -0.015, -0.34)   # the iPad before the eyes (ipad_stand.gd's)

const PIPE_SHADER := """shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D film : source_color, filter_linear;
uniform float has_film = 0.0;
uniform float lit = 0.0;
void fragment() {
	vec3 c;
	if (has_film > 0.5) c = texture(film, UV).rgb;
	else {   // (a stand-in till the film is made: slow soft bands, so the shape reads)
		vec2 p = UV * vec2(6.0, 3.4);
		float w = sin(p.x * 1.3 + TIME * 0.25) + sin(p.y * 2.1 - TIME * 0.18 + sin(p.x * 0.7));
		c = mix(vec3(0.04, 0.02, 0.10), vec3(0.32, 0.12, 0.55), 0.5 + 0.25 * w);
	}
	ALBEDO = c * lit;
}
"""

var main: Node
var room6: Node
var root := ""
var hx0 := 0.0                        # the hallway: its west end (the Space Giraffe room's east wall's outside),
var hx1 := 0.0                        # its east end
var zn := 0.0                         # its left (north) wall
var zd := 0.0                         # the doors' line (z)
var arc := 0.0                        # the curve's length
var drum := Vector3.ZERO              # the drum's middle (floor)
var lit := false                      # the way on lit (the visitor heads for it)
var lit_k := 0.0
var pipe_mat: ShaderMaterial
var neon_film: VideoStreamPlayer
# The curve's light into the hall (owner 2026-12-16): a row of lamps along it, each the colour of its stretch of the
# film as it plays - from Museum\loops\neonrev_25.light.json (tools/museum/film_light.py: each frame's average in
# bands along the hall, made with the film), so nothing is read back from the video.
const GLOW_ENERGY := 9.0
const GLOW_RANGE := 13.0
const GLOW_OUT := 1.6                 # the lamps this far in from the curve
var glow: Array[OmniLight3D] = []
var glow_track := {}                  # (the JSON: fps, bands, order, frames)
var glow_col: Array[Color] = []
var screen_mat: StandardMaterial3D
var grrev_film: VideoStreamPlayer
var grr: Exhibit                      # Gridrunner Revolution, live
var grr_ok := false
var grr_missing := ""
var grr_allowed := true
var grr_label: Label3D
var played := false
var grr_tried := false
var cad_taken := -1                   # (tests: grrcadence)
var cad_at := 0
var cad_hist := {}
var grr_played_at := -1               # (tests: the frame it was played - grrgo's A presses count from it)
var spots: Array[SpotLight3D] = []
var lamps: Array[Light3D] = []        # [light, its full energy] pairs below
var lamp_energy: Array[float] = []
var ipad
var hold := Node3D.new()
var rest := Transform3D.IDENTITY
var held := false
var let_go := false
# CARRIED (owner 2026-12-17): once picked up, the iPad is the visitor's (main.gd's inventory, inventory.gd): Y puts it
# away - it disappears, a small iPad in the screen's corner - and Y brings it back into the hands wherever one is.
# Put down (L3 / E) at its plinth it goes back there (no longer carried); anywhere else, away. Carried, it hangs off
# main (this room is hidden away from it), drawn on layer 1 as well (the catwalk's view leaves ROOM_LAYER out).
var stowed := false
# R3 / Tab in the hands: how it is held (owner 2026-12-17) - as it was, a little closer and higher, the whole iPad the
# view's height; turned for a landscape game a little tighter.
const VIEWS := ["Held", "Closer", "Filling the view"]
var view := 0
const IPAD_KEEP := 60.0               # put down, the iPad's game stays on this long
var ipad_idle := 0.0
var stand_at := Vector3.ZERO
var stand_yaw := 0.0
var prompt := ""
var frames := 0
var was_b := false


func setup(main_: Node, room6_: Node, ud: String, port: int) -> void:
	main = main_
	room6 = room6_
	root = ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
	grr = Exhibit.new("gridrunner_revolution", port, ud.path_join("room7_grr"))
	grr.asleep = true
	grr.steady_ticks = 2                 # (shown two ticks after its own: exhibit.gd STEADY)
	grr_allowed = main.quit_after < 0 or main.tries.has("grr")
	var dir := _steam_dir("GridRunner Revolution", "GridRunnerRev_PC.exe")
	var helper := root.path_join("build/grrev/d3d9.dll")
	if dir == "": grr_missing = "Gridrunner Revolution isn't installed (Steam)"
	elif not FileAccess.file_exists(helper): grr_missing = "build its helper (tools\\gridrunner\\build_grrev_helper.bat)"
	else:
		grr_ok = true
		grr.steam_app = GRR_APP
		grr.port_file = dir.path_join("grrev_museum.txt")
		# (our newest helper beside the game - as the launcher puts it there; not while the game runs: it's in use)
		if grr_allowed and FileAccess.get_md5(helper) != FileAccess.get_md5(dir.path_join("d3d9.dll")):
			if DirAccess.copy_absolute(helper, dir.path_join("d3d9.dll")) != OK: push_warning("couldn't put the Revolution helper in " + dir)
	hx0 = room6.cx + room6.ROOM.x / 2.0 + WALL
	zd = room6.side_z
	zn = zd - DOOR_U
	arc = _arc_length()
	hx1 = hx0 + arc * FILM_ASPECT
	drum = Vector3(hx1 + DRUM_R, 0, zd)
	_build_hall()
	_build_drum()
	add_child(hold)
	ipad = Ipad.new()
	hold.add_child(ipad)
	ipad.setup(root, ud)
	ipad.sel = 1                      # (Gridrunner picked first: Revolution's successor on the iPad)
	ipad._place_ring()
	_set_layers(ipad)
	rest = Transform3D(Basis(Vector3.UP, -PI / 2.0) * Basis(Vector3.RIGHT, -PI / 2.0),
			drum + Vector3(0, PLINTH.y + Ipad.THICK * 0.5, 0))
	hold.transform = rest
	visible = false


# A Steam game's folder ("" if it isn't there): the default library, then those libraryfolders.vdf names.
func _steam_dir(folder: String, exe: String) -> String:
	var steam := "C:/Program Files (x86)/Steam"
	var roots := [steam]
	var vdf := FileAccess.get_file_as_string(steam.path_join("steamapps/libraryfolders.vdf"))
	for line in vdf.split("\n"):
		var l := line.strip_edges()
		if l.begins_with("\"path\""):
			var parts := l.split("\"")
			if parts.size() >= 4: roots.append(parts[3].replace("\\\\", "/"))
	for r in roots:
		var d: String = (r as String).path_join("steamapps/common").path_join(folder)
		if FileAccess.file_exists(d.path_join(exe)): return d
	return ""


# The curve's length (a quarter ellipse: HALL_W across, HALL_H up).
func _arc_length() -> float:
	var s := 0.0
	var prev := _curve(0.0)
	for i in range(1, 257):
		var p := _curve(float(i) / 256.0)
		s += prev.distance_to(p)
		prev = p
	return s


# A point on the curve (k 0: the floor, on the right; 1: the left wall's top) as (z, y).
func _curve(k: float) -> Vector2:
	var a := k * PI / 2.0
	return Vector2(zn + HALL_W * cos(a), HALL_H * sin(a))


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
	if n is VisualInstance3D and not n is Light3D: (n as VisualInstance3D).layers = ROOM_LAYER
	if n is Light3D: (n as Light3D).light_cull_mask = LAYER | ROOM_LAYER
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


func _lamp(l: Light3D, energy: float) -> void:
	l.light_energy = 0.0
	_add(l)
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


func _build_hall() -> void:
	var wall := _mat(Color(0.07, 0.07, 0.08))
	# the floor: the hall's concrete again (owner 2026-12-16: "back in museum space") - floor.gdshader without its
	# picture, as room2.gd's; the curve shows in it by SSR
	var floor_mat := ShaderMaterial.new()
	floor_mat.shader = load("res://floor.gdshader") as Shader
	floor_mat.set_shader_parameter("reflect_gain", 0.0)
	floor_mat.set_shader_parameter("rough_gain", 0.6)
	_slab(Vector3(hx0, -0.2, zn), Vector3(hx1, 0, zn + HALL_W), floor_mat)
	_slab(Vector3(hx0, 0, zn - WALL), Vector3(hx1, HALL_H, zn), wall)   # the left wall
	_end_wall(hx0, 1.0, DOOR, wall)
	_end_wall(hx1, -1.0, OPEN, wall)
	# the curve: u along the hall (the film's left at the east end: it reads facing it), v down from the top
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lens := [0.0]
	for i in range(1, ARC_N + 1):
		lens.append(lens[i - 1] + _curve(float(i - 1) / ARC_N).distance_to(_curve(float(i) / ARC_N)))
	var total: float = lens[ARC_N]
	for i in ARC_N:
		var a := _curve(float(i) / ARC_N)
		var b := _curve(float(i + 1) / ARC_N)
		var va: float = 1.0 - lens[i] / total
		var vb: float = 1.0 - lens[i + 1] / total
		var na := _normal(float(i) / ARC_N)
		var nb := _normal(float(i + 1) / ARC_N)
		var quad := [[Vector3(hx0, a.y, a.x), Vector2(1, va), na], [Vector3(hx1, a.y, a.x), Vector2(0, va), na],
				[Vector3(hx1, b.y, b.x), Vector2(0, vb), nb], [Vector3(hx0, b.y, b.x), Vector2(1, vb), nb]]
		for n in [0, 1, 2, 0, 2, 3]:
			st.set_normal(quad[n][2])
			st.set_uv(quad[n][1])
			st.add_vertex(quad[n][0])
	var pipe := MeshInstance3D.new()
	pipe.mesh = st.commit()
	pipe_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = PIPE_SHADER
	pipe_mat.shader = sh
	pipe.material_override = pipe_mat
	_add(pipe)
	var film := root.path_join("Museum/loops/neonrev_25.ogv")
	neon_film = _film(film)
	_build_glow(film.get_basename() + ".light.json")
	pipe_mat.set_shader_parameter("has_film", 1.0 if neon_film != null else 0.0)
	# Gridrunner Revolution's screen, halfway along the left wall
	var mid := (hx0 + hx1) / 2.0
	_slab(Vector3(mid - SCREEN.x / 2.0 - 0.06, SCREEN_Y - SCREEN.y / 2.0 - 0.06, zn), Vector3(mid + SCREEN.x / 2.0 + 0.06, SCREEN_Y + SCREEN.y / 2.0 + 0.06, zn + 0.08), _mat(Color(0.02, 0.02, 0.025), 0.3))
	var glass := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = SCREEN
	glass.mesh = q
	glass.position = Vector3(mid, SCREEN_Y, zn + 0.085)
	screen_mat = StandardMaterial3D.new()
	screen_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	screen_mat.albedo_color = Color(0, 0, 0)
	glass.material_override = screen_mat
	_add(glass)
	grrev_film = null
	grr_label = _label("GRIDRUNNER REVOLUTION\n\n" + ("not here yet:\n" + grr_missing if not grr_ok else "starting (Steam)..."), Vector3(mid, SCREEN_Y, zn + 0.1), 0.0, 40)
	_label("GRIDRUNNER REVOLUTION  (PC, 2009)", Vector3(mid, SCREEN_Y - SCREEN.y / 2.0 - 0.35, zn + 0.1), 0.0, 48)
	# a dim light by each door (the curve lights nothing: it is a picture)
	_lamp(_omni(Vector3(hx0 + 1.5, 2.5, zd), Color(0.6, 0.5, 1.0), 6.0), 0.25)
	_lamp(_omni(Vector3(mid, 2.5, zd), Color(0.6, 0.5, 1.0), 9.0), 0.25)


func _omni(at: Vector3, colour: Color, reach: float) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.position = at
	o.light_color = colour
	o.omni_range = reach
	o.omni_attenuation = 1.3
	return o


# The curve's normal at k, facing in.
func _normal(k: float) -> Vector3:
	var a := k * PI / 2.0
	return -Vector3(0, sin(a) / HALL_H, cos(a) / HALL_W).normalized()


# An end wall: the hall's cross-section (the curve's shape), a doorway cut from its foot on the doors' line.
func _end_wall(x: float, facing: float, door: Vector2, mat: Material) -> void:
	var pts := PackedVector2Array([Vector2(zn, 0), Vector2(zd - door.x / 2.0, 0), Vector2(zd - door.x / 2.0, door.y),
			Vector2(zd + door.x / 2.0, door.y), Vector2(zd + door.x / 2.0, 0)])
	for i in ARC_N:
		pts.append(_curve(float(i) / ARC_N))
	pts.append(Vector2(zn, HALL_H))
	var idx := Geometry2D.triangulate_polygon(pts)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in idx:
		st.set_normal(Vector3(facing, 0, 0))
		st.add_vertex(Vector3(x, pts[i].y, pts[i].x))
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var dm: StandardMaterial3D = (mat as StandardMaterial3D).duplicate()
	dm.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = dm
	_add(m)


# A film: looped, silent, its player out of sight (null if the file isn't there yet).
func _film(file: String) -> VideoStreamPlayer:
	if not FileAccess.file_exists(file): return null
	var v := VideoStreamPlayer.new()
	var vs := VideoStreamTheora.new()
	vs.file = file
	v.stream = vs
	v.loop = true
	v.volume_db = -80.0
	v.visible = false
	add_child(v)
	return v


# The curve's lamps: one per band of the light track, halfway up the curve, GLOW_OUT in from it.
func _build_glow(track: String) -> void:
	if neon_film == null or not FileAccess.file_exists(track): return
	var j = JSON.parse_string(FileAccess.get_file_as_string(track))
	if typeof(j) != TYPE_DICTIONARY or not j.has("frames"): return
	glow_track = j
	var bands: int = int(j["bands"])
	var at := _curve(0.5)
	var n := _normal(0.5)
	for b in bands:
		var l := OmniLight3D.new()
		var x := hx1 - (b + 0.5) / bands * (hx1 - hx0)   # (u = 1 at the west end: band 0, the film's left, is east)
		l.position = Vector3(x, at.y, at.x) + n * GLOW_OUT
		l.omni_range = GLOW_RANGE
		l.omni_attenuation = 1.0
		l.light_energy = 0.0
		l.light_specular = 0.0   # (no glints of their own: the curve itself is the light - owner 2026-12-16)
		l.shadow_enabled = false
		_add(l)
		glow.append(l)
		glow_col.append(Color(0, 0, 0))


# The lamps follow the film: its frame now (the player's time, in the track's order), eased a little.
func _glow_step(delta: float, e: float) -> void:
	if glow.is_empty(): return
	var on := e > 0.0 and neon_film.is_playing() and not neon_film.paused
	var cols := []
	if on:
		var order: Array = glow_track["order"]
		var f: int = int(order[int(neon_film.stream_position * float(glow_track["fps"])) % order.size()])
		var px: Array = glow_track["frames"][f]
		for b in glow.size(): cols.append(Color8(int(px[b * 3]), int(px[b * 3 + 1]), int(px[b * 3 + 2])))
	var k := 1.0 - exp(-8.0 * delta)
	for b in glow.size():
		glow_col[b] = glow_col[b].lerp(cols[b] if on else Color(0, 0, 0), k)
		var c := glow_col[b]
		var m := maxf(c.r, maxf(c.g, c.b))
		glow[b].visible = m * e > 0.002
		if m > 0.0: glow[b].light_color = Color(c.r / m, c.g / m, c.b / m)
		glow[b].light_energy = GLOW_ENERGY * m * e


# The drum: white, tall; its way in on the doors' line; spotlights high round its sides on the plinth in its middle.
func _build_drum() -> void:
	var white := _mat(Color(0.92, 0.92, 0.93), 0.8)
	var floor_white := _mat(Color(0.7, 0.7, 0.72), 0.5)
	var n := 64
	var gap := asin((OPEN.x / 2.0 + 0.05) / DRUM_R)   # (the way in: the segments within this of -x start above it)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var a0 := TAU * float(i) / n
		var a1 := TAU * float(i + 1) / n
		var mid := (a0 + a1) / 2.0
		var y0 := OPEN.y if absf(angle_difference(mid, PI)) < gap else 0.0
		var p0 := drum + Vector3(cos(a0), 0, sin(a0)) * DRUM_R
		var p1 := drum + Vector3(cos(a1), 0, sin(a1)) * DRUM_R
		var nm := -Vector3(cos(mid), 0, sin(mid))
		for v in [[p0, y0], [p1, y0], [p1, DRUM_H], [p0, y0], [p1, DRUM_H], [p0, DRUM_H]]:
			st.set_normal(nm)
			st.add_vertex(Vector3(v[0].x, v[1], v[0].z))
	var walls := MeshInstance3D.new()
	walls.mesh = st.commit()
	var wm: StandardMaterial3D = white.duplicate()
	wm.cull_mode = BaseMaterial3D.CULL_DISABLED
	walls.material_override = wm
	_add(walls)
	for k in 2:   # the floor, the ceiling
		var disc := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = DRUM_R + 0.05
		c.bottom_radius = DRUM_R + 0.05
		c.height = 0.2
		c.radial_segments = n
		disc.mesh = c
		disc.material_override = floor_white if k == 0 else _mat(Color(0.5, 0.5, 0.52))
		disc.position = drum + Vector3(0, -0.1 if k == 0 else DRUM_H + 0.1, 0)
		_add(disc)
	# the way in's sides (the end wall to the drum's)
	var x1 := drum.x - sqrt(DRUM_R * DRUM_R - OPEN.x * OPEN.x / 4.0) + 0.05
	for s in [-1.0, 1.0]:
		var z: float = zd + s * OPEN.x / 2.0
		_slab(Vector3(hx1 - 0.01, 0, z - 0.02 + s * 0.02), Vector3(x1, OPEN.y, z + 0.02 + s * 0.02), white)
	_slab(Vector3(hx1 - 0.01, OPEN.y, zd - OPEN.x / 2.0), Vector3(drum.x - DRUM_R + 0.3, OPEN.y + 0.04, zd + OPEN.x / 2.0), white)
	# the plinth
	var pl := MeshInstance3D.new()
	var pc := CylinderMesh.new()
	pc.top_radius = PLINTH.x
	pc.bottom_radius = PLINTH.x
	pc.height = PLINTH.y
	pc.radial_segments = 48
	pl.mesh = pc
	pl.material_override = _mat(Color(0.95, 0.95, 0.96), 0.5)
	pl.position = drum + Vector3(0, PLINTH.y / 2.0, 0)
	_add(pl)
	# the spotlights: high round the sides (none over the way in), each on the plinth's top
	var aim := drum + Vector3(0, PLINTH.y, 0)
	var housing := _mat(Color(0.05, 0.05, 0.06), 0.4, 0.6)
	for i in SPOTS:
		var a := TAU * (float(i) + 0.5) / SPOTS
		var at := drum + Vector3(cos(a) * (DRUM_R - 0.5), DRUM_H - 1.0, sin(a) * (DRUM_R - 0.5))
		var l := SpotLight3D.new()
		l.light_color = Color(1.0, 0.97, 0.92)
		l.spot_range = 16.0
		l.spot_angle = 5.0
		l.spot_angle_attenuation = 0.6
		l.spot_attenuation = 1.0
		l.light_volumetric_fog_energy = 1.5
		l.position = at
		_lamp(l, 2.0)
		l.look_at_from_position(at, aim)
		spots.append(l)
		var can := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.12
		cm.bottom_radius = 0.16
		cm.height = 0.35
		can.mesh = cm
		can.material_override = housing
		_add(can)
		can.look_at_from_position(at, aim)
		can.rotate_object_local(Vector3.RIGHT, -PI / 2.0)   # (the can's axis along the beam)
	# a soft fill: the white walls read
	_lamp(_omni(drum + Vector3(0, 6.0, 0), Color(0.9, 0.92, 1.0), DRUM_R * 1.6), 0.3)


# ------------------------------------------------------------------------------------------------- the visitor

func in_hall(p: Vector3) -> bool:
	return p.x > hx0 - WALL / 2.0 and p.x < hx1 and p.z > zn and p.z < zn + HALL_W


func in_drum(p: Vector3) -> bool:
	return Vector2(p.x - drum.x, p.z - drum.z).length() < DRUM_R


func zone_at(p: Vector3) -> int:
	if p.y > 1.2: return -1
	if p.x > hx0 - WALL / 2.0 and p.x < hx1 + 0.4 and p.z > zn - 0.3 and p.z < zn + HALL_W + 0.3: return REV
	if Vector2(p.x - drum.x, p.z - drum.z).length() < DRUM_R + 0.3: return REV
	return -1


func allowed(p: Vector3) -> bool:
	if p.y > 1.2: return false
	var dz := absf(p.z - zd)
	if p.x > hx0 - WALL - 0.45 and p.x < hx0 + 0.45 and dz < DOOR.x / 2.0 - 0.3: return true      # the side door
	var head := HALL_W * sqrt(1.0 - pow(2.0 / HALL_H, 2.0))                                     # (2 m under the curve)
	if p.x > hx0 + 0.3 and p.x < hx1 - 0.3 and p.z > zn + 0.4 and p.z < zn + head: return true   # the hallway
	if p.x >= hx1 - 0.45 and p.x < drum.x - DRUM_R + 0.6 and dz < OPEN.x / 2.0 - 0.3: return true # the way in
	var r := Vector2(p.x - drum.x, p.z - drum.z).length()
	return r < DRUM_R - 0.4 and r > PLINTH.x + 0.35                                             # the drum


func light_part(_l: Node3D) -> int:
	return REV


func busy() -> bool:
	return held or played


func pose() -> Array:
	if played:   # (before Revolution's screen, filling SCREEN_FILL of the view)
		var cam: Camera3D = main.camera
		var t := tan(deg_to_rad(cam.fov) / 2.0)
		var vs: Vector2 = main.get_viewport().get_visible_rect().size
		var aspect := vs.x / maxf(1.0, vs.y)
		var d := maxf(SCREEN.y / (2.0 * SCREEN_FILL * t), SCREEN.x / (2.0 * SCREEN_FILL * t * aspect))
		return [Vector3((hx0 + hx1) / 2.0, SCREEN_Y, zn + 0.085 + d), 0.0, 0.0]
	return [stand_at + Vector3(0, main.EYE, 0), stand_yaw, -0.12]


# Facing Revolution's screen, in the hall, within reach of it (along the hall).
func _at_screen(p: Vector3, yaw: float) -> bool:
	if not in_hall(p) or absf(p.x - (hx0 + hx1) / 2.0) > SCREEN.x / 2.0 + 3.0: return false
	var to := Vector2(0, -1)   # (the screen faces +z: the visitor looks -z)
	return absf(Vector2(-sin(yaw), -cos(yaw)).angle_to(to)) < deg_to_rad(50.0)


# A at the plinth, facing it: the iPad picked up; A facing Revolution's screen: played.
func use(p: Vector3, yaw: float, _pitch: float) -> bool:
	if not visible or held or played or stowed: return false
	if _at_screen(p, yaw) and grr_ok and not grr.asleep and grr.pic_w > 0:
		_play(true)
		return true
	if not _can_pick_up(p, yaw): return false
	held = true
	let_go = true
	stand_at = p
	stand_yaw = yaw
	main.inventory.carry(self)
	main._begin_move(0.6)
	return true


func _can_pick_up(p: Vector3, yaw: float) -> bool:
	if stowed or held: return false
	var to := Vector2(drum.x - p.x, drum.z - p.z)
	if to.length() > 1.9: return false
	var facing := Vector2(-sin(yaw), -cos(yaw))
	return absf(facing.angle_to(to)) < deg_to_rad(40.0)


# Back on the plinth (a game goes on, as a pad put down in the hall); or Revolution left, back where one stood.
func put_down() -> void:
	if played:
		_play(false)
		return
	if main.zone == REV and Vector2(stand_at.x - drum.x, stand_at.z - drum.z).length() < 2.2:
		held = false                        # (back on its plinth: no longer carried)
		main.inventory.drop(self)
		main._begin_move(0.6)
	else:
		main.inventory.put_away(self)       # (anywhere else: away)


# The inventory's (inventory.gd): into the hands where the visitor stands - coming up from below the view.
func inv_take_out() -> bool:
	if played: return false
	held = true
	stowed = false
	let_go = true
	stand_at = main.player_pos
	stand_yaw = main.yaw
	_carry(true)
	hold.global_transform = Transform3D(Basis(Vector3.UP, stand_yaw) * Basis(Vector3.RIGHT, -1.2),
			stand_at + Vector3(0, main.EYE - 0.55, 0) + Basis(Vector3.UP, stand_yaw) * Vector3(0, 0, -0.3))
	hold.visible = true
	main._begin_move(0.6)
	return true


# Out of the hands, into the inventory: it disappears (a game on it goes on, unheard, as one put down: IPAD_KEEP).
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
	var lk := smoothstep(0.0, 1.0, ipad.turn)
	match view:
		1:
			return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-4)), Vector3(0, 0.01, lerpf(-0.27, -0.235, lk)))
		2:   # (the whole iPad the view's height: its long side, or turned its short one - nearer still)
			var t := tan(deg_to_rad((main.camera as Camera3D).fov) / 2.0)
			var h := lerpf(Ipad.BODY.y, Ipad.BODY.x, lk)
			return Transform3D(Basis.IDENTITY, Vector3(0, 0, -(h / 2.0) / t - Ipad.THICK))
	return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-8)), HOLD * Vector3(1, 1, lerpf(1.0, 0.86, lk)))


# Carried: hung off main and drawn on layer 1 too (see `stowed`); else back in this room, its own layer.
func _carry(on: bool) -> void:
	if on and hold.get_parent() == self:
		hold.reparent(main, true)
		_carry_layers(hold, ROOM_LAYER | 1)
	elif not on and hold.get_parent() != self:
		hold.reparent(self, true)
		_carry_layers(hold, ROOM_LAYER)


func _carry_layers(n: Node, mask: int) -> void:
	if n is VisualInstance3D and not n is Light3D: (n as VisualInstance3D).layers = mask
	for c in n.get_children(): _carry_layers(c, mask)


func _play(on: bool) -> void:
	if on == played: return
	played = on
	if on:
		stand_at = main.player_pos
		stand_yaw = main.yaw
	else:
		main.player_pos = stand_at
		main.yaw = stand_yaw
		main.pitch = 0.0
	main._begin_move(1.0)


# ------------------------------------------------------------------------------------------------- every frame

func update(delta: float, p: Vector3, pad: Array, zone: int, fade: float) -> void:
	frames += 1
	_tests()
	var here := zone == REV
	visible = here or zone == NEON
	# lit once the visitor heads this way: the sofa (or nearer the TV), or the side door; dark again from the catwalk
	if here: lit = true
	elif zone == NEON and room6._in_room(p):
		if p.z > room6._spot_z(1) - 1.0 or (p.x > room6.cx + 0.9 and absf(p.z - zd) < 2.5): lit = true
	elif zone != NEON or p.z < room6.c1: lit = false
	lit_k = move_toward(lit_k, 1.0 if lit else 0.0, delta / LIGHT_UP)
	var e := smoothstep(0.0, 1.0, lit_k)
	pipe_mat.set_shader_parameter("lit", e)
	for i in lamps.size(): lamps[i].light_energy = lamp_energy[i] * e
	_films(e > 0.0 and visible)
	_glow_step(delta, e)
	_grr(delta, here and not in_drum(p), pad, fade, e)   # (owner 2026-12-16: on over the threshold, off in the drum)
	# the iPad: before the eyes when held, away (unseen) when stowed, else on its plinth
	_carry(held or stowed)
	# put down, its game stays on for IPAD_KEEP s, or until another game is played (owner 2026-12-16); then the home
	# screen (the picture), waiting for a pick
	if held or not ipad.playing(): ipad_idle = 0.0
	else: ipad_idle += delta
	if ipad.playing() and not held and (ipad_idle > IPAD_KEEP or _playing_elsewhere()): ipad.home()
	var target := rest
	if held: target = (main.camera as Camera3D).global_transform * _hold_at()
	elif stowed: target = hold.global_transform
	var k := 1.0 - exp(-10.0 * delta)
	var t := hold.global_transform.interpolate_with(target, k)
	hold.global_transform = Transform3D(t.basis.orthonormalized(), t.origin)
	var buttons: int = pad[0]
	if buttons == 0: let_go = false
	var its := held and not let_go and not played
	# B on the home screen: put it down (in a game B is the game's)
	var b: bool = its and not ipad.playing() and (buttons & 2) != 0
	if b and not was_b: put_down()
	was_b = b
	ipad.volume = 1.0 if held else 0.0 if stowed else fade
	if visible or held or stowed: ipad.step(delta, buttons if its else 0, pad[1] if its else [0, 0, 0, 0, 0, 0], held)
	_prompt(p)


# Another game played in the museum (a screen, a pad, a seat) - Revolution here included.
func _playing_elsewhere() -> bool:
	if played: return true
	if main.play != main.Play.NONE: return true
	for r in [main.room2, main.room3, main.room4, main.room5, main.room6]:
		if r != null and r.busy(): return true
	return false


# Gridrunner Revolution: on in the hall (off at once in the drum, or back in Space Giraffe's room), its pictures on the screen; played, the pad its.
func _grr(_delta: float, here: bool, pad: Array, fade: float, e: float) -> void:
	var on := grr_ok and grr_allowed and here
	if on and grr.asleep: grr.wake()
	elif not on and not grr.asleep:
		grr.sleep()
		if played: _play(false)
	if grr.asleep:
		screen_mat.albedo_color = Color(0, 0, 0)
		return
	grr.poll()
	grr.volume = int(255.0 * fade) if played else 0
	var still := [0, 0, 0, 0, 0, 0]
	var buttons: int = pad[0] if played else 0
	if played and (main.tries.has("grrgo") or _grr_level() > 0):   # (tests: into gameplay, past the long load; each press
		# 2 s apart, held 0.2 s. grrgo: A eight times (level 1). grrlevelN: A five times to the level select (logo,
		# Play Game, Press to begin ...), right N - 1 times along the sheep, A - the owner's level 5 is the last green
		# sheep.)
		if grr_played_at < 0: grr_played_at = frames
		var t := frames - grr_played_at - 600
		var hz := maxf(60.0, DisplayServer.screen_get_refresh_rate())
		var step := int(2.0 * hz)
		var lv := _grr_level()
		var presses: Array[int] = []
		if lv > 0:
			for k in 5: presses.append(1)            # (A)
			for k in lv - 1: presses.append(1 << 14)   # (d-pad right)
			presses.append(1)
		else:
			for k in 8: presses.append(1)
		var n := t / step if t >= 0 else -1
		if n >= 0 and n < presses.size() and t % step < int(0.2 * hz):
			buttons |= presses[n]
			if t % step == 0: print("grrgo: %s at frame %d" % ["A" if presses[n] == 1 else "right", frames])
	grr.send_tick(buttons, pad[1] if played else still, played, maxf(60.0, DisplayServer.screen_get_refresh_rate()))
	if grr.lost:
		grr.lost = false
		if played: _play(false)
	grr.receive(0)
	if grr.pic_w > 0:
		screen_mat.albedo_texture = grr.picture
		screen_mat.albedo_color = Color(e, e, e)
		grr_label.visible = false


# The films play only while the way on is lit and in view (Theora is decoded on the CPU).
func _films(on: bool) -> void:
	for f in [neon_film, grrev_film]:
		if f == null: continue
		if on and not f.is_playing(): f.play()
		f.paused = not on
	if neon_film != null and neon_film.is_playing():
		pipe_mat.set_shader_parameter("film", neon_film.get_video_texture())


func _prompt(p: Vector3) -> void:
	prompt = ""
	if played:
		prompt = "Gridrunner Revolution      Click the left stick (E): step back"
		return
	if visible and grr_ok and _at_screen(p, main.yaw):
		if not grr_allowed: prompt = "Gridrunner Revolution: not started in a scripted run (--x=grr starts it)"
		elif grr.pic_w <= 0: prompt = "Gridrunner Revolution: starting (Steam)..."
		else: prompt = "Gridrunner Revolution      A (E, or a click): play it"
		return
	if held:
		var down := "put it down" if main.zone == REV and Vector2(stand_at.x - drum.x, stand_at.z - drum.z).length() < 2.2 else "put it away"
		if ipad.playing(): prompt = "The iPad: %s      X: Home      Y (I): put it away      Click the right stick (Tab): %s      Click the left stick (E): %s" % [ipad.title(), VIEWS[(view + 1) % VIEWS.size()].to_lower(), down]
		else: prompt = "The iPad      Stick / d-pad: pick a game      A: start      Y (I): put it away      Click the right stick (Tab): %s      B or click the left stick (E): %s" % [VIEWS[(view + 1) % VIEWS.size()].to_lower(), down]
	elif visible and _can_pick_up(p, main.yaw):
		prompt = "The iPad      A (E, or a click): pick it up" + ("  (%s is on)" % ipad.title() if ipad.playing() else "")


# (main.gd's fog: the drum's beams) 0..1 by how far into the drum the visitor is.
func fog_want(p: Vector3) -> float:
	if not visible or lit_k <= 0.0: return 0.0
	return smoothstep(hx1 - 4.0, hx1 + 1.0, p.x) * lit_k


func _tests() -> void:
	if main.tries.has("topflip") and frames >= 240 and frames % 180 == 0:   # (tests: the window's always-on-top switched)
		var on := (frames / 180) % 2 == 0
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, on)
		print("topflip: frame %d on %s" % [frames, on])
	if main.tries.has("revwalk") and frames >= 300 and frames < 300 + 60 * 18:   # (tests: from Space Giraffe's room down the hall to the plinth)
		var k := float(frames - 300) / (60.0 * 18.0)
		var a := Vector3(room6.cx, 0, zd)
		var b := drum - Vector3(1.4, 0, 0)
		main.player_pos = a.lerp(b, k)
		main.yaw = -PI / 2.0
		main.pitch = 0.05
		if frames % 120 == 0: print("revwalk: frame %d at x %.1f  lit %.2f  zone %d" % [frames, main.player_pos.x, lit_k, main.zone])
	if main.tries.has("grrplay") and frames >= 900 and not played and not grr_tried and grr.pic_w > 0:   # (with --x=grr: played once its pictures come)
		grr_tried = true
		print("grrplay: played at frame %d" % frames)
		main.player_pos = Vector3((hx0 + hx1) / 2.0, 0, zn + 4.0)
		main.yaw = 0.0
		_play(true)
	if main.tries.has("grrcadence") and grr.pic_w > 0:   # (tests: how many museum frames each of Revolution's pictures was on screen - smooth at 120 Hz: all 2s)
		if grr.shown_count != cad_taken:
			if cad_taken >= 0:
				var gap := frames - cad_at
				cad_hist[gap] = int(cad_hist.get(gap, 0)) + 1
			cad_taken = grr.shown_count
			cad_at = frames
		if frames % 600 == 0 and not cad_hist.is_empty():
			var keys := cad_hist.keys()
			keys.sort()
			var txt := ""
			for k in keys: txt += " %dx%d" % [k, cad_hist[k]]
			print("grrcadence: frame %d, pictures held for (frames x count):%s" % [frames, txt])
			cad_hist.clear()
	if main.tries.has("grrpics") and grr.pic_w > 0 and frames % 300 == 0:   # (tests: Revolution's own pictures as they come)
		var path: String = str(main.userdata).path_join("grr_%d.png" % frames)
		grr.picture_image.save_png(path)
		print("grrpics: %dx%d -> %s" % [grr.pic_w, grr.pic_h, path])
	if (main.tries.has("ipadup") or main.tries.has("ipadstow")) and frames == 400:   # (tests: picked up at the plinth)
		main.player_pos = drum - Vector3(1.3, 0, 0)
		main.yaw = -PI / 2.0
		print("ipadup: picked up %s" % str(use(main.player_pos, main.yaw, 0.0)))
	for v in range(1, VIEWS.size()):   # (tests: --x=ipadup,ipadviewN - R3 N times at 500; with ipadgameG game G started at 450)
		if main.tries.has("ipadview%d" % v) and frames == 500:
			for k in v: next_view()
			print("ipadview: %s" % VIEWS[view])
	for g in 9:
		if main.tries.has("ipadgame%d" % g) and frames == 450: ipad.start(g)
	# (tests: --x=ipadstow - picked up at 400, Y at 520: away; walked back up the hall; Y at 760: in the hands there)
	if main.tries.has("ipadstow"):
		if frames == 520: print("ipadstow: away %s, held %s stowed %s" % [str(main.inventory.cycle()), str(held), str(stowed)])
		if frames > 540 and frames < 700: main.player_pos = (drum - Vector3(1.3, 0, 0)).lerp(Vector3(hx0 + 3.0, 0, zd), float(frames - 540) / 160.0)
		if frames == 640: print("ipadstow: inventory %s at %s, %d carried, in the hands %d, shown %s; prompt '%s'" % [str(main.inventory.size), str(main.inventory.position), main.inventory.items.size(), main.inventory.current, str(main.inventory.is_visible_in_tree()), main.prompt.text])
		if frames == 760: print("ipadstow: out %s, held %s stowed %s at %s" % [str(main.inventory.cycle()), str(held), str(stowed), str(main.player_pos)])



# (tests) --x=grrlevelN: the level to play (0: none)
func _grr_level() -> int:
	for t in main.tries:
		if str(t).begins_with("grrlevel"): return int(str(t).trim_prefix("grrlevel"))
	return 0

func close() -> void:
	ipad.close()
	grr.close()


func state_text() -> String:
	return "room 7: lit %.2f   Neon's film %s   Revolution %s%s   iPad %s%s" % [lit_k,
		"none yet" if neon_film == null else ("playing" if neon_film.is_playing() and not neon_film.paused else "paused"),
		"not here" if not grr_ok else ("off" if grr.asleep else "on, %d pictures" % grr.taken), " (played)" if played else "",
		ipad.title(), " (held)" if held else ""]
