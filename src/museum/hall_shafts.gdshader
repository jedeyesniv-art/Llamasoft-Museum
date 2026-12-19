// THE SUN'S SHAFTS over the lawn (main.gd _build_shafts; owner 2026-12-19: "a sense of the space as being filled
// with air and light"): the light the sun sends down through the sky, seen in the hall's air. Drawn on sheets that
// stand through the crossing, a set across it and a set along it; at each point of a sheet the light is what the
// sun sends THERE - followed back up the sun's ray to the sky it came through: none under a cloud (the sky's own
// picture, drifting), less under a glazing bar, none outside the sun's cone. So the shafts are the same shafts from
// wherever they are seen, they lean as the sun does, and the clouds' gaps move through them with the shadows on the
// lawn. Added light, no depth written; faded close to the eye (walking through a sheet shows no edge).
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_enable;   // the ceiling's sky
uniform vec3 sun = vec3(0.0, 46.0, 0.0);
uniform vec3 axis = vec3(0.0, -1.0, 0.0);      // the way the sun shines
uniform float cone_cos = 0.95;                 // its cone's edge
uniform float roof_y = 16.0;
uniform vec4 sky_rect = vec4(-22.0, 1.0, 38.5, 22.0);   // the sky's west and north edges, its size (x, z)
uniform float shift = 0.0;
uniform vec3 colour : source_color = vec3(1.0, 0.95, 0.82);
uniform float power = 0.03;
uniform float bay = 4.0;                       // the glazing bars' spacing
uniform vec2 bay_at = vec2(-20.0, 4.0);        // a purlin's x, a bar's z

varying vec3 world;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 ray = world - sun;
	vec3 dir = normalize(ray);
	// the sun's cone, soft at its edge
	float c = dot(dir, axis);
	float cone = smoothstep(cone_cos, mix(cone_cos, 1.0, 0.75), c);
	// where this light came through the sky
	vec3 at = sun + ray * ((roof_y - sun.y) / ray.y);
	vec2 uv = (at.xz - sky_rect.xy) / sky_rect.zw;
	vec2 inside = smoothstep(vec2(0.0), vec2(0.6) / sky_rect.zw, uv) * smoothstep(vec2(0.0), vec2(0.6) / sky_rect.zw, 1.0 - uv);
	float open = inside.x * inside.y;
	float cloud = smoothstep(0.42, 0.8, textureLod(picture, uv + vec2(shift, 0.0), 1.0).r);
	// the glazing bars and the purlins: a thin shade each; the glass's own unevenness: the rays
	vec2 g = abs(fract((at.xz - bay_at) / bay + 0.5) - 0.5) * bay;
	float bars = smoothstep(0.05, 0.45, min(g.x, g.y));
	float rays = 0.25 + 1.3 * smoothstep(0.2, 0.9, noise(at.xz * 0.8)) * (0.55 + 0.45 * noise(at.xz * 2.9 + 7.0));
	float light = cone * open * (1.0 - cloud) * mix(0.55, 1.0, bars) * rays;
	// seen: each sheet by how squarely it is looked through; more towards the sun than away from it; none close up
	float square = abs(dot(normalize(NORMAL), normalize(VIEW)));
	vec3 look = normalize(world - CAMERA_POSITION_WORLD);
	float forward = mix(0.75, 1.7, pow(max(0.0, dot(look, -dir)) , 3.0));
	float close = smoothstep(0.5, 3.5, length(world - CAMERA_POSITION_WORLD));
	float low = smoothstep(0.0, 1.2, world.y);   // (no line where a sheet meets the floor)
	ALBEDO = colour * power * light * square * forward * close * mix(0.6, 1.0, low);
}
