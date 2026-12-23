// THE SHEEP IN SPACE CORRIDOR'S FLOOR AND THE BEND'S (main.gd; one floor, one polish): dark, and a mirror of what
// stands over it - worked out here, the eye's ray bounced off the floor and followed to
//   THE VAULT      the half cylinder over the corridor: its own picture read where the ray lands
//   COLOURSPACE    the bend's outer wall, a quarter of an upright cylinder: its film, laid round as the wall lays it
//   CIPPY          before that wall: his shape in black, and himself in the museum's colour of the moment
//   the bend's inner wall: dark stone, in front of the rest
// So the reflections are there from anywhere - out in the hall, down the corridor, round the bend - and nothing
// switches on at a doorway (owner 2026-12-19: the screen-space reflections came on only on entering the corridor,
// and the bend's only in its corner). Blurred a little by the polish, stronger at a low angle. Rough to the
// renderer: screen-space reflections leave these floors alone.
shader_type spatial;

uniform sampler2D picture : source_color, filter_linear, repeat_disable;   // the vault's
uniform vec3 axis_at;                 // the vault's middle on the floor
uniform float radius = 6.0;
uniform float len = 25.0;             // along z
uniform float screen_gain = 1.5;      // the vault's own brightness (screen.gdshader's gain)
uniform float reflect_gain = 0.6;
uniform vec3 base : source_color = vec3(0.03, 0.03, 0.035);
// the bend (room2.gd): its centre (x, z), the outer and inner walls' radii, their height
uniform bool bend = false;
uniform vec2 bend_c;
uniform float bend_out = 18.0;
uniform float bend_in = 6.0;
uniform float bend_h = 9.0;
uniform sampler2D cs_picture : source_color, filter_linear, repeat_disable;
uniform float cs_gain = 1.7;
uniform float cs_tiles = 2.0;
uniform bool cs_flip = false;
uniform bool cippy = false;
uniform sampler2D cippy_shape : filter_nearest, repeat_disable;
uniform vec3 cippy_at;                // his middle
uniform vec3 cippy_out;               // from the bend's middle to him (a unit vector)
uniform vec2 cippy_size;
uniform vec3 cippy_colour : source_color = vec3(1.0);

// THE PLAZA'S DUST (owner 2026-12-19: "some of this dust should have blown or been tracked into the shiny corridor
// preceding it as a way to link the rooms together"): thick at the plaza's threshold, thinning round the bend in
// wind-blown streaks, lying longest along the walls. Where dust lies there is no mirror. (No footprints: owner
// 2026-12-19, "remove the footprints from the dust in the entrance".)
uniform float dust = 0.0;
uniform vec3 dust_colour : source_color = vec3(0.42, 0.39, 0.35);
uniform float dust_from;              // the plaza's threshold (x; the way runs east from it, then round the bend)
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;

varying vec3 wpos;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// The far crossing of the circle |p + t d| = r (t < 0: none).
float circle(vec2 p, vec2 d, float r) {
	float a = dot(d, d);
	if (a < 1e-6) return -1.0;
	float b = dot(p, d);
	float disc = b * b - a * (dot(p, p) - r * r);
	if (disc < 0.0) return -1.0;
	return (-b + sqrt(disc)) / a;
}

// On the bend's quarter (east of its centre, north of the corridor's end)?
bool on_arc(vec3 h) {
	return h.x >= bend_c.x && h.z <= bend_c.y && h.y >= 0.0 && h.y <= bend_h;
}

