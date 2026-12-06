// anc_view.cpp - see anc_view.h.
//
// Ancipital C64 (disasm/ancipital_decode.md; mwenge's labels). The game's work is split: the raster IRQ (once a
// frame) moves the enemies, the falling and the jump momentum - every frame, smooth already; the main loop (j45B5,
// flat out) runs a game STEP every 192 passes (b45C0, $45C0: ~1.5 steps a frame, 0-3 in any one), and the player's
// WALK is done there: along a floor or ceiling (gravity a4124 0 / 4) the shadow X f40E4 (2-pixel units) moves one
// every other step; along a side wall (gravity 2 / 6) the shadow Y f40EC one line a step. The IRQ copies the shadow
// table to the VIC each frame (X register = 2 (x + 2 a412C), Y = y + a412D: the wall-bash shake's offsets).
// The view tracks the walk - X in 2-pixel units, Y in lines, apart - at every step while the player stands (not
// falling: f447A = 0; not squashed from a landing: a13 = 0; not dying / between rooms: a47C1 = 0; not paused / title:
// a5E56 = 0), and draws sprite 0 offset by the glided place less the shadow table's. Anything else (a fall, a snap on
// landing, a flip of gravity) is a jump - drawn as the game has it.
#include "anc_view.h"

#include <algorithm>
#include <cmath>
#include <cstring>

#include "c64lite.h"
#include "glide.h"

namespace ancview {
namespace {

constexpr uint16_t kStep = 0x45C0;

struct State {
  glide::Track tx, ty;   // the walk: X (2-pixel units), Y (lines)
  double seen = -1;      // the clock at the last step
  double step_dt = 0.66; // frames a step (smoothed)
};
State g_s;
glide::Shown g_shown_x, g_shown_y;
double g_shown_clock = -1;

bool Standing() {
  const uint8_t* m = c64lite::Ram();
  return m[0x447A] == 0 && m[0x13] == 0 && m[0x47C1] == 0 && m[0x5E56] == 0 && (c64lite::VicReg(0x15) & 1);
}
bool AlongX() { return (c64lite::Ram()[0x4124] & 2) == 0; }   // gravity 0 / 4: walking along a floor / ceiling

void Observe(double clock) {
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
  c64lite::SetSpriteDrawOffset(0, 0, 0);
  if (g_s.seen >= 0 && clock - g_s.seen < 3 && Standing()) {
    const uint8_t* m = c64lite::Ram();
    // (from the shadow table - the IRQ copies it to the VIC each frame, near the frame's end)
    int off = 0;
    if (AlongX()) {
      if (Offset(g_s.tx, m[0x40E4], 0, clock, 2 * g_s.step_dt, g_shown_x.ox, true, &off))
        c64lite::SetSpriteDrawOffset(0, off, 0);
    } else {
      if (Offset(g_s.ty, 0, m[0x40EC], clock, g_s.step_dt, g_shown_y.oy, false, &off))
        c64lite::SetSpriteDrawOffset(0, 0, off);
    }
  }
  c64lite::RenderScreen(out, nullptr);
  c64lite::SetSpriteDrawOffset(0, 0, 0);
}

}  // namespace ancview
