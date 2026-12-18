# THE WAY DOWN (owner 2026-12-16; a block-out): from the Tempest Zone's plain, 6 ft behind the Jaguar's TV, a second
# flight of stairs goes down through the floor - the same height and length as the climb, mirroring it. At its foot a
# tube tunnel (a flat floor, round walls) whose walls play VLM2 live (TUBE_EFFECT - the owner asked for "scene 91"; the lurid
# yellow and green pattern, repeating along it; tunnel_wall.gdshader), its floor shiny with their colours (SSR). Tempest
# 3000's music fades in along it (Museum\audio\t3k, tools/museum/t3k_music.py: the owner's own disc's tracks). At its
# end (owner 2026-12-17: the T3K room - "the Nuon room" - gone, Tempest 3000 up in the Tempest Zone, station.gd; the
# tunnel runs on to the long room's door): a long room, 2:5, the doors at its narrow ends, Pocket PC Deflex and Hover Bovver 2 in the middle of its long walls. Then the Gridrunner++
# room: the game on the wall ahead as one comes in, in portrait - started, the sides slide out to the full 16:9 of
# Frogacuda's enhanced port.
#
# Three parts of the museum (main.gd Zone TUBE: the stairs' lower half and the tunnel; POCKET; GRID),
# each on only while the visitor is in it. All at ground level east of the stairs' foot, clear of the hall and the
# second room (main.gd --x=zonemap).
#
# NOT YET (the block-out's placeholders): Deflex and Hover Bovver 2 (pcvm: our ptc.dll would send the museum its
# pictures) and Gridrunner++ (grpp_enhanced.exe) have no museum link yet - their screens are labelled, and A at the
# Gridrunner++ wall slides its sides to show the shape. Tests: --x=warp10 .. (main.gd warp_places), tube, descend.
extends Node3D

const Exhibit := preload("res://exhibit.gd")
const Geom := preload("res://geom.gd")
const Look := preload("res://look.gd")
const LAYER := 16                    # render layer 5, as a mask
const TUBE := 4                      # main.gd's Zone values: the tunnel's part, the long room's, Gridrunner++'s
const POCKET := 5
const GRID := 6
const TUBE_R := 1.9                  # the tunnel: its walls' radius,
const TUBE_CY := 1.0                 # its middle's height (the floor a chord: 3.2 m wide),
const TUBE_L := 30.0                 # its length
const LANDING := 0.8                 # from the stairs' foot to the tunnel
const ROOM_T := Vector3(5.0, 2.6, 5.0)     # the T3K room: x, height, z
const ROOM_P := Vector3(20.0, 4.5, 8.0)    # the long room (2:5, the doors at its narrow ends)
const ROOM_G := Vector3(12.0, 7.0, 14.0)   # the Gridrunner++ room
const DOOR := Vector2(1.4, 2.2)      # a doorway: width, height
const WALL := 0.2
const CATWALK_DOOR := 2.2                  # the Gridrunner++ room's south door (to the catwalk, room6.gd): this far from its west wall
const GRID_Y := 3.4                  # its middle's height
const GRID_SCREEN := Vector2(8.0, 4.5)     # Gridrunner++'s wall: 16:9; in portrait its middle 3:4 shows
const T3K_TV := Vector2(0.93, 0.52)  # a 42" 16:9 TV (the Jaguar's is a 24" 4:3)
const TUBE_EFFECT := 51             # VLM2's effect on the walls (owner 2026-12-16, chosen playing it in the tunnel; the
# yellow-and-green oils first asked for as "91" come, the owner thinks, only by playing with the stick). VLM2 hears its
# own copy of the tunnel's tune at x0.0008 (tools/museum/t3k_music.py: trackNN_vlm.wav), round (--music-loop), not the
# PC's sound - as it was when 51 was chosen.
const T3K_TRACK := 1                 # Museum\audio\t3k\trackNN.ogg: the tunnel's tune

var main: Node
var room4: Node
var root := ""
var ez := 0.0
var top := 0.0                       # the plain's floor (room4.TOP)
var run := 0.3
var rise := 0.19
var steps := 40
var hz := 0.65                       # the stairs' half width
var dn0 := 0.0                       # the down stairs: their top step's front, their foot
var dn1 := 0.0
var dn_open := 0.0                   # (room4.gd: the plain open over the stairs to here, their roof from here)
var tx0 := 0.0                       # the tunnel
var tx1 := 0.0
var floor_half := 0.0                # the tunnel floor's half width
var r0 := 0.0                        # where the T3K room was (both the tunnel's end now: the long room's west wall)
var r1 := 0.0
var p0 := 0.0                        # the long room's
var p1 := 0.0
var g0 := 0.0                        # the Gridrunner++ room's
var g1 := 0.0
var vlm2: Exhibit
var wall_mat: ShaderMaterial
var tube_lamps: Array[OmniLight3D] = []
var music: AudioStreamPlayer
var shutters: Array[MeshInstance3D] = []
var shutter_k := 0.0
var grid_open := false
var games: Array[Dictionary] = []    # the games here (T3K, Deflex, Hover Bovver 2, Gridrunner++): each its program (ex),
#                                      its part, its screen (at: the glass's middle; yaw: the view's facing it; size;
#                                      mat), its name; played: the one played (-1: none)
var played := -1
var near_game := -1
var stand_at := Vector3.ZERO         # where the visitor stood (L3: back there)
var stand_yaw := 0.0
var vlm_played := false              # the tunnel's VLM2 played: the pad is its (the owner finding the setting)
var vlm_pose := []                   # ... the view held where it was
var vlm_effect := -1                 # ... its effect, as it says (its state)
var vlm_beat := 0
var near_walls := false
var prompt := ""
var fades := [0.0, 0.0, 0.0]         # each part's sound level (main.gd zone_k), TUBE POCKET GRID
var frames := 0
var tint := Color(0.5, 0.6, 0.1)     # the tunnel's light, from the VLM2's picture
# The T3K room's light from the game: GAME_LIGHT_GAIN on the picture's thirds (mostly black, its webs bright); the
# room's own lamps down to ROOM_DIM while it's played
const GAME_LIGHT_GAIN := 5.0
const ROOM_DIM := 0.15
var auto := ""


