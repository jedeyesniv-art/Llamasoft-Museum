// The way in (labyrinth.gd): the hall's light through the door, as it falls on the corridor's floor
// (laby_floor.gdshader; kept apart for anything else it might light). Coordinates are the corridor's: the doorway's foot at 0, the
// corridor along +z; the leaf hinged at +x, swinging into the hall (-z).
uniform vec3 origin = vec3(0.0);            // the corridor's origin (world)
uniform vec3 lamp = vec3(0.0, 3.2, -6.0);   // the hall's light
uniform vec2 door = vec2(1.5, 2.3);
uniform float angle = 0.0;                  // the leaf's opening (radians)
uniform float amount = 0.0;

// The penumbra at `p`: wider further from the door.
float light_pen(vec3 p) {
	return 0.03 + 0.1 * p.z / -lamp.z;
}

// How much of the doorway the line from `p` to the lamp passes (soft at its edges).
float light_doorway(vec3 p, float pen) {
	float s = p.z / (p.z - lamp.z);
	vec3 q = mix(p, lamp, s);
	return smoothstep(-pen, pen, door.x * 0.5 - abs(q.x)) * smoothstep(-pen, pen, door.y - q.y) * smoothstep(-pen, pen, q.y);
}

// 1 where the leaf is not across the line from `p` to the lamp.
float light_leaf(vec3 p, float pen) {
	vec2 h = vec2(door.x * 0.5, 0.0);
	vec2 d = vec2(-cos(angle), -sin(angle)) * door.x;
	vec2 a = p.xz;
	vec2 b = lamp.xz - p.xz;
	float den = b.x * d.y - b.y * d.x;
	if (abs(den) < 1e-6) return 1.0;
	vec2 ha = h - a;
	float r = (ha.x * d.y - ha.y * d.x) / den;
	float w = (ha.x * b.y - ha.y * b.x) / den;
	if (r <= 0.0 || r >= 1.0 || mix(p.y, lamp.y, r) >= door.y) return 1.0;
	float e = pen / door.x;
	return 1.0 - smoothstep(-e, e, w) * (1.0 - smoothstep(1.0 - e, 1.0 + e, w));
}
