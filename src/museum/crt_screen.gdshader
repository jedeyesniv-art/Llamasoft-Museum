// The Tempest Zone's television (room4.gd): the game's picture on the CRT model's own glass (Museum\models\
// crt_tv.glb's "Screen": curved, its UVs u 0 .. 1 across and v0 .. v1 up it). u0 .. u1: the part of the picture
// across (crt_glass.gdshader's). The glass keeps its shine: the room's lights show in it over the picture.
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D picture : source_color, filter_linear, repeat_disable;
uniform float gain = 1.25;
uniform float u0 = 0.0;
uniform float u1 = 1.0;
uniform float v0 = 0.122;
uniform float v1 = 0.878;

void fragment() {
	vec2 at = vec2(mix(u0, u1, UV.x), 1.0 - (UV.y - v0) / (v1 - v0));
	// (a tube's picture dims a little into its corners)
	vec2 c = at * 2.0 - 1.0;
	float corner = 1.0 - 0.18 * dot(c * c, c * c);
	ALBEDO = vec3(0.004);
	EMISSION = texture(picture, clamp(at, 0.0, 1.0)).rgb * gain * corner + vec3(0.006, 0.006, 0.008);
	ROUGHNESS = 0.07;
	SPECULAR = 0.6;
}
