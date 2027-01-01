# THE WAY IN (owner's design 2026-12-15; made "extra impressive" 2026-12-20): the museum begins inside 3D Labyrinth
# (VIC-20, 1982).
#
#   1. The game itself (the real program, retro8's native version, through the exhibit link), its screen a box in the
#      middle of the view. Any button steps forward; with each step the box grows, until at the dead end (four steps)
#      it fills the view's height. The first step is drawn as the original drew it, line by line; the others at once.
#   2. At the dead end any button again: the museum takes over. The picture gives way to the same place built in 3D,
#      the eye where the dead end looks as the game draws it; the black round the game's view opens out to the edges,
#      and the view turns right into the corner, quickly (its line under the view says NORTH from halfway).
#   3. The corridor north, a step for each button, smoothly. A cell before the door's it opens by itself, the hall's
#      light falling through onto the floor, and the view goes on through it into the hall.
#
# A REAL 3D PLACE in the game's look (owner 2026-12-20: "as close to the original game as possible, just in a real 3d
# environment"; every texture fixed to its wall): the game draws a wall facing the viewer as brick and one along the
# corridor as brown with white lines at each cell's edge, so each wall here is the one or the other by its place
# (laby_wall.gdshader) - the dead end and the door's wall brick, the walls seen only through side openings the game's
# finer brick, the corridor's sides brown with lines; the dead end has the game's llama, the door's wall its skull and
# PINK FLOYD THE WALL (laby_art.gd - the game's own pixels, tools/museum/laby_art.py). The game's view is far flatter
# than any lens (each cell boundary 8 pixels in from the last), so its lines sit close together: here the cells along
# the corridors are shallower than they are wide (DEEP; owner's choice), the corridor as wide against its height as
# the game's view (176 VIC pixels by 168 lines), the eye at half the height; the lens the museum's own (72 degrees).
#
# The game's place: maze 11, standing at 8,4 facing west - four cells of corridor to a dead end at 4,4, whose only
# way on is to the right (north), a corridor four cells long: our door stands where its far wall is. The cell before
# the door's has a side opening to the west (read off the game's screens). That start is a saved state, made the
# first time by running retro8 without a window with the keys typed by script (START_KEYS: the title's two pages,
# "11" at "ANY PARTICULAR MAZE", then I K I I J I I J).
# Built behind the hall's back wall, at the door (main.gd leaves the hole and places this node there: the origin is
# the door's foot on the corridor's side, the corridor runs along +z; north is -z, the corridor we came along +x).
# Drawn on a render layer of its own (LAYER): until the door opens the camera draws nothing else (`alone`).
extends Node3D
const Paths := preload("res://paths.gd")

const Starter := preload("res://starter.gd")
const Exhibit := preload("res://exhibit.gd")
const Art := preload("res://laby_art.gd")

# (the game's screen colour: tuned so that, through the hall's tone mapping and crtpp.gdshader, the corridor comes
# out as the game's own picture shows its brown; the VIC's own is 107, 56, 27)
const BROWN := Color8(99, 51, 4)
const WHITE := 1.7                   # (its white: over 1, to come out white through the tone mapping as the game's does)
const VIC_PX := 2.0 * 1.397 * 248.0 / 416.0   # a VIC pixel's width in lines (retro8: 416 x 248 at 1.397)
const ASPECT := 176.0 * VIC_PX / 168.0         # the game's view, 176 pixels by 168 lines: a cell's width / height
const CELL := 4.9                    # a maze cell (square)
const WIDE := CELL
const HIGH := CELL / ASPECT          # 2.81
const EYE := HIGH / 2.0              # (the game's eye: the view's middle)
const DEEP := 2.45                   # a cell's depth along a corridor (the corner is CELL square)
const RUN := 4                       # cells from the corner to the door
const EAST := 4                      # cells of the corridor we came along (seen only through the corner's side)
const DOOR_W := 1.5
const DOOR_H := 2.3
const LAYER := 1 << 19               # render layer 20: the corridor alone
const BOX_BAND := 16.0 / 184.0       # the game's screen: its line of text, the bottom 16 of 184 lines
const START_AT := Vector2i(8, 4)     # the game's place at the start, and at the corridor's end
const END_AT := Vector2i(4, 4)
const START_KEYS := ["--key=200:b", "--key=320:b", "--key=480:1:3", "--key=488:1:3", "--key=496:return:3",
	"--key=1100:i", "--key=1140:k", "--key=1180:i", "--key=1220:i", "--key=1260:j", "--key=1300:i", "--key=1340:i",
	"--key=1380:j"]
