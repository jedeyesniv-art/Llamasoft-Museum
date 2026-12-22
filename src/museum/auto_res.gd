# auto_res.gd - THE 3D PICTURE MADE SMALLER WHEN FRAMES RUN LATE (owner 2026-12-22, a fast PC under 120 at 4K; weaker
# ones to play it too). The menu's "Automatic resolution": from the visitor's own 3D resolution down in tens of a per
# cent to LEAST, and back up when there is room. The games' screens and the menus' text are not part of it.
#   DOWN  frames late (LATE of them in the last second - or all of them a little: their eased time over SLOW of a
#         frame, as on a variable-rate screen, where a frame of 9 ms is shown at 9 and none is missed) while the graphics card is the busy part - its time over
#         BUSY of a frame. Late frames with the card idle (a program starting, a film) change nothing: fewer pixels
#         would not help them. The card's time alone is not enough either: a card with little to do slows its clock,
#         and then looks busy.
#   UP    no late frame for `hold` seconds, and the next size's time (guessed from this one's) under ROOM of a frame.
#         Down again soon after going up: hold doubles (to HOLD_MOST), so it does not go to and fro.
# TENS ONLY: a size whose sides are not whole at the screen's shape (77% of 4K) makes Godot build its volumetric haze
# again - the picture jumps for half a second. Tens are whole at every usual screen (measured: --x=scaletest,scaleflash).
# FSR 1 (or FSR 2 if the visitor chose it): at one size FSR 2 costs 0.7 - 0.9 ms more at 4K, and turning it on or off
# stops the picture for 140 ms, so it is never switched to here.
extends RefCounted

const LEAST := 60
const LATE := 3
const BUSY := 0.62
const SLOW := 1.05
const ROOM := 0.66
const HOLD_LEAST := 3.0
const HOLD_MOST := 48.0

var on := false
var most := 100                       # the visitor's own 3D resolution, %
var now := 100
var hold := HOLD_LEAST
var _t := 0                           # usec, the frame before
var _gpu := 0.0                       # the card's ms, eased
var _ms := 0.0                        # the frames' time, eased
var _late: Array[float] = []          # when the last late frames were (s)
var _changed := 0.0
var _went_up := -100.0


# The settings anew: from the top.
func reset(on_: bool, most_: int, vp: Viewport) -> void:
	on = on_
	most = most_
	now = most_
	hold = HOLD_LEAST
	_late.clear()
	_changed = Time.get_ticks_usec() / 1e6
	vp.scaling_3d_scale = most / 100.0


# How the card's time goes with the size (measured at 4K: 4.7 ms at 100%, 3.5 at 80, 2.9 at 70).
static func _guess(ms: float, from: int, to: int) -> float:
	return ms * (0.25 + 0.75 * float(to * to) / float(from * from))


# Once a frame; hz: the rate to hold.
func step(vp: Viewport, hz: float) -> void:
	var u := Time.get_ticks_usec()
	var ms := (u - _t) / 1000.0
	_t = u
	if not on or ms > 1000.0: return
	var s := u / 1e6
	var frame := 1000.0 / hz
	_gpu = lerpf(_gpu, RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()), 0.1)
	if ms > frame * 1.4 and ms < 60.0 and s - _changed > 0.3: _late.append(s)   # (not a long stop: something loading; not the change's own)
	if ms < 60.0: _ms = lerpf(_ms, ms, 0.03)
	var slow := _ms > frame * SLOW and s - _changed > 0.6
	while not _late.is_empty() and s - _late[0] > 1.0: _late.pop_front()
	if (slow or _late.size() >= LATE) and _gpu > frame * BUSY and now > LEAST:
		if s - _went_up < 10.0:
			hold = minf(hold * 2.0, HOLD_MOST)
			_went_up = -100.0   # (once for each time up, however far down it goes)
		_size(vp, maxi(LEAST, int(ceil(now / 10.0)) * 10 - 10), s)
	elif now < most and _late.is_empty() and not slow and s - _changed > hold:
		var up := mini(most, now + 10)
		if _guess(_gpu, now, up) < frame * ROOM:
			_went_up = s
			_size(vp, up, s)
		else: _changed = s - hold + 0.5   # (looked at again in half a second)


func _size(vp: Viewport, to: int, s: float) -> void:
	print("auto resolution: %d%% -> %d%% at %.1f s (the card %.1f ms)" % [now, to, s, _gpu])
	_gpu = _guess(_gpu, now, to)
	now = to
	vp.scaling_3d_scale = to / 100.0
	_late.clear()
	_changed = s
