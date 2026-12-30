# THE HOLODECK'S THEATRE (2026-12-29, "something like an imax theatre, with a large possibly slightly curved screen in
# an otherwise dark and classy environment"; minimal: no seats, no walls). A lightsynth picked in the holodeck: the grid
# peels away from the visitor's feet to the horizon, the floor under it is black glass, and a curved screen opens far
# before them - its picture stands in the floor and lights what little there is. Ended: the same, backwards.
#   floor_code()      the holodeck's grid shader, floor and overhead: the grid, and the glass it gives way to
#   setup(...)        the screen, the soft picture (a small blurred copy: the floor's gloss, the glow round the screen)
#   step(...)         each frame: whether a synth is on, its picture
# The room (room8.gd) says when, runs the synths and has the pad; theatre_strip.gd is the controls.
# THE VIEWS (2026-12-29: "carry on ... with the extra display options"): Screen; Dome - the picture all round and overhead,
# its middle ahead and up, mirrored past its edges, its one seam behind and under the floor; Tunnel - the
# picture's edges round the visitor, and out from there along the walls, mirrored on and on, ahead and behind alike; Depth - the room's
# (room8.gd: vlm_stack.gd, neon_cloud.gd), only the floor's reflection is made here. Dome and Tunnel are one shell round
# the play spot whose shader meets the eye's ray with a sphere or a tube (AROUND): the floor does the same with its own.
# The floor finds the screen's picture by arithmetic (the ray off the glass to the cylinder the screen is part of): no
# second camera, right for each eye in VR and from wherever one walks.
# THE AIR AND THE FLOOR (2026-12-29): theatre_sparks.gd, the picture's own light come loose; HAZE, low mist on the glass
# and a breath of it above, lit by the picture (a few steps along each ray; Off: not drawn); the LIQUID floor, whose
# reflection every beat sends a ring through. The seats: three on the floor, two
# up at the middle of the screen (high_off: how far for how much of the view).
extends Node3D

const Sparks := preload("res://theatre_sparks.gd")

const HIGH := 66.0                      # the picture: at most this high ...
const WIDE := 117.0                     # ... and this wide (m, along the curve): 4 : 3 is 88 x 66, 16 : 9 117 x 66
const FOOT := 1.4                       # its foot above the floor
const CURVE := 150.0                    # the radius of its curve
const GLOW := 16.0                      # the glow round it
const SEATS := [["Front", 56.0], ["Middle", 74.0], ["Back", 108.0], ["Balcony", 0.74], ["Full view", 0.97]]   # how far off it stands; the last two, up in the air: how much of the view it fills
const HIGH_SEATS := 3                   # (from this one on)
enum { SCREEN_VIEW, DOME, TUNNEL, DEPTH }
const VIEWS := ["Screen", "Dome", "Tunnel", "Depth"]
const SIZES := ["Large", "Medium", "Small"]     # (SEATS' three, in the Dome and the Tunnel)
const DOME_R := 120.0
const DOME_HALF := [72.0, 56.0, 42.0]   # the picture's half height on the dome (degrees)
const TUBE_R := [11.0, 15.0, 21.0]
const FLOORS := [["Dark", 0.0], ["Soft", 0.5], ["Mirror", 1.0], ["Liquid", 1.35]]
const LIQUID := 3
const HAZES := [["Off", 0.0], ["Light", 0.45], ["Thick", 1.0]]
const RINGS := 6
const RING_V := 26.0                    # a beat's ring over the floor (m/s)
const FORM := 2.6                       # the grid gives way (s)
const OPEN := 1.8                       # the screen opens
const SHUT := 0.6
const REACH := 260.0                    # the wave's last ring (m)