func setup(main_: Node, room4_: Node, ud: String, port: int) -> void:
	main = main_
	room4 = room4_
	root = ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
	ez = room4.ez
	top = room4.TOP
	run = room4.RUN
	rise = room4.RISE
	steps = room4.STEPS
	hz = room4.W / 2.0
	dn0 = room4.dn0
	dn1 = dn0 + steps * run
	dn_open = room4.dn_open
	tx0 = dn1 + LANDING
	tx1 = tx0 + TUBE_L + ROOM_T.x   # (owner 2026-12-17: on through where the T3K room was, to the long room's door)
	floor_half = sqrt(TUBE_R * TUBE_R - TUBE_CY * TUBE_CY)
	r0 = tx1
	r1 = tx1
	p0 = r1 + WALL
	p1 = p0 + ROOM_P.x
	g0 = p1 + WALL
	g1 = g0 + ROOM_G.x
	vlm2 = Exhibit.new("vlm2", port, ud.path_join("room5_vlm2"))
	vlm2.program = "lightsynth/vlm2.exe"
	# (auto change off, this run only: VLM2's own "with the music" picks its next effect from 0 up to the music's
	# level - the tunnel's whisper is ~0, so every pick was effect 0: owner 2026-12-16, "it keeps resetting to 0")
	vlm2.program_args = PackedStringArray(["--effect=%d" % TUBE_EFFECT, "--winsize=640x480", "--set=auto_change=off"])
	var quiet := root.path_join("Museum/audio/t3k/track%02d_vlm.wav" % T3K_TRACK)
	if FileAccess.file_exists(quiet): vlm2.program_args.append_array(["--music=" + quiet, "--music-loop"])
	vlm2.asleep = true
	# the Pocket PC games (pcvm: our ptc.dll in their folder, as the launcher sets them up - build\userdata\<id>;
	# its museum mode: --exhibit on the exe's command line) and Gridrunner++ (grpp: patch 0004)
	for k in 2:
		var id: String = ["deflex", "hover_bovver_2"][k]
		var exe: String = ["deflex.exe", "HoverBovver.exe"][k]
		var ex := Exhibit.new(id, port + 2 + k, ud.path_join("room5_" + id))
		ex.program = "userdata/%s/%s" % [id, exe]
		ex.asleep = true
		var folder := root.path_join("build/userdata/" + id)
		var ok := FileAccess.file_exists(folder.path_join(exe))
		if ok:   # (our newest ptc.dll there: the launcher copies it at each start too)
			var dll := root.path_join("build/pcvm/ptc.dll")
			if FileAccess.file_exists(dll) and FileAccess.get_modified_time(dll) != FileAccess.get_modified_time(folder.path_join("ptc.dll")):
				DirAccess.copy_absolute(dll, folder.path_join("ptc.dll"))
		games.append({"name": ["Deflex", "Hover Bovver 2"][k], "ex": ex, "part": POCKET, "ok": ok,
			"missing": "play it once from the launcher: it sets the game up"})
	var gr := Exhibit.new("grpp", port + 4, ud.path_join("room5_grpp"))
	gr.program = "grpp/grpp_enhanced.exe"
	gr.program_args = PackedStringArray(["--window-size", "1280", "720"])
	gr.asleep = true
	games.append({"name": "Gridrunner++", "ex": gr, "part": GRID, "ok": FileAccess.file_exists(root.path_join("build/grpp/grpp_enhanced.exe")),
		"missing": "build it (build.bat)"})
	var tune := root.path_join("Museum/audio/t3k/track%02d.ogg" % T3K_TRACK)
	if FileAccess.file_exists(tune):
		var st := AudioStreamOggVorbis.load_from_file(tune)
		if st != null:
			st.loop = true
			music = AudioStreamPlayer.new()
			music.stream = st
			music.volume_db = -80.0
			add_child(music)
	visible = false
	_build()


# ------------------------------------------------------------------------------------------------------- building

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
	mi.layers = LAYER
	add_child(mi)
	return mi


func _lamp(pos: Vector3, colour: Color, energy: float, reach: float) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.position = pos
	o.light_color = colour
	o.light_energy = energy
	o.omni_range = reach
	o.omni_attenuation = 1.3
	o.light_cull_mask = LAYER
	add_child(o)
	return o


func _label(text: String, at: Vector3, yaw: float, size := 48) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.004
	l.modulate = Color(0.85, 0.85, 0.95)
	l.position = at
	l.rotation.y = yaw
	l.layers = LAYER
	add_child(l)
	return l


# A wall across the way (at x, from z0 to z1, h high), with a doorway in its middle (ez) if door (its size: DOOR, or
# door_size; thick: the wall's thickness - a facing is thin).
func _wall_x(x: float, z0: float, z1: float, h: float, mat: Material, door := true, door_size := DOOR, thick := WALL) -> void:
	if not door:
		_slab(Vector3(x, 0, z0), Vector3(x + thick, h, z1), mat)
		return
	_slab(Vector3(x, 0, z0), Vector3(x + thick, h, ez - door_size.x / 2.0), mat)
	_slab(Vector3(x, 0, ez + door_size.x / 2.0), Vector3(x + thick, h, z1), mat)
	_slab(Vector3(x, door_size.y, ez - door_size.x / 2.0), Vector3(x + thick, h, ez + door_size.x / 2.0), mat)


# The Gridrunner++ room's doorway (owner 2026-12-16: "a tall doorway that frames the screen"): tall and narrow, sized
# so that from the long room's middle, standing, the portrait screen fills it - its sides and its top at the
# doorway's (the bottom can't be: the doorway starts at the floor, the eye doesn't; the screen's foot shows above the
# floor beyond).
func grid_door() -> Vector2:
	var eye := 1.7
	var x := p1 - (p0 + p1) / 2.0                     # the eye to the doorway
	var d := (g1 - 0.02) - (p0 + p1) / 2.0           # ... to the screen
	var k := x / d
	var band := GRID_SCREEN.y * 3.0 / 4.0
	return Vector2(band * k, eye + (GRID_Y + GRID_SCREEN.y / 2.0 - eye) * k)


# A box room from x0 to x1 (z: ez +- size.z / 2), its walls along x, a floor and a ceiling (the end walls: _wall_x);
# south_door: a doorway in its south wall there (x), its floor through the wall (the Gridrunner++ room's: room6.gd).
func _room(x0: float, x1: float, size: Vector3, wall: Material, floor_mat: Material, ceiling: Material, south_door := NAN) -> void:
	var hw := size.z / 2.0
	_slab(Vector3(x0 - WALL, -0.2, ez - hw), Vector3(x1, 0, ez + hw), floor_mat)   # (from under its west wall: the doorway's floor)
	_slab(Vector3(x0, size.y, ez - hw - WALL), Vector3(x1, size.y + WALL, ez + hw + WALL), ceiling)
	_slab(Vector3(x0, 0, ez - hw - WALL), Vector3(x1, size.y, ez - hw), wall)
	if is_nan(south_door):
		_slab(Vector3(x0, 0, ez + hw), Vector3(x1, size.y, ez + hw + WALL), wall)
		return
	var a := south_door - DOOR.x / 2.0
	var b := south_door + DOOR.x / 2.0
	_slab(Vector3(x0, 0, ez + hw), Vector3(a, size.y, ez + hw + WALL), wall)
	_slab(Vector3(b, 0, ez + hw), Vector3(x1, size.y, ez + hw + WALL), wall)
	_slab(Vector3(a, DOOR.y, ez + hw), Vector3(b, size.y, ez + hw + WALL), wall)
	_slab(Vector3(a, -0.2, ez + hw), Vector3(b, 0, ez + hw + WALL), floor_mat)


