// A monitor model's own glass as the screen (room3.gd: the bedroom's ST): the game's picture drawn ON the glass, its
// WIDTH THE GLASS'S WIDTH EXACTLY (owner 2026-12-15: "the width of our overlayed screen has to match the width
// exactly or it looks terrible"), its height by the picture's own shape (never stretched), the glass black above and
// below it. The place on the glass comes from the model's own vertices (model space), so it follows the tube's bulge.
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D picture : source_color, filter_linear, repeat_disable;
uniform float gain = 1.3;
uniform float x0 = -0.15;      // the glass's left edge (as seen from the front), in the model's space ...
uniform float width = 0.3;     // ... its width,
uniform float y_mid = 0.18;    // its middle's height,
uniform float height = 0.2;    // and the picture's height on it (width / the picture's shape)
varying vec2 at;

void vertex() {
	at = vec2((VERTEX.x - x0) / width, 0.5 - (VERTEX.y - y_mid) / height);
}

void fragment() {
	vec3 c = vec3(0.0);
	if (at.x >= 0.0 && at.x <= 1.0 && at.y >= 0.0 && at.y <= 1.0) c = texture(picture, at).rgb * gain;
	ALBEDO = c + vec3(0.006, 0.006, 0.008);
}
