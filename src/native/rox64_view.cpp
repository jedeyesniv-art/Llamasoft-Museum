// rox64_view.cpp - see rox64_view.h.
//
// Rox 64 (C64; its listing: disasm\rox_64_c64.bas). BASIC moving hardware sprites: no main loop of its own, so the view
// watches after every slice of CPU time (c64lite's observer, no sync address) for the pass's start - the BASIC
// coming back to line 300 - and samples the sprites' registers there (X and Y are written statements apart: a sample
// mid-pass would see half a move):
//   the rock (sprite 0): POKEV,SX / POKEV+1,SY each pass of lines 300-500 (SX by XO x S / 3, SY by S / 2 - up to
//       ~7 x 10 pixels a pass, a pass ~2-3 frames), its X's ninth bit in $D010 (HI);
//   a rocket (sprites 2-4, the one fired: RX / RY): 8 pixels up (and 8 aside for V / N) a pass of line 6000.
// (a rocket is sampled after each of its moves.) Each change of a sprite's place by up to 24 pixels is a step, glided over a pass (measured, smoothed; a rocket's: 0.65 of one); a
// bigger one (a new rock at the top, a rocket fired from the base or parked) is placed at once. At a picture each
// sprite is drawn offset from its register place to the glided one. Only while play runs (lines 300-500, the fire and
// Panic lines 3000-4020, the rocket's 6000-6200): the landing, the hits and the end sequences are drawn as the game
// has them.
#include "rox64_view.h"

#include <algorithm>
#include <cmath>
#include <cstring>

#include "c64lite.h"
#include "droids.h"
#include "glide.h"
#include "sprite_touch.h"

