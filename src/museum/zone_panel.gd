extends Control
# THE TEMPEST ZONE'S LIGHTSYNTH PANEL (owner 2026-12-18: "a small GUI when we access it with clean and functional
# design. This should allow us to access all areas of the VLMs. We should also have a setting to return the room to
# default, or to save and use our settings. The GUI should be able to be hidden and shown again inside the VLM mode
# without leaving it."). X on the plain opens the mode (host.gd synth) with this card at the bottom left:
#   THE VLM     every effect at a touch (its ten banks of nine, the hidden Jaguar bank the tenth), auto change (off, a
#               timer, with the music), what auto change picks, the music's level into it
#   VLM-2       every effect (its numbers in rows of ten), auto change (off, its own with the music, a timer), beat
#               detection
#   THE ROOM    the dome's brightness, the light show (zone_rave.gd) and its dry ice, lasers and spotlights each on
#               or off, SAVE (the room opens like this from now on: <museum's folder>\tempest_zone.cfg), RESET (the
#               museum's own look again)
#   MUSIC       (owner 2026-12-19) every game's music as albums, then an album's tracks (music.gd / music_menu.gd:
#               read out of the games live) - A plays it here and the lightsynths follow it; the last row: the music
#               silent, the lightsynths and the show on THE PC'S OWN SOUND. Left / B: back out of an album.
# LB / RB the tabs (the dome shows that lightsynth while its tab is up), the d-pad moves, A chooses, Y an effect at
# random, the LEFT STICK PLAYS the lightsynth all the while, the right stick looks round; X hides the card and shows
# it again (hidden: the d-pad steps the effects as the lightsynth's own pad does); B is done.
# Keys: arrows, Enter / Space, R random, PgUp / PgDn the tabs, F hide / show, Backspace done, WASD the stick.
# What is changed reaches vlm.exe / vlm2.exe as commands (exhibit.gd command(); src/exhibit_link.h Command) and is
# the room's until the visitor leaves the Zone - unless saved.

const Ui := preload("res://ui.gd")
const MusicMenu := preload("res://music_menu.gd")
const Starter := preload("res://starter.gd")
const Vlm2Hands := preload("res://vlm2_hands.gd")
const TAB_NAMES := {"vlm": "THE VLM", "vlm2": "VLM-2", "neon": "NEON", "room": "THE ROOM", "music": "MUSIC"}
const WHICH := {"vlm": 0, "vlm2": 1, "neon": 2}   # (a lightsynth's tab: its number for the host)
const LIST_ROW := 30.0              # the music list: a row's height (x the panel's unit)
# (src/lightsynth/vlm_fx.cpp kNames: the collection's own names for the VLM's effects)
const VLM_NAMES := [
	["Pink Star Mandala", "Blue Flower Wheel", "Jewelled Kaleidoscope", "Violet Starburst", "Cyan Diamond Rings", "Golden Lattice", "Orange Bloom", "Green Fireflies", "Ember Pentagram"],
	["Purple Star Blades", "Spark Scatter", "Red Moth", "Blue Lotus Pool", "Pink Sunwheel", "Neon Horizon", "Teal Star Lattice", "Lime Hexagram", "Octagon Ring"],
	["Spinning Star", "Colour Bars", "Shattered Rainbow", "Rainbow Frames", "Melting Spectrum", "Light Beam", "Blue Whirlpool", "Psychedelic Vortex", "Flower Power Swirl"],
	["Green Pulse Tunnel", "Confetti Cloud", "Rainbow Nautilus", "Comet Streak", "Paint Splash", "Blue Spider Web", "Magenta Pinwheel", "Blue Petal Cross", "Pink Tidal Smear"],
	["Ice Fountain", "Fire Fern", "Rainbow Wheel", "Pink Pentacle", "Wave Strata", "Teal Starburst Grid", "Golden Arch", "Blue Cascade", "Spectrum Curtain"],
	["Butterfly Dots", "Dot Wings", "Dot Globe", "Sunflower", "Mirror Twins", "Yellow Propeller", "Coral Kaleidoscope", "Spiral Galaxy", "Sun Swirl"],
	["Fountain Glow", "Twisting Ribbon", "Rose Cross", "Dot Whirlwind", "Phoenix Wings", "Fire Cross", "Rising Streams", "Blue Pinwheel", "Golden Quartet"],
	["Amethyst Fronds", "Sunflower Rays", "Neon Eye", "Dust Storm", "Spirograph Rings", "Pink Mosaic", "Lace Wings", "Pinwheel Knot", "Cyan Knotwork"],
	["Stardust", "Night Lattice", "Ghost Mandala", "Ghost Web", "Deep Night", "Midnight", "Violet X", "Faint Dust", "Shard Mirror"],
	["Jaguar Rings", "Jaguar Sparks", "Jaguar Prism", "Jaguar Aurora", "Jaguar Flare", "Jaguar Shards", "Rainbow Jaguar", "Jaguar Web", "Jaguar Radar"],
]
const HINT_SECONDS := 5.0

