# crt_look.gd - THE CRT DRAWN BY THE MUSEUM (owner 2026-12-20, the Steam Deck: "I would love for this project to be
# technically light"). A game used to draw its CRT look on its own GPU, read the finished picture back and send it -
# 640 x 480 to 1280 x 960, at every refresh (Gridrunner played: 590 MB a second) - and the museum uploaded it again.
# Now retro8 --exhibit-raw sends the game's own picture (a C64's 384 x 272) and the look's settings (src/exhibit.h
# SendRaw), and this node draws the look here, on the museum's GPU: src/crt.cpp's passes, in the same order, with
# src/shaders' code ported line for line (crt/*.gdshader). Its `picture` is the finished picture, the size the game's
# window was, for the rooms' materials as before.
#   CRT+ (mode 1): the glow's levels (the picture as linear light at 320 x 200, then halved five times), the CRT.
#   CRT++ (mode 2): first the picture at 1280 x 800, the trails fed back (two passes in turn), the colour bled and the
#     trails screened over it; the glow and the CRT from that.
#   off (mode 0): the picture as it is, sharp or smooth.
# Something drawn over the game (its menu, a toast, a pause) comes as a finished picture as before: shown as it is.
# THE ORDER: each pass is a SubViewport inside the one that reads it - Godot draws a viewport's children before it.
extends Node
const PSY_W := 1280
const PSY_H := 800
const LEVELS := [Vector2i(320, 200), Vector2i(160, 100), Vector2i(80, 50), Vector2i(40, 25), Vector2i(20, 13), Vector2i(10, 7)]

var picture: ViewportTexture         # the finished picture
var raw: ImageTexture                # the game's own picture
var raw_image: Image
var full: Texture2D                  # a finished picture from the game (something drawn over it)
var look := PackedFloat32Array()     # src/exhibit.h SendRaw's floats
var showing_full := false
var active := false                  # drawing (its exhibit awake); off: everything held as it is

var _out: SubViewport
var _back: ColorRect
var _face: ColorRect
var _face_mat: ShaderMaterial
var _levels: Array[SubViewport] = []
var _level_mats: Array[ShaderMaterial] = []
var _mid: SubViewport
var _mid_mat: ShaderMaterial
var _mix: SubViewport
var _mix_mat: ShaderMaterial
var _trails: Array[SubViewport] = []
var _trail_mats: Array[ShaderMaterial] = []
var _cur: SubViewport
var _cur_mat: ShaderMaterial
var _at := 0                         # the newest trail
var _last_us := 0
# CRT++'S PASSES ONLY WHILE THEY ARE USED (owner 2026-12-21, the Steam Deck: "still a large stutter entering the Neon
# Void" - the Deck swapping; every CRT here held its CRT++ passes, four at 1280 x 800, three of them half floats,
# ~28 MB, whatever its look and asleep or not: 0.8 GB in all, the Deck's GPU sharing its memory). They are 1 x 1 until
# CRT++ is drawn, and again once the look is another or the screen has slept IDLE_FREE s; the finished picture, which
# an asleep screen shows, is kept.
const IDLE_FREE := 3.0
const LIGHT_W := 800
var wall := false                    # Psychedelia's wall (always "played"): the smaller picture on a phone all the same, its trails kept
static var light := false            # (a phone: main.gd)
var played := false                  # a visitor plays it (exhibit.gd send_tick)
var _psy_on := false
var _idle := 0.0


static func _pass(size: Vector2i, hdr: bool, shader: String) -> Array:
	var v := SubViewport.new()
	v.size = size
	v.disable_3d = true
	v.transparent_bg = false
	v.use_hdr_2d = hdr
	v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var r := ColorRect.new()
	r.size = Vector2(size)
	var m := ShaderMaterial.new()
	m.shader = load("res://crt/%s.gdshader" % shader) as Shader
	r.material = m
	v.add_child(r)
	return [v, m]


