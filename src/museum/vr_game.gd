# A VR GAME IN A ROOM OF THE MUSEUM (2026-12-17; from spike 5, vr_stand.gd): Minotaur Arcade Volume 1's VR mode -
# Goat Up VR (B on its game select) or Gridrunner 2018 (A) - with THE MUSEUM AS ITS HEADSET: our openvr_api.dll
# beside the museum's copy of the game (src/vrexhibit; tools/vrexhibit/prepare.py makes the copy, Museum\vr\
# minotaur_arcade) is told each frame that the head is the visitor's eye, seen from the game's place in the room
# (`game_space`: the game's origin, its turn, its size), with the museum camera's field of view. The eye picture it
# draws is the game's world as seen from where the visitor stands; a VOLUME in the room (the caller's mesh) shows it
# by place on the screen - a piece of the game's space standing in the room, right from every side.
# Found 2026-12-17: Goat Up follows the head's height too (the spike's note said not - its pictures were the menu's);
# its tower is ~2.9 m across at size 1, its foot ~3.1 m under the game's floor. The game select: the pad reaches the
# game only while the tick says "played" - the pick is sent so, a press a second from its first picture.
# One process per room's use; off: the link dropped (the game closes itself).
# kind "txk" (2026-12-17): TxK's 2015 VR demo instead - the museum's copy made by Frogacuda's TxKLauncher (its VR
# mode writes TxK-Stereo-Capture.exe before it looks for a headset: tools/vrexhibit/prepare.py txk), run alone on its
# bridge's simulated headset; our TxK helper (src/tempest/txkpc, TXKPC_EXHIBIT) gives it the museum's head and field of
# view and sends its left eye's picture. No game select to press.
# kind "moose" (2026-12-17, owner: "I forgot Moose Life and I believe that does have VR"): Moose Life (the same
# engine as Polybius: OpenVR 1.8's interfaces, Polybius's launcher dialog) - the 1.8 stand-in beside the museum's
# copy (tools/vrexhibit/prepare.py moose_life) presses its launcher's "VR Mode" itself. No game select to press.
extends RefCounted

const Exhibit := preload("res://exhibit.gd")
const PICK_FROM := 2.0              # the game select's button: pressed every second from this long after the first picture
const PICK_TILL := 14.0             # ... until this long
const SHADER := """shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never%s;   // (by place on the screen: either face shows the same)
uniform sampler2D eye : source_color, filter_linear;
uniform float see_through = 0.0;
uniform float lit = 0.0;
void fragment() {
	vec3 c = texture(eye, SCREEN_UV).rgb * lit;
	ALBEDO = c;
	ALPHA = mix(1.0, clamp(max(c.r, max(c.g, c.b)) * 6.0, 0.0, 1.0), see_through) * step(0.001, lit);
}
"""

var main: Node
var root := ""
var exhibit: Exhibit
var pick := 1                       # the game select's button (SDL's: 1 B = Goat Up, 0 A = Gridrunner; -1 none)
var kind := "minotaur"              # "minotaur": Minotaur Arcade's VR; "txk": TxK's VR demo; "moose": Moose Life
var title := ""
var mat := ShaderMaterial.new()
var game_space := Transform3D()     # the game's space in the room (a game metre -> room metres)
var on := false
var played := false                 # the visitor's hands on it
var pics_at := -1.0                 # when its first picture came (s)
var note := ""
var view := PackedByteArray()
var view_seq := 0
var lit := 0.0
var fade := 1.0                     # its light (the room's fade)
var retry_at := 0.0                 # (gone by itself: not started again before this)
var looking := false                # paused to look round it (owner 2026-12-17): the visitor's pad not the game's
var tap_bit := -1                   # a button pressed for the game for a moment (the pause / resume)
var tap_until := 0.0

# Each game's own pause (SDL's buttons): Minotaur Arcade's / Moose Life's engine Y ("PRESS 'Y' FOR PAUSE" - a
# headset's pause events it ignores: tried 2026-12-17), TxK's Start.
func _pause_button() -> int:
	return 6 if kind == "txk" else 3


# L3 in play: the game's own pause pressed, the pad then the visitor's (walk round its world - the head still follows);
# A: pressed again, played from where the visitor now stands.
func pause_to_look() -> void:
	if looking: return
	looking = true
	_tap(_pause_button())


func resume() -> void:
	if not looking: return
	looking = false
	_tap(_pause_button())


func _tap(bit: int) -> void:
	tap_bit = bit
	tap_until = Time.get_ticks_msec() / 1000.0 + 0.15


# over_all: the game's picture over everything of the room's (no depth test) - else hidden by what is nearer.
func _init(main_: Node, id: String, port: int, ud: String, pick_button: int, over_all: bool, kind_ := "minotaur") -> void:
	main = main_
	pick = pick_button
	kind = kind_
	title = {"txk": "TxK (PC VR beta)", "moose": "Moose Life VR"}.get(kind, "Goat Up VR" if pick == 1 else "Gridrunner (2018) VR")
	root = ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
	exhibit = Exhibit.new(id, port, ud)
	exhibit.asleep = true
	exhibit.start_fn = _start
	var sh := Shader.new()
	sh.code = SHADER % (", depth_test_disabled" if over_all else "")
	mat.shader = sh
	mat.render_priority = 100 if over_all else 10
	view.resize(56)
	if not FileAccess.file_exists(_dir().path_join(_exe())):
		note = "no copy of the game: python -I tools/vrexhibit/prepare.py " + {"txk": "txk", "moose": "moose_life"}.get(kind, "minotaur_arcade")
	elif kind == "txk" and not FileAccess.file_exists(root.path_join("build/tempest/txkpc/xinput1_3.dll")):
		note = "build its helper: tools\\tempest\\build_txkpc_helper.bat"


