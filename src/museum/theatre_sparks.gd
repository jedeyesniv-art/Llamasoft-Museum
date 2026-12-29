# THE THEATRE'S SPARKS (2026-12-29): the picture come out of the screen. Every spark starts at a bright place of the
# picture, where that place is on the screen (the dome, the tunnel), in its colour, and is blown out into the room: off
# the screen and round the visitor in a slow great ring, in from the dome, past along the tunnel. The visitor's left stick
# is a wind through them, a beat a push, the drop throws them all outwards; they part round the eye (none in one's face).
# THE PICTURE IS KEPT CLEAR ("make the sparks come out of the edges of the picture ... careful not to swamp the synth
# out"): they set off from its very edges, outwards, whatever part of it their colour is from; none is drawn between a
# seat - or the floor - and the picture; and they are dimmer while the picture is dark. Flying, one is in among them; the tunnel is all round and has them by its walls.
# All of it on the card: a particle shader that reads the picture itself. The glass has them too (the second pass: each
# again below the floor, fainter). theatre.gd steps it.
extends Node3D

const LEVELS := [["Off", 0], ["Some", 22500], ["Plenty", 90000], ["Storm", 220000]]   # (how many)
const LIGHT := 5                        # (the lighter museum - the Deck -: a fifth of them)
const LIFE := 9.0

