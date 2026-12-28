// rox20_view.cpp - the smooth look for the native Rox III VIC-20 (cell_view.h). The game is BASIC (its listing:
// disasm\rox_iii_vic20.bas, tools: NOTES.md "Native Rox III"): no main loop of its own to sample at, so the view samples
// every 256 cycles (the cell view's default) and reads the program's own variables - BASIC's simple variables from
// VARTAB ($2D / $2E) to ARYTAB ($2F / $30), 7 bytes each (two name bytes, a 5-byte float). The screen: 22 x 23 at $1000
// (K = 3584: 7680 - K), blank = 32.
//   the rock (lines 200-240): PC its cell's address (fractional: it falls 22 + XX a step, XX the slant), its character
//       81-87 (spinning: 81 + W1, W1 up .5 a step, wrapping), P1 the character under it (put back as it leaves: a
//       star or a space).
//   the missile (lines 2000-3030, FI = 1): PM its cell's address, MG its character (77 / 89 / 78: up-left / up /
//       up-right), moving DM (-23 / -22 / -21) a step.
// Only while the program runs the falling / firing lines (CURLIN $39 / $3A: 200-240, 2000-2070, 3000-3030): hits (1000-,
// 4000-), a Panic (11000-), the title, the attack's end, the Deltoids' wave (18000-) and the game's end are left as
// drawn. Both are drawn whether the screen shows them or not: BASIC erases them some statements before it redraws them
// (a blink in the original), in their own colours.
#include <cmath>
#include <cstdint>

#include "cell_view.h"
#include "vic20lite.h"

namespace {

constexpr int kCols = 22, kRows = 23;
constexpr uint16_t kScreen = 0x1000;
constexpr int kRock = 0, kMissile = 1, kTracks = 2;

const uint8_t* M() { return vic20lite::Ram(); }

// A simple (float) variable's value; false: none yet.
bool Var(char a, char b, double* out) {
  const uint8_t* m = M();
  const int from = m[0x2D] | m[0x2E] << 8, to = m[0x2F] | m[0x30] << 8;
  if (from < 0x0400 || to > 0x3FF8 || to < from) return false;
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

bool Playing() {
  const uint8_t* m = M();
  if (m[0x3A] == 0xFF) return false;   // (direct mode)
  const int line = m[0x39] | m[0x3A] << 8;
  return (line >= 200 && line <= 240) || (line >= 2000 && line <= 2070) || (line >= 3000 && line <= 3030);
}

bool Cell(double addr, int* x, int* y) {
  const int cell = int(std::floor(addr)) - kScreen;
  if (cell < 0 || cell >= kCols * kRows) return false;
  *x = cell % kCols;
  *y = cell / kCols;
  return true;
}

void Object(int i, cellview::Obj* o) {
  o->live = false;
  if (!Playing()) return;
  double a = 0;
  int x = 0, y = 0;
  if (i == kRock) {
    double under = 32;
    if (!Var('P', 'C', &a) || !Cell(a, &x, &y)) return;
    Var('P', '1', &under);
    // (its cell holds something else for a moment while it moves - PC changes some statements before the POKE: kept
    // live, with the last character it showed)
    static uint8_t last = 82;
    const uint8_t c = M()[kScreen + y * kCols + x];
    if (c >= 81 && c <= 87) last = c;
    o->live = true;
    o->kind = 1;
    o->x = o->hx = x;
    o->y = o->hy = y;
    double sd = 7;
    Var('S', 'D', &sd);
    o->always = true;   // (and in its colour, ABS(SD): its cell's isn't set until after the POKE)
    o->col = int(std::fabs(sd)) & 15;
    o->Add(0, 0, last, int(under) & 0xFF);
    return;
  }
  double fi = 0;
  if (!Var('F', 'I', &fi) || fi != 1 || !Var('P', 'M', &a) || !Cell(a, &x, &y)) return;
  double mg = 0;
  Var('M', 'G', &mg);
  o->live = true;
  o->kind = 2;
  o->x = o->hx = x;
  o->y = o->hy = y;
  o->always = true;
  o->col = 2;   // (red: POKE CM,2)
  o->Add(0, 0, uint8_t(int(mg) & 0xFF));
}

double FirstStep(int i) { return i == kRock ? 20.0 : 2.0; }   
// (the rock: a row every DL x 3 loops, DL falling - ~20 frames at first)

const cellview::Def kDef{0, kTracks, 0, 32, Object, FirstStep, nullptr, 1, nullptr, false, nullptr, true};   // (the rocks are slow)

}  // namespace

CELLVIEW_DEFINE(rox20view, kDef)
