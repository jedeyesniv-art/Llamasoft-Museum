# THE GUIDE BOOK (owner 2026-12-23: "a museum guide book where we could stamp games we've played ... each room had its own
# page in the book, flipping them with LB/RB ... a warp menu too where you could warp to a page you're looking at ...
# pull up the guide with Start ... the title and a small map of the area showing the games in there. When played, the
# games could be stamped with a Llama decal ... save between runs ... also count games played from the Collection
# launcher"): Start (G) on the walk, over the blurred walk.
#   LB / RB (or left / right) turn the page, A goes to its room, B / Start closes.
# A PAGE A ROOM: the room boards' titles and years; its games on the left, its floor plan on the right with each game at
# its place and the visitor's arrow. The plans are baked from the museum's own floor (main.gd _allowed) into
# guide_maps.gd by --x=guidebake (guide_bake.gd): again after a room's shape has changed.
# A STAMP: a game played PLAY_SECS here with its picture running (playing_now), or started once from the launcher
# (its settings' played_<id>, read each time the book is opened). Kept in <userdata>/guide_book.cfg, one file for the
# PC and the Deck: written as the union of what is there and what is new. A game not on this machine (have.gd) is
# grey and not counted, unless it has its stamp.
# Tests: --x=guide_<page> opens it at frame 200 (+ prompts,keys_...); --x=stamps_<key>_... gives those (split by ",": one each).
extends Control

const Ui := preload("res://ui.gd")
const Paths := preload("res://paths.gd")
const Maps := preload("res://guide_maps.gd")

const PLAY_SECS := 10.0
const PAPER := Color(0.945, 0.905, 0.815)
const INK := Color(0.17, 0.11, 0.075)
const FAINT := Color(0.17, 0.11, 0.075, 0.55)
const RUST := Color(0.665, 0.275, 0.08)
const STAMP := Color(0.74, 0.13, 0.07)
const CHIP := Color(0.09, 0.075, 0.07)
const PAGE := Vector2(800, 900)       # one side of the book, in units of a 1080-high view
const TURN_SECS := 0.38
const THUMP_SECS := 0.35

