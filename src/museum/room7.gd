# THE FAR SHORE AND THE TOWER (owner 2026-12-18, the back half rebuilt; before: Gridrunner Revolution's hall off
# Space Giraffe's side door and a white drum, owner 2026-12-16 / 17).
# THE FAR SHORE: the void's second catwalk (room6.gd) lands in a long hall open to the void at its west end - 1.5 x
# the old long room's width, its right wall not flat but a quarter-pipe curving from the floor over to the top of the
# left wall: a video wall showing Neon Rev's scene 25 (sedate: filmed forwards then backwards, so it loops without a
# seam), seen from across the void. Halfway along on the left wall a big screen: Gridrunner Revolution.
# THE TOWER: through the hall's far end, a tall dark drum - GOAT UP VR's tower stands against its wall (ahead-left
# coming in), built round a real column: the museum is the game's headset (vr_game.gd), and the game's own things are
# drawn in the room with nothing round them (its black is see-through), held to their place in space (each picture
# put back where it was drawn from: vr_game.gd REPROJECTION); the game's stars are all over the Tower's walls and
# roof. A ramp climbs round the wall from the tower's right, over the way in, to a landing at the tower's left, 5 m
# up - the tower seen from every height on the way (the game follows the head's height) - and from the landing a
# door: the corridor to the arcade and the holodeck (room8.gd).
#
# Why a film for Neon: Neon Rev runs INSIDE the player's own Gridrunner Revolution (one game, one process, our
# d3d9.dll) - it can't be on the curve while Revolution itself runs on the screen. So the curve is a film
# (Museum\loops\neonrev_25.ogv, taken from the owner's own copy: never shipped) and the screen is free for the game.
# Until the film is made: the curve shows a stand-in pattern.
# Gridrunner Revolution itself: the Steam game (app 27810) and the Gridrunner Collection's helper in its museum mode
# (src/gridrunner/grrev/d3d9_proxy.cpp, GRREV_MUSEUM). IT STARTS ONLY WHEN PLAYED (owner 2026-12-18: "saves
# performance"; as the Tempest Zone's games): A before its screen starts it (Steam: its long load), and it is played
# once its pictures come; off when the hall is left. A scripted run (--quit-after) starts it only with --x=grr.
# Goat Up VR (the museum's copy: no Steam) starts once the visitor is in the hall, so it is there in the Tower; a
# scripted run starts it only with --x=goat.
#
# Its own part of the museum (main.gd Zone REV); on the void's layers (room6.gd VIS). The Tower's floors are at more
# than one height: floor_y / owns (main.gd: the feet's height; room4.gd up(): not the Tempest Zone's plain).
# Tests: --x=warp17 (the hall), warp18 (the Tower), warp21 (before Goat Up), rampwalk, grr, grrplay, grrgo, grrlevelN,
# goat, goatlook.
extends Node3D

const Exhibit := preload("res://exhibit.gd")
const Look := preload("res://look.gd")
const GRR_APP := "27810"
const SCREEN_FILL := 0.92             # played: the screen this much of the view

