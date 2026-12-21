# A film from frames (tools/museum/film_neonrev.ps1): the frames in --frames=DIR (film_NNNN.png) shown forwards, then
# backwards, one a frame - under Godot's movie writer (--write-movie X.ogv --fixed-fps 30) a loop with no seam, as
# room7.gd's curved wall plays it; with --forward only forwards (room6.gd's Space Giraffe film: an attract mode run
# backwards would show). Quits after the last.
# --ogv=FILE: that film played once, whole, to its end (tools/museum/film_small.py: the Zone's films made smaller and
# at 30 a second for the Steam Deck - the movie writer's window and rate are the new film's).
extends Control

var files: PackedStringArray = []
var order: Array[int] = []
var at := 0
var pic := TextureRect.new()
var player: VideoStreamPlayer


func _ready() -> void:
	var dir := ""
	var both := true
	var ogv := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="): dir = a.trim_prefix("--frames=")
		if a == "--forward": both = false
		if a.begins_with("--ogv="): ogv = a.trim_prefix("--ogv=")
	if ogv != "":
		set_anchors_preset(Control.PRESET_FULL_RECT)
		player = VideoStreamPlayer.new()
		var vs := VideoStreamTheora.new()
		vs.file = ogv
		player.stream = vs
		player.volume_db = -80.0
		player.expand = true
		player.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(player)
		player.finished.connect(get_tree().quit)
		player.play()
		print("film: %s, %.2f s" % [ogv, player.get_stream_length()])
		return
	for f in DirAccess.get_files_at(dir):
		if f.begins_with("film_") and (f.ends_with(".png") or f.ends_with(".jpg")): files.append(dir.path_join(f))
	files.sort()
	for i in files.size(): order.append(i)
	if both:
		for i in range(files.size() - 2, 0, -1): order.append(i)
	print("film: %d frames -> %d in the loop" % [files.size(), order.size()])
	set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(pic)
	if files.is_empty(): get_tree().quit()


func _process(_delta: float) -> void:
	if player != null: return
	if at >= order.size():
		get_tree().quit()
		return
	pic.texture = ImageTexture.create_from_image(Image.load_from_file(files[order[at]]))
	at += 1
