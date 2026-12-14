// rat20_view.cpp - the smooth look for the native Ratman VIC-20 (cell_view.h). The game is BASIC (its listing:
// disasm\ratman_vic20.bas) with machine-code helpers: no main loop of its own to sample at, so the view samples every
// 256 cycles (the cell view's default) and reads the program's own variables - BASIC's simple variables from VARTAB
// ($2D / $2E) to ARYTAB ($2F / $30), 7 bytes each (two name bytes, a 5-byte float). The screen: 22 x 28 at $1000.
//   Ratman (lines 500-700, the main loop): XX his column, printed from row 17 (P$: home and 17 downs) as R$(D, C) - a
//       block of characters 2-3 wide, 5 tall ($41-$6F: walking, the hammer, the hand of God's own are $4C-$54 too),
//       stepping a column a pass when the stick or a key says so (G$ blanks the old place first, lines 604-605). A
//       pass takes ~25 frames: the original's Ratman jumps a column at a time, a third of a second apart.
// The rats ($70-$7F) are moved by the machine code (SYS 7375: it scans the screen and moves each rat a cell): no
// table to follow them by - left as the game draws them.
#include <cmath>
#include <cstdint>

#include "cell_view.h"
#include "vic20lite.h"

namespace {

constexpr int kRow = 17, kTall = 5;
constexpr int kTracks = 1;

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

int Line() {
  const uint8_t* m = M();
  if (m[0x3A] == 0xFF) return -1;   // (direct mode)
  return m[0x39] | m[0x3A] << 8;
}

bool Playing() {
  const int line = Line();
  return (line >= 500 && line <= 700) || (line >= 13000 && line <= 13010);   // (13000: a rat dropped, from line 690)
}

bool Man(uint8_t c) { return c >= 0x41 && c <= 0x6F; }

cellview::Obj g_last;   // (his last whole drawing: kept while the game redraws him - G$ then R$, lines 604-605)

void Object(int, cellview::Obj* o) {
  o->live = false;
  if (!Playing()) {
    g_last.live = false;
    return;
  }
  double xx = 0;
  if (!Var('X', 'X', &xx)) return;
  const int cols = vic20lite::ScreenCols(), rows = vic20lite::ScreenRows();
  if (cols != 22 || rows < kRow + kTall) return;
  const int x0 = int(xx) - 1;   // (R$(0, *) starts a column left of XX: SPC(XX) then a cursor right or not)
  if (x0 < -1 || x0 > cols) return;
  // his characters in the columns about XX (a rat walking up to him is $70 on: not his)
  int n = 0;
  for (int dy = 0; dy < kTall; ++dy)
    for (int dx = 0; dx < 5; ++dx) {
      const int cx = x0 + dx, cy = kRow + dy;
      if (cx < 0 || cx >= cols) continue;
      if (Man(vic20lite::ScreenChar(cy * cols + cx))) ++n;
    }
  if (n < 6) {   // (being redrawn: as last seen - drawn only where the screen shows it so)
    *o = g_last;
    return;
  }
  o->live = true;
  o->kind = 1;
  o->x = o->hx = x0;
  o->y = o->hy = kRow;
  for (int dy = 0; dy < kTall; ++dy)
    for (int dx = 0; dx < 5; ++dx) {
      const int cx = x0 + dx, cy = kRow + dy;
      if (cx < 0 || cx >= cols) continue;
      const uint8_t c = vic20lite::ScreenChar(cy * cols + cx);
      if (Man(c)) o->Add(dx, dy, c);
    }
  g_last = *o;
}

double FirstStep(int) { return 25.0; }   // (a pass of lines 500-700: ~25 frames, measured)

const cellview::Def kDef{0, kTracks, 1, 32, Object, FirstStep, nullptr, 1, nullptr, true};

}  // namespace

CELLVIEW_DEFINE(rat20view, kDef)
