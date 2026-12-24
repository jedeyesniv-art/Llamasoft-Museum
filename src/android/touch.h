// touch.h - touch controls: an on-screen pad drawn over the game, which the game sees as an ordinary controller (an SDL
// virtual one) - so its bindings, menu and settings work unchanged. From mightyflub's Android port of Llamasoft on the
// Atari (src/touch.cpp there), with the buttons a game really uses (controls::FnOf) and the setting.
// The launcher's setting touch_controls: auto (default: there while no controller is connected), on, off.
#pragma once
#include <SDL3/SDL.h>

namespace touch {
// Once per presented frame, on the main thread, with the picture drawn: the pad comes / goes, and is drawn.
void Draw(SDL_Renderer* r);
// Hidden and let go (our menu is open: it takes the touches itself).
void Suspend(bool on);
bool RealPad();
}  // namespace touch
