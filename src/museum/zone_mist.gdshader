// The Tempest Zone's DRY ICE (zone_rave.gd; owner 2026-12-19: "this rave could use some dry ice"): a carpet of
// heavy white fog on the plain - thick to the shins, rolling in slow billows with clear lanes between them - and
// thinner wisps of it standing up to `tall` metres. Everything that is a real lamp lights it: the beams (a bright
// patch where each comes down into it), the wash, the lightsynth's lamp overhead.
shader_type fog;

uniform sampler3D noise : repeat_enable, filter_linear;
uniform float density = 0.05;        // the wisps
uniform float carpet = 0.0;          // the carpet at the floor
uniform float deep = 0.45;           // ... its depth (m: by here it is a third of what it is at the floor)
uniform float floor_y = 0.0;
uniform float tall = 2.6;

void fog() {
	float up = max(WORLD_POSITION.y - floor_y, 0.0);
	float h = 1.0 - clamp(up / tall, 0.0, 1.0);
	float n = texture(noise, WORLD_POSITION * vec3(0.018, 0.06, 0.018) + TIME * vec3(0.006, 0.002, 0.004)).r;
	// the carpet's billows: two slow noises sliding over one another (it rolls; it never just slides)
	float a = texture(noise, vec3(WORLD_POSITION.x * 0.031, 0.3, WORLD_POSITION.z * 0.031) + TIME * vec3(0.011, 0.004, 0.007)).r;
	float b = texture(noise, vec3(WORLD_POSITION.x * 0.074, 0.7, WORLD_POSITION.z * 0.074) - TIME * vec3(0.009, 0.003, 0.013)).r;
	float roll = smoothstep(0.42, 0.72, a * 0.6 + b * 0.4);
	roll *= roll;
	float lie = exp(-up / (deep * (0.5 + 1.1 * roll)));          // (deeper where it is thick: the billows have tops)
	DENSITY = density * h * h * smoothstep(0.3, 0.75, n) + carpet * lie * (0.04 + 0.96 * roll);
	ALBEDO = mix(vec3(0.82, 0.78, 1.0), vec3(0.95, 0.95, 1.0), lie);
}