const LAYER := 16                     # render layer 5 (the lights reach it too)
const VIS := 512 | 1024               # room6.gd's: the back half's layers
const REV := 8                        # main.gd's Zone value
const NEON := 7
const HOLO := 9                       # (room8.gd: the corridor, the arcade, the holodeck)
const WALL := 0.2
const HALL_W := 12.0                  # 1.5 x the old long room's 8 m
const HALL_H := 7.5                   # the left wall's height, where the curve meets it
const DOOR_U := 5.0                   # the catwalk's line: this far from the left wall
const FILM_ASPECT := 16.0 / 9.0       # the hall's length = the curve's length x this: the film unstretched
const ARC_N := 48
const SCREEN := Vector2(7.2, 4.05)    # Gridrunner Revolution's screen (16:9)
const SCREEN_Y := 3.6
const OPEN := Vector2(2.6, 2.9)       # the way into the Tower (the ramp passes over it)
const DRUM_R := 9.0                   # THE TOWER: its radius, its height
const DRUM_H := 16.0
const LEVEL := 5.0                    # the ramp's top: the landing, room8.gd's floor
const RAMP_W := 1.8
const RAMP_OUT := 0.15                # the ramp's outer edge: this far in from the wall
const RAMP_T := 0.22                  # its thickness
const RAMP_FROM := -10.0              # the ramp, in degrees round the Tower (0: +x; 90: +z): its foot,
const RAMP_RISE := 272.0              # ... the degrees it climbs through (anticlockwise seen from above: by the south, the way in, the north),
const RAMP_LAND := 18.0               # ... the flat landing after them
const HEADROOM := 2.1                 # under the ramp: walked only where it is this high
const COR := Vector2(3.0, 3.2)        # the corridor off the landing to the holodeck (room8.gd): width, height
const COR_A := -PI / 2.0              # its place round the Tower (north: the landing's middle)
const GOAT_A := -0.87                 # Goat Up's place round the Tower (50 degrees north of east: ahead-left coming in)
const GOAT_R := 1.9                   # its space's radius (the game's tower ~1.45 m: room for the goats' leaps)
const GOAT_TOWER := 1.45              # the game's own tower's radius (the pictures are put back on it)
const GOAT_COLUMN := 1.0              # the real column inside it
const GOAT_LIFT := 3.1                # the game's floor this far up: the tower's foot on the Tower's floor
const GOAT_REACH := 12.0              # played from within this of it, facing it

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
var hx0 := 0.0                        # the hall: its west end (open: the void's catwalk lands here),
var hx1 := 0.0                        # its east end
var zn := 0.0                         # its left (north) wall
var zd := 0.0                         # the catwalk's line (z)
var arc := 0.0                        # the curve's length
var drum := Vector3.ZERO              # the Tower's middle (floor)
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
var grr: Exhibit                      # Gridrunner Revolution, live
var grr_ok := false
var grr_missing := ""
var grr_allowed := true
var grr_want := false                 # asked for (A): started, on while the visitor stays in the hall
var play_wait := false                # ... and played once its pictures come
var grr_label: Label3D
var played := false
var grr_tried := false
var cad_taken := -1                   # (tests: grrcadence)
var cad_at := 0
var cad_hist := {}
var grr_played_at := -1               # (tests: the frame it was played - grrgo's A presses count from it)
var lamps: Array[Light3D] = []        # [light, its full energy] pairs below
var lamp_energy: Array[float] = []
var goat: RefCounted                  # Goat Up VR (vr_game.gd)
var goat_at := Vector3.ZERO           # its axis on the floor (on the wall's line)
var goat_out := Vector3.ZERO          # its front (into the Tower)
var goat_played := false
var stand_at := Vector3.ZERO
var stand_yaw := 0.0
var prompt := ""
var frames := 0


func setup(main_: Node, room6_: Node, ud: String, port: int) -> void:
	main = main_
	room6 = room6_
	root = ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
	grr = Exhibit.new("gridrunner_revolution", port, ud.path_join("room7_grr"))
	grr.asleep = true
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
	hx0 = room6.shore_x
	zd = room6.side_z
	zn = zd - DOOR_U
	arc = _arc_length()
	hx1 = hx0 + arc * FILM_ASPECT
	drum = Vector3(hx1 + DRUM_R, 0, zd)
	_build_hall()
	_build_tower()
	_build_ramp()
	_build_goat(ud, port + 1)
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
	_end_wall(hx1, -1.0, OPEN, wall)                                   # (the west end: open to the void)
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
	grr_label = _label("", Vector3(mid, SCREEN_Y, zn + 0.1), 0.0, 40)
	_label("GRIDRUNNER REVOLUTION  (PC, 2009)", Vector3(mid, SCREEN_Y - SCREEN.y / 2.0 - 0.35, zn + 0.1), 0.0, 48)
	# a dim light at each end (the curve lights nothing: it is a picture)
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


# An end wall: the hall's cross-section (the curve's shape), a doorway cut from its foot on the catwalk's line.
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
	var on := e > 0.0 and neon_film.is_playing()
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


