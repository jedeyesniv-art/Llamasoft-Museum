# The reconstructed game is ordinary native C++ and uses the collection's GPU
# renderer. The disc supplies original data; no Nuance DLL or BIOS is loaded.
add_executable(t3k WIN32 src/exhibit.cpp src/tempest/t3k_main.cpp
  src/tempest/t3k_runtime/native_frame_integration.cpp src/tempest/t3k_runtime/native_frame_platform.cpp
  src/tempest/t3k_runtime/native_renderer_bridge.cpp src/tempest/t3k_runtime/disc_image.cpp
  src/tempest/t3k_runtime/stb_vorbis.c
  src/tempest/t3k_native.cpp src/tempest/t3k_scores.cpp src/tempest/t3k_menu.cpp
  src/tempest/volume.cpp src/tempest/audio_pace.cpp src/tempest/runlog.cpp src/tempest/settings.cpp src/tempest/menu.cpp src/sansfont.cpp src/sansfont_data.cpp src/padnames.cpp
  src/tempest/controls.cpp src/tempest/pads.cpp src/tempest/crt.cpp src/tempest/crt_menu.cpp res/tempest/t2k.rc)
target_compile_definitions(t3k PRIVATE _CRT_SECURE_NO_WARNINGS _USE_MATH_DEFINES)
target_link_libraries(t3k PRIVATE SDL3::SDL3-static ws2_32)
if(WIN32)
  target_link_libraries(t3k PRIVATE winmm)
endif()

include(CTest)
if(BUILD_TESTING)
  add_executable(t3k_checkpoint_test src/tempest/tests/t3k_checkpoint.cpp)
  target_include_directories(t3k_checkpoint_test PRIVATE src/tempest)
  target_compile_definitions(t3k_checkpoint_test PRIVATE _CRT_SECURE_NO_WARNINGS _USE_MATH_DEFINES)
  target_link_libraries(t3k_checkpoint_test PRIVATE SDL3-static)
  add_test(NAME t3k_checkpoint COMMAND t3k_checkpoint_test)
endif()

option(TEMPEST_T3K_REFERENCE_TESTS "Build external original-reference replay tools (no game data included)" OFF)
if(TEMPEST_T3K_REFERENCE_TESTS)
  add_executable(t3k_idle_benchmark src/tempest/tests/native_idle_benchmark.cpp src/tempest/settings.cpp
    src/tempest/t3k_runtime/native_renderer_bridge.cpp src/tempest/t3k_runtime/native_frame_integration.cpp
    src/tempest/t3k_runtime/native_frame_platform.cpp src/tempest/t3k_runtime/disc_image.cpp
    src/tempest/t3k_runtime/stb_vorbis.c src/tempest/t3k_native.cpp)
  target_include_directories(t3k_idle_benchmark PRIVATE src/tempest/t3k_runtime)
  target_compile_definitions(t3k_idle_benchmark PRIVATE _USE_MATH_DEFINES _CRT_SECURE_NO_WARNINGS)
  target_link_libraries(t3k_idle_benchmark PRIVATE SDL3::SDL3-static)
  add_executable(t3k_renderer_replay src/tempest/tests/native_renderer_replay.cpp src/tempest/t3k_runtime/native_renderer_bridge.cpp src/tempest/t3k_native.cpp)
  target_include_directories(t3k_renderer_replay PRIVATE src/tempest/t3k_runtime)
  target_compile_definitions(t3k_renderer_replay PRIVATE _USE_MATH_DEFINES _CRT_SECURE_NO_WARNINGS)
  target_link_libraries(t3k_renderer_replay PRIVATE SDL3::SDL3-static)
  foreach(kind jump whole_frame)
    add_executable(t3k_${kind}_replay src/tempest/tests/native_${kind}_replay.cpp
      src/tempest/t3k_runtime/native_renderer_bridge.cpp src/tempest/t3k_runtime/native_frame_integration.cpp
      src/tempest/t3k_runtime/native_frame_platform.cpp src/tempest/t3k_runtime/disc_image.cpp
      src/tempest/t3k_runtime/stb_vorbis.c src/tempest/t3k_native.cpp)
    target_include_directories(t3k_${kind}_replay PRIVATE src/tempest/t3k_runtime)
    target_compile_definitions(t3k_${kind}_replay PRIVATE _USE_MATH_DEFINES _CRT_SECURE_NO_WARNINGS)
    target_link_libraries(t3k_${kind}_replay PRIVATE SDL3::SDL3-static)
  endforeach()
