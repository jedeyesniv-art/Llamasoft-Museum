// sprite_touch.h - HITS AS DRAWN for the C64's sprite games (droids.h has it for the games of characters): do two sprites have
// pixels on each other where a view draws them? The games ask the VIC ($D01E), which answers for all eight sprites at once and
// forgets when read: shots went through things, or hit what they were not on (NOTES.md HITS AS DRAWN).
#pragma once
#include <cmath>
#include <cstdint>

#include "c64lite.h"

namespace sprites {

constexpr int kTouchPixels = 4;   // this many pixels on each other: a hit

// Sprite i's pixel (x, y) from its top left, with shape `shape` - as the VIC has it: doubled, in two-pixel dots.
inline bool Ink(int i, uint8_t shape, int x, int y) {
  if (c64lite::VicReg(0x1D) >> i & 1) x >>= 1;
  if (c64lite::VicReg(0x17) >> i & 1) y >>= 1;
  if (x < 0 || x >= 24 || y < 0 || y >= 21) return false;
  const uint8_t bits = c64lite::Ram()[shape * 64 + y * 3 + (x >> 3)];   // (the VIC's bank 0)
  if (c64lite::VicReg(0x1C) >> i & 1) return (bits >> (6 - (x & 6)) & 3) != 0;
  return (bits >> (7 - (x & 7)) & 1) != 0;
}

// The pixels sprite a at (ax, ay) and sprite b at (bx, by) - the places they are drawn at - have on each other.
inline int Over(int a, uint8_t shape_a, float ax, float ay, int b, uint8_t shape_b, float bx, float by) {
  const int dx = int(std::lround(ax - bx)), dy = int(std::lround(ay - by));
  if (dx <= -48 || dx >= 48 || dy <= -42 || dy >= 42) return 0;
  const int w = c64lite::VicReg(0x1D) >> a & 1 ? 48 : 24, h = c64lite::VicReg(0x17) >> a & 1 ? 42 : 21;
  int n = 0;
  for (int y = 0; y < h; ++y)
    for (int x = 0; x < w; ++x) n += Ink(a, shape_a, x, y) && Ink(b, shape_b, x + dx, y + dy);
  return n;
}

}  // namespace sprites
