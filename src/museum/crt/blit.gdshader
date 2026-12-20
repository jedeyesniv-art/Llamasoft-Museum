// A picture drawn over a whole pass (crt_look.gd): sharp (nearest) or smooth; `to_linear` 1: as linear light
// (src/shaders/glow.frag.hlsl - the glow's first level).
shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D pic : filter_linear, repeat_disable;
uniform sampler2D pic_n : filter_nearest, repeat_disable;
uniform bool sharp = false;
uniform bool to_linear = false;
void fragment() {
	vec3 c = sharp ? texture(pic_n, UV).rgb : texture(pic, UV).rgb;
	if (to_linear) c = c * c * (0.8 + 0.2 * c);
	COLOR = vec4(c, 1.0);
}