# (the surround: a ray from `o` (the play spot's floor the middle, metres) to the picture: its uv, how far along the ray,
# how far out from the picture's middle: 1 its edge)
const AROUND := """
uniform int kind = 0;                    // 0 the screen, 1 the dome, 2 the tunnel
uniform float dome_r = 120.0;
uniform float dome_half = 0.98;
uniform float tube_r = 15.0;
uniform float turn = 0.0;                // (the tunnel's slow twist)
const float TUBE_Y = 4.0;
const vec2 LIFT = vec2(0.5299, 0.8480);  // (the dome's middle: 32 degrees up)
vec2 mirrored(vec2 uv) { return 1.0 - abs(1.0 - mod(uv, 2.0)); }
vec3 around(vec3 o, vec3 ray, float shape) {
	if (kind == 1) {
		float b = dot(o, ray);
		float t = -b + sqrt(max(b * b - dot(o, o) + dome_r * dome_r, 0.0));
		vec3 d = (o + ray * t) / dome_r;
		vec2 p = vec2(d.x, d.y * LIFT.y + d.z * LIFT.x);
		float th = acos(clamp(d.y * LIFT.x - d.z * LIFT.y, -1.0, 1.0)) / dome_half;
		p = p / max(length(p), 1e-5) * th * 0.5;
		return vec3(0.5 + p.x / shape, 0.5 - p.y, th);
	}
	vec2 q = vec2(o.x, o.y - TUBE_Y);
	float a = max(dot(ray.xy, ray.xy), 1e-7), b = dot(q, ray.xy);
	float t = (-b + sqrt(max(b * b - a * (dot(q, q) - tube_r * tube_r), 0.0))) / a;
	vec2 p = (q + ray.xy * t) / tube_r;
	float s = -(o.z + ray.z * t) / (tube_r * 1.1);       // (ahead: +)
	// (the picture's edge round the visitor, and out from there both ways, mirrored again and again as it goes. Ahead it
	// was its middle, drawn to a point - owner 2026-12-29: "a strange shape. And THEN I turned around and woooooow")
	float rho = 1.0 + abs(s);
	float w = turn * log(1.0 + abs(s)) * sign(s);
	p = mat2(vec2(cos(w), sin(w)), vec2(-sin(w), cos(w))) * p;
	return vec3(0.5 + p.x * rho * 0.5, 0.5 - p.y * rho * 0.5, rho);
}
float shown(float out_, float up) {         // (it opens from its middle out)
	return smoothstep(0.0, 1.0, up * 5.0 - out_ + 0.2) * step(0.001, up);
}
"""

const SHELL := """shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, blend_add, depth_draw_never;
//AROUND
uniform sampler2D view : source_color, filter_linear, repeat_disable;
uniform vec3 play = vec3(0.0);
uniform vec2 pic = vec2(117.0, 66.0);
uniform float light = 0.0;
uniform float open = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 ray = normalize(wp - CAMERA_POSITION_WORLD);
	vec3 u = around(CAMERA_POSITION_WORLD - play, ray, pic.x / pic.y);
	ALBEDO = texture(view, mirrored(u.xy)).rgb * shown(u.z, open) * light * 0.85;
}
"""