func _build() -> void:
	_build_stairs()
	_build_tube()
	_build_long_room()
	_build_grid_room()


# The stairs down, the climb mirrored (geom.gd: the steps one solid, each wall one piece, the roof one flat slope H
# over the steps' backs): open to the plain's sky to dn_open, where the roof meets the plain's underside. Dim lamps
# turning from the plain's purple to the tunnel's yellow-green on the way down.
func _ceiling_y(x: float) -> float:
	return top - (x - dn0) / run * rise + room4.H - rise


func _build_stairs() -> void:
	var wall := _mat(Color(0.16, 0.15, 0.18))
	var tread := _mat(Color(0.13, 0.12, 0.14), 0.7)
	var hole := hz + WALL
	Geom.solid(self, Geom.flight(dn0, top, run, -rise, steps), ez - hz, ez + hz, tread, LAYER)
	var low := _ceiling_y(dn1)   # (the roof at the foot: the landing's ceiling)
	var walls := PackedVector2Array([Vector2(dn0, 0), Vector2(dn1, 0), Vector2(dn1, low), Vector2(dn_open, top - 0.4),
		Vector2(dn_open, top), Vector2(dn0, top)])
	Geom.solid(self, walls, ez - hole, ez - hz, wall, LAYER)
	Geom.solid(self, walls, ez + hz, ez + hole, wall, LAYER)
	Geom.solid(self, PackedVector2Array([Vector2(dn_open, top - 0.4), Vector2(dn1, low), Vector2(dn1, low + WALL),
		Vector2(dn_open, top - 0.2)]), ez - hole, ez + hole, wall, LAYER)
	# THE STAIRS READ (the overhaul, owner 2026-12-18 - as the climb's, room4.gd): a rail down each wall with a strip
	# of light along its top, the plain's purple turning to the tunnel's yellow-green; a shadowed lamp for each stretch
	# (before: three lamps of 0.1 .. 0.3 without shadows); a steel nosing on every step
	var rail_from: float = dn0 + (float(room4.RAIL) + 0.1) / rise * run   # (where the rail comes down below the walls' tops)
	var dark_rail := Look.paint(Color(0.05, 0.05, 0.06), 0.5)
	for k in 3:
		var xa := lerpf(rail_from, dn1, k / 3.0)
		var xb := lerpf(rail_from, dn1, (k + 1) / 3.0)
		var ya: float = top - (xa - dn0) / run * rise + float(room4.RAIL)
		var yb: float = top - (xb - dn0) / run * rise + float(room4.RAIL)
		var colour: Color = [Color(0.6, 0.25, 1.0), Color(0.45, 0.5, 0.75), Color(0.6, 0.8, 0.2)][k]
		var strip := Look.glow(colour, 1.0)
		for side in [-1.0, 1.0]:
			var z0: float = ez + side * (hz - 0.042)
			var z1: float = ez + side * (hz - 0.012)
			Geom.solid(self, PackedVector2Array([Vector2(xa, ya + 0.042), Vector2(xb, yb + 0.042), Vector2(xb, yb + 0.056), Vector2(xa, ya + 0.056)]), minf(z0, z1), maxf(z0, z1), strip, LAYER)
			var w0: float = ez + side * (hz - 0.05)
			var w1: float = ez + side * (hz - 0.002)
			Geom.solid(self, PackedVector2Array([Vector2(xa, ya), Vector2(xb, yb), Vector2(xb, yb + 0.042), Vector2(xa, ya + 0.042)]), minf(w0, w1), maxf(w0, w1), dark_rail, LAYER)
		Look.omni(self, Vector3((xa + xb) / 2.0, (ya + yb) / 2.0 + 0.8, ez), colour, [1.3, 1.2, 1.3][k], 6.0, LAYER)
	var nosing := Look.paint(Color(0.35, 0.36, 0.4), 0.3, 0.9)
	for i in steps:
		var nx: float = dn0 + (i + 1) * run   # (going down: each step's edge is its far side)
		var ny: float = top - i * rise
		Look.box(self, Vector3(nx - 0.03, ny - 0.03, ez - hz + 0.02), Vector3(nx + 0.004, ny + 0.004, ez + hz - 0.02), nosing, LAYER)
	# the landing at the foot, into the tunnel: its ceiling the roof's last height
	_slab(Vector3(dn1, -0.2, ez - hz), Vector3(tx0, 0, ez + hz), tread)
	_slab(Vector3(dn1, low, ez - hole), Vector3(tx0 - WALL, low + WALL, ez + hole), wall)
	_slab(Vector3(dn1, 0, ez - hole), Vector3(tx0 - WALL, low, ez - hz), wall)
	_slab(Vector3(dn1, 0, ez + hz), Vector3(tx0 - WALL, low, ez + hole), wall)


# The tube: round walls over a flat floor (a chord of the circle), VLM2's picture on them; its floor polished.
func _build_tube() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var t0 := -asin(TUBE_CY / TUBE_R)
	var t1 := PI - t0
	var arc := 32
	var length := tx1 - tx0
	var along := int(ceilf(length))
	for i in along:
		var xa := float(i) * length / along
		var xb := float(i + 1) * length / along
		for j in arc:
			var ta := lerpf(t0, t1, float(j) / arc)
			var tb := lerpf(t0, t1, float(j + 1) / arc)
			var pa := Vector3(0, TUBE_CY + TUBE_R * sin(ta), TUBE_R * cos(ta))
			var pb := Vector3(0, TUBE_CY + TUBE_R * sin(tb), TUBE_R * cos(tb))
			var va := float(j) / arc
			var vb := float(j + 1) / arc
			var quad := [[Vector3(xa, 0, 0) + pa, va], [Vector3(xb, 0, 0) + pa, va], [Vector3(xb, 0, 0) + pb, vb],
				[Vector3(xa, 0, 0) + pa, va], [Vector3(xb, 0, 0) + pb, vb], [Vector3(xa, 0, 0) + pb, vb]]
			for q in quad:
				var pt: Vector3 = q[0]
				st.set_normal(-Vector3(0, pt.y - TUBE_CY, pt.z).normalized())
				st.set_uv(Vector2(pt.x, q[1]))
				st.add_vertex(pt)
	var tube := MeshInstance3D.new()
	tube.mesh = st.commit()
	tube.position = Vector3(tx0, 0, ez)
	tube.layers = LAYER
	tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wall_mat = ShaderMaterial.new()
	wall_mat.shader = load("res://tunnel_wall.gdshader") as Shader
	wall_mat.set_shader_parameter("picture", vlm2.picture)
	wall_mat.set_shader_parameter("gain", 0.0)
	tube.material_override = wall_mat
	add_child(tube)
	# the floor: dark and polished - the walls' colours in it
	_slab(Vector3(tx0, -0.2, ez - floor_half - 0.1), Vector3(tx1, 0, ez + floor_half + 0.1), _mat(Color(0.03, 0.03, 0.035), 0.06, 0.3))
	# the tunnel's two ends: a wall each with its doorway (the stairs' landing; the T3K room)
	var end := _mat(Color(0.12, 0.12, 0.1))
	_wall_x(tx0 - WALL, ez - TUBE_R - 0.2, ez + TUBE_R + 0.2, TUBE_CY + TUBE_R + 0.2, end)
	_wall_x(tx1, ez - ROOM_P.z / 2.0 - WALL, ez + ROOM_P.z / 2.0 + WALL, ROOM_P.y, _mat(Color(0.86, 0.84, 0.8)))   # (the long room's west wall, its door)
	# its light: from the walls' colours (update: tint), along its top
	for k in 5:
		tube_lamps.append(_lamp(Vector3(tx0 + (k + 0.5) * (tx1 - tx0) / 5.0, TUBE_CY + TUBE_R - 0.5, ez), Color(0.6, 0.8, 0.2), 0.0, 7.0))


