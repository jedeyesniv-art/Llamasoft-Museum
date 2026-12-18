// The bend's outer wall (room2.gd): Colourspace's film laid round the curve, side by side (the light in it wraps at
// the picture's edge, so the joins don't show), flowing the way the visitor walks.
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D picture : source_color, filter_linear, repeat_disable;
uniform float gain = 1.7;
uniform float tiles = 2.0;           // how many pictures wide the wall is
uniform bool flip = false;           // the picture's left at the far end
void fragment() {
	float f = fract(UV.x * tiles);
	if (flip) f = 1.0 - f;
	ALBEDO = texture(picture, vec2(clamp(f, 0.001, 0.999), UV.y)).rgb * gain;
}
