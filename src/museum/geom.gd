# Shapes for the rooms (room4.gd, room5.gd): a solid from a 2D outline, so a run of stairs, a wall along a slope or
# a sloped roof is ONE closed piece - no pieces meeting at near-equal faces to flicker through each other (owner
# 2026-12-16: "most places where you've joined geometry there are clipping surfaces").
extends RefCounted


# The outline (x, y; either winding, no crossing edges) made solid from z0 to z1.
static func prism(outline: PackedVector2Array, z0: float, z1: float) -> ArrayMesh:
	var tris := Geometry2D.triangulate_polygon(outline)
	var area := 0.0
	for i in outline.size():
		var p := outline[i]
		var q := outline[(i + 1) % outline.size()]
		area += p.x * q.y - q.x * p.y
	var ccw := area > 0.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# the two flat ends: z1 faces +z, z0 faces -z (Godot: clockwise is the front)
	for k in range(0, tris.size(), 3):
		var a := outline[tris[k]]
		var b := outline[tris[k + 1]]
		var c := outline[tris[k + 2]]
		var tri_ccw := (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x) > 0.0
		var front := [a, c, b] if tri_ccw else [a, b, c]   # (clockwise seen from +z)
		for v in front:
			st.set_normal(Vector3(0, 0, 1))
			st.add_vertex(Vector3(v.x, v.y, z1))
		for v in [front[0], front[2], front[1]]:
			st.set_normal(Vector3(0, 0, -1))
			st.add_vertex(Vector3(v.x, v.y, z0))
	# the sides: each edge of the outline, facing out
	for i in outline.size():
		var p := outline[i]
		var q := outline[(i + 1) % outline.size()]
		var d := q - p
		if d.length() < 0.00001: continue
		var out := Vector2(d.y, -d.x).normalized() if ccw else Vector2(-d.y, d.x).normalized()
		var n := Vector3(out.x, out.y, 0)
		var p0 := Vector3(p.x, p.y, z0)
		var p1 := Vector3(p.x, p.y, z1)
		var q0 := Vector3(q.x, q.y, z0)
		var q1 := Vector3(q.x, q.y, z1)
		var quad := [p0, q0, q1, p0, q1, p1]
		# clockwise seen from outside: test the first triangle against the normal, flip if need be
		if (q0 - p0).cross(q1 - p0).dot(n) > 0.0: quad = [p0, q1, q0, p0, p1, q1]
		for v in quad:
			st.set_normal(n)
			st.add_vertex(v)
	return st.commit()


# A MeshInstance3D of it, on the given layers.
static func solid(parent: Node3D, outline: PackedVector2Array, z0: float, z1: float, mat: Material, layers: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = prism(outline, z0, z1)
	mi.material_override = mat
	mi.layers = layers
	parent.add_child(mi)
	return mi


# A straight flight's outline seen from the side: steps from (x0, y0), each run along and rise up (rise < 0: going
# down), n of them, closed along the ground at y = base.
static func flight(x0: float, y0: float, run: float, rise: float, n: int, base := 0.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	pts.append(Vector2(x0, base))
	for i in n:
		var y := y0 + (i + 1) * rise
		pts.append(Vector2(x0 + i * run, y))
		pts.append(Vector2(x0 + (i + 1) * run, y))
	pts.append(Vector2(x0 + n * run, base))
	# (a last step at the base itself adds no height: drop the points that sit on it)
	var clean := PackedVector2Array()
	for p in pts:
		if clean.size() > 0 and clean[clean.size() - 1].is_equal_approx(p): continue
		clean.append(p)
	if clean.size() > 1 and clean[0].is_equal_approx(clean[clean.size() - 1]): clean.remove_at(clean.size() - 1)
	var k := 0
	var left := clean.size()
	while left > 0 and clean.size() > 3:   # (no three in a row on one line, round the ends too: triangulation wants it clean)
		var m := clean.size()
		var a := clean[(k - 1 + m) % m]
		var b := clean[k % m]
		var c := clean[(k + 1) % m]
		if absf((b - a).cross(c - b)) < 0.000001:
			clean.remove_at(k % m)
			left = clean.size()
		else:
			k = (k + 1) % clean.size()
			left -= 1
	return clean


# Whether any of a visual's box (grown by `margin` metres) is inside the camera's view - a film whose screen is out of
# sight need not be decoded (room4.gd, station.gd: the Tempest Zone's films, 2026-12-21). No camera: true.
static func in_view(cam: Camera3D, vi: VisualInstance3D, margin := 0.5) -> bool:
	if cam == null: return true
	if vi == null or not vi.is_visible_in_tree(): return false
	var box: AABB = (vi.global_transform * vi.get_aabb()).grow(margin)
	for pl: Plane in cam.get_frustum():   # (their normals point out of the view)
		var near := Vector3(box.position.x if pl.normal.x > 0.0 else box.end.x,
			box.position.y if pl.normal.y > 0.0 else box.end.y,
			box.position.z if pl.normal.z > 0.0 else box.end.z)   # (the box's corner deepest into the view)
		if pl.distance_to(near) > 0.0: return false
	return true
