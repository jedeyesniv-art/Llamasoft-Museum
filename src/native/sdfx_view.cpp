// sdfx_view.cpp - the smooth look for the native Superdeflex (ZX Spectrum; cell_view.h on zxlite's screen). The game is
// all BASIC (its listing: disasm\super_deflex_zx.bas); the view reads its variables (zxlite::NumVar).
//   Sid (the ball, "O" in the game's own font, printed OVER 1 - INK 8, the cell's colour): at (by, bx); a pass of lines
//       300-700 steps him a cell (line 310), erases him at (oy, ox) (line 500) and draws him at the new cell (600) - so
//       he was off the screen a frame or two every step, a blink. A bounce off a bat moves him on again from line 960
//       (310: two cells, an L - glided straight).
// Only while play's lines run: a hit target (2000-), a lost life (5000-), a level's end and the title are as drawn.
//   The llama (owner 2026-12-15: "the intro sprites are jerky"): GOSUB 1900 prints it 6 rows tall at (yy, xx) - frame A
//       - BEEPs, prints frame B a cell right, BEEPs (the title's two rows of them, line 5510 / 5530; the friendly llama
//       that clears the screen after 10 bats, 1500; the name entry, 3700): a cell a step, ~6 frames each. Glided; while
//       it is printing a frame (some of each on the screen) the last whole one is drawn, the new one's cells hidden.
#include <cstdint>
#include <vector>

#include "cell_view.h"
#include "zxlite.h"

namespace {

constexpr uint8_t kSid = 'O';

bool Playing() {
  const int line = zxlite::BasicLine();
  return (line >= 300 && line <= 960) || (line >= 1000 && line <= 1020) || (line >= 4000 && line <= 4520) ||
         (line >= 7000 && line <= 7150);
}

// The variables as last read (a string's change - a$, b$ every pass - moves the variables: for a moment one isn't
// found). (Not in run-ahead's snapshots: read again each sample.)
double bx = -1, by = -1, ox = -1, oy = -1;

void Sid(cellview::Obj* o) {
  o->live = false;
  zxlite::NumVar("bx", &bx);
  zxlite::NumVar("by", &by);
  zxlite::NumVar("ox", &ox);
  zxlite::NumVar("oy", &oy);
  if (!Playing()) return;
  const int x = int(bx), y = int(by), px = int(ox), py = int(oy);
  if (x < 0 || x > 31 || y < 0 || y > 21) return;
  o->live = true;
  o->kind = 1;
  o->x = o->hx = x;
  o->y = o->hy = y;
  o->always = true;
  o->Add(0, 0, kSid);
  if ((px != x || py != y) && px >= 0 && px <= 31 && py >= 0 && py <= 21) o->Add(px - x, py - y, kSid);   // (the old
  o->draw_ch = kSid;                                                                  // cell, until line 500 erases it)
}

// The llama's two frames (lines 1900 / 1920: frame A printed at xx, frame B at xx + 1), their non-blank cells.
struct Cell { int8_t dx, dy; uint8_t ch; };
std::vector<Cell> Frame(const char* const rows[6]) {
  std::vector<Cell> v;
  for (int r = 0; r < 6; ++r)
    for (int c = 0; rows[r][c]; ++c)
      if (rows[r][c] != ' ') v.push_back({int8_t(c), int8_t(r), uint8_t(rows[r][c])});
  return v;
}
const char* const kRowsA[6] = {"    ab", "    cd", " efgh", " ijkl", " mnop", " qrst"};
const char* const kRowsB[6] = {"    uv", "    wx", " yggz+", " -{}:", " `~*=[", " ]|(),"};
const std::vector<Cell>& FrameOf(int f) {
  static const std::vector<Cell> a = Frame(kRowsA), b = Frame(kRowsB);
  return f ? b : a;
}
// shown: how many of frame f's cells at (x, y) show it
int Shown(int f, int x, int y) {
  int n = 0;
  for (const Cell& c : FrameOf(f)) {
    const int cx = x + c.dx, cy = y + c.dy;
    if (cx >= 0 && cx < 32 && cy >= 0 && cy < 24 && cellview::kZxScreen.shows(cy * 32 + cx, c.ch)) ++n;
  }
  return n;
}

// The last whole frame seen (f, x, y; f -1: none).
int lf = -1, lx = 0, ly = 0;

void Llama(cellview::Obj* o) {
  double xx = -1, yy = -1;
  const int line = zxlite::BasicLine();
  if (!(line >= 1500 && line <= 1930) && !(line >= 3700 && line <= 3760) && !(line >= 5500 && line <= 5550)) {
    lf = -1;
    return;
  }
  if (!zxlite::NumVar("xx", &xx) || !zxlite::NumVar("yy", &yy)) return;
  const int x = int(xx), y = int(yy);
  // a whole frame: A at xx, B at xx + 1 (printed after A), B at xx - 1 (xx stepped on, A not printed yet)
  const int cand[3][2] = {{1, x + 1}, {0, x}, {1, x - 1}};
  int f = -1, at = 0;
  for (const auto& c : cand)
    if (Shown(c[0], c[1], y) == int(FrameOf(c[0]).size())) { f = c[0], at = c[1]; break; }
  if (f >= 0) {
    lf = f, lx = at, ly = y;
  } else {   // (printing one: the last whole one drawn - unless it's gone, erased)
    if (lf < 0) return;
    int any = 0;
    for (const auto& c : cand) any += Shown(c[0], c[1], y);
    any += Shown(lf, lx, ly);
    if (any == 0) { lf = -1; return; }
  }
  o->live = true;
  o->kind = 2;
  o->x = o->hx = lx;
  o->y = o->hy = ly;
  o->always = true;
  for (const Cell& c : FrameOf(lf)) o->Add(c.dx, c.dy, c.ch);
  if (f < 0)   // (the frame being printed: its cells hidden where they show it)
    for (const auto& c : cand)
      if (!(c[0] == lf && c[1] == lx))
        for (const Cell& k : FrameOf(c[0])) o->Hide(c[1] - lx + k.dx, k.dy, k.ch);
}

void Object(int i, cellview::Obj* o) {
  if (i == 0) Sid(o);
  else Llama(o);
}

double FirstStep(int i) { return i == 0 ? 9.0 : 6.0; }   // (Sid: a pass, ~9 frames on level 1; the llama: ~6)

const cellview::Def kDef{0, 2, 0, ' ', Object, FirstStep, nullptr, 2, nullptr, false, &cellview::kZxScreen, true};

}  // namespace

CELLVIEW_DEFINE(sdfxview, kDef)
