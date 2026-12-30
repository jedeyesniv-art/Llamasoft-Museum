# The Lightsynth Collection's programs (folded in 2026-12-14 from C:\Lightsynth @ f5ea498; docs/lightsynth).
# Its own copies of the shared pieces (settings, menu, CRT with its own looks, music) in src/lightsynth: lscommon.
# Out: build\lightsynth\ (psychedelia.exe, colourspace.exe, vlm.exe, vlm2.exe, lightsynth.exe = the Lightshow, and the
# two cores beside them), Trip-A-Tron\tripatron.exe. Neon and Neon Rev have their own builds (tools/lightsynth).
# Windows only here (its macOS port's parts are kept in the sources, not built).

set(LS_DIR ${CMAKE_SOURCE_DIR}/src/lightsynth)
set(LS_OUT ${CMAKE_BINARY_DIR}/lightsynth)
set(LS_MINIZ ${CMAKE_SOURCE_DIR}/third_party/virtualjaguar/deps/libchdr/deps/miniz-3.1.1)   # (the Atari fold's copy)

add_library(lscommon STATIC ${LS_DIR}/settings.cpp ${LS_DIR}/volume.cpp ${LS_DIR}/runlog.cpp ${LS_DIR}/menu.cpp
            ${LS_DIR}/pixfont.cpp src/sansfont.cpp src/sansfont_data.cpp src/padnames.cpp ${LS_DIR}/controls.cpp ${LS_DIR}/crt.cpp ${LS_DIR}/crt_menu.cpp ${LS_DIR}/music.cpp
            ${LS_DIR}/miniaudio_impl.cpp ${LS_DIR}/show_pad.cpp
            # the games' own music, played in the program (src/musicbox/player.h; not in the Lightsynth Collection)
            src/musicbox/albums.cpp src/musicbox/own_music.cpp src/musicbox/player.cpp src/musicbox/steam_win.cpp src/musicbox/wma_win.cpp src/tempest/t3k_runtime/stb_vorbis.c
            third_party/vice-libretro/libretro-common/formats/mod/rmodtracker.c)
target_include_directories(lscommon PUBLIC ${LS_DIR} ${CMAKE_SOURCE_DIR}/third_party/miniaudio)
target_include_directories(lscommon PRIVATE ${CMAKE_SOURCE_DIR}/third_party/vice-libretro/libretro-common/include
                           ${CMAKE_SOURCE_DIR}/src/tempest/t3k_runtime)
target_link_libraries(lscommon PUBLIC SDL3::SDL3-static)
target_compile_definitions(lscommon PUBLIC _CRT_SECURE_NO_WARNINGS _USE_MATH_DEFINES)

# The Virtual Light Machine, native (no Virtual Jaguar: Lightsynth's emulated check build vlmcheck is not built here)
add_library(vlmnative STATIC ${LS_DIR}/vlm_cart.cpp ${LS_DIR}/vlm_beta.cpp ${LS_DIR}/vlm_params.cpp ${LS_DIR}/vlm_audio.cpp
            ${LS_DIR}/vlm_alpha.cpp ${LS_DIR}/vlm_delta.cpp ${LS_DIR}/vlm_sigma.cpp ${LS_DIR}/vlm_epsilon.cpp
            ${LS_DIR}/vlm_theta.cpp ${LS_DIR}/vlm_gamma.cpp ${LS_DIR}/vlm_fft.cpp ${LS_DIR}/vlm_machine.cpp
            ${LS_DIR}/vlm_picture.cpp ${LS_DIR}/vlm_pad.cpp ${LS_DIR}/vlm_engine.cpp ${LS_DIR}/vlm_blit.cpp
            ${LS_DIR}/vlm_frame.cpp ${LS_DIR}/vlm_depth.cpp)
