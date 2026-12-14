# The Gridrunner Collection's programs (folded in 2026-12-14 from C:\Gridrunner @ 56f0664; docs/gridrunner).
# Gridrunner / Matrix / Voidrunner are retro8's (games8.cpp); these are the rest.

# sgr.exe: Super Gridrunner, Atari ST and Amiga - the 68000 program on Musashi in our own ST / Amiga machines
# (src/gridrunner/sgr; its ST machine came from Llamasoft on the Atari's, cut to this game). Musashi: the Atari fold's
# library (cmake/atari.cmake: the same m68kconf.h and state code).
add_executable(sgr WIN32 src/gridrunner/sgr/sgr_main.cpp src/gridrunner/sgr/machine.cpp
               src/gridrunner/sgr/cpu_musashi.cpp src/gridrunner/sgr/ym2149.cpp src/gridrunner/sgr/disk.cpp
               src/gridrunner/sgr/savestate.cpp src/gridrunner/sgr/log.cpp src/gridrunner/sgr/crash.cpp
               src/gridrunner/sgr/gridrunner.cpp src/gridrunner/sgr/remaster.cpp src/gridrunner/sgr/remaster_grid.cpp
               src/gridrunner/sgr/rumble.cpp src/gridrunner/sgr/sgr_pad.cpp src/gridrunner/sgr/amiga.cpp
               src/unzip.cpp res/utf8.manifest)
target_include_directories(sgr PRIVATE src/gridrunner/sgr)
target_link_libraries(sgr PRIVATE common musashi zlib_inflate dbghelp winmm)
# The Amiga machine (src/gridrunner/sgr/amiga.*), headless test driver.
add_executable(amiga_test src/gridrunner/sgr/amiga_test.cpp src/gridrunner/sgr/amiga.cpp
               src/gridrunner/sgr/cpu_musashi.cpp src/unzip.cpp)
target_include_directories(amiga_test PRIVATE src/gridrunner/sgr src)
target_link_libraries(amiga_test PRIVATE musashi zlib_inflate)
target_compile_definitions(amiga_test PRIVATE _CRT_SECURE_NO_WARNINGS)

# Minotaur Arcade Volume 1 (Gridrunner 2018, Steam): the owner's two fixes, copied next to MinotaurArcade.exe by the
# launcher before Steam starts it. Sources from C:\Completed Projects\MinotaurArcade4K (src/gridrunner/ma/README.txt):
# d3d11.dll (DirectX 11 version: every display mode listed - 4K -, the launcher skipped, fullscreen) and opengl32.dll
# (the OpenGL beta: its shaders fixed, 60 fps at 120 Hz). Each forwards every export of the real DLL (stubs.s + the
# .def). Out: build\ma\.
enable_language(ASM)
foreach(ma d3d11 opengl32)
  add_library(ma_${ma} SHARED src/gridrunner/ma/${ma}/stubs.s src/gridrunner/ma/${ma}/${ma}.def)
  set_target_properties(ma_${ma} PROPERTIES OUTPUT_NAME ${ma} RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/ma
                        PREFIX "")
  target_compile_definitions(ma_${ma} PRIVATE _CRT_SECURE_NO_WARNINGS)
endforeach()
target_sources(ma_d3d11 PRIVATE src/gridrunner/ma/d3d11/mod.cpp)
target_link_libraries(ma_d3d11 PRIVATE user32 dxgi)
target_sources(ma_opengl32 PRIVATE src/gridrunner/ma/opengl32/glfix.cpp)
target_link_libraries(ma_opengl32 PRIVATE user32 gdi32 dwmapi)
