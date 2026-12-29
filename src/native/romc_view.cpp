// romc_view.cpp - see romc_view.h.
//
// Return of the Mutant Camels C64 (mwenge's source of Rollin Hand's crack: reference/returnofthemutantcamels/src/
// romc.asm - the game's RAM the same as the tape's; NOTES.md "Native Return of the Mutant Camels"). The raster IRQ
// (p0A69) runs five handlers a frame, at lines $00 / $46 / $80 / $DA / $F9 (f09D0; a05 picks the handler):
//  - $00 (b0AA2): 25 rows, the sky's colour, sprites for the top band (s0B81: the heads in the opened top border);
//  - $46 (b0C95): $D016's fine X = a08 (the clouds, screen rows 4-8), the play's sprites from the game's tables (s0CF6:
//    X f3180+X, Y f3188+X ...);
//  - $80 (b0E7F): fine X = a09, multicolour (the statues, rows 13-20); s0B1B rotates the ground's character lines
//    ($6020-$603B: chars 4-7, screen rows 21-24 - raster lines 219-246): seven groups of 1..7 lines, group X every
//    f0A15+X frames by f0A1C+X pixels (1/8, 1/4, 1/2, 1, 2, 3, 4 a frame) - a ROL each pixel, so the lines move left;
//  - $DA (b0CB7): fine X 0, the ground's colour;
//  - $F9 (b0A76): 24 rows (the border never closes: the sky and ground run on into it), then the game's own work -
//    s1091 steps the scroll: a08 down a pixel every frame (at -1: 7, and the screens at $4400 / $4800 swapped - the
//    other one holds the clouds a cell on), a09 down every other frame.
// The enemies move on main-loop passes (s28D9: each sprite's countdowns; ~8.6 passes a frame), so they step unevenly.
// The view samples at the $F9 handler's start (b0A76, $0A76: a08 / a09 still this frame's, the sprites as both bands
// showed them - c64lite's sprite lines) and keeps:
//  - a glide track per sprite and band (top: lines up to $46; play: below), stepped at the sprite's average speed
//    (Sheep in Space's StepEven), each showing drawn at its track's place less the registers' (4 x finer:
//    RenderScreenFine with SetSpriteFineOffset);
//  - the clouds' and the statues' places (a08 / a09 less 8 x their wraps), glided as a sprite is (a step seen in picture
//    P glides from P - 1 over the frames since the last step), their lines shifted by the glided place less the game's
//    - only while a line's $D016 has the sampled fine X;
//  - the ground: each group's frames since its last rotation (f0A15+X - its counter f0A0E+X) - its lines drawn shifted
//    right by the pixels still to come, sliding left to the game's place over the group's period.
#include "romc_view.h"

#include <algorithm>
#include <cmath>
#include <cstring>

#include "c64lite.h"
#include "droids.h"
#include "glide.h"
#include "sprite_touch.h"

