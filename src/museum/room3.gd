extends Node3D
const Paths := preload("res://paths.gd")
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
var about := ""      # the tile whose text {Y} shows here (main.gd; "": none)
var here := false
var auto := ""                      # (tests: --x=sit, --x=box, --x=st0..6, --x=robe)
var frames := 0


func setup(main_: Node, room2: Node, ud: String, port: int) -> void:
	main = main_
	root = Paths.repo()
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
	st.more_pads = 1   # (Llamatron's team, Revenge's goat; the others' players take turns)
	st.asleep = true
	# (exhibit.gd THE READER - owner 2026-12-26, Llamatron: the frame counter "read strangely" - its 1280 x 868 pictures,
	# 100 a second, read in the museum's own frame: scripts 8 ms, the museum down from 120 to 100 - 110, frames of 30 - 47 ms)
	st.read_thread = not main.tries.has("noreader")
	sky = Exhibit.new("atari_st_sky", port + 1, ud.path_join("room3_sky"), "")
	sky.program = "lightsynth/Trip-A-Tron/tripatron.exe"
	sky.program_args = PackedStringArray(SKY_ARGS)
	if Paths.small_films:   # (the Steam Deck: the Zone's stairs ran at 47 fps with it going - its log, 2026-12-21)
		sky.program_args[sky.program_args.find("--window-size=1280x868")] = "--window-size=960x651"
	sky.read_thread = not main.tries.has("noreader")   # (exhibit.gd THE READER)
	var beat: String = Paths.at("Museum/sky_beat.wav")
	if FileAccess.file_exists(beat): sky.program_args.append("--music=" + beat)   # (without it: it hears the PC, and is dark in silence)
	sky.asleep = true
	if main.tries.has("coords"): print("room3 x0 %.2f x1 %.2f z0 %.2f z1 %.2f; the landing w %.2f mz %.2f" % [x0, x1, z0, z1, w_x - 0.4, mz])   # (tests: for --x=view_...)
	_build()
	_build_desk()
	_build_room_things()
	_build_clutter()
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
	var path := Paths.at("Museum/models/" + model + ".glb")
	if not FileAccess.file_exists(path): return null
	var made := Look.glb(path)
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
# Cuttings in clip frames, side by side on a wall: `at` their middle on the wall's face, yaw the way they look, each
# page `wide`. One article for the reader (A reads it close - reader.gd). Nothing where the pictures are not there.
func _cutting(names: Array, at: Vector3, yaw: float, wide: float) -> void:
	var texs: Array = []
	for n in names:
		var t := Look.picture("art/press/%s.jpg" % n)
		if t == null: return
		texs.append(t)
	const GAP := 0.07
	const RIM := 0.012               # the frame's black edge
	var tall: float = wide * texs[0].get_height() / float(texs[0].get_width())
	var span: float = names.size() * wide + (names.size() - 1) * GAP
	var g := Node3D.new()
	g.position = at
	g.rotation.y = yaw
	add_child(g)
	var article := Node3D.new()      # (the reader's: its middle, its +z out of the pages)
	article.position = Vector3(0, 0, 0.016)
	g.add_child(article)
	var black := Look.paint(Color(0.03, 0.03, 0.03), 0.4)
	var mats: Array = []
	for k in texs.size():
		var x: float = -span / 2.0 + wide / 2.0 + k * (wide + GAP)
		var lean: float = [0.012, -0.008, 0.01][k % 3]          # (hung by hand: none quite level)
		var f := Node3D.new()
		f.position = Vector3(x, 0, 0)
		f.rotation.z = lean
		g.add_child(f)
		Look.box(f, Vector3(-wide / 2.0 - RIM, -tall / 2.0 - RIM, 0.0), Vector3(wide / 2.0 + RIM, tall / 2.0 + RIM, 0.014), black, LAYER)
		var m := StandardMaterial3D.new()
		m.albedo_texture = texs[k]
		m.roughness = 0.2                # (behind glass)
		m.metallic_specular = 0.6
		m.emission_enabled = true        # (dark while it hangs; the reader lights it to read)
		m.emission_texture = texs[k]
		m.emission_energy_multiplier = 0.0
		var q := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(wide, tall)
		q.mesh = quad
		q.material_override = m
		q.position = Vector3(x, 0, 0.0)
		q.rotation.z = lean
		q.layers = LAYER
		article.add_child(q)
		mats.append(m)
	main.reader.add(article, Vector2(span, tall), mats, 2.2)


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
	# (ARTEX, owner 2026-12-26: the combed fans - tools/museum/artex.py; before: plaster_white, a plain rough coat)
	var ceil_mat := Look.surface("artex", Color(0.9, 0.88, 0.82), 1.2, true, 1.0, 1.0)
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
	# THE CUTTINGS (owner 2026-12-26: "in the corridor to the room, could we add some newspaper or press clippings?" -
	# framed, read close): Zzap! 64's reviews in clip frames along the landing (tools/museum/zzap_pages.py; --x=nocuttings)
	if not main.tries.has("nocuttings"):
		_cutting(["zzap_batalyx_1", "zzap_batalyx_2", "zzap_batalyx_3"], Vector3(w - 2.0, 1.58, mz - 0.8), 0.0, 0.34)
		_cutting(["zzap_crowther_on_minter"], Vector3(w - 3.9, 1.56, mz + 0.8), PI, 0.56)
		_cutting(["zzap_iridis_alpha_1", "zzap_iridis_alpha_2"], Vector3(w - 6.6, 1.58, mz + 2.3), PI / 2.0, 0.34)
	# the landing's lights: two bare bulbs on their flexes (Look.bulb: a real one - 2026-12-26), dim and warm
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
	if energy > 0.0 and not main.tries.has("oldbulbs"):   # (lit: a bare bulb - the paper ball is the bedroom's own, unlit)
		Look.bulb(self, at, drop, colour, 3.0, LAYER)
		Look.omni(self, at + Vector3(0, -drop, 0), colour, energy, reach, LAYER)
		return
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


# REAL BOOKS (owner 2026-12-26: "realistic books"; real scans, any publisher): covers from archive.org's scans, a
# spine made for each (tools/museum/book_covers.py -> Museum\art\books). id -> [its boards' colour, how tall, how
# wide (spine to fore-edge), how thick - m].
const REAL_BOOKS := {
	"st_internals": [Color(0.69, 0.63, 0.55), 0.228, 0.172, 0.042],
	"st_machine_language": [Color(0.79, 0.77, 0.76), 0.228, 0.162, 0.036],
	"st_tricks_tips": [Color(0.63, 0.61, 0.6), 0.228, 0.162, 0.03],
	"programming_6502": [Color(0.35, 0.43, 0.7), 0.215, 0.137, 0.032],
	"c64_prg": [Color(0.27, 0.2, 0.43), 0.215, 0.163, 0.03],
	"mapping_c64": [Color(0.84, 0.9, 0.89), 0.228, 0.14, 0.022],
	"usborne_machine_code": [Color(0.98, 0.98, 0.96), 0.24, 0.166, 0.005],
	"usborne_adventure": [Color(0.98, 0.98, 0.96), 0.24, 0.17, 0.005],
}


