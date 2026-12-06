// bx_view.cpp - see bx_view.h.
//
// Batalyx C64 (disasm/batalyx_decode.md). Every sub-game runs in a raster-IRQ chain, a tick a frame (PAL); each
// handler ends at IncrementAndUpdateRaster ($4246) - the view samples there. Syncro II (selectedSubGame $40D9 = 4;
// one IRQ, at line $F0): sphere n is sprite n (sA549 writes its registers from fA58D / fA595 - X in 2-pixel units -
// for the NEXT frame, the raster being past the screen); sA5E8 moves Y every tick, X only every 2nd (fA651: 2) by
// fA5D8 units. The view tracks each sphere's X as the registers now hold it (shown from the next frame's top) in 2-pixel
// units, a step taking 2 frames, and draws the sprite at the glided X less the X the frame showed. A bounce (the step
// turned back) glides too; a step of more than 8 units (a new sphere) is drawn as the game has it.
// Everything else in Batalyx moves every tick already (decode sheet: Port notes).
#include "bx_view.h"

#include <algorithm>
#include <cmath>
#include <cstring>

#include "c64lite.h"
#include "glide.h"

namespace bxview {
namespace {

constexpr uint16_t kRasterNext = 0x4246;
constexpr uint16_t kSubGame = 0x40D9;
constexpr uint16_t kSphereX = 0xA58D;   // fA58D: X / 2, 0 = none
constexpr int kSpheres = 8;
constexpr int kSyncro = 4;   // (selectedSubGame counts from 0: key 5 -> 4)
constexpr int kShowLine = 100;   // (a line in the screen: the registers the frame showed the spheres with)

struct State {
  glide::Track t[kSpheres];
  double seen = -1;
};
State g_s;
glide::Shown g_shown[kSpheres];
double g_shown_clock = -1;

bool InSyncro() { return c64lite::Ram()[kSubGame] == kSyncro; }

void Observe(double clock) {
  const uint8_t* m = c64lite::Ram();
  const bool on = InSyncro();
  if (on) g_s.seen = clock;
  const uint8_t en = c64lite::VicReg(0x15), msb = c64lite::VicReg(0x10);
  for (int i = 0; i < kSpheres; ++i) {
    const bool live = on && m[kSphereX + i] != 0 && (en >> i & 1);
    const int x = c64lite::VicReg(2 * i) | ((msb >> i & 1) << 8);
    glide::Observe(g_s.t[i], live, x / 2, 0, clock, 2.0, nullptr, 2, 2.0, 8);
  }
}

}  // namespace

void Install() {
  Reset();
  c64lite::SetObserver(Observe, kRasterNext);
  c64lite::SetObserverInIrq(true);
}

void Reset() {
  g_s = State{};
  for (auto& s : g_shown) s = glide::Shown{};
  g_shown_clock = -1;
  for (int i = 0; i < kSpheres; ++i) c64lite::SetSpriteDrawOffset(i, 0, 0);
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
  for (int i = 0; i < kSpheres; ++i) glide::Correct(g_shown[i], old.t[i], g_s.t[i], g_shown_clock);
}

void SetShipFrom(const std::vector<uint8_t>*, double) {}   // (the ships move every tick)

void Render(lr::Frame& out, double clock) {
  if (g_shown_clock >= 0)
    for (auto& s : g_shown) glide::Decay(s, clock - g_shown_clock);
  g_shown_clock = clock;
  for (int i = 0; i < kSpheres; ++i) c64lite::SetSpriteDrawOffset(i, 0, 0);
  if (g_s.seen >= 0 && clock - g_s.seen < 1.5 && InSyncro()) {
    const uint8_t msb = c64lite::SpriteRegAt(kShowLine, 0x10);
    for (int i = 0; i < kSpheres; ++i) {
      const glide::Track& t = g_s.t[i];
      if (!t.live) continue;
      float gx = 0, gy = 0;
      glide::PosAt(t, clock, &gx, &gy);
      const int shown_x = c64lite::SpriteRegAt(kShowLine, 2 * i) | ((msb >> i & 1) << 8);
      const int dx = int(std::lround(gx + g_shown[i].ox)) - shown_x;
      if (std::abs(dx) <= 16) c64lite::SetSpriteDrawOffset(i, dx, 0);
    }
  }
  c64lite::RenderScreen(out, nullptr);
  for (int i = 0; i < kSpheres; ++i) c64lite::SetSpriteDrawOffset(i, 0, 0);
}

}  // namespace bxview
