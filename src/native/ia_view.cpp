// ia_view.cpp - see ia_view.h.
//
// Iridis Alpha C64 (disasm/iridisalpha_decode.md; mwenge's labels). The game is frame-locked by raster IRQs: the main
// game's chain fires per star band (index Y: AnimateStarFieldAndScrollPlanets sets sprite 7 to Y = entry A - $60 for
// band 0, nextRasterPositionArray[Y - 1] ($6D53) after - and X = starFieldXPosArray[Y] ($6D62), MSB bit 0 of
// starFieldXPosMSBArray[Y] ($6D71)); the frame's work (PerformMainGameUpdate, from line ~181 to line ~9 of the next
// frame, ending at $6C6B) moves each band by the gilby's speed every 2, 3 or 4 frames - the parallax steps.
// The view tracks every band's X at $6C6B (in the IRQ: what this frame's bands will show) and draws each showing of
// sprite 7 at its band's glided X less the X its line had (c64lite::SetSpriteShowOffset, line by line). A step of more than 32 pixels
// (a star wrapping round) is drawn as the game has it. Everything else in the main game moves every frame already.
#include "ia_view.h"

#include <algorithm>
#include <cmath>
#include <cstring>

#include "c64lite.h"
#include "glide.h"

namespace iaview {
namespace {

constexpr uint16_t kFrameDone = 0x6C6B;
constexpr uint16_t kNextRaster = 0x6D53, kStarX = 0x6D62, kStarMsb = 0x6D71;
constexpr int kBands = 15;
constexpr int kStar = 7;

struct State {
  glide::Track t[kBands];
  double seen = -1;
};
State g_s;
glide::Shown g_shown[kBands];
double g_shown_clock = -1, g_render_clock = 0;
bool g_active = false;

int BandY(const uint8_t* m, int k) { return k == 0 ? 0x60 : m[kNextRaster + k - 1]; }
int StarX(const uint8_t* m, int k) { return m[kStarX + k] | ((m[kStarMsb + k] & 1) << 8); }

void Observe(double clock) {
  g_s.seen = clock;
  const uint8_t* m = c64lite::Ram();
  for (int k = 0; k < kBands; ++k)
    glide::Observe(g_s.t[k], BandY(m, k) != 0, StarX(m, k), 0, clock, 3.0, nullptr, 1, 0, 32);
}

// (each line of sprite 7: the band whose IRQ last set its registers - its Y register says which; one showing of the
// sprite spans 3-4 bands, its X changed every 6 lines)
bool ShowOffset(int sprite, int line, int* dx, int* dy) {
  if (!g_active || sprite != kStar) return false;
  const uint8_t* m = c64lite::Ram();
  const int y = c64lite::SpriteRegAt(line, 0x0F);
  for (int k = 0; k < kBands; ++k) {
    if (BandY(m, k) != y || !g_s.t[k].live) continue;
    float gx = 0, gy = 0;
    glide::PosAt(g_s.t[k], g_render_clock, &gx, &gy);
    const int shown_x = c64lite::SpriteRegAt(line, 0x0E) | ((c64lite::SpriteRegAt(line, 0x10) >> 7 & 1) << 8);
    const int d = int(std::lround(gx + g_shown[k].ox)) - shown_x;
    if (std::abs(d) > 32) return false;
    *dx = d;
    *dy = 0;
    return true;
  }
  return false;
}

}  // namespace

void Install() {
  Reset();
  c64lite::SetObserver(Observe, kFrameDone);
  c64lite::SetObserverInIrq(true);
  c64lite::SetSpriteShowOffset(ShowOffset);
}

void Reset() {
  g_s = State{};
  for (auto& s : g_shown) s = glide::Shown{};
  g_shown_clock = -1;
  g_active = false;
}

void Snapshot(std::vector<uint8_t>& out) {
  const uint8_t* p = reinterpret_cast<const uint8_t*>(&g_s);
  out.assign(p, p + sizeof g_s);
}
void Restore(const std::vector<uint8_t>& in) {
  if (in.size() == sizeof g_s) std::memcpy(&g_s, in.data(), sizeof g_s);
}

void Reconcile(const std::vector<uint8_t>& old_state) {
  if (old_state.size() != sizeof g_s || g_shown_clock < 0) return;
  State old;
  std::memcpy(&old, old_state.data(), sizeof old);
  for (int k = 0; k < kBands; ++k) glide::Correct(g_shown[k], old.t[k], g_s.t[k], g_shown_clock);
}

void SetShipFrom(const std::vector<uint8_t>*, double) {}   // (the gilby moves every frame)

void Render(lr::Frame& out, double clock) {
  if (g_shown_clock >= 0)
    for (auto& s : g_shown) glide::Decay(s, clock - g_shown_clock);
  g_shown_clock = clock;
  // (the frame's work ends just before the frame does: what it sets shows in the NEXT frame's bands - the glide is
  // read a frame back, so it moves with the bands as drawn)
  g_render_clock = clock - 1.0;
  g_active = g_s.seen >= 0 && clock - g_s.seen < 1.5;
  c64lite::RenderScreen(out, nullptr);
  g_active = false;
}

}  // namespace iaview