# The pages: [name, title, years and machines (docs/museum/BOARDS.md), its place in main.gd warp_places]
const PAGES := [
	["hall", "THE BIRTH OF LLAMASOFT", "1981 - 1984  \u00b7  VIC-20, Commodore 64, Atari 8-bit", 0],
	["room2", "YAK GOES TO PERU", "1984 - 1987  \u00b7  Commodore 64, Atari 8-bit", 4],
	["bedroom", "16 BIT EVOLUTION", "1986 - 1992  \u00b7  Atari ST", 6],
	["tempest", "TEMPEST ZONE", "1994 - 2018  \u00b7  Atari Jaguar, Nuon, PC", 8],
	["tunnel", "VLM2 TUNNEL", "1994 - 2000  \u00b7  Jaguar CD, Nuon", 11],
	["void", "IN YOUR HANDS", "2002 - 2014  \u00b7  Pocket PC, iPhone and iPad, PlayStation Vita", 14],
	["giraffe", "COMFY COUCH YEARS", "2005 - 2009  \u00b7  Xbox 360, PC", 16],
	["tower", "SPACE HATS 4 ALL", "2011 - 2018  \u00b7  iPhone and iPad, PC, virtual reality", 18],
	["arcade", "LOST ARCADE", "1981 - 2025  \u00b7  From the coin-op years to now", 24],
	["holodeck", "THE VR HOLODECK", "1984 - 2020  \u00b7  From the Commodore 64 to virtual reality", 23],
]
# The games: [key, page, name, the launcher's tile ("": the key)]. Two entries may share a tile (a game with two places
# here): a start from the launcher stamps both.
const GAMES := [
	["3d_labyrinth", 0, "3D Labyrinth", ""], ["gridrunner", 0, "Gridrunner", ""], ["matrix", 0, "Matrix", ""],
	["hover_bovver", 0, "Hover Bovver", ""], ["deflex_v", 0, "Deflex V", ""], ["super_deflex", 0, "Super Deflex", ""],
	["abductor", 0, "Abductor", ""], ["andes_attack", 0, "Defenda / Andes Attack", ""], ["blitzkrieg", 0, "Blitzkrieg", ""],
	["ratman", 0, "Ratman", ""], ["headbangers_heaven", 0, "Headbangers Heaven", ""], ["laser_zone", 0, "Laser Zone", ""],
	["traxx", 0, "Traxx", ""], ["amc", 0, "Attack of the Mutant Camels", ""], ["rox_iii", 0, "Rox 64 / Rox III", ""],
	["metagalactic_llamas", 0, "Metagalactic Llamas", ""], ["rmc", 0, "Revenge of the Mutant Camels", ""],
	["hellgate", 0, "Hellgate", ""], ["sheep_in_space", 0, "Sheep in Space", ""],
	["ancipital", 1, "Ancipital", ""], ["psychedelia", 1, "Psychedelia", ""], ["mama_llama", 1, "Mama Llama", ""],
	["batalyx", 1, "Batalyx", ""], ["syncro", 1, "Syncro", ""], ["syncro_ii", 1, "Syncro II", ""],
	["torus", 1, "Taurus / Torus", ""], ["iridis_alpha", 1, "Iridis Alpha", ""],
	["romc", 1, "Return of the Mutant Camels", ""], ["voidrunner", 1, "Voidrunner", ""],
	["colourspace_st", 2, "Colourspace", ""], ["trip_a_tron", 2, "Trip-a-Tron", ""], ["andes_attack_st", 2, "Andes Attack", ""],
	["super_gridrunner", 2, "Super Gridrunner", ""], ["defender_2", 2, "Defender II", ""], ["photon_storm", 2, "Photon Storm", ""],
	["llamatron", 2, "Llamatron", ""], ["rmc_st", 2, "Revenge of the Mutant Camels", ""], ["hardcore", 2, "Hardcore", ""],
	["llamazap", 2, "Llamazap", ""],
	["t2k", 3, "Tempest 2000", ""], ["defender_2000", 3, "Defender 2000", ""], ["t3k", 3, "Tempest 3000", ""],
	["t2500", 3, "Tempest 2500", ""], ["t4k", 3, "Tempest 4000", ""],
	["vlm", 4, "The Virtual Light Machine", ""], ["vlm2", 4, "VLM-2", ""],
	["deflex", 5, "Deflex", ""], ["hover_bovver_2", 5, "Hover Bovver 2", ""], ["grpp", 5, "Gridrunner++", ""],
	["mino_rescue", 5, "Minotaur Rescue", ""], ["mino_minotron", 5, "Minotron: 2112", ""], ["mino_deflex", 5, "Deflex (iOS)", ""],
	["mino_goatup", 5, "GoatUp", ""], ["mino_minos", 5, "Caverns of Minos", ""], ["mino_gridrunner", 5, "Gridrunner (iOS)", ""],
	["mino_fiveaday", 5, "Five A Day", ""], ["mino_superoxwars", 5, "Super Ox Wars", ""], ["mino_goatup2", 5, "GoatUp 2", ""],
	["txk", 5, "TxK", ""], ["neon", 5, "Neon", ""],
	["sg", 6, "Space Giraffe", ""], ["grrev", 6, "Gridrunner Revolution", ""],
	["goatup_vr", 7, "Goat Up VR", "gr2018"],
	["akka_arrh", 8, "Akka Arrh", ""], ["i_robot", 8, "I, Robot", ""], ["polybius", 8, "Polybius", ""],
	["mino_rescue_vr", 9, "Minotaur Rescue VR", ""], ["gridrunner_vr", 9, "Gridrunner VR", "gr2018"],
	["txk_vr", 9, "TxK VR", "txk"], ["moose_life", 9, "Moose Life VR", ""],
]
# The launcher's and the 8-bit programs' names for a game that is another's version here
const ALIAS := {"defenda": "andes_attack", "rox_64": "rox_iii", "torus_two": "torus"}
const ICONS := {"goatup_vr": "mino_goatup", "gridrunner_vr": "gr2018", "txk_vr": "txk"}
const LLAMA := [   # (our llama: tools/steam_art.py)
	"..................X.X...", "..................XXX...", ".................XXXXX..", ".................XXXXXXX",
	".................XXXX...", ".................XXX....", ".................XXX....", ".................XXX....",
	".................XXX....", ".................XXX....", ".XX..............XXX....", "..XXXXXXXXXXXXXXXXXX....",
	"..XXXXXXXXXXXXXXXXXX....", "...XXXXXXXXXXXXXXXXX....", "...XXXXXXXXXXXXXXXX.....", "....XXXXXXXXXXXXXX......",
	"....XX.XX.....XX.XX.....", "....XX.XX.....XX.XX.....", "....XX.XX.....XX.XX.....", "....XX.XX.....XX.XX.....",
	"....XX.XX.....XX.XX.....", "...XXX.XXX...XXX.XXX...."]

var main: Node
var is_open := false
var page := 0
var stamps := {}                    # key -> when (unix time)
var seen := {}                      # keys whose stamp has been looked at (a new one comes down as its page is shown)
var note := ""                      # a stamp just given: said when the visitor is free again (main.gd _guide)
var text_scale := 1.0
var _path := ""
var _launcher := ""
var _shown := 0.0
var _turn := 1.0                    # 0 .. 1: the leaf going over
var _from := 0
var _held := {}
var _back: ColorRect
var _here := -1                     # the page of the room the visitor is in
var _thump := {}                    # key -> seconds since it came down (< 0: waits its turn)
var _played := {}                   # key -> seconds played this run
var _taken := {}                    # an exhibit -> its pictures so far
var _icon := {}
var _map := {}
var _marks := {}                    # page -> [[key, where its chip is, its place on the plan], ...] in page units
var _here_ok := {}                  # key -> it can be played on this machine
var _stamp: Texture2D


