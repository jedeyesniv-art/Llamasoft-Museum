// sis_view.h - the enhanced picture for the native Sheep in Space (c64lite running HCR's sheepinspace.prg): its
// ground and ceiling scroll and its sprites glide between the game's frames. Same calls as the other views
// (gr64_view.h).
#pragma once

#include <cstdint>
#include <vector>

#include "lr_host.h"   // lr::Frame

namespace sisview {

void Install();
void Reset();
void Snapshot(std::vector<uint8_t>& out);
void Restore(const std::vector<uint8_t>& in);
void Reconcile(const std::vector<uint8_t>& old_state);
void SetShipFrom(const std::vector<uint8_t>* state, double frames_back);
void Render(lr::Frame& out, double clock);

}  // namespace sisview