# A point round the Tower: `deg` degrees round it (0: +x; 90: +z), r from its middle, y up.
func _round(deg: float, r: float, y: float) -> Vector3:
	var a := deg_to_rad(deg)
	return drum + Vector3(cos(a) * r, y, sin(a) * r)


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
		c.top_radius = DRUM_R + 0.25
		c.bottom_radius = DRUM_R + 0.25
		c.height = 0.2
		c.radial_segments = n
		disc.mesh = c
		disc.material_override = _mat(Color(0.1, 0.1, 0.13), 0.18, 0.3) if k == 0 else night
		disc.position = drum + Vector3(0, -0.1 if k == 0 else DRUM_H + 0.1, 0)
		_add(disc)
	# the way in's sides (the end wall to the Tower's) and its lintel, a glowing line round its mouth
	var dark := _mat(Color(0.04, 0.04, 0.05), 0.7)
	var x1 := drum.x - sqrt(DRUM_R * DRUM_R - OPEN.x * OPEN.x / 4.0) + 0.05
	for s in [-1.0, 1.0]:
		var z: float = zd + s * OPEN.x / 2.0
		_slab(Vector3(hx1 - 0.01, 0, z - 0.02 + s * 0.02), Vector3(x1, OPEN.y, z + 0.02 + s * 0.02), dark)
	_slab(Vector3(hx1 - 0.01, OPEN.y, zd - OPEN.x / 2.0), Vector3(drum.x - DRUM_R + 0.3, OPEN.y + 0.04, zd + OPEN.x / 2.0), dark)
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


# The ramp's height `deg` degrees on from its foot (RAMP_RISE: the landing's level from there).
func _ramp_y(deg: float) -> float:
	return LEVEL * clampf(deg / RAMP_RISE, 0.0, 1.0)


