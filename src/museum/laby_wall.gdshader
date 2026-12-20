// The way in (labyrinth.gd): 3D Labyrinth's walls in a real 3D corridor, each with one look of its own, fixed to it
// (owner 2026-12-20: "textures should always apply to a surface and not move as we approach them"): the game draws a
// wall that faces the viewer as brick and one along the corridor as brown with white lines, so each wall here is the
// one or the other by its place - kind 0 the game's brick (its own 8 x 8 tile, laby_art.gd), 1 its finer brick (the
// walls the game shows through side openings), 2 the brown with the game's lines at each cell's edge and along the
// floor and the ceiling. The lines lie on the wall; on the view they are never thinner than a pixel of the game's
// (a cell of the tube). A picture of the game's own (the dead end's llama, graffiti) may cover part of a wall. No
// light: flat, as the game.
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform int kind = 0;
uniform vec3 brown : source_color = vec3(0.29, 0.15, 0.01);
uniform float white = 1.0;                 // the game's white (over 1: white still, through the tone mapping)
uniform sampler2D brick : filter_linear_mipmap_anisotropic, repeat_enable;   // masks: 1 white
uniform sampler2D hatch : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 tile = vec2(0.245, 0.148);     // a tile in metres: 8 VIC pixels, 8 lines, as the game draws a wall a cell off
uniform float high = 2.81;
uniform vec3 grid = vec3(0.0);              // a cell corner (world): the lines are a whole number of steps from it
uniform float step_m = 2.45;                // the lines' spacing along the wall
uniform float line_m = 0.03;                // the lines' width on the wall (m) ...
uniform vec2 cells = vec2(235.0, 220.2);    // ... and at least a cell of the tube (crtpp.gdshader's) on the view
uniform bool has_pic = false;
uniform sampler2D pic : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 pic_mid = vec3(0.0);           // the picture's middle (world)
uniform vec3 pic_axis = vec3(1.0, 0.0, 0.0);   // its left to right along the wall
uniform vec2 pic_size = vec2(1.0);          // metres

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// A line `d` (metres) from its middle: `w` metres wide, or `px` view pixels if that is wider (antialiased).
float stroke(float d, float fw, float w, float px) {
	float hw = 0.5 * max(w, px * fw);
	return 1.0 - smoothstep(hw - fw * 0.5, hw + fw * 0.5, d);
}

void fragment() {
	float a = abs(wn.x) > 0.5 ? wp.z - grid.z : wp.x - grid.x;   // along the wall
	float h = wp.y - grid.y;
	float m;
	if (kind == 2) {
		// the lines: at each cell's edge, and where the wall meets the floor and the ceiling (on the wall alone: the
		// whole of their width)
		vec2 cell_px = VIEWPORT_SIZE / cells;
		float da = abs(a - step_m * round(a / step_m));
		float dh = min(abs(h), abs(high - h));
		m = max(stroke(da, fwidth(a), line_m, 1.5 * cell_px.x), stroke(dh, fwidth(h), 2.0 * line_m, 2.0 * cell_px.y));
	} else {
		vec2 uv = vec2(a / tile.x, (high - h) / tile.y);
		m = kind == 1 ? texture(hatch, uv).r : texture(brick, uv).r;
	}
	if (has_pic) {
		vec3 d = wp - pic_mid;
		vec2 p = vec2(dot(d, pic_axis) / pic_size.x, -d.y / pic_size.y) + 0.5;
		if (p.x >= 0.0 && p.x <= 1.0 && p.y >= 0.0 && p.y <= 1.0) m = texture(pic, p).r;
	}
	ALBEDO = mix(brown, vec3(white), m);
}
