extends Node
const Paths := preload("res://paths.gd")
const Starter := preload("res://starter.gd")   # (the museum's programs started by it)
const SteamGames := preload("res://steam_games.gd")
# THE MUSIC BOX, the museum's side (owner 2026-12-19: "a music picker ... pick tracks from any game we have access to
# with music in the collection ... pull music from the games live rather than dumping ahead of time and access them
# all through a menu like albums ... a distinct module we can access in other contexts ... an option to mute music
# and listen to the PC audio to have the VLMs react that way").
# A MODULE FOR ANY ROOM: make one (add it as a child), setup(root, userdata), and
#   albums      what build\musicbox.exe found on this machine ([{id, title, note, tracks: [{title, secs}]}]; `listed`
#               once it has answered - asked on a worker thread when the museum opens, ~0.3 s)
#   fetch()     ONE TRACK, read out of the game now (src/musicbox: the cartridge's modules, a disc image's Ogg
#               streams, a Steam game's files and archives) into a WAV in the museum's own folder - the path, for an
#               AudioStreamWAV here and for a lightsynth's --music=. BLOCKS (~0.3 - 0.5 s): call it from a worker
#               thread. Only the last few stay on disk (KEEP); all of them go when the museum closes.
#   ONE BOX for the museum (room4.gd makes it; the other rooms use room4.box). music_player.gd plays a playlist of
#               its tracks; synth_desk.gd is a room's whole desk (the panel, the look, the music).
#   listen()    THE PC'S OWN SOUND instead: musicbox --listen's levels (bass, level; 0 while it is off) - for a light
#               show to follow while the room's own music is silent (the lightsynths hear the PC by themselves).
# The picker that goes with it: music_menu.gd (albums, then an album's tracks). First in: the Tempest Zone
# (room4.gd, its panel's MUSIC tab).

const KEEP := 3

var albums: Array = []
var listed := false
var bass := 0.0                     # the PC's sound now (listen): under ~140 Hz, and the whole
var level := 0.0
var exe := ""
var _root := ""
var _cache := ""
var _list_task := -1
var _list_out: Array = []
var _made: Array[String] = []       # the tracks on disk, oldest first
var _lock := Mutex.new()
var _ears := {}                     # musicbox --listen: its pipe and pid
var _ear_thread: Thread
var _listening := false


func setup(root: String, userdata: String) -> void:
	_root = Paths.library()   # (the Collection's game files: the music is read from them)
	_cache = userdata.path_join("music_box")
	exe = Paths.at("build/musicbox.exe")
	if not Starter.has(exe):
		listed = true   # (no music box: no albums)
		return
	DirAccess.make_dir_recursive_absolute(_cache)
	for f in DirAccess.get_files_at(_cache): DirAccess.remove_absolute(_cache.path_join(f))   # (a run that ended badly)
	_list_task = WorkerThreadPool.add_task(func() -> void:
		Starter.run(exe, PackedStringArray(["--list", "--root=" + _root.replace("/", "\\")]) + _steam_args(), _list_out))


func _process(_delta: float) -> void:
	if _list_task >= 0 and WorkerThreadPool.is_task_completed(_list_task):
		WorkerThreadPool.wait_for_task_completion(_list_task)
		_list_task = -1
		for line: String in ("".join(_list_out)).split("\n"):
			var p := line.strip_edges(false, true).split("\t")
			if p.size() >= 4 and p[0] == "A": albums.append({"id": p[1], "title": p[2], "note": p[3], "tracks": []})
			elif p.size() >= 5 and p[0] == "T" and not albums.is_empty() and albums[-1].id == p[1]:
				albums[-1].tracks.append({"title": p[3], "secs": int(p[4])})
		listed = true


func album(id: String) -> Dictionary:
	for a in albums:
		if a.id == id: return a
	return {}


# "Tempest 4000 - Thermal Resolution" ("" when there is no such track).
func title(id: String, n: int) -> String:
	var a := album(id)
	if a.is_empty() or n < 0 or n >= a.tracks.size(): return ""
	return "%s  -  %s" % [a.title, a.tracks[n].title]


# One track as a WAV on disk: its path ("": it could not be read). BLOCKS - from a worker thread.
func fetch(id: String, n: int) -> String:
	if exe == "" or not Starter.has(exe): return ""
	var path := _cache.path_join("%s_%02d.wav" % [id, n])
	_lock.lock()
	var have := _made.has(path) and FileAccess.file_exists(path)
	_lock.unlock()
	if not have:
		var out := []
		var code := Starter.run(exe, PackedStringArray(["--album=" + id, "--track=%d" % n, "--out=" + path.replace("/", "\\"),
			"--root=" + _root.replace("/", "\\")]) + _steam_args(), out)
		if code != 0 or not FileAccess.file_exists(path):
			push_warning("music box: %s %d: %s" % [id, n, "".join(out).strip_edges()])
			return ""
	_lock.lock()
	_made.erase(path)
	_made.append(path)
	while _made.size() > KEEP: DirAccess.remove_absolute(_made.pop_front())
	_lock.unlock()
	return path


# The PC's own sound, as levels (bass, level), while on. who: the room asking (one box serves every room: it listens
# while any of them wants it).
var _wanted := {}
func listen(want: bool, who := "") -> void:
	if want: _wanted[who] = true
	else: _wanted.erase(who)
	var on := not _wanted.is_empty()
	if on == _listening: return
	_listening = on
	if on:
		if exe == "" or not Starter.has(exe) or OS.get_name() == "Android": return   # (Android: no program hears another)
		_ears = OS.execute_with_pipe(exe, PackedStringArray(["--listen"]), true)   # (blocking reads: _hear waits for each line)
		if _ears.is_empty(): return
		_ear_thread = Thread.new()
		_ear_thread.start(_hear.bind(_ears.stdio))
	else: _deaf()


func _hear(pipe: FileAccess) -> void:
	while pipe.is_open() and pipe.get_error() == OK:
		var line := pipe.get_line()
		if line == "" and pipe.get_error() != OK: break   # (the program gone)
		var p := line.split(" ")
		if p.size() >= 3 and p[0] == "L":
			bass = float(p[1])
			level = float(p[2])


func _deaf() -> void:
	if not _ears.is_empty():
		OS.kill(int(_ears.pid))
		if _ear_thread != null: _ear_thread.wait_to_finish()
		_ear_thread = null
		_ears = {}
	bass = 0.0
	level = 0.0


func close() -> void:
	_listening = false
	_deaf()
	if _list_task >= 0: WorkerThreadPool.wait_for_task_completion(_list_task)
	_list_task = -1
	for f in _made: DirAccess.remove_absolute(f)
	_made.clear()


# Steam's libraries for the music box (steam_games.gd: where Steam says it is, not only the usual folder).
func _steam_args() -> PackedStringArray:
	var out := PackedStringArray()
	for lib in SteamGames.libraries(): out.append("--steam=" + (lib as String).replace("/", "\\"))
	return out
