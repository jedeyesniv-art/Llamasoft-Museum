// hbh_view.cpp - the smooth look for the native Headbangers Heaven (ZX Spectrum; cell_view.h on zxlite's screen). The
// game is BASIC (disasm\headbangers_heaven_zx.bas) and one small routine; the view reads its variables
// (zxlite::NumVar). Its screen is all "*" characters, black on black: what shows is the attributes.
//   Chico (lines 1000-1190): 3 x 3 cells at rows 16-18, columns px .. px+2 - "a" over "bcd" over "hgf" (st 2) or "a",
//       "ecf", "egi" (st 1), a money bag "+" at column px+3 while he carries one (cash); a step of a cell when the
//       game reads N / M (line 600). One track, glided.
//   The hammers: BRIGHT cells. Each pass (lines 500-700) line 510's USR moves every bright attribute down a row
//       (rows 0-20 at once; one landing on a coloured cell takes it out with it), so they fell a cell a pass in a
//       jerk. Drawn here a row higher, coming down to their cell through the pass (the glide's lag, as Chico's).
//   His death (6000: ten times one pose, then the other, by the same lines as his steps, st left as it was): the pose the
//       game has last drawn whole, never two halves; the hammers stay where they are.
//   The title (8030-8080): Chico glides along under the letters, and the one hammer falls (a cell a step, faster and
//       faster), its place the FOR loop's x. Everything there is BRIGHT: no hammers but that one.
// The rest (the story, a new game's and the end's pages) is as drawn.
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstdlib>
#include <cstring>

#include "cell_view.h"
#include "zxlite.h"