# the takeover's moments (s from the push)
const T_FADE := 0.2                  # the game's picture cross-fades into ours
const T_FILL := [0.15, 0.5]          # the black round the game's view opens out to the view's edges
const T_TURN := [0.5, 0.9]           # the turn right into the corner, quick
const STEP_S := 0.7                  # a step along the corridor
const T_OPEN := 1.2                  # (from the arrival a cell before the door's) the door opens ...
const T_IN := 4.6                    # ... and through it into the hall
const LAMP := Vector3(0.0, 3.2, -6.0)   # the hall's light through the door, on the corridor's floor

enum Phase { OFF, WAIT, GAME, PUSH, TAKE, WALK, DOOR, THROUGH, DONE }

var phase := Phase.OFF
var exhibit: Exhibit
var auto := false                   # (tests: the pushes made by themselves)
var prompt := ""                    # a line for the visitor (main.gd shows it)
var hall_db := 0.0                  # the hall's sound: shut out behind the door, let in as it opens
var into := Vector3.ZERO            # where the view ends up, in the hall (the hall's coordinates)
# the view, for main.gd: where, which way, and the lens - [] the plain one, else a frustum [size, offset x, offset y,
# near] (Camera3D.PROJECTION_FRUSTUM: the plain one with its middle where the game's view has it, above its line);
# `foot` where the visitor is said to be; `alone`: the corridor drawn alone
var view_pos := Vector3.ZERO
var view_yaw := 0.0
var frustum: Array = []
var foot := Vector3.ZERO
var alone := true

var tube: ColorRect                 # our CRT++ look over the 3D corridor, until the door is passed
var tube_mat: ShaderMaterial
var walls: Array[ShaderMaterial] = []   # (laby_wall.gdshader's materials: told the tube's cells)
var layer: CanvasLayer
var over: Control                   # the game's picture over the view
var pic: TextureRect
var frame: Array[ColorRect] = []    # the takeover: black round the game's view, going
var band: MeshInstance3D            # the game's line under the view (laby_band.gdshader), in the 3D view
var band_mat: ShaderMaterial
var floor_mat: ShaderMaterial       # the corridor's floor: the hall's light on it (laby_floor.gdshader)
var door: Node3D
var t := 0.0                        # seconds in this phase
var frames := 0
var loaded := false
var steps := 0
var press := 0                      # ticks the forward press still has
var rest := 0                       # ... and ticks before the next may begin
var queued := false                 # a press made while a step was under way: the next step
var was_go := false
var at := Vector2i(-1, -1)          # the game's place as last seen at rest
var cell := 0                       # the 3D corridor: cells walked from the corner
var route_t := 0.0                  # (the door and through it: seconds)
var from_z := 0.0
var to_z := 0.0
var step_t := 1.0
var box := Rect2()                  # the game's screen (its brown) in the picture's pixels
var zoom := 1.0                     # the picture's scale about the view's middle
var zoom_from := 1.0
var zoom_to := 1.0
var zoom_t := 1.0
var screen := Vector2(1920, 1080)   # the view's size (main.gd)
var box_at := Rect2()               # the takeover: the game's screen on the view as the push found it


func setup(port: int, userdata: String) -> void:
	exhibit = Exhibit.new("3d_labyrinth_vic20_native", port, userdata)
	exhibit.asleep = true
	_build()
	view_pos = to_global(Vector3(0, EYE, RUN * DEEP + CELL / 2.0))
	view_yaw = PI / 2.0
	foot = view_pos


# ------------------------------------------------------------------------------------------------ the place

