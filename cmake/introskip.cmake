# The launcher's helper for Akka Arrh and I, Robot, Polybius and Moose Life (src/introskip): OUR xinput1_4.dll, copied beside the Steam game -
# the pad passed through to Windows' own, its intros and warnings run through fast (src/intro_skip.h). Out:
# build\introskip\ (the launcher takes it from there: kSteamHelpers).
add_library(introskip_xinput SHARED src/introskip/xinput.cpp src/introskip/xinput1_4.def)
set_target_properties(introskip_xinput PROPERTIES OUTPUT_NAME xinput1_4 PREFIX ""
                      RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/introskip
                      ARCHIVE_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/introskip)
target_compile_definitions(introskip_xinput PRIVATE _CRT_SECURE_NO_WARNINGS NOMINMAX)
target_link_libraries(introskip_xinput PRIVATE user32 gdi32 ole32)
