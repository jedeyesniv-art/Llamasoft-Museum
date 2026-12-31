# The museum's second room: "Yak's Peruvian years" - the rest of the 8-bit era (owner 2026-12-15, a block-out; rebuilt
# 2026-12-18, the overhaul: "the Sheep corridor into the C64 room with the Batalyx Panopticon").
#
# THE BEND. Out of the Sheep in Space corridor the way BENDS LEFT, a quarter turn. Its outer wall is COLOURSPACE (the
# Atari 8-bit program itself: retro8's colourspace_a8, the stick moved for it), laid round the curve and sliding along
# it the way we walk (owner: "big chunky flowing pixels ... multicoloured sliding to the left"). Before it stands CIPPY
# (Ancipital's and Syncro's goat-man: Museum\cippy.png, cut out of Batalyx's Cippy on the Run), turning through the
# rainbow.
#
# THE ROOM (owner's pick 2026-12-18: "Altiplano at night"): an open-air plaza under the stars - no roof. North and
# south the walls climb away in stone terraces; the paving is setts, with a court of dark polished slate in the middle;
# braziers at the court's corners; moonlight from above. Its far wall is one screen of PSYCHEDELIA playing by itself
# (the 1984 program), a stone doorway in its middle (room3.gd: the way on). The games stand in stone niches: Iridis
# Alpha and the demos (Syncro first; tablets beside it: Commodore Horizons' article and listing) on the north wall,
# Return of the Mutant Camels and Mama Llama (tablets beside it: the Zzap! review and Jeff's interview) on the south,
# Voidrunner and Ancipital either side of the way in. The tablets' pages are read close: _press, reader.gd.
#
# THE BATALYX PANOPTICON, the centrepiece. In the middle of the court stands the Batalyx artwork under a shaft of light.
# A on it, and (owner 2026-12-18: "we need to feel them coming in and surrounding us") the plaza's lights die, a square
# of light opens in the floor round the visitor, the artwork goes down, four walls come up out of that square ONE
# AFTER ANOTHER, each throbbing its colour, and a ceiling comes down out of the stars on wires - a box, each of its six
# faces a screen with one of Batalyx's sub-games: Hallucin-O-Bomblets, AMC II, Iridis Base and Cippy on the Run on the
# walls, Syncro II on the ceiling, Psychedelia on the floor; then the faces light one by one. They are ONE GAME
# (owner: a playthrough is all of them at once, each knowing the others' completion): one Batalyx runs; picking a face
# (A, looking at it) is the game's own switch to that sub-game (the key our RB ring types: exhibit.want_sub), the view
# pulled to that face; L3 is the pause (the game held) and leaves that face showing its LAST PICTURE, ready to carry
# on. L3 twice more, not playing: the box goes back into the floor and the sky.
extends Node3D
const Paths := preload("res://paths.gd")

const Exhibit := preload("res://exhibit.gd")
const Screen := preload("res://screen.gd")
const Look := preload("res://look.gd")
const Ui := preload("res://ui.gd")

const BEND_H := 9.0                 # the bend's walls
const WALL_H := 20.0                # the room's
const PSY_H := (SIZE - 2.0) * 0.75  # Psychedelia's wall: the whole 4 : 3 picture, 38 m wide (taller than the room's other walls)
const SIZE := 40.0                  # the room, square
const TIERS := [8.0, 12.0, 16.0, 20.0]   # the terraces north and south: each one's top ...
const TIER_BACK := 2.2              # ... each this much further back
const DOOR_W := 1.4                 # the doorway in the middle of the Psychedelia wall (room3.gd: the way on)
const DOOR_H := 2.15
const JAMB := 0.55                  # ... its stone frame: this wide, PROUD into the room, a lintel LINTEL high
const LINTEL := 0.6
const PROUD := 0.7
const DUST := 0.85                  # the plaza's floor: how dusty (old_stone.gdshader)
const COURT := 8.0                  # the slate court's half width
const BOX := 12.0                   # the Panopticon: this square, BOX_H high (its walls 4 : 3)
const BOX_H := 9.0
const SEAM := 0.25                  # the line of light in the floor the walls come out of
const RISE := 8.6                   # seconds up (staged: _rise) ...
const DROP := 3.5                   # ... and down
const WALL_AT := [2.0, 2.9, 3.8, 4.7]   # the rise: each wall starts then (north, east, south, west), WALL_SECS long
const WALL_SECS := 2.3
const LID_AT := 6.3
const LID_SECS := 2.1
const NAMES := ["HALLUCIN-O-BOMBLETS", "AMC II", "IRIDIS BASE", "CIPPY ON THE RUN", "SYNCRO II", "PSYCHEDELIA"]
const DEMOS := [["1986", "SYNCRO", "syncro_c64_native"], ["1986", "TAURUS / TORUS", "torus_c64_native"],
	["1986", "TAURUS / TORUS TWO", "torus_two_c64_native"]]   # (years: to check)
# The places (owner 2026-12-20: "Let's put Syncro where Iridis is now. Iridis moves the left to take Ancipital's space,
# Ancip takes Syncro's space" - the wall round Syncro's new place for its Commodore Horizons pages): north, Iridis Alpha
# (west) and the demos' screen, Syncro first (east); Ancipital on the east wall, north of the way in. The list's
# order is the links' (ports, saves): unchanged.
const GAMES := [                    # year, title, retro8's id, the wall (0 north, 1 south, 2 / 3 east: south / north of the way in), along it (0..1)
	["1984", "ANCIPITAL", "ancipital_c64_native", 3, 0.0],     # (the wall we come in by, north of the way in)
	["1986", "IRIDIS ALPHA", "iridis_alpha_c64_native", 0, 0.3],
	["1987", "RETURN OF THE MUTANT CAMELS", "romc_c64_native", 1, 0.25],
	["1985", "MAMA LLAMA", "mama_llama_c64_native", 1, 0.7],
	["1987", "VOIDRUNNER", "voidrunner_c16_native", 2, 0.0],   # (... and south of it)
	["", "", "", 0, 0.7],                                      # DEMOS, three on one screen (X): Syncro first - its pages beside it
]
# the terraces' figures of light: a game's sprite (art/panels/icons), the wall (0 north, 1 south), along it, the tier
const FIGURES := [["ancipital", 0, 0.5, 0], ["iridis_alpha", 0, 0.12, 1], ["syncro", 0, 0.88, 1],   # (over their games' places)
	["romc", 1, 0.47, 0], ["metagalactic_llamas", 1, 0.1, 1], ["voidrunner", 1, 0.9, 1]]
const ART_W := 4.3                  # the Batalyx board's picture, this wide (the inlay's whole front: near square)
const LIGHT_FROM := Vector3(9.0, 30.0, 0.0)   # the shaft on it comes from here (from the middle): the board throws a shadow
# IRIDIS ALPHA'S WARP GATE (owner 2026-12-18: "the Warp Gate is a sprite of the Batalyx head. Could we turn that into
# a voxel model ... aged, weathered ... wooden carved"): planet one's gate as the game draws it - sixteen characters
# of its character set (mwenge's iridisalpha: planet1Charset $30-$3F, laid out by xPosSecondLevelSurfaceInactivePlanet),
# multicolour, so each pixel here is two C64 pixels wide. '.' the head, '+' its eyes and its post.
const GATE := [
	"  ..        ..  ", " ..          .. ", "..            ..", "..            ..", "..            ..",
	" .            . ", " ..          .. ", "  .. ...... ..  ", "  ............  ", ".. .......... ..",
	" .............. ", "  ..+++..+++..  ", "   ..++..++..   ", "   ..........   ", "   ..........   ",
	"   ... .. ...   ", "   ..........   ", "   .. .... ..   ", "    ..    ..    ", "     ......     ",
	"       ++       ", "       ++       ", "       ++       ", "       ++       ", "       ++       ",
	"       ++       ", "       ++       ", "       ++       "]
const GATE_POST := 20               # (its rows from here down: the post)

enum Pano { DOWN, RISING, UP, DROPPING }

var main: Node
var c := Vector2.ZERO               # the bend's centre (x, z)
var r_in := 4.0
var r_out := 12.0
var east := 0.0                     # the room: its east wall's x, its middle's z
var mid_z := 0.0
var middle := Vector3.ZERO          # ... and the Panopticon's place
var cippy_mat: ShaderMaterial
var cippy_tex: ImageTexture         # (for the floor's mirror, main.gd: his picture, his middle, the way out to him, his size)
var cippy_at := Vector3.ZERO
var cippy_out := Vector3.ZERO
var cippy_size := Vector2.ZERO
var bend_floor: MeshInstance3D
var cippy_lamp: OmniLight3D
var cs_film: VideoStreamPlayer      # the bend's Colourspace: a film (tools/museum/colourspace_wall.py)
var cs_colours: PackedColorArray = []   # ... each of its frames' colour as light
var cs_mat: ShaderMaterial
var cs_lamps: Array[OmniLight3D] = []
var cs_now: Array[Color] = []
var psy: Exhibit                    # the far wall's Psychedelia
var psy_mats: Array[ShaderMaterial] = []
var psy_away := 0.0
# THE WALL'S LIGHT (owner 2026-12-16: the Psychedelia wall should light the room): PSY_GRID lamps before it, each the
# colour of its part of the picture, read every few frames while the program runs; out with it
const PSY_GRID := Vector2i(4, 2)
const PSY_POWER := 300.0            # (owner 2026-12-18: "a main source of light in the room, really OTT")
const PSY_BEAM := 40.0              # ... and its two beams across the plaza (shadowed: the heads', the board's shadows)
const PSY_GAIN := 2.6
var psy_beams: Array[SpotLight3D] = []
var psy_lamps: Array[OmniLight3D] = []
var psy_cells: Array[Vector2] = []    # each lamp's place in the picture (u, v)
var psy_now: Array[Color] = []
var games: Array = []               # this room's Screens
# the plaza's own light: [light, its energy] - down with dim_k as the Panopticon comes up
var lights: Array = []
var glows: Array = []               # ... and [material, its emission energy]
var eye_mat: StandardMaterial3D     # the carved heads' eyes
var eye_lamps: Array[OmniLight3D] = []
var motes: CPUParticles3D           # dust in the shaft of light
var in_glow := 0.0                  # the visitor stands in the shaft (0 .. 1, eased)
var dim_k := 1.0
var art_k := 0.0                    # the artwork's way down into the floor (its light goes with it)
var bx: Exhibit                     # the Panopticon's Batalyx
var portrait: Node3D
var art_mat: StandardMaterial3D
var shaft_mat: ShaderMaterial
var seam_mat: StandardMaterial3D
var box: Node3D
var walls: Array[Node3D] = []       # the four that rise
var lid: Node3D                     # the ceiling, on its wires
var face_mat: Array[ShaderMaterial] = []   # the six faces (the sub-game's number - 1)
var face_tex: Array[ImageTexture] = []     # ... each one's last picture (before any is kept: the pulse)
var face_keep: Array[SubViewport] = []     # ... a kept one: the game's picture copied on the GPU, once (2026-12-20)
var face_seen: Array[bool] = []
var pulse_tex: Array[ImageTexture] = []    # a face with no picture yet: colour pulsing up it
var pulse_img: Image
var rumble: AudioStreamPlayer
var thud: AudioStreamPlayer
var thuds := 0                      # (the rise: how many of its five arrivals have sounded)
var pano := Pano.DOWN
var t := 0.0
var cur := 0                        # the face being played (1-6; 0: none)
var tour := 0                       # (the box up: each sub-game visited once for its first picture)
var tour_wait := 0
var leave_until := 0.0              # L3 once: again before this to leave
var prompt := ""
var about := ""   # the tile whose text {Y} shows here (main.gd _about_tile; "": none)
var here := false                   # the visitor is in the bend or the room
var auto := ""                      # (tests: --x=pano, --x=face1..6, leave)
var frames := 0
var up_for := 0.0                   # seconds the box has been up