func _dir() -> String:
	return root.path_join({"txk": "Museum/vr/txk/txk_pc/Game", "moose": "Museum/vr/moose_life"}.get(kind, "Museum/vr/minotaur_arcade"))


func _exe() -> String:
	return {"txk": "TxK-Stereo-Capture.exe", "moose": "MooselifeGL.exe"}.get(kind, "MinotaurArcade.exe")


func ready() -> bool:
	return note == ""


# The copy started in its own folder, the museum in its environment (the eye picture the museum's window's shape).
func _start() -> void:
	if note != "": return
	var cam: Camera3D = main.camera
	var size: Vector2 = main.get_viewport().get_visible_rect().size
	var w := 1920
	var eye := Vector2i(w, int(round(w * size.y / maxf(1.0, size.x) / 2.0)) * 2)
	var dir := _dir().replace("/", "\\")
	DirAccess.make_dir_recursive_absolute(exhibit.userdata)
	if kind == "txk":
		var helper := root.path_join("build/tempest/txkpc/xinput1_3.dll")   # (our newest helper beside the game)
		if FileAccess.get_md5(helper) != FileAccess.get_md5(_dir().path_join("xinput1_3.dll")):
			DirAccess.copy_absolute(helper, _dir().path_join("xinput1_3.dll"))
		OS.set_environment("TXKPC_EXHIBIT", str(exhibit.port))
		OS.set_environment("TXKPC_VIEW", "%d,%d,%.3f" % [eye.x, eye.y, cam.fov])
		OS.set_environment("TXK_CAPTURE_EYE_SIZE", "%dx%d" % [eye.x, eye.y])
		OS.create_process("cmd.exe", PackedStringArray(["/c", "start", "", "/d", dir, dir.path_join(_exe())]))
		pics_at = -1.0
		return
	OS.set_environment("BLC_VR_EXHIBIT", str(exhibit.port))
	OS.set_environment("BLC_VR_VIEW", "%d,%d,%.3f" % [eye.x, eye.y, cam.fov])
	OS.set_environment("BLC_VR_LOG", exhibit.userdata.path_join("vrexhibit.log").replace("/", "\\"))
	OS.set_environment("BLC_VR_HIDE", "1")
	OS.set_environment("BLC_VR_FLAT", "0")
	OS.create_process("cmd.exe", PackedStringArray(["/c", "start", "", "/d", dir, dir.path_join(_exe())]))
	pics_at = -1.0


# Each frame: on / off, the head sent, the pad (played: the visitor's; before that the game select's press), the picture.
func update(delta: float, want: bool, pad: Array) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var should := want and note == "" and now >= retry_at
	if should and exhibit.asleep:
		on = true
		exhibit.wake()
	elif not should and not exhibit.asleep:
		on = false
		played = false
		exhibit.sleep()   # (the link gone: the game closes itself)
	lit = move_toward(lit, 1.0 if on and exhibit.taken > 0 else 0.0, delta / 0.8)
	mat.set_shader_parameter("lit", lit * fade)
	if exhibit.asleep: return
	exhibit.poll()
	if exhibit.lost:   # (it went by itself: tried again in a while)
		exhibit.lost = false
		exhibit.sleep()
		on = false
		played = false
		retry_at = now + 10.0
		return
	if not exhibit.connected: return
	if exhibit.taken > 0 and pics_at < 0.0: pics_at = now
	var live := played and not looking and now > tap_until + 0.2   # (the press that resumed not seen as the game's A)
	var buttons: int = pad[0] if live else 0
	var axes: Array = pad[1] if live else [0, 0, 0, 0, 0, 0]
	var pressing := false
	if tap_bit >= 0 and now < tap_until: buttons |= 1 << tap_bit
	if pick >= 0 and pics_at >= 0.0 and now - pics_at > PICK_FROM and now - pics_at < PICK_TILL and fmod(now - pics_at, 1.0) < 0.25:
		buttons |= 1 << pick
		pressing = true
	exhibit.send_tick(buttons & ~(1 << 7), axes, played or pressing, maxf(60.0, DisplayServer.screen_get_refresh_rate()))
	# the head: the visitor's eye in the game's space
	var cam: Camera3D = main.camera
	var head := game_space.affine_inverse() * cam.global_transform
	var b := head.basis.orthonormalized()
	view_seq += 1
	view.encode_u32(0, 0x57454956)   # "VIEW"
	view.encode_u32(4, view_seq)
	var rows := [b.x.x, b.y.x, b.z.x, head.origin.x, b.x.y, b.y.y, b.z.y, head.origin.y, b.x.z, b.y.z, b.z.z, head.origin.z]
	for i in 12: view.encode_float(8 + i * 4, rows[i])
	exhibit.tcp.put_data(view)
	exhibit.receive(0)
	if exhibit.taken > 0: mat.set_shader_parameter("eye", exhibit.picture)


func close() -> void:
	exhibit.close()


func state_text() -> String:
	if note != "": return "%s: %s" % [title, note]
	if exhibit.asleep: return "%s: off" % title
	return "%s: %s, %d pictures%s" % [title, "linked" if exhibit.connected else "starting", exhibit.taken, " (played)" if played else ""]