const FLOW := """shader_type particles;
render_mode disable_force, disable_velocity;
uniform sampler2D view : source_color, filter_linear, repeat_disable;
uniform int kind = 0;                    // 0 the screen, 1 the dome, 2 the tunnel
uniform float far_off = 74.0;
uniform float curve = 150.0;
uniform float foot = 1.4;
uniform vec2 pic = vec2(117.0, 66.0);
uniform float dome_half = 0.98;
uniform float tube_r = 15.0;
uniform vec3 eye = vec3(0.0, 1.7, 0.0);
uniform vec3 wind = vec3(0.0);
uniform float kick = 0.0;                // the beat
uniform float seated = 1.0;              // (none between a seat and the picture's middle)
uniform float burst = 0.0;               // the drop
uniform float open = 0.0;
uniform float t = 0.0;
uint mix_(uint x) { x = ((x >> 16u) ^ x) * 0x45d9f3bu; x = ((x >> 16u) ^ x) * 0x45d9f3bu; return (x >> 16u) ^ x; }
float rnd(inout uint s) { s = mix_(s + 0x9e3779b9u); return float(s) / 4294967296.0; }
// How far out on the picture the eye sees a spark: 0 its middle, 1 its edge.
float out_on(vec3 p) {
	vec3 d = p - eye;
	vec2 q;
	if (kind == 1) {
		d = normalize(d);
		vec2 w = vec2(d.x, d.y * 0.8480 + d.z * 0.5299);
		float th = acos(clamp(d.y * 0.5299 - d.z * 0.8480, -1.0, 1.0)) / dome_half;
		q = w / max(length(w), 1e-5) * th * vec2(pic.y / pic.x, 1.0);
	} else {
		if (d.z > -0.05) return 9.0;
		vec3 h = eye + d * ((-far_off - eye.z) / d.z);
		h = eye + d * ((-far_off + min(h.x * h.x / (2.0 * curve), 30.0) - eye.z) / d.z);
		q = vec2(h.x / pic.x, (h.y - foot) / pic.y - 0.5) * 2.0;
	}
	return max(abs(q.x), abs(q.y));
}
void start() {
	uint s = mix_(NUMBER * 7919u + RANDOM_SEED);
	vec2 uv = vec2(0.5);
	vec3 c = vec3(0.0);
	bool lit = false;
	for (int i = 0; i < 10 && !lit; i++) {   // (a bright place: the brighter the likelier)
		uv = vec2(rnd(s), rnd(s));
		c = textureLod(view, uv, 0.0).rgb;
		float l = max(c.r, max(c.g, c.b));
		lit = l > 0.03 && l > rnd(s) * 0.8;
	}
	vec3 p = vec3(0.0, -50.0, 0.0);
	vec3 v = vec3(0.0);
	float shape = pic.x / pic.y;
	if (kind != 2) {                         // (off its edges: out to there from where the colour is)
		vec2 q = uv - 0.5;
		uv = 0.5 + q / max(max(abs(q.x), abs(q.y)), 0.001) * 0.5 * mix(0.97, 1.03, rnd(s));
	}
	if (kind == 1) {
		vec2 q = vec2((uv.x - 0.5) * shape, 0.5 - uv.y) * 2.0;
		float th = length(q) * dome_half;
		vec2 w = q / max(length(q), 1e-4) * sin(th);
		vec3 d = vec3(w.x, w.y * 0.8480 + cos(th) * 0.5299, w.y * 0.5299 - cos(th) * 0.8480);
		if (d.y < 0.02) lit = false;
		p = d * 112.0;
		v = -d * mix(6.0, 13.0, rnd(s)) + vec3(w.x, 0.0, w.y * 0.5) * mix(8.0, 18.0, rnd(s));
	} else if (kind == 2) {
		vec2 q = vec2(uv.x - 0.5, 0.5 - uv.y) * 2.0;
		float far_ = rnd(s) * tube_r * 4.0;
		p = vec3(q / max(length(q), 1e-4) * tube_r * mix(0.55, 0.96, rnd(s)) + vec2(0.0, 4.0), -far_ - 6.0);
		v = vec3(0.0, 0.0, mix(10.0, 26.0, rnd(s)));
	} else {
		float a = (uv.x - 0.5) * pic.x / curve;
		p = vec3(sin(a) * curve, foot + (1.0 - uv.y) * pic.y, curve - cos(a) * curve - far_off);
		vec3 to = normalize(vec3(-p.x * 0.35, (9.0 - p.y) * 0.5, -p.z));
		vec2 out_ = vec2((uv.x - 0.5) * pic.x, (0.5 - uv.y) * pic.y) / pic.y * 2.0;
		v = to * mix(4.0, 14.0, rnd(s)) + vec3(out_, 0.0) * mix(4.0, 16.0, rnd(s) * rnd(s)) + (vec3(rnd(s), rnd(s), rnd(s)) - 0.5) * 5.0;
	}
	TRANSFORM = mat4(1.0);
	TRANSFORM[3].xyz = p;
	VELOCITY = v;
	COLOR = vec4(c, 1.0);
	// (x its size, y its life 0 .. 1, z how bright now, w its own number; a dark picture: none)
	CUSTOM = vec4(mix(0.04, 0.17, pow(rnd(s), 4.0)), 0.0, 0.0, lit && open > 0.5 ? rnd(s) + 0.001 : 0.0);
}
void process() {
	if (CUSTOM.w > 0.0) {
		float dt = min(DELTA, 0.05);
		vec3 p = TRANSFORM[3].xyz;
		vec3 v = VELOCITY;
		CUSTOM.y += dt / LIFETIME;
		float me = CUSTOM.w;
		float band = floor(me * 6.0);                          // (they run in six ribbons)
		float in_ = fract(me * 6.0);
		vec3 wave = vec3(sin(p.y * 0.21 + t * 0.7 + band) + sin(p.z * 0.13 - t * 0.4),
			sin(p.x * 0.17 + t * 0.5) + sin(p.z * 0.23 + t * 0.6 + band * 2.0),
			sin(p.x * 0.15 - t * 0.6) + sin(p.y * 0.19 + t * 0.3 + band * 3.0));
		vec3 flow;
		if (kind == 2) {
			vec2 q = p.xy - vec2(0.0, 4.0);
			float r = max(length(q), 0.01);
			flow = vec3(vec2(-q.y, q.x) / r * 3.5 + q / r * (tube_r * 0.72 - r) * 0.8, 18.0) + wave * 0.8;
		} else {
			float r = max(length(p.xz), 0.5);
			vec2 out_ = p.xz / r;
			float turn = atan(p.z, p.x);
			float ring = 13.0 + band * 4.5 + in_ * in_ * 3.0 + 3.0 * sin(turn * 2.0 + t * 0.3 + band);
			float up = 3.5 + mod(band * 5.0, 6.0) * 2.6 + in_ * 1.5 + 3.5 * sin(turn * 3.0 - t * 0.5 + band * 2.0);
			flow.xz = vec2(-out_.y, out_.x) * (7.0 + band * 1.3) * (mod(band, 2.0) < 1.0 ? 1.0 : -1.0) - out_ * clamp((r - ring) * 0.7, -7.0, 15.0);
			flow.y = clamp((up - p.y) * 0.6, -9.0, 9.0);
			flow += wave * 1.2;
		}
		v = mix(v, flow, 1.0 - exp(-dt * (0.3 + 1.3 * smoothstep(0.05, 0.4, CUSTOM.y))));
		v += wind * dt;
		vec3 mid = kind == 2 ? vec3(p.xy - vec2(0.0, 4.0), 0.0) : p - vec3(0.0, 6.0, 0.0);
		v += normalize(mid + 1e-4) * (kick * 26.0 + burst * 150.0) * dt;
		vec3 off = p - eye;                                    // (they part round the eye)
		float near = length(off);
		v += off / max(near, 0.05) * 70.0 * smoothstep(5.0, 0.5, near) * dt;
		p += v * dt;
		if (p.y < 0.12) { p.y = 0.12; v.y = abs(v.y) * 0.5; }
		TRANSFORM[0].xyz = v;                                  // (told to the drawing: it streaks)
		TRANSFORM[3].xyz = p;
		VELOCITY = v;
		CUSTOM.z = smoothstep(0.0, 0.05, CUSTOM.y) * smoothstep(1.0, 0.72, CUSTOM.y) * smoothstep(0.7, 2.6, near) * open
			* (kind == 2 ? 1.0 : 1.0 - seated * smoothstep(1.01, 0.94, out_on(p)))
			* (0.55 + 0.45 * sin(t * (3.0 + 6.0 * me) + me * 60.0)) * (1.0 + 1.4 * kick + 2.0 * burst);
	}
}
"""