endif()

if(BUILD_TESTING)
  add_executable(t3k_controls_test src/tempest/tests/t3k_controls.cpp src/tempest/t3k_menu.cpp src/tempest/settings.cpp
    src/tempest/menu.cpp src/tempest/controls.cpp src/tempest/pads.cpp src/sansfont.cpp src/sansfont_data.cpp src/padnames.cpp src/tempest/crt.cpp src/tempest/crt_menu.cpp)
  target_include_directories(t3k_controls_test PRIVATE src/tempest)
  target_compile_definitions(t3k_controls_test PRIVATE _USE_MATH_DEFINES _CRT_SECURE_NO_WARNINGS)
  target_link_libraries(t3k_controls_test PRIVATE SDL3::SDL3-static)
  add_test(NAME t3k_controls COMMAND t3k_controls_test)
  add_executable(t3k_disc_warm_test src/tempest/tests/t3k_disc_warm.cpp src/tempest/t3k_runtime/disc_image.cpp src/tempest/t3k_runtime/stb_vorbis.c)
  target_include_directories(t3k_disc_warm_test PRIVATE src/tempest)
  target_compile_definitions(t3k_disc_warm_test PRIVATE _CRT_SECURE_NO_WARNINGS)
  add_test(NAME t3k_disc_warm COMMAND t3k_disc_warm_test "${CMAKE_SOURCE_DIR}/Tempest/Tempest 3000.nuz")   # (the fold: Tempest\)
endif()

# The legacy cache name is retained for existing build configurations.
# Normal builds now ship the validated scene profile and framerate selector.
option(TEMPEST_T3K_TIMING_RESEARCH "Native scene timing and framerate selection (no interpolation)" ON)
if(TEMPEST_T3K_TIMING_RESEARCH)
  target_compile_definitions(t3k PRIVATE TEMPEST_T3K_TIMING_RESEARCH=1)
endif()

if(TEMPEST_T3K_REFERENCE_TESTS)
  add_executable(t3k_timing_render_test src/tempest/tests/t3k_timing_render.cpp
    src/tempest/t3k_runtime/native_renderer_bridge.cpp src/tempest/t3k_native.cpp)
  target_include_directories(t3k_timing_render_test PRIVATE src/tempest/t3k_runtime)
  target_compile_definitions(t3k_timing_render_test PRIVATE _USE_MATH_DEFINES _CRT_SECURE_NO_WARNINGS)
  target_link_libraries(t3k_timing_render_test PRIVATE SDL3::SDL3-static)
endif()

if(BUILD_TESTING)
  add_executable(t3k_fractional_motion_test src/tempest/tests/t3k_fractional_motion.cpp)
  target_include_directories(t3k_fractional_motion_test PRIVATE src/tempest)
  add_test(NAME t3k_fractional_motion COMMAND t3k_fractional_motion_test)
  add_executable(t3k_cycle_contracts_test src/tempest/tests/t3k_cycle_contracts.cpp)
  target_include_directories(t3k_cycle_contracts_test PRIVATE src/tempest)
  target_compile_definitions(t3k_cycle_contracts_test PRIVATE _USE_MATH_DEFINES _CRT_SECURE_NO_WARNINGS)
  target_link_libraries(t3k_cycle_contracts_test PRIVATE SDL3::SDL3-static)
  add_test(NAME t3k_cycle_contracts COMMAND t3k_cycle_contracts_test)
endif()