const MIST := """shader_type spatial;
render_mode unshaded, fog_disabled, cull_front, blend_add, depth_draw_never, depth_test_disabled;
uniform sampler2D soft : source_color, filter_linear, repeat_disable;
uniform sampler2D noise : filter_linear, repeat_enable;
uniform vec3 play = vec3(0.0);
uniform vec2 pic = vec2(117.0, 66.0);
uniform float foot = 1.4;
uniform float far_off = 74.0;
uniform float curve = 150.0;
uniform int kind = 0;
uniform vec3 mean = vec3(0.0);
uniform float amount = 0.0;              // (0 .. 1, the beat's breath in it)
uniform float t = 0.0;
uniform int steps = 12;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 ray = normalize(wp - CAMERA_POSITION_WORLD);
	vec3 e = CAMERA_POSITION_WORLD - play;
	float most = 120.0;
	if (ray.y < -0.0005) most = min(most, max(e.y, 0.0) / -ray.y);
	float grain = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	vec3 c = vec3(0.0);
	float was = 0.0;
	for (int i = 0; i < steps; i++) {
		float f = (float(i) + 0.4 + 0.6 * grain) / float(steps);
		float at = most * f * f;
		float dt = at - was;
		was = at;
		vec3 p = e + ray * at;
		vec2 g = p.xz * 0.013;
		float n = textureLod(noise, g + vec2(t * 0.004, t * 0.0025), 0.0).r * 0.65 + textureLod(noise, g * 2.7 - vec2(t * 0.007, t * 0.003), 0.0).r * 0.35;
		float h = max(p.y, 0.0);
		float dens = 0.09 * exp(-h / 1.3) * smoothstep(0.3, 0.75, n) + 0.0045 * exp(-h / 26.0) * (0.5 + n);
		vec3 l = mean;
		if (kind == 0) {                               // (the nearest of the screen, less the further from it)
			float d = p.z + far_off - p.x * p.x / (2.0 * curve);
			vec2 uv = vec2(p.x / pic.x + 0.5, 1.0 - (h + 4.0 - foot) / pic.y);
			vec2 out_ = max(abs(uv - 0.5) - 0.5, vec2(0.0)) * pic;
			l = textureLod(soft, clamp(uv, vec2(0.04), vec2(0.96)), 0.0).rgb;
			l = mix(l, mean, smoothstep(15.0, 80.0, d)) * smoothstep(-3.0, 3.0, d) * 34.0 / (22.0 + max(d, 0.0) + length(out_));
		} else l = mix(mean, textureLod(soft, vec2(0.5) + p.xy * vec2(0.006, -0.006), 0.0).rgb, 0.5) * 0.8;
		c += l * dens * dt * exp(-at * 0.012);
	}
	ALBEDO = c * amount + (grain - 0.5) / 1200.0 * step(0.001, amount);
}
"""

