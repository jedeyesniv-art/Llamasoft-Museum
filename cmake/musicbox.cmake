# THE MUSIC BOX (src/musicbox): build\musicbox.exe - the games' own music read live out of the visitor's copies
# (Tempest 2000's modules in the cartridge, Tempest 3000's Ogg streams, TxK, Tempest 4000's ADPCM, the WAVs inside
# Polybius' and Moose Life's .larch ...) as one plain WAV, for the museum's music picker (src/museum/music.gd), and
# the PC's own sound as levels (--listen). A console program: the museum starts it with no window.
add_executable(musicbox src/musicbox/musicbox.cpp src/musicbox/albums.cpp src/musicbox/own_music.cpp src/musicbox/wma_win.cpp src/musicbox/musicbox_listen.cpp
               src/tempest/t3k_runtime/stb_vorbis.c
               third_party/vice-libretro/libretro-common/formats/mod/rmodtracker.c)
target_include_directories(musicbox PRIVATE third_party/vice-libretro/libretro-common/include third_party/miniaudio
                           src/tempest/t3k_runtime)
set_source_files_properties(src/tempest/t3k_runtime/stb_vorbis.c TARGET_DIRECTORY musicbox
                            PROPERTIES COMPILE_OPTIONS "-Wno-tautological-compare")   # (stb's own code)
if(WIN32)
  target_link_libraries(musicbox PRIVATE ole32 winmm)
endif()
