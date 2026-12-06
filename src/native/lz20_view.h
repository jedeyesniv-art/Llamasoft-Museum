// lz20_view.h - the enhanced picture for the native Laser Zone VIC-20 (vic20lite running lzrzone.prg): the two guns
// drawn from their half-cell places (in steps or gliding); the rest is the machine's own picture so far (the aliens'
// and shots' variables still to be found - our disassembly, disasm/laserzone_vic20.asm; mwenge has none of Laser
// Zone). Same calls as the other views (gr20_view.h).
#pragma once

#include <cstdint>
#include <vector>

#include "lr_host.h"   // lr::Frame

namespace lz20view {

void Install();
void Reset();
void Snapshot(std::vector<uint8_t>& out);
void Restore(const std::vector<uint8_t>& in);
void Reconcile(const std::vector<uint8_t>& old_tracks);
void SetShipFrom(const std::vector<uint8_t>* tracks, double frames_back);
void SetShipSteps(bool steps);   // the guns in half-cell steps (as the original) or gliding
void Render(lr::Frame& out, double clock);

}  // namespace lz20view