func _init() -> void:
	process_priority = 200   # (frame_end.gd CRTS: the performance log times the CRTs together)
	raw_image = Image.create_empty(16, 12, false, Image.FORMAT_RGBA8)
	raw = ImageTexture.create_from_image(raw_image)
	_out = SubViewport.new()
	_out.size = Vector2i(640, 480)
	_out.disable_3d = true
	_out.transparent_bg = false
	_out.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_out)
	_back = ColorRect.new()
	_back.color = Color(0, 0, 0)
	_out.add_child(_back)
	_face = ColorRect.new()
	_face_mat = ShaderMaterial.new()
	_face_mat.shader = load("res://crt/crt.gdshader") as Shader
	_face.material = _face_mat
	_out.add_child(_face)
	# the glow's levels, the smallest outermost (drawn last), each reading the one inside it
	var parent: Node = _out
	for i in range(LEVELS.size() - 1, -1, -1):
		var p := _pass(LEVELS[i], true, "down" if i > 0 else "blit")
		parent.add_child(p[0])
		_levels.push_front(p[0])
		_level_mats.push_front(p[1])
		parent = p[0]
	for i in range(1, LEVELS.size()):
		_level_mats[i].set_shader_parameter("prev", _levels[i - 1].get_texture())
		_level_mats[i].set_shader_parameter("size", Vector2(LEVELS[i]))
	_level_mats[0].set_shader_parameter("to_linear", true)
	var p := _pass(Vector2i(640, 400), true, "blit")   # (a picture 1280 wide halved first: each tap a 2 x 2 average)
	_mid = p[0]
	_mid_mat = p[1]
	parent.add_child(_mid)
	p = _pass(Vector2i(1, 1), true, "mix")
	_mix = p[0]
	_mix_mat = p[1]
	_mid.add_child(_mix)
	parent = _mix
	for i in 2:
		p = _pass(Vector2i(1, 1), true, "trail")
		_trails.append(p[0])
		_trail_mats.append(p[1])
		parent.add_child(p[0])
		parent = p[0]
	p = _pass(Vector2i(1, 1), false, "blit")
	_cur = p[0]
	_cur_mat = p[1]
	parent.add_child(_cur)
	_cur_mat.set_shader_parameter("pic", raw)
	_cur_mat.set_shader_parameter("pic_n", raw)
	for i in 2:
		_trail_mats[i].set_shader_parameter("prev", _trails[1 - i].get_texture())
		_trail_mats[i].set_shader_parameter("picture", _cur.get_texture())
	_mix_mat.set_shader_parameter("picture", _cur.get_texture())
	_mid_mat.set_shader_parameter("pic", _mix.get_texture())
	for i in range(1, 6): _face_mat.set_shader_parameter("glow%d" % i, _levels[i].get_texture())
	picture = _out.get_texture()
	_glow_size(false, false)


# A new picture of the game's own (RGBA bytes, w x h) and how to draw it.
func put_raw(px: PackedByteArray, w: int, h: int, lk: PackedFloat32Array) -> void:
	look = lk
	showing_full = false
	if w > 0 and h > 0:
		if raw_image.get_width() != w or raw_image.get_height() != h:
			raw_image.set_data(w, h, false, Image.FORMAT_RGBA8, px)
			raw.set_image(raw_image)
		else:
			raw_image.set_data(w, h, false, Image.FORMAT_RGBA8, px)
			raw.update(raw_image)


# The flat picture as an Image made elsewhere (raw_film.gd's worker): nothing copied here but onto the texture.
func put_image(img: Image, lk: PackedFloat32Array) -> void:
	look = lk
	showing_full = false
	if raw_image.get_width() != img.get_width() or raw_image.get_height() != img.get_height():
		raw_image = img
		raw.set_image(img)
	else:
		raw.update(img)


# A finished picture (the game drew something over itself): shown as it is, the size it is.
func put_full(tex: Texture2D, w: int, h: int) -> void:
	full = tex
	showing_full = true
	if w > 0 and h > 0 and _out.size != Vector2i(w, h): _out.size = Vector2i(w, h)


