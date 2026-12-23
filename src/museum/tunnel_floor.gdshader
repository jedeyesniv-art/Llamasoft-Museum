// The VLM-2 tunnel's floor (room5.gd; owner 2026-12-18: "the floor of the VLM2 tunnel should be reflective"): a dark
// mirror of the walls, worked out here rather than by screen-space reflections (they left it black: at the tunnel's
// grazing angles most rays leave the screen). Each point of the floor knows where it lies in the tunnel - UV: metres
// along the snake's middle line, metres across it; COLOR: the across direction - so the eye's ray, bounced up off the
// floor, is followed to the round wall (a circle in the cross-section) and the wall's own picture is read there, as
// tunnel_wall.gdshader draws it.
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D picture : source_color, filter_linear, repeat_disable;
uniform sampler2D before : source_color, filter_linear, repeat_disable;
uniform float blend = 1.0;
uniform float gain = 1.0;
uniform float tile_u = 5.4;
uniform float rounds = 2.0;
uniform float tube_r = 1.9;      // the tube's radius, its middle's height over the floor
uniform float tube_cy = 1.0;
uniform float t0 = -0.5;         // the walls' arc: from t0 (the right foot) to t1 (the left), radians
uniform float t1 = 3.6;
uniform float mirror = 0.6;      // how much of the wall is seen in it

varying vec3 wp;
varying vec3 across;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	across = COLOR.rgb * 2.0 - 1.0;
}

void fragment() {
	vec3 v = normalize(wp - (INV_VIEW_MATRIX * vec4(EYE_OFFSET, 1.0)).xyz);
	vec3 r = reflect(v, vec3(0.0, 1.0, 0.0));
	vec3 ac = normalize(vec3(across.x, 0.0, across.z));
	vec3 al = vec3(ac.z, 0.0, -ac.x);
	vec2 d = vec2(dot(r, ac), r.y);           // the ray in the cross-section (across, up) ...
	float dl = dot(r, al);                    // ... and along the tunnel
	vec2 o = vec2(UV.y, -tube_cy);            // (from the circle's middle)
	float dd = max(dot(d, d), 1e-6);
	float b = dot(o, d);
	float c = dot(o, o) - tube_r * tube_r;
	float t = (-b + sqrt(max(b * b - dd * c, 0.0))) / dd;
	vec2 h = o + d * t;
	float th = atan(h.y, h.x);
	if (th < t0 - 0.01) th += 6.2831853;
	float vv = (th - t0) / (t1 - t0);
	float u = UV.x + dl * t;
	vec2 tt = vec2(u / tile_u, vv * rounds);
	vec2 uv = 1.0 - abs(mod(tt, 2.0) - 1.0);
	vec3 wall = mix(texture(before, uv).rgb, texture(picture, uv).rgb, blend) * gain;
	float graze = pow(1.0 - clamp(-v.y, 0.0, 1.0), 3.0);   // (more of it at a slant, as a polished floor)
	ALBEDO = vec3(0.008, 0.008, 0.01) + wall * mirror * mix(0.45, 1.0, graze);
}
