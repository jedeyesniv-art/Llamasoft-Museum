@echo off
rem A VR game in the room (the museum's spike 5; src\museum\vr_stand.gd has the keys): Goat Up VR (Minotaur Arcade
rem Volume 1, from its Steam folder: steam_games.gd) with the museum as its headset.   vr.bat
start "" "%~dp0third_party\godot\Godot_v4.8-stable_win64.exe" --path "%~dp0src\museum" res://vr_stand.tscn -- %*
