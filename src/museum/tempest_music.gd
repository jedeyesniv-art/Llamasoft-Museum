# tempest_music.gd - THE MUSEUM'S TEMPEST 3000 MUSIC, MADE ON THE PLAYER'S PC (owner 2026-12-20: "The release needs to
# be as standalone as possible. All users need to do is fill the Game Files folder"). Two of the museum's sounds are
# copies of Tempest 3000's own tracks - a game file, so never shipped: they are made once, at the museum's start, by
# the Collection's music box (build\musicbox.exe: --album=t3k, read from the Collection's Tempest 3000.nuz) when the
# game file is there and they aren't. Under a second each.
#   track01_vlm.wav  the Tempest Zone's VLM2 hears track 1 at x0.0008 (its effect 91, the yellow and green oils, only
#                    shows on very quiet sound: room4.gd), 32-bit float so the quiet copy keeps its detail
#   track18.wav      the VLM2 tunnel's tune, at its own level (room5.gd: VLM2 hears it, the visitor too)
# Where: Museum/audio/t3k (paths.gd: the repo's Museum\audio\t3k - tools/museum/t3k_music.py made those; a play
# folder's userdata\museum\audio\t3k). Tempest 2000's tunes need nothing made: without files the Zone plays them
# from the cartridge through the music box as it goes (room4.gd _playlist).
extends RefCounted
const Paths := preload("res://paths.gd")
const Starter := preload("res://starter.gd")

const MADE := [
	["track01_vlm.wav", 0, ["--gain=0.0008", "--float"]],
	["track18.wav", 17, ["--float"]],
]


static func make() -> void:
	var box := Paths.at("build/musicbox.exe")
	if not Starter.has(box): return
	var dir := Paths.at("Museum/audio/t3k")
	for m in MADE:
		var out := dir.path_join(m[0])
		if FileAccess.file_exists(out): continue
		DirAccess.make_dir_recursive_absolute(dir)
		var args := PackedStringArray(["--album=t3k", "--track=%d" % m[1], "--out=" + out.replace("/", "\\"),
			"--root=" + Paths.library().replace("/", "\\")]) + PackedStringArray(m[2])
		var said := []
		var code := OS.execute(box, args, said, true) if OS.get_name() != "Android" else Starter.run(box, args, said)
		if code == 0: print("tempest music: made ", out)
		else: print("tempest music: not made (", m[0], ": no Tempest 3000 here?) ", str(said[0] if said.size() else "").strip_edges())
