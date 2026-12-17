// THE MUSEUM (this repo's addition 2026-12-17, not in the original collection - keep it through a sync):
// VLM-2's picture taken apart for the museum's sky in depth (src/museum/vlm_stack.gd), as vlm_depth does the VLM's
// (owner 2026-12-17: "give VLM2 a 3d effect in the dome as well ... the real depth, like the VLM"). A VLM-2 frame is
// the HD renderer's command list (vlm2_hd.h): what moves the last picture (the feedback's map, the layer copy, the
// warp) and what paints over it (lines, discs, fills, textures). Here, for each frame: the main move as an affine
// map, and the paint alone, drawn on black on a canvas of our own - the same slices, in the same "VLMD" packets, as
// vlm.exe --exhibit-depth sends (vlm_depth.h has the layout), with:
//   bytes 54 = 1 (VLM-2: the canvas is the N501's view, 4:3, at its own pixels - no skale, no origin, no border)
//   bytes 60 = float gain: each older slice's intensity times this (the feedback's decay; VLM-2 fades by a factor,
//              the VLM by a step - 0 there, read as 1)
//   flags 8 = no slice: only the map and the gain (w = h = 0, no pixels)
// SMOOTH AT 60: the N501 makes 20 frames a second; each frame's move goes out in three equal parts, one each 60 Hz
// field (the map's cube root about its fixed point, the gain's cube root; the third part the exact rest), and the
// frame's marks with the third - as the HD preview shows it (vlm2_engine: the frame itself two fields on).
#pragma once

#include <cstdint>
#include <vector>

#include "vlm2_hd.h"

namespace vlm2_depth {

// Every 60 Hz field: `frame` = the new frame's commands when the field made one (Engine::Field() true), else null.
void Field(const vlm2::HdList* frame, int effect);
const std::vector<uint8_t>& Blob();   // the packets since Clear
void Clear();

}  // namespace vlm2_depth