target_include_directories(vlmnative PUBLIC ${LS_DIR})
target_compile_definitions(vlmnative PUBLIC _CRT_SECURE_NO_WARNINGS _USE_MATH_DEFINES)
add_executable(vlm WIN32 ${CMAKE_SOURCE_DIR}/src/exhibit.cpp ${LS_DIR}/vlm_main.cpp ${LS_DIR}/vlm_menu.cpp ${LS_DIR}/vlm_fx.cpp
               ${CMAKE_SOURCE_DIR}/res/lightsynth/vlm.rc)
target_link_libraries(vlm PRIVATE vlmnative lscommon winmm ws2_32)

# Psychedelia and Colourspace: one program on the VICE / Atari800 cores, two exes (each its own icon)
add_library(synth8 OBJECT ${LS_DIR}/synth8_main.cpp ${LS_DIR}/synth8_play.cpp ${LS_DIR}/flash_guard.cpp
            ${LS_DIR}/synth8_hud.cpp ${LS_DIR}/performer.cpp ${LS_DIR}/motion.cpp ${LS_DIR}/lr_host.cpp
            ${CMAKE_SOURCE_DIR}/src/exhibit.cpp)   # (the museum's link: --exhibit=PORT)
target_link_libraries(synth8 PRIVATE lscommon)
foreach(t psychedelia colourspace)
  add_executable(${t} WIN32 $<TARGET_OBJECTS:synth8> ${CMAKE_SOURCE_DIR}/res/lightsynth/${t}.rc)
  target_link_libraries(${t} PRIVATE lscommon opengl32 winmm ws2_32)
endforeach()

# lightsynth.exe: the Lightsynth launcher, here the Lightshow (our tile starts it with --lightshow)
add_executable(lightsynth WIN32 ${LS_DIR}/ls_launcher.cpp ${LS_DIR}/ls_view.cpp ${LS_DIR}/ls_show.cpp
               ${LS_DIR}/mix_capture.cpp ${LS_DIR}/steam_shortcut.cpp ${CMAKE_SOURCE_DIR}/res/lightsynth/lightsynth.rc)
target_link_libraries(lightsynth PRIVATE lscommon d3d11 dxgi dwmapi windowsapp)

# VLM-2 (Nuon): native from the user's firmware
add_library(vlm2core STATIC ${LS_DIR}/vlm2_firmware.cpp ${LS_DIR}/vlm2_bank.cpp ${LS_DIR}/vlm2_state.cpp
            ${LS_DIR}/vlm2_render.cpp ${LS_DIR}/vlm2_control.cpp ${LS_DIR}/vlm2_feed.cpp ${LS_DIR}/vlm2_kernel.cpp
            ${LS_DIR}/vlm2_engine.cpp ${LS_DIR}/vlm2_hd.cpp ${LS_DIR}/vlm2_gpu.cpp ${LS_MINIZ}/miniz.c)
target_include_directories(vlm2core PUBLIC ${LS_DIR} ${LS_MINIZ})
target_compile_definitions(vlm2core PRIVATE MINIZ_NO_TIME _CRT_SECURE_NO_WARNINGS)
target_link_libraries(vlm2core PUBLIC SDL3::SDL3-static)
set_source_files_properties(${LS_MINIZ}/miniz.c PROPERTIES COMPILE_OPTIONS -w)
add_executable(vlm2 WIN32 ${CMAKE_SOURCE_DIR}/src/exhibit.cpp ${LS_DIR}/vlm2_main.cpp ${LS_DIR}/vlm2_depth.cpp ${LS_DIR}/vlm2_menu.cpp ${CMAKE_SOURCE_DIR}/res/lightsynth/vlm2.rc)
target_link_libraries(vlm2 PRIVATE vlm2core lscommon ws2_32)
# (a check, not shipped: how much each effect strobes - tools/lightsynth/vlm2_flash.py)
add_executable(vlm2_flash EXCLUDE_FROM_ALL ${CMAKE_SOURCE_DIR}/tools/lightsynth/vlm2_flash.cpp)
target_link_libraries(vlm2_flash PRIVATE vlm2core)

set_target_properties(vlm psychedelia colourspace lightsynth vlm2 PROPERTIES RUNTIME_OUTPUT_DIRECTORY ${LS_OUT})

