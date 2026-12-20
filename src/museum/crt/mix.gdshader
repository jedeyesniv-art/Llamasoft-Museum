// CRT++'s picture with its colour bled and the trails screened over it (src/shaders/psy_mix.frag.hlsl).
shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D trail : filter_linear, repeat_disable;
uniform sampler2D picture : filter_linear, repeat_disable;  // this frame's picture, 1280 x 800
uniform vec4 mixv;    // trail strength, bleed (uv), keep colours, 0
void fragment() {
	const vec3 lw = vec3(0.3, 0.59, 0.11);
	vec3 c = textureLod(picture, UV, 0.0).rgb;
	vec3 blur = c * 0.2;
	for (int i = 1; i <= 4; i++) {
		float o = mixv.y * float(i) / 4.0;
		blur += (textureLod(picture, UV + vec2(o, 0.0), 0.0).rgb + textureLod(picture, UV - vec2(o, 0.0), 0.0).rgb) * 0.1;
	}
	vec3 bled = max(c, vec3(dot(c, lw)) + (blur - vec3(dot(blur, lw))) * 1.5);
	float cover = smoothstep(0.04, 0.3, max(c.r, max(c.g, c.b))) * mixv.z;
	vec3 t = textureLod(trail, UV, 0.0).rgb * mixv.x * (1.0 - cover);
	vec3 o = 1.0 - (1.0 - clamp(bled, 0.0, 1.0)) * (1.0 - clamp(t, 0.0, 1.0));
	COLOR = vec4(o + max(t - 1.0, vec3(0.0)) * 0.5, 1.0);
}