# A real book in `parent`, its middle at the origin: its spine at -x, its front cover to +z, its head up (+y).
func _real_book(id: String, parent: Node3D) -> Vector3:
	var b: Array = REAL_BOOKS[id]
	var tall: float = b[1]
	var wide: float = b[2]
	var thick: float = b[3]
	var hx := wide / 2.0
	var hy := tall / 2.0
	var hz := thick / 2.0
	_slab(Vector3(-hx, -hy, -hz), Vector3(hx, hy, hz), Look.paint(b[0], 0.6), parent)
	if thick > 0.01:   # the pages: proud of the boards at the head, the foot and the fore-edge
		_slab(Vector3(-hx + 0.003, -hy - 0.0004, -hz + 0.002), Vector3(hx + 0.0004, hy + 0.0004, hz - 0.002), _mat(Color(0.9, 0.87, 0.78), 0.95), parent)
	for face in [["%s.jpg" % id, Vector2(wide, tall), Vector3(0, 0, hz + 0.0008), 0.0], ["%s_spine.jpg" % id, Vector2(thick, tall), Vector3(-hx - 0.0008, 0, 0), -PI / 2.0]]:
		var tex := Look.picture("art/books/" + String(face[0]))
		if tex == null: continue
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex
		m.roughness = 0.5
		var q := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = face[1]
		q.mesh = quad
		q.material_override = m
		q.position = face[2]
		q.rotation.y = face[3]
		q.layers = LAYER
		parent.add_child(q)
	return Vector3(wide, tall, thick)


# The monitor's books (owner 2026-12-16: "1980s programming books"), bottom first, and a small turn each so the pile
# isn't too neat.
const BOOKS := [["st_internals", 0.03], ["st_machine_language", -0.05], ["programming_6502", 0.02]]


# The pile of books, their middle at `at` (on the desk), spines to the chair; its height.
func _books(at: Vector3) -> float:
	var y := at.y
	for b in BOOKS:
		var thick: float = REAL_BOOKS[b[0]][3]
		var book := Node3D.new()   # (lying: its cover up, its spine north - to the chair)
		book.position = Vector3(at.x, y + thick / 2.0, at.z)
		book.rotation = Vector3(-PI / 2.0, -PI / 2.0 + b[1], 0)
		add_child(book)
		_real_book(b[0], book)
		y += thick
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
	# (owner 2026-12-19: "make the monitor plastic the same yellowed shade as the ST on the desk" - it was a pale cream)
	if monitor != null:
		for mi in Look.meshes(monitor):
			for k in mi.mesh.get_surface_count():
				var pm := mi.mesh.surface_get_material(k) as BaseMaterial3D
				if pm == null or pm.albedo_color.get_luminance() < 0.2: continue   # (not its glass)
				pm.albedo_color = PLASTIC
				pm.emission = PLASTIC
				pm.roughness = 0.75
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
	# REAL ZZAP! 64s (owner 2026-12-26: "real Zzap 64 scans for the mags in the bin", "issue 1 and 8 are the key ones"):
	# their covers from archive.org's scans (tools/museum/zzap_pages.py) - issue 1 in front, 8 beside it, 18 behind,
	# each leaning its own way.
	var issues := ["zzap_cover_018", "zzap_cover_008", "zzap_cover_001"]
	var lean := [[-0.06, 0.08, 0.34, -0.08, 0.03], [0.075, 0.03, -0.36, -0.16, 0.06], [-0.035, -0.04, 0.09, -0.30, 0.0]]   # x, z, roll, back, up
	var page_edge := _mat(Color(0.86, 0.84, 0.78), 0.95)
	for k in 3:
		var mag := Node3D.new()   # (its foot on the bin's floor, leaning back to the wall)
		mag.position = bin + Vector3(lean[k][0], 0.012 + lean[k][4], lean[k][1])
		mag.rotation = Vector3(lean[k][3], PI, lean[k][2])
		add_child(mag)
		_slab(Vector3(-0.105, 0, -0.003), Vector3(0.105, 0.297, 0.003), page_edge, mag)
		var cover := Look.picture("art/press/%s.jpg" % issues[k])
		var cm2 := StandardMaterial3D.new()
		cm2.roughness = 0.45              # (a glossy cover)
		if cover != null: cm2.albedo_texture = cover
		else: cm2.albedo_color = [Color(0.15, 0.3, 0.8), Color(0.95, 0.8, 0.1), Color(0.85, 0.15, 0.1)][k]
		var face := MeshInstance3D.new()
		var fq := QuadMesh.new()
		fq.size = Vector2(0.21, 0.297)
		face.mesh = fq
		face.material_override = cm2
		face.position = Vector3(0, 0.1485, 0.0036)
		face.layers = LAYER
		mag.add_child(face)
	# Llamasoft art as posters (owner 2026-12-15: bigger): one on the west wall, two over the bed, one by the door,
	# one over the desk, one by it
	# (owner 2026-12-15: Llamatron's cover is its title over a photograph of a disk - over the desk it is cut to the
	# title, a landscape poster; every poster's top is level, 2.05 m)
	const TOP := 2.05
	var places := [[Vector3(x0 + 3.02, 0, z0 + 0.01), 0.0], [Vector3(x1 - 0.01, 0, z1 - 1.62), -PI / 2.0],
		[Vector3(x1 - 0.01, 0, z1 - 0.62), -PI / 2.0], [Vector3(x0 + 1.13, 0, z0 + 0.01), 0.0],
		[Vector3(desk.x, 0, z1 - 0.01), PI], [Vector3(desk.x + 1.8, 0, z1 - 0.01), PI]]   # (the last: over the bed's head since 2026-12-22 - the room's board hangs where it was, boards.gd)
	for k in places.size():
		var art := _texture(Paths.at("art/panels/" + POSTERS[k] + ".png"), Rect2(0.03, 0.035, 0.94, 0.385) if POSTERS[k] == "llamatron" else Rect2())
		var tall := 0.9 * (art.get_height() / float(art.get_width()) if art != null else 1.4)
		_picture(art, 0.9, places[k][0] + Vector3(0, TOP - tall / 2.0, 0), places[k][1])