func setup(main_: Node, userdata: String, apart: bool) -> void:
	main = main_
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visible = false
	_back = ColorRect.new()
	_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.show_behind_parent = true
	var m := ShaderMaterial.new()
	m.shader = load("res://backdrop.gdshader")
	m.set_shader_parameter("blur", 4.0)
	m.set_shader_parameter("dim", 0.6)
	_back.material = m
	add_child(_back)
	_path = userdata.path_join("guide_book.cfg")
	_launcher = userdata.path_join("launcher_settings.txt") if apart else Paths.at("userdata/launcher_settings.txt")   # (a test's own)
	_read(_path)
	for t in main.tries:
		if (t as String).begins_with("stamps_"): _give((t as String).substr(7))


# ------------------------------------------------------------------------------------------------ the stamps

func _read(path: String) -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK: return
	for k in (cfg.get_section_keys("stamps") if cfg.has_section("stamps") else PackedStringArray()):
		var at: int = cfg.get_value("stamps", k, 0)
		if not stamps.has(k) or at < stamps[k]: stamps[k] = at
	for k in (cfg.get_section_keys("seen") if cfg.has_section("seen") else PackedStringArray()): seen[k] = true


func _save() -> void:
	_read(_path)   # (what another machine has added since: a synced play folder)
	var cfg := ConfigFile.new()
	for k in stamps: cfg.set_value("stamps", k, stamps[k])
	for k in seen: cfg.set_value("seen", k, true)
	DirAccess.make_dir_recursive_absolute(_path.get_base_dir())
	# (beside it first, then in its place: a museum ended half way leaves the old book, not half a one)
	if cfg.save(_path + ".new") != OK or DirAccess.rename_absolute(_path + ".new", _path) != OK:
		push_warning("guide book: could not write " + _path)


func _give(key: String) -> void:
	if stamps.has(key): return
	stamps[key] = int(Time.get_unix_time_from_system())
	_save()


# The games started from the Collection's launcher: "played_<id> = <count> <when>" in its settings.
func _from_launcher() -> void:
	var f := FileAccess.open(_launcher, FileAccess.READ)
	if f == null: return
	var new := false
	while not f.eof_reached():
		var l := f.get_line().strip_edges()
		if not l.begins_with("played_") or not l.contains("="): continue
		var id := l.get_slice("=", 0).strip_edges().substr(7)
		var v := l.substr(l.find("=") + 1).strip_edges().split(" ", false)
		if v.size() == 0 or int(v[0]) <= 0: continue
		id = ALIAS.get(id, id)
		for g in GAMES:
			if (g[3] if g[3] != "" else g[0]) == id and not stamps.has(g[0]):
				stamps[g[0]] = int(v[1]) if v.size() > 1 else 0
				new = true
	if new: _save()


# An 8-bit program's name ("rox_64_c64_native") -> its game's key.
static func key_of(id: String) -> String:
	id = id.trim_suffix("_native")
	for p in ["_vic20", "_c64", "_c16", "_a8", "_zx"]: id = id.trim_suffix(p)
	return ALIAS.get(id, id)


