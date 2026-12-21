# THE WAY DOWN (owner 2026-12-16; a block-out): from the Tempest Zone's plain, 6 ft behind the Jaguar's TV, a second
# flight of stairs goes down through the floor - the same height and length as the climb, mirroring it. At its foot a
# tube tunnel (a flat floor, round walls) whose walls play VLM2 live (tunnel_wall.gdshader), its floor shiny with
# their colours (SSR). Tempest 3000's music fades in along it (Museum\audio\t3k, tools/museum/t3k_music.py: the
# owner's own disc's tracks).
#
# THE SNAKE (owner 2026-12-18, the back half rebuilt: "can we make it curvy like a snake ... maybe it could blend
# between effects as we walk through"): the tunnel winds (SNAKE_TURNS waves, SNAKE_A to each side, straight at both
# ends) so its end is never seen from its start, and its walls change as one walks - EFFECTS, one for each stretch;
# passing into the next stretch VLM2 is told its effect (command 1) and the walls fade from a still of the old one to
# the new one live (BLEND seconds). At its end a doorway onto THE VOID's landing (room6.gd): the long room and the
# Gridrunner++ room that were here are gone - their three games are on the Pocket PC now (pocketpc.gd), on the
# handhelds' table out there. VLM2 stops once the visitor is out in the void (its part's fade: main.gd ZONE_FADE);
# the walls keep its last picture, seen back through the door.
#
# One part of the museum (main.gd Zone TUBE: the stairs' lower half and the tunnel), on only while the visitor is in
# it. At ground level east of the stairs' foot, clear of the hall and the second room (main.gd --x=zonemap).
# Tests: --x=warp10, warp11, descend, tubewalk, vlmplay, vlmstep, vlm2shot.
extends Node3D
const Paths := preload("res://paths.gd")

