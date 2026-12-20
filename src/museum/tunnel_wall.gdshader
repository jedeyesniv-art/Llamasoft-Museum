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
uniform sampler2D before : source_color, filter_linear, repeat_disable;   // a still of the last stretch's effect ...
uniform float blend = 1.0;      // ... 0: it alone; 1: the live picture (room5.gd: walking into the next stretch)
uniform float plain = 0.0;      // 1: no lightsynth brought (have.gd) - plain dim walls, faint rings along them

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// mirrored repeats: each copy meets the next at the same edge (no seam along the top or between copies)
	vec2 t = vec2(UV.x / tile_u, UV.y * rounds);   // (u: metres along the snake)
	vec2 uv = 1.0 - abs(mod(t, 2.0) - 1.0);
	ALBEDO = mix(texture(before, uv).rgb, texture(picture, uv).rgb, blend) * gain;
	float ring = smoothstep(0.92, 1.0, abs(fract(UV.x / 1.8) * 2.0 - 1.0));
	ALBEDO = mix(ALBEDO, vec3(0.006, 0.0055, 0.005) + ring * vec3(0.03, 0.02, 0.01), plain);
}
