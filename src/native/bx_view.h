// bx_view.h - the enhanced picture for the native Batalyx (c64lite running Batalyx): in-between pictures for its
// sub-games (sprites glide, AMC II's / Iridis Base's / Cippy's scrolls slide, Syncro II's cursor glides) - bx_view.cpp.
// Same calls as the other views (gr64_view.h).
#pragma once

#include <cstdint>
#include <vector>

#include "lr_host.h"   // lr::Frame

namespace bxview {

void Install();
void Reset();
void Snapshot(std::vector<uint8_t>& out);
void Restore(const std::vector<uint8_t>& in);
void Reconcile(const std::vector<uint8_t>& old_state);
void SetShipFrom(const std::vector<uint8_t>* state, double frames_back);
void Render(lr::Frame& out, double clock);

}  // namespace bxview
