// rat20_view.cpp - the smooth look for the native Ratman VIC-20 (cell_view.h). The game is BASIC (its listing:
// disasm\ratman_vic20.bas) with machine-code helpers: no main loop of its own to sample at, so the view samples every
// 256 cycles (the cell view's default) and reads the program's own variables - BASIC's simple variables from VARTAB
// ($2D / $2E) to ARYTAB ($2F / $30), 7 bytes each (two name bytes, a 5-byte float). The screen: 22 x 28 at $1000.
//   Ratman (lines 500-700, the main loop): XX his column, printed from row 17 (P$: home and 17 downs) as R$(D, C) - a
//       block of characters 2-3 wide, 5 tall ($41-$6F: walking, the hammer, the hand of God's own are $4C-$54 too),
//       stepping a column a pass when the stick or a key says so (G$ blanks the old place first, lines 604-605). A
//       pass takes ~25 frames: the original's Ratman jumps a column at a time, a third of a second apart.
//   The rats and arrows (GitHub #13) have no table: the machine code finds them on the screen each pass and moves each a
//       cell - so does Scan(), which keeps a slot for each from sample to sample.
//       A rat (SYS 7312, lines 695 / 13000): its tail's tip $76 / $8A (by turns: it wags), $73 $75 a row below and left,
//       $72 $74 below those; down a row until the floor is under it. An arrow (SYS 7375, line 640): $71 steps down and
//       left, $70 down and right, turned round where it can't. Both routines take a frame or two over the whole screen:
//       a thing mid-move (erased, half drawn) is as last seen.
//   The hand of God (lines 8050-8060, down a row a turn): the arm's $8B from row 1, $8C under it, the fingers $8F $8E
//       under that, in columns XX / XX + 1; then up (8090-8100) with him: $8D at XX + 1, his block under it. Each turn is
//       drawn in one line and waits in the next, so the view takes it there and holds it through the drawing.
#include <algorithm>
#include <cmath>
#include <cstdint>

#include "cell_view.h"
#include "vic20lite.h"

namespace {

constexpr int kRow = 17, kTall = 5;
constexpr int kHand = 1, kFirstThing = 2, kThings = 48;   // tracks: him, the hand, the rats and arrows
constexpr int kTracks = kFirstThing + kThings;
constexpr int kCols = 22, kFloor = 22;   // (the floor's row)
enum Kind : uint8_t { kNone, kRat = 2, kArrow, kHandDown, kHandUp };
struct Thing {
  uint8_t kind = kNone, ch = 0;   // (ch: the rat's tail tip, the arrow)
  int8_t x = 0, y = 0;            // (a rat's: its tail tip's cell)
};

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
  cellview::Obj hand;  // the hand's (and his, on the way up)
  Thing things[kThings];
} g_mem;

// The line running. (BASIC writes its number a byte at a time: a sample between the two reads a line that never ran -
// 510 to 520 as 264 - so one out of play counts only when the sample before was out too. -1: not in play.)
int PlayLine() {
  const int line = Line();
  return InPlay(line) ? line : InPlay(g_mem.line) ? g_mem.line : -1;
}

uint8_t At(int x, int y) { return x >= 0 && x < kCols && y >= 1 && y < 28 ? vic20lite::ScreenChar(y * kCols + x) : 0xFF; }

bool WholeRat(int x, int y) {
  const uint8_t tip = At(x, y);
  return (tip == 0x76 || tip == 0x8A) && At(x - 1, y + 1) == 0x73 && At(x, y + 1) == 0x75 && At(x - 1, y + 2) == 0x72 &&
         At(x, y + 2) == 0x74;
}

// The rats and arrows on the screen now, each in the slot it had.
void Scan() {
  const int line = Line();
  Thing* const t = g_mem.things;
  if (!((line >= 500 && line <= 830) || (line >= 1020 && line <= 1040) || (line >= 13000 && line <= 13010)) ||
      vic20lite::ScreenCols() != kCols) {
    // (a line number half written reads as one out of play: only the second such sample counts)
    if (!(g_mem.line >= 500 && g_mem.line <= 830) && !(g_mem.line >= 1020 && g_mem.line <= 1040) &&
        !(g_mem.line >= 13000 && g_mem.line <= 13010))
      for (int i = 0; i < kThings; ++i) t[i] = Thing{};
    return;
  }
  Thing found[kThings];
  int n = 0;
  for (int y = 1; y < kFloor && n < kThings; ++y)
    for (int x = 0; x < kCols && n < kThings; ++x) {
      const uint8_t c = At(x, y);
      if (c == 0x70 || c == 0x71) found[n++] = Thing{kArrow, c, int8_t(x), int8_t(y)};
      else if (WholeRat(x, y)) found[n++] = Thing{kRat, c, int8_t(x), int8_t(y)};
    }
  // where it was, then a step on; what's left is new
  bool taken[kThings] = {}, kept[kThings] = {};
  for (int step = 0; step < 2; ++step)
    for (int i = 0; i < kThings; ++i) {
      if (t[i].kind == kNone || kept[i]) continue;
      for (int k = 0; k < n; ++k) {
        const Thing& f = found[k];
        if (taken[k] || f.kind != t[i].kind || f.y - t[i].y != step) continue;
        const int dx = f.x - t[i].x;
        if (step == 0 || f.kind == kRat ? dx != 0 : dx != 1 && dx != -1) continue;
        t[i] = f;
        taken[k] = kept[i] = true;
        break;
      }
    }
  const bool moving = line == 640 || line == 690 || line == 695 || line == 1020 || line == 1030 || line == 1040 ||
                      (line >= 13000 && line <= 13010);
  for (int i = 0; i < kThings; ++i)
    if (t[i].kind != kNone && !kept[i] && !moving) t[i] = Thing{};
  for (int k = 0, i = 0; k < n; ++k) {
    if (taken[k]) continue;
    while (i < kThings && t[i].kind != kNone) ++i;
    if (i == kThings) break;
    t[i] = found[k];
  }
}