# THE RAMP: a ribbon round the wall, RAMP_W wide, from the floor (RAMP_FROM) up through RAMP_RISE degrees to the
# landing - solid under its low end (no walking under it there), a ribbon on brackets from where one can; a rail and
# a line of light down its inner edge, small lamps under the rail.
func _build_ramp() -> void:
	var deck := Look.paint(Color(0.3, 0.3, 0.36), 0.5, 0.3)
	var rail := Look.paint(Color(0.3, 0.3, 0.36), 0.3, 0.8)
	var strip := Look.glow(Color(0.35, 0.45, 1.0), 1.4)
	var r1 := DRUM_R - RAMP_OUT
	var r0 := r1 - RAMP_W
	var step := 4.0
	var count := int((RAMP_RISE + RAMP_LAND) / step)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
		var nm := (b - a).cross(c - a).normalized()
		for v in [a, b, c, a, c, d]:
			st.set_normal(nm)
			st.add_vertex(v)
	var free_from := -1.0   # (degrees on: where the ribbon stands clear of the floor - walked under from there)
	for i in count:
		var d0 := i * step
		var d1 := (i + 1) * step
		var y0 := _ramp_y(d0)
		var y1 := _ramp_y(d1)
		var a0 := RAMP_FROM + d0
		var a1 := RAMP_FROM + d1
		var solid := y0 - RAMP_T < HEADROOM
		if not solid and free_from < 0.0: free_from = d0
		var low0 := 0.0 if solid else y0 - RAMP_T
		var low1 := 0.0 if solid else y1 - RAMP_T
		quad.call(_round(a0, r0, y0), _round(a0, r1, y0), _round(a1, r1, y1), _round(a1, r0, y1))           # (the deck)
		quad.call(_round(a0, r0, low0), _round(a0, r0, y0), _round(a1, r0, y1), _round(a1, r0, low1))       # (its inner side)
		if not solid: quad.call(_round(a0, r1, low0), _round(a0, r0, low0), _round(a1, r0, low1), _round(a1, r1, low1))   # (its underside)
		if i % 2 == 0:   # the rail's post, the rail and the light's line to the next one
			var a2 := RAMP_FROM + minf(d0 + 2.0 * step, RAMP_RISE + RAMP_LAND)
			var y2 := _ramp_y(a2 - RAMP_FROM)
			var foot := _round(a0, r0 + 0.04, y0)
			var next := _round(a2, r0 + 0.04, y2)
			_bar(foot, foot + Vector3(0, 1.05, 0), 0.045, rail)
			_bar(foot + Vector3(0, 1.03, 0), next + Vector3(0, 1.03, 0), 0.05, rail)
			_bar(foot + Vector3(0, 0.52, 0), next + Vector3(0, 0.52, 0), 0.03, rail)
			_bar(foot + Vector3(0, 0.02, 0), next + Vector3(0, 0.02, 0), 0.03, strip)
		if not solid and i % 6 == 3:   # a bracket from the wall under the ribbon
			_bar(_round(a0, r1 + 0.1, y0 - RAMP_T - 0.9), _round(a0, r0 + 0.3, y0 - RAMP_T), 0.09, rail)
	# the ends: the solid part's last face (where the ribbon lifts clear), the landing's end and its rail
	if free_from > 0.0:
		var af := RAMP_FROM + free_from
		var yf := _ramp_y(free_from) - RAMP_T
		quad.call(_round(af, r1, 0), _round(af, r0, 0), _round(af, r0, yf), _round(af, r1, yf))
	var end := RAMP_FROM + count * step
	quad.call(_round(end, r0, LEVEL - RAMP_T), _round(end, r1, LEVEL - RAMP_T), _round(end, r1, LEVEL), _round(end, r0, LEVEL))
	_bar(_round(end, r0 + 0.04, LEVEL + 1.03), _round(end, r1, LEVEL + 1.03), 0.05, rail)
	_bar(_round(end, r0 + 0.04, LEVEL + 0.52), _round(end, r1, LEVEL + 0.52), 0.03, rail)
	_bar(_round(end, r0 + 0.04, LEVEL), _round(end, r0 + 0.04, LEVEL + 1.05), 0.045, rail)
	var mesh := MeshInstance3D.new()
	mesh.mesh = st.commit()
	var dm: StandardMaterial3D = deck.duplicate()
	dm.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material_override = dm
	_add(mesh)
	# its lamps: small, cool, one every 45 degrees over the deck (shadowed: the rail's bars on the wall)
	var k := 0
	var d := 20.0
	while d < RAMP_RISE + RAMP_LAND:
		var l := Look.omni(self, _round(RAMP_FROM + d, r1 - 0.25, _ramp_y(d) + 2.3), Color(0.6, 0.7, 1.0), 0.0, 6.5, LAYER | VIS, k % 2 == 0)
		_set_layers(l)
		lamps.append(l)
		lamp_energy.append(3.5)
		d += 45.0
		k += 1
	_label("THE ARCADE   -   THE HOLODECK", _round(rad_to_deg(COR_A), DRUM_R - 0.06, LEVEL + COR.y + 0.3), PI, 40)


