// Llamasoft on the Atari's Windows-only parts (steam.cpp, external.cpp) on Android: the launcher does both jobs. And its
// games' touch pad (touch.h).
#include "../atari/external.h"
#include "../atari/input.h"
#include "../atari/llamazap.h"
#include "../atari/remap.h"
#include "../atari/steam.h"
#include "touch.h"

#include <cstring>

// Each function's handiest button (src/atari/remap.cpp has every game's functions and what the player attached to them),
// but for those a second stick or another button does already.
void touch::Describe(Layout* l) {
  using input::Mode;
  static const int kInput[] = {SDL_GAMEPAD_BUTTON_SOUTH, SDL_GAMEPAD_BUTTON_EAST, SDL_GAMEPAD_BUTTON_WEST, SDL_GAMEPAD_BUTTON_NORTH,
                               SDL_GAMEPAD_BUTTON_LEFT_SHOULDER, SDL_GAMEPAD_BUTTON_RIGHT_SHOULDER, remap::kLt, remap::kRt};
  static const int kOrder[] = {0, 1, 2, 3, 5, 4, 7, 6};
  const Mode mode = input::GetMode();
  const auto& fns = remap::Functions();
  if (!fns.empty()) {
    l->buttons = 1u << 8;   // (Start: pause)
    for (size_t i = 0; i < fns.size(); ++i) {
      auto is = [&](const char* key) { return !std::strcmp(fns[i].key, key); };
      if (mode == Mode::kLlamatron && (is("fire2") || is("aim") || is("tentacle"))) continue;
      if (mode == Mode::kPhotonStorm && (is("mode") || is("single"))) continue;
      for (int b : kOrder)
        if (remap::Attached(i) >> kInput[b] & 1) {
          l->buttons |= 1u << b;
          if (is("fire")) l->tap = b;   // (Andes Attack's and Defender II's arcade layout: A is thrust)
          break;
        }
    }
  }
  l->twin = mode == Mode::kLlamatron || mode == Mode::kRmc || mode == Mode::kPhotonStorm || mode == Mode::kGeneric ||
            (mode == Mode::kLlamazap && llamazap::RightStick());
  l->stick = mode == Mode::kLlamatron || mode == Mode::kRmc || mode == Mode::kLlamazap ? Stick::Eight : Stick::Smooth;
}

namespace steam {
std::string AddToSteam() { return "WINDOWS ONLY"; }
}  // namespace steam

namespace external {
bool Run(SDL_Window*, const std::filesystem::path& exe, const std::vector<std::string>&, std::string* error, int* exit_code) {
  if (error) *error = "start " + exe.stem().string() + " from the launcher";
  if (exit_code) *exit_code = -1;
  return false;
}
}  // namespace external
