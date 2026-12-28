// gra8_view.cpp - see gra8_view.h.
#include "gra8_view.h"

#include <algorithm>
#include <cmath>
#include <cstring>
#include <initializer_list>

#include "atarilite.h"
#include "droids.h"
#include "glide.h"

namespace gra8view {
namespace {

// The game's characters (reference/gridrunner/src/atari800/gridrunner.asm): the screen at $1000, 40 a row, row 0 the
// status line; the grid rows 2..20, the zappers' lanes column 0 and row 21.
constexpr uint16_t kScreen = 0x1000;
constexpr uint8_t kSpace = 0x00, kGrid = 0x01, kShipChar = 0x03;
constexpr int kZapperRow = 0x15;
// MainGameLoop: LDA #2 / STA ATRACT, then the 9 JSRs - the variables read at its top, never half-updated.
constexpr uint16_t kMainGameLoop = 0x3543;

enum Kind { kShip, kBullet, kLeftZapper, kBottomZapper, kLaserHead, kDroid, kPod };
struct KindInfo {
  std::initializer_list<uint8_t> chars;   // the screen shows it with one of these
  double step;                            // frames a step takes at the start (then: as measured)
};
// (~51 main-loop passes an NTSC frame)
const KindInfo kKinds[] = {
    {{0x03}, 2.8},               // ship: every 144 passes ($83 from $FF down to $70)
    {{0x09, 0x0A}, 1.25},        // bullet: a cell every 2 x 32 passes (it animates between)
    {{0x02}, 5.6},               // left zapper: every 2 x 144 passes
    {{0x04}, 5.6},               // bottom zapper
    {{0x05, 0x06}, 0.63},        // the laser's head: every 32 passes
    {{0x1F, 0x3B, 0x3C}, 3.1},   // a droid: every 160 passes
    {{0x0B}, 1.25},              // a falling pod: every 2 x 32 passes
};

constexpr int kDroids = 64, kPods = 32;
constexpr int kObjects = 5 + kDroids + kPods;

// The tracks (first: SetShipFrom and Reconcile read them as an array) and when the main loop last ran.
struct Tracks {
  glide::Track t[kObjects];
  double seen = -1;
};
Tracks g_state;
glide::Track (&g_tracks)[kObjects] = g_state.t;
glide::Shown g_shown[kObjects];
bool g_ship_steps = true;
glide::Track g_ship_from;
bool g_ship_from_on = false;
double g_ship_back = 0;
double g_shown_clock = -1;

Kind KindOf(int i) {
  if (i < 5) return Kind(i);
  return i < 5 + kDroids ? kDroid : kPod;
}

bool CellOf(int i, int* x, int* y) {
  const uint8_t* m = atarilite::Ram();
  switch (KindOf(i)) {
    case kShip: *x = m[0x81]; *y = m[0x82]; return *x >= 1 && *x <= 38 && *y >= 2 && *y <= 20;
    case kBullet: *x = m[0x87]; *y = m[0x88]; return m[0x86] == 0xFF && *x < 40 && *y < 22;
    case kLeftZapper: *x = 0; *y = m[0x8B]; return *y < 22;
    case kBottomZapper: *x = m[0x8A]; *y = kZapperRow; return *x < 40;
    case kLaserHead: *x = m[0x90]; *y = m[0x8F]; return m[0x91] == 0xFF && *x < 40 && *y < 22;
    case kDroid: {
      const int k = i - 5 + 1;   // the arrays count from 1
      if (k > m[0x9B]) return false;
      *x = m[0x0800 + k];
      *y = m[0x0900 + k];
      return *x < 40 && *y < 22;
    }
    case kPod: {
      const int k = i - 5 - kDroids + 1;
      if (m[0x06C0 + k] == 0) return false;
      const int cell = (m[0x0680 + k] | m[0x06C0 + k] << 8) - kScreen;
      if (cell < 0 || cell >= 22 * 40) return false;
      *x = cell % 40;
      *y = cell / 40;
      return true;
    }
  }
  return false;
}

// The shot moves in half cells: its glyph has it in the cell's lower half (9), then the upper ($0A), then the
// next cell's lower ... - a step a glyph. Tracked so (unit 4: half cells) and drawn with the upper glyph at its place:
// one steady glide, as the original's half steps (by cells, the glide and the glyph's own jump made a sawtooth up to
// 12 px behind the shot the game has).
constexpr uint8_t kShotLow = 0x09, kShotHigh = 0x0A;
int TrackCell(int i, const glide::Track& t) { return i == kBullet ? (t.cy >> 1) * 40 + (t.cx >> 1) : t.cy * 40 + t.cx; }

// The droids, for droids.h.
droids::Squad TheSquad() {
  return {std::min<int>(atarilite::Ram()[0x9B], kDroids),
          [](int k, int* x, int* y) { *x = *y = 99; CellOf(5 + k, x, y); },
          [](int k) { return int(atarilite::Ram()[0x0A01 + k]); },
          [](int st, int* dx, int* dy) { *dx = (st & 1) ? 1 : -1, *dy = 1; },
          [](int x, int y) { return x < 0 || y < 0 || x >= 40 || y >= 22 ? uint8_t(0xFF) : atarilite::Ram()[kScreen + y * 40 + x]; },
          [](uint8_t ch) { return ch == 0x1F || ch == 0x3B || ch == 0x3C; },
          [](uint8_t ch) { return ch == kShotLow || ch == kShotHigh; }, kGrid};
}
// The shot about to step (its counter runs out in this pass) hits the droid it is drawn on (droids.h).
void HitAsDrawn(double clock) {
  int x = 0, y = 0;
  if (!droids::g_as_drawn || atarilite::RamW()[0x85] != 1 || !g_tracks[kBullet].live || !CellOf(kBullet, &x, &y)) return;
  const droids::Squad s = TheSquad();
  const uint8_t here = s.shows(x, y);
  if (!s.is_shot(here) || (here == kShotHigh && s.shows(x, y - 1) != kGrid)) return;   // (it hits what is there)
  const droids::Board board{s.n, s.cell, s.shows,
                            [](int x, int y, uint8_t ch) { atarilite::RamW()[kScreen + y * 40 + x] = ch; },
                            [](int k, int x, int y) { atarilite::RamW()[0x0801 + k] = uint8_t(x), atarilite::RamW()[0x0901 + k] = uint8_t(y); },
                            [](int x, int y) { atarilite::RamW()[0x87] = uint8_t(x), atarilite::RamW()[0x88] = uint8_t(y); },
                            s.is_droid, s.is_shot, nullptr, kGrid, kKinds[kDroid].chars.begin()[0]};
  float sx = 0, sy = 0;
  glide::PosAt(g_tracks[kBullet], clock, &sx, &sy);
  droids::Hit(board, g_tracks + 5, x, y, sx, sy, clock);
}

void LogState(double clock) {   // (tests)
  int x = 0, y = 0;
  const droids::Squad s = TheSquad();
  const bool shot = CellOf(kBullet, &x, &y);
  glide::LogShotAndDroids(clock, shot ? x : -1, shot ? 2 * y + (s.shows(x, y) == kShotLow ? 1 : 0) : -1, s.n,
                          [&](int k, int* dx, int* dy, int* st) { s.cell(k, dx, dy), *st = s.state(k); });
}

void Observe(double clock) {
  const uint8_t* m = atarilite::Ram();
  LogState(clock);
  glide::CloseUp(g_tracks + 5, kDroids, std::min<int>(m[0x9B], kDroids), [](int k) {
    int x = 99, y = 99;
    CellOf(5 + k, &x, &y);
    return std::pair<int, int>(x, y);
  });
  const droids::Squad squad = TheSquad();
  for (int i = 0; i < kObjects; ++i) {
    int x = 0, y = 0;
    const bool live = CellOf(i, &x, &y);
    if (i == kBullet) {
      const bool low = live && atarilite::Ram()[kScreen + y * 40 + x] == kShotLow;
      glide::Observe(g_tracks[i], live, x * 2, y * 2 + (low ? 1 : 0), clock, kKinds[kBullet].step / 2, nullptr, 4);
      continue;
    }
    if (KindOf(i) == kDroid) {
      droids::Observe(g_tracks[i], squad, i - 5, live, x, y, clock, kKinds[kDroid].step);
      continue;
    }
    // the zappers lead (a cell every 2 x 144 passes, wrapping): the laser fires where they're drawn (lanes: the left
    // one rows 2..19, the bottom one columns 2..38)
    static const glide::Lead kLeftLane{0, 0, 2, 19}, kBottomLane{2, 38, kZapperRow, kZapperRow};
    const Kind k = KindOf(i);
    const glide::Lead* lead = k == kLeftZapper ? &kLeftLane : k == kBottomZapper ? &kBottomLane : nullptr;
    glide::Observe(g_tracks[i], live, x, y, clock, kKinds[k].step, lead);
  }
  HitAsDrawn(clock);
  g_state.seen = clock;
}

// The ship's cell holds a shot instead (the shot starts on the ship: its first step writes the shot there, its second
// the grid - the original's ship vanishes until its own next step, a flicker while firing). In play only (the main loop
// ran within a quarter frame): a death's grid and explosion are the game's.
bool ShotOverShip(uint8_t ch, double clock) {
  return (ch == 0x09 || ch == 0x0A || ch == kGrid) && g_state.seen >= 0 && clock - g_state.seen < 0.25;
}

bool g_swap[22 * 40];
bool SwapCell(int cell, uint8_t* ch) {
  if (cell >= 22 * 40 || !g_swap[cell]) return false;
  const int x = cell % 40, y = cell / 40;
  *ch = (x == 0 || y == kZapperRow) ? kSpace : kGrid;   // (the zapper lanes are empty)
  return true;
}

}  // namespace

void Install() {
  Reset();
  atarilite::SetObserver(Observe, kMainGameLoop);
}

void Reset() {
  for (glide::Track& t : g_tracks) t = glide::Track{};
  for (glide::Shown& s : g_shown) s = glide::Shown{};
  g_shown_clock = -1;
  g_state.seen = -1;
}

void Snapshot(std::vector<uint8_t>& out) {
  const uint8_t* p = reinterpret_cast<const uint8_t*>(&g_state);
  out.assign(p, p + sizeof g_state);
}
void Restore(const std::vector<uint8_t>& in) {
  if (in.size() == sizeof g_state) std::memcpy(&g_state, in.data(), sizeof g_state);
}

void SetShipSteps(bool steps) { g_ship_steps = steps; }

void SetShipFrom(const std::vector<uint8_t>* tracks, double frames_back) {
  g_ship_from_on = tracks && tracks->size() == sizeof g_state;
  if (!g_ship_from_on) return;
  g_ship_from = reinterpret_cast<const glide::Track*>(tracks->data())[kShip];
  g_ship_back = frames_back;
}

void Reconcile(const std::vector<uint8_t>& old_tracks) {
  if (old_tracks.size() != sizeof g_state || g_shown_clock < 0) return;
  const glide::Track* old_t = reinterpret_cast<const glide::Track*>(old_tracks.data());
  for (int i = 0; i < kObjects; ++i)
    if (KindOf(i) != kDroid) glide::Correct(g_shown[i], old_t[i], g_tracks[i], g_shown_clock);
  glide::CorrectSquad(g_shown + 5, old_t + 5, g_tracks + 5, kDroids, g_shown_clock);   // (droids: renumbered as one dies)
}

void Render(lr::Frame& out, double clock) {
  if (g_shown_clock >= 0) {
    const double dt = clock - g_shown_clock;
    for (glide::Shown& s : g_shown) glide::Decay(s, dt);
  }
  g_shown_clock = clock;
  const uint8_t* m = atarilite::Ram();
  struct Draw { int i; uint8_t ch; };
  Draw draws[kObjects];
  int nd = 0;
  std::fill(std::begin(g_swap), std::end(g_swap), false);
  // The ship from a shallower run-ahead: every ship character on this (deeper) screen hidden, the one ship drawn from
  // that run-ahead's track (as gr64_view).
  // Only while both agree with this screen: the tracks are read at the main loop's top, which doesn't run through a
  // death or a new grid's start - they keep the old place while the game draws the new ship (GitHub issue 2), which
  // was hidden and the ship drawn at the old place. Then: the screen as the game drew it.
  const glide::Track& st = g_tracks[kShip];
  bool ship_from = g_ship_from_on && glide::Near(g_ship_from, st, 3);
  if (ship_from) {
    bool any = false, near = false;
    for (int cell = 40; cell < 22 * 40; ++cell)
      if (m[kScreen + cell] == kShipChar) {
        any = true;
        near |= std::abs(cell % 40 - st.cx) <= 1 && std::abs(cell / 40 - st.cy) <= 1;
      }
    // (no ship character: a shot over it - still the ship)
    ship_from = near || (!any && ShotOverShip(m[kScreen + st.cy * 40 + st.cx], clock));
  }
  if (ship_from) {
    for (int cell = 40; cell < 22 * 40; ++cell)
      if (m[kScreen + cell] == kShipChar) g_swap[cell] = true;
    draws[nd++] = {kShip, kShipChar};
  }
  for (int i = 0; i < kObjects; ++i) {
    const glide::Track& t = g_tracks[i];
    if (!t.live || (i == kShip && ship_from)) continue;
    const int cell = TrackCell(i, t);
    if (cell < 0 || cell >= 22 * 40) continue;
    uint8_t ch = m[kScreen + cell];
    bool shown = false;
    for (uint8_t c : kKinds[KindOf(i)].chars) shown |= (ch & 0x7F) == c;
    if (i == kShip && !shown && ShotOverShip(ch, clock)) {   // the ship stays (the shot drawn under it)
      draws[nd++] = {i, kShipChar};
      continue;
    }
    // A squad's last droid is rubbed out just before it is drawn in its next cell: a frame ending between the two showed
    // the squad without it for a picture. In mid-pass only (a death's empty grid is the game's).
    if (KindOf(i) == kDroid && ch == kGrid && g_state.seen <= clock && clock - g_state.seen < 0.5) {
      draws[nd++] = {i, kKinds[kDroid].chars.begin()[0]};
      continue;
    }
    if (KindOf(i) == kDroid && (!shown || g_swap[cell])) glide::LogDraw(clock, 12, i, ch, g_swap[cell], 0, 0);
    if (!shown || g_swap[cell]) continue;   // (not on screen as itself: exploding, materialising ...)
    g_swap[cell] = true;
    draws[nd++] = {i, i == kBullet ? kShotHigh : ch};
  }
  // ... and those the game has drawn a step ahead of their tracks, in mid-pass: hidden (the glide brings them there)
  for (int i = 5; i < 5 + kDroids; ++i) {
    int x = 0, y = 0;
    if (!g_tracks[i].live || !CellOf(i, &x, &y) || (x == g_tracks[i].cx && y == g_tracks[i].cy)) continue;
    const int c = y * 40 + x;
    for (uint8_t d : kKinds[kDroid].chars)
      if (c < 22 * 40 && (m[kScreen + c] & 0x7F) == d) g_swap[c] = true;
  }
  atarilite::RenderScreen(out, SwapCell);
  for (int k = nd - 1; k >= 0; --k) {   // pods and droids first, the ship last (on top)
    const Draw& d = draws[k];
    float x = 0, y = 0;
    if (d.i == kShip && ship_from) {
      if (g_ship_steps) glide::CellAt(g_ship_from, clock - g_ship_back, &x, &y);
      else glide::PosAt(g_ship_from, clock - g_ship_back, &x, &y);
    } else if (d.i == kShip && g_ship_steps) {
      glide::CellAt(g_tracks[d.i], clock, &x, &y);
    } else {
      glide::PosAt(g_tracks[d.i], clock, &x, &y);
      x += g_shown[d.i].ox;
      y += g_shown[d.i].oy;
    }
    glide::LogDraw(clock, int(KindOf(d.i)), d.i, x, y, float(g_tracks[d.i].cx * g_tracks[d.i].unit),
                   float(g_tracks[d.i].cy * g_tracks[d.i].unit));
    atarilite::DrawGlyph(out, int(std::lround(x)), int(std::lround(y)), d.ch);
  }
}

}  // namespace gra8view
