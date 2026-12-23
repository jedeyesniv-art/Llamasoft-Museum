# record_session.gd - THE FILMS' RECORDING SESSIONS (owner 2026-12-22: "I should play them myself"): the games of a
# batch one after another, each played by hand and kept as its own pixels, nothing lost - Museum\film\takes\<game>.take
# (its pictures) and .wav (its sound); tools/museum/film_pack.py makes the museum's film of them (film_session.bat).
#   --games=a,b,c   (their retro8 ids)   --all: those with a take already too   --size=1280x960 the game's window
#   --auto=N --hold=left|right: N seconds played by itself, that way held and fire tapped (the Sheep corridor's);
#   --auto=N --still: left alone (the demos); --skip=N: its first N seconds not in the film
#   tests: --auto=N (N seconds played by itself, kept)   --takes=<dir>   --userdata=<dir>
# A card (A starts, X a go without the camera, Y the next game), the game (Back ends it; the clock is not in the film),
# then keep it / again / leave it. A take there already is written over only by a new one kept.
# The game is played at the display's own rate; the film keeps every second (.. nth) picture, near 60 a second. Its time
# is the ticks', not the clock's: a slow moment here is none in the film.
extends Control
const Paths := preload("res://paths.gd")
const Ui := preload("res://ui.gd")
const Exhibit := preload("res://exhibit.gd")
const Main := preload("res://main.gd")
const Room2 := preload("res://room2.gd")
var port := 47820                    # (--port=: tests, several at once)
const LONGEST := 180.0
enum {CARD, WAIT, PLAY, ASK, SAVE, DONE}


# The exhibit with its pictures and sound taken down as they come.
class Taped extends Exhibit:
	var taping := false
	var keep_every := 1
	var ticks := 0
	var of := PackedInt32Array()      # the film's frame -> its picture
	var pics: Array = []              # each picture packed (its task's slot)
	var tasks: Array = []
	var shapes: Array = []            # [w, h, look]: a game can frame its screens differently
	var shape_of := PackedInt32Array()   # each picture's
	var skipped := 0
	var _cur := PackedByteArray()
	var _new := true

	func _show(px: PackedByteArray, w: int, h: int, lk := PackedFloat32Array()) -> void:
		super._show(px, w, h, lk)
		if lk.size() > 0 and w > 0:
			_cur = px
			_new = true
		if not taping or _cur.is_empty(): return
		ticks += 1
		if (ticks - 1) % keep_every != 0: return
		if _cur.size() != px_w * px_h * 4 or lk.size() == 0:   # (something drawn over the game: the picture before stays)
			skipped += 1
		elif _new or pics.is_empty() or shapes[-1][2] != lk:
			_new = false
			if shapes.is_empty() or shapes[-1] != [px_w, px_h, lk]: shapes.append([px_w, px_h, lk])
			shape_of.append(shapes.size() - 1)
			var i := pics.size()
			pics.append(PackedByteArray())
			tasks.append(WorkerThreadPool.add_task(_pack.bind(i, _cur)))
		of.append(maxi(0, pics.size() - 1))

	func _pack(i: int, px: PackedByteArray) -> void:
		var z := px.compress(FileAccess.COMPRESSION_ZSTD)
		_put.call_deferred(i, z)

	func _put(i: int, z: PackedByteArray) -> void:
		pics[i] = z


