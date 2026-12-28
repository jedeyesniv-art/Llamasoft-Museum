// gr20_view.cpp - see gr20_view.h.
#include "gr20_view.h"

#include <algorithm>
#include <cmath>
#include <cstring>
#include <initializer_list>
#include <iterator>

#include "droids.h"
#include "glide.h"
#include "vic20lite.h"

namespace gr20view {
namespace {

// The game's characters and colours (reference/gridrunner/src/vic20/gridrunner.asm).
constexpr uint8_t kGrid = 0x00, kSpace = 0x20, kRed = 0x02;
constexpr int kCols = 22, kRows = 23, kCells = kCols * kRows;
constexpr uint16_t kScreen = 0x1E00;
// The cartridge's main loop (the tape's MainGameLoop: 9 JSRs, then JMP $AF57 -> JSR $AF2C, JMP back): the game's
// variables are read only there - mid-routine a bullet's pointer is being stepped a cell at a time (22 DECs a row),
// a position has X written but not Y yet, and the glide would follow those half-done values.
constexpr uint16_t kMainLoop = 0xA208;
constexpr int kZapperRow = 20;
constexpr uint8_t kShipChar = 0x07;   // the bottom zapper's lane (the left one is column 0)

enum Kind { kShip, kBullet, kLeftZapper, kBottomZapper, kLaserHead, kDroid, kBomb };
struct KindInfo {
  std::initializer_list<uint8_t> chars;   // the screen shows it with one of these
  double step;                            // frames a step takes at the start (then: as measured)
};
const KindInfo kKinds[] = {
    {{0x07}, 3.5},               // ship
    {{0x08, 0x09}, 1.0},         // bullet (it animates between its two characters)
    {{0x01}, 14.0},              // left zapper
    {{0x02}, 14.0},              // bottom zapper
    {{0x03, 0x04}, 1.0},         // the horizontal laser's head
    {{0x13, 0x14, 0x15}, 3.5},   // a droid segment
    {{0x0A}, 3.0},               // a falling bomb
};

constexpr int kDroids = 64, kBombs = 8;
constexpr int kObjects = 5 + kDroids + kBombs;
glide::Track g_tracks[kObjects];
double g_seen = -1;               // when the main loop last ran
uint8_t g_droid_col = 3;           // the droids' colour, as last seen
glide::Shown g_shown[kObjects];   // run-ahead corrections being eased out
bool g_ship_steps = true;
glide::Track g_ship_from;          // SetShipFrom's ship track
bool g_ship_from_on = false;
double g_ship_back = 0;
double g_shown_clock = -1;         // the clock last drawn

Kind KindOf(int i) {
  if (i < 5) return Kind(i);
  return i < 5 + kDroids ? kDroid : kBomb;
}

bool PtrCell(uint16_t p, int* x, int* y) {
  const int cell = p - kScreen;
  if (cell < 0 || cell >= kCells) return false;
  *x = cell % kCols;
  *y = cell / kCols;
  return true;
}

// The thing's cell now, from the game's variables (false: not in play).
bool CellOf(int i, int* x, int* y) {
  const uint8_t* m = vic20lite::Ram();
  switch (KindOf(i)) {
    case kShip: *x = m[0x08]; *y = m[0x07]; return *x >= 1 && *x < kCols && *y >= 2 && *y < kZapperRow;
    case kBullet: return m[0x0B] != 0 && PtrCell(uint16_t(m[0x0C] | m[0x0D] << 8), x, y);
    case kLeftZapper: *x = 0; *y = m[0x11]; return *y < kRows;
    case kBottomZapper: *x = m[0x12]; *y = kZapperRow; return *x < kCols;
    case kLaserHead: *x = m[0x18]; *y = m[0x13]; return m[0x13] != 0 && *x < kCols && *y < kRows;
    case kDroid: {
      const int k = i - 5 + 1;   // the records count from 1
      if (k > m[0x28]) return false;
      const uint16_t a = uint16_t(0x1000 + 3 * k);
      return PtrCell(uint16_t(m[a] | m[a + 1] << 8), x, y);
    }
    case kBomb: {
      const int k = i - 5 - kDroids;
      const uint8_t hi = m[0x31 + 2 * k];
      return hi != 0 && PtrCell(uint16_t(m[0x30 + 2 * k] | hi << 8), x, y);
    }
  }
  return false;
}

// The shot moves in half cells: its glyph has it in the cell's lower half (8), then the upper (9), then the
// next cell's lower ... - a step a glyph. Tracked so (unit 4: half cells) and drawn with the upper glyph at its place:
// one steady glide, as the original's half steps (by cells, the glide and the glyph's own jump made a sawtooth up to
// 12 px behind the shot the game has).
constexpr uint8_t kShotLow = 0x08, kShotHigh = 0x09;
int TrackCell(int i, const glide::Track& t) {
  return i == kBullet ? (t.cy >> 1) * kCols + (t.cx >> 1) : t.cy * kCols + t.cx;
}

// A cell's screen address put in a pointer.
void PutPtr(uint16_t at, int x, int y) {
  const uint16_t to = uint16_t(kScreen + y * kCols + x);
  vic20lite::RamW()[at] = uint8_t(to), vic20lite::RamW()[at + 1] = uint8_t(to >> 8);
}
// The droids, for droids.h.
droids::Squad TheSquad() {
  return {std::min<int>(vic20lite::Ram()[0x28], kDroids),
          [](int k, int* x, int* y) { *x = *y = 99; CellOf(5 + k, x, y); },
          [](int k) { return int(vic20lite::Ram()[0x1000 + 3 * (k + 1) + 2]); },
          [](int st, int* dx, int* dy) { *dx = (st & 1) ? 1 : -1, *dy = (st & 2) ? -1 : 1; },
          [](int x, int y) { return x < 0 || y < 0 || x >= kCols || y >= kRows ? uint8_t(0xFF) : vic20lite::ScreenChar(y * kCols + x); },
          [](uint8_t ch) { return ch == 0x13 || ch == 0x14 || ch == 0x15; },
          [](uint8_t ch) { return ch == kShotLow || ch == kShotHigh; }, kGrid};
}
// The shot about to step (its counter runs out in this pass) hits the droid it is drawn on (droids.h).
void HitAsDrawn(double clock) {
  int x = 0, y = 0;
  if (!droids::g_as_drawn || vic20lite::RamW()[0x0E] != 1 || !g_tracks[kBullet].live || !CellOf(kBullet, &x, &y)) return;
  const droids::Squad s = TheSquad();
  const uint8_t here = s.shows(x, y);
  if (!s.is_shot(here) || (here == kShotHigh && s.shows(x, y - 1) != kGrid)) return;   // (it hits what is there)
  const droids::Board board{s.n, s.cell, s.shows,
                            [](int x, int y, uint8_t ch) { vic20lite::RamW()[kScreen + y * kCols + x] = ch, vic20lite::PokeColor(y * kCols + x, kRed); },
                            [](int k, int x, int y) { PutPtr(uint16_t(0x1000 + 3 * (k + 1)), x, y); },
                            [](int x, int y) { PutPtr(0x0C, x, y); },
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
  g_seen = clock;
  const uint8_t* m = vic20lite::Ram();
  LogState(clock);
  glide::CloseUp(g_tracks + 5, kDroids, std::min<int>(m[0x28], kDroids), [](int k) {
    int x = 99, y = 99;
    CellOf(5 + k, &x, &y);
    return std::pair<int, int>(x, y);
  });
  const droids::Squad squad = TheSquad();
  for (int i = 0; i < kObjects; ++i) {
    int x = 0, y = 0;
    const bool live = CellOf(i, &x, &y);
    if (i == kBullet) {
      const bool low = live && vic20lite::ScreenChar(y * kCols + x) == kShotLow;
      glide::Observe(g_tracks[i], live, x * 2, y * 2 + (low ? 1 : 0), clock, kKinds[kBullet].step / 2, nullptr, 4);
      continue;
    }
    if (KindOf(i) == kDroid) {
      droids::Observe(g_tracks[i], squad, i - 5, live, x, y, clock, kKinds[kDroid].step);
      continue;
    }
    // the zappers lead (a cell every 14 frames, always the same way): the laser fires where the bottom one is drawn
    static const glide::Lead kLeftLane{0, 0, 2, 19}, kBottomLane{1, 21, kZapperRow, kZapperRow};
    const Kind k = KindOf(i);
    const glide::Lead* lead = k == kLeftZapper ? &kLeftLane : k == kBottomZapper ? &kBottomLane : nullptr;
    glide::Observe(g_tracks[i], live, x, y, clock, kKinds[k].step, lead);
  }
  HitAsDrawn(clock);
}

// This picture's swapped cells: the things' own cells show what's under them.
bool g_swap[kCells];
bool SwapCell(int cell, uint8_t* ch, uint8_t* col) {
  if (cell >= kCells || !g_swap[cell]) return false;
  const int x = cell % kCols, y = cell / kCols;
  if (x == 0 || y == kZapperRow) {   // the zapper lanes are empty
    *ch = kSpace;
  } else {
    *ch = kGrid;
    *col = kRed;
  }
  return true;
}

}  // namespace

void Install() {
  Reset();
  vic20lite::SetObserver(Observe, kMainLoop);
}

void Reset() {
  for (glide::Track& t : g_tracks) t = glide::Track{};
  for (glide::Shown& s : g_shown) s = glide::Shown{};
  g_shown_clock = -1;
}

void Snapshot(std::vector<uint8_t>& out) {
  const uint8_t* p = reinterpret_cast<const uint8_t*>(g_tracks);
  out.assign(p, p + sizeof g_tracks);
}
void Restore(const std::vector<uint8_t>& in) {
  if (in.size() == sizeof g_tracks) std::memcpy(g_tracks, in.data(), sizeof g_tracks);
}

void SetShipSteps(bool steps) { g_ship_steps = steps; }

void SetShipFrom(const std::vector<uint8_t>* tracks, double frames_back) {
  g_ship_from_on = tracks && tracks->size() == sizeof g_tracks;
  if (!g_ship_from_on) return;
  g_ship_from = reinterpret_cast<const glide::Track*>(tracks->data())[kShip];
  g_ship_back = frames_back;
}

void Reconcile(const std::vector<uint8_t>& old_tracks) {
  if (old_tracks.size() != sizeof g_tracks || g_shown_clock < 0) return;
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
  struct Draw { int i; uint8_t ch, col; };
  Draw draws[kObjects];
  int nd = 0;
  std::fill(std::begin(g_swap), std::end(g_swap), false);
  // The ship from a shallower run-ahead: every ship character on this (deeper) screen hidden - the game may have drawn
  // it in its next cell before its position was next read - and the one ship drawn from that run-ahead's track.
  // Only where the ship can be (a ship character elsewhere - a lives counter - is the game's: GitHub issue 1, the
  // C64's), and only while both tracks agree with this screen: they're read in the main loop, which doesn't run
  // through a death or a new grid's start - they keep the old place while the game draws the new ship (issue 2, the
  // Atari's). Then: the screen as the game drew it.
  auto in_play = [](int cell) {
    return cell % kCols >= 1 && cell / kCols >= 2 && cell / kCols < kZapperRow;
  };
  const glide::Track& st = g_tracks[kShip];
  bool ship_from = g_ship_from_on && glide::Near(g_ship_from, st, 3);
  int ship_cell = -1;
  if (ship_from) {
    for (int cell = 0; cell < kCells; ++cell)
      if (in_play(cell) && vic20lite::ScreenChar(cell) == kShipChar && std::abs(cell % kCols - st.cx) <= 1 &&
          std::abs(cell / kCols - st.cy) <= 1)
        ship_cell = cell;
    ship_from = ship_cell >= 0;
  }
  if (ship_from) {
    for (int cell = 0; cell < kCells; ++cell)
      if (in_play(cell) && vic20lite::ScreenChar(cell) == kShipChar) g_swap[cell] = true;
    draws[nd++] = {kShip, kShipChar, vic20lite::ScreenColor(ship_cell)};
  }
  for (int i = 0; i < kObjects; ++i) {
    const glide::Track& t = g_tracks[i];
    if (!t.live || (i == kShip && ship_from)) continue;
    const int cell = TrackCell(i, t);
    if (cell < 0 || cell >= kCells) continue;
    const uint8_t ch = vic20lite::ScreenChar(cell);
    bool shown = false;
    for (uint8_t c : kKinds[KindOf(i)].chars) shown |= ch == c;
    // A squad's last droid is rubbed out just before it is drawn in its next cell: a frame ending between the two showed
    // the squad without it for a picture. In mid-pass only (a death's empty grid is the game's).
    if (KindOf(i) == kDroid && ch == kGrid && g_seen <= clock && clock - g_seen < 0.5) {
      draws[nd++] = {i, kKinds[kDroid].chars.begin()[0], g_droid_col};
      continue;
    }
    if (KindOf(i) == kDroid && (!shown || g_swap[cell])) glide::LogDraw(clock, 12, i, ch, g_swap[cell], 0, 0);
    if (!shown || g_swap[cell]) continue;   // (not on screen as itself: exploding, hit ...)
    g_swap[cell] = true;
    if (KindOf(i) == kDroid) g_droid_col = vic20lite::ScreenColor(cell);
    draws[nd++] = {i, i == kBullet ? kShotHigh : ch, vic20lite::ScreenColor(cell)};
  }
  // ... and those the game has drawn a step ahead of their tracks, in mid-pass: hidden (the glide brings them there)
  for (int i = 5; i < 5 + kDroids; ++i) {
    int x = 0, y = 0;
    if (!g_tracks[i].live || !CellOf(i, &x, &y) || (x == g_tracks[i].cx && y == g_tracks[i].cy)) continue;
    const int c = y * kCols + x;
    for (uint8_t d : kKinds[kDroid].chars)
      if (c < kCells && (vic20lite::ScreenChar(c)) == d) g_swap[c] = true;
  }
  vic20lite::RenderScreen(out, SwapCell);
  // bombs and droids first, the ship last (on top)
  for (int k = nd - 1; k >= 0; --k) {
    const Draw& d = draws[k];
    float x = 0, y = 0;
    if (d.i == kShip && ship_from) {   // a shallower run-ahead's ship (no easing)
      if (g_ship_steps) glide::CellAt(g_ship_from, clock - g_ship_back, &x, &y);
      else glide::PosAt(g_ship_from, clock - g_ship_back, &x, &y);
    } else if (d.i == kShip && g_ship_steps) {
      glide::CellAt(g_tracks[d.i], clock, &x, &y);   // (no easing either: it clicks from cell to cell)
    } else {
      glide::PosAt(g_tracks[d.i], clock, &x, &y);
      x += g_shown[d.i].ox;
      y += g_shown[d.i].oy;
    }
    glide::LogDraw(clock, int(KindOf(d.i)), d.i, x, y, float(g_tracks[d.i].cx * g_tracks[d.i].unit),
                   float(g_tracks[d.i].cy * g_tracks[d.i].unit));
    vic20lite::DrawGlyph(out, int(std::lround(x)), int(std::lround(y)), d.ch, d.col);
  }
}

}  // namespace gr20view
