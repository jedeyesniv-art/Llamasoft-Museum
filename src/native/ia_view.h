// ia_view.h - the enhanced picture for the native Iridis Alpha (c64lite running Iridis Alpha): the star field's bands -
// one sprite reused down the screen, each band stepping several pixels every 2-4 frames - glide between their steps.
// Same calls as the other views (gr64_view.h).
#pragma once

#include <cstdint>
#include <vector>

#include "lr_host.h"   // lr::Frame

namespace iaview {

void Install();
void Reset();
void Snapshot(std::vector<uint8_t>& out);
void Restore(const std::vector<uint8_t>& in);
void Reconcile(const std::vector<uint8_t>& old_state);
void SetShipFrom(const std::vector<uint8_t>* state, double frames_back);
void Render(lr::Frame& out, double clock);

}  // namespace iaview
