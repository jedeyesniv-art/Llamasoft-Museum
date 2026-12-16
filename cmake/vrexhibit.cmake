# A VR game as an exhibit in the museum (src/vrexhibit): OUR openvr_api.dll, a stand-in for SteamVR's put beside a
# copy of a game that draws for a headset through OpenVR (Minotaur Arcade Volume 1: Goat Up VR) - the museum is the
# headset - and OUR xinput1_4.dll: the museum's pad as the game's. Out: build\vrexhibit\. third_party/openvr = Valve's openvr.h (v1.3.22, BSD 3-clause).
add_library(vrexhibit_openvr SHARED src/vrexhibit/openvr_api.cpp)
set_target_properties(vrexhibit_openvr PROPERTIES OUTPUT_NAME openvr_api PREFIX ""
                      RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/vrexhibit
                      ARCHIVE_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/vrexhibit)
target_compile_definitions(vrexhibit_openvr PRIVATE _CRT_SECURE_NO_WARNINGS NOMINMAX)
target_link_libraries(vrexhibit_openvr PRIVATE ws2_32 user32 gdi32 winmm)
add_library(vrexhibit_xinput SHARED src/vrexhibit/xinput.cpp)
set_target_properties(vrexhibit_xinput PROPERTIES OUTPUT_NAME xinput1_4 PREFIX ""
                      RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/vrexhibit
                      ARCHIVE_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/vrexhibit)
# The same for games that ask for OpenVR 1.8's interfaces (Polybius): third_party/openvr/1.8.19 -> build\vrexhibit\1.8\.
add_library(vrexhibit_openvr_1_8 SHARED src/vrexhibit/openvr_api.cpp)
set_target_properties(vrexhibit_openvr_1_8 PROPERTIES OUTPUT_NAME openvr_api PREFIX ""
                      RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/vrexhibit/1.8
                      ARCHIVE_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/vrexhibit/1.8)
target_compile_definitions(vrexhibit_openvr_1_8 PRIVATE _CRT_SECURE_NO_WARNINGS NOMINMAX BLC_OPENVR_1_8)
target_link_libraries(vrexhibit_openvr_1_8 PRIVATE ws2_32 user32 gdi32 winmm)
