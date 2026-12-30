# HEART OF NEON ON THE THEATRE'S SCREEN (2026-12-30: the film about Jeff Minter, by Paul Docherty; its composer asked
# whether the museum could have it): the trailer, which comes with the museum (Museum\films), and the film itself for a
# visitor who has it - dropped in Game Files\Films, any name (or anywhere in Game Files, if its name says what it is).
# build\filmbox.exe (src/filmbox) reads and sounds it; this starts it, tells it what the pad says, and draws the bar at the
# foot of the view. The room (room8.gd) gives it the theatre's screen and its tab on the glass panel.
#   what               "" nothing, "trailer", "film"
#   begin(which)       starts it (the film where it was left)      stop()
#   step(delta, buttons, axes, mine) -> bool     each frame; false: it is over, or can't be played (`why`)
# THE PAD: A pause; left / right 10 seconds, LB / RB a minute (held: on and on); X the next sound track (the film has its
# commentaries), Y the next subtitles; up / down the volume.
extends CanvasLayer

const Exhibit := preload("res://exhibit.gd")
const Have := preload("res://have.gd")
const Paths := preload("res://paths.gd")
const Ui := preload("res://ui.gd")

const TRAILER := "Museum/films/Heart of Neon - trailer.mp4"
const KINDS := ["mkv", "mp4", "m4v", "mov", "avi", "webm"]
const FILM_SITE := "https://www.heartofneon.com/"
const ALBUM_SITE := "https://tonylongworth.bandcamp.com/album/heart-of-neon-original-film-soundtrack"
const START_MOST := 25.0             # (its first picture by then, or it can't be played)
const END_REST := 1.5                # its last picture stays this long
const SHOWN := 4.0                   # the bar, after a press

var main: Node
var what := ""
var exhibit: Exhibit
var info := {}                       # what filmbox says of it: at, long, paused, ended, ready, audio, subs
var tracks: Array[String] = []
var subtitles: Array[String] = []
var why := ""
var file := ""                       # the visitor's own copy ("": none)
var zipped := false                  # ... it is there, but still in its zip
var left_at := 0.0                   # the film: where it was left, its sound track, its subtitles, how loud
var audio := 0
var subs := -1
var level := 100
var bar: Bar
var off_word: Callable               # what L3 does there: "Walk", "Fly"
var _mine := false
var _port := 0
var _ud := ""
var _t := 0.0
var _over := 0.0
var _was := 0xFFFF
var _held := 0
var _held_t := 0.0
var _show := 0.0
var _goal := -1.0                    # sought to, not there yet
var _goal_t := 0.0
var _paused := false                 # ... as asked


func setup(main_: Node, port: int, ud: String) -> void:
	main = main_
	_port = port
	_ud = ud
	layer = 5
	bar = Bar.new()
	bar.film = self
	bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	look()


func on() -> bool:
	return what != ""


func title() -> String:
	return "HEART OF NEON" if what == "film" else "HEART OF NEON - THE TRAILER"


# Is the player here, and the trailer?
func note(which: String) -> String:
	if not FileAccess.file_exists(Paths.at("build/filmbox.exe")): return "NOT INSTALLED"
	if which == "trailer" and not FileAccess.file_exists(Paths.at(TRAILER)): return "NOT HERE"
	return ""


# The visitor's own copy, looked for (as the panel is walked up to: it may have been put there meanwhile).
var root := ""                       # (tests: another Game Files)


func files() -> String:   # (Game Files, or the folder chosen in the launcher: gamefiles.cpp Folder)
	if root != "": return root
	var f := FileAccess.open(Paths.at("userdata/launcher_settings.txt"), FileAccess.READ)
	while f != null and not f.eof_reached():
		var l := f.get_line()
		if l.get_slice("=", 0).strip_edges() == "game_files":
			var at_ := l.substr(l.find("=") + 1).strip_edges()
			if at_ != "": return at_.replace("\\", "/")
	return Have.files_dir()


func folder() -> String:
	return files().path_join("Films")