var host: Node                      # the room's desk: room4.gd (the Tempest Zone, its own), or a synth_desk.gd
var kinds: Array = []               # the tabs, as the host names them: "vlm", "vlm2", "neon", "room", "music"
var main: Node
var on := false                     # the mode is on (host.synth)
var shown := true                   # the card is on screen
var ease_k := 0.0
var tab := 0
var row := 0                        # the row chosen: 0 the grid (tabs 0, 1), then the settings
var gx := 0
var gy := 0
var pad := -1
var hint_t := 0.0                   # (hidden: the hint's seconds left)
var note := ""
var note_t := 0.0
var _held := {}
var _next := {}
var menu: RefCounted                # the MUSIC tab's list (music_menu.gd)


func setup(host_: Node) -> void:
	host = host_
	kinds = host.panel_tabs()
	main = host.main
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	menu = MusicMenu.new()
	menu.box = host.box
	if not Starter.small: menu.extras = [["pc", "The PC's sound  (no music here)"]]   # (Android lets no program hear another)


func open(first_tab: int) -> void:
	on = true
	shown = true
	visible = true
	for n in ["x", "a", "b", "y", "lb", "rb", "up", "down", "left", "right"]: _held[n] = true   # (X opened it: not a press here)
	_go_tab(first_tab)


func close() -> void:
	on = false


# ------------------------------------------------------------------------------------------------- the rows

func _kind() -> String:
	return kinds[tab] if tab >= 0 and tab < kinds.size() else ""


func _is_synth() -> bool:          # a lightsynth's tab: a grid of its effects, then its settings
	return WHICH.has(_kind())


# The settings under the grid: [key, its name, the values, their names] or ["!save" / "!reset", its words].
func _rows() -> Array:
	if _absent(): return []   # (not brought: nothing to set - the head says what to do)
	var look: Dictionary = host.look
	var kind := _kind()
	var foot := [] if kinds.has("room") else [["!save", "Save this as the room's look"], ["!reset", "Reset the room to its default"]]
	if kind == "neon": return host.tab_rows("neon") + foot
	if kind == "vlm":
		var r := [["vlm_auto", "Auto change", [0, 15, 30, 60, 120, 9999], ["Off", "Every 15 s", "Every 30 s", "Every minute", "Every 2 minutes", "With the music (32 beats)"]]]
		if int(look.vlm_auto) != 0: r.append(["vlm_order", "Auto change picks", [0, 1], ["At random", "The next one"]])
		var gains := []
		var gain_names := []
		for g in range(25, 425, 25):
			gains.append(g)
			gain_names.append("%.2f" % (g / 100.0))
		r.append(["vlm_gain", "Music level into the VLM", gains, gain_names])
		return r + foot
	if kind == "vlm2":
		var r := [["vlm2_auto", "Auto change", [0, 1, 2], ["Off", "With the music (its own)", "On a timer"]]]
		if int(look.vlm2_auto) == 2:
			var secs := []
			var sec_names := []
			for s in range(10, 610, 10):
				secs.append(s)
				sec_names.append("%d s" % s)
			r.append(["vlm2_seconds", "Change every", secs, sec_names])
			r.append(["vlm2_order", "The timer picks", [0, 1], ["At random", "The next one"]])
		r.append(["vlm2_beat", "Beat detection", [0, 1, 2], ["Off", "RAQ 1", "RAQ 2"]])
		return r + foot
	if kind == "music": return []
	return host.tab_rows("room") + [["!save", "Save this as the room's look"], ["!reset", "Reset the room to its default"]]


