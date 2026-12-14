// rox64_view.h - the enhanced picture for the native Rox 64 (c64lite running its BASIC): the rock and the rockets -
// sprites the BASIC moves several pixels a pass - glide between their steps. Same calls as the other views
// (gr64_view.h).
#pragma once

#include <cstdint>
#include <vector>

#include "lr_host.h"   // lr::Frame

namespace rox64view {

void Install();
void Reset();
void Snapshot(std::vector<uint8_t>& out);
void Restore(const std::vector<uint8_t>& in);
void Reconcile(const std::vector<uint8_t>& old_state);
void SetShipFrom(const std::vector<uint8_t>* state, double frames_back);
void Render(lr::Frame& out, double clock);

}  // namespace rox64view
