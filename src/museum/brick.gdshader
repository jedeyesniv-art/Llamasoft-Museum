// The way in (labyrinth.gd): 3D Labyrinth's end walls - white bricks, the screen's brown between them - flat, as
// the game draws them (no light).
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 brick : source_color = vec3(1.0);
uniform vec3 mortar : source_color = vec3(0.42, 0.22, 0.1);
uniform vec2 size = vec2(0.46, 0.2);     // a brick, metres
uniform float gap = 0.035;
varying vec3 at;
varying vec3 facing;
void vertex() {
	at = VERTEX;
	facing = NORMAL;
}
void fragment() {
	vec2 p = abs(facing.x) > 0.5 ? at.zy : at.xy;
	float row = floor(p.y / size.y);
	vec2 q = vec2(p.x + (mod(row, 2.0) < 0.5 ? 0.0 : size.x * 0.5), p.y);
	vec2 in_brick = mod(q, size);
	bool line = in_brick.x < gap || in_brick.y < gap;
	ALBEDO = line ? mortar : brick;
}