func _grid() -> Vector2i:      # columns, rows (0, 0: no grid)
	if _absent(): return Vector2i(1, 0)
	match _kind():
		"vlm": return Vector2i(9, 10)
		"vlm2": return Vector2i(10, int(ceil(host.vlm2_count / 10.0))) if host.vlm2_count > 0 else Vector2i(10, 0)
		"neon": return Vector2i(16, int(ceil(host.neon_count / 16.0))) if host.neon_count > 0 else Vector2i(16, 0)   # (Neon's own grid: 16 slots a bank)
	return Vector2i.ZERO


func _cells() -> int:
	match _kind():
		"vlm": return 90
		"vlm2": return int(host.vlm2_count)
		"neon": return int(host.neon_count)
	return 0


func _now() -> int:            # the effect on now, as a cell (-1: not known yet)
	match _kind():
		"vlm": return host.vlm_now()
		"vlm2": return host.vlm2_now()
		"neon": return host.neon_now()
	return -1


func _cell_name(c: int) -> String:
	if c < 0: return "..."
	if _kind() == "vlm": return "%d-%d   %s" % [c / 9 + 1, c % 9 + 1, VLM_NAMES[c / 9][c % 9]]
	if _kind() == "neon": return "Preset %d   bank %d, slot %d" % [c + 1, c / 16 + 1, c % 16 + 1]
	return "Effect %d" % c


func _go_tab(t: int) -> void:
	tab = posmod(t, kinds.size())
	var g := _grid()
	row = 1 if _is_synth() and g.y == 0 else 0   # (no grid yet - VLM-2 starting: the first setting)
	var c := _now()
	if g.x > 0 and c >= 0:
		gx = c % g.x
		gy = c / g.x
	else:
		gx = 0
		gy = 0
	if _kind() == "music":
		var playing: Array = host.music_now()
		if int(host.look.music) == 0: menu.show_track(playing[0], int(playing[1]))
	host.synth_show(int(WHICH.get(_kind(), 9)))


# The card hidden, LB / RB: the next lightsynth's tab (none other: nothing).
func _next_synth(step_: int) -> void:
	for k in range(1, kinds.size()):
		var t := posmod(tab + step_ * k, kinds.size())
		if WHICH.has(kinds[t]):
			_go_tab(t)
			return


func _say(text: String) -> void:
	note = text
	note_t = 3.0


# ------------------------------------------------------------------------------------------------- the pad

# A button pressed now (held: again after 0.4 s, then ten a second, when `repeat`).
func _hit(name: String, held: bool, repeat := false) -> bool:
	var now := Time.get_ticks_msec() / 1000.0
	var was: bool = _held.get(name, false)
	_held[name] = held
	if held and not was:
		_next[name] = now + 0.4
		return true
	if repeat and held and now >= float(_next.get(name, 0.0)):
		_next[name] = now + 0.1
		return true
	return false


