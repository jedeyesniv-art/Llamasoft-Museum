# THE WAY IN (owner's design 2026-12-15; a spike): the museum begins inside 3D Labyrinth (VIC-20, 1982).
#
#   1. The game itself fills the view (the real program, retro8's native version, through the exhibit link). The
#      first step forward is drawn as the original drew it, line by line (the tick's "original pace"); the steps
#      after it at once, as our remaster does.
#   2. At the corridor's end: PUSH RIGHT! - and on that push the museum takes over: the picture gives way to the
#      same place in real 3D (brown walls, white lines, white brick end walls), the view turning right.
#   3. A corridor with a door at its end, walked in the game's own steps, but smoothly. At the door: A opens it and
#      the view goes through into the hall.
#
# The game's place: maze 11, standing at 8,4 facing west - four cells of corridor to a dead end at 4,4, whose only
# way on is to the right (north), a corridor four cells long: our door stands where its far wall is. That start is
# a saved state, made the first time by running retro8 without a window with the keys typed by script (START_KEYS:
# the title's two pages, "11" at "ANY PARTICULAR MAZE", then I K I I J I I J).
# Built behind the hall's back wall, at the door (main.gd leaves the hole and places this node there: the origin is
# the door's foot on the corridor's side, the corridor runs along +z).
extends Node3D

const Exhibit := preload("res://exhibit.gd")

# (the game's screen colour: tuned so that, through the hall's tone mapping and crtpp.gdshader, the corridor comes
# out as the game's own picture shows its brown; the VIC's own is 107, 56, 27)
const BROWN := Color8(75, 38, 3)
const CELL := 3.0                    # a maze cell: along the corridor ...
const WIDE := 3.0                    # ... across it
const HIGH := 2.7
const RUN := 4                       # cells from the corner to the door
const SIDE := 4                      # cells of the corridor we came along (behind the view after the turn)
const DOOR_W := 1.5
const DOOR_H := 2.3
const EYE := 1.5
const START_AT := Vector2i(8, 4)     # the game's place at the start, and at the corridor's end
const END_AT := Vector2i(4, 4)
const START_KEYS := ["--key=200:b", "--key=320:b", "--key=480:1:3", "--key=488:1:3", "--key=496:return:3",
	"--key=1100:i", "--key=1140:k", "--key=1180:i", "--key=1220:i", "--key=1260:j", "--key=1300:i", "--key=1340:i",
	"--key=1380:j"]

enum Phase { OFF, WAIT, GAME, PUSH, TURN, WALK, DOOR, THROUGH, DONE }

var phase := Phase.OFF
var exhibit: Exhibit
var auto := false                   # (tests: the pushes made by themselves)
var prompt := ""                    # a line for the visitor (main.gd shows it)
var hall_db := 0.0                  # the hall's sound: shut out behind the door, let in as it opens
var into := Vector3.ZERO            # where the view ends up, in the hall (the hall's coordinates)

var layer: CanvasLayer
var tube: ColorRect                 # our CRT++ look over the 3D corridor, until the door is passed
var tube_mat: ShaderMaterial
var over: Control                   # the game's picture over the view
var push_label: Label
var door: Node3D
var t := 0.0                        # seconds in this phase
var frames := 0
var loaded := false
var steps := 0
var press := 0                      # ticks the forward press still has
var rest := 0                       # ... and ticks before the next may begin
var at := Vector2i(-1, -1)          # the game's place as last seen at rest
var cell := 0                       # the 3D corridor: cells walked from the corner
var from_z := 0.0
var to_z := 0.0
var step_t := 1.0
var view_pos := Vector3.ZERO
var view_yaw := 0.0


func setup(port: int, userdata: String) -> void:
	exhibit = Exhibit.new("3d_labyrinth_vic20_native", port, userdata)
	exhibit.asleep = true
	_build()
	view_pos = to_global(Vector3(0, EYE, (RUN + 0.5) * CELL))
	view_yaw = PI / 2.0


