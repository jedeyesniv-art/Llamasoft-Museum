// The Tempest Zone's plain (room4.gd): a dark floor with a sheen under the VLM's dome. It marks where it is seen (the
// stencil, 1) - the dome's mirror is drawn only there (vlm_stack.gd mirror: the dome upside down below the floor),
// so the reflection is a true one, sharp. (Before, 2026-12-16: the floor worked the dome out itself from each
// bounced ray and blurred it, and glowed with its low ring - the owner: "a pinched effect that spreads a smear of
// pixels from the centre out to the edges".) Screen-space reflections show the sign and the Jaguar in it.
// THE WEB (the overhaul, 2026-12-18: the light show - zone_rave.gd): a faint Tempest web in the floor round the
// dome's middle - sixteen spokes, rings that travel outward (`phase`; faster on a beat) - in the show's colour.
shader_type spatial;
stencil_mode write, compare_always, 1;

uniform vec3 base_colour = vec3(0.025, 0.022, 0.03);
uniform float rough = 0.22;
uniform vec3 centre = vec3(0.0);
uniform vec3 web_colour : source_color = vec3(1.0, 0.1, 0.75);
uniform float web = 0.0;            // the web's level (0: none)
uniform float phase = 0.0;
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// A line where v is n + 0.5: `metres` = one unit of v on the floor here, px = a pixel's size on the floor.
float web_line(float v, float metres, float px) {
	float d = abs(fract(v) - 0.5) * metres;
	float w = max(px, 0.035);
	return 1.0 - smoothstep(w * 0.5, w * 1.7, d);
}

void fragment() {
	ALBEDO = base_colour;
	ROUGHNESS = rough;
	METALLIC = 0.3;
	if (web > 0.001) {
		vec2 d = wpos.xz - centre.xz;
		float r = max(length(d), 0.01);
		float px = length(fwidth(wpos.xz));
		float spokes = web_line(atan(d.y, d.x) / 6.2831853 * 16.0, 6.2831853 * r / 16.0, px);
		float rings = web_line(log(r) * 2.6 - phase, r / 2.6, px);
		float reach = smoothstep(3.0, 9.0, r) * (1.0 - smoothstep(55.0, 100.0, r)) / (1.0 + px * 6.0);
		EMISSION = web_colour * web * max(spokes * 0.55, rings) * reach;
	}
}
