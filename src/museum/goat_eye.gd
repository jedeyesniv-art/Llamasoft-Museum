# WHERE GOAT UP'S PLAYER IS, from the game's own pictures (room7.gd _follow: the head follows it). The game tells us
# nothing of it. 2026-12-22, owner: "when we move too far to the right or left ingame, we lose the camera tracking, it
# appears to only work in a sweetspot in the middle. Can we widen it?" - it was looked for in a strip 0.8 m wide.
# Now: ten times a second the whole front of the tower is looked over (a thread's work: spy), at PPM dots a metre.
# A GOAT is a patch of white with yellow (its horns) in it, of a goat's size - the white wedges have no yellow. THE
# PLAYER'S is long and low with small horns, a PICKUP goat round with great curled ones: each patch gets a mark for that
# (like, -1 .. 1). One reading may be wrong (seen end on, a wedge before it), so every goat is followed from reading to
# reading and its marks averaged; the one that looks the player's best is it. On 340 recorded pictures with the goat
# run left and right: 44 of 46 looked over by hand right. The recording: --x=warp18,goatbay,goat,goatpics,goatsave,
# goatstart,goatside,goatdense.
extends RefCounted

const FACE := 2.65                    # how far out from the tower's axis the goats run (m)
const HALF := 2.6                     # looked over: this far either side of its middle
const PPM := 26.0
const NEAR := 0.9                     # the same goat as in the last reading: within this (m) ...
const NEARER := 0.35                  # ... and this much more for each reading it was missed in
const EDGE := 2.3                     # past this it is seen end on: no telling which kind
const BETTER := 0.35                  # another goat is taken for the player's when it looks this much more like it

var at := Vector3.ZERO                # the player's goat, in the museum's space
var seen := false                     # ... in the last reading
var fresh := false                    # a reading has come since the last look (take)
var tracks: Array = []                # every goat: {p, like, lost, n}
var cur = null
var _task := -1
var _found: Array = []
var _job := {}
var spy_ms := 0.0                      # (the last reading's work, on its thread)


func forget() -> void:
	tracks.clear()
	cur = null
	seen = false
	fresh = false


# Once a frame: a finished reading taken in. True when there is a new one.
func take() -> bool:
	if _task < 0 or not WorkerThreadPool.is_task_completed(_task): return false
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	_join(_found)
	return true


func busy() -> bool:
	return _task >= 0


# The thread's task ended (the room going).
func stop() -> void:
	if _task >= 0: WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1


# A picture handed over: drawn = the room -> the head it was drawn for, tans = its half width and height at 1 m,
# axis = the tower's foot, out = the side of it the goats are seen on.
func look(img: Image, w: int, h: int, drawn: Transform3D, tans: Vector2, axis: Vector3, out: Vector3) -> void:
	if _task >= 0 or img == null or w < 64 or h < 64 or img.get_width() != w or img.get_format() != Image.FORMAT_RGBA8: return
	var head := drawn.affine_inverse()
	var mid := axis + out * FACE
	var v := drawn * Vector3(mid.x, head.origin.y + 0.5, mid.z)
	if v.z > -0.5: return
	var scale := 0.5 * w / tans.x / -v.z   # (dots a metre there)
	var x := (0.5 + 0.5 * v.x / (-v.z * tans.x)) * w
	var x0 := maxi(0, int(x - HALF * scale))
	var x1 := mini(w, int(x + HALF * scale))
	if x1 - x0 < 32: return
	_job = {"img": img.get_region(Rect2i(x0, 0, x1 - x0, h)), "x0": x0, "w": w, "h": h, "k": scale / PPM, "head": head, "tans": tans,
			"axis": axis, "side": Vector3(out.z, 0, -out.x)}
	_task = WorkerThreadPool.add_task(_spy)


