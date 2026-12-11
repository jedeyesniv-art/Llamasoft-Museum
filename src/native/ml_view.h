// ml_view.h - the enhanced picture for the native Mama Llama (c64lite running Mama_Llama): Mama's jump and the two
// kids' (they follow her jump a moment later) glide between the game's steps of up to 4 lines. Same calls as the other
// views (gr64_view.h).
#pragma once

#include <cstdint>
#include <vector>

#include "lr_host.h"   // lr::Frame

namespace mlview {

void Install();
void Reset();
void Snapshot(std::vector<uint8_t>& out);
void Restore(const std::vector<uint8_t>& in);
void Reconcile(const std::vector<uint8_t>& old_state);
void SetShipFrom(const std::vector<uint8_t>* state, double frames_back);
void Render(lr::Frame& out, double clock);

// The map's own cell highlight (retro8's "pick a square", owner 2026-12-11): drawn over the map (a6D24 = 1) while
// on - a box on cell (col, row) 0-9, and a dot on each square of its route (cells row * 10 + col; n of them).
// The map is up (a6D24 = 1 and its strip drawn: not the game over screen, which also sets a6D24 = 1).
bool OnMap();
// A square's wave hint (two lines of up to 13 characters in the game's font: letters, digits, spaces): the
// shortest way its aliens give up ZAP, read from the game's own alien records. Cell 99 = the wave in play.
struct WaveHint { bool ok = false; char line1[16] = {}, line2[16] = {}; };
WaveHint HintFor(int cell);
void SetPick(bool on, int col, int row, const int* route, int n);

}  // namespace mlview
