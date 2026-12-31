# One game on a screen in the hall (2026-12-15: the exhibits list - main.gd keeps them in `screens`): the screen's
# place, the game program behind it (exhibit.gd), its recorded loop, its sound and its panel.
#
# The hall carries two or three running games, so a screen is one of three things (owner's rule, 2026-12-15):
#   SOUND   nobody near: the loop's SOUND alone, from the screen's place (an arcade's noise as you walk), the
#           picture standing still where the film was left
#   FILM    the loop's film plays, its sound put in step with it: only for the few screens main.gd picks (near,
#           and in front of the visitor - a film costs the hall's frame rate: ten at once, even small, lost a
#           frame in ten). ALWAYS THE FILM, however near, until the visitor starts the game
#   LIVE    A on the screen's mark (main.gd sets `asked`; standing there starts nothing - walking round the room
#           would start them all): the real game is started, its first pictures take the film's place and the
#           pad is picked up. The pad put down (L3): the game is kept STOP_AFTER seconds, for A to pick it
#           straight up again, then closed - the film again
# A loop is Museum\loops\<game id>.ogv (record.bat); its sound is taken out of it into <game id>.ogg the first time
# (Ogg pages copied as they are), so it can play from a point in the room without the film being decoded.
# A screen without a loop is dark until woken - except one made `always_live` (the big wall with no film yet).
extends Node3D

const LightProbe := preload("res://light_probe.gd")

const Exhibit := preload("res://exhibit.gd")
const Look := preload("res://look.gd")
const Paths := preload("res://paths.gd")

const RawFilm := preload("res://raw_film.gd")
static var raw_films := true         # (tests: --x=videofilms - the .ogv even where there is a .film)
static var raw_dir := ""             # (tests: --x=testfilms - logs/testfilms' films before the museum's)

const STOP_AFTER := 5.0              # the pad put down: the game is kept this long, then closed

var game_id := ""
var title := ""
var year := ""
var w := 3.2                        # metres
var h := 2.4
var big := false                    # the wall: seats, the room's light, the floor's mirror
var film_at := 26.0                 # the film can play within this of the screen (the sound always does)
var asked := false                  # the visitor has asked for the game (A on its mark): main.gd picks the pad up when it is on
var idle := 0.0                     # seconds the game has been on with nobody playing it
var spot_off := 3.5                 # the mark where the pad is: this far in front
var spot_shared := false            # ... or at spot_at (set before setup): a corner's mark, shared by the two screens
var spot_at := Vector3.ZERO         # either side of it (main.gd: the one faced is played; owner 2026-12-20)
var spot_mark := true               # this screen draws its mark (of two sharing one: one of them)
var loudness := 1.0                 # its sound's level, the film's and the game's (the wall: 0.8 - owner: "so loud")
var zone := 0                       # the museum's part it belongs to (main.gd Zone): off - no game, no film, no sound - elsewhere
var off := false
var fade := 1.0                     # its sound's level while its part of the museum fades in or out (main.gd zone_k)
var cut_black := false              # the picture's black left to the wall (Headbangers Heaven on the white wall)
var deep := 0.08                    # its housing's depth behind the glass (a screen hung off a curved wall: back to the wall)
var res := "960x720"                # the game's picture, when it runs (the big wall: retro8's own size)
var cased := false                  # the overhaul's housing: a dark case round the glass, its caption on a strip under it