func setup(main_: Node, vault_x: float, vault_r: float, ze: float, ud: String, loops: String, port: int) -> void:
	main = main_
	r_in = vault_r
	r_out = vault_r * 3.0
	c = Vector2(vault_x - vault_r * 2.0, ze)
	east = c.x - 2.0
	mid_z = ze - vault_r * 2.0
	middle = Vector3(east - SIZE / 2.0, 0, mid_z)
	_build_bend(vault_x, ze)
	_build_colourspace(loops)
	_build_cippy()
	_build_room(ze)
	_build_psychedelia(ud, port)
	_build_games(ud, loops, port + 2)
	_build_panopticon(ud, port + 1)
	_build_sound()


# ------------------------------------------------------------------------------------------------- the building

# A lamp without shadows (the pictures' own light, the fills): not the bedroom's things (render layer 3: room3.gd).
func _lamp(at: Vector3, colour: Color, energy: float, reach: float) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.position = at
	o.light_color = colour
	o.light_energy = energy
	o.omni_range = reach
	o.omni_attenuation = 1.3
	o.light_specular = 0.0   # (no lamp as a point in the polished floor: only the screens show there - owner 2026-12-16)
	add_child(o)
	o.light_cull_mask = 0xFFFFF & ~4
	return o


# A wall along a quarter circle about the bend's centre, seen from both sides; its picture's u runs the way we walk.
func _arc(radius: float, height: float, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 48
	for i in N:
		var q: Array = []
		for k in [i, i + 1]:
			var a: float = PI / 2.0 * float(k) / N
			q.append([Vector3(c.x + radius * cos(a), 0, c.y - radius * sin(a)), float(k) / N])
		var n: Vector3 = (Vector3(c.x, 0, c.y) - (q[0][0] + q[1][0]) / 2.0).normalized()
		var pts := [[q[0][0], Vector2(q[0][1], 1)], [q[1][0], Vector2(q[1][1], 1)],
			[q[1][0] + Vector3(0, height, 0), Vector2(q[1][1], 0)], [q[0][0] + Vector3(0, height, 0), Vector2(q[0][1], 0)]]
		for j in [0, 1, 2, 0, 2, 3]:
			st.set_normal(n)
			st.set_uv(pts[j][1])
			st.add_vertex(pts[j][0])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	add_child(mi)
	return mi


func _two_sided(m: StandardMaterial3D) -> StandardMaterial3D:
	var d := m.duplicate() as StandardMaterial3D
	d.cull_mode = BaseMaterial3D.CULL_DISABLED
	return d


func _build_bend(vault_x: float, ze: float) -> void:
	var stone := _two_sided(Look.surface("stone_blocks", Color(0.5, 0.5, 0.58), 3.0))
	# the floor: THE TUNNEL'S, all the way to the room (owner 2026-12-18: "keep the floor texture from the Sheep tunnel
	# until we enter the next room fully") - main.gd's corridor floor, the same black polish
	var dark := Look.paint(Color(0.03, 0.03, 0.035), 0.12)
	# (the joins: the bend's floor from the corridor's floor's end to the room's floor's edge, nothing sharing a plane)
	bend_floor = Look.box(self, Vector3(c.x - 2.0, -0.2, ze - 0.4 - (r_out - 0.2)), Vector3(c.x + r_out, 0, ze - 0.4), dark)   # (main.gd gives it the corridor's mirror: vault_floor.gdshader)
	_arc(r_out, BEND_H, stone)      # (behind Colourspace's picture: the wall's own back, seen from the plaza's sky)
	_arc(r_in, BEND_H, stone)
	for z in [ze - r_out - 0.15, ze - r_in + 0.15]:
		Look.box(self, Vector3(c.x - 1.6, 0, z - 0.15), Vector3(c.x, BEND_H - 0.02, z + 0.15), stone)
	# the corridor's end seen from the bend: the wall over its arch
	Look.box(self, Vector3(vault_x - r_in, r_in, ze), Vector3(vault_x + r_in, BEND_H, ze + 0.3), stone)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 48
	for i in N:
		var q: Array = []
		for k in [i, i + 1]:
			var a: float = PI * float(k) / N
			q.append(Vector3(vault_x - r_in * cos(a), r_in * sin(a), ze))
		var pts := [q[0], q[1], Vector3(q[1].x, r_in, ze), Vector3(q[0].x, r_in, ze)]
		for j in [0, 2, 1, 0, 3, 2]:
			st.set_normal(Vector3(0, 0, -1))
			st.add_vertex(pts[j])
	var arch := MeshInstance3D.new()
	arch.mesh = st.commit()
	arch.material_override = stone
	add_child(arch)
	# (the hall stands beyond the bend: black before it, so it is no shape against the stars)
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color(0, 0, 0)
	Look.box(self, Vector3(-26.8, r_in + 0.3, ze + r_out + 3.5), Vector3(25.2, r_in + 15.3, ze + r_out + 3.7), black)


# The bend's outer wall: COLOURSPACE, the Atari 8-bit program (owner 2026-12-18: the live one, its stick moved about,
# "is random and doesn't fit. Let's record a short, high resolution video where we hold to the left, so the pattern
# flows that way"): a film of it with the stick held left - tools/museum/colourspace_wall.py -> Museum\loops\
# colourspace_wall.ogv - the drawing alone, the wall's height, side by side round the curve (the light wraps at the
# picture's edge, so there is no seam), flowing the way we walk.
func _build_colourspace(loops: String) -> void:
	cs_mat = ShaderMaterial.new()
	cs_mat.shader = load("res://colourspace_wall.gdshader") as Shader
	var ogv := loops.path_join("colourspace_wall.ogv")
	if FileAccess.file_exists(ogv):
		var stream := VideoStreamTheora.new()
		stream.file = Paths.small_of(ogv)   # (the Deck's copy: tools/museum/film_small.py)
		cs_film = VideoStreamPlayer.new()
		cs_film.stream = stream
		cs_film.loop = true
		cs_film.visible = false
		cs_film.volume_db = -80.0
		add_child(cs_film)
		cs_film.play()
		var txt := FileAccess.open(loops.path_join("colourspace_wall.txt"), FileAccess.READ)
		while txt != null and not txt.eof_reached():
			var f := txt.get_line().split_floats(" ", false)
			if f.size() == 3: cs_colours.append(Color(f[0], f[1], f[2]))
	var wide := BEND_H * 1280.0 / 720.0   # one picture's width on the wall
	cs_mat.set_shader_parameter("tiles", PI / 2.0 * r_out / wide)
	_arc(r_out - 0.04, BEND_H, cs_mat)
	for k in 3:
		var a := PI / 2.0 * (k + 0.5) / 3.0
		cs_lamps.append(_lamp(Vector3(c.x + (r_out - 2.5) * cos(a), BEND_H * 0.5, c.y - (r_out - 2.5) * sin(a)), Color(1, 1, 1), 0.0, 20.0))
		cs_now.append(Color(0, 0, 0))


func _build_cippy() -> void:
	var file := _museum_file("cippy.png")
	var img := Image.load_from_file(file) if FileAccess.file_exists(file) else null
	if img == null: return
	var high := 5.6
	var out := Vector3(cos(PI / 4.0), 0, -sin(PI / 4.0))
	var tex := ImageTexture.create_from_image(img)
	# on the outer wall, half way round, facing the bend's middle: his shape in black, a little larger, behind him (he
	# stands before a wall of moving colour now)
	for k in 2:
		var size := high * (1.1 if k == 0 else 1.0)
		var quad := QuadMesh.new()
		quad.size = Vector2(size * img.get_width() / img.get_height(), size)
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		var m := ShaderMaterial.new()
		m.shader = load("res://sprite.gdshader") as Shader
		m.set_shader_parameter("shape", tex)
		m.set_shader_parameter("colour", Color(0, 0, 0))
		mi.material_override = m
		mi.position = Vector3(c.x, 4.4, c.y) + out * (r_out - (0.5 if k == 0 else 0.62))
		mi.rotation.y = atan2(-out.x, -out.z)
		add_child(mi)
		if k == 1:
			cippy_mat = m
			cippy_tex = tex
			cippy_at = mi.position
			cippy_out = out
			cippy_size = quad.size
	cippy_lamp = _lamp(Vector3(c.x, 4.4, c.y) + out * (r_out - 3.0), Color(1, 1, 1), 2.5, 16.0)


func _museum_file(name: String) -> String:
	return Paths.at("Museum/" + name)


# The room's dressed blocks, aged (one material: the walls, the frames, the niches, the heads' feet).
var _ashlar_mat: ShaderMaterial

func _ashlar() -> ShaderMaterial:
	if _ashlar_mat == null:
		_ashlar_mat = Look.old_stone("stone_blocks", Color(0.62, 0.62, 0.7), 3.0, {"depth": 0.0, "joints": 0.5, "age": 0.9, "streaks": 1.3, "moss": 0.65, "dust": 0.7, "joint_from_ao": true, "joint_range": Vector2(0.55, 0.9)})
	return _ashlar_mat


# THE NIGHT'S MIST (owner 2026-12-19: "foggier atmospherics in here to sell that we're in night time outside"): a
# bank of mist lying in the plaza - thick at the stones, thinning upwards, uneven - that the room's lights hang in
# (Psychedelia's colours, the shaft, the screens, the heads' red). A fog volume: it is where the plaza is, so walking
# in from the bend it is simply there ahead; main.gd turns the renderer's fog on for this room (mist: its strength).
const MIST := 0.023                 # (owner 2026-12-19: "great but let's turn it down a small amount": was 0.03)
var mist_mat: FogMaterial

func _build_mist() -> void:
	var fog := FogVolume.new()
	fog.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	fog.size = Vector3(SIZE + 6.0, 26.0, SIZE + 4.0 + TIER_BACK * 2.0 * TIERS.size())
	fog.position = middle + Vector3(1.0, 13.0, 0.0)
	mist_mat = FogMaterial.new()
	mist_mat.density = 0.0
	mist_mat.albedo = Color(0.78, 0.84, 1.0)
	mist_mat.height_falloff = 0.22
	mist_mat.edge_fade = 0.3
	var n := FastNoiseLite.new()
	n.seed = 1986
	n.frequency = 0.035
	n.fractal_octaves = 3
	var tex := NoiseTexture3D.new()
	tex.width = 48
	tex.height = 24
	tex.depth = 48
	tex.seamless = true
	tex.noise = n
	mist_mat.density_texture = tex
	fog.material = mist_mat
	add_child(fog)


# The mist's strength (main.gd: 0 away from here .. 1), less as the Panopticon closes (its faces are read through it).
func mist(k: float) -> void:
	if mist_mat != null: mist_mat.density = MIST * k * (0.25 + 0.75 * dim_k)


# DUST IN THE AIR over the whole plaza: slow, sparse, catching whatever light it drifts through.
func _build_air_dust() -> void:
	var dust := CPUParticles3D.new()
	dust.amount = 700
	dust.lifetime = 20.0
	dust.preprocess = 20.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(SIZE / 2.0 - 1.0, 3.2, SIZE / 2.0 - 1.0)
	dust.direction = Vector3(-0.6, -0.15, 0.3)
	dust.spread = 70.0
	dust.gravity = Vector3.ZERO
	dust.initial_velocity_min = 0.02
	dust.initial_velocity_max = 0.12
	var mote := QuadMesh.new()
	mote.size = Vector2(0.016, 0.016)
	dust.mesh = mote
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mm.albedo_color = Color(0.42, 0.42, 0.55)
	mm.disable_fog = true
	mm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mm.distance_fade_min_distance = 14.0   # (near the eye only: far off they would be a shimmer)
	mm.distance_fade_max_distance = 6.0
	dust.material_override = mm
	dust.position = middle + Vector3(0, 3.4, 0)
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dust)
	air_dust = dust


