// touch.h - touch controls: an on-screen pad drawn over the game, which the game sees as an ordinary controller (an SDL
// virtual one) - so its bindings, menu and settings work unchanged. From mightyflub's Android port of Llamasoft on the
// Atari (src/touch.cpp there), with the buttons a game really uses (controls::FnOf) and the setting.
// The launcher's setting touch_controls: auto (default: there while no controller is connected), on, off.
#pragma once
#include <SDL3/SDL.h>

namespace touch {
// Once per presented frame, on the main thread, with the picture drawn: the pad comes / goes, and is drawn.
void Draw(SDL_Renderer* r);

// What the game being played wants of it (a phone's room is small: only what does something is there).
// The left half of the screen is the stick: no ring to stay inside, the way the thumb MOVES is the way it points.
// The right half is `tap` (fire) wherever it lands, or with `twin` a second stick whose quick tap is `tap`.
enum class Stick {
  Eight,    // a joystick's eight ways, full on: the machines whose games know nothing between
  Steps,    // a short push = a cell at a time, a longer one = running (retro8's grid games)
  Smooth,   // as far as it is pushed, any angle
  Quick     // ... and full on after a short push (Tempest: held = the claw's top speed, turned back at once)
};
struct Layout {
  uint32_t buttons = 0x1FF;   // bit per button, controls::'s order: a b x y lb rb lt rt start
  int tap = 0;                // (the same numbers)
  bool twin = false;
  Stick stick = Stick::Smooth;
  bool plain = false;         // the program takes the fingers itself: no stick, no tap, MENU alone is ours
  float row = 0;              // upright: START and MENU at this height (0..1), over the picture; 0: their usual places
};
// A program that knows better than its bindings (asked every frame, on the main thread); the others: touch.cpp kPrograms.
void Describe(Layout* l) __attribute__((weak));
// Hidden and let go (our menu is open: it takes the touches itself).
void Suspend(bool on);
bool RealPad();
bool OnButton(float x, float y);   // a finger here is one of our buttons' (0..1 of the window)
}  // namespace touch
