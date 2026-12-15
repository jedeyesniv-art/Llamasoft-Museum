// A game's sprite on a wall (room2.gd: Cippy), in one colour that the museum turns: light, where the shape is.
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D shape : filter_nearest, repeat_disable;
uniform vec3 colour : source_color = vec3(1.0);
void fragment() {
	if (texture(shape, vec2(UV.x, 1.0 - UV.y)).a < 0.5) discard;   // (the right way up, still facing the way we go)
	ALBEDO = colour * 2.2;
}
