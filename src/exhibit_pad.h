// The museum's pad as a controller of this program's own (header only; SDL3): a virtual gamepad that carries what
// the museum's ticks say (src/exhibit.h), for code that reads an SDL_Gamepad - the settings menus above all
// (menu::Update / ReadNav poll one). Its events are the program's to drop or take; the real pads are the museum's.
//   exhibit::VirtualPad vp;  ...  vp.Set(tick.buttons, tick.axes, tick.flags & 1);  (before the frame's SDL_PollEvent)
//   menu::Update(vp.pad, ...);
#pragma once
#include <SDL3/SDL.h>

#include <algorithm>
#include <cstdint>

#include "exhibit.h"

namespace exhibit {

struct VirtualPad {
  SDL_JoystickID id = 0;
  SDL_Joystick* joy = nullptr;
  SDL_Gamepad* pad = nullptr;   // null until Open() (or where SDL has no virtual controllers)

  bool Open(const char* name = "The museum's controller") {
    if (joy) return true;
    // (an exhibit's window is hidden, never in front: without this SDL throws a pad's input away)
    SDL_SetHint(SDL_HINT_JOYSTICK_ALLOW_BACKGROUND_EVENTS, "1");
    SDL_VirtualJoystickDesc desc;
    SDL_INIT_INTERFACE(&desc);
    desc.type = SDL_JOYSTICK_TYPE_GAMEPAD;
    desc.naxes = SDL_GAMEPAD_AXIS_COUNT;
    desc.nbuttons = SDL_GAMEPAD_BUTTON_COUNT;
    desc.name = name;
    desc.vendor_id = 0x1209, desc.product_id = 0x4D55;   // (exhibit_link.h lets only this one through)
    id = SDL_AttachVirtualJoystick(&desc);
    joy = id ? SDL_OpenJoystick(id) : nullptr;
    pad = id ? SDL_OpenGamepad(id) : nullptr;
    return joy != nullptr;
  }

  void Close() {
    if (pad) SDL_CloseGamepad(pad);
    if (joy) SDL_CloseJoystick(joy);
    if (id) SDL_DetachVirtualJoystick(id);
    pad = nullptr, joy = nullptr, id = 0;
  }

  int followed = 0;
  // The second player's (exhibit.h Second): a controller that is there only while somebody holds it.
  void Follow(const Pad2& p) {
    if (!p.here) { if (joy) Close(); return; }
    // (first there with nothing held: a game that follows the pad last pressed must know it as the other one before it
    // presses - pads::HoldCurrent)
    if (!joy) { followed = 0; if (!Open("Player 2's controller")) return; }
    if (++followed > 10) Set(p.buttons & ~(1u << SDL_GAMEPAD_BUTTON_GUIDE | 1u << SDL_GAMEPAD_BUTTON_BACK), p.axes, true);
  }

  // The tick's pad (axes: lx ly rx ry lt rt, +-32767; the triggers 0..32767). Not playing: everything let go.
  void Set(uint32_t buttons, const int16_t* axes, bool playing) {
    if (!joy && !Open()) return;
    for (int b = 0; b < SDL_GAMEPAD_BUTTON_COUNT; ++b)
      SDL_SetJoystickVirtualButton(joy, b, playing && (buttons >> b & 1));
    for (int a = 0; a < 6; ++a) {
      int v = playing ? axes[a] : 0;
      if (a >= SDL_GAMEPAD_AXIS_LEFT_TRIGGER) v = v * 2 - 32768;   // (a virtual trigger rests at the axis's low end)
      SDL_SetJoystickVirtualAxis(joy, a, Sint16(std::clamp(v, -32768, 32767)));
    }
  }
};

}  // namespace exhibit
