// romc_view.h - the enhanced picture for the native Return of the Mutant Camels (c64lite running the game taken off its
// Mastertronic tape, C64/romc-c64.prg): its sprites glide at their average speed, its clouds and statues scroll and its
// ground's rotated lines slide between the game's steps. Same calls as the other views (gr64_view.h).
#pragma once

#include <cstdint>
#include <vector>

#include "lr_host.h"   // lr::Frame

namespace romcview {

void Install();
void Reset();
void Snapshot(std::vector<uint8_t>& out);
void Restore(const std::vector<uint8_t>& in);
void Reconcile(const std::vector<uint8_t>& old_state);
void SetShipFrom(const std::vector<uint8_t>* state, double frames_back);
void Render(lr::Frame& out, double clock);

}  // namespace romcview
