# THE STARTER (src/starter/starter.cpp - build\starter.exe): the museum's programs started by a small process instead
# of by the museum. Under Proton Wine starts a program by fork()ing the caller first, and the museum (2 GB and more)
# stood still for 50-110 ms at every game's start (owner 2026-12-21, the Steam Deck), worker thread or not. The
# starter is opened at the museum's very beginning, while it is small; every later start is its fork.
#
#   begin()                 main.gd's _ready, before anything is loaded
#   setenv(k, v)            in place of OS.set_environment for what a started program reads (it goes to the starter)
#   start(exe, args) -> pid in place of OS.create_process, from a WORKER (it waits for the pid)
#   spawn(exe, args)        the same, not waited for (the main thread's; no pid)
#   running(pid) / end(pid) in place of OS.is_process_running / OS.kill for what it started (no waiting: it says
#                           "gone" itself when a program ends)
#   run(exe, args, out)     in place of OS.execute (output and errors read), from a WORKER
#   open(target)            in place of OS.shell_open
#   reap(exe)               a game let go: its processes of now ended by the starter if they stay (starter.cpp THE REAPER)
# No starter (not built, or it went): each falls back to Godot's own, as before. --x=nostarter: the same, for tests.
extends RefCounted

const Paths := preload("res://paths.gd")
const US := "\u001f"
const RS := "\u001e"

static var on := false
static var _io: FileAccess
static var _pid := 0
static var _reader: Thread
static var _write := Mutex.new()
static var _lock := Mutex.new()
static var _next := 1
static var _answers := {}        # id -> the answer's fields
static var _waiting := {}        # id -> Semaphore
static var _ours := {}           # pid -> true: started by it, not yet gone
static var _ready_at := 0


static func begin() -> void:
	if on: return
	var exe := Paths.at("build/starter.exe")
	if not FileAccess.file_exists(exe):
		print("starter: none (%s) - the museum starts its programs itself" % exe)
		return
	var t0 := Time.get_ticks_usec()
	var p := OS.execute_with_pipe(exe.replace("/", "\\"), PackedStringArray(), true)
	if p.is_empty():
		push_warning("starter: couldn't start " + exe)
		return
	_io = p.stdio
	_pid = int(p.pid)
	on = true
	_reader = Thread.new()
	_reader.start(func() -> void: _read())
	print("starter: started (pid %d, %.0f ms) - the museum's programs are started by it" % [_pid, (Time.get_ticks_usec() - t0) / 1000.0])


# The museum's end: the starter ended (what it started goes on - each ends as its link goes), its reader done.
# (Asked to go, not killed: games let go just now may still have to be ended - it stays those few seconds for them.)
static func finish() -> void:
	var asked := on and _pid > 0
	var was := _pid
	_pid = 0
	if asked:
		_send("quit")
		for i in 50:
			if not _reader.is_alive(): break
			OS.delay_msec(10)
	if was > 0 and (not asked or _reader.is_alive()): OS.kill(was)
	if _reader != null and _reader.is_started(): _reader.wait_to_finish()
	_reader = null
	on = false


static func _read() -> void:
	while true:
		var line := _io.get_line()
		if line == "" and _io.get_error() != OK: break
		var f := line.split(US)
		match f[0]:
			"pid", "fail", "out":
				if f.size() < 2: continue
				var id := int(f[1])
				_lock.lock()
				if f[0] == "pid" and f.size() >= 3: _ours[int(f[2])] = true
				var s: Semaphore = _waiting.get(id)
				if s != null: _answers[id] = f
				_lock.unlock()
				if s != null: s.post()
				elif f[0] == "fail": print("starter: a start failed (error %s)" % (f[2] if f.size() > 2 else "?"))
			"gone":
				_lock.lock()
				_ours.erase(int(f[1]) if f.size() > 1 else 0)
				_lock.unlock()
			"reaped":
				print("starter: %s" % (f[1] if f.size() > 1 else ""))
				load("res://steam_watch.gd").again(3.0)
			"bye": break
			"ready":
				_ready_at = Time.get_ticks_msec()
	# (the starter gone: everyone waiting woken - empty answers, Godot's own from then on)
	_lock.lock()
	on = false
	for id in _waiting: (_waiting[id] as Semaphore).post()
	_lock.unlock()
	if _pid > 0: print("starter: gone - the museum starts its programs itself from now on")


static func _send(line: String) -> void:
	_write.lock()
	_io.store_line(line)
	_write.unlock()


# A request answered (BLOCKS: a worker's): its fields, [] when there is no starter.
static func _ask(what: String, text: String) -> PackedStringArray:
	_lock.lock()
	if not on:
		_lock.unlock()
		return PackedStringArray()
	var id := _next
	_next += 1
	var s := Semaphore.new()
	_waiting[id] = s
	_lock.unlock()
	_send(what + US + str(id) + US + text)
	s.wait()
	_lock.lock()
	var a: PackedStringArray = _answers.get(id, PackedStringArray())
	_answers.erase(id)
	_waiting.erase(id)
	_lock.unlock()
	return a


