// droids.h - Gridrunner's and Matrix's droid squads, for their views (gr64, gr20, gra8, mx): a droid drawn centred on the
// cell the game has it in, and the player's shot hitting what it is drawn on (NOTES.md HITS AS DRAWN). StepCentred and
// Touched also for Abductor's aliens, Laser Zone C64's and Hellgate's (abd20, lz64, hg views).
//
// The games move a droid a whole cell at a time and ask what is in the cell a shot steps into. Drawn sliding in from its
// last cell, a droid was shown up to a cell behind the one the game hits: a shot went through the drawn droid (its cell
// was empty by then). So: half a step to its cell, half on toward the next - at most half a cell off - and a droid the
// shot is drawn on at the moment of its own step is put in the shot's column, under it: the game's own hit follows, the seed
// it leaves in the line of fire, as ever (left in the droid's own column it lay beside it: owner 2026-12-28).
#pragma once
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstdlib>

#include "glide.h"

namespace droids {

inline bool g_as_drawn = true;   // (setting hits_as_drawn)

// How near a shot and a droid are drawn to touch (pixels between their places). Across: at 4 a droid is half in the shot's
// column (as far as one in the next column is ever drawn); every half pixel more makes it an eighth wider a target.
constexpr float kTouchX = 4.5f, kTouchY = 5.f;

// A step's glide: half of it to the cell stepped to, half on toward the next one (which the game's own rules tell) - so
// at every moment within half a cell of its cell. A wrong guess (a droid turned by a shot) is slid out of in the next.
inline void StepCentred(glide::Track& t, int x, int y, int nx, int ny, double clock) {
  const double gap = clock - t.last_step;
  if (t.last_step >= 0 && gap > 0.05 && gap < t.step * 2.5) t.step = t.step * 0.8 + gap * 0.2;
  while (t.n > 0 && t.seg[t.n - 1].t0 >= clock) --t.n;   // (the rest of the last step, not begun yet)
  glide::Seg a, b;
  if (t.n) glide::PosAt(t, clock, &a.sx, &a.sy);
  else a.sx = float(t.cx * t.unit), a.sy = float(t.cy * t.unit);
  a.t0 = clock, a.dur = t.step / 2;
  a.ex = float(x * t.unit), a.ey = float(y * t.unit);
  const float far = 1.5f * float(t.unit);
  if (std::fabs(a.ex - a.sx) > far || std::fabs(a.ey - a.sy) > far) a.sx = a.ex, a.sy = a.ey, a.dur = 0;   // (a jump)
  b.t0 = clock + t.step / 2, b.dur = t.step / 2;
  b.sx = a.ex, b.sy = a.ey, b.ex = float((x + nx) * t.unit) / 2, b.ey = float((y + ny) * t.unit) / 2;
  glide::AddSeg(t, a);
  glide::AddSeg(t, b);
  if (b.ex != b.sx || b.ey != b.sy) {   // (no next step - the game stands still, a ship lost: back to its cell)
    const glide::Seg back{clock + t.step * 1.6, t.step / 2, b.ex, b.ey, b.sx, b.sy};
    glide::AddSeg(t, back);
  }
  t.dx = nx, t.dy = ny;   // (the cell expected next: the tests' log)
  t.cx = x, t.cy = y;
  t.last_step = clock;
}

// The droid (0 .. n-1; -1: none) a shot drawn at (x, y) is drawn on at `clock`: the nearest.
inline int Touched(const glide::Track* t, int n, float x, float y, double clock, float reach_x = kTouchX,
                   float reach_y = kTouchY) {
  int best = -1;
  float least = 99;
  for (int k = 0; k < n; ++k) {
    if (!t[k].live) continue;
    float dx = 0, dy = 0;
    glide::PosAt(t[k], clock, &dx, &dy);
    dx = std::fabs(dx - x), dy = std::fabs(dy - y);
    if (dx <= reach_x && dy <= reach_y && dx + dy < least) least = dx + dy, best = k;
  }
  return best;
}

// The game's screen and variables, for Hit.
struct Board {
  int n;                                       // droids, 0 .. n-1
  void (*cell)(int k, int* x, int* y);
  uint8_t (*shows)(int x, int y);              // the screen's character ($FF: off it)
  void (*put)(int x, int y, uint8_t ch);       // a character there, in the grid's colour
  void (*put_droid)(int k, int x, int y);      // the variables
  void (*put_shot)(int x, int y);
  bool (*is_droid)(uint8_t ch);
  bool (*is_shot)(uint8_t ch);
  bool (*spared)(int y);                       // a droid in that row isn't hit (nullptr: all are)
  uint8_t grid, droid;                         // (droid: a droid's character)
};
// The shot at cell (x, y), drawn at (sx, sy), steps in this pass: a droid it is drawn on is put in its column, the shot in
// the same cell - and the game, looking at what the shot is on, hits it. True: done.
inline bool Hit(const Board& b, const glide::Track* t, int x, int y, float sx, float sy, double clock) {
  const int k = Touched(t, b.n, sx, sy, clock);
  if (k < 0) return false;
  int dx = 0, dy = 0;
  b.cell(k, &dx, &dy);
  if (std::abs(dx - x) > 1 || std::abs(dy - y) > 1 || !b.is_droid(b.shows(dx, dy)) || (b.spared && b.spared(dy))) return false;
  const uint8_t there = b.shows(x, dy);
  if (dx != x && there != b.grid && !b.is_shot(there)) return false;   // (a seed, another droid: the shot's next step hits that)
  b.put(x, y, b.grid);
  b.put(dx, dy, b.grid);
  b.put(x, dy, b.droid);
  b.put_droid(k, x, dy);
  b.put_shot(x, dy);
  return true;
}

// --- Gridrunner's droids (all three machines) --------------------------------------------------------------------------
struct Squad {
  int n;                             // droids, 0 .. n-1 (a squad's head first)
  void (*cell)(int k, int* x, int* y);
  int (*state)(int k);               // $40 a head, $80 a tail
  void (*way)(int state, int* dx, int* dy);   // a head's step; dy -1: up the screen (the VIC-20's at the bottom)
  uint8_t (*shows)(int x, int y);    // the screen's character
  bool (*is_droid)(uint8_t ch);
  bool (*is_shot)(uint8_t ch);
  uint8_t grid;
};
// Where droid k goes next: a body segment to the one in front's cell; a head on, or - something in its way - a row down.
// The game steps them from the last number to the first: a tail with a higher number has left its cell by then.
inline void Next(const Squad& s, int k, int x, int y, int* nx, int* ny) {
  *nx = x, *ny = y;
  const int st = s.state(k);
  if (!(st & 0x40)) {
    if (k > 0) s.cell(k - 1, nx, ny);
    if (std::abs(*nx - x) > 1 || std::abs(*ny - y) > 1) *nx = x, *ny = y;
    return;
  }
  int dx = 0, dy = 0;
  s.way(st, &dx, &dy);
  const uint8_t ch = s.shows(x + dx, y);
  bool free = ch == s.grid || s.is_shot(ch);
  if (s.is_droid(ch))
    for (int n = 0; n < s.n; ++n) {
      int cx = 0, cy = 0;
      s.cell(n, &cx, &cy);
      if (cx != x + dx || cy != y) continue;
      free = n > k && (s.state(n) & 0x80);
      if (!free) break;
    }
  if (free) *nx = x + dx;
  else if (s.shows(x, y + dy) == s.grid) *ny = y + dy;
}
// A droid at the main loop: its cell now, and its track.
inline void Observe(glide::Track& t, const Squad& s, int k, bool live, int x, int y, double clock, double first_step) {
  if (!live) { t.live = false; return; }
  if (!t.live) {   // new: in its cell till it steps
    t = glide::Track{};
    t.live = true;
    t.cx = x, t.cy = y;
    t.step = first_step;
    return;
  }
  if (x == t.cx && y == t.cy) return;
  if (glide::g_log && t.n) std::fprintf(glide::g_log, "%.3f,9,%d,%d,%d,%d,%d\n", clock, k, t.dx, t.dy, x, y);
  int nx = x, ny = y;
  Next(s, k, x, y, &nx, &ny);
  StepCentred(t, x, y, nx, ny, clock);
}

}  // namespace droids
