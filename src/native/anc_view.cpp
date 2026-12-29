// anc_view.cpp - see anc_view.h.
//
// Ancipital C64 (disasm/ancipital_decode.md; mwenge's labels). The game's work is split: the raster IRQ (once a
// frame) moves the enemies, the falling and the jump momentum - every frame (between pictures: below); the main loop (j45B5,
// flat out) runs a game STEP every 192 passes (b45C0, $45C0: ~1.5 steps a frame, 0-3 in any one), and the player's
// WALK is done there: along a floor or ceiling (gravity a4124 0 / 4) the shadow X f40E4 (2-pixel units) moves one
// every other step; along a side wall (gravity 2 / 6) the shadow Y f40EC one line a step. The IRQ copies the shadow
// table to the VIC each frame (X register = 2 (x + 2 a412C), Y = y + a412D: the wall-bash shake's offsets).
// The view samples the sprite registers at the IRQ's end of moving them (j40B0 - c64lite draws the frame-end registers, so
// that sample is the picture just made: filed under floor(clock) + 1) and draws each sprite between its two pictures'
// places (a step over 16 px, a sprite switched on / off: as the game has it), 4 x finer: no picture repeats on a display faster
// than the machine. Not while the wall-bash shake runs (a1C != 0: the jolt kept).
// THE WALK, the same way (2026-12-29; till then glided from step to step, which wobbled against the steps: 86% of frames even, the
// game's own 97%): 2 pixels a picture, but every ~50th picture gets no step, or two: that is spread over the next few (Pic.lag).
// HITS AS DRAWN (the setting "Shots hit"): a shot's touch (s5586) needs both sprites in $D01E and their places under 16 lines apart,
// though a sprite is 21 high: its limit is 21 while things are drawn so.
#include "anc_view.h"

#include <algorithm>
#include <cmath>
#include <cstring>

#include "c64lite.h"
#include "droids.h"
#include "glide.h"