const Exhibit := preload("res://exhibit.gd")
const SynthDesk := preload("res://synth_desk.gd")
const Geom := preload("res://geom.gd")
const Look := preload("res://look.gd")
const LAYER := 16                    # render layer 5, as a mask
const TUBE := 4                      # main.gd's Zone value: the tunnel's part
const TUBE_R := 1.9                  # the tunnel: its walls' radius,
const TUBE_CY := 1.0                 # its middle's height (the floor a chord: 3.2 m wide),
const TUBE_L := 34.0                 # its length (as the crow flies: the snake is a little longer)
const SNAKE_A := 2.4                 # the snake: this far to each side of the straight line,
const SNAKE_TURNS := 1.5             # this many waves,
const SNAKE_EASE := 0.18             # straight at both ends: the waves come in / go out over this much of its length
const LANDING := 0.8                 # from the stairs' foot to the tunnel
const DOOR := Vector2(1.4, 2.2)      # a doorway: width, height
const WALL := 0.2
const ISLAND := 14.0                  # THE VOID's landing beyond the tunnel's door (room6.gd builds it): this square
# VLM2's effects on the walls, a stretch of the tunnel each (a third of its length; start to end): the owner's three
# (2026-12-20: "122, 33 and 56 from start to end"; before: 51, 23, 77). To find others: A in the tunnel (the pad is
# VLM2's, the D-pad steps the effect, and its number is on the screen).
# WHAT VLM2 HEARS (owner 2026-12-20: "the t3k track should be default, only listen to the PC when no music is
# playing"): the music's own file at its own level - the tunnel's tune (tools/museum/t3k_music.py: trackNN.wav, its
# decoder reads WAV, not Ogg; round, --music-loop) or the track picked on the panel (the music box's WAV) - and the
# PC's sound only when that is picked (no music). Before: a whisper of track 1 (x0.0008, for effect 91's oils).
const EFFECTS := [122, 33, 56]
# (owner 2026-12-21: "let's move the triggers a little earlier in the tunnel, the third one only has a few metres before
# we leave it. Let's also reduce player speed in there by 30%"): the three stretches share the tunnel's first
# STRETCHES_OVER of its length - the third from about half way - and the visitor walks at WALK_K inside it.
const STRETCHES_OVER := 0.75
const WALK_K := 0.7
const BLEND := 2.0                   # seconds: the walls from the last stretch's effect to this one's
const T3K_TRACK := 18                # Museum\audio\t3k\trackNN.ogg: the tunnel's tune (owner 2026-12-20; was 1)
# THE TUNNEL'S DESK (owner 2026-12-19: "the VLM2 corridor should get this exact same panel but default to a VLM2 look
# still"; synth_desk.gd, X in the tunnel): the Zone's panel - THE VLM, VLM-2, THE ROOM, MUSIC. As the museum has it
# the walls are VLM-2's, its three effects changing along the way (tour), the tune Tempest 3000's. walls: 1 VLM-2,
# 0 the VLM (a second program, flat, on only while it is the walls' or the panel is up); an effect picked on a
# lightsynth's tab makes it the walls' (VLM-2: the tour off - that one effect all the way); the tab that is up
# shows on the walls meanwhile. A track picked: VLM-2 hears its file; the PC's sound: the PC (WHAT VLM2 HEARS, above).
const DEFAULT_LOOK := {"vlm_effect": -1, "vlm_auto": 30, "vlm_order": 0, "vlm_gain": 100, "vlm2_effect": -1,
	"vlm2_auto": 0, "vlm2_seconds": 60, "vlm2_order": 0, "vlm2_beat": 2, "walls": 1, "tour": 1,
	"music": 0, "album": "", "track": 0}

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
var void_x := 0.0                    # THE VOID's landing: its middle (x; its z is ez) - room6.gd starts from it
var vlm2: Exhibit
var wall_mat: ShaderMaterial
var floor_mat: ShaderMaterial          # (the floor: a mirror of the walls - their knobs set on both: _wall_param)
var tube_lamps: Array[OmniLight3D] = []
var music: AudioStreamPlayer
var stand_at := Vector3.ZERO
var desk: Node                       # synth_desk.gd: the panel, the look, the music
var vlm: Exhibit                     # the VLM, flat, for the walls
var shown := 1                       # on the walls now: 0 the VLM, 1 VLM-2
var tune_wav := ""                   # VLM-2's copy of the tunnel's own tune (WAV, full level)
var vlm2_ear := ""                   # what VLM-2 listens to: a track's file (WAV), "pc"
var vlm_ear := ""                    # ... and the VLM: a track's file, "pc"
var vlm_played := false              # the tunnel's VLM2 played: the pad is its (the owner finding the setting)
var vlm_pose := []                   # ... the view held where it was
var vlm_effect := -1                 # ... its effect, as it says (its state)
var vlm_beat := 0
var stretch := 0                     # the stretch of the tunnel the visitor is in (EFFECTS' index)
var blend := 1.0                     # the walls: 0 the last stretch's still .. 1 this one's, live
var near_walls := false
# ON THE WAY DOWN (owner 2026-12-21: "start VLM2 for the VLM2 Tunnel when we're partway down the stairs ... turn off the
# VLM1 in the Zone at the same time ... loaded when we get to the foot of the stairs"): from DOWN_AT of the stairs'
# height, just under their roof, the tunnel's lightsynth is on and the Zone's off (room4.gd asks coming_down). By the
# way one is going: TURNED metres back up, above the half way (main.gd's zone), and the Zone's is on again.
const DOWN_AT := 0.65
const TURNED := 0.8
var coming_down := false
var awake_was := ""                   # (tests: whosawake, upagain)
var turned_back := false
var stairs_mark := 1000.0             # the highest since one went up / the lowest since one came down
# SEEN FROM THE ISLAND (owner 2026-12-21: "let's keep it when we're on the handheld island, it's cool to look back and see
# it still running on the wall from there"): the walls' lightsynth stays on while the visitor is on the void's landing
# (a metre and a half over its edge to go, so the edge doesn't flick it) - ticked only while the tunnel is before the
# visitor, every other frame: turned away it waits, its last picture on the walls.
var on_island := false
var island_held := false
func _from_island(p: Vector3, zone: int) -> void:
	var h := ISLAND / 2.0 + (1.5 if on_island else 0.0)
	on_island = zone == 7 and absf(p.x - void_x) < h and absf(p.z - ez) < h and p.y < 1.2
	island_held = false
	if not on_island or fade > 0.0: return
	var cam: Camera3D = main.camera
	var to := (Vector3(tx1, 1.4, ez) - cam.global_position).normalized()
	island_held = to.dot(-cam.global_basis.z) < 0.3 or frames % 2 == 1


func _which_way(p: Vector3) -> void:
	if not on_stairs(p):
		if main.zone != TUBE:   # (out in the void too: it ran on out there, a whole walk - the Deck's log, 2026-12-21)
			coming_down = false
			stairs_mark = 1000.0
		else: stairs_mark = 0.0
		return
	if coming_down:
		stairs_mark = minf(stairs_mark, p.y)
		if p.y > stairs_mark + TURNED and p.y > top * 0.5:
			coming_down = false
			stairs_mark = p.y
	else:
		stairs_mark = maxf(stairs_mark, p.y) if stairs_mark < 999.0 else top
		if p.y < top * DOWN_AT and p.y < stairs_mark - TURNED:
			coming_down = true
			stairs_mark = p.y
var prompt := ""
var fade := 0.0                      # the part's sound level (main.gd zone_k)
var frames := 0
var tint := Color(0.5, 0.6, 0.1)     # the tunnel's light, from the VLM2's picture