# What the visitor is playing now: [its key, the exhibit whose pictures show it running] ([]: nothing).
func playing_now() -> Array:
	var m := main
	if m.lab.active(): return []
	if m.play == m.Play.LAWN: return ["hover_bovver", m.lawn_game]
	if m.play == m.Play.SCREEN and m.play_screen != null:
		var s = m.play_screen
		var id: String = s.versions[s.version][2] if s.version >= 0 and s.versions.size() > s.version else s.game_id
		return [key_of(id), s.exhibit]
	if m.pocketpc != null and m.pocketpc.held: return [m.pocketpc.IDS[m.pocketpc.game], m.pocketpc.games[m.pocketpc.game]] if m.pocketpc.game >= 0 else []
	if m.vita != null and m.vita.held: return ["txk", m.vita.exhibit]
	if m.ipad_carry != null and m.ipad_carry.held:
		var pad = m.ipad_carry.ipad
		return [pad.GAMES[pad.game][0], pad.exhibit] if pad.game >= 0 and pad.exhibit != null else []
	if m.room2 != null and m.room2.cur > 0:
		var face: String = m.room2.NAMES[m.room2.cur - 1]
		return [{"SYNCRO II": "syncro_ii", "PSYCHEDELIA": "psychedelia"}.get(face, "batalyx"), m.room2.bx]
	if m.room3 != null and m.room3.at == m.room3.At.PLAY and m.room3.hand >= 0: return [m.room3.DISKS[m.room3.hand][1], m.room3.st]
	if m.room4 != null:
		if m.room4.playing:
			if m.room4.game < 0: return ["t2k", m.room4.t2k]
			return [["defender_2000", "t2500"][m.room4.game], m.room4.carts[m.room4.game]]
		for i in m.room4.stations.size():
			if m.room4.stations[i].playing: return [["t3k", "t4k"][i], null]
	if m.room5 != null and m.room5.vlm_played: return ["vlm2", m.room5.vlm2]
	if m.room6 != null:
		if m.room6.played and m.room6.game >= 0: return [["sg", "grrev"][m.room6.game], [m.room6.sg, m.room6.grr][m.room6.game]]
		if m.room6.neon_pad: return ["neon", m.room6.neon]
	if m.room7 != null and m.room7.goat_played: return ["goatup_vr", m.room7.goat.exhibit]
	if m.room8 != null:
		if m.room8.arcade.played != null:
			var c = m.room8.arcade.played
			return [m.room8.arcade.TILES[c.id], c.exhibit] if m.room8.arcade.TILES.has(c.id) else []
		if m.room8.running() and not m.room8.walking() and not m.room8.focus:
			if m.room8.loaded >= 0:
				var id: String = m.room8.GAMES[m.room8.loaded][1]
				var vr = m.room8._vr()
				return [{"rescue": "mino_rescue_vr", "gridrunner": "gridrunner_vr", "txk": "txk_vr", "moose": "moose_life"}[id],
					vr.exhibit if vr != null else m.room8.rescue]
			if m.room8.film.on(): return []
			return [_synth_key(m.room8.SYNTHS[m.room8.synth][2]), null]
	var desk: Node = m._synth_host()
	if desk != null and desk.synth_sel >= 0 and desk.synth_sel <= 2:   # (its tabs: room4.gd's third is the room, the others' Neon)
		if desk == m.room4 and desk.synth_sel == 2: return []
		return [["vlm", "vlm2", "neon"][desk.synth_sel], null]
	return []


static func _synth_key(id: String) -> String:
	return {"trip": "trip_a_tron", "cspace": "colourspace_st", "psy": "psychedelia"}.get(id, id)


# Once a frame, book open or not: a game's time in the visitor's hands counted, its stamp given.
func tick(delta: float) -> void:
	if main.lab.phase == main.lab.Phase.THROUGH and not stamps.has("3d_labyrinth"):   # (walked, not skipped)
		_stamped("3d_labyrinth")
	var now := playing_now()
	if now.is_empty() or stamps.has(now[0]): return
	if now[1] != null:   # (its pictures are coming: not its loading, nor a program that never started)
		var was: int = _taken.get(now[1], -1)
		_taken[now[1]] = now[1].taken
		if was == now[1].taken:
			_still += delta
			if _still > 0.5: return
		else: _still = 0.0
		if now[1].taken == 0: return
	_played[now[0]] = _played.get(now[0], 0.0) + delta
	if _played[now[0]] >= PLAY_SECS: _stamped(now[0])

var _still := 0.0


func _stamped(key: String) -> void:
	_give(key)
	note = "%s: stamped in your guide book" % game(key)[2]
	print("guide book: %s stamped" % key)


static func game(key: String) -> Array:
	for g in GAMES:
		if g[0] == key: return g
	return [key, 0, key, ""]


func can(g: Array) -> bool:
	if not _here_ok.has(g[0]): _here_ok[g[0]] = main.have.ready(g[3] if g[3] != "" else g[0])
	return _here_ok[g[0]]


# [stamped, to be had] on a page (-1: the whole book).
func count(p := -1) -> Array:
	var n := 0
	var all := 0
	for g in GAMES:
		if p >= 0 and g[1] != p: continue
		if stamps.has(g[0]): n += 1
		if stamps.has(g[0]) or can(g): all += 1
	return [n, all]


# ------------------------------------------------------------------------------------------------ where things are

# The page of the room a place is in (-1: between rooms).
static func page_at(m: Node, p: Vector3) -> int:
	match int(m._zone_of(p)):
		0: return 0
		1: return 1
		2: return 2
		3: return 3
		4: return 4
		7: return 6 if p.z > (m.room6.c0 + m.room6.c1) / 2.0 else 5
		8: return 7
		9: return 8 if m.room8._in_polybius(p) else 9
	return -1