# A game's screen (games[i]): the glass's middle, the yaw that faces it, its size, its material (the picture on it
# once it comes; a note on it if the game's program isn't there).
func _screen(i: int, at: Vector3, yaw: float, size: Vector2, mat: StandardMaterial3D) -> void:
	var g := games[i]
	g["at"] = at
	g["yaw"] = yaw
	g["size"] = size
	g["mat"] = mat
	mat.albedo_texture = (g["ex"] as Exhibit).picture
	mat.albedo_color = Color(0, 0, 0)
	# its still, for when it isn't live (owner 2026-12-16: "a screenshot while they're not live"): saved from its own
	# picture the first time it runs (SHOT_AFTER pictures in) to Museum\shots\<id>.png - the player's own game, never
	# in git - and shown till its next live picture
	if true:
		g["shot_file"] = root.path_join("Museum/shots/%s.png" % (g["ex"] as Exhibit).game_id)
		if FileAccess.file_exists(g["shot_file"]):
			var img := Image.load_from_file(g["shot_file"])
			if img != null:
				g["shot"] = ImageTexture.create_from_image(img)
				mat.albedo_texture = g["shot"]
				mat.albedo_color = Color(1, 1, 1)
	if not g["ok"]:
		_label("%s\n\nnot here yet:\n%s" % [g["name"], g["missing"]], at + Vector3(-sin(yaw), 0, -cos(yaw)) * -0.03, yaw, 36)


# The long room, 2:5, the doors at its narrow ends (owner 2026-12-16: "a quiet room in a gallery ... like a portrait
# gallery because the games' orientation"): warm white walls, a pale floor, calm even light from ceiling panels; the
# two Pocket PC games framed as portraits in the middle of its long walls, a caption beside each; potted plants in
# the corners; a flat backless bench of light wood in the middle.
func _build_long_room() -> void:
	var wall := _mat(Color(0.78, 0.76, 0.72), 0.95)
	var floor_mat := _mat(Color(0.62, 0.55, 0.45), 0.55)
	_room(p0, p1, ROOM_P, wall, floor_mat, _mat(Color(0.85, 0.84, 0.82), 0.95))
	# (the wall to Gridrunner++'s room: as high as it, its dark side there, a facing of this room's white on this side)
	_wall_x(p1, ez - ROOM_G.z / 2.0 - WALL, ez + ROOM_G.z / 2.0 + WALL, ROOM_G.y, _mat(Color(0.06, 0.06, 0.08)), true, grid_door())
	_wall_x(p1 - 0.01, ez - ROOM_P.z / 2.0, ez + ROOM_P.z / 2.0, ROOM_P.y, wall, true, grid_door(), 0.01)
	_wall_x(p0, ez - ROOM_P.z / 2.0, ez + ROOM_P.z / 2.0, ROOM_P.y, wall, true, DOOR, 0.01)   # (the T3K room's wall: white on this side)
	var mid := (p0 + p1) / 2.0
	var hw := ROOM_P.z / 2.0
	# a skirting, dark, all round (the walls read as walls)
	var skirt := _mat(Color(0.3, 0.27, 0.24), 0.6)
	for side in [-1.0, 1.0]:
		_slab(Vector3(p0, 0, ez + side * hw - 0.02 * (1.0 + side)), Vector3(p1, 0.12, ez + side * hw + 0.02 * (1.0 - side)), skirt)
	var pocket := Vector2(2.1, 2.8)   # a Pocket PC's 240 x 320, upright
	var frame := _mat(Color(0.42, 0.3, 0.16), 0.45, 0.15)   # (a warm wooden frame)
	var mount := _mat(Color(0.93, 0.92, 0.88), 0.9)
	for k in 2:
		var side := -1.0 if k == 0 else 1.0
		var z := ez + side * (hw - 0.05)   # (the frame against the wall)
		var yaw := 0.0 if k == 0 else PI
		var cy := 0.85 + pocket.y / 2.0
		_slab(Vector3(mid - pocket.x / 2.0 - 0.3, cy - pocket.y / 2.0 - 0.3, z - 0.06), Vector3(mid + pocket.x / 2.0 + 0.3, cy + pocket.y / 2.0 + 0.3, z + 0.06), frame)
		_slab(Vector3(mid - pocket.x / 2.0 - 0.18, cy - pocket.y / 2.0 - 0.18, z - side * 0.065 - 0.005), Vector3(mid + pocket.x / 2.0 + 0.18, cy + pocket.y / 2.0 + 0.18, z - side * 0.065 + 0.005), mount)
		var face := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = pocket
		face.mesh = q
		face.position = Vector3(mid, cy, z - side * 0.075)
		face.rotation.y = yaw
		face.layers = LAYER
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.04, 0.05, 0.09)
		face.material_override = m
		add_child(face)
		_screen(k, face.position, face.rotation.y, pocket, m)
		# its caption, beside it at eye height, as a gallery's
		var cap_x := mid + (pocket.x / 2.0 + 0.75) * (1.0 if k == 0 else -1.0)
		_slab(Vector3(cap_x - 0.25, 1.35, z - side * 0.06 - 0.005), Vector3(cap_x + 0.25, 1.65, z - side * 0.06 + 0.005), mount)
		var cap: String = ["DEFLEX\nPocket PC, 2002\n\nLlamasoft", "HOVER BOVVER 2:\nGRAND THEFT FLYMO\nPocket PC, 2002\n\nLlamasoft"][k]
		var l := _label(cap, Vector3(cap_x, 1.5, z - side * 0.072), yaw, 22)
		l.modulate = Color(0.12, 0.1, 0.09)
		l.outline_size = 0
		l.pixel_size = 0.0016
		l.width = 280
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		# a picture light over it
		_slab(Vector3(mid - 0.5, cy + pocket.y / 2.0 + 0.4, z - side * 0.06), Vector3(mid + 0.5, cy + pocket.y / 2.0 + 0.45, z - side * 0.2), _mat(Color(0.7, 0.6, 0.4), 0.3, 0.8))
	# calm, even light: ceiling panels (lit) and soft lamps under them
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.97, 0.9)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.96, 0.88)
	glow.emission_energy_multiplier = 1.4
	for k in 4:
		var x := p0 + (k + 0.5) * ROOM_P.x / 4.0
		_slab(Vector3(x - 1.2, ROOM_P.y - 0.03, ez - 1.6), Vector3(x + 1.2, ROOM_P.y, ez + 1.6), glow)
		var lamp := _lamp(Vector3(x, ROOM_P.y - 0.5, ez), Color(1.0, 0.95, 0.86), 0.55, 8.0)
		lamp.omni_attenuation = 0.8
	# the bench: a flat, backless slab of pale wood on two blocks, along the room
	var birch := _mat(Color(0.86, 0.75, 0.56), 0.6)
	_slab(Vector3(mid - 1.3, 0.4, ez - 0.25), Vector3(mid + 1.3, 0.46, ez + 0.25), birch)
	for side in [-1.0, 1.0]:
		_slab(Vector3(mid + side * 1.0 - 0.06, 0, ez - 0.2), Vector3(mid + side * 1.0 + 0.06, 0.4, ez + 0.2), birch)
	# potted plants, one in each corner
	for cx in [p0 + 0.7, p1 - 0.7]:
		for cz in [ez - hw + 0.7, ez + hw - 0.7]:
			_plant(Vector3(cx, 0, cz))


