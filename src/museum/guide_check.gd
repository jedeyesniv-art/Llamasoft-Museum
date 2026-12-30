# THE GUIDE BOOK'S CHECK (tests: the smoke walk, or --x=guidecheck): every way a game is played in the museum is set up
# for a moment and guide_book.gd must name it; every game must have a page, a plan, a place on it, a tile the launcher
# knows. A mistake is an ERROR line.
extends RefCounted

const Book := preload("res://guide_book.gd")
const Maps := preload("res://guide_maps.gd")

var book: Book
var named := {}
var wrong := 0


func _bad(s: String) -> void:
	wrong += 1
	push_error("guide book: " + s)


# `on` played as things stand: the state's fields put back after.
func _state(what: String, sets: Array, want: String) -> void:
	var was := []
	for s in sets:
		was.append(s[0].get(s[1]))
		s[0].set(s[1], s[2])
	var now := book.playing_now()
	for i in sets.size(): sets[i][0].set(sets[i][1], was[i])
	if now.is_empty() or now[0] != want: _bad("%s gives %s, not %s" % [what, str(now), want])
	elif now[1] != null and not "taken" in now[1]: _bad("%s: no pictures to count" % what)
	named[want] = true


func run(m: Node) -> void:
	book = m.guide
	if book.playing_now().size() > 0: _bad("something is played already")
	for s in m.screens:
		var n: int = maxi(1, s.versions.size())
		for v in n:
			var id: String = s.versions[v][2] if s.versions.size() > 0 else s.game_id
			_state("the screen %s" % id, [[m, "play", m.Play.SCREEN], [m, "play_screen", s], [s, "version", v]], Book.key_of(id))
	_state("the lawn", [[m, "play", m.Play.LAWN]], "hover_bovver")
	for i in 3: _state("the Pocket PC %d" % i, [[m.pocketpc, "held", true], [m.pocketpc, "game", i]], ["deflex", "hover_bovver_2", "grpp"][i])
	_state("the Vita", [[m.vita, "held", true]], "txk")
	var pad = m.ipad_carry.ipad
	for i in pad.GAMES.size(): _state("the iPad %d" % i, [[m.ipad_carry, "held", true], [pad, "game", i], [pad, "exhibit", m.vita.exhibit]], pad.GAMES[i][0])
	for i in 6: _state("the Panopticon %d" % (i + 1), [[m.room2, "cur", i + 1]], "syncro_ii" if i == 4 else "psychedelia" if i == 5 else "batalyx")
	for i in m.room3.DISKS.size(): _state("the disk %d" % i, [[m.room3, "at", m.room3.At.PLAY], [m.room3, "hand", i]], m.room3.DISKS[i][1])
	for i in [-1, 0, 1, 2]: _state("the Jaguar %d" % i, [[m.room4, "playing", true], [m.room4, "game", i]], ["t2k", "defender_2000", "t2500", "defender_2000"][i + 1])
	for i in 2: _state("the station %d" % i, [[m.room4.stations[i], "playing", true]], ["t3k", "t4k"][i])
	for i in 2: _state("the Zone's panel %d" % i, [[m.room4, "synth", true], [m.room4, "synth_sel", i]], ["vlm", "vlm2"][i])
	_state("the tunnel", [[m.room5, "vlm_played", true]], "vlm2")
	for i in 2: _state("the living room %d" % i, [[m.room6, "played", true], [m.room6, "game", i]], ["sg", "grrev"][i])
	_state("Neon", [[m.room6, "neon_pad", true]], "neon")
	_state("the Tower", [[m.room7, "goat_played", true]], "goatup_vr")
	for c in m.room8.arcade.cabs:
		if m.room8.arcade.TILES.has(c.id): _state("the cabinet %s" % c.id, [[m.room8.arcade, "played", c]], m.room8.arcade.TILES[c.id])
	for i in 4: _state("the holodeck %d" % i, [[m.room8, "loaded", i], [m.room8, "focus", false], [m.room8, "walk", false]], ["mino_rescue_vr", "gridrunner_vr", "txk_vr", "moose_life"][i])
	for i in 6: _state("the great screen %d" % i, [[m.room8, "synth", i], [m.room8, "focus", false], [m.room8, "walk", false]], ["vlm", "vlm2", "trip_a_tron", "colourspace_st", "psychedelia", "neon"][i])
	named["3d_labyrinth"] = true   # (the way in walked: tick)
	for g in Book.GAMES:
		if not named.has(g[0]): _bad("%s has a place in the book but no way to its stamp" % g[0])
		if m.have.asked and not m.have.tiles.has(g[3] if g[3] != "" else g[0]): _bad("%s: the launcher has no such tile" % g[0])
		var mp: Array = Maps.MAPS[Book.PAGES[g[1]][0]]
		var at := book.place(g[0])
		if at.x < mp[0] - 2.0 or at.z < mp[1] - 2.0 or at.x > mp[0] + mp[2] + 2.0 or at.z > mp[1] + mp[3] + 2.0: _bad("%s is off its plan, at %s" % [g[0], str(at)])
	for k in named:
		if not Book.GAMES.any(func(g): return g[0] == k): _bad("%s can be played but is not in the book" % k)
	var places: Array = m.warp_places()
	for p in Book.PAGES.size():
		if Book.page_at(m, places[Book.PAGES[p][3]][1]) != p: _bad("page %d's way there leads to page %d" % [p + 1, Book.page_at(m, places[Book.PAGES[p][3]][1]) + 1])
	print("guide book: checked - %d games, %d wrong" % [Book.GAMES.size(), wrong])
