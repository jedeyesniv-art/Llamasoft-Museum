# COME BACK WHERE YOU LEFT (owner 2026-12-23): the place the visitor stands in is kept as they walk, and the next visit
# offers it at the way in - "{X} Continue in the Tempest Zone" beside "Press any button" (main.gd _way_in). Kept in
# <userdata>/last_place.cfg: [the guide book's page, the feet, yaw, pitch]. Written as a new part of the museum is
# reached, every SAVE_SECS while walking and as the museum ends (the Deck may end it without a word).
# The place must be one to stand in, free of any game (main.gd _pad_ours): a seat or a cabinet is come back to at the
# last step before it. A place the museum no longer has (a room rebuilt since): that room's warp.
# Tests: --x=labwait the way in waiting in a scripted run (with labcontinue: {X} at frame 400); check() in the smoke walk.
extends RefCounted

const Book := preload("res://guide_book.gd")

const SAVE_SECS := 20.0
const LOOK_SECS := 0.5
const NEAR := 5.0          # this close to where the way in ends: nothing to offer
const NAMES := ["The Birth of Llamasoft", "Yak Goes to Peru", "16 Bit Evolution", "the Tempest Zone", "the VLM2 Tunnel",
	"In Your Hands", "Comfy Couch Years", "Space Hats 4 All", "the Lost Arcade", "the VR Holodeck"]   # (guide_book.gd PAGES)

var main: Node
var offer: Array = []      # the last visit's place, while the way in offers it: [page, feet, yaw, pitch]
var _path := ""
var _now: Array = []       # this visit's
var _saved: Array = []
var _look := 0.0
var _since := 0.0


func setup(main_: Node, userdata: String) -> void:
	main = main_
	_path = userdata.path_join("last_place.cfg")
	offer = _valid(_read())
	if not offer.is_empty() and offer[0] == 0 and (offer[1] as Vector3).distance_to(main.ENTER_AT) < NEAR: offer = []


func _read() -> Array:
	var cfg := ConfigFile.new()
	if cfg.load(_path) != OK: return []
	var page = cfg.get_value("place", "page", -1)
	var feet = cfg.get_value("place", "feet", null)
	var yaw = cfg.get_value("place", "yaw", 0.0)
	var pitch = cfg.get_value("place", "pitch", 0.0)
	if not (page is int and feet is Vector3 and yaw is float and pitch is float): return []
	if page < 0 or page >= Book.PAGES.size() or not (feet as Vector3).is_finite() or not is_finite(yaw) or not is_finite(pitch): return []
	return [page, feet, yaw, clampf(pitch, -1.4, 1.4)]


# A place kept, if one can stand there still; else its room's own.
func _valid(p: Array) -> Array:
	if p.is_empty(): return []
	if main._allowed(p[1]) and Book.page_at(main, p[1]) == p[0]: return p
	var w: Array = main.warp_places()[Book.PAGES[p[0]][3]]
	return [p[0], w[1], w[2], w[3]]


func _write(p: Array) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("place", "page", p[0])
	cfg.set_value("place", "feet", p[1])
	cfg.set_value("place", "yaw", float(p[2]))
	cfg.set_value("place", "pitch", float(p[3]))
	DirAccess.make_dir_recursive_absolute(_path.get_base_dir())
	if cfg.save(_path + ".new") != OK or DirAccess.rename_absolute(_path + ".new", _path) != OK:
		push_warning("last place: could not write " + _path)


func save() -> void:
	if _now.is_empty() or _now == _saved: return
	_write(_now)
	_saved = _now
	_since = 0.0


# Once a frame, past the way in.
func tick(delta: float) -> void:
	_look += delta
	_since += delta
	if _look < LOOK_SECS: return
	_look = 0.0
	if main._pad_ours() or not main._allowed(main.player_pos): return
	var page := Book.page_at(main, main.player_pos)
	if page < 0: return
	var new: bool = _now.is_empty() or _now[0] != page
	_now = [page, main.player_pos, wrapf(main.yaw, -PI, PI), main.pitch]
	if new or _since > SAVE_SECS: save()


# The way in's row ("" with nothing to come back to).
func row() -> String:
	return "" if offer.is_empty() else "        {X} Continue in " + NAMES[offer[0]]   # (one line: under the game's picture, not over it)


func go() -> void:
	var p := offer
	offer = []
	main.warp_to([Book.PAGES[p[0]][1], p[1], p[2], p[3]])


# (tests) Every warp's place kept and read back is the same; one in a wall is its room's.
func check() -> void:
	var was := _path
	_path = main.userdata.path_join("last_place_check.cfg")
	var wrong := 0
	var n := 0
	if NAMES.size() != Book.PAGES.size():
		wrong += 1
		push_error("last place: %d names for %d rooms" % [NAMES.size(), Book.PAGES.size()])
	for w in main.warp_places():
		var page := Book.page_at(main, w[1])
		if page < 0 or not main._allowed(w[1]): continue
		n += 1
		_write([page, w[1], w[2], w[3]])
		var got := _valid(_read())
		if got.is_empty() or got[0] != page or not (got[1] as Vector3).is_equal_approx(w[1]) or not is_equal_approx(got[2], w[2]):
			wrong += 1
			push_error("last place: %s comes back as %s" % [w[0], str(got)])
	for page in Book.PAGES.size():
		var got := _valid([page, Vector3(9999, 0, 9999), 0.0, 0.0])
		if Book.page_at(main, got[1]) != page or not main._allowed(got[1]):
			wrong += 1
			push_error("last place: room %d has no place to come back to" % page)
	DirAccess.remove_absolute(_path)
	_path = was
	print("last place: checked - %d places, %d wrong" % [n, wrong])
