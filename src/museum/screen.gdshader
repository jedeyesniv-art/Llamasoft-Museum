// The exhibit's screen: the game's picture as light (unshaded, brighter than white so it glows).
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D picture : source_color, filter_linear, repeat_disable;
uniform float gain = 1.5;
uniform bool flip_v = false;
uniform vec2 uv_at = vec2(0.0);      // the part of the picture shown: from here ...
uniform vec2 uv_size = vec2(1.0);    // ... this much of it
void fragment() {
	vec2 uv = uv_at + (flip_v ? vec2(UV.x, 1.0 - UV.y) : UV) * uv_size;
	ALBEDO = texture(picture, uv).rgb * gain;
}
