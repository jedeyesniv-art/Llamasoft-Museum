# raw_film.gd - A FILM OF A GAME'S OWN PIXELS (owner 2026-12-22: the recorded films had noise in their blacks): the
# game's flat picture kept as it was, nothing lost (Museum\loops\<game id>.film: tools/museum/film_pack.py says how it
# is laid out), its CRT drawn here as it plays - crt_look.gd, as a live game's. Stands where a VideoStreamPlayer stood
# (screen.gd): stream_position, paused, get_video_texture().
#   near: the whole look (CRT++: its trails and glow). Not near: THE FAR LOOK - its scanlines alone, one small pass.
# The CRT is drawn when the picture changes, and SETTLE seconds on (the trails fade), not on every museum frame.
# A piece of the file is read and unpacked on a worker thread; the next one is asked for ahead.
extends Node

const CrtLook := preload("res://crt_look.gd")
const SETTLE := 0.6
const FAR_LINES := Vector2i(640, 480)
const GLOW_LIGHT := 1.2              # the light the glow adds, a part of the picture's own (measured: near and far as bright)

var stream_position := 0.0           # seconds
var paused := false
var near := true
var length := 0.0
var ok := false
var stalls := 0                      # pictures not ready in time (tests)
var bytes_held := 0

static var everyone: Array = []      # (weak: the performance log's)
var _path := ""
var _fps := 60.0
var _shapes: Array = []              # [w, h, the look, the far look]
var _shape_of := PackedInt32Array()  # a picture's
var _first := PackedInt32Array()     # each piece's first picture (and the end)
var _piece_of := PackedInt32Array()  # a picture's piece, its place in it
var _from := PackedInt32Array()
var _bytes := PackedInt32Array()     # each piece's, unpacked
var _pics := 0
var _of := PackedInt32Array()        # the film's frame -> its picture
var _at := PackedInt64Array()        # each piece's place in the file (and the end)
var _crt: Node
var _shown := -1
var _was_near := true
var _since := 0.0
var _lock := Mutex.new()
var _have := {}                      # piece -> its pictures' bytes
var _asked := {}                     # piece -> its task


func open(path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_buffer(4).get_string_from_ascii() != "LFLM" or f.get_32() != 2: return false
	_path = path
	_fps = f.get_float()
	var frames := f.get_32()
	_pics = f.get_32()
	var pieces := f.get_32()
	var shapes := f.get_32()
	_of = f.get_buffer(frames * 4).to_int32_array()
	_shape_of = f.get_buffer(_pics * 4).to_int32_array()
	_first = f.get_buffer((pieces + 1) * 4).to_int32_array()
	_at = f.get_buffer((pieces + 1) * 8).to_int64_array()
	for i in shapes:
		var wh := [f.get_32(), f.get_32()]
		var lk := f.get_buffer(f.get_32() * 4).to_float32_array()
		_shapes.append([wh[0], wh[1], lk, _far_of(lk)])
	for p in pieces:
		var at := 0
		for i in range(_first[p], _first[p + 1]):
			_piece_of.append(p)
			_from.append(at)
			at += _shapes[_shape_of[i]][0] * _shapes[_shape_of[i]][1] * 4
		_bytes.append(at)
	length = frames / _fps
	_crt = CrtLook.new()
	add_child(_crt)
	for v in _crt.find_children("*", "SubViewport", true, false): RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(), true)
	everyone.append(weakref(self))
	ok = true
	return true


static func _far_of(_look: PackedFloat32Array) -> PackedFloat32Array:
	var _far = _look.duplicate()
	var glow := _look[23]
	if int(_look[16]) == 2:              # (CRT++ as CRT+: its colour's strength and its glow's as crt_look.gd has them)
		_far[16] = 1.0
		_far[28] *= _look[42]
		glow *= _look[40]
	_far[23] = 0.0                       # (no glow: none of its passes - its light spread evenly instead, GLOW_LIGHT)
	_far[27] = (1.0 + _look[27]) * pow(1.0 + glow * GLOW_LIGHT, 1.0 / 2.2) - 1.0
	# (its finished picture no larger than FAR_LINES: the window and the picture's place in it)
	var k := minf(1.0, FAR_LINES.x / maxf(1.0, _far[0]))
	for i in 6: _far[i] = roundf(_far[i] * k)
	return _far


# [how many are drawing their CRT now, how many of them whole, the graphics card's ms for all their passes]
static func drawing() -> Array:
	var out := [0, 0, 0.0]
	for w in everyone:
		var f = w.get_ref()
		if f == null or not f.is_inside_tree() or not f._crt.active: continue
		out[0] += 1
		if f.near: out[1] += 1
		for v in f._crt.find_children("*", "SubViewport", true, false):
			if v.render_target_update_mode != SubViewport.UPDATE_DISABLED: out[2] += RenderingServer.viewport_get_measured_render_time_gpu(v.get_viewport_rid())
	return out


func get_video_texture() -> Texture2D:
	return _crt.picture if _shown >= 0 else null


func _process(delta: float) -> void:
	if not ok: return
	_since += delta
	if not paused:
		var was := stream_position
		stream_position = fposmod(stream_position + delta, length)
		if not _put(_of[mini(int(stream_position * _fps), _of.size() - 1)]):
			stream_position = was          # (its piece not there yet: the film waits)
			stalls += 1
	_crt.active = _since < SETTLE


func _put(pic: int) -> bool:
	if pic == _shown and near == _was_near: return true
	var piece := _piece_of[pic]
	_lock.lock()
	var px: PackedByteArray = _have.get(piece, PackedByteArray())
	_lock.unlock()
	_want(piece)
	var last := _bytes.size() - 1
	_want(piece + 1 if piece < last else 0)
	if px.is_empty(): return false
	var sh: Array = _shapes[_shape_of[pic]]
	_crt.put_raw(px.slice(_from[pic], _from[pic] + sh[0] * sh[1] * 4), sh[0], sh[1], sh[2] if near else sh[3])
	_shown = pic
	_was_near = near
	_since = 0.0
	# the pieces behind are let go
	for p in _asked.keys():
		if p != piece and p != (piece + 1 if piece < last else 0) and WorkerThreadPool.is_task_completed(_asked[p]):
			WorkerThreadPool.wait_for_task_completion(_asked[p])
			_asked.erase(p)
			_lock.lock()
			_have.erase(p)
			_lock.unlock()
	return true


func _want(piece: int) -> void:
	if not _asked.has(piece): _asked[piece] = WorkerThreadPool.add_task(_read.bind(piece))


func _read(piece: int) -> void:
	var f := FileAccess.open(_path, FileAccess.READ)
	if f == null: return
	f.seek(_at[piece])
	var px := f.get_buffer(_at[piece + 1] - _at[piece]).decompress(_bytes[piece], FileAccess.COMPRESSION_ZSTD)
	_lock.lock()
	_have[piece] = px
	_lock.unlock()


func _exit_tree() -> void:
	for p in _asked: WorkerThreadPool.wait_for_task_completion(_asked[p])
	_asked.clear()
