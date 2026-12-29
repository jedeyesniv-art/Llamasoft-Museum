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
// Only while the program runs the falling / firing lines (CURLIN $39 / $3A: 200-240, 2000-2070, 3000-3030 - and 500, 1000-1005,
// a row's end and what the rock came to: a star, and it falls on - left out, every row snapped both to their cells): hits (1010-,
// 4000-), a Panic (11000-), the title, the attack's end, the Deltoids' wave (18000-) and the game's end are left as
// drawn. Both are drawn whether the screen shows them or not: BASIC erases them some statements before it redraws them
// (a blink in the original), in their own colours.
#include <algorithm>
#include <cmath>
#include <cstdint>

#include "cell_view.h"
#include "droids.h"
#include "vic20lite.h"

namespace {

constexpr int kCols = 22, kRows = 23;
constexpr uint16_t kScreen = 0x1000;
constexpr uint16_t kPacedAt = 0x28e2;   // (line 240's "(252)")
constexpr uint8_t kPaced[] = {'(', '2', '5', '2', ')'};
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

bool LineInPlay() {
  const uint8_t* m = M();
  if (m[0x3A] == 0xFF) return false;   // (direct mode)
  const int line = m[0x39] | m[0x3A] << 8;
  return (line >= 200 && line <= 240) || line == 500 || (line >= 1000 && line <= 1005) || (line >= 2000 && line <= 2070) || (line >= 3000 && line <= 3030);
}

// (CURLIN is two bytes, and a sample may see one of them new: 230 -> 3000 reads as 184 or 3046 on the way. Out of play only
// when it stays out for a third of a frame - else both snapped to their cells now and then.)
bool Playing();

bool Cell(double addr, int* x, int* y) {
  const int cell = int(std::floor(addr)) - kScreen;
  if (cell < 0 || cell >= kCols * kRows) return false;
  *x = cell % kCols;
  *y = cell / kCols;
  return true;
}

// THE ROCK'S FALL. The game steps it a row and XX columns at a time and draws it in whole cells: straight down, a jog aside,
// straight down. Drawn along its true line instead (PC keeps the fraction of a column), at the row's even pace: the view times the
// rows (RowFrames, $FC: games8::EnhancedPatches line 240), each due as the last one ends whenever the BASIC gets to it, and the
// rock is half a row above its cell's middle as a row starts and half below as it ends.
// The missile's steps come 5-9 frames apart: measured as they go, its glides timed by them.
struct Memory {
  double step;       // frames a missile's step takes
  double step_at, in_play_at;   // the clock then
  double row_at, due;           // when the rock's row began, and when the next is due
  bool born;                    // a new rock, not stepped yet
  double pc, pm;                // as last sampled
  uint8_t rock;      // its character
  bool set;          // $FB is set
  struct Where { double at, seen, since; } where[2];   // the rock's and the missile's cells, settled
} g_mem;
// (An address is a 5-byte float, copied a byte at a time: a sample may catch half of it, a place cells away. Taken at once if
// it is a step from the last one, else when it has stood a while: a new rock, a new missile.)
double Settled(int i, double a) {
  Memory::Where& w = g_mem.where[i];
  const int now = int(std::floor(a)) - kScreen, was = int(std::floor(w.at)) - kScreen;
  const double clock = cellview::SampleClock();
  if (a != w.seen) w.seen = a, w.since = clock;
  if ((std::abs(now % kCols - was % kCols) <= 1 && std::abs(now / kCols - was / kCols) <= 1) || clock - w.since >= 0.12) w.at = a;
  return w.at;
}

double Value(char a, char b);
// The patched loop is in the program (line 240: IFPEEK(252)=0).
bool Paced() { return std::equal(kPaced, kPaced + 5, M() + kPacedAt); }
// A row's frames: the original's are ~25 at the top and 5 at the bottom with nothing in the air, 160 and 15 with a missile.
// Between the two, still quicker row by row (DL) and attack by attack - and never quicker than a turn with a missile takes.
double RowFrames() { return (16.0 + 3.0 * std::clamp(Value('D', 'L'), 0.0, 7.0)) * vic20lite::Time().Fps() / 60.3; }
void NewRow(double clock, double pc) {
  const double by = pc - g_mem.pc;
  if (std::abs(by) < 3) return;   // (the same step, seen half written and then whole)
  const bool stepped = by > 20 && by < 24;
  if (!stepped || g_mem.born || clock - g_mem.due > 30 || clock - g_mem.due < -8) g_mem.row_at = clock;
  else g_mem.row_at = g_mem.due;
  g_mem.born = !stepped;
  g_mem.due = g_mem.row_at + RowFrames();
}
bool RockAt(float* x, float* y) {
  const double pc = g_mem.where[kRock].at - kScreen;
  if (pc < 0 || pc >= kCols * kRows || g_mem.due <= g_mem.row_at) return false;
  const double row = std::floor(pc / kCols);
  const double part = g_mem.born ? 0.5   // (where its first step will start it)
                                 : std::clamp((cellview::SampleClock() - g_mem.row_at) / (g_mem.due - g_mem.row_at), -0.6, 2.5) - 0.5;
  *x = float((pc - row * kCols - 0.5 + Value('X', 'X') * part) * 8);   // (its cell: the whole column its middle is in)
  *y = float((row + part) * 8);
  return true;
}

void Object(int i, cellview::Obj* o) {
  o->live = false;
  if (!Playing()) return;
  double a = 0;
  int x = 0, y = 0;
  if (i == kRock) {
    double under = 32;
    if (!Var('P', 'C', &a) || !Cell(Settled(kRock, a), &x, &y)) return;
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
    o->placed = Paced() && RockAt(&o->px, &o->py);
    o->Add(0, 0, last, int(under) & 0xFF);
    return;
  }
  double fi = 0;
  if (!Var('F', 'I', &fi) || fi != 1 || !Var('P', 'M', &a) || !Cell(Settled(kMissile, a), &x, &y)) return;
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

bool Playing() {
  return LineInPlay() || (g_mem.in_play_at > 0 && cellview::SampleClock() - g_mem.in_play_at < 0.33);
}
double Value(char a, char b) {
  double v = 0;
  return Var(a, b, &v) ? v : 0;
}
double Step() { return g_mem.step > 0 ? g_mem.step : 5.8; }
// (a missile's glide a third longer than its step: an uneven step is no stop)
double KnownStep(int i) { return i == kRock ? 20.0 : Step() * 1.3; }

// HITS AS DRAWN (the setting "Shots hit"): the game's own test is the one cell the missile steps to, and the rock is drawn
// between its cells. Drawn on each other - 2 pixels of theirs on the same place - it is a hit: $FB set, which the
// missile's next step reads (games8::EnhancedPatches: line 3000).
constexpr int kTouch = 2;
int Touching(float rx, float ry, uint8_t rock, float mx, float my, uint8_t missile) {
  const int dx = int(std::lround(mx - rx)), dy = int(std::lround(my - ry));
  if (std::abs(dx) >= 8 || std::abs(dy) >= 8) return 0;
  int n = 0;
  for (int y = std::max(0, dy); y < std::min(8, 8 + dy); ++y) {
    const int r = M()[0x1400 + 8 * rock + y], m = M()[0x1400 + 8 * missile + y - dy];
    for (int b = r & (dx >= 0 ? m >> dx : (m << -dx) & 0xFF); b; b &= b - 1) ++n;
  }
  return n;
}

void Sampled() {
  const double clock = cellview::SampleClock();
  if (LineInPlay()) g_mem.in_play_at = clock;
  const uint8_t* m = M();
  const bool playing = Playing() && (m[0x2B] | m[0x2C] << 8) == 0x2401;   // (the game's own program)
  const bool flying = playing && Value('F', 'I') == 1;
  const double pc = g_mem.where[kRock].at, pm = flying ? g_mem.where[kMissile].at : 0;
  if (playing && pc != g_mem.pc) NewRow(clock, pc);
  // ($FC: the row's time is up - a little early, the step itself takes the BASIC a few frames)
  if (playing && Paced()) vic20lite::RamW()[0xFC] = clock >= g_mem.due - 5;
  const bool stepped = pm != g_mem.pm;
  if (stepped) {
    const double d = clock - g_mem.step_at;
    if (g_mem.pm && pm && d > 1 && d < 20) g_mem.step = Step() * 0.9 + d * 0.1;
    g_mem.step_at = clock;
  }
  if (playing) g_mem.pc = pc;
  g_mem.pm = pm;
  bool hit = g_mem.set && flying && !stepped;   // (a touch waits for the missile's next step, which reads it)
  float rx = 0, ry = 0, mx = 0, my = 0;
  if (flying && droids::g_as_drawn && RockAt(&rx, &ry) && cellview::DrawnAt(kMissile, clock, &mx, &my)) {
    const int c = int(std::floor(pc));
    const uint8_t rock = c >= kScreen && c < kScreen + kCols * kRows ? M()[c] : 0;
    if (rock >= 81 && rock <= 87) g_mem.rock = rock;
    hit |= g_mem.rock && Touching(rx, ry, g_mem.rock, mx, my, uint8_t(int(Value('M', 'G')))) >= kTouch;
  }
  // ($FB is ours only while we have it set: the program's unpacker - SYS at a line 239 - uses it)
  if (hit != g_mem.set) vic20lite::RamW()[0xFB] = g_mem.set = hit;
}

const cellview::Def kDef{0, kTracks, 0, 32, Object, KnownStep, KnownStep, 1, nullptr, false, nullptr, true, 1,   // (the rocks are slow)
                         &g_mem, sizeof g_mem, Sampled};

}  // namespace

CELLVIEW_DEFINE(rox20view, kDef)