# ------------------------------------------------------------------------------------------------ the place

func _flat(colour: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = colour
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _box(size: Vector3, at_: Vector3, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = at_
	(parent if parent != null else self).add_child(mi)
	return mi


func _build() -> void:
	var brown := _flat(BROWN)
	var white := _flat(Color(1, 1, 1))
	var brick := ShaderMaterial.new()
	brick.shader = load("res://brick.gdshader") as Shader
	brick.set_shader_parameter("brick", Color(1, 1, 1))
	brick.set_shader_parameter("mortar", BROWN)
	var z1 := (RUN + 1) * CELL       # the corner cell's far side
	var z0 := RUN * CELL             # ... its near side
	var x1 := WIDE / 2.0 + SIDE * CELL   # the side corridor's end
	var th := 0.1
	# floors and ceilings: the corridor to the door, and the one we came along
	for y in [-th / 2.0, HIGH + th / 2.0]:
		_box(Vector3(WIDE, th, z1), Vector3(0, y, z1 / 2.0), brown)
		_box(Vector3(SIDE * CELL, th, CELL), Vector3(WIDE / 2.0 + SIDE * CELL / 2.0, y, z0 + CELL / 2.0), brown)
	# walls
	_box(Vector3(th, HIGH, z0), Vector3(-WIDE / 2.0 - th / 2.0, HIGH / 2.0, z0 / 2.0), brown)              # left of the corridor
	_box(Vector3(th, HIGH, z0), Vector3(WIDE / 2.0 + th / 2.0, HIGH / 2.0, z0 / 2.0), brown)               # right of it
	_box(Vector3(th, HIGH, CELL), Vector3(-WIDE / 2.0 - th / 2.0, HIGH / 2.0, z0 + CELL / 2.0), brick)     # the dead end (white brick)
	_box(Vector3(WIDE + SIDE * CELL, HIGH, th), Vector3((x1 - WIDE / 2.0) / 2.0, HIGH / 2.0, z1 + th / 2.0), brown)   # behind the corner
	_box(Vector3(SIDE * CELL, HIGH, th), Vector3(WIDE / 2.0 + SIDE * CELL / 2.0, HIGH / 2.0, z0 - th / 2.0), brown)
	_box(Vector3(th, HIGH, CELL), Vector3(x1 + th / 2.0, HIGH / 2.0, z0 + CELL / 2.0), brick)
	# the door's wall: white brick round the door
	var side_w := (WIDE - DOOR_W) / 2.0
	for sx in [-1.0, 1.0]:
		_box(Vector3(side_w, HIGH, th), Vector3(sx * (DOOR_W / 2.0 + side_w / 2.0), HIGH / 2.0, th / 2.0), brick)
	_box(Vector3(DOOR_W, HIGH - DOOR_H, th), Vector3(0, DOOR_H + (HIGH - DOOR_H) / 2.0, th / 2.0), brick)
	# the game's white lines: along each corridor's four edges, and up the walls at each cell
	var lw := 0.035
	for sx in [-1.0, 1.0]:
		for y in [0.0, HIGH]:
			_box(Vector3(lw, lw, z1 if sx < 0 else z0), Vector3(sx * (WIDE / 2.0 - lw / 2.0), y + (lw / 2.0 if y == 0.0 else -lw / 2.0), (z1 if sx < 0 else z0) / 2.0), white)
		for k in range(0, RUN + 1):
			_box(Vector3(lw, HIGH, lw), Vector3(sx * (WIDE / 2.0 - lw / 2.0), HIGH / 2.0, k * CELL + (lw / 2.0 if k == 0 else 0.0)), white)
	for z in [z0 + lw / 2.0, z1 - lw / 2.0]:
		for y in [lw / 2.0, HIGH - lw / 2.0]:
			_box(Vector3(SIDE * CELL + (WIDE if z > z0 + 1.0 else 0.0), lw, lw), Vector3(WIDE / 2.0 + SIDE * CELL / 2.0 - (WIDE / 2.0 if z > z0 + 1.0 else 0.0), y, z), white)
		for k in range(0, SIDE + 1):
			_box(Vector3(lw, HIGH, lw), Vector3(WIDE / 2.0 + k * CELL, HIGH / 2.0, z), white)
	_box(Vector3(lw, HIGH, lw), Vector3(-WIDE / 2.0 + lw / 2.0, HIGH / 2.0, z1 - lw / 2.0), white)
	# the door: a brown leaf in a white frame, hinged on its left (as seen from the corridor), opening into the hall
	door = Node3D.new()
	door.position = Vector3(DOOR_W / 2.0, 0, 0)
	add_child(door)
	_box(Vector3(DOOR_W, DOOR_H, 0.05), Vector3(-DOOR_W / 2.0, DOOR_H / 2.0, 0.0), brown, door)
	for sx in [-lw / 2.0, -DOOR_W + lw / 2.0]:
		_box(Vector3(lw, DOOR_H, 0.07), Vector3(sx, DOOR_H / 2.0, 0), white, door)
	for y in [lw / 2.0, DOOR_H - lw / 2.0, DOOR_H * 0.55]:
		_box(Vector3(DOOR_W, lw, 0.07), Vector3(-DOOR_W / 2.0, y, 0), white, door)
	_box(Vector3(0.09, 0.09, 0.16), Vector3(-DOOR_W + 0.2, 1.05, 0), white, door)   # the handle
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
	# the game's picture over the view: its border's colour to the edges, the picture whole in the middle
	layer = CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	over = Control.new()
	over.set_anchors_preset(Control.PRESET_FULL_RECT)
	over.visible = false
	layer.add_child(over)
	var back := ColorRect.new()
	back.color = Color(0, 0, 0)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	over.add_child(back)
	var pic := TextureRect.new()
	pic.texture = exhibit.picture
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	over.add_child(pic)
	push_label = Label.new()
	push_label.text = "PUSH RIGHT!"
	push_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	push_label.anchor_top = 0.6   # (lower on the screen - owner 2026-12-16: centred at three quarters down)
	push_label.anchor_bottom = 0.9
	push_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	push_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	push_label.add_theme_font_size_override("font_size", 110)
	push_label.add_theme_color_override("font_color", Color(1, 1, 1))
	push_label.add_theme_color_override("font_outline_color", BROWN)
	push_label.add_theme_constant_override("outline_size", 28)
	push_label.visible = false
	layer.add_child(push_label)


# ------------------------------------------------------------------------------------------------ the sequence

func active() -> bool:
	return phase != Phase.OFF and phase != Phase.DONE


func begin() -> void:
	# the start state, the first time: the game run without a window, its keys typed by script
	var state := exhibit.state_file(0)
	if not FileAccess.file_exists(state):
		var root := ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
		var exe := root.path_join("build/retro8.exe")
		if not FileAccess.file_exists(exe): exe = OS.get_executable_path().get_base_dir().path_join("retro8.exe")
		var args := PackedStringArray(["--game=3d_labyrinth_vic20_native", "--headless", "--frames=1700",
			"--userdata=" + exhibit.userdata.path_join("making").replace("/", "\\"), "--savestate=1695:" + state.replace("/", "\\")])
		args.append_array(PackedStringArray(START_KEYS))
		OS.execute(exe.replace("/", "\\"), args)
	if not FileAccess.file_exists(state):
		push_error("the way in: no start state - straight into the hall")
		phase = Phase.DONE
		return
	exhibit.wake()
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
	push_label.visible = false
	prompt = ""
	hall_db = 0.0
	door.rotation.y = 0.0
	exhibit.sleep()
	view_pos = into + Vector3(0, 1.7, 0)
	view_yaw = 0.0


# The game's line and place: [line, x, y, facing], or [] with no state yet.
func _game() -> Array:
	var s := exhibit.state
	if s.size() < 9 or s.decode_u32(0) != 0x53303256: return []
	return [s.decode_u16(4), s[6], s[7], s[8]]


# Once a frame while active. fwd / right: the stick held that way; a: A just pressed; hz: the display's rate.
func step(delta: float, fwd: bool, right: bool, a: bool, hz: float) -> void:
	if not active(): return
	if auto:
		fwd = true
		right = true
		a = true
	t += delta
	frames += 1
	var buttons := 0
	var g := _game()
	var resting: bool = g.size() > 0 and g[0] == 27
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
				_go(Phase.GAME)
		Phase.GAME:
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
				elif press == 0 and rest == 0 and fwd and t > 0.4:
					press = 24
					exhibit.original_pace = steps == 0
			prompt = "Push forward" if resting and steps == 0 and press == 0 else ""
			if at == END_AT and resting:
				_go(Phase.PUSH)
		Phase.PUSH:
			prompt = ""
			push_label.visible = fmod(t, 0.8) < 0.5
			if right and t > 0.3:
				push_label.visible = false
				_go(Phase.TURN)
		Phase.TURN:
			# the picture gives way to the place itself, the view turning right
			over.modulate.a = clampf(1.0 - t / 0.45, 0.0, 1.0)
			view_yaw = lerp_angle(PI / 2.0, 0.0, smoothstep(0.0, 1.0, clampf((t - 0.15) / 1.0, 0.0, 1.0)))
			if t > 1.2:
				over.visible = false
				exhibit.sleep()
				from_z = (RUN + 0.5) * CELL
				to_z = from_z
				_go(Phase.WALK)
		Phase.WALK:
			step_t = minf(1.0, step_t + delta / 0.55)
			var z := lerpf(from_z, to_z, smoothstep(0.0, 1.0, step_t))
			view_pos = to_global(Vector3(0, EYE, z))
			if step_t >= 1.0:
				if cell < RUN and fwd:
					cell += 1
					from_z = to_z
					to_z = (RUN + 0.5 - cell) * CELL
					step_t = 0.0
				elif cell == RUN and a:
					_go(Phase.DOOR)
			prompt = "A: open the door" if cell == RUN and step_t >= 1.0 else "Push forward" if cell == 0 and step_t >= 1.0 else ""
		Phase.DOOR:
			prompt = ""
			var k := smoothstep(0.0, 1.0, clampf(t / 1.1, 0.0, 1.0))
			door.rotation.y = -k * deg_to_rad(105.0)   # (into the hall)
			hall_db = lerpf(-60.0, -8.0, k)
			if t > 1.2:
				from_z = to_z
				_go(Phase.THROUGH)
		Phase.THROUGH:
			var k := smoothstep(0.0, 1.0, clampf(t / 2.6, 0.0, 1.0))
			var a0 := to_global(Vector3(0, EYE, from_z))
			view_pos = a0.lerp(into + Vector3(0, 1.7, 0), k)
			# (the tube's look left behind at the door: gone a metre and a half inside the hall)
			tube_mat.set_shader_parameter("amount", smoothstep(-1.5, 0.3, to_local(view_pos).z))
			hall_db = lerpf(-8.0, 0.0, k)
			if t > 2.6:
				_finish()
	if phase == Phase.WAIT or phase == Phase.GAME or phase == Phase.PUSH or phase == Phase.TURN:
		exhibit.poll()
		exhibit.volume = 255
		exhibit.send_tick(buttons, [0, 0, 0, 0, 0, 0], true, hz)
		exhibit.receive(6500 if phase == Phase.GAME else 0)


func state_text() -> String:
	var g := _game()
	return "the way in: %s   steps %d   the game %s" % [Phase.keys()[phase], steps, str(g)]
