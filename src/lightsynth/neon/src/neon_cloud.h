// THE MUSEUM (the Bootleg Llamasoft Collection's addition 2026-12-16, not in the original collection - keep it
// through a sync): Neon's frame as a draw list for the museum's Neon as a cloud (src/museum/neon_cloud.gd).
// Neon builds its picture in seven 512 x 512 layers: each is cleared, takes "feedback" quads (its own last
// picture, or other layers', zoomed and faded: flat, of the screen) and then geometry - strips, sprites, solids -
// through a camera of its own. Here the feedback quads are left out and the geometry is sent as it stands before
// Neon's eye (view space: x right, y up, z = the distance ahead; a layer's flat things are at z = 500), with what
// its layer's own feedback does each frame (how much stays, how much it grows) - the museum keeps the last frames'
// geometry and fades / moves it by that instead.
//
// A record, little-endian:
//    0  "NEOC", u32 frame, u32 textures, u32 surfaces (low 16 bits; the top 16: screens covered x 16 - the museum's budget), u32 vertices in all, i32 preset (low 16 bits; 0xffff: none - the top 16: how many presets), f32 light, f32 light of
//       the layer sheets (screens covered x brightness: for the museum's exposure)   (32 bytes)
//   (left out, 2026-12-21: triangles wholly outside the picture's round, faded rim, and those as good as black)
//   textures (the ones Neon uploaded this frame): u32 id, u16 width, u16 height, width x height x 4 RGBA
//   surfaces: u32 texture id (0: one of Neon's own layers - no picture of it here), u32 mode (0: the colour times
//             the texture's green; 1: the texture, the colour's alpha its strength), u32 vertices (triangles), then
//             positions (3 floats each), texture coordinates (2 floats), layer numbers (4 floats: the camera's
//             zoom across / down as a part of the plain 1.5625, how much of the layer stays each frame, how
//             much it grows each frame), colours (R, G, B, A bytes).
#pragma once

#include <cstdint>
#include <vector>

#include "nd3d.h"

namespace neon_cloud {

void Enable(bool on, bool log);        // off: Add does nothing. log: a line of figures every 60 frames
void Add(const nd3d::Frame& f, int preset);   // a played frame: its record joins the blob
std::vector<uint8_t>& Blob();          // the records since it was last cleared

}  // namespace neon_cloud
