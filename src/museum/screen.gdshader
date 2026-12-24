// The exhibit's screen: the game's picture as light (unshaded, brighter than white so it glows).
shader_type spatial;
render_mode unshaded, cull_disabled;
#include "screen_picture.gdshaderinc"
void fragment() {
	vec3 c;
	if (!picture_at(UV, c)) discard;
	ALBEDO = c;
}