namespace rox64view {
namespace {

constexpr int kSprites = 4;
constexpr int kSprite[kSprites] = {0, 2, 3, 4};
constexpr int kMaxStep = 24;

struct State {
  glide::Track t[kSprites];
  double seen = -1;       // the clock when play was last seen
  double pass_at = -1;    // the clock at the last pass's start (line 300)
  double pass_dt = 3.0;   // frames a pass takes (smoothed)
  int last_line = -1;
};
State g_s;
glide::Shown g_shown[kSprites];
double g_shown_clock = -1;

int Line() {
  const uint8_t* m = c64lite::Ram();
  return m[0x3A] == 0xFF ? -1 : (m[0x39] | m[0x3A] << 8);
}

bool Playing() {
  const int line = Line();
  return (line >= 300 && line <= 500) || (line >= 3000 && line <= 4020) || (line >= 6000 && line <= 6200);
}

// Sprite i's place (pixels; X with its ninth bit); false: off.
bool Place(int i, int* x, int* y) {
  const int s = kSprite[i];
  if (!(c64lite::VicReg(0x15) >> s & 1)) return false;
  *x = c64lite::VicReg(2 * s) | ((c64lite::VicReg(0x10) >> s & 1) << 8);
  *y = c64lite::VicReg(2 * s + 1);
  return *y != 0;   // (parked at Y = 0: off the top)
}

// HITS AS DRAWN (the setting "Shots hit"): both glide a little behind their registers, and those alone the VIC compares: rockets
// were seen to brush a rock and fly on. Drawn on each other it is a touch - the VIC's $D01E, which the game reads at the
// rocket's next move (line 6025). Clear of the lander (sprite 6): rock and lander in one read is the base lost (line 340).
constexpr int kLanderTop = 150;
void HitAsDrawn(double clock) {
  if (!droids::g_as_drawn || !g_s.t[0].live) return;
  int rx = 0, ry = 0, x = 0, y = 0;
  if (!Place(0, &rx, &ry) || ry >= kLanderTop) return;
  float ax = 0, ay = 0, bx = 0, by = 0;
  glide::PosAt(g_s.t[0], clock, &ax, &ay);
  const uint8_t* shape = c64lite::Ram() + 0x07F8;
  for (int i = 1; i < kSprites; ++i) {
    if (!g_s.t[i].live || !Place(i, &x, &y) || y >= kLanderTop - 21) continue;
    glide::PosAt(g_s.t[i], clock, &bx, &by);
    if (std::abs(ax - bx) >= 24 || std::abs(ay - by) >= 21) continue;
    const int s = kSprite[i];
    if (sprites::Over(0, shape[0], ax, ay, s, shape[s], bx, by) >= sprites::kTouchPixels) c64lite::TouchSprites(uint8_t(1 | 1 << s));
  }
}

void Observe(double clock) {
  if (!Playing()) {
    if (g_s.seen >= 0 && clock - g_s.seen > 0.5)
      for (glide::Track& t : g_s.t) t.live = false;
    return;
  }
  g_s.seen = clock;
  const int line = Line(), was = g_s.last_line;
  g_s.last_line = line;
  // a rocket: each of its moves (two a pass, uneven apart), its glide a little longer than half a pass
  if (line < 3500 || (line > 3505 && line < 6000) || line > 6025)
    for (int i = 1; i < kSprites; ++i) {
      int x = 0, y = 0;
      const bool live = Place(i, &x, &y);
      glide::Observe(g_s.t[i], live, x, y, clock, g_s.pass_dt * 0.65, nullptr, 1, g_s.pass_dt * 0.65, kMaxStep);
    }
  if (line < 6100) HitAsDrawn(clock);   // (6200: it has been hit)
  if (line != 300 || was == 300) return;   // (a pass starts: line 300 after another)
  if (g_s.pass_at >= 0) {
    const double gap = clock - g_s.pass_at;
    if (gap > 0.5 && gap < 30) g_s.pass_dt = g_s.pass_dt * 0.7 + gap * 0.3;
  }
  g_s.pass_at = clock;
  int x = 0, y = 0;
  const bool live = Place(0, &x, &y);
  glide::Observe(g_s.t[0], live, x, y, clock, g_s.pass_dt, nullptr, 1, g_s.pass_dt, kMaxStep);
}

void ClearOffsets() {
  for (int k = 0; k < 8; ++k) c64lite::SetSpriteDrawOffset(k, 0, 0);
}

}  // namespace

void Install() {
  Reset();
  c64lite::SetObserver(Observe, 0);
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
  for (int i = 0; i < kSprites; ++i) glide::Correct(g_shown[i], old.t[i], g_s.t[i], g_shown_clock);
}

void SetShipFrom(const std::vector<uint8_t>*, double) {}   // (no ship: the rocks and rockets glide)

void Render(lr::Frame& out, double clock) {
  if (g_shown_clock >= 0)
    for (glide::Shown& s : g_shown) glide::Decay(s, clock - g_shown_clock);
  g_shown_clock = clock;
  ClearOffsets();
  const bool playing = g_s.seen >= 0 && clock - g_s.seen < 0.5;
  float sdx[8] = {}, sdy[8] = {};   // (drawn at quarter pixels: a rock falls under one a frame)
  for (int i = 0; playing && i < kSprites; ++i) {
    int x = 0, y = 0;
    if (!g_s.t[i].live || !Place(i, &x, &y)) continue;
    const glide::Track& t = g_s.t[i];
    // (moved in the pass running now - a rocket moves twice a pass, at lines 315 and 410: still drawn at its glided
    // place, from wherever the register has it now; owner 2026-12-14, "not smooth ... the missiles and the rocks")
    float gx = 0, gy = 0;
    glide::PosAt(t, clock, &gx, &gy);
    const float dx = gx + g_shown[i].ox - float(x), dy = gy + g_shown[i].oy - float(y);
    if (std::abs(dx) > 2 * kMaxStep || std::abs(dy) > 2 * kMaxStep) continue;   // (a pass behind and a move ahead)
    sdx[kSprite[i]] = dx, sdy[kSprite[i]] = dy;
    glide::LogDraw(clock, i ? 2 : 1, i, float(x) + dx, float(y) + dy, float(x), float(y));   // (tests)
  }
  c64lite::RenderScreenFine(out, nullptr, nullptr, 4, sdx, sdy);
}

}  // namespace rox64view
