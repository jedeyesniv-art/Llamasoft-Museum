// A game's picture on its screen: screen.gdshader, and its clean copy while it is played (screen_clean.gdshader).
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

// The picture's light here; false: nothing is drawn (the wall shows).
bool picture_at(vec2 at, out vec3 c) {
	vec2 uv = uv_at + (flip_v ? vec2(at.x, 1.0 - at.y) : at) * uv_size;
	c = texture(picture, uv).rgb;
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) c = vec3(0.0);   // (beside the picture: black)
	float most = max(c.r, max(c.g, c.b));
	c *= gain;
	if (cut_out) {
		vec2 cell = vec2(uv.x, (uv.y - cells_top) / cells_height);
		bool drawn = cell.y >= 0.0 && cell.y < 1.0 && texture(cells, cell).r > 0.5;
		if (!drawn && most < 0.22) return false;
	}
	return !(cut_black && most < 0.1);
}
