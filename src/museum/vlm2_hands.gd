extends RefCounted
# VLM-2'S TRIGGERS, wherever the museum has it (owner 2026-12-30): RT holds the effect, LT freezes the stick - vlm2.exe's
# own (vlm2_menu.cpp), its pad here the panel's (zone_panel.gd), the strip's (theatre_strip.gd) or the visitor's. It says
# in its state's last word what is on (vlm2_main.cpp: 1 held, 2 frozen); step() puts that on the screen as it changes.
# Put to sleep (the visitor gone) it starts again with neither.

const KEY_FREEZE := KEY_Q            # (E is the museum's own)
const KEY_HOLD := KEY_H
const ROWS := "{LT:Q} Freeze the stick\n{RT:H} Hold the effect"
const LINE := "{LT:Q} Freeze      {RT:H} Hold"

var was := -1


# 1 held, 2 frozen; -1: not known (asleep, not started yet).
static func on(e: Object) -> int:
	if e == null or e.asleep: return -1
	var s: PackedByteArray = e.state   # (in depth its slices come first)
	if s.size() < 20 or s.slice(-20, -16).get_string_from_ascii() != "VLM2": return -1
	return s.decode_s32(s.size() - 4)


# The triggers' two axes for its pad: pad d's (-1: none) and the keys.
static func axes(d: int) -> Array:
	var lt := maxf(Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT) if d >= 0 else 0.0, float(Input.is_key_pressed(KEY_FREEZE)))
	var rt := maxf(Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT) if d >= 0 else 0.0, float(Input.is_key_pressed(KEY_HOLD)))
	return [int(clampf(lt, 0.0, 1.0) * 32767.0), int(clampf(rt, 0.0, 1.0) * 32767.0)]


func step(main: Node, e: Object, host: Node) -> void:   # (host: whose panel - up, the words go in its foot)
	var now := on(e)
	if now >= 0 and was >= 0 and now != was:
		var s := "VLM-2: the stick frozen" if now & 2 else "VLM-2: the stick free"
		if (now ^ was) & 1: s = "VLM-2: holding this effect" if now & 1 else "VLM-2: the effect let go"
		if host.synth and host.panel.shown: host.panel._say(s)
		else: main._say(s, 2.5)
	was = now