func setup(main_: Node, room4_: Node, ud: String, port: int) -> void:
	main = main_
	room4 = room4_
	root = Paths.repo()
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
	void_x = tx1 + WALL + ISLAND / 2.0
	vlm2 = Exhibit.new("vlm2", port, ud.path_join("room5_vlm2"))
	vlm2.program = "lightsynth/vlm2.exe"
	vlm2.absent = not main.have.ready("vlm2")   # (not brought: the walls plain - have.gd)
	tune_wav = Paths.at("Museum/audio/t3k/track%02d.wav" % T3K_TRACK)
	desk = SynthDesk.new()
	add_child(desk)
	desk.setup(main, room4.box, "vlm2_tunnel", ud, ["vlm", "vlm2", "room", "music"], DEFAULT_LOOK)
	desk.room_title = "The tunnel"
	desk.rows = {"room": [["walls", "On the walls", [1, 0], ["VLM-2", "The VLM"]],
		["tour", "VLM-2 changes along the tunnel", [0, 1], ["Off", "On"]]]}
	desk.own_name = ["Tempest 3000", "Track %d" % T3K_TRACK]
	desk.can = func(_p: Vector3) -> bool: return near_walls and not vlm_played
	desk.on_set = _look_set
	desk.on_pick = _pick
	desk.now_of = _now_of
	desk.on_random = _random
	desk.on_reset = _tell_all
	desk.player.up = 0.4
	desk.player.down = 0.4
	var tune := Paths.at("Museum/audio/t3k/track%02d.ogg" % T3K_TRACK)
	if not FileAccess.file_exists(tune): tune = tune_wav   # (a play folder: only the copy made at the start - tempest_music.gd)
	if FileAccess.file_exists(tune): desk.player.own = [tune] as Array[String]
	shown = int(desk.look.walls)
	vlm2_ear = _vlm2_hears()
	vlm2.program_args = _vlm2_args()
	vlm2.asleep = true
	vlm = Exhibit.new("vlm", port + 1, ud.path_join("room5_vlm"))
	vlm.program = "lightsynth/vlm.exe"
	vlm.program_args = _vlm_args()
	vlm.asleep = true
	vlm.absent = not main.have.ready("vlm")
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


# A wall across the way (at x, from z0 to z1, h high), a doorway in its middle (ez).
func _wall_x(x: float, z0: float, z1: float, h: float, mat: Material) -> void:
	_slab(Vector3(x, 0, z0), Vector3(x + WALL, h, ez - DOOR.x / 2.0), mat)
	_slab(Vector3(x, 0, ez + DOOR.x / 2.0), Vector3(x + WALL, h, z1), mat)
	_slab(Vector3(x, DOOR.y, ez - DOOR.x / 2.0), Vector3(x + WALL, h, ez + DOOR.x / 2.0), mat)


func _build() -> void:
	_build_stairs()
	_build_tube()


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


# THE SNAKE's middle line: how far to the side (z, from ez) at x; straight (0) at both ends.
func snake(x: float) -> float:
	var s := clampf((x - tx0) / (tx1 - tx0), 0.0, 1.0)
	var ease := smoothstep(0.0, SNAKE_EASE, s) * (1.0 - smoothstep(1.0 - SNAKE_EASE, 1.0, s))
	return SNAKE_A * sin(s * TAU * SNAKE_TURNS) * ease


# The middle line's place and its heading (a unit vector along it) at x.
func _line(x: float) -> Array:
	var d := 0.05
	var along := Vector3(2.0 * d, 0, snake(x + d) - snake(x - d)).normalized()
	return [Vector3(x, 0, ez + snake(x)), along]


# A warp's place in the tunnel at x: on the middle line there, facing on along it (main.gd).
func warp_spot(x: float) -> Vector3:
	var at: Vector3 = _line(x)[0]
	return Vector3(x, 0, at.z)


func warp_yaw(x: float) -> float:
	var along: Vector3 = _line(x)[1]
	return atan2(-along.x, -along.z)


# How far p is to the side of the middle line (metres, across the tunnel).
func _aside(p: Vector3) -> float:
	var l := _line(p.x)
	var along: Vector3 = l[1]
	return absf(p.z - (l[0] as Vector3).z) * along.x   # (the line's slope: across it, not along z)


# One of the walls' knobs, on the walls and the floor that mirrors them.
func _wall_param(k: String, v: Variant) -> void:
	wall_mat.set_shader_parameter(k, v)
	if floor_mat != null: floor_mat.set_shader_parameter(k, v)


