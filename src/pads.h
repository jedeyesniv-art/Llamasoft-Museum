// pads.h - which controller a game program reads, shared by t2k / t3k / t81 / txk. Every connected controller is
// opened (as the launcher does); the game reads one of them:
//   setting controller = auto (default): the one used last (a button press or a stick / trigger pushed past half), so
//                        a wheel, a virtual pad (DS4Windows, vJoy, Steam Input) or another device SDL counts as a
//                        gamepad can't take the game's only slot;
//   controller = <name>: that controller while it is connected (the first of that name), else auto.
// Each game passes every SDL event to HandleEvent and reads Current() after its event loop.
#pragma once
#include <SDL3/SDL.h>

#include <string>

namespace menu { struct Item; }

namespace pads {

void HandleEvent(const SDL_Event& e);
SDL_Gamepad* Current();
// Another connected controller than `first` (the first such, in connection order; null: none) - a second player's.
SDL_Gamepad* Other(SDL_Gamepad* first);
// While held, auto doesn't follow the last-used controller: a second player's presses don't take the first's slot.
void HoldCurrent(bool hold);
// The menu's "Controller" choice: Any (last used) + every connected controller by name (and the saved one when it
// is not connected). Its menu::Item::refresh.
void FillChoice(menu::Item& item);

// ---- the buttons' names as printed on the pad in use (owner 2026-12-15: DualSense support) ----
// The style: setting button_names (auto | xbox | playstation | nintendo; auto by default) - auto follows the
// controller used last (a button or a stick past half, seen by HandleEvent or Track; else the first connected).
enum class Style { kXbox, kPlayStation, kNintendo };
Style CurrentStyle();
// For programs that open their pads themselves (the launcher): only the "used last" part of HandleEvent.
void Track(const SDL_Event& e);
// Fills in a text's button names: {A} {B} {X} {Y} (by position: south, east, west, north) {LB} {RB} {LT} {RT} {LS}
// {RS} {START} {BACK} (as written: {START} for capitals, {Start} for a sentence). Xbox: as printed; PlayStation: the
// face buttons as pixfont's symbols, L1 R1 L2 R2 L3 R3, OPTIONS, CREATE; Nintendo: the face buttons by what is printed
// on them (south is B), L R ZL ZR, +, -. Anything else in braces is left as it is.
std::string Say(const std::string& text);

}  // namespace pads
