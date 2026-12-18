# THE VOID (owner 2026-12-18, the back half rebuilt: "condense into two stronger sections"; it was a 30 m catwalk
# from the Gridrunner++ room to Space Giraffe's room, owner 2026-12-16): the VLM2 tunnel (room5.gd) opens onto a
# black void where Neon throbs all round, and the games of 2002 - 2014 stand in it on islands joined by railed
# catwalks (no falling):
#   THE LANDING        the handhelds' table - the Pocket PC (Deflex, Hover Bovver 2, Gridrunner++: pocketpc.gd), the
#                      iPad (the Minotaur Project's nine: ipad_carry.gd), the Vita (TxK: vita.gd) - each picked up
#                      there and carried from then on; "Between the consoles" boards and the NUON player beside it.
#   THE LIVING ROOM    south down a catwalk: Space Giraffe's room without its walls - the Xbox 360 under a 16:9 TV, the
#                      armchair, a cushion nearer the screen - Neon its wallpaper, as it was the 360's.
#   THE FAR SHORE      east from the living room down a second catwalk: Gridrunner Revolution before its curved video
#                      wall (room7.gd), and through it the Tower.
# Space Giraffe is the Steam game (app 27800) and our helper's museum mode (src/tempest/sg/d3d9_proxy.cpp, SG_MUSEUM).
# IT STARTS ONLY WHEN PLAYED (as the Tempest Zone's games): till then the TV plays its film (Museum\loops\
# space_giraffe.ogv); A starts it (Steam: a few seconds), and it is played once its pictures come; it stops when the
# living room is left. A scripted run (--quit-after) starts it only with --x=sg (a Steam game on the owner's screen:
# ask first). Played, Neon spills out of the screen all round - Space Giraffe's colours of the moment; L3 and it's
# sucked back into the TV (GROW seconds).
#
# One Neon (neon.exe --neon_cloud, neon_cloud.gd): the void's (dark, tinted, throbbing) and the played one (round the
# visitor's eye) are the same program, moved. Neon listens to the PC: played, it hears Space Giraffe.
# WHAT IS DRAWN: east of the tunnel's door the visitor's camera draws render layer 11 alone (CAT_LAYER: the void, the
# far shore, the Tower - everything out here is on it), so nothing else of the museum shows in the dark; the way back
# into the tunnel is a portal in its door (a second camera, room5.gd's layer), drawn only from near it.
# A HANDHELD IN THE HANDS OUT HERE (owner 2026-12-17: "TouchHLE, Neon and SG in the same space is too heavy";
# 2026-12-18: "we need to ensure we can run our handhelds in this environment"): THE CHEAP VOID - Neon ticked one
# frame in four and only its newest HAND_SHOWN frames drawn, none behind; Space Giraffe held (its film on the TV
# stops too); room7.gd's wall film paused. All back at once when the handheld goes away.
# THE VOID'S MUSIC (owner 2026-12-17): TxK's menu theme (the TxK PC beta's TAM.ogg), a little reverb; Neon hears the
# PC, so it moves to it. Quiet while anything is played here (its own sound).
# Tests: --x=warp15 (the landing), warp16 (the living room), warp20 (its armchair), voidwalk, neonpad, neonfront,
# nomusic, noneon, sofa, sg, sgplay, neonplay, allard.
extends Node3D

const Exhibit := preload("res://exhibit.gd")
const NeonCloud := preload("res://neon_cloud.gd")
const Look := preload("res://look.gd")

const LAYER := 16                     # render layer 5, as a mask (room5.gd's)
const ROOM_LAYER := 512               # render layer 10: the back half's own (the lamps' reach)
const CAT_LAYER := 1024               # render layer 11: all that is drawn out here (WHAT IS DRAWN)
const CLOUD_LAYER := 2048             # Neon (render layer 12)
const VIS := ROOM_LAYER | CAT_LAYER   # what everything here is drawn on
# ALL ROUND (owner 2026-12-17: "can this be 360?"): the void's Neon drawn again turned about its eye (neon_cloud.gd
# turns) - behind only (owner, later that day: four was overkill - "just have front and back")
const VOID_TURNS: Array[float] = [PI]
const NEON := 7                       # main.gd's Zone value: the void
const TUBE := 4                       # (room5.gd's tunnel: its door looks out over the void)
const REV := 8                        # (room7.gd's part: the far shore, the Tower)
const WALL := 0.2
const DOOR := Vector2(1.4, 2.2)
const SIDE_DOOR := 3.0                # the catwalk east to the far shore: this far in from the living room's north edge
const SHORE_GAP := 7.0                # ... and this long
const CAT_L := 14.0                   # the catwalk from the landing to the living room: long, wide, its rails' height
const CAT_W := 1.6
const RAIL_H := 1.05
const ROOM := Vector3(5.0, 3.0, 9.0)  # the living room's island: across (x), (its Neon-free height), along (z)
const TV := Vector2(1.5625, 0.87890625)   # 16:9 (~71"; owner 2026-12-16: 25% bigger, and 2026-12-17 25% again)
const TV_Y := 1.05                    # the glass's middle
# where one plays from: [its name, metres back from the glass, the eye's height] (owner 2026-12-16: the sofa 30%
# closer - 3.6 m to 2.5 - and between it and the screen, where the cushion is). The sofa's is where one sits.
const SPOTS := [["the back of the room", 7.2, 1.7], ["the sofa", 2.52, 1.15], ["the cushion", 1.3, 0.9]]
# While played, R3 (Tab) goes round the views (owner 2026-12-16): the spots, then up close - the screen with a rim of
# Neon (10% of the view's width each side), then the screen alone (Neon off: its program asleep, to save power).
const CLOSE_RIM := 0.1
const VIEWS := 5                      # SPOTS' 3, the rim, the screen alone
const GROW := 2.5                     # seconds: Neon out of the screen, and back into it
const VOID_SEAT := 22.0               # metres: the void's Neon from its eye (the catwalk's middle)
const PLAY_SEAT := 14.0               # ... the played one's, from the visitor's eye
const VOID_BRIGHT := 0.55
const NEON_PLAY_SHOWN := 4            # the cloud's frames drawn while Space Giraffe is played (else 8)
const HAND_SHOWN := 3                 # ... and with a handheld in the hands (THE CHEAP VOID)
const HAND_EVERY := 4                 # ... Neon ticked one frame in this many
const PLAY_BRIGHT := 0.3              # (over the walls every layer adds: 1.0 blew out to magenta and white)
const SG_APP := "27800"
# The armchair (round SPOTS[1]: the eye over its seat) and the side table at its right arm (-x: the right, facing
# the TV). (owner 2026-12-17: "the new sofa model is to replace the current sofa ... I like the single seater in the
# room. Make it 30% bigger": these its size; the block-out sofa only if it is missing)
const SOFA_HALF := 0.6                # the armchair's half width (CHAIR_W / 2)
const SOFA_BACK := 0.55               # its back's back: this far behind the eye (z)
const SOFA_FRONT := 0.72              # its seat's front: this far before the eye
const TABLE_X := 0.95                 # the side table's middle: this far right of the room's middle (by the chair's arm)
const TABLE_R := 0.25
const TABLE_TOP := 0.565
# THE HANDHELDS' TABLE on the landing: straight ahead out of the tunnel, along z; the three lie on it left to right
# as they came - the Pocket PC (2002), the iPad (2011), the Vita (2014).
const HAND_TABLE := Vector3(0.7, 0.92, 2.8)   # across (x), its top's height, along (z)
const HAND_AHEAD := 1.9               # its middle: this far east of the landing's
const HAND_PLACES := [-0.9, 0.0, 0.9] # each one's place along it (z from its middle)
const HAND_NAMES := ["POCKET PC  2002\nDeflex, Hover Bovver 2,\nGridrunner++", "iPAD  2011\nThe Minotaur Project", "PLAYSTATION VITA  2014\nTxK"]
const TABLE_GLOW := 0.35              # the iPad's screen's light on its table
const HOME_COLOUR := Color(0.55, 0.7, 1.0)   # (iOS's blue: the home screen's light)
const BACK_NEAR := 14.0               # the way back's portal is drawn only within this of the tunnel's door (else its glow)
const SG_FILM := "Museum/loops/space_giraffe.ogv"
const SG_FILM_FRAMES := 900           # (--x=sgfilm: this many of Space Giraffe's pictures, every 2nd: 30 s at 30 a second)
const MUSIC := "Tempest/TxK VR Demo/Assets/sounds/tracks/cleaned/TAM.ogg"   # TxK's menu theme
const MUSIC_DB := -10.0
const MUSIC_REVERB := 0.12            # (the reverb's wet level: a tiny bit)
# THE FLASH (owner 2026-12-16): Space Giraffe flashes a picture of J Allard (Xbox) in its first level; walking into
# its room does too. Read from the player's own game (chunk.chunk: a count, then name / data offsets, packed / plain
# sizes, zlib) when the museum starts - never saved anywhere.
const FLASH_PICTURE := "Media/literals/default/lit_13.jpg"
const FLASH_SECONDS := 0.07
const FLASH_AGAIN := 30.0             # (not again for this long)
# The landing's boards (owner 2026-12-16: "a section about the Pocket PC and Llamasoft's struggles in this period";
# they were in the Gridrunner++ room). The words: from the collection's own notes (catalogue.cpp, NOTES.md) - to be
# the owner's.
const BETWEEN_TITLE := "BETWEEN THE CONSOLES   2000 - 2014"
const BETWEEN := [
	["NUON, 2000", "VM Labs' NUON chip went inside DVD players. Llamasoft made two things for it: VLM-2, the light synth that played along with your CDs - the tunnel you came through - and Tempest 3000. Few games were ever made for it."],
	["THE POCKET PC, 2002", "Then a handheld: a 240 x 320 colour screen in your pocket. Jeff wrote a thin layer for it, the Llamasoft Virtual Machine, and Deflex and Hover Bovver 2: Grand Theft Flymo on top of it. Gridrunner++, on the same framework, was too slow for it and was finished for the PC alone - here it runs on one anyway, and opens out to Frogacuda's widescreen when played."],
	["IN YOUR HANDS", "Llamasoft kept coming back to the machine you hold: the iPad's Minotaur Project (2011, nine games) and TxK on the PlayStation Vita (2014). All three are on the table. Pick them up - they are yours to carry for the rest of the museum."],
]

