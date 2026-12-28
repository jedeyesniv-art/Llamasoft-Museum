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
#include <algorithm>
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

int Line() { return M()[0x39] | M()[0x3A] << 8; }
bool InPlay(int line) {   // ($3A = $FF, direct mode: no line that high) (13000: a rat dropped, from line 690)
  return (line >= 500 && line <= 700) || (line >= 13000 && line <= 13010);
}

bool Man(uint8_t c) { return c >= 0x41 && c <= 0x6F; }

struct Memory {
  int line;            // at the last sample
  cellview::Obj last;  // his last whole drawing: shown while the game redraws him (G$ then R$, lines 604-605)
} g_mem;

// The line running. (BASIC writes its number a byte at a time: a sample between the two reads a line that never ran -
// 510 to 520 as 264 - so one out of play counts only when the sample before was out too. -1: not in play.)
int PlayLine() {
  const int line = Line();
  return InPlay(line) ? line : InPlay(g_mem.line) ? g_mem.line : -1;
}

void Object(int, cellview::Obj* o) {
  o->live = false;
  const int line = PlayLine();
  if (line < 0) return;
  double xx = 0, was = 0;
  if (!Var('X', 'X', &xx)) return;
  const int cols = vic20lite::ScreenCols(), rows = vic20lite::ScreenRows();
  if (cols != 22 || rows < kRow + kTall) return;
  // A STEP: lines 509 / 510 change XX, lines 604-605 draw him there - half a pass later (the sounds and the rats' work
  // between). Until then he is at OX, where the pass began: taken from XX at once he went back a cell and then on two.
  const bool before = line >= 502 && line <= 605 && Var('O', 'X', &was) && int(was) != int(xx);
  if (before && line >= 604) {   // (being redrawn: as last seen, what the screen has of him by now hidden)
    *o = g_mem.last;
    if (!o->live) return;
    const int n = o->n;
    for (int dy = 0; dy < kTall; ++dy)
      for (int cx = std::max(0, std::min(int(was), int(xx)) - 1); cx < std::min(cols, std::max(int(was), int(xx)) + 4); ++cx) {
        const uint8_t c = vic20lite::ScreenChar((kRow + dy) * cols + cx);
        if (!Man(c)) continue;
        bool his = false;
        for (int k = 0; k < n && !his; ++k) his = o->x + o->g[k].dx == cx && o->g[k].dy == dy && o->g[k].ch == c;
        if (!his) o->Hide(cx - o->x, dy, c);
      }
    return;
  }
  const int x0 = int(before ? was : xx) - 1;   // (R$(0, *) starts a column left of XX: SPC(XX) then a cursor right or not)
  if (x0 < -1 || x0 > cols) return;
  // his characters in the columns about him (a rat walking up to him is $70 on: not his)
  int n = 0;
  for (int dy = 0; dy < kTall; ++dy)
    for (int dx = 0; dx < 5; ++dx) {
      const int cx = x0 + dx, cy = kRow + dy;
      if (cx < 0 || cx >= cols) continue;
      const uint8_t c = vic20lite::ScreenChar(cy * cols + cx);
      if (!Man(c)) continue;
      ++n;
      o->Add(dx, dy, c, -1, -1, vic20lite::ScreenColor(cy * cols + cx) & 15);
    }
  if (n < 6) {   // (half drawn: as last seen)
    *o = g_mem.last;
    return;
  }
  o->live = true;
  o->always = true;
  o->kind = 1;
  o->x = o->hx = x0;
  o->y = o->hy = kRow;
}

void Sampled() {
  cellview::Obj o;
  Object(0, &o);
  int n = 0;
  for (int k = 0; k < o.n; ++k)   // (kept without what was only to be hidden)
    if (!o.g[k].hide_only) o.g[n++] = o.g[k];
  o.n = n;
  g_mem.last = o;
  g_mem.line = Line();
}

double FirstStep(int) { return 25.0; }   // (a pass of lines 500-700: ~25 frames, measured)

// (at quarter pixels: ~0.3 of a VIC pixel a frame)
const cellview::Def kDef{0, kTracks, 1, 32, Object, FirstStep, nullptr, 1, nullptr, true, nullptr, true, 1,
                         &g_mem, sizeof g_mem, Sampled};

}  // namespace

CELLVIEW_DEFINE(rat20view, kDef)