namespace {

constexpr uint16_t kRet = 25;   // the hammers' routine's RET, from USR "a"
constexpr int kHammerRow0 = 3, kHammerCells = 18 * 32;   // rows 3-20

struct State {
  double fall_at = -1;   // the clock when the hammers had last moved down (the end of line 510's USR)
  double fall_dt = 12;   // frames between their moves (measured, a slow average)
  double lift0 = 0;      // pixels they're drawn above their cells as they move (then down to 0 over fall_dt)
  // the variables as last read (a string's change moves the variables: for a moment one isn't found)
  double px = -1, ox = -1, st = 1, cash = 0;
  // the hammers as they were before the move going on now (their ink, 0 none), and that move's fall_at: line 510's
  // routine works up the screen for most of a frame, and a picture made meanwhile had some moved and some not
  uint8_t before[kHammerCells] = {};
  double before_at = -1;
  int from = -1;    // the line play was at last outside the subroutines (1000-1190, 2000-2020, 3500): who called them
  int pose = 1;     // the pose last drawn whole: 2 (line 1050's), 1 (line 1110's)
};
State g_h;

// Pixels the hammers show above their cells at `clock`.
double Lift(double clock) {
  if (g_h.fall_at < 0) return 0;
  return g_h.lift0 * std::clamp(1.0 - (clock - g_h.fall_at) / std::max(1.0, g_h.fall_dt), 0.0, 1.0);
}

bool Hammer(int cell) {
  const int row = cell / 32;
  return row >= kHammerRow0 && row <= 20 && (zxlite::Attr(row, cell % 32) & 0x40);
}
bool Moving() { return zxlite::BasicLine() == 510 && g_h.before_at == g_h.fall_at; }

bool InPlayLoop(int line) { return line >= 500 && line <= 700; }
bool Sub(int line) {
  return (line >= 1000 && line <= 1190) || (line >= 2000 && line <= 2020) || line == 3500 || (line >= 4000 && line <= 4080);
}
int From() {   // the line now, or the one the subroutine running was called from
  const int line = zxlite::BasicLine();
  return Sub(line) ? g_h.from : line;
}
bool Dying() { const int f = From(); return f >= 6000 && f <= 6030; }
bool Title() { const int f = From(); return f >= 8030 && f <= 8080; }
bool InPlay() {   // (his hammers fall: the title's one is a thing of its own)
  const int f = From();
  return InPlayLoop(f) || (f >= 5000 && f <= 5030) || Dying();
}
bool Playing() { return InPlay() || Title(); }

// The title's hammer: the row it is at (0: not falling).
int TitleHammer() {
  const int line = zxlite::BasicLine();
  double x = 0;
  if (line < 8070 || line > 8080 || !zxlite::NumVar("x", &x) || x < 2 || x > 15) return 0;
  return int(x);
}

void Object(int i, cellview::Obj* o) {
  if (i == 1) {
    const int row = TitleHammer();
    if (!row) return;
    o->live = true;
    o->kind = 2;
    o->x = o->hx = 26;
    o->y = o->hy = row;
    o->always = true;   // (x goes on before the line prints it)
    o->Add(0, 0, '*', ' ', -1, 4 + 8);
    o->Hide(0, -1, '*', ' ');   // (its last cell, until the line has cleared it)
    return;
  }
  const int now = zxlite::BasicLine();
  if (now >= 0 && !Sub(now)) g_h.from = now;
  if (now == 1060 || now == 1090) g_h.pose = 2;
  else if (now == 1120 || now == 1190) g_h.pose = 1;
  // (each sample: the hammers' move - the CPU at the RET of the routine (it starts at USR "a" + 46 and goes on at USR "a")
  const uint8_t* m = zxlite::RamW();
  const uint16_t udg = uint16_t(m[23675] | m[23676] << 8);
  zxlite::SetMarkPc(uint16_t(udg + kRet));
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
  if (zxlite::BasicLine() != 510) {
    for (int k = 0; k < kHammerCells; ++k) {
      const int cell = kHammerRow0 * 32 + k;
      g_h.before[k] = Hammer(cell) ? uint8_t(zxlite::CellInk(cell) | 0x80) : 0;
    }
    g_h.before_at = g_h.fall_at;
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
  const bool dying = Dying();   // (st says nothing then)
  const bool a = dying ? g_h.pose == 2 : int(g_h.st) == 2;
  const int bright = Title() ? 8 : 0;
  // (his cells, hidden, show the screen's "*" in black ink - as the game erases him)
  o->Add(1, 0, 'a', -1, 0, 6 + bright);
  const char* mid = a ? "bcd" : "ecf";
  const char* low = a ? "hgf" : "egi";
  for (int k = 0; k < 3; ++k) o->Add(k, 1, uint8_t(mid[k]), -1, 0, 5 + bright), o->Add(k, 2, uint8_t(low[k]), -1, 0, 3 + bright);
  if (g_h.cash > 0 && x + 3 < 32) o->Add(3, a ? 1 : 2, '+', -1, 0, 4);
  if (dying) {   // (the other pose, as far as the game has it: never both)
    for (int k = 0; k < 3; ++k) o->Hide(k, 1, uint8_t((a ? "ecf" : "bcd")[k]), -1, 0), o->Hide(k, 2, uint8_t((a ? "egi" : "hgf")[k]), -1, 0);
    o->Hide(3, a ? 2 : 1, '+', -1, 0);
  }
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
cellview::SwapFn g_swap = nullptr;
double g_render_clock = 0;
bool g_hammers = false;   // drawn this picture
bool SwapCell(int cell, uint8_t* ch, uint8_t* col) {
  if (g_hammers && Hammer(cell)) { *ch = 0; return true; }
  return g_swap && g_swap(cell, ch, col);
}
void Render(lr::Frame& out, cellview::SwapFn swap) {
  g_swap = swap;
  g_hammers = InPlay() && g_h.fall_at >= 0;
  zxlite::RenderScreen(out, SwapCell);
  if (!g_hammers) return;
  zxlite::Refine(out, 4);   // (0.7 of a pixel a frame: in whole ones they stood still every third)
  const float lift = float(Lift(g_render_clock));
  const bool moving = Moving();   // (until the last has moved: all where they were)
  for (int cell = kHammerRow0 * 32; cell < 21 * 32; ++cell) {
    const uint8_t was = g_h.before[cell - kHammerRow0 * 32];
    if (moving ? !was : !Hammer(cell)) continue;
    uint8_t b[8];
    zxlite::CellBytes(cell / 32, cell % 32, b);
    zxlite::DrawBytesFine(out, float((cell % 32) * 8), float((cell / 32) * 8) - lift, b, moving ? was & 0x7F : zxlite::CellInk(cell));
  }
}

const cellview::Screen kScreen{cellview::kZxScreen.cols, cellview::kZxScreen.rows, cellview::kZxScreen.shows,
                               cellview::kZxScreen.color, Render, cellview::kZxScreen.draw,
                               cellview::kZxScreen.observe, cellview::kZxScreen.refine,
                               cellview::kZxScreen.draw_fine};
const cellview::Def kDef{0, 2, 0, '*', Object, FirstStep, nullptr, 1, nullptr, false, &kScreen, true};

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
