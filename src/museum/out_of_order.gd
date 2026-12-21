# OUT OF ORDER (owner 2026-12-20: "a stock replacement asset - like in a museum a red rope attached to small decorative
# pillars and a sign in front saying Out of Order. The sign should say to either add a copy of their game to the
# Games folder if it's category two, or link to the Steam page to buy a copy ... formatted in our museum art style"):
# where a game the visitor hasn't got would be (have.gd), brass posts with a red velvet rope slung between them and,
# before them, the sign on its stand (tools/museum/plaques.py SIGNS: Museum\art\plaques\ooo_<name>.png). Looked at
# from near: the prompt says what A does - the game's Steam page, or the Game Files folder (main.gd _closed_step).
#
#   var o := OutOfOrder.make(parent, posts, sign_at, sign_yaw, "t4k", ["t4k"], "Tempest 4000", layers)
#     posts      the posts' feet in the parent's space (none: the sign alone - on a table, say)
#     sign_at    the sign stand's foot; sign_yaw its face's way (0: towards +z)
#     tiles      what it stands for (have.gd tiles): A the first's page, X the second's (the TV's two)
# main.closed lists them (main.gd: the nearest, looked at, says its prompt).
extends Node3D

const Look := preload("res://look.gd")
const POST_H := 0.95
const ROPE_AT := 0.86         # the rope's ends, up the posts
const SAG := 0.14

var sign_name := ""
var tiles: Array = []
var title := ""
var byo := false              # brought, not bought: A opens the Game Files folder
var face := Vector3.ZERO      # the sign's middle (world), and its front's way
var face_dir := Vector3.FORWARD


static func make(parent: Node3D, posts: Array, sign_at: Vector3, sign_yaw: float, name_: String, tiles_: Array, title_: String, byo_: bool, layers := 1, sign_w := 0.6, stand := 1.0) -> Node3D:
	var o: Node3D = load("res://out_of_order.gd").new()
	o.sign_name = name_
	o.tiles = tiles_
	o.title = title_
	o.byo = byo_
	parent.add_child(o)
	o._build(posts, sign_at, sign_yaw, layers, sign_w, stand)
	return o


func _build(posts: Array, sign_at: Vector3, sign_yaw: float, layers: int, sign_w: float, stand: float) -> void:
	var brass := Look.paint(Color(0.78, 0.58, 0.3), 0.35, 0.55)
	brass.emission_enabled = true   # (a little of its own: a dim room's posts still read as brass)
	brass.emission = Color(0.78, 0.58, 0.3)
	brass.emission_energy_multiplier = 0.08
	var velvet := Look.paint(Color(0.4, 0.02, 0.035), 0.85)
	velvet.emission_enabled = true
	velvet.emission = Color(0.4, 0.02, 0.035)
	velvet.emission_energy_multiplier = 0.1
	for p in posts: _post(p, brass)
	for i in range(posts.size() - 1):   # the rope, slung between each two
		var a: Vector3 = posts[i] + Vector3(0, ROPE_AT, 0)
		var b: Vector3 = posts[i + 1] + Vector3(0, ROPE_AT, 0)
		var pts := PackedVector3Array()
		for k in 17:
			var t := k / 16.0
			pts.append(a.lerp(b, t) - Vector3(0, SAG * 4.0 * t * (1.0 - t), 0))
		Look.tube(self, pts, 0.02, velvet, 1, 8)
	# the sign: a slim stand, the board leaning back a little at its top
	var stand_node := Node3D.new()
	stand_node.position = sign_at
	stand_node.rotation.y = sign_yaw
	add_child(stand_node)
	if stand > 0.05:
		_cyl(stand_node, Vector3(0, 0.012, -0.02), 0.13, 0.024, brass)
		_cyl(stand_node, Vector3(0, stand / 2.0, -0.02), 0.014, stand, brass)
	var on_deck: bool = not byo and load("res://have.gd").deck_closed(tiles)   # (Steam games on the Deck: not there yet - have.gd)
	var pl := Look.placard(stand_node, "ooo_" + sign_name + ("_deck" if on_deck else ""), Vector3(0, stand + 0.1, 0), sign_w)
	if not pl.is_empty():
		var board: Node3D = pl[0]
		var size: Vector2 = pl[1]
		board.position.y = stand + size.y / 2.0 - 0.06
		board.rotation.x = -0.2
		for m in pl[2]: (m as StandardMaterial3D).emission_energy_multiplier = 0.55
	for n in Look.meshes(self): n.layers = layers
	await get_tree().process_frame   # (placed: where its face is, in the world)
	face = stand_node.global_transform * Vector3(0, stand + 0.2, 0)
	face_dir = stand_node.global_transform.basis.z.normalized()


func _post(at: Vector3, brass: Material) -> void:
	_cyl(self, at + Vector3(0, 0.018, 0), 0.16, 0.036, brass)
	_cyl(self, at + Vector3(0, 0.05, 0), 0.07, 0.03, brass)
	_cyl(self, at + Vector3(0, POST_H / 2.0, 0), 0.026, POST_H, brass)
	_cyl(self, at + Vector3(0, ROPE_AT, 0), 0.036, 0.03, brass)   # (the ring the rope's hook goes on)
	var top := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.048
	s.height = 0.096
	top.mesh = s
	top.material_override = brass
	top.position = at + Vector3(0, POST_H + 0.035, 0)
	add_child(top)


func _cyl(parent: Node3D, at: Vector3, r: float, h: float, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 20
	m.mesh = c
	m.material_override = mat
	m.position = at
	parent.add_child(m)


# Seen from the eye at p looking along `look`: near enough, in front of it, looked at?
func seen(p: Vector3, look: Vector3) -> bool:
	if not is_inside_tree() or not visible: return false
	var to := face - p
	if to.length() > 3.2: return false
	if face_dir.dot(Vector3(-to.x, 0, -to.z).normalized()) < 0.2: return false   # (behind it)
	return look.normalized().dot(to.normalized()) > 0.8


# Its prompt (prompt_stack.gd's lines).
func prompt_text() -> String:
	if byo: return title + ": out of order\n{A} Open the Game Files folder\nAdd your copy there"
	if load("res://have.gd").deck_closed(tiles): return title + ": not on the Steam Deck yet"
	if tiles.size() > 1:
		return "Out of order\n{A} %s on Steam\n{X} %s on Steam" % [NAMES.get(tiles[0], tiles[0]), NAMES.get(tiles[1], tiles[1])]
	return title + ": out of order\n{A} Buy it on Steam"


const NAMES := {"sg": "Space Giraffe", "grrev": "Gridrunner Revolution"}


# A pressed (X: second = true) - its page, or the folder.
func act(have: RefCounted, second := false) -> void:
	if byo:
		have.open_files()
		return
	if have.deck_closed(tiles): return   # (nothing to buy: the Deck can't start it from here yet)
	var i := 1 if second and tiles.size() > 1 else 0
	if i < tiles.size(): have.open_steam(str(tiles[i]))
