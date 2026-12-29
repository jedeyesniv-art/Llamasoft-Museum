# THE LIGHTSHOW'S PICTURE (theatre_show.gd says how): the synth on air and the one going out, mixed, and the visitor's
# effects over them, into one picture for the theatre (theatre.gd takes it as it takes a synth's own). Two pictures in
# turn: the trails are the last one, a little larger, dimmed, under the new.
# 4 : 3 fills the 16 : 9 picture, its top and bottom cut (as the Lightshow has it).
extends Node

const Show := preload("res://theatre_show.gd")
const W := Show.Way
const SIZE := Vector2i(1600, 900)
const CODE := """shader_type canvas_item;
uniform sampler2D a : filter_linear, repeat_disable;       // going out
uniform sampler2D b : filter_linear, repeat_disable;       // on air
uniform sampler2D last : filter_linear, repeat_disable;
uniform vec2 shapes = vec2(1.333);
uniform vec2 fade = vec2(0.0, 1.0);                        // how much of each
uniform bool brighter = false;                             // the brighter of the two, not their sum
uniform int wipe = -1;
uniform float wipe_k = 0.0;
uniform float zoom = 1.0;
uniform vec2 shift = vec2(0.0);
uniform float part = 0.0;                                  // red and blue parted
uniform float glow = 0.0;
uniform float flash = 0.0;
uniform float trail = 0.0;
const float WIDE = 16.0 / 9.0;
vec2 fit(vec2 uv, float shape) {
	uv = 1.0 - abs(1.0 - mod(uv, 2.0));                    // (past its edge: mirrored)
	vec2 s = shape < WIDE ? vec2(1.0, shape / WIDE) : vec2(WIDE / shape, 1.0);
	return 0.5 + (uv - 0.5) * s;
}
float swept(vec2 uv) {
	float d = uv.x;
	if (wipe == 1) d = 1.0 - uv.x;
	else if (wipe == 2) d = uv.y;
	else if (wipe == 3) d = 1.0 - uv.y;
	else if (wipe == 4) d = (uv.x + uv.y) * 0.5;
	else if (wipe == 5) d = length((uv - 0.5) * vec2(WIDE, 1.0)) / length(vec2(WIDE, 1.0) * 0.5);
	else if (wipe == 6) d = abs(uv.x - 0.5) * 2.0;
	else if (wipe == 7) d = abs(uv.y - 0.5) * 2.0;
	return smoothstep(0.0, 1.0, (wipe_k * 1.15 - d) / 0.15);
}
vec3 mixed(vec2 uv) {
	vec3 x = texture(a, fit(uv, shapes.x)).rgb * fade.x, y = texture(b, fit(uv, shapes.y)).rgb * fade.y;
	return brighter ? max(x, y) : x + y;
}
vec3 mixed_wiped(vec2 uv, float k) {
	return texture(a, fit(uv, shapes.x)).rgb * (1.0 - k) + texture(b, fit(uv, shapes.y)).rgb * k;
}
vec3 at(vec2 uv, float k) { return wipe >= 0 ? mixed_wiped(uv, k) : mixed(uv); }
void fragment() {
	float k = wipe >= 0 ? swept(UV) : 0.0;
	vec2 uv = 0.5 + (UV - 0.5 - shift) / zoom;
	vec3 c = at(uv, k);
	if (part > 0.0) c = vec3(at(uv + vec2(part, 0.0), k).r, c.g, at(uv - vec2(part, 0.0), k).b);
	if (glow > 0.01) {
		vec2 m = uv - 0.5;
		c += (c * 0.35 + at(0.5 + m / 1.04, k) * 0.45 + at(0.5 + m / 1.12, k) * 0.3 + at(0.5 + m / 1.25, k) * 0.18) * glow;
	}
	c *= 1.0 + flash;
	if (trail > 0.0) c = max(c, texture(last, 0.5 + mat2(vec2(0.999998, 0.0021), vec2(-0.0021, 0.999998)) * (UV - 0.5) / 1.004).rgb * trail);
	COLOR = vec4(c, 1.0);
}
"""

var picture: Texture2D
var pic_w := SIZE.x
var pic_h := SIZE.y
var _vps: Array[SubViewport] = []
var _mats: Array[ShaderMaterial] = []
var _i := 0
var _a: Object
var _b: Object
var _w := Vector2(0, 1)