namespace ancview {
namespace {

constexpr uint16_t kIrqMoved = 0x40B0;   // j40B0: the IRQ's moves done, the registers written
constexpr int kFine = 4;
constexpr int kMaxLerp = 16;
constexpr uint16_t kShotLines = 0x55AE;   // s5586: CMP #$10

struct Pic {   // a picture's sprites (the registers at j40B0)
  int frame = -1;
  int16_t x[8] = {}, y[8] = {};
  uint8_t on = 0;
  int8_t walk = 0;   // the player walks: 1 along x, 2 along y
  int8_t way = 0;    // ... and which way (0: stands)
  float lag = 0;     // ... drawn this far from its place, along that
};

struct State {
  Pic pic[2];          // newest last
  float speed = 2;     // the walk's pixels a picture
};
State g_s;
glide::Shown g_shown;   // run-ahead's corrections of the walk, eased
double g_shown_clock = -1;

bool Standing() {
  const uint8_t* m = c64lite::Ram();
  return m[0x447A] == 0 && m[0x13] == 0 && m[0x47C1] == 0 && m[0x5E56] == 0 && (c64lite::VicReg(0x15) & 1);
}
bool AlongX() { return (c64lite::Ram()[0x4124] & 2) == 0; }   // gravity 0 / 4: walking along a floor / ceiling

const Pic* PicFor(int frame) {
  for (const Pic& p : g_s.pic)
    if (p.frame == frame) return &p;
  return nullptr;
}

void Sample(double clock) {
  Pic p;
  p.frame = int(std::floor(clock)) + 1;
  const int msb = c64lite::VicReg(0x10);
  for (int i = 0; i < 8; ++i) {
    p.x[i] = int16_t(c64lite::VicReg(2 * i) | ((msb >> i & 1) << 8));
    p.y[i] = int16_t(c64lite::VicReg(2 * i + 1));
  }
  p.on = c64lite::VicReg(0x15);
  const Pic& was = g_s.pic[g_s.pic[1].frame == p.frame ? 0 : 1];
  if (Standing()) p.walk = AlongX() ? 1 : 2;
  if (p.walk && was.walk == p.walk && was.frame == p.frame - 1) {
    const int d = p.walk == 1 ? p.x[0] - was.x[0] : p.y[0] - was.y[0], to = c64lite::Ram()[0x47BF];
    p.lag = was.lag * 0.8f;
    // (a47BF: the way it walks, 0 standing: 4 left / down, 8 right / up)
    const int way = to == 0 ? 0 : (to == 8) == (p.walk == 1) ? 1 : -1;
    if (way && d * way >= 0 && std::abs(d) <= 4) {
      if (d) g_s.speed = std::clamp(g_s.speed * 0.95f + std::abs(d) * 0.05f, 1.f, 3.f);
      if (was.way == way) p.lag += way * g_s.speed - d;
      p.way = int8_t(way);
    }
    p.lag = std::clamp(p.lag, -3.f, 3.f);
  }
  if (g_s.pic[1].frame != p.frame) g_s.pic[0] = g_s.pic[1];
  g_s.pic[1] = p;
}

void Observe(double clock) {
  uint8_t* m = c64lite::RamW();
  if (m[kShotLines - 1] == 0xC9 && m[kShotLines + 1] == 0x10) m[kShotLines] = droids::g_as_drawn ? 21 : 16;
  Sample(clock);
}

// Where a state shows the walking player at `clock`; false: it doesn't walk then.
bool WalkAt(const State& s, double clock, float* x, float* y) {
  const int pic = int(std::ceil(clock - 1e-6));
  const Pic* a = nullptr;
  const Pic* b = nullptr;
  for (const Pic& p : s.pic) {
    if (p.frame == pic) b = &p;
    if (p.frame == pic - 1) a = &p;
  }
  if (!a || !b || !a->walk || a->walk != b->walk) return false;
  const float f = float(std::clamp(clock - (pic - 1), 0.0, 1.0));
  const float ax = a->x[0] + (a->walk == 1 ? a->lag : 0), ay = a->y[0] + (a->walk == 2 ? a->lag : 0);
  const float bx = b->x[0] + (b->walk == 1 ? b->lag : 0), by = b->y[0] + (b->walk == 2 ? b->lag : 0);
  if (std::fabs(bx - ax) > 8 || std::fabs(by - ay) > 8) return false;
  *x = ax + (bx - ax) * f;
  *y = ay + (by - ay) * f;
  return true;
}

}  // namespace

void Install() {
  Reset();
  c64lite::SetObserver(Observe, kIrqMoved);
  c64lite::SetObserverInIrq(true);
}

void Reset() {
  g_s = State{};
  g_shown = glide::Shown{};
  g_shown_clock = -1;
  c64lite::SetSpriteDrawOffset(0, 0, 0);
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
  float ox = 0, oy = 0, nx = 0, ny = 0;
  if (!WalkAt(old, g_shown_clock, &ox, &oy) || !WalkAt(g_s, g_shown_clock, &nx, &ny)) { g_shown = glide::Shown{}; return; }
  const float dx = g_shown.ox + ox - nx, dy = g_shown.oy + oy - ny;
  g_shown = std::fabs(dx) > 6 || std::fabs(dy) > 6 ? glide::Shown{} : glide::Shown{dx, dy};
}

void SetShipFrom(const std::vector<uint8_t>*, double) {}   // (the player moves with the pictures)

void Render(lr::Frame& out, double clock) {
  if (g_shown_clock >= 0) glide::Decay(g_shown, clock - g_shown_clock);
  g_shown_clock = clock;
  float sdx[8] = {}, sdy[8] = {};
  // between pictures: each sprite from its place in the last picture towards this one's (drawn at this one's)
  const int pic = int(std::ceil(clock - 1e-6));
  const double f = std::clamp(clock - (pic - 1), 0.0, 1.0);
  const Pic* b = PicFor(pic);
  const Pic* a = PicFor(pic - 1);
  bool walk = false;
  if (a && b && c64lite::Ram()[0x1C] == 0) {
    const int msb = c64lite::VicReg(0x10), on = c64lite::VicReg(0x15);
    for (int i = 0; i < 8; ++i) {
      if (!(a->on >> i & 1) || !(b->on >> i & 1) || !(on >> i & 1)) continue;
      const int dx = b->x[i] - a->x[i], dy = b->y[i] - a->y[i];
      if (std::abs(dx) > kMaxLerp || std::abs(dy) > kMaxLerp) continue;
      // (the registers now must be picture b's: else as the game has it)
      if ((c64lite::VicReg(2 * i) | ((msb >> i & 1) << 8)) != b->x[i] || c64lite::VicReg(2 * i + 1) != b->y[i])
        continue;
      sdx[i] = float(-dx * (1 - f));
      sdy[i] = float(-dy * (1 - f));
      float wx = 0, wy = 0;
      if (i == 0 && WalkAt(g_s, clock, &wx, &wy)) sdx[0] = wx + g_shown.ox - b->x[0], sdy[0] = wy + g_shown.oy - b->y[0], walk = true;
    }
  }
  if (glide::g_log && c64lite::Ram()[0x5E56] == 0) {   // (--enemylog: kind 1 the player walking, 2 not, 3 the others)
    const int msb = c64lite::VicReg(0x10), on = c64lite::VicReg(0x15);
    for (int i = 0; i < 8; ++i) {
      const int x = c64lite::VicReg(2 * i) | (msb >> i & 1) << 8, y = c64lite::VicReg(2 * i + 1);
      if (on >> i & 1) glide::LogDraw(clock, i ? 3 : walk ? 1 : 2, i, x + sdx[i], y + sdy[i], float(x), float(y));
    }
  }
  c64lite::RenderScreenFine(out, nullptr, nullptr, kFine, sdx, sdy);
}

}  // namespace ancview
