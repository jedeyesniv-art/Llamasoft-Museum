// The CRT+ / CRT++ look drawn by the museum (crt_look.gd): src/shaders/crt.frag.hlsl, line for line - the game's
// own picture in, the tube out. `plain` 1: no CRT, the picture as it is (2: smoothed) - the CRT setting off.
shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D pic : filter_linear, repeat_disable;     // the picture (the game's own, or CRT++'s mix)
uniform sampler2D pic_n : filter_nearest, repeat_disable;  // the same, sharp (plain 1)
uniform vec4 src;      // the game's lines w, h, 1/w, 1/h
uniform vec2 dst;      // the picture on the screen in pixels
uniform vec4 beam;     // scanline strength, beam width min, max, horizontal blur
uniform vec4 glow;     // mask strength, mask bleed, halation, halation size
uniform vec4 shape;    // curvature, 0, colour overflow, brightness
uniform vec4 colour;   // saturation, contrast, temperature, supersampled (1: the texture finer than its lines)
uniform int plain = 0;
uniform sampler2D glow1 : filter_linear, repeat_disable;
uniform sampler2D glow2 : filter_linear, repeat_disable;
uniform sampler2D glow3 : filter_linear, repeat_disable;
uniform sampler2D glow4 : filter_linear, repeat_disable;
uniform sampler2D glow5 : filter_linear, repeat_disable;
const float GLOW_GAIN = 2.0;

vec3 lin(vec3 c) { return c * c * (0.8 + 0.2 * c); }

vec3 fetch(int x, int y) {
	x = clamp(x, 0, int(src.x) - 1);
	y = clamp(y, 0, int(src.y) - 1);
	if (colour.w > 0.0) return lin(textureLod(pic, vec2((float(x) + 0.5) * src.z, (float(y) + 0.5) * src.w), 0.0).rgb);
	return lin(texelFetch(pic, ivec2(x, y), 0).rgb);
}

vec3 fetch_smooth(float x, int y) {
	y = clamp(y, 0, int(src.y) - 1);
	float u = clamp(x, 0.0, src.x) * src.z;
	vec3 c = textureLod(pic, vec2(u, (float(y) + 0.25) * src.w), 0.0).rgb + textureLod(pic, vec2(u, (float(y) + 0.75) * src.w), 0.0).rgb;
	return lin(c * 0.5);
}

vec3 scan_line(float px, int y) {
	float sigma = 0.25 + 0.5 * beam.w;
	if (colour.w > 0.0) {
		vec3 s = vec3(0.0);
		float ws = 0.0;
		float ss = max(0.12, sigma * 0.6);
		for (int i = -3; i <= 3; i++) {
			float d = float(i) * 0.25;
			float w = exp(-0.5 * d * d / (ss * ss));
			s += fetch_smooth(px + d, y) * w;
			ws += w;
		}
		return s / ws;
	}
	int x0 = int(floor(px - 0.5));
	vec3 sum = vec3(0.0);
	float wsum = 0.0;
	for (int i = -1; i <= 2; i++) {
		float d = (float(x0 + i) + 0.5) - px;
		float w = exp(-0.5 * d * d / (sigma * sigma));
		sum += fetch(x0 + i, y) * w;
		wsum += w;
	}
	return sum / wsum;
}

float luma(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }

vec3 tent(sampler2D t, vec2 uv, vec2 size) {
	vec2 h = 0.5 / size;
	return (textureLod(t, uv + vec2(-h.x, -h.y), 0.0).rgb + textureLod(t, uv + vec2(h.x, -h.y), 0.0).rgb +
			textureLod(t, uv + vec2(-h.x, h.y), 0.0).rgb + textureLod(t, uv + vec2(h.x, h.y), 0.0).rgb) * 0.25;
}

vec3 beam_at(vec3 c, float d) {
	vec3 width = mix(vec3(beam.y), vec3(beam.z), sqrt(clamp(c, 0.0, 1.0)));
	vec3 sigma = 0.5 * width;
	return c * exp(-0.5 * d * d / (sigma * sigma)) / (sigma * 2.5066);
}

void fragment() {
	if (plain == 1) { COLOR = vec4(texture(pic_n, UV).rgb, 1.0); }
	else if (plain == 2) { COLOR = vec4(texture(pic, UV).rgb, 1.0); }
	else {
		vec2 uv = UV;
		vec2 pix = uv * dst;
		vec2 d = uv - 0.5;
		uv = 0.5 + d * (1.0 + shape.x * 2.0 * (dot(d, d) - 0.25));
		vec2 edge = clamp((0.5 - abs(uv - 0.5)) * dst * 0.5, 0.0, 1.0);
		if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
			COLOR = vec4(0.0, 0.0, 0.0, 1.0);
		} else {
			vec2 p = uv * src.xy;
			int y0 = int(floor(p.y - 0.5));
			float dy = p.y - (float(y0) + 0.5);
			vec3 a = scan_line(p.x, y0), b = scan_line(p.x, y0 + 1);
			vec3 lines = beam_at(a, dy) + beam_at(b, 1.0 - dy);
			vec3 flat_c = mix(a, b, smoothstep(0.0, 1.0, dy));
			vec3 c = mix(flat_c, lines, beam.x);
			if (glow.x > 0.0) {
				int k = int(mod(floor(pix.x), 3.0));
				vec3 stripe = k == 0 ? vec3(1, 0, 0) : k == 1 ? vec3(0, 1, 0) : vec3(0, 0, 1);
				stripe = mix(stripe, vec3(1.0 / 3.0) + stripe * (2.0 / 3.0), glow.y);
				c *= mix(vec3(1.0), stripe * 3.0, glow.x * 0.5);
			}
			vec3 halo = vec3(0.0);
			if (glow.z > 0.0) {
				float t = clamp(glow.w, 0.0, 1.0);
				halo = tent(glow1, uv, vec2(160, 100)) * mix(0.40, 0.14, t) + tent(glow2, uv, vec2(80, 50)) * mix(0.27, 0.17, t) +
						tent(glow3, uv, vec2(40, 25)) * mix(0.17, 0.20, t) + tent(glow4, uv, vec2(20, 13)) * mix(0.10, 0.23, t) +
						tent(glow5, uv, vec2(10, 7)) * mix(0.06, 0.26, t);
				halo *= glow.z * GLOW_GAIN * vec3(1.0 + 0.08 * colour.z, 1.0, 1.0 - 0.12 * colour.z);
			}
			vec3 over = max(c - 1.0, vec3(0.0));
			c += (vec3(over.r + over.g + over.b) - over) * 0.5 * shape.z;
			c *= vec3(1.0 + 0.08 * colour.z, 1.0, 1.0 - 0.12 * colour.z);
			float l = luma(c);
			c = clamp(mix(vec3(l), c, colour.x), 0.0, 1.0);
			vec3 g = clamp(pow(c, vec3(1.0 / 2.2)), 0.0, 1.0);
			g = mix(g, g * g * (3.0 - 2.0 * g), clamp(colour.y, 0.0, 1.0)) * (1.0 + shape.w);
			if (glow.z > 0.0) g = pow(pow(clamp(g, 0.0, 1.0), vec3(2.2)) + halo, vec3(1.0 / 2.2));
			if (shape.x > 0.0) g *= edge.x * edge.y;
			COLOR = vec4(clamp(g, 0.0, 1.0), 1.0);
		}
	}
}
