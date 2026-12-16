// The Tempest Zone's plain (room4.gd): a dark floor with a sheen under the VLM's dome. It marks where it is seen (the
// stencil, 1) - the dome's mirror is drawn only there (vlm_stack.gd mirror: the dome upside down below the floor),
// so the reflection is a true one, sharp. (Before, 2026-12-16: the floor worked the dome out itself from each
// bounced ray and blurred it, and glowed with its low ring - the owner: "a pinched effect that spreads a smear of
// pixels from the centre out to the edges".) Screen-space reflections show the sign and the Jaguar in it.
shader_type spatial;
stencil_mode write, compare_always, 1;

uniform vec3 base_colour = vec3(0.025, 0.022, 0.03);
uniform float rough = 0.22;

void fragment() {
	ALBEDO = base_colour;
	ROUGHNESS = rough;
	METALLIC = 0.3;
}