# Goat Up VR's tower against the Tower's wall: a real dark column from the floor to the roof (the game's tower is
# built round it - its dark parts show the column, never a hole), a low plinth at its foot; the game's space a
# half-cylinder before the wall, its black see-through; the game's stars on a shell just inside the Tower's walls
# and roof (the same picture, where the game's own space isn't).
func _build_goat(ud: String, port: int) -> void:
	var out := Vector3(cos(GOAT_A), 0, sin(GOAT_A))   # (from the middle to the wall)
	goat_at = drum + out * (DRUM_R - 0.05)
	goat_out = -out
	var basis := Basis.looking_at(out, Vector3.UP)   # (+z: the column's front, into the Tower)
	var stone := Look.paint(Color(0.2, 0.2, 0.26), 0.7)
	for s in [-1.0, 1.0]:   # the column lit from its foot, either side
		var side: Vector3 = Vector3(-out.z, 0, out.x) * float(s) * 1.6
		var up := Look.spot(self, goat_at + goat_out * 2.6 + side + Vector3(0, 0.15, 0), goat_at + Vector3(0, 9.0, 0), Color(0.55, 0.6, 1.0), 0.0, 18.0, 30.0, LAYER | VIS, false)
		_set_layers(up)
		lamps.append(up)
		lamp_energy.append(5.0)
	var col := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = GOAT_COLUMN
	cm.bottom_radius = GOAT_COLUMN
	cm.height = DRUM_H
	cm.radial_segments = 32
	col.mesh = cm
	col.material_override = stone
	col.position = goat_at + Vector3(0, DRUM_H / 2.0, 0)
	_add(col)
	var plinth := MeshInstance3D.new()
	plinth.mesh = _half_ring(0.0, GOAT_R + 0.12, 0.06)
	plinth.material_override = Look.paint(Color(0.06, 0.06, 0.08), 0.4, 0.4)
	plinth.transform = Transform3D(basis, goat_at)
	_add(plinth)
	var lip := MeshInstance3D.new()
	lip.mesh = _half_ring(GOAT_R + 0.12, GOAT_R + 0.16, 0.065)
	lip.material_override = Look.glow(Color(0.35, 0.45, 1.0), 1.4)
	lip.transform = Transform3D(basis, goat_at)
	_add(lip)
	var VrGame := load("res://vr_game.gd")
	goat = VrGame.new(main, "goatup_vr", port, ud.path_join("room7_goatup"), 1, false)
	goat.reproject(goat_at, GOAT_TOWER, GOAT_R)
	goat.game_space = Transform3D(basis, goat_at + Vector3(0, GOAT_LIFT, 0))
	var vol := MeshInstance3D.new()
	vol.mesh = _half_column(GOAT_R, DRUM_H - 0.05)
	vol.material_override = goat.mat
	vol.transform = Transform3D(basis, goat_at + Vector3(0, 0.07, 0))
	vol.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add(vol)
	# the stars' shell: a drum just inside the walls, its roof (faces in)
	var sky := MeshInstance3D.new()
	var sc := CylinderMesh.new()
	sc.top_radius = DRUM_R - 0.04
	sc.bottom_radius = DRUM_R - 0.04
	sc.height = DRUM_H - 0.06
	sc.radial_segments = 72
	sc.flip_faces = true
	sc.cap_bottom = false
	sky.mesh = sc
	sky.material_override = goat.sky_mat
	sky.position = drum + Vector3(0, DRUM_H / 2.0, 0)
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add(sky)
	_label("GOAT UP VR  (2018)", goat_at + goat_out * (GOAT_R + 0.45) + Vector3(0, 0.08, 0), atan2(goat_out.x, goat_out.z), 32).rotation.x = -PI / 2.0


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

func in_hall(p: Vector3) -> bool:
	return p.x > hx0 - WALL / 2.0 and p.x < hx1 and p.z > zn and p.z < zn + HALL_W and p.y < 1.2


# In the Tower (any of its floors).
func in_drum(p: Vector3) -> bool:
	return Vector2(p.x - drum.x, p.z - drum.z).length() < DRUM_R and p.y < LEVEL + 1.5


# Round the Tower: [metres from its middle, degrees on from the ramp's foot (0 .. 360)].
func _polar(p: Vector3) -> Array:
	var v := Vector2(p.x - drum.x, p.z - drum.z)
	return [v.length(), fposmod(rad_to_deg(v.angle()) - RAMP_FROM, 360.0)]


# Feet on the ramp (or its landing): over its ribbon, at its height there.
func on_ramp(p: Vector3) -> bool:
	var q := _polar(p)
	var r: float = q[0]
	var d: float = q[1]
	if r < DRUM_R - RAMP_OUT - RAMP_W - 0.1 or r > DRUM_R + 0.4 or d > RAMP_RISE + RAMP_LAND: return false
	return absf(p.y - _ramp_y(d)) < 0.45


# The ramp's top (main.gd's warp): on the landing, looking at Goat Up's tower.
func landing() -> Vector3:
	return _round(RAMP_FROM + RAMP_RISE + 6.0, DRUM_R - RAMP_OUT - RAMP_W / 2.0, LEVEL)


func landing_yaw() -> float:
	return main._yaw_to(landing(), goat_at)


# The Tower's (and its ramp's) places, whatever their height: not the Tempest Zone's plain above (room4.gd up()).
func owns(p: Vector3) -> bool:
	return Vector2(p.x - drum.x, p.z - drum.z).length() < DRUM_R + 0.6 and p.y < LEVEL + 1.5


