# The Hover Bovver floor (owner 2026-12-15): the game's lawn as the hall's floor, in voxels - a 3D layer over the 2D
# game, made each frame from the C64's own state (retro8's "C64S": the screen's characters and colours, the character
# shapes, the sprites):
# - each screen cell is the character's 8 x 8 pixels stood up as little columns, as tall as what they are: long grass,
#   cut grass (short), flowers on their beds, mown flowers, hedges (HEIGHTS below, by character code);
# - the mower is its sprite's pixels (the game draws it from above) raised from the ground (SPRITE_HEIGHTS);
# - the people and the dog are little block figures of our own, in the game's colours, standing where their sprites
#   are, turned the way they move, walking as they go (owner 2026-12-15: "more like people").
# Only the lawn's own scene is shown: through the game's others (the house, the title) the lawn stays as it was.
# Nothing here knows the game's rules: mow a cell and the game changes its character, and the cell's columns change.
extends Node3D

const COLS := 40
const ROWS := 21                    # the lawn's rows (the screen's last four are the game's gauges)
const S_VIC := 8                    # the state's parts
const S_SCREEN := 0x38
const S_COLOUR := S_SCREEN + 1000
const S_CHARS := S_COLOUR + 1000
const S_SPRITES := S_CHARS + 2048

# the C64's colours ("Pepto")
const PAL: Array[Color] = [
	Color8(0x00, 0x00, 0x00), Color8(0xFF, 0xFF, 0xFF), Color8(0x68, 0x37, 0x2B), Color8(0x70, 0xA4, 0xB2),
	Color8(0x6F, 0x3D, 0x86), Color8(0x58, 0x8D, 0x43), Color8(0x35, 0x28, 0x79), Color8(0xB8, 0xC7, 0x6F),
	Color8(0x6F, 0x4F, 0x25), Color8(0x43, 0x39, 0x00), Color8(0x9A, 0x67, 0x59), Color8(0x44, 0x44, 0x44),
	Color8(0x6C, 0x6C, 0x6C), Color8(0x9A, 0xD2, 0x84), Color8(0x6C, 0x5E, 0xB5), Color8(0x95, 0x95, 0x95)]

# A sprite's heights in metres by its pixel's kind: [0, the shared colour 1 ($D025), its own colour, the shared
# colour 2 ($D026)]; a one-colour sprite uses [2]. By sprite number.
const SPRITE_HEIGHTS := {
	0: [0.0, 1.15, 1.62, 1.32],     # the rider: hands, hat, shoulders and arms
	1: [0.0, 0.62, 0.40, 0.52],     # the mower: handle, body, engine
	2: [0.0, 0.45, 0.45, 0.45],     # the dog
	3: [0.0, 1.20, 1.70, 1.36],     # Jim: hands, hair, shoulders and arms
	4: [0.0, 1.20, 1.70, 1.36],     # the gardener
}

var cell := 0.4                     # metres a screen cell (a pixel: an eighth)
var px := 0.05
var k := 1.0                        # heights: times this (the cell's size against 0.4 m)
var pal: Array[Color] = []          # the C64's colours as our CRT++ screen has them: richer than the plain table
var eye := Vector3.ZERO             # the rider's place, followed smoothly (first person: his sprite hops round the mower)
var eye_set := false
var cells: Array[MeshInstance3D] = []
var cell_key := PackedInt32Array()
var glyphs := {}                    # key -> ArrayMesh
var glyph_regs := -1                # the screen colours the glyphs were made with
var sprites: Array[MeshInstance3D] = []
var sprite_meshes := {}
var sprite_at: Array[Vector3] = []  # where each is shown (eased towards the game's place)
var sprite_seen: Array[bool] = []
var material: StandardMaterial3D
var hide_rider := false             # first person: the visitor is the rider
var show_figures := true            # (off while nobody plays: the lawn waits empty)
var n_house_cells := 0
var n_lawn_cells := 0
var scene_lawn := false             # the game is showing a lawn
var scene_over := false             # ... or that it is over
var scene_house := false            # ... or the house (the mower being borrowed)
var figures := {}                   # sprite number -> its block figure
var house_cells := PackedByteArray()   # ... each cell: 255 where the scene has drawn (40 x 25)
var house_cells_changed := false
var house_box := Rect2i()           # the house scene: the cells it is drawn in (grows as the scene draws)
var passes := 0                     # the game's main loop count (it moves while the lawn is being played)
var have_state := false


