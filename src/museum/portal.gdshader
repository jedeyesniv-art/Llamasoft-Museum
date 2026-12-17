// The Space Giraffe room's doorway seen from the catwalk (room6.gd): the room drawn by a second camera, the same
// view as the visitor's, only the room's layer - shown here at the same place on the screen, so the room is seen
// only through its door (owner 2026-12-16: "only see the door in, floating in space").
shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;

uniform sampler2D view : source_color, filter_linear;

void fragment() {
	ALBEDO = texture(view, SCREEN_UV).rgb;
}