var exhibit: Exhibit
var material: ShaderMaterial
var film: Node                      # null: no loop - a VideoStreamPlayer, or a RawFilm (raw_film.gd: the game's own pixels)
var sound: AudioStreamPlayer3D      # the loop's sound, here in the room
var live := false                   # the game's own picture is on the screen
var always_live := false
var filming := false
var vault_r := 0.0                   # > 0: not a flat screen but a VAULT - the picture wrapped over a corridor's arch
var vault_len := 0.0                # (its top row at the west wall's foot, its bottom row at the east's; along z)
# ITS LIGHT ON THE ROOM: lamps before it, each the colour of its part of the picture (owner 2026-12-16: the screens
# should light the room, "emissive") - one for a small screen, 2 x 2 for a big one; LAMP_POWER per square metre
var lamps: Array[OmniLight3D] = []
var lamp_grid := Vector2i(1, 1)
var lamp_colour: Array[Color] = []  # ... each part's average, as light (read_light)
var lamp_now: Array[Color] = []
var lamp_energy := 0.0              # a lamp's strength for a white picture
const LAMP_POWER := 0.35
var lamp_boost := 1.0               # (set before setup: a room that wants its screens to light it more)
var dim := 1.0                      # (set before setup: a picture that is mostly white, turned down - glass and lamps)
var light_scale := 1.0              # (main.gd: down with the room's lamps)
var length := 0.0                   # the loop's, seconds
# VERSIONS (owner 2026-12-15: "choose a version with X on the pad"): one screen, several games - each its own
# program link and film, one of them the screen's at a time (setup_versions, next_version).
var versions: Array = []            # of [year, title, retro8's id] (+ its dim: a mostly white picture)
var version := 0
var exhibits: Array = []            # each version's link (one: the screen's own)
var loops_at := ""
var label: Label3D
var shown: Texture2D                # what the screen shows now (the mirror in the floor follows the wall's)


func setup(game: String, port: int, userdata: String, loops_dir: String, more := PackedStringArray()) -> void:
	game_id = game
	exhibit = Exhibit.new(game, port, userdata, "" if big else res, more)
	exhibit.more_pads = int(game == "laser_zone_c64_native")   # (its second gunner)
	exhibit.use_raw_look()   # (the CRT drawn by the museum - crt_look.gd)
	exhibit.asleep = true
	material = ShaderMaterial.new()
	material.shader = load("res://screen.gdshader") as Shader
	material.set_shader_parameter("picture", exhibit.picture)
	material.set_shader_parameter("cut_black", cut_black)
	shown = exhibit.picture
	if not big:
		# the screen's own light on the room (owner 2026-12-15: "more visually enticing"): a lamp before it in
		# its picture's colour (read_light), and the film a little brighter than a game being played
		lamp_grid = Vector2i(2, 2) if vault_r <= 0.0 and w >= 6.0 else Vector2i(1, 1)
		var area := w * h if vault_r <= 0.0 else vault_len * vault_r * 2.0
		lamp_energy = clampf(area * LAMP_POWER / float(lamp_grid.x * lamp_grid.y), 3.0, 7.0) * lamp_boost
		for gy in lamp_grid.y:
			for gx in lamp_grid.x:
				var o := OmniLight3D.new()
				if vault_r > 0.0:
					o.position = Vector3(0, vault_r * 0.45, 0)
					o.omni_range = vault_len
				else:
					o.position = Vector3((float(gx) + 0.5 - lamp_grid.x / 2.0) * w / lamp_grid.x,
						(lamp_grid.y / 2.0 - float(gy) - 0.5) * h / lamp_grid.y, 1.2 + 0.08 * w)
					o.omni_range = maxf(9.0, w * 1.9)
				o.omni_attenuation = 1.3
				o.light_specular = 0.0
				o.light_energy = 0.0
				add_child(o)
				lamps.append(o)
				lamp_colour.append(Color(0, 0, 0))
				lamp_now.append(Color(0, 0, 0))
	var mi := MeshInstance3D.new()
	if vault_r > 0.0:
		mi.mesh = _vault_mesh()
	else:
		var quad := QuadMesh.new()
		quad.size = Vector2(w, h)
		mi.mesh = quad
	mi.material_override = material
	add_child(mi)
	if cased and not cut_black and vault_r <= 0.0:
		# THE OVERHAUL: a case round the glass - satin black, a lip standing proud of the picture, the caption's strip
		# under it (a small screen), back to the wall it hangs on
		var case_mat := Look.paint(Color(0.035, 0.035, 0.04), 0.45)
		const B := 0.07                                    # the bezel's width
		var strip := 0.0 if big else 0.36                  # the caption's strip
		Look.box(self, Vector3(-w / 2.0 - B, -h / 2.0 - B - strip, -deep), Vector3(w / 2.0 + B, h / 2.0 + B, -0.004), case_mat)
		for side in [-1.0, 1.0]:                           # (the lip: 3 cm proud)
			Look.box(self, Vector3(side * w / 2.0, -h / 2.0 - B, -0.004), Vector3(side * (w / 2.0 + B), h / 2.0 + B, 0.03), case_mat)
			Look.box(self, Vector3(-w / 2.0, side * h / 2.0, -0.004), Vector3(w / 2.0, side * (h / 2.0 + B), 0.03), case_mat)
	elif not big and not cut_black and vault_r <= 0.0:   # a dark frame behind a hung screen
		var frame := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(w + 0.12, h + 0.12, 0.08)
		frame.mesh = box
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.04, 0.04, 0.045)
		m.roughness = 0.5
		frame.material_override = m
		frame.position = Vector3(0, 0, -0.05)
		add_child(frame)
	# the mark on the floor where the pad is
	var mark_at := Vector3(0, 0, spot_off)
	if spot_shared:
		mark_at = to_local(Vector3(spot_at.x, global_position.y, spot_at.z))
		mark_at.y = 0.0
	if spot_mark: _mark(mark_at)
	exhibits = [exhibit]
	loops_at = loops_dir
	_panel()
	_loop(loops_dir)


