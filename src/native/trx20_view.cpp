// trx20_view.cpp - the smooth look for the native Traxx VIC-20 (cell_view.h; our disassembly: disasm\traxx_vic20.asm,
// NOTES.md "Native Traxx"). Its own screen: 25 x 30 at $1000 (origin 9 / 26, PAL only, as Hellgate's), the grid of
// tracks the player paints. Sampled at the main loop ($2250: seven JSRs, never waiting for the frame). Everything
// moves a cell at a time on the same beat: every $0E x $0D passes ($0F counts $0E, then $08 counts $0D - the level's).
//   the player: its cell's address $2600 / $2601, the track under it $2602 (put back as it leaves, in $2608's colour:
//       painted).
//   the chasers: slots k = 1..$00 at $2300+5k - address lo / hi, direction, the colour and track under it (+3, +4).
// Their cells show the track under them (not a blank) while they're drawn on their way.
#include <algorithm>
#include <cstdint>

#include "cell_view.h"
#include "vic20lite.h"

namespace {

constexpr int kCols = 25, kRows = 30, kCells = kCols * kRows;
constexpr uint16_t kScreen = 0x1000;
constexpr int kPlayer = 0, kChaser = 1, kChasers = 12, kTracks = kChaser + kChasers;

const uint8_t* M() { return vic20lite::Ram(); }
bool OurScreen() {   // (the title and the game: $9005 = $CD, 25 columns)
  return vic20lite::ScreenCols() == kCols && (vic20lite::Peek(0x9005) & 0xF0) == 0xC0 &&
         !(vic20lite::Peek(0x9002) & 0x80);
}

bool At(cellview::Obj* o, uint16_t addr, int under, int under_col, uint8_t kind) {
  const int cell = int(addr) - kScreen;
  if (cell < 0 || cell >= kCells) return false;
  o->live = true;
  o->kind = kind;
  o->x = o->hx = cell % kCols;
  o->y = o->hy = cell / kCols;
  o->Add(0, 0, M()[addr], under, under_col & 15);
  return true;
}

void Object(int i, cellview::Obj* o) {
  const uint8_t* m = M();
  o->live = false;
  if (!OurScreen()) return;
  if (i == kPlayer) {
    At(o, uint16_t(m[0x2600] | m[0x2601] << 8), m[0x2602], m[0x2608], 1);
    return;
  }
  const int k = i - kChaser + 1;
  if (k > m[0x00]) return;
  const uint16_t a = uint16_t(0x2300 + 5 * k);
  At(o, uint16_t(m[a] | m[a + 1] << 8), m[a + 4], m[a + 3], 2);
}

double Step(int) {
  const uint8_t* m = M();
  return std::max(1, int(m[0x0E])) * std::max(1, int(m[0x0D])) * cellview::PassFrames();
}

// (the bike glides whatever ship_motion says - owner 2026-12-23 "the player bike doesn't move smooth": as steps it stood
// four frames and jumped a cell on the fifth; and at quarter pixels: 1.6 a frame)
const cellview::Def kDef{0x2250, kTracks, 1, 0x20, Object, Step, Step, 1, nullptr, true, nullptr, true};

}  // namespace

CELLVIEW_DEFINE(trx20view, kDef)
