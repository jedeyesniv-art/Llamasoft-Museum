// The Space Giraffe room's doorway seen from the catwalk (room6.gd): the room drawn by a second camera, the same
// view as the visitor's, only the room's layer - shown here at the same place on the screen, so the room is seen
// only through its door (owner 2026-12-16: "only see the door in, floating in space").
shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;

uniform sampler2D view : source_color, filter_linear;
uniform sampler2D view_r : source_color, filter_linear;   // (a headset's right eye: vr.gd window)
uniform float live = 1.0;      // (room6.gd, the way back: 0 - not drawn from so far off: `rest`, the place's glow)
uniform vec3 rest = vec3(0.0);

void fragment() {
	ALBEDO = mix(rest, VIEW_INDEX == 0 ? texture(view, SCREEN_UV).rgb : texture(view_r, SCREEN_UV).rgb, live);
}