# ---------------------------------------------------------------------------------------------------------------
# LIVED IN (owner 2026-12-19: "make it feel more real and lived in. More clutter on the desk would be good, and make
# the monitor plastic the same yellowed shade as the ST on the desk. More like a real bedroom if possible"). The
# desk: a mouse on its mat, a joystick, loose disks, tapes, a mug, a can, an apple, a watch, a row of books, a sprite
# worked out on graph paper with its pencil, a cork board and a calendar over it, a socket and its leads under it. The
# room: a rug, jeans and a T-shirt on the floor and a jumper by the wardrobe (Blender's cloth: tools/museum/cloth.py OUT
# --sheet 0.62 0.7 --at -0.31 0.35 --drop 0.25 --boxes "-0.1,-0.06,0,0.08,0.1,0.11;0.12,-0.2,0,0.24,-0.08,0.06;
# -0.25,0.12,0,-0.14,0.26,0.05" --floor 0 --bend 0.3 --stiff 4 --mass 0.3 --turn 25 -> Museum\models\bed_heap_a.glb;
# --sheet 0.5 0.9 --at -0.25 0.45 --drop 0.3 --boxes "-0.05,-0.25,0,0.1,0.0,0.14;-0.2,0.15,0,0.0,0.3,0.07" --floor 0
# --bend 0.6 --stiff 6 --mass 0.4 --turn -15 -> bed_heap_b.glb), a holdall, an open magazine, paper round the bin, a
# tray of tapes by the boombox, a personal stereo and its headphones on the bed, a dartboard on the wardrobe's side,
# board games on top of it. Nothing here is in the way: the floor's things are walked over.
# THE SCREEN'S GLOW: the game's picture as light on the desk and the sitter (a spot from the glass, the picture's
# colour every fourth frame; no shadows, this room's things only).
const PLASTIC := Color(0.5, 0.435, 0.3)   # the ST's case: its scan's commonest shade (0.42 0.39 0.31), a little yellower -
                                          # the monitor's face is lit by the sky's cold light, the ST's top by the lamp
var screen_glow: SpotLight3D
var glow_now := Color(0, 0, 0)


func _cyl(at: Vector3, radius: float, tall: float, mat: Material, parent: Node3D = null, top := -1.0) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = radius
	c.top_radius = radius if top < 0.0 else top
	c.height = tall
	c.radial_segments = 20
	c.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.material_override = mat
	mi.position = at + Vector3(0, tall / 2.0, 0)
	mi.layers = LAYER
	(parent if parent != null else self).add_child(mi)
	return mi


func _group(at: Vector3, yaw: float) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	add_child(n)
	return n


# A picture lying flat (its top to -z before the turn).
func _flat(tex: Texture2D, size: Vector2, at: Vector3, yaw: float, parent: Node3D = null) -> MeshInstance3D:
	var q := PlaneMesh.new()
	q.size = size
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = 0.9
	m.metallic_specular = 0.2
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.position = at
	mi.rotation.y = yaw
	mi.layers = LAYER
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent != null else self).add_child(mi)
	return mi


func _drawn(img: Image) -> ImageTexture:
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


# One of the launcher's panels (art/panels), at a size; a plain colour where it is missing.
func _art(panel: String, w: int, h: int) -> Image:
	var path := Paths.at("art/panels/" + panel + ".png")
	var img: Image = Image.load_from_file(path) if FileAccess.file_exists(path) else null
	if img == null:
		img = Image.create(w, h, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.25, 0.2, 0.4))
		return img
	img.convert(Image.FORMAT_RGBA8)
	img.resize(w, h, Image.INTERPOLATE_LANCZOS)
	return img


# Lines of writing: rows of dashes, ragged at the right.
func _lines(img: Image, box: Rect2i, step: int, colour: Color, rng: RandomNumberGenerator, words := true) -> void:
	var y := box.position.y
	while y + 1 < box.end.y:
		var x := box.position.x
		var end := box.position.x + int(box.size.x * rng.randf_range(0.72, 1.0))
		while x < end:
			var w := mini(rng.randi_range(6, 22) if words else box.size.x, end - x)
			img.fill_rect(Rect2i(x, y, w, maxi(1, step / 3)), colour)
			x += w + 4
		y += step


func _floppy(at: Vector3, yaw: float, colour: Color, label: Color) -> void:
	var d := _group(at, yaw)
	_slab(Vector3(-0.045, 0, -0.047), Vector3(0.045, 0.0033, 0.047), Look.paint(colour, 0.45), d)
	_slab(Vector3(-0.012, 0.0005, 0.02), Vector3(0.026, 0.0038, 0.0468), Look.paint(Color(0.72, 0.72, 0.74), 0.3, 0.9), d)   # the shutter
	_slab(Vector3(-0.036, 0.0005, -0.0465), Vector3(0.036, 0.0036, 0.008), Look.paint(label, 0.8), d)                     # the label


func _tape(at: Vector3, yaw: float, colour: Color) -> void:
	var d := _group(at, yaw)
	_slab(Vector3(-0.0545, 0, -0.035), Vector3(0.0545, 0.017, 0.035), Look.paint(Color(0.1, 0.1, 0.11), 0.25), d)
	_slab(Vector3(-0.052, 0.0172, -0.033), Vector3(0.052, 0.0174, 0.033), Look.paint(Color(0.86, 0.84, 0.76), 0.7), d)    # the inlay under the lid: card,
	_slab(Vector3(-0.052, 0.0173, -0.033), Vector3(0.052, 0.0176, -0.012), Look.paint(colour, 0.7), d)                    # a band of colour
	_slab(Vector3(-0.03, 0.0173, 0.004), Vector3(0.03, 0.0176, 0.024), Look.paint(Color(0.12, 0.12, 0.13), 0.3), d)       # the tape's window
	_slab(Vector3(-0.052, 0.002, -0.0352), Vector3(0.052, 0.015, -0.035), Look.paint(Color(0.92, 0.9, 0.84), 0.8), d)     # its spine, written on


func _mug(at: Vector3, yaw: float, colour: Color, drink: Color) -> void:
	var d := _group(at, yaw)
	var glaze := Look.paint(colour, 0.25)
	_cyl(Vector3.ZERO, 0.038, 0.09, glaze, d, 0.041)
	_cyl(Vector3(0, 0.0895, 0), 0.036, 0.001, Look.paint(drink, 0.15), d)
	var loop := PackedVector3Array()
	for k in 9: loop.append(Vector3(0.036 + sin(PI * k / 8.0) * 0.03, 0.047 + cos(PI * k / 8.0) * 0.028, 0))
	Look.tube(d, loop, 0.0055, glaze, LAYER, 6, Vector3(0, 0, 1))


