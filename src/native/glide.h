// glide.h - the smooth look's motion, shared by the native games' enhanced renderers (gr64_view, gr20_view): a
// thing's cell is sampled from the game's variables after every slice of CPU time (time-stamped with the machine's
// fractional frame clock); each step to a neighbouring cell becomes a glide from wherever the thing shows now to the
// new cell, lasting as long as that thing's steps have lately taken (steady movement = steady speed); a jump of more
// than a cell (wrapping, a new life) is placed at once. Positions are in pixels of 8 x 8 cells.
#pragma once
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <utility>

namespace glide {

// A glide: from (sx, sy) at t0 to (ex, ey) over dur frames.
struct Seg {
  double t0 = 0, dur = 0;
  float sx = 0, sy = 0, ex = 0, ey = 0;
};
struct Track {
  bool live = false;
  int cx = 0, cy = 0;   // its place, in units of `unit` pixels (8: cells; 4: half cells - a shot's two glyphs)
  int unit = 8;
  double last_step = -1, step = 1;
  Seg seg[4];   // the latest glides, newest last (the display runs up to a frame behind the CPU)
  int n = 0;
  int dx = 0, dy = 0;   // the last step's direction (leading tracks)
};

// A thing that moves the same way at a steady rate (Gridrunner's zappers: a cell every N frames, wrapping at the
// lane's end) can glide AHEAD instead of behind: from its cell toward the next one, arriving when the game will put it
// there - so what it does at a cell (the zapper fires its laser) happens where it's drawn. The cells it may lead into.
struct Lead {
  int x0, x1, y0, y1;
};

// Where the track shows at `clock`.
inline void PosAt(const Track& t, double clock, float* x, float* y) {
  if (t.n == 0) { *x = float(t.cx * t.unit); *y = float(t.cy * t.unit); return; }
  int k = t.n - 1;
  // the glide the display is in (the oldest if it's earlier still) - but never back over a jump (dur 0: a new life, a
  // wrap): the screen under it is the frame's end, where the thing has gone already (GitHub #19: the new ship shown for
  // one picture where the old one died)
  while (k > 0 && t.seg[k].t0 > clock && t.seg[k].dur > 0) --k;
  const Seg& s = t.seg[k];
  if (clock <= s.t0 || s.dur <= 0) {
    const bool before = clock <= s.t0 && s.dur > 0;   // (at its very start: where it starts - not where it ends)
    *x = before ? s.sx : s.ex;
    *y = before ? s.sy : s.ey;
    return;
  }
  const float f = float(std::min(1.0, (clock - s.t0) / s.dur));
  *x = s.sx + (s.ex - s.sx) * f;
  *y = s.sy + (s.ey - s.sy) * f;
}

// The cell (in pixels) the track was in at `clock`, no glide: where its last step before `clock` landed.
inline void CellAt(const Track& t, double clock, float* x, float* y) {
  *x = float(t.cx * t.unit);
  *y = float(t.cy * t.unit);
  for (int k = t.n - 1; k >= 0; --k) {
    if (t.seg[k].t0 <= clock || t.seg[k].dur <= 0) {   // (a jump: at once, as PosAt)
      *x = t.seg[k].ex;   // (a glide's end is the cell stepped to; not for leading tracks)
      *y = t.seg[k].ey;
      return;
    }
    if (k == 0) {   // before every glide kept: where the oldest one started, to the cell
      *x = std::round(t.seg[0].sx / float(t.unit)) * float(t.unit);
      *y = std::round(t.seg[0].sy / float(t.unit)) * float(t.unit);
    }
  }
}

// Two tracks' latest places within `steps` of each other (Chebyshev, in their units; both live, same unit).
inline bool Near(const Track& a, const Track& b, int steps) {
  return a.live && b.live && a.unit == b.unit && std::abs(a.cx - b.cx) <= steps && std::abs(a.cy - b.cy) <= steps;
}

inline void AddSeg(Track& t, const Seg& s) {
  if (t.n == 4) {
    for (int k = 0; k < 3; ++k) t.seg[k] = t.seg[k + 1];
    t.n = 3;
  }
  t.seg[t.n++] = s;
}

// The thing's cell at `clock` (live false: not in play); first_step: frames a step takes until measured; unit: pixels
// a step of x / y (8: cells); known_step > 0: frames this step's glide takes, known by the caller (not measured);
// max_step: the most units a step may move and still glide (more is a jump).
inline void Observe(Track& t, bool live, int x, int y, double clock, double first_step, const Lead* lead = nullptr,
                    int unit = 8, double known_step = 0, int max_step = 1) {
  if (!live) { t.live = false; return; }
  if (!t.live || t.unit != unit) {   // new in play: placed where it is
    t = Track{};
    t.live = true;
    t.unit = unit;
    t.cx = x;
    t.cy = y;
    t.step = first_step;
    return;
  }
  if (x == t.cx && y == t.cy) return;
  Seg s;
  s.t0 = clock;
  s.ex = float(x * unit);
  s.ey = float(y * unit);
  const bool jump = std::abs(x - t.cx) > max_step || std::abs(y - t.cy) > max_step;
  if (jump) {   // a jump (wrap, new life): no glide
    s.sx = s.ex;
    s.sy = s.ey;
    s.dur = 0;
  } else {
    // steady stepping: the glide takes as long as the steps do (a long pause doesn't count)
    const double gap = clock - t.last_step;
    if (known_step > 0) t.step = known_step;
    else if (t.last_step >= 0 && gap > 0.05 && gap < t.step * 2.5) t.step = t.step * 0.6 + gap * 0.4;
    PosAt(t, clock, &s.sx, &s.sy);   // from wherever it shows now
    s.dur = t.step;
    t.dx = x - t.cx;
    t.dy = y - t.cy;
  }
  if (lead && (t.dx || t.dy)) {   // on toward the next cell, due one step from now (if the lane goes on)
    const int nx = x + t.dx, ny = y + t.dy;
    const bool on = nx >= lead->x0 && nx <= lead->x1 && ny >= lead->y0 && ny <= lead->y1;
    if (jump) {
      AddSeg(t, s);   // placed at once, then on from there
      s.sx = s.ex;
      s.sy = s.ey;
    }
    if (on) {
      s.ex = float(nx * unit);
      s.ey = float(ny * unit);
      s.dur = t.step;
    } else if (jump) {
      s.dur = 0;
    }
  }
  AddSeg(t, s);
  t.cx = x;
  t.cy = y;
  t.last_step = clock;
}

// Run-ahead's corrections, eased: the picture is a prediction (the game run on with the controls held); when the
// controls change, the next prediction differs and things would jump (back, mostly - a step that won't happen). The
// jump - the old prediction's place less the new one's, at the moment last shown - becomes an offset that shrinks to
// nothing over a few frames: a quick slide instead of a snap. Display state only (not in the tracks' snapshots).
struct Shown {
  float ox = 0, oy = 0;
};
constexpr float kMaxCorrection = 20.f;   // pixels (a reversal can differ by 2 cells); more (a new life ...) snaps
constexpr double kCorrectionTau = 2.0;   // frames: the offset's time constant (~0.1 s to nearly gone)

inline void Correct(Shown& s, const Track& old_t, const Track& new_t, double clock) {
  if (!old_t.live || !new_t.live) { s = Shown{}; return; }
  float ox = 0, oy = 0, nx = 0, ny = 0;
  PosAt(old_t, clock, &ox, &oy);
  PosAt(new_t, clock, &nx, &ny);
  const float dx = s.ox + ox - nx, dy = s.oy + oy - ny;
  if (std::fabs(dx) > kMaxCorrection || std::fabs(dy) > kMaxCorrection) { s = Shown{}; return; }
  s.ox = dx;
  s.oy = dy;
}

inline void Decay(Shown& s, double frames) {
  if (frames <= 0) return;
  const float k = float(std::exp(-frames / kCorrectionTau));
  s.ox *= k;
  s.oy *= k;
  if (std::fabs(s.ox) < 0.05f) s.ox = 0;
  if (std::fabs(s.oy) < 0.05f) s.oy = 0;
}

// --- squads: things kept in an array that closes up as one dies (Gridrunner's and Matrix's droids) ----------------------
// One shot dead, the game moves the rest of its array down one: the tracks with it (their numbers changed, the things
// didn't move). Which one went: where the rest fit their cells best (they may have stepped in the same pass).
// t: the squad's tracks (`room` of them), now: how many the game has, cell(k): the k-th's cell now (x, y).
template <class CellFn>
void CloseUp(Track* t, int room, int now, CellFn cell) {
  int was = room;
  while (was > 0 && !t[was - 1].live) --was;
  for (; was > now; --was) {
    auto cost = [&](int track, int k) {   // the track of `track` taken for the thing now k-th
      const std::pair<int, int> c = cell(k);
      return std::min(9, std::abs(c.first - t[track].cx) + std::abs(c.second - t[track].cy));
    };
    int sum = 0, gone = 0;
    for (int k = 0; k < was - 1 && k < now; ++k) sum += cost(k + 1, k);
    int best = sum;
    for (int k = 0; k < was - 1 && k < now; ++k) {   // (the gone one after k: k keeps its own)
      sum += cost(k, k) - cost(k + 1, k);
      if (sum < best) best = sum, gone = k + 1;
    }
    for (int k = gone; k < was - 1; ++k) t[k] = t[k + 1];
    t[was - 1].live = false;
  }
}
// Run-ahead's correction (Correct) for a squad of n (up to 128): each from the nearest one shown, not from the same
// number's - by number, one shot dead threw all those behind it a cell and they slid back.
inline void CorrectSquad(Shown* s, const Track* old_t, const Track* new_t, int n, double clock) {
  float ox[128], oy[128];
  n = std::min(n, 128);
  for (int j = 0; j < n; ++j)
    if (old_t[j].live) {
      PosAt(old_t[j], clock, &ox[j], &oy[j]);
      ox[j] += s[j].ox, oy[j] += s[j].oy;
    }
  for (int i = 0; i < n; ++i) {
    s[i] = Shown{};
    if (!new_t[i].live) continue;
    float x = 0, y = 0, best = 9.f;   // (a step's difference at most)
    PosAt(new_t[i], clock, &x, &y);
    for (int j = 0; j < n; ++j) {
      if (!old_t[j].live) continue;
      const float d = std::max(std::fabs(ox[j] - x), std::fabs(oy[j] - y));
      if (d < best) best = d, s[i].ox = ox[j] - x, s[i].oy = oy[j] - y;
    }
  }
}

// (tests: --enemylog=<file> writes <file>.mx) a line a thing a picture: the clock, its kind and number, where it is drawn,
// where the game has it (pixels).
inline std::FILE* g_log = nullptr;
inline void LogDraw(double clock, int kind, int i, float x, float y, float gx, float gy) {
  if (g_log) std::fprintf(g_log, "%.3f,%d,%d,%.2f,%.2f,%.0f,%.0f\n", clock, kind, i, x, y, gx, gy);
}

// ... and the game's own state, a line each time it changes: "S", the clock, the shot (cells across, half cells down; -1:
// none), then every droid's cell and state.
template <class DroidFn>
void LogShotAndDroids(double clock, int sx, int sy, int droids, DroidFn droid) {
  if (!g_log) return;
  static char was[2048];
  char now[2048];
  int n = std::snprintf(now, sizeof now, "%d,%d", sx, sy);
  for (int k = 0; k < droids && n < 1980; ++k) {
    int x = 0, y = 0, st = 0;
    droid(k, &x, &y, &st);
    n += std::snprintf(now + n, sizeof now - size_t(n), ",%d,%d,%d", x, y, st);
  }
  if (!std::strcmp(was, now)) return;
  std::strcpy(was, now);
  std::fprintf(g_log, "S,%.4f,%s\n", clock, now);
}

}  // namespace glide