# Where a game is in the museum.
func place(key: String) -> Vector3:
	var m := main
	for s in m.screens:
		var ids := [s.game_id]
		for v in s.versions: ids.append(v[2])
		for id in ids:
			if key_of(id) == key: return s.global_position + s.normal() * 1.2
	match key:
		"3d_labyrinth": return Vector3(0, 0, m.HALL_L / 2.0 - 1.0)
		"gridrunner", "matrix": return m.wall_screen.global_position + Vector3(0, 0, 1.5)
		"hover_bovver": return m.LAWN_AT
		"psychedelia": return Vector3(m.room2.east - m.room2.SIZE + 1.0, 0, m.room2.mid_z)
		"batalyx", "syncro_ii": return m.room2.middle
		"t2k", "defender_2000", "t2500": return m.room4.spot
		"t3k": return m.room4.stations[0].front
		"t4k": return m.room4.stations[1].front
		"vlm": return m.room5.warp_spot(m.room5.tx0 + 9.0)
		"vlm2": return m.room5.warp_spot(m.room5.tx0 + 22.0)
		"deflex", "hover_bovver_2", "grpp": return m.room6.table_at(0)
		"txk": return m.room6.table_at(2)
		"neon": return Vector3(m.room6.cx, 0, (m.room6.c0 + m.room6.c1) / 2.0 - 2.0)
		"sg", "grrev": return m.room6.room_world(Vector3(m.room6.cx, 0, m.room6._spot_z(1)))
		"goatup_vr": return m.room7.goat_at
	if key.begins_with("mino_") and key != "mino_rescue_vr": return m.room6.table_at(1)
	if game(key)[1] == 2: return m.room3.desk
	if game(key)[1] == 8:
		for c in m.room8.arcade.cabs:
			if m.room8.arcade.TILES.get(c.id, "") == key: return c.at + c.front() * 0.4
	return m.room8.play_at


# A page's chips: each at its game's place on the plan, moved apart where they would lie on each other.
func _marks_of(p: int) -> Array:
	if _marks.has(p): return _marks[p]
	var list := []
	var r := _plan(p)
	var mp: Array = Maps.MAPS[PAGES[p][0]]
	var s := _chip(p)
	var i := 0
	for g in GAMES:
		if g[1] != p: continue
		var w := place(g[0])
		var home := r.position + Vector2((w.x - mp[0]) / mp[2], (w.z - mp[1]) / mp[3]) * r.size
		list.append([g[0], home + Vector2.from_angle(i * 2.4) * (2.0 + i * 0.3), home])
		i += 1
	var box := MAP_BOX.grow(-s * 0.6)
	for n in 300:
		var moved := false
		for a in list.size():
			for b in range(a + 1, list.size()):
				var d: Vector2 = list[b][1] - list[a][1]
				var want := s * 1.22
				if maxf(absf(d.x), absf(d.y)) >= want: continue
				var by := (want - d.length()) / 2.0 if d.length() < want else 1.0
				var push := d.normalized() * minf(maxf(by, 0.5), 6.0)
				list[a][1] -= push
				list[b][1] += push
				moved = true
		for a in list.size(): list[a][1] = (list[a][1] as Vector2).clamp(box.position, box.end)
		if not moved: break
	_marks[p] = list
	return list


const MAP_BOX := Rect2(50, 60, 690, 740)       # on the right side of the book

func _plan(p: int) -> Rect2:
	var mp: Array = Maps.MAPS[PAGES[p][0]]
	var box := MAP_BOX.grow(-24)
	var k := minf(box.size.x / mp[2], box.size.y / mp[3])
	var size := Vector2(mp[2], mp[3]) * k
	return Rect2(box.get_center() - size / 2.0, size)


func _chip(p: int) -> float:
	var n := 0
	for g in GAMES:
		if g[1] == p: n += 1
	return 44.0 if n > 14 else 54.0 if n > 6 else 72.0


# ------------------------------------------------------------------------------------------------ the pictures

func _picture(key: String) -> Texture2D:
	if _icon.has(key): return _icon[key]
	var name: String = ICONS.get(key, key)
	var tex: Texture2D = null
	var file := Paths.at("art/panels/icons/" + name + ".png")
	if name != "" and FileAccess.file_exists(file):
		var im := Image.load_from_file(file)
		if im != null:
			im.convert(Image.FORMAT_RGBA8)
			while maxi(im.get_width(), im.get_height()) < 120: im.resize(im.get_width() * 2, im.get_height() * 2, Image.INTERPOLATE_NEAREST)
			im.generate_mipmaps()
			tex = ImageTexture.create_from_image(im)
	_icon[key] = tex
	return tex


func _map_of(p: int) -> Texture2D:
	if _map.has(p): return _map[p]
	var im := Image.new()
	im.load_png_from_buffer(Marshalls.base64_to_raw(Maps.MAPS[PAGES[p][0]][4]))
	im.generate_mipmaps()
	_map[p] = ImageTexture.create_from_image(im)
	return _map[p]


