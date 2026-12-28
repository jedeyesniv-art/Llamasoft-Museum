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
//  - The spiders and weevils are characters: 18 slots (X = 1..18: column $1B3F+X, row $1B6F+X, state $1B9F+X) that
//    s4AA9 steps on its tick (every $27 passes of the main loop, ~2 frames):
//      state 0  a spider down its thread, 2 pixels every other tick (phase $1B0F+X, 1-4: characters $AC + 4 x phase)
//      state 1  at the thread's end (or shot off it): still, the thread drawn away
//      state 2  falling, 8 pixels in 5 ticks (phase $1A7F+X, 0-4: characters $C0, $C0, $C4, $C8, $CC)
//      state 3  a weevil on row 21, 2 pixels every 4th tick (phase $1BCF+X, 1-4) toward the llama
//      $F0 up   shot: its score shown (the game's)
//    Read at the main loop's top; each step a glide over the time to the next one, centred on where the game has it
//    (half a step ahead when it lands: never more than about a pixel off, so a hit looks like one).
#include "mll_view.h"

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstring>

#include "c64lite.h"
#include "glide.h"

namespace mllview {
namespace {

constexpr int kFine = 4;
constexpr int kMaxStep = 12;
constexpr uint16_t kMainLoop = 0x4756;
constexpr int kThings = 18;

struct Axis {
  glide::Track t;     // (x only: y unused)
  double step = 2;    // the frames its steps lately take (main-loop sprites)
};
// A spider or a weevil.
struct Thing {
  enum Kind : uint8_t { kNone, kHanging, kFalling, kWeevil };
  uint8_t kind = kNone, col = 0, row = 0, phase = 0;
  uint8_t color = 3;
  int at = 0;        // where the game has it, tenths of a pixel (y; a weevil: its middle's x)
  glide::Track t;    // (x a weevil's, y a spider's)
};
struct State {
  Thing thing[kThings];
  double loop_seen = -1, pass = 0.047;   // the main loop: when it last ran, frames a pass takes
  Axis ax[8][2];      // [sprite][0 x / 1 y]
  int x[8] = {}, y[8] = {};
  bool on[8] = {};
  double seen = -1;
};
State g_s;
glide::Shown g_shown[8][2], g_thing_shown[kThings];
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

// The spiders and weevils, at the main loop's top.
void ObserveThings(double clock) {
  const uint8_t* m = c64lite::Ram();
  const double gap = clock - g_s.loop_seen;
  if (gap > 0 && gap < 0.2) g_s.pass += (gap - g_s.pass) * 0.02;
  g_s.loop_seen = clock;
  const double tick = std::max<int>(m[0x27], 1) * g_s.pass;
  for (int i = 0; i < kThings; ++i) {
    const int X = i + 1;
    Thing& a = g_s.thing[i];
    const uint8_t state = m[0x1B9F + X];
    uint8_t kind = Thing::kNone, col = m[0x1B3F + X], row = m[0x1B6F + X], phase = 0;
    int at = 0;            // tenths of a pixel
    double lead = 0, dur = tick;
    if (col < 40 && row < 25) {
      if (state == 0 && row > 0) {
        kind = Thing::kHanging, phase = uint8_t(std::clamp<int>(m[0x1B0F + X], 1, 4));
        at = row * 80 + (phase - 1) * 20, lead = 10, dur = 2 * tick;
      } else if (state == 1) {
        // (at the thread's end it is drawn whole: phase 1's picture)
        kind = Thing::kHanging, phase = 1, at = row * 80;
      } else if (state == 2 || (state == 3 && row == 20)) {   // (landed, not drawn as a weevil yet)
        kind = Thing::kFalling, phase = std::min<uint8_t>(m[0x1A7F + X], 4);
        at = row * 80 + phase * 16, lead = state == 2 && !(row == 20 && phase == 4) ? 8 : 0;
      } else if (state == 3) {
        static const int kMiddle[] = {60, 60, 80, 100, 40};
        kind = Thing::kWeevil, phase = uint8_t(std::clamp<int>(m[0x1BCF + X], 1, 4));
        at = col * 80 + kMiddle[phase], dur = 4 * tick;
      }
    }
    if (kind == Thing::kNone) { a.kind = kind, a.t.live = false; continue; }
    const bool weevil = kind == Thing::kWeevil, was_weevil = a.kind == Thing::kWeevil;
    const bool fresh = !a.t.live || weevil != was_weevil || (!weevil && a.col != col) || std::abs(at - a.at) > 40;
    if (!fresh && a.at == at && a.kind == kind) continue;
    if (weevil && !fresh) lead = at > a.at ? 10 : -10;   // (it turns when the llama passes)
    if (weevil && fresh) lead = 0;
    float x = 0, y = 0;
    glide::Seg s;
    if (fresh) {
      a.t = glide::Track{};
      a.t.live = true;
      s.sx = weevil ? at / 10.f : col * 8.f, s.sy = weevil ? row * 8.f : at / 10.f;
      s.t0 = clock - 1;   // (at once)
      s.ex = s.sx, s.ey = s.sy;
      glide::AddSeg(a.t, s);
      x = s.sx, y = s.sy;
    } else {
      glide::PosAt(a.t, clock, &x, &y);
    }
    s.t0 = clock, s.dur = dur;
    s.sx = x, s.sy = y;
    s.ex = weevil ? (at + float(lead)) / 10.f : col * 8.f;
    s.ey = weevil ? row * 8.f : (at + float(lead)) / 10.f;
    glide::AddSeg(a.t, s);
    a.t.unit = 1;
    a.t.cx = weevil ? at / 10 : col * 8, a.t.cy = weevil ? row * 8 : at / 10;
    a.kind = kind, a.col = col, a.row = row, a.phase = phase, a.at = at;
  }
  if (glide::g_log) {   // (tests: the shot's three places and every spider, each pass)
    std::fprintf(glide::g_log, "%.4f,20,%d,%d,%d,%d,%d\n", clock, m[0x0380], m[0x0384], m[0x0381], m[0x0385], m[0x17]);
    for (int i = 0; i < kThings; ++i)
      if (m[0x1B40 + i] != 0xFF)
        std::fprintf(glide::g_log, "%.4f,21,%d,%d,%d,%d,%d\n", clock, i, m[0x1B40 + i], m[0x1B70 + i], m[0x1BA0 + i],
                     g_s.thing[i].phase);
  }
}

// This picture's cells whose characters are drawn by us.
bool g_swap[1000];
bool SwapCell(int cell, uint8_t* ch, uint8_t*) {
  if (cell >= 1000 || !g_swap[cell]) return false;
  *ch = 0;   // (a space)
  return true;
}
// The characters of its kind around it, hidden; false: none there.
bool HideThing(Thing& a) {
  const uint8_t* m = c64lite::Ram();
  const uint8_t lo = a.kind == Thing::kHanging ? 0xB0 : a.kind == Thing::kFalling ? 0xC0 : 0xE0;
  const int n = a.kind == Thing::kWeevil ? 8 : 16;
  const bool weevil = a.kind == Thing::kWeevil;
  bool any = false;
  for (int y = a.row - (weevil ? 0 : 1); y <= a.row + (weevil ? 0 : 2); ++y)
    for (int x = a.col - (weevil ? 1 : 0); x <= a.col + (weevil ? 2 : 1); ++x) {
      if (x < 0 || x >= 40 || y < 0 || y >= 25) continue;
      const int cell = y * 40 + x;
      const uint8_t ch = m[0x0400 + cell];
      if (ch < lo || ch >= lo + n) continue;
      if (!any) a.color = c64lite::Peek(uint16_t(0xD800 + cell)) & 15;
      any = g_swap[cell] = true;
    }
  return any;
}
void DrawThing(lr::Frame& out, const Thing& a, float x, float y) {
  if (a.kind == Thing::kWeevil) {
    static const int kMiddle[] = {6, 6, 8, 10, 4};
    static const uint8_t kChar[] = {0xE5, 0xE5, 0xE0, 0xE2, 0xE4};
    c64lite::DrawGlyphFine(out, x - kMiddle[a.phase], y, kChar[a.phase], a.color);
    if (a.phase != 4) c64lite::DrawGlyphFine(out, x - kMiddle[a.phase] + 8, y, uint8_t(kChar[a.phase] + 1), a.color);
    return;
  }
  // its picture's own place in its four cells (0, 2, 4, 6 pixels down) comes off
  const int pic = a.kind == Thing::kHanging ? a.phase - 1 : std::max(a.phase - 1, 0);
  const uint8_t ch = uint8_t((a.kind == Thing::kHanging ? 0xB0 : 0xC0) + 4 * pic);
  const float top = y - 2.f * pic;
  if (a.kind == Thing::kHanging && top > a.row * 8.f)   // (ahead of the game: its thread down to it)
    for (int k = 0; k < 2; ++k) c64lite::DrawGlyphFine(out, x + 8.f * k, top - 8.f, uint8_t(0xD0 + k), a.color);
  c64lite::DrawGlyphFine(out, x, top, ch, a.color);
  c64lite::DrawGlyphFine(out, x + 8, top, uint8_t(ch + 1), a.color);
  c64lite::DrawGlyphFine(out, x, top + 8, uint8_t(ch + 2), a.color);
  c64lite::DrawGlyphFine(out, x + 8, top + 8, uint8_t(ch + 3), a.color);
}

void Observe(double clock) {   // (at each frame's end)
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
  c64lite::SetObserver(ObserveThings, kMainLoop);
  c64lite::SetFrameObserver(Observe);
}

void Reset() {
  g_s = State{};
  for (auto& s : g_shown)
    for (auto& a : s) a = glide::Shown{};
  for (auto& s : g_thing_shown) s = glide::Shown{};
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
  for (int i = 0; i < kThings; ++i) {
    if (old.thing[i].kind == Thing::kWeevil == (g_s.thing[i].kind == Thing::kWeevil))
      glide::Correct(g_thing_shown[i], old.thing[i].t, g_s.thing[i].t, g_shown_clock);
    else
      g_thing_shown[i] = glide::Shown{};
  }
}

void SetShipFrom(const std::vector<uint8_t>*, double) {}

void Render(lr::Frame& out, double clock) {
  if (g_shown_clock >= 0) {
    for (auto& s : g_shown)
      for (auto& a : s) glide::Decay(a, clock - g_shown_clock);
    for (auto& s : g_thing_shown) glide::Decay(s, clock - g_shown_clock);
  }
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
  std::fill(std::begin(g_swap), std::end(g_swap), false);
  bool draw[kThings] = {};
  for (int i = 0; i < kThings; ++i) {
    Thing& a = g_s.thing[i];
    // (none of its characters there: rubbed out in mid-pass, about to be drawn again - or a new screen, the game's)
    if (a.t.live) draw[i] = HideThing(a) || (g_s.loop_seen <= clock && clock - g_s.loop_seen < 0.3);
  }
  c64lite::RenderScreenFine(out, SwapCell, nullptr, kFine, sdx, sdy);
  for (int i = 0; i < kThings; ++i) {
    if (!draw[i]) continue;
    const Thing& a = g_s.thing[i];
    float x = 0, y = 0;
    glide::PosAt(a.t, clock, &x, &y);
    x += g_thing_shown[i].ox, y += g_thing_shown[i].oy;
    glide::LogDraw(clock, 22 + a.kind, i, x, y, float(a.t.cx), float(a.t.cy));
    DrawThing(out, a, x, y);
  }
}

}  // namespace mllview