# Each frame while the mode is on (main.gd _synth_pad): the pad d (-1: none) and the keys. Returns false when the
# visitor is done (B).
func step(d: int) -> bool:
	pad = d
	var jb := func(b: int) -> bool: return d >= 0 and Input.is_joy_button_pressed(d, b)
	var key := func(k: int) -> bool: return Input.is_key_pressed(k)
	if _hit("b", jb.call(JOY_BUTTON_B) or key.call(KEY_BACKSPACE)):
		if not (shown and _kind() == "music" and menu.back()): return false   # (in an album: back to the albums first)
	if _hit("x", jb.call(JOY_BUTTON_X) or key.call(KEY_F)):
		shown = not shown
		hint_t = HINT_SECONDS
	var whole: bool = "full_pad" in host and host.full_pad and not shown   # (Neon, the card hidden: the whole pad is its)
	if _hit("lb", jb.call(JOY_BUTTON_LEFT_SHOULDER) or key.call(KEY_PAGEUP)) and not whole:
		if shown: _go_tab(tab - 1)
		else: _next_synth(-1)
	if _hit("rb", jb.call(JOY_BUTTON_RIGHT_SHOULDER) or key.call(KEY_PAGEDOWN)) and not whole:
		if shown: _go_tab(tab + 1)
		else: _next_synth(1)
	var up: bool = jb.call(JOY_BUTTON_DPAD_UP) or key.call(KEY_UP)
	var down: bool = jb.call(JOY_BUTTON_DPAD_DOWN) or key.call(KEY_DOWN)
	var left: bool = jb.call(JOY_BUTTON_DPAD_LEFT) or key.call(KEY_LEFT)
	var right: bool = jb.call(JOY_BUTTON_DPAD_RIGHT) or key.call(KEY_RIGHT)
	var y: bool = jb.call(JOY_BUTTON_Y) or key.call(KEY_R)
	var stick := Vector2.ZERO
	if d >= 0: stick = Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), Input.get_joy_axis(d, JOY_AXIS_LEFT_Y))
	if key.call(KEY_W): stick.y -= 1
	if key.call(KEY_S): stick.y += 1
	if key.call(KEY_A): stick.x -= 1
	if key.call(KEY_D): stick.x += 1
	stick = stick.limit_length(1.0)
	var buttons := 0
	if shown:
		if _hit("up", up, true): move(0, -1)
		if _hit("down", down, true): move(0, 1)
		if _hit("left", left, true): move(-1, 0)
		if _hit("right", right, true): move(1, 0)
		if _hit("a", jb.call(JOY_BUTTON_A) or key.call(KEY_ENTER) or key.call(KEY_SPACE)): choose()
		if _hit("y", y): random()
	else:   # (the card hidden: the d-pad and Y are the lightsynth's own - vlm_menu.cpp / vlm2_menu.cpp)
		for b in [[up, JOY_BUTTON_DPAD_UP], [down, JOY_BUTTON_DPAD_DOWN], [left, JOY_BUTTON_DPAD_LEFT], [right, JOY_BUTTON_DPAD_RIGHT], [y, JOY_BUTTON_Y]]:
			if b[0]: buttons |= 1 << int(b[1])
		for n in ["up", "down", "left", "right", "a", "y"]: _held[n] = true   # (shown again with one held: no step from it)
		if whole and d >= 0:   # (every button but X, B, Back, Start and the sticks' clicks; the triggers too)
			for b in [JOY_BUTTON_A, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
				if Input.is_joy_button_pressed(d, b): buttons |= 1 << b
			host.synth_pad = [buttons, [int(stick.x * 32767.0), int(stick.y * 32767.0), 0, 0,
				int(Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT) * 32767.0), int(Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT) * 32767.0)]]
			return true
	var pull: Array = Vlm2Hands.axes(d) if host.vlm2_plays() else [0, 0]   # (VLM-2's hold and freeze, the card up or not)
	host.synth_pad = [buttons, [int(stick.x * 32767.0), int(stick.y * 32767.0), 0, 0, pull[0], pull[1]]]
	return true


# The d-pad: in the grid from cell to cell (off its top: nothing; off its foot: to the settings); in the settings up
# and down the rows, left and right a setting's value.
func move(dx: int, dy: int) -> void:
	if _kind() == "music":   # (the music list: up and down it, left out of an album, right into one)
		if dy != 0: menu.move(dy)
		elif dx < 0: menu.back()
		elif menu.at_album < 0: _music_choose()
		return
	var g := _grid()
	var rows := _rows()
	var has_grid := g.x > 0 and g.y > 0
	if row == 0 and has_grid:
		if dx != 0: gx = clampi(posmod(gx + dx, g.x), 0, maxi(0, mini(g.x, _cells() - gy * g.x) - 1))
		if dy != 0:
			var ny := gy + dy
			if ny < 0: return
			if ny >= g.y:
				row = 1
				return
			if ny * g.x + gx >= _cells(): gx = _cells() - 1 - ny * g.x   # (the last row, short)
			gy = ny
		return
	var i := row - 1 if _is_synth() else row
	if dy != 0:
		var ni := i + dy
		if ni < 0:
			if has_grid: row = 0
			return
		if ni >= rows.size(): return
		row = ni + (1 if _is_synth() else 0)
		return
	if dx != 0 and i >= 0 and i < rows.size() and not (rows[i][0] as String).begins_with("!"):
		var r: Array = rows[i]
		var values: Array = r[2]
		var at := values.find(int(host.look[r[0]]))
		if at < 0: at = 0
		var to := clampi(at + dx, 0, values.size() - 1)
		if to != at: host.look_set(r[0], values[to])


# A: the grid's cell becomes the effect; SAVE and RESET do what they say.
# The tab's lightsynth not on this PC (have.gd: its files not brought) - greyed: A opens the Game Files folder.
func _absent() -> bool:
	var k := _kind()
	return WHICH.has(k) and host.main.have != null and not host.main.have.ready(k)


