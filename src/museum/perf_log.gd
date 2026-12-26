# perf_log.gd - THE MUSEUM'S PERFORMANCE LOG (owner 2026-12-20, from the Steam Deck: "Performance in the main room
# didn't feel much improved ... in the Arcade performance was great ... The Tempest Zone performance is terrible"):
# every run writes how it went, so a run on another machine - the Deck, its play folder synced back - can be read
# here. userdata\logs\museum_perf.log (a test given --userdata: museum_perf.log in it); the run before kept as .old.
#   the head: when, the machine (CPU, graphics, screen, a Steam Deck?), the museum's settings
#   a line every PERIOD seconds, and whenever the visitor moves to another part: that part, its frame rate (the
#   average, the slowest 1 % of frames, the worst frame, how many took over 20 ms), the museum's own work a frame (its
#   scripts; the drawing's CPU and GPU time), draw calls, and each live game's pictures: their size, how many new
#   ones a second and what they carry (a repeat goes as a header alone - src/exhibit.cpp).
# THE WHOLE FRAME (owner 2026-12-21: the Zone ~20 fps on the Deck, the scripts and the drawing ~12 ms of each ~50): each
# line also splits the frame's wall clock - our scripts, the other nodes, Godot's sync (deferred calls; its wait for
# the frames before - the GPU, the screen), the drawing, between frames (main.gd _pf_split) - and, on Linux / the Deck, the processor program by program
# (proc_stats.gd: a line waits for that reading, a moment, before it is written).
extends RefCounted
const Exhibit := preload("res://exhibit.gd")
const ProcStats := preload("res://proc_stats.gd")
const Look := preload("res://look.gd")
const SyncNudge := preload("res://sync_nudge.gd")
const RawFilm := preload("res://raw_film.gd")
const PERIOD := 10.0

var _file: FileAccess
var _part := ""
var _t0 := 0.0                       # the line's start (seconds of the run)
var _deltas := PackedFloat32Array()  # its frames' times
var _script_us := 0                  # the museum's scripts, summed
var _cpu_ms := 0.0                   # the drawing's CPU time, summed
var _scale := 0.0                    # the 3D picture's size, summed (auto_res.gd moves it)
var _gpu_ms := 0.0                   # ... its GPU time
var _seen := {}                      # exhibit -> [new pictures, new bytes, pictures taken] at the line's start
var _split := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]   # the frames' wall clock, summed: other nodes, Godot's sync, the drawing, between; of the other nodes the films, the CRTs
# THE FILMS PLAYING (owner 2026-12-21, the Deck: the hall ~40 fps, its "other nodes" 9-22 ms - on this PC its films
# cost under 1 ms): every VideoStreamPlayer, listed at each line's start; every 15th frame those playing counted, with
# their pictures' pixels - on the line, the average.
var _films: Array = []
var _film_looks := 0
# THE FRAMES OVER 20 ms BY THEMSELVES (2026-12-26, the Deck's Sheep corridor: 22 - 24 left in 10 s, the averages fine):
# their own split, summed - is it the museum's thread or the wait for the card?
var _slow_split := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _slow_n := 0
var _raw := [0.0, 0.0, 0.0]           # raw_film.gd drawing(), summed
var _film_n := 0
var _film_px := 0.0
var _proc := ProcStats.new()
var _pending := ""                   # a line waiting for the processor's reading


func _init(path: String, head: PackedStringArray) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(path + ".old"): DirAccess.remove_absolute(path + ".old")
		DirAccess.rename_absolute(path, path + ".old")
	_file = FileAccess.open(path, FileAccess.WRITE)
	if _file == null: return
	for line in head: _file.store_line(line)
	_file.store_line("processor: " + ("read from %s each line" % _proc.root if _proc.root != "" else "not read here (Linux / the Steam Deck only)"))
	_file.flush()
	_proc.start()


# Once a frame: the part the visitor is in, the frame's time, what the museum's scripts took (microseconds), the
# drawing's CPU and GPU time (ms), the last whole frame's split (ms: other nodes, Godot's sync, the drawing, between).
func frame(part: String, delta: float, script_us: int, cpu_ms: float, gpu_ms: float, split := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]) -> void:
	if _file == null: return
	if _pending != "" and _proc.done(): _flush_pending()
	var now := Time.get_ticks_msec() / 1000.0
	if part != _part or now - _t0 >= PERIOD:
		if _part != "" and _deltas.size() > 0: _write(now)
		_part = part
		_t0 = now
		_deltas.clear()
		_script_us = 0
		_cpu_ms = 0.0
		_gpu_ms = 0.0
		_scale = 0.0
		_split = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
		_films = (Engine.get_main_loop() as SceneTree).root.find_children("*", "VideoStreamPlayer", true, false)
		for f in _films: (f as Node).process_priority = 100   # (frame_end.gd FILMS: timed together, between main.gd's markers)
		_film_looks = 0
		_film_n = 0
		_film_px = 0.0
		_seen.clear()
		for w in Exhibit.everyone:
			var e = (w as WeakRef).get_ref()
			if e != null: _seen[e] = [e.new_pictures, e.new_bytes, e.taken]
	_deltas.append(delta)
	_script_us += script_us
	_cpu_ms += cpu_ms
	_gpu_ms += gpu_ms
	_scale += (Engine.get_main_loop() as SceneTree).root.scaling_3d_scale
	for i in mini(6, split.size()): _split[i] += float(split[i])
	if delta > 0.020 and split.size() >= 6:   # (delta and the split: both the frame before's)
		_slow_n += 1
		for i in 6: _slow_split[i] += float(split[i])
	if _deltas.size() % 15 == 1:
		_film_looks += 1
		var rf: Array = RawFilm.drawing()
		for i in 3: _raw[i] += float(rf[i])
		for f in _films:
			if not is_instance_valid(f): continue
			var v := f as VideoStreamPlayer
			if v.is_inside_tree() and v.is_playing() and not v.paused and v.can_process():
				_film_n += 1
				var t := v.get_video_texture()
				if t != null: _film_px += t.get_width() * t.get_height()