# THE JUNGLE, FAR OFF (owner 2026-12-19: "a subtle jungle ambience as a sound bed ... very low in the mix"): a
# recording of the Peruvian rainforest - Museum\audio\room2\tambopata.wav (Thijs Geritz, Tambopata, public domain:
# source.txt beside it; tools/museum/sounds.py) - its end faded into its start, round and round,
# very quietly. Without the file: no bed.
const JUNGLE_DB := -30.0
var jungle: AudioStreamPlayer
var jungle_k := 0.0
var air_dust: CPUParticles3D

func _build_jungle() -> void:
	var ogg := _museum_file("audio/room2/tambopata.ogg")   # (its ends laid over each other already: tools/museum/sounds_ogg.py)
	if FileAccess.file_exists(ogg):
		var o := AudioStreamOggVorbis.load_from_file(ogg)
		if o == null: return
		o.loop = true
		_jungle_plays(o)
		return
	var file := _museum_file("audio/room2/tambopata.wav")
	if not FileAccess.file_exists(file): return
	var w := AudioStreamWAV.load_from_file(file)
	if w == null or w.format != AudioStreamWAV.FORMAT_16_BITS: return
	var step := 4 if w.stereo else 2
	var data := w.data
	var frames := data.size() / step
	var lap := mini(int(w.mix_rate * 2.5), frames / 4)
	for i in lap:
		var a := float(i) / lap
		for ch in step / 2:
			var at := i * step + ch * 2
			data.encode_s16(at, int(data.decode_s16(at) * a + data.decode_s16((frames - lap + i) * step + ch * 2) * (1.0 - a)))
	data.resize((frames - lap) * step)
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = frames - lap
	_jungle_plays(w)


func _jungle_plays(stream: AudioStream) -> void:
	jungle = AudioStreamPlayer.new()
	jungle.stream = stream
	jungle.volume_db = -80.0
	add_child(jungle)


# The bed's level (main.gd: 0 away from here .. 1 in the bend and the plaza); under the Panopticon's game it sinks.
func air(k: float) -> void:
	if jungle == null: return
	jungle_k = k * (0.35 + 0.65 * dim_k)
	if jungle_k > 0.001:
		if not jungle.playing: jungle.play()
		jungle.volume_db = JUNGLE_DB + linear_to_db(jungle_k)
	elif jungle.playing:
		jungle.stop()


# Four boxes round the middle: a square ring from `inner` to `outer` (half widths), y0 .. y1.
func _ring(inner: float, outer: float, y0: float, y1: float, mat: Material) -> void:
	var m := middle
	Look.box(self, Vector3(m.x - outer, y0, m.z - outer), Vector3(m.x + outer, y1, m.z - inner), mat)
	Look.box(self, Vector3(m.x - outer, y0, m.z + inner), Vector3(m.x + outer, y1, m.z + outer), mat)
	Look.box(self, Vector3(m.x - outer, y0, m.z - inner), Vector3(m.x - inner, y1, m.z + inner), mat)
	Look.box(self, Vector3(m.x + inner, y0, m.z - inner), Vector3(m.x + outer, y1, m.z + inner), mat)


# The plaza's own light, kept to go down with the Panopticon.
func _own(l: Light3D) -> void:
	l.light_cull_mask = 0xFFFFF & ~4
	lights.append([l, l.light_energy])


func _glow(colour: Color, energy: float) -> StandardMaterial3D:
	var m := Look.glow(colour, energy)
	glows.append([m, energy])
	return m


func _build_room(ze: float) -> void:
	var wx := east - SIZE            # the Psychedelia wall's face
	var n := mid_z - SIZE / 2.0
	var s := mid_z + SIZE / 2.0
	# THE SECOND PASS (owner 2026-12-19, the arcade as the bar: "dustier on the floor ... larger, less regular rocks
	# as the tiling with slightly more pronounced occlusion mapping ... older and more weathered"): every stone here
	# is OLD STONE (Look.old_stone, old_stone.gdshader) - the floor great irregular flags drawn in depth, dust in
	# their joints, in drifts and piled against the walls; the walls streaked, mossed at the foot, dusty there
	var rect := Vector4(wx, n, east, s)
	var polygonal := Look.old_stone("stone_wall", Color(0.6, 0.6, 0.68), 4.0, {"depth": 0.08, "joints": 0.55, "age": 0.9, "streaks": 1.3, "moss": 0.8, "dust": 0.8, "height_range": Vector2(0.45, 0.93), "joint_range": Vector2(0.45, 0.75)})     # the terraces: fitted stones
	var ashlar := _ashlar()     # dressed blocks: the frames, the plain walls
	var setts := Look.old_stone("paving_flags", Color(0.78, 0.76, 0.76), 4.2, {"depth": 0.085, "joints": 0.7, "age": 0.6, "moss": 0.55, "dust": DUST, "room": rect, "rough_gain": 1.3, "height_range": Vector2(0.45, 0.81), "joint_range": Vector2(0.15, 0.5)})
	var slate := Look.old_stone("paving_slate", Color(1.5, 1.4, 1.35), 3.0, {"depth": 0.025, "joints": 0.5, "age": 0.6, "moss": 0.3, "dust": DUST * 0.8, "rough_gain": 1.6, "height_range": Vector2(0.5, 0.76), "joint_range": Vector2(0.2, 0.55)})
	# THE FLOOR: setts; in the middle the court - a kerb, slate, and in the slate the square the Panopticon's walls
	# come out of: a seam, dark until then
	_ring(COURT + 0.3, SIZE / 2.0, -0.2, 0.0, setts)
	_ring(COURT, COURT + 0.3, -0.2, 0.0, ashlar)
	_ring(BOX / 2.0 + SEAM, COURT, -0.2, 0.0, slate)
	seam_mat = StandardMaterial3D.new()
	seam_mat.albedo_color = Color(0.01, 0.01, 0.015)
	seam_mat.roughness = 0.9
	seam_mat.emission_enabled = true
	seam_mat.emission = Color(0.8, 0.6, 1.0)
	seam_mat.emission_energy_multiplier = 0.0
	_ring(BOX / 2.0, BOX / 2.0 + SEAM, -0.2, 0.0, seam_mat)
	Look.box(self, middle + Vector3(-BOX / 2.0, -0.2, -BOX / 2.0), middle + Vector3(BOX / 2.0, 0, BOX / 2.0), slate)
	# THE TERRACES north and south: the walls climb away from the plaza in steps
	for side in [-1.0, 1.0]:
		var edge: float = n if side < 0.0 else s
		for i in TIERS.size():
			var z0: float = edge + side * TIER_BACK * i
			var z1: float = z0 + side * (TIER_BACK + 0.6)
			Look.box(self, Vector3(wx - 0.4, 0.0 if i == 0 else TIERS[i - 1] - 0.4, minf(z0, z1)), Vector3(east + 0.4, TIERS[i], maxf(z0, z1)), polygonal)
			if i > 0:   # (a coping along each step's lip)
				Look.box(self, Vector3(wx - 0.4, TIERS[i - 1], minf(z0, z0 - side * 0.12)), Vector3(east + 0.4, TIERS[i - 1] + 0.22, maxf(z0, z0 - side * 0.12) + 0.0), ashlar)
	# the far wall (Psychedelia over all of it), round its doorway
	var half := (SIZE - DOOR_W) / 2.0
	for sgn in [-1.0, 1.0]:
		var z0: float = mid_z + sgn * DOOR_W / 2.0
		var z1: float = mid_z + sgn * (SIZE / 2.0 + 0.4)
		Look.box(self, Vector3(wx - 0.4, 0, minf(z0, z1)), Vector3(wx, PSY_H + 0.15, maxf(z0, z1)), ashlar)
	Look.box(self, Vector3(wx - 0.4, DOOR_H, mid_z - DOOR_W / 2.0 - 0.02), Vector3(wx, PSY_H + 0.15, mid_z + DOOR_W / 2.0 + 0.02), ashlar)
	# THE DOORWAY (owner 2026-12-18: "the join through the wall is messy"): a stone frame standing proud of the picture -
	# two jambs and a lintel, the wall's thickness lined inside it, a threshold - so the picture ends against stone
	for sgn in [-1.0, 1.0]:
		var z0: float = mid_z + sgn * DOOR_W / 2.0
		var z1: float = z0 + sgn * JAMB
		Look.box(self, Vector3(wx - 0.02, 0, minf(z0, z1)), Vector3(wx + PROUD, DOOR_H + LINTEL, maxf(z0, z1)), ashlar)
	Look.box(self, Vector3(wx - 0.02, DOOR_H, mid_z - DOOR_W / 2.0 - JAMB - 0.15), Vector3(wx + PROUD + 0.08, DOOR_H + LINTEL, mid_z + DOOR_W / 2.0 + JAMB + 0.15), ashlar)
	Look.box(self, Vector3(wx - 0.4, -0.01, mid_z - DOOR_W / 2.0), Vector3(wx + PROUD + 0.25, 0.012, mid_z + DOOR_W / 2.0), ashlar)
	# the wall we come in by, round the throat; a great lintel over it
	var side_w := (SIZE - r_in * 2.0) / 2.0
	for sgn in [-1.0, 1.0]:
		var z0: float = mid_z + sgn * r_in
		var z1: float = mid_z + sgn * (SIZE / 2.0 + 0.4)
		Look.box(self, Vector3(east, 0, minf(z0, z1)), Vector3(east + 0.4, WALL_H, maxf(z0, z1)), ashlar)
	Look.box(self, Vector3(east, BEND_H, mid_z - r_in - 0.02), Vector3(east + 0.4, WALL_H, mid_z + r_in + 0.02), ashlar)
	Look.box(self, Vector3(east - 0.5, BEND_H - 1.3, mid_z - r_in - 1.2), Vector3(east + 0.02, BEND_H + 0.4, mid_z + r_in + 1.2), ashlar)
	for sgn in [-1.0, 1.0]:
		var z0: float = mid_z + sgn * r_in
		Look.box(self, Vector3(east - 0.35, 0, minf(z0, z0 + sgn * 1.0)), Vector3(east + 0.02, BEND_H - 1.3, maxf(z0, z0 + sgn * 1.0)), ashlar)
	# (a small warm lamp over the doorway: the way on is seen from across the plaza)
	_own(Look.spot(self, Vector3(wx + 2.6, DOOR_H + LINTEL + 1.6, mid_z), Vector3(wx + 0.3, 1.0, mid_z), Color(1.0, 0.75, 0.5), 3.0, 8.0, 34.0))
	_stars()
	_build_mist()
	_build_air_dust()
	_build_jungle()
	# THE LIGHT (owner 2026-12-18: no fire - "our screens and the central spotlight can be our main source of light"):
	# Psychedelia's wall above all, the screens, the shaft on the board; the moon only faintly, from high over the
	# plaza (the terraces' form), a breath of blue to fill
	var moon := Look.spot(self, middle + Vector3(10.0, 62.0, -14.0), middle, Color(0.5, 0.62, 1.0), 1.3, 90.0, 26.0)
	moon.light_volumetric_fog_energy = 0.5
	_own(moon)
	for p in [[-0.25, -0.25], [0.25, 0.25]]:
		var fill := _lamp(Vector3(middle.x + p[0] * SIZE, 11.0, mid_z + p[1] * SIZE), Color(0.3, 0.36, 1.0), 1.0, 34.0)
		fill.light_volumetric_fog_energy = 0.15
		lights.append([fill, fill.light_energy])
	_build_heads(ashlar)
	# FIGURES OF LIGHT on the terraces: the games' own sprites, standing on the steps
	for f in FIGURES:
		var north: bool = f[1] == 0
		var tier: int = f[2 + 1]
		var z: float = (n if north else s) + (-1.0 if north else 1.0) * (TIER_BACK * (tier + 1) - 0.06)
		_figure(f[0], Vector3(wx + SIZE * float(f[2]), TIERS[tier] + 0.22, z), 0.0 if north else PI, 3.4)


