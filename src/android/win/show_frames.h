// The macOS Lightshow's hand-over of frames (src/lightsynth/show_frames.h): nothing to hand over here.
#pragma once
#include <SDL3/SDL.h>
#include <string>
namespace show_frames {
inline bool Open(const std::string&) { return false; }
inline void Publish(SDL_Renderer*) {}
}  // namespace show_frames
