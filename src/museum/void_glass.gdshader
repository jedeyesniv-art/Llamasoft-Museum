// THE VOID'S CATWALKS (room6.gd _catwalk): a deck of dark glass - the void and Neon seen down through it, a sheen on
// it that grows towards the far end (owner 2026-12-19, of the Tower's floor with the game's stars in it: "give the
// catwalks in the void the same transparent and reflective qualities to make it more consistent between the linked
// areas"). A see-through deck takes no screen-space reflections: its sheen is the lamps' own light and the void's
// glow, stronger the lower one looks along it.
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_always, specular_schlick_ggx;

uniform vec3 tint : source_color = vec3(0.03, 0.03, 0.06);
uniform vec3 sheen : source_color = vec3(0.16, 0.09, 0.34);   // the void's glow, taken at a low angle
uniform float clear = 0.42;       // how solid it is looking straight down ...
uniform float solid = 0.93;       // ... and along it

void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = tint;
	ROUGHNESS = 0.06;
	METALLIC = 0.0;
	SPECULAR = 0.9;
	EMISSION = sheen * f * 0.35;
	ALPHA = mix(clear, solid, f);
}