const DRAW := """shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, blend_add, depth_draw_never, skip_vertex_transform, shadows_disabled//DEPTH;
uniform float floor_y = 0.0;
uniform bool below = false;              // (the glass's: each again under the floor)
uniform float strength = 1.6;
varying flat vec3 tint;
void vertex() {
	vec4 w = MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	if (below) w.y = 2.0 * floor_y - w.y;
	vec4 c = VIEW_MATRIX * w;
	// (never under a pixel and a half across: the light it would lose, dimmed instead)
	float least = 1.5 * abs(c.z) / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y) * 2.0;
	float size = max(INSTANCE_CUSTOM.x * 2.0, least);
	float k = INSTANCE_CUSTOM.x * 2.0 / size;
	tint = COLOR.rgb * INSTANCE_CUSTOM.z * strength * mix(k, 1.0, 0.35);
	if (below) tint *= 0.16 + 0.5 * pow(1.0 - clamp(-normalize(c.xyz * mat3(VIEW_MATRIX)).y, 0.0, 1.0), 4.0);
	bool dead = INSTANCE_CUSTOM.w <= 0.0 || INSTANCE_CUSTOM.z <= 0.002;
	vec3 run = mat3(VIEW_MATRIX) * (below ? MODEL_MATRIX[0].xyz * vec3(1.0, -1.0, 1.0) : MODEL_MATRIX[0].xyz);
	run -= c.xyz / max(-c.z, 0.1) * -run.z;                // (as it goes over the view)
	float fast = length(run.xy);
	vec2 along = fast > 0.01 ? run.xy / fast : vec2(1.0, 0.0);
	float len = size + min(fast * 0.05, 1.4);
	tint *= mix(1.0, size / len, 0.45);
	vec2 at = along * VERTEX.x * len + vec2(-along.y, along.x) * VERTEX.y * size;
	if (dead) at = vec2(0.0);
	VERTEX = c.xyz + vec3(at, 0.0);
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float core = exp(-d * d * 9.0) * 2.2 + smoothstep(1.0, 0.0, d) * 0.5;
	ALBEDO = tint * core * step(d, 1.0);
}
"""

