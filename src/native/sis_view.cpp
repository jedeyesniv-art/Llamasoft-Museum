// sis_view.cpp - see sis_view.h.
//
// Sheep in Space C64 (mwenge's source: reference/sheepinspace/src/sheepinspace.asm; NOTES.md "Native Sheep in Space").
// The raster IRQ (p80D2 -> j83D0) runs four bands a frame, at lines $41 / $70 / $B1 / $E9 (f83C8):
//  - $41: $D016's fine X = a21 (the ceiling, rows 2-5, scrolled), sprites 4-7 from set 1 (f443C+Y / a4440+Y);
//  - $70: fine X 0 (space), sprites 4-7 from set 2 (a4460+Y / a4468+Y);
//  - $B1: fine X = a21 (the ground, rows 19-22), sprites 4-7 from set 3 (f4448+Y / a444C+Y);
//  - $E9: fine X 0, sprites 0-3 (a4460..a4463 / a4468..) for the next frame; then the scroll: a21 +/- a24 (0-7
//    pixels a frame; a23 = 1: left) and, past a cell, rows 2-5 / 19-22 moved a cell (the row latch shows them from
//    the next picture, with the new fine X).
// Every sprite register is written once a frame; the main loop (j865A, ~6.7 passes a frame) moves things every few
// passes, so a thing moves 0, 1 or 2 steps a frame - uneven, and 50 Hz on any display.
// The view samples where the $E9 IRQ starts (b8414, $8414: its row copy can run on to line ~46 of the next frame) -
// the bands' registers as each band had them this frame (c64lite's sprite lines) - and keeps a glide track per sprite
// and band (sprites 0-3 one band; 4-7 three). A step seen in picture
// P glides from P - 1 for as many frames as since that thing's last step (1 or 2), as Revenge of the Mutant Camels'.
// Each showing of a sprite is drawn at its track's place less the registers' (4 x finer: RenderScreenFine with
// SetSpriteFineOffset). The scroll: its place (a21 as this frame showed it, plus the steps: the last frame's a23 / a24)
// glides the same way, the ceiling's and ground's lines drawn shifted by the glided place less the game's.
#include "sis_view.h"

#include <algorithm>
#include <cmath>
#include <cstring>

#include "c64lite.h"
#include "glide.h"

