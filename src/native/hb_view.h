// hb_view.h - the enhanced picture for the native Hover Bovver (c64lite running Hover_Bovver): the mower with Gordon
// Bennett riding it, the dog, Jim and the gardener - sprites the game steps 2 pixels at a time - glide between their
// steps. Same calls as the other views (gr64_view.h).
#pragma once

#include <cstdint>
#include <vector>

#include "lr_host.h"   // lr::Frame

namespace hbview {

void Install();
void Reset();
void Snapshot(std::vector<uint8_t>& out);
void Restore(const std::vector<uint8_t>& in);
void Reconcile(const std::vector<uint8_t>& old_state);
void SetShipFrom(const std::vector<uint8_t>* state, double frames_back);
void Render(lr::Frame& out, double clock);

}  // namespace hbview
