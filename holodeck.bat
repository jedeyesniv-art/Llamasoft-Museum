@echo off
rem The game takes over (the museum's spikes 6 and 7; src\museum\takeover_stand.gd has the keys): Minotaur Rescue VR as a
rem holodeck, and Polybius on its cabinet (the museum's copy: python -I tools\vrexhibit\prepare.py polybius).   holodeck.bat
start "" "%~dp0third_party\godot\Godot_v4.8-stable_win64.exe" --path "%~dp0src\museum" res://takeover_stand.tscn -- %*
