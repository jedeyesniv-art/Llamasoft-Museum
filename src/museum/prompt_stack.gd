# THE PROMPTS (owner 2026-12-20: "clean button prompt icons displayed stacked on the bottom left side of the screen.
# A to play, X to edit etc ... reminiscent of modern Zelda titles, a clean font and minimalist icon styles ...
# consistent, elegant and minimal"): what the visitor can do now, bottom left, one button to a row, a title over them.
#
# Everything that tells the visitor a button sets `text` (main.gd: prompt.text = room.prompt): lines, "\n" between -
#   a line with no button first          the title: what is here, or what is happening ("Tempest 2000 is starting...")
#   "{A} Play it", "{L3}{L3} End it"     a row: its buttons (ui.gd line: glyphs, or keys while the keyboard was used
#                                        last; "{A:Space}" names the key), then what they do
#   "{LEAVE} Close"                       a row: the way out of a game the visitor chose (hold Back, L3, L3 twice)
#   a plain line after a row             a note under the rows, quieter
# A notice (main._say: "From above", "A fresh lawn") is the title for a moment, the rows staying. A new set of rows
# fades in; the same rows with new words (a count, a name) change in place.
extends Control

const Ui := preload("res://ui.gd")

var text := "":
	set(t):
		text = t
var notice := ""          # the title for a moment (main._say), until notice_until (s)
var notice_until := 0.0
var _drawn := []
var scale_k := 1.0        # the text's size (the menu's Options; a tall window reads as 1080p)
var bottom := 1.0         # its foot: this part of the view's height (the lawn's HUD under it: higher)

var _shown := ""          # what is drawn
var _a := 0.0             # how much (fading in / out)
var _out := false         # fading out, to show _next
var _next := ""


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


# The last thing used: the keyboard and mouse, or a pad (the prompts show its keys or its buttons).
func _input(e: InputEvent) -> void:
	if e is InputEventMouse and Ui.mouse_played: return   # (a game played with the mouse - the Deck's trackpads: a pad all the same)
	var kb := Ui.keyboard
	if e is InputEventKey or e is InputEventMouseButton: kb = true
	elif e is InputEventMouseMotion and (e as InputEventMouseMotion).relative.length() > 3.0: kb = true
	elif e is InputEventJoypadButton: kb = false
	elif e is InputEventJoypadMotion and absf((e as InputEventJoypadMotion).axis_value) > 0.5: kb = false
	if not kb and (e is InputEventJoypadButton or e is InputEventJoypadMotion): Ui.ps = Ui.playstation(e.device)
	if kb != Ui.keyboard:
		Ui.keyboard = kb
		queue_redraw()


# What is to be shown: the text, the notice its title for now.
func _wanted() -> String:
	if Ui.leave_k > 0.0 and not text.contains("{LEAVE}") and not text.contains("{HOLD_BACK"): return text + ("\n" if text != "" else "") + "{LEAVE} Close"   # (Back held where the prompt has gone)
	if notice == "" or Time.get_ticks_msec() / 1000.0 >= notice_until: return text
	var keep := []
	var rows := false
	for l in text.split("\n"):
		if l.begins_with("{"): rows = true
		if rows: keep.append(l)
	return "\n".join([notice] + keep)


# Its shape: the buttons of each row (the words may change in place).
static func _shape(s: String) -> String:
	var out := ""
	for l in s.split("\n"):
		if not l.begins_with("{"):
			out += "t|"
			continue
		for p in Ui.parse(l):
			if p[0]: out += str(p[1])
		out += "|"
	return out


func _process(delta: float) -> void:
	var want := _wanted()
	if _out:
		_next = want
		_a = move_toward(_a, 0.0, delta / 0.12)
		if _a <= 0.0:
			_out = false
			_shown = _next
	elif want != _shown:
		if want == "" or (_shown != "" and _shape(want) != _shape(_shown)):
			_out = true   # (gone, or other buttons: out, then the new in)
			_next = want
		else:
			if _shown == "": _a = 0.0
			_shown = want
	elif _shown != "":
		_a = move_toward(_a, 1.0, delta / 0.18)
	var looks := [_shown, _a, _out, scale_k, bottom, Ui.leave_k, Ui.keyboard, Ui.ps, get_viewport_rect().size]
	if looks == _drawn: return   # (nothing of it changed: as it is drawn already)
	_drawn = looks
	queue_redraw()


func _draw() -> void:
	if _shown == "" or _a <= 0.0: return
	var u := scale_k
	var vh := get_viewport_rect().size.y
	var lines := _shown.split("\n")
	var e := smoothstep(0.0, 1.0, _a)
	var k := 0.65   # (owner 2026-12-20: "35% smaller and slightly more towards the bottom right corner ... unobtrusive")
	var x := 80.0 * u - (1.0 - e) * 8.0 * u
	# from the foot up: notes, rows, title
	var heights := []
	var kinds := []
	var rows := false
	for l in lines:
		var kd := 0
		if l.begins_with("{"):
			kd = 1
			rows = true
		elif rows: kd = 2
		kinds.append(kd)
		heights.append([40.0, 46.0, 30.0][kd] * k * u)
	var y := vh * bottom - 38.0 * u
	for i in range(lines.size() - 1, -1, -1):
		var mid: float = y - float(heights[i]) / 2.0
		match kinds[i]:
			0: Ui.line(self, Vector2(x, mid), 23.0 * k * u, lines[i], Color(Ui.TEXT, e), Ui.weight(600), 3.0 * u)
			1: Ui.line(self, Vector2(x, mid), 22.0 * k * u, lines[i], Color(Ui.TEXT, e * 0.96), Ui.weight(450), 3.0 * u)
			2: Ui.line(self, Vector2(x, mid), 17.0 * k * u, lines[i], Color(Ui.DIM, e), Ui.weight(400), 3.0 * u)
		y -= float(heights[i])
