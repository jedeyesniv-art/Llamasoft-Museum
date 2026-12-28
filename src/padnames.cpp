// padnames.cpp - pads.h's button names (pads::CurrentStyle, Say, Track): apart from pads.cpp so a program with its
// own menu (D2K, llamatron's blmenu) can have them (controls.cpp names its buttons through Say).
#include <cctype>
#include <cstdlib>
#include <map>
#include <string>

#include "pads.h"
#ifndef PADNAMES_NO_SETTINGS   // (padnames_auto.cpp: always auto)
#include "settings.h"
#endif

namespace pads {
namespace {

SDL_JoystickID g_last = 0;   // the controller used last (0: none yet)
std::map<std::pair<SDL_JoystickID, int>, bool> g_pushed;   // an axis past half last time

}  // namespace

void Track(const SDL_Event& e) {
  switch (e.type) {
    case SDL_EVENT_GAMEPAD_REMOVED:
      if (g_last == e.gdevice.which) g_last = 0;
      break;
    case SDL_EVENT_GAMEPAD_BUTTON_DOWN:
      g_last = e.gbutton.which;
      break;
    case SDL_EVENT_GAMEPAD_AXIS_MOTION: {
      // A crossing past half, not a held value: a device whose axis rests off centre must not keep taking over.
      const bool pushed = std::abs(int(e.gaxis.value)) > 16384;
      bool& was = g_pushed[{e.gaxis.which, int(e.gaxis.axis)}];
      if (pushed && !was) g_last = e.gaxis.which;
      was = pushed;
      break;
    }
    default:
      break;
  }
}

Style CurrentStyle() {
#ifdef PADNAMES_NO_SETTINGS
  const std::string forced = "auto";
#else
  const std::string forced = settings::Str("button_names", "auto");
#endif
  if (forced == "xbox") return Style::kXbox;
  if (forced == "playstation") return Style::kPlayStation;
  if (forced == "nintendo") return Style::kNintendo;
  SDL_Gamepad* p = g_last ? SDL_GetGamepadFromID(g_last) : nullptr;
  if (!p) {   // (none used yet: the first open one)
    int n = 0;
    if (SDL_JoystickID* ids = SDL_GetGamepads(&n)) {
      for (int k = 0; k < n && !p; ++k) p = SDL_GetGamepadFromID(ids[k]);
      SDL_free(ids);
    }
  }
  switch (p ? SDL_GetGamepadType(p) : SDL_GAMEPAD_TYPE_UNKNOWN) {
    case SDL_GAMEPAD_TYPE_PS3: case SDL_GAMEPAD_TYPE_PS4: case SDL_GAMEPAD_TYPE_PS5: return Style::kPlayStation;
    case SDL_GAMEPAD_TYPE_NINTENDO_SWITCH_PRO: case SDL_GAMEPAD_TYPE_NINTENDO_SWITCH_JOYCON_LEFT:
    case SDL_GAMEPAD_TYPE_NINTENDO_SWITCH_JOYCON_RIGHT: case SDL_GAMEPAD_TYPE_NINTENDO_SWITCH_JOYCON_PAIR:
      return Style::kNintendo;
    default: return Style::kXbox;
  }
}

std::string Say(const std::string& text) {
  if (text.find('{') == std::string::npos) return text;
  const Style st = CurrentStyle();
  auto name = [&](const std::string& t, bool caps) -> std::string {
    const int s = st == Style::kXbox ? 0 : st == Style::kPlayStation ? 1 : 2;
    struct Row { const char* tok; const char* n[3]; };
    static const Row kRows[] = {
        {"A", {"A", "\x03", "B"}},   {"B", {"B", "\x04", "A"}},   {"X", {"X", "\x05", "Y"}},
        {"Y", {"Y", "\x06", "X"}},   {"LB", {"LB", "L1", "L"}},    {"RB", {"RB", "R1", "R"}},
        {"LT", {"LT", "L2", "ZL"}},   {"RT", {"RT", "R2", "ZR"}},   {"LS", {"L-stick click", "L3", "L-stick click"}},
        {"RS", {"R-stick click", "R3", "R-stick click"}},   {"START", {"Start", "Options", "+"}}, {"BACK", {"Back", "Create", "-"}},
    };
    std::string up = t;
    for (char& c : up) c = char(std::toupper(static_cast<unsigned char>(c)));
    for (const Row& r : kRows)
      if (up == r.tok) {
        std::string out = r.n[s];
        if (caps)
          for (char& c : out) c = char(std::toupper(static_cast<unsigned char>(c)));
        return out;
      }
    return "";
  };
  std::string out;
  for (size_t i = 0; i < text.size();) {
    const size_t close = text[i] == '{' ? text.find('}', i) : std::string::npos;
    if (close != std::string::npos && close - i <= 7) {
      const std::string tok = text.substr(i + 1, close - i - 1);
      bool caps = true;
      for (char c : tok) caps &= !std::islower(static_cast<unsigned char>(c));
      const std::string n = name(tok, caps);
      if (!n.empty()) {
        out += n;
        i = close + 1;
        continue;
      }
    }
    out += text[i++];
  }
  return out;
}

}  // namespace pads