func look() -> void:
	file = ""
	zipped = false
	var any := _files(folder(), 3)
	for f in any:
		if _named(f) and f.get_extension().to_lower() in KINDS: file = f
	if file == "":
		for f in any:
			if f.get_extension().to_lower() in KINDS: file = f   # (renamed: the one in the films' own folder)
	var all := _files(files(), 3) if file == "" else PackedStringArray()
	for f in all:
		if not _named(f): continue
		if f.get_extension().to_lower() in KINDS: file = f
		elif f.get_extension().to_lower() == "zip": zipped = true


func _named(path: String) -> bool:
	var s := path.get_file().to_lower().replace(" ", "").replace("_", "").replace("-", "").replace(".", "")
	return s.contains("heartofneon") and not s.contains("trailer")


func _files(dir: String, deep: int) -> PackedStringArray:
	var out := PackedStringArray()
	var d := DirAccess.open(dir)
	if d == null: return out
	for f in d.get_files(): out.append(dir.path_join(f))
	if deep > 0:
		for s in d.get_directories(): out.append_array(_files(dir.path_join(s), deep - 1))
	return out


func open_folder() -> void:
	var d := folder()
	if not DirAccess.dir_exists_absolute(d): DirAccess.make_dir_recursive_absolute(d)
	main.Starter.open(d)


func begin(which: String, from_start := false) -> void:
	stop()
	what = which
	why = ""
	info = {}
	tracks = []
	subtitles = []
	_t = 0.0
	_over = 0.0
	_was = 0xFFFF
	_goal = -1.0
	_paused = false
	_show = SHOWN
	if exhibit == null:
		exhibit = Exhibit.new("heart_of_neon", _port, _ud.path_join("room8_film"))
		exhibit.program = "filmbox.exe"
	exhibit.asleep = true
	var path := Paths.at(TRAILER) if which == "trailer" else file
	exhibit.program_args = PackedStringArray(["--film=" + path, "--height=%d" % (720 if Paths.small_films else 1080)])
	if which == "film":
		exhibit.program_args.append_array(["--audio=%d" % audio, "--subs=%d" % subs])
		if not from_start and left_at > 30.0: exhibit.program_args.append("--at=%.1f" % (left_at - 3.0))
	exhibit.taken = 0
	exhibit.lost = false
	exhibit.wake()


func stop() -> void:
	if what == "": return
	if what == "film" and num("ended") > 0.0: left_at = 0.0
	elif what == "film" and num("ready") > 0.0:
		left_at = 0.0 if num("at") > num("long") - 60.0 else num("at")
	what = ""
	exhibit.sleep()


func num(key: String) -> float:
	return float(info.get(key, 0.0))


func ready_() -> bool:
	return on() and exhibit.taken > 0 and exhibit.pic_w > 0 and num("ready") > 0.0


func _read() -> void:
	if exhibit.state.size() < 5 or exhibit.state.slice(0, 4).get_string_from_ascii() != "FILM": return
	var a: Array[String] = []
	var s: Array[String] = []
	for l in exhibit.state.get_string_from_utf8().split("\n"):
		var k := l.get_slice("=", 0)
		var v := l.substr(k.length() + 1)
		if k.length() > 5 and k.begins_with("audio"): a.append(v)
		elif k.length() > 4 and k.begins_with("subs"): s.append(v)
		elif v != "": info[k] = float(v)
	if not a.is_empty(): tracks = a
	if not s.is_empty(): subtitles = s


func step(delta: float, buttons: int, axes: Array, mine: bool) -> bool:
	if not on(): return true
	_t += delta
	_show = maxf(0.0, _show - delta)
	exhibit.poll()
	if exhibit.lost or (exhibit.taken <= 0 and _t > START_MOST):
		exhibit.lost = false
		why = "it can't be played"
		return false
	exhibit.volume = int(255.0 * level / 100.0)
	exhibit.send_tick(0, [0, 0, 0, 0, 0, 0], false, main.museum_hz)
	exhibit.take(false)
	_read()
	if _goal >= 0.0:
		_goal_t -= delta
		if _goal_t <= 0.0 and exhibit.commands.is_empty(): _goal = -1.0
	_mine = mine
	if mine: _pad(delta, buttons, axes)
	else:
		_was = 0xFFFF
		_held = 0
	if num("ended") > 0.0 and _goal < 0.0:
		_over += delta
		if _over > END_REST: return false
	else: _over = 0.0
	return true


