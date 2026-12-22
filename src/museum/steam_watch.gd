# WHAT STEAM THINKS IS RUNNING (owner 2026-12-22, the Deck: the games left are gone - no process of theirs, for Wine or
# for Linux - yet Steam's menu goes on listing them). Steam writes down when it takes a process for a game's and when
# it lets it go (its logs/gameprocess_log.txt: "AppID N adding PID P as a tracked process", "... no longer tracking PID
# P"). Those lines of our Steam games, and of the museum's own entry in Steam, copied to userdata/logs/steam_games.log:
# as the museum starts (so the walk before is in it too), some seconds after a game is let go, as the museum quits.
# Only read, never written; nothing leaves the play folder. Under Wine; on a PC with --x=steamwatch.
extends RefCounted

const Paths := preload("res://paths.gd")
const SteamGames := preload("res://steam_games.gd")
const TAIL := 600000          # bytes of its end looked through
const LINES := 400

static var _on := false
static var _ids: Array = []
static var _again_at := -1.0
static var _task := -1


static func setup(tries: Array, own_id: String) -> void:
	_on = (SteamGames.wine() and not tries.has("fakewine")) or tries.has("steamwatch")
	if not _on: return
	_ids = SteamGames.APPS.values()
	if own_id != "" and own_id != "0": _ids.append(own_id)
	_again_at = 0.0


static func again(seconds: float) -> void:
	if _on: _again_at = Time.get_ticks_msec() / 1000.0 + seconds


static func step() -> void:   # (each frame)
	if _again_at < 0.0 or Time.get_ticks_msec() / 1000.0 < _again_at: return
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task): return
		WorkerThreadPool.wait_for_task_completion(_task)
	_again_at = -1.0
	_task = WorkerThreadPool.add_task(copy)


static func finish() -> void:
	if not _on: return
	if _task >= 0: WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	copy()


static func copy() -> void:
	var roots: Array = SteamGames.libraries().duplicate()
	var home := OS.get_environment("HOME")
	for h in [home, "/home/deck"]:
		if h != "": roots.append("Z:" + h + "/.local/share/Steam")
	for r in roots:
		var file: String = str(r).path_join("logs/gameprocess_log.txt")
		var f := FileAccess.open(file, FileAccess.READ)
		if f == null: continue
		f.seek(maxi(0, f.get_length() - TAIL))
		var keep := PackedStringArray()
		for line in f.get_buffer(TAIL).get_string_from_utf8().split("\n"):
			for id in _ids:
				if line.contains(id):
					keep.append(line.strip_edges())
					break
		var out := FileAccess.open(Paths.at("userdata/logs/steam_games.log"), FileAccess.WRITE)
		if out == null: return
		out.store_string("# %s (the lines of: %s)\n%s\n" % [file, ", ".join(_ids), "\n".join(keep.slice(maxi(0, keep.size() - LINES)))])
		return
	print("steam_watch: no gameprocess_log.txt in %s" % ", ".join(roots))
