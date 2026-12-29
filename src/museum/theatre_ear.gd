# THE THEATRE'S EAR (theatre_show.gd): what the holodeck's music is doing, as the Lightshow's director hears it
# (src/lightsynth/ls_show.cpp Sections, performer.cpp): beats, a phrase (16 of them), a breakdown (the music well under
# its own level for 2 s) and the drop that ends it. The music goes through a bus of its own with a spectrum analyser on
# it; the PC's own sound comes as levels from the music box (music.gd listen).
extends RefCounted

enum { NONE, BEAT, PHRASE, BREAKDOWN, DROP }
const BUS := "Theatre"

var beat := false
var strength := 0.0
var silent_for := 0.0
var moment := NONE
var beats := 0
var _spectrum: AudioEffectSpectrumAnalyzerInstance
var _avg := 0.0
var _since := 9.0
var _short := 0.0
var _long := 0.0
var _low := 0.0
var _before := 0.0
var _down := false
var _armed := false


func bus() -> String:
	var i := AudioServer.get_bus_index(BUS)
	if i < 0:
		i = AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, BUS)
		AudioServer.set_bus_send(i, "Master")
		var fx := AudioEffectSpectrumAnalyzer.new()
		fx.buffer_length = 0.1
		fx.fft_size = AudioEffectSpectrumAnalyzer.FFT_SIZE_1024
		AudioServer.add_bus_effect(i, fx)
	_spectrum = AudioServer.get_bus_effect_instance(i, 0) as AudioEffectSpectrumAnalyzerInstance
	return BUS


# (decibels to 0 .. 1 over 60 of them: 0.08 is some 5 dB, as the director's rules have it)
func _part(v: float) -> float:
	return clampf(1.0 + linear_to_db(maxf(v, 0.00001)) / 60.0, 0.0, 1.0)


# gain: the music's volume here, taken out (a quiet room's music has its beats too); pc: [bass, level], [] for our own.
func step(delta: float, gain: float, pc: Array) -> void:
	var bass := 0.0
	var all := 0.0
	if not pc.is_empty():
		bass = float(pc[0]) * 8.0       # (as room4.gd: the PC's comes in lower than the spectrum reads)
		all = float(pc[1])
	elif _spectrum != null and gain > 0.02:
		bass = _spectrum.get_magnitude_for_frequency_range(35.0, 140.0).length() / gain
		all = _spectrum.get_magnitude_for_frequency_range(140.0, 6000.0).length() / gain
	_since += delta
	var quiet := bass < 0.002 and all < 0.002
	silent_for = silent_for + delta if quiet else 0.0
	_avg = lerpf(_avg, bass, 1.0 - exp(-delta * 1.2))
	beat = not quiet and bass > _avg * 1.45 and bass > 0.004 and _since > 0.24
	if beat:
		_since = 0.0
		beats += 1
		strength = clampf((bass / maxf(_avg, 0.0001) - 1.45) / 1.5, 0.0, 1.0)
	var loud := 0.0 if quiet else 0.6 * _part(bass) + 0.4 * _part(all)
	_short += (loud - _short) * minf(1.0, delta / 0.5)
	_long += (loud - _long) * minf(1.0, delta / 8.0)
	_low = _low + delta if _long > 0.2 and _short < _long - 0.08 else 0.0
	moment = NONE
	if not _down and _low > 2.0:
		_down = true
		_before = _long
		moment = BREAKDOWN
		return
	if _down and _low > 4.0: _armed = true
	if not beat: return
	moment = PHRASE if beats % 16 == 0 else BEAT
	if _down and _short > _before - 0.03:
		_down = false
		if _armed: moment = DROP
		_armed = false
