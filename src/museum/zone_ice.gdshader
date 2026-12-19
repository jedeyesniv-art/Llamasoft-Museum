// The Tempest Zone's DRY ICE, ITS BILLOWS (zone_rave.gd): the renderer's fog is too coarse to show a carpet of dry ice
// rolling, so its shape is drawn - a few sheets just over the plain, one above the other, each a slice of slow
// rolling cloud with clear lanes between. LIT, not glowing: the beams' real lamps, the wash and the lightsynth's lamp
// colour it as they cross it. Soft where it meets anything standing in it, and gone close to the eye.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, specular_disabled, fog_disabled;

uniform sampler3D noise : repeat_enable, filter_linear;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform float level = 0.0;
uniform float slice = 0.0;           // which sheet (0 the lowest): its own slice of the cloud
uniform float strength = 0.7;
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (level < 0.002) discard;
	vec3 q = vec3(wpos.x, slice * 9.0, wpos.z);
	float a = texture(noise, q * vec3(0.031, 0.02, 0.031) + vec3(0.0, 0.3, 0.0) + TIME * vec3(0.011, 0.004, 0.007)).r;
	float b = texture(noise, q * vec3(0.074, 0.02, 0.074) + vec3(0.0, 0.7, 0.0) - TIME * vec3(0.009, 0.003, 0.013)).r;
	float c = texture(noise, q * vec3(0.23, 0.02, 0.23) + TIME * vec3(0.02, 0.006, -0.017)).r;
	float roll = smoothstep(0.45 + 0.05 * slice, 0.68, a * 0.45 + b * 0.32 + c * 0.23);
	float alpha = roll * strength;
	// thicker seen along it than down through it
	float facing = max(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.12);
	alpha = 1.0 - pow(1.0 - alpha, 0.35 / facing);
	// soft against whatever stands in it; nothing right at the eye; fading out far off
	float scene = texture(depth_tex, SCREEN_UV).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, scene, 1.0);
	float gap = VERTEX.z - behind.z / behind.w;
	alpha *= smoothstep(0.0, 0.35, gap);
	float away = length(VERTEX);
	alpha *= smoothstep(0.7, 3.0, away) * (1.0 - smoothstep(70.0, 110.0, away));
	ALBEDO = vec3(0.9, 0.92, 1.0);
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALPHA = clamp(alpha * level, 0.0, 1.0);
}
