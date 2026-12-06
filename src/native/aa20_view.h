// aa20_view.h - the enhanced picture for the native Andes Attack VIC-20 (vic20lite running andesatk.prg): the landscape
// scrolls smoothly and the ship glides (the game moves both a whole cell at a time). Same calls as the other views
// (gr20_view.h).
#pragma once

#include <cstdint>
#include <vector>

#include "lr_host.h"   // lr::Frame

namespace aa20view {
void Install();
void Reset();
void Snapshot(std::vector<uint8_t>& out);
void Restore(const std::vector<uint8_t>& in);
void Reconcile(const std::vector<uint8_t>& old_state);
void SetShipFrom(const std::vector<uint8_t>* state, double frames_back);
void Render(lr::Frame& out, double clock);
}  // namespace aa20view
