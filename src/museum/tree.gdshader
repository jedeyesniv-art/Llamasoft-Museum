// The lawn's trees (main.gd _tree): voxels in their own colours; the LEAVES GLOW (the vertex colour's alpha marks
// them) - they are the green light round Hover Bovver (owner 2026-12-15).
shader_type spatial;
render_mode cull_disabled;
uniform float glow = 0.0;
void fragment() {
	// (the vertex colours are sRGB: as light. Read as they are, the whole tree went pale and minty)
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = c * (COLOR.a > 0.5 ? 0.6 : 0.85);   // (owner 2026-12-15: darker trees - the green is in their light)
	ROUGHNESS = 0.95;
	EMISSION = c * COLOR.a * glow;
}