const GRID := """shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform vec3 colour = vec3(0.2, 0.46, 0.27);   // (owner 2026-12-17: muted, "like the 90s holodeck" - no glow)
uniform float cell = 1.0;
uniform float lit = 1.0;
// the theatre
uniform bool over = false;               // (the grid overhead: gone altogether, the screen stands higher than it)
uniform float wave = -10.0;              // the grid is gone inside this ring round the play spot (m)
uniform float glass = 0.0;               // the floor's gloss
uniform vec3 play = vec3(0.0);
uniform float far_off = 74.0;
uniform float curve = 120.0;
uniform float foot = 1.4;
uniform vec2 pic = vec2(88.0, 66.0);
uniform float light = 0.0;
uniform float open = 0.0;
uniform vec2 rings[6];                   // the beats on the liquid floor: each ring's radius (m), its strength
uniform vec2 ring_at = vec2(0.0);        // (their middle, from the play spot)
uniform float liquid = 0.0;
uniform float now = 0.0;
uniform bool apart = false;              // (Depth: no wall there, only its light in the floor)
uniform vec3 mean = vec3(0.0);           // the picture's mean colour
uniform sampler2D view : source_color, filter_linear, repeat_disable;
uniform sampler2D soft : source_color, filter_linear, repeat_disable;
//AROUND
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float inside(vec2 uv, vec2 edge) {
	vec2 h = vec2(0.5, 0.5 * open);
	vec2 d = smoothstep(h + edge, h - edge, abs(uv - 0.5));
	return d.x * d.y;
}
void fragment() {
	vec2 g = wp.xz / cell;
	vec2 w = max(fwidth(g), vec2(1e-4));
	vec2 l = abs(fract(g - 0.5) - 0.5) / (w * 1.2);
	float line = 1.0 - min(min(l.x, l.y), 1.0);
	float far = clamp(max(w.x, w.y) * 1.6, 0.0, 1.0);          // (lines finer than a pixel: their average instead)
	float d = length(wp.xz - CAMERA_POSITION_WORLD.xz);
	float v = mix(line, 0.12, far) * exp(-d * 0.01);
	float r = length(wp.xz - play.xz);
	float gone = 1.0 - smoothstep(wave - 5.0, wave, r);
	float rim = wave > 0.0 ? exp(-abs(r - wave) * 0.6) : 0.0;  // (the ring's front: the lines brighter as they go)
	if (over && gone > 0.99) discard;
	vec3 c = colour * v * lit * (1.0 - gone) * (1.0 + 1.5 * rim);
	if (!over && light > 0.0 && gone > 0.0) {
		vec3 to_eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		vec3 ray = vec3(-to_eye.x, abs(to_eye.y), -to_eye.z);
		float crest = 0.0;
		if (liquid > 0.0) {
			vec2 off = wp.xz - play.xz - ring_at;
			float ro = max(length(off), 0.01);
			float slope = 0.0;
			for (int i = 0; i < 6; i++) {
				float x = (ro - rings[i].x) / 2.6;
				float k = rings[i].y * exp(-x * x * 0.5);
				slope += k * sin(x * 4.0);
				crest += k * max(0.0, cos(x * 4.0));
			}
			vec2 sl = off / ro * slope * 0.5;
			sl += vec2(sin(wp.x * 0.31 + wp.z * 0.17 + now * 0.9) + sin(wp.z * 0.53 - now * 0.7), sin(wp.z * 0.29 - wp.x * 0.13 + now * 0.8) + sin(wp.x * 0.47 + now * 0.6)) * 0.006;
			sl *= liquid * clamp(to_eye.y * 4.0, 0.3, 1.0);
			ray = normalize(ray + vec3(sl.x, 0.0, sl.y));
			ray.y = max(ray.y, 0.002);
		}
		vec2 o = wp.xz - vec2(play.x, play.z - far_off + curve);
		float a = dot(ray.xz, ray.xz), b = dot(o, ray.xz), q = dot(o, o) - curve * curve;
		float disc = b * b - a * q;
		if (kind > 0) {
			vec3 p = wp - play;
			vec3 e = CAMERA_POSITION_WORLD - play;
			float shape = pic.x / pic.y;
			bool past = kind == 1 ? length(p) > dome_r : p.x * p.x > tube_r * tube_r - TUBE_Y * TUBE_Y;
			if (past && !apart) {               // (the floor beyond the dome's foot, the tunnel's wall: the wall itself)
				vec3 u = around(e, -to_eye, shape);
				c += texture(view, mirrored(u.xy)).rgb * shown(u.z, open) * light * 0.85;
			} else if (!past) {
				float grain = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5;
				vec3 sharp = vec3(0.0), blur = vec3(0.0);
				for (int i = -2; i <= 2; i++) {
					vec3 r2 = normalize(ray + vec3(0.0, (float(i) + grain) * 0.022, 0.0));
					vec3 u = around(p, r2, shape);
					float k = shown(u.z, open);
					sharp += texture(view, mirrored(u.xy)).rgb * k;
					blur += texture(soft, mirrored(u.xy)).rgb * k;
				}
				float cosine = clamp(to_eye.y, 0.0, 1.0);
				float fresnel = 0.05 + 0.95 * pow(1.0 - cosine, 4.0);
				// (at the wall's foot it meets the wall: as bright as it is, all but)
				c += mix(sharp, blur, 0.55) / 5.0 * fresnel * 0.7 * glass * light * gone;
			}
		} else if (q < 0.0 && a > 1e-6) {
			float t = (-b + sqrt(disc)) / a;
			vec2 h = o + ray.xz * t;
			float along = atan(h.x, -h.y) * curve;
			vec2 uv = vec2(along / pic.x + 0.5, 1.0 - (t * ray.y - foot) / pic.y);
			// (polished, not a mirror: sharp where the screen meets the floor, softer and drawn downwards nearer the eye)
			float rough = smoothstep(4.0, 95.0, t);
			vec2 edge = vec2(0.004) + vec2(0.03, 0.05) * rough;
			vec3 sharp = vec3(0.0), blur = vec3(0.0);
			float grain = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5;   // (the taps' steps hidden)
			for (int i = -4; i <= 4; i++) {
				vec2 at = uv + vec2(0.0, (float(i) + grain) * 0.009 * rough);
				float k = inside(at, edge);
				sharp += texture(view, at).rgb * k;
				blur += texture(soft, at).rgb * k;
			}
			float cosine = clamp(to_eye.y, 0.0, 1.0);
			float fresnel = 0.05 + 0.95 * pow(1.0 - cosine, 4.0);
			c += mix(sharp, blur, 0.25 + 0.6 * rough) / 9.0 * fresnel * 0.8 * glass * light * gone;
		}
		// (a ring's crest catches the light: the reflection brighter on it, and a little of the picture's own)
		c = c * (1.0 + 2.6 * min(crest, 1.5) * liquid) + (mean + 0.02) * min(crest, 1.5) * 0.42 * liquid * light * open * gone * exp(-r * 0.012);
		// (what the picture sheds on the floor: next to nothing)
		c += mean * 0.03 * light * open * gone * (kind > 0 ? 0.6 : 1.0) * exp(-max(0.0, length(vec2(o.x, o.y + curve)) - 8.0) * 0.03);
		c += (fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5) / 1500.0;
	}
	ALBEDO = max(c, vec3(0.0));
}
"""

