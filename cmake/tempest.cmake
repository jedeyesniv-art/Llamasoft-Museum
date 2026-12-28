# The Tempest Collection (folded in 2026-12-14 from C:\Tempest2k at fccbe2e; owner's choices in CLAUDE.md): its own
# programs, as they were, built into build\tempest\ - t2k.exe (Tempest 2000 on
# its Virtual Jaguar), t2k_native.exe (Frogacuda's native Tempest 2000 + Tempest 2500), t3k.exe (native Tempest 3000),
# txk.exe (TxK, Vita3K core) and its tests. Sources: src/tempest (its src\ and tests\), cmake/tempest (its two
# modules, paths moved), third_party/tempest (its vendored Virtual Jaguar, Nuance, miniz, libsndfile). Its launcher
# (tempest.exe) is not built: our launcher starts the programs (src/tempest/tempest_tiles).
# The Space Giraffe / Tempest 4000 / TxK PC beta helpers (32-bit DLLs) are built by tools/tempest/build_*_helper.bat
# from build.bat.

set(_tempest_saved_out "${CMAKE_RUNTIME_OUTPUT_DIRECTORY}")
set(CMAKE_RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/tempest")

include(cmake/tempest/Tempest3k.cmake)

# Its Virtual Jaguar (third_party/tempest/virtualjaguar: 4 files differ from Defender 2000's copy) under its own target
# names - tvj_core / tvj_libchdr - so both copies build side by side: VJCore.cmake read, renamed, included.
file(READ "${CMAKE_SOURCE_DIR}/third_party/tempest/virtualjaguar/app/cmake/VJCore.cmake" _tvj)
string(REPLACE "vj_libchdr" "tvj_libchdr" _tvj "${_tvj}")
string(REPLACE "vj_core" "tvj_core" _tvj "${_tvj}")
string(REPLACE "\${CMAKE_CURRENT_LIST_DIR}/../.." "${CMAKE_SOURCE_DIR}/third_party/tempest/virtualjaguar" _tvj "${_tvj}")
file(WRITE "${CMAKE_BINARY_DIR}/tempest_vj/TVJCore.cmake" "${_tvj}")
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS
             "${CMAKE_SOURCE_DIR}/third_party/tempest/virtualjaguar/app/cmake/VJCore.cmake")
include("${CMAKE_BINARY_DIR}/tempest_vj/TVJCore.cmake")
if(CMAKE_C_COMPILER_ID MATCHES "Clang")
  target_compile_options(tvj_core PRIVATE -w)
  target_compile_options(tvj_libchdr PRIVATE -w)
endif()

set(_T "src/tempest")
add_executable(t2k WIN32 ${CMAKE_SOURCE_DIR}/src/exhibit.cpp ${_T}/main.cpp ${_T}/host.cpp ${_T}/settings.cpp ${_T}/volume.cpp ${_T}/audio_pace.cpp
  ${_T}/runlog.cpp ${_T}/t2k.cpp ${_T}/menu.cpp src/sansfont.cpp src/sansfont_data.cpp src/padnames.cpp ${_T}/t2k_menu.cpp ${_T}/controls.cpp ${_T}/pads.cpp
  ${_T}/traps.cpp ${_T}/gpulog.cpp ${_T}/jagsurvey.cpp ${_T}/remaster.cpp ${_T}/perf.cpp ${_T}/xbr.cpp ${_T}/crt.cpp
  ${_T}/crt_menu.cpp ${_T}/t2k_native/collie.cpp ${_T}/t2k_native/flipper.cpp ${_T}/t2k_native/oracle.cpp
  res/tempest/t2k.rc)
target_link_libraries(t2k PRIVATE tvj_core SDL3::SDL3-static ws2_32 iphlpapi winmm)
target_compile_definitions(t2k PRIVATE _CRT_SECURE_NO_WARNINGS _USE_MATH_DEFINES)

# TxK (PS Vita) on the Vita3K libretro core, loaded at run time (vita3k_libretro.dll beside it)
add_executable(txk WIN32 ${CMAKE_SOURCE_DIR}/src/exhibit.cpp ${_T}/txk_main.cpp ${_T}/volume.cpp ${_T}/txk_menu.cpp ${_T}/txk_timing.cpp ${_T}/lr_host.cpp ${_T}/settings.cpp
  ${_T}/runlog.cpp ${_T}/menu.cpp src/sansfont.cpp src/sansfont_data.cpp src/padnames.cpp ${_T}/controls.cpp ${_T}/pads.cpp)
target_link_libraries(txk PRIVATE SDL3::SDL3-static opengl32 winmm ws2_32)   # (ws2_32: src/exhibit.cpp, the museum's link)
target_compile_definitions(txk PRIVATE _CRT_SECURE_NO_WARNINGS _USE_MATH_DEFINES)

# (Arcade Tempest - t81.exe on MAME - is not brought over: Atari's game, not Llamasoft's; owner 2026-12-14.)

include(cmake/tempest/Tempest2kNative.cmake)

# The Vita3K core: built by its script (tools/tempest/get_vita3k.sh, build_vita3k.bat -> build_vita3k), or - as
# folded in - copied from the Tempest Collection's build into third_party/tempest/cores (git-ignored). Whichever is there goes beside the programs.
add_custom_target(tempest_cores ALL
  COMMAND ${CMAKE_COMMAND} -DOUT=${CMAKE_BINARY_DIR}/tempest -DROOT=${CMAKE_SOURCE_DIR}
          -P ${CMAKE_SOURCE_DIR}/cmake/tempest/copy_cores.cmake
  DEPENDS txk)

set(CMAKE_RUNTIME_OUTPUT_DIRECTORY "${_tempest_saved_out}")
