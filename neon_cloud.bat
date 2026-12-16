@echo off
rem Neon as a cloud (the museum's spike 3; src\museum\neon_stand.gd has the keys): native Neon's own geometry in
rem the air to walk through. Neon listens to what the PC plays - put music on first.
start "" "%~dp0third_party\godot\Godot_v4.8-stable_win64.exe" --path "%~dp0src\museum" res://neon_stand.tscn -- %*
