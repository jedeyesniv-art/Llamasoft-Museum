// THE MUSEUM (this repo's addition 2026-12-16, not in the original collection - keep it through a sync):
// the native VLM's picture taken apart for the museum's VLM in depth (src/museum/vlm_stack.gd). A VLM frame is the
// last picture copied through the feedback module (beta: zoomed, turned, moved, dimmed), then this frame's live
// marks drawn over it. Here, for each frame: the feedback's map (where a point of the last picture goes in this
// one) and the live marks alone - the pixels written after the feedback (Machine's watch). The museum keeps the last
// frames' marks as slices and runs every later map on them itself, so the feedback's zoom can be real distance.
//
// A slice, little-endian, 64 bytes then the canvas's pixels:
//    0  "VLMD"
//    4  u32 frame number
//    8  u16 canvas width, u16 height (384 x 384; more in widescreen), i16 ex, i16 ey (vlm_geom: the canvas's
//       pixel (ex, ey) is the screen's logical (0, 0))
//   16  u8 skale (the picture shows the screen enlarged by 2^skale), u8 flags (1: a feedback ran, 2: it cleared
//       the picture - nothing of the last one is left, 4: straight - no turn), i16 shade (added to every intensity)
//   20  float l00, l01, l10, l11, tx, ty:  new = L old + t  (logical screen pixels, a pixel n covering n..n + 1)
//   44  i16 x, y, w, h: the window the feedback fills (the rest is border)
//   52  u8 bank, u8 effect, u16 0;  56  u32 how many pixels were written;  60  u32 0
//   64  width x height x 4: R, G, B = the pixel's colour at full intensity, A = its intensity (at least 1), or
//       0, 0, 0, 0 where nothing was written.
#pragma once

#include <cstdint>
#include <vector>

#include "vlm_beta.h"
#include "vlm_machine.h"

namespace vlm_depth {

void Attach(vlm_machine::Machine* m);   // from now on (never: everything here does nothing)
void Begin();                           // before a frame: the screen about to be drawn is watched
void Feedback(const std::vector<vlm_beta::Blit>& blits);   // vlm_frame: beta has just run
void End(int bank, int effect);         // after the frame: its slice joins the blob
const std::vector<uint8_t>& Blob();     // the slices since Clear
void Clear();

}  // namespace vlm_depth
