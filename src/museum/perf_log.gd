# perf_log.gd - THE MUSEUM'S PERFORMANCE LOG (owner 2026-12-20, from the Steam Deck: "Performance in the main room
# didn't feel much improved ... in the Arcade performance was great ... The Tempest Zone performance is terrible"):
# every run writes how it went, so a run on another machine - the Deck, its play folder synced back - can be read
# here. userdata\logs\museum_perf.log (a test given --userdata: museum_perf.log in it); the run before kept as .old.
#   the head: when, the machine (CPU, graphics, screen, a Steam Deck?), the museum's settings
#   a line every PERIOD seconds, and whenever the visitor moves to another part: that part, its frame rate (the
#   average, the slowest 1 % of frames, the worst frame, how many took over 20 ms), the museum's own work a frame (its
#   scripts; the drawing's CPU and GPU time), draw calls, and each live game's pictures: their size, how many new
#   ones a second and what they carry (a repeat goes as a header alone - src/exhibit.cpp).
extends RefCounted
const Exhibit := preload("res://exhibit.gd")
const PERIOD := 10.0

var _file: FileAccess
var _part := ""
var _t0 := 0.0                       # the line's start (seconds of the run)
var _deltas := PackedFloat32Array()  # its frames' times
var _script_us := 0                  # the museum's scripts, summed
var _cpu_ms := 0.0                   # the drawing's CPU time, summed
var _gpu_ms := 0.0                   # ... its GPU time
var _seen := {}                      # exhibit -> [new pictures, new bytes, pictures taken] at the line's start


func _init(path: String, head: PackedStringArray) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(path + ".old"): DirAccess.remove_absolute(path + ".old")
		DirAccess.rename_absolute(path, path + ".old")
	_file = FileAccess.open(path, FileAccess.WRITE)
	if _file == null: return
	for line in head: _file.store_line(line)
	_file.flush()


# Once a frame: the part the visitor is in, the frame's time, what the museum's scripts took (microseconds), the
# drawing's CPU and GPU time (ms).
func frame(part: String, delta: float, script_us: int, cpu_ms: float, gpu_ms: float) -> void:
	if _file == null: return
	var now := Time.get_ticks_msec() / 1000.0
	if part != _part or now - _t0 >= PERIOD:
		if _part != "" and _deltas.size() > 0: _write(now)
		_part = part
		_t0 = now
		_deltas.clear()
		_script_us = 0
		_cpu_ms = 0.0
		_gpu_ms = 0.0
		_seen.clear()
		for w in Exhibit.everyone:
			var e = (w as WeakRef).get_ref()
			if e != null: _seen[e] = [e.new_pictures, e.new_bytes, e.taken]
	_deltas.append(delta)
	_script_us += script_us
	_cpu_ms += cpu_ms
	_gpu_ms += gpu_ms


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
		live.append("%s %dx%d %.0f new/s of %.0f, %.0f MB/s" % [e.game_id, e.pic_w, e.pic_h, (e.new_pictures - was[0]) / span,
			(e.taken - was[2]) / span, (e.new_bytes - was[1]) / span / 1e6])
	if not live.is_empty(): line += "   live: " + "; ".join(live)
	_file.store_line(line)
	_file.flush()


func close(now: float) -> void:
	if _file == null: return
	if _deltas.size() > 0: _write(now)
	_file.close()
	_file = null
