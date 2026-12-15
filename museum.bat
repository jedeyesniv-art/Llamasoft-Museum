@echo off
rem The museum spike: the hall with Gridrunner on its 50-foot screen (src\museum; Godot from tools\get_third_party.sh).
rem museum.bat [retro8 game id]   e.g. museum.bat matrix_c64_native
set "GAME=%~1"
if "%GAME%"=="" set "GAME=gridrunner_vic20_native"
start "" "%~dp0third_party\godot\Godot_v4.8-stable_win64.exe" --path "%~dp0src\museum" -- --game=%GAME%
