// CRT++'s trails fed back (src/shaders/psy_trail.frag.hlsl): the last trail zoomed / turned, faded, tinted; this
// frame's bright parts on top.
shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D prev : filter_linear, repeat_disable;     // the previous trail
uniform sampler2D picture : filter_linear, repeat_disable;  // this frame's picture, 1280 x 800
uniform vec4 move;    // 1 / zoom, turn, fade (this frame), threshold
uniform vec4 tint;    // rgb, amount (this frame)
uniform vec4 hue;     // cos, sin of the hue turn, aspect, feed gain
uniform vec4 weigh;   // rgb: the trail's brightness for the tint
vec3 hue_turn(vec3 c, float cs, float sn) {
	const vec3 k = vec3(0.57735);
	return c * cs + cross(k, c) * sn + k * dot(k, c) * (1.0 - cs);
}
void fragment() {
	vec2 d = UV - 0.5;
	d.x *= hue.z;
	float cs = cos(move.y), sn = sin(move.y);
	d = vec2(d.x * cs + d.y * sn, -d.x * sn + d.y * cs) * move.x;
	d.x /= hue.z;
	vec2 uv = d + 0.5;
	vec3 trail = vec3(0.0);
	if (all(greaterThanEqual(uv, vec2(0.0))) && all(lessThanEqual(uv, vec2(1.0)))) trail = textureLod(prev, uv, 0.0).rgb;
	trail = max(hue_turn(trail, hue.x, hue.y), vec3(0.0)) * move.z;
	float l = max(dot(trail, weigh.rgb), 0.0);
	trail = mix(trail, l * tint.rgb * 2.2, tint.w);
	vec3 pic = textureLod(picture, UV, 0.0).rgb;
	float pl = max(pic.r, max(pic.g, pic.b));
	vec3 feed = pic * hue.w * smoothstep(move.w, move.w + 0.1, pl);
	COLOR = vec4(min(max(feed, trail), vec3(4.0)), 1.0);
}
