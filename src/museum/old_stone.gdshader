// OLD STONE (room2.gd: the plaza's floor, its walls, terraces, frames). A real surface set (Museum\materials) laid
// in the world's own squares - a floor from above, a wall from its face - and AGED here:
//   DEPTH      the set's height map: the eye's ray is walked down into the stones (the joints are sunk, the stones
//              stand proud, and hide one another at a low angle); the joints shaded darker
//   WEATHER    large slow changes of tone, damp streaks down the walls, moss and lichen in the joints and at the
//              walls' feet
//   DUST       pale, matt: lying in the joints, in drifts over a floor, piled against the room's walls, on a wall's
//              foot
// The numbers are uniforms: each surface takes what suits it.
shader_type spatial;

uniform sampler2D colour_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ao_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D height_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;   // three slow noises (r, g, b), wrapping
uniform vec3 tint : source_color = vec3(1.0);
uniform float metres = 3.0;          // one tile of the set
uniform float relief = 1.0;          // the normal map's strength
uniform float depth = 0.0;           // the stones' height in metres (0: flat, no walk)
uniform vec2 height_range = vec2(0.0, 1.0);   // the height map's own lowest and highest (each set's differs)
uniform vec2 joint_range = vec2(0.18, 0.55);  // ... and from where to where a joint becomes a stone's face (of that range)
uniform bool joint_from_ao = false;           // (a set whose height map has no joints: its occlusion map's dark)
uniform float joints = 0.6;          // how much darker the joints are
uniform float age = 0.5;             // the slow changes of tone
uniform float streaks = 0.0;         // damp, down a wall
uniform float moss = 0.4;
uniform float dust = 0.5;
uniform vec3 dust_colour : source_color = vec3(0.58, 0.53, 0.46);
uniform vec4 room = vec4(0.0);       // a floor's room (min x, min z, max x, max z): dust piles against its walls
uniform float rough_gain = 1.0;

varying vec3 wpos;
varying vec3 wnormal;

