// The lawn's sky (main.gd _sky): Hover Bovver's sky as A GIANT CRT, the same tube as the house on its wall (owner
// 2026-12-19: "the HB sky element should have a CRT effect on it like the house sprite has"). Its blocks are the
// game's character cells (half a metre, as the house's are): eight scanlines to a block that thicken with
// brightness, the colour bled sideways at a cloud's edge, the aperture grille, a halo round the clouds. Each pattern
// fades to its own average where the view is too far to draw it (no shimmer across the hall). It is light: the
// room's bounce takes it (emission), and the clouds drift (shift: main.gd moves their shadows with them).
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D picture : source_color, filter_nearest, repeat_enable;
uniform sampler2D soft : source_color, filter_linear_mipmap, repeat_enable;   // the same picture, for the halo
uniform vec2 blocks = vec2(64.0, 32.0);   // the picture's size, in blocks
uniform float shift = 0.0;                // the clouds' drift, in pictures
uniform float energy = 1.3;
uniform float scanlines = 0.6;
uniform float mask = 0.4;
uniform float halo = 0.35;
uniform float bleed = 0.16;               // of a block: the edge between two blocks, smeared
uniform float lines_per_block = 8.0;
uniform float triads_per_block = 4.4;     // (the house's: three texels of retro8's picture to a triad)

vec3 cell(vec2 b) { return texture(picture, (floor(b) + 0.5) / blocks).rgb; }

void fragment() {
	vec2 uv = UV + vec2(shift, 0.0);
	vec2 b = uv * blocks;
	// the picture, its blocks' side edges smeared (a composite TV's colour)
	float fx = fract(b.x);
	vec3 c = cell(b);
	c = mix(c, cell(b - vec2(1.0, 0.0)), 0.5 * (1.0 - smoothstep(0.0, bleed, fx)));
	c = mix(c, cell(b + vec2(1.0, 0.0)), 0.5 * smoothstep(1.0 - bleed, 1.0, fx));
	float lum = dot(c, vec3(0.2126, 0.7152, 0.0722));
	// the scanlines: a beam a line, wider where it is brighter; its average kept
	float l = b.y * lines_per_block;
	float d = fract(l) - 0.5;
	float sigma = mix(0.2, 0.36, clamp(lum, 0.0, 1.0));
	float beam = exp(-0.5 * d * d / (sigma * sigma)) / (sigma * 2.5066);
	float seen = 1.0 - smoothstep(0.25, 0.6, fwidth(l));
	c *= mix(1.0, beam, scanlines * seen);
	// the aperture grille: red, green and blue stripes
	float t = b.x * triads_per_block;
	float k = fract(t) * 3.0;
	float r_g = smoothstep(0.7, 1.0, k), g_b = smoothstep(1.7, 2.0, k), b_r = smoothstep(2.7, 3.0, k);
	vec3 stripe = vec3(1.0 - r_g + b_r, r_g * (1.0 - g_b), g_b * (1.0 - b_r));
	stripe = mix(stripe * 3.0, vec3(1.0), 0.45);
	float seen_mask = 1.0 - smoothstep(0.12, 0.3, fwidth(t));
	c *= mix(vec3(1.0), stripe, mask * seen_mask);
	// the halo: the clouds' light in the glass
	c += textureLod(soft, uv, 2.2).rgb * halo * 0.5;
	ALBEDO = vec3(0.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = c * energy;
}
