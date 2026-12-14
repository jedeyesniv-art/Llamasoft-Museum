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
#include <cstdint>

#include "cell_view.h"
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

// (the ship glides whatever ship_motion says: owner 2026-12-14 "smoother ship and enemy movement")
const cellview::Def kDef{0x1108, kTracks, 1, kBlank, Object, FirstStep, KnownStep, 1, nullptr, true};

}  // namespace

CELLVIEW_DEFINE(abd20view, kDef)