func _ready() -> void:
	var sh := Shader.new()
	sh.code = CODE
	for i in 2:
		var v := SubViewport.new()
		v.size = SIZE
		v.disable_3d = true
		v.render_target_update_mode = SubViewport.UPDATE_DISABLED
		var r := ColorRect.new()
		r.size = SIZE
		var m := ShaderMaterial.new()
		m.shader = sh
		r.material = m
		v.add_child(r)
		add_child(v)
		_vps.append(v)
		_mats.append(m)
	for i in 2: _mats[i].set_shader_parameter("last", _vps[1 - i].get_texture())
	picture = _vps[0].get_texture()


func _smooth(k: float) -> float:
	return smoothstep(0.0, 1.0, k)


# show: theatre_show.gd; old, air: the two exhibits (null: none).
func step(delta: float, show: Object, old: Object, air: Object) -> void:
	var t: float = show.way_t
	var k: float = t / show.way_len if show.way_len > 0.0 else 1.0
	_a = old
	_b = air
	_w = Vector2(0, 1)
	var wipe := -1
	var brighter := false
	match show.way:
		W.FADE_IN: _w = Vector2(0, _smooth(k))
		W.CROSSFADE: _w = Vector2(1.0 - _smooth(k), _smooth(k))
		W.BURST: _w = Vector2(1.0 - _smooth(k), minf(1.0, t / 0.12))
		W.WIPE: wipe = show.wipe
		W.LIGHTEN:
			_w = Vector2(1.0 - _smooth((k - 0.55) / 0.45), _smooth(k / 0.6))
			brighter = true
		W.DUET:
			var in_ := _smooth(t / Show.DUET_IN)
			var out := 0.0 if show.duet_out < 0.0 else _smooth((t - show.duet_out) / show.duet_out_len)
			brighter = not show.added
			_w = Vector2((1.0 - 0.3 * in_) * (1.0 - out), 0.7 * in_ + 0.3 * out) if show.added else Vector2(1.0 - out, maxf(in_, out))
	if old == null: _w.x = 0.0
	if air == null: _w.y = 0.0
	_i = 1 - _i
	var m := _mats[_i]
	if old != null: m.set_shader_parameter("a", old.picture)
	if air != null: m.set_shader_parameter("b", air.picture)
	m.set_shader_parameter("shapes", Vector2(_shape(old), _shape(air)))
	m.set_shader_parameter("fade", _w)
	m.set_shader_parameter("brighter", brighter)
	m.set_shader_parameter("wipe", wipe)
	m.set_shader_parameter("wipe_k", k)
	var pulse: float = show.pulse * show.env
	m.set_shader_parameter("zoom", pow(2.0, show.size) * (1.0 + 0.06 * pulse))
	var wob := Vector2(sin(show.time * 11.3), cos(show.time * 9.7) * 16.0 / 9.0) * 2.0 / 1280.0
	m.set_shader_parameter("shift", (show.shake * Vector2(1.0, 16.0 / 9.0) * 0.03 + wob) * show.jitter)
	m.set_shader_parameter("part", (1.5 + 9.0 * show.shake.length()) * show.jitter / 1280.0 if show.jitter > 0.01 else 0.0)
	m.set_shader_parameter("glow", maxf(0.0, show.glow))
	m.set_shader_parameter("flash", 1.2 * pulse)
	# (the trails keep 0.78 .. 0.95 of themselves at 60 frames a second, as many a second at any rate)
	m.set_shader_parameter("trail", pow(lerpf(0.78, 0.95, -show.glow), delta * 60.0) if show.glow < -0.02 else 0.0)
	_vps[_i].render_target_update_mode = SubViewport.UPDATE_ONCE
	picture = _vps[_i].get_texture()
	if wipe >= 0: _w = Vector2(1.0 - k, k)


func _shape(e: Object) -> float:
	return float(e.pic_w) / float(e.pic_h) if e != null and e.pic_h > 0 else 4.0 / 3.0


# Its mean colour, for the lamp (theatre.gd): the two's.
func mean(theatre: Object) -> Color:
	var c := Color.BLACK
	if _a != null: c += theatre._mean_of(_a) * _w.x
	if _b != null: c += theatre._mean_of(_b) * _w.y
	return c
