// Defender 2000's hidden extras (MoparStephen's patch, 2026-12-30): the unfinished Gridrunner, Plazma Pong without its
// password, Classic's landscape editor. See d2k_hidden.cpp.
#pragma once
#include <cstdint>

namespace d2k_hidden {

// The loaded cartridge changed (never the file): the extras opened, or as it came. After host::Load and before each
// reset; the game takes it as it starts. mem: the Jaguar's memory. False: another cartridge than the one we know.
bool Apply(uint8_t* mem, bool on);
bool On();                               // opened, as last applied
bool Gridrunner(const uint8_t* mem);     // Gridrunner in play now

}  // namespace d2k_hidden