func _init(cell_size := 0.4) -> void:
	cell = cell_size
	px = cell / 8.0
	k = cell / 0.4
	for c in PAL:   # (owner 2026-12-15: "richer so they match our crt++ screen better")
		pal.append(Color.from_hsv(c.h, minf(1.0, c.s * 1.5), minf(1.0, c.v * 1.12)))


func _ready() -> void:
	material = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true   # (the C64's colours as a screen shows them, not washed out by the lamps)
	material.roughness = 0.95
	cell_key.resize(COLS * ROWS)
	cell_key.fill(-1)
	for i in COLS * ROWS:
		var mi := MeshInstance3D.new()
		mi.position = top_left() + Vector3((i % COLS) * cell, 0, (i / COLS) * cell)
		mi.material_override = material
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		cells.append(mi)
	for i in 8:
		var mi := MeshInstance3D.new()
		mi.material_override = material
		mi.visible = false
		add_child(mi)
		sprites.append(mi)
		sprite_at.append(Vector3.ZERO)
		sprite_seen.append(false)


func size() -> Vector2:
	return Vector2(COLS * cell, ROWS * cell)


func top_left() -> Vector3:
	return Vector3(-COLS * cell / 2.0, 0, -ROWS * cell / 2.0)


# Is this place (the hall's coordinates) on the lawn, give or take `margin` metres?
func holds(at: Vector3, margin := 0.0) -> bool:
	var p := at - global_position
	return absf(p.x) <= COLS * cell / 2.0 + margin and absf(p.z) <= ROWS * cell / 2.0 + margin


func _hash(a: int, b: int, c: int) -> float:
	var n := (a * 73856093) ^ (b * 19349663) ^ (c * 83492791)
	n = (n ^ (n >> 13)) * 1274126177
	return float((n ^ (n >> 16)) & 0xFFFF) / 65535.0


# How tall (metres) a pixel of this character stands. kind: 1 a lit pixel of a one-colour character; multicolour:
# 1 = the screen's colour 1, 2 = its colour 2, 3 = the cell's own colour. r: 0..1, the pixel's own chance.
func _height(code: int, kind: int, r: float) -> float:
	return _height1(code, kind, r) * k


func _height1(code: int, kind: int, r: float) -> float:
	match code:
		0x73: return 0.11 + 0.11 * r                      # long grass
		0x7B: return 0.025                                # cut grass
		0x76:                                             # a flower on its bed
			if kind == 3: return 0.30 + 0.07 * r          #   petals
			if kind == 1: return 0.38                     #   its heart
			return 0.07                                   #   soil
		0x77: return 0.035 + 0.04 * r                     # flowers the mower has been through
		0x7C, 0x7D, 0x7E, 0x7F: return 0.95 + 0.2 * r     # the hedges: up and down the lawn, and across (from lawn 3)
	return 0.03                                           # anything else (the game's text): a low relief


# A box column's faces into st: the top, and each side down to its neighbour's height.
func _column(st: SurfaceTool, x0: float, z0: float, w: float, d: float, h: float, colour: Color, hn: float, hs: float,
		hw: float, he: float) -> void:
	var x1 := x0 + w
	var z1 := z0 + d
	st.set_color(colour)
	st.set_normal(Vector3.UP)
	st.add_vertex(Vector3(x0, h, z0)); st.add_vertex(Vector3(x1, h, z0)); st.add_vertex(Vector3(x1, h, z1))
	st.add_vertex(Vector3(x0, h, z0)); st.add_vertex(Vector3(x1, h, z1)); st.add_vertex(Vector3(x0, h, z1))
	var side := colour.darkened(0.22)
	st.set_color(side)
	if hn < h:   # north (-z)
		st.set_normal(Vector3(0, 0, -1))
		st.add_vertex(Vector3(x1, h, z0)); st.add_vertex(Vector3(x0, h, z0)); st.add_vertex(Vector3(x0, hn, z0))
		st.add_vertex(Vector3(x1, h, z0)); st.add_vertex(Vector3(x0, hn, z0)); st.add_vertex(Vector3(x1, hn, z0))
	if hs < h:   # south (+z)
		st.set_normal(Vector3(0, 0, 1))
		st.add_vertex(Vector3(x0, h, z1)); st.add_vertex(Vector3(x1, h, z1)); st.add_vertex(Vector3(x1, hs, z1))
		st.add_vertex(Vector3(x0, h, z1)); st.add_vertex(Vector3(x1, hs, z1)); st.add_vertex(Vector3(x0, hs, z1))
	if hw < h:   # west (-x)
		st.set_normal(Vector3(-1, 0, 0))
		st.add_vertex(Vector3(x0, h, z0)); st.add_vertex(Vector3(x0, h, z1)); st.add_vertex(Vector3(x0, hw, z1))
		st.add_vertex(Vector3(x0, h, z0)); st.add_vertex(Vector3(x0, hw, z1)); st.add_vertex(Vector3(x0, hw, z0))
	if he < h:   # east (+x)
		st.set_normal(Vector3(1, 0, 0))
		st.add_vertex(Vector3(x1, h, z1)); st.add_vertex(Vector3(x1, h, z0)); st.add_vertex(Vector3(x1, he, z0))
		st.add_vertex(Vector3(x1, h, z1)); st.add_vertex(Vector3(x1, he, z0)); st.add_vertex(Vector3(x1, he, z1))


