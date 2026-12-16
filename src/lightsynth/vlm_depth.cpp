// THE MUSEUM: see vlm_depth.h.
#include "vlm_depth.h"

#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>

#include "vlm_geom.h"
#include "vlm_picture.h"

namespace vlm_depth {
namespace {

vlm_machine::Machine* g_m = nullptr;
std::vector<uint8_t> g_blob;
uint32_t g_frame = 0, g_screen = 0;
struct Map {
  uint8_t flags = 0;
  int16_t shade = 0;
  float l[4] = {1, 0, 0, 1}, t[2] = {0, 0};
  int16_t win[4] = {0, 0, 384, 384};
} g_map;

// A register pair as the blitter holds it: a signed integer word and a fraction word.
double Fixed(uint32_t whole, uint32_t frac) { return double(int16_t(uint16_t(whole))) + double(uint16_t(frac)) / 65536.0; }

template <typename T>
void Put(std::vector<uint8_t>& b, size_t at, T v) { std::memcpy(&b[at], &v, sizeof v); }

}  // namespace

void Attach(vlm_machine::Machine* m) { g_m = m; }

void Begin() {
  if (!g_m) return;
  if (g_blob.size() > (size_t(8) << 20)) g_blob.clear();   // (nobody is taking them)
  const auto& g = vlm_geom::G();
  const uint32_t w = uint32_t(384 + 2 * g.ex), h = uint32_t(384 + 2 * g.ey);
  g_screen = g_m->R32(0xF03F40);
  g_m->watch.assign(size_t(w) * h, 0);
  g_m->watch_base = (g_screen + vlm_geom::At(uint32_t(-g.ex), uint32_t(-g.ey))) & 0xFFFFFF;
  g_m->watch_size = w * h * 2;
  g_map = Map{};
}

void Feedback(const std::vector<vlm_beta::Blit>& blits) {
  if (!g_m || !g_m->watch_size) return;
  // Whatever was drawn before it is under the feedback's border and copy now.
  std::fill(g_m->watch.begin(), g_m->watch.end(), uint8_t(0));
  g_map = Map{};
  g_map.flags = 1;
  const vlm_beta::Blit* copy = nullptr;
  for (const vlm_beta::Blit& b : blits)
    if (!b.fill) copy = &b;
  if (!copy) {   // off the screen: only the clear
    g_map.flags |= 2;
    return;
  }
  const vlm_beta::Blit& b = *copy;
  const double bx = int16_t(uint16_t(b.a2_pixel)), by = int16_t(uint16_t(b.a2_pixel >> 16));
  const uint32_t n = b.count & 0xFFFF, lines = b.count >> 16;
  g_map.win[0] = int16_t(bx), g_map.win[1] = int16_t(by), g_map.win[2] = int16_t(n), g_map.win[3] = int16_t(lines);
  g_map.shade = (b.cmd & 0x40000000) ? int8_t(b.iinc >> 16) : 0;
  if (((b.a1_flags >> 16) & 3) != 3) {   // straight: the same place, some rows up or down
    g_map.flags |= 4;
    g_map.t[0] = float(bx - double(int16_t(uint16_t(b.a1_pixel))));
    g_map.t[1] = float(by - double(int16_t(uint16_t(b.a1_pixel >> 16))));
    return;
  }
  // The source of destination pixel (bx + i, by + l) is o + i inc + l down (each line: its n steps, then the step).
  const double ox = Fixed(b.a1_pixel, b.a1_fpixel), oy = Fixed(b.a1_pixel >> 16, b.a1_fpixel >> 16);
  const double ix = Fixed(b.a1_inc, b.a1_finc), iy = Fixed(b.a1_inc >> 16, b.a1_finc >> 16);
  const double dx = Fixed(b.a1_step, b.a1_fstep) + n * ix, dy = Fixed(b.a1_step >> 16, b.a1_fstep >> 16) + n * iy;
  const double det = ix * dy - dx * iy;
  if (std::fabs(det) < 1e-9) {   // (the picture squashed to a line: nothing of it to follow)
    g_map.flags |= 2;
    return;
  }
  // old = o + A (new - b - 0.5), A's columns inc and down (o is the source of the first pixel's middle); so
  // new = L (old - o) + b + 0.5 with L = A's inverse.
  const double l00 = dy / det, l01 = -dx / det, l10 = -iy / det, l11 = ix / det;
  g_map.l[0] = float(l00), g_map.l[1] = float(l01), g_map.l[2] = float(l10), g_map.l[3] = float(l11);
  g_map.t[0] = float(bx + 0.5 - (l00 * ox + l01 * oy));
  g_map.t[1] = float(by + 0.5 - (l10 * ox + l11 * oy));
}

namespace {

// One slice into the blob: its header, and the flagged pixels of the canvas at base.
uint32_t Slice(const Map& map, const std::vector<uint8_t>& flags, uint32_t base, int bank, int effect) {
  const auto& g = vlm_geom::G();
  const uint32_t w = uint32_t(384 + 2 * g.ex), h = uint32_t(384 + 2 * g.ey);
  const size_t at = g_blob.size();
  g_blob.resize(at + 64 + size_t(w) * h * 4, 0);
  std::memcpy(&g_blob[at], "VLMD", 4);
  Put(g_blob, at + 4, g_frame);
  Put(g_blob, at + 8, uint16_t(w)), Put(g_blob, at + 10, uint16_t(h));
  Put(g_blob, at + 12, int16_t(g.ex)), Put(g_blob, at + 14, int16_t(g.ey));
  g_blob[at + 16] = uint8_t(g_m->R16(0x1AF06C) & 3);
  g_blob[at + 17] = map.flags;
  Put(g_blob, at + 18, map.shade);
  for (int i = 0; i < 4; ++i) Put(g_blob, at + 20 + 4 * i, map.l[i]);
  Put(g_blob, at + 36, map.t[0]), Put(g_blob, at + 40, map.t[1]);
  for (int i = 0; i < 4; ++i) Put(g_blob, at + 44 + 2 * i, map.win[i]);
  g_blob[at + 52] = uint8_t(bank), g_blob[at + 53] = uint8_t(effect);
  const uint8_t* flag = flags.data();
  uint8_t* out = &g_blob[at + 64];
  uint32_t written = 0;
  for (uint32_t i = 0; i < w * h; ++i, out += 4) {
    if (!flag[i]) continue;
    ++written;
    const uint16_t cry = g_m->R16(base + 2 * i);
    const uint32_t rgb = vlm_picture::CryToRgb(uint16_t(cry | 0xFF));
    out[0] = uint8_t(rgb >> 16), out[1] = uint8_t(rgb >> 8), out[2] = uint8_t(rgb);
    out[3] = (cry & 0xFF) ? uint8_t(cry) : uint8_t(1);
  }
  Put(g_blob, at + 56, written);
  return written;
}

}  // namespace

void End(int bank, int effect) {
  if (!g_m || !g_m->watch_size) return;
  // (No effect of the 90 draws on the last picture before its feedback takes it - looked for, 2026-12-16 - so the
  // pixels written after the feedback are all of a frame's marks.)
  const uint32_t written = Slice(g_map, g_m->watch, g_m->watch_base, bank, effect);
  const size_t at = g_blob.size() - 64 - g_m->watch.size() * 4;
  ++g_frame;
  g_m->watch_size = 0;
  static const bool log = std::getenv("VLM_DEPTHLOG") != nullptr;
  if (log) {
    const double s = std::sqrt(std::fabs(double(g_map.l[0]) * g_map.l[3] - double(g_map.l[1]) * g_map.l[2]));
    std::fprintf(stderr, "depth f%u fx %d-%d flags %u scale %.4f turn %.2f move %.1f %.1f shade %d win %d %d %d %d skale %u marks %u\n",
                 g_frame - 1, bank, effect, g_map.flags, s, std::atan2(g_map.l[2], g_map.l[0]) * 57.29578,
                 g_map.t[0], g_map.t[1], g_map.shade, g_map.win[0], g_map.win[1], g_map.win[2], g_map.win[3],
                 g_blob[at + 16], written);
  }
}

const std::vector<uint8_t>& Blob() { return g_blob; }
void Clear() { g_blob.clear(); }

}  // namespace vlm_depth