# The tube: round walls over a flat floor (a chord of the circle), VLM2's picture on them; its floor polished. Rings
# across the snake's middle line, three a metre; u: metres along the line (the picture repeats by it).
func _build_tube() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fl := SurfaceTool.new()
	fl.begin(Mesh.PRIMITIVE_TRIANGLES)
	var t0 := -asin(TUBE_CY / TUBE_R)
	var t1 := PI - t0
	var arc := 32
	var rings := int(TUBE_L * 3.0)
	var at := []      # each ring: [its middle, the unit vector across (to +z on a straight), metres along]
	var gone := 0.0
	for i in rings + 1:
		var l := _line(lerpf(tx0, tx1, float(i) / rings))
		var mid: Vector3 = l[0]
		var along: Vector3 = l[1]
		if i > 0: gone += mid.distance_to(at[i - 1][0])
		at.append([mid, Vector3(-along.z, 0, along.x), gone])
	for i in rings:
		for j in arc:
			var corners := []
			for c in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var ring: Array = at[c[0]]
				var t := lerpf(t0, t1, float(c[1]) / arc)
				var out: Vector3 = (ring[1] as Vector3) * cos(t) + Vector3.UP * sin(t)
				corners.append([(ring[0] as Vector3) + Vector3(0, TUBE_CY, 0) + out * TUBE_R, -out, Vector2(ring[2], float(c[1]) / arc)])
			for k in [0, 1, 2, 0, 2, 3]:
				st.set_normal(corners[k][1])
				st.set_uv(corners[k][2])
				st.add_vertex(corners[k][0])
		# the floor: a strip under the walls' feet
		var f := []
		for c in [[i, -1.0], [i + 1, -1.0], [i + 1, 1.0], [i, 1.0]]:
			var ring: Array = at[c[0]]
			f.append((ring[0] as Vector3) + (ring[1] as Vector3) * float(c[1]) * (floor_half + 0.1))
		for k in [0, 2, 1, 0, 3, 2]:   # (its place in the tunnel for its mirror: tunnel_floor.gdshader)
			var fr: Array = at[i if k == 0 or k == 3 else i + 1]
			var ac: Vector3 = fr[1]
			fl.set_normal(Vector3.UP)
			fl.set_uv(Vector2(fr[2], (-1.0 if k < 2 else 1.0) * (floor_half + 0.1)))
			fl.set_color(Color(ac.x * 0.5 + 0.5, 0.5, ac.z * 0.5 + 0.5))
			fl.add_vertex(f[k])
	var tube := MeshInstance3D.new()
	tube.mesh = st.commit()
	tube.layers = LAYER
	tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wall_mat = ShaderMaterial.new()
	wall_mat.shader = load("res://tunnel_wall.gdshader") as Shader
	wall_mat.set_shader_parameter("picture", vlm2.picture)
	wall_mat.set_shader_parameter("before", vlm2.picture)
	wall_mat.set_shader_parameter("blend", 1.0)
	wall_mat.set_shader_parameter("gain", 0.0)
	tube.material_override = wall_mat
	add_child(tube)
	# the floor: a dark mirror - the walls' colours in it (owner 2026-12-18: "the floor ... should be reflective"; it was
	# a dark plastic left to the screen-space reflections: black. Now it works its mirror out: tunnel_floor.gdshader.)
	var floor_mi := MeshInstance3D.new()
	floor_mi.mesh = fl.commit()
	floor_mi.layers = LAYER
	floor_mat = ShaderMaterial.new()
	floor_mat.shader = load("res://tunnel_floor.gdshader") as Shader
	for k in ["picture", "before"]: floor_mat.set_shader_parameter(k, vlm2.picture)
	floor_mat.set_shader_parameter("gain", 0.0)
	floor_mat.set_shader_parameter("tube_r", TUBE_R)
	floor_mat.set_shader_parameter("tube_cy", TUBE_CY)
	floor_mat.set_shader_parameter("t0", t0)
	floor_mat.set_shader_parameter("t1", t1)
	floor_mi.material_override = floor_mat
	add_child(floor_mi)
	# the tunnel's two ends: a wall each with its doorway (the stairs' landing; the void's landing - black, its
	# other side is the void's)
	var end := _mat(Color(0.12, 0.12, 0.1))
	_wall_x(tx0 - WALL, ez - TUBE_R - 0.2, ez + TUBE_R + 0.2, TUBE_CY + TUBE_R + 0.2, end)
	_wall_x(tx1, ez - TUBE_R - 0.2, ez + TUBE_R + 0.2, TUBE_CY + TUBE_R + 0.2, _mat(Color(0.02, 0.02, 0.025)))
	_slab(Vector3(tx1, -0.2, ez - DOOR.x / 2.0), Vector3(tx1 + WALL, 0, ez + DOOR.x / 2.0), _mat(Color(0.03, 0.03, 0.035), 0.3, 0.3))
	# its light: from the walls' colours (update: tint), along its top
	for k in 5:
		var l := _line(lerpf(tx0, tx1, (k + 0.5) / 5.0))
		tube_lamps.append(_lamp((l[0] as Vector3) + Vector3(0, TUBE_CY + TUBE_R - 0.5, 0), Color(0.6, 0.8, 0.2), 0.0, 7.0))


# ------------------------------------------------------------------------------------------------------- where

func stair_y(x: float) -> float:
	return top - clampf((x - dn0) / run * rise, 0.0, top)


func _in_stairs(p: Vector3) -> bool:
	return absf(p.z - ez) < hz + 0.1 and p.x >= dn0 - 0.3 and p.x <= dn1 + 0.3


# Feet on the down stairs' slope (not on the plain over them, nor below).
func on_stairs(p: Vector3) -> bool:
	return _in_stairs(p) and absf(p.y - stair_y(p.x)) < 0.6


# Which part of the museum (main.gd Zone) a place is in, or -1: not this one. The stairs' upper half is still the
# Tempest Zone's (its sky is above); the tunnel only at ground level (the plain lies over it).
func zone_at(p: Vector3) -> int:
	if on_stairs(p): return TUBE if p.y < top * 0.5 else -1
	if p.y > 1.2: return -1
	if p.x >= dn1 and p.x < tx1 + WALL / 2.0 and absf(p.z - ez) < SNAKE_A + TUBE_R + 0.3: return TUBE
	return -1


