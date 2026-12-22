# THE STEAM DECK'S LOGS, SENT AT ONCE (owner 2026-12-21: "let's sort out the issue where syncthing doesn't move the
# logs across, it takes a long time to go back and get them each time"). Since about 10:08 that day the Deck's
# Syncthing (2.2) has found changed files in its folders only at a full rescan - its watcher no longer tells it, with
# "Watch for Changes" on - so each walk's logs waited for the owner's manual Rescan. Now the museum asks it itself:
# Syncthing's own "scan these now" (POST /rest/db/scan on its local address, its API key read from its config.xml),
# for the folders the logs are in, at every performance line (10 s) and as the museum quits - then with "next": its
# whole folder looked at again 15 s later (the last lines, written after: Godot's own log, the launcher's).
# Under Wine only (the Deck), and only when the play folder is one of that Syncthing's folders: nothing found, nothing
# done - said once in museum.log. Test on a PC: the play folder's museum with --x=syncnudge (this PC's Syncthing).
extends RefCounted

const Paths := preload("res://paths.gd")
const SteamGames := preload("res://steam_games.gd")

# the folders (in the play folder) the logs are written to
const SUBS := ["Collection/userdata", "Collection/tempest/userdata", "Collection/lightsynth/Neon/logs",
	"Collection/lightsynth/Trip-A-Tron/userdata"]

static var _host := ""          # "http://127.0.0.1" / "https://..."
static var _port := 0
static var _key := ""
static var _folder := ""        # its folder id: the play folder
static var _task := -1
static var _said_ok := false
static var _said_fail := false


static func setup(tries: Array) -> void:
	var wine := SteamGames.wine() and not tries.has("fakewine")   # (fakewine: Wine's settings only - not this)
	if not wine and not tries.has("syncnudge"): return
	var root := Paths.top().replace("\\", "/").trim_suffix("/")
	var home := OS.get_environment("HOME")
	var mine := root                       # the play folder as Syncthing names it
	var configs := []
	if wine:
		if not root.to_upper().begins_with("Z:"):
			print("syncthing: the play folder (%s) isn't on Wine's Z: drive - not asked" % root)
			return
		mine = root.substr(2)
		if home == "" and mine.begins_with("/home/"): home = "/home/" + mine.split("/")[2]
		if home == "": home = "/home/deck"
		for c in [".local/state/syncthing", ".config/syncthing"]: configs.append("Z:" + home.path_join(c).path_join("config.xml"))
		var apps := DirAccess.get_directories_at("Z:" + home.path_join(".var/app"))   # (a Flatpak Syncthing)
		for a in apps:
			for c in [".local/state/syncthing", "config/syncthing"]:
				configs.append("Z:" + home.path_join(".var/app").path_join(a).path_join(c).path_join("config.xml"))
	else:
		configs.append(OS.get_environment("LOCALAPPDATA").replace("\\", "/").path_join("Syncthing/config.xml"))
	for cfg in configs:
		var xml := FileAccess.get_file_as_string(cfg)
		if xml == "": continue
		if _read(xml, mine, home, wine):
			print("syncthing: %s - its folder %s is the play folder: asked to scan the logs' folders as they're written" % [cfg, _folder])
			return
		print("syncthing: %s - none of its folders is the play folder (%s): not asked" % [cfg, mine])
		return
	print("syncthing: no config.xml found (%s) - not asked" % ", ".join(configs))


static func _read(xml: String, mine: String, home: String, wine: bool) -> bool:
	var gui := RegEx.create_from_string("(?s)<gui ([^>]*)>(.*?)</gui>").search(xml)
	if gui == null: return false
	var addr := RegEx.create_from_string("<address>([^<]*)</address>").search(gui.get_string(2))
	var key := RegEx.create_from_string("<apikey>([^<]*)</apikey>").search(gui.get_string(2))
	if addr == null or key == null: return false
	var a := addr.get_string(1).strip_edges()
	var colon := a.rfind(":")
	if colon < 0: return false
	_port = int(a.substr(colon + 1))
	_host = ("https://" if gui.get_string(1).contains("tls=\"true\"") else "http://") + "127.0.0.1"
	_key = key.get_string(1).strip_edges()
	var want := mine.trim_suffix("/")
	for m in RegEx.create_from_string("<folder id=\"([^\"]+)\"[^>]*? path=\"([^\"]+)\"").search_all(xml):
		var p := (m.get_string(2) as String).replace("&amp;", "&").replace("\\", "/").trim_suffix("/")
		if p.begins_with("~"): p = home + p.substr(1)
		if p == want or (not wine and p.to_lower() == want.to_lower()):
			_folder = m.get_string(1)
			return true
	return false


# Asks for the scan (a worker; one at a time). last: as the museum quits - waited for (up to 1.5 s).
static func nudge(last := false) -> void:
	if _folder == "": return
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task) and not last: return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	var q := "/rest/db/scan?folder=" + _folder.uri_encode()
	for s in SUBS: q += "&sub=" + (s as String).uri_encode()
	if last: q += "&next=15"
	if last: _post(q, 1.5)
	else: _task = WorkerThreadPool.add_task(_post.bind(q, 3.0))


static func _post(q: String, within: float) -> void:
	var c := HTTPClient.new()
	var until := Time.get_ticks_msec() + int(within * 1000.0)
	var opts: TLSOptions = TLSOptions.client_unsafe() if _host.begins_with("https") else null
	var err := c.connect_to_host(_host, _port, opts)
	var why := ""
	while err == OK and c.get_status() in [HTTPClient.STATUS_RESOLVING, HTTPClient.STATUS_CONNECTING] and Time.get_ticks_msec() < until:
		c.poll()
		OS.delay_msec(5)
	if c.get_status() == HTTPClient.STATUS_CONNECTED:
		err = c.request(HTTPClient.METHOD_POST, q, PackedStringArray(["X-API-Key: " + _key, "Content-Length: 0"]), "")
		while err == OK and c.get_status() == HTTPClient.STATUS_REQUESTING and Time.get_ticks_msec() < until:
			c.poll()
			OS.delay_msec(5)
		if c.has_response():
			var code := c.get_response_code()
			if code == 200:
				if not _said_ok: print("syncthing: scan asked - its answer 200")
				_said_ok = true
			else: why = "its answer %d" % code
		else: why = "no answer"
	else: why = "couldn't reach it at %s:%d (%s)" % [_host, _port, str(c.get_status())]
	c.close()
	if why != "" and not _said_fail:
		_said_fail = true
		print("syncthing: scan not asked - " + why)