const SCREEN := """shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, blend_add, depth_draw_never;
uniform sampler2D view : source_color, filter_linear, repeat_disable;
uniform sampler2D soft : source_color, filter_linear, repeat_disable;
uniform vec2 pic = vec2(88.0, 66.0);
uniform float curve = 120.0;
uniform float foot = 1.4;
uniform float glow = 16.0;
uniform float light = 0.0;
uniform float open = 0.0;
varying vec2 at;                         // (m from the picture's middle)
void vertex() {
	at = VERTEX.xy * (pic + 2.0 * glow);
	float a = at.x / curve;
	VERTEX = vec3(sin(a) * curve, at.y + foot + pic.y * 0.5, curve - cos(a) * curve);
}
void fragment() {
	vec2 uv = vec2(at.x, -at.y) / pic + 0.5;
	vec2 half_ = pic * vec2(0.5, 0.5 * open);
	vec2 px = max(fwidth(at), vec2(0.01));
	vec2 k = clamp((half_ - abs(at)) / px + 0.5, 0.0, 1.0);
	float in_ = k.x * k.y;
	float off = length(max(abs(at) - half_, vec2(0.0)));
	float halo = pow(clamp(1.0 - off / glow, 0.0, 1.0), 3.0) * 0.16;
	vec3 c = texture(view, uv).rgb * in_;
	c += texture(soft, clamp(uv, vec2(0.03, 0.5 - 0.47 * open), vec2(0.97, 0.5 + 0.47 * open))).rgb * halo * (1.0 - in_) * min(1.0, open * 4.0);
	ALBEDO = c * light;
}
"""

# (the soft picture: 5 x 5 taps, each the middle of a patch of the picture)
const SOFT := """shader_type canvas_item;
uniform sampler2D view : filter_linear, repeat_disable;
void fragment() {
	vec3 c = vec3(0.0);
	float sum = 0.0;
	for (int y = -2; y <= 2; y++) for (int x = -2; x <= 2; x++) {
		vec2 o = vec2(float(x), float(y));
		float k = exp(-dot(o, o) * 0.28);
		c += texture(view, UV + o * vec2(0.013, 0.017)).rgb * k;
		sum += k;
	}
	COLOR = vec4(c / sum, 1.0);
}
"""

var form := 0.0                         # the room: 0 the holodeck's grid .. 1 the theatre
var opened := 0.0                       # the screen: 0 shut .. 1 open
var seat := 3                           # (the balcony, in thick haze: how it comes - owner 2026-12-29: "it looks incredible")
var size := 1                           # (the Dome's and the Tunnel's)
var floor_look := LIQUID
var haze := 2                           # HAZES
var kind_now := 0                       # what the picture is on (AROUND's kind)
var wide := Vector2(1.29, 0.7265)       # the view: half its width and height at 1 m (the room's, each frame)
var sparks: Sparks
var _mist: MeshInstance3D
var _mist_mat: ShaderMaterial
var _pulse := 0.0
var _haze_k := 0.0
var _rings := PackedVector2Array()
var _ring_n := 0
var far_off := 74.0
var view := SCREEN_VIEW                 # asked for ...
var view_now := SCREEN_VIEW             # ... and the one up (it changes with the screen shut)
var plain := false                      # a film: no sparks, no haze, the floor still and dim
var around_floor := false               # (Depth: the floor shows the picture as a dome's - Neon's cloud - not a screen's)
var shell: MeshInstance3D
var _shell_mat: ShaderMaterial
var _turn_t := 0.0
var pic := Vector2(88, 66)
var screen: MeshInstance3D
var play := Vector3.ZERO
var _mat: ShaderMaterial
var _soft: SubViewport
var _soft_mat: ShaderMaterial
var _lamp: OmniLight3D
var _mean := Color.BLACK
var _view: Texture2D
var _grids: Array[ShaderMaterial] = []