func allowed(p: Vector3) -> bool:
	var dz := absf(p.z - ez)
	if on_stairs(p) and dz < hz - 0.3: return true
	if p.y > 1.2: return false
	if p.x >= dn1 - 0.1 and p.x <= tx0 + 0.3 and dz < hz - 0.3: return true                         # the landing
	if p.x >= tx0 and p.x <= tx1 - 0.3 and _aside(p) < floor_half - 0.45: return true               # the tunnel
	if dz < DOOR.x / 2.0 - 0.3 and absf(p.x - tx1 - WALL / 2.0) < 0.6: return true                  # its doorway on the void
	return false


# The feet's height on the stairs (main.gd: in place of room4.gd floor_y there) - never more than a step a frame.
func floor_y(p: Vector3) -> float:
	var y := stair_y(p.x)
	if absf(y - p.y) > 0.5: return p.y
	return y


# A light's part (main.gd _light_part).
func light_part(_l: Node3D) -> int:
	return TUBE


func busy() -> bool:
	return vlm_played


func pose() -> Array:
	if vlm_played: return vlm_pose
	return [main.player_pos + Vector3(0, main.EYE, 0), main.yaw, main.pitch]


# A in the tunnel: VLM2 played - the pad is its, the view held (the owner finding an effect).
# NEITHER LIGHTSYNTH BROUGHT (have.gd): plain walls, the out of order sign at the mouth, beside the way in - no rope
# (nothing to keep anyone from: the tunnel is the way down).
var closed: Node3D
func _close_off() -> void:
	wall_mat.set_shader_parameter("plain", 1.0)
	var x := tx0 + 3.2
	var at := warp_spot(x)
	var yaw := warp_yaw(x)
	var side := Vector3(cos(yaw), 0, -sin(yaw))   # (the way in's right)
	closed = load("res://out_of_order.gd").make(self, [], at + side * (floor_half - 0.45), yaw - 0.5, "tunnel", ["vlm2", "vlm"], "The tunnel's walls", true, LAYER)
	main.closed.append(closed)


func use(_p: Vector3, _yaw: float, _pitch: float) -> bool:
	if not visible or busy(): return false
	if near_walls and (vlm2 if shown == 1 else vlm).absent: return false
	# (A to play VLM2 here: gone - owner 2026-12-21 "the A to Play it is kind of buggy and the X menu is better")
	return false


func next_view() -> void:
	pass


func put_down() -> void:
	vlm_played = false


# ------------------------------------------------------------------------------------------------- every frame