# THE MARK (GitHub #3, owner 2026-12-31: "Let's make that our interaction point instead of the black spot"): Llamasoft's
# sheep, as Space Giraffe and Gridrunner Revolution open with it, glowing on the floor, its head towards the screen (a
# corner's: towards the corner). Museum\art\marks\sheep.png (tools/museum/floor_mark.py); not there: the black disc.
func _mark(at: Vector3) -> void:
	var tex := Look.picture("art/marks/sheep.png")
	if tex != null:
		var sheep := MeshInstance3D.new()
		var flat := PlaneMesh.new()
		var across := 2.6 if big else 1.4
		flat.size = Vector2(across, across)
		sheep.mesh = flat
		var sm := StandardMaterial3D.new()
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.albedo_texture = tex
		sm.albedo_color = Color(0.8, 0.8, 0.8)
		sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		sheep.material_override = sm
		sheep.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sheep.position = Vector3(at.x, -position.y + 0.014, at.z)
		if spot_shared:
			var to := basis.inverse() * Vector3(signf(spot_at.x), 0, signf(spot_at.z))
			sheep.rotation.y = atan2(-to.x, -to.z)
		add_child(sheep)
		return
	var mark := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.1 if big else 0.55
	disc.bottom_radius = disc.top_radius
	disc.height = 0.02
	mark.mesh = disc
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.05, 0.05, 0.055)
	mm.roughness = 0.6
	mark.material_override = mm
	mark.position = Vector3(at.x, -position.y + 0.011, at.z)
	add_child(mark)
	if cased:   # (a brass ring let into the boards, dark rubber inside it)
		disc.height = 0.012
		mark.position.y = -position.y + 0.006
		mark.material_override = Look.paint(Color(0.78, 0.6, 0.3), 0.35, 1.0)
		var pad := MeshInstance3D.new()
		var inner := CylinderMesh.new()
		inner.top_radius = disc.top_radius - 0.035
		inner.bottom_radius = inner.top_radius
		inner.height = 0.014
		pad.mesh = inner
		pad.material_override = Look.paint(Color(0.045, 0.045, 0.05), 0.85)
		pad.position = Vector3(at.x, -position.y + 0.007, at.z)
		add_child(pad)


# A screen of several games: `list` of [year, title, id (, dim)], the first shown; their links on port, port + 1 ...
# - or the first on port, the others on more_port, more_port + 1 ... (a screen whose port + 1 is another's).
func setup_versions(list: Array, port: int, userdata_root: String, loops_dir: String, more_port := -1) -> void:
	versions = list
	year = list[0][0]
	title = list[0][1]
	dim = _dim_of(0)
	setup(list[0][2], port, userdata_root.path_join(list[0][2]), loops_dir)
	for k in range(1, list.size()):
		var e := Exhibit.new(list[k][2], (more_port + k - 1) if more_port >= 0 else port + k, userdata_root.path_join(list[k][2]), "" if big else res)
		e.more_pads = int(list[k][2] == "laser_zone_c64_native")
		e.use_raw_look()
		e.asleep = true
		exhibits.append(e)


