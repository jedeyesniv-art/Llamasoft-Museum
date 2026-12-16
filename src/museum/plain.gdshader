// The Tempest Zone's plain (room4.gd): a dark floor with a sheen under the VLM's dome (vlm_stack.gd's dome), and the
// dome in it (owner 2026-12-16: "the VLM particles lighting the floor, like reflections of fireworks"). The dome is
// see-through, so screen-space reflections never see it; here the eye's ray, bounced off the floor, goes out to the
// dome (an ellipsoid at its middle depth) and the flat VLM picture is read where the dome shows it - blurred by the
// floor, stronger at a low angle. And the dome lights the floor: a soft glow in the colours of the dome's low ring on
// that side, the more the nearer the floor is to it.
shader_type spatial;

uniform sampler2D picture : source_color, filter_linear, repeat_disable;   // the flat VLM (vlm.exe's picture)
uniform vec3 dome_centre;
uniform float dome_r = 85.0;            // the shell the floor sees (the dome's middle depth)
uniform float dome_height = 0.65;
uniform float reflect_gain = 0.7;
uniform float glow_gain = 0.25;
uniform vec3 base_colour = vec3(0.025, 0.022, 0.03);
uniform float rough = 0.22;

varying vec3 wpos;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// The picture's place for a way out of the dome's middle (vlm_stack.gdshader's dome, backwards).
vec2 dome_uv(vec3 d) {
	d.y /= dome_height;
	float theta = atan(length(d.xz), max(d.y, 0.0));
	float out_ = theta / 1.5708;
	vec2 w = normalize(d.xz + vec2(1e-6));
	vec2 u = out_ * w / max(abs(w.x), abs(w.y));
	return u * 0.5 + 0.5;
}

vec3 read(vec2 uv) {
	vec2 inside = step(vec2(0.0), uv) * step(uv, vec2(1.0));
	return texture(picture, uv).rgb * inside.x * inside.y;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = base_colour;
	ROUGHNESS = rough;
	METALLIC = 0.3;
	vec3 eye = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 ray = normalize(wpos - eye);
	vec3 b = reflect(ray, vec3(0.0, 1.0, 0.0));
	vec3 shine = vec3(0.0);
	// out along the bounce to the dome: |(p + t b - c) with y over the height| = r
	vec3 sc = vec3(1.0, 1.0 / dome_height, 1.0);
	vec3 o = (wpos - dome_centre) * sc;
	vec3 bd = b * sc;
	float A = dot(bd, bd), B = 2.0 * dot(o, bd), C = dot(o, o) - dome_r * dome_r;
	float disc = B * B - 4.0 * A * C;
	if (disc > 0.0) {
		float t = (-B + sqrt(disc)) / (2.0 * A);
		vec3 hit = wpos + b * t - dome_centre;
		vec2 uv = dome_uv(hit);
		float spread = 0.004 + 0.05 * rough;
		float turn = hash(wpos.xz * 91.7) * 6.2832;
		vec3 sum = vec3(0.0);
		for (int k = 0; k < 7; k++) {
			float r = sqrt((float(k) + 0.5) / 7.0);
			float a = float(k) * 2.39996 + turn;
			sum += read(uv + vec2(cos(a), sin(a)) * r * spread);
		}
		float graze = 1.0 - clamp(-ray.y, 0.0, 1.0);
		float fresnel = mix(0.03, 1.0, pow(graze, 4.0));   // (underfoot hardly any: the polish shows at a low angle)
		shine = sum / 7.0 * fresnel * reflect_gain;
	}
	// the dome's light on the floor: its low ring on this side, wide
	vec2 side = wpos.xz - dome_centre.xz;
	float near = clamp(length(side) / dome_r, 0.0, 1.0);
	float phi = atan(side.y, side.x);
	vec3 glow = vec3(0.0);
	for (int i = 0; i < 3; i++) {
		for (int j = 0; j < 3; j++) {
			float a = phi + (float(j) - 1.0) * 0.25;
			vec3 d = vec3(cos(a), 0.0, sin(a)) * sin(1.5708 * (0.55 + 0.17 * float(i)));
			d.y = cos(1.5708 * (0.55 + 0.17 * float(i))) * dome_height;
			glow += read(dome_uv(d));
		}
	}
	glow *= glow_gain / 9.0 * (0.25 + 0.75 * near * near);
	EMISSION = shine + glow * 0.35;
}