# The feet's height in the Tower (NAN: not in it - main.gd asks the others).
func floor_y(p: Vector3) -> float:
	if not owns(p): return NAN
	if on_ramp(p): return _ramp_y(_polar(p)[1])
	return p.y if p.y > 1.2 else 0.0


func zone_at(p: Vector3) -> int:
	if owns(p): return REV
	if p.y > 1.2: return -1
	if p.x > hx0 - WALL / 2.0 and p.x < hx1 + 0.4 and p.z > zn - 0.3 and p.z < zn + HALL_W + 0.3: return REV
	return -1


func allowed(p: Vector3) -> bool:
	var q := _polar(p)
	var r: float = q[0]
	var d: float = q[1]
	var band := DRUM_R - RAMP_OUT - RAMP_W   # (the ramp's inner edge)
	if on_ramp(p) and p.y > 0.2:                                                                 # up the ramp, the landing
		if d > RAMP_RISE + RAMP_LAND - 1.5: return false                                         # (the landing's end rail)
		if r > band + 0.3 and r < DRUM_R - RAMP_OUT - 0.3: return true
		# (the corridor's door off the landing: on through the wall, room8.gd's from there)
		return r >= DRUM_R - RAMP_OUT - 0.3 and r < DRUM_R + 0.4 and p.y > LEVEL - 0.3 and absf(p.x - drum.x) < COR.x / 2.0 - 0.35 and p.z < drum.z
	if p.y > 1.2: return false
	var dz := absf(p.z - zd)
	var head := HALL_W * sqrt(1.0 - pow(2.0 / HALL_H, 2.0))                                     # (2 m under the curve)
	if p.x > hx0 - 0.5 and p.x <= hx0 + 0.3 and dz < room6.CAT_W / 2.0 - 0.3: return true        # off the catwalk
	if p.x > hx0 + 0.3 and p.x < hx1 - 0.3 and p.z > zn + 0.4 and p.z < zn + head: return true   # the hall
	if p.x >= hx1 - 0.45 and p.x < drum.x - DRUM_R + 0.6 and dz < OPEN.x / 2.0 - 0.3: return true # the way in
	if r >= DRUM_R - 0.4: return false
	if Vector2(p.x - goat_at.x, p.z - goat_at.z).length() < GOAT_R + 0.4: return false           # Goat Up's tower
	if r > band - 0.3 and d <= RAMP_RISE + RAMP_LAND:                                            # under the ramp: its foot, or where it is high
		if on_ramp(p): return r > band + 0.3 and r < DRUM_R - RAMP_OUT - 0.3
		return _ramp_y(d) - RAMP_T > HEADROOM
	return true                                                                                  # the Tower's floor


func light_part(_l: Node3D) -> int:
	return REV


func busy() -> bool:
	return played or goat_played


func pose() -> Array:
	if goat_played:   # (where one stood, turned to the tower, looking a little up it)
		return [stand_at + Vector3(0, main.EYE, 0), main._yaw_to(stand_at, goat_at), 0.1]
	if played:   # (before Revolution's screen, filling SCREEN_FILL of the view)
		var cam: Camera3D = main.camera
		var t := tan(deg_to_rad(cam.fov) / 2.0)
		var vs: Vector2 = main.get_viewport().get_visible_rect().size
		var aspect := vs.x / maxf(1.0, vs.y)
		var d := maxf(SCREEN.y / (2.0 * SCREEN_FILL * t), SCREEN.x / (2.0 * SCREEN_FILL * t * aspect))
		return [Vector3((hx0 + hx1) / 2.0, SCREEN_Y, zn + 0.085 + d), 0.0, 0.0]
	return [stand_at + Vector3(0, main.EYE, 0), stand_yaw, 0.0]


# Facing Revolution's screen, in the hall, within reach of it (along the hall).
func _at_screen(p: Vector3, yaw: float) -> bool:
	if not in_hall(p) or absf(p.x - (hx0 + hx1) / 2.0) > SCREEN.x / 2.0 + 3.0: return false
	var to := Vector2(0, -1)   # (the screen faces +z: the visitor looks -z)
	return absf(Vector2(-sin(yaw), -cos(yaw)).angle_to(to)) < deg_to_rad(50.0)


