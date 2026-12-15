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

const LAYER := 4                    # render layer 3, as a mask
const H := 2.4                      # the ceilings
const DISKS := [                    # title, the cover (art/panels/<this>.png), llamatron.exe's --program=
	["ANDES ATTACK", "andes_attack_st", "ANDES.BOY"],
	["DEFENDER II", "defender_2", "DEFENDR2.PRG"],
	["PHOTON STORM", "photon_storm", "PHOTON.YAK"],
	["LLAMATRON", "llamatron", "TRON1MEG.PRG"],
	["REVENGE OF THE MUTANT CAMELS", "rmc_st", "REVSTE1M.TOS"],
	["HARDCORE", "hardcore", "HARDCORE.PRG"],
	["LLAMAZAP", "llamazap", "LLAMAZAP.PRG"],
]
const POSTERS := ["gridrunner", "amc", "sheep_in_space", "iridis_alpha", "llamatron", "batalyx"]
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
var screen_size := Vector2(0.30, 0.203)
var st: Exhibit
var st_mat: ShaderMaterial
var door: Node3D                    # the bedroom door (opens as the visitor comes)
var door_open := 0.0
var wardrobe_doors: Array[Node3D] = []
var wardrobe_open := false
var wardrobe_k := 0.0
var wardrobe_at := Vector3.ZERO
var disks: Array[Node3D] = []
var fan_light: OmniLight3D
var at := At.WALK
var t := 0.0
var sel := 0                        # the disk the box shows
var hand := -1                      # the disk in the visitor's hand (or in the drive)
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
	x0 = w_x - 9.2
	x1 = w_x - 4.8
	z0 = mz + 5.8
	z1 = mz + 10.6
	door_x = w_x - 6.2
	desk = Vector3(x0 + 0.95, 0.74, z1 - 0.42)
	seat = Vector3(desk.x, 0, z1 - 1.2)
	st = Exhibit.new("atari_st", port, ud.path_join("room3_st"), "")
	st.program = "llamatron.exe"
	st.asleep = true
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