# A potted plant: a pot, soil, a few leafy clumps.
func _plant(at: Vector3) -> void:
	var pot := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.26
	c.bottom_radius = 0.2
	c.height = 0.55
	pot.mesh = c
	pot.material_override = _mat(Color(0.88, 0.86, 0.82), 0.5)
	pot.position = at + Vector3(0, 0.275, 0)
	pot.layers = LAYER
	add_child(pot)
	var leaf := _mat(Color(0.16, 0.36, 0.14), 0.8)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(at.x * 10.0 + at.z * 7.0)
	for k in 7:
		var b := MeshInstance3D.new()
		var sp := SphereMesh.new()
		var r := rng.randf_range(0.18, 0.3)
		sp.radius = r
		sp.height = r * rng.randf_range(1.6, 2.6)
		b.mesh = sp
		b.material_override = leaf
		var ang := k * TAU / 7.0 + rng.randf() * 0.5
		var out := 0.0 if k == 0 else rng.randf_range(0.12, 0.26)
		b.position = at + Vector3(cos(ang) * out, 0.75 + rng.randf_range(0.0, 0.55) + (0.35 if k == 0 else 0.0), sin(ang) * out)
		b.rotation = Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3))
		b.layers = LAYER
		add_child(b)


# The Gridrunner++ room: the screen on the wall ahead, 16:9, its sides shut (portrait) until the game starts.
func _build_grid_room() -> void:
	var wall := _mat(Color(0.06, 0.06, 0.08))
	_room(g0, g1, ROOM_G, wall, _mat(Color(0.05, 0.05, 0.06), 0.25, 0.2), wall, g0 + CATWALK_DOOR)   # (its south door: the catwalk, room6.gd)
	_wall_x(g1, ez - ROOM_G.z / 2.0 - WALL, ez + ROOM_G.z / 2.0 + WALL, ROOM_G.y, wall, false)
	var sy := GRID_Y
	var face := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = GRID_SCREEN
	face.mesh = q
	face.position = Vector3(g1 - 0.02, sy, ez)
	face.rotation.y = -PI / 2.0
	face.layers = LAYER
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.03, 0.06, 0.05)
	face.material_override = m
	add_child(face)
	_screen(2, face.position, -PI / 2.0, GRID_SCREEN, m)
	_label("GRIDRUNNER++  -  Frogacuda's enhanced port", Vector3(g1 - 0.05, sy - GRID_SCREEN.y / 2.0 - 0.35, ez), -PI / 2.0, 64)
	var band := GRID_SCREEN.y * 3.0 / 4.0   # (portrait: the middle 3:4 - Gridrunner++'s own upright picture, 720 x 960)
	var leaf := (GRID_SCREEN.x - band) / 2.0
	var shut := _mat(Color(0.1, 0.1, 0.12), 0.5, 0.4)
	for k in 2:
		var side := -1.0 if k == 0 else 1.0
		var s := _slab(Vector3(-0.05, -GRID_SCREEN.y / 2.0 - 0.1, -leaf / 2.0), Vector3(0.05, GRID_SCREEN.y / 2.0 + 0.1, leaf / 2.0), shut)
		s.position = Vector3(g1 - 0.12, sy, ez + side * (band / 2.0 + leaf / 2.0))
		shutters.append(s)
	_lamp(Vector3(g1 - 4.0, 5.5, ez), Color(0.5, 0.9, 0.6), 0.6, 10.0)
	_lamp(Vector3(g0 + 2.0, 3.0, ez), Color(0.7, 0.7, 0.8), 0.3, 6.0)
	_between_the_consoles()


# The Gridrunner++ room's north side (on the left coming in; owner 2026-12-16: "a section about the Pocket PC and
# Llamasoft's struggles in this period"): panels along the north wall, a NUON player and a Pocket PC on plinths before
# them. The words: from the collection's own notes (catalogue.cpp, NOTES.md) - BETWEEN's text, to be the owner's.
const BETWEEN_TITLE := "BETWEEN THE CONSOLES   2000 - 2005"
const BETWEEN := [
	["NUON, 2000", "VM Labs' NUON chip went inside DVD players. Llamasoft made two things for it: VLM-2, the light synth that played along with your CDs, and Tempest 3000. Few games were ever made for it."],
	["THE POCKET PC", "Then a handheld: a 240 x 320 colour screen in your pocket. Jeff wrote a thin layer for it, the Llamasoft Virtual Machine, and two games on top of it: Deflex and Hover Bovver 2: Grand Theft Flymo."],
	["AND THE PC, 2002", "Both came to the PC the same year, in a small window: the Pocket PC's screen, doubled. Jeff gives them away now. In the room behind you they run whole."],
	["GRIDRUNNER++, 2002", "Built on the same framework, but too slow for the Pocket PC: Gridrunner++ was finished for the PC alone. On the wall ahead, in Frogacuda's enhanced port."],
	["WHAT CAME NEXT", "Neon, the light synth in the Xbox 360's dashboard (2005); then Space Giraffe (Xbox 360, 2007). Across the catwalk."],
]


