// The bedroom's sky: Trip-A-Tron's picture as light in the night (room3.gd). Its black is the night; the picture's
// edges are faded away, so a flash of background colour is a glow in the sky and not a rectangle.
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D picture : source_color, filter_linear, repeat_disable;
uniform float gain = 1.5;
uniform float edge = 0.08;           // the faded border, as a part of the picture
uniform float flat_keep = 0.3;       // how much of a flat background (the palette flashes) is kept
// (2026-12-18, owner: "The top of the Trip Starfield is visible through the floor of the Tempest Zone, let's crop
// that off"): nothing above clip_y (world), faded out over the half metre under it
uniform float clip_y = 1e9;
varying float world_y;
void vertex() {
	world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}
void fragment() {
	if (world_y > clip_y) discard;
	vec2 uv = 0.04 + UV * 0.92;      // (inside the CRT look's own rounded edge)
	vec3 c = texture(picture, uv).rgb;
	vec2 d = min(UV, 1.0 - UV);
	float fade = smoothstep(0.0, edge, d.x) * smoothstep(0.0, edge, d.y) * smoothstep(clip_y, clip_y - 0.5, world_y);
	// the background colour is what the picture's corner shows: taken down, so the figures stay the show
	vec3 back = texture(picture, vec2(0.06, 0.08)).rgb;
	c = max(c - back * (1.0 - flat_keep), vec3(0.0));
	ALBEDO = c * gain * fade;
}