func _texture(path: String) -> ImageTexture:
	if not FileAccess.file_exists(path): return null
	var img := Image.load_from_file(path)
	if img == null: return null
	if img.get_width() > 512: img.resize(512, int(512.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(img)


# A picture on a flat board: `width` wide, its own shape; lit by the room (a poster) or by itself (`glow`).
func _picture(tex: Texture2D, width: float, pos: Vector3, turn_y: float, glow := 0.0, parent: Node3D = null) -> Vector2:
	var size := Vector2(width, width * 1.4)
	var m := StandardMaterial3D.new()
	m.roughness = 0.8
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
	var wall := _mat(Color(0.32, 0.3, 0.36))
	var floor_mat := _mat(Color(0.12, 0.1, 0.1))
	var ceil_mat := _mat(Color(0.2, 0.2, 0.22))
	var w := w_x - 0.4               # the Psychedelia wall's far face
	# the corridor: 5 m west, the corner, 5 m south
	_slab(Vector3(w - 6.6, -0.2, mz - 0.8), Vector3(w + 0.4, 0, mz + 0.8), floor_mat)
	_slab(Vector3(w - 6.6, H, mz - 0.8), Vector3(w, H + 0.2, mz + 0.8), ceil_mat)
	_slab(Vector3(w - 6.6, -0.2, mz + 0.8), Vector3(w - 5.0, 0, z0), floor_mat)
	_slab(Vector3(w - 6.6, H, mz + 0.8), Vector3(w - 5.0, H + 0.2, z0), ceil_mat)
	_slab(Vector3(w - 6.8, 0, mz - 1.0), Vector3(w, H, mz - 0.8), wall)             # north
	_slab(Vector3(w - 5.0, 0, mz + 0.8), Vector3(w, H, mz + 1.0), wall)             # south, to the corner
	_slab(Vector3(w - 6.8, 0, mz - 0.8), Vector3(w - 6.6, H, z0), wall)             # west
	_slab(Vector3(w - 5.0, 0, mz + 1.0), Vector3(w - 4.8, H, z0), wall)             # east, after the corner
	_lamp(Vector3(w - 2.6, 2.1, mz), Color(0.5, 0.5, 0.9), 0.35, 5.0)
	_lamp(Vector3(w - 5.8, 2.1, mz + 2.6), Color(0.5, 0.45, 0.8), 0.25, 4.5)
	# the bedroom: carpet, wallpaper, the door in its north wall, the way on in its east wall (ajar)
	var paper := _mat(Color(0.36, 0.38, 0.5))
	_slab(Vector3(x0, -0.2, z0), Vector3(x1, 0, z1), _mat(Color(0.2, 0.13, 0.1)))
	_slab(Vector3(x0, H, z0), Vector3(x1, H + 0.2, z1), ceil_mat)
	_slab(Vector3(x0 - 0.2, 0, z0), Vector3(x0, H, z1), paper)                      # west
	_slab(Vector3(x0 - 0.2, 0, z1), Vector3(x1 + 0.2, H, z1 + 0.2), paper)          # south
	_slab(Vector3(x0 - 0.2, 0, z0 - 0.2), Vector3(door_x - 0.45, H, z0), paper)     # north, either side of the door
	_slab(Vector3(door_x + 0.45, 0, z0 - 0.2), Vector3(x1 + 0.2, H, z0), paper)
	_slab(Vector3(door_x - 0.45, 2.0, z0 - 0.2), Vector3(door_x + 0.45, H, z0), paper)
	var ez := z0 + 0.85              # the way on: a door in the east wall, ajar
	_slab(Vector3(x1, 0, z0), Vector3(x1 + 0.2, H, ez - 0.45), paper)
	_slab(Vector3(x1, 0, ez + 0.45), Vector3(x1 + 0.2, H, z1), paper)
	_slab(Vector3(x1, 2.0, ez - 0.45), Vector3(x1 + 0.2, H, ez + 0.45), paper)
	var wood := _mat(Color(0.75, 0.72, 0.66), 0.6)
	# the bedroom door: hinged at its west side, swinging into the room (update turns it)
	door = Node3D.new()
	door.position = Vector3(door_x - 0.45, 0, z0 - 0.1)
	add_child(door)
	_slab(Vector3(0, 0, -0.02), Vector3(0.9, 2.0, 0.02), wood, door)
	_slab(Vector3(0.78, 0.98, -0.06), Vector3(0.84, 1.02, 0.06), _mat(Color(0.7, 0.6, 0.2), 0.3), door)
	# the way on: its door a hand's width open, the landing light behind it
	var out := Node3D.new()
	out.position = Vector3(x1 + 0.1, 0, ez - 0.45)
	out.rotation.y = -PI / 2.0 + 0.32
	add_child(out)
	_slab(Vector3(0, 0, -0.02), Vector3(0.9, 2.0, 0.02), wood, out)
	var bright := StandardMaterial3D.new()
	bright.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bright.albedo_color = Color(1.0, 0.82, 0.55) * 1.6
	_slab(Vector3(x1 + 0.7, 0, ez - 0.7), Vector3(x1 + 0.75, 2.2, ez + 0.7), bright)
	_lamp(Vector3(x1 - 0.25, 1.3, ez + 0.3), Color(1.0, 0.8, 0.55), 0.5, 3.6)


func _build_desk() -> void:
	var wood := _mat(Color(0.42, 0.3, 0.2), 0.6)
	_slab(Vector3(desk.x - 0.8, desk.y - 0.04, z1 - 0.78), Vector3(desk.x + 0.8, desk.y, z1 - 0.04), wood)
	for sx in [-0.76, 0.72]:
		_slab(Vector3(desk.x + sx, 0, z1 - 0.76), Vector3(desk.x + sx + 0.04, desk.y - 0.04, z1 - 0.06), wood)
	# the chair (the visitor sits facing the desk: south)
	var cloth := _mat(Color(0.25, 0.3, 0.42))
	_slab(Vector3(seat.x - 0.22, 0.42, seat.z - 0.22), Vector3(seat.x + 0.22, 0.47, seat.z + 0.22), cloth)
	_slab(Vector3(seat.x - 0.22, 0.47, seat.z - 0.24), Vector3(seat.x + 0.22, 0.92, seat.z - 0.2), cloth)
	for sx in [-0.2, 0.17]:
		for sz in [-0.2, 0.17]:
			_slab(Vector3(seat.x + sx, 0, seat.z + sz), Vector3(seat.x + sx + 0.03, 0.42, seat.z + sz + 0.03), _mat(Color(0.1, 0.1, 0.1), 0.4))
	# the Atari ST: the grey wedge, its keys, the drive's slot on its right side (the west, as the visitor sits)
	var grey := _mat(Color(0.62, 0.62, 0.6), 0.7)
	var st_z := z1 - 0.56
	var body := _slab(Vector3(desk.x - 0.235, desk.y, st_z - 0.12), Vector3(desk.x + 0.235, desk.y + 0.06, st_z + 0.12), grey)
	body.rotation.x = -0.07
	var keys := _slab(Vector3(desk.x - 0.2, desk.y + 0.058, st_z - 0.1), Vector3(desk.x + 0.2, desk.y + 0.068, st_z + 0.02), _mat(Color(0.82, 0.82, 0.8), 0.6))
	keys.rotation.x = -0.07
	slot_at = Vector3(desk.x - 0.236, desk.y + 0.035, st_z + 0.03)
	_slab(slot_at + Vector3(-0.002, -0.004, -0.05), slot_at + Vector3(0.002, 0.004, 0.05), _mat(Color(0.02, 0.02, 0.02)))
	# the monitor, its screen the game's picture
	var mon_z := z1 - 0.22
	_slab(Vector3(desk.x - 0.19, desk.y + 0.03, mon_z - 0.02), Vector3(desk.x + 0.19, desk.y + 0.33, mon_z + 0.17), grey)
	_slab(Vector3(desk.x - 0.1, desk.y, mon_z), Vector3(desk.x + 0.1, desk.y + 0.03, mon_z + 0.14), grey)
	screen_at = Vector3(desk.x, desk.y + 0.185, mon_z - 0.022)
	_slab(screen_at + Vector3(-0.165, -0.115, 0.0), screen_at + Vector3(0.165, 0.115, 0.004), _mat(Color(0.02, 0.02, 0.025), 0.3))
	st_mat = ShaderMaterial.new()
	st_mat.shader = load("res://screen.gdshader") as Shader
	st_mat.set_shader_parameter("picture", st.picture)
	st_mat.set_shader_parameter("gain", 1.3)
	var quad := QuadMesh.new()
	quad.size = screen_size
	var glass := MeshInstance3D.new()
	glass.mesh = quad
	glass.material_override = st_mat
	glass.position = screen_at + Vector3(0, 0, -0.002)
	glass.rotation.y = PI            # (facing north, to the chair)
	glass.layers = LAYER
	add_child(glass)
	# the lamp: on the visitor's left (the east end of the desk), the room's light
	var lx := desk.x + 0.6
	_slab(Vector3(lx - 0.06, desk.y, z1 - 0.3), Vector3(lx + 0.06, desk.y + 0.02, z1 - 0.18), _mat(Color(0.1, 0.1, 0.1), 0.4))
	_slab(Vector3(lx - 0.008, desk.y, z1 - 0.248), Vector3(lx + 0.008, desk.y + 0.3, z1 - 0.232), _mat(Color(0.1, 0.1, 0.1), 0.4))
	var shade := StandardMaterial3D.new()
	shade.albedo_color = Color(0.9, 0.3, 0.2)
	shade.emission_enabled = true
	shade.emission = Color(1.0, 0.55, 0.3)
	shade.emission_energy_multiplier = 1.2
	_slab(Vector3(lx - 0.09, desk.y + 0.28, z1 - 0.34), Vector3(lx + 0.09, desk.y + 0.38, z1 - 0.16), shade)
	_lamp(Vector3(lx - 0.05, desk.y + 0.3, z1 - 0.42), Color(1.0, 0.75, 0.5), 1.1, 3.4)
	# the disk box: on the visitor's right (the west end), smoky plastic, its lid back
	caddy_at = Vector3(desk.x - 0.58, desk.y, z1 - 0.4)
	var smoke := StandardMaterial3D.new()
	smoke.albedo_color = Color(0.35, 0.28, 0.2, 0.45)
	smoke.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke.roughness = 0.2
	_slab(caddy_at + Vector3(-0.06, 0, -0.14), caddy_at + Vector3(0.06, 0.07, 0.14), smoke)
	_slab(caddy_at + Vector3(-0.062, 0, -0.142), caddy_at + Vector3(0.062, 0.006, 0.142), _mat(Color(0.15, 0.12, 0.1), 0.4))
	fan_light = _lamp(Vector3.ZERO, Color(1.0, 0.9, 0.8), 0.0, 1.2)


func _build_room_things() -> void:
	# the bed, along the east wall: its spread a field of pixel llamas
	var bx := x1 - 0.5
	_slab(Vector3(bx - 0.47, 0, z1 - 2.1), Vector3(bx + 0.47, 0.3, z1 - 0.12), _mat(Color(0.3, 0.22, 0.15)))
	_slab(Vector3(bx - 0.45, 0.3, z1 - 0.6), Vector3(bx + 0.45, 0.42, z1 - 0.16), _mat(Color(0.85, 0.85, 0.8)))   # the pillow
	var spread := Image.create(64, 60, false, Image.FORMAT_RGBA8)
	spread.fill(Color(0.1, 0.16, 0.5))
	for ty in 3:
		for tx in 4:
			var ink: Color = [Color(1.0, 0.85, 0.2), Color(0.95, 0.3, 0.5), Color(0.3, 0.9, 0.6)][(tx + ty) % 3]
			for y in 14:
				for x in 16:
					if LLAMA[y][x] == "#": spread.set_pixel(tx * 16 + (x if (tx + ty) % 2 == 0 else 15 - x), ty * 20 + 3 + y, ink)
	var sm := StandardMaterial3D.new()
	sm.albedo_texture = ImageTexture.create_from_image(spread)
	sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sm.roughness = 1.0
	_slab(Vector3(bx - 0.5, 0.3, z1 - 2.12), Vector3(bx + 0.5, 0.36, z1 - 0.62), sm)
	# the wardrobe, in the north-west corner: A opens it - Peruvian jumpers, wall to wall
	wardrobe_at = Vector3(x0 + 0.3, 0, z0 + 0.85)
	var wood := _mat(Color(0.33, 0.22, 0.14), 0.6)
	_slab(Vector3(x0, 0, z0 + 0.2), Vector3(x0 + 0.04, 2.0, z0 + 1.5), wood)
	_slab(Vector3(x0, 0, z0 + 0.2), Vector3(x0 + 0.6, 2.0, z0 + 0.24), wood)
	_slab(Vector3(x0, 0, z0 + 1.46), Vector3(x0 + 0.6, 2.0, z0 + 1.5), wood)
	_slab(Vector3(x0, 1.96, z0 + 0.2), Vector3(x0 + 0.6, 2.0, z0 + 1.5), wood)
	_slab(Vector3(x0 + 0.28, 1.8, z0 + 0.24), Vector3(x0 + 0.3, 1.82, z0 + 1.46), _mat(Color(0.6, 0.6, 0.6), 0.3))   # the rail
	for k in 2:   # its two doors, hinged at the sides
		var d := Node3D.new()
		d.position = Vector3(x0 + 0.6, 0, z0 + 0.24 if k == 0 else z0 + 1.46)
		add_child(d)
		_slab(Vector3(-0.02, 0.05, 0), Vector3(0.02, 1.95, 0.61 if k == 0 else -0.61), wood, d)
		wardrobe_doors.append(d)
	for j in 9:   # the jumpers, on the rail
		var tex := ImageTexture.create_from_image(_jumper(j))
		var jm := StandardMaterial3D.new()
		jm.albedo_texture = tex
		jm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		jm.emission_enabled = true
		jm.emission_texture = tex
		jm.emission_energy_multiplier = 0.25
		jm.roughness = 1.0
		_slab(Vector3(x0 + 0.06, 1.05, z0 + 0.3 + j * 0.127), Vector3(x0 + 0.54, 1.78, z0 + 0.3 + j * 0.127 + 0.1), jm)
	# the bin by the desk, Zzap! 64s sticking out
	var bin := Vector3(desk.x + 1.15, 0, z1 - 0.32)
	var can := CylinderMesh.new()
	can.top_radius = 0.15
	can.bottom_radius = 0.12
	can.height = 0.32
	var cm := MeshInstance3D.new()
	cm.mesh = can
	cm.material_override = _mat(Color(0.25, 0.3, 0.25), 0.5)
	cm.position = bin + Vector3(0, 0.16, 0)
	cm.layers = LAYER
	add_child(cm)
	for k in 3:
		var mag := Node3D.new()
		mag.position = bin + Vector3(-0.05 + k * 0.05, 0.3, 0.02 - k * 0.03)
		mag.rotation = Vector3(0.25 - k * 0.2, PI + 0.4 * (k - 1), 0.3 * (k - 1))
		add_child(mag)
		_slab(Vector3(-0.105, -0.15, -0.004), Vector3(0.105, 0.15, 0.004), _mat([Color(0.85, 0.15, 0.1), Color(0.95, 0.8, 0.1), Color(0.15, 0.3, 0.8)][k], 0.5), mag)
		var cover := Label3D.new()
		cover.text = "ZZAP! 64"
		cover.font_size = 48
		cover.pixel_size = 0.0009
		cover.modulate = [Color(1, 0.9, 0.2), Color(0.8, 0.1, 0.1), Color(1, 1, 1)][k]
		cover.outline_size = 8
		cover.position = Vector3(0, 0.11, 0.006)
		cover.layers = LAYER
		mag.add_child(cover)
	# Llamasoft art as posters
	var places := [[Vector3(x0 + 0.01, 1.45, z0 + 2.3), PI / 2.0], [Vector3(x0 + 0.01, 1.45, z0 + 3.2), PI / 2.0],
		[Vector3(x1 - 0.01, 1.5, z1 - 1.5), -PI / 2.0], [Vector3(x1 - 0.01, 1.5, z1 - 0.7), -PI / 2.0],
		[Vector3(x0 + 0.9, 1.45, z0 + 0.01), 0.0], [Vector3(desk.x + 1.3, 1.5, z1 - 0.01), PI]]
	for k in places.size():
		_picture(_texture(root.path_join("art/panels/" + POSTERS[k] + ".png")), 0.62, places[k][0], places[k][1])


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
		_slab(Vector3(-0.037, -0.045, 0.0017), Vector3(0.037, 0.012, 0.0019), _mat(Color(0.92, 0.9, 0.84), 0.8), d)   # the label
		var tex := _texture(root.path_join("art/panels/" + DISKS[i][1] + ".png"))
		if tex != null:
			var room := Vector2(0.07, 0.053)
			var width := minf(room.x, room.y * tex.get_width() / float(tex.get_height()))
			_picture(tex, width, Vector3(0, -0.0165, 0.0021), 0.0, 0.18, d)
		d.transform = _home(i)
		disks.append(d)


# A disk's place in the box: on its edge, one behind another.
func _home(i: int) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(-0.12, 0, 0)), caddy_at + Vector3(0, 0.055, -0.1 + i * 0.03))


