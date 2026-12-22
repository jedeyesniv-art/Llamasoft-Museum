// THE WALK BEHIND A CARD (owner 2026-12-22: "blur the environment"): what is on the screen, blurred and dimmed, under
// the controls card (controls_card.gd) and a game's text (about.gd). k = how far in (0 .. 1).
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float blur = 3.5;   // the mip level at k = 1
uniform float dim = 0.5;    // how much darker at k = 1
uniform float k = 1.0;

void fragment() {
	float lod = blur * k;
	vec2 px = SCREEN_PIXEL_SIZE * exp2(lod) * 0.75;
	vec3 c = textureLod(screen, SCREEN_UV, lod).rgb * 0.4;   // (five taps: one mip level alone shows its squares)
	c += textureLod(screen, SCREEN_UV + vec2(px.x, px.y), lod).rgb * 0.15;
	c += textureLod(screen, SCREEN_UV + vec2(-px.x, px.y), lod).rgb * 0.15;
	c += textureLod(screen, SCREEN_UV + vec2(px.x, -px.y), lod).rgb * 0.15;
	c += textureLod(screen, SCREEN_UV + vec2(-px.x, -px.y), lod).rgb * 0.15;
	COLOR = vec4(c * (1.0 - dim * k), 1.0);
}
