// amc_view.cpp - see amc_view.h.
//
// Attack of the Mutant Camels C64 (mwenge's source: reference/attackofthemutantcamels/src/c64/amc.asm; NOTES.md
// "Native Attack of the Mutant Camels"). The mountains are screen rows 11-14 ($05B8 on): DrawLandscape ($1196) writes
// each row from its table (landscapeRow0..3: $21FF $2227 $224F $2277, entries 1..40) - column c shows entry
// landscapePosition ($10) - 39 + c, wrapped into 1..40: the 40 entries go round the 40 columns, a rotation. MoveLandscape
// steps landscapePosition by one (+1 flying right: the mountains move left a cell) then redraws: at full speed a step
// every ~3.3 frames (8 pixels at once), faster in the hyperdrive (its own loop: MainHyperDriveLoop - the view watches
// DrawLandscape itself, which both loops reach).
// The view tracks the position, unwrapped, as a glide (cells); a row is drawn by the view - from its table, shifted to
// the glided place, the cells at the edges going round - only while the screen shows that row exactly as the table
// gives it at the game's position - or, each cell, at the one before (DrawLandscape part way through: a row half
// redrawn is drawn whole); anything else there is drawn as the game has it.
// The sprites (owner 2026-12-10: "the ship movement especially is not smooth"): UpdateShipPosition writes the ship's
// sprite every 8 passes (~3.9 times a frame on PAL) - its Y a pixel a write while the stick is held (3, 3, 4 px a
// frame), its X (shipXPosition x 2) 2 px at a time as the speed / turn changes it (2, 2, 2, 2, 0 px a frame while
// turning). The view samples all 8 sprites at every pass of MainGameLoop ($1500) and MainHyperDriveLoop ($25C3) and
// glides each axis on its own between the writes (a glide lasting that axis's measured interval: X and Y step at
// different rates), drawn 4 x finer (c64lite::RenderScreenFine) so a sprite moves the same fraction on every picture.
// Moves over kSprMaxStep (a new shot, a camel coming on, the hyperdrive's jumps) are placed at once.
// HITS AS DRAWN (sprite_touch.h; owner 2026-12-28): a shot (sprite 1) counts on the camel's upper half - sprite 3 or 4 - when $D01E's
// bits ($95, read once a frame) masked with $7A are exactly shot + 3 or shot + 4. The camel's own four sprites touch each other
// in some steps and set theirs: every shot then went through; so did one across the seam of 3 and 4. Before the test ($1878) a
// shot drawn on 3 or 4 has $95 say so; a miss ($188A) puts it back. Hits the picture does not show stay: half the original's are the
// NEXT shot, at the ship's nose, on the last one's collision - without them a camel takes a third more hitting. (Its legs, 5 and 6: no hit, the game's rule.)
#include "amc_view.h"

#include <algorithm>
#include <cmath>
#include <cstdlib>
#include <cstring>

#include "c64lite.h"
#include "droids.h"
#include "glide.h"
#include "sprite_touch.h"

