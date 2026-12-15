// sdfx_view.cpp - the smooth look for the native Superdeflex (ZX Spectrum; cell_view.h on zxlite's screen). The game is
// all BASIC (its listing: disasm\super_deflex_zx.bas); the view reads its variables (zxlite::NumVar).
//   Sid (the ball, "O" in the game's own font, printed OVER 1 - INK 8, the cell's colour): at (by, bx); a pass of lines
//       300-700 steps him a cell (line 310), erases him at (oy, ox) (line 500) and draws him at the new cell (600) - so
//       he was off the screen a frame or two every step, a blink. A bounce off a bat moves him on again from line 960
//       (310: two cells, an L - glided straight).
// Only while play's lines run: a hit target (2000-), a lost life (5000-), a level's end and the title are as drawn.
#include <cstdint>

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

void Object(int, cellview::Obj* o) {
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

double FirstStep(int) { return 9.0; }   // (a pass: ~9 frames on level 1)

const cellview::Def kDef{0, 1, 0, ' ', Object, FirstStep, nullptr, 2, nullptr, false, &cellview::kZxScreen};

}  // namespace

CELLVIEW_DEFINE(sdfxview, kDef)
