// rmc_view.cpp - see rmc_view.h.
//
// Revenge of the Mutant Camels C64 (mwenge's source: reference/revengeofthemutantcamels/src/revengecamels.asm; NOTES.md
// "Native Revenge of the Mutant Camels"). The bottom raster IRQ (b8BFD) writes the sprite registers once a frame (j925F)
// from the game's tables: set A (X f1F3F+X, Y f1F4F+X, X = sprite + 1) for every sprite, or - a sprite multiplexed in
// time, f1F87+X <> 0 - set A and set B (f1F47+X / f1F57+X) on alternate frames (a30 toggles each frame; f1F87 = $FF:
// set B's frame leaves the registers alone). The game moves most things a step every OTHER frame (an enemy 4 px, the
// camel's jump 12-15 lines) - motion at 25 Hz, choppy at any display rate.
// The view samples the registers where j925F is done (j88F7, $88F7, in the IRQ) and keeps a glide track per sprite
// and set (the set that frame wrote). A step seen in picture P (a sample's picture: floor(clock) + 1) glides from
// P - 1 for as many frames as since the thing's last step (1 or 2) - the display runs up to a frame behind the machine,
// so picture P - 1 to P is drawn knowing P: a 2-frame step spans the frame before its picture and the one after (even
// motion; at its own picture the thing is halfway), a 1-frame step the frame before (as Ancipital's). Every sprite is
// drawn at its track's place less the registers' (4 x finer: RenderScreenFine). A step of more than 24 pixels (a wrap,
// a new thing) is drawn as the game has it.
// The skyline (owner 2026-12-10): the band IRQ ($90, a1E = 1) sets $D016's fine X to a1F for lines $90-$D7; the bottom
// IRQ steps a1F 7..0 every 2 frames and at -1 makes it 7 and moves screen rows 14-19 a cell left (the row latch shows
// them from the next picture, with the 7). Its X = a1F - 8 x wraps, sampled where the band IRQ ends (j88E4 with
// a1E = 1), glides like a sprite; the band's lines are drawn shifted by the glided X less the game's (c64lite
// SetFineRowShift, a quarter pixel at a time) - only while the band's $D016 is the sample's.
#include "rmc_view.h"

#include <algorithm>
#include <cmath>
#include <cstring>

#include "c64lite.h"
#include "glide.h"

