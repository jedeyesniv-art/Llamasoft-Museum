extends Node3D
# THE BEDROOM (owner's design 2026-12-15) - a small space after two big ones. A small door in the middle of the
# Psychedelia wall (room2.gd cuts it), a corridor 5 m west, a left turn, 5 m south, a bedroom door, and a British
# boy's bedroom of the 1980s at night: dark but for the desk in the corner - an Atari ST, a small lamp - and the
# light through the other door, ajar (the way on: to come). A bed with a pixel llama bedspread, Llamasoft art as
# posters, a bin with Zzap! 64s sticking out, a wardrobe full of Peruvian jumpers (A opens it), and on the desk a
# DISK BOX with our Atari ST games.
#
# AT THE DESK: A at the chair sits the visitor down (the view free, the feet not). Looking at the disk box, A
# brings it close: left / right flips through the disks (their labels: art/panels, the Atari fold's covers), A
# takes one, B puts the box back. Looking at the computer with a disk in hand, A: the disk floats into the drive
# and THE GAME STARTS on the monitor - llamatron.exe as an exhibit (its --exhibit=PORT, src/atari/main.cpp), the
# view pulled to the screen. L3: the game closes, the disk comes out into the hand; A at the box puts it back.
# L3 again: up from the chair.
#
# A block-out: everything is boxes; the llama on the bedspread and the jumpers' patterns are drawn here, in code.
# This room's things are on render layer 3 and its lamps light only that layer; room2's lamps leave it alone
# (lamps without shadows shine through walls).

const Exhibit := preload("res://exhibit.gd")
const Look := preload("res://look.gd")

const LAYER := 4                    # render layer 3, as a mask
const H := 2.4                      # the ceilings
const LAND_H := 2.75                # ... the landing's (the corridor from the second room): a little higher
const CHAIR_YAW := 0.0               # the chair model's turn (its seat to the desk)
const LLAMATRON := "llamatron.exe"   # Llamasoft on the Atari's program; sgr.exe and tripatron.exe have the same link
const DISKS := [                    # title, the cover (art/panels/<this>.png), the program in build\, its arguments,
	# its LABEL (res/atari/labels/<this>.png: Llamasoft on the Atari's period labels, 76 x 58 mm - owner 2026-12-15:
	# "we should use them here"; "" = none drawn yet: the cover, small, on a blank label)
	["COLOURSPACE", "colourspace_st", "lightsynth/Trip-A-Tron/tripatron.exe", ["--program=YAK.PRG", "--from-launcher=lightsynth", "--window-size=1280x868"], ""],
	["TRIP-A-TRON", "trip_a_tron", "lightsynth/Trip-A-Tron/tripatron.exe", ["--program=TRIP.PRG", "--from-launcher=lightsynth", "--window-size=1280x868"], "tripatron"],
	["ANDES ATTACK", "andes_attack_st", LLAMATRON, ["--program=ANDES.BOY", "--from-launcher", "--window-size=1280x868"], "andes"],
	["SUPER GRIDRUNNER", "super_gridrunner", "sgr.exe", ["--from-launcher", "--window=1280x868"], "gridrunner"],
	["DEFENDER II", "defender_2", LLAMATRON, ["--program=DEFENDR2.PRG", "--from-launcher", "--window-size=1280x868"], "defender2"],
	["PHOTON STORM", "photon_storm", LLAMATRON, ["--program=PHOTON.YAK", "--from-launcher", "--window-size=1280x868"], "photonstorm"],
	["LLAMATRON", "llamatron", LLAMATRON, ["--program=TRON1MEG.PRG", "--from-launcher", "--window-size=1280x868"], "llamatron"],
	["REVENGE OF THE MUTANT CAMELS", "rmc_st", LLAMATRON, ["--program=REVSTE1M.TOS", "--from-launcher", "--window-size=1280x868"], "rmc"],
	["HARDCORE", "hardcore", LLAMATRON, ["--program=HARDCORE.PRG", "--from-launcher", "--window-size=1280x868"], "hardcore"],
	["LLAMAZAP", "llamazap", LLAMATRON, ["--program=LLAMAZAP.PRG", "--from-launcher", "--window-size=1280x868"], "llamazap"],
]
const POSTERS := ["gridrunner", "amc", "sheep_in_space", "iridis_alpha", "llamatron", "hover_bovver"]   # (Batalyx is the last room's)
const LLAMA := [                    # the bedspread's llama, 16 x 14 (drawn for this room)
	"..............#.",
	".............###",
	".............#.#",
	".............###",
	"............###.",
	"............##..",
	"..#########.##..",
	".###########.#..",
	"#.###########...",
	"#.###########...",
	"..##.##..##.##..",
	"..##.##..##.##..",
	"..##.##..##.##..",
	"..##.##..##.##..",
]

enum At { WALK, SEATED, BROWSE, INSERT, PLAY, EJECT }

var main: Node
var root := ""
var w_x := 0.0                      # the Psychedelia wall's inner face (x); the corridor goes west from it
var mz := 0.0                       # ... and its middle (z)
var x0 := 0.0                       # the bedroom: west, east, north, south
var x1 := 0.0
var z0 := 0.0
var z1 := 0.0
var door_x := 0.0                   # the bedroom door's middle
var desk := Vector3.ZERO            # the desk top's middle
var seat := Vector3.ZERO            # where the visitor sits (the floor under the chair)
var caddy_at := Vector3.ZERO
var slot_at := Vector3.ZERO         # the ST's drive
var screen_at := Vector3.ZERO       # the monitor's glass
var screen_size := Vector2(0.26, 0.176)   # (the glass: the picture's own shape inside 0.26 x 0.205)
var glass: MeshInstance3D            # (the flat picture, where the monitor is boxes)
var tube_size := Vector2.ZERO       # the monitor model's glass, m
var picture_h := 0.2                # the picture's height on the monitor, m
var st: Exhibit
var st_mat: ShaderMaterial
var door: Node3D                    # the bedroom door (opens as the visitor comes)
var out_door: Node3D                # the other door, in the east wall: the way on to the Tempest Zone (room4.gd turns it)
var out_z := 0.0                    # ... its middle (z)
var door_open := 0.0
var wardrobe_doors: Array[Node3D] = []
var wardrobe_open := false
var wardrobe_k := 0.0
var wardrobe_at := Vector3.ZERO
var disks: Array[Node3D] = []
var fan_light: OmniLight3D
var street: SpotLight3D              # the street's sodium lamp through the window (faint: the sky is the light now)
# THE SKY (owner 2026-12-18: "lets open the curtains and outside of the window in the "sky" have Trip-A-Tron running
# through a selection of random modes ... switched on as we're coming down the corridor ... switched off when we leave
# up the stairs to Tempest or play a game on the ST. Trip-a-tron could cast lights into the room like echoes of
# fireworks"): tripatron.exe as a second exhibit (--showcase: it clicks through its own title, no text; music off),
# its picture a great screen in the night outside the window; the museum works its pad - the stick wanders, A
# ("surprise me": a random effect, palette and symmetry) every so often; two shadowed lamps outside shine in through
# the window in the picture's colours, swelling when it bursts.
const SKY_ARGS := ["--program=TRIP.PRG", "--from-launcher=lightsynth", "--window-size=1280x868", "--showcase", "--trip-music=2", "--trip-lines=0.2"]
const SKY_FAR := 5.0                 # the sky's screen: this far outside the window (2026-12-18: was 7 - its top rose
                                     # through the Tempest Zone's floor; at 5 the window's view of it stays under that
                                     # floor and only its spare margin is clipped there: sky.gdshader clip_y)
const SKY_OVER := 1.3                # the sky's picture: this much of what the window shows from the chair
const SKY_POWER := 26.0
const SKY_SHOW := 272.0              # a show's length (s): the beat's (Museum\sky_beat.wav, tools/museum/sky_beat.py)
var sky: Exhibit
var sky_mat: ShaderMaterial
var sky_beams: Array[SpotLight3D] = []
var sky_now: Array[Color] = []
var sky_lum: Array[float] = []       # each half's brightness, slowly followed (a burst is the picture leaping past it)
var sky_flash: Array[float] = []
var sky_away := 0.0
var sky_clock := 0.0
var at := At.WALK
var t := 0.0
var sel := 0                        # the disk the box shows
var hand := -1                      # the disk in the visitor's hand (or in the drive)
var auto_menu := false              # (tests: --x=stmenu - Back pressed in the game)
var was := 0                        # the pad's buttons last frame
var stick_was := 0
var prompt := ""
var here := false
var auto := ""                      # (tests: --x=sit, --x=box, --x=st0..6, --x=robe)
var frames := 0


func setup(main_: Node, room2: Node, ud: String, port: int) -> void:
	main = main_
	root = ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
	w_x = room2.east - room2.SIZE
	mz = room2.mid_z
	x1 = w_x - 4.8
	x0 = x1 - 3.52                   # (owner 2026-12-15: 20% smaller than the first 4.4 x 4.8 m)
	z0 = mz + 5.8
	z1 = z0 + 3.84
	door_x = w_x - 6.2
	desk = Vector3(x0 + 0.95, 0.74, z1 - 0.42)
	seat = Vector3(desk.x, 0, z1 - 1.32)
	st = Exhibit.new("atari_st", port, ud.path_join("room3_st"), "")
	st.program = LLAMATRON
	st.asleep = true
	sky = Exhibit.new("atari_st_sky", port + 1, ud.path_join("room3_sky"), "")
	sky.program = "lightsynth/Trip-A-Tron/tripatron.exe"
	sky.program_args = PackedStringArray(SKY_ARGS)
	var beat: String = root.path_join("Museum/sky_beat.wav")
	if FileAccess.file_exists(beat): sky.program_args.append("--music=" + beat)   # (without it: it hears the PC, and is dark in silence)
	sky.asleep = true
	if main.tries.has("coords"): print("room3 x0 %.2f x1 %.2f z0 %.2f z1 %.2f" % [x0, x1, z0, z1])   # (tests: for --x=view_...)
	_build()
	_build_desk()
	_build_room_things()
	_build_disks()