func choose() -> void:
	if _absent():
		host.main.have.open_files()
		_say("Add your copy to the Game Files folder")
		return
	if _kind() == "music":
		_music_choose()
		return
	var g := _grid()
	if row == 0 and g.x > 0 and g.y > 0:
		var c := gy * g.x + gx
		if c < _cells(): host.pick(int(WHICH[_kind()]), c)
		return
	var rows := _rows()
	var i := row - 1 if _is_synth() else row
	if i < 0 or i >= rows.size(): return
	match rows[i][0]:
		"!save":
			host.look_save()
			_say("Saved: the room opens like this from now on")
		"!reset":
			host.look_reset()
			_say("The room is the museum's own again")
		_: move(1, 0)


func _music_choose() -> void:
	var c: Array = menu.choose()
	if c.size() == 2: host.music_pick(c[0], int(c[1]))
	elif c.size() == 1 and c[0] == "pc":
		host.music_pc()
		_say("The lightsynths follow whatever the PC plays")


func random() -> void:
	if _kind() == "music":
		host.music_random()
		var playing: Array = [str(host.look.album), int(host.look.track)]
		menu.show_track(playing[0], playing[1])
	else: host.synth_random()


# ------------------------------------------------------------------------------------------------- drawn

func _process(delta: float) -> void:
	ease_k = move_toward(ease_k, 1.0 if on and shown else 0.0, delta * 5.0)
	hint_t = maxf(0.0, hint_t - delta)
	note_t = maxf(0.0, note_t - delta)
	if not on and ease_k <= 0.0: visible = false
	if visible:
		# (the effect changed by itself - auto change, Y - while the grid is not being moved in: the cursor goes with it)
		queue_redraw()


# Hidden: for a moment, how to get it back - the museum's prompts (prompt_stack.gd; main.gd shows it), not drawn here.
func hidden_prompt() -> String:
	return "{X} Show the panel\n{B:Backspace} Done\n{DPAD} Effects\n{STICK} Play it" + ("\n" + Vlm2Hands.ROWS if host.vlm2_plays() else "") if on and not shown and hint_t > 0.0 else ""