# A grid of heights and colours (w x h pixels, each pw metres wide and pd deep) as one mesh of columns.
func _columns_mesh(w: int, h: int, pw: float, pd: float, heights: PackedFloat32Array, colours: PackedColorArray) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	for y in h:
		for x in w:
			var i := y * w + x
			var hh := heights[i]
			if hh <= 0.0: continue
			any = true
			_column(st, x * pw, y * pd, pw, pd, hh, colours[i],
				heights[i - w] if y > 0 else 0.0, heights[i + w] if y < h - 1 else 0.0,
				heights[i - 1] if x > 0 else 0.0, heights[i + 1] if x < w - 1 else 0.0)
	if not any: return null
	return st.commit()


func _glyph_mesh(state: PackedByteArray, code: int, colour: int) -> ArrayMesh:
	var multi := (state[S_VIC + 0x16] & 0x10) != 0 and colour >= 8
	var heights := PackedFloat32Array()
	var colours := PackedColorArray()
	if multi:
		var cols := [pal[0], pal[state[S_VIC + 0x22] & 15], pal[state[S_VIC + 0x23] & 15], pal[colour & 7]]
		heights.resize(32)
		colours.resize(32)
		for y in 8:
			var b := state[S_CHARS + code * 8 + y]
			for x in 4:
				var kind := (b >> (6 - x * 2)) & 3
				heights[y * 4 + x] = _height(code, kind, _hash(code, x, y)) if kind != 0 else 0.0
				colours[y * 4 + x] = cols[kind]
		return _columns_mesh(4, 8, px * 2.0, px, heights, colours)
	heights.resize(64)
	colours.resize(64)
	for y in 8:
		var b := state[S_CHARS + code * 8 + y]
		for x in 8:
			var lit := (b >> (7 - x)) & 1
			heights[y * 8 + x] = _height(code, 1, _hash(code, x, y)) if lit else 0.0
			colours[y * 8 + x] = pal[colour & 15]
	return _columns_mesh(8, 8, px, px, heights, colours)


func _sprite_mesh(state: PackedByteArray, n: int) -> ArrayMesh:
	var multi := (state[S_VIC + 0x1C] >> n & 1) != 0
	var table: Array = SPRITE_HEIGHTS.get(n, [0.0, 0.5, 0.5, 0.5])
	var own := pal[state[S_VIC + 0x27 + n] & 15]
	var at := S_SPRITES + n * 64
	var heights := PackedFloat32Array()
	var colours := PackedColorArray()
	if multi:
		var cols := [pal[0], pal[state[S_VIC + 0x25] & 15], own, pal[state[S_VIC + 0x26] & 15]]
		heights.resize(12 * 21)
		colours.resize(12 * 21)
		for y in 21:
			for x in 12:
				var kind := (state[at + y * 3 + x / 4] >> (6 - (x % 4) * 2)) & 3
				heights[y * 12 + x] = table[kind] * k
				colours[y * 12 + x] = cols[kind]
		return _columns_mesh(12, 21, px * 2.0, px, heights, colours)
	heights.resize(24 * 21)
	colours.resize(24 * 21)
	for y in 21:
		for x in 24:
			var lit := (state[at + y * 3 + x / 8] >> (7 - (x % 8))) & 1
			heights[y * 24 + x] = table[2] * k if lit else 0.0
			colours[y * 24 + x] = own
	return _columns_mesh(24, 21, px, px, heights, colours)