# zone: the visitor's part (main.gd); fade_: this part's sound level.
func update(delta: float, p: Vector3, pad: Array, hz_: float, zone: int, fade_: float) -> void:
	frames += 1
	fade = fade_
	_tests()
	visible = zone == TUBE or zone == 3 or zone == 7   # (3: the Tempest Zone - the stairs' top; 7: the void - its door looks back)
	# VLM2: on while the tunnel's part is (or fading out), and out on the handhelds' island (SEEN FROM THE ISLAND)
	_which_way(p)
	_from_island(p, zone)
	var tube_on: bool = zone == TUBE or fade > 0.0 or coming_down or on_island
	# the desk: the look, the music (in along the tunnel), the panel
	var level := 0.0
	if zone == TUBE and p.y < 1.2: level = lerpf(0.05, 1.0, smoothstep(tx0, tx0 + TUBE_L * 0.8, p.x))
	if level > 0.0 and str(desk.look.album) != "": level = 1.0   # (a track the visitor picked: heard at once, not only at the far end)
	if desk.update(delta, zone == TUBE, level * fade): _tell_all()
	music = desk.player.player
	_ears()
	var w: int = desk.synth_sel if desk.synth and desk.synth_sel < 2 else int(desk.look.walls)
	# (one not brought - have.gd: the walls the other's; neither: plain, the sign at the mouth)
	if w == 1 and vlm2.absent and not vlm.absent: w = 0
	elif w == 0 and vlm.absent and not vlm2.absent: w = 1
	if closed == null and vlm.absent and vlm2.absent and frames > 2: _close_off()
	if w != shown: _swap(w)
	var cur: Exhibit = vlm if shown == 0 else vlm2
	var vlm2_on: bool = tube_on and (shown == 1 or desk.synth)
	var vlm_on: bool = tube_on and (shown == 0 or desk.synth)
	if vlm2_on:
		if vlm2.asleep:
			if coming_down: stretch = 0
			vlm2.program_args = _vlm2_args()   # (the effect of the stretch one comes back to)
			vlm2.wake()
	elif not vlm2.asleep:
		vlm2.sleep()
		vlm_played = false
	if vlm_on:
		if vlm.asleep: vlm.wake()
	elif not vlm.asleep: vlm.sleep()
	if not vlm.asleep and not island_held:
		var mine: bool = desk.synth and shown == 0
		vlm.poll()
		vlm.send_tick(int(desk.synth_pad[0]) if mine else 0, desk.synth_pad[1] if mine else [0, 0, 0, 0, 0, 0], mine, hz_)
		vlm.take(mine)
	var buttons: int = pad[0]
	if main.tries.has("vlmstep") and vlm_played and frames >= 400 and frames % 60 < 6: buttons |= 1 << 14   # (tests: D-pad right every half second)
	if main.tries.has("vlmstep") and frames >= 400 and frames % 60 == 30: print("vlmstep: frame %d effect %d" % [frames, vlm_effect])
	near_walls = zone == TUBE and p.x > tx0 and p.x < tx1 and p.y < 1.2
	if not vlm2.asleep and island_held: vlm2.poll()
	elif not vlm2.asleep:
		vlm2.poll()
		_stretch(p)
		var mine2: bool = desk.synth and shown == 1
		if mine2: vlm2.send_tick(int(desk.synth_pad[0]), desk.synth_pad[1], true, hz_)
		else: vlm2.send_tick(buttons if vlm_played else 0, pad[1] if vlm_played else [0, 0, 0, 0, 0, 0], vlm_played, hz_)
		vlm2.take(vlm_played or mine2)
		if vlm2.state.size() >= 12 and vlm2.state.slice(0, 4).get_string_from_ascii() == "VLM2":
			var e := vlm2.state.decode_s32(4)
			vlm_beat = vlm2.state.decode_s32(8)
			if vlm2.state.size() >= 16: desk.vlm2_count = vlm2.state.decode_s32(12)
			if e != vlm_effect and vlm_played: main._say("VLM2: Effect %d" % e, 2.5)
			vlm_effect = e
	if not cur.asleep:
		if cur.pic_w > 0: _wall_param("gain", 1.0)
		if frames % 6 == 0 and cur.picture_image != null and cur.pic_w > 0: _tint()
	blend = move_toward(blend, 1.0, delta / BLEND)
	_wall_param("blend", smoothstep(0.0, 1.0, blend))
	for l in tube_lamps:
		l.light_color = tint
		l.light_energy = lerpf(l.light_energy, 0.4 + 1.6 * tint.get_luminance() if cur.pic_w > 0 else 0.0, minf(1.0, delta * 4.0))
	prompt = ""
	desk.prompt = ""
	if vlm_played: prompt = "VLM2: Effect %d\n{DPAD} The effect (up / down: by 10)\n{BACK} Its menu\n{L3} Stop\nBeat detection: %s" % [vlm_effect, ["off", "RAQ 1", "RAQ 2"][clampi(vlm_beat, 0, 2)]]
	elif near_walls and vlm.absent and vlm2.absent: prompt = "The tunnel's walls: out of order\n{X} The music"
	elif near_walls and shown == 0: prompt = "The VLM on the walls\n{X} The lightsynths and the music"
	elif near_walls: prompt = "VLM2 on the walls: Effect %d\n{X} The lightsynths and the music" % vlm_effect


# The walls' effect by where the visitor is: into another stretch (a metre past its line, so standing on the line
# doesn't flick between two), VLM2 is told that stretch's effect and the walls fade to it from a still of the last.
# Not while VLM2 is played (the owner's own choice stays), nor while it starts again (a new track to hear: its first
# picture not yet in, a command now was lost - the walls stayed on the last stretch's effect).
func _stretch(p: Vector3) -> void:
	if vlm_played or not near_walls or vlm2.pic_w <= 0 or vlm2.taken <= 0: return
	if shown != 1 or desk.synth or int(desk.look.tour) != 1: return   # (the visitor's own choice stays)
	var n := EFFECTS.size()
	var span := (tx1 - tx0) * STRETCHES_OVER
	var s := (p.x - tx0) / span * n
	var want := clampi(int(s), 0, n - 1)
	if want == stretch or absf(s - maxf(want, stretch)) < 1.0 / span * n: return
	if vlm2.picture_image != null:
		_wall_param("before", ImageTexture.create_from_image(vlm2.picture_image))
		blend = 0.0
	stretch = want
	vlm2.command(1, EFFECTS[stretch])


