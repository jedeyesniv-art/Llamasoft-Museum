@echo off
rem Builds the Minotaur Rescue VR helper (src\minotaur\mrvr\mrvr_helper.cpp): 32-bit, as build\mrvr\d3d9.dll, put beside
rem Oculus-Minorescue.exe (Minotaur\MinotaurRescueVR) by the launcher.
set "PATH=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer;%PATH%"
if exist "%ProgramFiles%\Microsoft Visual Studio\18\Community\VC\Auxiliary\Build\vcvars32.bat" (
  call "%ProgramFiles%\Microsoft Visual Studio\18\Community\VC\Auxiliary\Build\vcvars32.bat" >nul 2>&1
) else (
  call "%ProgramFiles(x86)%\Microsoft Visual Studio\18\BuildTools\VC\Auxiliary\Build\vcvars32.bat" >nul 2>&1
)
set "SRC=%~dp0..\..\src\minotaur\mrvr"
set "OUT=%~dp0..\..\build\mrvr"
if not exist "%OUT%" mkdir "%OUT%"
cl /nologo /O2 /MT /LD /EHsc /D_CRT_SECURE_NO_WARNINGS "%SRC%\mrvr_helper.cpp" ^
   /Fo"%OUT%\d3d9.obj" /Fe"%OUT%\d3d9.dll" /link /DEF:"%SRC%\mrvr_helper.def" user32.lib ws2_32.lib winmm.lib || exit /b 1
