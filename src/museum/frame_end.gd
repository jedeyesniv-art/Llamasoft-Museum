# frame_end.gd - processed after every other node (main.gd makes it, process_priority highest): when the scene's own
# work for the frame ended. The performance log splits Godot's part of a frame there: the other nodes' work before it,
# Godot's sync after it (deferred calls, and its wait for the frames before to be drawn - the GPU, the screen).
extends Node

var at := 0                          # usec


# (OTHER NODES SPLIT, 2026-12-21 - the hall on the Deck, its other nodes 9-22 ms: markers between the groups too,
# by their priority - perf_log.gd: the films at FILMS, crt_look.gd at CRTS)
const FILMS := 100
const CRTS := 200


func _init(priority := 1 << 30) -> void:
	process_priority = priority


func _process(_delta: float) -> void:
	at = Time.get_ticks_usec()
