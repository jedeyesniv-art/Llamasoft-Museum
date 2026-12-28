// lz20_view.cpp - see lz20_view.h.
//
// Laser Zone VIC-20 (our disassembly: disasm/laserzone_vic20.asm; NOTES.md "Native Laser Zone VIC-20"). Everything
// moves in half cells: a thing is in a cell (one glyph, "whole") or halfway to the next (a pre-shifted pair of
// glyphs, "half": A in its cell, B in the neighbour). The view tracks each in half cells (glide unit 4) at every pass
// of the main loop ($2150), hides its cells and draws its whole glyph where the track shows it.
//   guns:   bottom: row 19, column $35, phase $36 (1 whole $03 / $16 firing; 2 half right: $04 + $05);
//           side:   column 19, row $37, phase $38 (1 whole $06 / $17 firing; 2 half up: $07 + $08 above).
//   shots:  4 slots of (a, b, type, phase) at $0340 (count $3F; packed down when one goes). Types 1 / 3: a = column,
//           b = row; 2 / 4: a = row, b = column. Phase 2 = halfway back toward where it came from.
//             1 up ($09; $0B + $0A below)      2 left ($0C; $0E + $0D right)
//             3 up-right ($18; $1B + $19 down-left)   4 down-left ($1C; $1E + $1D up-right)
//   aliens: 32 slots heading right (x $1EFF+k, y $1F1F+k, state $1F3F+k) and 32 heading down ($1F5F.., $1F7F..,
//           $1F9F..), k = 1..32. State $0p: on their way (right: p 2 whole $10, 1 half right $11 + $12; down: p 2
//           whole $13, 1 half down $14 + $15); $8p: reached a gun's lane and running along it at half speed (the
//           right-heading ones up the side gun's column: 1 whole $3A, 2 half up... drawn $3B + $3C below; the
//           down-heading ones right along the bottom gun's row: 1 whole $3D, 2 half right $3E + $3F); $4p exploding
//           (left as the game draws it).
// The guns show in half-cell steps (ship_motion = steps, as the original) or gliding; the others always glide.
// A half pair is not the whole glyph shifted: it's the thing's other animation frame (the aliens' faces, the shots'
// tails) - drawn as the pair, placed so its halfway point is at the track. In steps that is the original picture.
// Whatever the screen doesn't show as the thing itself (exploding, overdrawn) is left as the game drew it; nothing is
// drawn while the main loop isn't running (the death sequence clears the screen with the tables still full).
#include "lz20_view.h"

#include <algorithm>
#include <cmath>
#include <cstdlib>
#include <cstring>
#include <iterator>

#include "glide.h"
#include "vic20lite.h"

