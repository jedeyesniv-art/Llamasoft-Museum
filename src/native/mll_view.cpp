// mll_view.cpp - see mll_view.h.
//
// Metagalactic Llamas C64 (our listing: disasm/metagalacticllamas_c64.asm; NOTES.md "Native Metagalactic Llamas").
// A VIC-20 port: characters for the play field, eight sprites over it.
//  - Sprites 3-7 are moved by the IRQ (p5CBD, once a frame at line 0; s5D68): each has a countdown for X ($1010+X,
//    reloaded from $1020+X) and one for Y ($1018+X / $1028+X); at zero X steps one unit (2 pixels: $1000+X, ASL) the
//    way $1030+X says, Y one line ($1008+X, $1038+X). Steps every 2-5 frames: a slow, jerky crawl.
//  - Sprites 0-2 (the llama, its shots ...) are written by the main loop (j4863, $36 / $35 for sprite $32), which
//    moves things on pass counters - the llama a unit every 2-3 frames.
// The view samples the registers at each frame's end (c64lite's observer with no sync address: its last call, at a
// whole frame - the picture just made) and keeps a glide track per sprite and axis. An IRQ sprite's step glides over its own period (the reload
// value: even motion); a main-loop sprite's over the frames its steps lately take (an average, 1-4). A glide starts at
// the frame before the step's picture (the display runs up to a frame behind the machine), so the thing shows up to
// a period behind the game - drawn 4 x finer (RenderScreenFine). A move of more than 12 pixels (a wrap, a new thing)
// is drawn as the game has it.
#include "mll_view.h"

#include <algorithm>
#include <cmath>
#include <cstring>

#include "c64lite.h"
#include "glide.h"

namespace mllview {
namespace {

constexpr int kFine = 4;
constexpr int kMaxStep = 12;

struct Axis {
  glide::Track t;     // (x only: y unused)
  double step = 2;    // the frames its steps lately take (main-loop sprites)
};
struct State {
  Axis ax[8][2];      // [sprite][0 x / 1 y]
  int x[8] = {}, y[8] = {};
  bool on[8] = {};
  double seen = -1;
};
State g_s;
glide::Shown g_shown[8][2];
double g_shown_clock = -1;

// A step seen in picture `pic` glides from pic - 1 over `dur` frames, from wherever the track shows then.
void Step(Axis& a, bool live, int v, int pic, double known) {
  glide::Track& t = a.t;
  if (!live) { t.live = false; return; }
  if (!t.live) {
    t = glide::Track{};
    t.live = true;
    t.unit = 1;
    t.cx = v;
    t.last_step = pic;
    a.step = known > 0 ? known : 2;
    return;
  }
  if (v == t.cx) return;
  glide::Seg sg;
  sg.t0 = pic - 1 - 1e-4;   // (glide::PosAt at a glide's very start gives its end: whole-frame clocks are asked)
  sg.ex = float(v);
  if (std::abs(v - t.cx) > kMaxStep) {
    sg.sx = sg.ex;   // (a wrap, a new thing: at once)
  } else {
    float sy = 0;
    glide::PosAt(t, sg.t0, &sg.sx, &sy);
    double dur = known;
    if (dur <= 0) {   // (a main-loop sprite: the gaps between its steps, averaged)
      const double gap = pic - t.last_step;
      if (gap >= 1 && gap <= 4) a.step = a.step * 0.6 + gap * 0.4;
      dur = std::clamp(gap > 4 ? 1.0 : a.step, 1.0, 4.0);
    }
    sg.dur = dur;
  }
  glide::AddSeg(t, sg);
  t.cx = v;
  t.last_step = pic;
}

void Observe(double clock) {
  if (clock != std::floor(clock)) return;   // (a slice's call: only the frame's end counts)
  const uint8_t* m = c64lite::Ram();
  const int pic = int(clock);   // (the picture this frame made)
  g_s.seen = clock;
  const uint8_t en = c64lite::VicReg(0x15), msb = c64lite::VicReg(0x10);
  for (int i = 0; i < 8; ++i) {
    const bool on = en >> i & 1;
    const int x = c64lite::VicReg(2 * i) | ((msb >> i & 1) << 8), y = c64lite::VicReg(2 * i + 1);
    const double kx = i >= 3 ? double(std::max<uint8_t>(m[0x1020 + i], 1)) : 0;
    const double ky = i >= 3 ? double(std::max<uint8_t>(m[0x1028 + i], 1)) : 0;
    Step(g_s.ax[i][0], on, x, pic, kx);
    Step(g_s.ax[i][1], on, y, pic, ky);
    g_s.x[i] = x, g_s.y[i] = y, g_s.on[i] = on;
  }
}

}  // namespace

void Install() {
  Reset();
  c64lite::SetObserver(Observe, 0);
}

void Reset() {
  g_s = State{};
  for (auto& s : g_shown)
    for (auto& a : s) a = glide::Shown{};
  g_shown_clock = -1;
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
  for (int i = 0; i < 8; ++i)
    for (int a = 0; a < 2; ++a) glide::Correct(g_shown[i][a], old.ax[i][a].t, g_s.ax[i][a].t, g_shown_clock);
}

void SetShipFrom(const std::vector<uint8_t>*, double) {}

void Render(lr::Frame& out, double clock) {
  if (g_shown_clock >= 0)
    for (auto& s : g_shown)
      for (auto& a : s) glide::Decay(a, clock - g_shown_clock);
  g_shown_clock = clock;
  float sdx[8] = {}, sdy[8] = {};
  if (g_s.seen >= 0 && clock - g_s.seen < 2.5) {
    const uint8_t en = c64lite::VicReg(0x15), msb = c64lite::VicReg(0x10);
    for (int i = 0; i < 8; ++i) {
      if (!(en >> i & 1)) continue;
      const int x = c64lite::VicReg(2 * i) | ((msb >> i & 1) << 8), y = c64lite::VicReg(2 * i + 1);
      const glide::Track &tx = g_s.ax[i][0].t, &ty = g_s.ax[i][1].t;
      // (the registers aren't the tracks' last sample - moved since: as the game has it)
      if (!tx.live || !ty.live || x != tx.cx || y != ty.cx) continue;
      float gx = 0, gy = 0, unused = 0;
      glide::PosAt(tx, clock, &gx, &unused);
      glide::PosAt(ty, clock, &gy, &unused);
      const float dx = gx + g_shown[i][0].ox - float(x), dy = gy + g_shown[i][1].ox - float(y);
      if (std::fabs(dx) > kMaxStep || std::fabs(dy) > kMaxStep) continue;
      sdx[i] = dx;
      sdy[i] = dy;
    }
  }
  c64lite::RenderScreenFine(out, nullptr, nullptr, kFine, sdx, sdy);
}

}  // namespace mllview