namespace rmcview {
namespace {

constexpr uint16_t kWritten = 0x88F7;   // j88F7: the IRQ's sprite writes (j925F) done
constexpr uint16_t kMux = 0x1F87;
constexpr uint16_t kBandIrq = 0x88E4;   // j88E4: an IRQ's end - with a1E = 1 the band's ($90): $D016 = a1F just written
constexpr int kBand0 = 0x91, kBand1 = 0xD8;   // the raster lines the band's fine scroll covers (IRQs at $90 / $D8)
constexpr int kTopLine = 15;                   // (c64lite: picture row 0's raster line)       // f1F87+X: <> 0 = the sprite shows set A / set B on alternate frames
constexpr int kFine = 4;
constexpr int kMaxStep = 24;

struct State {
  glide::Track t[2][8];   // [set][sprite]
  int set[8] = {};        // the set the registers hold now
  glide::Track band;      // the skyline's X: a1F - 8 x its wraps (one a cell, the rows shifted)
  int band_xs = -1, band_wraps = 0;
  double seen = -1;       // the clock at the last sample
};
State g_s;
glide::Shown g_shown[2][8];
double g_shown_clock = -1;

// A sample filed under the picture it makes (floor(clock) + 1). A step seen in picture P glides over the frames from
// P - 1 on, as long as the frames since its last step (1 or 2: at most 2) - from wherever the track shows then.
void Step(glide::Track& t, bool live, int x, int y, int pic) {
  if (!live) { t.live = false; return; }
  if (!t.live) {
    t = glide::Track{};
    t.live = true;
    t.unit = 1;
    t.cx = x, t.cy = y;
    t.last_step = pic;
    return;
  }
  if (x == t.cx && y == t.cy) return;
  glide::Seg sg;
  sg.t0 = pic - 1 - 1e-4;   // (glide::PosAt at a glide's very start gives its end: whole-frame clocks are asked)
  sg.ex = float(x), sg.ey = float(y);
  if (std::abs(x - t.cx) > kMaxStep || std::abs(y - t.cy) > kMaxStep) {
    sg.sx = sg.ex, sg.sy = sg.ey;   // (a wrap, a new thing: at once)
  } else {
    glide::PosAt(t, sg.t0, &sg.sx, &sg.sy);
    sg.dur = std::clamp(pic - t.last_step, 1.0, 2.0);
  }
  glide::AddSeg(t, sg);
  t.cx = x, t.cy = y;
  t.last_step = pic;
}

void Observe(double clock) {
  const uint8_t* m = c64lite::Ram();
  if (c64lite::Pc() == kBandIrq) {
    if (m[0x1E] != 1) return;
    const int xs = m[0x1F] & 7;
    if (g_s.band_xs >= 0 && xs > g_s.band_xs) ++g_s.band_wraps;   // (7 after 0: the rows moved a cell left)
    g_s.band_xs = xs;
    Step(g_s.band, true, xs - 8 * g_s.band_wraps, 0, int(std::floor(clock)) + 1);
    return;
  }
  g_s.seen = clock;
  const int pic = int(std::floor(clock)) + 1;
  const uint8_t en = c64lite::VicReg(0x15), msb = c64lite::VicReg(0x10);
  const int b_frame = m[0x30] & 1;
  for (int i = 0; i < 8; ++i) {
    const uint8_t mux = m[kMux + i + 1];
    if (mux != 0 && b_frame && mux == 0xFF) continue;   // (not written this frame: the registers kept)
    const int set = mux != 0 && b_frame ? 1 : 0;
    g_s.set[i] = set;
    if (mux == 0) g_s.t[1][i].live = false;
    const int x = c64lite::VicReg(2 * i) | ((msb >> i & 1) << 8), y = c64lite::VicReg(2 * i + 1);
    Step(g_s.t[set][i], (en >> i & 1) != 0, x, y, pic);
  }
}

// The skyline band's rows: drawn at the track's glided X less the game's (Render sets g_band_shift).
float g_band_shift = 0;
float BandShift(int py) {
  const int line = py + kTopLine;
  return line >= kBand0 && line < kBand1 ? g_band_shift : 0.f;
}

}  // namespace

void Install() {
  Reset();
  c64lite::SetObserver(Observe, kWritten);
  c64lite::AddSyncPc(kBandIrq);
  c64lite::SetObserverInIrq(true);
  c64lite::SetFineRowShift(BandShift);
}

void Reset() {
  g_s = State{};
  for (auto& set : g_shown)
    for (auto& s : set) s = glide::Shown{};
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
  for (int s = 0; s < 2; ++s)
    for (int i = 0; i < 8; ++i) glide::Correct(g_shown[s][i], old.t[s][i], g_s.t[s][i], g_shown_clock);
}

void SetShipFrom(const std::vector<uint8_t>*, double) {}

void Render(lr::Frame& out, double clock) {
  if (g_shown_clock >= 0)
    for (auto& set : g_shown)
      for (auto& s : set) glide::Decay(s, clock - g_shown_clock);
  g_shown_clock = clock;
  float sdx[8] = {}, sdy[8] = {};
  g_band_shift = 0;
  if (g_s.band.live && g_s.seen >= 0 && clock - g_s.seen < 2.5 && (c64lite::RowReg(kBand0 + 8 - kTopLine, 0) & 7) ==
                                                                        (g_s.band_xs & 7)) {
    float gx = 0, gy = 0;
    glide::PosAt(g_s.band, clock, &gx, &gy);
    const float d = gx - float(g_s.band.cx);
    if (std::fabs(d) < 2) g_band_shift = d;
  }
  if (g_s.seen >= 0 && clock - g_s.seen < 2.5) {
    const uint8_t en = c64lite::VicReg(0x15), msb = c64lite::VicReg(0x10);
    for (int i = 0; i < 8; ++i) {
      const int set = g_s.set[i];
      const glide::Track& t = g_s.t[set][i];
      if (!t.live || !(en >> i & 1)) continue;
      const int x = c64lite::VicReg(2 * i) | ((msb >> i & 1) << 8), y = c64lite::VicReg(2 * i + 1);
      if (x != t.cx || y != t.cy) continue;   // (the registers aren't the track's last sample: as the game has it)
      float gx = 0, gy = 0;
      glide::PosAt(t, clock, &gx, &gy);
      const float dx = gx + g_shown[set][i].ox - float(x), dy = gy + g_shown[set][i].oy - float(y);
      if (std::fabs(dx) > kMaxStep || std::fabs(dy) > kMaxStep) continue;
      sdx[i] = dx;
      sdy[i] = dy;
    }
  }
  c64lite::RenderScreenFine(out, nullptr, nullptr, kFine, sdx, sdy);
}

}  // namespace rmcview
