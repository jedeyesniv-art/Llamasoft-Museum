# THE THEATRE'S FILM PLAYER (src/filmbox): build\filmbox.exe - Heart of Neon's trailer, and the film itself where the
# visitor has it, on the holodeck's screen. FFmpeg cut down to its decoders, linked in: tools/museum/build_ffmpeg.sh
# makes it once (third_party/ffmpeg/out-win64); without it the program is left out and the museum says so.
set(_FF ${CMAKE_SOURCE_DIR}/third_party/ffmpeg/out-win64)
if(WIN32 AND EXISTS ${_FF}/lib/avcodec.lib)
  add_executable(filmbox WIN32 src/filmbox/filmbox.cpp src/filmbox/filmbox_libs.cpp src/exhibit.cpp src/sansfont_data.cpp)
  target_link_libraries(filmbox PRIVATE $<COMPILE_ONLY:SDL3::SDL3-static>)   # (sansfont.h names its types; none of it is used)
  target_include_directories(filmbox PRIVATE ${_FF}/include third_party/miniaudio src)
  target_compile_definitions(filmbox PRIVATE _CRT_SECURE_NO_WARNINGS NOMINMAX)
  set_source_files_properties(src/filmbox/filmbox_libs.cpp PROPERTIES COMPILE_OPTIONS "-w")
  foreach(l avformat avcodec swscale swresample avutil)
    target_link_libraries(filmbox PRIVATE ${_FF}/lib/${l}.lib)
  endforeach()
  target_link_libraries(filmbox PRIVATE ws2_32 bcrypt ole32 user32 shell32 winmm)
else()
  message(STATUS "filmbox: no FFmpeg (bash tools/museum/build_ffmpeg.sh) - the theatre's film player is left out")
endif()