# The cores beside them (tools/build_cores.sh: x64 for Psychedelia, atari800 for Colourspace -> build\cores\)
add_custom_target(lightsynth_cores ALL
  COMMAND ${CMAKE_COMMAND} -E make_directory ${LS_OUT}
  COMMAND ${CMAKE_COMMAND} -E copy_if_different ${CMAKE_BINARY_DIR}/cores/vice_x64_libretro.dll
          ${CMAKE_BINARY_DIR}/cores/atari800_libretro.dll ${LS_OUT}
  DEPENDS psychedelia)

# Trip-A-Tron (+ Colourspace ST): tripatron.exe, our own ST machine on Musashi (src/lightsynth/tripatron; its own
# CMakeLists.txt is kept for reference: this is it, on the repo's SDL / Musashi / miniaudio). Its own Musashi build
# (trip_musashi: its m68kconf.h and state code; the same Musashi sources as the Atari fold's). Out:
# build\lightsynth\Trip-A-Tron\ (the Lightshow finds it there, as in a Lightsynth package).
set(TRIP_DIR ${LS_DIR}/tripatron)
set(TRIP_MUSASHI_GEN ${CMAKE_BINARY_DIR}/trip_musashi)
file(MAKE_DIRECTORY ${TRIP_MUSASHI_GEN})
foreach(f m68k.h m68kcpu.h m68kcpu.c m68kdasm.c m68kfpu.c m68kmmu.h m68k_in.c m68kmake.c)
  configure_file(${CMAKE_SOURCE_DIR}/third_party/musashi/${f} ${TRIP_MUSASHI_GEN}/${f} COPYONLY)
endforeach()
file(COPY ${CMAKE_SOURCE_DIR}/third_party/musashi/softfloat DESTINATION ${TRIP_MUSASHI_GEN})
configure_file(${TRIP_DIR}/src/musashi/m68kconf.h ${TRIP_MUSASHI_GEN}/m68kconf.h COPYONLY)
add_executable(trip_m68kmake ${TRIP_MUSASHI_GEN}/m68kmake.c)
target_compile_definitions(trip_m68kmake PRIVATE _CRT_SECURE_NO_WARNINGS)
add_custom_command(
  OUTPUT ${TRIP_MUSASHI_GEN}/m68kops.c ${TRIP_MUSASHI_GEN}/m68kops.h
  COMMAND trip_m68kmake ${TRIP_MUSASHI_GEN} ${TRIP_MUSASHI_GEN}/m68k_in.c
  DEPENDS trip_m68kmake ${TRIP_MUSASHI_GEN}/m68k_in.c
  WORKING_DIRECTORY ${TRIP_MUSASHI_GEN})
add_library(trip_musashi STATIC ${TRIP_MUSASHI_GEN}/m68kcpu.c ${TRIP_MUSASHI_GEN}/m68kdasm.c ${TRIP_MUSASHI_GEN}/m68kops.c
            ${TRIP_MUSASHI_GEN}/softfloat/softfloat.c ${TRIP_DIR}/src/musashi_state.c)