func _flat(colour: Color, gain := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://laby_flat.gdshader") as Shader
	m.set_shader_parameter("colour", colour)
	m.set_shader_parameter("gain", gain)
	return m


# A box from corner a to corner b (this node's coordinates).
func _box(a: Vector3, b: Vector3, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = (b - a).abs()
	mi.mesh = bm
	mi.material_override = mat
	mi.position = (a + b) / 2.0
	mi.layers = LAYER
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent != null else self).add_child(mi)
	return mi


# One of the game's pictures as a mask texture (white 1), each VIC pixel 8 x 8 (crisp, mipmapped).
func _mask(p: Array) -> ImageTexture:
	var im := Art.image(p, Color(0, 0, 0), 8, 8)
	im.convert(Image.FORMAT_L8)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


# A wall's look (laby_wall.gdshader): kind 0 brick, 1 the finer brick, 2 brown with lines `step_m` apart.
func _wall_mat(kind: int, brick: Texture2D, hatch: Texture2D, step_m := DEEP) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://laby_wall.gdshader") as Shader
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("step_m", step_m)
	m.set_shader_parameter("line_m", WIDE / 160.0)
	m.set_shader_parameter("brown", BROWN)
	m.set_shader_parameter("white", WHITE)
	m.set_shader_parameter("brick", brick)
	m.set_shader_parameter("hatch", hatch)
	m.set_shader_parameter("tile", Vector2(8.0 * WIDE / 160.0, 8.0 * HIGH / 152.0))
	m.set_shader_parameter("high", HIGH)
	walls.append(m)
	return m


# A wall material with one of the game's pictures on it: its middle `mid` (this node's coordinates), left to right
# along `axis`, `size` metres.
func _pic_mat(base: ShaderMaterial, p: Array, mid: Vector3, axis: Vector3, size: Vector2) -> ShaderMaterial:
	var m := base.duplicate() as ShaderMaterial
	m.set_shader_parameter("has_pic", true)
	m.set_shader_parameter("pic", _mask(p))
	m.set_shader_parameter("pic_mid", to_global(mid))
	m.set_shader_parameter("pic_axis", global_transform.basis * axis)
	m.set_shader_parameter("pic_size", size)
	walls.append(m)
	return m


# The part of one of the game's pictures (drawn from x, y = 8, 8 of its screen) that is not its brick: [the picture
# cropped to it, x, y], a pixel round it.
func _unlike_brick(p: Array) -> Array:
	var w: int = p[0]
	var h: int = p[1]
	var full := Art.image(p, Color(0, 0, 0))
	var tile := Art.image(Art.BRICK, Color(0, 0, 0))
	var x0 := w
	var y0 := h
	var x1 := -1
	var y1 := -1
	for y in h:
		for x in w:
			if (full.get_pixel(x, y).r > 0.5) != (tile.get_pixel(x % 8, y % 8).r > 0.5):
				x0 = mini(x0, x)
				y0 = mini(y0, y)
				x1 = maxi(x1, x)
				y1 = maxi(y1, y)
	if x1 < 0: return [p, 0, 0]
	x0 = maxi(0, x0 - 1)
	y0 = maxi(0, y0 - 1)
	x1 = mini(w - 1, x1 + 1)
	y1 = mini(h - 1, y1 + 1)
	var out := PackedStringArray()
	for y in range(y0, y1 + 1):
		var bits := ""
		for x in range(x0, x1 + 1): bits += "1" if full.get_pixel(x, y).r > 0.5 else "0"
		while bits.length() % 8 != 0: bits += "0"
		var row := ""
		for i in range(0, bits.length(), 8): row += "%02X" % bits.substr(i, 8).bin_to_int()
		out.append(row)
	return [[x1 - x0 + 1, y1 - y0 + 1, "".join(out)], x0, y0]


func _build() -> void:
	var brown := _flat(BROWN)
	var white := _flat(Color(1, 1, 1), WHITE)
	var brick_t := _mask(Art.BRICK)
	var hatch_t := _mask(Art.HATCH)
	var wall := _wall_mat(0, brick_t, hatch_t)
	var far := _wall_mat(1, brick_t, hatch_t)
	var side := _wall_mat(2, brick_t, hatch_t)
	var side_corner := _wall_mat(2, brick_t, hatch_t, CELL)
	var th := 0.1
	var hw := WIDE / 2.0
	var z0 := RUN * DEEP                 # the corner's near side (towards the door) ...
	var z1 := z0 + CELL                  # ... and its far side
	var xe := hw + EAST * DEEP           # the end of the corridor we came along
	# (the lines' grid: from x = hw, z = 0 - set once placed: the node's place is the hall's)
	var setup_grid := func() -> void:
		for m in walls: m.set_shader_parameter("grid", to_global(Vector3(hw, 0, 0)))
	setup_grid.call_deferred()
	# floors and ceilings: the corridor to the door and the corner, the one we came along, the side opening's cell
	floor_mat = ShaderMaterial.new()
	floor_mat.shader = load("res://laby_floor.gdshader") as Shader
	floor_mat.set_shader_parameter("brown", BROWN)
	floor_mat.set_shader_parameter("lamp", LAMP)
	floor_mat.set_shader_parameter("door", Vector2(DOOR_W, DOOR_H))
	(func() -> void: floor_mat.set_shader_parameter("origin", global_position)).call_deferred()
	for y in [-th, HIGH]:
		_box(Vector3(-hw, y, 0), Vector3(hw, y + th, z1), floor_mat if y < 0.0 else brown)
		_box(Vector3(hw, y, z0), Vector3(xe, y + th, z1), brown)
		_box(Vector3(-hw - CELL, y, 0), Vector3(-hw, y + th, DEEP), brown)
	# the corridor to the door: its sides (the left open in the door's cell, into a cell closed beyond - its far wall
	# brown with lines, a way on suggested: the game's finer brick there read poorly through the tube, owner 2026-12-20)
	_box(Vector3(-hw - th, 0, DEEP), Vector3(-hw, HIGH, z0), side)
	_box(Vector3(hw, 0, 0), Vector3(hw + th, HIGH, z0), side)
	_box(Vector3(-hw - CELL - th, 0, 0), Vector3(-hw - CELL, HIGH, DEEP), side)
	_box(Vector3(-hw - CELL, 0, -th), Vector3(-hw, HIGH, 0), side)
	_box(Vector3(-hw - CELL, 0, DEEP), Vector3(-hw, HIGH, DEEP + th), side)
	# the dead end: the game's own picture of it, as its last view showed it (front-on facing west: left is +z)
	# (only its llama: the rest is the game's brick, which the wall has; in the game's pixels a cell off)
	var panel := _unlike_brick(Art.DEAD_END)
	var psize := Vector2(float(panel[0][0]) * CELL / 160.0, float(panel[0][1]) * HIGH / 152.0)
	var dead := _pic_mat(wall, panel[0], Vector3(-hw, HIGH - panel[2] * HIGH / 152.0 - psize.y / 2.0,
		z1 - panel[1] * CELL / 160.0 - psize.x / 2.0), Vector3(0, 0, -1), psize)
	_box(Vector3(-hw - th, 0, z0), Vector3(-hw, HIGH, z1), dead)
	# the corner's back (south) and the corridor we came along: its north side seen only through the corner's side
	_box(Vector3(-hw, 0, z1), Vector3(xe, HIGH, z1 + th), side_corner)
	_box(Vector3(hw, 0, z0 - th), Vector3(xe, HIGH, z0), far)
	_box(Vector3(xe, 0, z0), Vector3(xe + th, HIGH, z1), side)
	# the door's wall: brick round the door, the game's skull on its left and PINK FLOYD THE WALL on its right
	# (a VIC pixel 0.85 of its size at boundary 1; front-on facing north: left to right is +x)
	var side_w := (WIDE - DOOR_W) / 2.0
	var px := 0.85 * WIDE / 160.0
	var py := 0.85 * HIGH / 152.0
	var graffiti := [[Art.SKULL, -hw + side_w / 2.0], [Art.FLOYD, DOOR_W / 2.0 + side_w / 2.0]]
	for i in 2:
		var g: Array = graffiti[i][0]
		var size := Vector2(float(g[0]) * px, float(g[1]) * py)
		var mat := _pic_mat(wall, g, Vector3(graffiti[i][1], 1.45, 0), Vector3(1, 0, 0), size)
		var xa := -hw if i == 0 else DOOR_W / 2.0
		_box(Vector3(xa, 0, -th), Vector3(xa + side_w, HIGH, 0), mat)
	_box(Vector3(-DOOR_W / 2.0, DOOR_H, -th), Vector3(DOOR_W / 2.0, HIGH, 0), wall)
	# the door: a brown leaf in a white frame, hinged on its left (as seen from the corridor), opening into the hall
	var lw := 0.06
	door = Node3D.new()
	door.position = Vector3(DOOR_W / 2.0, 0, 0)
	add_child(door)
	_box(Vector3(-DOOR_W, 0, -0.025), Vector3(0, DOOR_H, 0.025), brown, door)
	for x in [-lw, -DOOR_W]:
		_box(Vector3(x, 0, -0.035), Vector3(x + lw, DOOR_H, 0.035), white, door)
	for y in [0.0, DOOR_H - lw, DOOR_H * 0.55]:
		_box(Vector3(-DOOR_W, y, -0.035), Vector3(0, y + lw, 0.035), white, door)
	_box(Vector3(-DOOR_W + 0.16, 1.0, -0.08), Vector3(-DOOR_W + 0.25, 1.09, 0.08), white, door)   # the handle
	# our CRT++ look over the 3D view (crtpp.gdshader), under the game's picture (which has it already)
	var tube_layer := CanvasLayer.new()
	tube_layer.layer = 4
	add_child(tube_layer)
	tube = ColorRect.new()
	tube.set_anchors_preset(Control.PRESET_FULL_RECT)
	tube.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tube_mat = ShaderMaterial.new()
	tube_mat.shader = load("res://crtpp.gdshader") as Shader
	tube.material = tube_mat
	tube.visible = false
	tube_layer.add_child(tube)
	# the game's picture over the view (black round it), and the takeover's frame and line, over that
	layer = CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	over = Control.new()
	over.set_anchors_preset(Control.PRESET_FULL_RECT)
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.visible = false
	layer.add_child(over)
	var back := ColorRect.new()
	back.color = Color(0, 0, 0)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	over.add_child(back)
	pic = TextureRect.new()
	pic.texture = exhibit.picture
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	over.add_child(pic)
	for i in 4:
		var r := ColorRect.new()
		r.color = Color(0, 0, 0)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.visible = false
		layer.add_child(r)
		frame.append(r)
	band_mat = ShaderMaterial.new()
	band_mat.shader = load("res://laby_band.gdshader") as Shader
	band_mat.set_shader_parameter("brown", BROWN)
	band_mat.set_shader_parameter("white", WHITE)
	band_mat.set_shader_parameter("text_a", _mask(Art.TEXT_WEST))
	band_mat.set_shader_parameter("text_b", _mask(Art.TEXT_NORTH))
	band_mat.render_priority = 127
	band = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	band.mesh = quad
	band.material_override = band_mat
	band.layers = LAYER
	band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	band.extra_cull_margin = 16384.0   # (placed each frame before the camera: never culled)
	band.visible = false
	add_child(band)




# ------------------------------------------------------------------------------------------------ the sequence

func active() -> bool:
	return phase != Phase.OFF and phase != Phase.DONE


func begin() -> void:
	# the start state, the first time: the game run without a window, its keys typed by script
	var state := exhibit.state_file(0)
	if not FileAccess.file_exists(state):
		var exe := Paths.at("build/retro8.exe")
		var args := PackedStringArray(["--game=3d_labyrinth_vic20_native", "--headless", "--frames=1700",
			"--userdata=" + exhibit.userdata.path_join("making").replace("/", "\\"), "--savestate=1695:" + state.replace("/", "\\")])
		args.append_array(PackedStringArray(START_KEYS))
		var said := []
		var code := OS.execute(exe.replace("/", "\\"), args) if OS.get_name() != "Android" else Starter.run(exe, args, said)   # (there: our host runs it)
		if code != 0: print("the way in: its start was not made (", code, ") ", str(said[0] if said.size() else "").right(600))
	if not FileAccess.file_exists(state):
		push_error("the way in: no start state - straight into the hall")
		phase = Phase.DONE
		return
	exhibit.wake()
	alone = true
	_go(Phase.WAIT)
	over.visible = true
	over.modulate.a = 1.0
	tube.visible = true
	tube_mat.set_shader_parameter("amount", 1.0)
	hall_db = -60.0


func skip() -> void:
	if not active(): return
	_finish()


func _go(to: Phase) -> void:
	phase = to
	t = 0.0


func _finish() -> void:
	phase = Phase.DONE
	over.visible = false
	tube.visible = false
	for r in frame: r.visible = false
	band.visible = false
	prompt = ""
	hall_db = 0.0
	door.rotation.y = 0.0
	frustum = []
	alone = false
	exhibit.sleep()
	view_pos = into + Vector3(0, 1.7, 0)
	view_yaw = 0.0
	foot = into


# The game's line and place: [line, x, y, facing], or [] with no state yet.
func _game() -> Array:
	var s := exhibit.state
	if s.size() < 9 or s.decode_u32(0) != 0x53303256: return []
	return [s.decode_u16(4), s[6], s[7], s[8]]


# The game's screen (its brown, the border cut off) in its picture's pixels: across the middle line and down the
# middle column, where retro8's picture is no longer black.
func _measure_box() -> Rect2:
	var im := exhibit.picture_image
	var w := im.get_width()
	var h := im.get_height()
	if w < 64 or h < 64: return Rect2()
	var lit := func(x: int, y: int) -> bool:
		var c := im.get_pixel(x, y)
		return maxf(c.r, maxf(c.g, c.b)) > 0.07
	var xs := []
	var ys := []
	for x in w:
		if lit.call(x, h / 2) or lit.call(x, h / 2 + 1): xs.append(x)
	for y in h:
		if lit.call(w / 2, y) or lit.call(w / 2 + 1, y): ys.append(y)
	if xs.size() < w / 4 or ys.size() < h / 4: return Rect2()
	return Rect2(xs[0], ys[0], xs[-1] - xs[0] + 1, ys[-1] - ys[0] + 1)


# Where the picture's own rect `r` (its pixels) is on the view, at this zoom.
func _on_view(r: Rect2, z: float) -> Rect2:
	var tex := Vector2(exhibit.picture_image.get_width(), exhibit.picture_image.get_height())
	if tex.x < 1.0: return Rect2()
	var s := minf(screen.x / tex.x, screen.y / tex.y)   # (keep aspect, centred)
	var mid := screen / 2.0
	var p0 := mid + (r.position - tex / 2.0) * s * z
	return Rect2(p0, r.size * s * z)


# The picture's scale with the game's screen `k` steps of four along: from as it comes to filling the view's height.
func _zoom_for(k: int) -> float:
	if box.size.y < 1.0: return 1.0
	var b := _on_view(box, 1.0)
	var full := minf(screen.y / b.size.y, screen.x / b.size.x)
	return lerpf(1.0, full, clampf(k / 4.0, 0.0, 1.0))


func _zoom_step(k: int) -> void:
	zoom_from = zoom
	zoom_to = _zoom_for(k)
	zoom_t = 0.0


# The game's view as it is on its screen in the picture now (the screen above its line), and filling ours (its line
# under it at the bottom).
func _view_in_box() -> Rect2:
	return Rect2(box_at.position, Vector2(box_at.size.x, box_at.size.y * (1.0 - BOX_BAND)))


func _view_filled() -> Rect2:
	return Rect2(0, 0, screen.x, screen.y * (1.0 - BOX_BAND))


# The plain lens, its middle at the game's view's middle (above its line, as much as the line is `band` there).
func _lens(r: Rect2, band: float) -> void:
	var n := 0.05
	var sz := 2.0 * n * tan(deg_to_rad(36.0))
	var cy := lerpf(screen.y / 2.0, r.get_center().y, band)
	frustum = [sz, 0.0, (cy - screen.y / 2.0) / screen.y * sz, n]


# The black round the game's view `r` (black outside it) and its line under it (no lower than the view's bottom).
func _frame_band(r: Rect2) -> void:
	var band_h := r.size.y * 16.0 / 168.0
	var band_y := minf(r.end.y, screen.y - band_h)
	var x0 := clampf(r.position.x, 0.0, screen.x)
	var x1 := clampf(r.end.x, 0.0, screen.x)
	var y0 := clampf(r.position.y, 0.0, screen.y)
	_place(frame[0], Rect2(0, 0, screen.x, y0))
	_place(frame[1], Rect2(0, band_y + band_h, screen.x, maxf(0.0, screen.y - band_y - band_h)))
	_place(frame[2], Rect2(0, y0, x0, band_y + band_h - y0))
	_place(frame[3], Rect2(x1, y0, screen.x - x1, band_y + band_h - y0))
	band_mat.set_shader_parameter("rect", Vector4(x0 / screen.x * 2.0 - 1.0, band_y / screen.y * 2.0 - 1.0,
		(x1 - x0) / screen.x * 2.0, band_h / screen.y * 2.0))
	band_mat.set_shader_parameter("text_u", Vector2((r.position.x - x0) / maxf(1.0, x1 - x0), (r.end.x - x0) / maxf(1.0, x1 - x0)))


# Once a frame while active. go: any button (or key) held; hz: the display's rate; size: the view's.
func step(delta: float, go: bool, hz: float, size: Vector2) -> void:
	if not active(): return
	if auto: go = true
	screen = size
	var pressed := go and not was_go
	was_go = go
	t += delta
	frames += 1
	var buttons := 0
	var g := _game()
	var resting: bool = g.size() > 0 and g[0] == 27
	# the picture's scale, step by step
	zoom_t = minf(1.0, zoom_t + delta / 0.6)
	zoom = lerpf(zoom_from, zoom_to, smoothstep(0.0, 1.0, zoom_t))
	pic.pivot_offset = pic.size / 2.0
	pic.scale = Vector2(zoom, zoom)
	match phase:
		Phase.WAIT:
			prompt = ""
			# (the game takes the load counter's first value as it is: a change counts)
			if exhibit.connected and exhibit.seq > 10 and not loaded:
				loaded = true
				exhibit.slot = 0
				exhibit.load_count += 1
				t = 0.0
			if loaded and t > 0.5 and resting and Vector2i(g[1], g[2]) == START_AT:
				at = START_AT
				box = _measure_box()
				_go(Phase.GAME)
		Phase.GAME:
			if pressed: queued = true
			if press > 0:
				press -= 1
				buttons |= 1 << JOY_BUTTON_DPAD_UP
				if press == 0: rest = 14
			elif rest > 0:
				rest -= 1   # (the key let go between two steps: a key held down is one press to the game)
			if resting:
				var now := Vector2i(g[1], g[2])
				if now != at:   # a step taken, its view drawn
					at = now
					steps += 1
					if press > 0: rest = 14
					press = 0
					exhibit.original_pace = false   # (the first step alone is the original's)
				elif press == 0 and rest == 0 and (go or queued) and t > 0.4:
					press = 24
					queued = false
					exhibit.original_pace = steps == 0
					if box.size.y < 1.0: box = _measure_box()
					_zoom_step(steps + 1)   # (the box grows as the step is drawn)
			prompt = "Press any button" if resting and steps == 0 and press == 0 else ""
			if at == END_AT and resting:
				queued = false
				_go(Phase.PUSH)
		Phase.PUSH:
			prompt = ""
			if (pressed or queued or (auto and t > 1.0)) and t > 0.3:
				var b := _measure_box()
				if b.size.y > 1.0: box = b
				_take_begin()
				_go(Phase.TAKE)
		Phase.TAKE:
			_take()
			if t > T_TURN[1] + 0.02:
				exhibit.sleep()
				from_z = RUN * DEEP + CELL / 2.0
				to_z = from_z
				step_t = 1.0
				_go(Phase.WALK)
		Phase.WALK:
			if pressed: queued = true
			step_t = minf(1.0, step_t + delta / STEP_S)
			var z := lerpf(from_z, to_z, smoothstep(0.0, 1.0, step_t))
			view_pos = to_global(Vector3(0, EYE, z))
			view_yaw = 0.0
			foot = view_pos
			var r := _view_filled()
			_lens(r, 1.0)
			_frame_band(r)
			if step_t >= 1.0:
				if cell == RUN - 1:   # a cell before the door's: it opens, and on through it, no button
					from_z = to_z
					route_t = 0.0
					_go(Phase.DOOR)
				elif go or queued:
					queued = false
					cell += 1
					from_z = to_z
					to_z = RUN * DEEP + CELL / 2.0 - cell * DEEP
					step_t = 0.0
			prompt = ""
		Phase.DOOR, Phase.THROUGH:
			prompt = ""
			route_t += delta
			alone = false
			var k := smoothstep(0.0, 1.0, clampf(route_t / T_OPEN, 0.0, 1.0))
			door.rotation.y = -k * deg_to_rad(105.0)   # (into the hall)
			floor_mat.set_shader_parameter("angle", k * deg_to_rad(105.0))
			floor_mat.set_shader_parameter("amount", k)
			band_mat.set_shader_parameter("alpha", 1.0 - k)
			band.visible = k < 1.0
			var vr := _view_filled()
			_lens(vr, 1.0 - k)
			_frame_band(vr)
			# the eye from where the steps left it into the hall, the door open before it gets there
			var r := smoothstep(0.0, 1.0, clampf(route_t / T_IN, 0.0, 1.0))
			view_pos = to_global(Vector3(0, EYE, from_z)).lerp(into + Vector3(0, 1.7, 0), r)
			foot = view_pos
			var here := to_local(view_pos)
			if phase == Phase.DOOR and here.z < 0.3: _go(Phase.THROUGH)
			# (the tube's look left behind at the door: gone a metre and a half inside the hall)
			tube_mat.set_shader_parameter("amount", smoothstep(-1.5, 0.3, here.z))
			hall_db = lerpf(-60.0, -8.0, k) if phase == Phase.DOOR else lerpf(-8.0, 0.0, 1.0 - smoothstep(-2.0, 0.3, here.z))
			if route_t > T_IN:
				_finish()
	if phase == Phase.WAIT or phase == Phase.GAME or phase == Phase.PUSH or phase == Phase.TAKE:
		exhibit.poll()
		exhibit.volume = 255
		exhibit.send_tick(buttons, [0, 0, 0, 0, 0, 0], true, hz)
		exhibit.receive(6500 if phase == Phase.GAME and Exhibit.play_wait else 0)   # (the menu's Game picture)


# ------------------------------------------------------------------------------------------------ the takeover

func _take_begin() -> void:
	box_at = _on_view(box, zoom)
	# the tube's lines: the game's own 184 down its screen, 176 pixels across, wherever the screen now is
	var cells := Vector2(176.0 * screen.x / box_at.size.x, 184.0 * screen.y / box_at.size.y)
	tube_mat.set_shader_parameter("cells", cells)
	tube_mat.set_shader_parameter("halation", 0.06)
	for m in walls: m.set_shader_parameter("cells", cells)
	band.visible = true
	band_mat.set_shader_parameter("which", 0.0)
	band_mat.set_shader_parameter("alpha", 1.0)
	for r in frame: r.visible = true
	_take()


# The takeover: the game's picture into ours - the eye where the dead end is as big as the game draws it (a cell
# off), the lens's middle where the game's view has it - the black round it opening out, the turn right.
func _take() -> void:
	over.modulate.a = clampf(1.0 - t / T_FADE, 0.0, 1.0)
	if t > T_FADE: over.visible = false
	var e := smoothstep(0.0, 1.0, clampf((t - T_FILL[0]) / (T_FILL[1] - T_FILL[0]), 0.0, 1.0))
	var r0 := _view_in_box()
	var r1 := _view_filled()
	var r := Rect2(r0.position.lerp(r1.position, e), r0.size.lerp(r1.size, e))
	var off := HIGH * screen.y / (2.0 * tan(deg_to_rad(36.0)) * r0.size.y * 152.0 / 168.0)   # (the eye to the dead end)
	var u := smoothstep(0.0, 1.0, clampf((t - T_TURN[0]) / (T_TURN[1] - T_TURN[0]), 0.0, 1.0))
	var corner := Vector3(0, EYE, RUN * DEEP + CELL / 2.0)
	view_pos = to_global(corner + Vector3((off - WIDE / 2.0) * (1.0 - u), 0, 0))   # (to the corridor's middle as it turns)
	view_yaw = lerp_angle(PI / 2.0, 0.0, u)
	foot = to_global(corner)
	_lens(r, 1.0)
	_frame_band(r)
	band_mat.set_shader_parameter("which", 1.0 if u > 0.5 else 0.0)


func _place(c: Control, r: Rect2) -> void:
	c.position = r.position
	c.size = r.size


func state_text() -> String:
	var g := _game()
	return "the way in: %s   steps %d   the game %s" % [Phase.keys()[phase], steps, str(g)]