func _draw() -> void:
	var view := get_viewport_rect().size
	var text_pct: float = main.menu.text_pct if main.menu != null and "text_pct" in main.menu else 100.0
	var u := view.y / 1080.0 * (0.85 + 0.15 * text_pct / 100.0) * Ui.big
	var ps := Ui.playstation(pad)
	if ease_k <= 0.001: return
	var e := 1.0 - pow(1.0 - ease_k, 3.0)
	var white := Color(Ui.TEXT, e)
	var dim := Color(Ui.DIM, e)
	var faint := Color(Ui.FAINT, e)
	var accent := Color(Ui.ACCENT, e)
	var g := _grid()
	var rows := _rows()
	var has_grid := g.x > 0
	var w := 548.0 * u
	var inset := 28.0 * u
	var cell_h := minf(24.0 * u, 250.0 * u / maxf(1.0, g.y))
	var grid_h := (cell_h * maxi(g.y, 1) + 22.0 * u) if has_grid else 0.0
	var row_h := 36.0 * u
	var kind := _kind()
	var list_h := (MusicMenu.SHOWN * LIST_ROW * u + 8.0 * u) if kind == "music" else 0.0
	var h := 62.0 * u + 52.0 * u + grid_h + list_h + rows.size() * row_h + 64.0 * u
	var x0 := 40.0 * u - (1.0 - e) * 36.0 * u
	var y0 := view.y - h - 44.0 * u
	var card := StyleBoxFlat.new()
	card.bg_color = Color(0.02, 0.02, 0.035, 0.84 * e)
	card.border_color = Color(1, 1, 1, 0.07 * e)
	card.set_border_width_all(maxi(1, int(u)))
	card.set_corner_radius_all(int(14.0 * u))
	draw_style_box(card, Rect2(x0, y0, w, h))
	# the tabs
	var tx := x0 + inset
	var ty := y0 + 40.0 * u
	for i in kinds.size():
		var f := Ui.weight(650 if i == tab else 450)
		var fs := int(15.0 * u)
		var tname: String = TAB_NAMES.get(kinds[i], "")
		var tw := f.get_string_size(tname, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, Vector2(tx, ty), tname, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, white if i == tab else faint)
		if i == tab: draw_rect(Rect2(tx, ty + 8.0 * u, tw, 2.0 * u), accent)
		tx += tw + 30.0 * u
	if pad >= 0:
		var gw := 84.0 * u
		var gx0 := x0 + w - inset - gw
		gx0 += Ui.glyph(self, Vector2(gx0, ty - 5.0 * u), 15.0 * u, "lb", ps, faint) + 8.0 * u
		Ui.glyph(self, Vector2(gx0, ty - 5.0 * u), 15.0 * u, "rb", ps, faint)
	# the head: what is on now; beside it, what A would choose
	var hy := y0 + 62.0 * u + 30.0 * u
	var now := _now()
	if kind == "room":
		draw_string(Ui.weight(300), Vector2(x0 + inset, hy), host.room_title, HORIZONTAL_ALIGNMENT_LEFT, -1, int(28.0 * u), white)
		var state := "the museum's own look"
		if host.look_dirty(): state = "changed - not saved"
		elif host.look_is_saved: state = "your look, saved"
		var sw := Ui.weight(450).get_string_size(state, HORIZONTAL_ALIGNMENT_LEFT, -1, int(15.0 * u)).x
		draw_string(Ui.weight(450), Vector2(x0 + w - inset - sw, hy - 3.0 * u), state, HORIZONTAL_ALIGNMENT_LEFT, -1, int(15.0 * u), accent if host.look_dirty() else dim)
	elif kind == "music":
		var names: Array = host.music_title()
		var aw := Ui.weight(450).get_string_size(names[0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(15.0 * u)).x
		draw_string(Ui.weight(300), Vector2(x0 + inset, hy), names[1], HORIZONTAL_ALIGNMENT_LEFT, w - inset * 2.0 - aw - 16.0 * u, int(26.0 * u), white)
		draw_string(Ui.weight(450), Vector2(x0 + w - inset - aw, hy - 3.0 * u), names[0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(15.0 * u), dim)
	elif _absent():   # (not brought: out of order - A, the Game Files folder)
		draw_string(Ui.weight(300), Vector2(x0 + inset, hy), "Out of order", HORIZONTAL_ALIGNMENT_LEFT, w - inset * 2.0, int(28.0 * u), dim)
		draw_string(Ui.weight(450), Vector2(x0 + inset, hy + 34.0 * u), "Add your copy to the Game Files folder - A opens it", HORIZONTAL_ALIGNMENT_LEFT, w - inset * 2.0, int(15.0 * u), dim)
	else:
		draw_string(Ui.weight(300), Vector2(x0 + inset, hy), _cell_name(now) if (kind == "vlm" or _cells() > 0) else "%s is starting..." % ("Neon" if kind == "neon" else "VLM-2"), HORIZONTAL_ALIGNMENT_LEFT, w - inset * 2.0, int(28.0 * u), white)
	if kind == "vlm2" and _cells() > 0:   # (its triggers, lit while they are on)
		var hands := host.vlm2_hands_on() as int
		var hx := x0 + w - inset
		for r in [["{RT:H} Hold", 1], ["{LT:Q} Freeze", 2]]:
			hx -= Ui.line(self, Vector2.ZERO, 14.0 * u, r[0], dim, null, 0.0, false)
			Ui.line(self, Vector2(hx, hy - 8.0 * u), 14.0 * u, r[0], accent if hands > 0 and hands & int(r[1]) else dim)
			hx -= 18.0 * u
	var y := y0 + 62.0 * u + 52.0 * u
	# the grid: every effect a cell - the one on filled, the cursor ringed
	if has_grid and g.y > 0:
		var label_w := 30.0 * u
		var cw := (w - inset * 2.0 - label_w) / g.x
		var gx0 := x0 + inset + label_w
		for cy in g.y:
			var lab := str(cy * 10) if kind == "vlm2" else str(cy + 1)
			draw_string(Ui.weight(450), Vector2(x0 + inset, y + cy * cell_h + cell_h * 0.72), lab, HORIZONTAL_ALIGNMENT_LEFT, -1, int(minf(12.0 * u, cell_h * 0.62)), faint)
			for cx in g.x:
				var c := cy * g.x + cx
				if c >= _cells(): continue
				var r := Rect2(gx0 + cx * cw + 2.0 * u, y + cy * cell_h + 2.0 * u, cw - 4.0 * u, cell_h - 4.0 * u)
				var sb := StyleBoxFlat.new()
				sb.set_corner_radius_all(int(minf(4.0 * u, r.size.y * 0.4)))
				sb.bg_color = accent if c == now else Color(1, 1, 1, 0.075 * e)
				if row == 0 and cx == gx and cy == gy:
					sb.border_color = white
					sb.set_border_width_all(maxi(2, int(2.0 * u)))
					if c != now: sb.bg_color = Color(1, 1, 1, 0.2 * e)
				draw_style_box(sb, r)
		y += cell_h * g.y + 4.0 * u
		var c_at := gy * g.x + gx
		if row == 0 and c_at != now and c_at < _cells():   # (what A would choose)
			var hx := x0 + inset + label_w
			if pad >= 0: hx += Ui.glyph(self, Vector2(hx, y + 9.0 * u), 13.0 * u, "a", ps, dim) + 8.0 * u
			draw_string(Ui.weight(450), Vector2(hx, y + 13.5 * u), _cell_name(c_at), HORIZONTAL_ALIGNMENT_LEFT, -1, int(13.0 * u), dim)
		y += 18.0 * u
	# the music: albums, then an album's tracks
	if kind == "music":
		var playing: Array = host.music_now()
		menu.draw(self, Rect2(x0 + inset, y, w - inset * 2.0 - 16.0 * u, MusicMenu.SHOWN * LIST_ROW * u), u, e, playing[0], int(playing[1]), "pc" if int(host.look.music) == 1 else "")
		y += list_h
	# the settings
	for i in rows.size():
		var r: Array = rows[i]
		var sel := (row - 1 if _is_synth() else row) == i and not (_is_synth() and row == 0 and g.y > 0)
		var f := Ui.weight(600 if sel else 420)
		var fs := int(17.0 * u)
		var by := y + i * row_h + 24.0 * u
		if sel: draw_rect(Rect2(x0 + inset - 12.0 * u, by - 15.0 * u, 3.0 * u, 20.0 * u), accent)
		draw_string(f, Vector2(x0 + inset, by), r[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, white if sel else dim)
		if (r[0] as String).begins_with("!"):
			if sel and pad >= 0: Ui.glyph(self, Vector2(x0 + w - inset - 22.0 * u, by - 6.0 * u), 16.0 * u, "a", ps, dim)
			continue
		var values: Array = r[2]
		var at := values.find(int(host.look[r[0]]))
		var name: String = r[3][at] if at >= 0 else str(host.look[r[0]])
		var vw := f.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var right := x0 + w - inset - (16.0 * u if sel else 0.0)
		draw_string(f, Vector2(right - vw, by), name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, white if sel else dim)
		if sel:
			var ay := by - 6.0 * u
			var k := 5.0 * u
			if at > 0: draw_polyline(PackedVector2Array([Vector2(right - vw - 12.0 * u, ay - k), Vector2(right - vw - 12.0 * u - k, ay), Vector2(right - vw - 12.0 * u, ay + k)]), accent, 2.0 * u, true)
			if at < values.size() - 1: draw_polyline(PackedVector2Array([Vector2(right + 8.0 * u, ay - k), Vector2(right + 8.0 * u + k, ay), Vector2(right + 8.0 * u, ay + k)]), accent, 2.0 * u, true)
	# the foot: a note, or the buttons
	var fy := y0 + h - 30.0 * u
	draw_rect(Rect2(x0 + inset, fy - 24.0 * u, w - inset * 2.0, maxf(1.0, u)), Color(1, 1, 1, 0.07 * e))
	if note_t > 0.0:
		draw_string(Ui.weight(500), Vector2(x0 + inset, fy + 5.0 * u), note, HORIZONTAL_ALIGNMENT_LEFT, -1, int(15.0 * u), Color(accent, e * minf(1.0, note_t)))
	elif pad >= 0:
		var back := "Albums" if kind == "music" and menu.at_album >= 0 else "Done"
		Ui.hints(self, Vector2(x0 + inset, fy), 13.5 * u, ["a", "Play" if kind == "music" and menu.at_album >= 0 else "Choose", "y", "Random", "stick", "Play it"] + ["x", "Hide", "b", back], ps, dim)
	else:
		var keys := "Enter: choose    R: random    WASD: play it    F: hide    Backspace: done"
		if kind == "music": keys = "Enter: play    Left: albums    R: random    F: hide    Backspace: back" if menu.at_album >= 0 else "Enter: open    R: random    F: hide    Backspace: done"
		draw_string(Ui.weight(450), Vector2(x0 + inset, fy + 5.0 * u), keys, HORIZONTAL_ALIGNMENT_LEFT, -1, int(13.5 * u), dim)