func _between_the_consoles() -> void:
	var wz := ez - ROOM_G.z / 2.0           # (the north wall's face)
	var board := _mat(Color(0.3, 0.31, 0.34), 0.8)
	var n := BETWEEN.size()
	var x0 := g0 + 1.4
	var step := (ROOM_G.x - 2.8 - 1.0) / float(n - 1)   # (the last clear of the screen's wall)
	var title := _label(BETWEEN_TITLE, Vector3(x0 + step * (n - 1) / 2.0, 2.75, wz + 0.03), 0.0, 56)
	title.modulate = Color(0.85, 0.88, 0.95)
	for i in n:
		var x := x0 + step * i
		_slab(Vector3(x - 0.8, 0.95, wz), Vector3(x + 0.8, 2.25, wz + 0.04), board)
		var head := _label(BETWEEN[i][0], Vector3(x, 2.08, wz + 0.05), 0.0, 30)
		head.modulate = Color(0.6, 0.95, 0.7)
		var body := _label(BETWEEN[i][1], Vector3(x - 0.7, 1.92, wz + 0.05), 0.0, 22)   # (a wrapped Label3D: its box starts at its position)
		body.width = 560
		body.autowrap_mode = TextServer.AUTOWRAP_WORD
		body.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		body.pixel_size = 0.0025
		body.modulate = Color(0.85, 0.85, 0.88)
		var spot := _lamp(Vector3(x, 2.9, wz + 0.9), Color(0.95, 0.95, 1.0), 0.7, 2.8)
		spot.omni_attenuation = 1.6
	# the plinths: a NUON DVD player, a Pocket PC on its stand
	var plinth := _mat(Color(0.85, 0.85, 0.83), 0.7)
	var black := _mat(Color(0.05, 0.05, 0.06), 0.4)
	var silver := _mat(Color(0.6, 0.62, 0.65), 0.35, 0.6)
	for k in 2:
		var at := Vector3(x0 + step * (0.5 + k), 0, wz + 1.6)
		_slab(at + Vector3(-0.3, 0, -0.3), at + Vector3(0.3, 1.0, 0.3), plinth)
		if k == 0:   # (a DVD player)
			_slab(at + Vector3(-0.22, 1.0, -0.15), at + Vector3(0.22, 1.07, 0.15), black)
			_slab(at + Vector3(0.05, 1.03, 0.15), at + Vector3(0.17, 1.05, 0.152), _mat(Color(0.2, 0.6, 1.0), 0.3))
			_label("NUON DVD PLAYER", at + Vector3(0, 0.9, 0.305), 0.0, 20).modulate = Color(0.2, 0.2, 0.22)
		else:        # (a Pocket PC, leaning back on a stand, its screen lit)
			var dev := Node3D.new()
			dev.position = at + Vector3(0, 1.0, 0)
			dev.rotation.x = -1.0
			add_child(dev)
			if not _pocket_pc(dev):
				var body := _slab(Vector3(-0.042, 0, -0.012), Vector3(0.042, 0.135, 0.0), silver)
				body.reparent(dev, false)
				var scr := _slab(Vector3(-0.031, 0.04, 0.0), Vector3(0.031, 0.123, 0.002), _mat(Color(0.25, 0.4, 0.55), 0.2))
				scr.reparent(dev, false)
			_label("POCKET PC", at + Vector3(0, 0.9, 0.305), 0.0, 20).modulate = Color(0.2, 0.2, 0.22)


# THE POCKET PC (owner 2026-12-17: "I've also downloaded a PocketPC model"): tomkranis's "KPK" (Sketchfab, CC BY
# 4.0: res/credits.txt), made ready by tools/museum/cab_models.py pocketpc. An iPAQ's size (84 mm wide), its foot at
# the stand's, its back on it; on its screen Deflex - the long room's own (its still, or live while it plays: the
# same material). False where the model is missing (the block-out then).
const POCKET_MODEL := "Museum/models/pocketpc/museum/kpk_3d_models_of_high_class.glb"
const POCKET_W := 0.084


func _pocket_pc(dev: Node3D) -> bool:
	var path := root.path_join(POCKET_MODEL)
	if not FileAccess.file_exists(path): return false
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(path, state) != OK: return false
	var made := doc.generate_scene(state) as Node3D
	if made == null: return false
	# (the model: 20 wide, its foot at y = -10, its back at z = -0.9, its front 2.76 - the screen at z = 0.81)
	var k := POCKET_W / 20.0
	made.scale = Vector3(k, k, k)
	made.position = Vector3(0, 10.0 * k, -2.761 * k)
	dev.add_child(made)
	for n in made.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		mi.layers = LAYER
		if games.size() > 0 and games[0].has("mat") and mi.get_aabb().size.z < 0.01:   # (the screen: a flat quad)
			mi.material_override = games[0]["mat"]
	return true


# ------------------------------------------------------------------------------------------------------- where

func stair_y(x: float) -> float:
	return top - clampf((x - dn0) / run * rise, 0.0, top)


func _in_stairs(p: Vector3) -> bool:
	return absf(p.z - ez) < hz + 0.1 and p.x >= dn0 - 0.3 and p.x <= dn1 + 0.3


# Feet on the down stairs' slope (not on the plain over them, nor below).
func on_stairs(p: Vector3) -> bool:
	return _in_stairs(p) and absf(p.y - stair_y(p.x)) < 0.6


# Which part of the museum (main.gd Zone) a place is in, or -1: none of these. The stairs' upper half is still the
# Tempest Zone's (its sky is above); the ground-level rooms only at ground level (the plain lies over them).
func zone_at(p: Vector3) -> int:
	if on_stairs(p): return TUBE if p.y < top * 0.5 else -1
	if p.y > 1.2: return -1
	if absf(p.z - ez) > 8.0: return -1
	if p.x >= dn1 and p.x < r1 + WALL / 2.0 and absf(p.z - ez) < ROOM_T.z / 2.0 + 0.3: return TUBE
	if p.x >= r1 + WALL / 2.0 and p.x < p1 + WALL / 2.0 and absf(p.z - ez) < ROOM_P.z / 2.0 + 0.3: return POCKET
	if p.x >= p1 + WALL / 2.0 and p.x < g1 + 0.5 and absf(p.z - ez) < ROOM_G.z / 2.0 + 0.3: return GRID
	return -1


