// lz64_view.cpp - see lz64_view.h.
//
// Laser Zone C64 (our disassembly: disasm/laserzone_c64.asm; NOTES.md "Native Laser Zone C64"). The guns and their
// shots are sprites, moved a pixel or two at each stick read (below). The aliens are 2 x 2 blocks of
// multicolour characters (screen $0400): 16 slots, x $1200+i, y $1300+i (the block's top-left cell), state $1400+i
// (bit 0 the animation frame; $80 heading down; $40 running along a gun's lane at half speed; $10 / $20 exploding,
// dying - left as the game draws them). They step a whole cell: every ~10 frames (~20 along a lane), the animation
// frame every ~10. The block is four consecutive characters c, c+1 (below), c+2 (right), c+3 (right, below); c a
// multiple of 4 ($48 / $4C, $50 / $54 ...).
// The sprites (the guns, their shots) move a pixel or two at each of the game's stick reads - every 44 passes, 2.3 a
// frame (2 or 3: the guns jittered, 2 px one frame and 3 the next; owner 2026-12-08). The view tracks each sprite's
// place at every pass and glides it between the reads (the glide lasting the reads' measured interval), the picture
// 4 x finer so a sprite moves the same fraction of a pixel on every picture (c64lite::RenderScreenFine).
// The view tracks each slot by cells at every pass of the main loop ($8349), hides the block's cells and draws its
// four characters at the track's glided place - under the sprites (c64lite's RenderScreen hook: the sprites, all
// behind the background - $D01B = $FF - go behind them as they would the game's own). Slots keep their place after
// their alien has gone: an alien is only taken over while the screen shows its block there (or, for one frame, the
// one block the game is between erasing and redrawing); nothing is drawn while the main loop isn't running.
#include "lz64_view.h"

#include <algorithm>
#include <cmath>
#include <cstdlib>
#include <cstring>
#include <iterator>

#include "c64lite.h"
#include "droids.h"
#include "glide.h"

