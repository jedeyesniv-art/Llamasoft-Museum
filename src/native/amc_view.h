// amc_view.h - the enhanced picture for the native Attack of the Mutant Camels (c64lite running AMC): the mountains
// (four character rows the game redraws a whole cell along at each step) scroll smoothly. The ship, the camels, their
// spit and the bullets are the machine's sprites (moved two pixels at a time: drawn by c64lite). Same calls as the
// other views (gr64_view.h).
#pragma once

#include <cstdint>
#include <vector>

#include "lr_host.h"   // lr::Frame

namespace amcview {

void Install();
void Reset();
void Snapshot(std::vector<uint8_t>& out);
void Restore(const std::vector<uint8_t>& in);
void Reconcile(const std::vector<uint8_t>& old_state);
void SetShipFrom(const std::vector<uint8_t>* state, double frames_back);
void Render(lr::Frame& out, double clock);

}  // namespace amcview