func _set_all(mode: int) -> void:
	_out.render_target_update_mode = mode
	for v in _levels: v.render_target_update_mode = mode
	_mid.render_target_update_mode = mode
	_mix.render_target_update_mode = mode
	_cur.render_target_update_mode = mode
	for v in _trails: v.render_target_update_mode = mode


# CRT++'s passes at their size, or 1 x 1 (their pictures freed).
func _psy_size(on: bool) -> void:
	if on == _psy_on: return
	_psy_on = on
	var size := Vector2i(PSY_W, PSY_H) if on else Vector2i(1, 1)
	for v in [_mix, _cur, _trails[0], _trails[1]]:
		(v as SubViewport).size = size
		((v as SubViewport).get_child(0) as ColorRect).size = Vector2(size)   # (its pass: the first child, _pass)
	_last_us = 0


# The glow's levels the same on a phone (2026-12-31: 3.5 MB a screen, 62 screens): at their size while the screen draws with a glow;
# the halved picture for them only for a wide one.
var _glow_on := true
var _mid_on := true
func _glow_size(on: bool, wide: bool) -> void:
	if not light: return
	if on != _glow_on:
		_glow_on = on
		for i in _levels.size(): _sized(_levels[i], LEVELS[i] if on else Vector2i(1, 1))
	if (on and wide) != _mid_on:
		_mid_on = on and wide
		_sized(_mid, Vector2i(640, 400) if _mid_on else Vector2i(1, 1))


static func _sized(v: SubViewport, size: Vector2i) -> void:
	v.size = size
	(v.get_child(0) as ColorRect).size = Vector2(size)


var _off := false                    # all its passes are off already
func _process(delta: float) -> void:
	if active or not _off: _set_all(SubViewport.UPDATE_DISABLED)   # (62 of them stand in the museum, 1 ms of a phone's frame: once is enough)
	_off = not active
	if not active:
		_idle += delta
		if _idle > IDLE_FREE:
			_psy_size(false)
			_glow_size(false, false)
		return
	_idle = 0.0
	_out.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if showing_full or look.size() < 44:
		_back.size = Vector2(_out.size)
		_face.position = Vector2.ZERO
		_face.size = Vector2(_out.size)
		_face_mat.set_shader_parameter("plain", 2)
		_face_mat.set_shader_parameter("pic", full)
		_face_mat.set_shader_parameter("pic_n", full)
		return
	var win := Vector2i(int(look[0]), int(look[1]))
	var small := 1.0                 # (a phone: a screen nobody plays, 1280 wide in the second room: 800 will do)
	if light and (not played or wall) and win.x > LIGHT_W:
		small = float(LIGHT_W) / win.x
		win = Vector2i(LIGHT_W, roundi(win.y * small))
	if win.x > 0 and win.y > 0 and _out.size != win: _out.size = win
	_back.size = Vector2(_out.size)
	_face.position = Vector2(look[2], look[3]) * small
	_face.size = Vector2(look[4], look[5]) * small
	var mode := int(look[16])
	if light and mode == 2 and not played: mode = 1   # (a phone: CRT++ for the game being played alone - 1.5 ms of its card each)
	var lines := Vector2(look[6], look[7])
	var rw := raw_image.get_width()
	var rh := raw_image.get_height()
	_psy_size(mode == 2)
	if mode == 0:
		_face_mat.set_shader_parameter("plain", 1 if look[8] > 0.5 else 2)
		_face_mat.set_shader_parameter("pic", raw)
		_face_mat.set_shader_parameter("pic_n", raw)
		return
	var source: Texture2D = raw
	var src_size := Vector2(rw, rh)
	var glow_z := look[23]
	var sat := look[28]
	if mode == 2:
		_psy()
		source = _mix.get_texture()
		src_size = Vector2(PSY_W, PSY_H)
		glow_z *= look[40]
		sat *= look[42]
	var fine := lines.x > 0 and lines.y > 0 and (lines.x != src_size.x or lines.y != src_size.y)
	var s := lines if fine else src_size
	if glow_z > 0.0: _glow(source, src_size)
	_face_mat.set_shader_parameter("plain", 0)
	_face_mat.set_shader_parameter("pic", source)
	_face_mat.set_shader_parameter("pic_n", source)
	_face_mat.set_shader_parameter("src", Vector4(s.x, s.y, 1.0 / s.x, 1.0 / s.y))
	_face_mat.set_shader_parameter("dst", _face.size)
	_face_mat.set_shader_parameter("beam", Vector4(look[17], look[18], look[19], look[20]))
	_face_mat.set_shader_parameter("glow", Vector4(look[21], look[22], glow_z, look[24]))
	_face_mat.set_shader_parameter("shape", Vector4(look[25], 0.0, look[26], look[27]))
	_face_mat.set_shader_parameter("colour", Vector4(sat, look[29], look[30], 1.0 if fine else 0.0))


