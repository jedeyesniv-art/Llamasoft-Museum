extends SceneTree
# A film from numbered pictures (tools/museum/colourspace_wall.py): run with --write-movie, it shows
# <--frames=dir>/0000.png ... one a frame, <--count=N> of them, and quits. The movie's size: override.cfg.

var dir := ""
var count := 0
var shown := 0
var rect: TextureRect


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="): dir = a.substr(9)
		elif a.begins_with("--count="): count = int(a.substr(8))
	rect = TextureRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(rect)
	_show()


func _show() -> void:
	var img := Image.load_from_file(dir.path_join("%04d.png" % shown))
	if img != null: rect.texture = ImageTexture.create_from_image(img)


func _process(_delta: float) -> bool:
	shown += 1
	if shown >= count: return true
	_show()
	return false