func _pad(delta: float, buttons: int, axes: Array) -> void:
	var b := buttons
	for k in [[KEY_F, JOY_BUTTON_X], [KEY_Y, JOY_BUTTON_Y], [KEY_PAGEUP, JOY_BUTTON_LEFT_SHOULDER], [KEY_PAGEDOWN, JOY_BUTTON_RIGHT_SHOULDER]]:
		if Input.is_key_pressed(k[0]): b |= 1 << int(k[1])
	if absi(int(axes[0])) > 20000: b |= 1 << (JOY_BUTTON_DPAD_RIGHT if int(axes[0]) > 0 else JOY_BUTTON_DPAD_LEFT)
	elif absi(int(axes[1])) > 20000: b |= 1 << (JOY_BUTTON_DPAD_DOWN if int(axes[1]) > 0 else JOY_BUTTON_DPAD_UP)
	var new := b & ~_was
	_was = b
	var held := b & (1 << JOY_BUTTON_DPAD_LEFT | 1 << JOY_BUTTON_DPAD_RIGHT | 1 << JOY_BUTTON_LEFT_SHOULDER | 1 << JOY_BUTTON_RIGHT_SHOULDER | 1 << JOY_BUTTON_DPAD_UP | 1 << JOY_BUTTON_DPAD_DOWN)
	if held != 0 and held == _held:
		_held_t += delta
		if _held_t > 0.5:
			_held_t -= 0.15
			new |= held
	else:
		_held = held
		_held_t = 0.0
	if new != 0: _show = SHOWN
	if not ready_(): return
	if new & (1 << JOY_BUTTON_A): pause(not _paused)
	if new & (1 << JOY_BUTTON_DPAD_LEFT): seek(-10.0)
	if new & (1 << JOY_BUTTON_DPAD_RIGHT): seek(10.0)
	if new & (1 << JOY_BUTTON_LEFT_SHOULDER): seek(-60.0)
	if new & (1 << JOY_BUTTON_RIGHT_SHOULDER): seek(60.0)
	if new & (1 << JOY_BUTTON_DPAD_UP): level = mini(100, level + 5)
	if new & (1 << JOY_BUTTON_DPAD_DOWN): level = maxi(0, level - 5)
	if new & (1 << JOY_BUTTON_X): next_audio()
	if new & (1 << JOY_BUTTON_Y): next_subs()


func pause(yes: bool) -> void:
	_paused = yes
	_show = SHOWN
	exhibit.command(1, 1 if yes else 0)


func at() -> float:
	return _goal if _goal >= 0.0 else num("at")


func seek(by: float) -> void:
	_goal = clampf(at() + by, 0.0, maxf(0.0, num("long") - 2.0))
	_goal_t = 0.6
	exhibit.commands = exhibit.commands.filter(func(c: Array) -> bool: return c[0] != 2)   # (the last place asked for alone)
	var t := int(_goal * 10.0)
	exhibit.command(2, t / 32768, t % 32768)


func next_audio() -> void:
	if tracks.size() < 2: return
	var n := (int(num("audio")) + 1) % tracks.size()
	info["audio"] = float(n)
	if what == "film": audio = n
	exhibit.command(3, n)


func next_subs() -> void:
	if subtitles.is_empty(): return
	var n := int(num("subs")) + 1
	if n >= subtitles.size(): n = -1
	info["subs"] = float(n)
	if what == "film": subs = n
	exhibit.command(4, n + 1)


static func clock(t: float) -> String:
	var s := int(t)
	return "%d:%02d:%02d" % [s / 3600, s / 60 % 60, s % 60] if s >= 3600 else "%d:%02d" % [s / 60, s % 60]


func save(cfg: ConfigFile) -> void:
	for p in [["at", num("at") if what == "film" and num("ready") > 0.0 and num("ended") <= 0.0 else left_at], ["audio", audio], ["subs", subs], ["level", level]]:
		cfg.set_value("film", p[0], p[1])


func load_from(cfg: ConfigFile) -> void:
	left_at = float(cfg.get_value("film", "at", 0.0))
	audio = int(cfg.get_value("film", "audio", 0))
	subs = int(cfg.get_value("film", "subs", -1))
	level = clampi(int(cfg.get_value("film", "level", 100)), 0, 100)