var games: PackedStringArray
var at := 0
var state := CARD
var all := false
var auto := 0.0
var hold := ""
var still := false
var skip := 0.0
var takes := ""
var userdata := ""
var size_ := ""                       # (as its screen in the museum has it: _size)
var ex: Taped
var practice := false
var view: TextureRect
var playback: AudioStreamGeneratorPlayback
var tape := PackedByteArray()        # the film's sound
var hz := 60.0
var was_down := {}
var hold_off := true                 # a button still down from the card: not the game's
var note := ""
var frames := 0
var began := 0                       # the frame the film starts at (--skip)
var heard := 0                       # bytes of sound taken


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--games="): games = a.substr(8).split(",", false)
		elif a == "--all": all = true
		elif a.begins_with("--auto="): auto = float(a.substr(7))
		elif a.begins_with("--hold="): hold = a.substr(7)
		elif a == "--still": still = true
		elif a.begins_with("--skip="): skip = float(a.substr(7))
		elif a.begins_with("--takes="): takes = a.substr(8)
		elif a.begins_with("--userdata="): userdata = a.substr(11)
		elif a.begins_with("--size="): size_ = a.substr(7)
		elif a.begins_with("--port="): port = int(a.substr(7))
	if takes == "": takes = Paths.at("Museum/film/takes")
	if userdata == "": userdata = Paths.at("userdata/museum/record")
	DirAccess.make_dir_recursive_absolute(takes)
	Ui.setup(Paths.repo())
	hz = DisplayServer.screen_get_refresh_rate()
	if hz < 30.0: hz = 60.0
	view = TextureRect.new()
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.show_behind_parent = true
	add_child(view)
	RenderingServer.set_default_clear_color(Color(0.03, 0.03, 0.035))
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = 48000.0
	gen.buffer_length = 0.5
	var p := AudioStreamPlayer.new()
	p.stream = gen
	add_child(p)
	p.play()
	playback = p.get_stream_playback()
	at = -1
	_next()


func _next() -> void:
	at += 1
	while at < games.size() and not all and FileAccess.file_exists(_take(games[at])): at += 1
	state = CARD if at < games.size() else DONE
	if state == CARD and auto > 0.0: _start(false)


func _take(g: String) -> String:
	return takes.path_join(g + ".take")


func _start(practice_: bool) -> void:
	practice = practice_
	note = ""
	tape = PackedByteArray()
	frames = 0
	heard = 0
	began = 0
	ex = Taped.new(games[at], port, userdata.path_join(games[at]), _size(games[at]), PackedStringArray(["--exhibit-raw=always"]))
	ex.use_raw_look()
	ex.send_sound = true
	ex.keep_every = maxi(1, roundi(hz / 60.0))
	ex.start_process()
	view.texture = ex.picture
	hold_off = true
	state = WAIT


func _stop() -> void:
	view.texture = null
	var crt = ex.crt
	ex.close()
	if crt != null: crt.queue_free()


func _pressed(b: int, key: int) -> bool:   # (gone down since the last look)
	var d := Input.is_key_pressed(key)
	for p in Input.get_connected_joypads(): d = d or Input.is_joy_button_pressed(p, b)
	var first: bool = d and not was_down.get(key, true)
	was_down[key] = d
	return first and auto <= 0.0


func _pad() -> Array:
	var b := 0
	var ax := [0, 0, 0, 0, 0, 0]
	if still: return [b, ax]
	if hold != "":                       # (record.gd's way: fire starts the game too)
		var t := int(frames * 60.0 / hz)
		if (t / 5) % 2 == 0: b |= 1 << JOY_BUTTON_A
		if t > 150: b |= 1 << (JOY_BUTTON_DPAD_LEFT if hold == "left" else JOY_BUTTON_DPAD_RIGHT)
		return [b, ax]
	if auto > 0.0:
		if (frames / 20) % 2 == 0: b |= 1 << JOY_BUTTON_A
		if frames > 240: b |= 1 << (JOY_BUTTON_DPAD_LEFT if (frames / 70) % 2 == 0 else JOY_BUTTON_DPAD_RIGHT)
		return [b, ax]
	var pads := Input.get_connected_joypads()
	if pads.size() > 0:
		for i in 15:
			if i != JOY_BUTTON_BACK and i != JOY_BUTTON_GUIDE and Input.is_joy_button_pressed(pads[0], i): b |= 1 << i
		for a in 6: ax[a] = int(clampf(Input.get_joy_axis(pads[0], a), -1.0, 1.0) * 32767.0)
	for k in [[KEY_UP, JOY_BUTTON_DPAD_UP], [KEY_DOWN, JOY_BUTTON_DPAD_DOWN], [KEY_LEFT, JOY_BUTTON_DPAD_LEFT],
			[KEY_RIGHT, JOY_BUTTON_DPAD_RIGHT], [KEY_SPACE, JOY_BUTTON_A], [KEY_ENTER, JOY_BUTTON_START]]:
		if Input.is_key_pressed(k[0]): b |= 1 << k[1]
	if hold_off:
		if b == 0: hold_off = false
		return [0, ax]
	return [b, ax]


