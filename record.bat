@echo off
rem The museum's recorder: play a game, and its picture (the CRT look in it) and sound are written as the loop the
rem hall shows while that game sleeps - Museum\loops\<game id>.ogv (src\museum\record.gd).
rem   record.bat [game id] [width height]     the pad plays (or arrows, Space = fire, Enter = Start); Esc ends the recording.
rem The film is 960 x 720 (the big wall); a hung screen of the room wants 640 480 - ten films that size play at
rem once in the hall at its full frame rate, seven of the larger did not (the size goes to Godot in override.cfg).
rem Start and end on the game's title screen: the hall swaps the loop for the real game, which starts on its title.
setlocal
set GAME=%1
if "%GAME%"=="" set GAME=gridrunner_vic20_native
if not exist "%~dp0Museum\loops" mkdir "%~dp0Museum\loops"
if not "%3"=="" (
  echo [display]> "%~dp0src\museum\override.cfg"
  echo window/size/viewport_width.movie=%2>> "%~dp0src\museum\override.cfg"
  echo window/size/viewport_height.movie=%3>> "%~dp0src\museum\override.cfg"
)
"%~dp0third_party\godot\Godot_v4.8-stable_win64.exe" --path "%~dp0src\museum" res://record.tscn --write-movie "%~dp0Museum\loops\%GAME%.ogv" --fixed-fps 60 -- --game=%GAME%
if exist "%~dp0src\museum\override.cfg" del "%~dp0src\museum\override.cfg"