# ---------------------------------------------------------------------------------------------- walking, sitting

func allowed(p: Vector3) -> bool:
	if at != At.WALK: return Vector2(p.x - seat.x, p.z - seat.z).length() < 0.02
	var w := w_x - 0.4
	if p.x <= w + 0.2 and p.x >= w - 6.3 and absf(p.z - mz) < 0.5: return true                      # the corridor, west
	if p.x <= w - 5.3 and p.x >= w - 6.3 and p.z >= mz - 0.5 and p.z <= z0 - 0.4: return true          # ... south
	if absf(p.x - door_x) < 0.28 and p.z > z0 - 0.5 and p.z < z0 + 0.4: return door_open > 0.6         # the bedroom door
	if p.x > x0 + 0.3 and p.x < x1 - 0.3 and p.z >= z0 + 0.3 and p.z < z1 - 0.3:                       # the bedroom
		if p.x < desk.x + 1.05 and p.z > z1 - 1.0: return false                                       # (the desk)
		if Vector2(p.x - seat.x, p.z - seat.z).length() < 0.4: return false                           # (the chair)
		if p.x > x1 - 1.2 and p.z > z1 - 2.35: return false                                           # (the bed)
		if p.x < x0 + 0.85 and p.z < z0 + 1.7: return false                                           # (the wardrobe)
		return true
	return false