var level := 1                          # LEVELS
var sparks: GPUParticles3D
var _flow: ShaderMaterial
var _draw_mats: Array[ShaderMaterial] = []
var _light := false
var _dim := 0.5
var _t := 0.0
var _kick := 0.0
var _burst := 0.0
var _wind := Vector3.ZERO


func setup(layer: int, light: bool) -> void:
	_light = light
	var fs := Shader.new()
	fs.code = FLOW
	_flow = ShaderMaterial.new()
	_flow.shader = fs
	sparks = GPUParticles3D.new()
	sparks.amount = maxi(1, _many())
	sparks.lifetime = LIFE
	sparks.fixed_fps = 0
	sparks.interpolate = false
	sparks.local_coords = true
	sparks.process_material = _flow
	sparks.visibility_aabb = AABB(Vector3(-200, -120, -200), Vector3(400, 300, 400))
	sparks.draw_passes = 1 if light else 2
	for i in sparks.draw_passes:
		var ds := Shader.new()
		ds.code = DRAW.replace("//DEPTH", ", depth_test_disabled" if i == 1 else "")
		var m := ShaderMaterial.new()
		m.shader = ds
		m.render_priority = -20
		m.set_shader_parameter("below", i == 1)
		_draw_mats.append(m)
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		q.material = m
		sparks.set_draw_pass_mesh(i, q)
	sparks.layers = layer
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sparks.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	sparks.emitting = false
	sparks.visible = false
	add_child(sparks)


func _many() -> int:
	return int(LEVELS[level][1]) / (LIGHT if _light else 1)


func beat(strength: float) -> void: _kick = maxf(_kick, 0.35 + 0.65 * strength)
func drop() -> void: _burst = 1.0


# on: there is a picture up. th: the theatre. eye: where the visitor's is (global). push: the left stick, -1 .. 1.
func step(delta: float, on: bool, th: Node3D, eye: Vector3, push: Vector2, glass: float, seated: float) -> void:
	_t += delta
	_kick *= exp(-delta * 7.0)
	_burst *= exp(-delta * 2.2)
	var most := _many()
	var run := on and most > 0
	if run and sparks.amount != most: sparks.amount = most   # (begun afresh. Not amount_ratio: a shader of one's own has to heed that itself)
	if run and not sparks.emitting:
		sparks.visible = true
		sparks.emitting = true
		sparks.restart()
	elif not run and sparks.emitting:
		sparks.emitting = false
	if not run and th.opened <= 0.0: sparks.visible = false
	if not sparks.visible: return
	_wind = _wind.lerp(Vector3(push.x * 22.0, maxf(0.0, -push.y) * 8.0, push.y * 22.0), 1.0 - exp(-delta * 5.0))
	_tell("view", th._view)
	_tell("kind", th.kind_now)
	_tell("far_off", th.far_off)
	_tell("curve", th.CURVE)
	_tell("foot", th.FOOT)
	_tell("pic", th.pic)
	_tell("dome_half", deg_to_rad(th.DOME_HALF[th.size]))
	_tell("tube_r", th.TUBE_R[th.size])
	_tell("eye", eye - global_position)
	_tell("wind", _wind)
	_tell("kick", _kick)
	_tell("burst", _burst)
	_tell("open", th.opened if run else 0.0)
	_tell("t", _t)
	_tell("seated", seated)
	# (a dark picture: its sparks no brighter than it can stand)
	var top := maxf(th._mean.r, maxf(th._mean.g, th._mean.b))
	_dim = lerpf(_dim, lerpf(0.4, 1.0, clampf(sqrt(top) * 2.2, 0.0, 1.0)), 1.0 - exp(-delta * 2.0))
	for i in _draw_mats.size():
		_draw_mats[i].set_shader_parameter("floor_y", global_position.y)
		_draw_mats[i].set_shader_parameter("strength", (glass if i == 1 else 1.0) * 1.7 * _dim)


func _tell(name_: String, v: Variant) -> void:
	_flow.set_shader_parameter(name_, v)