# The tunnel's light: the VLM2 picture's colour, a few points of it.
func _tint() -> void:
	var img: Image = (vlm if shown == 0 else vlm2).picture_image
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
	if main.tries.has("tubepanel") and frames % 100 == 0 and frames <= 400:   # (tests: X in the tunnel - the panel)
		print("tubepanel: frame %d zone %d near_walls %s can %s synth %s x %.1f (%.1f..%.1f) y %.2f" % [frames, main.zone, str(near_walls), str(desk.synth_can(main.player_pos)), str(desk.synth), main.player_pos.x, tx0, tx1, main.player_pos.y])
		if frames == 300 and desk.synth_can(main.player_pos): desk.synth_begin()
	if main.tries.has("vlmplay") and frames == 300:   # (tests: the VLM2 played, the effect stepped on by the museum's pad)
		near_walls = true
		use(main.player_pos, 0.0, 0.0)
	if main.tries.has("vlmplay") and frames == 700: print("vlmplay: played %s, the overlay: %s" % [str(vlm_played), prompt])
	var walk: bool = main.tries.has("tubewalk")   # (tests: tubewalk - the tunnel alone, from its start, 3 m a second, looking along it)
	if (main.tries.has("descend") or walk) and not turned_back and frames >= 300 and main.player_pos.x < tx1 + 3.0:   # (tests: down the stairs and along the tunnel at a walk)
		if walk and frames == 300: main.player_pos = Vector3(tx0 + 0.5, 0, ez)
		main.player_pos.x += 0.05 if walk else 0.025
		main.player_pos.z = ez + snake(main.player_pos.x)
		if on_stairs(main.player_pos): main.player_pos.y = floor_y(main.player_pos)
		var along: Vector3 = _line(main.player_pos.x)[1]
		main.yaw = atan2(-along.x, -along.z)
		if frames % 120 == 0: print("descend: x %.1f y %.2f  zone %d  stretch %d effect %d blend %.2f  music %s  tunnel VLM2 %s" % [main.player_pos.x - dn0, main.player_pos.y, main.zone, stretch, vlm_effect, blend, "%.0f dB" % music.volume_db if music != null and music.playing else "quiet", ("on, hears " + vlm2_ear.get_file()) if not vlm2.asleep else "off"])
	if main.tries.has("whosawake"):   # (tests: each change of the Zone's and the tunnel's lightsynths, and where)
		var now := "VLM %s, dome VLM-2 %s, tunnel VLM-2 %s%s" % ["off" if room4.vlm.asleep else "on", "off" if room4.vlm2.asleep else "on", "off" if vlm2.asleep else "on", ", its picture in" if vlm2.pic_w > 0 and vlm2.taken > 0 and not vlm2.asleep else ""]
		if now != awake_was: print("whosawake: %.2f s  x %.1f of %.1f  y %.2f of %.2f  zone %d: %s" % [Time.get_ticks_msec() / 1000.0, main.player_pos.x - dn0, dn1 - dn0, main.player_pos.y, top, main.zone, now])
		awake_was = now
		if main.tries.has("lookback"):   # (on the island looking back, looking away, off down the catwalk, on it again)
			var at := (frames - 300) / 150
			if frames >= 300 and frames % 150 == 0 and at < 5:
				print("lookback: %d: VLM-2's pictures so far %d, effect %d, stretch %d" % [at, vlm2.taken, vlm_effect, stretch])
				main.player_pos = Vector3(void_x - 3.0, 0, ez + (0.0 if at != 2 else ISLAND / 2.0 + 6.0))
				main.yaw = PI / 2.0 if at != 1 else -PI / 2.0
				main.pitch = 0.0
		if main.tries.has("upagain") and frames > 300 and frames < 100000 and main.player_pos.x > tx0 + 1.0: turned_back = true
		if turned_back and main.player_pos.x > dn0 + 0.5:
			main.player_pos.x -= 0.05
			if on_stairs(main.player_pos + Vector3(0, 0.0, 0)) or main.player_pos.x < dn1: main.player_pos.y = stair_y(main.player_pos.x)
	if main.tries.has("vlm2shot") and frames % 150 == 0 and vlm2.picture_image != null and vlm2.pic_w > 0:   # (tests: the VLM2's own picture)
		vlm2.picture_image.save_png(main.userdata.path_join("vlm2_%d.png" % frames))


func close() -> void:
	vlm2.close()
	vlm.close()
	desk.close()


# ------------------------------------------------------------------------------------------------- the desk's side

# What VLM-2 hears: the music playing, from its file (the tunnel's tune, or the visitor's pick once it is a WAV on
# the player - till then the one before); the PC's sound only when there is no music (the panel's "The PC's sound").
func _vlm2_hears() -> String:
	if desk.pc(): return "pc"
	if str(desk.look.album) == "": return tune_wav if FileAccess.file_exists(tune_wav) else "pc"
	var path: String = desk.player.path
	if path.get_extension().to_lower() == "wav" and desk.player.now()[0] != "": return path
	return vlm2_ear if vlm2_ear != "" else "pc"


func _vlm2_args() -> PackedStringArray:
	var look: Dictionary = desk.look
	var e: int = EFFECTS[clampi(stretch, 0, EFFECTS.size() - 1)] if int(look.tour) == 1 or int(look.vlm2_effect) < 0 else int(look.vlm2_effect)
	var a := PackedStringArray(["--effect=%d" % e, "--winsize=640x480",
		# (auto change off as the museum has it: VLM2's own "with the music" picks its next effect from 0 up to the
		# music's level - on track 1's whisper every pick was effect 0: owner 2026-12-16)
		"--set=auto_change=" + ["off", "music", "timer"][clampi(int(look.vlm2_auto), 0, 2)],
		"--set=auto_seconds=%d" % int(look.vlm2_seconds),
		"--set=auto_order=" + ("next" if int(look.vlm2_order) == 1 else "random"),
		"--set=beat_detect=%d" % int(look.vlm2_beat)])
	if vlm2_ear == tune_wav: a.append_array(["--music=" + tune_wav.replace("/", "\\"), "--music-loop"])
	elif vlm2_ear != "pc" and vlm2_ear != "": a.append("--music=" + vlm2_ear.replace("/", "\\"))
	return a