func _process(_d: float) -> void:
	var a := _pressed(JOY_BUTTON_A, KEY_SPACE)
	var x := _pressed(JOY_BUTTON_X, KEY_X)
	var y := _pressed(JOY_BUTTON_Y, KEY_Y)
	var back := _pressed(JOY_BUTTON_BACK, KEY_ESCAPE)
	match state:
		CARD:
			if a: _start(false)
			elif x: _start(true)
			elif y: _next()
			elif back: get_tree().quit()
		WAIT, PLAY: _play(back)
		ASK:
			if a: _save.call_deferred()
			elif x: _start(false)
			elif y: _next()
			if a: state = SAVE
		DONE:
			if a or back or auto > 0.0: get_tree().quit()
	queue_redraw()


func _play(back: bool) -> void:
	ex.poll()
	var pad := _pad()
	ex.send_tick(pad[0], pad[1], true, hz)
	ex.receive(int(700000.0 / hz))
	if state == WAIT:
		if ex.px_w > 0:
			ex.sound.clear()
			ex.taping = not practice and skip <= 0.0
			state = PLAY
			var lead := PackedVector2Array()
			lead.resize(2400)
			playback.push_buffer(lead)
		elif back:
			_stop()
			state = CARD
		return
	frames += 1
	if skip > 0.0 and not ex.taping and not practice:
		ex.sound.clear()
		if frames < skip * hz: return
		ex.taping = true
		began = frames
	var s: PackedByteArray = ex.sound
	# (a game run fast through its loading sends that much more sound at once: the film's sound stays the film's length)
	heard += s.size()
	var over := heard - int(((frames - began) / hz + 0.15) * 48000.0) * 4
	if over > 0:
		over = mini(over, s.size())
		heard -= over
		s = s.slice(over)
		ex.sound.clear()
	if s.size() > 0:
		if not practice: tape.append_array(s)
		var out := PackedVector2Array()
		out.resize(s.size() / 4)
		for i in out.size(): out[i] = Vector2(s.decode_s16(i * 4) / 32768.0, s.decode_s16(i * 4 + 2) / 32768.0)
		playback.push_buffer(out)
		s.clear()
	var secs := (frames - began) / hz
	if back or (not practice and secs >= LONGEST) or (auto > 0.0 and secs >= auto) or ex.lost:
		_stop()
		if practice: state = CARD
		elif auto > 0.0:
			state = SAVE
			_save.call_deferred()
		else: state = ASK


