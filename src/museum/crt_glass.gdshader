// The Tempest Zone's glass (room4.gd): a part of the game's picture (u0..u1 across: the CRT shows the 4:3 middle of
// t2k.exe's 21:9 window, the big screen all of it), unshaded, a little glow.
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D picture : source_color, filter_linear, repeat_disable;
uniform float gain = 1.25;
uniform float u0 = 0.0;
uniform float u1 = 1.0;

void fragment() {
	vec2 at = vec2(mix(u0, u1, UV.x), UV.y);
	ALBEDO = texture(picture, at).rgb * gain + vec3(0.006, 0.006, 0.008);
}
