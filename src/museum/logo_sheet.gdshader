// The Tempest Zone's logo (room4.gd): a film of the game's own intro on a sheet that waves in the air like a banner.
// Black in the film is left out (added light), so only the logo hangs there. lit 0: no film yet - a faint sheet.
shader_type spatial;
// Always on top of the VLM (owner 2026-12-16: "sometimes it gets swamped with pixels"): drawn after it (room4.gd
// render_priority; the VLM writes no depth, walls still hide the sign), and what it shows covers what is behind -
// only its black is see-through.
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, fog_disabled;   // (the zone's fog: not on the sign)
uniform sampler2D picture : source_color, filter_linear, repeat_disable;
uniform float lit = 0.0;
uniform float time = 0.0;
uniform float wave = 1.0;      // how much it waves (room4.gd: calmer while the game is played on it)
uniform float fill_w = 1.0;   // the picture's share of the sheet's width, in its middle (a 4:3 game on the 21:9 sheet: never stretched)
uniform float gain = 1.6;      // its brightness (the zone's side signs: dimmer when not leading; Tempest 4000's dark title lifted)
uniform float v1 = 0.74;      // the film's top part only: the logo ("Developed by Llamasoft", TEMPEST, 2000), not the lines below

void vertex() {
	float u = UV.x;
	VERTEX.x += (sin(u * 6.0 + time * 1.3) * 0.9 * (0.3 + u) + sin(UV.y * 4.0 + time * 0.9) * 0.4) * wave;
	VERTEX.y += sin(u * 3.0 + time * 0.7) * 0.5 * wave;
}

void fragment() {
	float u = (UV.x - 0.5) / fill_w + 0.5;
	vec3 c = lit > 0.5 ? texture(picture, vec2(u, UV.y * v1)).rgb * gain : vec3(0.03, 0.015, 0.05);
	if (u < 0.0 || u > 1.0) c = vec3(0.0);
	ALBEDO = c;
	ALPHA = smoothstep(0.015, 0.12, max(c.r, max(c.g, c.b)));   // (the cutout: black lets the dark through, the rest covers)
}