# The stamp: a red disc, our llama and a ring left out of it in the paper's cream, the ink a little uneven.
func _stamp_of() -> Texture2D:
	if _stamp != null: return _stamp
	const N := 168
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.05
	var cream := Color(1.0, 0.96, 0.88)
	var im := Image.create_empty(N, N, false, Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var d := Vector2(x + 0.5 - N / 2.0, y + 0.5 - N / 2.0).length()
			var pale := clampf(2.5 - absf(d - 72.0), 0.0, 1.0)
			var c := int(floor((x - 33) / 4.4))
			var r := int(floor((y - 36) / 4.4))
			if c >= 0 and c < 24 and r >= 0 and r < 22 and LLAMA[r][c] == "X": pale = 1.0
			var ink := STAMP.lerp(cream, clampf((noise.get_noise_2d(x, y) - 0.12) * 0.9, 0.0, 0.3))
			im.set_pixel(x, y, Color(ink.lerp(cream, pale), clampf(82.0 - d, 0.0, 1.0)))
	im.generate_mipmaps()
	_stamp = ImageTexture.create_from_image(im)
	return _stamp


# ------------------------------------------------------------------------------------------------ open, turned, closed

func open(at := -1) -> void:
	_from_launcher()
	_here = page_at(main, main.player_pos)
	page = at if at >= 0 else maxi(_here, 0)
	is_open = true
	visible = true
	_shown = 0.0
	_turn = 1.0
	for n in ["a", "b", "l", "r"]: _held[n] = true
	note = ""
	_arrive()
	queue_redraw()


func close() -> void:
	is_open = false
	visible = false


# A page come to: its new stamps come down one after another.
func _arrive() -> void:
	_thump.clear()
	var n := 0
	for g in GAMES:
		if g[1] == page and stamps.has(g[0]) and not seen.has(g[0]):
			_thump[g[0]] = -0.35 - n * 0.16
			seen[g[0]] = true
			n += 1
	if n > 0: _save()


func _press(name: String, down: bool) -> bool:
	var was: bool = _held.get(name, false)
	_held[name] = down
	return down and not was


func turn(by: int) -> void:
	_from = page
	page = posmod(page + by, PAGES.size())
	_by = by
	_turn = 0.0
	_arrive()

var _by := 1


# The pad (d < 0: none) and the keys, once a frame while it is open.
func update(d: int, delta: float) -> void:
	var btn := func(b: int) -> bool: return d >= 0 and Input.is_joy_button_pressed(d, b)
	var x := Input.get_joy_axis(d, JOY_AXIS_LEFT_X) if d >= 0 else 0.0
	var l := _press("l", btn.call(JOY_BUTTON_LEFT_SHOULDER) or btn.call(JOY_BUTTON_DPAD_LEFT) or x < -0.6 or Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_PAGEUP))
	var r := _press("r", btn.call(JOY_BUTTON_RIGHT_SHOULDER) or btn.call(JOY_BUTTON_DPAD_RIGHT) or x > 0.6 or Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_PAGEDOWN))
	var a := _press("a", btn.call(JOY_BUTTON_A) or Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_E))
	var b := _press("b", btn.call(JOY_BUTTON_B) or btn.call(JOY_BUTTON_START) or btn.call(JOY_BUTTON_BACK) or Input.is_key_pressed(KEY_G) or Input.is_key_pressed(KEY_BACKSPACE))
	if b: close()
	elif a:
		close()
		main.warp_to(main.warp_places()[PAGES[page][3]])
		main._say(PAGES[page][1], 2.5)
	elif l: turn(-1)
	elif r: turn(1)
	if _shown < 1.0 or _turn < 1.0 or _thump.size() > 0: queue_redraw()
	_shown = move_toward(_shown, 1.0, delta / 0.22)
	_turn = move_toward(_turn, 1.0, delta / TURN_SECS)
	if _turn >= 1.0:
		for k in _thump.keys():
			_thump[k] += delta
			if _thump[k] >= THUMP_SECS:
				_thump.erase(k)
				queue_redraw()


# ------------------------------------------------------------------------------------------------ drawn

var _u := 1.0
var _o := Vector2.ZERO               # the book's middle top, on the view

# A side of the book: its own units from here on, `k` of its width (a leaf half over).
func _side(right: bool, k := 1.0) -> void:
	draw_set_transform(_o if right else _o - Vector2(PAGE.x * _u * k, 0), 0.0, Vector2(_u * k, _u))