# THE CARVED HEADS at the court's corners (where the braziers stood): Iridis Alpha's Warp Gate - the Batalyx goat's
# head on its post - as a totem of old timber, each pixel a block, the blocks standing prouder towards the middle of
# the shape (carved round); on a stone block, facing the board. Their eyes glow, slowly.
func _build_heads(stone: Material) -> void:
	var wood := Look.surface("wood_weathered", Color(0.5, 0.43, 0.38), 2.4, true, 1.0)
	wood.roughness = maxf(wood.roughness, 0.9)
	eye_mat = Look.glow(Color(1.0, 0.1, 0.03), 3.0)
	var mesh := _gate_mesh()
	const BIG := 1.3
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var at: Vector3 = middle + Vector3(sx * (COURT + 1.6), 0, sz * (COURT + 1.6))
			var to := Vector3(-sx, 0, -sz).normalized()
			Look.box(self, at + Vector3(-0.55, 0, -0.55), at + Vector3(0.55, 0.9, 0.55), stone)
			var head := MeshInstance3D.new()
			head.mesh = mesh
			head.set_surface_override_material(0, wood)
			head.set_surface_override_material(1, eye_mat)
			head.position = at + Vector3(0, 0.9, 0)
			head.rotation.y = atan2(to.x, to.z)
			head.scale = Vector3.ONE * BIG
			add_child(head)
			eye_lamps.append(_lamp(at + to * 1.3 + Vector3(0, 0.9 + 1.75 * BIG, 0), Color(1.0, 0.12, 0.04), 0.0, 6.5))
			main.columns.append(Vector3(at.x, 1.5, at.z))


func _gate_quad(st: SurfaceTool, a: Vector3, b: Vector3, c2: Vector3, d: Vector3, n: Vector3) -> void:
	var pts := [a, b, c2, a, c2, d] if (b - a).cross(c2 - a).dot(n) < 0.0 else [a, c2, b, a, d, c2]
	for v in pts:
		st.set_normal(n)
		st.add_vertex(v)


# The gate as blocks: surface 0 the timber, surface 1 the eyes. Its foot at y = 0, its front to +z.
func _gate_mesh() -> ArrayMesh:
	const W := 0.2    # a pixel: two C64 pixels wide, one high
	const H := 0.1
	var rows := GATE.size()
	# how far in from the shape's edge each pixel is (1 .. 3): its block's depth
	var deep: Array = []
	for y in rows:
		var line: Array = []
		for x in 16: line.append(0 if GATE[y][x] == " " else 3)
		deep.append(line)
	for turn in 2:
		for y in rows:
			for x in 16:
				if deep[y][x] == 0: continue
				var least := 3
				for o in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
					var nx: int = x + o[0]
					var ny: int = y + o[1]
					least = mini(least, deep[ny][nx] if nx >= 0 and nx < 16 and ny >= 0 and ny < rows else 0)
				deep[y][x] = mini(deep[y][x], least + 1)
	var timber := SurfaceTool.new()
	var eyes := SurfaceTool.new()
	timber.begin(Mesh.PRIMITIVE_TRIANGLES)
	eyes.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in rows:
		for x in 16:
			var ch: String = GATE[y][x]
			if ch == " ": continue
			var eye := ch == "+" and y < GATE_POST
			var st := eyes if eye else timber
			var z: float = 0.17 if eye else 0.2 if y >= GATE_POST else 0.14 + 0.1 * int(deep[y][x])   # (the eyes: set back)
			var x0 := (x - 8) * W
			var x1 := x0 + W
			var y1 := (rows - y) * H
			var y0 := y1 - H
			_gate_quad(st, Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z), Vector3(0, 0, 1))
			_gate_quad(st, Vector3(x0, y0, -z), Vector3(x1, y0, -z), Vector3(x1, y1, -z), Vector3(x0, y1, -z), Vector3(0, 0, -1))
			_gate_quad(st, Vector3(x0, y0, -z), Vector3(x0, y0, z), Vector3(x0, y1, z), Vector3(x0, y1, -z), Vector3(-1, 0, 0))
			_gate_quad(st, Vector3(x1, y0, -z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x1, y1, -z), Vector3(1, 0, 0))
			_gate_quad(st, Vector3(x0, y1, -z), Vector3(x1, y1, -z), Vector3(x1, y1, z), Vector3(x0, y1, z), Vector3(0, 1, 0))
			_gate_quad(st, Vector3(x0, y0, -z), Vector3(x1, y0, -z), Vector3(x1, y0, z), Vector3(x0, y0, z), Vector3(0, -1, 0))
	var mesh := timber.commit()
	eyes.commit(mesh)
	return mesh


# One of the terraces' figures: a game's sprite as a figure of light, `high` metres, its feet at `foot`.
func _figure(icon: String, foot: Vector3, yaw: float, high: float) -> void:
	var file := Paths.at("art/panels/icons/%s.png" % icon)
	if not FileAccess.file_exists(file): return
	var src := Image.load_from_file(file)
	if src == null: return
	src.convert(Image.FORMAT_RGBA8)
	var used := src.get_used_rect()
	if used.size.x <= 0: return
	var img := Image.create(used.size.x + 2, used.size.y + 2, false, Image.FORMAT_RGBA8)
	img.blit_rect(src, used, Vector2i(1, 1))
	var tex := ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0, 0, 0)
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.texture_repeat = false
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.emission_enabled = true
	m.emission = Color(1, 1, 1)
	m.emission_texture = tex
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission_energy_multiplier = 1.3
	glows.append([m, 1.3])
	var px := high / used.size.y
	var q := QuadMesh.new()
	q.size = Vector2(img.get_width() * px, img.get_height() * px)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.position = foot + Vector3(0, q.size.y / 2.0 - px, 0)
	mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


# No roof: the stars - points at every height from just over the walls to far up (they slide past each other as the
# visitor walks), each sized to its distance.
func _stars() -> void:
	var stars := MultiMesh.new()
	stars.transform_format = MultiMesh.TRANSFORM_3D
	stars.use_colors = true
	var dot := QuadMesh.new()
	dot.size = Vector2(1, 1)
	stars.mesh = dot
	const STARS := 3600
	stars.instance_count = STARS
	var rng := RandomNumberGenerator.new()
	rng.seed = 1984
	for i in STARS:
		var up := rng.randf_range(0.12, 1.0)
		var round := rng.randf() * TAU
		var far := rng.randf_range(60.0, 1300.0) * (0.35 + 0.65 * rng.randf())
		var dir := Vector3(cos(round) * sqrt(1.0 - up * up), up, sin(round) * sqrt(1.0 - up * up))
		var size := far * rng.randf_range(0.0016, 0.0042)
		var at := Vector3(middle.x, 0, mid_z) + dir * far
		# (some stray down into the first hall - kept, owner 2026-12-15: "really cool" - but none in the space before
		# the Gridrunner wall: its screen is 16.6 m wide at the hall's north end, z = -32, played from 17 m back)
		if absf(at.x) < 10.5 and at.y < 15.0 and at.z > -33.0 and at.z < 6.0:
			size = 0.0
		stars.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * size), at))
		var tint := Color(0.7, 0.8, 1.0).lerp(Color(1.0, 0.85, 0.95), rng.randf()) * rng.randf_range(0.5, 1.6)
		stars.set_instance_color(i, tint)
	var sky := MultiMeshInstance3D.new()
	sky.multimesh = stars
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.vertex_color_use_as_albedo = true
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.billboard_keep_scale = true
	sm.albedo_color = Color(2.2, 2.2, 2.2)
	sky.material_override = sm
	sky.extra_cull_margin = 4000.0
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sky)


