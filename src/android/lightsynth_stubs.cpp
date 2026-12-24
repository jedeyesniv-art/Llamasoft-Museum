// The macOS Lightshow's hand-over of frames (src/lightsynth/show_frames.h), which the light synths call: nothing here.
#include "../lightsynth/show_frames.h"

namespace show_frames {
bool Open(const std::string&) { return false; }
bool Active() { return false; }
void Publish(SDL_Renderer*) {}
}  // namespace show_frames