# crt.cpp BuildGlow: the levels from `source` (1280 wide or more: halved first).
func _glow(source: Texture2D, size: Vector2) -> void:
	var from: Texture2D = source
	if size.x >= 1280:
		_mid_mat.set_shader_parameter("pic", source)
		_mid.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		from = _mid.get_texture()
	_glow_size(true, size.x >= 1280)
	_level_mats[0].set_shader_parameter("pic", from)
	for v in _levels: v.render_target_update_mode = SubViewport.UPDATE_ALWAYS


# crt.cpp RunPsy: the picture at 1280 x 800, the trails fed back, the mix.
func _psy() -> void:
	var now := Time.get_ticks_usec()
	var dt := clampf((now - _last_us) / 1e6, 0.0, 0.1) if _last_us > 0 else 0.02
	_last_us = now
	_cur_mat.set_shader_parameter("sharp", raw_image.get_width() < PSY_W)
	_cur.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var length := look[31]
	var hue := look[35]
	var h6 := hue * 6.0
	var tint := Vector3(_chan(h6, 0.0), _chan(h6, 4.0), _chan(h6, 2.0))
	# the trail's brightness for the tint: every colour fades as the default blue does (crt.cpp RunPsy)
	var lw := Vector3(0.3, 0.59, 0.11)
	var b := Vector3(_chan(0.66 * 6.0, 0.0), _chan(0.66 * 6.0, 4.0), _chan(0.66 * 6.0, 2.0))
	var ref := lw.dot(b)
	var lum := lw.dot(tint)
	var sum := tint.x + tint.y + tint.z
	var spread := tint.dot(tint) - sum * sum / 3.0
	var k := (ref - lum) / spread if spread > 1e-4 else 0.0
	var weigh := lw + (tint - Vector3.ONE * sum / 3.0) * k
	var turn := TAU * look[37] * dt
	var next := 1 - _at
	var m := _trail_mats[next]
	m.set_shader_parameter("move", Vector4(exp(-look[33] * dt), look[34] * dt, pow(0.5, dt / length) if length > 0.0 else 0.0, look[38]))
	m.set_shader_parameter("tint", Vector4(tint.x, tint.y, tint.z, 1.0 - pow(1.0 - clampf(look[36], 0.0, 0.999), dt * 50.0)))
	m.set_shader_parameter("hue", Vector4(cos(turn), sin(turn), float(PSY_W) / PSY_H * 0.92, look[39]))
	m.set_shader_parameter("weigh", Vector4(weigh.x, weigh.y, weigh.z, 0.0))
	_trails[next].render_target_update_mode = SubViewport.UPDATE_ONCE
	_at = next
	_mix_mat.set_shader_parameter("trail", _trails[next].get_texture())
	_mix_mat.set_shader_parameter("mixv", Vector4(look[32], look[41] * 10.0 / PSY_W, look[43], 0.0))
	_mix.render_target_update_mode = SubViewport.UPDATE_ALWAYS


static func _chan(h6: float, o: float) -> float:
	return clampf(absf(fmod(h6 + o, 6.0) - 3.0) - 1.0, 0.0, 1.0)