# Sprite n's place as the game has it: the hall's metres of its top left corner, from the lawn's own top left.
func _sprite_place(state: PackedByteArray, n: int) -> Vector3:
	var x := state[S_VIC + n * 2] | ((state[S_VIC + 0x10] >> n & 1) << 8)
	var y := state[S_VIC + n * 2 + 1]
	return top_left() + Vector3((x - 24) * px, 0, (y - 50) * px)


# The game is over: GAME OVER down the screen (then the initials), or the title's "LLAMASOFT PRESENTS" - either in the
# second row (screen codes: A = 1).
const OVER := [[7, 1, 13, 5, 32, 15, 22, 5, 18], [12, 12, 1, 13, 1, 19, 15, 6, 20]]
func _over_in(state: PackedByteArray) -> bool:
	var row := Array(state.slice(S_SCREEN + COLS, S_SCREEN + COLS * 2))   # (an Array: a packed one is never equal to a list)
	for words in OVER:
		for c in COLS - words.size() + 1:
			if row.slice(c, c + words.size()) == words: return true
	return false


# The newest state from the game: the cells that changed get their new columns, the sprites move.
func take(state: PackedByteArray, delta: float) -> void:
	if state.size() < S_SPRITES + 512 or state.decode_u32(0) != 0x53343643:
		return
	have_state = true
	passes = state.decode_u32(4)
	# which scene: a lawn (its grass, beds and hedges) or the house (its bricks)
	var n_lawn := 0
	var n_house := 0
	for i in range(0, COLS * ROWS, 3):
		var c := state[S_SCREEN + i]
		if c == 0x73 or c == 0x76 or c == 0x77 or c == 0x7B or c == 0x7C or c == 0x7D: n_lawn += 1
		elif c >= 0x5A and c <= 0x66: n_house += 1
	n_house_cells = n_house
	n_lawn_cells = n_lawn
	scene_lawn = n_lawn > 60
	scene_house = n_house > 25
	scene_over = n_lawn <= 60 and _over_in(state)
	if scene_house:
		for r in ROWS:
			for c in COLS:
				if state[S_SCREEN + r * COLS + c] != 0x20:
					var cell := Rect2i(c, r, 1, 1)
					if house_cells.size() == 0: house_cells.resize(COLS * 25)
					if house_cells[r * COLS + c] == 0:
						house_cells[r * COLS + c] = 255
						house_cells_changed = true
					house_box = cell if house_box.size.x == 0 else house_box.merge(cell)
	if not scene_lawn:
		for n in 8:
			sprites[n].visible = false
			sprite_seen[n] = false
		for f in figures.values(): f.node.visible = false
		eye_set = false
		return
	var regs := state[S_VIC + 0x16] | state[S_VIC + 0x21] << 8 | state[S_VIC + 0x22] << 16 | state[S_VIC + 0x23] << 24
	if regs != glyph_regs:   # (the screen's colours changed: another scene - every character is made again)
		glyph_regs = regs
		glyphs.clear()
		cell_key.fill(-1)
	for i in COLS * ROWS:
		var key := state[S_SCREEN + i] | state[S_COLOUR + i] << 8
		if key == cell_key[i]: continue
		cell_key[i] = key
		if not glyphs.has(key):
			glyphs[key] = _glyph_mesh(state, key & 255, key >> 8)
		cells[i].mesh = glyphs[key]
	var shown := state[S_VIC + 0x15]
	var ease := 1.0 - exp(-delta * 30.0)
	for n in 8:
		var on := (shown >> n & 1) != 0 and state[S_VIC + n * 2 + 1] > 0 and not (n == 0 and hide_rider) and show_figures
		var figure := n == 0 or n == 2 or n == 3 or n == 4
		sprites[n].visible = on and not figure
		if figure and figures.has(n) and not on: figures[n].node.visible = false
		if (shown >> n & 1) == 0:
			sprite_seen[n] = false
			continue
		var want := _sprite_place(state, n)
		# (a step glides; a jump - a new life, another scene - is taken at once)
		if not sprite_seen[n] or sprite_at[n].distance_to(want) > px * 12.0:
			sprite_at[n] = want
		else:
			sprite_at[n] = sprite_at[n].lerp(want, ease)
		sprite_seen[n] = true
		sprites[n].position = sprite_at[n]
		if n == 0:   # (the eyes: a glide where the sprite hops - it changes sides of the mower with each turn)
			if not eye_set or eye.distance_to(want) > px * 80.0: eye = want
			else: eye = eye.lerp(want, 1.0 - exp(-delta * 6.0))
			eye_set = true
		if not on: continue
		if figure:
			_figure(state, n, delta)
			continue
		var h := hash(state.slice(S_SPRITES + n * 64, S_SPRITES + n * 64 + 63))
		var key2 := [n, h, state[S_VIC + 0x27 + n] & 15, state[S_VIC + 0x1C] >> n & 1, state[S_VIC + 0x25] & 15, state[S_VIC + 0x26] & 15]
		if not sprite_meshes.has(key2):
			if sprite_meshes.size() > 400: sprite_meshes.clear()
			sprite_meshes[key2] = _sprite_mesh(state, n)
		sprites[n].mesh = sprite_meshes[key2]


