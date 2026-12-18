// The Tempest Zone's CRT++ sky (room4.gd, owner 2026-12-16: "add intensity ... our CRT++ with the trails"): VLM's own
// picture as vlm.exe draws it with CRT++ (its trails, colour bleed and glow) spread over the dome's far shell, behind
// the marks in depth, mapped the way vlm_stack.gdshader maps them (the picture's middle overhead, its edge at the
// horizon). Added light: its black is nothing. MIRROR: the same upside down in the floor (stencil 1: the plain).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;

uniform sampler2D picture : source_color, filter_linear, repeat_disable;
uniform float radius = 185.0;
uniform float dome_height = 0.65;
uniform float gain = 0.7;
uniform float mirror_gain = 0.4;
// (VLM-2's flat picture: its effects fill the frame with one flat colour behind their shapes, and a whole sky of that
// is a lit ceiling - contrast sinks what is dim and even, the bright shapes stay)
uniform float contrast = 0.0;

void vertex() {
	vec2 u = UV * 2.0 - 1.0;
	float out_ = max(abs(u.x), abs(u.y));
	float theta = out_ * 1.5708;
	float phi = atan(u.y, u.x);
	VERTEX = radius * vec3(sin(theta) * cos(phi), cos(theta) * dome_height, sin(theta) * sin(phi));
#ifdef MIRROR
	VERTEX.y = -VERTEX.y;
#endif
}

void fragment() {
	vec3 c = texture(picture, UV).rgb;
	c *= mix(1.0, smoothstep(0.12, 0.75, max(c.r, max(c.g, c.b))), contrast);
	ALBEDO = c * gain;
#ifdef MIRROR
	float slope = abs((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).y);
	ALBEDO *= mirror_gain * mix(0.08, 1.0, pow(1.0 - slope, 4.0));
#endif
}
