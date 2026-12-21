// Neon as a cloud (neon_cloud.gd): one frame's geometry of Neon, as it stands before Neon's eye, drawn in the room
// as light (added). A mesh is one frame; `age` = how many frames ago. What Neon's flat feedback did to a layer's
// last picture each frame - some of it stays, it grows or shrinks - is done to the old geometry instead: dimmer
// by age, and nearer the eye (grown) or further (shrunk).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;

uniform sampler2D tex : filter_linear, repeat_enable;
uniform int mode = 0;                   // 0: the colour x the texture's green; 1: the texture x the colour's alpha
uniform bool no_texture = false;        // no picture to stand in for one of Neon's own layers: the colour alone
uniform float strength = 1.0;           // (neon_cloud.gd: less for the surfaces textured with Neon's own layers)
instance uniform float age = 0.0;
uniform float unit = 0.018;             // metres for one of Neon's units (its flat things are 500 away)
uniform float seat = 9.0;               // Neon's eye: this far in front of the node, looking at it
uniform float squash = 0.0;             // 0: each camera's own true shape; 1: every camera through the plain one
                                        // (as the layers lie over each other in Neon's picture)
uniform float stretch = 1.0;            // across (Neon stretches its square layers to the 16:9 screen: 1.78)
uniform float grow_gain = 1.0;          // how much of the layers' growing is done to the old geometry
uniform float trail = 1.0;              // the old frames' strength
uniform float brightness = 1.0;
// EDGE-ON (a knob, off: tried against the white ring, which was something else - see the fragment's end): a
// surface of light fades as it turns its edge to the visitor.
uniform float graze = 0.0;              // faded below this much facing (0..1: the cosine); 0 = no fading
uniform float exposure = 1.0;           // (neon_cloud.gd: follows how much light the frame is)
uniform float shown = 8.0;              // frames drawn
uniform float wanted = 8.0;             // ... and how many would be, but for the budget (neon_cloud.gd): as bright as those
uniform float trail_even = 0.7;         // 1: a long trail is no brighter in all than a short one (its light shared out)
// THE DOME (owner 2026-12-16: "this is on a box which feels wrong ... a sphere or oval"): each camera's picture is
// bent round Neon's eye - a point's place in its own camera's picture (-1..1) becomes an angle from straight
// ahead, its distance stays - and its square edge is faded to an oval, so no layer ends in a straight line.
uniform float dome = 1.0;               // 0: as Neon's cameras see it (flat pictures: the box); 1: bent round the eye
uniform float span = 1.35;              // the angle (radians) from straight ahead at a picture's edge
uniform vec2 oval = vec2(1.0, 0.72);    // the dome's reach across / up and down (1, 1: a sphere's cap)
uniform float edge = 0.35;              // how much of a picture's rim fades out (0: none - the square shows)
// PUSH AND PULSE: old frames drift outward; the whole cloud swells and brightens with the picture's energy.
uniform float push = 0.03;              // further from the eye for each frame of age (a part of its distance)
uniform float pulse = 0.0;              // 0..1, now (neon_cloud.gd, from Neon's picture)
uniform float pulse_size = 0.12;        // how much the cloud swells at a full pulse
uniform float pulse_light = 0.8;        // ... and brightens
// THE ROOM'S MOODS (room6.gd): a colour over it all, and how much of its own colour it keeps (0: grey)
uniform vec3 tint = vec3(1.0);
uniform float saturation = 1.0;
// ... and a box it stays out of (world space; room6.gd: the void's Neon beams down onto the Space Giraffe room, not into it)
uniform bool cut = false;
uniform vec3 cut_min = vec3(0.0);
uniform vec3 cut_max = vec3(0.0);

varying float v_fade;
varying vec4 v_col;
varying vec2 v_ndc;

void vertex() {
	vec4 n = CUSTOM0;                   // camera zoom across / down (of the plain one), stays, grows
	vec3 p = VERTEX;
	p.xy *= mix(vec2(1.0), n.xy, squash);
	p.x *= stretch;
	p /= pow(max(n.w, 0.01), age * grow_gain);
	float st = clamp(n.z, 0.0, 0.99);
	v_fade = age > 0.5 ? pow(st, age) * trail : 1.0;
	float wants = (1.0 - pow(st, wanted)) / (1.0 - st);
	v_fade *= pow(wants, 1.0 - trail_even) * (1.0 - st) / (1.0 - pow(st, shown));
	v_col = CUSTOM1;
	// where it is in its own camera's picture (the camera's zoom: n.xy x the plain 1.5625)
	v_ndc = VERTEX.xy / max(VERTEX.z, 1.0) * n.xy * 1.5625;
	if (VERTEX.z < 1.0) v_fade = 0.0;   // (behind Neon's eye)
	float r = length(v_ndc);
	float from_ahead = min(r, 1.6) * span;
	vec2 round_it = r > 0.0001 ? v_ndc / r : vec2(0.0);
	vec3 bent = vec3(sin(from_ahead) * round_it.x * oval.x, sin(from_ahead) * round_it.y * oval.y, cos(from_ahead)) * length(p);
	p = mix(p, bent, dome);
	p *= (1.0 + push * age) * (1.0 + pulse_size * pulse);
	v_fade *= 1.0 + pulse_light * pulse;
	VERTEX = vec3(p.x * unit, p.y * unit, seat - p.z * unit);
	// (an old frame faded to nothing is not drawn: its triangles all one point - `st` is a whole draw's)
	if (age > 0.5 && pow(st, age) < 0.03) VERTEX = vec3(0.0);
}

void fragment() {
	if (cut) {
		vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		if (all(greaterThan(w, cut_min)) && all(lessThan(w, cut_max))) discard;
	}
	vec4 t = no_texture ? vec4(1.0) : texture(tex, UV);
	vec3 c = mode == 0 ? v_col.rgb * (t.g * v_col.a) : t.rgb * v_col.a;
	// (nothing blinding right at the eye)
	float near = smoothstep(0.15, 1.2, length(VERTEX));
	near *= 1.0 - smoothstep(1.0 - edge, 1.0, length(v_ndc)) * step(0.001, edge);
	vec3 nrm = cross(dFdx(VERTEX), dFdy(VERTEX));
	float nl = length(nrm);
	if (graze > 0.0 && nl > 0.0) near *= smoothstep(0.0, graze, abs(dot(nrm / nl, normalize(VERTEX))));
	// (never below nothing: along a cut edge the colour between the corners comes out a hair under 0, a power of
	// that is no number at all, and the glow spread it into a white-hot ring - the "white ring" of preset 24)
	c = clamp(c, vec3(0.0), vec3(1.0));
	c = mix(vec3(dot(c, vec3(0.299, 0.587, 0.114))), c, saturation) * tint;
	ALBEDO = pow(c, vec3(2.2)) * (brightness * exposure * strength * v_fade * near);
}
