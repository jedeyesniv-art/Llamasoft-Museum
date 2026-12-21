# THE STEAM GAMES THE MUSEUM RUNS ITSELF, FROM THEIR STEAM INSTALL (owner 2026-12-20: "this should 'just work' without
# too much setup for a user"; no copies, nothing slipped in): Minotaur Arcade (Goat Up VR, Gridrunner 2018 VR),
# Polybius, Moose Life (the VR games), Akka Arrh and I, Robot (the arcade's flat ones).
# Each is started from its own Steam folder, the museum in its environment:
#  - OUR xinput1_4.dll beside it there (build\vrexhibit[\1.8]\: the stand-in, src/vrexhibit/openvr_api.cpp - as the
#    launcher puts its helpers beside Tempest 4000 and Minotaur Arcade). The game loads it as it starts; started by
#    anyone else (Steam) it does nothing but pass the real pads on - so playing from Steam is as it was.
#  - VR_OVERRIDE = build\vrexhibit\runtime: the game's own openvr_api.dll (Valve's) loads our vrclient_x64.dll there
#    instead of SteamVR, which hands OpenVR on to the stand-in. VR_CONFIG_PATH / VR_LOG_PATH: the exhibit's folder.
#  - SteamAppId: started straight from its exe, not by Steam (Akka Arrh has no steam_appid.txt; Steam must run).
#  - Minotaur Arcade: the Gridrunner Collection's opengl32.dll beside it too (src/gridrunner/ma: its launcher skipped,
#    its shaders fixed) and its gr2018_launch.txt saying "VR, a window" - the owner's own put back once it has started.
# UNDER WINE (Proton: the Steam Deck - owner 2026-12-21) a DLL beside a program is used only if Wine is told "native
# first" for it: without, the Deck's Goat Up loaded Wine's own xinput1_4 (no stand-in) and Proton's vrclient_x64 (Linux
# SteamVR: none) - "no oculus device", a crash. WINEDLLOVERRIDES set here never reaches the game (Wine reads it on the
# Linux side - docs/tempest/NOTES.md THE DECK), so wine_dlls writes Wine's per-program setting in the museum's prefix
# (HKCU\Software\Wine\AppDefaults\<exe>\DllOverrides), as the launcher's WineAppOverride does for TxK. Only the
# museum's prefix: Steam's own start of the game has its own prefix, untouched. Which games the Deck may start:
# have.gd DECK_STEAM.
extends RefCounted
const Paths := preload("res://paths.gd")
const Starter := preload("res://starter.gd")

const APPS := {"gr2018": "906110", "polybius": "906120", "moose_life": "1342740", "akka_arrh": "2005680", "i_robot": "2932910"}
const OPENVR_1_8 := ["polybius", "moose_life"]   # (their stand-in: OpenVR 1.8's interfaces - build\vrexhibit\1.8)
const EXES := {"gr2018": "MinotaurArcade.exe", "polybius": "Polybius.exe", "moose_life": "MooselifeGL.exe",
	"akka_arrh": "Project-A.exe", "i_robot": "Project-I.exe"}


# The game's folder in whichever Steam library holds it ("" - not installed): its appmanifest's installdir.
static func dir_of(tile: String) -> String:
	var app: String = APPS.get(tile, "")
	if app == "": return ""
	for lib in libraries():
		var acf := FileAccess.get_file_as_string((lib as String).path_join("steamapps/appmanifest_%s.acf" % app))
		if acf == "": continue
		for line in acf.split("\n"):
			var f := line.strip_edges().split("\"", false)
			if f.size() >= 3 and f[0] == "installdir":
				var d := (lib as String).path_join("steamapps/common").path_join(f[2])
				if DirAccess.dir_exists_absolute(d): return d
	return ""


static var _libs := []


# Steam's folder as Steam itself records it (the registry's SteamPath: Steam installed anywhere), then the usual ones.
static func _steam_roots() -> Array:
	var out := []
	var said := []
	if OS.execute("reg", PackedStringArray(["query", "HKCU\\Software\\Valve\\Steam", "/v", "SteamPath"]), said) == 0:
		for line in String(said[0] if said.size() else "").split("\n"):
			var at := line.find("REG_SZ")
			if at >= 0:
				var p := line.substr(at + 6).strip_edges().replace("\\", "/")
				if p != "": out.append(p)
	for p in ["C:/Program Files (x86)/Steam", "C:/Program Files/Steam"]:
		if not out.any(func(o): return o.to_lower() == p.to_lower()): out.append(p)
	return out


# Every Steam library (each holds steamapps/common): Steam's own folder and those its libraryfolders.vdf names.
static func libraries() -> Array:
	if not _libs.is_empty(): return _libs
	var out := []
	for steam in _steam_roots():
		if not DirAccess.dir_exists_absolute(steam): continue
		out.append(steam)
		for line in FileAccess.get_file_as_string(steam.path_join("steamapps/libraryfolders.vdf")).split("\n"):
			var l := line.strip_edges()
			if l.begins_with("\"path\""):
				var parts := l.split("\"")
				if parts.size() >= 4:
					var p := parts[3].replace("\\\\", "/")
					if not out.any(func(o): return o.to_lower().trim_suffix("/") == p.to_lower().trim_suffix("/")): out.append(p)
	_libs = out
	return out


