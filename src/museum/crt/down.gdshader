// A glow level from the one above (crt.cpp BuildGlow): four bilinear taps half a pixel apart, each at its colour mod
// 0.25 - which SDL's GPU renderer turns from sRGB to linear when it draws into a float (linear) texture
// (third_party/SDL src/render/gpu/SDL_render_gpu.c: SDL_ConvertToLinear): 0.0508 each, the look as tuned.
shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D prev : filter_linear, repeat_disable;
uniform vec2 size;    // this level's size
void fragment() {
	vec2 h = 0.5 / size;
	COLOR = vec4((texture(prev, UV + vec2(-h.x, -h.y)).rgb + texture(prev, UV + vec2(h.x, -h.y)).rgb +
			texture(prev, UV + vec2(-h.x, h.y)).rgb + texture(prev, UV + vec2(h.x, h.y)).rgb) * 0.0508, 1.0);
}
