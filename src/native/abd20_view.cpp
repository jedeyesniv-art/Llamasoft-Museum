// abd20_view.cpp - the smooth look for the native Abductor VIC-20 (cell_view.h; our disassembly: disasm\abductor_vic20.asm,
// NOTES.md "Native Abductor"). The screen: 22 x 23 at $1E00, blank = $20. Sampled at the main loop ($1108: eight JSRs and
// $1B00's two). The game never waits for the frame: everything counts passes.
//   the ship (player): row $16, column $07, half flag $09 (2: on its way right, $28 / $29 over two cells; else $24 in
//       one) - a half cell a move, every 256 passes ($0A). $08 = 2: the twin ship (more cells: taken from the screen).
//   its shots: $11 on, column $80, row $81, whole / half-up characters $82 / $83 (half a cell up every 96 passes, $13);
//       the twin ship's pair ($12): columns $84 / $85 ($9F none), row $86, $87 / $88.
//   humanoids: six slots k (row $70+2k, state $71+2k, column 4k): 0 standing ($1A), 1 carried up (an alien above
//       it), 2 falling ($1B), 3 exploding, 4 walking back down, $FF gone.
//   aliens: slots k = 1.. (column $033C+5k, row $033D+5k, state $033E+5k: 0 none) - a cell (diagonal) every 2 x $34
//       passes, their glyph from the screen (animated).
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstdlib>

#include "cell_view.h"
#include "droids.h"
#include "vic20lite.h"

