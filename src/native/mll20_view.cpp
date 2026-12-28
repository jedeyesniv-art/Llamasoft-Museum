// mll20_view.cpp - the smooth look for the native Metagalactic Llamas VIC-20 (cell_view.h; mwenge's commented source:
// reference\metallama\src\metallama.asm, its labels; NOTES.md "Native Metagalactic Llamas VIC-20"). The screen: 22 x
// 23 at $1E00, blank = character 0. Sampled at MainGameLoop ($11CA). Everything counts passes.
//   the llama (player): column $10 (currentPlayerPositionCol), facing $12 (1 right), half flag $11 (a11), rows 18-19.
//       Whole: 2 x 2 at the column, characters c..c+3 (c = 1 right, $0B left); half (a11 = 1: on its way, every 80
//       passes): 3 x 2 from the column (left) or the column - 1 (right), c..c+5 (c = 5 right, $0F left) - the
//       in-between picture, not a shift. Its place in half cells: 2 x column, or 2 x the first column + 1.
//   the barrier (player too: the stick's up / down move it a row every 32 passes): row $17 (deflexLinePos), character
//       $1B in every empty cell of it.
//   the shot: three cells, slots 1-3 (x $037F+k, y $0383+k; $0380 = $FF: none) - each a diagonal $15 / $16, the
//       trail moving up a slot each step (every 16 passes).
//   spiders: 22 slots k (column $1B7F+k, $FF none; row $1B9F+k; state $1BBF+k; frame $1BDF+k): 0 lowering on its web
//       ($1C / $1D, half a row an update: $1D at a row, then $1C at the next; its row is counted on right after $1D is
//       drawn, so $1D stands a row above it), 1 its web hit ($1C, held), 2 dropping ($1E, a row an update), 3
//       walking the floor (row 19, $28 / $29) toward the llama; $F0- exploding (left as drawn).
#include <algorithm>
#include <cstdint>
#include <cstdio>
#include <cstring>

#include "cell_view.h"
#include "glide.h"
#include "vic20lite.h"

namespace {

constexpr int kCols = 22;
constexpr int kLlama = 0, kBarrier = 1, kShot = 2, kSpider = 5, kTracks = kSpider + 22;

const uint8_t* M() { return vic20lite::Ram(); }
uint8_t Scr(int x, int y) { return (x < 0 || x >= kCols || y < 0 || y >= 23) ? 0xFF : M()[0x1E00 + y * kCols + x]; }

void Object(int i, cellview::Obj* o) {
  const uint8_t* m = M();
  o->live = false;
  if (i == kLlama) {
    const int col = m[0x10];
    const bool right = m[0x12] != 0;
    if (col > kCols) return;
    o->live = true;
    o->kind = 1;
    o->unit = 4;
    o->y = 18;
    if (m[0x11]) {
      const uint8_t c = right ? 0x05 : 0x0F;
      o->x = col - (right ? 1 : 0);
      o->hx = 2 * o->x + 1;
      for (int k = 0; k < 6; ++k) o->Add(k % 3, k / 3, uint8_t(c + k));
    } else {
      const uint8_t c = right ? 0x01 : 0x0B;
      o->x = col;
      o->hx = 2 * col;
      for (int k = 0; k < 4; ++k) o->Add(k % 2, k / 2, uint8_t(c + k));
    }
    o->hy = 2 * o->y;
    return;
  }
  if (i == kBarrier) {
    const int row = m[0x17];
    if (row >= 23) return;
    o->live = true;
    o->kind = 2;
    o->x = 0;
    o->y = row;
    o->hx = 0;
    o->hy = row;
    for (int x = 0; x < kCols; ++x)
      if (Scr(x, row) == 0x1B) o->Add(x, 0, 0x1B);
    return;
  }
  if (i < kSpider) {
    const int k = i - kShot + 1;
    const int x = m[0x037F + k], y = m[0x0383 + k];
    if (m[0x0380] == 0xFF || x >= kCols || y >= 23) return;
    o->live = true;
    o->kind = 3;
    o->x = o->hx = x;
    o->y = o->hy = y;
    const uint8_t ch = Scr(x, y);
    if (ch == 0x15 || ch == 0x16) o->Add(0, 0, ch);
    return;
  }
  const int k = i - kSpider + 1;
  const int x = m[0x1B7F + k], y = m[0x1B9F + k], st = m[0x1BBF + k];
  if (x >= kCols || y >= 23 || st >= 4) return;
  o->live = true;
  o->kind = 4;
  o->unit = 4;
  o->x = x;
  o->y = y;
  uint8_t ch = Scr(x, y);
  const bool low = st < 2 && ch != 0x1C && ch != 0x1D && y > 0 && Scr(x, y - 1) == 0x1D;   // (the lower of its two frames)
  if (low) o->y = y - 1, ch = 0x1D;
  o->hx = 2 * x;
  o->hy = 2 * o->y + (ch == 0x1D ? 1 : 0);
  if (ch != 0x1C && ch != 0x1D && ch != 0x1E && ch != 0x28 && ch != 0x29) return;
  o->Add(0, 0, ch);
  if (ch != 0x1C && ch != 0x1D) return;
  // $1D's body is 3 lines below $1C's, half a row 4: drawn one lower. The thread's last cell goes with it, so the thread
  // ends at the spider (a second one a line lower closes the line that leaves open).
  if (ch == 0x1D) o->g[0].down = 1;
  const uint8_t web = Scr(x, o->y - 1);
  if (web < 0x17 || web > 0x1A) return;
  o->Add(0, -1, web);
  if (ch == 0x1D) o->Add(0, -1, web), o->g[o->n - 1].down = 1;
}

// (tests: --enemylog) the shot's and the spiders' cells, a line each time one changes
void LogCells() {
  if (!glide::g_log) return;
  static uint8_t was[4 + 4 + 23 * 4];
  uint8_t now[sizeof was];
  const uint8_t* m = M();
  std::memcpy(now, m + 0x0380, 3), now[3] = m[0x17];
  std::memcpy(now + 4, m + 0x0384, 3), now[7] = 0;
  for (int t = 0; t < 4; ++t) std::memcpy(now + 8 + 23 * t, m + 0x1B7F + 0x20 * t, 23), now[8 + 23 * t] = 0;
  if (!std::memcmp(was, now, sizeof was)) return;
  std::memcpy(was, now, sizeof was);
  std::fprintf(glide::g_log, "C,%.3f", vic20lite::Clock());
  for (uint8_t b : now) std::fprintf(glide::g_log, ",%d", b);
  std::fprintf(glide::g_log, "\n");
}

double FirstStep(int i) {
  const double p = cellview::PassFrames();
  if (i == kLlama) return 80 * p;
  if (i == kBarrier) return 32 * p;
  if (i < kSpider) return 16 * p;
  return 2 * std::max<int>(1, M()[0x27]) * p;
}
double KnownStep(int i) {
  if (i >= kShot && i < kSpider) return 16 * cellview::PassFrames();
  if (i >= kSpider) {   // (its updates: every $27 passes)
    const uint8_t st = M()[0x1BBF + i - kSpider + 1];
    const double update = std::max<int>(1, M()[0x27]) * cellview::PassFrames();
    return st == 0 || st == 2 ? update : st == 3 ? 4 * update : 0;   // half a row; a row; walking, a cell
  }
  return 0;
}

const cellview::Def kDef{0x11CA, kTracks, 2, 0x00, Object, FirstStep, KnownStep, 2, nullptr, false, nullptr, true, 1,
                         nullptr, 0, LogCells};

}  // namespace

CELLVIEW_DEFINE(mll20view, kDef)