namespace lz20view {
namespace {

constexpr int kCols = 22, kRows = 23, kCells = kCols * kRows;
constexpr uint16_t kMainLoop = 0x2150;
constexpr int kGunRow = 19, kGunCol = 19;
constexpr uint8_t kEmpty = 0x00;   // (the game clears the screen with character 0: blank in its set)

enum Kind : uint8_t {
  kNone, kBottomGun, kSideGun, kShotUp, kShotLeft, kShotUpRight, kShotDownLeft,
  kAlienRight, kAlienUp, kAlienDown, kAlienAlong, kKinds
};
struct KindInfo {
  uint8_t whole, alt;   // the whole glyph (alt: the same while firing; 0 none)
  uint8_t a, b;         // the half pair
  int ox, oy;           // B's cell from A's (= the half place's direction, in half cells)
  double step;          // frames a half step takes until measured
  bool gun;
};
// (steps: the guns 161 passes ~2.9 frames; shots ~1.5-3; aliens ~9 a half step, ~17.5 along a lane)
constexpr KindInfo kInfo[kKinds] = {
    {0, 0, 0, 0, 0, 0, 1, false},
    {0x03, 0x16, 0x04, 0x05, 1, 0, 2.9, true},
    {0x06, 0x17, 0x07, 0x08, 0, -1, 2.9, true},
    {0x09, 0, 0x0B, 0x0A, 0, 1, 2, false},
    {0x0C, 0, 0x0E, 0x0D, 1, 0, 1.5, false},
    {0x18, 0, 0x1B, 0x19, -1, 1, 2, false},
    {0x1C, 0, 0x1E, 0x1D, 1, -1, 2, false},
    {0x10, 0, 0x11, 0x12, 1, 0, 9, false},
    {0x3A, 0, 0x3B, 0x3C, 0, 1, 17.5, false},
    {0x13, 0, 0x14, 0x15, 0, 1, 9, false},
    {0x3D, 0, 0x3E, 0x3F, 1, 0, 17.5, false},
};

// Tracks: the guns, the shots' 4 slots, the aliens' 64.
constexpr int kGuns = 2, kShots = 4, kAliens = 64;
constexpr int kFirstShot = kGuns, kFirstAlien = kGuns + kShots, kTracks = kFirstAlien + kAliens;
struct State {
  glide::Track t[kTracks];
  uint8_t kind[kTracks];
  double seen = -1;   // the clock at the main loop's last pass (none lately: not playing - dying, between games)
};
State g_s;
glide::Shown g_shown[kTracks];
bool g_steps = true;
State g_from;   // SetShipFrom's (the guns from a shallower run-ahead)
bool g_from_on = false;
double g_from_back = 0;
double g_shown_clock = -1;
bool g_seen_self[kTracks];   // the last picture's screen showed it as itself (display state)

// A thing as the game's variables have it now.
struct Obj {
  Kind kind = kNone;
  int x = 0, y = 0;   // its (A) cell
  bool half = false;
  int hx = 0, hy = 0;   // its place in half cells
};
Obj Make(Kind k, int x, int y, bool half) {
  Obj o;
  if (x < 0 || x >= kCols || y < 0 || y >= kRows) return o;
  const KindInfo& in = kInfo[k];
  if (half && (x + in.ox < 0 || x + in.ox >= kCols || y + in.oy < 0 || y + in.oy >= kRows)) return o;
  o.kind = k;
  o.x = x;
  o.y = y;
  o.half = half;
  o.hx = 2 * x + (half ? in.ox : 0);
  o.hy = 2 * y + (half ? in.oy : 0);
  return o;
}
// The thing tracked by slot i (guns, shot slots, alien slots) now; kind kNone: not in play.
Obj ObjAt(int i) {
  const uint8_t* m = vic20lite::Ram();
  if (i < kGuns) {
    const bool ok = m[0x35] < 18 && m[0x37] >= 1 && m[0x37] <= 18 && (m[0x36] == 1 || m[0x36] == 2) &&
                    (m[0x38] == 1 || m[0x38] == 2);
    if (!ok) return Obj{};
    return i == 0 ? Make(kBottomGun, m[0x35], kGunRow, m[0x36] == 2) : Make(kSideGun, kGunCol, m[0x37], m[0x38] == 2);
  }
  if (i < kFirstAlien) {
    const int k = i - kFirstShot + 1;
    if (k > m[0x3F] || m[0x3F] > kShots) return Obj{};
    const uint8_t* s = m + 0x33C + 4 * k;
    const uint8_t type = s[2], ph = s[3];
    if (type < 1 || type > 4 || (ph != 1 && ph != 2)) return Obj{};
    const bool swap = type == 2 || type == 4;
    return Make(Kind(kShotUp + type - 1), swap ? s[1] : s[0], swap ? s[0] : s[1], ph == 2);
  }
  const int k = i - kFirstAlien;
  const bool down = k >= 32;
  const uint16_t base = down ? 0x1F5F : 0x1EFF;
  const int slot = (k & 31) + 1;
  const uint8_t x = m[base + slot], y = m[base + 0x20 + slot], st = m[base + 0x40 + slot];
  const uint8_t ph = st & 0x0F;
  if (ph != 1 && ph != 2) return Obj{};
  if ((st & 0xF0) == 0x00) return Make(down ? kAlienDown : kAlienRight, x, y, ph == 1);
  if ((st & 0xF0) == 0x80) return Make(down ? kAlienAlong : kAlienUp, x, y, ph == 2);
  return Obj{};
}

bool Near(const glide::Track& t, const Obj& o) {
  return t.live && std::abs(t.cx - o.hx) <= 1 && std::abs(t.cy - o.hy) <= 1;
}
// The shot slot's track for a shot now: the slot's own if it's this shot, else the one this shot was in before the
// table was packed down (same kind, a half step at most away); -1 none.
int ShotTrack(const State& s, int slot, const Obj& o, const bool* used) {
  if (!used[slot] && s.kind[slot] == o.kind && Near(s.t[slot], o)) return slot;
  for (int j = kFirstShot; j < kFirstAlien; ++j)
    if (!used[j] && s.kind[j] == o.kind && Near(s.t[j], o)) return j;
  return -1;
}

void Observe(double clock) {
  g_s.seen = clock;
  // shots: carried with their shot when the table packs down
  const State old = g_s;
  bool used[kTracks] = {};
  for (int i = kFirstShot; i < kFirstAlien; ++i) {
    const Obj o = ObjAt(i);
    if (o.kind == kNone) {
      g_s.t[i].live = false;
      g_s.kind[i] = kNone;
      continue;
    }
    const int j = ShotTrack(old, i, o, used);
    if (j >= 0) {
      used[j] = true;
      g_s.t[i] = old.t[j];
    } else {
      g_s.t[i].live = false;
    }
    g_s.kind[i] = o.kind;
    glide::Observe(g_s.t[i], true, o.hx, o.hy, clock, kInfo[o.kind].step, nullptr, 4);
  }
  for (int i = 0; i < kTracks; ++i) {
    if (i >= kFirstShot && i < kFirstAlien) continue;
    const Obj o = ObjAt(i);
    g_s.kind[i] = o.kind;
    glide::Observe(g_s.t[i], o.kind != kNone, o.hx, o.hy, clock, o.kind ? kInfo[o.kind].step : 1, nullptr, 4);
  }
}

bool g_swap[kCells];
bool SwapCell(int cell, uint8_t* ch, uint8_t* col) {
  if (cell < 0 || cell >= kCells || !g_swap[cell]) return false;
  *ch = kEmpty;
  (void)col;
  return true;
}

}  // namespace

void Install() {
  Reset();
  vic20lite::SetObserver(Observe, kMainLoop);
}

void Reset() {
  g_s = State{};
  for (glide::Shown& s : g_shown) s = glide::Shown{};
  g_shown_clock = -1;
}

void SetShipSteps(bool steps) { g_steps = steps; }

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
  for (int i = 0; i < kTracks; ++i)
    if (old.kind[i] == g_s.kind[i]) glide::Correct(g_shown[i], old.t[i], g_s.t[i], g_shown_clock);
}

