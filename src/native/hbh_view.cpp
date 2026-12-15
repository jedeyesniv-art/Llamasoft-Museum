// hbh_view.cpp - the smooth look for the native Headbangers Heaven (ZX Spectrum; cell_view.h on zxlite's screen). The
// game is BASIC (disasm\headbangers_heaven_zx.bas) and one small routine; the view reads its variables
// (zxlite::NumVar). Its screen is all "*" characters, black on black: what shows is the attributes.
//   Chico (lines 1000-1190): 3 x 3 cells at rows 16-18, columns px .. px+2 - "a" over "bcd" over "hgf" (st 2) or "a",
//       "ecf", "egi" (st 1), a money bag "+" at column px+3 while he carries one (cash); a step of a cell when the
//       game reads N / M (line 600). One track, glided.
//   The hammers: BRIGHT cells. Each pass (lines 500-700) line 510's USR moves every bright attribute down a row
//       (rows 0-20 at once; one landing on a coloured cell takes it out with it), so they fell a cell a pass in a
//       jerk. Drawn here a row higher, coming down to their cell through the pass (the glide's lag, as Chico's).
// Only while play's lines run: a head blow (4000-), a lost life (6000-), the title and the story are as drawn.
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstdlib>
#include <cstring>

#include "cell_view.h"
#include "zxlite.h"

namespace {

struct State {
  double fall_at = -1;   // the clock when the hammers last moved down (line 510's USR)
  double fall_dt = 12;   // frames between their moves (measured, a slow average)
  double lift0 = 0;      // pixels they're drawn above their cells as they move (then down to 0 over fall_dt)
  // the variables as last read (a string's change moves the variables: for a moment one isn't found)
  double px = -1, ox = -1, st = 1, cash = 0;
};
State g_h;

// Pixels the hammers show above their cells at `clock`.
double Lift(double clock) {
  if (g_h.fall_at < 0) return 0;
  return g_h.lift0 * std::clamp(1.0 - (clock - g_h.fall_at) / std::max(1.0, g_h.fall_dt), 0.0, 1.0);
}

bool InPlayLoop(int line) { return line >= 500 && line <= 700; }
bool Playing() {
  const int line = zxlite::BasicLine();
  return InPlayLoop(line) || (line >= 1000 && line <= 1190) || (line >= 2000 && line <= 2020) || line == 3500 ||
         (line >= 5000 && line <= 5030);
}

void Object(int, cellview::Obj* o) {
  // (each sample: the hammers' move - the CPU at the routine (USR "a" + 46, the UDGs' address + 46: line 510's mc))
  const uint8_t* m = zxlite::RamW();
  zxlite::SetMarkPc(uint16_t((m[23675] | m[23676] << 8) + 46));
  const double fell = zxlite::MarkTime();
  if (fell >= 0 && fell != g_h.fall_at) {
    // (from where they show now, a row up from their new cells: no jump when a move comes early or late)
    g_h.lift0 = std::min(16.0, (g_h.fall_at >= 0 ? Lift(fell) : 0.0) + 8.0);
    if (g_h.fall_at >= 0) {
      const double d = fell - g_h.fall_at;
      if (d > 2 && d < 40) g_h.fall_dt = g_h.fall_dt * 0.9 + d * 0.1;
    }
    g_h.fall_at = fell;
  }
  o->live = false;
  if (!Playing()) return;
  zxlite::NumVar("px", &g_h.px);
  zxlite::NumVar("ox", &g_h.ox);
  zxlite::NumVar("st", &g_h.st);
  zxlite::NumVar("cash", &g_h.cash);
  const int x = int(g_h.px);
  if (x < 0 || x > 29) return;
  o->live = true;
  o->kind = 1;
  o->x = o->hx = x;
  o->y = o->hy = 16;
  o->always = true;
  // (his colours: the head yellow, the body cyan, the legs magenta, the bag green - INK 6 / 5 / 3 / 4, as line 1050)
  const bool a = int(g_h.st) == 2;
  // (his cells, hidden, show the screen's "*" in black ink - as the game erases him)
  o->Add(1, 0, 'a', -1, 0, 6);
  const char* mid = a ? "bcd" : "ecf";
  const char* low = a ? "hgf" : "egi";
  for (int k = 0; k < 3; ++k) o->Add(k, 1, uint8_t(mid[k]), -1, 0, 5), o->Add(k, 2, uint8_t(low[k]), -1, 0, 3);
  if (g_h.cash > 0 && x + 3 < 32) o->Add(3, a ? 1 : 2, '+', -1, 0, 4);
  // (from line 600 to 1050 the game's Chico is still at his old cells (ox): hidden there too, either pose, the bag)
  const int old = int(g_h.ox) - x;
  if (old != 0 && std::abs(old) <= 1) {
    o->Hide(old + 1, 0, 'a', -1, 0);
    for (int k = 0; k < 3; ++k)
      for (const char* p : {"bcd", "ecf"}) o->Hide(old + k, 1, uint8_t(p[k]), -1, 0);
    for (int k = 0; k < 3; ++k)
      for (const char* p : {"hgf", "egi"}) o->Hide(old + k, 2, uint8_t(p[k]), -1, 0);
    o->Hide(old + 3, 1, '+', -1, 0);
    o->Hide(old + 3, 2, '+', -1, 0);
  }
}

double FirstStep(int) { return 11.0; }   // (a pass: ~11 frames)

// The hammers: their cells blanked, drawn a row up less the pass's share since they moved.
bool Hammer(int cell) {
  const int row = cell / 32;
  return row >= 3 && row <= 20 && (zxlite::Attr(row, cell % 32) & 0x40);
}
cellview::SwapFn g_swap = nullptr;
double g_render_clock = 0;
bool g_hammers = false;   // drawn this picture
bool SwapCell(int cell, uint8_t* ch, uint8_t* col) {
  if (g_hammers && Hammer(cell)) { *ch = 0; return true; }
  return g_swap && g_swap(cell, ch, col);
}
void Render(lr::Frame& out, cellview::SwapFn swap) {
  g_swap = swap;
  g_hammers = Playing() && g_h.fall_at >= 0;
  zxlite::RenderScreen(out, SwapCell);
  if (!g_hammers) return;
  const int lift = int(std::lround(Lift(g_render_clock)));
  for (int cell = 3 * 32; cell < 21 * 32; ++cell) {
    if (!Hammer(cell)) continue;
    uint8_t b[8];
    zxlite::CellBytes(cell / 32, cell % 32, b);
    zxlite::DrawBytes(out, (cell % 32) * 8, (cell / 32) * 8 - lift, b, zxlite::CellInk(cell));
  }
}

const cellview::Screen kScreen{cellview::kZxScreen.cols, cellview::kZxScreen.rows, cellview::kZxScreen.shows,
                               cellview::kZxScreen.color, Render, cellview::kZxScreen.draw,
                               cellview::kZxScreen.observe};
const cellview::Def kDef{0, 1, 0, '*', Object, FirstStep, nullptr, 1, nullptr, false, &kScreen};

}  // namespace

