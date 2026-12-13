// ia_view.h - the enhanced picture for the native Iridis Alpha (c64lite running Iridis Alpha): every refresh drawn at
// its moment between two 50 Hz frames - the planets' scroll, the ships (on the planet + their own steps), the gilby's
// Y and the star field's bands (one sprite reused down the screen, each band stepping every 2-4 frames) glide.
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
// The energy warning (owner 2026-12-13; setting ia_energy_warning, default on): the border pulses red while the
// flying gilby's energy is within 10% of either death (too low or too high), faster the nearer it is.
void SetEnergyWarning(bool on);

}  // namespace iaview
