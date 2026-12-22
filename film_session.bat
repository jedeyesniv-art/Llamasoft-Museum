@echo off
rem The museum's films, played by you: a card for each game of the batch, then the game; Back ends it, then keep it,
rem film it again or leave it (src\museum\record_session.gd). Stop when you like: run it again to go on from there.
rem   film_session.bat            the trial: Gridrunner (VIC-20)
rem   film_session.bat "id,id,.."   these games (retro8's ids; one filmed before is asked for again)
rem   ... rest                       only those not filmed yet: film_batch_1.bat .. 4
setlocal
set "GAMES=%~1"
set "AGAIN=--all"
if "%~2"=="rest" set "AGAIN="
if "%GAMES%"=="" set "GAMES=gridrunner_vic20_native"
"%~dp0third_party\godot\Godot_v4.8-stable_win64.exe" --path "%~dp0src\museum" --fullscreen res://record_session.tscn -- --games=%GAMES% %AGAIN%
echo Making the museum's films from what you kept ...
python -I "%~dp0tools\museum\film_pack.py"
echo Done: museum.bat shows them.
pause
