// amca8_view.h - Attack of the Mutant Camels (Atari 8-bit, atarilite): the smooth look. The game moves nearly
// everything once a 50 Hz frame - the pyramids by fine scroll, the camel, the shots, the jet up and down - and the jet
// across the screen by 2 colour clocks every 256 passes of its free-running main loop (unevenly between frames: 2, 2,
// 0, 2 ...). Drawn at the display's rate: each picture is the last frame with every moving thing put where it was
// between the frame before and that one (atarilite::RenderTween), the jet's drift a glide at its own steady pace.
#pragma once

#include <cstdint>
#include <vector>

#include "lr_host.h"   // lr::Frame

namespace amca8view {
void Install();
void Reset();
void SetEveryTap(bool on);   // (Enhanced: a short push left / right lasts until the game reads it)
void Snapshot(std::vector<uint8_t>& out);
void Restore(const std::vector<uint8_t>& in);
void Reconcile(const std::vector<uint8_t>& old_state);
void SetShipFrom(const std::vector<uint8_t>* state, double frames_back);
void Render(lr::Frame& out, double clock);
}  // namespace amca8view