# play_: the play spot in the room's own space (its floor at 0); grids: the floor's material, then the overhead's.
func setup(play_: Vector3, layer: int, grids: Array[ShaderMaterial], light: bool) -> void:
	play = play_
	_grids = grids
	_soft = SubViewport.new()
	_soft.size = Vector2i(96, 72)
	_soft.disable_3d = true
	_soft.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var r := ColorRect.new()
	r.size = Vector2(96, 72)
	var ss := Shader.new()
	ss.code = SOFT
	_soft_mat = ShaderMaterial.new()
	_soft_mat.shader = ss
	r.material = _soft_mat
	_soft.add_child(r)
	add_child(_soft)
	var s := Shader.new()
	s.code = SCREEN
	_mat = ShaderMaterial.new()
	_mat.shader = s
	_mat.render_priority = -50          # (before the other see-through things: the panel's glass over it)
	_mat.set_shader_parameter("curve", CURVE)
	_mat.set_shader_parameter("foot", FOOT)
	_mat.set_shader_parameter("glow", GLOW)
	_mat.set_shader_parameter("soft", _soft.get_texture())
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	q.subdivide_width = 63
	screen = MeshInstance3D.new()
	screen.mesh = q
	screen.material_override = _mat
	screen.custom_aabb = AABB(Vector3(-90, -20, -5), Vector3(180, 120, 60))
	screen.layers = layer
	screen.visible = false
	screen.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(screen)
	# the dome and the tunnel
	var ws := Shader.new()
	ws.code = SHELL.replace("//AROUND", AROUND)
	_shell_mat = ShaderMaterial.new()
	_shell_mat.shader = ws
	_shell_mat.render_priority = -50
	var ball := SphereMesh.new()
	ball.radius = 230.0
	ball.height = 460.0
	ball.radial_segments = 32
	ball.rings = 16
	shell = MeshInstance3D.new()
	shell.mesh = ball
	shell.material_override = _shell_mat
	shell.position = play
	shell.layers = layer
	shell.visible = false
	shell.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shell)
	# the haze
	var ms := Shader.new()
	ms.code = MIST
	_mist_mat = ShaderMaterial.new()
	_mist_mat.shader = ms
	_mist_mat.render_priority = -40
	_mist_mat.set_shader_parameter("soft", _soft.get_texture())
	_mist_mat.set_shader_parameter("foot", FOOT)
	_mist_mat.set_shader_parameter("curve", CURVE)
	_mist_mat.set_shader_parameter("steps", 7 if light else 14)
	var fn := FastNoiseLite.new()
	fn.frequency = 0.012
	fn.fractal_octaves = 4
	var nt := NoiseTexture2D.new()
	nt.noise = fn
	nt.seamless = true
	nt.width = 256
	nt.height = 256
	_mist_mat.set_shader_parameter("noise", nt)
	_mist = MeshInstance3D.new()
	_mist.mesh = ball
	_mist.material_override = _mist_mat
	_mist.position = play
	_mist.layers = layer
	_mist.visible = false
	_mist.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mist)
	sparks = Sparks.new()
	sparks.position = play
	add_child(sparks)
	sparks.setup(layer, light)
	_rings.resize(RINGS)
	# (its light on what stands in the holodeck: the door's housing, the panel's foot)
	_lamp = OmniLight3D.new()
	_lamp.layers = layer
	_lamp.light_cull_mask = layer
	_lamp.omni_range = 40.0
	_lamp.omni_attenuation = 0.6
	_lamp.light_specular = 0.3
	_lamp.light_bake_mode = Light3D.BAKE_DISABLED
	_lamp.position = play + Vector3(0, 9, -10)
	_lamp.visible = false
	add_child(_lamp)
	for i in _grids.size():
		var g := _grids[i]
		g.set_shader_parameter("over", i > 0)
		g.set_shader_parameter("curve", CURVE)
		g.set_shader_parameter("foot", FOOT)
		g.set_shader_parameter("soft", _soft.get_texture())