# The far wall: PSYCHEDELIA over all of it - the 1984 program itself (owner 2026-12-15: "the main full-fat psych
# with the cool pixels", not Batalyx's sub-game), retro8's psychedelia_c64_native, the stick moved for it. The wall
# is wider than the picture's shape: the picture's middle band, as wide as the wall, never stretched.
func _build_psychedelia(ud: String, port: int) -> void:
	# (owner 2026-12-15: more of CRT++'s trails on this wall - the look's shared defaults are length 0.2, trails 0.2)
	psy = Exhibit.new("psychedelia_c64_native", port, ud.path_join("room2_psychedelia"), "1280x960",
		PackedStringArray(["--set=crt_psy_length=0.75", "--set=crt_psy_trails=0.85"]))
	# (its 1280 x 960 pictures, ~5 MB, up to 50 a second: read off the museum's own thread - 1.8 ms of every frame
	# there, up to 6 at once; owner 2026-12-19: "performance from the sheep tunnel through to the C64 room")
	psy.read_thread = not main.tries.has("noreader")
	# (owner 2026-12-21, the Steam Deck: "it looks like this has a large impact on performance in the second room" -
	# 1280 x 960 finished pictures, 5 MB each, up to 50 a second. Now its own C64 picture comes and its CRT, the
	# trails as set above, is drawn here - crt_look.gd, as Batalyx's box and the hall's screens; the wall's lamps
	# read the small picture: _psy_light)
	psy.use_raw_look()
	if psy.crt != null: psy.crt.wall = true
	psy.asleep = true
	# (its program off the Psychedelia disk - tools/psychedelia_extract.py, in the game files' table since 2026-12-21:
	# not there, the wall stays dark - never started, nor started again and again - owner 2026-12-21, the Steam Deck)
	psy.absent = not FileAccess.file_exists(Paths.at("C64/psychedelia-c64.prg"))
	# the picture in three parts round the doorway's stone frame (each its own part of the picture)
	var w := SIZE - 2.0
	var h := PSY_H   # (owner 2026-12-19: "looks a little short, let's have it at full height": the whole picture, not its middle 70 %)
	var top := 0.05 + h
	var dz := DOOR_W / 2.0 + JAMB - 0.05   # (the picture's edges run in behind the frame)
	var dy := DOOR_H + LINTEL - 0.05
	var parts := [[mid_z + dz, mid_z + w / 2.0, 0.05, top], [mid_z - w / 2.0, mid_z - dz, 0.05, top], [mid_z - dz, mid_z + dz, dy, top]]
	for k in parts.size():
		var z0: float = parts[k][0]
		var z1: float = parts[k][1]
		var y0: float = parts[k][2]
		var y1: float = parts[k][3]
		var m := ShaderMaterial.new()
		m.shader = load("res://screen.gdshader") as Shader
		m.set_shader_parameter("picture", psy.picture)
		m.set_shader_parameter("gain", PSY_GAIN)
		# (the wall faces east: the picture's left is at the south end, z = mid_z + w / 2 ... its right at the north)
		var u0 := (mid_z + w / 2.0 - z1) / w
		var v0 := (top - y1) / h
		m.set_shader_parameter("uv_at", Vector2(u0, v0))
		m.set_shader_parameter("uv_size", Vector2((z1 - z0) / w, (y1 - y0) / h))
		psy_mats.append(m)
		var quad := QuadMesh.new()
		quad.size = Vector2(z1 - z0, y1 - y0)
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = m
		mi.position = Vector3(east - SIZE + 0.05, (y0 + y1) / 2.0, (z0 + z1) / 2.0)
		mi.rotation.y = PI / 2.0
		add_child(mi)
	for gy in PSY_GRID.y:
		for gx in PSY_GRID.x:
			var u := (float(gx) + 0.5) / PSY_GRID.x
			var fy := (float(gy) + 0.5) / PSY_GRID.y
			var o := _lamp(Vector3(east - SIZE + 3.5, top - fy * h, mid_z + w / 2.0 - u * w), Color(1, 1, 1), 0.0, 36.0)
			o.light_volumetric_fog_energy = 0.12   # (the mist takes Psychedelia's colour from the two beams: shadows in it)
			psy_lamps.append(o)
			psy_cells.append(Vector2(u, fy))
			psy_now.append(Color(0, 0, 0))
	# two beams out of the wall across the plaza, each its half of the picture's colour: these throw the shadows
	for k in 2:
		var z := mid_z + (9.0 if k == 0 else -9.0)
		var beam := Look.spot(self, Vector3(east - SIZE + 1.2, 9.0, z), Vector3(middle.x + 8.0, 0.0, z * 0.4 + mid_z * 0.6), Color(1, 1, 1), 0.0, 52.0, 62.0, 0xFFFFF & ~4)
		beam.light_specular = 0.0
		beam.light_volumetric_fog_energy = 1.6
		psy_beams.append(beam)


func _build_games(ud: String, loops: String, port: int) -> void:
	var ashlar := _ashlar()
	for i in GAMES.size():
		var g: Array = GAMES[i]
		var s := Screen.new()
		s.w = 8.0
		s.h = 6.0
		s.spot_off = 7.0
		s.cased = true
		s.deep = 0.2
		s.year = g[0]
		s.title = g[1]
		var north: bool = g[3] == 0
		s.position = Vector3(east - SIZE + SIZE * float(g[4]), 1.0 + s.h / 2.0, mid_z + (-1.0 if north else 1.0) * (SIZE / 2.0 - 0.25))
		s.rotation.y = 0.0 if north else PI
		if g[3] >= 2:
			s.position = Vector3(east - 0.25, 1.0 + s.h / 2.0, mid_z + (1.0 if g[3] == 2 else -1.0) * (r_in + (SIZE / 2.0 - r_in) / 2.0))
			s.rotation.y = -PI / 2.0
		add_child(s)
		if g[2] == "": s.setup_versions(DEMOS, port + i, ud, loops)   # (the last of GAMES: its versions' links after it)
		else: main.set_up_screen(s, g[2], port + i, ud, loops)   # (its other versions, if any: main.gd VERSIONS)
		s.zone = 1   # (main.gd Zone.ROOM2)
		main.screens.append(s)
		games.append(s)
		# ITS NICHE: two stone jambs, a lintel over, a sill under - the screen set back between them
		var hw := s.w / 2.0
		var hh := s.h / 2.0
		for side in [-1.0, 1.0]:
			Look.box(s, Vector3(minf(side * (hw + 0.2), side * (hw + 1.1)), -hh - 0.5, -0.25), Vector3(maxf(side * (hw + 0.2), side * (hw + 1.1)), hh + 0.3, 0.6), ashlar)
		Look.box(s, Vector3(-hw - 1.4, hh + 0.3, -0.25), Vector3(hw + 1.4, hh + 1.3, 0.75), ashlar)
		Look.box(s, Vector3(-hw - 1.4, -hh - 1.0, -0.25), Vector3(hw + 1.4, -hh - 0.5, 0.8), ashlar)
		if PRESS.has(g[2]): _press(s, ashlar, PRESS[g[2]])   # its magazine pages either side (Mama Llama's, Syncro's)


# THE PRESS: magazine pages on stone tablets either side of a game's niche, each tablet ONE ARTICLE for the reader
# (reader.gd: A on it reads it close). The pages' own scans (Museum\art\press, tools/museum/press_pages.py); a spread
# is one picture, its two pages joined at the fold (owner 2026-12-20: "laid out so the two pages connect as a spread").
#   MAMA LLAMA (owner 2026-12-20: "the Mama Llama review and the subsequent interview they did with Jeff ... on the wall
#     next to ML"): left Zzap!'s review, right Jeff's interview - its first two pages a spread (Jeff and the llama
#     across both), then its third.
#   SYNCRO (the demos' screen; owner 2026-12-20: "an article that was about the original Syncro game (two pages) and
#     its code (3 pages) ... the code could be stacked vertically for space"): Commodore Horizons, January 1985 - left
#     the listing's three pages one over another (read up close: LT / RT the eye's height), right the article's spread.
# A tablet: its caption (its lines short enough for the tablet: it is not wrapped), its side (-1 left, 1 right, as one faces the screen), its pages' height, its rows of pages
# (top first; a row's pictures side by side, each as wide as its scan). A page not there: the panel bare.
const PRESS := {
	"mama_llama_c64_native": [
		["ZZAP! 64, MAY 1985\nTHE REVIEW", -1.0, 2.6, [["zzap_mama_llama_review"]]],
		["ZZAP! 64, CHRISTMAS 1985\nTHE MINTER INTERVIEW", 1.0, 2.6, [["zzap_minter_interview_spread", "zzap_minter_interview_3"]]]],
	"": [   # (the demos' screen: Syncro first)
		["COMMODORE\nHORIZONS\nJANUARY 1985\nTHE LISTING", -1.0, 1.9,
			[["horizons_syncro_listing_1"], ["horizons_syncro_listing_2"], ["horizons_syncro_listing_3"]]],
		["COMMODORE HORIZONS, JANUARY 1985\n64 STAR GAME: JEFF MINTER'S SYNCRO", 1.0, 2.6, [["horizons_syncro_spread"]]]],
}
const PRESS_FOOT := 0.9              # the pages' foot above the floor
const PRESS_GAP := 0.12              # between pages not joined
const PRESS_FROM := 5.6              # the tablets' inner edge from the screen's middle (the niche's sill reaches 5.4)
const PAGE_ASPECT := 0.72            # a page whose scan is missing: this wide for its height


func _press(s: Node3D, stone: Material, tablets: Array) -> void:
	var foot := PRESS_FOOT - s.position.y   # (in the screen's own space: its middle is s.position.y up)
	var dark := Look.paint(Color(0.05, 0.05, 0.07), 0.5)
	for t in tablets:
		var ph: float = t[2]
		var rows: Array = t[3]
		var texs: Array = []   # per row: its pictures (null: missing)
		var widths: Array = []
		var span := 0.0
		for row in rows:
			var rt: Array = []
			var rw: Array = []
			var total := -PRESS_GAP
			for name in row:
				var tex := Look.picture("art/press/%s.jpg" % name)
				rt.append(tex)
				rw.append(ph * (float(tex.get_width()) / tex.get_height() if tex != null else PAGE_ASPECT))
				total += rw[-1] + PRESS_GAP
			texs.append(rt)
			widths.append(rw)
			span = maxf(span, total)
		var tall := rows.size() * ph + (rows.size() - 1) * PRESS_GAP
		var side: float = t[1]
		var mid := side * (PRESS_FROM + 0.35 + span / 2.0)   # (0.2 of stone, 0.15 of panel, then the pages)
		var lo := Vector3(mid - span / 2.0, foot, 0.0)
		var hi := Vector3(mid + span / 2.0, foot + tall, 0.0)
		var cap := 0.2 + 0.175 * (String(t[0]).count("\n") + 1)   # (the caption's room over the pages)
		Look.box(s, lo + Vector3(-0.35, -0.35, -0.25), hi + Vector3(0.35, cap + 0.2, 0.12), stone)
		Look.box(s, lo + Vector3(-0.15, -0.15, 0.1), hi + Vector3(0.15, cap, 0.16), dark)
		var card := Label3D.new()
		card.text = t[0]
		card.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		if Ui.font != null: card.font = Ui.font
		card.font_size = 48
		card.pixel_size = 0.003
		card.modulate = Color(0.85, 0.85, 0.9)
		card.position = Vector3(mid, hi.y + 0.1, 0.165)
		s.add_child(card)
		var article := Node3D.new()   # (the reader's: its middle, its +z out of the pages)
		article.position = Vector3(mid, foot + tall / 2.0, 0.17)
		s.add_child(article)
		var mats: Array = []
		for r in rows.size():
			var rw: Array = widths[r]
			var x: float = -(rw.reduce(func(a, w): return a + w, 0.0) + (rw.size() - 1) * PRESS_GAP) / 2.0
			var y := tall / 2.0 - ph / 2.0 - r * (ph + PRESS_GAP)
			for k in rw.size():
				var tex: Texture2D = texs[r][k]
				if tex != null:
					var m := StandardMaterial3D.new()
					m.albedo_texture = tex
					m.roughness = 0.85
					m.emission_enabled = true   # (the room is dim stone: the pages carry a little light of their own, to read by)
					m.emission_texture = tex
					m.emission_energy_multiplier = 0.45
					var q := MeshInstance3D.new()
					var quad := QuadMesh.new()
					quad.size = Vector2(rw[k], ph)
					q.mesh = quad
					q.material_override = m
					q.position = Vector3(x + rw[k] / 2.0, y, 0.0)
					article.add_child(q)
					mats.append(m)
				x += rw[k] + PRESS_GAP
		main.reader.add(article, Vector2(span, tall), mats)