func close() -> void:
	if exhibit != null: exhibit.close()


func bar_up() -> bool:
	return on() and ready_() and _mine and (_show > 0.0 or _paused)


func _process(delta: float) -> void:
	var want: bool = bar_up() and not (main.menu != null and main.menu.is_open)
	bar.k = move_toward(bar.k, 1.0 if want else 0.0, delta * 5.0)
	bar.visible = bar.k > 0.0
	if bar.visible: bar.queue_redraw()


# The bar: what plays, how far along it is, what the pad does.
class Bar extends Control:
	var film: Node
	var k := 0.0

	func _draw() -> void:
		var view := get_viewport_rect().size
		var pct: float = film.main.menu.text_pct if film.main.menu != null and "text_pct" in film.main.menu else 100.0
		var u := maxf(view.y / 1080.0, 0.86) * (0.85 + 0.15 * pct / 100.0)
		var w := minf(view.x - 64.0 * u, 1500.0 * u)
		var h := 132.0 * u
		var at := Vector2((view.x - w) / 2.0, view.y - h - 30.0 * u + (1.0 - k) * 24.0 * u)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.012, 0.012, 0.02, 0.8 * k)
		sb.set_corner_radius_all(int(16.0 * u))
		sb.anti_aliasing = true
		draw_style_box(sb, Rect2(at, Vector2(w, h)))
		var inset := 26.0 * u
		var x := at.x + inset
		var room := w - inset * 2.0
		var white := Color(Ui.TEXT, k)
		var dim := Color(Ui.DIM, k)
		var f := Ui.weight(600)
		var g := Ui.weight(420)
		var name_ := "Heart of Neon" if film.what == "film" else "Heart of Neon: the trailer"
		if film._paused: name_ += "  -  paused"
		draw_string(f, Vector2(x, at.y + 36.0 * u), name_, HORIZONTAL_ALIGNMENT_LEFT, -1, int(21.0 * u), white)
		var time := "%s / %s" % [film.clock(film.at()), film.clock(film.num("long"))]
		draw_string(g, Vector2(x, at.y + 36.0 * u), time, HORIZONTAL_ALIGNMENT_RIGHT, room, int(19.0 * u), dim)
		var y := at.y + 58.0 * u
		var along: float = clampf(film.at() / maxf(1.0, film.num("long")), 0.0, 1.0)
		draw_rect(Rect2(x, y, room, 5.0 * u), Color(1, 1, 1, 0.14 * k))
		draw_rect(Rect2(x, y, room * along, 5.0 * u), Color(Ui.ACCENT, k))
		draw_circle(Vector2(x + room * along, y + 2.5 * u), 8.0 * u, Color(Ui.ACCENT, k))
		var words := []
		if film.tracks.size() > 1: words.append("Sound: " + film.tracks[clampi(int(film.num("audio")), 0, film.tracks.size() - 1)])
		if not film.subtitles.is_empty(): words.append("Subtitles: " + ("off" if int(film.num("subs")) < 0 else film.subtitles[clampi(int(film.num("subs")), 0, film.subtitles.size() - 1)]))
		if film.level < 100: words.append("Volume %d%%" % film.level)
		draw_string(g, Vector2(x, at.y + 87.0 * u), "      ".join(words), HORIZONTAL_ALIGNMENT_LEFT, room, int(15.0 * u), dim)
		var line := "{A:Space} %s      {DPAD:Arrows} 10 seconds, volume      {LB:}{RB:} A minute" % ("Play on" if film._paused else "Pause")
		if Ui.keyboard: line = "{A:Space} %s      {DPAD:Arrows} 10 seconds, volume      {LB:PgUp}{RB:PgDn} A minute" % ("Play on" if film._paused else "Pause")
		if film.tracks.size() > 1: line += "      {X:F} Sound"
		if not film.subtitles.is_empty(): line += "      {Y:Y} Subtitles"
		line += "      {L3:Esc} %s about      {LEAVE} Close" % film.off_word.call()
		Ui.line(self, Vector2(x, at.y + 112.0 * u), 15.0 * u, line, dim)
