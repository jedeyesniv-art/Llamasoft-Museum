// hb_view.cpp - see hb_view.h.
//
// Hover Bovver C64 (disasm/hoverbovver_decode.md; mwenge's labels). Everything on the lawn is a hardware sprite, its
// X in 2-pixel units (sprite X = 2 x), stepped by the main loop (j9082, $9082, flat out):
// - the mower (sprite 1) and its rider (sprite 0, at a fixed offset by direction): a35 = x, a36 = y; a sub-step of 2
//   pixels (x +/- 1 or y +/- 2) every $45 - 8 x a32 passes (a32 = speed 0..7);
// - the chasers X = 1..a57 (sprite X + 1: the dog, Jim, the gardener): x $1F00 + X, y $1F10 + X; a diagonal step
//   (x +/- 1 and y +/- 2) every a50 x f8FF1[X] passes ($8FF1 + X).
// The view tracks each by 2-pixel steps (y halved: it moves 2 lines a step) at every pass, the glide lasting the
// step's known length in passes; at a picture, each sprite is drawn offset from where the game has it (its variables
// as they are now - the registers are written with them) to its glided place. Only while the main loop runs (the
// title, the caught and lawn-done sequences are paced by delay loops outside it: drawn as the game has them).
#include "hb_view.h"

#include <algorithm>
#include <cmath>
#include <cstring>

#include "c64lite.h"
#include "glide.h"

namespace hbview {
namespace {

constexpr uint16_t kMainLoop = 0x9082;
constexpr int kThings = 4;   // 0 the mower (sprites 0, 1), 1..3 the chasers (sprite X + 1)

struct State {
  glide::Track t[kThings];
  double seen = -1;      // the clock at the main loop's last pass
  double pass_dt = 1.0 / 17;   // frames a pass (smoothed)
};
State g_s;
glide::Shown g_shown[kThings];
double g_shown_clock = -1;

// Thing i's place now (x in 2-pixel units, y in 2-line units; false: not on the lawn) and its step's length in passes.
bool Place(int i, int* x, int* y, double* passes) {
  const uint8_t* m = c64lite::Ram();
  if (i == 0) {
    *x = m[0x35];
    *y = m[0x36] >> 1;
    *passes = std::max(1, 0x45 - 8 * (m[0x32] & 7));
    return true;
  }
  if (i > m[0x57] || !(c64lite::VicReg(0x15) >> (i + 1) & 1)) return false;
  *x = m[0x1F00 + i];
  *y = m[0x1F10 + i] >> 1;
  const int behaviour = m[0x1F30 + i];
  *passes = std::max(1, m[0x50] * (behaviour == 2 ? 1 : std::max<int>(1, m[0x8FF1 + i])));
  return true;
}

void Observe(double clock) {
  if (g_s.seen >= 0) {
    const double gap = clock - g_s.seen;
    if (gap > 0 && gap < 0.5) g_s.pass_dt = g_s.pass_dt * 0.98 + gap * 0.02;
  }
  g_s.seen = clock;
  for (int i = 0; i < kThings; ++i) {
    int x = 0, y = 0;
    double passes = 1;
    const bool live = Place(i, &x, &y, &passes);
    const double step = passes * g_s.pass_dt;
    glide::Observe(g_s.t[i], live, x, y, clock, step, nullptr, 2, step);
  }
}

void ClearOffsets() {
  for (int k = 0; k < 8; ++k) c64lite::SetSpriteDrawOffset(k, 0, 0);
}

}  // namespace

void Install() {
  Reset();
  c64lite::SetObserver(Observe, kMainLoop);
}

void Reset() {
  g_s = State{};
  for (glide::Shown& s : g_shown) s = glide::Shown{};
  g_shown_clock = -1;
  ClearOffsets();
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
  for (int i = 0; i < kThings; ++i) glide::Correct(g_shown[i], old.t[i], g_s.t[i], g_shown_clock);
}

void SetShipFrom(const std::vector<uint8_t>*, double) {}   // (the mower glides with the rest)

void Render(lr::Frame& out, double clock) {
  if (g_shown_clock >= 0)
    for (glide::Shown& s : g_shown) glide::Decay(s, clock - g_shown_clock);
  g_shown_clock = clock;
  ClearOffsets();
  const bool playing = g_s.seen >= 0 && clock - g_s.seen < 0.5;
  for (int i = 0; playing && i < kThings; ++i) {
    int x = 0, y = 0;
    double passes = 1;
    if (!Place(i, &x, &y, &passes) || !g_s.t[i].live) continue;
    glide::Track t = g_s.t[i];
    // (moved in the pass running now: its step starts there - on a copy, the tracks stay the samples')
    if ((x != t.cx || y != t.cy) && std::abs(x - t.cx) <= 1 && std::abs(y - t.cy) <= 1)
      glide::Observe(t, true, x, y, std::max(g_s.seen, t.last_step), passes * g_s.pass_dt, nullptr, 2,
                     passes * g_s.pass_dt);
    if (x != t.cx || y != t.cy) continue;   // (a jump not yet seen: as the game has it)
    float gx = 0, gy = 0;
    glide::PosAt(t, clock, &gx, &gy);
    // the glided place less the game's, in pixels (x: 2 units a pixel pair; y: 2-line units)
    const int dx = int(std::lround(gx + g_shown[i].ox)) - x * 2;
    const int dy = int(std::lround(gy + g_shown[i].oy)) - y * 2;
    if (std::abs(dx) > 8 || std::abs(dy) > 8) continue;
    if (i == 0) {
      c64lite::SetSpriteDrawOffset(0, dx, dy);
      c64lite::SetSpriteDrawOffset(1, dx, dy);
    } else {
      c64lite::SetSpriteDrawOffset(i + 1, dx, dy);
    }
  }
  c64lite::RenderScreen(out, nullptr);
  ClearOffsets();
}

}  // namespace hbview
