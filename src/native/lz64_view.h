// lz64_view.h - the enhanced picture for the native Laser Zone C64 (c64lite running Laser_Zone): the aliens (2 x 2
// character blocks, stepping a cell at a time) glide; the guns and shots (sprites) glide between the game's stick
// reads, drawn at quarter pixels. Same calls as the other views (gr64_view.h).
#pragma once

#include <cstdint>
#include <vector>

#include "lr_host.h"   // lr::Frame

namespace lz64view {

void Install();
void Reset();
void Snapshot(std::vector<uint8_t>& out);
void Restore(const std::vector<uint8_t>& in);
void Reconcile(const std::vector<uint8_t>& old_state);
void SetShipFrom(const std::vector<uint8_t>* state, double frames_back);
void Render(lr::Frame& out, double clock);

}  // namespace lz64view
