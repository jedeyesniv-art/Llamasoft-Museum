cmake_minimum_required(VERSION 3.24)
project(LlamasoftMuseum VERSION 1.4.1 LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
  set(CMAKE_BUILD_TYPE Release)
endif()
set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")

# SDL3, static (3.4.16, as in the other collections).
set(SDL_SHARED OFF CACHE BOOL "" FORCE)
set(SDL_STATIC ON CACHE BOOL "" FORCE)
set(SDL_TEST_LIBRARY OFF CACHE BOOL "" FORCE)
set(SDL_EXAMPLES OFF CACHE BOOL "" FORCE)
add_subdirectory("${CMAKE_SOURCE_DIR}/third_party/SDL" "${CMAKE_BINARY_DIR}/sdl" EXCLUDE_FROM_ALL)

# The shared pieces every game program uses (from the Tempest Collection).
# res/utf8.manifest (in a program's sources, merged into its manifest by the linker): its narrow code page is UTF-8 -
# paths with accents or non-Latin letters work (the Gridrunner Collection's fix, 2026-12-06: a player's report).
add_library(common STATIC src/menu.cpp src/pixfont.cpp src/sansfont.cpp src/sansfont_data.cpp src/controls.cpp src/pads.cpp src/padnames.cpp src/settings.cpp src/volume.cpp
            src/runlog.cpp src/crt.cpp src/crt_menu.cpp src/radial.cpp src/exhibit.cpp src/scores.cpp)
target_include_directories(common PUBLIC src)
target_link_libraries(common PUBLIC SDL3::SDL3-static)
if(WIN32)
  target_link_libraries(common PUBLIC ws2_32)   # (src/exhibit.cpp: the museum's link)
endif()
target_compile_definitions(common PUBLIC _CRT_SECURE_NO_WARNINGS _USE_MATH_DEFINES)

# The native 8-bit ports: our 6502 core (src/native) and its test (Klaus Dormann's functional test, fetched to logs\).
add_library(m6502 STATIC src/native/m6502.cpp)
target_include_directories(m6502 PUBLIC src/native)
# reSID (GPL-2, from VICE 3.10: third_party/resid, unmodified) - the SID for the native C64 ports
# (the classic filter.cc; filter8580new.cc is VICE's alternative for the 8580 - one or the other)
file(GLOB RESID_SRC third_party/resid/*.cc)
list(FILTER RESID_SRC EXCLUDE REGEX "filter8580new")
add_library(resid STATIC ${RESID_SRC})
target_include_directories(resid PUBLIC third_party/resid)
target_compile_options(resid PRIVATE -w)
add_executable(m6502_test tests/m6502_test.cpp)
target_link_libraries(m6502_test PRIVATE m6502)
# The launcher's updater (src/update): its test, driven by tools/update_check.py.
# The online scores' client against server/scores (tools/scores_online_check.py)
add_executable(scores_online_test tests/scores_online_test.cpp src/scores_online.cpp src/update/net_win.cpp)
target_include_directories(scores_online_test PRIVATE src)
target_link_libraries(scores_online_test PRIVATE winhttp)
add_executable(update_test tests/update_test.cpp src/update/update.cpp src/update/fetch.cpp src/update/latest.cpp src/update/net_win.cpp)
target_include_directories(update_test PRIVATE src)
target_link_libraries(update_test PRIVATE zlib_inflate winhttp)
add_executable(wine_prefix_test tests/wine_prefix_test.cpp src/wine_prefix.cpp src/launcher_win.cpp)

# retro8.exe: the 8-bit versions through the VICE / Atari800 libretro cores (DLLs in build\cores\, built with
# tools/build_cores.sh).
add_library(zlib_inflate STATIC third_party/zlib/adler32.c third_party/zlib/crc32.c third_party/zlib/inffast.c
            third_party/zlib/inflate.c third_party/zlib/inftrees.c third_party/zlib/zutil.c)
target_include_directories(zlib_inflate PUBLIC third_party/zlib)
target_compile_options(zlib_inflate PRIVATE -w)
add_executable(retro8 WIN32 src/retro8_main.cpp src/games8.cpp src/scores8.cpp src/stick.cpp src/lr_host.cpp src/unzip.cpp src/native/c64lite.cpp
  src/native/gr64_view.cpp src/native/vic20lite.cpp src/native/vicsound.cpp src/native/gr20_view.cpp
  src/native/mx_view.cpp src/native/vr64_view.cpp src/native/c16lite.cpp src/native/vr16_view.cpp
  src/native/atarilite.cpp src/native/gra8_view.cpp src/native/amca8_view.cpp src/native/lz20_view.cpp
  src/native/lz64_view.cpp src/native/plain_view.cpp src/native/aa20_view.cpp src/native/hg_view.cpp
  src/native/cell_view.cpp src/native/mll20_view.cpp src/native/abd20_view.cpp src/native/trx20_view.cpp src/native/rox20_view.cpp src/native/rat20_view.cpp src/native/dfx20_view.cpp
  src/native/blitz20_view.cpp src/native/zxlite.cpp src/native/zx_screen.cpp
  src/native/sdfx_view.cpp src/native/hbh_view.cpp
  src/native/amc_view.cpp src/native/hb_view.cpp src/native/anc_view.cpp src/native/rmc_view.cpp src/native/sis_view.cpp src/native/romc_view.cpp src/native/mll_view.cpp src/native/rox64_view.cpp
  src/native/ml_view.cpp src/native/bx_view.cpp
  src/native/ia_view.cpp res/utf8.manifest)
# Deflex and Hover Bovver 2 without Windows (src/pocketpc: our 386 and the Windows calls they make): Android, later Linux.
# On Windows the launcher runs the programs themselves (src/pcvm); this is here to be tested against them.
add_executable(pocketpc src/pocketpc/main.cpp src/pocketpc/vm.cpp src/pocketpc/x86.cpp src/unzip.cpp)
target_link_libraries(pocketpc PRIVATE common zlib_inflate)
# atarilite's OS ROM: AltirraOS XL (Avery Lee, permissive licence) as atari800 carries it, compiled in.
add_library(altirraos STATIC third_party/atari800/atari800/src/roms/altirraos_xl.c)
target_include_directories(altirraos PRIVATE src/native/a8os)
# vic20lite runs the VIC-20's own ROMs: VICE's copies (fetched with vice-libretro), next to the program in roms/vic20.
file(COPY third_party/vice-libretro/vice/data/VIC20/kernal.901486-06.bin
          third_party/vice-libretro/vice/data/VIC20/kernal.901486-07.bin
          third_party/vice-libretro/vice/data/VIC20/basic-901486-01.bin
          third_party/vice-libretro/vice/data/VIC20/chargen-901460-03.bin
     DESTINATION ${CMAKE_BINARY_DIR}/roms/vic20)
# c64lite too (the C64's ROMs - KERNAL 901227-03 as VICE's C64 models): roms/c64.
file(COPY third_party/vice-libretro/vice/data/C64/kernal-901227-03.bin
          third_party/vice-libretro/vice/data/C64/basic-901226-01.bin
          third_party/vice-libretro/vice/data/C64/chargen-901225-01.bin
     DESTINATION ${CMAKE_BINARY_DIR}/roms/c64)
# c16lite (the C16's ROMs - KERNAL 318004-05 PAL / 318005-05 NTSC, BASIC 318006-01 as VICE's C16 models): roms/c16.
file(COPY third_party/vice-libretro/vice/data/PLUS4/kernal-318004-05.bin
          third_party/vice-libretro/vice/data/PLUS4/kernal-318005-05.bin
          third_party/vice-libretro/vice/data/PLUS4/basic-318006-01.bin
     DESTINATION ${CMAKE_BINARY_DIR}/roms/c16)
# zxlite (the Spectrum's 48K ROM: Amstrad's, free to distribute with emulators - Fuse's copy): roms/zx. Its Z80 is
# floooh/chips' z80.h (zlib licence; fetched to third_party/chips).
file(COPY third_party/fuse-libretro/fuse/roms/48.rom DESTINATION ${CMAKE_BINARY_DIR}/roms/zx)
target_include_directories(retro8 PRIVATE third_party/chips)
target_link_libraries(retro8 PRIVATE common zlib_inflate m6502 resid altirraos opengl32 winmm)

# WebP pictures read (libwebp's decoder alone, BSD 3-Clause): the games' documents in the launcher (src/launcher_docs.cpp).
file(GLOB WEBP_DEC third_party/libwebp/src/dec/*.c third_party/libwebp/src/dsp/*.c third_party/libwebp/src/utils/*.c)
list(FILTER WEBP_DEC EXCLUDE REGEX "/(cost|enc|lossless_enc|ssim)[^/]*\\.c$|_encode_utils\\.c$|bit_writer_utils\\.c$|quant_levels_utils\\.c$|_(neon|msa|mips32|mips_dsp_r2)\\.c$")
add_library(webp_dec STATIC ${WEBP_DEC})
target_include_directories(webp_dec PUBLIC third_party/libwebp)
target_compile_options(webp_dec PRIVATE -w)
foreach(f ${WEBP_DEC})   # (these run only on a processor that has them: libwebp asks it first)
  if(f MATCHES "_sse41\\.c$")
    set_source_files_properties(${f} PROPERTIES COMPILE_OPTIONS "-msse4.1")
  elseif(f MATCHES "_avx2\\.c$")
    set_source_files_properties(${f} PROPERTIES COMPILE_OPTIONS "-mavx2")
  endif()
endforeach()

# llamasoft.exe (the collection's exe in the play folder, named in src/collection.h): the launcher - picks a game
# and starts its program (retro8.exe --game=<version>), another collection's, or Steam.
add_executable(llamasoft WIN32 src/launcher.cpp src/launcher_view.cpp src/launcher_docs.cpp src/launcher_scores.cpp src/scores_online.cpp src/launcher_sound.cpp src/launcher_win.cpp src/vr_runtime.cpp src/wine_prefix.cpp
               src/update/update.cpp src/update/fetch.cpp src/update/latest.cpp src/update/net_win.cpp
               src/catalogue.cpp src/gamefiles.cpp src/games8.cpp src/games_text.cpp src/museum_start.cpp src/save_import.cpp src/steam_shortcut.cpp src/unzip.cpp src/minotaur/minotaur.cpp src/minotaur/mrvr/mrvr.cpp src/lightsynth/ls_tiles.cpp src/tempest/tempest_tiles.cpp src/tempest/t3k_compress.cpp src/tempest/t3k_runtime/stb_vorbis.c
               third_party/qrcodegen/qrcodegen.cpp res/collection.rc
               res/utf8.manifest)
target_link_libraries(llamasoft PRIVATE common zlib_inflate webp_dec winmm advapi32 ws2_32 winhttp)
set_source_files_properties(res/collection.rc PROPERTIES OBJECT_DEPENDS ${CMAKE_SOURCE_DIR}/res/collection.ico)   # (a new icon: built in again)
# The game files table (tools/gamefiles.py): beside the launcher, read by src/gamefiles.cpp.
configure_file(res/gamefiles.tsv ${CMAKE_BINARY_DIR}/gamefiles.tsv COPYONLY)
configure_file(res/credits.txt ${CMAKE_BINARY_DIR}/credits.txt COPYONLY)   # (the credits page: Back > Credits)
target_include_directories(llamasoft PRIVATE src/tempest/t3k_runtime)   # stb_vorbis.c: T3K disc compression's check
set_source_files_properties(src/tempest/t3k_runtime/stb_vorbis.c TARGET_DIRECTORY llamasoft
                            PROPERTIES COMPILE_OPTIONS "-Wno-tautological-compare")   # (stb's own code)

# Llamasoft on the Atari: llamatron.exe and d2k.exe (cmake/atari.cmake)
enable_language(RC)
include(cmake/atari.cmake)
include(cmake/gridrunner.cmake)
include(cmake/lightsynth.cmake)
# The Tempest Collection (folded in 2026-12-14): build\tempest\ (cmake/tempest.cmake)
include(cmake/tempest.cmake)
# The museum: a VR game as an exhibit (cmake/vrexhibit.cmake)
include(cmake/vrexhibit.cmake)
include(cmake/introskip.cmake)
# The museum's music box: the games' own music, read live (cmake/musicbox.cmake)
include(cmake/musicbox.cmake)
# The theatre's film player: Heart of Neon (cmake/filmbox.cmake)
include(cmake/filmbox.cmake)

# The museum's starter: its programs started by a small process (cmake/starter.cmake)
include(cmake/starter.cmake)
