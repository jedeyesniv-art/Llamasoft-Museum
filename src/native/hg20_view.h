// hg20_view.h - the enhanced picture for the native Hellgate VIC-20 (vic20lite running hellgate.prg): the laserheads,
// their bullets and the enemies glide (the game moves them in half cells). Same calls as the other views (gr20_view.h).
#pragma once

#include <cstdint>
#include <vector>

#include "lr_host.h"   // lr::Frame

namespace hg20view {
void Install();
void Reset();
void SetShipSteps(bool steps);   // the laserheads in half-cell steps (the original) or gliding
void Snapshot(std::vector<uint8_t>& out);
void Restore(const std::vector<uint8_t>& in);
void Reconcile(const std::vector<uint8_t>& old_state);
void SetShipFrom(const std::vector<uint8_t>* state, double frames_back);
void Render(lr::Frame& out, double clock);
}  // namespace hg20view
