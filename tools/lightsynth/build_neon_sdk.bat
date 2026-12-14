@echo off
rem Builds and installs Neon's ReXGlue SDK (the source get_neon_sdk.sh fetched and patched) into
rem src\lightsynth\neon\third_party\rexglue-sdk\win-amd64 - as the Galaga Legions DX port's README: the SDK's win-amd64
rem preset, Vulkan on, Release, in the VS x64 environment with VS's LLVM first on PATH.
set "PATH=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer;%PATH%"
call "%ProgramFiles%\Microsoft Visual Studio\18\Community\VC\Auxiliary\Build\vcvars64.bat" >nul
set "PATH=%ProgramFiles%\Microsoft Visual Studio\18\Community\VC\Tools\Llvm\x64\bin;%PATH%"
set "NEON=%~dp0..\..\src\lightsynth\neon"
cd /d "%NEON%\third_party\rexglue-sdk-src" || exit /b 1
cmake --preset win-amd64 -DREXGLUE_USE_VULKAN=ON "-DCMAKE_INSTALL_PREFIX=%NEON%\third_party\rexglue-sdk\win-amd64" || exit /b 1
cmake --build out/build/win-amd64 --config Release --target install --parallel || exit /b 1