target_include_directories(trip_musashi PUBLIC ${TRIP_MUSASHI_GEN})
target_compile_definitions(trip_musashi PRIVATE _CRT_SECURE_NO_WARNINGS)
target_compile_options(trip_musashi PRIVATE -w)
set(PROJECT_VERSION_MAJOR 3)   # (Trip-A-Tron's own version, as its CMakeLists: 3.0.1)
set(PROJECT_VERSION_MINOR 0)
set(PROJECT_VERSION_PATCH 1)
file(READ ${TRIP_DIR}/res/tripatron.rc.in TRIP_RC_TEXT)
string(REPLACE "@CMAKE_SOURCE_DIR@" "${TRIP_DIR}" TRIP_RC_TEXT "${TRIP_RC_TEXT}")
string(CONFIGURE "${TRIP_RC_TEXT}" TRIP_RC_TEXT @ONLY)
file(WRITE ${CMAKE_BINARY_DIR}/tripatron.rc "${TRIP_RC_TEXT}")
add_executable(tripatron WIN32 ${CMAKE_BINARY_DIR}/tripatron.rc
  ${CMAKE_SOURCE_DIR}/src/exhibit.cpp   # (the museum's link: --exhibit=PORT; this repo's addition)
  ${TRIP_DIR}/src/main.cpp ${TRIP_DIR}/src/machine.cpp ${TRIP_DIR}/src/cpu_musashi.cpp ${TRIP_DIR}/src/ym2149.cpp
  ${TRIP_DIR}/src/disk.cpp ${TRIP_DIR}/src/input.cpp ${TRIP_DIR}/src/tripatron.cpp ${TRIP_DIR}/src/music.cpp
  ${TRIP_DIR}/src/motion.cpp ${TRIP_DIR}/src/flash_guard.cpp ${TRIP_DIR}/src/cspace.cpp ${TRIP_DIR}/src/kml.cpp
  ${TRIP_DIR}/src/show_pad.cpp ${TRIP_DIR}/src/miniaudio_impl.cpp ${TRIP_DIR}/src/games.cpp ${TRIP_DIR}/src/pad.cpp
  ${TRIP_DIR}/src/crt.cpp ${TRIP_DIR}/src/savestate.cpp ${TRIP_DIR}/src/settings.cpp ${TRIP_DIR}/src/settings_menu.cpp
  ${TRIP_DIR}/src/lsmenu.cpp src/sansfont.cpp src/sansfont_data.cpp src/padnames_auto.cpp ${TRIP_DIR}/src/glyphs.cpp ${TRIP_DIR}/src/log.cpp
  ${TRIP_DIR}/src/crash.cpp
  src/musicbox/albums.cpp src/musicbox/own_music.cpp src/musicbox/player.cpp src/musicbox/steam_win.cpp src/musicbox/wma_win.cpp src/tempest/t3k_runtime/stb_vorbis.c
            third_party/vice-libretro/libretro-common/formats/mod/rmodtracker.c)
target_link_libraries(tripatron PRIVATE SDL3::SDL3-static trip_musashi)
if(WIN32)
  target_link_libraries(tripatron PRIVATE ws2_32)   # (src/exhibit.cpp)
endif()
target_include_directories(tripatron PRIVATE ${CMAKE_SOURCE_DIR}/third_party/miniaudio
                           ${CMAKE_SOURCE_DIR}/third_party/vice-libretro/libretro-common/include ${CMAKE_SOURCE_DIR}/src/tempest/t3k_runtime)
set_source_files_properties(${TRIP_DIR}/src/miniaudio_impl.cpp PROPERTIES COMPILE_OPTIONS "-w")
target_compile_definitions(tripatron PRIVATE _CRT_SECURE_NO_WARNINGS)
set_target_properties(tripatron PROPERTIES RUNTIME_OUTPUT_DIRECTORY ${LS_OUT}/Trip-A-Tron)

# Neon: native Neon (neon_lite) is built by its own script - ~10 min, from the user's dash.xex (Lightsynth\Neon\) with
# the ReXGlue SDK as its code generator (src/lightsynth/neon/third_party, not in git; NOTES.md "The Lightsynth fold"):
#   powershell -File src\lightsynth\neon\Tools\package_portable.ps1   -> src\lightsynth\neon\dist\Neon\
# and copied from there to build\lightsynth\Neon\ by every build, when it has been made.
if(EXISTS ${LS_DIR}/neon/dist/Neon/neon.exe)
  add_custom_target(lightsynth_neon ALL
    COMMAND ${CMAKE_COMMAND} -E copy_directory ${LS_DIR}/neon/dist/Neon ${LS_OUT}/Neon)
endif()

# Neon Rev: Gridrunner Revolution's 32-bit d3d9.dll (src/lightsynth/neonrev/build.bat, from build.bat: the x86
# compiler) -> build\lightsynth\Neon Rev\.
