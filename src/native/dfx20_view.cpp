// dfx20_view.cpp - the smooth look for the native Deflex V VIC-20 (cell_view.h). The game is all BASIC (its listing:
// disasm\deflex_v_vic20.bas): the view samples every 256 cycles (the cell view's default) and reads the program's
// simple variables (VARTAB $2D / $2E to ARYTAB $2F / $30, 7 bytes each). The screen: 22 x 23 at $1E00 (BASE = 7680).
//   the ball (lines 200-650): S its cell's address, character 81, moving D (+/-1, +/-22) a pass - erased (POKES,32,
//       line 200) and redrawn (POKES,81, line 230) each pass: a blink in the original. Drawn always, in its cell's
//       colour (the field's columns are coloured; the ball takes each one's).
// Only while the ball's lines run: a target hit (1000-), the score table and the questions are left as drawn.
#include <cmath>
#include <cstdint>

#include "cell_view.h"
#include "vic20lite.h"

namespace {

constexpr uint16_t kScreen = 0x1E00;
constexpr int kCols = 22, kRows = 23;
constexpr int kTracks = 1;

const uint8_t* M() { return vic20lite::Ram(); }

bool Var(char a, char b, double* out) {
  const uint8_t* m = M();
  const int from = m[0x2D] | m[0x2E] << 8, to = m[0x2F] | m[0x30] << 8;
  if (from < 0x0400 || to > 0x1DF8 || to < from) return false;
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
  if (m[0x3A] == 0xFF) return false;
  const int line = m[0x39] | m[0x3A] << 8;
  return line >= 200 && line <= 650;
}

void Object(int, cellview::Obj* o) {
  o->live = false;
  if (!Playing()) return;
  double s = 0;
  if (!Var('S', 0, &s)) return;
  const int cell = int(s) - kScreen;
  if (cell < 0 || cell >= kCols * kRows) return;
  o->live = true;
  o->kind = 1;
  o->x = o->hx = cell % kCols;
  o->y = o->hy = cell / kCols;
  o->always = true;
  o->Add(0, 0, 81);
}

// Frames a step takes: the pass's own share (the pass clock paces them, a step a pass), more across than up / down. The
// skill level is a delay in every pass (line 232, targets still: 5 turns of a FOR a level), from ~2 frames a step to 8 -
// told only "about 3" and measuring, the glides ran 3 frames and stood the rest (GitHub #12).
constexpr double kAcross = 1.66;
double WayFactor() {
  double d = 0;
  return Var('D', 0, &d) && std::fabs(d) == 1.0 ? kAcross : 1.0;
}
double KnownStep(int) { return vic20lite::PassLineFrames() * WayFactor(); }   // (0, the clock off: measured)
double FirstStep(int) {
  double df = 0, m = 0;
  return Var('D', 'F', &df) && Var('M', 0, &m) && m == 0 ? 2.5 + 0.3 * df : 3.0;
}

}  // namespace

// The ball's pace across (owner 2026-12-14: "horizontal moves much quicker than vertical ... slowing down horizontal
// would be best"): a step is a cell either way, but a VIC-20 cell shows ~1.66 times wider than tall (8 x 8 pixels,
// the NTSC pixel wide) - so a step across gets that much more time (the pass clock's share, vic20lite::SetPassStretch).
double dfx20view_PassStretch() { return Playing() ? WayFactor() : 1.0; }

namespace {

// (at quarter pixels: under a pixel a frame at the slow levels)
const cellview::Def kDef{0, kTracks, 0, 32, Object, FirstStep, KnownStep, 1, nullptr, false, nullptr, true};

}  // namespace

CELLVIEW_DEFINE(dfx20view, kDef)
