@echo off
rem Builds the Bootleg Llamasoft Collection into build\ (Release, clang, Ninja) inside the VS x64 environment.
set "PATH=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer;%PATH%"
call "%ProgramFiles%\Microsoft Visual Studio\18\Community\VC\Auxiliary\Build\vcvars64.bat" >nul 2>&1
set "PATH=%ProgramFiles%\Microsoft Visual Studio\18\Community\VC\Tools\Llvm\x64\bin;%PATH%"
if not exist "%~dp0build\build.ninja" cmake -S "%~dp0." -B "%~dp0build" -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_COMPILER=clang -DCMAKE_CXX_COMPILER=clang++ || exit /b 1
cmake --build "%~dp0build" %* || exit /b 1
rem Deflex / Hover Bovver 2's ptc.dll (32-bit, in its own environment): build\pcvm\ptc.dll
call "%~dp0tools\build_pcvm.bat" || exit /b 1
rem The Minotaur Project's touchHLE (Rust; skipped without its sources or cargo): build\touchhle\touchHLE.exe
call "%~dp0tools\minotaur\build_touchhle.bat" || exit /b 1
rem The Gridrunner Collection's (folded in 2026-12-14): Gridrunner++ (Frogacuda's source, once fetched by
rem tools\get_third_party.sh): build\grpp\; Gridrunner Revolution's helper (32-bit d3d9.dll): build\grrev\
if exist "%~dp0third_party\grpp\CMakeLists.txt" call "%~dp0tools\gridrunner\build_grpp.bat" || exit /b 1
rem (each 32-bit helper in its own cmd: vcvars32 on top of vcvars64 again and again overflows the command line, and
rem the later ones then fail without a word)
cmd /c ""%~dp0tools\gridrunner\build_grrev_helper.bat"" >nul || exit /b 1
rem Minotaur Rescue VR's helper (32-bit d3d9.dll): build\mrvr\
cmd /c ""%~dp0tools\minotaur\build_mrvr.bat"" >nul || exit /b 1
cmd /c ""%~dp0src\lightsynth\neonrev\build.bat"" >nul || exit /b 1
rem The Tempest Collection's (folded in 2026-12-14): Space Giraffe's d3d9.dll, Tempest 4000's xinput DLLs, the TxK PC
rem beta's xinput1_3.dll (32-bit): build\tempest\sg, t4k, txkpc
cmd /c ""%~dp0tools\tempest\build_sg_helper.bat"" >nul || exit /b 1
cmd /c ""%~dp0tools\tempest\build_t4k_helper.bat"" >nul || exit /b 1
cmd /c ""%~dp0tools\tempest\build_txkpc_helper.bat"" >nul || exit /b 1