var main: Node
var room5: Node
var root := ""
var ez := 0.0                         # the landing's middle (z; room5.gd's line)
var cx := 0.0                         # the landing's middle (x) - the catwalk's and the living room's too
var c0 := 0.0                         # the catwalk's start (z: the landing's south edge)
var c1 := 0.0                         # its end: the living room's north edge
var s1 := 0.0                         # the living room's south edge (the TV's)
var side_z := 0.0                     # the catwalk east: its middle (z)
var east_x := 0.0                     # ... its start (the living room's east edge),
var shore_x := 0.0                    # ... its end: the far shore (room7.gd's hall starts here)
var door_x := 0.0                     # the tunnel's door's outside (x): east of it is out here
var tv_at := Vector3.ZERO
var tv_mat: StandardMaterial3D
var sg: Exhibit
var sg_ok := false
var sg_missing := ""
var sg_allowed := true
var sg_want := false                  # asked for (A): started, on while the visitor stays in the living room
var play_wait := false                # ... and played once its pictures come
var neon: Exhibit
var neon_ok := false
var cloud: NeonCloud
var pivot: Node3D                     # the cloud's: at the TV when played (it grows out of it, and back)
var placed_play := false
var played := false
var spot := 0
var neon_n := 0
var stand_at := Vector3.ZERO
var stand_yaw := 0.0
var grow := 0.0                       # 0: Neon in the screen; 1: all round
var void_k := 0.0                     # the void's dark Neon shown, 0..1
var t := 0.0
var tint_target := Color(1, 1, 1)
var tint_next := 0.0
var prompt := ""
var frames := 0
var fade := 0.0
var sg_tried := false
var flash: TextureRect = null
var flash_until := -1.0
var flash_next := 0.0
var was_in_room := false
var last_p := Vector3.ZERO
var back_vp: SubViewport              # the way back: the tunnel through its door, from out here
var back_cam: Camera3D
var back_quad: MeshInstance3D
var back_mat: ShaderMaterial
var back_k := 0.0                     # the portal's picture, 0 (its glow alone) .. 1
var cam_mode := -1                    # the visitor's camera: 0 as main made it, 2 out here (CAT_LAYER alone)
var full_mask := -1                   # its layers as main made them
# NEON'S OWN CONTROLS (owner 2026-12-17: "on the catwalk ... with X the ability to use Neon's own controls, returning
# to our pad with L3"): the whole pad Neon's but L3; the view held where it was; Neon in its own colours.
var neon_pad := false
var neon_eye: Array = []
var own_k := 0.0                      # Neon's own colours, 0..1
var sitting := false                  # on the sofa
var sat_from := Vector3.ZERO          # (where one stood: back there when up)
var hand := false                     # a handheld (the Pocket PC, the iPad, the Vita) in the hands out here: THE CHEAP VOID
var hand_was := false
var sg_film: VideoStreamPlayer
var film_saved := 0                   # (--x=sgfilm: frames saved)
var film_last := -1
var music: AudioStreamPlayer
var music_k := 0.0
var table_glow: OmniLight3D
var solid: Array[Rect2] = []          # the landing's things (x, z): not walked through


func setup(main_: Node, room5_: Node, ud: String, port: int) -> void:
	main = main_
	room5 = room5_
	root = ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
	ez = room5.ez
	cx = room5.void_x
	door_x = room5.tx1 + WALL
	c0 = ez + room5.ISLAND / 2.0
	c1 = c0 + CAT_L
	s1 = c1 + WALL + ROOM.z
	side_z = c1 + WALL + SIDE_DOOR
	east_x = cx + ROOM.x / 2.0 + WALL
	shore_x = east_x + SHORE_GAP
	tv_at = Vector3(cx, TV_Y, s1 - 0.36)
	neon = Exhibit.new("neon", port, ud.path_join("room6_neon"))
	neon.program = "lightsynth/neon/neon.exe"
	neon.program_args = PackedStringArray(["--neon_cloud=true", "--fullscreen=false", "--window_width=640",
			"--window_height=360", "--resolution_scale=1"])
	neon.keep_states = true
	neon.asleep = true
	neon_ok = FileAccess.file_exists(root.path_join("build/lightsynth/neon/neon.exe"))
	sg = Exhibit.new("space_giraffe", port + 1, ud.path_join("room6_sg"))
	sg.asleep = true
	sg_allowed = main.quit_after < 0 or main.tries.has("sg")
	var dir := _sg_dir()
	var helper := root.path_join("build/tempest/sg/d3d9.dll")
	if dir == "": sg_missing = "Space Giraffe isn't installed (Steam)"
	elif not FileAccess.file_exists(helper): sg_missing = "build its helper (tools\\tempest\\build_sg_helper.bat)"
	else:
		sg_ok = true
		sg.steam_app = SG_APP
		sg.port_file = dir.path_join("sg_museum.txt")
		# (our newest helper beside the game - as the launcher puts it there; not while the game runs: it's in use)
		if sg_allowed and FileAccess.get_md5(helper) != FileAccess.get_md5(dir.path_join("d3d9.dll")):
			if DirAccess.copy_absolute(helper, dir.path_join("d3d9.dll")) != OK: push_warning("couldn't put the Space Giraffe helper in " + dir)
	pivot = Node3D.new()
	add_child(pivot)
	cloud = NeonCloud.new()
	pivot.add_child(cloud)
	cloud.picture = neon.picture
	cloud.shown = 8
	cloud.set_layers(CLOUD_LAYER | CAT_LAYER)
	_place_void()
	if dir != "": _make_flash(dir.path_join("chunk.chunk"))
	if FileAccess.file_exists(root.path_join(SG_FILM)):
		sg_film = VideoStreamPlayer.new()
		var vs := VideoStreamTheora.new()
		vs.file = root.path_join(SG_FILM)
		sg_film.stream = vs
		sg_film.loop = true
		sg_film.volume_db = -80.0
		sg_film.visible = false
		add_child(sg_film)
	_make_music()
	visible = false
	_build()


# The void's music: TxK's menu theme on a bus of its own with a little reverb (Neon hears it through the PC).
func _make_music() -> void:
	var file := root.path_join(MUSIC)
	if not FileAccess.file_exists(file): return
	var st := AudioStreamOggVorbis.load_from_file(file)
	if st == null: return
	st.loop = true
	AudioServer.add_bus()
	var bus := AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, "Void")
	AudioServer.set_bus_send(bus, "Master")
	var rv := AudioEffectReverb.new()
	rv.room_size = 0.6
	rv.damping = 0.5
	rv.spread = 0.8
	rv.dry = 1.0
	rv.wet = MUSIC_REVERB
	AudioServer.add_bus_effect(bus, rv)
	music = AudioStreamPlayer.new()
	music.stream = st
	music.bus = "Void"
	music.volume_db = -80.0
	add_child(music)


