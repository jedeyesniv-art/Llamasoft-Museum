# WHAT IS HERE (owner 2026-12-20): the museum's games come three ways - shipped with it, brought by the visitor (their
# own files in the Game Files folder), or bought on Steam - and a visitor may have some of the last two, or none.
# The launcher knows (llamasoft.exe --list-tiles: every tile, its status, the editions it lacks); this asks it once,
# when the museum opens, and every room asks this (main.have):
#   ready(tile[, edition])   can it be played here? (our own helpers not built yet count as here: a build's matter)
#   steam(tile)              its Steam app id ("" if it is not a Steam game)
#   open_steam(tile)         its store page: in Steam (steam://store/ID), else the web page
#   open_files()             the Game Files folder, in the file browser
# Nobody to ask (a bare checkout, no launcher built): everything is here. Tests: --x=without_<tile> (that tile not
# here), without_steam / without_byo / without_all (every Steam game / every brought one / both), as a visitor
# with none of them would see it.
extends RefCounted
const Paths := preload("res://paths.gd")
const Starter := preload("res://starter.gd")   # (the museum's programs started by it)
const SteamGames := preload("res://steam_games.gd")

const Exhibit := preload("res://exhibit.gd")
const About := preload("res://about.gd")

var tiles := {}            # tile -> {kind, target, status, missing: editions lacked}
var asked := false         # the launcher answered
var _without := PackedStringArray()
# THE STEAM DECK (owner 2026-12-20, from the Deck: "Steam games trigger a steam launch but keeps failing and
# restarting"; Goat Up: "no oculus device", then a crash): a Steam game the museum starts itself hands its start back
# to Steam under Proton, and comes up without the museum's stand-in. On the Deck every Steam game is out of order -
# its own sign: not on the Steam Deck yet (plaques.py ooo_<name>_deck). SteamDeck=1 (Steam's note); --x=deck in tests.
static var deck := false
# ANY MACHINE UNDER PROTON (2026-12-30, a player's own SteamOS box, not a Deck: Tempest 4000 heard, its screen black):
# the games started from their folders need what the Deck's do - room4.gd, room6.gd _deck_start. --x=proton in tests.
static var proton := false
# ...but these now are (owner 2026-12-21, "let's see if we can implement the Goat Up room on steamdeck"): the Deck's
# Goat Up had come up without the stand-in - Wine used its own xinput1_4 / vrclient_x64, not ours beside the game;
# steam_games.gd wine_dlls now tells Wine "ours first" for it, as the launcher does for TxK (WineAppOverride).
# (Polybius and Moose Life next, the same day: the same engine and start, their own 1.8 stand-in.)
# (Akka Arrh and I, Robot, the arcade: started as Polybius is. Space Giraffe and Gridrunner Revolution, the TV in the void, the same evening: exhibit.gd steam_exe)
const DECK_STEAM := ["gr2018", "polybius", "moose_life", "sg", "grrev", "akka_arrh", "i_robot", "t4k"]


# On the Deck, a Steam game not ready there yet (all of the tiles given: a sign standing for two closes if both are).
static func deck_closed(tiles_: Array) -> bool:
	return deck and not tiles_.any(func(t): return DECK_STEAM.has(t))


