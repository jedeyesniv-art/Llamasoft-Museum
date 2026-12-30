extends Node
# THE MUSIC GOES ON TO THE NEXT TRACK (smoke_all.py museum/next_track, no window): music_player.gd with three one-second
# tunes of its own; one going round for ever was the fault (owner 2026-12-30). Quiet a while, it takes the same one up.
#   Godot --headless --path src/museum res://music_check.tscn -- --dir=<a folder for the tunes>

const MusicPlayer := preload("res://music_player.gd")
var player: Node
var heard := ""
var t := 0.0


func _ready() -> void:
	var dir := OS.get_user_data_dir()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dir="): dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(dir)
	player = MusicPlayer.new()
	add_child(player)
	for i in 3:
		var w := AudioStreamWAV.new()
		w.format = AudioStreamWAV.FORMAT_16_BITS
		w.mix_rate = 22050
		var b := PackedByteArray()
		b.resize(44100)
		w.data = b
		var path := dir.path_join("tune%d.wav" % i)
		w.save_to_wav(path)
		player.own.append(path)
	player.changed.connect(func(p: String) -> void: heard += p.get_basename().right(1))


func _process(delta: float) -> void:
	t += delta
	var quiet := t > 5.4 and t < 6.9
	player.step(delta, 0.0 if quiet else 1.0)
	if t < 9.0: return
	print("next_track: %s heard %s" % ["ok" if heard.begins_with("01201") and heard.length() >= 6 else "WRONG", heard])
	player.close()
	get_tree().quit()
