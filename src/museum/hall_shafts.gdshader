// THE SUN'S SHAFTS over the lawn (main.gd _build_shafts; owner 2026-12-19: "a sense of the space as being filled
// with air and light"): the light the sun sends down through the sky, seen in the hall's air. ONE VOLUME (owner
// 2026-12-19, later: "the stepping is still in the shafts ... a strip of individual sheets stitched together. Let's
// make it so they tile cleanly" - it was sheets 3 m apart, each showing the light at its own plane): a box over the
// crossing, and for each pixel the light is added up along the eye's line through it, as far as the first thing
// behind. At each point the light is what the sun sends THERE - followed back up the sun's ray to the sky it came
// through: none under a cloud (the sky's own picture, drifting), less under a glazing bar, none outside the sun's
// cone. So the shafts are the same shafts from wherever they are seen, they lean as the sun does, and the clouds'
// gaps move through them with the shadows on the lawn. Added light, no depth written.
shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;

uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_enable;   // the ceiling's sky
uniform vec3 sun = vec3(0.0, 46.0, 0.0);
uniform vec3 axis = vec3(0.0, -1.0, 0.0);      // the way the sun shines
uniform float cone_cos = 0.95;                 // its cone's edge
uniform float roof_y = 16.0;
uniform vec4 sky_rect = vec4(-22.0, 1.0, 38.5, 22.0);   // the sky's west and north edges, its size (x, z)
uniform float shift = 0.0;
uniform vec3 colour : source_color = vec3(1.0, 0.95, 0.82);
uniform float power = 0.03;
uniform float bay = 4.0;                       // the glazing bars' spacing
uniform vec2 bay_at = vec2(-20.0, 4.0);        // a purlin's x, a bar's z

uniform vec3 box_min = vec3(-18.0, 0.0, -7.0);
uniform vec3 box_max = vec3(16.3, 16.0, 23.0);
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D streaks : filter_linear, repeat_enable;   // the glass's unevenness over the sky (main.gd: made once)
const int STEPS = 20;   // (40 steps and the unevenness worked out at each cost 3 ms of a 4K frame; this, 1)

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// The sun's light at a point of the hall's air.
float light_at(vec3 p) {
	vec3 ray = p - sun;
	vec3 dir = normalize(ray);
	// the sun's cone, soft at its edge
	float cone = smoothstep(cone_cos, mix(cone_cos, 1.0, 0.75), dot(dir, axis));
	// where this light came through the sky
	vec3 at = sun + ray * ((roof_y - sun.y) / ray.y);
	vec2 uv = (at.xz - sky_rect.xy) / sky_rect.zw;
	vec2 inside = smoothstep(vec2(0.0), vec2(0.6) / sky_rect.zw, uv) * smoothstep(vec2(0.0), vec2(0.6) / sky_rect.zw, 1.0 - uv);
	float cloud = smoothstep(0.42, 0.8, textureLod(picture, uv + vec2(shift, 0.0), 1.0).r);
	// the glazing bars and the purlins: a thin shade each; the glass's own unevenness: the rays
	vec2 g = abs(fract((at.xz - bay_at) / bay + 0.5) - 0.5) * bay;
	float bars = smoothstep(0.05, 0.45, min(g.x, g.y));
	float rays = 0.25 + 1.3 * smoothstep(0.3, 0.75, texture(streaks, uv).r);
	return cone * inside.x * inside.y * (1.0 - cloud) * mix(0.55, 1.0, bars) * rays;
}

void fragment() {
	vec3 eye = (INV_VIEW_MATRIX * vec4(EYE_OFFSET, 1.0)).xyz;   // (each eye its own in a headset - vr.gd)
	vec3 look = normalize(world - eye);
	// the eye's line through the box
	vec3 inv = 1.0 / look;
	vec3 ta = (box_min - eye) * inv;
	vec3 tb = (box_max - eye) * inv;
	vec3 lo = min(ta, tb);
	vec3 hi = max(ta, tb);
	float t0 = max(max(lo.x, max(lo.y, lo.z)), 0.0);
	float t1 = min(hi.x, min(hi.y, hi.z));
	// ... as far as the first thing behind
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	t1 = min(t1, length(v.xyz / v.w - EYE_OFFSET));
	float sum = 0.0;
	if (t1 > t0) {
		float dt = (t1 - t0) / float(STEPS);
		// (each pixel's steps start at its own offset: no bands where the steps fall, a fine grain instead)
		float jitter = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		for (int n = 0; n < STEPS; n++) sum += light_at(eye + look * (t0 + (float(n) + jitter) * dt));
		sum *= dt;
	}
	// more towards the sun than away from it
	float forward = mix(0.75, 1.7, pow(max(0.0, dot(look, -axis)), 3.0));
	ALBEDO = colour * power * sum * forward / 3.0;   // (/ 3: the sheets stood 3 m apart - the same strength)
}