# A facing Revolution's screen: started (played once its pictures come), or played; facing Goat Up: played.
func use(p: Vector3, yaw: float, _pitch: float) -> bool:
	if not visible or played or goat_played: return false
	if _at_goat(p, yaw) and goat.on and goat.exhibit.taken > 0:
		goat_played = true
		goat.played = true
		stand_at = main.player_pos
		stand_yaw = main.yaw
		main._begin_move(1.0)
		return true
	if _at_screen(p, yaw) and grr_ok and grr_allowed:
		if grr.asleep or grr.pic_w <= 0:
			grr_want = true
			play_wait = true
		else: _play(true)
		return true
	return false


# Left: back where one stood.
func put_down() -> void:
	if played: _play(false)
	if goat_played:
		goat_played = false
		goat.played = false
		main.yaw = main._yaw_to(stand_at, goat_at)
		main.pitch = 0.1
		main._begin_move(0.6)


# Facing Goat Up's tower, in the Tower (the floor, the ramp), within reach.
func _at_goat(p: Vector3, yaw: float) -> bool:
	var to := Vector2(goat_at.x - p.x, goat_at.z - p.z)
	if not in_drum(p) or to.length() > GOAT_REACH: return false
	return absf(Vector2(-sin(yaw), -cos(yaw)).angle_to(to)) < deg_to_rad(35.0)


func _play(on: bool) -> void:
	if on == played: return
	played = on
	play_wait = false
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
	visible = here or zone == NEON or zone == HOLO
	# lit while it is seen: the wall is the far shore's light across the void
	lit_k = move_toward(lit_k, 1.0 if visible else 0.0, delta / 2.0)
	var e := smoothstep(0.0, 1.0, lit_k)
	pipe_mat.set_shader_parameter("lit", e)
	for i in lamps.size(): lamps[i].light_energy = lamp_energy[i] * e
	_film_run(e > 0.0 and visible and zone != HOLO and not room6.hand and not in_drum(p))   # (not with a handheld out: THE CHEAP VOID)
	_glow_step(delta, e)
	var hall := here and in_hall(p)
	if not hall:   # (Revolution: off once its hall is left)
		grr_want = false
		play_wait = false
	elif main.tries.has("grr"): grr_want = true
	_grr(hall, pad, fade, e)
	# Goat Up: on from the hall (it takes a while: there by the Tower) and in the corridor beyond; off out in the void
	# and in the holodeck (room8.gd: its own VR games)
	var holo: Node = main.get("room8")
	var goat_on: bool = here or (zone == HOLO and holo != null and not holo.in_holodeck())
	goat.fade = e
	stars_mat.set_shader_parameter("lit", e * (1.0 - goat.lit))
	goat.update(delta, goat_on and (main.quit_after < 0 or main.tries.has("goat")), pad)
	if goat_played and not goat.on: put_down()
	_prompt(p)


# Gridrunner Revolution: on once asked for, while the visitor is in its hall; its pictures on the screen; played, the pad its.
func _grr(hall: bool, pad: Array, fade: float, e: float) -> void:
	var on := grr_ok and grr_allowed and grr_want and hall
	if on and grr.asleep: grr.wake()
	elif not on and not grr.asleep:
		grr.sleep()
		if played: _play(false)
	grr_label.visible = grr.asleep or grr.pic_w <= 0
	if grr_label.visible:
		grr_label.text = "GRIDRUNNER REVOLUTION\n\n" + ("not here yet:\n" + grr_missing if not grr_ok else "starting (Steam)..." if not grr.asleep else "A: start it")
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
	grr.take(played)
	if grr.pic_w > 0:
		screen_mat.albedo_texture = grr.picture
		screen_mat.albedo_color = Color(e, e, e)
		if play_wait and grr.taken > 30: _play(true)