namespace romcview {
namespace {

constexpr uint16_t kSample = 0x0A76;   // b0A76: the $F9 handler's start
constexpr uint16_t kBoxes = 0x1FE1;    // (s1FBF: back from s1F53 - A: do the boxes of shot X and enemy Y touch? BEQ no)
constexpr uint16_t kHit = 0x1FE3;      // (... they do)
constexpr int kTopLine = 15;           // (c64lite: picture row 0's raster line)
constexpr int kFine = 4;
constexpr int kMaxStep = 24;
// the sprite bands: raster lines a showing may start on, and a line to read each band's registers at
constexpr int kBandLo[2] = {0x00, 0x47}, kBandHi[2] = {0x47, 0x138};
constexpr int kBandSample[2] = {0x30, 0xF0};
constexpr int kTracks = 16;
// the scrolled bands' lines ($D016 = a08: the clouds; = a09: the statues)
constexpr int kCloudLo = 0x47, kCloudHi = 0x81, kStatueLo = 0x81, kStatueHi = 0xDB;
// the ground's rotated lines: group g's first line (byte 1 + 2 + ... + g of $6020 on: raster line 219 + that)
constexpr int kGroundLine = 219;
constexpr uint16_t kGroundCount = 0x0A0E, kGroundPeriod = 0x0A15, kGroundStep = 0x0A1C;

int Key(int sprite, int band) { return band * 8 + sprite; }

struct State {
  glide::Track t[kTracks];
  float speed[kTracks] = {};
  int gone[kTracks] = {};
  int cy[kTracks] = {}, cx[kTracks] = {};   // the registers the track's last sample had
  glide::Track band[2];                     // clouds, statues: x = fine X - 8 x wraps
  int band_xs[2] = {-1, -1}, band_wraps[2] = {};
  bool scrolling = false;                   // (a58 = 0, a08DE = 0: the game's scroll and ground running)
  uint8_t ground_count[7] = {};             // the ground groups' counters, as sampled
  int ground_pic = 0;                       // ... in that picture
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

// As sis_view's: a sprite's step glides from where it shows to its new place over as long as that distance takes at
// the speed its steps have lately averaged (at least a frame, at most 2.5); a sprite missing for a frame or two keeps
// its track.
void StepEven(glide::Track& t, float& speed, int& gone, bool live, int x, int y, int pic) {
  if (!live) {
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
  if (std::abs(x - t.cx) > kMaxStep || std::abs(y - t.cy) > kMaxStep) {
    Step(t, live, x, y, pic);
    speed = 0;
    return;
  }
  const double gap = pic - t.last_step;
  const bool resumed = gap > 2.5;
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

// HITS AS DRAWN (NOTES.md): the game's boxes start at both sprites' top left corners, and a shot's is small - the camel's (the
// Beastie weapon) 10 x 10 of a picture 24 x 21: its legs and its back went through things.
bool Ink(int i, int x, int y) {   // sprite i's pixel (x, y) from its top left, from the game's own tables
  const uint8_t* m = c64lite::Ram();
  if (m[0x31A0 + i]) x >>= 1;
  if (m[0x31A8 + i]) y >>= 1;
  if (x < 0 || x >= 24 || y < 0 || y >= 21) return false;
  const uint8_t v = m[0x4000 + m[0x31B0 + i] * 64 + y * 3 + (x >> 3)];
  return m[0x3198 + i] ? (v >> (6 - (x & 6)) & 3) != 0 : (v >> (7 - (x & 7)) & 1) != 0;
}
// The pixels shot b and enemy k have on each other where they are drawn.
int Over(int b, int k, double clock) {
  const uint8_t* m = c64lite::Ram();
  const glide::Track &tb = g_s.t[Key(b, 1)], &tk = g_s.t[Key(k, 1)];
  if (!tb.live || !tk.live || !m[0x3188 + b] || !m[0x3188 + k]) return 0;
  float bx = 0, by = 0, kx = 0, ky = 0;
  glide::PosAt(tb, clock, &bx, &by);
  glide::PosAt(tk, clock, &kx, &ky);
  const int dx = int(std::lround(bx - kx)), dy = int(std::lround(by - ky));
  if (std::abs(dx) >= 48 || std::abs(dy) >= 42) return 0;
  int n = 0;
  for (int y = 0; y < 42; ++y)
    for (int x = 0; x < 48; ++x) n += Ink(b, x, y) && Ink(k, x + dx, y + dy);
  return n;
}
void HitAsDrawn(double clock) {
  if (!droids::g_as_drawn || c64lite::RegA() != 0) return;
  const uint8_t* m = c64lite::Ram();
  const int b = c64lite::RegX(), k = c64lite::RegY();
  if (b < 1 || b > 4 || k <= b || k > 7) return;
  if (m[0x1896 + b] == 2 || m[0x1896 + b] == 3) return;   // (kinds that fly on after a hit: one a frame, the game's own count)
  if (m[0x3248 + k] < 2 || m[0x31C0 + k] >= 0x80) return;   // (nothing to hit: an explosion)
  // (a sprite just put somewhere else is still drawn where it was)
  const auto moved = [m](int i) {
    const glide::Track& t = g_s.t[Key(i, 1)];
    return std::abs(t.cx - (m[0x3180 + i] | m[0x3190 + i] << 8)) > kMaxStep || std::abs(t.cy - m[0x3188 + i]) > kMaxStep;
  };
  if (moved(b) || moved(k) || Over(b, k, clock) < sprites::kTouchPixels) return;
  c64lite::LoadA(1);
}

void Observe(double clock) {
  if (c64lite::Pc() == kBoxes) return HitAsDrawn(clock);
  if (c64lite::Pc() == kHit) {   // (tests: --enemylog) shot X hits enemy Y
    if (glide::g_log) std::fprintf(glide::g_log, "H,%.3f,%d,%d\n", clock, c64lite::RegX(), c64lite::RegY());
    return;
  }
  const uint8_t* m = c64lite::Ram();
  g_s.seen = clock;
  const int pic = int(std::floor(clock)) + 1;
  for (int b = 0; b < 2; ++b) {
    const int line = kBandSample[b];
    for (int i = 0; i < 8; ++i) {
      const int k = Key(i, b);
      const bool en = c64lite::SpriteRegAt(line, 0x15) >> i & 1;
      const int x = c64lite::SpriteRegAt(line, 2 * i) | ((c64lite::SpriteRegAt(line, 0x10) >> i & 1) << 8);
      const int y = c64lite::SpriteRegAt(line, 2 * i + 1);
      const bool in = y + 1 >= kBandLo[b] && y + 1 < kBandHi[b];   // (its display starts in this band)
      StepEven(g_s.t[k], g_s.speed[k], g_s.gone[k], en && in, x, y, pic);
      g_s.cx[k] = x, g_s.cy[k] = y;
    }
  }
  // the scroll: a08 / a09 as this frame showed them (s1091 steps them after this point)
  g_s.scrolling = m[0x58] == 0 && m[0x08DE] == 0;
  for (int b = 0; b < 2; ++b) {
    const int xs = m[0x08 + b] & 7;
    if (g_s.band_xs[b] >= 0 && xs > g_s.band_xs[b]) ++g_s.band_wraps[b];   // (7 after 0: a cell on)
    g_s.band_xs[b] = xs;
    if (g_s.band_wraps[b] > 1000) g_s.band_wraps[b] -= 1000;   // (kept small: a jump of 8000 is placed at once)
    Step(g_s.band[b], true, xs - 8 * g_s.band_wraps[b], 0, pic);
  }
  for (int g = 0; g < 7; ++g) g_s.ground_count[g] = m[kGroundCount + g];
  g_s.ground_pic = pic;
}

int BandOf(int line) {
  for (int b = 0; b < 2; ++b)
    if (line >= kBandLo[b] && line < kBandHi[b]) return b;
  return -1;
}

// Render's offsets
float g_dx[kTracks], g_dy[kTracks];
bool g_ok[kTracks];
float g_band_shift[2] = {};
int g_band_xs[2] = {-1, -1};
float g_ground_shift[7] = {};

bool FineOffset(int sprite, int line, float* dx, float* dy) {
  const int b = BandOf(line);
  if (b < 0) return false;
  const int k = Key(sprite, b);
  if (!g_ok[k] || line != g_s.cy[k] + 1) return false;
  const int x = c64lite::SpriteRegAt(line, 2 * sprite) | ((c64lite::SpriteRegAt(line, 0x10) >> sprite & 1) << 8);
  if (x != g_s.cx[k]) return false;
  *dx = g_dx[k];
  *dy = g_dy[k];
  return true;
}

float RowShift(int py) {
  const int line = py + kTopLine;
  if (line >= kGroundLine && line < kGroundLine + 28) {
    int g = 0, first = 0;
    while (g < 7 && line - kGroundLine >= first + g + 1) first += ++g;   // (group g: lines first .. first + g)
    return g < 7 ? g_ground_shift[g] : 0.f;
  }
  const int b = line >= kCloudLo && line < kCloudHi ? 0 : line >= kStatueLo && line < kStatueHi ? 1 : -1;
  if (b < 0 || g_band_xs[b] < 0 || g_band_shift[b] == 0) return 0;
  return (c64lite::RowReg(py, 0) & 7) == g_band_xs[b] ? g_band_shift[b] : 0.f;
}

}  // namespace

void Install() {
  Reset();
  c64lite::SetObserver(Observe, kSample);
  c64lite::SetObserverInIrq(true);
  c64lite::AddSyncPc(kBoxes);
  c64lite::AddSyncPc(kHit);
  c64lite::SetFineRowShift(RowShift);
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
  if (glide::g_log) {   // (tests: --enemylog) the play's sprites: as the game has them, and as drawn
    const uint8_t* g = c64lite::Ram();
    std::fprintf(glide::g_log, "R,%.3f,%d,%d,%d,%d", clock, g[0x3268], g[0x3269], g[0x1C1C], g[0x58]);
    for (int i = 0; i < 8; ++i) {
      const glide::Track& t = g_s.t[Key(i, 1)];
      float x = -999, y = -999;
      if (t.live) glide::PosAt(t, clock, &x, &y);
      std::fprintf(glide::g_log, ",%d:%d:%d:%d:%d:%.1f:%.1f", g[0x3180 + i] | g[0x3190 + i] << 8, g[0x3188 + i], g[0x31B0 + i], g[0x31C0 + i],
                   (g[0x3198 + i] != 0) | (g[0x31A0 + i] != 0) << 1 | (g[0x31A8 + i] != 0) << 2, x, y);
      std::fprintf(glide::g_log, ":%d:%d:%d:%d:%d:%d", g[0x3248 + i], g[0x3250 + i], g[0x3200 + i], g[0x3210 + i], g[0x3220 + i], g[0x3258 + i]);
    }
    std::fprintf(glide::g_log, ",");   // ... and the pixels each shot (1-4) has on each other sprite, as drawn: "shot.other.pixels"
    for (int b = 1; b <= 4; ++b)
      for (int k = b + 1; k < 8; ++k)
        if (const int n = Over(b, k, clock)) std::fprintf(glide::g_log, " %d.%d.%d", b, k, n);
    std::fprintf(glide::g_log, "\n");
  }
  for (int b = 0; b < 2; ++b) {
    g_band_shift[b] = 0;
    g_band_xs[b] = -1;
    if (!fresh || !g_s.scrolling || !g_s.band[b].live) continue;
    float gx = 0, gy = 0;
    glide::PosAt(g_s.band[b], clock, &gx, &gy);
    const float d = gx - float(g_s.band[b].cx);
    if (std::fabs(d) < 8) {
      g_band_shift[b] = d;
      g_band_xs[b] = g_s.band_xs[b];
    }
  }
  // the ground: group g rotated e frames before the sampled picture; its glide runs from that picture - 1 over its
  // period, from the pixels it moved (shown at the old place) down to 0
  const uint8_t* m = c64lite::Ram();
  for (int g = 0; g < 7; ++g) {
    g_ground_shift[g] = 0;
    if (!fresh || !g_s.scrolling) continue;
    const int period = m[kGroundPeriod + g], step = m[kGroundStep + g];
    if (period <= 0 || period > 16 || step <= 0 || step > 8) continue;
    const int e = period - g_s.ground_count[g];
    if (e < 0 || e >= period) continue;
    const double since = clock - (g_s.ground_pic - e - 1);
    const double f = std::clamp(since / period, 0.0, 1.0);
    g_ground_shift[g] = float(step * (1.0 - f));
  }
  c64lite::RenderScreenFine(out, nullptr, nullptr, kFine, nullptr, nullptr);
}

}  // namespace romcview