func _init(tries: PackedStringArray, userdata: String) -> void:
	deck = OS.get_environment("SteamDeck") == "1" or tries.has("deck")
	SteamGames.fake_wine = tries.has("fakewine")   # (tests: Wine's settings written on Windows too - steam_games.gd)
	proton = deck or SteamGames.wine() or tries.has("proton")
	SteamGames.tell_wine(DECK_STEAM)
	for t in tries:
		if t.begins_with("without_"): _without.append(t.substr(8))
	var exe := Paths.launcher()   # (the Collection's launcher: LlamasoftMuseum.exe in a play folder)
	if not FileAccess.file_exists(exe) and OS.get_name() != "Android": return
	var ud := userdata if userdata != "" and not userdata.is_relative_path() else Paths.at("userdata/museum")
	DirAccess.make_dir_recursive_absolute(ud)
	var file := ud.path_join("tiles.txt")
	if FileAccess.file_exists(file): DirAccess.remove_absolute(file)
	if OS.get_name() == "Android": Starter.run("launcher", PackedStringArray(["--list-tiles=" + file]), [])
	else: OS.execute(exe, PackedStringArray(["--list-tiles=" + file]))
	var f := FileAccess.open(file, FileAccess.READ)
	if f == null: return
	asked = true
	while not f.eof_reached():
		var cols := f.get_line().split("\t")
		if cols.size() < 2 or cols[0] == "": continue
		var status := cols[4].strip_edges() if cols.size() > 4 else ""
		var lacks := PackedStringArray()
		while status.contains("[missing "):   # ("... [missing vita]": an edition without its files)
			var o := status.find("[missing ")
			var e := status.find("]", o)
			if e < 0: break
			lacks.append(status.substr(o + 9, e - o - 9).strip_edges())
			status = (status.substr(0, o) + status.substr(e + 1)).strip_edges()
		tiles[cols[0]] = {"kind": cols[1], "target": cols[2] if cols.size() > 2 else "", "status": status, "missing": lacks}


# The tile a version's program id belongs to ("gridrunner_c64_native" -> "gridrunner"; the launcher's list has each
# tile's versions): for its text (about.gd). Nobody asked: the id cut back a word at a time ("gridrunner_c64").
func tile_of(id: String) -> String:
	for t in tiles:
		if tiles[t].kind == "versions" and (tiles[t].target as String).split(" ", false).has(id): return t
	var cut := id
	while cut.contains("_"):
		cut = cut.substr(0, cut.rfind("_"))
		if tiles.has(cut) or (not asked and About.has(cut)): return cut
	return id


# Can the tile (an edition of it) be played here?
func ready(tile: String, edition := "") -> bool:
	if _without.has(tile) or _without.has("all"): return false
	if (_without.has("steam") or deck_closed([tile])) and steam(tile) != "": return false
	if _without.has("byo") and steam(tile) == "" and BYO.has(tile): return false
	if not asked or not tiles.has(tile): return true
	var t: Dictionary = tiles[tile]
	if edition != "" and (t.missing as PackedStringArray).has(edition): return false
	var s: String = t.status
	return s == "" or s.begins_with("helper missing") or s.begins_with("setup needed")


# A Steam tile's app id ("" if it isn't one).
func steam(tile: String) -> String:
	if tiles.has(tile): return str(tiles[tile].target) if tiles[tile].kind == "steam" else ""
	return STEAM_IDS.get(tile, "")


# The tiles a visitor brings the files of (the rest of the optional ones are Steam's) - for the tests' without_byo.
const BYO := ["t2k", "t3k", "txk", "vlm", "vlm2", "neon", "neon_rev"]
# (Steam's ids, if the launcher wasn't asked)
const STEAM_IDS := {"sg": "27800", "grrev": "27810", "t4k": "688140", "gr2018": "906110", "polybius": "906120",
	"moose_life": "1342740", "akka_arrh": "2005680", "i_robot": "2932910"}


# Its store page: in the Steam client if there is one, else in the browser (owner: "Steam app, else browser").
func open_steam(tile: String) -> void:
	var id := steam(tile)
	if id == "": return
	var client := SteamGames.libraries().any(func(l): return FileAccess.file_exists((l as String).path_join("steam.exe")))
	Starter.open(("steam://store/" if client else "https://store.steampowered.com/app/") + id)


# The Game Files folder (gamefiles.cpp Folder: beside the launcher; in the source tree, at its top), made if not there.
static func files_dir() -> String:
	return Paths.top().path_join("Game Files")


func open_files() -> void:
	var d := files_dir()
	if not DirAccess.dir_exists_absolute(d): DirAccess.make_dir_recursive_absolute(d)
	Starter.open(d)
