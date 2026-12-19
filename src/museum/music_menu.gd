extends RefCounted
# THE MUSIC BOX'S MENU (music.gd): the games as ALBUMS, then an album's TRACKS - a list any panel can show. The
# panel owns the pad and the card; this holds where the visitor is, moves, and draws itself into a rectangle.
#   move(dy)    up / down the list (it scrolls)
#   choose()    A: an album opens; a track -> [album id, track number]; an extra row -> [its key]; else []
#   back()      left / B: out of an album (true: it went up; false: it was at the albums already)
#   draw()      into the panel's own _draw
# extras: rows after the albums that are not albums ([[key, words]] - "the PC's sound").

const Ui := preload("res://ui.gd")
const SHOWN := 9                    # rows on screen

var box: Node                       # music.gd
var extras: Array = []
var at_album := -1                  # -1: the albums; else the album open
var cursor := 0
var scroll := 0
var _album_cursor := 0


func rows() -> int:
	if at_album < 0: return box.albums.size() + extras.size()
	return box.albums[at_album].tracks.size() if at_album < box.albums.size() else 0


func move(dy: int) -> void:
	var n := rows()
	if n <= 0: return
	cursor = clampi(cursor + dy, 0, n - 1)
	scroll = clampi(scroll, cursor - SHOWN + 1, cursor)
	scroll = clampi(scroll, 0, maxi(0, n - SHOWN))


func choose() -> Array:
	if at_album < 0:
		if cursor < box.albums.size():
			_album_cursor = cursor
			at_album = cursor
			cursor = 0
			scroll = 0
			return []
		var x: int = cursor - box.albums.size()
		return [extras[x][0]] if x < extras.size() else []
	if cursor < rows(): return [box.albums[at_album].id, cursor]
	return []


func back() -> bool:
	if at_album < 0: return false
	at_album = -1
	cursor = _album_cursor
	scroll = 0
	move(0)
	return true


# To the track playing (the panel opened): its album open, the cursor on it.
func show_track(id: String, n: int) -> void:
	for i in box.albums.size():
		if box.albums[i].id == id:
			_album_cursor = i
			at_album = i
			cursor = clampi(n, 0, maxi(0, rows() - 1))
			scroll = 0
			move(0)
			return
	at_album = -1
	cursor = 0
	scroll = 0


static func _time(secs: int) -> String:
	return "%d:%02d" % [secs / 60, secs % 60] if secs > 0 else ""


# Into `r` on canvas item `ci`: u = the panel's unit, e = its fade; now_id / now_n = the track playing (lit);
# now_extra = the extra row that is on.
func draw(ci: CanvasItem, r: Rect2, u: float, e: float, now_id: String, now_n: int, now_extra: String) -> void:
	var white := Color(Ui.TEXT, e)
	var dim := Color(Ui.DIM, e)
	var faint := Color(Ui.FAINT, e)
	var accent := Color(Ui.ACCENT, e)
	var row_h := r.size.y / SHOWN
	var fs := int(16.0 * u)
	if not box.listed:
		ci.draw_string(Ui.weight(420), Vector2(r.position.x, r.position.y + row_h * 0.7), "Looking for the games' music...", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, dim)
		return
	var n: int = rows()
	if n == 0:
		ci.draw_string(Ui.weight(420), Vector2(r.position.x, r.position.y + row_h * 0.7), "No game with music was found on this machine", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, dim)
		return
	for k in mini(SHOWN, n - scroll):
		var i := scroll + k
		var y := r.position.y + k * row_h
		var sel := i == cursor
		var name := ""
		var right := ""
		var lit := false
		if at_album < 0:
			if i < box.albums.size():
				var a: Dictionary = box.albums[i]
				name = a.title
				right = "1 track" if a.tracks.size() == 1 else "%d tracks" % a.tracks.size()
				lit = a.id == now_id and now_extra == ""
			else:
				name = extras[i - box.albums.size()][1]
				lit = extras[i - box.albums.size()][0] == now_extra
		else:
			var t: Dictionary = box.albums[at_album].tracks[i]
			name = "%d   %s" % [i + 1, t.title]
			right = _time(int(t.secs))
			lit = box.albums[at_album].id == now_id and i == now_n and now_extra == ""
		if sel:
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(1, 1, 1, 0.09 * e)
			sb.set_corner_radius_all(int(5.0 * u))
			ci.draw_style_box(sb, Rect2(r.position.x - 10.0 * u, y + 1.0 * u, r.size.x + 20.0 * u, row_h - 2.0 * u))
		var f := Ui.weight(600 if sel else 420)
		var col := accent if lit else white if sel else dim
		var by := y + row_h * 0.68
		var rw := Ui.weight(420).get_string_size(right, HORIZONTAL_ALIGNMENT_LEFT, -1, int(14.0 * u)).x if right != "" else 0.0
		ci.draw_string(f, Vector2(r.position.x + (14.0 * u if lit else 0.0), by), name, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - rw - 24.0 * u, fs, col)
		if lit: ci.draw_circle(Vector2(r.position.x + 4.0 * u, by - 5.5 * u), 3.0 * u, accent)
		if right != "": ci.draw_string(Ui.weight(420), Vector2(r.position.x + r.size.x - rw, by), right, HORIZONTAL_ALIGNMENT_LEFT, -1, int(14.0 * u), faint)
	# more above / below
	var k2 := 4.0 * u
	var mx := r.position.x + r.size.x + 14.0 * u
	if scroll > 0: ci.draw_polyline(PackedVector2Array([Vector2(mx - k2, r.position.y + 10.0 * u), Vector2(mx, r.position.y + 10.0 * u - k2), Vector2(mx + k2, r.position.y + 10.0 * u)]), faint, 2.0 * u, true)
	if scroll + SHOWN < n: ci.draw_polyline(PackedVector2Array([Vector2(mx - k2, r.end.y - 10.0 * u), Vector2(mx, r.end.y - 10.0 * u + k2), Vector2(mx + k2, r.end.y - 10.0 * u)]), faint, 2.0 * u, true)
