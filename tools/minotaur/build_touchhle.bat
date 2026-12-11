@echo off
rem Builds the Minotaur Project's iOS games' host: touchHLE with our patches (third_party\touchhle, fetched by
rem tools\get_third_party.sh) -> build\touchhle\touchHLE.exe, with the files it reads beside it (touchHLE_dylibs,
rem touchHLE_fonts, touchHLE_default_options.txt, OPTIONS_HELP.txt). Called by build.bat; skipped (with a note) when
rem the sources or cargo are missing. Cargo's own build folder: build\minotaur-target (the first build compiles SDL 2,
rem dynarmic and OpenAL Soft: several minutes).
setlocal
cd /d "%~dp0..\.."
if not exist third_party\touchhle\Cargo.toml (
  echo minotaur: third_party\touchhle missing ^(bash tools/get_third_party.sh^) - skipped
  exit /b 0
)
set "PATH=%USERPROFILE%\.cargo\bin;%PATH%"
where cargo >nul 2>&1 || (echo minotaur: cargo not found - skipped & exit /b 0)
set "CMAKE_GENERATOR=Ninja"
set "CMAKE_POLICY_VERSION_MINIMUM=3.5"
pushd third_party\touchhle
cargo build --release --target-dir "%CD%\..\..\build\minotaur-target" > "%CD%\..\..\build\minotaur-build.log" 2>&1
set "code=%ERRORLEVEL%"
popd
if not "%code%"=="0" (
  echo minotaur: cargo failed ^(build\minotaur-build.log^)
  findstr /b /c:"error" build\minotaur-build.log
  exit /b %code%
)
if not exist build\touchhle mkdir build\touchhle
copy /y build\minotaur-target\release\touchHLE.exe build\touchhle\ >nul || exit /b 1
for %%d in (touchHLE_dylibs touchHLE_fonts) do (
  if not exist build\touchhle\%%d mkdir build\touchhle\%%d
  copy /y third_party\touchhle\%%d\* build\touchhle\%%d\ >nul
)
copy /y third_party\touchhle\touchHLE_default_options.txt build\touchhle\ >nul
copy /y third_party\touchhle\OPTIONS_HELP.txt build\touchhle\ >nul
echo minotaur: build\touchhle\touchHLE.exe
