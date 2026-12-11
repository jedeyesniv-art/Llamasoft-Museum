@echo off
rem Makes res\atari\pgo\d2k.profdata (the profile build\d2k.exe is optimised with, cmake\atari.cmake): an instrumented d2k.exe
rem in build-pgo-gen, run headless on the boot and title screens and on Defender 2000 play states (logs\d2kw\d2k_slot1-4:
rem copies of the owner's save slots, not in git), plus one window run for the drawing; then the profiles merged and
rem build\ rebuilt. Run from PowerShell: cmd /c tools\atari\d2k\pgo.bat (2026-12-11: paths moved from the Tempest era)
setlocal
set "PATH=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer;%PATH%"
call "%ProgramFiles%\Microsoft Visual Studio\18\Community\VC\Auxiliary\Build\vcvars64.bat" >nul 2>&1
set "PATH=%ProgramFiles%\Microsoft Visual Studio\18\Community\VC\Tools\Llvm\x64\bin;%PATH%"
cd /d "%~dp0..\..\.."
if not exist build-pgo-gen\build.ninja cmake -S . -B build-pgo-gen -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_COMPILER=clang -DCMAKE_CXX_COMPILER=clang++ -DD2K_PGO_GENERATE=ON || exit /b 1
cmake --build build-pgo-gen --target d2k || exit /b 1
if exist logs\pgo rmdir /s /q logs\pgo
mkdir logs\pgo
set "LLVM_PROFILE_FILE=%CD%\logs\pgo\d2k-%%p.profraw"
set "EXE=build-pgo-gen\d2k.exe"
set "UD=--userdata=logs\pgo-userdata"
set "CART=Atari\Defender 2000 (1996).jag"
%EXE% "%CART%" --headless %UD% --frames=3300 || exit /b 1
for %%s in (logs\d2kw\d2k_slot1.state logs\d2kw\d2k_slot2.state logs\d2kw\d2k_slot3.state logs\d2kw\d2k_slot4.state) do (
  %EXE% "%CART%" --headless %UD% --state=%%s --frames=1500 --press=10:b:1400 --press=200:thrust:300 || exit /b 1
)
start /wait "" %EXE% "%CART%" %UD% --state=logs\d2kw\d2k_slot4.state --winsize=1280x800 --winshot=900:logs\pgo\w.bmp
if not exist res\atari\pgo mkdir res\atari\pgo
llvm-profdata merge -output=res\atari\pgo\d2k.profdata logs\pgo\*.profraw || exit /b 1
cmake --build build --target d2k
