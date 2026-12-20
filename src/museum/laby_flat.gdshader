// The way in (labyrinth.gd): one flat colour (the ceilings, the door's leaf and its white lines). `gain` over 1 keeps
// a white white through the tone mapping.
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec3 colour : source_color = vec3(1.0);
uniform float gain = 1.0;

void fragment() {
	ALBEDO = colour * gain;
}
