// The way in (labyrinth.gd): 3D Labyrinth's line under its view (YOU ARE FACING ...), drawn in the 3D view as a quad
// put straight onto the view's rect `rect` (NDC), so it is the corridor's own brown and white through the same tone
// mapping and tube (a picture laid over the view was the game's picture's colours: another brown). laby_art.gd's
// text lines.
shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled, shadows_disabled;

uniform vec3 brown : source_color = vec3(0.29, 0.15, 0.01);
uniform sampler2D text_a : filter_linear_mipmap, repeat_disable;   // WEST (masks: 1 white)
uniform sampler2D text_b : filter_linear_mipmap, repeat_disable;   // NORTH
uniform float which = 0.0;          // 0 the one, 1 the other
uniform vec2 text_u = vec2(0.0, 1.0);   // where the game's line lies across the quad
uniform float alpha = 1.0;
uniform float white = 1.0;
uniform vec4 rect = vec4(-1.0, 0.8, 2.0, 0.2);    // clip space (y down): left, top, width, height

void vertex() {
	// (the quad's corners: -0.5 .. 0.5)
	POSITION = vec4(rect.x + (VERTEX.x + 0.5) * rect.z, rect.y + (0.5 - VERTEX.y) * rect.w, 1.0, 1.0);
}

void fragment() {
	vec2 tuv = vec2((UV.x - text_u.x) / max(text_u.y - text_u.x, 1e-4), UV.y);
	float m = 0.0;
	if (tuv.x >= 0.0 && tuv.x <= 1.0) m = mix(texture(text_a, tuv).r, texture(text_b, tuv).r, which);
	ALBEDO = mix(brown, vec3(white), m);
	ALPHA = alpha;
}