# --------------------------------------------------------------------------------------------------- the pieces

func _mat(colour: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	return m


# A box by its corners.
func _slab(a: Vector3, b: Vector3, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = (b - a).abs()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = (a + b) / 2.0
	mi.layers = LAYER
	(parent if parent != null else self).add_child(mi)
	return mi


func _lamp(pos: Vector3, colour: Color, energy: float, reach: float, parent: Node3D = null) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.position = pos
	o.light_color = colour
	o.light_energy = energy
	o.omni_range = reach
	o.omni_attenuation = 1.3
	o.light_cull_mask = LAYER
	(parent if parent != null else self).add_child(o)
	return o


# One of the museum's models (Museum\models\<name>.glb: tools/museum_model.py makes them - its middle at the
# origin, standing on y = 0, in metres), set down at a place; null where the museum has not got it.
func _model(model: String, at: Vector3, yaw: float) -> Node3D:
	var path := root.path_join("Museum/models/" + model + ".glb")
	if not FileAccess.file_exists(path): return null
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(path, state) != OK: return null
	var made := doc.generate_scene(state) as Node3D
	if made == null: return null
	made.position = at
	made.rotation.y = yaw
	add_child(made)
	for n in made.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		mi.layers = LAYER
		for k in mi.mesh.get_surface_count():   # (a little of its own colour as light: the room is dark)
			var m := mi.mesh.surface_get_material(k) as BaseMaterial3D
			if m == null: continue
			if m.emission_enabled: continue   # (a bulb, a light of its own)
			m.emission_enabled = true
			if m.albedo_texture != null: m.emission_texture = m.albedo_texture
			else: m.emission = m.albedo_color
			m.emission_energy_multiplier = 0.22
	return made


# A monitor model's glass: [its MeshInstance3D, the surface, the glass's box, the whole model's box] (the model's
# own space) - the surface whose material is black, the biggest such; [] where there is none.
func _find_glass(model: Node3D) -> Array:
	if model == null: return []
	var found := []
	var best := 0.0
	var whole := AABB()
	var first := true
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for k in mi.mesh.get_surface_count():
			var pts: PackedVector3Array = mi.mesh.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]
			if pts.is_empty(): continue
			var box := AABB(pts[0], Vector3.ZERO)
			for q in pts: box = box.expand(q)
			whole = box if first else whole.merge(box)
			first = false
			var m := mi.mesh.surface_get_material(k) as BaseMaterial3D
			if m == null or m.albedo_texture != null or m.albedo_color.v > 0.08: continue
			if box.size.x * box.size.y > best:
				best = box.size.x * box.size.y
				found = [mi, k, box]
	if found.is_empty(): return []
	found.append(whole)
	return found


# A tube's glass: a smooth patch over a box's front (its edges on the box's back plane - where the bezel is - its
# middle `deep` further out, to +z), 24 x 24 squares.
func _bulge(box: AABB, deep: float) -> ArrayMesh:
	const N := 24
	var pts := PackedVector3Array()
	var idx := PackedInt32Array()
	for j in N + 1:
		for i in N + 1:
			var u := i / float(N) * 2.0 - 1.0
			var v := j / float(N) * 2.0 - 1.0
			pts.append(Vector3(box.position.x + box.size.x * (u + 1.0) / 2.0, box.position.y + box.size.y * (v + 1.0) / 2.0,
				box.position.z + deep * (1.0 - u * u) * (1.0 - v * v)))
	for j in N:
		for i in N:
			var a := j * (N + 1) + i
			idx.append_array([a, a + N + 1, a + 1, a + 1, a + N + 1, a + N + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


# The picture's shape (width / height) on the monitor: the glass's whole width, its height by the shape (the tube);
# the flat picture of the boxes: inside 0.26 x 0.205.
func _fit_picture(shape: float) -> void:
	if glass != null:
		glass.scale = Vector3(minf(0.26, 0.205 * shape), minf(0.205, 0.26 / shape), 1)
		picture_h = glass.scale.y
	else:
		picture_h = tube_size.x / shape
		st_mat.set_shader_parameter("height", picture_h)


func _texture(path: String, part := Rect2()) -> ImageTexture:   # (part: only this much of it, in fractions)
	if not FileAccess.file_exists(path): return null
	var img := Image.load_from_file(path)
	if img == null: return null
	if part.size.x > 0.0:
		img = img.get_region(Rect2i(int(part.position.x * img.get_width()), int(part.position.y * img.get_height()),
			int(part.size.x * img.get_width()), int(part.size.y * img.get_height())))
	if img.get_width() > 512: img.resize(512, int(512.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(img)


# A picture on a flat board: `width` wide, its own shape; lit by the room (a poster) or by itself (`glow`).
func _picture(tex: Texture2D, width: float, pos: Vector3, turn_y: float, glow := 0.0, parent: Node3D = null) -> Vector2:
	var size := Vector2(width, width * 1.4)
	var m := StandardMaterial3D.new()
	m.roughness = 1.0
	m.metallic_specular = 0.0
	if tex != null:
		size.y = width * tex.get_height() / float(tex.get_width())
		m.albedo_texture = tex
		if glow > 0.0:
			m.emission_enabled = true
			m.emission_texture = tex
			m.emission_energy_multiplier = glow
	else:
		m.albedo_color = Color(0.4, 0.2, 0.5)
	var quad := QuadMesh.new()
	quad.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = m
	mi.position = pos
	mi.rotation.y = turn_y
	mi.layers = LAYER
	(parent if parent != null else self).add_child(mi)
	return size


func _build() -> void:
	# THE OVERHAUL (owner 2026-12-17: "the 1980s bedroom ... could look very real"): a real house's upstairs - woodchip
	# paper painted magnolia, a brown carpet, an Artex ceiling, gloss-white skirting and door frames, flush veneer
	# doors with brass handles, a window with its curtains open on the night (2026-12-18: Trip-A-Tron in the sky).
	var paper := Look.surface("wallpaper_a", Color(0.84, 0.78, 0.64), 1.2, true, 1.0, 1.6)
	var carpet := Look.surface("carpet_16", Color(0.5, 0.36, 0.27), 0.9)
	var ceil_mat := Look.surface("plaster_white", Color(0.92, 0.91, 0.88), 1.4, true, 1.0, 1.5)
	var gloss := Look.paint(Color(0.86, 0.85, 0.8), 0.3)
	var veneer := Look.surface("wood_26", Color(0.9, 0.8, 0.7), 1.0, false, 0.55)
	var brass := Look.paint(Color(0.8, 0.62, 0.25), 0.3, 1.0)
	var w := w_x - 0.4               # the Psychedelia wall's far face
	# the landing: 5 m west, the corner, 5 m south
	_slab(Vector3(w - 6.6, -0.2, mz - 0.8), Vector3(w + 0.4, 0, mz + 0.8), carpet)
	_slab(Vector3(w - 6.6, LAND_H, mz - 0.8), Vector3(w, LAND_H + 0.2, mz + 0.8), ceil_mat)
	var end := z0 - 0.2              # (the corridor stops at the bedroom wall's outer face: no brush runs into it)
	_slab(Vector3(w - 6.6, -0.2, mz + 0.8), Vector3(w - 5.0, 0, end), carpet)
	_slab(Vector3(w - 6.6, LAND_H, mz + 0.8), Vector3(w - 5.0, LAND_H + 0.2, end), ceil_mat)
	_slab(Vector3(w - 6.8, 0, mz - 1.0), Vector3(w, LAND_H, mz - 0.8), paper)             # north
	_slab(Vector3(w - 5.0, 0, mz + 0.8), Vector3(w, LAND_H, mz + 1.0), paper)             # south, to the corner
	_slab(Vector3(w - 6.8, 0, mz - 0.8), Vector3(w - 6.6, LAND_H, end), paper)            # west
	_slab(Vector3(w - 5.0, 0, mz + 1.0), Vector3(w - 4.8, LAND_H, end), paper)            # east, after the corner
	_slab(Vector3(w - 6.6, H, end), Vector3(w - 5.0, LAND_H, end + 0.18), paper)   # (over the bedroom's wall, up to the landing's higher ceiling)
	const SK := 0.11                 # the skirting: 11 cm tall, 15 mm proud
	Look.trim(self, Vector3(w - 6.6, 0, mz - 0.8), Vector3(w, 0, mz - 0.8), Vector3(0, 0, 1), SK, 0.015, gloss, LAYER)
	Look.trim(self, Vector3(w - 5.0, 0, mz + 0.8), Vector3(w, 0, mz + 0.8), Vector3(0, 0, -1), SK, 0.015, gloss, LAYER)
	Look.trim(self, Vector3(w - 6.6, 0, mz - 0.8), Vector3(w - 6.6, 0, end), Vector3(1, 0, 0), SK, 0.015, gloss, LAYER)
	Look.trim(self, Vector3(w - 5.0, 0, mz + 0.8), Vector3(w - 5.0, 0, end), Vector3(-1, 0, 0), SK, 0.015, gloss, LAYER)
	# the landing's lights: two bare pendant bulbs under paper shades, dim and warm
	# (owner 2026-12-18: "the lightbulbs hang too low, let's raise the ceiling a little there and make the bulbs smaller")
	for at in [Vector3(w - 2.6, LAND_H, mz), Vector3(w - 5.8, LAND_H, mz + 2.6)]:
		_pendant(at, 0.3, Color(1.0, 0.74, 0.48), 0.6, 4.5, 0.065)
	# the bedroom: carpet, paper, the door in its north wall, the way on in its east wall (ajar), the window west
	_slab(Vector3(x0, -0.2, z0), Vector3(x1, 0, z1), carpet)
	_slab(Vector3(door_x - 0.45, -0.2, z0 - 0.2), Vector3(door_x + 0.45, 0, z0), carpet)   # (the doorway's floor)
	_slab(Vector3(x0, H, z0), Vector3(x1, H + 0.2, z1), ceil_mat)
	var wz0 := z0 + 1.72             # the window: 1.1 m wide, its sill at 0.95 m, its head at 2.05
	var wz1 := z0 + 2.82
	const SILL := 0.95
	const HEAD := 2.05
	_slab(Vector3(x0 - 0.2, 0, z0), Vector3(x0, H, wz0), paper)                     # west, round the window
	_slab(Vector3(x0 - 0.2, 0, wz1), Vector3(x0, H, z1), paper)
	_slab(Vector3(x0 - 0.2, 0, wz0), Vector3(x0, SILL, wz1), paper)
	_slab(Vector3(x0 - 0.2, HEAD, wz0), Vector3(x0, H, wz1), paper)
	_slab(Vector3(x0 - 0.2, 0, z1), Vector3(x1 + 0.2, H, z1 + 0.2), paper)          # south
	_slab(Vector3(x0 - 0.2, 0, z0 - 0.2), Vector3(door_x - 0.45, H, z0), paper)     # north, either side of the door
	_slab(Vector3(door_x + 0.45, 0, z0 - 0.2), Vector3(x1 + 0.2, H, z0), paper)
	_slab(Vector3(door_x - 0.45, 2.0, z0 - 0.2), Vector3(door_x + 0.45, H, z0), paper)
	var ez := z0 + 0.85              # the way on: a door in the east wall, ajar (room4.gd: the Tempest Zone)
	out_z = ez
	_slab(Vector3(x1, 0, z0), Vector3(x1 + 0.2, H, ez - 0.45), paper)
	_slab(Vector3(x1, 0, ez + 0.45), Vector3(x1 + 0.2, H, z1), paper)
	_slab(Vector3(x1, 2.0, ez - 0.45), Vector3(x1 + 0.2, H, ez + 0.45), paper)
	# skirting round the room, the two door frames
	Look.trim(self, Vector3(x0, 0, z0), Vector3(x0, 0, z1), Vector3(1, 0, 0), SK, 0.015, gloss, LAYER)
	Look.trim(self, Vector3(x0, 0, z1), Vector3(x1, 0, z1), Vector3(0, 0, -1), SK, 0.015, gloss, LAYER)
	Look.trim(self, Vector3(x0, 0, z0), Vector3(door_x - 0.52, 0, z0), Vector3(0, 0, 1), SK, 0.015, gloss, LAYER)
	Look.trim(self, Vector3(door_x + 0.52, 0, z0), Vector3(x1, 0, z0), Vector3(0, 0, 1), SK, 0.015, gloss, LAYER)
	Look.trim(self, Vector3(x1, 0, z0), Vector3(x1, 0, ez - 0.52), Vector3(-1, 0, 0), SK, 0.015, gloss, LAYER)
	Look.trim(self, Vector3(x1, 0, ez + 0.52), Vector3(x1, 0, z1), Vector3(-1, 0, 0), SK, 0.015, gloss, LAYER)
	Look.frame(self, Vector3(door_x, 0, z0 - 0.1), 0.9, 2.0, 0.2, true, gloss, LAYER)
	Look.frame(self, Vector3(x1 + 0.1, 0, ez), 0.9, 2.0, 0.2, false, gloss, LAYER)
	# the bedroom door: hinged at its west side, swinging into the room (update turns it)
	door = Node3D.new()
	door.position = Vector3(door_x - 0.45, 0, z0 - 0.1)
	add_child(door)
	_door_leaf(door, veneer, brass)
	# the way on: its door a hand's width open, the corridor's bulb behind it (room4.gd: it opens as the visitor comes)
	out_door = Node3D.new()
	out_door.position = Vector3(x1 + 0.1, 0, ez - 0.45)
	out_door.rotation.y = -PI / 2.0 + 0.32
	add_child(out_door)
	_door_leaf(out_door, veneer, brass)
	_lamp(Vector3(x1 - 0.25, 1.3, ez + 0.3), Color(1.0, 0.8, 0.55), 0.3, 3.6)
	# THE WINDOW: a white frame and sill, a pane of night, the curtains on their rail with a gap between them
	var wm := (wz0 + wz1) / 2.0
	_slab(Vector3(x0 - 0.2, SILL - 0.03, wz0 - 0.03), Vector3(x0 + 0.025, SILL, wz1 + 0.03), gloss)        # the sill board
	for z in [wz0, wm - 0.02, wz1 - 0.04]:                                                                # the frame's uprights
		_slab(Vector3(x0 - 0.16, SILL, z), Vector3(x0 - 0.11, HEAD, z + 0.04), gloss)
	for y in [SILL, HEAD - 0.04]:
		_slab(Vector3(x0 - 0.16, y, wz0), Vector3(x0 - 0.11, y + 0.04, wz1), gloss)
	var pane := StandardMaterial3D.new()             # the glass: clear, a little of the room in it
	pane.albedo_color = Color(0.6, 0.7, 0.8, 0.04)
	pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pane.roughness = 0.03
	pane.metallic_specular = 0.8
	_slab(Vector3(x0 - 0.14, SILL, wz0), Vector3(x0 - 0.13, HEAD, wz1), pane).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_slab(Vector3(x0 + 0.04, HEAD + 0.1, wz0 - 0.34), Vector3(x0 + 0.09, HEAD + 0.13, wz1 + 0.34), Look.paint(Color(0.75, 0.7, 0.6), 0.4))   # the rail
	var cloth := Look.surface("fabric_61", Color(0.2, 0.26, 0.42), 0.25, false)
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	cloth.backlight_enabled = true                # (the sky glows through the cloth)
	cloth.backlight = Color(0.4, 0.4, 0.45)
	# THE CURTAINS OPEN (owner 2026-12-18): each drawn back clear of the glass, gathered beside the window
	_curtain(Vector3(x0 + 0.065, 0.8, wz0 - 0.32), 0.3, HEAD + 0.1 - 0.8, cloth)
	_curtain(Vector3(x0 + 0.065, 0.8, wz1 + 0.02), 0.3, HEAD + 0.1 - 0.8, cloth)
	# the street's sodium lamp: only a breath of it now
	street = Look.spot(self, Vector3(x0 - 2.6, 3.3, wm + 0.25), Vector3(x1 - 0.6, 0.3, wm - 0.2), Color(1.0, 0.56, 0.2), 1.2, 9.0, 24.0, LAYER)
	# THE SKY: Trip-A-Tron's picture on a great screen out in the night (its black is the night)
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://sky.gdshader") as Shader
	sky_mat.set_shader_parameter("picture", sky.picture)
	sky_mat.set_shader_parameter("gain", 0.0)
	sky_mat.set_shader_parameter("clip_y", preload("res://room4.gd").TOP - 0.15)   # (under the Tempest Zone's floor, upstairs)
	var sq := QuadMesh.new()
	# its size: from the chair, looking out, the picture fills a little more than the window shows (owner 2026-12-18) -
	# the window's opening thrown from the seated eye onto the sky's plane, and SKY_OVER of that (the picture
	# stretched to it; the shader's faded edge lies in the extra)
	var e := eye()
	var sk := (e.x - (x0 - SKY_FAR)) / (e.x - x0)
	var lo := Vector2(e.z + (wz0 - e.z) * sk, e.y + (SILL - e.y) * sk)
	var hi := Vector2(e.z + (wz1 - e.z) * sk, e.y + (HEAD - e.y) * sk)
	sq.size = (hi - lo).abs() * SKY_OVER
	if main.tries.has("skyshot"): print("sky: seated eye ", e, ", window x ", x0, " z ", wz0, " .. ", wz1, ", screen ", sq.size, " from ", lo, " to ", hi)
	var smi := MeshInstance3D.new()
	smi.mesh = sq
	smi.material_override = sky_mat
	smi.position = Vector3(x0 - SKY_FAR, (lo.y + hi.y) / 2.0, (lo.x + hi.x) / 2.0)
	smi.rotation = Vector3(0, PI / 2.0, 0)
	smi.layers = LAYER
	smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(smi)
	# its light in the room: two lamps outside, up and to each side, each its half of the picture's colour - the
	# window's shape thrown across the carpet, the bed and the far wall, crossing
	for k in 2:
		var side := 1.0 if k == 0 else -1.0
		var beam := Look.spot(self, Vector3(x0 - 2.4, 2.9, wm + side * 1.3), Vector3(x0 + 2.2, 0.6, wm - side * 0.9), Color(1, 1, 1), 0.0, 9.0, 30.0, LAYER)
		sky_beams.append(beam)
		sky_now.append(Color(0, 0, 0))
		sky_lum.append(0.0)
		sky_flash.append(0.0)
	# the ceiling's pendant, off: the room is lit by the desk
	_pendant(Vector3((x0 + x1) / 2.0, H, (z0 + z1) / 2.0), 0.3, Color(1, 1, 1), 0.0, 0.0)


# A flush door's leaf in its hinge's frame: veneer, a brass handle on a backplate each side.
func _door_leaf(hinge: Node3D, veneer: Material, brass: Material) -> void:
	_slab(Vector3(0, 0.005, -0.02), Vector3(0.9, 2.0, 0.02), veneer, hinge)
	for s in [-1.0, 1.0]:
		_slab(Vector3(0.79, 0.93, 0.02 * s), Vector3(0.84, 1.09, 0.026 * s), brass, hinge)          # the backplate
		_slab(Vector3(0.805, 1.0, 0.026 * s), Vector3(0.825, 1.02, 0.065 * s), brass, hinge)        # the handle's neck
		_slab(Vector3(0.7, 1.0, 0.05 * s), Vector3(0.825, 1.02, 0.065 * s), brass, hinge)           # the lever


# A pendant from the ceiling at `at`: a flex, a paper ball shade, and (energy > 0) its bulb's light.
func _pendant(at: Vector3, drop: float, colour: Color, energy: float, reach: float, radius := 0.11) -> void:
	_slab(at + Vector3(-0.004, -drop + radius * 0.9, -0.004), at + Vector3(0.004, 0, 0.004), Look.paint(Color(0.85, 0.85, 0.8), 0.5))
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 1.82
	var shade := StandardMaterial3D.new()
	shade.albedo_color = Color(0.9, 0.86, 0.76)
	shade.roughness = 1.0
	if energy > 0.0:
		shade.emission_enabled = true
		shade.emission = colour
		shade.emission_energy_multiplier = 1.2 * energy
	var mi := MeshInstance3D.new()
	mi.mesh = ball
	mi.material_override = shade
	mi.position = at + Vector3(0, -drop, 0)
	mi.layers = LAYER
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	if energy > 0.0:
		Look.omni(self, at + Vector3(0, -drop, 0), colour, energy, reach, LAYER)


# A curtain hanging in folds: from `at` (its foot, at the wall end) `wide` along z and `tall` up, the folds 3 cm deep.
func _curtain(at: Vector3, wide: float, tall: float, mat: Material) -> void:
	var st_ := SurfaceTool.new()
	st_.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := int(wide / 0.012)
	var pts: Array[Vector3] = []
	for i in n + 1:
		var z := wide * i / n
		pts.append(Vector3(0.022 * sin(z * 52.0) + 0.008 * sin(z * 131.0 + 1.0), 0, z))
	for i in n:
		var a := pts[i]
		var b := pts[i + 1]
		var nrm := Vector3(b.z - a.z, 0, -(b.x - a.x)).normalized()
		var u0 := a.z / 0.25
		var u1 := b.z / 0.25
		var quad := [[a, Vector2(u0, tall / 0.25)], [b, Vector2(u1, tall / 0.25)], [b + Vector3(0, tall, 0), Vector2(u1, 0)],
			[a, Vector2(u0, tall / 0.25)], [b + Vector3(0, tall, 0), Vector2(u1, 0)], [a + Vector3(0, tall, 0), Vector2(u0, 0)]]
		for q in quad:
			st_.set_normal(nrm)
			st_.set_uv(q[1])
			st_.add_vertex(q[0])
	var mi := MeshInstance3D.new()
	mi.mesh = st_.commit()
	var m := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
	m.uv1_triplanar = false          # (its own UVs: the weave follows the folds)
	m.uv1_scale = Vector3.ONE
	mi.material_override = m
	mi.position = at
	mi.layers = LAYER
	add_child(mi)


# The monitor's books (owner 2026-12-16: "1980s programming books"), bottom first: title on the spine, cover
# colour, the spine's colour, size (across, thick, deep - m), a small turn so the pile isn't too neat.
const BOOKS := [
	["ATARI ST INTERNALS", Color(0.72, 0.1, 0.08), Color(0.95, 0.92, 0.85), Vector3(0.32, 0.042, 0.25), 0.03],
	["68000 ASSEMBLY LANGUAGE PROGRAMMING", Color(0.08, 0.12, 0.3), Color(0.92, 0.85, 0.4), Vector3(0.29, 0.036, 0.23), -0.05],
	["PROGRAMMING THE 6502", Color(0.88, 0.82, 0.62), Color(0.15, 0.12, 0.1), Vector3(0.3, 0.032, 0.225), 0.02],
]


# The pile of books, their middle at `at` (on the desk), spines to the chair; its height.
func _books(at: Vector3) -> float:
	var y := at.y
	for b in BOOKS:
		var size: Vector3 = b[3]
		# a book: two boards and a spine in its colour, the pages' block set in between them (a pale edge on the sides)
		var book := Node3D.new()
		book.position = Vector3(at.x, y + size.y / 2.0, at.z)
		book.rotation.y = PI + b[4]   # (the spine to the chair: north)
		add_child(book)
		var cover := _mat(b[1], 0.75)
		var hx := size.x / 2.0
		var hy := size.y / 2.0
		var hz := size.z / 2.0
		_slab(Vector3(-hx, -hy, -hz), Vector3(hx, -hy + 0.003, hz), cover, book)
		_slab(Vector3(-hx, hy - 0.003, -hz), Vector3(hx, hy, hz), cover, book)
		_slab(Vector3(-hx, -hy, hz - 0.004), Vector3(hx, hy, hz), cover, book)
		_slab(Vector3(-hx + 0.003, -hy + 0.003, -hz + 0.003), Vector3(hx - 0.003, hy - 0.003, hz - 0.004), _mat(Color(0.9, 0.87, 0.78), 0.95), book)
		var title := Label3D.new()
		title.text = b[0]
		title.font_size = 36
		title.pixel_size = 0.0003
		title.modulate = b[2]
		title.outline_size = 0
		title.shaded = true
		title.double_sided = false
		title.layers = LAYER
		title.position = Vector3(0, 0, size.z / 2.0 + 0.0015)
		book.add_child(title)
		y += size.y
	return y - at.y


func _build_desk() -> void:
	var wood := Look.surface("wood_66", Color(0.95, 0.85, 0.75), 0.8, true, 0.5)
	# (owner 2026-12-15: a bigger desk - the real monitor is 44 cm deep; 86 cm of desk now, it was 74)
	_slab(Vector3(desk.x - 0.8, desk.y - 0.04, z1 - 0.9), Vector3(desk.x + 0.8, desk.y, z1 - 0.04), wood)
	for sx in [-0.76, 0.72]:
		_slab(Vector3(desk.x + sx, 0, z1 - 0.88), Vector3(desk.x + sx + 0.04, desk.y - 0.04, z1 - 0.06), wood)
	# the chair (the visitor sits facing the desk: south)
	if Look.prop(self, "SchoolChair_01", Vector3(seat.x, 0, seat.z + 0.05), CHAIR_YAW, LAYER) == null:
		var cloth := _mat(Color(0.25, 0.3, 0.42))
		_slab(Vector3(seat.x - 0.22, 0.42, seat.z - 0.22), Vector3(seat.x + 0.22, 0.47, seat.z + 0.22), cloth)
		_slab(Vector3(seat.x - 0.22, 0.47, seat.z - 0.24), Vector3(seat.x + 0.22, 0.92, seat.z - 0.2), cloth)
		for sx in [-0.2, 0.17]:
			for sz in [-0.2, 0.17]:
				_slab(Vector3(seat.x + sx, 0, seat.z + sz), Vector3(seat.x + sx + 0.03, 0.42, seat.z + sz + 0.03), _mat(Color(0.1, 0.1, 0.1), 0.4))
	# the Atari ST: the grey wedge, its keys, the drive's slot on its right side (the west, as the visitor sits)
	var grey := _mat(Color(0.62, 0.62, 0.6), 0.7)
	var st_z := z1 - 0.665
	slot_at = Vector3(desk.x - 0.236, desk.y + 0.035, st_z + 0.03)
	# (a real one where the museum has its model: Museum\models\atari_1040_ste.glb, made by tools/museum_model.py
	# from comPVter's scan - its keys to the visitor, its drive on their right; boxes where it has not)
	if _model("atari_1040_ste", Vector3(desk.x, desk.y, st_z), PI) == null:
		var body := _slab(Vector3(desk.x - 0.235, desk.y, st_z - 0.12), Vector3(desk.x + 0.235, desk.y + 0.06, st_z + 0.12), grey)
		body.rotation.x = -0.07
		var keys := _slab(Vector3(desk.x - 0.2, desk.y + 0.058, st_z - 0.1), Vector3(desk.x + 0.2, desk.y + 0.068, st_z + 0.02), _mat(Color(0.82, 0.82, 0.8), 0.6))
		keys.rotation.x = -0.07
		_slab(slot_at + Vector3(-0.002, -0.004, -0.05), slot_at + Vector3(0.002, 0.004, 0.05), _mat(Color(0.02, 0.02, 0.02)))
	# the monitor, its screen the game's picture
	# (a real one where the museum has its model: Museum\models\crt_monitor.glb, Jampre's plain CRT - its back to
	# the wall, its face to the chair. THE GAME'S PICTURE IS ON ITS OWN GLASS (tube.gdshader: the glass's width
	# exactly - owner 2026-12-15 - its height by the picture's shape), the glass found by its black material and
	# measured from the model. Boxes and a flat picture where the museum has not got it.)
	# (owner 2026-12-16: the monitor sat a little low - it stands on a pile of 1980s programming books)
	var lift := _books(Vector3(desk.x, desk.y, z1 - 0.26))
	var monitor := _model("crt_monitor", Vector3(desk.x, desk.y + lift, z1 - 0.04), PI)
	var tube := _find_glass(monitor)
	if not tube.is_empty():
		var box: AABB = tube[2]
		var whole: AABB = tube[3]
		monitor.position.z = z1 - 0.04 + whole.position.z          # (its back, the model's lowest z, on the wall)
		st_mat = ShaderMaterial.new()
		st_mat.shader = load("res://tube.gdshader") as Shader
		st_mat.set_shader_parameter("x0", box.position.x)
		st_mat.set_shader_parameter("width", box.size.x)
		st_mat.set_shader_parameter("y_mid", box.position.y + box.size.y / 2.0)
		tube_size = Vector2(box.size.x, box.size.y)
		# (owner 2026-12-15: the model's glass is a few flat facets and the picture bent at each - so the picture is on
		# a SMOOTH glass of ours in its place: the same edges, a gentle bulge, 24 x 24 squares; the model's is hidden)
		var gone := StandardMaterial3D.new()
		gone.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		gone.albedo_color = Color(0, 0, 0, 0)
		(tube[0] as MeshInstance3D).set_surface_override_material(tube[1], gone)
		var smooth := MeshInstance3D.new()
		smooth.mesh = _bulge(box, 0.6 * box.size.z)
		smooth.material_override = st_mat
		smooth.layers = LAYER
		monitor.add_child(smooth)
		screen_at = monitor.position + Vector3(0, box.position.y + box.size.y / 2.0, -(box.position.z + 0.6 * box.size.z))
	else:
		if monitor != null: monitor.queue_free()
		var mon_z := z1 - 0.26
		var my := desk.y + lift
		_slab(Vector3(desk.x - 0.19, my + 0.03, mon_z - 0.2), Vector3(desk.x + 0.19, my + 0.33, mon_z + 0.17), grey)
		_slab(Vector3(desk.x - 0.1, my, mon_z - 0.1), Vector3(desk.x + 0.1, my + 0.03, mon_z + 0.14), grey)
		screen_at = Vector3(desk.x, my + 0.185, mon_z - 0.202)
		_slab(screen_at + Vector3(-0.14, -0.108, 0.0), screen_at + Vector3(0.14, 0.108, 0.004), _mat(Color(0.02, 0.02, 0.025), 0.3))
		st_mat = ShaderMaterial.new()
		st_mat.shader = load("res://screen.gdshader") as Shader
		var quad := QuadMesh.new()
		quad.size = Vector2(1, 1)
		glass = MeshInstance3D.new()
		glass.scale = Vector3(screen_size.x, screen_size.y, 1)
		glass.mesh = quad
		glass.material_override = st_mat
		glass.position = screen_at + Vector3(0, 0, -0.002)
		glass.rotation.y = PI            # (facing north, to the chair)
		glass.layers = LAYER
		add_child(glass)
	st_mat.set_shader_parameter("picture", st.picture)
	st_mat.set_shader_parameter("gain", 1.3)
	_fit_picture(1280.0 / 868.0)
	# the lamp: on the visitor's left, pushed back into the corner of the desk by the wall (owner 2026-12-15: it
	# was too bright and shone off the disks' labels - half the light, no shine, and behind where the disks are held)
	var lx := desk.x + 0.62
	var lamp_at := Vector3(lx, desk.y, z1 - 0.24)
	var lamp_yaw := PI + 0.55        # (its shade leans over the desk, towards the chair)
	var bulb_at := lamp_at + Vector3(0, 0.26, -0.14)
	# (a real one where the museum has its model: Museum\models\desk_lamp.glb, PremModel's gooseneck lamp, 38 cm;
	# the light at its bulb. Boxes where it has not.)
	if _model("desk_lamp", lamp_at, lamp_yaw) != null:
		bulb_at = lamp_at + Vector3(0, 0.2, 0) + Vector3(sin(lamp_yaw), 0, cos(lamp_yaw)) * 0.05
	else:
		_slab(Vector3(lx - 0.06, desk.y, z1 - 0.3), Vector3(lx + 0.06, desk.y + 0.02, z1 - 0.18), _mat(Color(0.1, 0.1, 0.1), 0.4))
		_slab(Vector3(lx - 0.008, desk.y, z1 - 0.248), Vector3(lx + 0.008, desk.y + 0.3, z1 - 0.232), _mat(Color(0.1, 0.1, 0.1), 0.4))
		var shade := StandardMaterial3D.new()
		shade.albedo_color = Color(0.9, 0.3, 0.2)
		shade.emission_enabled = true
		shade.emission = Color(1.0, 0.55, 0.3)
		shade.emission_energy_multiplier = 0.8
		_slab(Vector3(lx - 0.09, desk.y + 0.28, z1 - 0.33), Vector3(lx + 0.09, desk.y + 0.38, z1 - 0.15), shade)
	var bulb := Look.omni(self, bulb_at, Color(1.0, 0.72, 0.46), 1.6, 4.0, LAYER)   # (shadows: the monitor's on the wall, the chair's on the carpet)
	bulb.light_specular = 0.0
	# the disk box: on the visitor's right (the west end), smoky plastic, its lid back
	caddy_at = Vector3(desk.x - 0.58, desk.y, z1 - 0.55)
	var smoke := StandardMaterial3D.new()
	smoke.albedo_color = Color(0.35, 0.28, 0.2, 0.45)
	smoke.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke.roughness = 0.2
	_slab(caddy_at + Vector3(-0.06, 0, -0.165), caddy_at + Vector3(0.06, 0.07, 0.165), smoke)
	_slab(caddy_at + Vector3(-0.062, 0, -0.167), caddy_at + Vector3(0.062, 0.006, 0.167), _mat(Color(0.15, 0.12, 0.1), 0.4))
	fan_light = _lamp(Vector3.ZERO, Color(1.0, 0.9, 0.8), 0.0, 1.2)
	fan_light.light_specular = 0.0


# A flat piece by its four corners (in order round it) and their places in a picture.
func _piece(p: Array, uv: Array, normal: Vector3, mat: Material) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array(p)
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array(uv)
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([normal, normal, normal, normal])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.layers = LAYER
	add_child(mi)


func _build_room_things() -> void:
	# the bed, along the east wall, its head to the south
	var bw := x1 - 0.97
	var be := x1 - 0.03
	var zn := z1 - 2.1
	var bed_wood := Look.surface("wood_66", Color(0.8, 0.7, 0.6), 0.8, true, 0.6)
	var linen := Look.surface("fabric_61", Color(0.82, 0.82, 0.78), 0.2)
	_slab(Vector3(bw, 0.06, zn), Vector3(be, 0.28, z1 - 0.12), bed_wood)                                            # the divan
	_slab(Vector3(bw, 0, z1 - 0.12), Vector3(be, 0.85, z1 - 0.08), bed_wood)                                        # the headboard
	_slab(Vector3(bw + 0.02, 0.28, zn + 0.02), Vector3(be - 0.02, 0.44, z1 - 0.14), linen)                          # the mattress
	var pillow := Look.cushion(Vector3(0.7, 0.15, 0.42), linen, LAYER)
	pillow.position = Vector3((bw + be) / 2.0, 0.5, z1 - 0.37)
	pillow.rotation = Vector3(0.05, 0.06, 0)
	add_child(pillow)
	# THE BEDSPREAD (owner 2026-12-15: the llama easier to see; its edge hanging about 10 inches over the side):
	# one picture laid over the top and down the open side and the foot - three big llamas in a row down the bed,
	# plain yellow on deep blue, their heads to the pillow; a border of two stripes where it hangs. 1.5 cm a pixel.
	const PX := 0.015
	const HANG := 0.25
	var top_w := be - bw + 0.02       # (it stands a little proud of the bed's side)
	var top_l := (z1 - 0.62) - (zn - 0.01)
	var tw := int(ceil((top_w + HANG) / PX))
	var th := int(ceil((top_l + HANG) / PX))
	var edge_u := int(top_w / PX)     # (the pixels where the top ends and the hang begins)
	var edge_v := int(top_l / PX)
	var spread := Image.create(tw, th, false, Image.FORMAT_RGBA8)
	spread.fill(Color(0.07, 0.11, 0.4))
	for y in th:
		for x in tw:
			var down := maxi(x - edge_u, y - edge_v)   # (how far down the hang)
			if down >= 4 and down < 7: spread.set_pixel(x, y, Color(0.85, 0.15, 0.12))
			elif down >= 9 and down < 11: spread.set_pixel(x, y, Color(0.95, 0.9, 0.8))
	for n in 3:
		var left := (edge_u - 32) / 2
		var from := 4 + n * ((edge_v - 8) / 3)
		for y in 14:
			for x in 16:
				if LLAMA[y][x] != "#": continue
				for sy in 2:
					for sx in 2:
						spread.set_pixel(left + x * 2 + sx, from + y * 2 + sy, Color(1.0, 0.82, 0.15))
	var sm := StandardMaterial3D.new()
	sm.albedo_texture = ImageTexture.create_from_image(spread)
	sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	sm.roughness = 1.0
	sm.metallic_specular = 0.0
	var y_top := 0.452
	var xw := be - top_w              # the picture: u from the wall (east) to the open side and down it,
	var zs := z1 - 0.62               # v from the pillow (south) to the foot and down it
	var zf := zs - top_l
	var u1 := float(edge_u) / tw
	var v1 := float(edge_v) / th
	# (the overhaul: a real duvet - the same picture on a sheet draped over the bed in Blender's cloth simulation:
	# tools/museum/cloth.py OUT --sheet 1.21 1.74 --boxes "0,0,-0.17,0.94,-1.48,0;-0.2,0.3,-0.6,-0.02,-2,0.4" --floor -0.45 --drop 0.02 --pin v0
	# --thick 0.03 --bend 3 --stiff 15 --mass 0.4 -> Museum\models\bed_duvet.glb; the flat pieces where it is missing)
	var duvet := Look.model("bed_duvet.glb", LAYER)
	if duvet != null:
		sm.cull_mode = BaseMaterial3D.CULL_BACK
		for mi in Look.meshes(duvet): mi.material_override = sm
		duvet.position = Vector3(be, 0.445, zs)
		duvet.rotation.y = PI            # (its u from the wall to the open side, its v from the pillow to the foot)
		add_child(duvet)
	else:
		_piece([Vector3(be, y_top, zs), Vector3(xw, y_top, zs), Vector3(xw, y_top, zf), Vector3(be, y_top, zf)],
			[Vector2(0, 0), Vector2(u1, 0), Vector2(u1, v1), Vector2(0, v1)], Vector3.UP, sm)
		_piece([Vector3(xw, y_top, zs), Vector3(xw, y_top - HANG, zs), Vector3(xw, y_top - HANG, zf), Vector3(xw, y_top, zf)],
			[Vector2(u1, 0), Vector2(1, 0), Vector2(1, v1), Vector2(u1, v1)], Vector3.LEFT, sm)
		_piece([Vector3(be, y_top, zf), Vector3(xw, y_top, zf), Vector3(xw, y_top - HANG, zf), Vector3(be, y_top - HANG, zf)],
			[Vector2(0, v1), Vector2(u1, v1), Vector2(u1, 1), Vector2(0, 1)], Vector3.FORWARD, sm)
	# the wardrobe, in the north-west corner: A opens it - Peruvian jumpers on the rail
	wardrobe_at = Vector3(x0 + 0.3, 0, z0 + 0.85)
	var wood := Look.surface("wood_51", Color(1.0, 0.85, 0.7), 0.9, false, 0.6)
	_slab(Vector3(x0, 0, z0 + 0.2), Vector3(x0 + 0.04, 2.0, z0 + 1.5), wood)
	_slab(Vector3(x0 + 0.04, 0, z0 + 0.2), Vector3(x0 + 0.6, 2.0, z0 + 0.24), wood)
	_slab(Vector3(x0 + 0.04, 0, z0 + 1.46), Vector3(x0 + 0.6, 2.0, z0 + 1.5), wood)
	_slab(Vector3(x0 + 0.04, 1.96, z0 + 0.24), Vector3(x0 + 0.6, 2.0, z0 + 1.46), wood)
	_slab(Vector3(x0 + 0.28, 1.8, z0 + 0.24), Vector3(x0 + 0.3, 1.82, z0 + 1.46), _mat(Color(0.6, 0.6, 0.6), 0.3))   # the rail
	for k in 2:   # its two doors, hinged at the sides
		var d := Node3D.new()
		d.position = Vector3(x0 + 0.62, 0, z0 + 0.24 if k == 0 else z0 + 1.46)
		add_child(d)
		_slab(Vector3(-0.02, 0.05, 0), Vector3(0.02, 1.95, 0.605 if k == 0 else -0.605), wood, d)
		wardrobe_doors.append(d)
	for j in 7:   # the jumpers (owner 2026-12-15: seven, one turned a little so its front shows)
		var tex := ImageTexture.create_from_image(_jumper(j))
		var jm := StandardMaterial3D.new()
		jm.albedo_texture = tex
		jm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		jm.emission_enabled = true
		jm.emission_texture = tex
		jm.emission_energy_multiplier = 0.25
		jm.roughness = 1.0
		var zj := z0 + 0.36 + j * 0.165
		var knit := _slab(Vector3(x0 + 0.06, 1.05, zj), Vector3(x0 + 0.54, 1.78, zj + 0.07), jm)
		if j == 3:
			knit.rotation.y = 1.0
			knit.position += Vector3(0.1, 0, 0)
	# the things of a boy's room (Poly Haven's models): a boombox and a cassette player under the window, a football
	# by the wardrobe, a box of tapes on top of it, an alarm clock and the desk's clutter
	Look.prop(self, "boombox", Vector3(x0 + 0.22, 0, z0 + 2.3), PI / 2.0, LAYER)
	Look.prop(self, "cassette_player", Vector3(x0 + 0.5, 0, z0 + 1.95), 1.2, LAYER)
	Look.prop(self, "dirty_football", Vector3(x0 + 0.78, 0, z0 + 1.62), 0.7, LAYER)
	Look.prop(self, "cardboard_box_01", Vector3(x0 + 0.3, 2.0, z0 + 0.8), 0.2, LAYER)
	Look.prop(self, "alarm_clock_01", Vector3(desk.x + 0.4, desk.y, z1 - 0.2), PI + 0.3, LAYER)
	Look.prop(self, "stationery_supplies", Vector3(desk.x - 0.35, desk.y, z1 - 0.2), PI, LAYER)
	# the bin by the desk, three Zzap! 64s standing in it (owner 2026-12-15: they cut through everything - now an
	# open bin, the magazines side by side and leaning the same way, clear of each other and of its sides)
	var bin := Vector3(desk.x + 1.12, 0, z1 - 0.34)
	var can := CylinderMesh.new()
	can.top_radius = 0.16
	can.bottom_radius = 0.13
	can.height = 0.24
	can.cap_top = false
	var canm := _mat(Color(0.25, 0.3, 0.25), 0.5)
	canm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var cm := MeshInstance3D.new()
	cm.mesh = can
	cm.material_override = canm
	cm.position = bin + Vector3(0, 0.12, 0)
	cm.layers = LAYER
	add_child(cm)
	for k in 3:
		var mag := Node3D.new()   # (its foot on the bin's floor, leaning back to the wall)
		mag.position = bin + Vector3(0.0, 0.012, 0.045 - k * 0.04)
		mag.rotation = Vector3(-0.16, PI, 0)
		add_child(mag)
		_slab(Vector3(-0.1, 0, -0.003), Vector3(0.1, 0.297 - k * 0.012, 0.003), _mat([Color(0.85, 0.15, 0.1), Color(0.95, 0.8, 0.1), Color(0.15, 0.3, 0.8)][k], 0.5), mag)
		var cover := Label3D.new()
		cover.text = "ZZAP! 64"
		cover.font_size = 48
		cover.pixel_size = 0.0008
		cover.modulate = [Color(1, 0.9, 0.2), Color(0.8, 0.1, 0.1), Color(1, 1, 1)][k]
		cover.outline_size = 8
		cover.position = Vector3(0, 0.262 - k * 0.012, 0.0045)
		cover.layers = LAYER
		mag.add_child(cover)
	# Llamasoft art as posters (owner 2026-12-15: bigger): one on the west wall, two over the bed, one by the door,
	# one over the desk, one by it
	# (owner 2026-12-15: Llamatron's cover is its title over a photograph of a disk - over the desk it is cut to the
	# title, a landscape poster; every poster's top is level, 2.05 m)
	const TOP := 2.05
	var places := [[Vector3(x0 + 3.02, 0, z0 + 0.01), 0.0], [Vector3(x1 - 0.01, 0, z1 - 1.62), -PI / 2.0],
		[Vector3(x1 - 0.01, 0, z1 - 0.62), -PI / 2.0], [Vector3(x0 + 1.13, 0, z0 + 0.01), 0.0],
		[Vector3(desk.x, 0, z1 - 0.01), PI], [Vector3(desk.x + 1.3, 0, z1 - 0.01), PI]]
	for k in places.size():
		var art := _texture(root.path_join("art/panels/" + POSTERS[k] + ".png"), Rect2(0.03, 0.035, 0.94, 0.385) if POSTERS[k] == "llamatron" else Rect2())
		var tall := 0.9 * (art.get_height() / float(art.get_width()) if art != null else 1.4)
		_picture(art, 0.9, places[k][0] + Vector3(0, TOP - tall / 2.0, 0), places[k][1])


# A jumper's wool: bands of zigzags, diamonds and steps in Andean colours, 24 x 36.
func _jumper(n: int) -> Image:
	var wool := [Color(0.8, 0.1, 0.15), Color(0.95, 0.75, 0.1), Color(0.1, 0.5, 0.45), Color(0.95, 0.95, 0.9), Color(0.15, 0.2, 0.55),
		Color(0.9, 0.4, 0.1), Color(0.5, 0.15, 0.5), Color(0.2, 0.2, 0.2)]
	var img := Image.create(24, 36, false, Image.FORMAT_RGBA8)
	var ground: Color = wool[(n * 3) % 8]
	img.fill(ground)
	for band in 6:
		var a: Color = wool[(n + band * 2 + 1) % 8]
		var b: Color = wool[(n * 5 + band + 4) % 8]
		var top := band * 6
		for x in 24:
			match (band + n) % 3:
				0:   # a zigzag
					var y := absi((x + n) % 6 - 3)
					img.set_pixel(x, top + y, a)
					img.set_pixel(x, top + y + 1, b)
				1:   # diamonds
					var d := absi(x % 8 - 4)
					for y in 5:
						if absi(y - 2) + d <= 2: img.set_pixel(x, top + y, a if absi(y - 2) + d < 2 else b)
				2:   # steps, and a line under them
					img.set_pixel(x, top + (1 if (x / 3) % 2 == 0 else 3), a)
					img.set_pixel(x, top + 5, b)
	return img


# The disks: each a 3.5" disk with its game's cover as its label; at home they stand in the box.
func _build_disks() -> void:
	for i in DISKS.size():
		var d := Node3D.new()
		add_child(d)
		var shell: Color = [Color(0.1, 0.15, 0.45), Color(0.08, 0.08, 0.09), Color(0.55, 0.1, 0.1), Color(0.1, 0.35, 0.2), Color(0.45, 0.45, 0.48)][i % 5]
		_slab(Vector3(-0.045, -0.047, -0.0017), Vector3(0.045, 0.047, 0.0017), _mat(shell, 0.5), d)
		_slab(Vector3(-0.03, 0.017, -0.002), Vector3(0.016, 0.047, 0.002), _mat(Color(0.7, 0.7, 0.72), 0.25), d)   # the shutter
		var paper := _mat(Color(0.78, 0.76, 0.7), 1.0)
		paper.metallic_specular = 0.0
		_slab(Vector3(-0.037, -0.045, 0.0017), Vector3(0.037, 0.012, 0.0019), paper, d)   # the label
		var label := _texture(root.path_join("res/atari/labels/" + DISKS[i][4] + ".png")) if DISKS[i][4] != "" else null
		if label != null:   # (the label's own shape is the paper's: the whole of it)
			_picture(label, 0.074, Vector3(0, -0.0165, 0.0021), 0.0, 0.1, d)
		else:
			var tex := _texture(root.path_join("art/panels/" + DISKS[i][1] + ".png"))
			if tex != null:
				var room := Vector2(0.07, 0.053)
				var width := minf(room.x, room.y * tex.get_width() / float(tex.get_height()))
				_picture(tex, width, Vector3(0, -0.0165, 0.0021), 0.0, 0.1, d)
		d.transform = _home(i)
		disks.append(d)


# A disk's place in the box: on its edge, one behind another.
func _home(i: int) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(-0.12, 0, 0)), caddy_at + Vector3(0, 0.055, -0.135 + i * 0.03))


# ---------------------------------------------------------------------------------------------- walking, sitting

func allowed(p: Vector3) -> bool:
	if at != At.WALK: return Vector2(p.x - seat.x, p.z - seat.z).length() < 0.02
	var w := w_x - 0.4
	if p.x <= w + 0.2 and p.x >= w - 6.3 and absf(p.z - mz) < 0.5: return true                      # the corridor, west
	if p.x <= w - 5.3 and p.x >= w - 6.3 and p.z >= mz - 0.5 and p.z <= z0 - 0.4: return true          # ... south
	if absf(p.x - door_x) < 0.28 and p.z > z0 - 0.5 and p.z < z0 + 0.4: return door_open > 0.6         # the bedroom door
	if p.x > x0 + 0.3 and p.x < x1 - 0.3 and p.z >= z0 + 0.3 and p.z < z1 - 0.3:                       # the bedroom
		if p.x < desk.x + 1.05 and p.z > z1 - 1.12: return false                                      # (the desk)
		if Vector2(p.x - seat.x, p.z - seat.z).length() < 0.4: return false                           # (the chair)
		if p.x > x1 - 1.45 and p.z > z1 - 2.6: return false                                           # (the bed and its spread)
		if p.x < x0 + 0.85 and p.z < z0 + 1.7: return false                                           # (the wardrobe)
		return true
	return false


# (on its own floor: the Tempest Zone's plain lies over it - its desk's and wardrobe's prompts, and A, reached up
# there; 2026-12-17)
func contains(p: Vector3) -> bool:
	return p.y < 3.0 and p.x < w_x - 0.2 and p.x > x0 - 1.0 and p.z > mz - 1.2 and p.z < z1 + 1.0


# The visitor is in the bedroom (past its door): main.gd shuts every sound of the museum out - only the ST is heard.
func inside(p: Vector3) -> bool:
	return at != At.WALK or (p.z > z0 + 0.1 and p.z < z1 + 0.5 and p.x > x0 - 0.5 and p.x < x1 + 0.5)


func busy() -> bool:   # the pad is ours (the disk box, the game)
	return at == At.BROWSE or at == At.INSERT or at == At.PLAY or at == At.EJECT


func seated() -> bool:
	return at != At.WALK


func eye() -> Vector3:
	return seat + Vector3(0, 1.16, 0.05)


func _dir(yaw: float, pitch: float) -> Vector3:
	return Basis.from_euler(Vector3(pitch, yaw, 0)) * Vector3(0, 0, -1)


# What the seated visitor looks at: 1 the disk box, 2 the computer, 0 neither.
func _looked(yaw: float, pitch: float) -> int:
	var d := _dir(yaw, pitch)
	var to_box := d.angle_to(caddy_at + Vector3(0, 0.04, 0) - eye())
	var to_st := minf(d.angle_to(screen_at - eye()), d.angle_to(slot_at + Vector3(0.2, 0, 0) - eye()))
	if to_box < 0.3 and to_box < to_st: return 1
	return 2 if to_st < 0.3 else 0


# A (or E), not busy. True: taken.
func use(p: Vector3, yaw: float, pitch: float) -> bool:
	if not contains(p): return false
	if at == At.WALK:
		if Vector2(p.x - seat.x, p.z - seat.z).length() < 1.3:
			at = At.SEATED
			main.player_pos = seat
			main.yaw = PI
			main.pitch = -0.3
			main._begin_move(0.9)
			return true
		if Vector2(p.x - wardrobe_at.x, p.z - wardrobe_at.z).length() < 1.6:
			wardrobe_open = not wardrobe_open
			return true
		return false
	if at != At.SEATED: return true
	match _looked(yaw, pitch):
		1:
			if hand >= 0:   # (the disk back in its place first)
				sel = hand
				hand = -1
			at = At.BROWSE
			was = -1   # (the A that opened the box is still down: it must not also take a disk - it did, at once,
			main._begin_move(0.5)   # so the disks were never seen and a disk could not be put back; owner 2026-12-15)
		2:
			if hand >= 0: _insert()
	return true


func _insert() -> void:
	at = At.INSERT
	t = 0.0
	main._begin_move(1.2)


# L3 (or E) while the pad is ours: the box put back, or the game closed and its disk out.
func put_down() -> void:
	if at == At.BROWSE:
		at = At.SEATED
		main._begin_move(0.5)
	elif at == At.PLAY or at == At.INSERT:
		st.sleep()
		st_mat.set_shader_parameter("gain", 0.0)
		at = At.EJECT
		t = 0.0
		main._begin_move(0.8)


# L3, seated with the pad not ours: up from the chair.
func left_click() -> void:
	if at != At.SEATED: return
	at = At.WALK
	main.player_pos = seat + Vector3(0, 0, -0.55)
	main._begin_move(0.8)


# Where the view belongs: [position, yaw, pitch] (main.gd asks while seated).
func pose(yaw: float, pitch: float) -> Array:
	match at:
		At.BROWSE:
			return [eye(), PI - 0.55, -0.42]   # (towards the box: the visitor's right)
		At.INSERT, At.PLAY:
			var far := maxf(picture_h, 0.18) / (2.0 * tan(deg_to_rad(72.0) / 2.0)) / 0.86
			return [screen_at + Vector3(0, 0, -far), PI, 0.0]
	return [eye(), yaw, pitch]


# -------------------------------------------------------------------------------------------------- every frame

func update(delta: float, p: Vector3, yaw: float, pitch: float, pad: Array, hz: float) -> void:
	frames += 1
	t += delta
	here = contains(p)
	_tests()
	# the bedroom door opens as the visitor comes, the wardrobe's on A
	var near_door := here and Vector2(p.x - door_x, p.z - z0).length() < 2.4
	door_open = move_toward(door_open, 1.0 if near_door else 0.0, delta * 1.6)
	door.rotation.y = -1.75 * smoothstep(0.0, 1.0, door_open)
	wardrobe_k = move_toward(wardrobe_k, 1.0 if wardrobe_open else 0.0, delta * 1.8)
	wardrobe_doors[0].rotation.y = 1.9 * smoothstep(0.0, 1.0, wardrobe_k)
	wardrobe_doors[1].rotation.y = -1.9 * smoothstep(0.0, 1.0, wardrobe_k)
	# the pad, while it is ours
	var buttons: int = pad[0]
	var pressed := buttons & ~was
	was = buttons
	var lx: int = pad[1][0]
	var stick := (1 if lx > 16000 else -1 if lx < -16000 else 0)
	if buttons & (1 << JOY_BUTTON_DPAD_RIGHT): stick = 1
	if buttons & (1 << JOY_BUTTON_DPAD_LEFT): stick = -1
	var flip := stick if stick != stick_was else 0
	stick_was = stick
	prompt = ""
	match at:
		At.WALK:
			if not here: pass
			elif Vector2(p.x - seat.x, p.z - seat.z).length() < 1.3: prompt = "A (or E): sit at the desk"
			elif Vector2(p.x - wardrobe_at.x, p.z - wardrobe_at.z).length() < 1.6: prompt = "A (or E): %s the wardrobe" % ("close" if wardrobe_open else "open")
		At.SEATED:
			var held := "      (in your hand: %s)" % DISKS[hand][0] if hand >= 0 else ""
			match _looked(yaw, pitch):
				1: prompt = ("A (or E): put the disk back" if hand >= 0 else "A (or E): the disk box") + held
				2: prompt = ("A (or E): put %s in the drive" % DISKS[hand][0]) if hand >= 0 else "Pick a disk from the box first"
				_: prompt = "Look at the disk box or the computer      Click the left stick: get up" + held
		At.BROWSE:
			if flip != 0: sel = clampi(sel + flip, 0, DISKS.size() - 1)
			prompt = "%s      Left / right: flip      A (Space): take it      B (E): put the box back" % DISKS[sel][0]
			if pressed & (1 << JOY_BUTTON_A):
				hand = sel
				at = At.SEATED
				main._begin_move(0.5)
			elif pressed & (1 << JOY_BUTTON_B):
				at = At.SEATED
				main._begin_move(0.5)
		At.INSERT:
			prompt = DISKS[hand][0] + " is loading..."
			if t > 1.3 and st.asleep:   # (the disk is in: the machine starts)
				st.program = DISKS[hand][2]
				st.program_args = PackedStringArray(DISKS[hand][3])
				# (tests: any program on the monitor - MUSEUM_TEST_PROGRAM=tempest/t2k.exe|its argument|... - a new
				# exhibit link tried in the museum before it has a room)
				var other := OS.get_environment("MUSEUM_TEST_PROGRAM")
				if other != "":
					var parts := other.split("|")
					st.program = parts[0]
					st.program_args = parts.slice(1)
				st_mat.set_shader_parameter("gain", 1.3)
				st.wake()
			if not st.asleep and st.taken > 4: at = At.PLAY
		At.PLAY:
			prompt = DISKS[hand][0] + "      Back (Backspace): its menu      Click the left stick (E): stop, and take the disk out"
		At.EJECT:
			if t > 0.8: at = At.SEATED
	_place_disks(delta)
	if st.pic_w > 0 and st.pic_h > 0:   # the glass takes the picture's own shape (never stretched), inside the tube's face
		_fit_picture(float(st.pic_w) / st.pic_h)
	_sky(delta, hz)
	if not st.asleep:
		var playing := at == At.PLAY
		st.poll()
		st.volume = 255
		var sent := buttons if playing else 0
		if auto_menu and playing:   # (tests: Back at 1300, down twice, into the picture at 1500)
			if frames >= 1300 and frames < 1310: sent |= 1 << JOY_BUTTON_BACK
			if (frames >= 1380 and frames < 1388) or (frames >= 1420 and frames < 1428): sent |= 1 << JOY_BUTTON_DPAD_DOWN
		st.send_tick(sent, pad[1] if playing else [0, 0, 0, 0, 0, 0], playing, hz)
		if st.lost:   # (the program has gone - "quit" in its own menu: the disk comes out, as on L3)
			st.lost = false
			if at == At.PLAY or at == At.INSERT: put_down()
		st.same_frame = true
		st.take(playing)


# Every disk to where it belongs now: its place in the box, the fan before the visitor's eyes, the hand, the drive.
func _place_disks(delta: float) -> void:
	var cam: Transform3D = main.camera.global_transform
	var fan := Transform3D(Basis.from_euler(Vector3(-0.42, PI - 0.55, 0)), eye())
	fan_light.light_energy = move_toward(fan_light.light_energy, 0.12 if at == At.BROWSE else 0.0, delta * 3.0)   # (a little: the lamp does most)
	fan_light.global_position = fan * Vector3(0, 0.1, -0.2)
	for i in disks.size():
		var want := _home(i)
		var seen := true
		if i == hand:
			var in_hand := cam * Transform3D(Basis.from_euler(Vector3(-0.5, 0.35, 0.1)), Vector3(0.11, -0.085, -0.26))
			var flat := Basis.from_euler(Vector3(-PI / 2.0, 0, 0))   # (label up, going in sideways)
			var at_slot := Transform3D(flat, slot_at + Vector3(-0.07, 0, 0))
			var inside := Transform3D(flat, slot_at + Vector3(0.05, 0, 0))
			match at:
				At.INSERT:
					want = at_slot if t < 0.7 else inside
				At.PLAY:
					want = inside
					seen = false
				At.EJECT:
					want = at_slot if t < 0.35 else in_hand
				_:
					want = in_hand
		elif at == At.BROWSE:
			# the fan: the one chosen faces the visitor, the others lean away to either side, like a box flipped through
			var off := i - sel
			var side := signf(off)
			want = fan * Transform3D(Basis.from_euler(Vector3(0, -1.15 * side, 0)),
				Vector3(off * 0.022 + side * 0.085, -0.015 if off != 0 else 0.0, (-0.36 - absf(off) * 0.004) if off != 0 else -0.27))
		disks[i].visible = seen
		var k := minf(1.0, delta * (16.0 if i == hand and at == At.SEATED else 9.0))
		disks[i].global_transform = disks[i].global_transform.interpolate_with(want, k)


func _tests() -> void:
	if auto == "": return
	if auto == "robe" and frames == 60: wardrobe_open = true
	if auto in ["sit", "box"] or auto.begins_with("st"):
		if frames == 60: use(seat + Vector3(0, 0, -0.6), PI, 0.0)
		if auto != "sit" and frames == 150:
			at = At.BROWSE
			if auto.begins_with("st"): sel = int(auto.substr(2))
		if auto.begins_with("st"):
			if frames == 300:
				hand = sel
				at = At.SEATED
			if frames == 400: _insert()
			if frames == 3200: put_down()


# The sky's Trip-A-Tron: on while the visitor is on the landing or in the room and no game is on the ST; its pad
# worked for it; its light.
func _sky(delta: float, hz: float) -> void:
	var want := here and st.asleep
	sky_away = 0.0 if want else sky_away + delta
	if want and sky.asleep:
		sky.wake()
		sky_clock = 0.0
	# (6 s after the visitor goes, so a step out doesn't restart its show - but at once up the Tempest Zone's stairs: out
	# of sight for good, and the climb ran at ~80 fps with it going, 2026-12-18)
	elif not sky.asleep and (sky_away > 6.0 or not st.asleep or main.room4.up(main.player_pos)): sky.sleep()
	var on := not sky.asleep and sky.taken > 4 and sky_clock > 4.5   # (not its title and Control Panel: it performs from about 3 s)
	sky_mat.set_shader_parameter("gain", move_toward(float(sky_mat.get_shader_parameter("gain")), 1.7 if on else 0.0, delta * 1.2))
	if not sky.asleep:
		sky_clock += delta
		# THE PERFORMANCE is Trip-A-Tron's own: the Lightsynth Collection's music mode (its conductor, the light's
		# gestures, the composer of lasers, starfields and patterns, Jeff's own demo programs as guests) playing to a
		# beat only it hears (--music: Museum\sky_beat.wav). Our pad stays still - a touch would hold its changes
		# back. When the beat ends the program is started afresh: its seeds come from the clock, so every show differs.
		var buttons := 0
		var axes := [0, 0, 0, 0, 0, 0]
		if sky_clock > SKY_SHOW: sky.sleep()
		sky.poll()
		sky.volume = 0
		sky.send_tick(buttons, axes, true, hz)
		sky.take(false)
	if main.tries.has("skyshot") and frames % 200 == 0 and sky.pic_w > 0:   # (tests: the sky's own picture, every 200 frames)
		sky.picture_image.save_png(sky.userdata.path_join("sky_%04d.png" % frames))
	# the beams: each half of the picture's colour, eased; a leap in brightness is a burst - the lamp swells and decays
	var read := on and sky.picture_image != null and sky.pic_w > 0
	for i in sky_beams.size():
		if frames % 3 == i:
			var col := _sky_colour(sky.picture_image, 0.08 + 0.46 * i, 0.46) if read else Color(0, 0, 0)
			var lum := maxf(col.r, maxf(col.g, col.b))
			if lum > sky_lum[i] * 1.5 + 0.01: sky_flash[i] = 1.0
			sky_lum[i] = lerpf(sky_lum[i], lum, 0.08)
			sky_now[i] = sky_now[i].lerp(col, 0.35)
		sky_flash[i] = maxf(0.0, sky_flash[i] - delta * 1.4)
		var c := sky_now[i]
		var peak := maxf(c.r, maxf(c.g, c.b))
		sky_beams[i].light_color = c / peak if peak > 0.001 else Color(1, 1, 1)
		sky_beams[i].light_energy = (sqrt(peak) * SKY_POWER * (1.0 + 1.6 * sky_flash[i])) if peak > 0.001 else 0.0


# A part of the sky's picture as light: from u, 0.46 wide, the middle of its height.
func _sky_colour(img: Image, u: float, wide: float) -> Color:
	const S := 8
	var sum := Color(0, 0, 0)
	for sy in S:
		for sx in S:
			var c := img.get_pixel(clampi(int((u + wide * (sx + 0.5) / S) * img.get_width()), 0, img.get_width() - 1), clampi(int((0.12 + 0.76 * (sy + 0.5) / S) * img.get_height()), 0, img.get_height() - 1))
			sum += Color(pow(c.r, 2.2), pow(c.g, 2.2), pow(c.b, 2.2))
	return sum / float(S * S)


func close() -> void:
	st.close()
	sky.close()


func state_text() -> String:
	return "room 3: %s   %s   disk %d   the ST %s" % ["here" if here else "away", At.keys()[at], hand, "off" if st.asleep else "on, %d pictures" % st.taken] + "   the sky %s" % ("off" if sky.asleep else "on, %d pictures" % sky.taken)