func _draw() -> void:
	if not is_open: return
	var e := smoothstep(0.0, 1.0, _shown)
	(_back.material as ShaderMaterial).set_shader_parameter("k", e)
	var v := get_viewport_rect().size
	_u = minf(v.y / 1080.0, v.x / 1700.0)
	_o = Vector2(v.x / 2.0, v.y / 2.0 - (PAGE.y / 2.0 + 28.0) * _u + (1.0 - e) * 40.0 * _u)
	modulate.a = e
	# the cover, a little larger; the leaves under the open ones
	draw_set_transform(_o, 0.0, Vector2(_u, _u))
	var cover := StyleBoxFlat.new()
	cover.bg_color = Color(0.42, 0.155, 0.045)
	cover.set_corner_radius_all(10)
	cover.shadow_color = Color(0, 0, 0, 0.5)
	cover.shadow_size = 30
	draw_style_box(cover, Rect2(-PAGE.x - 16, -14, PAGE.x * 2 + 32, PAGE.y + 28))
	for i in 3: draw_rect(Rect2(-PAGE.x - 8 + i * 3, 0, PAGE.x * 2 + 16 - i * 6, PAGE.y + 4 - i), PAPER.darkened(0.22 - i * 0.05))
	if _turn >= 1.0:
		_left(page, 1.0)
		_right(page, 1.0)
	else:   # the leaf: up from one side, down on the other
		var t := smoothstep(0.0, 1.0, _turn)
		var on := _by > 0
		_left(_from if on else page, 1.0)
		_right(page if on else _from, 1.0)
		var k := absf(cos(t * PI))
		if (t < 0.5) == on: _right(_from if on else page, maxf(k, 0.01))
		else: _left(page if on else _from, maxf(k, 0.01))
	# under it: the buttons, the whole book's count
	draw_set_transform(Vector2.ZERO)
	var y := _o.y + (PAGE.y + 58.0) * _u
	var x := _o.x - PAGE.x * _u
	var white := Color(Ui.TEXT, e)
	for row in ["{LB:\u2190}{RB:\u2192} Turn the page", "{A:Enter} Go there", "{B:G} Close"]:
		x += Ui.line(self, Vector2(x, y), 26.0 * _u, row, white, Ui.weight(500), 2.0 * _u) + 44.0 * _u
	var c := count()
	var all := "The whole book: %d of %d games" % c if c[0] < c[1] else "The whole book: every game stamped"
	var w := Ui.weight(500).get_string_size(all, HORIZONTAL_ALIGNMENT_LEFT, -1, int(24 * _u)).x
	draw_string(Ui.weight(500), Vector2(_o.x + PAGE.x * _u - w, y + 9.0 * _u), all, HORIZONTAL_ALIGNMENT_LEFT, -1, int(24 * _u), white)


# The paper of a side, darker into the spine.
func _paper(right: bool) -> void:
	draw_rect(Rect2(Vector2.ZERO, PAGE), PAPER)
	var dark := Color(0.35, 0.2, 0.08, 0.34)
	var none := Color(0.35, 0.2, 0.08, 0.0)
	var a := 0.0 if right else PAGE.x
	var b := 70.0 if right else PAGE.x - 70.0
	draw_polygon(PackedVector2Array([Vector2(a, 0), Vector2(b, 0), Vector2(b, PAGE.y), Vector2(a, PAGE.y)]), PackedColorArray([dark, none, none, dark]))


# Words, made smaller where they are wider than `wide`.
func _words(at: Vector2, s: String, size: int, colour: Color, weight := 500, wide := 9999.0) -> void:
	var f := Ui.weight(weight)
	while size > 12 and f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > wide: size -= 1
	draw_string(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)


# A name too long for its line, on two (cut at the space nearest its middle).
func _lines(s: String, size: int, wide: float) -> PackedStringArray:
	if Ui.weight(650).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= wide or not s.contains(" "): return PackedStringArray([s])
	var cut := -1
	for i in s.length():
		if s[i] == " " and (cut < 0 or absi(i - s.length() / 2) < absi(cut - s.length() / 2)): cut = i
	return PackedStringArray([s.substr(0, cut), s.substr(cut + 1)])


func _chip_at(mid: Vector2, s: float, key: String) -> void:
	var here := can(game(key)) or stamps.has(key)
	var sb := StyleBoxFlat.new()
	sb.bg_color = CHIP if here else Color(0.55, 0.5, 0.43)
	sb.set_corner_radius_all(int(s * 0.16))
	draw_style_box(sb, Rect2(mid - Vector2(s, s) / 2.0, Vector2(s, s)))
	var tex := _picture(key)
	var tint := Color(1, 1, 1, 1.0 if here else 0.35)
	if tex == null:
		var letter: String = (game(key)[2] as String).left(1)
		var w := Ui.weight(700).get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, int(s * 0.6)).x
		draw_string(Ui.weight(700), mid + Vector2(-w / 2.0, s * 0.21), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, int(s * 0.6), tint)
		return
	var size := tex.get_size()
	size *= s * 0.8 / maxf(size.x, size.y)
	draw_texture_rect(tex, Rect2(mid - size / 2.0, size), false, tint)


# The llama's stamp on a game, a little askew (its own way each); a new one coming down.
func _stamp_at(at: Vector2, s: float, key: String, right: bool, k: float) -> void:
	if not stamps.has(key): return
	var t: float = _thump.get(key, THUMP_SECS) / THUMP_SECS
	if t < 0.0: return
	var big := 1.0 + 1.3 * pow(1.0 - minf(t, 1.0), 3.0)
	var tilt := float(hash(key) % 100) / 100.0 * 0.7 - 0.35
	var base := Transform2D(0.0, Vector2(_u * k, _u), 0.0, _o if right else _o - Vector2(PAGE.x * _u * k, 0))
	draw_set_transform_matrix(base * Transform2D(tilt, at))
	draw_texture_rect(_stamp_of(), Rect2(Vector2(-s, -s) * big / 2.0, Vector2(s, s) * big), false, Color(1, 1, 1, clampf(t * 2.0, 0.0, 1.0)))
	_side(right, k)


