// The exhibit's screen: the game's picture as light (unshaded, brighter than white so it glows).
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D picture : source_color, filter_linear, repeat_disable;
uniform float gain = 1.5;
uniform bool flip_v = false;
uniform vec2 uv_at = vec2(0.0);      // the part of the picture shown: from here ...
uniform vec2 uv_size = vec2(1.0);    // ... this much of it
// A cut-out (the house on its wall): only the screen cells the mask marks are drawn, and anything bright outside
// them (a sprite walking off the drawing); the rest is left to the wall.
uniform bool cut_out = false;
uniform sampler2D cells : filter_nearest;   // 40 x 25, red = drawn
uniform float cells_top = 0.0;              // the screen's 25 rows in the picture: from this v ...
uniform float cells_height = 1.0;           // ... this tall
// The picture's black left to the wall behind (Headbangers Heaven's figures on the white wall).
uniform bool cut_black = false;
void fragment() {
	vec2 uv = uv_at + (flip_v ? vec2(UV.x, 1.0 - UV.y) : UV) * uv_size;
	vec3 c = texture(picture, uv).rgb;
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) c = vec3(0.0);   // (beside the picture: black)
	if (cut_out) {
		vec2 cell = vec2(uv.x, (uv.y - cells_top) / cells_height);
		bool drawn = cell.y >= 0.0 && cell.y < 1.0 && texture(cells, cell).r > 0.5;
		if (!drawn && max(c.r, max(c.g, c.b)) < 0.22) discard;
	}
	if (cut_black && max(c.r, max(c.g, c.b)) < 0.1) discard;
	ALBEDO = c * gain;
}