# The take: "LTAK", version 2, pictures a second, frames, pictures, shapes, the frames' pictures, the pictures' shapes,
# each shape (w, h, the look's floats: how many, they), then each picture (its length, its RGBA bytes packed).
func _save() -> void:
	for t in ex.tasks: WorkerThreadPool.wait_for_task_completion(t)
	await get_tree().process_frame       # (the last of them put in their places)
	await get_tree().process_frame
	var g := games[at]
	var f := FileAccess.open(_take(g) + ".new", FileAccess.WRITE)
	f.store_buffer("LTAK".to_ascii_buffer())
	f.store_32(2)
	f.store_float(hz / ex.keep_every)
	for v in [ex.of.size(), ex.pics.size(), ex.shapes.size()]: f.store_32(v)
	f.store_buffer(ex.of.to_byte_array())
	f.store_buffer(ex.shape_of.to_byte_array())
	for sh in ex.shapes:
		for v in [sh[0], sh[1], sh[2].size()]: f.store_32(v)
		f.store_buffer(sh[2].to_byte_array())
	for p in ex.pics:
		f.store_32((p as PackedByteArray).size())
		f.store_buffer(p)
	f.close()
	var snd := AudioStreamWAV.new()
	snd.format = AudioStreamWAV.FORMAT_16_BITS
	snd.stereo = true
	snd.mix_rate = 48000
	snd.data = tape
	snd.save_to_wav(takes.path_join(g + ".wav"))
	DirAccess.rename_absolute(_take(g) + ".new", _take(g))
	print("take: %s  %.1f s, %d frames, %d pictures in %d shapes, %d drawn over, sound %.1f s" % [g, ex.of.size() * ex.keep_every / hz,
		ex.of.size(), ex.pics.size(), ex.shapes.size(), ex.skipped, tape.size() / 192000.0])
	_next()


# The game's window as its screen in the museum has it: the big wall's 1280 x 960, the others' 960 x 720.
func _size(g: String) -> String:
	if size_ != "": return size_
	return "1280x960" if Main.WALL_GAMES.any(func(e): return e[2] == g) else "960x720"


func _name(g: String) -> String:
	var lists := [Main.WALL_GAMES, Main.ROOM, Room2.GAMES, Room2.DEMOS]
	lists.append_array(Main.VERSIONS.values())
	for l in lists.slice(0, 1) + lists.slice(4) + lists.slice(1, 4):   # (the ones that name the machine first)
		for e in l:
			if e[2] == g: return e[1]
	return g


func _draw() -> void:
	var u := size.y / 1080.0
	var l := size.x * 0.5 - 520.0 * u
	var bold := Ui.weight(700)
	var text := func(y: float, s: String, px: float, c: Color, font: Font = Ui.weight(400)) -> void:
		draw_string(font, Vector2(l, y * u), s, HORIZONTAL_ALIGNMENT_LEFT, 1040.0 * u, int(px * u), c)
	var row := func(y: float, s: String) -> void: Ui.line(self, Vector2(l, y * u), 40.0 * u, s)
	match state:
		CARD:
			text.call(300, "FILM %d OF %d" % [at + 1, games.size()], 28, Ui.ACCENT, bold)
			text.call(390, _name(games[at]), 64, Ui.TEXT, bold)
			text.call(460, "About a minute, its best side early. No need to die or to get back to the title.", 26, Ui.DIM)
			row.call(560, "{A:Space} Film it")
			row.call(630, "{X:X} Practise first")
			row.call(700, "{Y:Y} Next game")
			row.call(770, "{BACK:Esc} Stop for now")
		WAIT: text.call(540, "Starting ...", 34, Ui.DIM)
		PLAY:
			var t := int(frames / hz)
			var s := "practice" if practice else "%d:%02d" % [t / 60, t % 60]
			draw_string(bold, Vector2(24.0 * u, 48.0 * u), s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(30 * u), Ui.DIM if practice or t < 60 else Ui.ACCENT)
			Ui.line(self, Vector2(24.0 * u, size.y - 48.0 * u), 26.0 * u, "{BACK:Esc} End", Ui.DIM)
		ASK:
			text.call(300, _name(games[at]), 48, Ui.TEXT, bold)
			text.call(380, "%d seconds filmed." % int(frames / hz), 30, Ui.DIM)
			row.call(500, "{A:Space} Keep it")
			row.call(570, "{X:X} Film it again")
			row.call(640, "{Y:Y} Leave it")
		SAVE: text.call(540, "Keeping it ...", 34, Ui.DIM)
		DONE:
			text.call(480, "That's all of this batch. Thank you!", 48, Ui.TEXT, bold)
			row.call(580, "{A:Space} Close")