# THE LEFT SIDE: the room's title and its games.
func _left(p: int, k: float) -> void:
	_side(false, k)
	_paper(false)
	_words(Vector2(60, 96), PAGES[p][1], 46, INK, 700, 660)
	_words(Vector2(60, 132), PAGES[p][2], 20, RUST, 600, 660)
	draw_rect(Rect2(60, 154, 670, 2), Color(RUST, 0.6))
	var list := GAMES.filter(func(g): return g[1] == p)
	var two := list.size() > 9
	var rows := ceili(list.size() / 2.0) if two else list.size()
	var tall := minf(640.0 / rows, 118.0 if rows <= 5 and not two else 84.0)
	var s := minf(tall * 0.78, 84.0)
	var wide := 330.0 if two else 670.0
	for i in list.size():
		var g: Array = list[i]
		var at := Vector2(60 + (340.0 if two and i >= rows else 0.0), 184 + (i % rows if two else i) * tall)
		_chip_at(at + Vector2(s / 2.0, tall / 2.0), s, g[0])
		var here: bool = can(g) or stamps.has(g[0])
		var fs := 21 if two else 30
		var tx := at.x + s * 1.41 + 12.0
		var lines := _lines(g[2], fs, at.x + wide - tx)
		var y := at.y + tall / 2.0 + fs * 0.36 - (0.0 if here else 8.0) - (lines.size() - 1) * fs * 0.56
		for l in lines:
			_words(Vector2(tx, y), l, fs, INK if here else FAINT, 650 if stamps.has(g[0]) else 500, at.x + wide - tx)
			y += fs * 1.12
		if not here: _words(Vector2(tx, at.y + tall / 2.0 + 20.0), "Not installed", 15, FAINT)
	for i in list.size():   # (over all the chips: a stamp may lie across two)
		var at := Vector2(60 + (340.0 if two and i >= rows else 0.0), 184 + (i % rows if two else i) * tall)
		_stamp_at(at + Vector2(s * 0.98, tall / 2.0 + s * 0.1), s * 0.86, list[i][0], false, k)
	var c := count(p)
	_words(Vector2(60, 862), "%d of %d stamped" % c if c[0] < c[1] or c[1] == 0 else "Every game here stamped", 20, INK, 600)
	if k < 1.0: draw_rect(Rect2(Vector2.ZERO, PAGE), Color(0.2, 0.1, 0.03, 0.35 * (1.0 - k)))


# THE RIGHT SIDE: the floor plan, the games at their places, the visitor.
func _right(p: int, k: float) -> void:
	_side(true, k)
	_paper(true)
	var plan := _plan(p)
	draw_texture_rect(_map_of(p), plan, false)
	var marks := _marks_of(p)
	var s := _chip(p)
	for m in marks:
		if (m[1] as Vector2).distance_to(m[2]) > s * 0.55:
			draw_line(m[1], m[2], Color(INK, 0.45), 2.0, true)
			draw_circle(m[2], 4.0, INK)
	for m in marks: _chip_at(m[1], s, m[0])
	for m in marks: _stamp_at(m[1] + Vector2(s, s) * 0.36, s * 0.78, m[0], true, k)
	if p == _here:
		var mp: Array = Maps.MAPS[PAGES[p][0]]
		var at := plan.position + Vector2((main.player_pos.x - mp[0]) / mp[2], (main.player_pos.z - mp[1]) / mp[3]) * plan.size
		at = at.clamp(plan.position + Vector2(20, 20), plan.end - Vector2(20, 20))   # (the Zone's plain, the long walks go on past the plan)
		var f := Vector2(-sin(main.yaw), -cos(main.yaw))
		var side := Vector2(-f.y, f.x)
		var arrow := PackedVector2Array([at + f * 19.0, at - f * 13.0 + side * 13.0, at - f * 6.0, at - f * 13.0 - side * 13.0])
		draw_circle(at, 25.0, Color(PAPER, 0.85))
		draw_arc(at, 25.0, 0.0, TAU, 40, RUST, 3.0, true)
		draw_colored_polygon(arrow, RUST)
		_words(Vector2(60, 862), "You are here", 20, RUST, 600)
	var n := "%d / %d" % [p + 1, PAGES.size()]
	var w := Ui.weight(600).get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	_words(Vector2(740 - w, 862), n, 20, FAINT, 600)
	if k < 1.0: draw_rect(Rect2(Vector2.ZERO, PAGE), Color(0.2, 0.1, 0.03, 0.35 * (1.0 - k)))
