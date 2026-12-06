// anc_view.h - the enhanced picture for the native Ancipital (c64lite running ancipital.prg): the player's walk
// (sprite 0, stepped by the game's main loop: 2 pixels every other step along a floor, a line a step along a side
// wall) glides between its steps. Same calls as the other views (gr64_view.h).
#pragma once

#include <cstdint>
#include <vector>

#include "lr_host.h"   // lr::Frame

namespace ancview {

void Install();
void Reset();
void Snapshot(std::vector<uint8_t>& out);
void Restore(const std::vector<uint8_t>& in);
void Reconcile(const std::vector<uint8_t>& old_state);
void SetShipFrom(const std::vector<uint8_t>* state, double frames_back);
void Render(lr::Frame& out, double clock);

}  // namespace ancview
