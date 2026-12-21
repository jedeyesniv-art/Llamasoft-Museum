// cloud_shade.gdshader - the hall's clouds' shadows (main.gd _sky_drift): boxes above the ceiling, seen by the sun
// alone, drifting along x and coming round. Moved here, not by the MultiMesh's transforms: a MultiMesh changed every
// frame made every shadowed lamp near the ceiling redraw its shadow every frame (2026-12-21, --x=hallaudit: 200-340
// draw calls a frame in the hall, on the Steam Deck's slow processor). Each instance's transform is its row at the
// start (its x, its height, its z; its size the scale); the odd instance is its twin, a ceiling's width away.
shader_type spatial;
render_mode unshaded;

uniform float shift = 0.0;     // metres drifted (mod the width)
uniform float x0 = 0.0;        // the ceiling's west edge
uniform float w = 1.0;         // its width
uniform float k = 1.0;         // the clouds' size (0: none - a game on the lawn)

void vertex() {
	float long_ = length(MODEL_MATRIX[0].xyz);
	float start = MODEL_MATRIX[3].x;
	float x = x0 + mod(start + shift - x0, w);
	if (INSTANCE_ID % 2 == 1) x = x > x0 + w * 0.5 ? x - w : x + w;
	VERTEX.x = VERTEX.x * k + (x - start) / max(long_, 0.0001);
	VERTEX.z *= k;
}

void fragment() {
	ALBEDO = vec3(0.0);
}