# The house scene's cells from a file (the lawn asleep: no game to say).
func set_house_cells(cells_in: PackedByteArray) -> void:
	if cells_in.size() != COLS * 25: return
	house_cells = cells_in
	house_cells_changed = true
	house_box = Rect2i()
	for r in ROWS:
		for c in COLS:
			if house_cells[r * COLS + c] != 0:
				var cell := Rect2i(c, r, 1, 1)
				house_box = cell if house_box.size.x == 0 else house_box.merge(cell)


# Where the rider sits (the hall's coordinates, on the ground): the middle of sprite 0.
func rider() -> Vector3:
	return global_position + eye + Vector3(12 * px, 0, 10.5 * px)


# ---------------------------------------------------------------------------------------------------- the figures

func _part(parent: Node3D, size: Vector3, at: Vector3, colour: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size * (px / 0.05)
	mi.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = 0.9
	mi.material_override = m
	mi.position = at * (px / 0.05)
	parent.add_child(mi)
	return mi


# A limb hanging from its joint (the joint turns: a step, a swing).
func _limb(parent: Node3D, joint: Vector3, size: Vector3, colour: Color) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = joint * (px / 0.05)
	parent.add_child(pivot)
	_part(pivot, size, Vector3(0, -size.y / 2.0, 0), colour)
	return pivot


# A person of blocks, 1.8 m at the lawn's usual size, facing +z. hat: a brim round the head (the gardener).
func _person(hair: Color, shirt: Color, trousers: Color, hat: bool) -> Dictionary:
	var root := Node3D.new()
	add_child(root)
	var skin := pal[10]
	var legs: Array[Node3D] = []
	var arms: Array[Node3D] = []
	for sx in [-1.0, 1.0]:
		var leg := _limb(root, Vector3(sx * 0.11, 0.84, 0), Vector3(0.18, 0.76, 0.2), trousers)
		_part(leg, Vector3(0.18, 0.09, 0.28), Vector3(0, -0.795, 0.04), pal[9])
		legs.append(leg)
		var arm := _limb(root, Vector3(sx * 0.3, 1.42, 0), Vector3(0.13, 0.5, 0.16), shirt)
		_part(arm, Vector3(0.13, 0.11, 0.16), Vector3(0, -0.555, 0), skin)
		arms.append(arm)
		_part(root, Vector3(0.05, 0.05, 0.02), Vector3(sx * 0.07, 1.63, 0.146), Color(0.04, 0.04, 0.05))
	_part(root, Vector3(0.46, 0.6, 0.25), Vector3(0, 1.14, 0), shirt)
	_part(root, Vector3(0.29, 0.29, 0.29), Vector3(0, 1.6, 0), skin)
	_part(root, Vector3(0.32, 0.09, 0.32), Vector3(0, 1.775, 0), hair)
	_part(root, Vector3(0.32, 0.2, 0.08), Vector3(0, 1.665, -0.13), hair)
	if hat:
		_part(root, Vector3(0.56, 0.04, 0.56), Vector3(0, 1.8, 0), pal[7])
		_part(root, Vector3(0.3, 0.12, 0.3), Vector3(0, 1.87, 0), pal[7])
	return {"node": root, "legs": legs, "arms": arms, "phase": 0.0, "yaw": 0.0, "stride": 0.0, "last": Vector3.ZERO, "dog": false}


func _dog() -> Dictionary:
	var root := Node3D.new()
	add_child(root)
	var coat := Color(0.05, 0.05, 0.06)
	var legs: Array[Node3D] = []
	for sx in [-1.0, 1.0]:
		for sz in [1.0, -1.0]:
			legs.append(_limb(root, Vector3(sx * 0.09, 0.32, sz * 0.24), Vector3(0.09, 0.32, 0.09), coat))
		_part(root, Vector3(0.07, 0.12, 0.05), Vector3(sx * 0.09, 0.76, 0.4), coat)
		_part(root, Vector3(0.045, 0.045, 0.02), Vector3(sx * 0.065, 0.62, 0.575), pal[1])
	_part(root, Vector3(0.27, 0.27, 0.68), Vector3(0, 0.44, 0), coat)
	_part(root, Vector3(0.26, 0.25, 0.27), Vector3(0, 0.6, 0.44), coat)
	_part(root, Vector3(0.14, 0.11, 0.15), Vector3(0, 0.54, 0.63), coat)
	_part(root, Vector3(0.06, 0.04, 0.03), Vector3(0, 0.5, 0.71), pal[10])
	var tail := _limb(root, Vector3(0, 0.55, -0.33), Vector3(0.06, 0.3, 0.06), coat)
	tail.rotation.x = 2.3
	return {"node": root, "legs": legs, "arms": [tail], "phase": 0.0, "yaw": 0.0, "stride": 0.0, "last": Vector3.ZERO, "dog": true}


# Sprite n as its figure: where the sprite is, turned the way it goes, stepping as far as it moves.
func _figure(state: PackedByteArray, n: int, delta: float) -> void:
	if not figures.has(n):
		var own := pal[state[S_VIC + 0x27 + n] & 15]
		match n:
			0: figures[n] = _person(own, pal[14], pal[6], false)       # the rider: Gordon Bennett
			2: figures[n] = _dog()
			3: figures[n] = _person(own, pal[3], pal[8], false)        # Jim, whose mower it is
			_: figures[n] = _person(pal[15], pal[5], pal[9], true)     # the gardener
	var f: Dictionary = figures[n]
	var node: Node3D = f.node
	var at := sprite_at[n] + Vector3(12.0 * px, 0, 10.5 * px)
	var first := not node.visible
	node.visible = true
	var move := at - (at if first else (f.last as Vector3))
	f.last = at
	var dist := Vector2(move.x, move.z).length()
	var want_yaw: float = f.yaw
	if n == 0:   # (the rider faces the mower he pushes)
		var to_mower := sprite_at[1] - sprite_at[0]
		if Vector2(to_mower.x, to_mower.z).length() > px * 4.0: want_yaw = atan2(to_mower.x, to_mower.z)
	elif dist > 0.0005:
		want_yaw = atan2(move.x, move.z)
	f.yaw = want_yaw if first else lerp_angle(f.yaw, want_yaw, 1.0 - exp(-delta * 9.0))
	var walking := dist > 0.0005 and dist < px * 12.0
	f.stride = move_toward(f.stride, 1.0 if walking else 0.0, delta * 5.0)
	if walking: f.phase += dist / (px / 0.05) * (11.0 if f.dog else 6.5)
	var swing: float = sin(f.phase) * 0.6 * f.stride
	node.position = at
	node.rotation.y = f.yaw
	var legs: Array = f.legs
	if f.dog:
		legs[0].rotation.x = swing
		legs[3].rotation.x = swing
		legs[1].rotation.x = -swing
		legs[2].rotation.x = -swing
		f.arms[0].rotation.z = sin(Time.get_ticks_msec() / 90.0) * 0.5
	else:
		legs[0].rotation.x = swing
		legs[1].rotation.x = -swing
		if n == 0:   # (both hands on the mower's handle)
			f.arms[0].rotation.x = -1.15
			f.arms[1].rotation.x = -1.15
		else:      # (after the mower: arms out in front, reaching - as the game's sprites have them)
			f.arms[0].rotation.x = -1.35 + swing * 0.4
			f.arms[1].rotation.x = -1.35 - swing * 0.4