namespace sisview {
namespace {

constexpr uint16_t kBand4 = 0x8414;   // b8414: the $E9 IRQ's start (its row copy may run on into the next frame)
constexpr int kTopLine = 15;             // (c64lite: picture row 0's raster line)
constexpr int kFine = 4;
constexpr int kMaxStep = 24;
// the bands (raster lines a sprite's showing may start on: the IRQ's line + 1 to the next one's)
constexpr int kBandLo[3] = {0x42, 0x71, 0xB2}, kBandHi[3] = {0x71, 0xB2, 0xEA};
constexpr int kSample[3] = {0x4C, 0x7B, 0xBC};   // a line in each band, after its IRQ's writes
// the scrolled lines ($D016 = a21: the ceiling's band and the ground's)
constexpr int kScrollLo[2] = {0x42, 0xB2}, kScrollHi[2] = {0x71, 0xEB};
constexpr int kTracks = 4 + 4 * 3;

int Key(int sprite, int band) { return sprite < 4 ? sprite : 4 + (sprite - 4) * 3 + band; }

struct State {
  glide::Track t[kTracks];
  float speed[kTracks] = {};   // (pixels a frame: the sprite's steps lately, averaged)
  int gone[kTracks] = {};      // (the picture a sprite last went missing: the game blinks things for a frame)
  int cy[kTracks] = {}, cx[kTracks] = {};   // the registers the track's last sample had
  glide::Track scroll;                      // x: the scroll's place (a21 + 8 x the cells moved)
  int scroll_pos = 0, scroll_xs = -1, scroll_d = 0;
  bool scroll_on = false;
  double seen = -1;
};
State g_s;
glide::Shown g_shown[kTracks];
double g_shown_clock = -1;

// As rmc_view's: a step seen in picture P glides over the frames from P - 1 on, as long as the frames since its last
// step (1 or 2: at most 2) - from wherever the track shows then.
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

// A sprite's step at its average speed: the game moves things on main-loop passes (6-7 a frame, uneven), so an enemy
// steps 4, 6, 4, 4, 12 ... pixels a frame - each step glides from where the sprite shows to its new place over as
// long as that distance takes at the speed its steps have lately averaged (at least a frame, at most 2.5): even motion,
// up to a couple of pixels behind the game. (A sprite the game blinks off for a frame keeps its track.)
void StepEven(glide::Track& t, float& speed, int& gone, bool live, int x, int y, int pic) {
  if (!live) {   // (missing for a frame or two: the track kept - it goes on from where it shows when it's back)
    if (!t.live) return;
    if (!gone) gone = pic;
    if (pic - gone >= 3) { t.live = false; speed = 0; gone = 0; }
    return;
  }
  gone = 0;
  if (!t.live) {
    Step(t, live, x, y, pic);
    speed = 0;
    return;
  }
  if (x == t.cx && y == t.cy) return;
  const float d = std::hypot(float(x - t.cx), float(y - t.cy));
  if (std::abs(x - t.cx) > kMaxStep || std::abs(y - t.cy) > kMaxStep) {   // (a wrap, a new thing: at once)
    Step(t, live, x, y, pic);
    speed = 0;
    return;
  }
  const double gap = pic - t.last_step;
  const bool resumed = gap > 2.5;   // (after a stop - the sheep let go: a frame's glide, as it was)
  if (!resumed) {
    const float v = float(d / std::max(gap, 1.0));
    speed = speed > 0 ? speed * 0.7f + v * 0.3f : v;
  }
  glide::Seg sg;
  sg.t0 = pic - 1 - 1e-4;
  sg.ex = float(x), sg.ey = float(y);
  glide::PosAt(t, sg.t0, &sg.sx, &sg.sy);
  const float left = std::hypot(sg.ex - sg.sx, sg.ey - sg.sy);
  sg.dur = resumed || speed <= 0 ? 1.0 : std::clamp(double(left / std::max(speed, 0.25f)), 1.0, 2.5);
  glide::AddSeg(t, sg);
  t.cx = x, t.cy = y;
  t.last_step = pic;
}

void Observe(double clock) {
  const uint8_t* m = c64lite::Ram();
  g_s.seen = clock;
  const int pic = int(std::floor(clock)) + 1;
  for (int i = 0; i < 8; ++i) {
    for (int b = 0; b < (i < 4 ? 1 : 3); ++b) {
      const int line = kSample[b];
      const int k = Key(i, b);
      const bool en = c64lite::SpriteRegAt(line, 0x15) >> i & 1;
      const int y = c64lite::SpriteRegAt(line, 2 * i + 1);
      // (sprites 4-7: shown in this band only if their display starts in it)
      const bool in = i < 4 || (y + 1 >= kBandLo[b] && y + 1 < kBandHi[b]);
      // X as the showing's first line has it (FineOffset's test): $D010 can change within a band - s834D's mask for
      // sprite 7 is 0 (eight ROLs: the bit falls out), so its X's top bit is left as something else sets it, and
      // read at the band's sample line it was often the last band's (a parked 480: x + 256), the enemy then drawn
      // with no glide. Sprites 0-3 are read at the sample line (their showing may come after $E9's new writes).
      const int xl = i >= 4 && in ? y + 1 : line;
      const int x = c64lite::SpriteRegAt(xl, 2 * i) | ((c64lite::SpriteRegAt(xl, 0x10) >> i & 1) << 8);
      StepEven(g_s.t[k], g_s.speed[k], g_s.gone[k], en && in, x, y, pic);
      g_s.cx[k] = x, g_s.cy[k] = y;
    }
  }
  // the scroll: a21 as this picture showed it (set at the last frame's $E9 by that frame's a23 / a24)
  const int xs = m[0x21] & 7;
  g_s.scroll_on = m[0x57] == 0;   // (a57: the title's chyron, the bands not scrolled)
  if (g_s.scroll_xs >= 0) {
    const int d = g_s.scroll_d;
    if (((g_s.scroll_pos + d) & 7) == xs) g_s.scroll_pos += d;
    else g_s.scroll_pos = ((g_s.scroll_pos + 1000) & ~7) | xs;   // (out of step: placed at once)
  } else {
    g_s.scroll_pos = xs;
  }
  g_s.scroll_xs = xs;
  g_s.scroll_d = m[0x23] ? -int(m[0x24]) : int(m[0x24]);   // (this frame's step, shown next picture)
  Step(g_s.scroll, true, g_s.scroll_pos, 0, pic);
}

int Band(int line) {
  for (int b = 0; b < 3; ++b)
    if (line >= kBandLo[b] && line < kBandHi[b]) return b;
  return -1;
}

// Render's offsets for each track (valid: drawn moved)
float g_dx[kTracks], g_dy[kTracks];
bool g_ok[kTracks];
float g_scroll_shift = 0;
int g_scroll_xs = -1;

bool FineOffset(int sprite, int line, float* dx, float* dy) {
  int k = -1;
  if (sprite < 4) k = sprite;
  else {
    const int b = Band(line);
    if (b < 0) return false;
    k = Key(sprite, b);
  }
  if (!g_ok[k] || line != g_s.cy[k] + 1) return false;
  const int x = c64lite::SpriteRegAt(line, 2 * sprite) | ((c64lite::SpriteRegAt(line, 0x10) >> sprite & 1) << 8);
  if (x != g_s.cx[k]) return false;
  *dx = g_dx[k];
  *dy = g_dy[k];
  return true;
}

float ScrollShift(int py) {
  if (g_scroll_shift == 0 || g_scroll_xs < 0) return 0;
  const int line = py + kTopLine;
  for (int b = 0; b < 2; ++b)
    if (line >= kScrollLo[b] && line < kScrollHi[b] && (c64lite::RowReg(py, 0) & 7) == g_scroll_xs)
      return g_scroll_shift;
  return 0;
}

}  // namespace

void Install() {
  Reset();
  c64lite::SetObserver(Observe, kBand4);
  c64lite::SetObserverInIrq(true);
  c64lite::SetFineRowShift(ScrollShift);
  c64lite::SetSpriteFineOffset(FineOffset);
}

void Reset() {
  g_s = State{};
  for (auto& s : g_shown) s = glide::Shown{};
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
  for (int k = 0; k < kTracks; ++k) glide::Correct(g_shown[k], old.t[k], g_s.t[k], g_shown_clock);
}

void SetShipFrom(const std::vector<uint8_t>*, double) {}

void Render(lr::Frame& out, double clock) {
  if (g_shown_clock >= 0)
    for (auto& s : g_shown) glide::Decay(s, clock - g_shown_clock);
  g_shown_clock = clock;
  const bool fresh = g_s.seen >= 0 && clock - g_s.seen < 2.5;
  for (int k = 0; k < kTracks; ++k) {
    g_ok[k] = false;
    const glide::Track& t = g_s.t[k];
    if (!fresh || !t.live) continue;
    float gx = 0, gy = 0;
    glide::PosAt(t, clock, &gx, &gy);
    const float dx = gx + g_shown[k].ox - float(t.cx), dy = gy + g_shown[k].oy - float(t.cy);
    if (std::fabs(dx) > kMaxStep || std::fabs(dy) > kMaxStep) continue;
    g_dx[k] = dx, g_dy[k] = dy, g_ok[k] = true;
  }
  // the scroll: the picture shows the place sampled a frame before it
  g_scroll_shift = 0;
  g_scroll_xs = -1;
  if (fresh && g_s.scroll_on && g_s.scroll.live) {
    float gx = 0, gy = 0;
    glide::PosAt(g_s.scroll, clock, &gx, &gy);
    const float d = gx - float(g_s.scroll.cx);
    if (std::fabs(d) < 8) {
      g_scroll_shift = d;
      g_scroll_xs = g_s.scroll_xs;
    }
  }
  c64lite::RenderScreenFine(out, nullptr, nullptr, kFine, nullptr, nullptr);
}

}  // namespace sisview
