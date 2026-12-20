// The way in (labyrinth.gd): the corridor's floor, and the hall's light on it as the door opens - a lamp in the hall,
// the light that passes the doorway (and not the leaf, swinging into the hall) falls on the brown floor
// (laby_light.gdshaderinc). Flat otherwise, as the game.
shader_type spatial;
render_mode unshaded, cull_disabled;

#include "res://laby_light.gdshaderinc"

uniform vec3 brown : source_color = vec3(0.29, 0.15, 0.01);
uniform vec3 glow : source_color = vec3(1.0, 0.88, 0.7);

varying vec3 lp;

void vertex() {
	lp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - origin;
}

void fragment() {
	float lit = 0.0;
	if (lp.z > 0.0 && amount > 0.0) {
		float pen = light_pen(lp);
		lit = light_doorway(lp, pen) * light_leaf(lp, pen);
	}
	ALBEDO = mix(brown, glow, lit * amount * 0.85);
}
