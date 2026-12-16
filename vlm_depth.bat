@echo off
rem The VLM in depth (the museum's spike 2; src\museum\vlm_depth.gd has the keys): the native VLM's feedback as a
rem stack of sheets to walk round. The VLM listens to what the PC plays - put music on first.
start "" "%~dp0third_party\godot\Godot_v4.8-stable_win64.exe" --path "%~dp0src\museum" res://vlm_depth.tscn -- %*
