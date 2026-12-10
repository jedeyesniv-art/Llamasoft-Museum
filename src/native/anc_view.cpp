// anc_view.cpp - see anc_view.h.
//
// Ancipital C64 (disasm/ancipital_decode.md; mwenge's labels). The game's work is split: the raster IRQ (once a
// frame) moves the enemies, the falling and the jump momentum - every frame (between pictures: below); the main loop (j45B5,
// flat out) runs a game STEP every 192 passes (b45C0, $45C0: ~1.5 steps a frame, 0-3 in any one), and the player's
// WALK is done there: along a floor or ceiling (gravity a4124 0 / 4) the shadow X f40E4 (2-pixel units) moves one
// every other step; along a side wall (gravity 2 / 6) the shadow Y f40EC one line a step. The IRQ copies the shadow
// table to the VIC each frame (X register = 2 (x + 2 a412C), Y = y + a412D: the wall-bash shake's offsets).
// The view tracks the walk - X in 2-pixel units, Y in lines, apart - at every step while the player stands (not
// falling: f447A = 0; not squashed from a landing: a13 = 0; not dying / between rooms: a47C1 = 0; not paused / title:
// a5E56 = 0), and draws sprite 0 offset by the glided place less the shadow table's. Anything else (a fall, a snap on
// landing, a flip of gravity) is a jump - drawn as the game has it.
// Between pictures (owner 2026-12-10, as Mama Llama / Iridis Alpha): everything else moves once a frame in the IRQ
// (line 257: the enemies, the falls, the momentum, the death's scatter), so on a display faster than 50 Hz a picture
// repeats every few refreshes. The view samples the sprite registers at the IRQ's end of moving them (j40B0 - c64lite
// draws the frame-end registers, so that sample is the picture just made: filed under floor(clock) + 1) and draws
// each sprite between its two pictures' places (a step over 16 px, a sprite switched on / off: as the game has it),
// 4 x finer. Not while the wall-bash shake runs (a1C != 0: the jolt kept) and not the player while it walks (the walk
// glide above).
#include "anc_view.h"

#include <algorithm>
#include <cmath>
#include <cstring>

#include "c64lite.h"
#include "glide.h"

namespace ancview {
namespace {

constexpr uint16_t kStep = 0x45C0;
constexpr uint16_t kIrqMoved = 0x40B0;   // j40B0: the IRQ's moves done, the registers written
constexpr int kFine = 4;
constexpr int kMaxLerp = 16;

struct Pic {   // a picture's sprites (the registers at j40B0)
  int frame = -1;
  int16_t x[8] = {}, y[8] = {};
  uint8_t on = 0;
};

struct State {
  glide::Track tx, ty;   // the walk: X (2-pixel units), Y (lines)
  double seen = -1;      // the clock at the last step
  double step_dt = 0.66; // frames a step (smoothed)
  Pic pic[2];            // newest last
};
State g_s;
glide::Shown g_shown_x, g_shown_y;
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
  if (g_s.pic[1].frame != p.frame) g_s.pic[0] = g_s.pic[1];
  g_s.pic[1] = p;
}

void Observe(double clock) {
  if (c64lite::Pc() == kIrqMoved) {
    Sample(clock);
    return;
  }
  if (g_s.seen >= 0) {
    const double gap = clock - g_s.seen;
    if (gap > 0.05 && gap < 3) g_s.step_dt = g_s.step_dt * 0.95 + gap * 0.05;
  }
  g_s.seen = clock;
  const uint8_t* m = c64lite::Ram();
  const bool on = Standing();
  glide::Observe(g_s.tx, on && AlongX(), m[0x40E4], 0, clock, 2 * g_s.step_dt, nullptr, 2, 2 * g_s.step_dt);
  glide::Observe(g_s.ty, on && !AlongX(), 0, m[0x40EC], clock, g_s.step_dt, nullptr, 1, g_s.step_dt);
}

// The glided place of a track less where the game has it now (its unit's pixels), the step taken in the pass running
// now started on a copy (the samples are taken at a step's start: its walk comes later in it).
bool Offset(const glide::Track& track, int now_x, int now_y, double clock, double step, float shown, bool along_x,
            int* out) {
  if (!track.live) return false;
  glide::Track t = track;
  if ((now_x != t.cx || now_y != t.cy) && std::abs(now_x - t.cx) <= 1 && std::abs(now_y - t.cy) <= 1)
    glide::Observe(t, true, now_x, now_y, std::max(g_s.seen, t.last_step), step, nullptr, t.unit, step);
  if (now_x != t.cx || now_y != t.cy) return false;
  float gx = 0, gy = 0;
  glide::PosAt(t, clock, &gx, &gy);
  *out = along_x ? int(std::lround(gx + shown)) - now_x * t.unit : int(std::lround(gy + shown)) - now_y * t.unit;
  return std::abs(*out) <= 4;
}

}  // namespace