func _face(parent: Node3D, n: int, size: Vector2, at: Vector3, turn: Vector3, crop := Rect2(0, 0, 1, 1)) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://screen.gdshader") as Shader
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.02, 0.02, 0.05))
	var tex := ImageTexture.create_from_image(img)
	m.set_shader_parameter("picture", tex)
	m.set_shader_parameter("uv_at", crop.position)
	m.set_shader_parameter("uv_size", crop.size)
	face_mat[n - 1] = m
	face_tex[n - 1] = tex
	var quad := QuadMesh.new()
	quad.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = m
	mi.position = at
	mi.rotation = turn
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _build_panopticon(ud: String, port: int) -> void:
	bx = Exhibit.new("batalyx_c64_native", port, ud.path_join("room2_batalyx"), "960x720")
	bx.use_raw_look()   # (its CRT drawn here - crt_look.gd; a face's kept picture a GPU copy: _keep)
	bx.asleep = true
	face_mat.resize(6)
	face_tex.resize(6)
	face_seen.resize(6)
	pulse_img = Image.create(1, 24, false, Image.FORMAT_RGBA8)
	for i in 6: pulse_tex.append(ImageTexture.create_from_image(pulse_img))
	# THE ARTWORK in the middle of the court, like an advert (owner 2026-12-18: "it feels magical. Enhance this effect
	# but don't break it"): the board as it was - its own light, on both faces now - on a stone foot; a shaft of light
	# comes down on it out of the stars, a pool of it on the slate round it, and the board breathes
	portrait = Node3D.new()
	portrait.position = middle
	add_child(portrait)
	# (owner 2026-12-18: "the art ... is cropped at the side, let's give the full view and make the frame fit the art":
	# the inlay's whole front - tools/museum/batalyx_board.py - and the board the picture's shape)
	var art := _museum_file("batalyx_front.png")
	if not FileAccess.file_exists(art): art = Paths.at("art/panels/batalyx.png")
	var img := Image.load_from_file(art) if FileAccess.file_exists(art) else null
	art_mat = StandardMaterial3D.new()
	art_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var tall := ART_W * 4.0 / 3.0
	if img != null:
		tall = ART_W * img.get_height() / float(img.get_width())
		img.generate_mipmaps()
		art_mat.albedo_texture = ImageTexture.create_from_image(img)
		art_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	else: art_mat.albedo_color = Color(0.5, 0.2, 0.7)
	const FOOT := 0.65
	const EDGE := 0.09   # the frame round the picture
	for side in [1.0, -1.0]:
		var pq := QuadMesh.new()
		pq.size = Vector2(ART_W, tall)
		var pmi := MeshInstance3D.new()
		pmi.mesh = pq
		pmi.material_override = art_mat
		pmi.position = Vector3(side * 0.08, FOOT + EDGE + tall / 2.0, 0)
		pmi.rotation.y = side * PI / 2.0
		pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		portrait.add_child(pmi)
	var dark := Look.paint(Color(0.03, 0.03, 0.06), 0.4)
	Look.box(portrait, Vector3(-0.06, FOOT, -ART_W / 2.0 - EDGE), Vector3(0.06, FOOT + tall + EDGE * 2.0, ART_W / 2.0 + EDGE), dark)
	Look.box(portrait, Vector3(-0.35, 0, -1.5), Vector3(0.35, FOOT, 1.5), Look.surface("stone_blocks", Color(0.62, 0.62, 0.7), 3.0, false))
	# THE SHAFT (owner 2026-12-18: "it clips awkwardly to the floor ... It needs light on the floor there also, with the
	# sign casting a shadow ... When we step into it, it should feel like we're in a glow"): it leans - from high and
	# east, the way we come in - so the board's face is lit and its shadow lies long behind it; the cone of light fades
	# out towards the floor, where the lamp's own pool takes over; dust drifts in it; and standing in it, it brightens
	# round the visitor
	var dir := LIGHT_FROM.normalized()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.4
	cone.bottom_radius = 4.6
	cone.height = 46.0
	cone.cap_top = false
	cone.cap_bottom = false
	cone.radial_segments = 48
	var shaft := MeshInstance3D.new()
	shaft.mesh = cone
	shaft_mat = ShaderMaterial.new()
	shaft_mat.shader = load("res://shaft.gdshader") as Shader
	shaft_mat.set_shader_parameter("colour", Color(0.82, 0.8, 1.0))
	shaft.material_override = shaft_mat
	shaft.position = middle + dir * 21.5
	shaft.rotation.z = -atan2(dir.x, dir.y)
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shaft)
	var pool := Look.spot(self, middle + LIGHT_FROM, middle + Vector3(-0.5, 0, 0), Color(0.9, 0.88, 1.0), 60.0, 48.0, 8.0, 0xFFFFF & ~4)
	pool.spot_angle_attenuation = 0.6   # (a soft edge on the floor)
	pool.spot_attenuation = 0.5
	pool.set_meta("pool", true)
	pool.light_volumetric_fog_energy = 0.0   # (the shaft is drawn - shaft.gdshader, soft edged, fading into the floor; the mist's own cone of this lamp was "too crisp": owner 2026-12-19)
	lights.append([pool, -pool.light_energy])   # (negative: it STAYS as the plaza goes dark - _dim)
	motes = CPUParticles3D.new()
	motes.amount = 140
	motes.lifetime = 12.0
	motes.preprocess = 12.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(3.2, 4.0, 3.2)
	motes.direction = Vector3(0.3, -1, 0.2)
	motes.spread = 60.0
	motes.gravity = Vector3.ZERO
	motes.initial_velocity_min = 0.03
	motes.initial_velocity_max = 0.12
	var mote := QuadMesh.new()
	mote.size = Vector2(0.011, 0.011)
	motes.mesh = mote
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mm.albedo_color = Color(0.5, 0.5, 0.62)
	motes.material_override = mm
	motes.position = middle + Vector3(0.8, 4.2, 0)
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(motes)
	# the box: four walls (their screens inside), the ceiling on four wires, the floor's screen
	box = Node3D.new()
	box.position = middle
	box.visible = false
	add_child(box)
	var shell := Look.paint(Color(0.04, 0.04, 0.08), 0.5)
	var h := BOX / 2.0
	# (north: Hallucin-O-Bomblets, east: AMC II, south: Iridis Base, west: Cippy on the Run)
	var sides := [[Vector3(0, 0, -h), 0.0], [Vector3(h, 0, 0), -PI / 2.0], [Vector3(0, 0, h), PI], [Vector3(-h, 0, 0), PI / 2.0]]
	for i in 4:
		var w := Node3D.new()
		w.position = sides[i][0]
		w.rotation.y = sides[i][1]
		box.add_child(w)
		walls.append(w)
		Look.box(w, Vector3(-h - 0.15, 0, -0.15), Vector3(h + 0.15, BOX_H, -0.01), shell)
		_face(w, i + 1, Vector2(BOX, BOX_H), Vector3(0, BOX_H / 2.0, 0), Vector3.ZERO)
	lid = Node3D.new()
	box.add_child(lid)
	Look.box(lid, Vector3(-h - 0.15, 0.01, -h - 0.15), Vector3(h + 0.15, 0.15, h + 0.15), shell)
	# (Syncro II overhead: its top to the north; the picture whole, 4 : 3, in the square)
	_face(lid, 5, Vector2(BOX, BOX_H), Vector3(0, -0.01, 0), Vector3(PI / 2.0, 0, 0))
	var wire := Look.paint(Color(0.5, 0.5, 0.6), 0.3, 0.8)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Look.box(lid, Vector3(sx * (h - 0.4) - 0.015, 0.1, sz * (h - 0.4) - 0.015), Vector3(sx * (h - 0.4) + 0.015, 60.1, sz * (h - 0.4) + 0.015), wire)
	# (Psychedelia underfoot: the pattern's middle square)
	_face(box, 6, Vector2(BOX, BOX), Vector3(0, 0.02, 0), Vector3(-PI / 2.0, 0, 0), Rect2(0.2375, 0.0, 0.525, 0.7))
	_place([0.0, 0.0, 0.0, 0.0], 0.0, 0.0)
	_dim(1.0, 0.0)


# The box: each wall's way out of the floor (0 down .. 1 up), the ceiling's way down its wires, the artwork's way
# down into the floor.
func _place(wall_k: Array, lid_k: float, art: float) -> void:
	art_k = art
	var any := lid_k > 0.0
	for i in 4:
		walls[i].position.y = -(BOX_H + 0.2) * (1.0 - wall_k[i])
		walls[i].visible = wall_k[i] > 0.0
		any = any or wall_k[i] > 0.0
	lid.position.y = lerpf(70.0, BOX_H, lid_k)
	lid.visible = lid_k > 0.0
	portrait.position.y = -5.6 * art_k
	portrait.visible = art_k < 1.0
	box.visible = any


# The plaza's light at k (1 as it is .. 0 dark: the Panopticon's), and the floor's seam alight (0 .. 1).
func _dim(k: float, seam: float) -> void:
	dim_k = k
	for l in lights:
		var e: float = l[1]
		# (the artwork's pool stays while the plaza darkens, and goes as the artwork does)
		(l[0] as Light3D).light_energy = e * k if e >= 0.0 else -e * (1.0 - art_k)
	for g in glows: (g[0] as StandardMaterial3D).emission_energy_multiplier = g[1] * k
	for s in games: s.dim = maxf(k, 0.03)
	for m in psy_mats: m.set_shader_parameter("gain", PSY_GAIN * k)
	if shaft_mat != null: shaft_mat.set_shader_parameter("power", 0.085 * (1.0 + 0.9 * in_glow) * (1.0 - art_k))
	if motes != null: motes.visible = art_k < 0.6
	if air_dust != null: air_dust.visible = k > 0.5   # (none inside the Panopticon)
	if seam_mat != null:
		seam_mat.emission_energy_multiplier = 7.0 * seam
		seam_mat.emission = Color.from_hsv(fposmod(Time.get_ticks_msec() / 1000.0 * 0.08, 1.0), 0.55, 1.0)


# The rise at t seconds (owner 2026-12-18: "we need to feel them coming in and surrounding us"): the plaza's lights
# die and the square opens in the floor; the artwork goes down; the walls come up one after another, each landing
# with a thud; the ceiling falls out of the stars and stops.
func _rise(sec: float) -> void:
	var wall_k := [0.0, 0.0, 0.0, 0.0]
	var landed := 0
	for i in 4:
		var k := clampf((sec - WALL_AT[i]) / WALL_SECS, 0.0, 1.0)
		wall_k[i] = 1.0 - pow(1.0 - k, 3.0)   # (fast out of the floor, easing into place)
		if k >= 1.0: landed += 1
	var lk := clampf((sec - LID_AT) / LID_SECS, 0.0, 1.0)
	if lk >= 1.0: landed += 1
	_place(wall_k, lk * lk if lk > 0.0 else 0.0, smoothstep(1.4, 4.4, sec))
	_dim(1.0 - smoothstep(0.0, 1.5, sec), smoothstep(0.8, 1.9, sec))
	while thuds < landed:
		thuds += 1
		if thud != null:
			thud.pitch_scale = 0.7 if thuds == 5 else 1.0 + 0.04 * thuds
			thud.volume_db = 0.0 if thuds == 5 else -5.0
			thud.play()
	if rumble != null:
		rumble.volume_db = linear_to_db(maxf(0.0001, smoothstep(0.2, 2.0, sec) * (1.0 - smoothstep(RISE - 0.5, RISE, sec))))
		if not rumble.playing: rumble.play()


