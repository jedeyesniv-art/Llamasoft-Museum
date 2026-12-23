// The Tempest Zone's lasers (zone_rave.gd): every ray one instance of a ribbon (x across, z along 0 .. 1), turned to
// the eye along its whole length, a bright core with a soft edge; its colour and level in the instance's custom data.
// A little wider with distance, so a far ray is still a line and not a shimmer.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled, skip_vertex_transform;

uniform float width = 0.07;
// THE HAZE ROUND A RAY (owner 2026-12-19: "can the ... lasers ... actually light the fog?" - a ray is far too thin
// for the renderer's fog, so its light in the air is drawn here): the ribbon is HALO times the ray's width; the ray
// is its thin core, and round it a soft glow that is stronger where the smoke is thick - the zone's own fog noise,
// drifting, read where the ray is - so smoke is seen streaming through each ray.
uniform sampler3D noise : repeat_enable, filter_linear;
uniform float haze = 1.0;
const float HALO = 9.0;
varying vec4 tint;
varying vec3 wpos;

void vertex() {
	tint = INSTANCE_CUSTOM;
	vec3 at = (MODEL_MATRIX * vec4(0.0, 0.0, VERTEX.z, 1.0)).xyz;
	vec3 dir = normalize((MODEL_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
	vec3 eye = (INV_VIEW_MATRIX * vec4(EYE_OFFSET, 1.0)).xyz - at;   // (each eye its own in a headset)
	vec3 side = normalize(cross(dir, eye));
	float w = width * (1.0 + length(eye) * 0.02) * HALO;
	wpos = at;
	VERTEX = (VIEW_MATRIX * vec4(at + side * VERTEX.x * w, 1.0)).xyz;
	NORMAL = (VIEW_MATRIX * vec4(normalize(eye), 0.0)).xyz;
}

void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float xc = min(x * HALO, 1.0);
	float core = exp(-xc * xc * 7.0) * (1.0 - xc);
	float len = smoothstep(0.0, 0.04, UV.y) * (1.0 - UV.y);
	float smoke = texture(noise, wpos * 0.045 + TIME * vec3(0.02, 0.008, 0.015)).r * 0.6 + texture(noise, wpos * 0.16 - TIME * vec3(0.03, 0.01, 0.02)).r * 0.4;
	smoke = smoothstep(0.25, 0.8, smoke);
	float glow = exp(-x * x * 5.0) * (1.0 - x) * (0.05 + 0.3 * smoke) * haze;
	ALBEDO = tint.rgb * tint.a * (core * (0.8 + 0.5 * smoke) + glow) * len;
}