namespace lz64view {
namespace {

constexpr uint16_t kMainLoop = 0x8349;
constexpr int kSlots = 16, kCols = 40, kRows = 25, kCells = kCols * kRows;
constexpr uint8_t kSpace = 0x20;

constexpr int kFine = 4;

struct State {
  glide::Track t[kSlots];
  glide::Track spr[8];      // the sprites, in pixels
  double seen = -1;         // the clock at the main loop's last pass
  double read_at = -1;      // ... at the last pass after a stick read
  double read_dt = 0.43;    // frames between reads (smoothed)
};
State g_s;
glide::Shown g_shown[kSlots];
glide::Shown g_spr_shown[8];
double g_shown_clock = -1;
bool g_seen_self[kSlots];    // the last picture's screen showed the block (display state)
uint8_t g_last_c[kSlots];    // ... with this first character
uint8_t g_last_col[kSlots][4];

bool Slot(int i, int* x, int* y, uint8_t* st) {
  const uint8_t* m = c64lite::Ram();
  *x = m[0x1200 + i];
  *y = m[0x1300 + i];
  *st = m[0x1400 + i];
  if (*st & 0x30) return false;   // (exploding, dying)
  return (*x || *y) && *x < kCols - 1 && *y < kRows - 1;
}

// Sprite i's place (X with its ninth bit) - false: not shown.
bool SpritePlace(int i, int* x, int* y) {
  if (!(c64lite::VicReg(0x15) >> i & 1)) return false;
  *x = c64lite::VicReg(2 * i) | ((c64lite::VicReg(0x10) >> i & 1) << 8);
  *y = c64lite::VicReg(2 * i + 1);
  return true;
}
// Where the alien steps next: on its way, a cell on; along a gun's lane, toward the gun (as the game works it out, $877F).
void Next(int x, int y, uint8_t st, int* nx, int* ny) {
  const bool down = st & 0x80;
  *nx = x, *ny = y;
  if (!(st & 0x40)) ++(down ? *ny : *nx);
  else if (down) *nx += int8_t(uint8_t((uint8_t(c64lite::VicReg(0) - 0x10) >> 3) - x)) >= 0 ? 1 : -1;
  else *ny += int8_t(uint8_t((uint8_t(c64lite::VicReg(3) - 0x2E) >> 3) - y)) >= 0 ? 1 : -1;
}

// The aliens' blocks are 16 pixels wide, a shot's ink ~4 in its sprite's corner: the shot's middle from the block's.
constexpr float kShotX = 24 - 4.5f + 8, kShotY = 50 - 2.5f + 8, kReach = 8.5f;

// HITS AS DRAWN (droids.h): in the pass the shots step ($12 runs out), a shot drawn on an alien is put on that alien's block
// and the collision it would have made there noted ($14): the game's own hit follows. (Not in a pass that reads the
// collisions anew, $0E: the next step then.)
void HitAsDrawn(double clock) {
  uint8_t* m = c64lite::RamW();
  if (!droids::g_as_drawn || m[0x12] != 1 || m[0x0E] == 1) return;
  bool taken[kSlots] = {};
  for (int i = 2; i < 6; ++i) {
    if (!c64lite::VicReg(2 * i) || !g_s.spr[i].live) continue;
    float x = 0, y = 0;
    glide::PosAt(g_s.spr[i], clock, &x, &y);
    const int k = droids::Touched(g_s.t, kSlots, x - kShotX, y - kShotY, clock, kReach, kReach);
    if (k < 0 || taken[k]) continue;
    const int ax = m[0x1200 + k], ay = m[0x1300 + k];
    const uint8_t c = m[0x400 + ay * kCols + ax];
    if (c < 0x48 || c > 0x57) continue;   // (mid-redraw)
    taken[k] = true;
    c64lite::PokeVic(2 * i, uint8_t(0x14 + 8 * ax + 4));
    c64lite::PokeVic(2 * i + 1, uint8_t(0x32 + 8 * ay + 4));
    m[0x14] |= uint8_t(1 << i);
  }
}
constexpr int kSprMaxStep = 4;   // (pixels a read: the guns 1, shots 2; more is a jump - a wrap, a new shot)

void Observe(double clock) {
  if (c64lite::Ram()[0x0E] == 0x2C) {   // (a read in the pass just run: its counter reloaded)
    if (g_s.read_at >= 0) {
      const double gap = clock - g_s.read_at;
      if (gap > 0.1 && gap < 1.5) g_s.read_dt = g_s.read_dt * 0.9 + gap * 0.1;
    }
    g_s.read_at = clock;
  }
  for (int i = 0; i < 8; ++i) {
    int x = 0, y = 0;
    const bool live = SpritePlace(i, &x, &y);
    glide::Observe(g_s.spr[i], live, x, y, clock, g_s.read_dt, nullptr, 1, g_s.read_dt, kSprMaxStep);
  }
  g_s.seen = clock;
  for (int i = 0; i < kSlots; ++i) {
    int x = 0, y = 0;
    uint8_t st = 0;
    const bool live = Slot(i, &x, &y, &st);
    glide::Track& t = g_s.t[i];
    if (live && t.live && (x != t.cx || y != t.cy) && std::abs(x - t.cx) <= 1 && std::abs(y - t.cy) <= 1) {
      int nx = 0, ny = 0;
      Next(x, y, st, &nx, &ny);
      droids::StepCentred(t, x, y, nx, ny, clock);
    } else {
      glide::Observe(t, live, x, y, clock, (st & 0x40) ? 20 : 10);
    }
  }
  HitAsDrawn(clock);
}

bool g_swap[kCells];
bool SwapCell(int cell, uint8_t* ch, uint8_t*) {
  if (cell < 0 || cell >= kCells || !g_swap[cell]) return false;
  *ch = kSpace;
  return true;
}

struct Draw { int i; uint8_t c; uint8_t col[4]; };
Draw g_draws[kSlots];
int g_nd = 0;
double g_draw_clock = 0;

void Under(lr::Frame& out) {
  for (int k = 0; k < g_nd; ++k) {
    const Draw& d = g_draws[k];
    float x = 0, y = 0;
    glide::PosAt(g_s.t[d.i], g_draw_clock, &x, &y);
    x += g_shown[d.i].ox;
    y += g_shown[d.i].oy;
    glide::LogDraw(g_draw_clock, 5, d.i, x, y, float(g_s.t[d.i].cx * 8), float(g_s.t[d.i].cy * 8));   // (tests)
    const int px = int(std::lround(x)), py = int(std::lround(y));
    for (int dx = 0; dx < 2; ++dx)
      for (int dy = 0; dy < 2; ++dy)
        c64lite::DrawGlyph(out, px + dx * 8, py + dy * 8, uint8_t(d.c + dx * 2 + dy), d.col[dx * 2 + dy]);
  }
}

}  // namespace

void Install() {
  Reset();
  c64lite::SetObserver(Observe, kMainLoop);
}

void Reset() {
  g_s = State{};
  for (glide::Shown& s : g_shown) s = glide::Shown{};
  for (glide::Shown& s : g_spr_shown) s = glide::Shown{};
  g_shown_clock = -1;
  std::fill(std::begin(g_seen_self), std::end(g_seen_self), false);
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
  for (int i = 0; i < kSlots; ++i) glide::Correct(g_shown[i], old.t[i], g_s.t[i], g_shown_clock);
  for (int i = 0; i < 8; ++i) glide::Correct(g_spr_shown[i], old.spr[i], g_s.spr[i], g_shown_clock);
}

void SetShipFrom(const std::vector<uint8_t>*, double) {}   // (the guns are sprites: the machine draws them)

void Render(lr::Frame& out, double clock) {
  if (g_shown_clock >= 0)
    for (glide::Shown& s : g_shown) glide::Decay(s, clock - g_shown_clock);
  if (g_shown_clock >= 0)
    for (glide::Shown& s : g_spr_shown) glide::Decay(s, clock - g_shown_clock);
  g_shown_clock = clock;
  std::fill(std::begin(g_swap), std::end(g_swap), false);
  g_nd = 0;
  g_draw_clock = clock;
  const uint8_t* m = c64lite::Ram();
  const bool playing = g_s.seen >= 0 && clock - g_s.seen < 0.5;
  bool seen_now[kSlots] = {};
  int blanks = 0;
  for (int i = 0; playing && i < kSlots; ++i) {
    int x = 0, y = 0;
    uint8_t st = 0;
    if (!Slot(i, &x, &y, &st) || !g_s.t[i].live) continue;
    int cell[4];
    uint8_t ch[4];
    for (int dx = 0; dx < 2; ++dx)
      for (int dy = 0; dy < 2; ++dy) {
        const int k = dx * 2 + dy;
        cell[k] = (y + dy) * kCols + x + dx;
        ch[k] = m[0x400 + cell[k]];
      }
    const bool block = (ch[0] & 3) == 0 && ch[0] >= 0x40 && ch[0] < 0x80 && ch[1] == ch[0] + 1 &&
                       ch[2] == ch[0] + 2 && ch[3] == ch[0] + 3;
    const bool blank = ch[0] == kSpace && ch[1] == kSpace && ch[2] == kSpace && ch[3] == kSpace;
    if (!block && !blank) continue;
    if (blank && (!g_seen_self[i] || ++blanks > 1)) continue;
    Draw d{i, block ? ch[0] : g_last_c[i], {}};
    for (int k = 0; k < 4; ++k) d.col[k] = block ? c64lite::Peek(uint16_t(0xD800 + cell[k])) : g_last_col[i][k];
    if (block) {
      seen_now[i] = true;
      g_last_c[i] = d.c;
      std::memcpy(g_last_col[i], d.col, 4);
    }
    for (int k = 0; k < 4; ++k) g_swap[cell[k]] = true;
    g_draws[g_nd++] = d;
  }
  if (blanks > 1) {   // two or more blank: the screen was cleared - draw none of those
    int w = 0;
    for (int k = 0; k < g_nd; ++k)
      if (seen_now[g_draws[k].i]) g_draws[w++] = g_draws[k];
    g_nd = w;
  }
  std::memcpy(g_seen_self, seen_now, sizeof g_seen_self);
  // the sprites: each drawn offset from where the game has it to its glided place
  float sdx[8] = {}, sdy[8] = {};
  for (int i = 0; playing && i < 8; ++i) {
    int x = 0, y = 0;
    if (!SpritePlace(i, &x, &y) || !g_s.spr[i].live) continue;
    glide::Track t = g_s.spr[i];
    // (moved in the pass running now: its glide starts there - on a copy, the tracks stay the samples')
    if ((x != t.cx || y != t.cy) && std::abs(x - t.cx) <= kSprMaxStep && std::abs(y - t.cy) <= kSprMaxStep)
      glide::Observe(t, true, x, y, std::max(g_s.seen, t.last_step), g_s.read_dt, nullptr, 1, g_s.read_dt,
                     kSprMaxStep);
    if (x != t.cx || y != t.cy) continue;   // (a jump not yet seen: as the game has it)
    float gx = 0, gy = 0;
    glide::PosAt(t, clock, &gx, &gy);
    const float dx = gx + g_spr_shown[i].ox - float(x), dy = gy + g_spr_shown[i].oy - float(y);
    if (std::fabs(dx) > 8 || std::fabs(dy) > 8) continue;
    sdx[i] = dx;
    sdy[i] = dy;
    glide::LogDraw(clock, i < 2 ? 3 : 1, i, x + dx - 24, y + dy - 50, float(x - 24), float(y - 50));   // (tests)
  }
  c64lite::RenderScreenFine(out, SwapCell, Under, kFine, sdx, sdy);
}

}  // namespace lz64view