# X on its mark: the next game. The one that was on is closed; the film and the panel change.
func next_version() -> void:
	if versions.size() < 2: return
	sleep()
	for n in [film, sound]:
		if n != null:
			remove_child(n)
			n.queue_free()
	film = null
	sound = null
	filming = false
	length = 0.0
	version = (version + 1) % versions.size()
	exhibit = exhibits[version]
	year = versions[version][0]
	title = versions[version][1]
	game_id = versions[version][2]
	dim = _dim_of(version)
	if label != null: label.text = _panel_text()
	_show(exhibit.picture)
	_loop(loops_at)


func _dim_of(k: int) -> float:
	return float(versions[k][3]) if versions[k].size() > 3 else 1.0


func _panel_text() -> String:
	var text := (year + "\n" if year != "" else "") + title
	if versions.size() > 1: text += "\n%d of %d" % [version + 1, versions.size()]
	return text


func close() -> void:
	for e in exhibits: e.close()


# The vault: half a cylinder seen from inside, its axis along z, the floor at y = 0. The picture's columns run
# along it (the left one at the far, -z end), its rows over it from the west wall's foot to the east's.
func _vault_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 48
	for i in N:
		var q: Array = []
		for k in [[i, -0.5], [i + 1, -0.5], [i + 1, 0.5], [i, 0.5]]:
			var a: float = PI * float(k[0]) / N
			q.append([Vector3(-vault_r * cos(a), vault_r * sin(a), k[1] * vault_len), Vector2(k[1] + 0.5, float(k[0]) / N)])
		for j in [0, 1, 2, 0, 2, 3]:
			st.set_uv(q[j][1])
			st.add_vertex(q[j][0])
	return st.commit()


# The panel beside the screen: the year and the title.
func _panel() -> void:
	if title == "" or vault_r > 0.0: return
	label = Label3D.new()
	label.text = _panel_text()
	label.font_size = 64 if big else 44   # (the wall's three lines - year, title, "1 of 6" - clear of the floor and its red line)
	label.pixel_size = 0.0025
	label.modulate = Color(0.1, 0.1, 0.11)
	label.outline_size = 0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.width = w / label.pixel_size
	label.shaded = true
	# under the screen's left corner, at reading height
	label.position = Vector3(-w / 2.0, -h / 2.0 - 0.12, 0.01)
	if cased and not cut_black:   # (pale, and its own light: on the case's strip - the big wall's on its red-washed wall)
		label.modulate = Color(0.86, 0.86, 0.84)
		label.shaded = false
		if not big: label.position = Vector3(-w / 2.0, -h / 2.0 - 0.1, 0.0)
	label.offset = Vector2(0, 0)
	add_child(label)


# A film of the game's own pixels (tools/museum/film_pack.py), its CRT drawn here; else the recorded video.
func _raw_loop(dir: String) -> bool:
	for d in [raw_dir, dir]:
		var at: String = d.path_join(game_id + ".film")
		if d == "" or not raw_films or not FileAccess.file_exists(at): continue
		var f = RawFilm.new()
		if not f.open(at):
			f.free()
			continue
		film = f
		add_child(film)
		filming = true
		_loop_sound(at + ".ogg")
		return true
	return false


func _loop(dir: String) -> void:
	if _raw_loop(dir): return
	var ogv := dir.path_join(game_id + ".ogv")
	if not FileAccess.file_exists(ogv): return
	var ogg := dir.path_join(game_id + ".ogg")
	if not FileAccess.file_exists(ogg) or FileAccess.get_modified_time(ogg) < FileAccess.get_modified_time(ogv):
		_sound_out_of(ogv, ogg)
	var stream := VideoStreamTheora.new()
	stream.file = Paths.small_of(ogv)   # (the Deck's copy: tools/museum/film_small.py THE HALL'S TOO; the sound the full film's)
	film = VideoStreamPlayer.new()
	film.stream = stream
	film.loop = true
	film.visible = false            # (its picture is the screen's, not a rectangle on the glass)
	film.volume_db = -80.0          # (its sound comes from `sound`, in the room)
	add_child(film)
	film.play()
	filming = true
	_loop_sound(ogg)