# The flash's picture out of the game's chunk, on a layer over the view (hidden till it flashes).
func _make_flash(chunk: String) -> void:
	var f := FileAccess.open(chunk, FileAccess.READ)
	if f == null: return
	var n := f.get_32()
	for i in n:
		f.seek(4 + i * 16)
		var name_at := f.get_32()
		var at := f.get_32()
		var packed := f.get_32()
		var size := f.get_32()
		f.seek(name_at)
		var name := ""
		while true:
			var c := f.get_8()
			if c == 0 or f.eof_reached(): break
			name += char(c)
		if name != FLASH_PICTURE: continue
		f.seek(at)
		var jpg := f.get_buffer(packed).decompress(size, FileAccess.COMPRESSION_DEFLATE)
		var img := Image.new()
		if jpg.size() != size or img.load_jpg_from_buffer(jpg) != OK: return
		var layer := CanvasLayer.new()
		layer.layer = 90
		add_child(layer)
		flash = TextureRect.new()
		flash.texture = ImageTexture.create_from_image(img)
		flash.set_anchors_preset(Control.PRESET_FULL_RECT)
		flash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		flash.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		flash.visible = false
		layer.add_child(flash)
		return


# Walked in through the door (not warped): the flash.
func _flash_check(p: Vector3) -> void:
	var now_in := _in_room(p)
	if now_in and not was_in_room and last_p.z < c1 + WALL + 0.05 and absf(last_p.z - p.z) < 0.5 and t >= flash_next and flash != null:
		flash_until = t + FLASH_SECONDS * (30.0 if main.tries.has("allardhold") else 1.0)
		flash_next = t + FLASH_AGAIN
		if main.tries.has("allard"): print("allard: flashed at frame %d" % frames)
	was_in_room = now_in
	last_p = p
	if flash != null: flash.visible = t < flash_until


# Space Giraffe's folder in a Steam library ("" if it isn't there).
func _sg_dir() -> String:
	var steam := "C:/Program Files (x86)/Steam"
	var roots := [steam]
	var vdf := FileAccess.get_file_as_string(steam.path_join("steamapps/libraryfolders.vdf"))
	for line in vdf.split("\n"):
		var l := line.strip_edges()
		if l.begins_with("\"path\""):
			var parts := l.split("\"")
			if parts.size() >= 4: roots.append(parts[3].replace("\\\\", "/"))
	for r in roots:
		var d: String = (r as String).path_join("steamapps/common/Space Giraffe")
		if FileAccess.file_exists(d.path_join("SpaceGiraffePC.exe")): return d
	return ""


# ------------------------------------------------------------------------------------------------------- building