func allowed(p: Vector3) -> bool:
	var dz := absf(p.z - ez)
	if on_stairs(p) and dz < hz - 0.3: return true
	if p.y > 1.2: return false
	if p.x >= dn1 - 0.1 and p.x <= tx0 + 0.3 and dz < hz - 0.3: return true                         # the landing
	if p.x >= tx0 and p.x <= tx1 - 0.3 and dz < floor_half - 0.45: return true                         # the tunnel
	if dz < DOOR.x / 2.0 - 0.3 and absf(p.x - r1 - WALL / 2.0) < 0.6: return true   # the long room's doorway
	if dz < grid_door().x / 2.0 - 0.3 and absf(p.x - p1 - WALL / 2.0) < 0.6: return true             # (Gridrunner++'s, tall)
	if p.x > p0 + 0.3 and p.x < p1 - 0.3 and dz < ROOM_P.z / 2.0 - 0.4:                               # the long room
		var lm := (p0 + p1) / 2.0
		if absf(p.x - lm) < 1.6 and dz < 0.55: return false                                            # (the bench)
		if (p.x < p0 + 1.3 or p.x > p1 - 1.3) and dz > ROOM_P.z / 2.0 - 1.3: return false              # (the plants)
		return true
	if p.x > g0 + 0.3 and p.x < g1 - 0.6 and dz < ROOM_G.z / 2.0 - 0.4:                               # Gridrunner++'s
		var pz := ez - ROOM_G.z / 2.0 + 1.6
		var px := g0 + 1.4
		var st := (ROOM_G.x - 3.8) / float(BETWEEN.size() - 1)
		for k in 2:
			if absf(p.x - (px + st * (0.5 + k))) < 0.65 and absf(p.z - pz) < 0.65: return false       # (the plinths)
		return true
	if absf(p.x - g0 - CATWALK_DOOR) < DOOR.x / 2.0 - 0.3 and p.z > ez and p.z <= ez + ROOM_G.z / 2.0 + WALL + 0.05: return true   # (its south door: room6.gd's catwalk beyond)
	return false


# The feet's height on the stairs (main.gd: in place of room4.gd floor_y there) - never more than a step a frame.
func floor_y(p: Vector3) -> float:
	var y := stair_y(p.x)
	if absf(y - p.y) > 0.5: return p.y
	return y


# A light's part (main.gd _light_part): where it is.
func light_part(l: Node3D) -> int:
	var at := l.global_position
	if _in_stairs(at): return TUBE
	var z := zone_at(Vector3(at.x, 0, at.z))
	return z if z >= 0 else TUBE


func busy() -> bool:
	return played >= 0 or vlm_played


# A game played: the view before its screen, the screen ~90% of the view (its height, or its width in a narrow view).
func pose() -> Array:
	if vlm_played: return vlm_pose
	if played < 0: return [main.player_pos + Vector3(0, main.EYE, 0), main.yaw, main.pitch]
	var g := games[played]
	var size: Vector2 = g["size"]
	if played == 2: size = GRID_SCREEN   # (Gridrunner++: its whole 16:9 once its sides are out)
	var cam: Camera3D = main.camera
	var t := tan(deg_to_rad(cam.fov) / 2.0)
	var vs: Vector2 = main.get_viewport().get_visible_rect().size
	var aspect := vs.x / maxf(1.0, vs.y)
	var d := maxf(size.y / (2.0 * 0.9 * t), size.x / (2.0 * 0.9 * t * aspect))
	var yaw: float = g["yaw"]
	return [(g["at"] as Vector3) + Vector3(sin(yaw), 0, cos(yaw)) * d, yaw, 0.0]


func use(p: Vector3, _yaw: float, _pitch: float) -> bool:
	if not visible or busy(): return false
	if near_game >= 0:
		var g := games[near_game]
		if not g["ok"] or (g["ex"] as Exhibit).asleep: return false
		_play(near_game)
		return true
	if near_walls and not vlm2.asleep:
		vlm_played = true
		vlm_pose = [main.player_pos + Vector3(0, main.EYE, 0), main.yaw, main.pitch]
		return true
	return false


# R3 (Tab) while a game's played (main.gd): nothing here now (Tempest 3000's views went up with it - station.gd).
func next_view() -> void:
	pass


func put_down() -> void:
	if played >= 0: _play(-1)
	if vlm_played: vlm_played = false


# Play games[i] (-1: stop - back where the visitor stood).
func _play(i: int) -> void:
	if i >= 0:
		stand_at = main.player_pos
		stand_yaw = main.yaw
	played = i
	grid_open = i == 2   # (Gridrunner++: its sides out while it's played - the 16:9)
	if i < 0:
		main.player_pos = stand_at
		main.yaw = stand_yaw
		main.pitch = 0.0
	main._begin_move(1.2)


# ------------------------------------------------------------------------------------------------- every frame