# The look up at it from the play spot: its foot and a stretch of the floor below it in view, its top just inside.
func pitch() -> float:
	if view == DOME: return deg_to_rad(16.0)
	if view == TUNNEL: return deg_to_rad(5.0)
	if seat >= HIGH_SEATS: return 0.0
	return clampf(atan((HIGH + FOOT - 1.7) / float(SEATS[seat][1])) - deg_to_rad(30.0), deg_to_rad(3.0), deg_to_rad(15.0))


# The eye in the seat, above the floor: standing, or up at the middle of the screen.
func eye_high() -> float:
	return FOOT + HIGH * 0.5 if seat >= HIGH_SEATS and (view_now == SCREEN_VIEW or (view_now == DEPTH and not around_floor)) else 1.7


func _seat_off() -> float:
	if seat < HIGH_SEATS: return SEATS[seat][1]
	# (its corners are the nearest of it: where they are `fill` of the way to the view's edge)
	var a := pic.x * 0.5 / CURVE
	return CURVE * (1.0 - cos(a)) + maxf(CURVE * sin(a) / wide.x, pic.y * 0.5 / wide.y) / float(SEATS[seat][1])


func beat(strength: float) -> void:
	_pulse = maxf(_pulse, 0.4 + 0.6 * strength)
	sparks.beat(strength)
	_rings[_ring_n] = Vector2(0.0, 0.45 + 0.55 * strength)
	_ring_n = (_ring_n + 1) % RINGS


func drop() -> void:
	_pulse = 1.6
	sparks.drop()
	_rings[_ring_n] = Vector2(0.0, 2.2)
	_ring_n = (_ring_n + 1) % RINGS


# The air, after step(): eye - the visitor's (global), push - the left stick.
func step_air(delta: float, eye: Vector3, push: Vector2, seated: float) -> void:
	_pulse *= exp(-delta * 4.0)
	for i in RINGS: _rings[i] = Vector2(_rings[i].x + RING_V * delta, _rings[i].y * exp(-delta * 0.5))
	var glass := float(FLOORS[floor_look][1])
	sparks.step(delta, not plain and opened > 0.0 and not _shut and _view != null, self, eye, push, glass, seated)
	_haze_k = move_toward(_haze_k, 0.0 if plain else HAZES[haze][1], delta * 0.8)
	_mist.visible = opened > 0.0 and _haze_k > 0.0
	if not _mist.visible: return
	for p in [["play", global_position + play], ["pic", pic], ["far_off", far_off], ["kind", kind_now], ["t", _turn_t],
			["mean", Vector3(_mean.r, _mean.g, _mean.b)], ["amount", _haze_k * smoothstep(0.0, 1.0, opened) * (1.0 + 0.5 * _pulse)]]:
		_mist_mat.set_shader_parameter(p[0], p[1])