# A lead: a thin tube through these points (the room's own places).
func _lead(points: Array, radius: float, colour: Color) -> void:
	var smooth := PackedVector3Array()
	for i in points.size() - 1:   # (each span in four, rounded a little by its neighbours)
		var a: Vector3 = points[maxi(i - 1, 0)]
		var b: Vector3 = points[i]
		var c: Vector3 = points[i + 1]
		var e: Vector3 = points[mini(i + 2, points.size() - 1)]
		for k in 4:
			var f := k / 4.0
			smooth.append(0.5 * ((2.0 * b) + (c - a) * f + (2.0 * a - 5.0 * b + 4.0 * c - e) * f * f + (3.0 * b - a - 3.0 * c + e) * f * f * f))
	smooth.append(points[points.size() - 1])
	Look.tube(self, smooth, radius, Look.paint(colour, 0.5), LAYER, 5, Vector3(0, 1, 0))


func _build_clutter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1986
	var top := desk.y
	var plastic := Look.paint(PLASTIC, 0.75)
	var black := Look.paint(Color(0.05, 0.05, 0.055), 0.45)
	var red := Look.paint(Color(0.7, 0.07, 0.05), 0.35)
	# ---- the desk (x from the desk's middle: + is the sitter's left; z from the wall)
	# the mouse on its mat, its lead to the ST
	_slab(Vector3(desk.x - 0.5, top, z1 - 0.85), Vector3(desk.x - 0.285, top + 0.004, z1 - 0.62), Look.paint(Color(0.2, 0.32, 0.55), 0.95)).rotation.y = 0.06
	var mouse := _group(Vector3(desk.x - 0.39, top + 0.004, z1 - 0.73), -0.2)   # (the ST's: a plain box, two long buttons)
	_slab(Vector3(-0.03, 0, -0.05), Vector3(0.03, 0.024, 0.05), plastic, mouse)
	for sx in [-0.0295, 0.001]: _slab(Vector3(sx, 0.024, 0.004), Vector3(sx + 0.0285, 0.027, 0.049), Look.paint(PLASTIC.lightened(0.12), 0.6), mouse)
	_lead([Vector3(desk.x - 0.4, top + 0.014, z1 - 0.685), Vector3(desk.x - 0.4, top + 0.004, z1 - 0.6), Vector3(desk.x - 0.33, top + 0.004, z1 - 0.55),
		Vector3(desk.x - 0.26, top + 0.004, z1 - 0.57), Vector3(desk.x - 0.225, top + 0.012, z1 - 0.6)], 0.0025, Color(0.5, 0.48, 0.42))
	# the joystick: a black base, a red stick and its ball, two fire buttons; its lead round the back of the ST
	var joy := _group(Vector3(desk.x + 0.67, top, z1 - 0.62), 0.35)
	_slab(Vector3(-0.058, 0, -0.058), Vector3(0.058, 0.03, 0.058), black, joy)
	_cyl(Vector3(0, 0.03, 0), 0.02, 0.012, black, joy, 0.012)
	_cyl(Vector3(0, 0.04, 0), 0.006, 0.062, Look.paint(Color(0.6, 0.6, 0.62), 0.3, 0.9), joy)
	var ball := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.017
	sphere.height = 0.034
	sphere.radial_segments = 16
	sphere.rings = 8
	ball.mesh = sphere
	ball.material_override = red
	ball.position = Vector3(0, 0.108, 0)
	ball.layers = LAYER
	joy.add_child(ball)
	for sx in [-0.04, 0.04]: _cyl(Vector3(sx, 0.03, -0.04), 0.011, 0.006, red, joy)
	_lead([Vector3(desk.x + 0.65, top + 0.012, z1 - 0.565), Vector3(desk.x + 0.6, top + 0.004, z1 - 0.5), Vector3(desk.x + 0.44, top + 0.004, z1 - 0.5),
		Vector3(desk.x + 0.3, top + 0.004, z1 - 0.53), Vector3(desk.x + 0.24, top + 0.012, z1 - 0.58)], 0.003, Color(0.04, 0.04, 0.04))
	# loose disks, a pile of tapes, a mug of tea gone cold, a can, an apple, a watch
	var labels := [Color(0.93, 0.92, 0.86), Color(0.95, 0.85, 0.4), Color(0.9, 0.6, 0.55), Color(0.7, 0.85, 0.95)]
	var bodies := [Color(0.08, 0.16, 0.5), Color(0.06, 0.06, 0.07), Color(0.5, 0.5, 0.52), Color(0.55, 0.08, 0.06)]
	_floppy(Vector3(desk.x + 0.33, top, z1 - 0.6), 0.3, bodies[0], labels[0])
	_floppy(Vector3(desk.x + 0.37, top + 0.0034, z1 - 0.63), -0.5, bodies[1], labels[1])
	_floppy(Vector3(desk.x + 0.42, top, z1 - 0.56), 1.3, bodies[2], labels[2])
	_floppy(Vector3(desk.x - 0.71, top, z1 - 0.82), 0.15, bodies[1], labels[3])
	_floppy(Vector3(desk.x - 0.705, top + 0.0034, z1 - 0.815), -0.25, bodies[3], labels[0])
	var inlays := [Color(0.8, 0.2, 0.15), Color(0.15, 0.4, 0.7), Color(0.9, 0.8, 0.25), Color(0.2, 0.55, 0.3), Color(0.55, 0.3, 0.6)]
	for k in 4: _tape(Vector3(desk.x + 0.7 + rng.randf_range(-0.006, 0.006), top + 0.0176 * k, z1 - 0.45), PI + rng.randf_range(-0.14, 0.14), inlays[k])
	_mug(Vector3(desk.x + 0.31, top, z1 - 0.43), 2.4, Color(0.85, 0.82, 0.72), Color(0.3, 0.17, 0.08))
	var can := _group(Vector3(desk.x + 0.5, top, z1 - 0.41), 0.0)
	_cyl(Vector3.ZERO, 0.0325, 0.115, Look.paint(Color(0.62, 0.05, 0.05), 0.3, 0.6), can)
	_cyl(Vector3(0, 0.04, 0), 0.0328, 0.03, Look.paint(Color(0.9, 0.9, 0.88), 0.35, 0.3), can)
	_cyl(Vector3(0, 0.115, 0), 0.029, 0.001, Look.paint(Color(0.75, 0.75, 0.77), 0.25, 1.0), can)
	Look.prop(self, "food_apple_01", Vector3(desk.x + 0.72, top, z1 - 0.82), 0.8, LAYER)
	Look.prop(self, "digital_wrist_watch", Vector3(desk.x + 0.27, top, z1 - 0.3), 1.1, LAYER)
	# a sprite worked out on graph paper (the bedspread's llama), a second sheet under it, the pencil across them
	var graph := Image.create(420, 594, false, Image.FORMAT_RGBA8)
	graph.fill(Color(0.93, 0.94, 0.9))
	for g in range(0, 594, 10):
		graph.fill_rect(Rect2i(0, g, 420, 2 if g % 50 == 0 else 1), Color(0.6, 0.75, 0.88) if g % 50 == 0 else Color(0.78, 0.86, 0.93))
		if g < 420: graph.fill_rect(Rect2i(g, 0, 2 if g % 50 == 0 else 1, 594), Color(0.6, 0.75, 0.88) if g % 50 == 0 else Color(0.78, 0.86, 0.93))
	for y in 14:
		for x in 16:
			if LLAMA[y][x] == "#": graph.fill_rect(Rect2i(51 + x * 20, 51 + y * 20, 19, 19), Color(0.22, 0.22, 0.26))
	graph.fill_rect(Rect2i(50, 50, 322, 1), Color(0.2, 0.2, 0.25))
	graph.fill_rect(Rect2i(50, 331, 322, 1), Color(0.2, 0.2, 0.25))
	graph.fill_rect(Rect2i(50, 50, 1, 282), Color(0.2, 0.2, 0.25))
	graph.fill_rect(Rect2i(371, 50, 1, 282), Color(0.2, 0.2, 0.25))
	_lines(graph, Rect2i(52, 362, 300, 200), 16, Color(0.25, 0.25, 0.32), rng)   # (its DATA lines, in pencil)
	var notes := Image.create(420, 594, false, Image.FORMAT_RGBA8)
	notes.fill(Color(0.95, 0.94, 0.88))
	for g in range(70, 594, 18): notes.fill_rect(Rect2i(0, g, 420, 1), Color(0.7, 0.8, 0.9))
	notes.fill_rect(Rect2i(58, 0, 1, 594), Color(0.9, 0.5, 0.5))
	_lines(notes, Rect2i(70, 78, 320, 430), 18, Color(0.12, 0.15, 0.45), rng)
	_flat(_drawn(notes), Vector2(0.21, 0.297), Vector3(desk.x + 0.5, top + 0.0006, z1 - 0.76), -0.5)
	_flat(_drawn(graph), Vector2(0.21, 0.297), Vector3(desk.x + 0.46, top + 0.0012, z1 - 0.74), 0.22)
	var pencil := _group(Vector3(desk.x + 0.5, top + 0.0052, z1 - 0.7), 1.1)
	_cyl(Vector3(0, 0, 0), 0.0036, 0.165, Look.paint(Color(0.85, 0.65, 0.1), 0.5), pencil).rotation.x = PI / 2.0
	_cyl(Vector3(0, 0, 0.0895), 0.0036, 0.014, Look.paint(Color(0.8, 0.7, 0.55), 0.8), pencil, 0.0006).rotation.x = PI / 2.0
	_cyl(Vector3(0, 0, -0.088), 0.0037, 0.011, Look.paint(Color(0.8, 0.4, 0.4), 0.9), pencil).rotation.x = PI / 2.0
	for n in pencil.get_children(): (n as Node3D).position.y = 0.0   # (the cylinders' own lift, taken back: they lie)
	# a row of books at the back, on the sitter's right; the last leans
	# (2026-12-26: real ones among them - REAL_BOOKS - and paperbacks between)
	var row := ["c64_prg", Color(0.75, 0.6, 0.15), "mapping_c64", "st_tricks_tips", Color(0.5, 0.1, 0.1), Color(0.15, 0.35, 0.2), Color(0.85, 0.82, 0.75)]
	var bx := desk.x - 0.785
	for k in row.size():
		var last := k == row.size() - 1
		if row[k] is String:
			var size: Array = REAL_BOOKS[row[k]]
			var book := _group(Vector3(bx + size[3] / 2.0, top + size[1] / 2.0, z1 - 0.115), -PI / 2.0)   # (its spine north)
			_real_book(row[k], book)
			bx += size[3] + 0.001
		else:
			var thick := rng.randf_range(0.014, 0.026)
			var tall := rng.randf_range(0.172, 0.182)       # (paperbacks: all much of a height)
			var book := _group(Vector3(bx, top, z1 - 0.115), 0.0)
			if last: book.rotation.z = 0.22
			_slab(Vector3(0, 0, -0.055), Vector3(thick, tall, 0.055), Look.paint(row[k], 0.7), book)
			_slab(Vector3(0.002, tall - 0.0005, -0.052), Vector3(thick - 0.002, tall + 0.0005, 0.052), Look.paint(Color(0.9, 0.87, 0.78), 0.95), book)
			bx += thick + 0.001
	# two Usborne books on the floor, by the open magazine
	for e in [["usborne_machine_code", Vector3(x0 + 1.55, 0.0035, z0 + 2.38), 0.5], ["usborne_adventure", Vector3(x0 + 1.47, 0.009, z0 + 2.3), -0.2]]:
		var lying := Node3D.new()
		lying.position = e[1]
		lying.rotation = Vector3(-PI / 2.0, e[2], 0)
		add_child(lying)
		_real_book(e[0], lying)
	# the cork board over them and the calendar by the poster (the south wall)
	var cork := Image.create(400, 300, false, Image.FORMAT_RGBA8)
	cork.fill(Color(0.6, 0.43, 0.26))
	for k in 5000:
		var shade := rng.randf_range(-0.09, 0.09)
		cork.fill_rect(Rect2i(rng.randi_range(0, 398), rng.randi_range(0, 298), 2, 2), Color(0.6 + shade, 0.43 + shade, 0.26 + shade))
	var pinned := [[Rect2i(18, 20, 110, 80), Color(0.95, 0.93, 0.6)], [Rect2i(150, 14, 120, 150), Color(0.94, 0.94, 0.9)], [Rect2i(290, 30, 92, 70), Color(0.95, 0.7, 0.75)],
		[Rect2i(24, 130, 100, 140), Color(0.93, 0.93, 0.9)], [Rect2i(288, 124, 96, 62), Color(0.7, 0.88, 0.95)]]
	for k in pinned.size():
		var r: Rect2i = pinned[k][0]
		cork.fill_rect(Rect2i(r.position + Vector2i(3, 3), r.size), Color(0.36, 0.25, 0.14))   # (its shadow)
		cork.fill_rect(r, pinned[k][1])
		if k == 3: cork.blit_rect(_art("llamatron", r.size.x - 8, r.size.y - 8), Rect2i(0, 0, r.size.x - 8, r.size.y - 8), r.position + Vector2i(4, 4))
		else: _lines(cork, Rect2i(r.position + Vector2i(8, 18), r.size - Vector2i(16, 26)), 12, Color(0.15, 0.15, 0.3), rng)
		cork.fill_rect(Rect2i(r.position.x + r.size.x / 2 - 4, r.position.y + 3, 8, 8), [Color(0.8, 0.1, 0.1), Color(0.1, 0.3, 0.8), Color(0.95, 0.8, 0.1)][k % 3])
	cork.blit_rect(_art("gridrunner", 110, 82), Rect2i(0, 0, 110, 82), Vector2i(160, 200))
	cork.fill_rect(Rect2i(211, 203, 8, 8), Color(0.8, 0.1, 0.1))
	var cork_at := Vector3(desk.x - 0.7, 1.26, z1 - 0.012)
	_picture(_drawn(cork), 0.4, cork_at, PI)
	var edge := Look.surface("wood_66", Color(0.9, 0.75, 0.55), 0.6, true, 0.6)
	_slab(cork_at + Vector3(-0.21, 0.15, -0.012), cork_at + Vector3(0.21, 0.165, 0.008), edge)
	_slab(cork_at + Vector3(-0.21, -0.165, -0.012), cork_at + Vector3(0.21, -0.15, 0.008), edge)
	_slab(cork_at + Vector3(-0.21, -0.15, -0.012), cork_at + Vector3(-0.2, 0.15, 0.008), edge)
	_slab(cork_at + Vector3(0.2, -0.15, -0.012), cork_at + Vector3(0.21, 0.15, 0.008), edge)
	var month := Image.create(300, 420, false, Image.FORMAT_RGBA8)
	month.fill(Color(0.95, 0.94, 0.9))
	month.blit_rect(_art("mama_llama", 300, 210), Rect2i(0, 0, 300, 210), Vector2i(0, 0))
	month.fill_rect(Rect2i(0, 210, 300, 30), Color(0.75, 0.12, 0.1))
	for gy in 5:
		for gx in 7:
			var cell := Rect2i(12 + gx * 40, 252 + gy * 32, 36, 28)
			month.fill_rect(cell, Color(0.88, 0.87, 0.82))
			month.fill_rect(Rect2i(cell.position + Vector2i(4, 4), Vector2i(10, 6)), Color(0.75, 0.12, 0.1) if gx == 6 else Color(0.2, 0.2, 0.25))
			if gy * 7 + gx < 17: month.fill_rect(Rect2i(cell.position + Vector2i(8, 14), Vector2i(20, 3)), Color(0.15, 0.2, 0.55))   # (the days crossed off)
	month.fill_rect(Rect2i(146, 0, 8, 8), Color(0.3, 0.3, 0.3))
	_picture(_drawn(month), 0.27, Vector3(desk.x + 0.66, 1.42, z1 - 0.012), PI)
	# under the desk: a double socket, two plugs, their leads up behind the desk's back; the lamp's lead over its edge
	var white := Look.paint(Color(0.9, 0.89, 0.84), 0.5)
	var sock := Vector3(desk.x + 0.3, 0.32, z1)
	_slab(sock + Vector3(-0.073, -0.043, -0.01), sock + Vector3(0.073, 0.043, 0), white)
	for sx in [-0.035, 0.035]:
		_slab(sock + Vector3(sx - 0.024, -0.026, -0.04), sock + Vector3(sx + 0.024, 0.024, -0.01), white if sx < 0.0 else black)
		_lead([sock + Vector3(sx, -0.026, -0.027), sock + Vector3(sx * 1.5, -0.14, -0.035), sock + Vector3(sx * 4.0, -0.1, -0.03), Vector3(desk.x + sx * 5.0, top - 0.3, z1 - 0.03),
			Vector3(desk.x + sx * 3.0, top - 0.05, z1 - 0.02)], 0.0035, Color(0.85, 0.84, 0.8) if sx < 0.0 else Color(0.05, 0.05, 0.05))
	_lead([Vector3(desk.x + 0.62, top + 0.01, z1 - 0.2), Vector3(desk.x + 0.66, top + 0.004, z1 - 0.1), Vector3(desk.x + 0.7, top + 0.004, z1 - 0.045), Vector3(desk.x + 0.7, top - 0.12, z1 - 0.02)], 0.003, Color(0.05, 0.05, 0.05))
	# ---- the room
	# a rug, askew, where the feet land
	var rug := _slab(Vector3(-0.72, 0.0, -0.45), Vector3(0.72, 0.012, 0.45), Look.surface("carpet_12", Color(0.8, 0.34, 0.26), 0.7, true, 1.0))
	rug.position = Vector3(x0 + 1.72, 0.006, z0 + 1.62)
	rug.rotation.y = 0.07
	# clothes where they fell: jeans and a T-shirt by the bed, a jumper out of the wardrobe
	# (the jumper on the floor, not the bed: there it lay over the spread's llamas)
	var cloths := [["bed_heap_b.glb", Vector3(x0 + 2.24, 0.0, z0 + 2.2), 0.4, 1.0, Color(0.16, 0.22, 0.36), -1], ["bed_heap_a.glb", Vector3(x0 + 2.2, 0.0, z0 + 1.62), 2.1, 0.8, Color(0.55, 0.16, 0.13), -1],
		["bed_heap_a.glb", Vector3(x0 + 0.98, 0.0, z0 + 1.36), -0.5, 0.9, Color(1, 1, 1), 5]]
	for c in cloths:
		var heap := Look.model(c[0], LAYER)
		if heap == null: continue
		var wool := StandardMaterial3D.new()
		wool.albedo_color = c[4]
		wool.roughness = 1.0
		wool.metallic_specular = 0.0
		wool.cull_mode = BaseMaterial3D.CULL_DISABLED
		if c[5] >= 0:
			wool.albedo_texture = ImageTexture.create_from_image(_jumper(c[5]))
			wool.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		for mi in Look.meshes(heap): mi.material_override = wool
		heap.position = c[1]
		heap.rotation.y = c[2]
		heap.scale = Vector3.ONE * c[3]
		add_child(heap)
	# a holdall at the bed's foot
	var bag := _group(Vector3(x1 - 0.46, 0, z1 - 2.27), 0.12)
	var canvas := Look.paint(Color(0.1, 0.13, 0.28), 0.95)
	var body := MeshInstance3D.new()   # (a sausage bag: a capsule on its side, sat down a little)
	var roll := CapsuleMesh.new()
	roll.radius = 0.135
	roll.height = 0.56
	roll.radial_segments = 20
	roll.rings = 6
	body.mesh = roll
	body.material_override = canvas
	body.rotation.z = PI / 2.0
	body.scale = Vector3(0.94, 1.0, 1.0)     # (its own x is the room's upright now)
	body.position = Vector3(0, 0.127, 0)
	body.layers = LAYER
	bag.add_child(body)
	# its two white bands: hoops round it (owner 2026-12-26: "some squares sticking out of it" - they were boxes,
	# their corners out of the round bag), and its zip along the top, no longer than the bag is straight
	for sx in [-0.115, 0.115]:
		var band := MeshInstance3D.new()
		var hoop := CylinderMesh.new()
		hoop.top_radius = 0.1365
		hoop.bottom_radius = 0.1365
		hoop.height = 0.024
		hoop.radial_segments = 20
		hoop.rings = 1
		band.mesh = hoop
		band.material_override = Look.paint(Color(0.75, 0.74, 0.7), 0.9)
		band.rotation.z = PI / 2.0
		band.scale = body.scale
		band.position = Vector3(sx, 0.127, 0)
		band.layers = LAYER
		bag.add_child(band)
	_slab(Vector3(-0.1, 0.2535, -0.004), Vector3(0.1, 0.2565, 0.004), Look.paint(Color(0.75, 0.75, 0.7), 0.4, 0.8), bag)   # its zip
	for sz in [-0.05, 0.05]:
		var strap := PackedVector3Array()
		for k in 9: strap.append(Vector3(-0.11 + 0.22 * k / 8.0, 0.235 + sin(PI * k / 8.0) * 0.07, sz + sz * 1.4 * sin(PI * k / 8.0)))
		Look.tube(bag, strap, 0.007, black, LAYER, 5, Vector3(0, 0, 1))
	# a magazine open on the floor by the bed
	var pages := Image.create(840, 594, false, Image.FORMAT_RGBA8)
	pages.fill(Color(0.92, 0.9, 0.84))
	pages.fill_rect(Rect2i(30, 28, 360, 46), Color(0.78, 0.1, 0.08))
	pages.blit_rect(_art("iridis_alpha", 170, 230), Rect2i(0, 0, 170, 230), Vector2i(30, 92))
	for col in 3:
		var left := 30 + col * 124
		_lines(pages, Rect2i(left, 92 if col > 0 else 336, 112, 470 if col > 0 else 226), 9, Color(0.2, 0.2, 0.22), rng)
	pages.fill_rect(Rect2i(450, 28, 360, 538), Color(0.05, 0.05, 0.08))
	pages.blit_rect(_art("batalyx", 320, 400), Rect2i(0, 0, 320, 400), Vector2i(470, 46))
	_lines(pages, Rect2i(480, 466, 300, 80), 14, Color(0.95, 0.85, 0.3), rng)
	for g in 14: pages.fill_rect(Rect2i(413 + g, 0, 1, 594), Color(0.92, 0.9, 0.84).darkened(0.4 * (1.0 - absf(g - 6.5) / 7.0)))   # (the fold)
	var mag := _group(Vector3(x0 + 2.12, 0.0, z0 + 2.82), 0.35)
	_slab(Vector3(-0.212, 0.0, -0.15), Vector3(0.212, 0.005, 0.15), Look.paint(Color(0.88, 0.86, 0.8), 0.9), mag)
	var spread := Look.picture("art/press/zzap_batalyx_spread.jpg")   # (Zzap! 64 no. 8, pp. 12-13: the Batalyx review - zzap_pages.py)
	_flat(spread if spread != null else _drawn(pages), Vector2(0.42, 0.297), Vector3(0, 0.0056, 0), 0.0, mag)
	# paper that missed the bin
	var paper := Look.paint(Color(0.9, 0.89, 0.84), 1.0)
	var bin_at := Vector3(desk.x + 1.12, 0, z1 - 0.34)
	for off in [Vector3(-0.24, 0.028, -0.1), Vector3(0.08, 0.028, -0.27), Vector3(-0.1, 0.028, -0.34), Vector3(-0.09, 0.16, 0.085)]:
		var wad := MeshInstance3D.new()
		var lump := SphereMesh.new()
		lump.radius = 0.03
		lump.height = 0.056
		lump.radial_segments = 7
		lump.rings = 4
		wad.mesh = lump
		wad.material_override = paper
		wad.position = bin_at + off
		wad.rotation = Vector3(rng.randf() * 3.0, rng.randf() * 3.0, rng.randf() * 3.0)
		wad.scale = Vector3(1.0, rng.randf_range(0.75, 1.0), rng.randf_range(0.85, 1.1))
		wad.layers = LAYER
		add_child(wad)
	# a tray of tapes by the boombox, two out of it; school work on the floor by the desk
	var tray := Vector3(x0 + 0.62, 0, z0 + 2.58)
	if Look.prop(self, "wicker_basket_01", tray, 0.3, LAYER) != null:
		for k in 5: _tape(tray + Vector3(-0.1 + 0.05 * k, 0.03 + 0.004 * k, rng.randf_range(-0.02, 0.02)), 0.3 + PI / 2.0 + rng.randf_range(-0.1, 0.1), inlays[k])
	_tape(Vector3(x0 + 0.5, 0, z0 + 2.28), 0.9, inlays[2])
	_tape(Vector3(x0 + 0.86, 0, z0 + 2.42), -0.4, inlays[4])
	Look.prop(self, "binder_notebook", Vector3(x0 + 1.5, 0, z0 + 2.9), 0.5, LAYER)
	# on the bed: a personal stereo and its headphones (a band, two foam pads, the lead)
	var stereo := Look.prop(self, "portable_cassette_player", Vector3(x1 - 0.2, 0.492, z1 - 0.86), 0.4, LAYER)
	if stereo != null: stereo.rotation.x = -PI / 2.0
	var phones := _group(Vector3(x1 - 0.26, 0.493, z1 - 1.08), 0.9)   # (the duvet's top is ~0.49 here: its model's, not the flat pieces')
	var band := PackedVector3Array()
	for k in 13: band.append(Vector3(cos(PI * k / 12.0) * 0.078, 0.006, sin(PI * k / 12.0) * 0.078))
	Look.tube(phones, band, 0.0035, Look.paint(Color(0.6, 0.6, 0.62), 0.3, 0.9), LAYER, 5, Vector3(0, 1, 0))
	for sx in [-0.078, 0.078]: _cyl(Vector3(sx, 0.0, -0.004), 0.027, 0.016, Look.paint(Color(0.85, 0.4, 0.08), 1.0), phones)
	_lead([Vector3(x1 - 0.31, 0.499, z1 - 1.14), Vector3(x1 - 0.38, 0.495, z1 - 1.05), Vector3(x1 - 0.32, 0.495, z1 - 0.94), Vector3(x1 - 0.22, 0.5, z1 - 0.9)], 0.002, Color(0.05, 0.05, 0.05))
	# a dartboard on the wardrobe's side, board games on top of it
	Look.prop(self, "dartboard", Vector3(x0 + 0.32, 1.52, z0 + 1.502), 0.0, LAYER)
	var games := [[Vector3(0.27, 0.045, 0.4), Color(0.6, 0.1, 0.08), 0.1], [Vector3(0.25, 0.04, 0.37), Color(0.1, 0.25, 0.5), -0.12], [Vector3(0.2, 0.035, 0.3), Color(0.8, 0.65, 0.15), 0.3]]
	var gy := 2.0
	for g in games:   # (board games, their lids a little bigger than their boxes)
		var box := _group(Vector3(x0 + 0.3, gy, z0 + 1.22), g[2])
		var sz: Vector3 = g[0]
		_slab(Vector3(-sz.x / 2.0 + 0.004, 0, -sz.z / 2.0 + 0.004), Vector3(sz.x / 2.0 - 0.004, sz.y - 0.004, sz.z / 2.0 - 0.004), Look.paint(Color(0.85, 0.83, 0.76), 0.9), box)
		_slab(Vector3(-sz.x / 2.0, sz.y * 0.35, -sz.z / 2.0), Vector3(sz.x / 2.0, sz.y, sz.z / 2.0), Look.paint(g[1], 0.6), box)
		gy += sz.y
	# the screen's glow
	screen_glow = Look.spot(self, screen_at + Vector3(0, 0, -0.03), screen_at + Vector3(0, -0.25, -1.0), Color(1, 1, 1), 0.0, 1.9, 62.0, LAYER, false)


