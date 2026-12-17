# THE WAY DOWN (owner 2026-12-16; a block-out): from the Tempest Zone's plain, 6 ft behind the Jaguar's TV, a second
# flight of stairs goes down through the floor - the same height and length as the climb, mirroring it. At its foot a
# tube tunnel (a flat floor, round walls) whose walls play VLM2 live (TUBE_EFFECT - the owner asked for "scene 91"; the lurid
# yellow and green pattern, repeating along it; tunnel_wall.gdshader), its floor shiny with their colours (SSR). Tempest
# 3000's music fades in along it (Museum\audio\t3k, tools/museum/t3k_music.py: the owner's own disc's tracks). At its
# end a small cosy room: a DVD player and a 16:9 TV a little bigger than the Jaguar's - Tempest 3000 (t3k.exe) in its
# attract mode, silent; A to play it (the view before the TV, filling it). Its other door: a long room, 2:5, the
# doors at its narrow ends, Pocket PC Deflex and Hover Bovver 2 in the middle of its long walls. Then the Gridrunner++
# room: the game on the wall ahead as one comes in, in portrait - started, the sides slide out to the full 16:9 of
# Frogacuda's enhanced port.
#
# Three parts of the museum (main.gd Zone TUBE: the stairs' lower half, the tunnel and the T3K room; POCKET; GRID),
# each on only while the visitor is in it. All at ground level east of the stairs' foot, clear of the hall and the
# second room (main.gd --x=zonemap).
#
# NOT YET (the block-out's placeholders): Deflex and Hover Bovver 2 (pcvm: our ptc.dll would send the museum its
# pictures) and Gridrunner++ (grpp_enhanced.exe) have no museum link yet - their screens are labelled, and A at the
# Gridrunner++ wall slides its sides to show the shape. Tests: --x=warp10 .. (main.gd warp_places), tube, t3kplay.
extends Node3D

const Exhibit := preload("res://exhibit.gd")
const Geom := preload("res://geom.gd")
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
var r0 := 0.0                        # the T3K room's west and east walls
var r1 := 0.0
var p0 := 0.0                        # the long room's
var p1 := 0.0
var g0 := 0.0                        # the Gridrunner++ room's
var g1 := 0.0
var tv_at := Vector3.ZERO            # the T3K TV's glass, its middle
var vlm2: Exhibit
var t3k: Exhibit
var wall_mat: ShaderMaterial
var tv_mat: StandardMaterial3D
# The disc going in (A in the T3K room): load_t seconds into it (-1: not), the visitor's view when it began
const LOAD_SECONDS := 2.6
var load_t := -1.0
var load_disc: Node3D
var load_from := Transform3D.IDENTITY
var tray: MeshInstance3D
var tray_in := Vector3.ZERO           # the tray's middle, in
var disc_in := false                  # the disc is in: Tempest 3000 runs (owner 2026-12-16: only once it has gone in -
                                      # till then the TV shows the player's blue standby); out again on leaving the part
const STANDBY := Color(0.03, 0.06, 0.32)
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
var room_lamps: Array[OmniLight3D] = []
var room_lamp_energy: Array[float] = []
var game_lamps: Array[OmniLight3D] = []
var game_light: Array[Color] = []     # each third's light now (eased)
var game_light_next := 0.0
var room_k := 1.0                     # the room's lamps' level
# Tempest 3000's views, R3 (Tab) while it's played (owner 2026-12-16; as Space Giraffe's): [name, the screen's share of
# the view's width - or, 0, from a seat: its eye's height and its z from the room's middle]
const T3K_VIEWS := [["the screen", 0.9], ["the screen, the room around it", 0.68], ["the sofa", 0.0, 1.1, 2.0], ["the rug", 0.0, 0.85, 0.25]]
var t3k_view := 0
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
	tx1 = tx0 + TUBE_L
	floor_half = sqrt(TUBE_R * TUBE_R - TUBE_CY * TUBE_CY)
	r0 = tx1
	r1 = r0 + ROOM_T.x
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
	t3k = Exhibit.new("t3k", port + 1, ud.path_join("room5_t3k"))
	t3k.program = "tempest/t3k.exe"
	t3k.program_args = PackedStringArray(["--winsize=1280x720"])
	t3k.asleep = true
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
	games.push_front({"name": "Tempest 3000", "ex": t3k, "part": TUBE, "ok": true, "missing": ""})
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
	_build_t3k_room()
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
	for k in 3:
		var i := 8 + k * 12
		_lamp(Vector3(dn0 + i * run, top - i * rise + 1.6, ez), [Color(0.5, 0.25, 0.95), Color(0.45, 0.5, 0.6), Color(0.6, 0.8, 0.2)][k], [0.1, 0.12, 0.3][k], 5.0)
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
	var along := int(ceilf(TUBE_L))
	for i in along:
		var xa := float(i) * TUBE_L / along
		var xb := float(i + 1) * TUBE_L / along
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
	# its light: from the walls' colours (update: tint), along its top
	for k in 5:
		tube_lamps.append(_lamp(Vector3(tx0 + (k + 0.5) * TUBE_L / 5.0, TUBE_CY + TUBE_R - 0.5, ez), Color(0.6, 0.8, 0.2), 0.0, 7.0))