static func setenv(k: String, v: String) -> void:
	if k in ["SteamAppId", "SteamGameId"] and not _own_ids.has(k): _own_ids[k] = OS.get_environment(k)   # (own_id)
	OS.set_environment(k, v)
	if on: _send("env" + US + k + US + v)


# A STEAM GAME'S ID (SteamAppId, SteamGameId) is for that game's own start (spawn): the museum's other programs started
# after it carried it on - Neon under Space Giraffe's name - so theirs is put back first (2026-12-22).
# (the main thread's, as the games' starts are: never between a game's id and its start)
static var _own_ids := {}
static func own_id() -> void:
	for k in _own_ids:
		if OS.get_environment(k) != _own_ids[k]: setenv(k, _own_ids[k])


static var small := OS.get_name() == "Android"   # (a phone's memory: vita.gd)


# ANDROID (docs/android/ANDROID.md THE MUSEUM): our programs are libraries there (lib<name>.so), run with no window by
# libexhibit.so (src/android/exhibit_host.cpp). A PC program's path and arguments as what is started instead:
# [the starter, its arguments]; [] - not a program of ours (nothing to start).
static func here(exe: String, args: PackedStringArray) -> Array:
	if OS.get_name() != "Android": return [exe, args]
	var bare := exe.replace("\\", "/").get_file().trim_suffix(".exe").to_lower()
	if bare == "llamasoft" or bare == "llamasoftmuseum": bare = "launcher"
	# (Deflex and Hover Bovver 2 are Windows programs: there on our 386, src/pocketpc, its window the Pocket PC's shape)
	if bare in ["deflex", "hoverbovver"]:
		args = PackedStringArray(["--game=" + ("deflex" if bare == "deflex" else "hover_bovver_2"), "--window=480x640"]) + args
		bare = "pocketpc"
	var libs := Paths.libs()
	if libs == "" or not Paths.programs().has(bare):
		print("starter: no %s here" % bare)
		return []
	var a := PackedStringArray([bare, Paths.collection(), Paths.outside()])
	for x in args: a.append(x.replace("\\", "/"))
	# (the light synths hear the PC; Android lets no program hear another: a beat of their own, as the bedroom's sky has)
	if (bare in ["vlm", "vlm2", "psychedelia", "colourspace"] or (bare == "tripatron" and args.has("--showcase"))) and not Array(args).any(func(x): return x.begins_with("--music=")):
		a.append("--music=" + Paths.at("Museum/sky_beat.wav"))
	if bare == "grpp_enhanced": a.append_array(["--assets", Paths.collection().path_join("grpp/assets")])
	return [libs.path_join("libexhibit.so"), a]


# Is this program of ours here? (Android has no .exe to look for: the app says which programs it carries.)
static func has(exe: String) -> bool:
	if OS.get_name() == "Android": return Paths.programs().has(exe.replace("\\", "/").get_file().trim_suffix(".exe").to_lower().replace("hoverbovver", "pocketpc").replace("deflex", "pocketpc"))
	return FileAccess.file_exists(exe)


static func start(exe: String, args: PackedStringArray) -> int:
	if OS.get_name() == "Android":
		var h := here(exe, args)
		return OS.create_process(h[0], h[1]) if not h.is_empty() else -1
	var a := _ask("start", command_line(exe, args))
	if a.is_empty(): return OS.create_process(exe, args)
	if a[0] == "pid" and a.size() >= 3: return int(a[2])
	push_error("starter: couldn't start %s (error %s)" % [exe, a[2] if a.size() > 2 else "?"])
	return -1


static func spawn(exe: String, args: PackedStringArray) -> void:
	if on: _send("start" + US + "0" + US + command_line(exe, args))
	else: start(exe, args)


static func running(pid: int) -> bool:
	if not on: return OS.is_process_running(pid)
	_lock.lock()
	var r := _ours.has(pid)
	_lock.unlock()
	return r


static func end(pid: int) -> void:
	if on: _send("end" + US + str(pid))
	else: OS.kill(pid)


static func run(exe: String, args: PackedStringArray, out: Array) -> int:
	if OS.get_name() == "Android":
		var h := here(exe, args)
		return OS.execute(h[0], h[1], out, true) if not h.is_empty() else -1
	var a := _ask("run", command_line(exe, args))
	if a.is_empty(): return OS.execute(exe, args, out, true)
	out.append(RS.join(a.slice(3)).replace(RS, "\n") if a.size() > 3 else "")
	return int(a[2]) if a.size() > 2 else -1


static func reap(exe: String) -> void:
	if on: _send("reap" + US + "0" + US + exe)


static func open(target: String) -> void:
	if on: _send("open" + US + "0" + US + target)
	else: OS.shell_open(target)


# The command line as Godot's OS.create_process makes it: an argument quoted when it holds one of these.
static func command_line(exe: String, args: PackedStringArray) -> String:
	var parts := PackedStringArray([_quote(exe.replace("/", "\\") if exe.is_absolute_path() else exe)])
	for a in args: parts.append(_quote(a))
	return " ".join(parts)


static func _quote(s: String) -> String:
	for c in " &()[]{}^=;!'+,`~":
		if s.contains(c): return "\"" + s + "\""
	return s