func contains(p: Vector3) -> bool:
	return p.x < w_x - 0.2 and p.x > x0 - 1.0 and p.z > mz - 1.2 and p.z < z1 + 1.0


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
		if Vector2(p.x - wardrobe_at.x, p.z - wardrobe_at.z).length() < 1.9:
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
			main._begin_move(0.5)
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
			var far := screen_size.y / (2.0 * tan(deg_to_rad(72.0) / 2.0)) / 0.86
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
			elif Vector2(p.x - wardrobe_at.x, p.z - wardrobe_at.z).length() < 1.9: prompt = "A (or E): %s the wardrobe" % ("close" if wardrobe_open else "open")
			elif p.x > x1 - 1.3 and p.z < z0 + 1.6: prompt = "The way on: to come"
		At.SEATED:
			var held := "      (in your hand: %s)" % DISKS[hand][0] if hand >= 0 else ""
			match _looked(yaw, pitch):
				1: prompt = ("A (or E): put the disk back" if hand >= 0 else "A (or E): the disk box") + held
				2: prompt = ("A (or E): put %s in the drive" % DISKS[hand][0]) if hand >= 0 else "Pick a disk from the box first"
				_: prompt = "Look at the disk box or the computer      Click the left stick: get up" + held
		At.BROWSE:
			if flip != 0: sel = clampi(sel + flip, 0, DISKS.size() - 1)
			prompt = "%s      Left / right: flip      A: take it      B: put the box back" % DISKS[sel][0]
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
				st.program_args = PackedStringArray(["--program=" + DISKS[hand][2], "--from-launcher", "--window-size=1280x868"])
				st_mat.set_shader_parameter("gain", 1.3)
				st.wake()
			if not st.asleep and st.taken > 4: at = At.PLAY
		At.PLAY:
			prompt = DISKS[hand][0] + "      Click the left stick (E): stop, and take the disk out"
		At.EJECT:
			if t > 0.8: at = At.SEATED
	_place_disks(delta)
	if not st.asleep:
		var playing := at == At.PLAY
		st.poll()
		st.volume = 255
		st.send_tick(buttons if playing else 0, pad[1] if playing else [0, 0, 0, 0, 0, 0], playing, hz)
		st.receive(6500 if playing else 0)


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
			if frames == 1300: put_down()


func close() -> void:
	st.close()


func state_text() -> String:
	return "room 3: %s   %s   disk %d   the ST %s" % ["here" if here else "away", At.keys()[at], hand, "off" if st.asleep else "on, %d pictures" % st.taken]
