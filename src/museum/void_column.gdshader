// A HANDHELD'S COLUMN OF LIGHT (void_set.gd; owner 2026-12-19: "suspended midair in a column of a soft, subtle
// coloured glow"): a tall open cylinder drawn as light - brightest seen through its middle, nothing at its
// silhouette (soft edges), fading up into the void, a slow drift of thicker and thinner air rising in it.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

uniform vec3 colour : source_color = vec3(0.6, 0.8, 1.0);
uniform float strength = 0.2;
uniform float tall = 14.0;          // metres: the mesh's height (its foot at the deck)
uniform float fade_from = 0.15;     // where up it the light starts to thin (0..1)
uniform float soft = 2.0;           // how soft its silhouette is (higher: narrower core)
uniform sampler2D drift : repeat_enable, filter_linear_mipmap;

varying float up;

void vertex() {
	up = (VERTEX.y + tall * 0.5) / tall;
}

void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float body = pow(facing, soft);
	float rise = 1.0 - smoothstep(fade_from, 1.0, up);
	rise *= rise;
	float foot = smoothstep(0.0, 0.012, up);
	float air = texture(drift, vec2(UV.x * 2.0, up * tall * 0.12 - TIME * 0.03)).r;
	float air2 = texture(drift, vec2(UV.x * 3.0 + 0.4, up * tall * 0.3 - TIME * 0.05)).r;
	float k = body * rise * foot * (0.55 + 0.9 * air * air2);
	ALBEDO = colour * strength * k;
}
