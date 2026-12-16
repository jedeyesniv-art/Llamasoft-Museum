# The way back from a stand (neon_stand, ipad_stand, takeover_stand, vlm_depth, vr_stand) to the museum: a stand
# opened from the museum's menu (museum_menu.gd: "Test areas") goes back there on Esc, where the visitor left
# (main.gd reads the place from Engine meta "museum_return"); a stand started on its own (its .bat) quits.
static func leave(tree: SceneTree) -> void:
	if Engine.has_meta("museum_return"):
		tree.change_scene_to_file.call_deferred("res://main.tscn")   # (after the stand's frame)
	else:
		tree.quit()


# (tests: a stand opened by the museum's --x=standN leaves by itself after 200 frames, as Esc would)
static func test_leave(tree: SceneTree, frame: int) -> void:
	if Engine.has_meta("museum_was_away") and Engine.has_meta("museum_return") and frame == 200:
		leave(tree)