# Before a start: our helpers beside the game, newest build (a note if one couldn't be put there; "" all well).
static func ready_game(tile: String, dir: String, root: String) -> String:
	var ours := Paths.at("build/vrexhibit/1.8/xinput1_4.dll" if tile in OPENVR_1_8 else "build/vrexhibit/xinput1_4.dll")
	var pairs := [[ours, "xinput1_4.dll"]]
	if tile == "gr2018": pairs.append([Paths.at("build/ma/opengl32.dll"), "opengl32.dll"])
	for p in pairs:
		if not FileAccess.file_exists(p[0]): return "not built: " + str(p[0]).get_file() + " (build.bat)"
		var there := dir.path_join(p[1])
		if FileAccess.get_md5(p[0]) != FileAccess.get_md5(there):
			if DirAccess.copy_absolute(p[0], there) != OK: return "couldn't put %s in its Steam folder" % p[1]
			print("steam_games: %s put beside %s" % [p[1], dir])
	if wine(): wine_dlls(tile)
	return ""


# Under Wine? (Linux's /proc seen through Wine's Z: drive; --x=fakewine in tests)
static var fake_wine := false
static func wine() -> bool:
	return fake_wine or FileAccess.file_exists("Z:/proc/stat")


# Wine told to load ours first for the game (once a run): the stand-in, its runtime's vrclient (VR_OVERRIDE),
# Minotaur Arcade's opengl32. Each of ours loads the real one by its full path in the system folder - Wine's own then.
# Four of Wine's reg.exe a game, waited for: a 130 ms frame at each one's first start (the Deck, 2026-12-21) - so
# done for the Deck's games as the museum starts, on a worker (tell_wine); a start before that is over waits for it.
static var _wine_told := {}
static var _wine_lock := Mutex.new()
static func tell_wine(tiles: Array) -> void:
	if not wine(): return
	WorkerThreadPool.add_task(func() -> void:
		for t in tiles: wine_dlls(t))


static func wine_dlls(tile: String) -> void:
	_wine_lock.lock()
	_tell(tile)
	_wine_lock.unlock()


static func _tell(tile: String) -> void:
	var exe: String = EXES.get(tile, "")
	if exe == "" or _wine_told.has(exe): return
	_wine_told[exe] = true
	var dlls := ["xinput1_4", "vrclient_x64", "vrclient"]
	if tile == "gr2018": dlls.append("opengl32")
	var key := "HKCU\\Software\\Wine\\AppDefaults\\%s\\DllOverrides" % exe
	var bad := []
	for d in dlls:
		var out := []
		if Starter.run("reg", PackedStringArray(["add", key, "/v", d, "/t", "REG_SZ", "/d", "native,builtin", "/f"]), out) != 0:
			bad.append(d)
	print("steam_games: Wine told ours first for %s (%s)%s" % [exe, ", ".join(dlls), ("; failed: " + ", ".join(bad)) if bad else ""])


# The museum in the game's environment (besides the stand-in's own BLC_VR_*): its runtime, its Steam id.
static func env(tile: String, root: String, userdata: String) -> Dictionary:
	var ud := userdata.replace("/", "\\")
	return {"VR_OVERRIDE": Paths.at("build/vrexhibit/runtime").replace("/", "\\"), "VR_CONFIG_PATH": ud,
			"VR_LOG_PATH": ud, "SteamAppId": APPS.get(tile, ""), "SteamGameId": APPS.get(tile, ""),
			"MA_GLFIX_LOG": (ud + "\\glfix.log") if tile == "gr2018" else ""}   # (Minotaur Arcade's GL fix's log: the exhibit's folder)


# Minotaur Arcade: its launcher told "VR, a window" for the museum's start (the opengl32.dll reads gr2018_launch.txt
# as the game starts); the owner's own file kept aside and put back by restore_choice once it has (or at the next
# museum start - a file of ours found left there).
const MA_CHOICE := "# The Llamasoft Museum's start (src/museum/steam_games.gd) - put back as it was once the game is up.\nmode = last\nfullscreen = 0\nstart = vr\n"
static func museum_choice(dir: String, userdata: String) -> void:
	var file := dir.path_join("gr2018_launch.txt")
	var was := FileAccess.get_file_as_string(file)
	if not was.begins_with("# The Llamasoft Museum"):
		var keep := FileAccess.open(userdata.path_join("gr2018_launch.kept"), FileAccess.WRITE)
		if keep != null: keep.store_string(was if FileAccess.file_exists(file) else "(none)")
	var f := FileAccess.open(file, FileAccess.WRITE)
	if f != null: f.store_string(MA_CHOICE)


static func restore_choice(dir: String, userdata: String) -> void:
	var file := dir.path_join("gr2018_launch.txt")
	if not FileAccess.get_file_as_string(file).begins_with("# The Llamasoft Museum"): return
	var kept := userdata.path_join("gr2018_launch.kept")
	var was := FileAccess.get_file_as_string(kept)
	if was == "(none)" or not FileAccess.file_exists(kept): DirAccess.remove_absolute(file)
	else:
		var f := FileAccess.open(file, FileAccess.WRITE)
		if f != null: f.store_string(was)
	DirAccess.remove_absolute(kept)