# (the thread's) Every goat in the picture: [place, like].
func _spy() -> void:
	var from := Time.get_ticks_usec()
	var img: Image = _job.img
	var k: float = _job.k
	var w := int(img.get_width() / k)
	var h := int(img.get_height() / k)
	img.resize(w, h, Image.INTERPOLATE_NEAREST)
	var data := img.get_data()
	var kind := PackedByteArray()   # (1 white, 2 yellow)
	kind.resize(w * h)
	var spots := PackedInt32Array()
	for i in w * h:
		var j := i * 4
		var g := data[j + 1]
		if g <= 150: continue
		var r := data[j]
		if r <= 165: continue
		var b := data[j + 2]
		if b > 165:
			if g <= 165: continue
			kind[i] = 1
		elif b < 120 and r > 170 and r - g < 70: kind[i] = 2
		else: continue
		spots.append(i)
	var found: Array = []
	var patch := PackedInt32Array()
	for s in spots:
		if kind[s] == 0: continue
		patch.clear()
		patch.append(s)
		var yellow := 1 if kind[s] == 2 else 0
		kind[s] = 0
		var n := 0
		var sx := 0.0
		var sy := 0.0
		var sxx := 0.0
		var syy := 0.0
		var sxy := 0.0
		var lo := Vector2i(w, h)
		var hi := Vector2i.ZERO
		while n < patch.size():
			var c := patch[n]
			n += 1
			var cx := c % w
			var cy := c / w
			sx += cx
			sy += cy
			sxx += cx * cx
			syy += cy * cy
			sxy += cx * cy
			lo = Vector2i(mini(lo.x, cx), mini(lo.y, cy))
			hi = Vector2i(maxi(hi.x, cx), maxi(hi.y, cy))
			for yy in range(maxi(0, cy - 1), mini(h, cy + 2)):
				for xx in range(maxi(0, cx - 1), mini(w, cx + 2)):
					var q := yy * w + xx
					if kind[q] == 0: continue
					if kind[q] == 2: yellow += 1
					kind[q] = 0
					patch.append(q)
		var wide := hi.x - lo.x + 1
		var tall := hi.y - lo.y + 1
		var white := n - yellow
		if n < 16 or n > 130 or yellow < 3 or white < 12 or tall > 22 or wide > 24: continue
		# how long it is for its thickness, however it is turned
		var mx := sx / n
		var my := sy / n
		var a := sxx / n - mx * mx
		var b2 := syy / n - my * my
		var c2 := sxy / n - mx * my
		var root := sqrt((a - b2) * (a - b2) / 4.0 + c2 * c2)
		var long := sqrt(((a + b2) / 2.0 + root) / maxf((a + b2) / 2.0 - root, 0.2))
		var like := (clampf((long - 1.5) / 0.3, -1.0, 1.0) + clampf((0.225 - float(yellow) / white) / 0.06, -1.0, 1.0)) / 2.0
		# where its line of sight meets the drum the goats run round
		var head: Transform3D = _job.head
		var tans: Vector2 = _job.tans
		var axis: Vector3 = _job.axis
		var px: float = _job.x0 + (mx + 0.5) * k
		var dir := head.basis * Vector3((px / _job.w * 2.0 - 1.0) * tans.x, (1.0 - (my + 0.5) * k / _job.h * 2.0) * tans.y, -1.0)
		var ox := head.origin.x - axis.x
		var oz := head.origin.z - axis.z
		var qa := dir.x * dir.x + dir.z * dir.z
		if qa < 0.0025: continue
		var qb := ox * dir.x + oz * dir.z
		var qd := qb * qb - qa * (ox * ox + oz * oz - FACE * FACE)
		var p := head.origin + dir * ((-qb - sqrt(maxf(0.0, qd))) / qa)
		if wide * 1.6 < tall or qd <= 0.0 or absf((p - axis).dot(_job.side)) > EDGE: like = minf(like, 0.0)
		found.append([p, like])
	_found = found
	spy_ms = (Time.get_ticks_usec() - from) / 1000.0


# A reading joined to the goats followed so far.
func _join(found: Array) -> void:
	var side: Vector3 = _job.side
	var pairs: Array = []
	for i in tracks.size():
		for j in found.size():
			var d: Vector3 = found[j][0] - tracks[i].p
			var far := Vector2(d.dot(side), d.y).length()
			if far <= NEAR + NEARER * mini(tracks[i].lost, 5): pairs.append([far, i, j])
	pairs.sort_custom(func(a, b): return a[0] < b[0])
	var had := {}
	var used := {}
	for e in pairs:
		if had.has(e[1]) or used.has(e[2]): continue
		had[e[1]] = true
		used[e[2]] = true
		var t: Dictionary = tracks[e[1]]
		t.p = found[e[2]][0]
		t.like += (found[e[2]][1] - t.like) * 0.25
		t.lost = 0
		t.n += 1
	for i in tracks.size():
		if not had.has(i): tracks[i].lost += 1
	for j in found.size():
		if not used.has(j): tracks.append({"p": found[j][0], "like": found[j][1] * 0.7, "lost": 0, "n": 1})
	var kept: Array = []
	var still := false
	for t in tracks:
		var mine: bool = cur != null and is_same(t, cur)
		if t.lost > (10 if mine else 5): continue
		kept.append(t)
		if mine: still = true
	tracks = kept
	if not still or cur.like < -0.3: cur = null
	var best = null
	for t in tracks:
		if t.n >= 2 and t.like > 0.1 and t.lost == 0 and (best == null or t.like > best.like): best = t
	if best != null and (cur == null or best.like > cur.like + BETTER or (cur.lost >= 2 and not is_same(best, cur))): cur = best
	seen = cur != null and cur.lost == 0
	if seen: at = cur.p
