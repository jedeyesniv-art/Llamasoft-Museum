# tex_phone.gd - run by tools/museum/tex_phone.py (Godot's editor program, headless): THE PHONE'S TEXTURES. Museum\packed holds
# the PC's formats (DXT, BC4, BC5); phones have ETC2 / EAC. Each .dds -> Museum\packed_phone\<the same>.tex: 6 int32 (magic
# "LMTX", width, height, mipmaps 0 / 1, Godot's Image.Format, bytes) and the pixels; surfaces and models at most `most` across.
extends SceneTree

func _init() -> void:
	var a := OS.get_cmdline_user_args()   # from, to, list file
	var files := FileAccess.get_file_as_string(a[2]).split("\n", false)
	var done := [0]
	var lock := Mutex.new()
	var g := WorkerThreadPool.add_group_task(func(i: int) -> void:
		_one(a[0].path_join(files[i]), a[1].path_join(files[i].trim_suffix(".dds") + ".tex"), 2048 if files[i].begins_with("art/") else 512)
		lock.lock()
		done[0] += 1
		lock.unlock(), files.size(), -1, true)
	WorkerThreadPool.wait_for_group_task_completion(g)
	print("tex_phone: %d done" % done[0])
	quit()


func _one(from: String, to: String, most: int) -> void:
	var im := Image.new()
	if im.load_dds_from_buffer(FileAccess.get_file_as_bytes(from)) != OK:
		printerr("tex_phone: can't read " + from)
		return
	var was := im.get_format()
	if im.is_compressed() and im.decompress() != OK:
		printerr("tex_phone: can't unpack " + from)
		return
	im.clear_mipmaps()
	var big := maxi(im.get_width(), im.get_height())
	if most > 0 and big > most:
		var k := float(most) / big
		im.resize(maxi(4, roundi(im.get_width() * k)), maxi(4, roundi(im.get_height() * k)), Image.INTERPOLATE_LANCZOS)
	im.generate_mipmaps(was == Image.FORMAT_RGTC_RG)
	var ch := Image.USED_CHANNELS_RGB
	match was:
		Image.FORMAT_RGTC_RG: ch = Image.USED_CHANNELS_RG
		Image.FORMAT_RGTC_R: ch = Image.USED_CHANNELS_R
		Image.FORMAT_DXT5, Image.FORMAT_DXT3: ch = Image.USED_CHANNELS_RGBA
	if im.compress_from_channels(Image.COMPRESS_ETC2, ch) != OK: printerr("tex_phone: can't pack " + from)
	var data := im.get_data()
	DirAccess.make_dir_recursive_absolute(to.get_base_dir())
	var f := FileAccess.open(to, FileAccess.WRITE)
	for v in [0x58544D4C, im.get_width(), im.get_height(), 1 if im.has_mipmaps() else 0, im.get_format(), data.size()]: f.store_32(v)
	f.store_buffer(data)
