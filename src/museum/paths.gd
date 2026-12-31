# paths.gd - WHERE THE MUSEUM FINDS THINGS (owner 2026-12-20: "The Collection is primary and the Museum is secondary,
# attached to the games and files we have available via the collection ... the Collection can run alone, the Museum
# would have zero games without it"). Every program, game file, cover and save comes through the Collection's
# folder; the museum's own files (textures, models, films, its recorded loops) sit in its own folder inside it.
#
# The museum names a thing by its place in the source tree - "build/retro8.exe", "Atari/Defender 2000 (1996).jag",
# "art/panels/icons/amc.png", "Museum/models/x.glb", "res/museum/fonts/..." - and at() says where it is:
#
#   repo name               the source tree (museum.bat, the editor)    a play folder / release (museum\museum.exe)
#   build/X                 <repo>\build\X                              <Collection>\X       (the programs)
#   art/panels/X            <repo>\art\panels\X                         <Collection>\art\X   (the covers, icons)
#   userdata/X              <repo>\build\userdata\X                     <Collection>\userdata\X
#   Museum/X                <repo>\Museum\X                             <Collection>\museum\files\X  (its own)
#   Museum/vr/X             <repo>\Museum\vr\X                          <Collection>\userdata\museum\vr\X  (made there:
#   Museum/audio/t2k, t3k   <repo>\Museum\audio\...                     <Collection>\userdata\museum\audio\...  TxK's
#                                                                       copy at its first use, the Tempest music made
#                                                                       from the game files: tempest_music.gd)
#   res/X                   <repo>\res\X                                <Collection>\museum\files\res\X
#   logs/X                  <repo>\logs\X                               <Collection>\userdata\museum\logs\X
#   src/X                   <repo>\src\X                                "" (not there)
#   anything else           <repo>\X  (a game file: Atari\, Tempest\)   <Collection>\library\X  (the game files)
#
# <Collection> = the folder of the programs (a play folder's Collection\, its launcher one up): the museum's program is
# in its museum\ folder.
extends RefCounted

static var _repo := ""
static var _collection := ""
static var _museum := ""


# Android: where our programs are (libs), and the player's folder over USB (its userdata, Game Files, Music).
static func libs() -> String:
	return _said("--libs=")
static func programs() -> PackedStringArray:
	return _said("--programs=").split(",", false)
static func outside() -> String:
	return _said("--outside=")
static func _said(what: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(what): return a.trim_prefix(what)
	return ""


static func exported() -> bool:
	return OS.has_feature("template")


static func _init_paths() -> void:
	if _collection != "": return
	if OS.get_name() == "Android":   # (MuseumActivity.java says where: the app's folder, the museum's own)
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--collection="): _collection = a.trim_prefix("--collection=")
			elif a.begins_with("--museum="): _museum = a.trim_prefix("--museum=")
	elif exported():
		_museum = OS.get_executable_path().get_base_dir()
		_collection = _museum.get_base_dir()
	else:
		_repo = ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
		_collection = _repo.path_join("build")
		_museum = _repo


# The play folder's top: the launcher and Game Files\ (one up from the programs; the source tree: its top).
static func top() -> String:
	return launcher().get_base_dir() if exported() else repo()


# The Collection's folder: its programs (build\ in the source tree).
static func collection() -> String:
	_init_paths()
	return _collection


# Where the Collection's game files are (the library).
static func library() -> String:
	_init_paths()
	return _repo if not exported() else _collection.path_join("library")


# The source tree's root ("" in a play folder: tests and tools only).
static func repo() -> String:
	_init_paths()
	return _repo


# The launcher's program.
static func launcher() -> String:
	var c := collection()
	for exe in [c.get_base_dir().path_join("LlamasoftMuseum.exe"), c.path_join("LlamasoftMuseum.exe"), c.path_join("llamasoft.exe")]:
		if FileAccess.file_exists(exe): return exe
	return c.path_join("llamasoft.exe")


# THE SMALL FILMS (owner 2026-12-21, the Deck's log: the Tempest Zone's four films decoded on the main thread, 33-44 ms
# of each Deck frame): with small_films on (main.gd: the Steam Deck; tests --x=smallfilms), a recorded film that has a
# small copy (Museum\loops\small\<name>.ogv: tools/museum/film_small.py - half size, 30 a second) is played as that.
static var small_films := false
static var phone := OS.get_name() == "Android"   # (Museum\loops\phone: two thirds the size again, film_small.py --phone)


# A recorded film's file, by its name in Museum\loops ("t2k_logo.ogv"): its small copy when small_films is on.
static func film(name: String) -> String:
	if phone:
		var s := at("Museum/loops/phone/" + name)
		if FileAccess.file_exists(s): return s
	if small_films:   # (and screen.gd / room2.gd: small_of - a film in another folder of loops)
		var s := at("Museum/loops/small/" + name)
		if FileAccess.file_exists(s): return s
	return at("Museum/loops/" + name)


# A film's Deck copy beside it (<its folder>/small/<its name>) when the small films are on and it has one; else itself.
static func small_of(ogv: String) -> String:
	if phone:
		var p := ogv.get_base_dir().path_join("phone").path_join(ogv.get_file())
		if FileAccess.file_exists(p): return p
	if not small_films: return ogv
	var s := ogv.get_base_dir().path_join("small").path_join(ogv.get_file())
	return s if FileAccess.file_exists(s) else ogv


static func at(rel: String) -> String:
	_init_paths()
	rel = rel.replace("\\", "/")
	var top := rel.get_slice("/", 0)
	var rest := rel.substr(top.length() + 1) if rel.contains("/") else ""
	if not exported():
		if top == "userdata": return _collection.path_join(rel)
		return _repo.path_join(rel)
	match top:
		"build": return _collection.path_join(rest)
		"art":
			if rest.begins_with("panels/"): return _collection.path_join("art").path_join(rest.substr(7))
			if rest == "panels": return _collection.path_join("art")
			return _museum.path_join("files").path_join(rel)
		"userdata": return _collection.path_join(rel)
		"Museum":
			for made in ["vr", "audio/t2k", "audio/t3k"]:   # (made on the player's PC from their own files)
				if rest == made or rest.begins_with(made + "/"): return _collection.path_join("userdata/museum").path_join(rest)
			return _museum.path_join("files").path_join(rest)
		"res": return _museum.path_join("files").path_join(rel)
		"logs": return _collection.path_join("userdata/museum").path_join(rel)
		"src": return ""
	return library().path_join(rel)