# The screen's glow: the picture's colour, eased; dark with no game on.
func _glow(delta: float) -> void:
	if screen_glow == null: return
	if frames % 4 == 0:
		var on := not st.asleep and st.taken > 4 and st.pic_w > 0 and st.picture_image != null
		var col := _sky_colour(st.picture_image, 0.0, 1.0) if on else Color(0, 0, 0)
		glow_now = glow_now.lerp(col, 0.3)
	var peak := maxf(glow_now.r, maxf(glow_now.g, glow_now.b))
	screen_glow.light_color = glow_now / peak if peak > 0.002 else Color(1, 1, 1)
	screen_glow.light_energy = sqrt(peak) * 2.2 if peak > 0.002 else 0.0
	screen_glow.visible = peak > 0.002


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
		var label := _texture(Paths.at("res/atari/labels/" + DISKS[i][4] + ".png")) if DISKS[i][4] != "" else null
		if label != null:   # (the label's own shape is the paper's: the whole of it)
			_picture(label, 0.074, Vector3(0, -0.0165, 0.0021), 0.0, 0.1, d)
		else:
			var tex := _texture(Paths.at("art/panels/" + DISKS[i][1] + ".png"))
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


func can_leave() -> bool:
	return at == At.SEATED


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
			if main.vr != null: far = maxf(far, main.vr.CLOSE)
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
	about = DISKS[sel][1] if at == At.BROWSE else ""
	match at:
		At.WALK:
			if not here: pass
			elif Vector2(p.x - seat.x, p.z - seat.z).length() < 1.3: prompt = "{A} Sit at the desk"
			elif Vector2(p.x - wardrobe_at.x, p.z - wardrobe_at.z).length() < 1.6: prompt = "{A} %s the wardrobe" % ("Close" if wardrobe_open else "Open")
		At.SEATED:
			var held := "\nIn your hand: %s" % DISKS[hand][0] if hand >= 0 else ""
			match _looked(yaw, pitch):
				1: prompt = ("{A} Put the disk back" if hand >= 0 else "{A} The disk box") + held
				2: prompt = ("{A} Put %s in the drive" % DISKS[hand][0]) if hand >= 0 else "The Atari ST\n{LEAVE} Leave\nNo disk in your hand"
				_: prompt = "At the desk\n{LEAVE} Leave" + held
		At.BROWSE:
			if flip != 0: sel = clampi(sel + flip, 0, DISKS.size() - 1)
			prompt = "%s\n{DPAD} Flip\n{A:Space} Take it\n{B} Put the box back" % DISKS[sel][0]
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
				st.more_pads = int(st.program == LLAMATRON)
				st.program_args = PackedStringArray(DISKS[hand][3])
				# (tests: any program on the monitor - MUSEUM_TEST_PROGRAM=tempest/t2k.exe|its argument|... - a new
				# exhibit link tried in the museum before it has a room)
				var other := OS.get_environment("MUSEUM_TEST_PROGRAM")
				if other != "":
					var parts := other.split("|")
					st.program = parts[0]
					st.more_pads = int(st.program == LLAMATRON)
					st.program_args = parts.slice(1)
				st_mat.set_shader_parameter("gain", 1.3)
				st.wake()
			if not st.asleep and st.taken > 4: at = At.PLAY
		At.PLAY:
			prompt = DISKS[hand][0] + "\n{BACK} Its menu\n{LEAVE} Close"
		At.EJECT:
			if t > 0.8: at = At.SEATED
	_place_disks(delta)
	if st.pic_w > 0 and st.pic_h > 0:   # the glass takes the picture's own shape (never stretched), inside the tube's face
		_fit_picture(float(st.pic_w) / st.pic_h)
	_sky(delta, hz)
	_glow(delta)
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


# (tests: bedat_X_Y_Z_YAW_PITCH - the eye X east of the west wall, Y up, Z south of the north wall; degrees; m = minus.
# main.gd's camera is placed after this room's update: room8.gd's after_camera calls this.)
func test_eye() -> void:
	for t in main.tries:
		if str(t).begins_with("bedat_") and frames >= 40:
			var v := str(t).replace("m", "-").split("_")
			main.camera.global_position = Vector3(x0 + float(v[1]), float(v[2]), z0 + float(v[3]))
			main.camera.rotation = Vector3(deg_to_rad(float(v[5])), deg_to_rad(float(v[4])), 0)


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
	if main.tries.has("diskbox") and frames == 240: at = At.BROWSE   # (tests: --x=warp6,diskbox - the disk box in the hands)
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
