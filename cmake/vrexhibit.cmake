# A VR game as an exhibit in the museum (src/vrexhibit), run from its Steam install (2026-12-20: no copies):
#   build\vrexhibit\xinput1_4.dll       the stand-in (OpenVR 1.3.22: Minotaur Arcade; the arcade's Akka Arrh, I, Robot)
#   build\vrexhibit\1.8\xinput1_4.dll   the same for OpenVR 1.8.19's interfaces (Polybius, Moose Life)
#       put beside the game in its Steam folder by the museum: the game's pad, and everything else once the museum
#       started it (nothing at all otherwise: Windows' own XInput)
#   build\vrexhibit\runtime\bin\vrclient_x64.dll   the runtime the game's openvr_api.dll loads (VR_OVERRIDE): hands on
#       to the stand-in above. third_party/openvr = Valve's openvr.h (v1.3.22, 1.8.19; BSD 3-clause).
foreach(v "" "1.8")
  if(v STREQUAL "")
    set(t vrexhibit_xinput)
    set(out ${CMAKE_BINARY_DIR}/vrexhibit)
  else()
    set(t vrexhibit_xinput_1_8)
    set(out ${CMAKE_BINARY_DIR}/vrexhibit/1.8)
  endif()
  add_library(${t} SHARED src/vrexhibit/openvr_api.cpp src/vrexhibit/xinput1_4.def)
  set_target_properties(${t} PROPERTIES OUTPUT_NAME xinput1_4 PREFIX "" RUNTIME_OUTPUT_DIRECTORY ${out} ARCHIVE_OUTPUT_DIRECTORY ${out})
  target_compile_definitions(${t} PRIVATE _CRT_SECURE_NO_WARNINGS NOMINMAX)
  if(v STREQUAL "1.8")
    target_compile_definitions(${t} PRIVATE BLC_OPENVR_1_8)
  endif()
  target_link_libraries(${t} PRIVATE ws2_32 user32 gdi32 winmm ole32)
endforeach()
add_library(vrexhibit_vrclient SHARED src/vrexhibit/vrclient.cpp)
set_target_properties(vrexhibit_vrclient PROPERTIES OUTPUT_NAME vrclient_x64 PREFIX ""
                      RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/vrexhibit/runtime/bin
                      ARCHIVE_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/vrexhibit/runtime/bin)
# One program's sound recorded (process loopback): the museum's films with sound (tools/museum/film_arcade.ps1).
add_executable(proc_audio src/vrexhibit/proc_audio.cpp)
set_target_properties(proc_audio PROPERTIES RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/vrexhibit)
target_compile_definitions(proc_audio PRIVATE _CRT_SECURE_NO_WARNINGS NOMINMAX UNICODE _UNICODE)
target_link_libraries(proc_audio PRIVATE ole32 mmdevapi)