# The wall's film plays only while it is lit and in view (Theora is decoded on the CPU).
func _film_run(on: bool) -> void:
	if neon_film == null: return
	if on and not neon_film.is_playing(): neon_film.play()
	neon_film.paused = not on
	if neon_film.is_playing(): pipe_mat.set_shader_parameter("film", neon_film.get_video_texture())


func _prompt(p: Vector3) -> void:
	prompt = ""
	if played:
		prompt = "Gridrunner Revolution      Click the left stick (E): step back"
		return
	if goat_played:
		prompt = "Goat Up VR      Click the left stick (E): step back"
		return
	if play_wait:
		prompt = "Gridrunner Revolution: starting (Steam)..."
		return
	if visible and _at_goat(p, main.yaw):
		if goat.note != "": prompt = "Goat Up VR: " + goat.note
		elif not goat.on: prompt = "Goat Up VR: not started in a scripted run (--x=goat starts it)" if main.quit_after >= 0 else "Goat Up VR"
		elif goat.exhibit.taken <= 0: prompt = "Goat Up VR: starting..."
		else: prompt = "Goat Up VR      A (E, or a click): play it from here"
		return
	if visible and grr_ok and _at_screen(p, main.yaw):
		if not grr_allowed: prompt = "Gridrunner Revolution: not started in a scripted run (--x=grr starts it)"
		else: prompt = "Gridrunner Revolution      A (E, or a click): play it" + ("" if not grr.asleep else "  (it starts: Steam)")
		return


# (main.gd's fog: none here now - the drum's white beams went with it.)
func fog_want(_p: Vector3) -> float:
	return 0.0


func _tests() -> void:
	if main.tries.has("topflip") and frames >= 240 and frames % 180 == 0:   # (tests: the window's always-on-top switched)
		var on := (frames / 180) % 2 == 0
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, on)
		print("topflip: frame %d on %s" % [frames, on])
	if main.tries.has("rampwalk") and frames >= 200:   # (tests: in by the hall's end, across to the ramp's foot, up it to the landing; 3 m a second)
		var mid_r := DRUM_R - RAMP_OUT - RAMP_W / 2.0
		var d := (frames - 200) * 0.05
		var foot := _round(RAMP_FROM + 2.0, mid_r, 0)
		var start := drum - Vector3(DRUM_R - 1.0, 0, 0)
		var leg := start.distance_to(foot)
		if d <= leg:
			main.player_pos = start.lerp(foot, d / leg)
			main.yaw = main._yaw_to(start, foot)
		else:
			var deg := minf(2.0 + rad_to_deg((d - leg) / mid_r), RAMP_RISE + RAMP_LAND - 2.0)
			main.player_pos = _round(RAMP_FROM + deg, mid_r, _ramp_y(deg))
			main.yaw = main._yaw_to(main.player_pos, _round(RAMP_FROM + deg + 6.0, mid_r, 0))
		if frames % 120 == 0: print("rampwalk: frame %d at %s  zone %d  allowed %s  on the ramp %s" % [frames, str(main.player_pos), main.zone, str(allowed(main.player_pos)), str(on_ramp(main.player_pos))])
	if main.tries.has("goatlook") and frames == 200:   # (tests: on the landing, looking at Goat Up's tower)
		main.player_pos = _round(RAMP_FROM + RAMP_RISE + 6.0, DRUM_R - RAMP_OUT - RAMP_W / 2.0, LEVEL)
		main.yaw = main._yaw_to(main.player_pos, goat_at)
		main.pitch = -0.05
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


# (tests) --x=grrlevelN: the level to play (0: none)
func _grr_level() -> int:
	for t in main.tries:
		if str(t).begins_with("grrlevel"): return int(str(t).trim_prefix("grrlevel"))
	return 0

func close() -> void:
	grr.close()
	goat.close()


func state_text() -> String:
	return "room 7: lit %.2f   Neon's film %s   Revolution %s%s" % [lit_k,
		"none yet" if neon_film == null else ("playing" if neon_film.is_playing() and not neon_film.paused else "paused"),
		"not here" if not grr_ok else ("off" if grr.asleep else "on, %d pictures" % grr.taken), " (played)" if played else ""] + "   " + goat.state_text()
