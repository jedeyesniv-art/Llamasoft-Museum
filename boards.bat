@echo off
rem The museum's room boards drawn again from their words: docs\museum\BOARDS.md -> Museum\art\plaques\board_<name>.png
rem (tools\museum\plaques.py; then packed for the graphics card).   boards.bat [name ...]
python -I "%~dp0tools\museum\plaques.py" --boards %*
if errorlevel 1 (pause & exit /b 1)
python -I "%~dp0tools\museum\tex_pack.py" --only=board_