func _vlm_args() -> PackedStringArray:
	var look: Dictionary = desk.look
	var auto := int(look.vlm_auto)
	var a := PackedStringArray(["--winsize=640x480", "--set=show_names=0", "--set=auto_fx=" + ("beats" if auto >= 9999 else str(auto)),
		"--set=auto_order=" + ("next" if int(look.vlm_order) == 1 else "random"),
		"--set=music_gain=%.2f" % (int(look.vlm_gain) / 100.0)])
	if int(look.vlm_effect) >= 0:
		a.append("--set=fx_bank=%d" % (int(look.vlm_effect) / 9))
		a.append("--set=fx_effect=%d" % (int(look.vlm_effect) % 9 + 1))
	if vlm_ear != "" and vlm_ear != "pc": a.append("--music=" + vlm_ear.replace("/", "\\"))
	return a


# What each lightsynth listens to, kept in step with the music (each frame): started again when it changes.
func _ears() -> void:
	var e2 := _vlm2_hears()
	if e2 != vlm2_ear:
		vlm2_ear = e2
		vlm2.program_args = _vlm2_args()
		if not vlm2.asleep:
			vlm2.sleep()
			vlm2.wake()
	var path: String = desk.player.path
	var e1 := path if int(desk.look.music) == 0 and path.get_extension().to_lower() == "wav" else "pc"
	if e1 != vlm_ear:
		vlm_ear = e1
		vlm.program_args = _vlm_args()
		if not vlm.asleep:
			vlm.sleep()
			vlm.wake()


# The walls over to the other lightsynth: a still of the one there now, fading to the other, live.
func _swap(w: int) -> void:
	var old: Exhibit = vlm if shown == 0 else vlm2
	var new: Exhibit = vlm if w == 0 else vlm2
	if old.picture_image != null and old.pic_w > 0:
		_wall_param("before", ImageTexture.create_from_image(old.picture_image))
		blend = 0.0
	_wall_param("picture", new.picture)
	shown = w


func _look_set(key: String, value: int) -> void:
	match key:
		"vlm_auto": vlm.command(2, value)
		"vlm_order": vlm.command(3, value)
		"vlm_gain": vlm.command(4, value)
		"vlm2_auto": vlm2.command(2, value)
		"vlm2_seconds": vlm2.command(3, value)
		"vlm2_order": vlm2.command(6, value)
		"vlm2_beat": vlm2.command(4, value)
		"tour":
			if value == 1: vlm2.command(1, EFFECTS[clampi(stretch, 0, EFFECTS.size() - 1)])
			elif int(desk.look.vlm2_effect) >= 0: vlm2.command(1, int(desk.look.vlm2_effect))
	vlm.program_args = _vlm_args()
	vlm2.program_args = _vlm2_args()


# An effect picked in the panel: that lightsynth has the walls from now on.
func _pick(which: int, cell: int) -> void:
	if which == 0:
		desk.look.vlm_effect = cell
		desk.look.walls = 0
		vlm.command(1, cell / 9, cell % 9 + 1)
	else:
		desk.look.vlm2_effect = cell
		desk.look.tour = 0
		desk.look.walls = 1
		vlm2.command(1, cell)
	vlm.program_args = _vlm_args()
	vlm2.program_args = _vlm2_args()


func _now_of(which: int) -> int:
	if which == 0: return int(desk.look.vlm_effect) if int(desk.look.vlm_auto) == 0 else -1   # (the flat VLM says nothing of its effect)
	return vlm_effect


func _random(which: int) -> void:
	if which == 0 or (which > 1 and shown == 0):
		vlm.command(5)
		desk.look.vlm_effect = -1
	else:
		vlm2.command(5)
		desk.look.tour = 0


# Every setting told again (RESET; the visitor left with changes unsaved).
func _tell_all() -> void:
	var look: Dictionary = desk.look
	vlm.command(2, int(look.vlm_auto))
	vlm.command(3, int(look.vlm_order))
	vlm.command(4, int(look.vlm_gain))
	vlm2.command(2, int(look.vlm2_auto))
	vlm2.command(3, int(look.vlm2_seconds))
	vlm2.command(6, int(look.vlm2_order))
	vlm2.command(4, int(look.vlm2_beat))
	vlm2.command(1, EFFECTS[clampi(stretch, 0, EFFECTS.size() - 1)] if int(look.tour) == 1 or int(look.vlm2_effect) < 0 else int(look.vlm2_effect))
	vlm.program_args = _vlm_args()
	vlm2.program_args = _vlm2_args()


func state_text() -> String:
	return "room 5: the tunnel's VLM2 %s, stretch %d (effect %d)   music %s" % ["off" if vlm2.asleep else "on, %d pictures" % vlm2.taken,
		stretch, vlm_effect, "none" if music == null else ("%.0f dB" % music.volume_db if music.playing else "quiet")]
