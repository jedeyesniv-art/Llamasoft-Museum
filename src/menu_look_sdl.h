// menu_look_sdl.h - menu_look.h's painter for SDL's 2D renderer (sansfont.h).
#pragma once
#include <SDL3/SDL.h>

#include "menu_look.h"
#include "menu_touch.h"
#include "sansfont.h"

namespace menulook {

struct SdlPainter {
  SDL_Renderer* ren;
  float Width(const std::string& s, float size, Weight w) { return sans::Width(s, size, sans::Weight(int(w))); }
  void Text(const std::string& s, float x, float y, float size, Col c, float a, int align, Weight w) {
    sans::Text(ren, s, x, y, size, {c.r, c.g, c.b}, a, align, sans::Weight(int(w)));
  }
  void Rect(float x, float y, float w, float h, Col c, float a) {
    SDL_SetRenderDrawBlendMode(ren, SDL_BLENDMODE_BLEND);
    SDL_SetRenderDrawColorFloat(ren, c.r, c.g, c.b, a);
    const SDL_FRect r{std::round(x), std::round(y), std::round(w), std::round(h)};
    SDL_RenderFillRect(ren, &r);
  }
};

// Draws nothing: a number that changes when the picture would (a menu drawn by the processor is redrawn only then).
struct HashPainter {
  uint64_t hash = 1469598103934665603ull;
  void Add(const void* p, size_t n) {
    for (size_t i = 0; i < n; ++i) hash = (hash ^ static_cast<const unsigned char*>(p)[i]) * 1099511628211ull;
  }
  float Width(const std::string& s, float size, Weight w) { return sans::Width(s, size, sans::Weight(int(w))); }
  void Text(const std::string& s, float x, float y, float size, Col c, float a, int align, Weight w) {
    const float v[] = {x, y, size, c.r, c.g, c.b, a, float(align), float(int(w))};
    Add(s.data(), s.size()), Add(v, sizeof v);
  }
  void Rect(float x, float y, float w, float h, Col c, float a) {
    const float v[] = {x, y, w, h, c.r, c.g, c.b, a};
    Add(v, sizeof v);
  }
};

// A phone with no pad but the one drawn on its screen (src/android/shim.cpp's, a virtual one).
inline bool Fingers() {
#ifdef __ANDROID__
  int n = 0;
  SDL_JoystickID* ids = SDL_GetGamepads(&n);
  bool fingers = true;
  for (int k = 0; ids && k < n; ++k) fingers = fingers && SDL_IsJoystickVirtual(ids[k]);
  SDL_free(ids);
  return fingers;
#else
  return false;
#endif
}
constexpr const char* kFingerHelp =
    "Tap a line to choose it. The buttons beside a value change it; hold - or + to go on. Drag to scroll. Tap "
    "beside the menu to close it.";

}  // namespace menulook
