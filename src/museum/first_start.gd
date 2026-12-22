# first_start.gd - WHAT SUITS THIS PC, FOUND ONCE (owner 2026-12-22: "help potatoes out a little"): a first start with no
# settings saved. The Steam Deck has its own (museum_menu.gd _load). The visitor's own choice is never touched: a
# setting changed before this has decided is saved, and that ends it.
#   THE PROCESSOR, before anything is made (slow): a fixed piece of work timed; well behind a new PC's, or few threads:
#   the lighter museum (museum_menu.gd LIGHTER) from this start on.
#   THE GRAPHICS CARD, in the hall (step): High for as long as it holds 60 a second there (or the screen's rate, if
#   less). Only frames really slow count: a fast card with little to do slows its clock and then looks busy. Not held,
#   the card the slow part: the best preset guessed to hold it. Not held and the card idle: the lighter museum, from
#   the next start. Looked at when the hall's lights are up; far too slow, at once.
# Tests: --x=firststart (as a first start, with --quit-after too), firstcpu3 (a processor 3 x as slow).
extends RefCounted

const WORK_MS := 1.11                 # the work on the owner's PC (Ryzen 7 9700X, the shipped build)
const SLOW := 2.0                     # ... this many times that: slow
const THREADS := 4                    # as many or fewer: slow
# the hall's GPU time against High's
const MEDIUM := 0.8
const SPARE := 1.15                   # (other rooms are dearer than the hall)
const FRAMES := 60

var main: Node
var cfg_path := ""
var _ms: Array[float] = []
var _gpu: Array[float] = []
var _t := 0


func _init(m: Node, path: String) -> void:
	main = m
	cfg_path = path


static func wanted(tries: Array, path: String, hands_off: bool, deck: bool) -> bool:
	return not deck and (not hands_off or tries.has("firststart")) and not FileAccess.file_exists(path)


static func _work() -> float:
	var t := Time.get_ticks_usec()
	var a := 1
	var f := 0.0
	for i in 60000:
		a = (a * 1103515245 + 12345) & 0x7FFFFFFF
		f += float(a & 255) * 0.5
	return (Time.get_ticks_usec() - t) / 1000.0


static func slow_processor(tries: Array) -> bool:
	var best := 1e9
	for i in 6: best = minf(best, _work())
	var by := 1.0
	for x in tries:
		if (x as String).begins_with("firstcpu"): by = float((x as String).substr(8))
	var slow: bool = best * by > WORK_MS * SLOW or OS.get_processor_count() <= THREADS
	print("first start: the processor %.2f ms (%.2f here is quick), %d threads: %s" % [best * by, WORK_MS, OS.get_processor_count(), "the lighter museum" if slow else "the full museum"])
	return slow


static func _mid(a: Array[float]) -> float:
	var b := a.duplicate()
	b.sort()
	return b[b.size() / 2]


# Once a frame in the hall, the way in over; lit: its lights are up. True: decided (or not ours to decide).
func step(vp: Viewport, lit: bool, hz: float) -> bool:
	var u := Time.get_ticks_usec()
	var ms := (u - _t) / 1000.0
	_t = u
	if FileAccess.file_exists(cfg_path): return true   # (a setting changed: the visitor's own)
	if ms > 500.0: return false
	_ms.append(ms)
	_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()))
	if _ms.size() > FRAMES:
		_ms.pop_front()
		_gpu.pop_front()
	var frame := 1000.0 / minf(60.0, hz)
	var enough := FRAMES if lit else 20
	if _ms.size() < enough: return false
	var took := _mid(_ms)
	var gpu := _mid(_gpu)
	if not lit and gpu < frame * 2.0: return false
	var to := 2
	var lighter := false
	if took > frame * 1.08:
		if gpu > took * 0.7: to = 1 if gpu * MEDIUM * SPARE < frame else 0
		else: lighter = true
	print("first start: the hall on High %.1f ms a frame, the card %.1f: %s%s" % [took, gpu, ["Low", "Medium", "High"][to], "; the lighter museum from the next start" if lighter else ""])
	main.menu.first_choice(to, lighter)
	return true
