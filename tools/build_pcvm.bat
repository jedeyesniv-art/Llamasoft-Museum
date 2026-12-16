@echo off
rem Builds pcvm (src\pcvm\pcvm.cpp): our OpenPTC ptc.dll for Deflex and Hover Bovver 2 (PC 2000) - 32-bit, as the
rem games -> build\pcvm\ptc.dll. The launcher copies it over Llamasoft's ptc.dll in the game's folder.
rem After adding an OpenPTC function to pcvm.cpp: python tools\gen_ptc_def.py (ptc.def + ptc_stubs.inc).
setlocal
set "PATH=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer;%PATH%"
if exist "%ProgramFiles%\Microsoft Visual Studio\18\Community\VC\Auxiliary\Build\vcvars32.bat" (
  call "%ProgramFiles%\Microsoft Visual Studio\18\Community\VC\Auxiliary\Build\vcvars32.bat" >nul 2>&1
) else (
  call "%ProgramFiles(x86)%\Microsoft Visual Studio\18\BuildTools\VC\Auxiliary\Build\vcvars32.bat" >nul 2>&1
)
set "SRC=%~dp0..\src\pcvm"
set "OUT=%~dp0..\build\pcvm"
if not exist "%OUT%" mkdir "%OUT%"
cl /nologo /O2 /MT /LD /EHsc /std:c++17 /W3 /D_CRT_SECURE_NO_WARNINGS /DNOMINMAX "%SRC%\pcvm.cpp" "%SRC%\..\exhibit.cpp" ^
   /Fo"%OUT%\\" /Fe"%OUT%\ptc.dll" /link /DEF:"%SRC%\ptc.def" user32.lib gdi32.lib winmm.lib d2d1.lib ws2_32.lib || exit /b 1
