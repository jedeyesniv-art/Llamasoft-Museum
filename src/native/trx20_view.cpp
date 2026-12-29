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

// THE PAINT: the game paints the bike's cell as it steps into it - $2608, the colour put back when it leaves, is the
// painted one at once - so with the bike gliding the line ran a cell ahead of it. Remembered: the colour the cell had
// (cell_view paints it as far as the bike has come). Tracks are 7, painted ones 2.
struct Memory {
  int cell, was;
  int near[4];   // the colours round it at the last sample
} g_mem;
const int kStep[4] = {-kCols, kCols, -1, 1};
int BikeCell() { return int(M()[0x2600] | M()[0x2601] << 8) - kScreen; }
int WasColour(int cell) {
  if (cell == g_mem.cell) return g_mem.was;
  for (int k = 0; k < 4; ++k)
    if (cell == g_mem.cell + kStep[k]) return g_mem.near[k];
  return -1;   // (put somewhere else: as the game has it)
}
void Sampled() {
  const int cell = BikeCell();
  if (cell < 0 || cell >= kCells) return;
  const bool moved = cell != g_mem.cell;
  if (moved) g_mem.was = WasColour(cell), g_mem.cell = cell;
  for (int k = 0; k < 4; ++k) {
    const int c = cell + kStep[k], col = c >= 0 && c < kCells ? vic20lite::ScreenColor(c) & 15 : 7;
    if (col == 2 || col == 7) g_mem.near[k] = col;
    else if (moved) g_mem.near[k] = 7;   // (a chaser on it: its colour, not the track's)
  }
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

// CAUGHT (or a chaser eaten: $2B91): a chaser on the bike's own cell - and the game stops there, both still drawn on the way
// to it (of 104 catches, 67 with more than 8 pixels between them, then the plain screen: nothing had touched it). The
// glides go on to their ends. The cell shows one of the two: the other is drawn from the game's tables.
int Cell(int k) { return int(M()[0x2300 + 5 * k] | M()[0x2301 + 5 * k] << 8) - kScreen; }
bool Caught() {
  if (!OurScreen()) return false;
  for (int k = 1; k <= std::min<int>(kChasers, M()[0x00]); ++k)
    if (Cell(k) == BikeCell()) return true;
  return false;
}
bool Met(int k, cellview::Obj* o) {   // the bike (k = 0) or chaser k, on the cell where they met
  const uint8_t* m = M();
  const int cell = BikeCell();
  if (cell < 0 || cell >= kCells) return false;
  const uint8_t shows = m[kScreen + cell];
  uint8_t ch = m[0x2609 + (m[0x2603] & 3)];
  if (k) ch = m[0x2338 + ((m[0x2302 + 5 * k] & 3) + (m[0x03] & 4))];
  else if (std::find(m + 0x2609, m + 0x260D, shows) != m + 0x260D) ch = shows;   // (the game spins it)
  int by = k;   // the chaser whose cell it is: the track under them
  for (int j = 1; !by && j <= std::min<int>(kChasers, m[0x00]); ++j)
    if (Cell(j) == cell) by = j;
  const int under = m[0x2304 + 5 * by], col = m[0x2303 + 5 * by] & 15;
  o->live = o->always = true;
  o->kind = k ? 2 : 1;
  o->x = o->hx = cell % kCols;
  o->y = o->hy = cell / kCols;
  o->Add(0, 0, ch, under, col, (k ? m[0x20] : m[0x09]) & 15);
  if (shows != ch) o->Hide(0, 0, shows, under, col);
  return true;
}

void Object(int i, cellview::Obj* o) {
  const uint8_t* m = M();
  o->live = false;
  if (!OurScreen()) return;
  if (Caught() && (i == kPlayer || (i - kChaser + 1 <= m[0x00] && Cell(i - kChaser + 1) == BikeCell()))) {
    Met(i == kPlayer ? 0 : i - kChaser + 1, o);
    return;
  }
  if (i == kPlayer) {
    if (At(o, uint16_t(m[0x2600] | m[0x2601] << 8), m[0x2602], m[0x2608], 1)) o->was_col = WasColour(BikeCell());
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
const cellview::Def kDef{0x2250, kTracks, 1, 0x20, Object, Step, Step, 1, nullptr, true, nullptr, true, 1,
                         &g_mem, sizeof g_mem, Sampled, nullptr, nullptr, Caught};

}  // namespace

CELLVIEW_DEFINE(trx20view, kDef)