float height_at(vec2 uv, float lod) {
	return clamp((textureLod(height_map, uv, lod).r - height_range.x) / (height_range.y - height_range.x), 0.0, 1.0);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnormal = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(wnormal);
	vec3 an = abs(n);
	// the face's own squares: where u and v run in the world
	vec2 uv;
	vec3 t;
	vec3 b;
	bool flat_face = an.y > an.x && an.y > an.z;
	if (flat_face) { uv = wpos.xz; t = vec3(1.0, 0.0, 0.0); b = vec3(0.0, 0.0, 1.0); }
	else if (an.x > an.z) { uv = vec2(wpos.z, -wpos.y); t = vec3(0.0, 0.0, 1.0); b = vec3(0.0, -1.0, 0.0); }
	else { uv = vec2(wpos.x, -wpos.y); t = vec3(1.0, 0.0, 0.0); b = vec3(0.0, -1.0, 0.0); }
	uv /= metres;
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	vec3 eye = (INV_VIEW_MATRIX * vec4(EYE_OFFSET, 1.0)).xyz;   // (each eye its own in a headset)
	vec3 to_eye = eye - wpos;
	float away = length(to_eye);
	// DEPTH: walk the ray down through the height map (fading out with distance: far off it is only shimmer)
	float walk = depth * (1.0 - smoothstep(14.0, 30.0, away));
	if (walk > 0.0005) {
		vec3 v = to_eye / away;
		vec3 vt = vec3(dot(v, t), dot(v, b), max(dot(v, n), 0.0));
		float steps = mix(22.0, 8.0, vt.z);
		vec2 step_uv = vt.xy / max(vt.z, 0.3) * (walk / metres) / steps;
		float lod = max(0.0, log2(max(length(dx), length(dy)) * float(textureSize(height_map, 0).x)));
		float layer = 0.0;
		float h = 1.0 - height_at(uv, lod);
		float before = h;
		vec2 at = uv;
		for (int i = 0; i < 22; i++) {
			if (layer >= h || float(i) >= steps) break;
			before = h - layer;
			at -= step_uv;
			layer += 1.0 / steps;
			h = 1.0 - height_at(at, lod);
		}
		float after = layer - h;
		float k = after / max(after + before, 1e-4);
		uv = at + step_uv * clamp(k, 0.0, 1.0);
	}
	vec3 col = textureGrad(colour_map, uv, dx, dy).rgb * tint;
	vec3 nm = textureGrad(normal_map, uv, dx, dy).rgb * 2.0 - 1.0;
	// (its third part made from the other two, as Godot's own materials do: a packed normal map - look.gd THE PACKED
	// TEXTURES, BC5 - keeps red and green alone; owner 2026-12-21: the second room's floor "grainier and less detailed")
	nm.z = sqrt(max(0.0, 1.0 - dot(nm.xy, nm.xy)));
	float rough = textureGrad(rough_map, uv, dx, dy).r;
	float ao = textureGrad(ao_map, uv, dx, dy).r;
	float high = clamp((textureGrad(height_map, uv, dx, dy).r - height_range.x) / (height_range.y - height_range.x), 0.0, 1.0);
	float joint = 1.0 - smoothstep(joint_range.x, joint_range.y, joint_from_ao ? ao : high);   // 1 in the joints
	// the world where the eye's ray landed (the noises follow the stones, not the flat face)
	vec3 p = wpos;
	vec2 across = flat_face ? p.xz : (an.x > an.z ? p.zy : p.xy);
	vec3 slow = texture(noise_map, across * 0.021).rgb;
	vec3 mid = texture(noise_map, across * 0.11 + vec2(0.37, 0.61)).rgb;
	vec3 fine = texture(noise_map, across * 0.83 + vec2(0.11, 0.29)).rgb;
	// WEATHER: tone
	col *= mix(1.0, 0.62 + 0.75 * slow.r, age);
	col = mix(col, col * vec3(1.10, 0.98, 0.84), age * smoothstep(0.45, 0.75, slow.g));       // warmer here
	col = mix(col, col * vec3(0.80, 0.88, 0.95) * 0.8, age * smoothstep(0.5, 0.8, mid.b));    // colder, darker there
	// damp streaks down a wall: long, thin, from the top
	if (!flat_face && streaks > 0.0) {
		float along = an.x > an.z ? p.z : p.x;
		float s = texture(noise_map, vec2(along * 0.19, p.y * 0.011)).g * 0.65 + texture(noise_map, vec2(along * 0.71, p.y * 0.035)).r * 0.35;
		s = smoothstep(0.52, 0.72, s) * streaks;
		col *= 1.0 - 0.55 * min(s, 1.3);
		col = mix(col, col * vec3(0.75, 1.0, 0.8), 0.35 * min(s, 1.0));   // (a little green where the damp runs)
		rough = mix(rough, rough * 0.8, s);
	}
	// moss and lichen: in the joints, in patches, at a wall's foot
	float foot = flat_face ? 0.0 : exp(-max(p.y, 0.0) / 1.4);
	float low = flat_face ? 0.0 : exp(-max(p.y, 0.0) / (0.25 + 0.5 * mid.b));   // (a wall's very foot: where dust lies against it)
	float m = mid.g * 0.55 + fine.b * 0.25 + joint * 0.45 + foot * 0.35;
	float mossy = smoothstep(0.72, 0.95, m) * moss;
	col = mix(col, vec3(0.055, 0.075, 0.03) * (0.5 + fine.r), mossy);
	float lichen = smoothstep(0.80, 0.86, fine.g * 0.7 + mid.r * 0.3) * (1.0 - joint) * moss * (flat_face ? 0.2 : 0.5);
	col = mix(col, vec3(0.42, 0.43, 0.33), lichen);
	// the joints, darker
	col *= 1.0 - joints * joint * (1.0 - mossy * 0.5);
	ao = mix(ao, ao * ao, joints) * (1.0 - 0.5 * joints * joint);
	// DUST
	float d;
	if (flat_face) {
		float drift = smoothstep(0.42, 0.7, mid.r * 0.6 + slow.b * 0.6);
		float edge = 0.0;
		if (room.z > room.x) {
			float to_wall = min(min(p.x - room.x, room.z - p.x), min(p.z - room.y, room.w - p.z));
			edge = 1.0 - smoothstep(0.0, 2.2 + 2.5 * mid.g, to_wall);
		}
		float wisp = smoothstep(0.4, 0.75, fine.b * 0.5 + mid.g * 0.5);
		d = 0.14 + joint * 0.9 + drift * 0.3 + wisp * 0.25 * (1.0 - high * 0.5) + edge * 0.9 + (fine.r - 0.5) * 0.25;
		d *= step(0.0, n.y);
	} else {
		d = low * (0.7 + 0.6 * mid.r) + joint * 0.3 * foot;
	}
	d = clamp(d * dust, 0.0, 1.0);
	col = mix(col, dust_colour * (0.8 + 0.4 * fine.g), d * 0.92);
	nm = normalize(mix(nm, vec3(0.0, 0.0, 1.0), d * 0.75));
	rough = mix(clamp(rough * rough_gain, 0.0, 1.0), 1.0, max(d, mossy));
	ao = mix(ao, 1.0, d * joint * 0.5);       // (dust fills the joints: less of a hole)
	nm.xy *= relief;
	vec3 wn = normalize(t * nm.x - b * nm.y + n * max(nm.z, 0.05));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	ALBEDO = col * mix(1.0, ao, 0.45);        // (the joints stay dark under a lamp too)
	ROUGHNESS = rough;
	SPECULAR = 0.3 * (1.0 - d);
	AO = ao;
	AO_LIGHT_AFFECT = 0.4;
}
