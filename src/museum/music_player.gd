extends Node
# A ROOM'S MUSIC from the music box (music.gd): a playlist that plays in turn - the album and track the visitor chose
# (album / first), else the room's own (own: files, or "box:<album>:<n>" entries). Each track is read when its turn
# comes, on a worker thread (a box track is read out of its game then); the next one is read while one plays.
# (The Tempest Zone's own copy of this is in room4.gd, from before it was a module: the same steps.)
#   step(delta, want)   each frame: want = the level asked for, 0 .. 1 (0: it fades out and stops)
#   path                the file playing (a WAV for a lightsynth's --music=; "" before the first)
#   changed             a signal: another track has started (its path)

signal changed(path: String)

var box: Node
var own: Array[String] = []
var own_first := 0
var album := ""                     # the visitor's choice ("": the room's own)
var first := 0
var bus := "Master"
var base_db := 0.0                  # the room's level for its music
var up := 0.5                       # the fade: this much a second up, and down
var down := 0.5
var player: AudioStreamPlayer
var tracks: Array[String] = []
var track := -1
var path := ""
var _key := "?"
var _first := 0
var _gen := 0
var _load_gen := 0
var _task := -1
var _load_index := -1
var _load_stream: AudioStream
var _load_path := ""
var _ready_index := -1
var _ready_stream: AudioStream
var _ready_path := ""
var _want_next := false
var _fails := 0
var _k := 0.0                       # the level now
var _stopped := false               # stopped here, faded out (else it ended by itself)


func _playlist() -> void:
	var key := "%s:%d" % [album, first]
	if key == _key: return
	if album != "" and not box.listed: return   # (the music box has not answered yet)
	_key = key
	var list: Array[String] = []
	var f := own_first
	var a: Dictionary = box.album(album) if album != "" else {}
	if not a.is_empty():
		for i in a.tracks.size(): list.append("box:%s:%d" % [album, i])
		f = first
	if list.is_empty(): list = own.duplicate()
	if list.is_empty():   # (nothing to play - the holodeck's silence: what plays fades out, step)
		tracks = []
		track = -1
		path = ""
		_ready_index = -1
		_ready_stream = null
		_want_next = false
		_gen += 1
		return
	f = posmod(f, list.size())
	if list == tracks and f == _first and track < 0: return
	if list == tracks and f == track and player != null and player.playing: return   # (the one playing: let it play)
	tracks = list
	_first = f
	track = -1
	_ready_index = -1
	_ready_stream = null
	_fails = 0
	_gen += 1
	_want_next = player != null and player.playing
	_load(_first)


func _load(i: int) -> void:
	if _task >= 0 or i == _ready_index: return
	_load_index = i
	_load_gen = _gen
	var entry := tracks[i]
	_task = WorkerThreadPool.add_task(func() -> void:
		var p := entry
		if entry.begins_with("box:"):
			var parts := entry.split(":")
			p = box.fetch(parts[1], int(parts[2]))
		_load_path = p
		if p == "" or not FileAccess.file_exists(p): _load_stream = null
		else: _load_stream = AudioStreamOggVorbis.load_from_file(p) if p.get_extension().to_lower() == "ogg" else AudioStreamWAV.load_from_file(p))


func _loads() -> void:
	if _task < 0 or not WorkerThreadPool.is_task_completed(_task): return
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	if _load_gen != _gen:   # (for the playlist before this one)
		_load_stream = null
		_load(_first if track < 0 else (track + 1) % tracks.size())
		return
	_ready_index = _load_index
	_ready_stream = _load_stream
	_ready_path = _load_path
	_load_stream = null
	if _ready_stream == null:   # (it could not be read: the one after, unless none can)
		_fails += 1
		_ready_index = -1
		if _fails < tracks.size():
			track = _load_index
			_load((_load_index + 1) % tracks.size())
		return
	_fails = 0
	if _want_next: _next()


func _next() -> void:
	if tracks.is_empty(): return
	var n := _first if track < 0 else (track + 1) % tracks.size()
	if _ready_index != n:
		_want_next = true
		_load(n)
		return
	_want_next = false
	_stopped = false
	track = n
	player.stream = _ready_stream
	player.volume_db = -80.0
	_k = 0.0
	player.play()
	if tracks.size() > 1: _load((track + 1) % tracks.size())
	if _ready_path != path:
		path = _ready_path
		changed.emit(path)


func step(delta: float, want: float) -> void:
	_playlist()
	if tracks.is_empty():
		if player != null and player.playing:
			_k = move_toward(_k, 0.0, delta * down)
			player.volume_db = base_db + linear_to_db(maxf(_k, 0.0001))
			if _k <= 0.001:
				player.stop()
				_stopped = true
		return
	_loads()
	if player == null:
		player = AudioStreamPlayer.new()
		player.bus = bus
		player.volume_db = -80.0
		add_child(player)
		player.finished.connect(func() -> void:
			if not player.playing and not _stopped: _next())
	if want > 0.001 and not player.playing and not _want_next:
		# (a track that ended by itself: the next one. `playing` is false here before `finished` comes, and playing it
		# again then swallowed that signal: one track round for ever - owner 2026-12-30)
		if track >= 0 and player.stream != null and _stopped:   # (back again: the same track)
			_stopped = false
			player.volume_db = -80.0
			_k = 0.0
			player.play()
		else: _next()
	_k = move_toward(_k, want, delta * (up if want > _k else down)) if player.playing else 0.0
	player.volume_db = base_db + linear_to_db(maxf(_k, 0.0001))
	if want <= 0.001 and _k <= 0.001 and player.playing:
		player.stop()
		_stopped = true


func level() -> float:
	return _k if player != null and player.playing else 0.0


# What is playing: [album id, track number] (["", n]: the room's own).
func now() -> Array:
	if track < 0 or track >= tracks.size(): return [album, first]
	if tracks[track].begins_with("box:"):
		var p := tracks[track].split(":")
		return [p[1], int(p[2])]
	return ["", track]


# Its name: [album, track]; own_name = the room's own music's ([album, track]).
func title(own_name: Array) -> Array:
	var n := now()
	var a: Dictionary = box.album(n[0]) if n[0] != "" else {}
	if not a.is_empty() and int(n[1]) < a.tracks.size():
		var waiting: bool = track < 0 or tracks[track] != "box:%s:%d" % [n[0], int(n[1])]
		return [a.title, a.tracks[int(n[1])].title + ("  ..." if waiting else "")]
	if n[0] == "": return own_name
	return ["", "..."]


func close() -> void:
	if _task >= 0: WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
