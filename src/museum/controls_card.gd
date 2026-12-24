# THE MUSEUM'S CONTROLS, ONCE (owner 2026-12-22: "when we enter the museum on a fresh save (so not every time it's
# launched), let's give a brief tutorial screen we can dismiss with A ... when we come through the door after 3D Laby,
# let's blur the environment and have the same clean white glyph look for our button names. These should be large and
# clear, and we should be able to skip the screen quickly"): what the museum's own buttons do, on one page over the
# blurred hall (backdrop.gdshader). No walking lesson (owner: "if they can't figure out walking they will NEVER figure
# out Mama Llama!"). Shown by main.gd once the way in is done, until the menu's settings say it was seen
# (museum_menu.gd controls_seen); again from the menu: Options > Controls > Museum controls. Tests: --x=controlscard.
extends Control

const Ui := preload("res://ui.gd")

# [buttons, what they do, a quieter word after it]
const GAMES := [
	["{A}", "Start a game", ""],
	["{X}", "Change a game or an area", ""],
	["{Y}", "About a game", ""],
	["{LEAVE}", "Close a game", "or leave a seat"],
	["{BACK}", "The game's own menu", ""],
	["{R3}", "Change the camera angle", ""],
]
const WALK := [
	["{RT}", "Run", ""],
	["{LT}", "Zoom", ""],
	["{LB}{RB}", "Select a handheld", ""],
	["{Y}", "Play the handheld", ""],
	["{START:G}", "The guide book", ""],
	["{BACK}", "The menu", ""],
]

var is_open := false
var text_scale := 1.0
var vr := false             # in a headset: what its controllers' other buttons are (vr.gd THE HANDS)
var _shown := 0.0
var _since := 0.0
var _held := {}
var _back: ColorRect


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_back = ColorRect.new()
	_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.show_behind_parent = true
	var m := ShaderMaterial.new()
	m.shader = load("res://backdrop.gdshader")
	m.set_shader_parameter("blur", 4.0)
	m.set_shader_parameter("dim", 0.55)
	_back.material = m
	add_child(_back)


func open() -> void:
	is_open = true
	visible = true
	_shown = 0.0
	_since = 0.0
	for n in ["go", "keys"]: _held[n] = true   # (a button still held from the walk is not the answer)
	queue_redraw()


func _process(delta: float) -> void:
	if not is_open: return
	_shown = move_toward(_shown, 1.0, delta / 0.25)
	_since += delta
	queue_redraw()


func close() -> void:
	is_open = false
	visible = false


# The pad (d < 0: none) and the keys, once a frame while it is open. True: dismissed now.
func update(d: int, delta: float) -> bool:
	var go := false
	if d >= 0:
		for b in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_START]: go = go or Input.is_joy_button_pressed(d, b)
	var keys := Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_E) or Input.is_key_pressed(KEY_ESCAPE) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var pressed: bool = (go and not _held.get("go", false)) or (keys and not _held.get("keys", false))
	_held["go"] = go
	_held["keys"] = keys
	if pressed and _since > 0.3:
		close()
		return true
	return false


func _draw() -> void:
	if not is_open: return
	var e := smoothstep(0.0, 1.0, _shown)
	(_back.material as ShaderMaterial).set_shader_parameter("k", e)
	var v := get_viewport_rect().size
	var u := v.y / 1080.0 * (0.85 + 0.15 * text_scale)
	u = minf(u, v.x / 1500.0)   # (a narrow window: both columns still inside it)
	var white := Color(Ui.TEXT, e)
	var dim := Color(Ui.DIM, e)
	var accent := Color(Ui.ACCENT, e)
	var col_w := 610.0 * u
	var left := v.x / 2.0 - col_w - 30.0 * u
	var right := v.x / 2.0 + 60.0 * u
	var top := v.y / 2.0 - 350.0 * u + (1.0 - e) * 14.0 * u
	draw_string(Ui.weight(600), Vector2(left, top), "LLAMASOFT MUSEUM", HORIZONTAL_ALIGNMENT_LEFT, -1, int(17 * u), accent)
	draw_string(Ui.weight(300), Vector2(left - 3.0 * u, top + 74.0 * u), "Controls", HORIZONTAL_ALIGNMENT_LEFT, -1, int(64 * u), white)
	draw_rect(Rect2(left, top + 104.0 * u, 48.0 * u, 2.0 * u), accent)
	var y0 := top + 222.0 * u
	var words := maxf(122.0 * u, Ui.line(self, Vector2.ZERO, 34.0 * u, "{LEAVE}", white, null, 0.0, false) + 18.0 * u)
	for col in 2:
		var x := left if col == 0 else right
		draw_string(Ui.weight(650), Vector2(x, y0 - 52.0 * u), "AT A GAME" if col == 0 else "ON THE WALK", HORIZONTAL_ALIGNMENT_LEFT, -1, int(14 * u), accent)
		var y := y0
		for row in (GAMES if col == 0 else WALK):
			var size := 34.0 * u
			Ui.line(self, Vector2(x, y), size, row[0], white, Ui.weight(500), 2.0 * u)
			var tx := x + (words if col == 0 else 122.0 * u)
			draw_string_outline(Ui.weight(500), Vector2(tx, y + size * 0.36), row[1], HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), int(2.0 * u), Color(0, 0, 0, 0.4 * e))
			draw_string(Ui.weight(500), Vector2(tx, y + size * 0.36), row[1], HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), white)
			if row[2] != "":
				var w := Ui.weight(500).get_string_size(row[1], HORIZONTAL_ALIGNMENT_LEFT, -1, int(size)).x
				draw_string(Ui.weight(400), Vector2(tx + w + 14.0 * u, y + size * 0.36), row[2], HORIZONTAL_ALIGNMENT_LEFT, -1, int(size * 0.62), dim)
			y += 70.0 * u
	if vr: draw_string(Ui.weight(400), Vector2(right, y0 + 70.0 * 6.0 * u + 34.0 * u), "VR controllers: the grips are LB and RB. Menu is START; hold it for BACK.", HORIZONTAL_ALIGNMENT_LEFT, -1, int(23 * u), white)
	# the way on
	var fy := y0 + 70.0 * 6.0 * u + 30.0 * u
	Ui.line(self, Vector2(left, fy), 24.0 * u, "{A:Enter} Continue", Color(Ui.TEXT, e * (0.75 + 0.25 * sin(_since * 3.0))), Ui.weight(500), 2.0 * u)
