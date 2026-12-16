@echo off
rem The held iPad (the museum's spike 4; src\museum\ipad_stand.gd has the keys): a Minotaur Project game played by
rem our touchHLE on an iPad model in the hands.   ipad.bat [game id]
start "" "%~dp0third_party\godot\Godot_v4.8-stable_win64.exe" --path "%~dp0src\museum" res://ipad_stand.tscn -- %*
