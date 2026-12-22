# THE CORRIDOR TO THE HOLODECK, DRESSED (owner 2026-12-19: "a visual overhaul to the corridor between the drum, arcade
# and holodeck, currently this space has nothing going on. We could use the Neon Rev video wall we lost in an earlier
# revision here. This space should be classy and complete feeling. The door to the arcade can feel messy as its vibe
# spills out a little into the corridor. At the Holodeck end I downloaded this door"). room8.gd owns the places (where
# one may walk, the door's leaves, the portals); this is what they look like, built from 0 like the rest of room8
# (the node is lifted with it). In the order of the walk, north from the Tower's landing:
#   THE GALLERY    11 m: a dark timber floor with a navy runner between brass inlays, a timber dado under charcoal
#                  cloth, a dropped ceiling raft with a warm cove either side and small downlights. All down the
#                  west wall THE VIDEO WALL: Neon Rev's scene 25 (Museum\loops\neonrev_25.ogv, the film made for
#                  Revolution's hall, 2026-12-16; three widths of it side by side, each the mirror of the last - never
#                  stretched), its colours on the floor and the cloth opposite (the film's light track, as then).
#   THE ARCADE'S DOORWAY, halfway on the east: the mess that came out of it - its frame's paint gone, a leak down
#                  the cloth, the runner trodden grey and gummed, hazard tape, a bin bag, a can, a box, a tag, and
#                  its neon on the wall opposite; the downlight there is failing.
#   THE ANTECHAMBER, the last 3.6 m: wider and higher, plate metal and a dark rubber floor - the ship's side of the
#                  house. In its end THE DOOR (Museum\models\holodeck_door.glb, tools/museum/holodeck_door.py from the
#                  owner's download): a housing with a recess, two leaves (room8.gd slides them), HOLODECK over it.
# Lamps: the downlights throw shadows; the wall's colours and the cove's fill light only this file's own things
# (render layer bit 16, COR) - none reaches the arcade through the wall.
# Tests: --x=warp22 (the corridor), corlookN (0 from the landing's door, 1 the video wall, 2 the arcade's doorway,
# 3 the antechamber and the door, 4 back from the door), corsteady (the failing lamp steady).
extends Node3D
const Paths := preload("res://paths.gd")

const Look := preload("res://look.gd")
const Ui := preload("res://ui.gd")
const VIS := 512 | 1024            # room6.gd's VIS: what the camera draws out here
const COR := 1 << 15               # this file's own things: what its decals lie on and its lamps without shadows light
const WALL := 0.2
const DADO := 0.82                 # the timber dado's height
const RUNNER := 1.05               # the runner: this far either side of the middle
const SCREEN_Y := 0.98             # the video wall: its foot
const SCREEN_H := 1.7
const TILES := 1                   # the film once, in the wall's middle (owner 2026-12-19: "just one repeat of the image rather than 3, centred")
const WARM := Color(1.0, 0.8, 0.58)
const BRASS := Color(0.86, 0.66, 0.36)

const FILM_SHADER := """shader_type spatial;
uniform sampler2D film : source_color, filter_linear, hint_default_black;
uniform float has_film = 0.0;
uniform float tiles = 3.0;
uniform float gain = 1.5;
uniform float lit = 1.0;
void fragment() {
	float t = fract(UV.x * tiles * 0.5) * 2.0;
	float m = t > 1.0 ? 2.0 - t : t;                 // (each width the mirror of the last: no seam)
	vec3 c;
	if (has_film > 0.5) c = texture(film, vec2(clamp(m, 0.002, 0.998), UV.y)).rgb;
	else {   // (no film here: slow soft bands, so the wall is not dead)
		float a = sin(UV.x * 9.0 + TIME * 0.21) * 0.5 + 0.5;
		float b = sin(UV.x * 5.0 - UV.y * 3.0 - TIME * 0.13) * 0.5 + 0.5;
		c = mix(vec3(0.05, 0.0, 0.22), vec3(0.75, 0.12, 0.42), a) * (0.3 + 0.7 * b);
	}
	ALBEDO = vec3(0.004);
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
	EMISSION = c * gain * lit;
}
"""

var room: Node                      # room8.gd
var root := ""
var cx := 0.0
var z0 := 0.0                       # the gallery's south end (the Tower's wall)
var za := 0.0                       # where it opens into the antechamber
var z1 := 0.0                       # the door's plane
var pz := 0.0                       # the arcade's doorway: its middle
var w := 3.0
var h := 3.2
var ante := Vector2(5.6, 3.6)       # the antechamber: across, high
var door_scale := 1.15
var film: VideoStreamPlayer
var film_mat: ShaderMaterial
var track := {}
var wash: Array[OmniLight3D] = []
var wash_col: Array[Color] = []
var lamps: Array = []               # [light, its energy, its flicker's kind (0 steady, 1 failing, 2 the arcade's neon)]
var glows: Array = []               # [material, its energy, the kind]
var lit := 0.0
var steady := false
var t := 0.0
var rng := RandomNumberGenerator.new()


