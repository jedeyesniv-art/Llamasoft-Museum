// blitz20_view.cpp - the smooth look for the native Blitzkrieg VIC-20 (cell_view.h). The game is all BASIC (its listing:
// disasm\blitzkrieg_vic20.bas; the program is tools/blitzkrieg_extract.py's - the tape's with a line 0): the view reads
// its simple variables (VARTAB $2D / $2E to ARYTAB $2F / $30, 7 bytes each) once a pass of lines 200-300. The screen:
// 22 x 23 at $1E00 (BA = 7680), colours at $9600 (CO).
//   the bomber (lines 200-300): characters 60 61 62 (P(1)-P(3)) at cells P+1 .. P+3, colour 5; P steps one cell a
//       pass (line 300), so past a row's end its pieces carry on at the next row's start - one track a piece, each
//       gliding a cell a pass, the one going over the edge put at its new place at once (as the game draws it).
//   the bomb (lines 1005, 2000-2020): character BO (46) at cell PB (0: none), colour 1; GOSUB 2000 twice a pass (lines
//       260 and 275) moves it a row each time - two rows a pass, glided evenly.
// Only while play's lines run: a wave's end (3000-), the crash (5000-), the questions and the title are left as drawn.
#include <cmath>
#include <cstdint>

#include "cell_view.h"
#include "vic20lite.h"

namespace {

constexpr uint16_t kScreen = 0x1E00;
constexpr int kCols = 22, kRows = 23;
constexpr int kTracks = 4;   // the bomber's three pieces, the bomb

const uint8_t* M() { return vic20lite::Ram(); }

bool Var(char a, char b, double* out) {
  const uint8_t* m = M();
  const int from = m[0x2D] | m[0x2E] << 8, to = m[0x2F] | m[0x30] << 8;
  if (from < 0x0400 || to > 0x1C00 || to < from) return false;
  for (int p = from; p + 7 <= to; p += 7) {
    if (m[p] != uint8_t(a) || m[p + 1] != uint8_t(b)) continue;
    const uint8_t* f = m + p + 2;
    if (f[0] == 0) { *out = 0; return true; }
    const double mant = double(uint32_t((f[1] | 0x80) << 24 | f[2] << 16 | f[3] << 8 | f[4])) / 4294967296.0;
    *out = std::ldexp(mant, f[0] - 128) * ((f[1] & 0x80) ? -1 : 1);
    return true;
  }
  return false;
}

int Line() { return M()[0x39] | M()[0x3A] << 8; }
bool InPlay(int line) {   // ($3A = $FF: direct mode - no line that high here)
  return (line >= 200 && line <= 300) || (line >= 1000 && line <= 2030) || line == 7000 || (line >= 9000 && line <= 9100);
}

// (BASIC writes its line number a byte at a time: a sample between the two reads a line that never ran - 250 to 260 as 4 -
// and dropped the bomber for it. Out of play is two samples running.)
struct Memory { int line; } g_mem;
void Sampled() { g_mem.line = Line(); }
bool Playing() { return InPlay(Line()) || InPlay(g_mem.line); }

bool CellOf(double addr, int* x, int* y) {
  const int cell = int(addr);
  if (cell < 0 || cell >= kCols * kRows) return false;
  *x = cell % kCols, *y = cell / kCols;
  return true;
}

void Object(int i, cellview::Obj* o) {
  o->live = false;
  if (!Playing()) return;
  double v = 0;
  int x = 0, y = 0;
  if (i < 3) {   // the bomber's piece i
    if (!Var('P', 0, &v) || !CellOf(v + 1 + i, &x, &y)) return;
    o->kind = uint8_t(1 + i);
    o->col = 5;
    o->Add(0, 0, uint8_t(60 + i));
    // where it was, until line 200 has drawn over it: P has stepped, the pieces are POKEd one by one after (the bomber
    // was a cell longer than itself for a third of every step)
    if (x > 0) o->Hide(-1, 0, uint8_t(60 + i));
    else o->Hide(kCols - 1, -1, uint8_t(60 + i));
  } else {   // the bomb
    if (!Var('P', 'B', &v) || v == 0 || !CellOf(v, &x, &y)) return;
    o->kind = 4;
    o->col = 1;
    o->Add(0, 0, 46);
  }
  o->live = true;
  o->x = o->hx = x;
  o->y = o->hy = y;
  o->always = true;
}

// (the glides learn their step's time only from steps within 2.5 times their guess: a pass is ~13 frames on the first
// wave, shorter each wave as line 270's delay shrinks; the bomb moves twice a pass)
double FirstStep(int i) { return i < 3 ? 12.0 : 6.0; }

// (no player's tracks: the bomber flies itself - the ship_motion setting, steps for a ship the stick moves, isn't
// for it)
// Drawn at quarter pixels (owner 2026-12-23 "the ship scrolling is not smooth": ~0.6 of a pixel a frame - in whole ones
// it stood still every other frame or so); its glides a quarter longer than its steps: a pass with a bomb falling takes
// longer than one without, and the bomber stopped a frame or two at each cell.
const cellview::Def kDef{0, kTracks, 0, 32, Object, FirstStep, nullptr, 2, nullptr, false, nullptr, true, 1.25f,
                         &g_mem, sizeof g_mem, Sampled};

}  // namespace

CELLVIEW_DEFINE(blitz20view, kDef)