func _write(now: float) -> void:
	var n := _deltas.size()
	var secs := 0.0
	var over := 0
	for d in _deltas:
		secs += d
		if d > 0.020: over += 1
	var sorted := _deltas.duplicate()
	sorted.sort()
	var p99: float = sorted[mini(n - 1, int(n * 0.99))]
	var line := "%s %-8s %5.1f s: %5.1f fps (slowest 1%% %5.1f, worst %4.0f ms, %d over 20 ms)   scripts %.2f ms, drawing cpu %.2f gpu %.2f ms, %d draw calls" % [
		Time.get_time_string_from_system(), _part, now - _t0, n / maxf(secs, 0.001), 1.0 / maxf(p99, 0.0001),
		sorted[n - 1] * 1000.0, over, _script_us / 1000.0 / n, _cpu_ms / n, _gpu_ms / n,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]
	var live := PackedStringArray()
	for w in Exhibit.everyone:
		var e = (w as WeakRef).get_ref()
		if e == null or e.asleep or not _seen.has(e): continue
		var was: Array = _seen[e]
		var span := maxf(now - _t0, 0.001)
		var tk: int = e.taken - int(was[2])
		if tk < 0: tk = e.taken   # (its link came again in the line: `taken` counts from then)
		live.append("%s %dx%d %.0f new/s of %.0f, %.0f MB/s" % [e.game_id, e.pic_w, e.pic_h, (e.new_pictures - was[0]) / span,
			tk / span, (e.new_bytes - was[1]) / span / 1e6])
	if not live.is_empty(): line += "   live: " + "; ".join(live)
	line += "\n                   the frame: our scripts %.1f, other nodes %.1f (the films %.1f, the CRTs %.1f), Godot's sync (waits for the GPU) %.1f, drawing %.1f, between frames %.1f ms" % [
		_script_us / 1000.0 / n, _split[0] / n, _split[4] / n, _split[5] / n, _split[1] / n, _split[2] / n, _split[3] / n]
	if _slow_n > 0:
		var k := 1.0 / _slow_n
		line += "; the %d over 20 ms: other nodes %.1f (the films %.1f, the CRTs %.1f), sync %.1f, drawing %.1f, between frames %.1f ms" % [
			_slow_n, _slow_split[0] * k, _slow_split[4] * k, _slow_split[5] * k, _slow_split[1] * k, _slow_split[2] * k, _slow_split[3] * k]
	_slow_split = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	_slow_n = 0
	# (owner 2026-12-21: the stutter into the void - the Deck swapping): Godot's own memory, and what it holds on the GPU
	# (the Deck's GPU shares the machine's memory)
	line += "; 3D at %.0f%%" % (_scale / n * 100.0)
	if _film_looks > 0 and _raw[0] > 0.0: line += "; the games' own films %.1f (%.1f with the whole CRT), their CRTs gpu %.2f ms, their pictures put %.2f ms (%.1f a frame)" % [_raw[0] / _film_looks, _raw[1] / _film_looks, _raw[2] / _film_looks, RawFilm.spent_us / 1000.0 / n, float(RawFilm.puts) / n]
	_raw = [0.0, 0.0, 0.0]
	RawFilm.spent_us = 0
	RawFilm.puts = 0
	if _film_looks > 0: line += "; films playing %.1f (%.2f Mpx)" % [float(_film_n) / _film_looks, _film_px / _film_looks / 1e6]
	var own := Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0   # (0 in an exported museum: counted only in Godot's debug builds)
	line += "; %son the GPU %.0f MB (textures %.0f, buffers %.0f)" % ["Godot's memory %.0f MB, " % own if own > 0.0 else "",
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0]
	line += ", the surfaces and pictures %.0f MB of them; %d textures packed" % [Look.loaded_bytes / 1048576.0, Look.packed_used]
	if _pending != "": _flush_pending()   # (the reading before never came back: written without it)
	SyncNudge.nudge()   # (the Steam Deck's Syncthing told: sync_nudge.gd)
	if _proc.root == "":
		_file.store_line(line)
		_file.flush()
		return
	_pending = line
	_proc.start()


func _flush_pending() -> void:
	var cpu := _proc.text() if _proc.done() else ""
	_file.store_line(_pending + ("\n                   " + cpu.replace("\n", "\n                   ") if cpu != "" else ""))
	_file.flush()
	_pending = ""


func close(now: float) -> void:
	if _file == null: return
	if _deltas.size() > 0: _write(now)
	if _pending != "":
		while not _proc.done(): OS.delay_msec(5)
		_flush_pending()
	_file.close()
	_file = null
