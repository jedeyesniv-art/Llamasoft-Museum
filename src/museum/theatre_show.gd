# THE LIGHTSHOW IN THE HOLODECK (owner 2026-12-29: "Can we make lightshow mode work here as well?"): the Lightsynth
# Collection's director (src/lightsynth/ls_show.cpp - its rules, its ways from one synth to the next, its effects), with
# the museum as the mixer. One synth on air, the next started in time to be warm; its time up, it goes at a moment of
# the music's: a drop bursts or irises in, a breakdown is a duet (the drop ends it), a phrase one of the quick ways, no
# moment for a while: a crossfade. theatre_mix.gd draws it.
# The room (room8.gd) gives: can(i) - may this synth be in the show; ready(i) - its picture is fit to be seen; on_air(i).
# It keeps `air`, `next` and `old` awake (-1: none).
#   play(delta, stick, lt, rt)   the visitor's hands: the size (left: smaller, a kaleidoscope), the glow / the trails;
#                                the jolts and the pulses, on the beat
#   hold()                       this one stays; again: on to the next at the next beat
extends RefCounted

const Ear := preload("res://theatre_ear.gd")
enum Way { NONE, FADE_IN, CROSSFADE, CUT, BURST, WIPE, LIGHTEN, DUET }
const WAY_NAMES := ["", "fade in", "crossfade", "cut", "burst", "wipe", "lighten", "duet"]
const WIPES := 8                        # (theatre_mix.gd: left, right, down, up, diagonal, iris, doors, shutters)
const IRIS := 5
const DUET_IN := 2.5
const DUET_MIN := 8.0
const DUET_MAX := 20.0
const WARMUP := 13.0                    # the next one started this long before it is due (Trip-A-Tron and the C64 take ~8)
const LATE := 45.0                      # not ready by then: out of its turn
const TIMES := [20, 40, 60, 120]

var on := false
var seconds := 40
var air := -1
var next := -1
var old := -1
var can: Callable
var ready: Callable
var on_air: Callable
var way := Way.NONE
var way_t := 0.0
var way_len := 0.0
var wipe := 0
var added := true                       # the duet: the two added, or the brighter of them
var duet_out := -1.0
var duet_out_len := 2.5
var held := false
var moving := false                     # let go: on to the next
var frozen := false
var size := 0.0
var glow := 0.0
var pulse := 0.0
var jitter := 0.0
var env := 0.0                          # the light pulse, 1 .. 0
var shake := Vector2.ZERO
var time := 0.0
var forced := -1                        # (tests: every change this way)
var _shake_dir := Vector2.ZERO
var _shake_env := 0.0
var _rt_down := false
var _on := 0.0
var _wait := 0.0
var _late := 0.0
var _bag: Array[int] = []
var _fails := {}
var _count := 0


# first: the one on the screen now (it starts the show), or -1.
func begin(count: int, first: int) -> void:
	on = true
	_count = count
	air = first
	next = -1
	old = -1
	way = Way.NONE
	_on = 0.0
	_wait = 0.0
	held = false
	moving = false
	frozen = false
	_bag.clear()
	_fails.clear()


func end() -> void:
	on = false
	air = -1
	next = -1
	old = -1
	way = Way.NONE
	for k in ["size", "glow", "pulse", "jitter", "env", "_shake_env"]: set(k, 0.0)


func awake(i: int) -> bool:
	return on and (i == air or i == next or i == old)


func _pick() -> int:
	var ok: Array[int] = []
	for i in _count:
		if i != air and i != old and int(_fails.get(i, 0)) < 2 and can.call(i): ok.append(i)
	if ok.is_empty(): return -1
	_bag.assign(_bag.filter(func(i: int) -> bool: return i in ok))
	if _bag.is_empty():
		_bag = ok
		_bag.shuffle()
	return _bag.pop_back()


# The visitor's own choice for the next one (the strip).
func call_up(i: int) -> void:
	if old >= 0 or i == air or not can.call(i): return   # (two at once, never three)
	next = i
	_late = 0.0


func hold() -> void:
	if held:
		held = false
		moving = true
		_wait = 0.0
	else:
		held = true
		moving = false


func _take(w: int, length: float, why: String) -> void:
	if forced >= 0 and w != Way.FADE_IN:
		w = forced
		length = 3.0
	old = air
	air = next
	next = -1
	way = w
	way_t = 0.0
	way_len = length
	_on = 0.0
	_wait = 0.0
	duet_out = -1.0
	held = false
	moving = false
	if w == Way.DUET: added = randi() % 2 == 0
	if w == Way.CUT:
		old = -1
		way = Way.NONE
	print("theatre show: %.1f s: synth %d on air (%s %.1f s, %s)" % [time, air, WAY_NAMES[w], length, why])
	on_air.call(air)


