# The museum's recorder (2026-12-15): one game played here through the exhibit link, its picture (the CRT look in it)
# and its sound written as a video by Godot's own movie writer - the loops the hall's sleeping screens show.
#
#   record.bat <game id>     ->  Museum\loops\<game id>.ogv   (Esc ends it; the pad plays, or the keyboard:
#                                 arrows, Space / Z = fire, Enter = Start)
#
# Start and end on the game's title screen: the hall swaps a loop for the real game at the loop's end, and the real
# game starts on its title. Godot runs this at 60 pictures a second (--fixed-fps 60): the game is told its display
# is a 60 Hz one. Tests: -- --game=<id> --frames=N [--auto] [--userdata=dir].
#
# Another program than retro8 (2026-12-16; the Tempest Zone's logo, room4.gd): --program=<its name in build\>
# --args=<its arguments, | between them> --mode=N (the link's mode: T2K 1 Original, 2 Remaster) --skip=N (the game's
# first N frames run before filming starts: nothing filmed) --still (no pad, no keys: the game left alone).
# --hold=left|right (2026-12-18, the Sheep in Space vault: "just travel forwards and shoot, that way it's all going one
# direction"): the game played by itself - fire tapped all the time (it starts the game too), that way held.
#   Godot --path src\museum res://record.tscn --write-movie Museum\loops\t2k_logo.ogv --fixed-fps 60 -- --game=t2k_logo
#     --program=tempest/t2k.exe --args=--winsize=2016x864 --mode=2 --skip=12 --hz=144 --frames=584 --still
# A Steam game with our museum helper (2026-12-17, Tempest 4000's sign): --steam=<app id> --port-file=<where its helper
# looks> (room4.gd's T4K lines; Steam running, the helper beside the game - a museum walk past its station puts it).
# --hz=N: the game is told the display runs at N a second while filming - a program paced by the ticks (t2k.exe)
# then runs at 60 / N of its speed in the 60 a second film (T2K's title: 250 passes of its loop; one a frame in our
# emulator, ~10 s on a real Jaguar by the owner's memory - 144 gives that).
extends Control

const Exhibit := preload("res://exhibit.gd")

var game := "gridrunner_vic20_native"
var userdata := ""
var frames_max := -1
var auto := false
var program := ""
var program_args := PackedStringArray()
var mode := 0
var skip := 0
var still := false
var steam_app := ""                 # --steam=<app id> --port-file=<path>: a Steam game with our helper (T4K's logo)
var port_file := ""
var hold := ""                       # --hold=left|right: flown that way by itself, firing
var fire_held := false              # --fire-held: with --hold, fire kept down, not tapped (the light synthesizers)
var ticks := 0
var hz := 60.0                      # the refresh rate the game is told while filming (t2k.exe: its clock is the ticks)
var exhibit
var playback: AudioStreamGeneratorPlayback
var count := 0
var t_start := 0
var step_us := 0
var due := 0
var sound_lost := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--game="): game = a.substr(7)
		elif a.begins_with("--userdata="): userdata = a.substr(11)
		elif a.begins_with("--frames="): frames_max = int(a.substr(9))
		elif a == "--auto": auto = true
		elif a.begins_with("--program="): program = a.substr(10)
		elif a.begins_with("--args="): program_args = a.substr(7).split("|")
		elif a.begins_with("--mode="): mode = int(a.substr(7))
		elif a.begins_with("--skip="): skip = int(a.substr(7))
		elif a == "--still": still = true
		elif a.begins_with("--hold="): hold = a.substr(7)
		elif a == "--fire-held": fire_held = true
		elif a.begins_with("--hz="): hz = float(a.substr(5))
		elif a.begins_with("--steam="): steam_app = a.substr(8)
		elif a.begins_with("--port-file="): port_file = a.substr(12)
	var root := ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
	if userdata == "": userdata = root.path_join("userdata/museum/record")
	var size := get_viewport().get_visible_rect().size
	exhibit = Exhibit.new(game, 47820, userdata.path_join(game), "%dx%d" % [int(size.x), int(size.y)])
	exhibit.send_sound = true
	exhibit.program = program
	exhibit.program_args = program_args
	exhibit.want_sub = mode
	exhibit.steam_app = steam_app
	exhibit.port_file = port_file
	exhibit.start_process()
	var view := TextureRect.new()
	view.texture = exhibit.picture
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(view)
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = 48000.0
	gen.buffer_length = 1.0
	var player := AudioStreamPlayer.new()
	player.stream = gen
	add_child(player)
	player.play()
	playback = player.get_stream_playback()
	# the game's first picture before the film's first frame (nothing is filmed while this waits)
	var until := Time.get_ticks_msec() + 20000
	while exhibit.pic_w == 0 and Time.get_ticks_msec() < until:
		_step(20000)
	for i in skip: _step(20000, 60.0)   # (--skip: the game's first frames at its own pace, not filmed)
	exhibit.sound.clear()
	# two film frames of silence ahead of the game's sound: it comes in the game's frames (50 a second for a PAL
	# game), the film takes it in its own (60) - with nothing in hand the film ran dry and the sound broke up
	var lead := PackedVector2Array()
	lead.resize(1600)
	playback.push_buffer(lead)
	t_start = Time.get_ticks_msec()


