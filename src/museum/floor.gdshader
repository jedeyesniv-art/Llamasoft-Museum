// The hall's floor: treated (sealed, polished) concrete - grey and mottled, one unbroken pour (no joints: owner
// 2026-12-15), and half a mirror: the exhibit's screen shows in it, blurred by the surface and stronger at a low angle.
// The reflection is worked out here (the eye's ray bounced off the floor to the screen's wall), so it needs no
// second copy of the room and holds in VR.
shader_type spatial;

uniform sampler2D picture : source_color, filter_linear, repeat_disable;
uniform vec3 screen_centre;
uniform vec2 screen_size;
uniform vec2 uv_at = vec2(0.0);       // the part of the picture the screen shows (screen.gdshader's)
uniform vec2 uv_size = vec2(1.0);
uniform float screen_gain = 1.5;      // the screen's own brightness (screen.gdshader's gain)
uniform float reflect_gain = 0.55;
uniform float albedo_gain = 1.0;      // (room2.gd: the same concrete, darker under its stronger lamps)
uniform float rough_gain = 1.0;       // (... and smoother, so its screens show in it)

varying vec3 wpos;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// (each octave turned, so the noise's square lattice doesn't show as tiles)
float fbm(vec2 p, int octaves) {
	float v = 0.0, a = 0.5;
	const mat2 turn = mat2(vec2(1.62, 1.18), vec2(-1.18, 1.62));
	for (int k = 0; k < octaves; k++) {
		v += a * noise(p);
		p = turn * p + vec2(17.1, 9.2);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float cloud = fbm(p * 0.22 + 3.7, 4);                      // the pour's broad mottling
	float trowel = fbm(p * vec2(1.3, 3.4) + cloud * 4.0, 3);   // the float's streaks
	float grain = noise(p * 55.0);
	vec3 base = mix(vec3(0.15, 0.15, 0.147), vec3(0.25, 0.25, 0.243), cloud);
	base *= 0.92 + 0.14 * trowel + 0.05 * (grain - 0.5);
	float rough = clamp((0.16 + 0.22 * trowel + 0.10 * cloud) * rough_gain, 0.05, 1.0);
	ALBEDO = base * albedo_gain;
	ROUGHNESS = rough;
	METALLIC = 0.0;
	SPECULAR = 0.55;

	// the screen in the floor
	vec3 eye = (INV_VIEW_MATRIX * vec4(EYE_OFFSET, 1.0)).xyz;   // (each eye its own in a headset - vr.gd; else EYE_OFFSET is 0)
	vec3 ray = normalize(wpos - eye);
	vec3 bounce = reflect(ray, vec3(0.0, 1.0, 0.0));
	vec3 shine = vec3(0.0);
	if (reflect_gain > 0.0 && bounce.z < -0.0001) {   // (reflect_gain 0: the concrete alone - room2.gd)
		float t = (screen_centre.z - wpos.z) / bounce.z;
		vec3 hit = wpos + bounce * t;
		vec2 uv = (hit.xy - screen_centre.xy) / screen_size + 0.5;
		uv.y = 1.0 - uv.y;
		// the rougher the patch and the longer the bounce, the wider the blur
		float spread = (0.012 + 0.09 * rough) * t;
		vec2 blur = vec2(spread) / screen_size;
		float turn = hash(p * 91.7) * 6.2832;
		vec3 sum = vec3(0.0);
		const int TAPS = 9;
		for (int k = 0; k < TAPS; k++) {
			float r = sqrt((float(k) + 0.5) / float(TAPS));
			float a = float(k) * 2.39996 + turn;
			vec2 q = uv + vec2(cos(a), sin(a)) * r * blur;
			vec2 inside = step(vec2(0.0), q) * step(q, vec2(1.0));
			vec2 pq = uv_at + q * uv_size;
			vec2 in_pic = step(vec2(0.0), pq) * step(pq, vec2(1.0));
			sum += texture(picture, pq).rgb * inside.x * inside.y * in_pic.x * in_pic.y;
		}
		float graze = 1.0 - clamp(dot(-ray, vec3(0.0, 1.0, 0.0)), 0.0, 1.0);
		float fresnel = mix(0.10, 1.0, pow(graze, 3.0));
		shine = sum / float(TAPS) * screen_gain * fresnel * reflect_gain * (1.0 - 0.5 * rough);
	}
	EMISSION = shine;
}
