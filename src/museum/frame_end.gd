# frame_end.gd - processed after every other node (main.gd makes it, process_priority highest): when the scene's own
# work for the frame ended. The performance log splits Godot's part of a frame there: the other nodes' work before it,
# Godot's sync after it (deferred calls, and its wait for the frames before to be drawn - the GPU, the screen).
extends Node

var at := 0                          # usec


func _init() -> void:
	process_priority = 1 << 30


func _process(_delta: float) -> void:
	at = Time.get_ticks_usec()
