// The VLM in depth (vlm_stack.gd): every slice of the stack in one mesh, oldest first. A quad's corner is a corner
// of the VLM's canvas; the slice's own map (every feedback since it was drawn) puts it where the VLM has it now, and
// the map's zoom is turned into distance from the seat - with the slice's size changed to match, so that from the
// seat every slice sits exactly where the flat VLM draws it.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

const int N = 96;                       // (vlm_stack.gd SLICES)
uniform sampler2DArray slices : filter_nearest, repeat_disable;
uniform float xf[768];                  // a quad: l00, l01, l10, l11, tx, ty, shade, layer (-1: none)
uniform float xg[96];                   // ... and its gain (VLM-2's fade by a factor; the VLM's 1)
uniform vec2 canvas = vec2(384.0);      // the canvas, pixels
uniform vec2 origin = vec2(0.0);        // the screen's (0, 0) in it
uniform vec4 view = vec4(24.0, 69.0, 326.0, 240.0);     // the picture's part of the screen (x, y, w, h)
uniform vec4 window = vec4(0.0, 0.0, 384.0, 384.0);     // the feedback's window (x, y, w, h)
uniform vec2 size = vec2(8.0, 6.0);     // the picture at the plane, metres
uniform float seat = 9.0;               // the seat's distance from the plane
uniform float depth_gain = 1.0;         // 0: flat; 1: the zoom is distance
uniform float age_step = 0.0;           // metres further for each frame of age
uniform float brightness = 1.0;
uniform float black_hides = 0.0;        // marks drawn black hide what is behind them (as on the flat VLM)
uniform bool clip_window = true;
uniform bool view_only = true;
uniform bool dome = false;              // (vlm_stack.gd's dome: the picture over a dome, its slices shells)
uniform float dome_near = 40.0;
uniform float dome_far = 180.0;
uniform float dome_height = 0.65;
uniform float dome_lo = 0.0;            // the depth (log zr) at the near shell ... at the far one
uniform float dome_hi = 1.0;
uniform float mirror_gain = 0.4;        // (MIRROR - vlm_stack.gd's mirror: the dome in the floor, this strong at a low angle)

varying flat float v_layer;
varying flat float v_shade;
varying flat float v_gain;
varying flat float v_fade;
varying vec2 v_q;
varying vec2 v_v;
varying vec2 v_uv;                      // the canvas texel (the dome: worked back from the view)

void vertex() {
	int quad = int(UV2.x + 0.5);
	int j = quad * 8;
	float age = float(N - 1 - quad);
	v_layer = xf[j + 7];
	v_shade = xf[j + 6];
	v_gain = xg[quad];
	vec2 p = UV * canvas - origin;
	vec2 q = vec2(xf[j] * p.x + xf[j + 1] * p.y + xf[j + 4], xf[j + 2] * p.x + xf[j + 3] * p.y + xf[j + 5]);
	float s = sqrt(abs(xf[j] * xf[j + 3] - xf[j + 1] * xf[j + 2]));
	vec2 v = (q - view.xy) / view.zw - 0.5;
	// how far from the seat, as a part of the seat's distance from the plane
	float zr = pow(max(s, 0.0005), -depth_gain) + age_step * age / seat;
	v_q = q;
	v_v = v;
	v_uv = UV;
	v_fade = smoothstep(float(N - 1), float(N - 10), age) * smoothstep(0.004, 0.02, zr);
	if (v_layer < 0.0) {
		VERTEX = vec3(0.0);
	} else if (dome) {
		// THE DOME'S GRID IS IN THE VIEW (2026-12-17): the slice's canvas grid, bent over the sphere, broke up once a
		// slice was zoomed (a cell several views wide: triangles round the sphere, exploded). Now the grid covers the
		// part of the view the slice reaches (its canvas corners' box, held to the view) and each point works back
		// through the slice's map to its canvas texel - the map is affine, so the texel interpolates exactly.
		mat2 m = mat2(vec2(xf[j], xf[j + 2]), vec2(xf[j + 1], xf[j + 3]));
		vec2 tr = vec2(xf[j + 4], xf[j + 5]);
		vec2 lo = vec2(1e9), hi = vec2(-1e9);
		for (int k = 0; k < 4; k++) {
			vec2 c = vec2(float(k & 1), float(k >> 1)) * canvas - origin;
			vec2 cv = (m * c + tr - view.xy) / view.zw - 0.5;
			lo = min(lo, cv);
			hi = max(hi, cv);
		}
		lo = max(lo, vec2(-0.5));
		hi = min(hi, vec2(0.5));
		float det = m[0][0] * m[1][1] - m[1][0] * m[0][1];
		bool none = any(greaterThanEqual(lo, hi)) || abs(det) < 1e-12;   // (nothing of it in view)
		v = mix(lo, hi, UV);
		q = view.xy + (v + 0.5) * view.zw;
		v_q = q;
		v_v = v;
		v_uv = none ? vec2(-1.0) : (inverse(m) * (q - tr) + origin) / canvas;
		// the picture's middle at the top; the edge of its view (the square's edge: every way out) at the horizon
		float t = clamp((log(max(zr, 1e-4)) - dome_lo) / max(dome_hi - dome_lo, 1e-3), -0.15, 1.15);
		float r = mix(dome_near, dome_far, t);
		vec2 u = v * 2.0;
		float out_ = max(abs(u.x), abs(u.y));
		float theta = out_ * 1.5708;
		float phi = atan(u.y, u.x);
		VERTEX = r * vec3(sin(theta) * cos(phi), cos(theta) * dome_height, sin(theta) * sin(phi));
#ifdef MIRROR
		VERTEX.y = -VERTEX.y;   // (below the floor: the node is at the floor)
#endif
	} else {
		VERTEX = vec3(v.x * size.x * zr, -v.y * size.y * zr, seat * (1.0 - zr));
	}
}

void fragment() {
	if (v_layer < 0.0) discard;
	if (any(lessThan(v_uv, vec2(0.0))) || any(greaterThanEqual(v_uv, vec2(1.0)))) discard;   // (the dome: off its canvas)
	vec4 t = texture(slices, vec3(v_uv, v_layer));
	if (t.a == 0.0) discard;
	if (clip_window && (v_q.x < window.x || v_q.y < window.y || v_q.x >= window.x + window.z || v_q.y >= window.y + window.w)) discard;
	if (view_only && (abs(v_v.x) > 0.5 || abs(v_v.y) > 0.5)) discard;
	float drawn = t.a * 255.0;
	float now = clamp(drawn * v_gain + v_shade, 0.0, 255.0);
	// the Jaguar's colour: the colour at full intensity times the intensity (as numbers on the screen), then to light
	vec3 c = pow(t.rgb * now / 255.0, vec3(2.2));
	float a = drawn < 1.5 ? black_hides : smoothstep(0.0, 20.0, now);
	ALBEDO = c * brightness;
	ALPHA = a * v_fade;
#ifdef MIRROR
	// the floor's polish: weak looking down at one's feet, strong at a low angle (the ray's slope through the floor)
	float slope = abs((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).y);
	ALPHA *= mirror_gain * mix(0.08, 1.0, pow(1.0 - slope, 4.0));
#endif
}