void Install() {
  Reset();
  c64lite::SetObserver(Observe, kStep);
  c64lite::AddSyncPc(kIrqMoved);
  c64lite::SetObserverInIrq(true);   // (kIrqMoved is in the IRQ; the step never is)
}

void Reset() {
  g_s = State{};
  g_shown_x = g_shown_y = glide::Shown{};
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
  glide::Correct(g_shown_x, old.tx, g_s.tx, g_shown_clock);
  glide::Correct(g_shown_y, old.ty, g_s.ty, g_shown_clock);
}

void SetShipFrom(const std::vector<uint8_t>*, double) {}   // (the player glides with the steps)

void Render(lr::Frame& out, double clock) {
  if (g_shown_clock >= 0) {
    glide::Decay(g_shown_x, clock - g_shown_clock);
    glide::Decay(g_shown_y, clock - g_shown_clock);
  }
  g_shown_clock = clock;
  float sdx[8] = {}, sdy[8] = {};
  bool walk = false;
  if (g_s.seen >= 0 && clock - g_s.seen < 3 && Standing()) {
    const uint8_t* m = c64lite::Ram();
    // (from the shadow table - the IRQ copies it to the VIC each frame, near the frame's end)
    int off = 0;
    if (AlongX()) {
      if (Offset(g_s.tx, m[0x40E4], 0, clock, 2 * g_s.step_dt, g_shown_x.ox, true, &off)) sdx[0] = float(off);
    } else {
      if (Offset(g_s.ty, 0, m[0x40EC], clock, g_s.step_dt, g_shown_y.oy, false, &off)) sdy[0] = float(off);
    }
    walk = true;
  }
  // between pictures: each sprite from its place in the last picture towards this one's (drawn at this one's)
  const int pic = int(std::ceil(clock - 1e-6));
  const double f = std::clamp(clock - (pic - 1), 0.0, 1.0);
  const Pic* b = PicFor(pic);
  const Pic* a = PicFor(pic - 1);
  if (a && b && c64lite::Ram()[0x1C] == 0) {
    const int msb = c64lite::VicReg(0x10), on = c64lite::VicReg(0x15);
    for (int i = walk ? 1 : 0; i < 8; ++i) {
      if (!(a->on >> i & 1) || !(b->on >> i & 1) || !(on >> i & 1)) continue;
      const int dx = b->x[i] - a->x[i], dy = b->y[i] - a->y[i];
      if (std::abs(dx) > kMaxLerp || std::abs(dy) > kMaxLerp) continue;
      // (the registers now must be picture b's: else as the game has it)
      if ((c64lite::VicReg(2 * i) | ((msb >> i & 1) << 8)) != b->x[i] || c64lite::VicReg(2 * i + 1) != b->y[i])
        continue;
      sdx[i] = float(-dx * (1 - f));
      sdy[i] = float(-dy * (1 - f));
    }
  }
  c64lite::RenderScreenFine(out, nullptr, nullptr, kFine, sdx, sdy);
}

}  // namespace ancview
