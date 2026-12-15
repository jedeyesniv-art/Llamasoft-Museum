@echo off
rem The museum's recorder: play a game, and its picture (the CRT look in it) and sound are written as the loop the
rem hall shows while that game sleeps - Museum\loops\<game id>.ogv (src\museum\record.gd).
rem   record.bat [game id]     the pad plays (or arrows, Space = fire, Enter = Start); Esc ends the recording.
rem Start and end on the game's title screen: the hall swaps the loop for the real game, which starts on its title.
setlocal
set GAME=%1
if "%GAME%"=="" set GAME=gridrunner_c64_native
if not exist "%~dp0Museum\loops" mkdir "%~dp0Museum\loops"
"%~dp0third_party\godot\Godot_v4.8-stable_win64.exe" --path "%~dp0src\museum" res://record.tscn --write-movie "%~dp0Museum\loops\%GAME%.ogv" --fixed-fps 60 -- --game=%GAME%
