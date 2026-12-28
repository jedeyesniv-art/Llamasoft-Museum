// mx_view.cpp - see mx_view.h.
#include "mx_view.h"

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <initializer_list>
#include <iterator>

#include "glide.h"
#include "c16lite.h"
#include "c64lite.h"
#include "droids.h"
#include "vic20lite.h"

namespace mxview {
namespace {

// The game's characters and colours (reference/matrix/src/vic20 and c64/matrix.asm - the same in both).
constexpr uint8_t kGrid = 0x00, kSpace = 0x20;
constexpr uint8_t kShip = 0x07, kShipLeft = 0x0B, kShipRight = 0x0C, kBulletUp = 0x09, kBulletDown = 0x08;
constexpr uint8_t kLeftZapper = 0x01, kBottomZapper = 0x02, kCameloid = 0x5E, kLeftCameloid = 0x61;

// The game's variables: the VIC-20 and C64 programs share them (mwenge's labels); the C16 conversion (Aaron
// Liddiment's, 1986) has the same routines with its own (found by matching its code to the C64's - NOTES.md).
struct Addrs {
  uint16_t ship_x, ship_y;                           // previousShipX/YPosition
  uint16_t bullet_type, bullet_x, bullet_y;          // bulletType, bulletX/YPosition
  uint16_t bottom_zapper_x, left_zapper_y, zapper_switch;
  uint16_t laser_interval, laser_head_x, laser_end_x, laser_row;   // currentLaserInterval, oldLeftLazerXPos,
                                                                   // oldBottomZapperXPos, oldLeftZapperYPos
  uint16_t droids_left, droid_x, droid_y;            // currentDroidsLeft, droidSquadsX/YPosArray
  uint16_t cameloids_left, cameloid_x, cameloid_y, cameloid_color;
  uint16_t bomb_lo, bomb_hi;                         // previousLasersLo/HiPtrArray
  uint16_t cameloid_speed;                           // currentCameloidAnimationInterval (3-7: a level's)
  uint16_t droid_state;                              // droidSquadState: $80 a head, $40 a tail, 1 left, 4 diagonal, 2 up
  uint16_t bullet_wait;                              // bulletFrameCounter: the shot steps in the pass that takes it to 0
  uint16_t squad_size, squad_left;                   // the squad coming in: its droids, those still to come
};
constexpr Addrs kMwenge{0x0A, 0x0B, 0x10, 0x11, 0x12, 0x14, 0x15, 0x17, 0x18, 0x1A, 0x1B, 0x1C,
                        0x28, 0x1900, 0x1980, 0x31, 0x1A80, 0x1B00, 0x1B80, 0x1300, 0x1320, 0x30, 0x1A00, 0x13, 0x23, 0x24};
constexpr Addrs kC16Addrs{0x16, 0x17, 0x0D, 0x30, 0x32, 0x22, 0x21, 0x19, 0x34, 0x37, 0x35, 0x36,
                          0x1C, 0x3700, 0x3780, 0x1D, 0x3880, 0x3900, 0x3980, 0x0380, 0x03B0, 0x41, 0x3800, 0x33, 0x3C, 0x3D};

// What differs between the machines: the variables, the screen, the grid's edges, the colours, the main loop, a
// pass's machine time, and the machine's calls.
struct Config {
  const Addrs* a;
  int cols, rows;
  uint16_t screen;
  int grid_x1;            // the grid's last column (and the bottom zapper's)
  int grid_y1;            // the grid's last row (the bottom zapper's row is the next)
  uint8_t grid_color, ship_color, zapper_color, cameloid_color;
  uint16_t main_loop;     // MainGameLoop: the variables are read only there (mid-routine they're half-written)
  int pass_cycles;        // the pass clock's even pass (games8 NativePassClock)
  double cameloid_unit;   // frames a cameloid's cell takes, a unit of the level's speed (measured)
  int half_passes;        // a sideways step's half: frameControlCounter 0 -> $80 (VIC-20: 1 a pass; C64: 2 a pass)
  const uint8_t* (*ram)();
  uint8_t (*screen_char)(int cell);
  uint8_t (*screen_color)(int cell);
  void (*render_screen)(lr::Frame& out, bool (*swap)(int, uint8_t*, uint8_t*));
  void (*draw_glyph)(lr::Frame& out, int x, int y, uint8_t ch, uint8_t col);
  void (*set_observer)(void (*observer)(double), uint16_t sync_pc);
  double (*frame_budget)();   // machine cycles a frame
  uint8_t* (*ram_w)();
  void (*poke_color)(int cell, uint8_t col);
  // The C16 game is fast (a shot ~20 px a frame, 3 x the C64's; a droid a cell every ~2.7): gliding as on the others,
  // a ship drawn from another moment put shots beside it, and droids drawn up to a cell behind the one the game hits
  // seemed to dodge (owner 2026-12-02). So here the ship is left as the game draws it (its steps, its half steps, the
  // one picture's); a shot glides along its column alone; and droids, cameloids and bombs glide CENTRED on their cells
  // (ObserveCentred): never drawn more than half a cell from where the game has them (GitHub #18, 2026-12-28).
  bool centred = false;
  // The grid character's address, if the game scrolls the grid by rotating it (the C16: 0 elsewhere).
  uint16_t grid_char = 0;
  int pic_x = 0, pic_y = 0;   // where the screen is in the picture
  uint32_t (*rgb)(int color) = nullptr;
  int Cells() const { return cols * rows; }
};
const Config kVic20{&kMwenge, 22, 23, 0x1000, 20, 21, 0x02, 0x05, 0x03, 0x07, 0x2343, 254, 1.45, 128, vic20lite::Ram, vic20lite::ScreenChar,
                    vic20lite::ScreenColor, vic20lite::RenderScreen, vic20lite::DrawGlyph, vic20lite::SetObserver,
                    [] { return double(vic20lite::Time().frame_cycles); }, vic20lite::RamW, vic20lite::PokeColor};
const Config kC64{&kMwenge, 40, 25, 0x0400, 38, 21, 0x06, 0x05, 0x03, 0x07, 0x83C4, 188, 0.75, 64, c64lite::Ram,
                  [](int cell) { return c64lite::Ram()[0x0400 + cell]; },
                  [](int cell) { return uint8_t(c64lite::Peek(uint16_t(0xD800 + cell)) & 0x0F); },
                  c64lite::RenderScreen, c64lite::DrawGlyph, c64lite::SetObserver,
                  [] {   // (the CPU's share: less the VIC's bad lines and the KERNAL IRQ's time)
                    const c64lite::Timing& t = c64lite::Time();
                    return t.CpuCycles() - double(c64lite::kIrqCycles) * t.frame_cycles / t.irq_period;
                  }, c64lite::RamW, c64lite::PokeColor};
// C16 (a Plus/4's 64K): screen codes $0C00, colours $0800 (the TED's: luminance x 16 + hue); the grid two rows
// taller (3..23, the bottom zapper on 24); main loop $135D; the ship's step every 192 passes ($2E from $C0, the
// half step drawn until $60). The pass's machine time: the CPU's frame (less the KERNAL IRQ's ~10%) over the passes.
const Config kC16{&kC16Addrs, 40, 25, 0x0C00, 38, 23, 0x22, 0x35, 0x33, 0x37, 0x135D, 297, 1.0, 96, c16lite::Ram,
                  [](int cell) { return c16lite::Ram()[0x0C00 + cell]; },
                  [](int cell) { return c16lite::Ram()[0x0800 + cell]; },
                  [](lr::Frame& out, bool (*swap)(int, uint8_t*, uint8_t*)) { c16lite::RenderScreen(out, swap); },
                  c16lite::DrawGlyph, c16lite::SetObserver, [] { return 0.9 * c16lite::FrameCpuCycles(); },
                  c16lite::RamW, [](int cell, uint8_t col) { c16lite::RamW()[0x0800 + cell] = col; },
                  /*centred*/ true, /*grid_char*/ 0x3C00, c16lite::kScreenX, c16lite::kScreenY,
                  c16lite::Rgb};
const Config* g_c = &kVic20;
int ZapperRow() { return g_c->grid_y1 + 1; }
bool InGrid(int x, int y) { return x >= 1 && x <= g_c->grid_x1 && y >= 3 && y <= g_c->grid_y1; }

enum Kind { kKShip, kKBullet, kKLeftZapper, kKBottomZapper, kKLaserHead, kKDroid, kKCameloid, kKBomb };
struct KindInfo {
  std::initializer_list<uint8_t> chars;   // the screen shows it with one of these (in its cell, or next to it)
  double step;                            // frames a step takes at the start (then: as measured)
  bool half;                              // tracked in half cells
};
const KindInfo kKinds[] = {
    {{kShip, kShipLeft, kShipRight}, 3.8, false},   // ship: a cell every 256 passes
    {{kBulletUp, kBulletDown}, 0.7, true},          // bullet: half a cell every 48 passes
    {{kLeftZapper, 0x3C, 0x3D}, 7.7, true},         // left zapper: half a cell every 512 passes
    {{kBottomZapper, 0x3A, 0x3B}, 7.7, true},       // bottom zapper
    {{0x03, 0x04}, 0.7, false},                     // the horizontal laser's head
    {{0x13, 0x14, 0x15}, 3.8, false},               // a droid segment
    {{0x5E, 0x5F, 0x60, 0x61, 0x62, 0x63}, 2.0, false},   // a cameloid (two half characters between cells)
    {{0x0A}, 3.8, false},                           // a falling bomb
};

constexpr int kDroids = 64, kCameloids = 32, kBombs = 32;
constexpr int kFirstDroid = 5, kFirstCameloid = kFirstDroid + kDroids, kFirstBomb = kFirstCameloid + kCameloids;
constexpr int kObjects = kFirstBomb + kBombs;
glide::Track g_tracks[kObjects];
double g_loop_seen = -1;   // when the main loop last ran
uint8_t g_droid_col = 3;   // the droids' colour, as last seen
glide::Shown g_shown[kObjects];
bool g_ship_steps = true;
glide::Track g_ship_from;
bool g_ship_from_on = false;
double g_ship_back = 0;
double g_shown_clock = -1;

Kind KindOf(int i) {
  if (i < kFirstDroid) return Kind(i);
  return i < kFirstCameloid ? kKDroid : i < kFirstBomb ? kKCameloid : kKBomb;
}

// The thing's place now (cells, or half cells for kKinds[].half), from the game's variables (false: not in play).
bool PlaceOf(int i, int* x, int* y) {
  const uint8_t* m = g_c->ram();
  const Addrs& a = *g_c->a;
  switch (KindOf(i)) {
    case kKShip: *x = m[a.ship_x]; *y = m[a.ship_y]; return InGrid(*x, *y);
    case kKBullet: {   // (deflected bullets - bulletType $10 / $20 / $30 - are left as the game draws them)
      const uint8_t type = m[a.bullet_type];
      if (type == 0 || (type & 0xF0)) return false;
      *x = 2 * m[a.bullet_x];
      *y = 2 * m[a.bullet_y] + ((type & 2) ? 0 : 1);   // drawn high in its cell, or low
      return InGrid(m[a.bullet_x], m[a.bullet_y]);
    }
    case kKLeftZapper:
      *x = 0;
      *y = 2 * m[a.left_zapper_y] + (m[a.zapper_switch] & 1);
      return m[a.left_zapper_y] >= 3 && m[a.left_zapper_y] <= g_c->grid_y1;
    case kKBottomZapper:
      *x = 2 * m[a.bottom_zapper_x] + (m[a.zapper_switch] & 1);
      *y = 2 * ZapperRow();
      return m[a.bottom_zapper_x] >= 1 && m[a.bottom_zapper_x] <= g_c->grid_x1;
    case kKLaserHead:
      *x = m[a.laser_head_x];
      *y = m[a.laser_row];
      return m[a.laser_interval] == 0 && m[a.laser_head_x] < m[a.laser_end_x] && InGrid(*x, *y);
    case kKDroid: {
      const int k = i - kFirstDroid + 1;   // the arrays count from 1
      if (k > m[a.droids_left]) return false;
      *x = m[a.droid_x + k];
      *y = m[a.droid_y + k];
      return InGrid(*x, *y);
    }
    case kKCameloid: {
      const int k = i - kFirstCameloid + 1;
      if (k > m[a.cameloids_left]) return false;
      *x = m[a.cameloid_x + k];
      *y = m[a.cameloid_y + k];
      return InGrid(*x, *y);
    }
    case kKBomb: {
      const int k = i - kFirstBomb + 1;
      const uint8_t hi = m[a.bomb_hi + k];
      const int cell = int(m[a.bomb_lo + k] | hi << 8) - g_c->screen;
      if (hi == 0 || cell < 0 || cell >= g_c->Cells()) return false;
      *x = cell % g_c->cols;
      *y = cell / g_c->cols;
      return true;
    }
  }
  return false;
}

// The C16's scrolling grid: the zapper routine ($15E8) rotates the grid character ($3C00) a pixel down every other
// half step of the zappers - every ~5.5 frames, by the pass clock - and with $3E bit 7 each byte a pixel left too
// (a diagonal scroll). Drawn smoothly: the pattern moved at the steps' average speed (GridShown), in a finer picture
// with its edges covered by the share of a fine pixel they cross (FineGrid).
struct GridScroll {
  uint8_t cur[8] = {};
  bool have = false;
  int kind = 0;           // the last step: 0 not a rotation (no smoothing), 1 down, 2 down + left
  double t_step = -1;     // the clock when the last step was seen
  double period = 5.5;    // frames a step takes (averaged)
  double gap = 0;         // ... the last one
  double count = 0;       // rotation steps seen (the pattern's place, in pixels)
  double seen = -1;       // the clock when the main loop last ran (the pattern looked at)
};
GridScroll g_grid;
// Where the grid is drawn (in steps, as GridScroll::count), picture by picture - not part of the snapshot: it only
// follows. The game steps every 5 or 6 frames (2026-12-04: 338 x 5, 46 x 6 in 2000 frames of play); drawn at
// "count + the share of the step gone" it stood still for most of a frame before each 6 (the share capped at 1),
// and in quarter pixels (the fine picture's) it moved on only one picture in three at 120 Hz. Now it moves on at the
// average speed (1 / period a frame), steered gently (10% of the gap a frame) toward that place, never backward.
struct GridShown {
  double pos = 0;
  double clock = -1;      // the picture it was drawn for (-1: none: start at the place)
};
GridShown g_grid_shown;
void Down(const uint8_t* in, uint8_t* out) {
  out[0] = in[7];
  for (int i = 1; i < 8; ++i) out[i] = in[i - 1];
}
void Left(uint8_t* b) {
  for (int i = 0; i < 8; ++i) b[i] = uint8_t(b[i] << 1 | b[i] >> 7);
}
void ObserveGrid(double clock) {
  const uint8_t* now = g_c->ram() + g_c->grid_char;
  GridScroll& g = g_grid;
  g.seen = clock;
  if (!g.have) {
    std::memcpy(g.cur, now, 8);
    g.have = true;
    return;
  }
  if (std::memcmp(g.cur, now, 8) == 0) return;
  uint8_t down[8], diag[8];
  Down(g.cur, down);
  std::memcpy(diag, down, 8);
  Left(diag);
  g.kind = std::memcmp(now, down, 8) == 0 ? 1 : std::memcmp(now, diag, 8) == 0 ? 2 : 0;
  const double gap = clock - g.t_step;
  if (g.kind && g.t_step >= 0 && gap > 0.2 && gap < 30)
    g.period = gap < g.period * 0.5 || (gap > g.period * 1.3 && std::fabs(gap - g.gap) < 1.2)   // (a new speed: two alike)
                   ? gap
                   : g.period + (gap - g.period) * 0.1;
  g.gap = gap;
  if (g.kind) g.count += 1;
  g.t_step = clock;
  std::memcpy(g.cur, now, 8);
}

// --- the C16's droids, cameloids, bombs and shots (Config::centred) ---------------------------------------------------
// Frames a cameloid's cell takes, before its steps are measured: by the level's speed (3 to 7 - at a fixed guess the slow
// levels' steps never counted as steady ones: it slid, then waited - as Deflex V's ball did, GitHub #12).
double CameloidStep() { return g_c->cameloid_unit * std::clamp<int>(g_c->ram()[g_c->a->cameloid_speed], 2, 12); }
// A cameloid: the game puts it in its new cell's place in two halves - whole in the cell before, then between the two.
// Drawn along the line through those: from 1 1/4 cells short of its cell to 1/4 (never 1/4 of a cell off the game's).
void StepCameloid(glide::Track& t, int x, int y, bool left, double clock) {
  const double gap = clock - t.last_step;
  if (t.last_step >= 0 && gap > 0.05 && gap < t.step * 2.5) t.step = t.step * 0.8 + gap * 0.2;
  const float d = left ? -8.f : 8.f;
  glide::Seg s;
  s.t0 = clock, s.dur = t.step;
  s.sx = float(x * 8) - 1.25f * d, s.ex = float(x * 8) - 0.25f * d;
  s.sy = s.ey = float(y * 8);
  float px = 0, py = 0;
  glide::PosAt(t, clock, &px, &py);
  if (t.n && py == s.sy && std::fabs(px - s.sx) < 6) s.sx = px;   // (on from where it shows)
  glide::AddSeg(t, s);
  t.cx = x, t.cy = y;
  t.last_step = clock;
}
// Will the cell be free when droid k steps? The game steps them from the last number to the first: a droid with a higher
// number has gone by then (its cell cleared if it is its squad's tail), one with a lower number is still there.
bool FreeFor(int k, int x, int y) {
  const uint8_t* m = g_c->ram();
  const Addrs& a = *g_c->a;
  const uint8_t ch = g_c->screen_char(y * g_c->cols + x);
  if (ch == kGrid) return true;
  if (ch == kBulletUp || ch == kBulletDown) return true;   // (a shot: gone by then)
  if (ch >= kCameloid && ch <= 0x63) {   // (a cameloid: going the same way, it keeps ahead)
    const bool cameloid_left = ch >= kLeftCameloid, left = m[a.droid_state + k] & 1;
    return cameloid_left == left;
  }
  if (ch != 0x13 && ch != 0x14 && ch != 0x15) return false;   // (a pod ...)
  bool free = false;
  for (int n = std::min<int>(m[a.droids_left], kDroids); n >= 1; --n)
    if (m[a.droid_x + n] == x && m[a.droid_y + n] == y) {
      if (n < k || !(m[a.droid_state + n] & 0x40)) return false;
      free = true;
    }
  return free;
}
// Where a droid goes next: a body segment to the one in front's cell; a head by its state ($1954.., the C64's $89DF).
void DroidNext(int k, int x, int y, int* nx, int* ny) {
  const uint8_t* m = g_c->ram();
  const Addrs& a = *g_c->a;
  const uint8_t st = m[a.droid_state + k];
  *nx = x, *ny = y;
  if (!(st & 0x80)) {
    if (k > 1) *nx = m[a.droid_x + k - 1], *ny = m[a.droid_y + k - 1];
    if (std::abs(*nx - x) > 1 || std::abs(*ny - y) > 1) *nx = x, *ny = y;
    return;
  }
  const int hx = x + ((st & 1) ? -1 : 1);
  if (st & 4) {   // (diagonal, from wall to wall: turned back at the sides and at the top and bottom)
    int dx = hx - x, dy = (st & 2) ? -1 : 1;
    if (x + dx < 1 || x + dx > g_c->grid_x1) dx = -dx;
    if (y + dy < 3 || y + dy > g_c->grid_y1) dy = -dy;
    *nx = x + dx, *ny = y + dy;
  } else if (InGrid(hx, y) && FreeFor(k, hx, y)) {
    *nx = hx;
  } else if (y + 1 < g_c->grid_y1) {   // (at the bottom it only turns)
    *ny = y + 1;
  }
}
// A droid (and the C16's cameloids and bombs) at the main loop: its cell now, and its track.
void ObserveCentred(int i, bool live, int x, int y, double clock) {
  glide::Track& t = g_tracks[i];
  if (!live) { t.live = false; return; }
  const Kind k = KindOf(i);
  if (!t.live) {   // new: in its cell till it steps
    const double step = k == kKCameloid ? CameloidStep() : kKinds[k].step * 0.7;
    t = glide::Track{};
    t.live = true;
    t.cx = x, t.cy = y;
    t.step = step;
    if (k != kKCameloid) return;
  } else if (x == t.cx && y == t.cy) {
    return;
  }
  if (k == kKCameloid) {
    StepCameloid(t, x, y, g_c->ram()[g_c->a->cameloid_color + (i - kFirstCameloid + 1)] & 0x40, clock);
    return;
  }
  if (glide::g_log && k == kKDroid && t.n)   // (tests: where it was expected, where it went)
    std::fprintf(glide::g_log, "%.3f,9,%d,%d,%d,%d,%d\n", clock, i, t.dx, t.dy, x, y);
  int nx = x, ny = y;
  if (k == kKDroid) DroidNext(i - kFirstDroid + 1, x, y, &nx, &ny);
  else if (InGrid(x, y + 1)) ny = y + 1;   // (a bomb: down)
  droids::StepCentred(t, x, y, nx, ny, clock);
}
// The ship's shot: its flight so far, drawn along its column at the flight's own speed (never ahead of the game's).
struct Flight {
  bool live = false;
  int x = 0, y0 = 0, y = 0;   // cells across; half cells down: where it began, where it is
  double t0 = 0, t = 0;
};
Flight g_flight;
void ObserveFlight(bool live, int hx, int hy, double clock) {
  Flight& f = g_flight;
  if (!live) { f.live = false; return; }
  if (!f.live || hx / 2 != f.x || hy > f.y) {
    f = Flight{true, hx / 2, hy, hy, clock, clock};
  } else if (hy != f.y) {
    f.y = hy, f.t = clock;
  }
}
float FlightY(double clock) {
  const Flight& f = g_flight;
  if (f.t <= f.t0) return f.y0 * 4.f;
  return (f.y0 + (f.y - f.y0) * float(std::clamp((clock - f.t0) / (f.t - f.t0), 0.0, 1.0))) * 4.f;
}

// The shot about to step (its counter runs out in this pass): it hits the droid it is drawn on (droids.h), at
// the half of its step that looks where it is.
void HitAsDrawn(double clock) {
  const Addrs& a = *g_c->a;
  uint8_t* m = g_c->ram_w();
  const uint8_t type = m[a.bullet_type];
  if (!droids::g_as_drawn || type == 0 || (type & 0xF0) || m[a.bullet_wait] != 1) return;
  const int x = m[a.bullet_x], y = m[a.bullet_y];
  if (!InGrid(x, y) || !g_tracks[kKBullet].live) return;
  const int cell = y * g_c->cols + x;
  const uint8_t here = g_c->screen_char(cell);
  if (here == 0x13 || here == 0x14 || here == 0x15) {   // (a droid come onto it: the other half would rub it out alone)
    m[a.bullet_type] = type & ~2;
    return;
  }
  if (here != kBulletUp && here != kBulletDown) return;
  if ((type & 2) && g_c->screen_char(cell - g_c->cols) != kGrid) return;   // (it hits what is there)
  float sx = 0, sy = 0;
  if (g_c->centred) sx = g_flight.x * 8.f, sy = FlightY(clock);
  else glide::PosAt(g_tracks[kKBullet], clock, &sx, &sy), sx *= 0.5f, sy *= 0.5f;
  const auto is_droid = [](uint8_t ch) { return ch == 0x13 || ch == 0x14 || ch == 0x15; };
  const droids::Board board{
      std::min<int>(m[a.droids_left], kDroids),
      [](int k, int* x, int* y) { *x = g_c->ram_w()[g_c->a->droid_x + k + 1], *y = g_c->ram_w()[g_c->a->droid_y + k + 1]; },
      [](int x, int y) { return InGrid(x, y) ? g_c->screen_char(y * g_c->cols + x) : uint8_t(0xFF); },
      [](int x, int y, uint8_t ch) {
        g_c->ram_w()[g_c->screen + y * g_c->cols + x] = ch;
        g_c->poke_color(y * g_c->cols + x, g_c->grid_color);
      },
      [](int k, int x, int y) {
        g_c->ram_w()[g_c->a->droid_x + k + 1] = uint8_t(x), g_c->ram_w()[g_c->a->droid_y + k + 1] = uint8_t(y);
      },
      [](int x, int y) { g_c->ram_w()[g_c->a->bullet_x] = uint8_t(x), g_c->ram_w()[g_c->a->bullet_y] = uint8_t(y); },
      is_droid,
      [](uint8_t ch) { return ch == kBulletUp || ch == kBulletDown; },
      [](int y) {   // (a squad still coming in, on the top row)
        return y == 3 && g_c->ram_w()[g_c->a->squad_left] != g_c->ram_w()[g_c->a->squad_size];
      },
      kGrid, 0x13};
  if (droids::Hit(board, g_tracks + kFirstDroid, x, y, sx, sy, clock)) m[a.bullet_type] = type & ~2;
}

void Observe(double clock) {
  g_loop_seen = clock;
  if (g_c->grid_char) ObserveGrid(clock);
  {
    const uint8_t* m = g_c->ram();
    const Addrs& a = *g_c->a;
    if (glide::g_log) {   // (tests)
      int x = -1, y = -1;
      const bool shot = PlaceOf(kKBullet, &x, &y);
      glide::LogShotAndDroids(clock, shot ? x / 2 : -1, shot ? y : -1, std::min<int>(m[a.droids_left], kDroids),
                              [&](int k, int* dx, int* dy, int* st) {
                                *dx = m[a.droid_x + k + 1], *dy = m[a.droid_y + k + 1];
                                *st = m[a.droid_state + k + 1];
                              });
    }
    const int nd = std::min<int>(m[a.droids_left], kDroids), nc = std::min<int>(m[a.cameloids_left], kCameloids);
    glide::CloseUp(g_tracks + kFirstDroid, kDroids, nd, [&](int k) {
      return std::pair<int, int>(m[a.droid_x + k + 1], m[a.droid_y + k + 1]);
    });
    glide::CloseUp(g_tracks + kFirstCameloid, kCameloids, nc, [&](int k) {
      return std::pair<int, int>(m[a.cameloid_x + k + 1], m[a.cameloid_y + k + 1]);
    });
  }
  // the zappers lead (half a cell every ~8 frames, always the same way): the laser fires where the bottom one is drawn
  const glide::Lead kLeftLane{0, 0, 6, 2 * g_c->grid_y1 + 1},
      kBottomLane{2, 2 * g_c->grid_x1 + 1, 2 * ZapperRow(), 2 * ZapperRow()};
  for (int i = 0; i < kObjects; ++i) {
    int x = 0, y = 0;
    const bool live = PlaceOf(i, &x, &y);
    const Kind k = KindOf(i);
    if (k == kKDroid || (g_c->centred && (k == kKCameloid || k == kKBomb))) {
      ObserveCentred(i, live, x, y, clock);
      continue;
    }
    if (g_c->centred && k == kKBullet) ObserveFlight(live, x, y, clock);
    const glide::Lead* lead = k == kKLeftZapper ? &kLeftLane : k == kKBottomZapper ? &kBottomLane : nullptr;
    glide::Observe(g_tracks[i], live, x, y, clock, k == kKCameloid ? CameloidStep() : kKinds[k].step, lead);
  }
  HitAsDrawn(clock);
}

// This picture's hidden cells: they show what's under the things (grid, or space outside it).
bool g_swap[40 * 25];
bool SwapCell(int cell, uint8_t* ch, uint8_t* col) {
  if (cell >= g_c->Cells() || !g_swap[cell]) return false;
  const int x = cell % g_c->cols, y = cell / g_c->cols;
  if (InGrid(x, y)) {
    *ch = kGrid;
    *col = g_c->grid_color;
  } else {
    *ch = kSpace;
  }
  return true;
}

// After the screen is drawn: its grid cells (the grid character in a grid cell, or a hidden cell showing it). The
// picture is drawn at a moment within the frame run last, which may be before the step that frame made: then moved
// back toward the step before (the pattern's place moves on evenly either side of a step).
// How far (in pixels, steps) the grid's pattern is drawn from where the picture has it at `clock` (false: not
// scrolling). Once a picture: it moves GridShown on.
bool GridShift(double clock, double* d) {
  const GridScroll& g = g_grid;
  GridShown& s = g_grid_shown;
  const uint8_t* shown = g_c->ram() + g_c->grid_char;   // (as the picture was drawn)
  // (a frame that ended inside the game's own turn of the pattern, not seen by the main loop yet: the pattern before it is
  // drawn, as if not yet turned. Left as the game had it, the whole grid sprang back a pixel for that picture - about one
  // in a thousand: owner 2026-12-28, "blipped for a frame ... and popped back". Outside play - the "Enter zone" screen turns
  // it by itself - it is left alone.)
  const bool turning = std::memcmp(shown, g.cur, 8) != 0;
  if (!g.have || !g.kind || g.t_step < 0 || g.period <= 0 || (turning && std::fabs(clock - g.seen) > 1.5)) {
    s.clock = -1;
    return false;
  }
  // the place: the steps seen and the share of the next one gone (a late step: up to a quarter past it)
  const double place = g.count + std::clamp((clock - g.t_step) / g.period, -1.0, 1.25);
  const double dt = clock - s.clock;
  if (s.clock < 0 || dt < 0 || dt > 10 || std::fabs(place - s.pos) > 2) {
    s.pos = place;   // (a start, a loaded state, a jump)
  } else {
    // (never past where a late step would have it: held there while the game holds the grid)
    const double on = s.pos + dt * std::max(0.0, 1.0 / g.period + 0.1 * (place - s.pos));
    s.pos = std::max(s.pos, std::min(on, g.count + 1.25));
  }
  s.clock = clock;
  *d = std::clamp(s.pos - g.count, -1.5, 1.5);
  return true;
}
// A grid cell's colours: the cell's (a hidden cell: the grid's) and the background under it (a pixel the pattern
// leaves clear - every row has some). False: none clear.
bool GridColours(const lr::Frame& out, int cell, int scale, uint32_t* fg, uint32_t* bg) {
  const int cx = cell % g_c->cols, cy = cell / g_c->cols;
  const uint8_t* shown = g_c->ram() + g_c->grid_char;   // (as the picture was drawn)
  *fg = g_c->rgb(g_swap[cell] ? g_c->grid_color : g_c->screen_color(cell));
  const int x0 = g_c->pic_x + cx * 8, y0 = g_c->pic_y + cy * 8;
  for (int y = 0; y < 8; ++y)
    for (int x = 0; x < 8; ++x)
      if (!(shown[y] & (0x80 >> x))) {
        *bg = out.pixels[size_t((y0 + y) * scale) * out.width + size_t((x0 + x) * scale)];
        return true;
      }
  return false;
}
bool IsGridCell(int cell) {
  return InGrid(cell % g_c->cols, cell / g_c->cols) && (g_swap[cell] || g_c->screen_char(cell) == kGrid);
}

// The picture made `g_fine` times finer (each pixel a block), and the grid cells drawn again with the pattern moved
// by GridShift, exactly: a fine pixel the pattern's edge crosses gets the colours by how much of it each covers
// (mixed in light: no dimming), so the edges move on every picture instead of in 1/g_fine pixel jumps (2026-12-04,
// owner: the play grid not smooth while the "Enter zone" one - a whole pixel a frame - is). The CRT takes it as a
// supersampled picture. (A mix of the two steps' patterns at the machine's size - whole pixels fading - looked soft,
// and wrong with the CRT off: owner 2026-12-03. Here only a fine pixel's width at an edge is mixed.)
int g_fine = 1;
void FineGrid(lr::Frame& out, double clock) {
  const int S = g_fine, W = int(out.width), H = int(out.height);
  static std::vector<uint32_t> src;
  src.swap(out.pixels);
  out.pixels.resize(size_t(W * S) * size_t(H * S));
  for (int y = 0; y < H; ++y) {
    uint32_t* row = &out.pixels[size_t(y * S) * size_t(W * S)];
    for (int x = 0; x < W; ++x) std::fill(row + x * S, row + x * S + S, src[size_t(y) * W + x]);
    for (int k = 1; k < S; ++k) std::memcpy(row + size_t(k) * W * S, row, size_t(W * S) * 4);
  }
  out.width = unsigned(W * S), out.height = unsigned(H * S), out.scale = unsigned(S);
  double d = 0;
  const bool moved = GridShift(clock, &d);
  if (glide::g_log)   // (the grid: drawn between its steps or not, by how much, the pattern's place, the kind of its last step)
    std::fprintf(glide::g_log, "%.3f,10,%d,%.3f,%.3f,%d,0\n", clock, int(moved), d, g_grid.count + d, g_grid.kind);
  if (!moved) return;
  if (std::fabs(d) < 1e-6 && std::memcmp(g_c->ram() + g_c->grid_char, g_grid.cur, 8) == 0) return;
  const bool diag = g_grid.kind == 2;
  const int period = 8 * S;
  // Per fine row (and column, diagonal): the pattern's two pixels it spans and the first one's share. The pattern
  // moves down by d (and left by d when diagonal): fine row fy shows the pattern at fy / S - d.
  struct Span { uint8_t p0, p1; float w0; };
  auto span = [&](int f, double shift) {
    const double u = f / double(S) + shift, fl = std::floor(u);
    const int p = ((int(fl) % 8) + 8) % 8;
    const double w0 = std::min(1.0, (1.0 - (u - fl)) * S);
    return Span{uint8_t(p), uint8_t((p + 1) % 8), float(w0)};
  };
  Span rows[64], cols[64];
  for (int f = 0; f < period; ++f) {
    rows[f] = span(f, -d);
    cols[f] = diag ? span(f, d) : Span{uint8_t(f / S), uint8_t(f / S), 1.0f};
  }
  // fg / bg mixed in light (2.2), by coverage in 1/64ths; the table made once per colour pair
  static uint32_t mix[65];
  static uint32_t mix_fg = 1, mix_bg = 1;
  auto make_mix = [&](uint32_t fg, uint32_t bg) {
    if (fg == mix_fg && bg == mix_bg) return;
    mix_fg = fg, mix_bg = bg;
    for (int k = 0; k <= 64; ++k) {
      const double a = k / 64.0;
      uint32_t c = fg & 0xFF000000u;
      for (int sh = 0; sh < 24; sh += 8) {
        const double f = std::pow(((fg >> sh) & 0xFF) / 255.0, 2.2), b = std::pow(((bg >> sh) & 0xFF) / 255.0, 2.2);
        c |= uint32_t(std::lround(std::pow(f * a + b * (1 - a), 1 / 2.2) * 255.0)) << sh;
      }
      mix[k] = c;
    }
  };
  for (int cell = 0; cell < g_c->Cells(); ++cell) {
    if (!IsGridCell(cell)) continue;
    uint32_t fg = 0, bg = 0;
    if (!GridColours(out, cell, S, &fg, &bg)) continue;
    make_mix(fg, bg);
    const int x0 = (g_c->pic_x + cell % g_c->cols * 8) * S, y0 = (g_c->pic_y + cell / g_c->cols * 8) * S;
    for (int fy = 0; fy < period; ++fy) {
      const Span& r = rows[fy];
      const uint8_t b0 = g_grid.cur[r.p0], b1 = g_grid.cur[r.p1];
      uint32_t* row = &out.pixels[size_t(y0 + fy) * out.width + x0];
      for (int fx = 0; fx < period; ++fx) {
        const Span& c = cols[fx];
        const float h0 = (b0 & (0x80 >> c.p0) ? c.w0 : 0.f) + (b0 & (0x80 >> c.p1) ? 1.f - c.w0 : 0.f);
        const float h1 = (b1 & (0x80 >> c.p0) ? c.w0 : 0.f) + (b1 & (0x80 >> c.p1) ? 1.f - c.w0 : 0.f);
        const float cover = r.w0 * h0 + (1.f - r.w0) * h1;
        row[fx] = mix[std::lround(cover * 64.f)];
      }
    }
  }
}

bool Shows(int x, int y, Kind k) {
  if (x < 0 || x >= g_c->cols || y < 0 || y >= g_c->rows) return false;
  const uint8_t ch = g_c->screen_char(y * g_c->cols + x);
  for (uint8_t c : kKinds[k].chars)
    if (ch == c) return true;
  return false;
}
void Hide(int x, int y, Kind k) {
  if (Shows(x, y, k)) g_swap[y * g_c->cols + x] = true;
}

// The ship in steps, as the original moves it: a sideways step (diagonals too) shows the ship half a cell short of its
// new cell first - the game draws it there as SHIP_LEFT / SHIP_RIGHT across the two cells (the ship's own pixels moved
// 4 px) until frameControlCounter has gone from 0 to $80 (Config::half_passes), then the whole ship in the cell.
// Up / down steps are whole.
void ShipStepAt(const glide::Track& t, double clock, float* x, float* y) {
  glide::CellAt(t, clock, x, y);
  int k = t.n - 1;
  while (k >= 0 && t.seg[k].t0 > clock) --k;
  if (k < 0) return;
  const glide::Seg& s = t.seg[k];
  const float from_x = k > 0 ? t.seg[k - 1].ex : std::round(s.sx / 8) * 8;   // the cell it stepped from
  const float dx = s.ex - from_x;
  const double half = double(g_c->half_passes) * g_c->pass_cycles / g_c->frame_budget();
  if (std::fabs(dx) == 8 && clock - s.t0 < half) *x = s.ex - dx / 2;
}

// (tests: --enemylog) a line a thing a picture: the clock, its kind and number, where it's drawn, its cell in the game.
void LogDraw(double clock, int i, float x, float y) {
  const glide::Track& t = g_tracks[i];
  const float u = kKinds[KindOf(i)].half ? 4.f : 8.f;
  float gx = t.cx * u, gy = t.cy * u;
  if (KindOf(i) == kKCameloid)   // (where the screen has it: whole in a cell, or its two halves across two)
    for (int cx = t.cx - 1; cx <= t.cx + 1; ++cx) {
      if (cx < 0 || cx >= g_c->cols) continue;
      const uint8_t ch = g_c->screen_char(t.cy * g_c->cols + cx);
      if (ch == kCameloid || ch == kLeftCameloid) { gx = cx * 8.f; break; }
      if (ch >= 0x5F && ch <= 0x63) { gx = cx * 8.f + 4.f; break; }
    }
  glide::LogDraw(clock, int(KindOf(i)), i, x, y, gx, gy);
}

void Install(const Config* c) {
  g_c = c;
  Reset();
  g_c->set_observer(Observe, g_c->main_loop);
}

}  // namespace

void Reset() {
  g_grid = GridScroll{};
  g_grid_shown = GridShown{};
  for (glide::Track& t : g_tracks) t = glide::Track{};
  for (glide::Shown& s : g_shown) s = glide::Shown{};
  g_flight = Flight{};
  g_shown_clock = -1;
}

// (the tracks first: SetShipFrom and Reconcile read them from a snapshot; then the grid's scroll)
void Snapshot(std::vector<uint8_t>& out) {
  const uint8_t* p = reinterpret_cast<const uint8_t*>(g_tracks);
  out.assign(p, p + sizeof g_tracks);
  const uint8_t* q = reinterpret_cast<const uint8_t*>(&g_grid);
  out.insert(out.end(), q, q + sizeof g_grid);
  const uint8_t* f = reinterpret_cast<const uint8_t*>(&g_flight);
  out.insert(out.end(), f, f + sizeof g_flight);
}
void Restore(const std::vector<uint8_t>& in) {
  if (in.size() != sizeof g_tracks + sizeof g_grid + sizeof g_flight) return;
  std::memcpy(g_tracks, in.data(), sizeof g_tracks);
  std::memcpy(&g_grid, in.data() + sizeof g_tracks, sizeof g_grid);
  std::memcpy(&g_flight, in.data() + sizeof g_tracks + sizeof g_grid, sizeof g_flight);
}

void SetShipSteps(bool steps) { g_ship_steps = steps; }

void SetShipFrom(const std::vector<uint8_t>* tracks, double frames_back) {
  g_ship_from_on = tracks && tracks->size() >= sizeof g_tracks;
  if (!g_ship_from_on) return;
  g_ship_from = reinterpret_cast<const glide::Track*>(tracks->data())[kKShip];
  g_ship_back = frames_back;
}

void Reconcile(const std::vector<uint8_t>& old_tracks) {
  if (old_tracks.size() < sizeof g_tracks || g_shown_clock < 0) return;
  const glide::Track* old_t = reinterpret_cast<const glide::Track*>(old_tracks.data());
  // (droids and cameloids: from the nearest one shown, not the same number's - one shot dead renumbers all behind it,
  // and by number the whole squad was thrown a cell and slid back: owner 2026-12-28, "everything went strange")
  for (int i = 0; i < kObjects; ++i)
    if (i < kFirstDroid || i >= kFirstBomb) glide::Correct(g_shown[i], old_t[i], g_tracks[i], g_shown_clock);
  for (const auto& [first, n] : {std::pair<int, int>{kFirstDroid, kDroids}, {kFirstCameloid, kCameloids}})
    glide::CorrectSquad(g_shown + first, old_t + first, g_tracks + first, n, g_shown_clock);
}

void Render(lr::Frame& out, double clock) {
  if (g_shown_clock >= 0) {
    const double dt = clock - g_shown_clock;
    for (glide::Shown& s : g_shown) glide::Decay(s, dt);
  }
  g_shown_clock = clock;
  struct Draw { int i; uint8_t ch, col; };
  Draw draws[kObjects];
  int nd = 0;
  std::fill(std::begin(g_swap), std::end(g_swap), false);
  // The ship from a shallower run-ahead only while it's near this (deeper) one: a new grid or life places the ship at
  // once, and for the frames between the two the shallower one still had the old place - the ship jumped back there
  // (GitHub issue 3). Then: this one's.
  const bool ship_from = g_ship_from_on && glide::Near(g_ship_from, g_tracks[kKShip], 3);
  for (int i = 0; i < kObjects; ++i) {
    const glide::Track& t = g_tracks[i];
    const Kind k = KindOf(i);
    if (!t.live) continue;
    if (g_c->centred && (k == kKShip || k == kKLaserHead)) continue;   // (as the game draws it)
    const int s = kKinds[k].half ? 2 : 1;
    const int cx = t.cx / s, cy = t.cy / s;   // its cell (half tracks: the one it's in, or the first of the two)
    switch (k) {
      case kKShip: {   // whole or halves (its sideways step): in its cell and the one it came from
        if (!Shows(cx, cy, k) && !Shows(cx - 1, cy, k) && !Shows(cx + 1, cy, k)) break;   // (exploding ...)
        // the ship from a shallower run-ahead: every ship character in the grid on this (deeper) screen hidden (only
        // there: the C16's status line shows the lives with the ship's character)
        if (ship_from) {
          for (int c = 0; c < g_c->Cells(); ++c)
            if (InGrid(c % g_c->cols, c / g_c->cols) && Shows(c % g_c->cols, c / g_c->cols, k)) g_swap[c] = true;
        } else {
          for (int dx = -1; dx <= 1; ++dx) Hide(cx + dx, cy, k);
        }
        draws[nd++] = {i, kShip, g_c->ship_color};
        break;
      }
      case kKBullet: {
        if (!Shows(cx, cy, k)) break;
        Hide(cx, cy, k);
        draws[nd++] = {i, kBulletUp, g_c->screen_color(cy * g_c->cols + cx)};
        break;
      }
      case kKLeftZapper:
      case kKBottomZapper: {   // the lane's zapper characters (whole or halves) all hidden; the whole one drawn
        bool any = false;
        for (int n = 0; n < (k == kKLeftZapper ? g_c->rows : g_c->cols); ++n) {
          const int x = k == kKLeftZapper ? 0 : n, y = k == kKLeftZapper ? n : ZapperRow();
          if (Shows(x, y, k)) { g_swap[y * g_c->cols + x] = true; any = true; }
        }
        if (any) draws[nd++] = {i, k == kKLeftZapper ? kLeftZapper : kBottomZapper, g_c->zapper_color};
        break;
      }
      case kKCameloid: {   // (two half characters while it steps: its cell and the one beside)
        if (!Shows(cx, cy, k) && !Shows(cx - 1, cy, k) && !Shows(cx + 1, cy, k)) break;
        for (int dx = -1; dx <= 1; ++dx) Hide(cx + dx, cy, k);
        const bool left = g_c->ram()[g_c->a->cameloid_color + (i - kFirstCameloid + 1)] & 0x40;
        draws[nd++] = {i, left ? kLeftCameloid : kCameloid, g_c->cameloid_color};
        break;
      }
      default: {   // laser head, droids, bombs: one cell, as itself
        const int cell = cy * g_c->cols + cx;
        // (a squad's last droid, rubbed out in mid-pass and not drawn in its next cell yet: as gr64_view)
        if (k == kKDroid && InGrid(cx, cy) && g_c->screen_char(cell) == kGrid && g_loop_seen <= clock &&
            clock - g_loop_seen < 0.5) {
          draws[nd++] = {i, 0x13, g_droid_col};
          break;
        }
        if (k == kKDroid && (!Shows(cx, cy, k) || g_swap[cell])) glide::LogDraw(clock, 12, i, g_c->screen_char(cell), g_swap[cell], 0, 0);
        if (!Shows(cx, cy, k) || g_swap[cell]) break;
        g_swap[cell] = true;
        if (k == kKDroid) g_droid_col = g_c->screen_color(cell);
        draws[nd++] = {i, g_c->screen_char(cell), g_c->screen_color(cell)};
        break;
      }
    }
  }
  // ... and the droids the game has drawn a step ahead of their tracks, in mid-pass: hidden (the glide brings them there)
  for (int i = kFirstDroid; i < kFirstDroid + kDroids; ++i) {
    int x = 0, y = 0;
    if (!g_tracks[i].live || !PlaceOf(i, &x, &y) || (x == g_tracks[i].cx && y == g_tracks[i].cy)) continue;
    if (Shows(x, y, kKDroid)) g_swap[y * g_c->cols + x] = true;
  }
  g_c->render_screen(out, SwapCell);
  out.scale = 1;   // (FineGrid makes it finer)
  if (g_c->grid_char && g_fine > 1) FineGrid(out, clock);   // (the things over it)
  // bombs, cameloids and droids first, the ship last (on top)
  for (int n = nd - 1; n >= 0; --n) {
    const Draw& d = draws[n];
    float x = 0, y = 0;
    if (d.i == kKShip && ship_from) {   // a shallower run-ahead's ship (no easing)
      if (g_ship_steps) ShipStepAt(g_ship_from, clock - g_ship_back, &x, &y);
      else glide::PosAt(g_ship_from, clock - g_ship_back, &x, &y);
    } else if (d.i == kKShip && g_ship_steps) {
      ShipStepAt(g_tracks[d.i], clock, &x, &y);   // (no easing: it clicks from cell to cell, sideways in halves)
    } else {
      glide::PosAt(g_tracks[d.i], clock, &x, &y);
      x += g_shown[d.i].ox;
      y += g_shown[d.i].oy;
    }
    if (kKinds[KindOf(d.i)].half) { x *= 0.5f; y *= 0.5f; }   // half-cell units: 4 px each
    if (g_c->centred && KindOf(d.i) == kKBullet) x = g_flight.x * 8.f, y = FlightY(clock);
    if (glide::g_log) LogDraw(clock, d.i, x, y);
    if (out.scale > 1) c16lite::DrawGlyphFine(out, x, y, d.ch, d.col);   // (the C16's, made finer for its grid)
    else g_c->draw_glyph(out, int(std::lround(x)), int(std::lround(y)), d.ch, d.col);
  }
}

void SetFine(int scale) { g_fine = std::clamp(scale, 1, 8); }

}  // namespace mxview

namespace mx20view {
void Install() { mxview::Install(&mxview::kVic20); }
}  // namespace mx20view
namespace mx64view {
void Install() { mxview::Install(&mxview::kC64); }
}  // namespace mx64view
namespace mx16view {
void Install() { mxview::Install(&mxview::kC16); }
}  // namespace mx16view