func setup(room_: Node) -> void:
	room = room_
	root = room.root
	cx = room.cx
	z0 = room.z0
	za = room.za
	z1 = room.z1
	pz = room.pz
	w = room.room7.COR.x
	h = room.room7.COR.y
	ante = room.ANTE
	door_scale = room.DOOR_SCALE
	rng.seed = 2009
	_gallery()
	_mouth()
	_video_wall()
	_spill()
	_antechamber()
	_mark(self)


# Everything here on the camera's layers and this file's own bit; a lamp without shadows lights that bit alone.
func _mark(n: Node) -> void:
	if n is Light3D:
		var l := n as Light3D
		l.layers = VIS
		l.light_cull_mask = (16 | VIS | COR) if l.shadow_enabled else COR
	elif n is Decal:
		(n as Decal).layers = VIS
	elif n is VisualInstance3D:
		(n as VisualInstance3D).layers = VIS | COR
	for c in n.get_children(): _mark(c)


# A surface for this set: the kit's, without its occlusion map (three more samples a pixel on every wall; the
# screen's own ambient occlusion does it - the performance pass, 2026-12-19).
func _surf(name: String, tint: Color, metres: float, rough := 1.0, relief := 1.0) -> StandardMaterial3D:
	var m := Look.surface(name, tint, metres, true, rough, relief).duplicate() as StandardMaterial3D
	m.ao_enabled = false
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return m


func _box(a: Vector3, b: Vector3, mat: Material) -> MeshInstance3D:
	return Look.box(self, a, b, mat, VIS | COR)


func _metal(name: String, tint: Color, metres: float, rough := 1.0, metal := 0.85) -> StandardMaterial3D:
	var m := Look.surface(name, tint, metres, true, rough).duplicate() as StandardMaterial3D
	m.metallic = metal
	m.metallic_specular = 0.6
	return m


func _glow(colour: Color, energy: float, kind := 0) -> StandardMaterial3D:
	var m := Look.glow(colour, energy)
	glows.append([m, energy, kind])
	return m


func _lamp(l: Light3D, kind := 0) -> Light3D:
	lamps.append([l, l.light_energy, kind])
	return l