# on: a lightsynth is picked and the visitor is here. have: there is a picture to show. e: its exhibit.
func step(delta: float, on: bool, have: bool, e: Object) -> void:
	form = move_toward(form, 1.0 if on else 0.0, delta / FORM)
	if view != view_now: _shut = true
	if opened <= 0.0:
		_shut = false
		view_now = view
	if on and have and form > 0.45 and not _shut: opened = move_toward(opened, 1.0, delta / OPEN)
	else: opened = move_toward(opened, 0.0, delta / SHUT)
	var up := form > 0.0
	screen.visible = opened > 0.0 and view_now == SCREEN_VIEW
	shell.visible = opened > 0.0 and (view_now == DOME or view_now == TUNNEL)
	_lamp.visible = opened > 0.0
	_soft.render_target_update_mode = SubViewport.UPDATE_ALWAYS if opened > 0.0 else SubViewport.UPDATE_DISABLED
	far_off = lerpf(far_off, _seat_off(), 1.0 - exp(-delta * 2.5)) if opened > 0.0 else _seat_off()
	for g in _grids: g.set_shader_parameter("wave", -10.0 if not up else pow(form, 2.4) * REACH)
	if not up: return
	if have and e != null and e.pic_w > 0 and not _shut:
		if e.picture != _view:
			_view = e.picture
			for m in [_mat, _soft_mat, _grids[0], _shell_mat]: m.set_shader_parameter("view", _view)
		var shape := float(e.pic_w) / float(e.pic_h)
		var w := minf(WIDE, HIGH * shape)
		pic = Vector2(w, w / shape)
		_mean = _mean.lerp(e.mean(self) if e.has_method("mean") else _mean_of(e), 1.0 - exp(-delta * 10.0))
	var k := smoothstep(0.0, 1.0, opened)
	screen.position = play + Vector3(0, 0, -far_off)
	var at := global_position + play
	_turn_t += delta
	var kind: int = DOME if view_now == DEPTH and around_floor else view_now if view_now != DEPTH else 0
	kind_now = kind
	_grids[0].set_shader_parameter("rings", _rings)
	_grids[0].set_shader_parameter("ring_at", Vector2(0, -far_off if kind == 0 else 0.0))
	_grids[0].set_shader_parameter("liquid", 1.0 if floor_look == LIQUID and not plain else 0.0)
	_grids[0].set_shader_parameter("now", _turn_t)
	for m in [_shell_mat, _grids[0]]:
		m.set_shader_parameter("kind", kind)
		m.set_shader_parameter("dome_r", DOME_R)
		m.set_shader_parameter("dome_half", deg_to_rad(DOME_HALF[size]))
		m.set_shader_parameter("tube_r", TUBE_R[size])
		m.set_shader_parameter("turn", 0.35 * sin(_turn_t * 0.09))
	_shell_mat.set_shader_parameter("play", at)
	for m in [_mat, _grids[0], _shell_mat]:
		m.set_shader_parameter("pic", pic)
		m.set_shader_parameter("open", k)
		m.set_shader_parameter("light", minf(1.0, opened * 3.0))
	for g in _grids: g.set_shader_parameter("play", at)
	_grids[0].set_shader_parameter("far_off", far_off)
	_grids[0].set_shader_parameter("glass", (minf(0.5, float(FLOORS[floor_look][1])) if plain else float(FLOORS[floor_look][1])) * (0.45 if view_now == DEPTH else 1.0))
	_grids[0].set_shader_parameter("apart", view_now == DEPTH)
	_grids[0].set_shader_parameter("mean", Vector3(_mean.r, _mean.g, _mean.b))
	var top := maxf(_mean.r, maxf(_mean.g, _mean.b))
	_lamp.light_color = Color(_mean.r / top, _mean.g / top, _mean.b / top) if top > 0.001 else Color.WHITE
	_lamp.light_energy = minf(1.2, sqrt(top) * 1.6) * k


# The picture's mean colour, off 80 of its pixels (linear).
func _mean_of(e: Object) -> Color:
	var px: PackedByteArray = e.pixels
	var w: int = e.px_w
	var h: int = e.px_h
	if w <= 0 or h <= 0 or px.size() < w * h * 4: return _mean
	var c := Vector3.ZERO
	for y in 8:
		for x in 10:
			var i := (((2 * y + 1) * h / 16) * w + (2 * x + 1) * w / 20) * 4
			c += Vector3(px[i] * px[i], px[i + 1] * px[i + 1], px[i + 2] * px[i + 2])
	c /= 80.0 * 65025.0
	return Color(c.x, c.y, c.z)


# From one synth to the next: the screen shuts first, then opens on the new one's picture.
var _shut := false
func shut() -> void:
	_shut = opened > 0.0