# zone: the visitor's part (main.gd); fade_: each of TUBE, POCKET, GRID's sound level.
func update(delta: float, p: Vector3, pad: Array, hz_: float, zone: int, fade_: Array) -> void:
	frames += 1
	fades = fade_
	_tests()
	var mine := zone == TUBE or zone == POCKET or zone == GRID or zone == 3 or zone == 7   # (3: the Tempest Zone - the stairs' top; 7: room6.gd's catwalk - its door looks back)
	visible = mine
	# the tunnel's programs: on while its part is (or fading out)
	var tube_on: bool = zone == TUBE or fades[0] > 0.0
	if tube_on:
		if vlm2.asleep: vlm2.wake()
	elif not vlm2.asleep:
		vlm2.sleep()
		vlm_played = false
	var buttons: int = pad[0]
	if main.tries.has("vlmstep") and vlm_played and frames >= 400 and frames % 60 < 6: buttons |= 1 << 14   # (tests: D-pad right every half second)
	if main.tries.has("vlmstep") and frames >= 400 and frames % 60 == 30: print("vlmstep: frame %d effect %d" % [frames, vlm_effect])
	if not vlm2.asleep:
		vlm2.poll()
		vlm2.send_tick(buttons if vlm_played else 0, pad[1] if vlm_played else [0, 0, 0, 0, 0, 0], vlm_played, hz_)
		vlm2.take(vlm_played)
		if vlm2.state.size() >= 12 and vlm2.state.slice(0, 4).get_string_from_ascii() == "VLM2":
			var e := vlm2.state.decode_s32(4)
			vlm_beat = vlm2.state.decode_s32(8)
			if e != vlm_effect and vlm_played: main._say("VLM2: Effect %d" % e, 2.5)
			vlm_effect = e
		if vlm2.pic_w > 0: wall_mat.set_shader_parameter("gain", 1.0)
		if frames % 6 == 0 and vlm2.picture_image != null and vlm2.pic_w > 0: _tint()
	# the games: each on only while the visitor is in its part (owner 2026-12-16: "as soon as we leave a room those games
	# should stop"; silent but while played, so no fade to wait for)
	for i in games.size():
		var g := games[i]
		var ex: Exhibit = g["ex"]
		var fade: float = fades[int(g["part"]) - TUBE]
		var on: bool = g["ok"] and zone == int(g["part"])
		if on and ex.asleep: ex.wake()
		elif not on and not ex.asleep:
			ex.sleep()
			if played == i: _play(-1)
		if ex.asleep:
			if g.has("shot"): _show_shot(g, true)
			continue
		var this_one := played == i
		ex.poll()
		ex.volume = int(255.0 * fade) if this_one else 0
		ex.send_tick(buttons if this_one else 0, pad[1] if this_one else [0, 0, 0, 0, 0, 0], this_one, hz_)
		if ex.lost:
			ex.lost = false
			if this_one: _play(-1)
		ex.take(this_one)
		if g.has("shot") and ex.taken == 0: _show_shot(g, true)
		elif ex.pic_w > 0:
			_show_shot(g, false)
			if ex.taken >= SHOT_AFTER and not g.has("shot") and g.has("shot_file"): _save_shot(g, ex)
	for l in tube_lamps:
		l.light_color = tint
		l.light_energy = lerpf(l.light_energy, 0.4 + 1.6 * tint.get_luminance() if vlm2.pic_w > 0 else 0.0, minf(1.0, delta * 4.0))
	# the tune: in along the tunnel
	if music != null:
		var want := 0.0
		if zone == TUBE and p.y < 1.2: want = lerpf(0.05, 1.0, smoothstep(tx0, tx0 + TUBE_L * 0.8, p.x))
		want *= fades[0]
		var now := db_to_linear(music.volume_db) if music.playing else 0.0
		now = move_toward(now, want, delta * 0.4)
		if want > 0.001 and not music.playing:
			music.volume_db = -80.0
			music.play()
		music.volume_db = linear_to_db(maxf(now, 0.0001))
		if want <= 0.001 and now <= 0.001 and music.playing: music.stop()
	# Gridrunner++'s sides: out when started (the 16:9), in again
	shutter_k = move_toward(shutter_k, 1.0 if grid_open else 0.0, delta / 1.6)
	var k := smoothstep(0.0, 1.0, shutter_k)
	var band := GRID_SCREEN.y * 3.0 / 4.0
	var leaf := (GRID_SCREEN.x - band) / 2.0
	for i in shutters.size():
		var side := -1.0 if i == 0 else 1.0
		shutters[i].position.z = ez + side * (band / 2.0 + leaf / 2.0 + k * leaf)
	near_game = -1
	var best := 1e9
	for i in games.size():
		var g := games[i]
		if zone != int(g["part"]) or not g.has("at"): continue
		var reach: float = [3.2, 3.2, 7.0][i]
		var d := Vector2(p.x - (g["at"] as Vector3).x, p.z - (g["at"] as Vector3).z).length()
		if d < reach and d < best:
			best = d
			near_game = i
	near_walls = zone == TUBE and p.x > tx0 and p.x < tx1 and p.y < 1.2
	prompt = ""
	if vlm_played: prompt = "VLM2: Effect %d   (beat detection: %s)      D-pad left / right: the effect -1 / +1, up / down: -10 / +10      Back (Backspace): its menu      Click the left stick (E): stop" % [vlm_effect, ["off", "RAQ 1", "RAQ 2"][clampi(vlm_beat, 0, 2)]]
	elif played >= 0: prompt = "%s      Click the left stick (E): back" % games[played]["name"]
	elif near_game >= 0:
		var g := games[near_game]
		if not g["ok"]: prompt = "%s: not here yet - %s" % [g["name"], g["missing"]]
		elif (g["ex"] as Exhibit).pic_w <= 0: prompt = "%s: starting..." % g["name"]
		else: prompt = "%s      A (E, or a click): play it" % g["name"]
	elif near_walls: prompt = "VLM2 on the walls: Effect %d      A (E, or a click): play it" % vlm_effect


const SHOT_AFTER := 900                # pictures in (Deflex / HB2 ~33 a second: ~27 s; past their title screens)


# A game's screen: its still (on), or its live picture.
func _show_shot(g: Dictionary, on: bool) -> void:
	var m: StandardMaterial3D = g["mat"]
	var want: Texture2D = g["shot"] if on and g.has("shot") else (g["ex"] as Exhibit).picture
	if m.albedo_texture != want: m.albedo_texture = want
	m.albedo_color = Color(1, 1, 1)


func _save_shot(g: Dictionary, ex: Exhibit) -> void:
	var img: Image = ex.picture_image.duplicate()
	DirAccess.make_dir_recursive_absolute((g["shot_file"] as String).get_base_dir())
	if img.save_png(g["shot_file"]) == OK:
		g["shot"] = ImageTexture.create_from_image(img)
		print("room 5: %s's still saved" % g["name"])


# The tunnel's light: the VLM2 picture's colour, a few points of it.
func _tint() -> void:
	var img: Image = vlm2.picture_image
	var sum := Vector3.ZERO
	var n := 0
	for i in 5:
		for j in 4:
			var c := img.get_pixel(int((i + 0.5) * img.get_width() / 5.0), int((j + 0.5) * img.get_height() / 4.0))
			sum += Vector3(c.r, c.g, c.b)
			n += 1
	var c := Color(sum.x / n, sum.y / n, sum.z / n)
	var m := maxf(c.r, maxf(c.g, c.b))
	if m > 0.02: c = c / m   # (its hue, full: the brightness is the lamps' energy)
	tint = tint.lerp(c, 0.3)


func _tests() -> void:
	for i in games.size():   # (tests: --x=play0 .. play2 - that game played at frame 400 (warp to its room first))
		if main.tries.has("play%d" % i) and frames == 400: _play(i)
	if main.tries.has("gridopen") and frames == 300: grid_open = true
	if main.tries.has("vlmplay") and frames == 300:   # (tests: the VLM2 played, the effect stepped on by the museum's pad)
		near_walls = true
		use(main.player_pos, 0.0, 0.0)
	if main.tries.has("vlmplay") and frames == 700: print("vlmplay: played %s, the overlay: %s" % [str(vlm_played), prompt])
	if main.tries.has("descend") and frames >= 300 and main.player_pos.x < r0 + 2.0:   # (tests: down the stairs and along the tunnel at a walk)
		main.player_pos.x += 0.025
		main.player_pos.z = ez
		if on_stairs(main.player_pos): main.player_pos.y = floor_y(main.player_pos)
		main.yaw = -PI / 2.0
		if frames % 120 == 0: print("descend: x %.1f y %.2f  zone %d  music %s  tunnel VLM2 %s" % [main.player_pos.x - dn0, main.player_pos.y, main.zone, "%.0f dB" % music.volume_db if music != null and music.playing else "quiet", "on" if not vlm2.asleep else "off"])
	if main.tries.has("vlm2shot") and frames % 150 == 0 and vlm2.picture_image != null and vlm2.pic_w > 0:   # (tests: the VLM2's own picture)
		vlm2.picture_image.save_png(main.userdata.path_join("vlm2_%d.png" % frames))


func close() -> void:
	vlm2.close()
	for g in games: (g["ex"] as Exhibit).close()


func state_text() -> String:
	var parts := []
	for i in games.size():
		var ex: Exhibit = games[i]["ex"]
		parts.append("%s %s%s" % [games[i]["name"], "off" if ex.asleep else "on, %d pictures" % ex.taken, " (played)" if played == i else ""])
	return "room 5: the tunnel's VLM2 %s   %s   music %s" % ["off" if vlm2.asleep else "on, %d pictures" % vlm2.taken,
		"   ".join(parts), "none" if music == null else ("%.0f dB" % music.volume_db if music.playing else "quiet")]