namespace amcview {
namespace {

constexpr uint16_t kDrawLandscape = 0x1196;
constexpr uint16_t kMainGameLoop = 0x1500, kMainHyperDriveLoop = 0x25C3;
constexpr uint16_t kHitTest = 0x1878, kHitMiss = 0x188A;
constexpr int kFine = 4;
constexpr int kSprMaxStep = 8;     // (pixels a write: the ship 1 (Y) / 2 (X); more is a jump)
// The ship's turn (owner 2026-12-23 "the player craft is not smooth"): the game puts it 16 px over at once (UpdateShipOffset:
// $90 - shipXOffset), then sweeps it across at ~6.5 px a frame; run-ahead sees the stick some frames early, so ~28 px
// came in one picture, then a stall. The drawn ship goes no faster than kTurnSpeed; what it's behind by is made up
// over the next frames (g_turn_lag, eased out). A move over kTurnJump (a new life) is placed at once.
constexpr float kTurnSpeed = 9.f, kTurnJump = 64.f;
constexpr double kTurnTau = 4.0;   // frames
constexpr double kSprFirst = 0.5;  // (frames a sprite's step glides until measured)
constexpr double kSprPause = 3.0;  // (a gap longer than this is a pause, not the step's rate)
constexpr uint16_t kPosition = 0x10;              // landscapePosition, 1..40
constexpr uint16_t kRowTable[4] = {0x21FF, 0x2227, 0x224F, 0x2277};   // entry i at table + i
constexpr uint16_t kRowScreen = 0x05B8;           // row 11, column 0 (screen $0400)
constexpr int kTopRow = 11, kRows = 4, kCols = 40, kWidth = 40;
constexpr uint8_t kSpace = 0x20;

struct State {
  glide::Track t;
  int cam = 0;      // the position, unwrapped (cells)
  int last_p = 0;   // landscapePosition at the last step (0: none yet)
  int prev_p = 0;   // ... and before it (DrawLandscape part way: a row's cells show one or the other)
  glide::Track sx[8], sy[8];   // the sprites' X and Y (pixels), each glided on its own
  double seen = -1;            // the clock at the last pass of a main loop
  int coll = -1;               // $95 as the game had it, during a hit test
  double last_hit = -1;        // the clock at the last hit of ours
  double last_own = -1;        // ... of the game's own
};
State g_s;
glide::Shown g_shown;
glide::Shown g_spr_shown[8];
double g_shown_clock = -1;
float g_turn_lag = 0, g_turn_x = -1;   // the ship: how far behind it is drawn, where it would have been (-1: not shown)

// Sprite i's place (X with its ninth bit) - false: not shown.
bool SpritePlace(int i, int* x, int* y) {
  if (!(c64lite::VicReg(0x15) >> i & 1)) return false;
  *x = c64lite::VicReg(2 * i) | ((c64lite::VicReg(0x10) >> i & 1) << 8);
  *y = c64lite::VicReg(2 * i + 1);
  return true;
}

// One axis of a sprite (v: its X or Y) seen at `clock`: the glide lasts the interval since this axis last moved,
// smoothed (the writes come every 8 passes; an axis moves on some of them - steady, but not every frame alike).
void ObserveAxis(glide::Track& t, bool live, int v, bool is_x, double clock) {
  const int x = is_x ? v : 0, y = is_x ? 0 : v;
  double step = t.live ? t.step : kSprFirst;
  if (t.live && (x != t.cx || y != t.cy) && t.last_step >= 0) {
    const double gap = clock - t.last_step;
    if (gap > 0.02 && gap < kSprPause) step = t.step * 0.5 + gap * 0.5;
  }
  glide::Observe(t, live, x, y, clock, kSprFirst, nullptr, 1, step, kSprMaxStep);
}

void ObserveSprites(double clock) {
  for (int i = 0; i < 8; ++i) {
    int x = 0, y = 0;
    const bool live = SpritePlace(i, &x, &y);
    ObserveAxis(g_s.sx[i], live, x, true, clock);
    ObserveAxis(g_s.sy[i], live, y, false, clock);
  }
  g_s.seen = clock;
}

int Wrap(int i) { return ((i - 1) % kWidth + kWidth) % kWidth + 1; }   // into 1..40

void HitTest(double clock) {
  uint8_t* m = c64lite::RamW();
  g_s.coll = -1;
  if (!g_s.sx[1].live || !g_s.sy[1].live) return;
  float at[5][2] = {}, unused = 0;
  int over = 0;
  for (int i : {1, 3, 4}) {
    if (!g_s.sx[i].live || !g_s.sy[i].live) continue;
    glide::PosAt(g_s.sx[i], clock, &at[i][0], &unused);
    glide::PosAt(g_s.sy[i], clock, &unused, &at[i][1]);
    if (i > 1) over += sprites::Over(1, m[0x07F9], at[1][0], at[1][1], i, m[0x07F8 + i], at[i][0], at[i][1]);
  }
  if (glide::g_log) glide::LogDraw(clock, 7, m[0x95], float(over), float(m[0x31]), at[1][0], at[1][1]);   // (tests)
  if (!droids::g_as_drawn) return;
  // One shot, one hit: the test runs ~6 times a frame, and after a hit of ours the hardware's collision of that same shot is
  // still to be read (it scored again), and by the camel each new shot at the ship's nose was a hit before it was shown.
  // So for two frames after ours no hit but by a shot seen since: none.
  const bool fresh = g_s.last_hit < 0 || std::fabs(clock - g_s.last_hit) >= 2.0;
  const uint8_t was = m[0x95] & 0x7A;
  if (!fresh) {
    if (was == 0x0A || was == 0x12) g_s.coll = m[0x95], m[0x95] &= uint8_t(~0x02);
    return;
  }
  if (was == 0x0A || was == 0x12) { g_s.last_own = clock; return; }   // (the game's own hit)
  if (over < sprites::kTouchPixels || (g_s.last_own >= 0 && std::fabs(clock - g_s.last_own) < 2.0)) return;
  g_s.last_hit = clock;
  g_s.coll = m[0x95];
  m[0x95] = uint8_t((m[0x95] & ~0x7A) | 0x0A);
}

void Observe(double clock) {   // DrawLandscape: landscapePosition is the new one, the rows not yet written
  if (c64lite::Pc() == kHitTest) return HitTest(clock);
  if (c64lite::Pc() == kHitMiss) {
    if (g_s.coll >= 0) c64lite::RamW()[0x95] = uint8_t(g_s.coll);
    g_s.coll = -1;
    return;
  }
  if (c64lite::Pc() != kDrawLandscape) { ObserveSprites(clock); return; }
  const int p = c64lite::Ram()[kPosition];
  if (p < 1 || p > kWidth) return;
  if (g_s.last_p == 0) {
    g_s.cam = p;
  } else {
    int d = p - g_s.last_p;
    if (d > kWidth / 2) d -= kWidth;
    if (d < -kWidth / 2) d += kWidth;
    g_s.cam += d;
  }
  g_s.prev_p = g_s.last_p ? g_s.last_p : p;
  g_s.last_p = p;
  glide::Observe(g_s.t, true, g_s.cam, 0, clock, 4.0);
}

bool g_swap[kRows];
bool SwapCell(int cell, uint8_t* ch, uint8_t*) {
  const int r = cell / kCols - kTopRow;
  if (r < 0 || r >= kRows || !g_swap[r]) return false;
  *ch = kSpace;
  return true;
}

int g_base = 0;   // the glided place, in pixels from the game's: pixel px shows the game's pixel px + g_base
int g_p = 1;      // landscapePosition as the picture has it
uint8_t g_col[kRows];

void Under(lr::Frame& out) {
  const uint8_t* m = c64lite::Ram();
  const int k0 = int(std::floor(g_base / 8.0));
  for (int r = 0; r < kRows; ++r) {
    if (!g_swap[r]) continue;
    for (int k = k0; k <= k0 + kCols; ++k) {   // the game's column k (beyond the edges: going round)
      const uint8_t ch = m[kRowTable[r] + Wrap(g_p - (kCols - 1) + k)];
      c64lite::DrawGlyphClipped(out, k * 8 - g_base, (kTopRow + r) * 8, ch, g_col[r], 0, kCols * 8);
    }
  }
}

}  // namespace

void Install() {
  Reset();
  c64lite::SetObserver(Observe, kDrawLandscape);
  c64lite::AddSyncPc(kMainGameLoop);
  c64lite::AddSyncPc(kMainHyperDriveLoop);
  c64lite::AddSyncPc(kHitTest);
  c64lite::AddSyncPc(kHitMiss);
}

void Reset() {
  g_s = State{};
  g_shown = glide::Shown{};
  for (glide::Shown& s : g_spr_shown) s = glide::Shown{};
  g_shown_clock = -1;
  g_turn_lag = 0, g_turn_x = -1;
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
  for (int i = 0; i < 8; ++i) {   // (two tracks, one Shown: X from the one, Y from the other)
    glide::Shown a = g_spr_shown[i], b = g_spr_shown[i];
    glide::Correct(a, old.sx[i], g_s.sx[i], g_shown_clock);
    glide::Correct(b, old.sy[i], g_s.sy[i], g_shown_clock);
    g_spr_shown[i].ox = a.ox;
    g_spr_shown[i].oy = b.oy;
  }
  if (old.cam - old.t.cx != g_s.cam - g_s.t.cx) { g_shown = glide::Shown{}; return; }
  glide::Correct(g_shown, old.t, g_s.t, g_shown_clock);
}

void SetShipFrom(const std::vector<uint8_t>*, double) {}   // (the ship is a sprite: the machine draws it)

void Render(lr::Frame& out, double clock) {
  const double passed = g_shown_clock >= 0 ? clock - g_shown_clock : 0;
  if (g_shown_clock >= 0) {
    glide::Decay(g_shown, clock - g_shown_clock);
    for (glide::Shown& s : g_spr_shown) glide::Decay(s, clock - g_shown_clock);
  }
  g_shown_clock = clock;
  for (bool& s : g_swap) s = false;
  const uint8_t* m = c64lite::Ram();
  const int p = m[kPosition];
  if (g_s.t.live && p == g_s.last_p) {
    float x = 0, y = 0;
    glide::PosAt(g_s.t, clock, &x, &y);
    g_base = int(std::lround(x + g_shown.ox)) - g_s.cam * 8;
    g_p = p;
    if (g_base != 0) {
      for (int r = 0; r < kRows; ++r) {
        bool same = true;
        const uint8_t col = c64lite::Peek(uint16_t(0xD800 + (kTopRow + r) * kCols)) & 15;
        for (int c = 0; c < kCols && same; ++c) {
          const uint8_t ch = m[kRowScreen + r * kCols + c];
          same = (ch == m[kRowTable[r] + Wrap(p - (kCols - 1) + c)] ||
                  ch == m[kRowTable[r] + Wrap(g_s.prev_p - (kCols - 1) + c)]) &&
                 (c64lite::Peek(uint16_t(0xD800 + (kTopRow + r) * kCols + c)) & 15) == col;
        }
        g_swap[r] = same;
        g_col[r] = col;
      }
    }
  }
  // the sprites: each drawn offset from where the game has it to its glided place
  float sdx[8] = {}, sdy[8] = {};
  const bool playing = g_s.seen >= 0 && clock - g_s.seen < 0.5;
  for (int i = 0; playing && i < 8; ++i) {
    int x = 0, y = 0;
    if (!SpritePlace(i, &x, &y) || !g_s.sx[i].live || !g_s.sy[i].live) continue;
    float g[2] = {};
    bool ok = true;
    for (int a = 0; a < 2 && ok; ++a) {
      glide::Track t = a ? g_s.sy[i] : g_s.sx[i];
      const int v = a ? y : x, tv = a ? t.cy : t.cx;
      // (moved in the pass running now: its glide starts there - on a copy, the tracks stay the samples')
      if (v != tv && std::abs(v - tv) <= kSprMaxStep)
        glide::Observe(t, true, a ? 0 : v, a ? v : 0, std::max(g_s.seen, t.last_step), kSprFirst, nullptr, 1,
                       t.step, kSprMaxStep);
      if ((a ? t.cy : t.cx) != v) { ok = false; break; }   // (a jump not yet seen: as the game has it)
      float gx = 0, gy = 0;
      glide::PosAt(t, clock, &gx, &gy);
      g[a] = (a ? gy + g_spr_shown[i].oy : gx + g_spr_shown[i].ox) - float(v);
      if (std::fabs(g[a]) > kSprMaxStep) ok = false;
    }
    if (!ok) continue;
    sdx[i] = g[0];
    sdy[i] = g[1];
  }
  {   // the ship's turn (above)
    int x = 0, y = 0;
    if (!playing || !SpritePlace(0, &x, &y)) {
      g_turn_lag = 0, g_turn_x = -1;
    } else {
      const float want = float(x) + sdx[0], move = want - g_turn_x, most = kTurnSpeed * float(std::max(0.0, passed));
      if (g_turn_x < 0 || std::fabs(move) > kTurnJump) g_turn_lag = 0;
      else {
        g_turn_lag *= float(std::exp(-std::max(0.0, passed) / kTurnTau));
        if (std::fabs(move) > most) g_turn_lag -= move - std::copysign(most, move);
      }
      if (std::fabs(g_turn_lag) < 0.05f) g_turn_lag = 0;
      g_turn_x = want;
      sdx[0] += g_turn_lag;
    }
  }
  c64lite::RenderScreenFine(out, SwapCell, Under, kFine, sdx, sdy);
}

}  // namespace amcview
