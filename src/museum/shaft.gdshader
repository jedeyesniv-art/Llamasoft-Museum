// A shaft of light in the night air (room2.gd: over the Batalyx artwork): a cone of added light, soft at its edges,
// thinning upwards, fading out towards the floor (no line where it meets it: the lamp's pool is there) and close to
// the eye (walking into it, no wall of light crosses the view).
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;   // (fog_disabled: the plaza's mist drawn onto this cone gave it a crisp edge - owner 2026-12-19)
uniform vec3 colour : source_color = vec3(1.0);
uniform float power = 0.1;
varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float edge = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float low = smoothstep(0.0, 3.2, world.y);
	float close = smoothstep(0.4, 3.0, length(world - CAMERA_POSITION_WORLD));
	ALBEDO = colour * power * edge * edge * mix(0.15, 1.0, UV.y) * low * close;
}