func _pad() -> Array:
	var buttons := 0
	var axes := [0, 0, 0, 0, 0, 0]
	if still: return [buttons, axes]
	if hold != "":
		ticks += 1
		if fire_held or (ticks / 5) % 2 == 0: buttons |= 1 << JOY_BUTTON_A
		if ticks > 150: buttons |= 1 << (JOY_BUTTON_DPAD_LEFT if hold == "left" else JOY_BUTTON_DPAD_RIGHT)
		return [buttons, axes]
	var pads := Input.get_connected_joypads()
	if pads.size() > 0 and not auto:
		var d: int = pads[0]
		for b in 15:
			if Input.is_joy_button_pressed(d, b): buttons |= 1 << b
		for a in 6:
			axes[a] = int(clampf(Input.get_joy_axis(d, a), -1.0, 1.0) * 32767.0)
	if Input.is_key_pressed(KEY_UP): buttons |= 1 << JOY_BUTTON_DPAD_UP
	if Input.is_key_pressed(KEY_DOWN): buttons |= 1 << JOY_BUTTON_DPAD_DOWN
	if Input.is_key_pressed(KEY_LEFT): buttons |= 1 << JOY_BUTTON_DPAD_LEFT
	if Input.is_key_pressed(KEY_RIGHT): buttons |= 1 << JOY_BUTTON_DPAD_RIGHT
	if Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_Z): buttons |= 1 << JOY_BUTTON_A
	if Input.is_key_pressed(KEY_ENTER): buttons |= 1 << JOY_BUTTON_START
	if auto:   # (tests: fire tapped alone to start - up / down on a title can be its level choice - then left and
		# right with it)
		if (count / 20) % 2 == 0: buttons |= 1 << JOY_BUTTON_A
		if count > 240: buttons |= 1 << (JOY_BUTTON_DPAD_LEFT if (count / 70) % 2 == 0 else JOY_BUTTON_DPAD_RIGHT)
	return [buttons, axes]


func _step(wait_usec: int, tick_hz := -1.0) -> void:
	exhibit.poll()
	var pad := _pad()
	exhibit.send_tick(pad[0], pad[1], true, hz if tick_hz < 0.0 else tick_hz)
	exhibit.receive(wait_usec)


func _process(_delta: float) -> void:
	# played by hand: no faster than the film runs (the movie writer itself goes as fast as it can)
	var t0 := Time.get_ticks_usec()
	if not auto and hold == "":
		if due == 0 or t0 > due + 200000: due = t0
		while Time.get_ticks_usec() < due: OS.delay_usec(200)
		due += 16667
		t0 = Time.get_ticks_usec()
	_step(14000)
	step_us += Time.get_ticks_usec() - t0
	# the sound that came with the picture, into Godot's mixer (and so into the film)
	var s: PackedByteArray = exhibit.sound
	var n := s.size() / 4
	if n > 0 and playback != null:
		var frames := PackedVector2Array()
		frames.resize(n)
		for i in n:
			frames[i] = Vector2(s.decode_s16(i * 4) / 32768.0, s.decode_s16(i * 4 + 2) / 32768.0)
		if not playback.push_buffer(frames): sound_lost += 1
		s.clear()
	count += 1
	if Input.is_key_pressed(KEY_ESCAPE) or (frames_max > 0 and count >= frames_max):
		print("recorded %d frames in %.1f s (%.0f a second)" % [count, (Time.get_ticks_msec() - t_start) / 1000.0, count * 1000.0 / maxf(1.0, Time.get_ticks_msec() - t_start)])
		print("the sound: ran dry %d times, %d pieces not taken" % [playback.get_skips(), sound_lost])
		print("the link: %.2f ms a frame   %s" % [step_us / 1000.0 / count, exhibit.stats_text()])
		exhibit.close()
		get_tree().quit()