namespace hbhview {
void Install() { cellview::Install(&kDef); g_h = State{}; }
void Reset() { cellview::Reset(); g_h = State{}; }
void SetShipSteps(bool steps) { cellview::SetShipSteps(steps); }
void Snapshot(std::vector<uint8_t>& out) {
  cellview::Snapshot(out);
  const uint8_t* p = reinterpret_cast<const uint8_t*>(&g_h);
  out.insert(out.end(), p, p + sizeof g_h);
}
void Restore(const std::vector<uint8_t>& in) {
  if (in.size() < sizeof g_h) return;
  const size_t n = in.size() - sizeof g_h;
  cellview::Restore(std::vector<uint8_t>(in.begin(), in.begin() + long(n)));
  std::memcpy(&g_h, in.data() + n, sizeof g_h);
}
void Reconcile(const std::vector<uint8_t>& old_state) {
  if (old_state.size() < sizeof g_h) return;
  cellview::Reconcile(std::vector<uint8_t>(old_state.begin(), old_state.end() - long(sizeof g_h)));
}
void SetShipFrom(const std::vector<uint8_t>* state, double back) {
  if (!state || state->size() < sizeof g_h) { cellview::SetShipFrom(nullptr, back); return; }
  static std::vector<uint8_t> s;
  s.assign(state->begin(), state->end() - long(sizeof g_h));
  cellview::SetShipFrom(&s, back);
}
void Render(lr::Frame& out, double clock) {
  g_render_clock = clock;
  cellview::Render(out, clock);
}
}  // namespace hbhview