# The T3K room (owner 2026-12-16: "a 2000 makeover"): a big widescreen CRT on an AV stand, the DVD player on its shelf
# underneath; a sofa on a rug; a shelf of DVDs and CDs and a CD tower, some discs lying about out of their cases; a
# side table by the sofa with Edge magazine and Tempest 3000's DVD case. A: the disc flies up in front of the
# visitor, lands in the tray and slides in (LOAD_SECONDS), then the game is played.
func _build_t3k_room() -> void:
	var wall := _mat(Color(0.32, 0.22, 0.16))
	var wood := _mat(Color(0.22, 0.13, 0.07), 0.6)
	_room(r0 + WALL, r1, ROOM_T, wall, wood, _mat(Color(0.3, 0.27, 0.24)))
	# one wall between the tunnel and the room (as high as the tunnel), one to the long room (as high as it)
	_wall_x(r0, ez - ROOM_T.z / 2.0 - WALL, ez + ROOM_T.z / 2.0 + WALL, TUBE_CY + TUBE_R + 0.2, wall)
	_wall_x(r1, ez - ROOM_P.z / 2.0 - WALL, ez + ROOM_P.z / 2.0 + WALL, ROOM_P.y, wall)
	var mid := (r0 + WALL + r1) / 2.0
	var back := ez - ROOM_T.z / 2.0
	_slab(Vector3(mid - 1.2, 0, ez - 1.0), Vector3(mid + 1.2, 0.015, ez + 1.0), _mat(Color(0.35, 0.12, 0.1)))   # the rug
	var sofa := _mat(Color(0.2, 0.25, 0.32), 0.95)
	_slab(Vector3(mid - 1.0, 0, ez + 1.6), Vector3(mid + 1.0, 0.42, ez + 2.4), sofa)
	_slab(Vector3(mid - 1.0, 0.42, ez + 2.15), Vector3(mid + 1.0, 0.85, ez + 2.45), sofa)
	_slab(Vector3(mid - 1.15, 0, ez + 1.6), Vector3(mid - 1.0, 0.6, ez + 2.45), sofa)   # (its arms)
	_slab(Vector3(mid + 1.0, 0, ez + 1.6), Vector3(mid + 1.15, 0.6, ez + 2.45), sofa)
	# the AV stand: black ash, a top, a shelf low down, two sides
	var ash := _mat(Color(0.05, 0.045, 0.045), 0.5)
	var sd := Vector2(back + 0.03, back + 0.7)    # (its depth: z)
	_slab(Vector3(mid - 0.65, 0.52, sd.x), Vector3(mid + 0.65, 0.56, sd.y), ash)
	_slab(Vector3(mid - 0.65, 0.06, sd.x), Vector3(mid + 0.65, 0.09, sd.y), ash)
	_slab(Vector3(mid - 0.65, 0, sd.x), Vector3(mid - 0.61, 0.52, sd.y), ash)
	_slab(Vector3(mid + 0.61, 0, sd.x), Vector3(mid + 0.65, 0.52, sd.y), ash)
	# the DVD player on the shelf: silver, a display, the tray (slides out toward the room)
	var silver := _mat(Color(0.55, 0.56, 0.58), 0.35, 0.6)
	var pf := sd.y - 0.08                         # (its front)
	_slab(Vector3(mid - 0.215, 0.09, pf - 0.3), Vector3(mid + 0.215, 0.17, pf), silver)
	_slab(Vector3(mid + 0.06, 0.12, pf), Vector3(mid + 0.18, 0.14, pf + 0.002), _mat(Color(0.1, 0.5, 0.9), 0.3))   # (the display)
	var dark := _mat(Color(0.03, 0.03, 0.035), 0.3)
	_slab(Vector3(mid - 0.19, 0.145, pf), Vector3(mid + 0.02, 0.158, pf + 0.002), dark)   # (the tray's slot)
	tray_in = Vector3(mid - 0.085, 0.151, pf - 0.12)
	tray = _slab(tray_in + Vector3(-0.1, -0.005, -0.12), tray_in + Vector3(0.1, 0.005, 0.12), dark)
	# the CRT: a deep body, its back tapered; the glass at tv_at
	var plastic := _mat(Color(0.07, 0.07, 0.075), 0.55)
	var by := 0.56                                # (it stands on the top)
	var bh := T3K_TV.y + 0.2
	_slab(Vector3(mid - T3K_TV.x / 2.0 - 0.1, by, back + 0.33), Vector3(mid + T3K_TV.x / 2.0 + 0.1, by + bh, sd.y - 0.02), plastic)
	_slab(Vector3(mid - T3K_TV.x / 2.0 + 0.05, by + 0.05, back + 0.06), Vector3(mid + T3K_TV.x / 2.0 - 0.05, by + bh - 0.06, back + 0.34), plastic)
	_slab(Vector3(mid - 0.3, by + 0.02, sd.y - 0.02), Vector3(mid + 0.3, by + 0.06, sd.y - 0.01), _mat(Color(0.5, 0.5, 0.52), 0.4, 0.5))   # (its silver strip)
	tv_at = Vector3(mid, by + 0.12 + T3K_TV.y / 2.0, sd.y - 0.012)
	var glass := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = T3K_TV
	glass.mesh = q
	glass.position = tv_at + Vector3(0, 0, 0.004)
	glass.layers = LAYER
	tv_mat = StandardMaterial3D.new()
	tv_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tv_mat.albedo_texture = t3k.picture
	tv_mat.albedo_color = Color(0, 0, 0)
	glass.material_override = tv_mat
	add_child(glass)
	_screen(0, glass.position, 0.0, T3K_TV, tv_mat)
	# the shelf of DVDs and CDs (right of the TV), a CD tower (left), discs lying about
	_slab(Vector3(mid + 0.95, 0, back + 0.02), Vector3(mid + 2.05, 1.62, back + 0.04), wood)   # (its back)
	for k in 5:
		_slab(Vector3(mid + 0.95, k * 0.38 + 0.02, back + 0.02), Vector3(mid + 2.05, k * 0.38 + 0.05, back + 0.34), wood)
	_slab(Vector3(mid + 0.93, 0, back + 0.02), Vector3(mid + 0.96, 1.62, back + 0.34), wood)
	_slab(Vector3(mid + 2.04, 0, back + 0.02), Vector3(mid + 2.07, 1.62, back + 0.34), wood)
	_slab(Vector3(mid - 1.75, 0, back + 0.05), Vector3(mid - 1.35, 1.15, back + 0.07), wood)   # (the tower's back)
	_slab(Vector3(mid - 1.75, 0, back + 0.05), Vector3(mid - 1.72, 1.15, back + 0.22), wood)
	_slab(Vector3(mid - 1.38, 0, back + 0.05), Vector3(mid - 1.35, 1.15, back + 0.22), wood)
	_cases(mid, back)
	# the side table by the sofa: Edge, Tempest 3000's case, a disc
	var tx := mid - 1.5
	var tz := ez + 1.95
	_slab(Vector3(tx - 0.25, 0.47, tz - 0.25), Vector3(tx + 0.25, 0.5, tz + 0.25), wood)
	_slab(Vector3(tx - 0.03, 0, tz - 0.03), Vector3(tx + 0.03, 0.47, tz + 0.03), wood)
	_slab(Vector3(tx - 0.18, 0, tz - 0.18), Vector3(tx + 0.18, 0.02, tz + 0.18), wood)
	var mag := _slab(Vector3(-0.115, 0, -0.15), Vector3(0.115, 0.004, 0.15), _mat(Color(0.75, 0.74, 0.7), 0.7))
	mag.position = Vector3(tx - 0.02, 0.502, tz + 0.04)
	mag.rotation.y = 0.35
	var top := _slab(Vector3(-0.115, 0, -0.15), Vector3(0.115, 0.004, 0.15), _mat(Color(0.08, 0.08, 0.09), 0.6))
	top.position = Vector3(tx + 0.03, 0.506, tz + 0.02)
	top.rotation.y = 0.1
	var edge := _label("EDGE", Vector3.ZERO, 0.0, 64)
	edge.reparent(top, false)
	edge.position = Vector3(0, 0.0025, -0.1)
	edge.rotation = Vector3(-PI / 2.0, 0, 0)
	edge.pixel_size = 0.0011
	edge.modulate = Color(0.9, 0.15, 0.12)
	edge.outline_size = 0
	var case_ := _dvd_case(Vector3(tx + 0.08, 0.512, tz - 0.12), -0.4, true)
	case_.rotation.x = 0.0
	_disc(Vector3(tx - 0.16, 0.502, tz - 0.16), 0.0)
	_disc(Vector3(mid - 0.35, 0.017, ez - 0.55), 0.0)            # (on the rug)
	_disc(Vector3(mid + 0.5, 0.017, ez - 0.3), 0.0)
	_open_case(Vector3(mid + 0.15, 0.016, ez - 0.75), 0.5)
	room_lamps = [_lamp(Vector3(mid, ROOM_T.y - 0.4, ez + 0.3), Color(1.0, 0.72, 0.45), 1.2, 6.0),
		_lamp(Vector3(r1 - 0.5, 1.4, ez + 2.0), Color(1.0, 0.6, 0.35), 0.9, 3.5),    # (a lamp in the corner)
		_lamp(Vector3(mid - 1.7, 1.3, ez + 1.9), Color(1.0, 0.7, 0.45), 0.6, 2.5)]   # (a lamp over the side table)
	for l in room_lamps: room_lamp_energy.append(l.light_energy)
	_lamp(tv_at + Vector3(0, -0.5, 0.9), Color(0.4, 0.5, 1.0), 0.35, 2.5)   # (the TV's glow, on the stand and the player)
	# the game's light (owner 2026-12-16: "the room lights up with the game ... but keep it on the tv"): the picture's
	# left, middle and right thirds' colours, from just before the screen out into the room
	for k in 3:
		var l := _lamp(tv_at + Vector3((k - 1) * 0.75, 0.1, 0.55 if k == 1 else 0.35), Color(1, 1, 1), 0.0, 5.0 if k == 1 else 4.0)
		l.omni_attenuation = 1.0
		game_lamps.append(l)
		game_light.append(Color(0, 0, 0))
	# the disc that goes in (A): hidden until then
	load_disc = _disc(Vector3.ZERO, 0.0)
	load_disc.visible = false