func _fall(k: float) -> void:   # the box going back, k from 1 (up) to 0
	var s := smoothstep(0.0, 1.0, k)
	_place([s, s, s, s], s, s)
	_dim(1.0 - s, s * 0.6)
	if rumble != null:
		rumble.volume_db = linear_to_db(maxf(0.0001, 0.6 * sin(PI * k)))
		if k <= 0.0: rumble.stop()
		elif not rumble.playing: rumble.play()


# The Panopticon's sound, made here: a low rumble while the stone moves, a thud as each piece lands.
func _wav(samples: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size(): data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = samples.size()
	return w


func _build_sound() -> void:
	const RATE := 22050.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 1985
	var n := int(RATE * 3.0)
	var raw := PackedFloat32Array()
	raw.resize(n)
	var low := 0.0
	var low2 := 0.0
	for i in n:
		low += (rng.randf_range(-1.0, 1.0) - low) * 0.02    # (noise through two low passes: stone on stone)
		low2 += (low - low2) * 0.03
		raw[i] = low2 * 9.0 + 0.22 * sin(TAU * 37.0 * i / RATE) * (0.7 + 0.3 * sin(TAU * 1.0 * i / RATE))
	var lap := int(RATE * 0.4)      # (its end faded into its start: a loop without a click)
	var loop := PackedFloat32Array()
	loop.resize(n - lap)
	for i in n - lap:
		var a := float(i) / lap if i < lap else 1.0
		loop[i] = raw[i] * a + (raw[n - lap + i] * (1.0 - a) if i < lap else 0.0)
	rumble = AudioStreamPlayer.new()
	rumble.stream = _wav(loop, true)
	rumble.volume_db = -80.0
	add_child(rumble)
	n = int(RATE * 1.1)
	var hit := PackedFloat32Array()
	hit.resize(n)
	low = 0.0
	var phase := 0.0
	for i in n:
		var sec := i / RATE
		phase += TAU * (34.0 + 50.0 * exp(-sec * 14.0)) / RATE
		low += (rng.randf_range(-1.0, 1.0) - low) * 0.12
		hit[i] = (0.85 * sin(phase) * exp(-sec * 4.5) + low * 1.6 * exp(-sec * 16.0)) * minf(1.0, i / 40.0)
	thud = AudioStreamPlayer.new()
	thud.stream = _wav(hit, false)
	thud.max_polyphony = 3
	add_child(thud)


# -------------------------------------------------------------------------------------------------- the walking

# May the visitor stand at p? (main.gd asks, with the hall's and the corridor's own places.)
func allowed(p: Vector3) -> bool:
	if pano != Pano.DOWN:
		return absf(p.x - middle.x) < BOX / 2.0 - 0.7 and absf(p.z - middle.z) < BOX / 2.0 - 0.7
	var d := Vector2(p.x - c.x, p.z - c.y)
	if d.x >= 0.0 and d.y <= 0.3 and d.length() > r_in + 0.6 and d.length() < r_out - 0.9: return true   # the bend
	if p.x <= c.x + 0.3 and p.x >= east - 1.5 and absf(p.z - mid_z) < r_in - 0.6: return true          # the throat
	# the far wall's doorway: between its jambs, from the plaza through the wall
	if p.x <= east - SIZE + PROUD + 0.5 and p.x >= east - SIZE - 0.6 and absf(p.z - mid_z) < DOOR_W / 2.0 - 0.3: return true
	# the plaza (clear of the niches' sills and the doorway's frame)
	if p.x < east - 1.4 and p.x > east - SIZE + PROUD + 0.4 and absf(p.z - mid_z) < SIZE / 2.0 - 1.4:
		return absf(p.x - middle.x) > 0.9 or absf(p.z - middle.z) > ART_W / 2.0 + 0.6   # (round the board)
	return false


# (on its own floor: the Tempest Zone lies over it - Tempest 3000's station, 80 degrees round, stands above it, and
# its Psychedelia wall ran there unseen: T3K played at ~90 fps, 2026-12-17) The first leg of the bedroom's corridor,
# behind the doorway, is in sight of the plaza: here too.
func contains(p: Vector3) -> bool:
	if absf(p.y - middle.y) >= 3.0: return false
	# (not the Tempest Zone's stairs over this room's floor plan - 2026-12-18: their lower half counted as here, so
	# Psychedelia woke on the way up and ran on 8 s after - the owner's "drop to around 60 fps for about 10-20 seconds")
	if main.room4 != null and main.room4.contains(p): return false
	if p.x <= east - SIZE and p.x > east - SIZE - 7.4 and absf(p.z - mid_z) < 1.0: return true
	return p.x < c.x + r_out and p.z < c.y + 0.5 and p.z > mid_z - SIZE / 2.0 - 1.0 and p.x > east - SIZE - 1.0


# In that first leg of the bedroom's corridor (main.gd: the plaza is not hidden from there - owner 2026-12-18: walking
# into the wall "will move you to dead space": the plaza went, a step through its doorway).
func in_sight(p: Vector3) -> bool:
	return absf(p.y - middle.y) < 3.0 and p.x <= east - SIZE + 1.0 and p.x > east - SIZE - 7.4 and absf(p.z - mid_z) < 1.0


func busy() -> bool:
	return cur > 0


# Near the Panopticon's box, on this room's floor (owner 2026-12-17: its prompt showed up in the Tempest Zone above -
# the floor's distance alone was checked).
func _at_box(p: Vector3) -> bool:
	return Vector2(p.x - middle.x, p.z - middle.z).length() < 4.0 and absf(p.y - middle.y) < 1.0


# ----------------------------------------------------------------------------------------------- the Panopticon

# The face the visitor looks at (1-6), by the view's turn and tilt.
func _looked(yaw: float, pitch: float) -> int:
	if pitch > 0.75: return 5
	if pitch < -0.75: return 6
	var a := fposmod(yaw, TAU)   # (0 looks north, then west, south, east)
	return 1 if a < PI / 4.0 or a >= TAU - PI / 4.0 else 4 if a < PI * 0.75 else 3 if a < PI * 1.25 else 2


# A (or E), walking: starts the Panopticon at the artwork, or picks the face looked at. True: taken.
func use(p: Vector3, yaw: float, pitch: float) -> bool:
	if pano == Pano.DOWN:
		if not _at_box(p) or not contains(p): return false
		open()
		return true
	if pano != Pano.UP or tour > 0: return pano != Pano.DOWN
	_play(_looked(yaw, pitch))
	return true


func open() -> void:
	if pano != Pano.DOWN: return
	pano = Pano.RISING
	t = 0.0
	thuds = 0
	tour = 1
	tour_wait = 0
	for i in 6:
		face_seen[i] = false
		face_mat[i].set_shader_parameter("picture", pulse_tex[i])
		face_mat[i].set_shader_parameter("gain", 1.0)
	pulse_img.fill(Color(0.01, 0.01, 0.02))   # (the floor: dark until Psychedelia's picture)
	pulse_tex[5].update(pulse_img)
	bx.want_sub = 0
	bx.hold = false
	bx.wake()   # (it starts while the box comes up; its sub-games are visited once the box is closed)
	# (the visitor stays where they stand - inside the square: _at_box - and may step over the artwork's place)


func _play(n: int) -> void:
	cur = n
	bx.want_sub = n
	bx.hold = false
	face_mat[n - 1].set_shader_parameter("picture", bx.picture)
	main._begin_move(1.2)


# The pad put down (L3): the game paused, the face keeps its last picture.
func put_down() -> void:
	if cur == 0: return
	_keep(cur)
	cur = 0
	bx.hold = true
	leave_until = 0.0
	main._begin_move(1.0)


func _keep(n: int) -> void:
	if bx.pic_w <= 0: return
	if face_keep.size() < 6: face_keep.resize(6)
	var vp := face_keep[n - 1]
	if vp == null:
		vp = SubViewport.new()
		vp.disable_3d = true
		vp.transparent_bg = false
		var copy := TextureRect.new()
		copy.texture = bx.picture
		copy.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		copy.stretch_mode = TextureRect.STRETCH_SCALE
		vp.add_child(copy)
		add_child(vp)
		face_keep[n - 1] = vp
	vp.size = Vector2i(bx.pic_w, bx.pic_h)
	(vp.get_child(0) as TextureRect).size = Vector2(vp.size)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	face_mat[n - 1].set_shader_parameter("picture", vp.get_texture())
	face_seen[n - 1] = true


func _leave() -> void:
	pano = Pano.DROPPING
	t = 0.0
	bx.sleep()


func can_leave() -> bool:
	return pano == Pano.UP and cur <= 0


# In the box - a face played or not - Back is held a shorter while (owner 2026-12-26; main.gd _leave_hold).
func quick_leave() -> bool:
	return pano == Pano.UP


# L3, not playing: once asks, twice leaves.
func left_click() -> void:
	if pano != Pano.UP or cur > 0: return
	var now := Time.get_ticks_msec() / 1000.0
	if now < leave_until or main.Ui.leave_by != main.Ui.L3: _leave()
	else: leave_until = now + 3.0


# Where the view belongs while a face is played: [position, yaw, pitch].
func pose() -> Array:
	var far := BOX_H / (2.0 * tan(deg_to_rad(72.0) / 2.0)) / 0.96
	match cur:
		1: return [middle + Vector3(0, BOX_H / 2.0, -BOX / 2.0 + far), 0.0, 0.0]
		2: return [middle + Vector3(BOX / 2.0 - far, BOX_H / 2.0, 0), -PI / 2.0, 0.0]
		3: return [middle + Vector3(0, BOX_H / 2.0, BOX / 2.0 - far), PI, 0.0]
		4: return [middle + Vector3(-BOX / 2.0 + far, BOX_H / 2.0, 0), PI / 2.0, 0.0]
		5: return [middle + Vector3(0, BOX_H - far, 0), 0.0, PI / 2.0 - 0.001]
	return [middle + Vector3(0, far * 1.25, 0), 0.0, -PI / 2.0 + 0.001]


func _sub() -> int:   # the sub-game the game says is up (1-6; 0: the title or none)
	var s := bx.state
	if s.size() >= 5 and s.decode_u32(0) == 0x31535842 and s[4] < 6: return s[4] + 1
	return 0


# A light program playing by itself (Psychedelia's wall, Colourspace's curve): the stick moved for it, fire held.
func _self_play(e: Exhibit, hz: float, a: float, b: float) -> void:
	var k := Time.get_ticks_msec() / 1000.0
	var axes := [int(sin(k * a) * 30000.0), int(sin(k * b + 1.0) * 30000.0), 0, 0, 0, 0]
	e.poll()
	e.volume = 0
	e.send_tick(1 << JOY_BUTTON_A, axes, true, hz)
	e.take(false)


# Once a frame. pad: [buttons, axes] for the face being played.
func update(delta: float, p: Vector3, yaw: float, pitch: float, pad: Array, hz: float) -> void:
	frames += 1
	t += delta
	here = contains(p)
	var now := Time.get_ticks_msec() / 1000.0
	if cippy_mat != null:
		var col := Color.from_hsv(fposmod(now * 0.12, 1.0), 0.85, 1.0)
		cippy_mat.set_shader_parameter("colour", col)
		cippy_lamp.light_color = col
	if auto == "leave" and pano == Pano.UP and up_for > 3.0: _leave()   # (tests: the box left)
	if auto == "pano" or auto == "leave" or auto.begins_with("face"):   # (tests)
		if frames == 60: open()
		if auto.begins_with("face") and pano == Pano.UP and tour == 0 and cur == 0 and up_for < 30.0: _play(int(auto.substr(4)))
	# the bend's Colourspace: its film runs while the visitor is in the corridor's far half, the bend, or the plaza's east
	if cs_film != null:
		var near_bend := absf(p.y) < 3.0 and Vector2(p.x - c.x, p.z - c.y).length() < r_out + 14.0 and pano == Pano.DOWN
		if cs_film.paused == near_bend: cs_film.paused = not near_bend
		var tex := cs_film.get_video_texture()
		if tex != null: cs_mat.set_shader_parameter("picture", tex)
	_cs_light(delta)
	# the far wall's Psychedelia: on while the visitor is here and the box is down (it fades with the plaza's light as
	# the box comes up, then stops)
	var want := here and (pano == Pano.DOWN or (pano == Pano.RISING and t < 1.6))
	psy_away = 0.0 if want else psy_away + delta
	if want and psy.asleep: psy.wake()
	elif not psy.asleep and (psy_away > 8.0 or (pano != Pano.DOWN and not want)): psy.sleep()
	if not psy.asleep: _self_play(psy, hz, 0.83, 1.31)
	_psy_light(delta)
	# the carved heads' eyes: a slow, uneven swell
	if eye_mat != null:
		for i in eye_lamps.size():
			var e := 0.35 + 0.65 * pow(0.5 + 0.5 * sin(now * 0.7 + i * 1.9), 2.0)
			eye_lamps[i].light_energy = 2.2 * e * dim_k
		eye_mat.emission_energy_multiplier = (1.2 + 3.0 * pow(0.5 + 0.5 * sin(now * 0.7), 2.0)) * maxf(dim_k, 0.0)
	# the shaft: brighter round a visitor standing in it
	var in_shaft := here and pano == Pano.DOWN and Vector2(p.x - middle.x, p.z - middle.z).length() < 4.0
	in_glow = move_toward(in_glow, 1.0 if in_shaft else 0.0, delta * 1.5)
	if shaft_mat != null and pano == Pano.DOWN: shaft_mat.set_shader_parameter("power", 0.085 * (1.0 + 0.9 * in_glow))
	# the artwork breathes
	if art_mat != null and portrait.visible:
		var v := 1.12 + 0.1 * sin(now * 1.1)
		art_mat.albedo_color = Color(v, v, v)
	# the box
	prompt = ""
	about = ""
	match pano:
		Pano.DOWN:
			up_for = 0.0
			if here and _at_box(p): prompt = "The Batalyx Panopticon\n{A} Step inside"
			about = "batalyx" if prompt != "" else ""
			if main.tries.has("boxprompt") and Engine.get_process_frames() % 120 == 0: print("boxprompt: at %s (the box %s, %.1f m) here %s -> '%s'" % [str(p), str(middle), Vector2(p.x - middle.x, p.z - middle.z).length(), str(here), prompt])   # (tests: the box's prompt, where one stands)
		Pano.RISING:
			_rise(minf(t, RISE))
			if t >= RISE:
				pano = Pano.UP
				if rumble != null: rumble.stop()
		Pano.DROPPING:
			_fall(1.0 - clampf(t / DROP, 0.0, 1.0))
			if t >= DROP: pano = Pano.DOWN
		Pano.UP:
			up_for += delta
			if cur > 0:
				prompt = NAMES[cur - 1] + "\n{LEAVE} Close"
			elif tour > 0:
				prompt = "Batalyx is starting..."
			elif now < leave_until:
				prompt = "The Batalyx Panopticon\n{LEAVE} Leave"
			else:
				prompt = "The Batalyx Panopticon\n{A} " + NAMES[_looked(yaw, pitch) - 1] + ("\n{L3}{L3} Leave" if main.Ui.leave_by == main.Ui.L3 else "\n{LEAVE} Leave")
	if pano != Pano.DOWN:   # the walls and the ceiling with no picture yet THROB: the whole face one colour, swelling
		# and fading together like a slow heartbeat (owner 2026-12-15: a throb, not a ripple; the floor stays dark)
		var beat := pow(0.5 + 0.5 * sin(now * 2.6), 2.0)
		for i in 5:
			if face_seen[i]: continue
			pulse_img.fill(Color.from_hsv(fposmod(now * 0.05 + i / 5.0, 1.0), 0.85, 0.16 + 0.5 * beat))
			pulse_tex[i].update(pulse_img)
	elif here:   # (the box down: nobody stands in the artwork - pushed out the way they came in)
		var off := Vector2(p.x - middle.x, p.z - middle.z)
		if absf(off.x) < 0.95 and absf(off.y) < ART_W / 2.0 + 0.6:   # (out of the board's face, the side they are on)
			var out := 1.0 if off.x >= 0.0 else -1.0
			main.player_pos = Vector3(p.x + out * minf(1.0 - absf(off.x), delta * 3.5), p.y, p.z)
	if not bx.asleep:
		# each sub-game visited once, its first picture kept for its face - the faces light one by one - then the game
		# held. From the moment the walls start (owner 2026-12-18: "start loading the game on them right away ... The
		# glow is just there for the moment before the load")
		if tour > 0 and bx.connected:
			bx.want_sub = tour
			if _sub() == tour:
				tour_wait += 1
				if tour_wait > 24:
					_keep(tour)
					tour_wait = 0
					tour += 1
					if tour > 6:
						tour = 0
						bx.want_sub = 0
						bx.hold = true
		var buttons: int = pad[0] & ~(1 << JOY_BUTTON_LEFT_SHOULDER | 1 << JOY_BUTTON_RIGHT_SHOULDER) if cur > 0 else 0
		bx.poll()
		bx.volume = 255 if cur > 0 else 0
		bx.send_tick(buttons, pad[1] if cur > 0 else [0, 0, 0, 0, 0, 0], cur > 0, hz)
		bx.same_frame = true
		bx.take(cur > 0)


# A part of a picture's average colour, as light: a few samples round (u, v), the part du x dv of the picture.
func _average(img: Image, u: float, v: float, du: float, dv: float) -> Color:
	const S := 6
	var sum := Color(0, 0, 0)
	for sy in S:
		for sx in S:
			var px := clampi(int((u + ((sx + 0.5) / S - 0.5) * du) * img.get_width()), 0, img.get_width() - 1)
			var py := clampi(int((v + ((sy + 0.5) / S - 0.5) * dv) * img.get_height()), 0, img.get_height() - 1)
			var c2 := img.get_pixel(px, py)
			sum += Color(pow(c2.r, 2.2), pow(c2.g, 2.2), pow(c2.b, 2.2))
	return sum / float(S * S)


# The same from a picture's RGBA bytes (Psychedelia's own C64 picture: the museum draws its look).
func _average_px(px: PackedByteArray, w: int, h: int, u: float, v: float, du: float, dv: float) -> Color:
	const S := 6
	var sum := Color(0, 0, 0)
	for sy in S:
		for sx in S:
			var x := clampi(int((u + ((sx + 0.5) / S - 0.5) * du) * w), 0, w - 1)
			var y := clampi(int((v + ((sy + 0.5) / S - 0.5) * dv) * h), 0, h - 1)
			var i := (y * w + x) * 4
			sum += Color(pow(px[i] / 255.0, 2.2), pow(px[i + 1] / 255.0, 2.2), pow(px[i + 2] / 255.0, 2.2))
	return sum / float(S * S)


func _set_lamp(lamp: OmniLight3D, col: Color, power: float) -> void:
	var peak := maxf(col.r, maxf(col.g, col.b))
	if peak < 0.001:
		lamp.light_energy = 0.0
		return
	lamp.light_color = col / peak
	lamp.light_energy = sqrt(peak) * power


# The wall's lamps from its picture: each part's average colour, eased; down with the plaza's light.
func _psy_light(delta: float) -> void:
	var raw: bool = psy.raw_look
	var on := not psy.asleep and (psy.px_w > 0 and psy.pixels.size() >= psy.px_w * psy.px_h * 4 if raw else psy.pic_w > 0 and psy.picture_image != null)
	var read := not on or frames % 4 == 0
	for i in psy_lamps.size():
		if read:
			var col := Color(0, 0, 0)
			if on and raw: col = _average_px(psy.pixels, psy.px_w, psy.px_h, psy_cells[i].x, psy_cells[i].y, 1.0 / PSY_GRID.x, 1.0 / PSY_GRID.y)
			elif on: col = _average(psy.picture_image, psy_cells[i].x, psy_cells[i].y, 1.0 / PSY_GRID.x, 1.0 / PSY_GRID.y)
			psy_now[i] = psy_now[i].lerp(col, minf(1.0, delta * 6.0))
		_set_lamp(psy_lamps[i], psy_now[i], PSY_POWER / float(PSY_GRID.x * PSY_GRID.y) * dim_k)
	for k in psy_beams.size():   # (the picture's left is the wall's south end: the first beam's)
		var sum := Color(0, 0, 0)
		for i in psy_lamps.size():
			if (i % PSY_GRID.x < PSY_GRID.x / 2) == (k == 0): sum += psy_now[i]
		var col := sum / float(psy_lamps.size() / 2)
		var peak := maxf(col.r, maxf(col.g, col.b))
		psy_beams[k].light_color = col / peak if peak > 0.001 else Color(1, 1, 1)
		psy_beams[k].light_energy = sqrt(peak) * PSY_BEAM * dim_k


# Colourspace's light on the bend: its film's colour, frame by frame (colourspace_wall.txt: 50 frames a second).
func _cs_light(delta: float) -> void:
	var col := Color(0, 0, 0)
	if cs_film != null and not cs_film.paused and cs_colours.size() > 0:
		col = cs_colours[int(cs_film.stream_position * 50.0) % cs_colours.size()]
	for i in cs_lamps.size():
		cs_now[i] = cs_now[i].lerp(col, minf(1.0, delta * 5.0))
		_set_lamp(cs_lamps[i], cs_now[i], 11.0)


func close() -> void:
	psy.close()
	bx.close()


func state_text() -> String:
	return "room 2: %s   the box %s   face %d   sub-game %d   Psychedelia %s   Colourspace %s" % ["here" if here else "away", Pano.keys()[pano], cur, _sub(), "off" if psy.asleep else "on", "off" if cs_film == null or cs_film.paused else "on"]