func _mat(colour: Color, rough := 0.9, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	m.metallic = metal
	return m


func _glow(colour: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = colour
	return m


func _slab(a: Vector3, b: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = (b - a).abs()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = (a + b) / 2.0
	mi.layers = VIS
	add_child(mi)
	return mi


func _lamp(pos: Vector3, colour: Color, energy: float, reach: float) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.position = pos
	o.light_color = colour
	o.light_energy = energy
	o.omni_range = reach
	o.omni_attenuation = 1.3
	o.light_cull_mask = LAYER | VIS
	o.layers = VIS
	add_child(o)
	return o


func _label(text: String, at: Vector3, yaw: float, size := 48) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.004
	l.modulate = Color(0.85, 0.85, 0.95)
	l.position = at
	l.rotation.y = yaw
	l.layers = VIS
	add_child(l)
	return l


func _build() -> void:
	var from := get_child_count()
	_build_landing()
	_catwalk(Vector3(cx, 0, c0), Vector3(cx, 0, c1))
	_build_room()
	_catwalk(Vector3(east_x, 0, side_z), Vector3(shore_x, 0, side_z))
	for i in range(from, get_child_count()): _on_layers(get_child(i))   # (the models' meshes, the lamps: out here's layers)
	_build_portal()


# Everything under n drawn on the void's layers; its lamps reach them.
func _on_layers(n: Node) -> void:
	if n is VisualInstance3D and not n is Light3D: (n as VisualInstance3D).layers = VIS
	if n is Light3D:   # (a light has layers too: one not on the camera's is not there for it)
		(n as Light3D).light_cull_mask = LAYER | VIS
		(n as Light3D).layers = VIS
	for c in n.get_children(): _on_layers(c)


# An island's deck from a to b (x, z; y its top), a faint glowing line round its edge.
func _island(a: Vector3, b: Vector3) -> void:
	_slab(Vector3(a.x, -0.12, a.z), Vector3(b.x, 0, b.z), _mat(Color(0.05, 0.05, 0.07), 0.35, 0.6))
	var edge := _glow(Color(0.22, 0.1, 0.4))
	_slab(Vector3(a.x, 0, a.z), Vector3(b.x, 0.012, a.z + 0.04), edge)
	_slab(Vector3(a.x, 0, b.z - 0.04), Vector3(b.x, 0.012, b.z), edge)
	_slab(Vector3(a.x, 0, a.z), Vector3(a.x + 0.04, 0.012, b.z), edge)
	_slab(Vector3(b.x - 0.04, 0, a.z), Vector3(b.x, 0.012, b.z), edge)


# A catwalk from a to b (along x or along z): a deck over nothing, its edges a faint glow, a rail each side (posts, two bars).
func _catwalk(a: Vector3, b: Vector3) -> void:
	var deck := _mat(Color(0.05, 0.05, 0.07), 0.35, 0.6)
	var rail := _mat(Color(0.12, 0.12, 0.15), 0.3, 0.8)
	var edge := _glow(Color(0.22, 0.1, 0.4))
	var hw := CAT_W / 2.0
	var along_x := absf(b.x - a.x) > absf(b.z - a.z)
	var length := absf(b.x - a.x) if along_x else absf(b.z - a.z)
	# (built along z from the origin, then turned and moved: one piece of code for both ways)
	var hold := Node3D.new()
	add_child(hold)
	var piece := func(p: Vector3, q: Vector3, mat: Material) -> void:
		var mi := _slab(p, q, mat)
		mi.reparent(hold, false)
	piece.call(Vector3(-hw, -0.12, 0), Vector3(hw, 0, length), deck)
	for side in [-1.0, 1.0]:
		var x: float = side * hw
		piece.call(Vector3(x - 0.02, 0.0, 0), Vector3(x + 0.02, 0.012, length), edge)
		piece.call(Vector3(x - 0.025, RAIL_H - 0.04, 0), Vector3(x + 0.025, RAIL_H, length), rail)     # (the bar)
		piece.call(Vector3(x - 0.015, 0.5, 0), Vector3(x + 0.015, 0.53, length), rail)               # (a lower one)
		var n := maxi(1, int(length / 2.0))
		for i in n + 1:
			var z := 0.1 + (length - 0.2) * float(i) / float(n)
			piece.call(Vector3(x - 0.025, 0, z - 0.025), Vector3(x + 0.025, RAIL_H, z + 0.025), rail)
	hold.position = Vector3(minf(a.x, b.x), 0, a.z) if along_x else Vector3(a.x, 0, minf(a.z, b.z))
	if along_x: hold.rotation.y = PI / 2.0   # (its +z along +x)


# THE LANDING: an island at the tunnel's mouth - the handhelds' table straight ahead under a lamp of its own, the
# boards and the NUON player along its north edge.
func _build_landing() -> void:
	var h: float = room5.ISLAND / 2.0
	_island(Vector3(cx - h, 0, ez - h), Vector3(cx + h, 0, ez + h))
	# the tunnel's door from out here: a frame of the void's glow (its opening: the portal, _build_portal)
	var trim := _glow(Color(0.22, 0.1, 0.4))
	var fw := 0.06
	_slab(Vector3(door_x, 0, ez - DOOR.x / 2.0 - fw), Vector3(door_x + 0.03, DOOR.y + fw, ez - DOOR.x / 2.0), trim)
	_slab(Vector3(door_x, 0, ez + DOOR.x / 2.0), Vector3(door_x + 0.03, DOOR.y + fw, ez + DOOR.x / 2.0 + fw), trim)
	_slab(Vector3(door_x, DOOR.y, ez - DOOR.x / 2.0 - fw), Vector3(door_x + 0.03, DOOR.y + fw, ez + DOOR.x / 2.0 + fw), trim)
	# the handhelds' table: a dark slab on two legs, a felt runner, a caption before each place
	var tx := cx + HAND_AHEAD
	var hz := HAND_TABLE.z / 2.0
	var hx := HAND_TABLE.x / 2.0
	var top := HAND_TABLE.y
	var steel := Look.paint(Color(0.2, 0.2, 0.23), 0.4, 0.6)
	_slab(Vector3(tx - hx, top - 0.05, ez - hz), Vector3(tx + hx, top - 0.004, ez + hz), steel)
	_slab(Vector3(tx - hx + 0.04, top - 0.004, ez - hz + 0.04), Vector3(tx + hx - 0.04, top, ez + hz - 0.04), _mat(Color(0.3, 0.16, 0.45), 0.95))
	for s in [-1.0, 1.0]:
		_slab(Vector3(tx - 0.2, 0, ez + s * (hz - 0.25) - 0.03), Vector3(tx + 0.2, top - 0.05, ez + s * (hz - 0.25) + 0.03), steel)
	for i in HAND_PLACES.size():
		var l := _label(HAND_NAMES[i], Vector3(tx - hx - 0.012, top - 0.2, ez + float(HAND_PLACES[i])), -PI / 2.0, 22)
		l.pixel_size = 0.0016
		l.modulate = Color(0.8, 0.75, 1.0)
	var title := _label("IN YOUR HANDS", Vector3(tx + hx, 2.35, ez), -PI / 2.0, 72)
	title.modulate = Color(0.75, 0.6, 1.0)
	Look.spot(self, Vector3(tx - 0.6, 3.4, ez), Vector3(tx, top, ez), Color(1.0, 0.92, 0.82), 7.0, 6.0, 38.0, LAYER | VIS)
	Look.omni(self, Vector3(cx - 1.0, 3.2, ez + 0.5), Color(0.6, 0.55, 1.0), 0.9, 8.0, LAYER | VIS, false)   # (the landing itself: its deck, the boards' feet)
	table_glow = _lamp(table_at(1) + Vector3(0, 0.12, 0), HOME_COLOUR, 0.0, 1.4)
	solid.append(Rect2(tx - hx, ez - hz, HAND_TABLE.x, HAND_TABLE.z))
	# the boards along the north edge (facing the landing), a lamp over each; the NUON player on a plinth by the first
	var board := _mat(Color(0.3, 0.31, 0.34), 0.8)
	var bz := ez - h + 0.25
	var n := BETWEEN.size()
	var heading := _label(BETWEEN_TITLE, Vector3(cx, 2.62, bz + 0.03), 0.0, 44)
	heading.modulate = Color(0.85, 0.88, 0.95)
	for i in n:
		var x := cx + (i - (n - 1) / 2.0) * 2.1
		_slab(Vector3(x - 0.9, 0.9, bz - 0.04), Vector3(x + 0.9, 2.35, bz), board)
		for s in [-0.75, 0.75]: _slab(Vector3(x + s - 0.03, 0, bz - 0.05), Vector3(x + s + 0.03, 0.9, bz - 0.01), steel)
		var head := _label(BETWEEN[i][0], Vector3(x, 2.18, bz + 0.012), 0.0, 30)
		head.modulate = Color(0.6, 0.95, 0.7)
		var body := _label(BETWEEN[i][1], Vector3(x - 0.8, 2.02, bz + 0.012), 0.0, 22)   # (a wrapped Label3D: its box starts at its position)
		body.width = 640
		body.autowrap_mode = TextServer.AUTOWRAP_WORD
		body.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		body.pixel_size = 0.0025
		body.modulate = Color(0.85, 0.85, 0.88)
		var spot_l := _lamp(Vector3(x, 2.9, bz + 0.9), Color(0.95, 0.95, 1.0), 0.7, 2.8)
		spot_l.omni_attenuation = 1.6
	solid.append(Rect2(cx - h, ez - h, room5.ISLAND, 0.55))
	var at := Vector3(cx - h + 0.75, 0, ez - h + 1.35)   # (the NUON player: a DVD player on a plinth)
	_slab(at + Vector3(-0.3, 0, -0.3), at + Vector3(0.3, 1.0, 0.3), _mat(Color(0.2, 0.2, 0.22), 0.6))
	_slab(at + Vector3(-0.22, 1.0, -0.15), at + Vector3(0.22, 1.07, 0.15), _mat(Color(0.05, 0.05, 0.06), 0.4))
	_slab(at + Vector3(0.05, 1.03, 0.15), at + Vector3(0.17, 1.05, 0.152), _glow(Color(0.2, 0.6, 1.0)))
	_label("NUON DVD PLAYER", at + Vector3(0, 0.9, 0.305), 0.0, 20).modulate = Color(0.7, 0.7, 0.75)
	solid.append(Rect2(at.x - 0.3, at.z - 0.3, 0.6, 0.6))


# Where a handheld lies on its table (0 the Pocket PC, 1 the iPad, 2 the Vita): the table's top under its middle.
func table_at(i: int) -> Vector3:
	return Vector3(cx + HAND_AHEAD, HAND_TABLE.y, ez + float(HAND_PLACES[i]))


# The way back: the tunnel's door, the tunnel through it by a camera of its own (room5.gd's layer) - drawn only from
# near the door (BACK_NEAR); from further off the opening is the tunnel's glow.
func _build_portal() -> void:
	back_vp = SubViewport.new()
	back_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	back_vp.size = Vector2i(640, 360)
	add_child(back_vp)
	back_cam = Camera3D.new()
	back_cam.cull_mask = LAYER | 1   # (room5.gd's tunnel, and layer 1: its lamps; not Neon's)
	var env: Environment = main.env.duplicate() if main.env != null else Environment.new()
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR   # (tone-mapped once, by the visitor's camera)
	env.glow_enabled = false
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0)
	back_cam.environment = env
	back_vp.add_child(back_cam)
	back_quad = MeshInstance3D.new()
	var qb := QuadMesh.new()
	qb.size = DOOR
	back_quad.mesh = qb
	back_quad.position = Vector3(door_x + 0.001, DOOR.y / 2.0, ez)
	back_quad.rotation.y = PI / 2.0   # (facing +x: the landing)
	back_quad.layers = CAT_LAYER
	back_mat = ShaderMaterial.new()
	back_mat.shader = load("res://portal.gdshader")
	back_mat.set_shader_parameter("view", back_vp.get_texture())
	back_quad.material_override = back_mat
	back_quad.visible = false
	add_child(back_quad)


# Each frame: east of the tunnel's door (and in one of the back half's parts) the visitor's camera draws only out
# here's layer; the tunnel is then seen through its door's portal, from near it.
func _portal(zone: int) -> void:
	var cam: Camera3D = main.camera
	var c := cam.global_position
	var out: bool = c.x > door_x and (zone == NEON or zone == REV or zone == TUBE or zone == 9) and not main.tries.has("backstage")
	var mode: int = 2 if out else 0
	if full_mask < 0: full_mask = cam.cull_mask | VIS
	if mode != cam_mode or frames <= 2:
		cam_mode = mode
		cam.cull_mask = CAT_LAYER if out else full_mask
	var near: bool = out and visible and Vector2(c.x - door_x, c.z - ez).length() < BACK_NEAR and c.y < 3.0
	back_k = move_toward(back_k, 1.0 if near else 0.0, 0.05)
	back_quad.visible = out and visible
	back_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if back_k > 0.0 else SubViewport.UPDATE_DISABLED
	back_mat.set_shader_parameter("live", back_k)
	back_mat.set_shader_parameter("rest", (room5.tint as Color) * 0.35)
	if back_k <= 0.0: return
	var size := Vector2i(main.get_viewport().get_visible_rect().size)
	var e: Environment = back_cam.environment
	if main.env != null:   # (the museum's ambient light changes as one goes: kept the same)
		e.ambient_light_energy = main.env.ambient_light_energy
		e.ambient_light_color = main.env.ambient_light_color
		e.ssao_enabled = main.env.ssao_enabled
	if back_vp.size != size: back_vp.size = size
	back_cam.global_transform = cam.global_transform
	back_cam.fov = cam.fov
	back_cam.near = cam.near
	back_cam.far = cam.far


# THE LIVING ROOM: an island in the void, no walls - the TV at its south end, the armchair before it, a rug, a
# standard lamp at the chair's left arm; Neon all round.
func _build_room() -> void:
	var hw := ROOM.x / 2.0
	_island(Vector3(cx - hw - WALL, 0, c1), Vector3(cx + hw + WALL, 0, s1 + WALL))
	_slab(Vector3(cx - 1.7, 0, _spot_z(1) - 1.3), Vector3(cx + 1.7, 0.012, tv_at.z - 0.5), Look.paint(Color(0.2, 0.07, 0.1), 0.98))   # (the rug)
	# the TV on a low stand, the 360 lying on it
	var wood := _mat(Color(0.18, 0.12, 0.08), 0.6)
	var black := _mat(Color(0.02, 0.02, 0.025), 0.3)
	_slab(Vector3(cx - 0.9, 0, s1 - 0.45), Vector3(cx + 0.9, 0.42, s1 - 0.05), wood)
	_slab(Vector3(cx - 0.06, 0.42, s1 - 0.3), Vector3(cx + 0.06, TV_Y - TV.y / 2.0, s1 - 0.26), black)   # (its neck)
	_slab(tv_at + Vector3(-TV.x / 2.0 - 0.025, -TV.y / 2.0 - 0.025, 0.0), tv_at + Vector3(TV.x / 2.0 + 0.025, TV.y / 2.0 + 0.025, 0.05), black)
	_build_xbox()
	var glass := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = TV
	glass.mesh = q
	glass.position = tv_at + Vector3(0, 0, -0.006)
	glass.rotation.y = PI
	tv_mat = StandardMaterial3D.new()
	tv_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tv_mat.albedo_texture = sg.picture
	tv_mat.albedo_color = Color(0, 0, 0)
	tv_mat.render_priority = 10
	glass.material_override = tv_mat
	add_child(glass)
	if not sg_ok: _label("SPACE GIRAFFE\n\nnot here yet:\n" + sg_missing, tv_at + Vector3(0, 0, -0.03), PI, 28)
	_label("SPACE GIRAFFE  (Xbox 360, 2007)", Vector3(cx, 0.3, s1 - 0.47), PI, 30)
	if not _build_chair(): _build_sofa(wood)
	_build_table(wood)
	var c := _spot_z(2)
	_slab(Vector3(cx - 0.35, 0.012, c - 0.3), Vector3(cx + 0.35, 0.18, c + 0.4), _mat(Color(0.12, 0.2, 0.3), 0.95))
	# the standard lamp: a brass stem, a linen shade, its warm light the room's own (shadowed)
	var lamp_at := Vector3(cx + 1.35, 0, _spot_z(1) - 0.25)
	var brass := Look.paint(Color(0.45, 0.33, 0.14), 0.35, 0.8)
	_slab(lamp_at + Vector3(-0.14, 0, -0.14), lamp_at + Vector3(0.14, 0.03, 0.14), brass)
	_slab(lamp_at + Vector3(-0.015, 0.03, -0.015), lamp_at + Vector3(0.015, 1.42, 0.015), brass)
	var shade := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.15
	sm.bottom_radius = 0.22
	sm.height = 0.3
	shade.mesh = sm
	shade.material_override = Look.glow(Color(1.0, 0.78, 0.5), 1.2)
	shade.position = lamp_at + Vector3(0, 1.55, 0)
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shade)
	Look.omni(self, lamp_at + Vector3(0, 1.3, 0), Color(1.0, 0.75, 0.5), 0.9, 5.5, LAYER | VIS)
	_lamp(tv_at + Vector3(0, 0, -0.7), Color(0.5, 0.6, 1.0), 0.12, 2.5)   # (the TV's glow)


# The sofa (owner 2026-12-17: "make the sofa a little nicer"): a three-seater in plum velvet on low walnut feet -
# two seat cushions, three plump back cushions leaning back, rolled arms, a mustard cushion in its left corner; and
# the round side table at its right arm, the iPad's (ipad_carry.gd), its screen's soft light over it.
func _build_sofa(wood: Material) -> void:
	var a := _spot_z(1)
	var velvet := _mat(Color(0.3, 0.11, 0.3), 0.95)
	velvet.rim_enabled = true         # (velvet: light caught at its edges)
	velvet.rim = 0.5
	velvet.rim_tint = 0.6
	var plush: StandardMaterial3D = velvet.duplicate()
	plush.albedo_color = Color(0.36, 0.14, 0.36)
	var feet := _mat(Color(0.12, 0.07, 0.04), 0.5)
	var z0 := a - SOFA_BACK
	var z1 := a + SOFA_FRONT
	for fx in [-SOFA_HALF + 0.08, SOFA_HALF - 0.08]:
		for fz in [z0 + 0.08, z1 - 0.08]:
			_slab(Vector3(cx + fx - 0.03, 0, fz - 0.03), Vector3(cx + fx + 0.03, 0.08, fz + 0.03), feet)
	_slab(Vector3(cx - SOFA_HALF, 0.08, z0), Vector3(cx + SOFA_HALF, 0.3, z1), velvet)            # (the base)
	_slab(Vector3(cx - SOFA_HALF, 0.3, z0), Vector3(cx + SOFA_HALF, 0.86, z0 + 0.18), velvet)     # (the back)
	var inner := SOFA_HALF - 0.17
	for k in 2:   # (the seat cushions, a seam between)
		var x0 := cx - inner + k * inner
		_slab(Vector3(x0 + 0.01, 0.3, z0 + 0.18), Vector3(x0 + inner - 0.01, 0.46, z1), plush)
	for k in 3:   # (the back cushions: plump, leaning back)
		var w := inner * 2.0 / 3.0
		var cap := CapsuleMesh.new()
		cap.radius = 0.13
		cap.height = w - 0.02
		var mi := MeshInstance3D.new()
		mi.mesh = cap
		mi.material_override = plush
		mi.position = Vector3(cx - inner + w * (k + 0.5), 0.64, z0 + 0.3)
		mi.rotation = Vector3(-0.2, 0, PI / 2.0)
		mi.scale = Vector3(1.0, 1.0, 0.6)   # (flattened against the back: its local z after the turn about z)
		mi.layers = LAYER
		add_child(mi)
	for side in [-1.0, 1.0]:   # (the arms, rolled over at the top)
		var xa: float = cx + side * (SOFA_HALF - 0.085)
		_slab(Vector3(xa - 0.085, 0.3, z0), Vector3(xa + 0.085, 0.58, z1), velvet)
		var roll := CylinderMesh.new()
		roll.top_radius = 0.1
		roll.bottom_radius = 0.1
		roll.height = z1 - z0
		var r := MeshInstance3D.new()
		r.mesh = roll
		r.material_override = velvet
		r.position = Vector3(xa, 0.6, (z0 + z1) / 2.0)
		r.rotation.x = PI / 2.0
		r.layers = LAYER
		add_child(r)
	var throw_mat := _mat(Color(0.42, 0.3, 0.1), 0.95)
	throw_mat.rim_enabled = true
	throw_mat.rim = 0.4
	var throw := MeshInstance3D.new()   # (a plump square cushion: a flattened sphere)
	var ball := SphereMesh.new()
	ball.radius = 0.16
	ball.height = 0.32
	throw.mesh = ball
	throw.material_override = throw_mat
	throw.scale = Vector3(1.0, 1.0, 0.4)
	throw.position = Vector3(cx + inner - 0.2, 0.6, z0 + 0.4)   # (the left corner, leaning on the back)
	throw.rotation = Vector3(-0.35, 0.25, 0.0)
	throw.layers = LAYER
	add_child(throw)


# The side table: round, on a stem, at the seat's right arm.
func _build_table(wood: Material) -> void:
	var at := Vector3(cx - TABLE_X, 0, _spot_z(1) + 0.05)
	var top := CylinderMesh.new()
	top.top_radius = TABLE_R
	top.bottom_radius = TABLE_R - 0.01
	top.height = 0.03
	var stem := CylinderMesh.new()
	stem.top_radius = 0.025
	stem.bottom_radius = 0.035
	stem.height = TABLE_TOP - 0.05
	var foot := CylinderMesh.new()
	foot.top_radius = 0.15
	foot.bottom_radius = 0.18
	foot.height = 0.025
	for m in [[top, TABLE_TOP - 0.015], [stem, (TABLE_TOP - 0.03) / 2.0 + 0.01], [foot, 0.0125]]:
		var mi := MeshInstance3D.new()
		mi.mesh = m[0]
		mi.material_override = wood
		mi.position = at + Vector3(0, m[1], 0)
		add_child(mi)


# THE OWNER'S MODELS (2026-12-17: "These two are for the Space Giraffe room - a comfy old chair and an xbox 360"):
# Sketchfab, CC BY 4.0 (res/credits.txt), their pictures made smaller by tools/museum/cab_models.py sg ->
# Museum\models\sg\museum\. Missing, the room keeps its block-outs (the 360 a white box; no chair).
const MODELS := "Museum/models/sg/museum/"
const XBOX_H := 0.309                 # the 360 standing: 309 mm (lying here: its width)
const CHAIR_W := 1.2                  # the armchair's width (a real one's 0.92, 30% bigger: the owner's)


func _glb(file: String) -> Node3D:
	var path := root.path_join(MODELS + file)
	if not FileAccess.file_exists(path): return null
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(path, state) != OK: return null
	var made := doc.generate_scene(state) as Node3D
	if made == null: return null
	for n in made.find_children("*", "MeshInstance3D", true, false): (n as MeshInstance3D).layers = LAYER
	return made


# A node's transform in `top`'s space (not in the tree yet: by its parents).
func _rel(n: Node3D, top: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	while n != null and n != top:
		t = n.transform * t
		n = n.get_parent() as Node3D
	return t


# The box round `top`'s meshes, in its own space.
func _box_of(top: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for n in top.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var b := _rel(mi, top) * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


# `top` under a holder: turned by `basis`, scaled by k, its foot's middle at `foot` (in the room).
func _set_down(top: Node3D, basis: Basis, k: float, foot: Vector3) -> Node3D:
	var holder := Node3D.new()
	add_child(holder)
	holder.add_child(top)
	top.transform = Transform3D(basis.scaled(Vector3(k, k, k)), Vector3.ZERO)
	var b := top.transform * _box_of(top)
	top.position = foot - Vector3(b.get_center().x, b.position.y, b.get_center().z)
	return holder


# The Xbox 360 lying on the TV's stand, its front to the room (the model stands it up, its front to -x: turned to
# face -z, then laid on its side, the ring of light to the right) - and its pad, taken off the model (its meshes are
# the ones at -z), on the low cushion before the seat.
func _build_xbox() -> void:
	var made := _glb("xbox_360_fat_low_poly.glb")
	if made == null:
		_slab(Vector3(cx + 0.18, 0.42, s1 - 0.4), Vector3(cx + 0.49, 0.5, s1 - 0.14), _mat(Color(0.85, 0.86, 0.85), 0.35))
		return
	var pad := Node3D.new()
	for n in made.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var t := _rel(mi, made)
		if (t * mi.get_aabb()).get_center().z < 0.0:
			mi.get_parent().remove_child(mi)
			pad.add_child(mi)
			mi.transform = t
	var k := XBOX_H / _box_of(made).size.y
	_set_down(made, Basis(Vector3.BACK, PI / 2.0) * Basis(Vector3.UP, -PI / 2.0), k, Vector3(cx + 0.36, 0.42, s1 - 0.25))
	_set_down(pad, Basis(Vector3.UP, PI / 2.0 + 0.5), k, Vector3(cx + 0.1, 0.18, _spot_z(2) + 0.05))


# The armchair (the owner's "comfy old chair", brown leather), the seat: where the sofa was, facing the TV, its seat
# under the sitting eye. False if the model is missing (the block-out sofa then).
func _build_chair() -> bool:
	var made := _glb("sofa.glb")
	if made == null: return false
	var a := _spot_z(1)
	var k := CHAIR_W / _box_of(made).size.x
	_set_down(made, Basis.IDENTITY, k, Vector3(cx, 0, a + (SOFA_FRONT - SOFA_BACK) / 2.0))
	return true


# A spot's z (where one stands or sits, SPOTS: metres back from the glass).
func _spot_z(i: int) -> float:
	return tv_at.z - float(SPOTS[i][1])


# ------------------------------------------------------------------------------------------------ Neon's places

# The void's: its eye the catwalk's middle, looking down it; none of it inside the living room's box.
func _place_void() -> void:
	placed_play = false
	pivot.position = Vector3(cx, 1.7, (c0 + c1) / 2.0)
	pivot.scale = Vector3.ONE
	cloud.seat = VOID_SEAT
	cloud.unit = VOID_SEAT / 500.0
	cloud.rotation.y = PI                       # (its eye looks along +z: down the catwalk)
	cloud.position = Vector3(0, 0, VOID_SEAT)
	cloud.set_over_walls(false)
	cloud.set_turns([] as Array[float] if main.tries.has("neonfront") or hand else VOID_TURNS)   # (tests: neonfront - only before its eye)
	# (owner 2026-12-16: a beam of it comes down onto the room at the end - "aliens beaming down right where we're
	# going" - kept, but not into the room: the room's box, from just inside its edge, is cut out of it)
	var hw := ROOM.x / 2.0 + WALL
	cloud.cut = AABB(Vector3(cx - hw, -0.3, c1 + 0.05), Vector3(hw * 2.0, ROOM.y + WALL + 0.35, s1 + WALL - c1 + 0.1))
	cloud.refresh()


# The played one's: its eye the visitor's, the pivot at the TV - grown out of it (pivot scale 0 .. 1).
func _place_play() -> void:
	placed_play = true
	var eye: Vector3 = pose()[0]
	pivot.position = tv_at
	pivot.scale = Vector3.ONE * 0.001
	cloud.seat = PLAY_SEAT
	cloud.unit = PLAY_SEAT / 500.0
	cloud.rotation.y = PI
	cloud.position = (eye - tv_at) + Vector3(0, 0, PLAY_SEAT)
	cloud.set_over_walls(true)
	cloud.cut = AABB()
	cloud.set_turns([] as Array[float])   # (grown out of the screen: before the visitor only)
	cloud.refresh()


# ------------------------------------------------------------------------------------------------- the visitor

func _on_landing(p: Vector3, margin := 0.0) -> bool:
	var h: float = room5.ISLAND / 2.0 + margin
	return absf(p.x - cx) < h and absf(p.z - ez) < h


func zone_at(p: Vector3) -> int:
	if p.y > 1.2: return -1
	if p.x > door_x - WALL / 2.0 and _on_landing(p, 0.3): return NEON
	if absf(p.x - cx) < CAT_W / 2.0 + 0.3 and p.z >= c0 and p.z <= c1 + WALL / 2.0: return NEON
	if absf(p.x - cx) < ROOM.x / 2.0 + WALL + 0.3 and p.z > c1 + WALL / 2.0 and p.z < s1 + 0.5: return NEON
	if p.x >= east_x - 0.3 and p.x < shore_x and absf(p.z - side_z) < CAT_W / 2.0 + 0.3: return NEON
	return -1


func allowed(p: Vector3) -> bool:
	if p.y > 1.2: return false
	var dx := absf(p.x - cx)
	if _on_landing(p, -0.35) or (p.x > door_x and p.x < cx and absf(p.z - ez) < DOOR.x / 2.0 - 0.3):   # the landing (and in from the door)
		for r in solid:
			if r.grow(0.35).has_point(Vector2(p.x, p.z)): return false
		return true
	if p.z >= c0 - 0.4 and p.z <= c1 + 0.4 and dx < CAT_W / 2.0 - 0.3: return true                # the catwalk south
	if p.z > c1 + 0.3 and p.z < s1 - 0.6 and dx < ROOM.x / 2.0 - 0.3:                             # the living room
		if sitting: return false                                                               # (on the sofa)
		var a := _spot_z(1)
		if p.z > a - SOFA_BACK - 0.35 and p.z < a + SOFA_FRONT + 0.35 and dx < SOFA_HALF + 0.35: return false   # (the sofa)
		if Vector2(p.x - (cx - TABLE_X), p.z - (a + 0.05)).length() < TABLE_R + 0.35: return false        # (its table)
		if Vector2(p.x - (cx + 1.35), p.z - (a - 0.25)).length() < 0.45: return false                    # (the standard lamp)
		return true
	if p.x >= cx + ROOM.x / 2.0 - 0.4 and p.x <= shore_x + 0.4 and absf(p.z - side_z) < CAT_W / 2.0 - 0.3: return true   # the catwalk east
	return false


# A light's part (main.gd _light_part): all of them this one's.
func light_part(_l: Node3D) -> int:
	return NEON


func busy() -> bool:
	return played or neon_pad


func seated() -> bool:
	return sitting


func seat_eye() -> Vector3:
	return Vector3(cx, float(SPOTS[1][2]), _spot_z(1))


# Sitting: the view from the sofa, looking where one likes (main.gd _target_pose).
func seat_pose(yaw: float, pitch: float) -> Array:
	return [seat_eye(), yaw, pitch]


# Beside the sofa (not on it): A sits.
func _by_sofa(p: Vector3) -> bool:
	var a := _spot_z(1)
	return not sitting and _in_room(p) and p.z > a - SOFA_BACK - 0.9 and p.z < a + SOFA_FRONT + 0.45 \
			and absf(p.x - cx) < SOFA_HALF + 0.7


func sit() -> void:
	if sitting: return
	sitting = true
	sat_from = main.player_pos
	main.player_pos = Vector3(cx, 0, _spot_z(1))
	main.yaw = PI
	main.pitch = -0.1
	main._begin_move(0.9)


# L3 sitting (the pad not a game's): up, back where one stood.
func left_click() -> void:
	if not sitting or busy(): return
	sitting = false
	main.player_pos = sat_from
	main._begin_move(0.8)


# X out in the void (not in the living room): Neon's own controls (main.gd _walk).
func neon_can(p: Vector3) -> bool:
	return visible and not played and not neon_pad and not neon.asleep and main.zone == NEON and not _in_room(p) and not hand


func neon_begin(eye: Vector3, yaw: float, pitch: float) -> void:
	neon_pad = true
	neon_eye = [eye, yaw, pitch]


func pose() -> Array:
	if neon_pad: return neon_eye
	if spot >= SPOTS.size():   # (up close: the screen filling the view's width, less the rim; eye level with it)
		var fill := 1.0 - 2.0 * CLOSE_RIM if spot == SPOTS.size() else 1.0
		return [Vector3(tv_at.x, TV_Y, tv_at.z - _width_distance(fill)), PI, 0.0]
	var s: Array = SPOTS[spot]
	var d: float = s[1]
	var eye_y: float = s[2]
	return [Vector3(tv_at.x, eye_y, _spot_z(spot)), PI, -atan2(eye_y - TV_Y, d)]


# How far from the glass the TV takes `fill` of the view's width (or its whole height, in a narrow view).
func _width_distance(fill: float) -> float:
	var cam: Camera3D = main.camera
	var tn := tan(deg_to_rad(cam.fov) / 2.0)
	var vs: Vector2 = main.get_viewport().get_visible_rect().size
	var aspect := vs.x / maxf(1.0, vs.y)
	return maxf(TV.x / (2.0 * fill * tn * aspect), TV.y / (2.0 * tn))


# R3 (Tab) while played: the next view (main.gd).
func next_view() -> void:
	if not played: return   # (Neon's own controls: R3 is Neon's)
	spot = (spot + 1) % VIEWS
	_place_play()
	grow = minf(grow, 1.0)
	main._say("Space Giraffe: " + view_name(), 2.0)
	main._begin_move(0.8)


func view_name() -> String:
	if spot < SPOTS.size(): return "from " + SPOTS[spot][0]
	return "up close, a rim of Neon" if spot == SPOTS.size() else "the screen alone (Neon off)"


# On the living room's island.
func _in_room(p: Vector3) -> bool:
	return p.z > c1 + WALL and p.z < s1 and absf(p.x - cx) < ROOM.x / 2.0 + WALL and p.y < 1.2


# The spot nearest where one stands (the back of the room, the sofa, the cushion); sitting, the sofa.
func _nearest_spot(p: Vector3) -> int:
	if sitting: return 1
	var best := 0
	for i in SPOTS.size():
		if absf(p.z - _spot_z(i)) < absf(p.z - _spot_z(best)): best = i
	return best


# A in the living room: beside the sofa, sat on it; else Space Giraffe - started if it isn't on (played once its
# pictures come), played if it is.
func use(p: Vector3, _yaw: float, _pitch: float) -> bool:
	if not visible or played or not _in_room(p): return false
	if _by_sofa(p):
		sit()
		return true
	if not sg_ok or not sg_allowed: return sitting
	spot = _nearest_spot(p)
	if sg.asleep or sg.pic_w <= 0:
		sg_want = true
		play_wait = true
		return true
	_play(true)
	return true


func put_down() -> void:
	if neon_pad:
		neon_pad = false
		return
	if played: _play(false)


func _play(on: bool) -> void:
	if on == played: return
	played = on
	play_wait = false
	if on:
		stand_at = main.player_pos
		stand_yaw = main.yaw
		_place_play()
		grow = 0.0
		# the screen over Neon (Neon's drawn over everything): late in the see-through pass, no depth test
		tv_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tv_mat.no_depth_test = true
	else:
		main.player_pos = stand_at
		main.yaw = stand_yaw
		main.pitch = 0.0
	main._begin_move(1.2)


# ------------------------------------------------------------------------------------------------- every frame

func update(delta: float, p: Vector3, pad: Array, hz_: float, zone: int, fade_: float) -> void:
	frames += 1
	t += delta
	fade = fade_
	_tests()
	var here := zone == NEON
	var on_shore: bool = zone == REV and main.room7 != null and main.room7.in_hall(p)   # (Revolution's hall: open to the void)
	var at_door: bool = zone == TUBE and p.x > door_x - 9.0 and p.y < 1.2                   # (the tunnel's last metres: the void through its door)
	var near := here or on_shore or at_door
	visible = near or zone == REV
	_portal(zone)
	var in_room := here and _in_room(p)
	if played and not in_room: _play(false)
	if not in_room:   # (Space Giraffe: off once its room is left)
		sg_want = false
		play_wait = false
	elif main.tries.has("sg"): sg_want = true
	if sitting and (not here or Vector2(main.player_pos.x - cx, main.player_pos.z - _spot_z(1)).length() > 0.3): sitting = false   # (warped away)
	hand = _handheld(near)
	if hand != hand_was and not placed_play:   # (THE CHEAP VOID: no copy behind)
		hand_was = hand
		cloud.set_turns([] as Array[float] if hand or main.tries.has("neonfront") else VOID_TURNS)
	var spill := played
	_table_glow(delta)
	_music(delta, here)
	var buttons: int = pad[0]
	var still := [0, 0, 0, 0, 0, 0]
	# Neon: on out here, from the tunnel's last metres and from Revolution's hall - but not behind the screen alone
	var neon_on := neon_ok and (near or fade > 0.0) and not (played and spot == VIEWS - 1)
	if main.tries.has("noneon"): neon_on = false   # (tests: Neon kept off - what it costs, measured)
	if neon_on and neon.asleep: neon.wake()
	elif not neon_on and not neon.asleep: neon.sleep()
	# (THE CHEAPER CLOUD while Space Giraffe is played - owner 2026-12-17: the cloud kept, the museum at 120: Neon ticked
	# every other frame - 60 of its pictures a second - and the cloud's frames drawn halved, NEON_PLAY_SHOWN: over the
	# walls each one covers the view. Measured: MUSEUM.md "SPACE GIRAFFE AT 90". With a handheld: one frame in HAND_EVERY.)
	var every := HAND_EVERY if hand else 2 if spill or on_shore else 1
	neon_n += 1
	if not neon.asleep and neon_n % every == 0:
		cloud.beat(neon.pixels, neon.pic_w, neon.pic_h, delta * every)
		neon.poll()
		neon.volume = 0
		if neon_pad and zone != NEON: neon_pad = false
		var tb: int = buttons | (_neon_test_buttons() if main.tries.has("neonpad") else 0)
		neon.send_tick(tb if neon_pad else 0, pad[1] if neon_pad else still, neon_pad, hz_ / every)
		neon.take(false)
		for s in neon.states: cloud.feed(s)
		neon.states.clear()
		if neon.lost: neon.lost = false
	# Space Giraffe: started by A in its room (Steam), off at once when the room is left
	var sg_on := sg_ok and sg_allowed and sg_want and in_room
	if sg_on and sg.asleep: sg.wake()
	elif not sg_on and not sg.asleep:
		sg.sleep()
		if played: _play(false)
	if not sg.asleep and not hand:   # (a handheld here: Space Giraffe waits, no ticks - its film on the TV)
		sg.poll()
		sg.volume = int(255.0 * fade) if played else 0
		sg.send_tick(buttons if played else 0, pad[1] if played else still, played, hz_)
		if sg.lost:
			sg.lost = false
			if played: _play(false)
		sg.take(played)
		if sg.pic_w > 0: tv_mat.albedo_color = Color(1, 1, 1)
		if play_wait and sg.pic_w > 0 and sg.taken > 30: _play(true)
		_film_frames()
	_tv_film(here and p.z > c0)
	_moods(delta, p, near, spill)
	_flash_check(p)
	_prompt(p)


# Neon's moods: the void's (dark, tinted, a slow throb) and the played one's (out of the screen, Space Giraffe's
# colours); back into the screen, then to the void.
func _moods(delta: float, _p: Vector3, near: bool, spill: bool) -> void:
	grow = move_toward(grow, 1.0 if spill else 0.0, delta / GROW)
	if not spill and grow <= 0.0 and placed_play:
		_place_void()
		tv_mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		tv_mat.no_depth_test = false
	if placed_play:
		var e := ease(grow, -2.0)
		pivot.scale = Vector3.ONE * maxf(0.001, e)
		if played and sg.picture_image != null and sg.pic_w > 0 and t >= tint_next:
			tint_next = t + 0.2
			tint_target = _colour_of(sg.picture_image)
		cloud.tint = cloud.tint.lerp(tint_target, minf(1.0, delta * 2.0))
		cloud.saturation = 1.0
		cloud.brightness = PLAY_BRIGHT * e
		cloud.visible = e > 0.002 and not neon.asleep
	else:
		void_k = move_toward(void_k, 1.0 if near else 0.0, delta)
		var throb := 0.55 + 0.45 * pow(0.5 + 0.5 * sin(t * TAU * 0.6), 3.0)
		own_k = move_toward(own_k, 1.0 if neon_pad else 0.0, delta)
		cloud.tint = Color(0.55, 0.32, 1.0).lerp(Color(1, 1, 1), own_k)   # (Neon's own colours while it is played)
		cloud.saturation = lerpf(0.3, 1.0, own_k)
		cloud.brightness = VOID_BRIGHT * lerpf(throb, 1.2, own_k) * void_k
		cloud.visible = void_k > 0.002
	cloud.shown = NEON_PLAY_SHOWN if spill else HAND_SHOWN if hand else 8
	cloud.refresh()


# A game's colour of the moment (its picture's average, its brightest channel to 1; partly white).
func _colour_of(img: Image) -> Color:
	var w := img.get_width()
	var h := img.get_height()
	var sum := Color(0, 0, 0)
	for j in 6:
		for i in 10:
			sum += img.get_pixel(int((i + 0.5) * w / 10.0), int((j + 0.5) * h / 6.0))
	sum /= 60.0
	var m := maxf(0.05, maxf(sum.r, maxf(sum.g, sum.b)))
	return Color(1, 1, 1).lerp(Color(sum.r / m, sum.g / m, sum.b / m), 0.6)


func _prompt(p: Vector3) -> void:
	prompt = ""
	if neon_pad:
		prompt = "Neon's own controls      Click the left stick (E): back to walking"
	elif played:
		prompt = "Space Giraffe (%s)      Click the right stick (Tab): another view      Click the left stick (E): back" % view_name()
	elif play_wait:
		prompt = "Space Giraffe: starting (Steam)..."
	elif sitting:
		var parts := ["In the armchair"]
		if sg_ok and sg_allowed: parts.append("A (E): play Space Giraffe")
		parts.append("Click the left stick: get up")
		prompt = "      ".join(parts)
	elif _by_sofa(p):
		prompt = "The armchair      A (E, or a click): sit down"
	elif _in_room(p) and visible:
		if not sg_ok: prompt = "Space Giraffe: not here yet - " + sg_missing
		elif not sg_allowed: prompt = "Space Giraffe: not started in a scripted run (--x=sg starts it)"
		else: prompt = "Space Giraffe on the Xbox 360      A (E, or a click): play it from %s      (nearer: the armchair, the cushion)" % SPOTS[_nearest_spot(p)][0]
	elif neon_can(p):
		prompt = "X (F): Neon's own controls"


# A handheld (the Pocket PC, the iPad, the Vita) in the visitor's hands out here.
func _handheld(near: bool) -> bool:
	if played or not near: return false
	for h in [main.ipad_carry, main.vita, main.pocketpc]:
		if h != null and h.held: return true
	return false


# The TV while Space Giraffe isn't on (or waits): its film (if made), else its last picture held. The film plays only
# while the visitor is out past the landing (Theora is decoded on the CPU) and no handheld is out.
func _tv_film(in_view: bool) -> void:
	if sg_film == null: return
	var on := (sg.asleep or sg.pic_w <= 0 or hand) and visible
	var run := on and in_view and not hand
	if run and not sg_film.is_playing(): sg_film.play()
	if sg_film.is_playing(): sg_film.paused = not run
	if on and sg_film.is_playing():
		tv_mat.albedo_texture = sg_film.get_video_texture()
		tv_mat.albedo_color = Color(1, 1, 1)
	elif not on and tv_mat.albedo_texture != sg.picture:
		tv_mat.albedo_texture = sg.picture


# (--x=sg,sgfilm) Space Giraffe's pictures saved for its film: every 2nd new one, from 10 s after they come, into
# Museum\film\space_giraffe\film_NNNN.png (tools/museum/film_sg.ps1 makes the film).
func _film_frames() -> void:
	if not main.tries.has("sgfilm") or film_saved >= SG_FILM_FRAMES or sg.picture_image == null: return
	if sg.taken < 600 or sg.taken == film_last: return
	film_last = sg.taken
	if sg.taken % 2 != 0: return
	var dir := root.path_join("Museum/film/space_giraffe")
	if film_saved == 0: DirAccess.make_dir_recursive_absolute(dir)
	sg.picture_image.save_png(dir.path_join("film_%04d.png" % film_saved))
	film_saved += 1
	if film_saved % 100 == 0 or film_saved == SG_FILM_FRAMES: print("sgfilm: %d of %d frames" % [film_saved, SG_FILM_FRAMES])
	if film_saved == SG_FILM_FRAMES: FileAccess.open(dir.path_join("done.txt"), FileAccess.WRITE).store_string("done\n")


# The void's music: out here (the part's fade); quiet while something is played or held here.
func _music(delta: float, here: bool) -> void:
	if music == null: return
	var want := fade if here and not played and not hand and not main.tries.has("nomusic") else 0.0
	music_k = move_toward(music_k, want, delta * 0.5)
	if music_k > 0.001 and not music.playing: music.play()
	elif music_k <= 0.001 and music.playing: music.stop()
	music.volume_db = MUSIC_DB + linear_to_db(maxf(music_k, 0.0001))


# The iPad's screen lights its place on the table while it lies there (a game on it: its own colours).
func _table_glow(delta: float) -> void:
	var ic = main.ipad_carry
	var on: bool = ic != null and ic.on_table() and visible
	table_glow.light_energy = move_toward(table_glow.light_energy, TABLE_GLOW if on else 0.0, delta * TABLE_GLOW * 2.0)
	if on and frames % 12 == 0:   # (main.gd's lights' keeper hides it at no brightness)
		var img: Image = ic.screen_image()
		table_glow.light_color = _colour_of(img) if img != null else HOME_COLOUR


# (tests: --x=neonpad - X at frame 400 out in the void; then A, a stick and a trigger now and then for Neon; L3 at 1500)
func _neon_test_buttons() -> int:
	if frames == 400 and neon_can(main.player_pos): neon_begin(main.camera.global_position, main.yaw, main.pitch)
	if frames == 1500 and neon_pad: put_down()
	if frames % 150 == 0: print("neonpad: frame %d own %s preset %s prompt '%s' busy %s" % [frames, str(neon_pad), str(cloud.last.get("preset", "?")), prompt, str(busy())])
	if not neon_pad: return 0
	return (1 << JOY_BUTTON_A) if (frames / 45) % 4 == 0 else (1 << JOY_BUTTON_DPAD_RIGHT) if (frames / 45) % 4 == 2 else 0


func _tests() -> void:
	# (tests: --x=neonplay - Neon out of the screen as if played (no Space Giraffe needed), from spot N: neonplay1)
	for i in SPOTS.size():
		var k := "neonplay" if i == 0 else "neonplay%d" % i
		if main.tries.has(k) and frames == 400:
			spot = i
			main.player_pos = Vector3(tv_at.x, 0, _spot_z(i))
			played = true
			stand_at = main.player_pos
			stand_yaw = PI
			_place_play()
			tv_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			tv_mat.no_depth_test = true
			main._begin_move(1.2)
	if main.tries.has("neonback") and frames == 900: _play(false)   # (... and sucked back in)
	if main.tries.has("sofa") and frames == 300: sit()   # (tests: --x=warp20,sofa - sat on the sofa at frame 300)
	for v in range(1, VIEWS):   # (tests: --x=neonplay,viewN - R3 pressed N times, at frame 700)
		if main.tries.has("view%d" % v) and frames == 700:
			for k in v: next_view()
	if main.tries.has("allard") and frames >= 300 and frames < 380:   # (tests: walked in off the catwalk: the flash)
		main.player_pos = Vector3(cx, 0, c1 - 1.0 + (frames - 300) * 0.03)
		main.yaw = PI
	if main.tries.has("sgplay") and frames >= 1200 and not played and not sg_tried and sg.pic_w > 0:   # (with --x=sg: Space Giraffe played, once its pictures come)
		sg_tried = true
		print("sgplay: played at frame %d" % frames)
		spot = 0
		main.player_pos = Vector3(tv_at.x, 0, _spot_z(0))
		_play(true)
	if main.tries.has("voidwalk") and frames >= 200:   # (tests: the whole walk - the landing, the catwalk, the living room, east to the shore; 3 m a second)
		var path := [Vector3(door_x + 0.6, 0, ez), Vector3(cx, 0, ez), Vector3(cx, 0, side_z), Vector3(shore_x + 2.0, 0, side_z)]
		var d := (frames - 200) * 0.05
		for i in path.size() - 1:
			var leg: float = (path[i] as Vector3).distance_to(path[i + 1])
			if d <= leg or i == path.size() - 2:
				main.player_pos = (path[i] as Vector3).lerp(path[i + 1], clampf(d / leg, 0.0, 1.0))
				main.yaw = main._yaw_to(path[i], path[i + 1])
				break
			d -= leg
		if frames % 120 == 0: print("voidwalk: frame %d at %s  zone %d  Neon %s  hand %s  portal %.2f" % [frames, str(main.player_pos), main.zone, "off" if neon.asleep else "on", str(hand), back_k])


func close() -> void:
	neon.close()
	sg.close()


func state_text() -> String:
	return "room 6: Neon %s   Space Giraffe %s%s   Neon grown %.2f, the void's %.2f%s%s   music %s" % [
		"off" if neon.asleep else "on, %d pictures" % neon.taken,
		"not here" if not sg_ok else ("off" if sg.asleep else "on, %d pictures" % sg.taken), " (played)" if played else "",
		grow, void_k, "   sitting" if sitting else "", "   a handheld: the cheap void" if hand else "",
		"none" if music == null else ("%.0f dB" % music.volume_db if music.playing else "quiet")]