func _wipe_in(shape: int, length: float, why: String) -> void:
	wipe = shape
	_take(Way.WIPE, length, why)


func step(delta: float, ear: Ear) -> void:
	if not on: return
	delta = minf(delta, 0.1)
	time += delta
	var m: int = ear.moment
	_effects(delta, ear)
	if next >= 0 and not ready.call(next):
		_late += delta
		if _late > LATE:
			_fails[next] = int(_fails.get(next, 0)) + 1
			next = -1
	if air < 0:
		if next < 0:
			next = _pick()
			_late = 0.0
		elif ready.call(next): _take(Way.FADE_IN, 2.5, "first")
		return
	_on += delta
	if way == Way.DUET:
		way_t += delta
		_on = 0.0
		if duet_out < 0.0:
			if m == Ear.DROP or (way_t > DUET_IN + DUET_MIN and m == Ear.PHRASE) or way_t > DUET_IN + DUET_MAX:
				duet_out = way_t
				duet_out_len = 0.4 if m == Ear.DROP else 2.5
		elif way_t >= duet_out + duet_out_len:
			way = Way.NONE
			old = -1
		return
	if way != Way.NONE:
		way_t += delta
		if way_t >= way_len:
			way = Way.NONE
			old = -1
		return
	if next < 0 and (moving or _on >= float(seconds) - WARMUP):
		next = _pick()
		_late = 0.0
	if held or next < 0 or not ready.call(next): return
	if moving:
		_wait += delta
		if m == Ear.DROP: _take(Way.BURST, 2.0, "let go, a drop")
		elif m != Ear.NONE or _wait > 1.5:
			match randi() % 4:
				0: _take(Way.CUT, 0.0, "let go")
				1: _take(Way.BURST, 1.5, "let go")
				2: _take(Way.CROSSFADE, 2.0, "let go")
				_: _wipe_in(randi() % WIPES, 1.2, "let go")
		return
	if _on < float(seconds): return
	_wait += delta
	if m == Ear.DROP:
		if randi() % 2 == 0: _take(Way.BURST, 2.0, "a drop")
		else: _wipe_in(IRIS, 0.8, "a drop")
	elif m == Ear.BREAKDOWN: _take(Way.DUET, 0.0, "a breakdown")
	elif m == Ear.PHRASE:
		match randi() % 6:
			0: _take(Way.CUT, 0.0, "a phrase")
			1: _take(Way.BURST, 1.5, "a phrase")
			2: _take(Way.CROSSFADE, 3.0, "a phrase")
			3: _take(Way.LIGHTEN, 4.0, "a phrase")
			_: _wipe_in(randi() % WIPES, 1.2 + 0.4 * (randi() % 4), "a phrase")
	elif _wait > 16.0 and m == Ear.BEAT:
		if randi() % 2 == 0: _take(Way.CROSSFADE, 3.0, "a beat, after waiting")
		else: _wipe_in(randi() % WIPES, 3.0, "a beat, after waiting")
	elif _wait > 24.0 or (ear.silent_for > 1.0 and _wait > 4.0): _take(Way.CROSSFADE, 5.0, "waited long enough")


# The sticks eased: quick to rise, half a second back; frozen, the stronger of what is kept and what is pushed.
var _hands := [0.0, 0.0, 0.0, 0.0]
func play(stick: Vector2, lt: float, rt: float) -> void:
	var dead := func(v: float) -> float: return 0.0 if absf(v) < 0.15 else (absf(v) - 0.15) / 0.85 * signf(v)
	_hands = [dead.call(stick.x), -dead.call(stick.y), clampf(rt, 0.0, 1.0), clampf(lt, 0.0, 1.0)]


func _effects(delta: float, ear: Ear) -> void:
	var names := ["size", "glow", "pulse", "jitter"]
	for i in 4:
		var v: float = get(names[i])
		var to: float = _hands[i]
		if frozen and absf(to) < absf(v): continue
		set(names[i], v + (to - v) * (1.0 - exp(-delta / ((0.12 if i < 2 else 0.05) if absf(to) > absf(v) else 0.5))))
	if ear.beat and pulse > 0.02: env = maxf(env, 0.5 + 0.5 * ear.strength)
	var rt: float = _hands[2]
	if rt > 0.35 and not _rt_down: env = 1.0
	_rt_down = rt > (0.15 if _rt_down else 0.35)
	env *= exp(-delta / 0.2)
	if ear.beat and jitter > 0.02:
		_shake_dir = Vector2.from_angle(randf() * TAU)
		_shake_env = 0.4 + 0.6 * ear.strength
	_shake_env *= exp(-delta / 0.12)
	shake = _shake_dir * _shake_env