namespace {

constexpr int kCols = 22, kRows = 23;
constexpr uint8_t kBlank = 0x20;
constexpr int kShip = 0, kShot = 1, kHuman = 4, kAlien = kHuman + 6, kAliens = 16, kTracks = kAlien + kAliens;

const uint8_t* M() { return vic20lite::Ram(); }
uint8_t Scr(int x, int y) { return (x < 0 || x >= kCols || y < 0 || y >= kRows) ? 0xFF : M()[0x1E00 + y * kCols + x]; }
bool Ink(uint8_t c) { return c != kBlank && c != 0xFF && c != 0x00; }

// a shot at column x, row y: half cells up (whole w: 2y; half-up h: 2y - 1)
void Shot(cellview::Obj* o, int x, int y, uint8_t w, uint8_t h) {
  if (x >= kCols || y >= kRows) return;
  const uint8_t c = Scr(x, y);
  if (c != w && c != h) return;
  o->live = true;
  o->kind = 2;
  o->unit = 4;
  o->x = x;
  o->y = y;
  o->hx = 2 * x;
  o->hy = c == w ? 2 * y : 2 * y - 1;
  o->Add(0, 0, c);
}

void Object(int i, cellview::Obj* o) {
  const uint8_t* m = M();
  o->live = false;
  if (i == kShip) {
    const int col = m[0x07], row = m[0x16];
    if (col >= kCols || row >= kRows || row < 1) return;
    const bool half = m[0x09] == 2;
    o->live = true;
    o->kind = m[0x08] == 2 ? 2 : 1;
    o->unit = 4;
    o->x = col;
    o->y = row;
    o->hx = 2 * col + (half ? 1 : 0);
    o->hy = 2 * row;
    if (m[0x08] == 2) {   // the twin ship: what the screen shows around it
      for (int dy = -1; dy <= 0; ++dy)
        for (int dx = -1; dx <= 3; ++dx)
          if (Ink(Scr(col + dx, row + dy))) o->Add(dx, dy, Scr(col + dx, row + dy));
    } else if (half) {
      o->Add(0, 0, 0x28);
      o->Add(1, 0, 0x29);
      // (the pair is the ship 3 pixels over: drawn as the whole ship half a cell over, so its glide is even)
      o->draw_ch = 0x24;
      o->draw_dx = 4;
    } else {
      o->Add(0, 0, 0x24);
    }
    return;
  }
  if (i == kShot) {
    if (m[0x11]) Shot(o, m[0x80], m[0x81], m[0x82], m[0x83]);
    return;
  }
  if (i < kHuman) {
    if (m[0x12]) Shot(o, m[i == kShot + 1 ? 0x84 : 0x85], m[0x86], m[0x87], m[0x88]);
    return;
  }
  if (i < kAlien) {
    const int k = i - kHuman;
    const int row = m[0x70 + 2 * k], st = m[0x71 + 2 * k], col = 4 * k;
    if (st == 3 || st == 0xFF || row >= kRows || row < 1) return;
    const uint8_t c = Scr(col, row);
    if (!Ink(c)) return;
    o->live = true;
    o->kind = 3;
    o->x = o->hx = col;
    o->y = o->hy = row;
    o->Add(0, 0, c);
    if (st == 1 && Ink(Scr(col, row - 1))) o->Add(0, -1, Scr(col, row - 1));   // its alien
    return;
  }
  const int k = i - kAlien + 1;
  const uint16_t a = uint16_t(0x033C + 5 * k);
  const int col = m[a], row = m[a + 1], st = m[a + 2];
  if (st == 0 || col >= kCols || row >= kRows) return;
  const uint8_t c = Scr(col, row);
  if (!Ink(c)) return;
  o->live = true;
  o->kind = 4;
  o->x = o->hx = col;
  o->y = o->hy = row;
  o->Add(0, 0, c);
}

double FirstStep(int i) {
  const double p = cellview::PassFrames();
  if (i == kShip) return 256 * p;
  if (i < kHuman) return 96 * p;
  if (i < kAlien) return 288 * p;
  return 2 * std::max<int>(1, M()[0x34]) * p;
}
double KnownStep(int i) {
  if (i >= kShot && i < kHuman) return 96 * cellview::PassFrames();
  if (i == kShip) return 256 * cellview::PassFrames();
  return 0;
}

// The aliens' next cell, as the game will work it out ($1651): along the wave's path - a byte two steps, $01 left $02 right
// $04 up $08 down, the high half on the step that makes the count 2 - or, diving (state $80), a cell down and one toward
// their humanoid's column.
bool Next(int i, const cellview::Obj& o, int* nx, int* ny) {
  if (i < kAlien) return false;
  const uint8_t* m = M();
  const uint16_t a = uint16_t(0x033C + 5 * (i - kAlien + 1));
  *nx = o.x, *ny = o.y;
  if (m[a + 2] == 0x80) {
    if (m[a + 3] == 0x22) return true;   // (exploding)
    const int to = 4 * m[a + 3];
    *nx += to > o.x ? 1 : to < o.x ? -1 : 0;
    ++*ny;
  } else {
    const uint16_t path = uint16_t(m[0x20] | m[0x21] << 8);
    const bool second = m[a + 4] == 2;
    const uint8_t b = vic20lite::Peek(uint16_t(path + uint8_t(m[a + 3] + (second ? 1 : 0))));
    const int d = second ? b & 15 : b >> 4;
    *nx += (d & 2 ? 1 : 0) - (d & 1 ? 1 : 0);
    *ny += (d & 8 ? 1 : 0) - (d & 4 ? 1 : 0);
  }
  if (*ny < 1 || *ny > 0x14) *ny = o.y;   // (round to the other end)
  return true;
}

// A shot's ink from the middle of its character: $33 / $39 (fired from half way) and the twin ship's sit to one side.
float InkX(uint8_t whole) { return whole == 0x33 ? 3.f : whole == 0x2F ? -2.5f : whole == 0x32 ? .5f : 0.f; }
constexpr float kInkY = 2;

// HITS AS DRAWN (droids.h): in the pass before the shots step ($13 runs out), an alien a shot is drawn on is put in the
// shot's column, the shot in the same cell (it is drawn up to a row and a half behind), and the game - looking at what is
// there - hits it. An alien the screen has lost for a step (another left its cell after it came) counts where the game has it.
void HitAsDrawn() {
  uint8_t* m = vic20lite::RamW();
  if (!droids::g_as_drawn || m[0x13] != 2) return;
  const double clock = cellview::SampleClock();
  for (int i = kShot; i < kHuman; ++i) {
    float sx = 0, sy = 0;
    cellview::Obj shot;
    Object(i, &shot);
    if (!shot.live || !cellview::DrawnAt(i, clock, &sx, &sy)) continue;
    sx += InkX(m[i == kShot ? 0x82 : 0x87]), sy += kInkY;
    int best = -1;
    float least = 99;
    for (int k = 1; k <= kAliens; ++k) {
      const uint8_t* a = m + 0x033C + 5 * k;
      float x = 0, y = 0;
      if (!a[2] || (a[2] == 0x80 && a[3] == 0x22) || k > m[0x23] || a[0] >= kCols || a[1] < 1 || a[1] > 0x14) continue;
      if (!cellview::DrawnAt(kAlien + k - 1, clock, &x, &y)) x = 8.f * a[0], y = 8.f * a[1];
      const float dx = std::fabs(x - sx), dy = std::fabs(y - sy);
      if (dx <= droids::kTouchX && dy <= droids::kTouchY && dx + dy < least) least = dx + dy, best = k;
    }
    if (best < 0) continue;
    uint8_t* a = m + 0x033C + 5 * best;
    if (std::abs(a[0] - shot.x) > 1 || std::abs(a[1] - shot.y) > 2) continue;
    if (Scr(a[0], a[1]) == m[0x17]) m[0x1E00 + a[1] * kCols + a[0]] = kBlank;
    m[0x1E00 + shot.y * kCols + shot.x] = kBlank;
    if (i != kShot) {   // (the other of the pair: the same row)
      const int ox = m[i == kShot + 1 ? 0x85 : 0x84];
      if (const uint8_t c = Scr(ox, shot.y); c == m[0x87] || c == m[0x88]) m[0x1E00 + shot.y * kCols + ox] = kBlank;
    }
    a[0] = uint8_t(shot.x);
    m[i == kShot ? 0x81 : 0x86] = a[1];
    m[0x1E00 + a[1] * kCols + a[0]] = m[0x17];
    return;   // (one a pass: the twin ship's pair go together)
  }
}

void Log(lr::Frame&, double clock) {   // (tests: the shots' ink and the aliens, as drawn and as the game has them)
  if (!glide::g_log) return;
  for (int i = kShot; i < kTracks; ++i) {
    float x = 0, y = 0;
    cellview::Obj o;
    Object(i, &o);
    if ((i >= kHuman && i < kAlien) || !o.live || !cellview::DrawnAt(i, clock, &x, &y)) continue;
    const bool shot = i < kHuman;
    const uint8_t* a = M() + 0x033C + 5 * (i - kAlien + 1);
    if (!shot && a[2] == 0x80 && a[3] == 0x22) continue;
    const float ix = shot ? InkX(M()[i == kShot ? 0x82 : 0x87]) : 0, iy = shot ? kInkY : 0;
    glide::LogDraw(clock, shot ? 21 : 25, i, x + ix, y + iy, float(o.hx * o.unit) + ix, float(o.hy * o.unit) + iy);
  }
}

// (the ship glides whatever ship_motion says: owner 2026-12-14 "smoother ship and enemy movement")
const cellview::Def kDef = [] {
  cellview::Def d{0x1108, kTracks, 1, kBlank, Object, FirstStep, KnownStep, 1, nullptr, true};
  d.next = Next;
  d.sampled = HitAsDrawn;
  d.paint = Log;
  return d;
}();

}  // namespace

CELLVIEW_DEFINE(abd20view, kDef)
