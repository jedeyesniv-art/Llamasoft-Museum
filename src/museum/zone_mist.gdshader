// The Tempest Zone's ground mist (zone_rave.gd): thickest at the plain, gone by `tall` metres up, in drifting patches.
shader_type fog;

uniform sampler3D noise : repeat_enable, filter_linear;
uniform float density = 0.05;
uniform float floor_y = 0.0;
uniform float tall = 2.6;

void fog() {
	float h = 1.0 - clamp((WORLD_POSITION.y - floor_y) / tall, 0.0, 1.0);
	float n = texture(noise, WORLD_POSITION * vec3(0.018, 0.06, 0.018) + TIME * vec3(0.006, 0.002, 0.004)).r;
	DENSITY = density * h * h * smoothstep(0.3, 0.75, n);
	ALBEDO = vec3(0.82, 0.78, 1.0);
}
