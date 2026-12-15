// The way in (labyrinth.gd): OUR CRT++ LOOK OVER THE 3D CORRIDOR, so the place the game's picture gives way to is
// on the same tube as the game (owner 2026-12-15) - until the door. src/shaders/crt.frag.hlsl and psy_mix.frag.hlsl
// with src/crt.cpp's defaults, as one pass over the finished view: the colour bled sideways, 220 scanlines (the
// VIC's 184 over the picture's share of the height) that thicken with brightness, the aperture grille, the
// halation (from the view's own smaller copies), warm rich colour. No trails: the picture is nowhere dark, and
// they show only where it is.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D view : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float amount = 1.0;          // 1 the tube, 0 the plain view (through the door)
uniform vec2 cells = vec2(235.0, 220.2);   // the VIC's pixels across and down the whole view
uniform float bleed = 0.0029;        // crt_psy_bleed 0.5 (x 10 / 1280 of the picture, the picture 3/4 of the view)
uniform float scanlines = 0.45;
uniform vec2 beam = vec2(0.35, 1.0);
uniform float blur = 0.4;
uniform float mask = 0.35;
uniform float mask_bleed = 0.5;
uniform float halation = 0.16;       // crt_halation 0.04 x CRT++'s 4
uniform float halation_size = 0.98;
uniform float curvature = 0.02;
uniform float overflow = 0.85;
uniform float brightness = 0.01;
uniform float saturation = 1.235;    // 0.95 x CRT++'s 1.3
uniform float contrast = 0.35;
uniform float temperature = 0.3;

vec3 lin(vec3 c) { return c * c * (0.8 + 0.2 * c); }
float luma(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }

// One scanline at x: a soft beam sideways, its colour smeared wider than its brightness (a composite TV).
vec3 line(float u, float row) {
	float v = (row + 0.5) / cells.y;
	float ss = max(0.12, (0.25 + 0.5 * blur) * 0.6) / cells.x;
	vec3 sharp = vec3(0.0);
	float ws = 0.0;
	vec3 wide = vec3(0.0);
	for (int i = -4; i <= 4; i++) {
		float o = bleed * float(i) / 4.0;
		vec3 c = textureLod(view, vec2(u + o, v), 0.0).rgb;
		float w = exp(-0.5 * o * o / (ss * ss));
		sharp += c * w;
		ws += w;
		wide += c * (i == 0 ? 0.2 : 0.1);
	}
	sharp /= ws;
	const vec3 lw = vec3(0.3, 0.59, 0.11);
	vec3 bled = max(sharp, dot(sharp, lw) + (wide - dot(wide, lw)) * 1.5);
	return lin(clamp(bled, 0.0, 1.0));
}

vec3 beam_at(vec3 c, float d) {
	vec3 sigma = 0.5 * mix(vec3(beam.x), vec3(beam.y), sqrt(clamp(c, 0.0, 1.0)));
	return c * exp(-0.5 * d * d / (sigma * sigma)) / (sigma * 2.5066);
}

void fragment() {
	vec2 uv0 = SCREEN_UV;
	vec3 plain = textureLod(view, uv0, 0.0).rgb;
	vec2 d = uv0 - 0.5;
	vec2 uv = 0.5 + d * (1.0 + curvature * 2.0 * (dot(d, d) - 0.25));
	vec2 size = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 edge = clamp((0.5 - abs(uv - 0.5)) * size * 0.5, 0.0, 1.0);
	vec3 g = vec3(0.0);
	if (uv.x >= 0.0 && uv.x <= 1.0 && uv.y >= 0.0 && uv.y <= 1.0) {
		float py = uv.y * cells.y;
		float y0 = floor(py - 0.5);
		float dy = py - (y0 + 0.5);
		vec3 a = line(uv.x, y0), b = line(uv.x, y0 + 1.0);
		vec3 lines = beam_at(a, dy) + beam_at(b, 1.0 - dy);
		vec3 even = mix(a, b, smoothstep(0.0, 1.0, dy));
		vec3 c = mix(even, lines, scanlines);
		// the aperture grille: R, G, B stripes one screen pixel each
		int k = int(mod(floor(FRAGCOORD.x), 3.0));
		vec3 stripe = k == 0 ? vec3(1.0, 0.0, 0.0) : k == 1 ? vec3(0.0, 1.0, 0.0) : vec3(0.0, 0.0, 1.0);
		stripe = mix(stripe, vec3(1.0 / 3.0) + stripe * (2.0 / 3.0), mask_bleed);
		c *= mix(vec3(1.0), stripe * 3.0, mask * 0.5);
		// halation: the view's smaller copies, wider and wider
		float t = clamp(halation_size, 0.0, 1.0);
		float top = log2(size.y / 100.0);
		vec3 halo = lin(textureLod(view, uv, top).rgb) * mix(0.40, 0.14, t) +
			lin(textureLod(view, uv, top + 1.0).rgb) * mix(0.27, 0.17, t) +
			lin(textureLod(view, uv, top + 2.0).rgb) * mix(0.17, 0.20, t) +
			lin(textureLod(view, uv, top + 3.0).rgb) * mix(0.10, 0.23, t) +
			lin(textureLod(view, uv, top + 4.0).rgb) * mix(0.06, 0.26, t);
		vec3 warm = vec3(1.0 + 0.08 * temperature, 1.0, 1.0 - 0.12 * temperature);
		halo *= halation * 2.0 * warm;
		vec3 over = max(c - 1.0, 0.0);
		c += (over.r + over.g + over.b - over) * 0.5 * overflow;
		c *= warm;
		c = clamp(mix(vec3(luma(c)), c, saturation), 0.0, 1.0);
		g = clamp(pow(c, vec3(1.0 / 2.2)), 0.0, 1.0);
		g = mix(g, g * g * (3.0 - 2.0 * g), clamp(contrast, 0.0, 1.0)) * (1.0 + brightness);
		g = pow(pow(clamp(g, 0.0, 1.0), vec3(2.2)) + halo, vec3(1.0 / 2.2));
		g *= edge.x * edge.y;
	}
	COLOR = vec4(mix(plain, clamp(g, 0.0, 1.0), amount), 1.0);
}