func _text(text: String, at: Vector3, yaw: float, size: float, weight: int, colour: Color, spacing := 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = Ui.weight(weight)
	l.font_size = 96
	l.pixel_size = size / 96.0
	l.modulate = colour
	l.shaded = false
	l.double_sided = false
	l.position = at
	l.rotation.y = yaw
	if spacing != 0.0:
		var f := FontVariation.new()
		f.base_font = Ui.weight(weight)
		f.spacing_glyph = int(spacing * 96.0)
		l.font = f
	add_child(l)
	return l


# ------------------------------------------------------------------------------------------------- the gallery

func _gallery() -> void:
	var l := cx - w / 2.0
	var r := cx + w / 2.0
	var timber := _surf("wood_51", Color(0.8, 0.74, 0.7), 1.4, 0.55)
	var cloth := _surf("fabric_61", Color(0.44, 0.44, 0.5), 0.5, 1.0, 0.7)
	var brass := _metal("metal_brushed", BRASS, 0.6, 0.55)
	var dark := Look.paint(Color(0.035, 0.035, 0.042), 0.75)
	# the floor (a hair under the ramp's landing, which it runs under at the Tower's wall); the runner on it
	var boards := _surf("wood_51", Color(0.62, 0.56, 0.54), 1.6, 0.42)
	_box(Vector3(l - WALL, -0.2, za), Vector3(r + WALL, -0.005, z0 + 0.02), boards)
	_box(Vector3(l, -0.2, z0 + 0.02), Vector3(r, -0.03, z0 + 0.2), boards)   # (under the threshold, inside the mouth's casing: the landing ends at the mouth's east side - further out, it stuck out past it)
	_box(Vector3(cx - RUNNER, -0.005, za + 0.25), Vector3(cx + RUNNER, 0.007, z0 - 0.25), _surf("carpet_12", Color(0.75, 0.78, 0.95), 0.8))
	for s in [-1.0, 1.0]:
		_box(Vector3(cx + s * (RUNNER + 0.012) - 0.012, -0.005, za + 0.25), Vector3(cx + s * (RUNNER + 0.012) + 0.012, 0.009, z0 - 0.25), brass)
	# the ceiling: dark, a raft dropped under it with a cove of warm light either side
	_box(Vector3(l - WALL, h, za + WALL), Vector3(r + WALL, h + 0.2, z0), dark)
	_box(Vector3(l - WALL, h + 0.012, z0), Vector3(r + WALL, h + 0.2, z0 + 0.12), dark)   # (over the Tower's lintel, not in its plane)
	_box(Vector3(cx - 0.95, h - 0.14, za + 0.4), Vector3(cx + 0.95, h - 0.001, z0 - 0.2), _surf("plaster_painted", Color(0.2, 0.2, 0.22), 2.0))
	for s in [-1.0, 1.0]:
		_box(Vector3(cx + s * 0.955 - 0.01, h - 0.1, za + 0.45), Vector3(cx + s * 0.955 + 0.01, h - 0.035, z0 - 0.25), _glow(WARM, 5.0))
	# the walls: cloth; a timber dado, a brass cap on it, a skirting
	var zw := za + WALL   # (the antechamber's returns stand in the gallery's last WALL: the cloth starts after them)
	_box(Vector3(l - WALL, 0, zw), Vector3(l, h, z0 + 0.1), cloth)
	_box(Vector3(r, 0, zw), Vector3(r + WALL, h, pz - room.P_DOOR.x / 2.0), cloth)
	_box(Vector3(r, 0, pz + room.P_DOOR.x / 2.0), Vector3(r + WALL, h, z0 + 0.1), cloth)
	_box(Vector3(r, room.P_DOOR.y, pz - room.P_DOOR.x / 2.0), Vector3(r + WALL, h, pz + room.P_DOOR.x / 2.0), cloth)
	for run in [[l, 1.0, zw, z0 + 0.1], [r, -1.0, zw, pz - room.P_DOOR.x / 2.0 - 0.07], [r, -1.0, pz + room.P_DOOR.x / 2.0 + 0.07, z0 + 0.1]]:
		var x: float = run[0]
		var side := Vector3(run[1], 0, 0)
		Look.trim(self, Vector3(x, 0.0, run[2]), Vector3(x, 0.0, run[3]), side, DADO, 0.022, timber, VIS | COR)
		Look.trim(self, Vector3(x, DADO, run[2]), Vector3(x, DADO, run[3]), side, 0.028, 0.036, brass, VIS | COR)
		Look.trim(self, Vector3(x, 0.0, run[2]), Vector3(x, 0.0, run[3]), side, 0.11, 0.034, dark, VIS | COR)
		Look.trim(self, Vector3(x, h - 0.09, run[2]), Vector3(x, h - 0.09, run[3]), side, 0.09, 0.03, dark, VIS | COR)
	# the east wall's cloth in panels: slim brass uprights (not where the arcade's sign and its doorway are)
	var z := z0 - 1.1
	while z > za + 0.5:
		if absf(z - pz) > room.P_DOOR.x / 2.0 + 1.25:
			_box(Vector3(r - 0.008, DADO + 0.03, z - 0.008), Vector3(r, h - 0.09, z + 0.008), brass)
		z -= 1.1
	# downlights along the raft: warm, each a pool on the runner (the one by the arcade's doorway is failing)
	var n := 4
	for i in n:
		var lz := lerpf(z0 - 1.6, za + 1.4, float(i) / (n - 1))
		var near_arcade := absf(lz - pz) < 1.8
		_box(Vector3(cx - 0.07, h - 0.15, lz - 0.07), Vector3(cx + 0.07, h - 0.139, lz + 0.07), _glow(WARM, 5.0, 1 if near_arcade else 0))
		_lamp(Look.spot(self, Vector3(cx, h - 0.17, lz), Vector3(cx, 0, lz), WARM, 4.6, 6.5, 52.0, 0xFFFFF if near_arcade else COR, near_arcade), 1 if near_arcade else 0)
	# the cove's fill on the cloth (no shadows: this file's things only)
	for i in 2:   # (two, each reaching its half: three overlapped everywhere)
		_lamp(Look.omni(self, Vector3(cx, h - 0.5, lerpf(z0 - 2.9, za + 2.9, float(i))), WARM, 1.25, 5.2, COR, false))
	# a bench against the east wall beyond the arcade's doorway, facing the wall
	var bz0: float = room.bench.y
	var bz1: float = room.bench.x
	_box(Vector3(r - 0.46, 0.34, bz1), Vector3(r - 0.03, 0.4, bz0), timber)
	for bz in [bz0 - 0.12, bz1 + 0.12]:
		_box(Vector3(r - 0.42, 0, bz - 0.03), Vector3(r - 0.07, 0.34, bz + 0.03), brass)
	var pad := Look.cushion(Vector3(0.4, 0.1, 2.14), _surf("fabric_26", Color(0.42, 0.34, 0.5), 0.4), VIS | COR)
	pad.position = Vector3(r - 0.245, 0.44, (bz0 + bz1) / 2.0)
	add_child(pad)


# THE VIDEO WALL: a slim black frame on the west wall above the dado, the film in it; its caption on a brass plate.
func _video_wall() -> void:
	var l := cx - w / 2.0
	var long := SCREEN_H * 16.0 / 9.0 * TILES
	var zs := (z0 + za) / 2.0 + long / 2.0           # its south end: the film in the wall's middle
	var zn := zs - long
	var black := Look.paint(Color(0.012, 0.012, 0.014), 0.25, 0.3)
	_box(Vector3(l, SCREEN_Y - 0.05, zn - 0.05), Vector3(l + 0.045, SCREEN_Y + SCREEN_H + 0.05, zs + 0.05), black)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(long, SCREEN_H)
	q.mesh = qm
	q.position = Vector3(l + 0.047, SCREEN_Y + SCREEN_H / 2.0, (zs + zn) / 2.0)
	q.rotation.y = PI / 2.0
	film_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = FILM_SHADER
	film_mat.shader = sh
	film_mat.set_shader_parameter("tiles", float(TILES))
	q.material_override = film_mat
	add_child(q)
	var file := Paths.at("Museum/loops/neonrev_25.ogv")
	if FileAccess.file_exists(file):
		film = VideoStreamPlayer.new()
		var vs := VideoStreamTheora.new()
		vs.file = Paths.small_of(file)   # (the Deck's copy, 960 x 540: tools/museum/film_small.py; its light track the full film's)
		film.stream = vs
		film.loop = true
		film.volume_db = -80.0
		film.visible = false
		add_child(film)
		film_mat.set_shader_parameter("has_film", 1.0)
		var tr := file.get_basename() + ".light.json"
		if FileAccess.file_exists(tr):
			var j = JSON.parse_string(FileAccess.get_file_as_string(tr))
			if typeof(j) == TYPE_DICTIONARY and j.has("frames"): track = j
	# its colours into the gallery: a lamp before each width's two halves (the track's bands, mirrored as the film is)
	for i in TILES * 2:
		var o := Look.omni(self, Vector3(l + 1.0, SCREEN_Y + SCREEN_H * 0.45, zs - (i + 0.5) * long / (TILES * 2)), Color(1, 1, 1), 0.0, 4.2, COR, false)
		o.light_specular = 0.0
		wash.append(o)
		wash_col.append(Color(0, 0, 0))
	# the caption: a brass plate under the wall's south end
	var brass := _metal("metal_brushed", BRASS, 0.6, 0.5)
	var zc := (zs + zn) / 2.0
	_box(Vector3(l + 0.022, DADO - 0.2, zc - 0.61), Vector3(l + 0.03, DADO - 0.04, zc + 0.61), brass)
	_text("NEON REVOLUTION", Vector3(l + 0.031, DADO - 0.085, zc), PI / 2.0, 0.05, 650, Color(0.08, 0.06, 0.03), 0.012)
	_text("Gridrunner Revolution's light synthesizer, scene 25", Vector3(l + 0.031, DADO - 0.15, zc), PI / 2.0, 0.026, 450, Color(0.1, 0.08, 0.04))


# THE MOUTH, at the Tower (owner 2026-12-19: "the join from the ramp to the corridor is messy, let's clean up those
# surfaces"): a straight corridor met a round wall and a curved landing - the cloth walls, the dado and the ceiling
# ended raw a hand inside the Tower, the wall's opening (no thickness) stood 6 cm wide of them, and between the
# boards' end and the landing's curved edge a wedge of the lower boards showed. Now a dark casing round the mouth,
# standing proud into the Tower and a lip inside the corridor's width - every end is inside it - and a brass
# threshold across the floor between its jambs, over the boards' end and the landing's edge.
func _mouth() -> void:
	var casing := Look.paint(Color(0.05, 0.05, 0.06), 0.5, 0.3)
	var zb := z0 - 0.06          # its back, inside the corridor
	var zf := z0 + 0.24          # its face, in the Tower
	var lip := 0.06
	var wide := 0.3              # past the corridor's width either side
	for s in [-1.0, 1.0]:
		var x0: float = cx + s * (w / 2.0 - lip)
		var x1: float = cx + s * (w / 2.0 + wide)
		_box(Vector3(minf(x0, x1), -0.2, zb), Vector3(maxf(x0, x1), h + 0.14, zf), casing)
	_box(Vector3(cx - w / 2.0 + lip, h - lip, zb), Vector3(cx + w / 2.0 - lip, h + 0.14, zf), casing)
	_box(Vector3(cx - w / 2.0 + lip, -0.03, z0 - 0.1), Vector3(cx + w / 2.0 - lip, 0.012, zf - 0.02), _metal("metal_brushed", BRASS, 0.6, 0.5))


# THE ARCADE'S SPILL: what came out of its doorway.
func _spill() -> void:
	var r := cx + w / 2.0
	var l := cx - w / 2.0
	var dw: float = room.P_DOOR.x
	var dh: float = room.P_DOOR.y
	# the doorway's frame: paint that has given up
	Look.frame(self, Vector3(r + 0.035, 0, pz), dw - 0.014, dh - 0.007, 0.13, false, _surf("paint_peeling", Color(0.3, 0.22, 0.27), 0.7), VIS | COR)
	# decals: on this file's own surfaces
	var pics := {}
	for name in ["leak_01", "leak_04", "gum_01", "gum_02"]:
		pics[name] = Look.picture("decals/%s/color.png" % name)
	for name in ["wear", "stain_a", "stain_b", "ring_a"]:
		pics[name] = Look.picture("art/arcade/%s.png" % name)
	var wall_n := Vector3(-1, 0, 0)       # (out of the east wall)
	var along := Vector3(0, 0, -1)        # (a picture's right, facing the east wall)
	# the runner trodden grey out of the doorway, fanning both ways; stains, rings where cans stood, gum
	_decal(pics.wear, Vector3(r - 0.75, 0, pz), Vector3.UP, along, Vector2(2.6, 1.7), Color(1, 1, 1, 0.75))
	_decal(pics.wear, Vector3(cx + 0.1, 0, pz - 0.3), Vector3.UP, Vector3(1, 0, 0.3), Vector2(2.3, 1.5), Color(1, 1, 1, 0.45))
	_decal(pics.stain_a, Vector3(r - 0.55, 0, pz + 0.75), Vector3.UP, along, Vector2(1.1, 1.1), Color(1, 1, 1, 0.8))
	_decal(pics.stain_b, Vector3(cx + 0.35, 0, pz - 0.9), Vector3.UP, Vector3(1, 0, 0), Vector2(0.9, 0.9), Color(1, 1, 1, 0.6))
	_decal(pics.ring_a, Vector3(r - 0.3, 0, pz - 1.05), Vector3.UP, along, Vector2(0.32, 0.32), Color(1, 1, 1, 0.8))
	for g in [[0.5, 0.35, "gum_01"], [0.95, -0.5, "gum_02"], [1.3, 0.15, "gum_01"], [0.25, -1.3, "gum_02"], [1.75, 0.8, "gum_01"]]:
		_decal(pics[g[2]], Vector3(r - g[0], 0, pz + g[1]), Vector3.UP, Vector3(cos(g[0] * 9.0), 0, sin(g[0] * 9.0)), Vector2(0.22, 0.22), Color(1, 1, 1, 0.9))
	# a leak down the cloth from the sign's wiring, grime at the dado, a tag (the hazard tape on the floor: gone - owner 2026-12-19, "a stripe of yellow ... makes no sense")
	_decal(pics.leak_04, Vector3(r, 1.95, pz - 1.25), wall_n, along, Vector2(0.7, 2.3), Color(1, 1, 1, 0.8))
	_decal(pics.leak_01, Vector3(r, 2.3, pz + 1.3), wall_n, along, Vector2(0.55, 1.6), Color(1, 1, 1, 0.6))
	_decal(pics.stain_b, Vector3(r, 0.45, pz + 1.15), wall_n, along, Vector2(1.2, 0.9), Color(1, 1, 1, 0.55))
	_decal(pics.stain_a, Vector3(r, 0.4, pz - 1.2), wall_n, along, Vector2(1.0, 0.8), Color(1, 1, 1, 0.5))
	# what was put down outside and left
	Look.prop(self, "trashbag", Vector3(r - 0.34, 0, pz + 1.15), 0.7, VIS | COR)
	Look.prop(self, "can_rusted", Vector3(r - 0.3, 0, pz - 1.05), 1.9, VIS | COR)
	Look.prop(self, "cardboard_box_01", Vector3(r - 0.36, 0, pz + 1.75), 0.3, VIS | COR)
	var can := Look.prop(self, "can_rusted", Vector3(cx + 0.55, 0.035, pz - 0.4), 0.4, VIS | COR)
	if can != null: can.rotation.x = PI / 2.0
	# its neon out through the doorway onto the wall and floor opposite: pink, and the room's sick green behind it
	_lamp(Look.spot(self, Vector3(r + 0.9, 1.5, pz), Vector3(l, 1.0, pz), Color(1.0, 0.28, 0.6), 1.3, 5.5, 34.0), 2)
	_lamp(Look.omni(self, Vector3(r - 0.3, 2.45, pz), Color(1.0, 0.3, 0.14), 0.5, 2.6, COR, false), 2)


func _decal(tex: Texture2D, at: Vector3, normal: Vector3, right: Vector3, size: Vector2, tint: Color) -> void:
	if tex == null or tint.a <= 0.0: return
	Look.decal(self, tex, at, normal, right, size, COR, VIS, 0.07, tint)


# ------------------------------------------------------------------------------------------------- the antechamber

# (owner 2026-12-19: "quite metallic and shiny. Can we give this more of the matte beige look of Star Trek TNG? warmer
# sci fi tone": nothing here is metal now - moulded beige panels, taupe ribs, a warm grey carpet, warm light.)
const BEIGE := Color(0.66, 0.58, 0.46)
const TAUPE := Color(0.4, 0.35, 0.29)
const WARM_LIGHT := Color(1.0, 0.88, 0.7)

func _antechamber() -> void:
	var hw := ante.x / 2.0
	var ah := ante.y
	var l := cx - w / 2.0
	var r := cx + w / 2.0
	var panels := _surf("fabric_panel", Color(0.86, 0.76, 0.62), 1.1, 1.0, 0.5)
	var plate := Look.paint(BEIGE, 0.82)
	var rib := Look.paint(TAUPE, 0.7)
	var dark := Look.paint(Color(0.1, 0.085, 0.07), 0.8)
	# the floor: a warm grey carpet, a taupe threshold where the gallery's timber ends
	_box(Vector3(cx - hw - WALL, -0.2, z1 - WALL), Vector3(cx + hw + WALL, -0.005, za), _surf("carpet_12", Color(0.62, 0.55, 0.5), 0.9))
	_box(Vector3(l, -0.005, za - 0.06), Vector3(r, 0.008, za + 0.06), rib)
	# the ceiling, the side walls, the end wall round the door's leaves (a hair behind the housing's back: not in its
	# plane), the returns either side of the gallery's mouth
	var back := z1 - 0.012
	_box(Vector3(cx - hw - WALL, ah, z1 - WALL), Vector3(cx + hw + WALL, ah + 0.2, za + WALL), dark)
	_box(Vector3(cx - hw - WALL, 0, z1 - WALL), Vector3(cx - hw, ah, za + WALL), panels)
	_box(Vector3(cx + hw, 0, z1 - WALL), Vector3(cx + hw + WALL, ah, za + WALL), panels)
	var open: Vector2 = room.DOOR
	_box(Vector3(cx - hw, 0, z1 - WALL), Vector3(cx - open.x / 2.0, ah, back), plate)
	_box(Vector3(cx + open.x / 2.0, 0, z1 - WALL), Vector3(cx + hw, ah, back), plate)
	_box(Vector3(cx - open.x / 2.0, open.y, z1 - WALL), Vector3(cx + open.x / 2.0, ah, back), plate)
	_box(Vector3(cx - hw, 0, za), Vector3(l, ah, za + WALL), plate)
	_box(Vector3(r, 0, za), Vector3(cx + hw, ah, za + WALL), plate)
	_box(Vector3(l, h, za), Vector3(r, ah, za + WALL), plate)   # (over the gallery's mouth)
	# ribs up the side walls and over, a strip of warm light in each; a band of light at the walls' feet
	for i in 3:
		var z := lerpf(za - 0.55, z1 + 0.55, i / 2.0)
		for s in [-1.0, 1.0]:
			_box(Vector3(cx + s * hw - (0.09 if s > 0.0 else 0.0), 0, z - 0.09), Vector3(cx + s * hw + (0.09 if s < 0.0 else 0.0), ah - 0.09, z + 0.09), rib)
			_box(Vector3(cx + s * (hw - 0.094) - 0.004, 0.25, z - 0.02), Vector3(cx + s * (hw - 0.094) + 0.004, ah - 0.35, z + 0.02), _glow(WARM_LIGHT, 2.2))
		_box(Vector3(cx - hw, ah - 0.09, z - 0.09), Vector3(cx + hw, ah - 0.001, z + 0.09), rib)
	for s in [-1.0, 1.0]:
		_box(Vector3(cx + s * (hw - 0.02) - 0.02, 0.0, z1 + 0.05), Vector3(cx + s * (hw - 0.02) + 0.02, 0.05, za - 0.05), _glow(WARM_LIGHT, 1.3))
	# THE DOOR'S HOUSING (the leaves: room8.gd)
	var housing := door_model(self, Vector3(cx, DOOR_UP, z1), 0.0, VIS | COR)
	if housing == null:   # (no model here: a plain frame, so the door still reads)
		Look.frame(self, Vector3(cx, 0, z1 + 0.05), open.x, open.y, 0.1, true, rib, VIS | COR)
	# HOLODECK on the housing's own brow, over the recess; the light on it and down the housing's face
	_text("HOLODECK", Vector3(cx, 2.4 * door_scale / 1.15, z1 + 1.13 * door_scale + 0.012), 0.0, 0.13, 400, Color(1.0, 0.9, 0.72), 0.05)
	_box(Vector3(cx - 1.6, 2.5 * door_scale + 0.14, z1 + 0.012), Vector3(cx + 1.6, 2.5 * door_scale + 0.155, z1 + 0.02), _glow(WARM_LIGHT, 2.2))
	_lamp(Look.spot(self, Vector3(cx, ah - 0.12, z1 + 3.1), Vector3(cx, 1.1, z1 + 0.9), WARM_LIGHT, 7.0, 8.0, 58.0))
	_lamp(Look.omni(self, Vector3(cx, ah - 0.6, (za + z1) / 2.0), WARM_LIGHT, 2.4, 5.5, COR, false))
	_lamp(Look.omni(self, Vector3(cx, 1.9, z1 + 0.75), WARM_LIGHT, 0.9, 2.6, COR, false))   # (in the recess)


# A LEAF of the door: matte, a paler beige than the housing, two dark grooves across it - and drawn only in the
# doorway (owner 2026-12-19: open, the leaves showed beside the housing that stands free in the holodeck; here they
# go into the jamb and are gone).
const LEAF_SHADER := """shader_type spatial;
uniform vec3 colour : source_color = vec3(0.6, 0.54, 0.44);
uniform float centre = 0.0;        // the doorway's middle (world x)
uniform float reach = 1.0;         // drawn this far either side of it
instance uniform float base_y = 0.0;   // the leaf's middle over the sill (its mesh is a box about its own middle)
instance uniform float seam_x = 0.0;   // its meeting edge (its own x)
varying vec3 wp;
varying vec3 lp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lp = VERTEX + vec3(0.0, base_y, 0.0);
}
void fragment() {
	if (abs(wp.x - centre) > reach) discard;
	float g = max(1.0 - smoothstep(0.006, 0.012, abs(lp.y - 0.62)), 1.0 - smoothstep(0.006, 0.012, abs(lp.y - 1.52)));
	float band = step(0.62, lp.y) * step(lp.y, 1.52);
	float seam = 1.0 - smoothstep(0.004, 0.01, abs(lp.x - seam_x));   // (the line where the two meet)
	ALBEDO = colour * mix(1.0, 0.86, band) * (1.0 - 0.6 * max(g, seam));
	ROUGHNESS = 0.8;
	SPECULAR = 0.3;
}
"""
const LEAF_W := 1.04               # a leaf: from the middle to inside its jamb (the model's own metres; the jambs' faces at 1.034)
const LEAF_FOOT := -0.114
const LEAF_TOP := 2.26              # (into the lintel)
const DOOR_UP := 0.01              # the model's sill is at its 0: this far over the floors (not in the grid's plane)
var leaf_mat: ShaderMaterial


# The door's housing set down: its plane at `at`, its recess towards +z turned by yaw. The surfaces by name (the
# model has none of its own). Returns null where the museum has not got the model.
func door_model(parent: Node3D, at: Vector3, yaw: float, layers: int, leaves := false) -> Node3D:
	var m := Look.model("holodeck_door.glb", layers)
	if m == null: return null
	if leaf_mat == null:
		var sh := Shader.new()
		sh.code = LEAF_SHADER
		leaf_mat = ShaderMaterial.new()
		leaf_mat.shader = sh
		leaf_mat.set_shader_parameter("centre", cx)
		leaf_mat.set_shader_parameter("reach", LEAF_W * door_scale)
	# THE LEAVES, OURS (owner 2026-12-19: "two elements, a frame and the interior. When they slide out, the interior
	# section disappears" and "a black area around the double doors before they open. Let's extend the door width so
	# they fill the space"): the model's leaves were a panel and a strip each, 5 cm short of the jambs. Now each a
	# plain slab from the middle INTO its jamb, one piece: it slides whole, and is drawn only between the jambs.
	if leaves:
		m.free()   # (the model was only the sign that the museum has it: never put in the tree, it leaked at the end)
		var set := Node3D.new()
		for s in [-1.0, 1.0]:
			var mi := MeshInstance3D.new()
			mi.name = "leaf_l" if s < 0.0 else "leaf_r"
			var box := BoxMesh.new()
			box.size = Vector3(LEAF_W, LEAF_TOP - LEAF_FOOT, 0.081)
			mi.mesh = box
			mi.position = Vector3(s * LEAF_W / 2.0, (LEAF_TOP + LEAF_FOOT) / 2.0, 0.0405)
			mi.material_override = leaf_mat
			mi.set_instance_shader_parameter("base_y", mi.position.y)
			mi.set_instance_shader_parameter("seam_x", -s * LEAF_W / 2.0)
			mi.layers = layers
			set.add_child(mi)
		parent.add_child(set)
		set.position = at
		set.rotation.y = yaw
		set.scale = Vector3.ONE * door_scale
		return set
	var mats := {
		"body": Look.paint(BEIGE, 0.8),
		"inner": Look.paint(TAUPE, 0.75),
		"sill": Look.paint(Color(0.2, 0.175, 0.15), 0.85),
		"panel": Look.glow(Color(1.0, 0.6, 0.2), 2.2),
		"leaf": leaf_mat,
	}
	for mi in Look.meshes(m):
		var is_leaf := str(mi.name).begins_with("leaf")
		if is_leaf != leaves:
			mi.visible = false
			continue
		for s in mi.mesh.get_surface_count():
			var mat: Material = mi.mesh.surface_get_material(s)
			var name := mat.resource_name if mat != null else "body"
			mi.set_surface_override_material(s, mats.get(name, mats.body))
	parent.add_child(m)
	m.position = at
	m.rotation.y = yaw
	m.scale = Vector3.ONE * door_scale
	return m


# ------------------------------------------------------------------------------------------------- every frame

# on: the corridor is seen (the visitor in it, or in the Tower); k: its light, 0 .. 1.
var film_rest := false   # (arcade.gd unseen: a cabinet's game fills the view)
func update(delta: float, on: bool, k: float) -> void:
	t += delta
	lit = k
	if film != null:
		if on and not film.is_playing(): film.play()
		film.paused = not on or film_rest
		if film.is_playing(): film_mat.set_shader_parameter("film", film.get_video_texture())
	film_mat.set_shader_parameter("lit", k)
	# the wall's colours on the floor and the cloth: the film's frame now, by its light track
	var cols: Array = []
	if on and film != null and film.is_playing() and not track.is_empty():
		var order: Array = track["order"]
		var f: int = int(order[int(film.stream_position * float(track["fps"])) % order.size()])
		var px: Array = track["frames"][f]
		var bands := int(track["bands"])
		for i in wash.size():
			var u := (i + 0.5) / 2.0                      # (in widths: each half a width)
			var m := fposmod(u, 2.0)
			if m > 1.0: m = 2.0 - m
			var b := clampi(int(m * bands), 0, bands - 1)
			cols.append(Color8(int(px[b * 3]), int(px[b * 3 + 1]), int(px[b * 3 + 2])))
	var e := 1.0 - exp(-8.0 * delta)
	for i in wash.size():
		wash_col[i] = wash_col[i].lerp(cols[i] if not cols.is_empty() else Color(0, 0, 0), e)
		var c := wash_col[i]
		var m := maxf(c.r, maxf(c.g, c.b))
		if m > 0.0: wash[i].light_color = Color(c.r / m, c.g / m, c.b / m)
		wash[i].light_energy = 2.4 * m * k
	# the failing downlight by the arcade's doorway, the arcade's neon: small, eased, never a strobe
	var fail := 1.0
	var neon := 1.0
	if not steady:
		var n := sin(t * 2.1) * sin(t * 3.7 + 1.0)
		fail = 0.62 + 0.38 * smoothstep(-0.5, 0.2, sin(t * 0.9) + 0.5 * sin(t * 5.3) + 0.25 * sin(t * 13.0))
		neon = 0.8 + 0.2 * n
	_fail = lerpf(_fail, fail, 1.0 - exp(-delta / 0.07))
	for row in lamps:
		var l: Light3D = row[0]
		l.light_energy = row[1] * k * (_fail if row[2] == 1 else neon if row[2] == 2 else 1.0)
	for row in glows:
		var m: StandardMaterial3D = row[0]
		m.emission_energy_multiplier = row[1] * (_fail if row[2] == 1 else 1.0)

var _fail := 1.0
