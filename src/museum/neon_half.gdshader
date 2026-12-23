// Neon's half-size view (neon_half.gd) laid over the visitor's picture as light: one sheet the size of the screen,
// drawn where Neon's own frames were among the see-through things. What stands before Neon is black in it already.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;

uniform sampler2D view : filter_linear, repeat_disable;
uniform sampler2D view_r : filter_linear, repeat_disable;   // (a headset's right eye: vr.gd window)

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	ALBEDO = VIEW_INDEX == 0 ? texture(view, SCREEN_UV).rgb : texture(view_r, SCREEN_UV).rgb;
}
