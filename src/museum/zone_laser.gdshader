// The Tempest Zone's lasers (zone_rave.gd): every ray one instance of a ribbon (x across, z along 0 .. 1), turned to
// the eye along its whole length, a bright core with a soft edge; its colour and level in the instance's custom data.
// A little wider with distance, so a far ray is still a line and not a shimmer.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled, skip_vertex_transform;

uniform float width = 0.07;
varying vec4 tint;

void vertex() {
	tint = INSTANCE_CUSTOM;
	vec3 at = (MODEL_MATRIX * vec4(0.0, 0.0, VERTEX.z, 1.0)).xyz;
	vec3 dir = normalize((MODEL_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
	vec3 eye = CAMERA_POSITION_WORLD - at;
	vec3 side = normalize(cross(dir, eye));
	float w = width * (1.0 + length(eye) * 0.02);
	VERTEX = (VIEW_MATRIX * vec4(at + side * VERTEX.x * w, 1.0)).xyz;
	NORMAL = (VIEW_MATRIX * vec4(normalize(eye), 0.0)).xyz;
}

void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float core = exp(-x * x * 7.0) * (1.0 - x);
	float len = smoothstep(0.0, 0.04, UV.y) * (1.0 - UV.y);
	ALBEDO = tint.rgb * tint.a * core * len;
}