void SetShipFrom(const std::vector<uint8_t>* state, double frames_back) {
  g_from_on = state && state->size() == sizeof g_s;
  if (!g_from_on) return;
  std::memcpy(&g_from, state->data(), sizeof g_from);
  g_from_back = frames_back;
}

void Render(lr::Frame& out, double clock) {
  if (g_shown_clock >= 0)
    for (glide::Shown& s : g_shown) glide::Decay(s, clock - g_shown_clock);
  g_shown_clock = clock;
  std::fill(std::begin(g_swap), std::end(g_swap), false);
  // Each thing the game has now: drawn by us if its track is the same thing and its cells show it as itself (or are
  // blank: the game is between erasing and redrawing it) - the cells hidden, its glyph (or pair) drawn at the track.
  struct Draw { int track; bool half, blank; uint8_t ch, ch_b, col, col_b; int ox, oy; };
  Draw draws[kTracks];
  int nd = 0;
  bool used[kTracks] = {};
  const bool playing = g_s.seen >= 0 && clock - g_s.seen < 0.5;   // (passes: ~58 a frame, the slowest ~0.15 frame)
  int blank_at = -1;   // the one thing that may be mid-redraw (the game redraws one at a time: more blank = cleared)
  int blanks = 0;
  for (int i = 0; playing && i < kTracks; ++i) {
    const Obj o = ObjAt(i);
    if (o.kind == kNone) continue;
    int tr = i;
    if (i >= kFirstShot && i < kFirstAlien) {
      tr = ShotTrack(g_s, i, o, used);
      if (tr < 0) continue;
      used[tr] = true;
    } else if (!g_s.t[i].live) {
      continue;
    }
    const KindInfo& in = kInfo[o.kind];
    const int c0 = o.y * kCols + o.x;
    const int c1 = o.half ? c0 + in.oy * kCols + in.ox : c0;
    const uint8_t s0 = vic20lite::ScreenChar(c0), s1 = vic20lite::ScreenChar(c1);
    Draw d{tr, o.half, false, in.whole, 0, vic20lite::ScreenColor(c0), vic20lite::ScreenColor(c1), in.ox, in.oy};
    bool shown;
    // blank: the game between erasing and redrawing it (a moment: only if it was drawn in the last picture - a shot
    // blanks an alien it hits some frames before the alien's slot is cleared)
    const bool blank = s0 == kEmpty && s1 == kEmpty;
    if (blank && (!g_seen_self[tr] || ++blanks > 1)) continue;
    if (o.half) {
      shown = (s0 == in.a && s1 == in.b) || blank;
      d.ch = in.a;
      d.ch_b = in.b;
    } else {
      shown = s0 == in.whole || (in.alt && s0 == in.alt) || blank;
      if (in.alt && s0 == in.alt) d.ch = in.alt;   // (the screen has what the game drew: firing or not)
    }
    if (!shown) continue;
    if (blank) blank_at = nd;
    d.blank = blank;
    g_swap[c0] = g_swap[c1] = true;
    draws[nd++] = d;
  }
  if (blanks > 1 && blank_at >= 0) {   // two or more blank: the screen was cleared - draw none of them
    for (int k = blank_at; k + 1 < nd; ++k) draws[k] = draws[k + 1];
    --nd;
  }
  std::fill(std::begin(g_seen_self), std::end(g_seen_self), false);
  for (int k = 0; k < nd; ++k) g_seen_self[draws[k].track] = !draws[k].blank;
  vic20lite::RenderScreen(out, SwapCell);
  // aliens, then shots, then the guns on top
  for (int pass = 0; pass < 3; ++pass)
    for (int k = 0; k < nd; ++k) {
      const Draw& d = draws[k];
      const int group = d.track < kGuns ? 2 : d.track < kFirstAlien ? 1 : 0;
      if (group != pass) continue;
      const bool gun = d.track < kGuns;
      const glide::Track& t = gun && g_from_on ? g_from.t[d.track] : g_s.t[d.track];
      const double at = gun && g_from_on ? clock - g_from_back : clock;
      float x = 0, y = 0;
      if (gun && g_steps) {
        glide::CellAt(t, at, &x, &y);
      } else {
        glide::PosAt(t, at, &x, &y);
        if (!(gun && g_from_on)) x += g_shown[d.track].ox, y += g_shown[d.track].oy;
      }
      glide::LogDraw(clock, gun ? 3 : d.track < kFirstAlien ? 1 : 5, d.track, x, y, float(t.cx * 4), float(t.cy * 4));   // (tests)
      int px = int(std::lround(x)), py = int(std::lround(y));
      if (d.half) {   // the pair: A half a cell back from the halfway point, B a cell on from A
        px -= d.ox * 4;
        py -= d.oy * 4;
        vic20lite::DrawGlyph(out, px + d.ox * 8, py + d.oy * 8, d.ch_b, d.col_b);
      }
      vic20lite::DrawGlyph(out, px, py, d.ch, d.col);
    }
}

}  // namespace lz20view
