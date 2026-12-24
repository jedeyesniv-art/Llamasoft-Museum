// THE PICTURE IN PLAY IS CLEAN (owner 2026-12-24: "crisp in play but affected by haze elsewise ... the haze fade away
// from the screen when we start playing"): the same picture once more over the screen's own (its next_pass), without
// the haze and drawn after the shafts of light and the dust - so it covers what they laid over it - as much as `clean`.
// main.gd _clean_play fades it in as a game is picked up and out as it is put down; not there at all otherwise.
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
#include "screen_picture.gdshaderinc"
uniform float clean = 0.0;
void fragment() {
	vec3 c;
	if (!picture_at(UV, c)) discard;
	ALBEDO = c;
	ALPHA = clean;
}