func _loop_sound(ogg: String) -> void:
	if FileAccess.file_exists(ogg):
		var s := AudioStreamOggVorbis.load_from_file(ogg)
		if s != null:
			s.loop = true
			length = s.get_length()
			sound = AudioStreamPlayer3D.new()
			sound.stream = s
			sound.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
			sound.unit_size = 14.0 if big else 4.0
			sound.max_distance = 70.0 if big else 30.0
			if Paths.phone: sound.max_distance = 45.0 if big else 16.0   # (each heard is a stream to decode: sixteen at once took 2 ms of its frame)
			sound.panning_strength = 1.4
			sound.bus = "Hall"         # (main.gd's: the hall's sound, shut behind the door during the way in)
			add_child(sound)
			sound.play()


# The film's sound into a file of its own: the Vorbis stream's Ogg pages, copied as they are.
func _sound_out_of(ogv: String, ogg: String) -> void:
	var d := FileAccess.get_file_as_bytes(ogv)
	var out := PackedByteArray()
	var serial := -1
	var i := 0
	while i + 27 <= d.size() and d.decode_u32(i) == 0x5367674F:
		var segs := d[i + 26]
		var n := 0
		for k in segs: n += d[i + 27 + k]
		var end := i + 27 + segs + n
		if end > d.size(): break
		var s := d.decode_u32(i + 14)
		if serial < 0 and n >= 7 and d[i + 27 + segs] == 1 and d.slice(i + 28 + segs, i + 34 + segs).get_string_from_ascii() == "vorbis":
			serial = s
		if s == serial: out.append_array(d.slice(i, end))
		i = end
	if out.size() == 0: return
	var f := FileAccess.open(ogg, FileAccess.WRITE)
	if f == null: return
	f.store_buffer(out)
	f.close()


func centre() -> Vector3:
	return global_position


func normal() -> Vector3:
	return global_transform.basis.z


# Where the visitor stands to play (on the floor).
func spot() -> Vector3:
	if spot_shared: return Vector3(spot_at.x, 0, spot_at.z)
	var p := global_position + normal() * spot_off
	return Vector3(p.x, 0, p.z)


func start_live() -> void:
	if exhibit.asleep: exhibit.wake()


# The visitor wants this game started.
func wants_waking() -> bool:
	return exhibit.asleep and (always_live or asked)


# Once a frame. `film_ok`: its film may play (main.gd's pick); `playing`: this game is being played; `may_wake`:
# the hall has a game to spare; `hush`: another game is being played.
# The picture's average colour, for the lamp (main.gd: one screen every few frames - reading a picture back from
# the graphics card takes a moment).
func read_light() -> void:
	if lamps.is_empty() or shown == null: return
	# (the graphics card shrinks the picture and it is read back without a wait: light_probe.gd; the old way - the
	# whole picture copied back, the frame stopped for it - only with no card to ask, or --x=oldlight)
	if not main_tries_oldlight() and LightProbe.read(self, shown): return
	if not main_tries_oldlight() and RenderingServer.get_rendering_device() != null: return   # (the probe just made: next turn)
	var img := shown.get_image()
	if img == null or img.is_empty(): return
	img.resize(16, 12, Image.INTERPOLATE_BILINEAR)
	var cw := 16 / lamp_grid.x
	var ch := 12 / lamp_grid.y
	for gy in lamp_grid.y:
		for gx in lamp_grid.x:
			var sum := Color(0, 0, 0)
			for y in range(gy * ch, (gy + 1) * ch):
				for x in range(gx * cw, (gx + 1) * cw):
					var c := img.get_pixel(x, y)
					sum += Color(pow(c.r, 2.2), pow(c.g, 2.2), pow(c.b, 2.2))
			lamp_colour[gy * lamp_grid.x + gx] = sum / float(cw * ch)


# The colours from light_probe.gd: w x h of the picture's light, each the average of its part.
func light_read(cols: PackedColorArray, w: int, h: int) -> void:
	if lamp_colour.size() < lamp_grid.x * lamp_grid.y: return
	var cw := w / lamp_grid.x
	var ch := h / lamp_grid.y
	for gy in lamp_grid.y:
		for gx in lamp_grid.x:
			var sum := Color(0, 0, 0)
			for y in range(gy * ch, (gy + 1) * ch):
				for x in range(gx * cw, (gx + 1) * cw):
					sum += cols[y * w + x]
			lamp_colour[gy * lamp_grid.x + gx] = sum / float(cw * ch)


