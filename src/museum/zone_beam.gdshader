// The Tempest Zone's beams (zone_rave.gd): a cone of added light from nowhere - nothing at its top, where it comes
// out of the dark; soft at its edges (seen side-on a cone's skin is edge-on: faint); hazy along its length, the haze
// drifting. No lamp: it lights nothing (its pool on the floor is a disc of its own).
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

uniform vec3 colour : source_color = vec3(1.0);
uniform float gain = 0.0;
uniform float time = 0.0;
varying float along;
varying vec3 wpos;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float haze(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	along = 0.5 - VERTEX.y;   // 0 at the source, 1 at the far end
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float skin = pow(facing, 1.6);
	float len = smoothstep(0.0, 0.22, along) * (1.0 - 0.6 * along);
	float h = haze(wpos * 0.22 + vec3(time * 0.07, -time * 0.05, time * 0.04));
	ALBEDO = colour * gain * 0.6 * skin * len * mix(0.5, 1.0, h);   // (0.6: at full the beams hid the dome behind them)
}