# The shelf's and the tower's cases: one MultiMesh (each a box, its colour its spine's), a few gaps and leaners.
func _cases(mid: float, back: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2000
	var xs: Array[Transform3D] = []
	var cs: Array[Color] = []
	var spines := [Color(0.05, 0.05, 0.06), Color(0.06, 0.06, 0.08), Color(0.7, 0.7, 0.72), Color(0.15, 0.2, 0.55),
		Color(0.55, 0.1, 0.1), Color(0.1, 0.35, 0.15), Color(0.8, 0.6, 0.1), Color(0.35, 0.1, 0.4), Color(0.9, 0.9, 0.9)]
	for k in 4:   # (the shelf's rows: DVDs below, CDs above)
		var cd := k >= 2
		var size := Vector3(0.01, 0.125, 0.142) if cd else Vector3(0.014, 0.19, 0.135)
		var x := mid + 0.98
		var y := k * 0.38 + 0.05
		while x < mid + 2.0 - size.x:
			if rng.randf() < 0.04: x += rng.randf_range(0.03, 0.12)   # (a gap)
			var c: Color = spines[rng.randi() % spines.size()]
			if cd: c = c.lerp(Color(0.6, 0.65, 0.7), 0.35)
			xs.append(Transform3D(Basis.from_scale(size), Vector3(x + size.x / 2.0, y + size.y / 2.0, back + 0.05 + size.z / 2.0)))
			cs.append(c)
			x += size.x + 0.001
	for k in 7:   # (the tower: CDs lying flat in its slots)
		for n in 1:
			if rng.randf() < 0.15: continue
			var size := Vector3(0.142, 0.01, 0.125)
			xs.append(Transform3D(Basis.from_scale(size), Vector3(mid - 1.55, 0.08 + k * 0.15, back + 0.07 + 0.065)))
			cs.append((spines[rng.randi() % spines.size()] as Color).lerp(Color(0.6, 0.65, 0.7), 0.35))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var box := BoxMesh.new()
	mm.mesh = box
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
		mm.set_instance_color(i, cs[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.45
	mi.material_override = m
	mi.layers = LAYER
	add_child(mi)


# A disc (silver, its label up), lying flat at `at`.
func _disc(at: Vector3, yaw: float) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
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
	mi.layers = LAYER
	n.add_child(mi)
	# its printed face (a rim of silver left), the silver hub, the hole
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
		part.layers = LAYER
		n.add_child(part)
	add_child(n)
	return n


# A DVD case lying flat (black keep case, 135 x 190 x 14 mm); `cover`: Tempest 3000's (art/panels/t3k.png) on top.
func _dvd_case(at: Vector3, yaw: float, cover: bool) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	add_child(n)
	var body := _slab(Vector3(-0.0675, -0.007, -0.095), Vector3(0.0675, 0.007, 0.095), _mat(Color(0.03, 0.03, 0.035), 0.4))
	body.reparent(n, false)
	if cover:
		var path := root.path_join("art/panels/t3k.png")
		if FileAccess.file_exists(path):
			var img := Image.load_from_file(path)
			if img != null:
				var art := MeshInstance3D.new()
				var q := QuadMesh.new()
				q.size = Vector2(0.13, 0.185)
				art.mesh = q
				var m := StandardMaterial3D.new()
				m.albedo_texture = ImageTexture.create_from_image(img)
				m.roughness = 0.3
				art.material_override = m
				art.rotation.x = -PI / 2.0
				art.position.y = 0.0072
				art.layers = LAYER
				n.add_child(art)
	return n


# An open case on the floor (its two halves side by side, a disc in the right one).
func _open_case(at: Vector3, yaw: float) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	add_child(n)
	var black := _mat(Color(0.03, 0.03, 0.035), 0.4)
	for side in [-1.0, 1.0]:
		var h := _slab(Vector3(-0.0675, 0, -0.095), Vector3(0.0675, 0.004, 0.095), black)
		h.reparent(n, false)
		h.position = Vector3(side * 0.069, 0.002, 0)
	var d := _disc(Vector3.ZERO, 0.0)
	d.reparent(n, false)
	d.position = Vector3(0.069, 0.004, 0)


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
	if i > 0:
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
		_screen(1 + k, face.position, face.rotation.y, pocket, m)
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
	_screen(3, face.position, -PI / 2.0, GRID_SCREEN, m)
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
			var body := _slab(Vector3(-0.042, 0, -0.012), Vector3(0.042, 0.135, 0.0), silver)
			body.reparent(dev, false)
			var scr := _slab(Vector3(-0.031, 0.04, 0.0), Vector3(0.031, 0.123, 0.002), _mat(Color(0.25, 0.4, 0.55), 0.2))
			scr.reparent(dev, false)
			_label("POCKET PC", at + Vector3(0, 0.9, 0.305), 0.0, 20).modulate = Color(0.2, 0.2, 0.22)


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
	if dz < DOOR.x / 2.0 - 0.3 and (absf(p.x - r0 - WALL / 2.0) < 0.6 or absf(p.x - r1 - WALL / 2.0) < 0.6): return true   # the doorways
	if dz < grid_door().x / 2.0 - 0.3 and absf(p.x - p1 - WALL / 2.0) < 0.6: return true             # (Gridrunner++'s, tall)
	if p.x > r0 + WALL + 0.3 and p.x < r1 - 0.3 and dz < ROOM_T.z / 2.0 - 0.3:                          # the T3K room
		if p.z < tv_at.z + 0.45 and absf(p.x - tv_at.x) < 0.95: return false                            # (the stand)
		if p.z > ez + 1.35 and absf(p.x - tv_at.x) < 1.4: return false                                 # (the sofa)
		if p.z > ez + 1.4 and absf(p.x - tv_at.x + 1.5) < 0.55: return false                           # (the side table)
		if p.z < ez - ROOM_T.z / 2.0 + 0.7 and (p.x - tv_at.x > 0.6 or p.x - tv_at.x < -1.1): return false   # (the shelf, the tower)
		return true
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
	return played >= 0 or vlm_played or load_t >= 0.0


# A game played: the view before its screen, the screen ~90% of the view (its height, or its width in a narrow view).
func pose() -> Array:
	if vlm_played: return vlm_pose
	if load_t >= 0.0 and played < 0:   # (the disc going in: the eyes turned down to the tray - the player's on a low shelf)
		var eye: Vector3 = main.player_pos + Vector3(0, main.EYE, 0)
		var aim := tray_in + Vector3(0, 0.12, 0.12) - eye
		return [eye, atan2(-aim.x, -aim.z), atan2(aim.y, Vector2(aim.x, aim.z).length())]
	if played < 0: return [main.player_pos + Vector3(0, main.EYE, 0), main.yaw, main.pitch]
	if played == 0 and t3k_view > 0:   # (Tempest 3000's other views)
		var v: Array = T3K_VIEWS[t3k_view]
		if float(v[1]) <= 0.0:
			var eye := Vector3(tv_at.x, float(v[2]), ez + float(v[3]))
			return [eye, 0.0, -atan2(eye.y - tv_at.y, eye.z - tv_at.z)]
		var cam0: Camera3D = main.camera
		var t0 := tan(deg_to_rad(cam0.fov) / 2.0)
		var vs0: Vector2 = main.get_viewport().get_visible_rect().size
		var fill := float(v[1])
		var d0 := maxf(T3K_TV.y / (2.0 * fill * t0), T3K_TV.x / (2.0 * fill * t0 * vs0.x / maxf(1.0, vs0.y)))
		return [tv_at + Vector3(0, 0, d0), 0.0, 0.0]
	var g := games[played]
	var size: Vector2 = g["size"]
	if played == 3: size = GRID_SCREEN   # (Gridrunner++: its whole 16:9 once its sides are out)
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
		if near_game == 0 and g["ok"] and load_disc != null and not disc_in:   # (Tempest 3000: the disc goes in first)
			load_t = 0.0
			load_from = main.camera.global_transform
			stand_at = main.player_pos
			stand_yaw = main.yaw
			load_disc.visible = true
			main._begin_move(0.9)
			return true
		if not g["ok"] or (g["ex"] as Exhibit).asleep: return false
		_play(near_game)
		return true
	if near_walls and not vlm2.asleep:
		vlm_played = true
		vlm_pose = [main.player_pos + Vector3(0, main.EYE, 0), main.yaw, main.pitch]
		return true
	return false


# R3 (Tab) while a game's played (main.gd): Tempest 3000's next view.
func next_view() -> void:
	if played != 0: return
	t3k_view = (t3k_view + 1) % T3K_VIEWS.size()
	main._say("Tempest 3000: " + T3K_VIEWS[t3k_view][0], 2.0)
	main._begin_move(0.8)


func put_down() -> void:
	if load_t >= 0.0: return   # (the disc on its way: a moment)
	if played >= 0: _play(-1)
	if vlm_played: vlm_played = false


# Play games[i] (-1: stop - back where the visitor stood).
func _play(i: int) -> void:
	if i >= 0 and load_t < 0.0:
		stand_at = main.player_pos
		stand_yaw = main.yaw
	played = i
	grid_open = i == 3   # (Gridrunner++: its sides out while it's played - the 16:9)
	if i == 0: t3k_view = 0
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
		var on: bool = g["ok"] and zone == int(g["part"]) and (i != 0 or disc_in)
		if i == 0 and zone != int(g["part"]): disc_in = false
		if on and ex.asleep: ex.wake()
		elif not on and not ex.asleep:
			ex.sleep()
			if played == i: _play(-1)
		if ex.asleep:
			if i == 0: _standby(true)
			elif g.has("shot"): _show_shot(g, true)
			continue
		var this_one := played == i
		ex.poll()
		ex.volume = int(255.0 * fade) if this_one else 0
		ex.send_tick(buttons if this_one else 0, pad[1] if this_one else [0, 0, 0, 0, 0, 0], this_one, hz_)
		if ex.lost:
			ex.lost = false
			if this_one: _play(-1)
		ex.take(this_one)
		if i == 0: _standby(ex.taken == 0)   # (the T3K TV: standby blue till the game's first picture)
		elif g.has("shot") and ex.taken == 0: _show_shot(g, true)
		elif ex.pic_w > 0:
			_show_shot(g, false)
			if ex.taken >= SHOT_AFTER and not g.has("shot") and g.has("shot_file"): _save_shot(g, ex)
	for l in tube_lamps:
		l.light_color = tint
		l.light_energy = lerpf(l.light_energy, 0.4 + 1.6 * tint.get_luminance() if vlm2.pic_w > 0 else 0.0, minf(1.0, delta * 4.0))
	# the tune: in along the tunnel, full in the T3K room, gone while T3K is played (it has its own)
	if music != null:
		var want := 0.0
		if zone == TUBE and p.y < 1.2: want = lerpf(0.05, 1.0, smoothstep(tx0, tx0 + TUBE_L * 0.8, p.x))
		if played == 0: want = 0.0
		want *= fades[0]
		var now := db_to_linear(music.volume_db) if music.playing else 0.0
		now = move_toward(now, want, delta * (2.0 if played == 0 else 0.4))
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
	_loading(delta)
	_game_light(delta)
	near_game = -1
	var best := 1e9
	for i in games.size():
		var g := games[i]
		if zone != int(g["part"]) or not g.has("at"): continue
		var reach: float = [2.6, 3.2, 3.2, 7.0][i]
		var d := Vector2(p.x - (g["at"] as Vector3).x, p.z - (g["at"] as Vector3).z).length()
		if d < reach and d < best:
			best = d
			near_game = i
	near_walls = zone == TUBE and p.x > tx0 and p.x < tx1 and p.y < 1.2
	prompt = ""
	if vlm_played: prompt = "VLM2: Effect %d   (beat detection: %s)      D-pad left / right: the effect -1 / +1, up / down: -10 / +10      Back (Backspace): its menu      Click the left stick (E): stop" % [vlm_effect, ["off", "RAQ 1", "RAQ 2"][clampi(vlm_beat, 0, 2)]]
	elif played == 0: prompt = "Tempest 3000 (%s)      Click the right stick (Tab): another view      Click the left stick (E): back" % T3K_VIEWS[t3k_view][0]
	elif played >= 0: prompt = "%s      Click the left stick (E): back" % games[played]["name"]
	elif near_game >= 0:
		var g := games[near_game]
		if not g["ok"]: prompt = "%s: not here yet - %s" % [g["name"], g["missing"]]
		elif near_game == 0 and not disc_in: prompt = "Tempest 3000 on the Nuon (2000)      A (E, or a click): put the disc in"
		elif (g["ex"] as Exhibit).pic_w <= 0: prompt = "%s: starting..." % g["name"]
		else: prompt = "%s      A (E, or a click): play it" % g["name"]
	elif near_walls: prompt = "VLM2 on the walls: Effect %d      A (E, or a click): play it" % vlm_effect


# The disc going in (owner 2026-12-16: "a DVD smoothly flies up in front of us, lands in the DVD tray and slides into
# the player, no more than 3 seconds"): the tray out (0 - 0.45 s); the disc from just before the eyes, label to them,
# turning flat, over in an arc to the tray (0.1 - 1.7), down on to it (- 1.85); the tray in with it (1.85 - 2.35);
# at LOAD_SECONDS the disc is in: Tempest 3000 starts, and is played (the view's move to the screen).
func _loading(delta: float) -> void:
	if load_t < 0.0: return
	load_t += delta
	var t := load_t
	var out := smoothstep(0.0, 0.45, t) * (1.0 - smoothstep(1.85, 2.35, t))
	tray.position = tray_in + Vector3(0, 0, 0.2 * out)
	var on_tray := to_local(to_global(tray.position)) + Vector3(0, 0.006, 0)
	var fwd := -load_from.basis.z
	var start := to_local(load_from.origin + fwd * 0.45 - load_from.basis.y * 0.08)
	var a := smoothstep(0.1, 1.7, t)
	var above := on_tray + Vector3(0, 0.05, 0)
	var ctrl := (start + above) / 2.0 + Vector3(0, 0.25, 0)
	var pos := start.lerp(ctrl, a).lerp(ctrl.lerp(above, a), a)
	if t > 1.7: pos = above.lerp(on_tray, smoothstep(1.7, 1.85, t))
	if t > 1.85: pos = on_tray
	var facing := Quaternion(Vector3.UP, (-fwd).normalized())
	# (flat by the end of the arc: `a` runs 0 .. 1 - the old smoothstep(0.1, 1.5, a) never got there, so the disc came
	# down tilted and its edge stood out of the player's top)
	var q := facing.slerp(Quaternion.IDENTITY, smoothstep(0.0, 0.85, a))
	q = q * Quaternion(Vector3.UP, (1.0 - a) * 6.0)
	if t >= 1.7: q = Quaternion.IDENTITY
	load_disc.position = pos
	load_disc.quaternion = q
	load_disc.scale = Vector3.ONE * smoothstep(0.0, 0.12, t)
	if t >= LOAD_SECONDS:   # (in: the game starts, and is played - the view to the screen)
		if main.tries.has("t3kload"): print("t3kload: the disc in at frame %d" % frames)
		load_t = -1.0
		load_disc.visible = false
		tray.position = tray_in
		disc_in = true
		_play(0)


# The game's light in the T3K room: its picture's thirds sampled ~12 times a second (a grid of points: the webs are thin
# and bright on black, so the mean, strongly gained), eased; the room's lamps dimmed while it's played.
func _game_light(delta: float) -> void:
	if game_lamps.is_empty(): return
	var ex: Exhibit = games[0]["ex"]
	var running := not ex.asleep and ex.taken > 0 and ex.picture_image != null and ex.pic_w > 0
	var want: Array[Color] = [Color(0, 0, 0), Color(0, 0, 0), Color(0, 0, 0)]
	if running:
		game_light_next -= delta
		if game_light_next <= 0.0:
			game_light_next = 1.0 / 12.0
			var img: Image = ex.picture_image
			var w := img.get_width()
			var h := img.get_height()
			for k in 3:
				var sum := Color(0, 0, 0)
				for i in 8:
					for j in 9:
						sum += img.get_pixel(clampi(int((k + (i + 0.5) / 8.0) * w / 3.0), 0, w - 1), clampi(int((j + 0.5) * h / 9.0), 0, h - 1))
				want[k] = sum / 72.0
		else:
			want = game_light
	for k in 3:
		game_light[k] = game_light[k].lerp(want[k], minf(1.0, delta * 10.0))
		var c: Color = game_light[k]
		var m := maxf(c.r, maxf(c.g, c.b))
		var l := game_lamps[k]
		l.light_color = Color(c.r / m, c.g / m, c.b / m) if m > 0.004 else Color(1, 1, 1)
		l.light_energy = minf(2.0, m * GAME_LIGHT_GAIN * (1.3 if k == 1 else 1.0))
	room_k = move_toward(room_k, ROOM_DIM if played == 0 else 1.0, delta / 1.2)
	for i in room_lamps.size(): room_lamps[i].light_energy = room_lamp_energy[i] * room_k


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


# The T3K TV: the DVD player's blue standby (no disc, or the game not yet up), else the game's picture.
func _standby(on: bool) -> void:
	if on:
		tv_mat.albedo_texture = null
		tv_mat.albedo_color = STANDBY
	elif tv_mat.albedo_texture == null:
		tv_mat.albedo_texture = t3k.picture
		tv_mat.albedo_color = Color(1, 1, 1)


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
	for i in games.size():   # (tests: --x=play0 .. play3 - that game played at frame 400 (warp to its room first))
		if main.tries.has("play%d" % i) and frames == 400: _play(i)
	if main.tries.has("t3kback") and frames == 1100: put_down()
	for v in range(1, T3K_VIEWS.size()):   # (tests: --x=warp12,t3kload,t3kviewN - R3 N times at frame 900)
		if main.tries.has("t3kview%d" % v) and frames == 900:
			for k in v: next_view()   # (tests: after t3kload, back from the TV: the game's light on the room)
	if main.tries.has("t3kload") and frames % 100 == 0 and frames > 700: print("t3kload: frame %d the game's light %s, the room's %.2f" % [frames, game_lamps.map(func(l: OmniLight3D) -> String: return "%.2f" % l.light_energy), room_k])
	if main.tries.has("t3kload") and frames == 400:   # (tests: the disc going in, from where the visitor stands)
		load_t = 0.0
		load_from = main.camera.global_transform
		stand_at = main.player_pos
		stand_yaw = main.yaw
		load_disc.visible = true
		main._begin_move(0.9)
		print("t3kload: started at frame %d" % frames)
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
