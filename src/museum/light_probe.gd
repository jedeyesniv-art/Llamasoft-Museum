# The screens' light, read without stopping the frame (owner 2026-12-19: "performance from the sheep tunnel through to
# the C64 room ... a stable 120"). A screen's lamps take its picture's colour (screen.gd read_light): that was the whole
# picture copied back from the graphics card and shrunk here - the frame waited for the card each time (up to 8 ms,
# every sixth frame, with a 1440 x 1080 film). Now the card shrinks the picture itself, into a 16 x 12 picture of
# its own (a SubViewport drawn once on asking: each of its pixels the average of 64 taps of its part, in light), and
# that is read back in the background (RenderingDevice.texture_get_data_async): the colours come a frame or two
# later, with no wait. One at a time; a screen asking while one is under way asks again on its next turn.
extends Node

const W := 16
const H := 12

static var _one: Node

var _vp: SubViewport
var _mat: ShaderMaterial
var _rd: RenderingDevice
var _for: WeakRef                    # the screen whose picture is being read
var _drawn := false                  # its 16 x 12 picture is being drawn this frame: read it when the frame is done
var _busy := false


# Reads screen's picture for its lamps (its lamp_colour set when the colours come). False: not now (busy, or no
# graphics card to ask - the caller reads it the old way).
static func read(screen: Node, tex: Texture2D) -> bool:
	if _one == null or not is_instance_valid(_one):
		if RenderingServer.get_rendering_device() == null: return false
		_one = (load("res://light_probe.gd") as GDScript).new()
		_one.name = "LightProbe"
		screen.get_tree().root.add_child.call_deferred(_one)
		return false
	if _one._busy or not _one.is_inside_tree(): return false
	_one._ask(screen, tex)
	return true


func _ready() -> void:
	_rd = RenderingServer.get_rendering_device()
	_vp = SubViewport.new()
	_vp.size = Vector2i(W, H)
	_vp.disable_3d = true
	_vp.transparent_bg = false
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var rect := ColorRect.new()
	rect.size = Vector2(W, H)
	_mat = ShaderMaterial.new()
	var sh := Shader.new()
	# each pixel: its part of the picture, 8 x 8 taps averaged in light (the old read's sRGB -> light per pixel), out
	# again as sRGB-like (the 8 bits kept for the dark end); the CPU turns it back into light
	sh.code = """
shader_type canvas_item;
uniform sampler2D src : filter_linear, repeat_disable;
void fragment() {
	vec2 cell = vec2(1.0) / vec2(%d.0, %d.0);
	vec2 at = floor(UV / cell) * cell;
	vec3 sum = vec3(0.0);
	for (int y = 0; y < 8; y++) {
		for (int x = 0; x < 8; x++) {
			vec3 c = texture(src, at + (vec2(float(x), float(y)) + 0.5) / 8.0 * cell).rgb;
			sum += pow(max(c, vec3(0.0)), vec3(2.2));
		}
	}
	COLOR = vec4(pow(sum / 64.0, vec3(1.0 / 2.2)), 1.0);
}
""" % [W, H]
	_mat.shader = sh
	rect.material = _mat
	_vp.add_child(rect)
	add_child(_vp)
	RenderingServer.frame_post_draw.connect(_after_draw)


func _ask(screen: Node, tex: Texture2D) -> void:
	_busy = true
	_for = weakref(screen)
	_mat.set_shader_parameter("src", tex)
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_drawn = true


func _after_draw() -> void:
	if not _drawn: return
	_drawn = false
	var rid := RenderingServer.texture_get_rd_texture(_vp.get_texture().get_rid())
	if not rid.is_valid() or _rd.texture_get_data_async(rid, 0, _got) != OK: _busy = false


func _got(data: PackedByteArray) -> void:
	_busy = false
	var screen = _for.get_ref() if _for != null else null
	if screen == null: return
	var px := 4 if data.size() >= W * H * 4 and data.size() < W * H * 8 else 8   # (RGBA8, or half floats)
	if data.size() < W * H * px: return
	var cols := PackedColorArray()
	cols.resize(W * H)
	for i in W * H:
		var c: Color
		if px == 4:
			c = Color(data[i * 4] / 255.0, data[i * 4 + 1] / 255.0, data[i * 4 + 2] / 255.0)
		else:
			c = Color(data.decode_half(i * 8), data.decode_half(i * 8 + 2), data.decode_half(i * 8 + 4))
		cols[i] = Color(pow(c.r, 2.2), pow(c.g, 2.2), pow(c.b, 2.2))
	screen.light_read(cols, W, H)


# (tests: --x=probetest - a picture half red, half blue read through the probe; its 16 x 12 printed by rows)
class _Probe:
	extends Node
	func light_read(cols: PackedColorArray, w: int, h: int) -> void:
		for y in [0, h / 2, h - 1]:
			var row := PackedStringArray()
			for x in [0, w / 4, w / 2 - 1, w / 2, w - 1]:
				var c: Color = cols[y * w + x]
				row.append("(%.2f %.2f %.2f)" % [c.r, c.g, c.b])
			print("probetest: row %d: %s" % [y, " ".join(row)])


static func selftest(at: Node) -> void:
	var img := Image.create(64, 48, false, Image.FORMAT_RGBA8)
	img.fill_rect(Rect2i(0, 0, 32, 48), Color(1, 0, 0))
	img.fill_rect(Rect2i(32, 0, 32, 48), Color(0, 0, 0.5))
	var tex := ImageTexture.create_from_image(img)
	var p := _Probe.new()
	at.add_child(p)
	for i in 20:
		if read(p, tex):
			print("probetest: asked at try %d" % i)
			return
		await at.get_tree().process_frame
	print("probetest: never asked")
