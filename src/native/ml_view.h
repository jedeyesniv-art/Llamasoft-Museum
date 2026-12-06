// ml_view.h - the enhanced picture for the native Mama Llama (c64lite running Mama_Llama): Mama's jump and the two
// kids' (they follow her jump a moment later) glide between the game's steps of up to 4 lines. Same calls as the other
// views (gr64_view.h).
#pragma once

#include <cstdint>
#include <vector>

#include "lr_host.h"   // lr::Frame

namespace mlview {

void Install();
void Reset();
void Snapshot(std::vector<uint8_t>& out);
void Restore(const std::vector<uint8_t>& in);
void Reconcile(const std::vector<uint8_t>& old_state);
void SetShipFrom(const std::vector<uint8_t>* state, double frames_back);
void Render(lr::Frame& out, double clock);

}  // namespace mlview