vec3 seen(vec3 from, vec3 dir) {
	// the vault: from under it, or in through its mouth at the corridor's far end
	float end_z = axis_at.z - len * 0.5;
	bool in_reach = true;
	if (from.z < end_z) {
		in_reach = dir.z > 1e-5;
		if (in_reach) {
			vec3 mouth = from + dir * ((end_z - from.z) / dir.z);
			in_reach = length(mouth.xy - axis_at.xy) < radius;
		}
	}
	if (in_reach) {
		float t = circle(from.xy - axis_at.xy, dir.xy, radius);
		if (t > 0.0) {
			vec3 hit = from + dir * t;
			vec2 h = hit.xy - axis_at.xy;
			float u = (hit.z - axis_at.z) / len + 0.5;
			if (h.y >= 0.0 && u >= 0.0 && u <= 1.0) return texture(picture, vec2(u, atan(h.y, -h.x) / 3.14159265)).rgb * screen_gain;
		}
	}
	if (!bend) return vec3(0.0);
	vec2 p = from.xz - bend_c;
	float t_out = circle(p, dir.xz, bend_out);
	if (t_out <= 0.0) return vec3(0.0);
	vec3 hit = from + dir * t_out;
	if (!on_arc(hit)) return vec3(0.0);
	// the inner wall in the way (the ray starts outside it: its near side is the far root's other)
	float a = dot(dir.xz, dir.xz), b = dot(p, dir.xz), cc = dot(p, p) - bend_in * bend_in;
	float disc = b * b - a * cc;
	if (disc > 0.0 && cc > 0.0) {
		float t_in = (-b - sqrt(disc)) / a;
		if (t_in > 0.0 && t_in < t_out && on_arc(from + dir * t_in)) return vec3(0.004, 0.004, 0.005);
	}
	float ang = atan(-(hit.z - bend_c.y), hit.x - bend_c.x);
	float f = fract(ang / 1.5707963 * cs_tiles);
	if (cs_flip) f = 1.0 - f;
	vec3 col = texture(cs_picture, vec2(clamp(f, 0.001, 0.999), 1.0 - hit.y / bend_h)).rgb * cs_gain;
	if (cippy) {
		vec3 right = vec3(-cippy_out.z, 0.0, cippy_out.x);
		for (int k = 0; k < 2; k++) {   // his shape in black a little behind and larger, then himself
			float back = k == 0 ? 0.12 : 0.0;
			float grow = k == 0 ? 1.1 : 1.0;
			vec3 at = cippy_at + cippy_out * back;
			float den = dot(dir, cippy_out);
			if (den < 1e-5) continue;
			float t = dot(at - from, cippy_out) / den;
			if (t <= 0.0 || t > t_out) continue;
			vec3 h = from + dir * t - at;
			vec2 uv = vec2(dot(h, right) / (cippy_size.x * grow) + 0.5, 0.5 + h.y / (cippy_size.y * grow));
			if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) continue;
			if (texture(cippy_shape, uv).a >= 0.5) col = k == 0 ? vec3(0.0) : cippy_colour * 2.2;
		}
	}
	return col;
}

void fragment() {
	// the dust: where on the way this is - s metres from the plaza, t across (0 the middle)
	float lies = 0.0;
	if (bend && dust > 0.0) {
		float mid_r = axis_at.x - bend_c.x;
		float s;
		float t;
		if (wpos.z > bend_c.y) { s = (bend_c.x - dust_from) + 1.5707963 * mid_r + (wpos.z - bend_c.y); t = wpos.x - axis_at.x; }
		else if (wpos.x < bend_c.x) { s = wpos.x - dust_from; t = (bend_c.y - wpos.z) - mid_r; }
		else {
			vec2 q = vec2(wpos.x - bend_c.x, bend_c.y - wpos.z);
			s = (bend_c.x - dust_from) + (1.5707963 - atan(q.y, q.x)) * mid_r;
			t = length(q) - mid_r;
		}
		vec3 streak = texture(noise_map, vec2(s * 0.045, t * 0.19)).rgb;       // (long the way the wind went)
		vec3 fine = texture(noise_map, vec2(s, t) * 0.9).rgb;
		float edge = smoothstep(0.45, 0.98, abs(t) / bend_in);
		float amount = exp(-s / 6.5) * (0.55 + 1.1 * streak.r) + edge * exp(-s / 13.0) * (0.35 + 1.0 * streak.g);
		lies = smoothstep(0.3, 0.95, amount + (fine.g - 0.5) * 0.3);
		lies *= dust;
	}
	ALBEDO = mix(base, dust_colour * (0.8 + 0.4 * texture(noise_map, wpos.xz * 1.7).r), lies);
	ROUGHNESS = 0.8;
	SPECULAR = 0.2 * (1.0 - lies);
	vec3 eye = (INV_VIEW_MATRIX * vec4(EYE_OFFSET, 1.0)).xyz;   // (each eye its own in a headset - vr.gd; else EYE_OFFSET is 0)
	vec3 ray = normalize(wpos - eye);
	vec3 shine = vec3(0.0);
	if (ray.y < 0.0 && wpos.y > -0.01) {   // (its top, seen from above)
		vec3 bounce = reflect(ray, vec3(0.0, 1.0, 0.0));
		// the polish's blur: a few rays round the bounce
		float turn = hash(wpos.xz * 91.7) * 6.2832;
		vec3 side = normalize(cross(bounce, vec3(0.0, 1.0, 0.0)));
		vec3 up = cross(side, bounce);
		const int TAPS = 12;
		for (int k = 0; k < TAPS; k++) {
			float r = sqrt((float(k) + 0.5) / float(TAPS)) * 0.013;
			float a = float(k) * 2.39996 + turn;
			shine += seen(wpos, normalize(bounce + (side * cos(a) + up * sin(a)) * r));
		}
		float graze = 1.0 - clamp(-ray.y, 0.0, 1.0);
		float fresnel = mix(0.3, 1.0, pow(graze, 3.0));
		shine *= fresnel * reflect_gain / float(TAPS) * (1.0 - lies) * (1.0 - lies);
	}
	EMISSION = shine;
}