void ThingObject(const Thing& t, cellview::Obj* o) {
  if (t.kind == kNone) return;
  o->live = o->always = true;
  o->kind = t.kind;
  o->x = o->hx = t.x;
  o->y = o->hy = t.y;
  o->Add(0, 0, t.ch);
  if (t.kind == kArrow) return;
  static const struct { int8_t dx, dy; uint8_t ch; } kBody[] = {{-1, 1, 0x73}, {0, 1, 0x75}, {-1, 2, 0x72}, {0, 2, 0x74}};
  for (const auto& b : kBody) o->Add(b.dx, b.dy, b.ch);
  if (WholeRat(t.x, t.y)) return;
  // (mid-move: what the screen has of it a row down, and its tail's other tip)
  for (const auto& b : kBody) o->Hide(b.dx, b.dy + 1, b.ch);
  for (const uint8_t tip : {uint8_t(0x76), uint8_t(0x8A)}) o->Hide(0, 1, tip), o->Hide(0, 0, tip);
}

// The hand as its waiting line shows it.
void ScanHand() {
  const int line = Line();
  cellview::Obj& h = g_mem.hand;
  if (line != 8060 && line != 8100) {
    if (line != 8050 && line != 8090) h = cellview::Obj{};
    return;
  }
  double xx = 0;
  h = cellview::Obj{};
  if (!Var('X', 'X', &xx) || vic20lite::ScreenCols() != kCols) return;
  const int x = int(xx) + 1;
  const bool down = line == 8060;
  int y = 1;
  while (y < kFloor && At(x, y) != (down ? 0x8C : 0x8D)) ++y;
  if (y == kFloor) return;
  h.live = h.always = true;
  h.kind = down ? kHandDown : kHandUp;
  h.x = h.hx = x;
  h.y = h.hy = y;
  if (down) {
    h.Add(0, 0, 0x8C);
    h.Add(-1, 1, 0x8F);
    h.Add(0, 1, 0x8E);
    if (y > 2) h.Add(0, -1, 0x8B);   // (the arm's end comes with it)
    return;
  }
  h.Add(0, 0, 0x8D, 0x8B);           // (the arm shows above it as it comes up)
  for (int dy = 1; dy <= kTall; ++dy)
    for (int dx = -2; dx <= 3; ++dx)
      if (Man(At(x + dx, y + dy))) h.Add(dx, dy, At(x + dx, y + dy));
}

void HandObject(cellview::Obj* o) {
  const int line = Line();
  *o = g_mem.hand;
  if (!o->live || (line != 8050 && line != 8090)) return;
  // the next turn being drawn: hidden until it's whole
  const int n = o->n;
  for (int dy = -1; dy <= kTall + 1; ++dy)
    for (int dx = -2; dx <= 3; ++dx) {
      const uint8_t c = At(o->x + dx, o->y + dy);
      const bool arm = c == 0x8B && dx == 0 && dy == 0;
      if (!arm && c != 0x8C && c != 0x8D && c != 0x8E && c != 0x8F && !Man(c)) continue;
      bool own = false;
      for (int k = 0; k < n && !own; ++k) own = o->g[k].dx == dx && o->g[k].dy == dy && o->g[k].ch == c;
      if (!own) o->Hide(dx, dy, c, o->kind == kHandUp && dx == 0 && dy <= 0 ? 0x8B : -1);
    }
}

void Object(int i, cellview::Obj* o) {
  o->live = false;
  if (i == kHand) return HandObject(o);
  if (i >= kFirstThing) return ThingObject(g_mem.things[i - kFirstThing], o);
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
  Scan();
  ScanHand();
  g_mem.line = Line();
}

// (a pass of lines 500-700: ~25 frames; the hand's turns ~8; the shower of rats after a wave ~3.5: measured)
double FirstStep(int i) { return i == kHand ? 8.0 : Line() >= 1020 && Line() <= 1040 ? 3.5 : 25.0; }

// (at quarter pixels: ~0.3 of a VIC pixel a frame; track 0, him, on top)
const cellview::Def kDef{0, kTracks, 1, 32, Object, FirstStep, nullptr, 1, nullptr, true, nullptr, true, 1,
                         &g_mem, sizeof g_mem, Sampled};

}  // namespace

CELLVIEW_DEFINE(rat20view, kDef)
