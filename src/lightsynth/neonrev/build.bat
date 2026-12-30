@echo off
rem Builds Neon Rev (neonrev\src\d3d9_proxy.cpp): 32-bit, as neonrev\build\d3d9.dll - it goes next to the user's
rem GridRunnerRev_PC.exe (Gridrunner Revolution, Steam 27810) only while Neon Rev runs (start_neonrev.bat).
set "PATH=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer;%PATH%"
if exist "%ProgramFiles%\Microsoft Visual Studio\18\Community\VC\Auxiliary\Build\vcvars32.bat" (
  call "%ProgramFiles%\Microsoft Visual Studio\18\Community\VC\Auxiliary\Build\vcvars32.bat" >nul 2>&1
) else (
  call "%ProgramFiles(x86)%\Microsoft Visual Studio\18\BuildTools\VC\Auxiliary\Build\vcvars32.bat" >nul 2>&1
)
set "SRC=%~dp0src"
rem (folded: out to the repo's build\lightsynth\Neon Rev\, beside the Lightshow, as in a Lightsynth package)
set "OUT=%~dp0..\..\..\build\lightsynth\Neon Rev"
if not exist "%OUT%" mkdir "%OUT%"
rem the icon and version information (res\neonrev.rc)
rc /nologo /fo "%OUT%\neonrev.res" "%~dp0res\neonrev.rc" || exit /b 1
rem the games' own music (src\musicbox: the Llamasoft Museum's addition)
set "MB=%~dp0..\..\musicbox"
set "LRC=%~dp0..\..\..\third_party\vice-libretro\libretro-common"
cl /nologo /c /O2 /MT /w /D_CRT_SECURE_NO_WARNINGS /I "%LRC%\include" "%LRC%\formats\mod\rmodtracker.c" /Fo"%OUT%\rmodtracker.obj" || exit /b 1
cl /nologo /O2 /MT /LD /EHsc /std:c++17 /utf-8 /D_CRT_SECURE_NO_WARNINGS /I "%~dp0..\..\..\third_party\SDL\include" /I "%LRC%\include" /I "%~dp0..\neon\third_party\miniaudio" "%SRC%\d3d9_proxy.cpp" "%SRC%\lsmenu.cpp" ^
   "%SRC%\nr_sans.cpp" "%~dp0..\..\sansfont_data.cpp" "%SRC%\nr_settings.cpp" "%~dp0..\show_pad.cpp" "%MB%\albums.cpp" "%MB%\own_music.cpp" "%MB%\player.cpp" "%MB%\steam_win.cpp" "%MB%\wma_win.cpp" ^
   "%~dp0src\nr_miniaudio.cpp" "%OUT%\rmodtracker.obj" "%OUT%\neonrev.res" ^
   /Fo"%OUT%\\" /Fe"%OUT%\d3d9.dll" ^
   /link /DEF:"%SRC%\d3d9_proxy.def" user32.lib winmm.lib ole32.lib advapi32.lib || exit /b 1
