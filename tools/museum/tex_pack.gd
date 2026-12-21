# THE PACKED TEXTURES (src/museum/look.gd: packed_of, glb) - run by tools/museum/tex_pack.py, with Godot's editor
# (its exported museum cannot compress; the editor can). Every picture the museum lays on a surface - Museum\materials,
# Museum\decals, Museum\art - and every model's own (Museum\models: .glb / .gltf, not its src\) compressed once into
# Museum\packed\<the same path>.dds (a model's: <model>.<n>.dds, its pictures in the order its file lists them): DXT1
# (no alpha, an eighth of the size) or DXT5 (alpha, a quarter), a normal map BC5, all with their mipmaps; a model's
# pictures at most MODEL_MAX a side. One already made and newer than its source is kept.
#   Godot_..._console.exe --headless --path src/museum -s tools/museum/tex_pack.gd -- --root=<repo> [--only=<part of a path>] [--all]
extends SceneTree

const MODEL_MAX := 2048
const PICTURES := ["materials", "decals", "art"]
const IMAGE_EXT := ["jpg", "jpeg", "png", "webp"]

var repo := ""
var only := ""
var redo := false
var made := 0
var kept := 0
var failed := 0
var before := 0
var after := 0


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--root="): repo = a.substr(7).replace("\\", "/").trim_suffix("/")
		elif a.begins_with("--only="): only = a.substr(7).replace("\\", "/")
		elif a == "--all": redo = true
	if repo == "":
		printerr("tex_pack: --root=<the repo> wanted")
		quit(2)
		return
	var museum := repo.path_join("Museum")
	var t0 := Time.get_ticks_msec()
	for top in PICTURES:
		for f in _files(museum.path_join(top), IMAGE_EXT):
			_picture(museum, f)
	for f in _files(museum.path_join("models"), ["glb", "gltf"]):
		if "/src/" in f: continue   # (the downloads as they came: the museum loads the copies made from them)
		_model(museum, f)
	print("tex_pack: %d made, %d kept, %d failed in %.0f s; those made %.0f MB as they were -> %.0f MB packed" % [made, kept, failed,
		(Time.get_ticks_msec() - t0) / 1000.0, before / 1048576.0, after / 1048576.0])
	quit(1 if failed > 0 else 0)


func _files(dir: String, exts: Array) -> PackedStringArray:
	var out := PackedStringArray()
	var d := DirAccess.open(dir)
	if d == null: return out
	for f in d.get_files():
		if f.get_extension().to_lower() in exts: out.append(dir.path_join(f))
	for sub in d.get_directories(): out.append_array(_files(dir.path_join(sub), exts))
	return out


func _out_of(museum: String, src: String, suffix: String) -> String:
	return museum.path_join("packed") + src.substr(museum.length()) + suffix


func _fresh(src: String, out: String) -> bool:
	return not redo and FileAccess.file_exists(out) and FileAccess.get_modified_time(out) >= FileAccess.get_modified_time(src)


func _picture(museum: String, src: String) -> void:
	if only != "" and not only in src: return
	var out := _out_of(museum, src, ".dds")
	if _fresh(src, out):
		kept += 1
		return
	var im := Image.load_from_file(src)
	if im == null:
		failed += 1
		printerr("tex_pack: can't read ", src)
		return
	var kind := src.get_file().get_basename().to_lower()
	# (one channel - roughness, AO, height: read by its red alone everywhere - as BC4, far truer than DXT1 at the same
	# size: old_stone.gdshader cuts its joints out of the AO and the height by thresholds)
	_save(im, out, kind.begins_with("normal"), 0, kind in ["rough", "ao", "height", "roughness", "displacement"])


func _model(museum: String, src: String) -> void:
	if only != "" and not only in src: return
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var imgs: Array[Texture2D] = []
	var outs := PackedStringArray()
	# (the model read only when one of its pictures is missing or older: reading Polybius's takes seconds)
	var first := _out_of(museum, src, ".0.dds")
	if _fresh(src, first):
		kept += 1
		return
	if doc.append_from_file(src, state) != OK:
		failed += 1
		printerr("tex_pack: can't read ", src)
		return
	imgs = state.get_images()
	var normals := {}
	for m in state.get_materials():
		if m is BaseMaterial3D and (m as BaseMaterial3D).normal_texture != null: normals[(m as BaseMaterial3D).normal_texture] = true
	for i in imgs.size():
		if imgs[i] == null: continue
		var im := imgs[i].get_image()
		if im == null: continue
		im = im.duplicate() as Image
		if im.is_compressed(): im.decompress()
		_save(im, _out_of(museum, src, ".%d.dds" % i), normals.has(imgs[i]), MODEL_MAX)


func _save(im: Image, out: String, normal: bool, cap: int, one := false) -> void:
	before += im.get_width() * im.get_height() * 4 * 4 / 3
	if im.has_mipmaps(): im.clear_mipmaps()
	if cap > 0 and maxi(im.get_width(), im.get_height()) > cap:
		var k := float(cap) / maxi(im.get_width(), im.get_height())
		im.resize(maxi(1, roundi(im.get_width() * k)), maxi(1, roundi(im.get_height() * k)), Image.INTERPOLATE_LANCZOS)
	if one: im.convert(Image.FORMAT_R8)
	elif im.get_format() != Image.FORMAT_RGBA8 and im.get_format() != Image.FORMAT_RGB8: im.convert(Image.FORMAT_RGBA8)
	im.generate_mipmaps(normal)
	if im.compress(Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_NORMAL if normal else Image.COMPRESS_SOURCE_GENERIC) != OK:
		failed += 1
		printerr("tex_pack: can't compress for ", out)
		return
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	if im.save_dds(out) != OK:
		failed += 1
		printerr("tex_pack: can't write ", out)
		return
	after += im.get_data_size()
	made += 1