static var _oldlight := -1
func main_tries_oldlight() -> bool:
	if _oldlight < 0: _oldlight = 1 if "--x=" in " ".join(OS.get_cmdline_user_args()) and "oldlight" in " ".join(OS.get_cmdline_user_args()) else 0
	return _oldlight == 1


func _light(delta: float) -> void:
	for i in lamps.size():
		lamp_now[i] = lamp_now[i].lerp(lamp_colour[i], minf(1.0, delta * 1.5))
		var c := lamp_now[i]
		var peak := maxf(c.r, maxf(c.g, c.b))
		if peak < 0.002:
			lamps[i].light_energy = 0.0
		else:
			# (a dark picture still gives a little of its colour: the square root)
			lamps[i].light_color = c / peak
			lamps[i].light_energy = sqrt(peak) * lamp_energy * light_scale * dim
	material.set_shader_parameter("gain", (1.5 if live else 2.1) * dim)


func upkeep(delta: float, film_ok: bool, playing: bool, may_wake: bool, hush: bool) -> void:
	if off:   # (back in its part of the museum: its sound again, in step with the film)
		off = false
		if sound != null:
			sound.stream_paused = false
			if film != null and length > 1.0: sound.seek(fposmod(film.stream_position, length))
	_light(delta)
	if exhibit.asleep:
		if wants_waking() and may_wake: exhibit.wake()
	elif not live:
		if exhibit.taken > 6:   # (the game is up: its picture for the film's)
			live = true
			idle = 0.0
			if film != null: film.paused = true
			filming = false
			if sound != null: sound.stream_paused = true
			_show(exhibit.picture)
	else:
		idle = 0.0 if playing or always_live else idle + delta
		if idle > STOP_AFTER: sleep()
	if live or film == null:
		if not live and exhibit.asleep and film == null: _show(exhibit.picture)
		return
	# the film: only while main.gd says so (and its first pictures, for a still to stand there); the sound is put
	# in step with it (moving the sound's place costs nothing, moving a film's means decoding up to a second of it)
	var want: bool = film_ok or big or film.stream_position < 0.4
	if want != filming:
		filming = want
		film.paused = not want
		if want and sound != null: sound.seek(fposmod(film.stream_position, maxf(0.1, length)))
	if filming:
		var tex: Texture2D = film.get_video_texture()
		if tex != null: _show(tex)
		if sound != null and length > 1.0:
			var off: float = fposmod(film.stream_position - sound.get_playback_position() + length / 2.0, length) - length / 2.0
			if absf(off) > 0.25: sound.seek(fposmod(film.stream_position, length))
	if sound != null:
		sound.volume_db = (-9.0 if hush else 0.0) + linear_to_db(loudness) + linear_to_db(maxf(fade, 0.0001))
		# (too far to be heard at all: at rest - Godot decodes it all the same)
		var eye := get_viewport().get_camera_3d()
		var far: bool = eye != null and eye.global_position.distance_to(sound.global_position) > sound.max_distance + (0.5 if sound.stream_paused else 1.5)
		if far != sound.stream_paused:
			sound.stream_paused = far
			if not far and length > 1.0: sound.seek(fposmod(film.stream_position, length))


# The visitor is in another part of the museum (main.gd zones, owner 2026-12-16): the game closed, the film and its
# sound stopped. upkeep turns them on again.
func switch_off() -> void:
	if off: return
	sleep()
	off = true
	if sound != null: sound.stream_paused = true


func sleep() -> void:
	asked = false
	idle = 0.0
	exhibit.sleep()
	live = false
	if sound != null:
		sound.stream_paused = false
	if film != null:
		filming = false             # (upkeep starts it again, in step)
		film.paused = true


func _show(tex: Texture2D) -> void:
	if tex == shown: return
	shown = tex
	material.set_shader_parameter("picture", tex)


func state_text() -> String:
	if off: return "off"
	return "its game" if live else "the game starting" if not exhibit.asleep else "dark" if film == null else "the film" if filming else "its sound"
