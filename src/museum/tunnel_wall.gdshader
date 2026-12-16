// The Tempest 3000 tunnel's walls (room5.gd; not tube.gdshader - the bedroom monitor's glass): VLM2 live (room5.gd
// TUBE_EFFECT), the
// picture repeating along the tunnel (tile_u metres a picture) and twice round its arc - the lurid yellow and green
// pattern the visitor walks through. Unshaded: the walls are the light; the shiny floor reflects them (SSR).
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D picture : source_color, filter_linear, repeat_disable;
uniform float tile_u = 5.4;     // metres along the tunnel for one picture
uniform float rounds = 2.0;     // pictures round the arc
uniform float gain = 1.0;       // (room5.gd: dark until the VLM2's first picture)

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// mirrored repeats: each copy meets the next at the same edge (no seam along the top or between copies)
	vec2 t = vec2(wp.x / tile_u, UV.y * rounds);
	vec2 uv = 1.0 - abs(mod(t, 2.0) - 1.0);
	ALBEDO = texture(picture, uv).rgb * gain;
}
