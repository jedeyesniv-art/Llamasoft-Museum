// cell_view.h - the smooth look for character-cell games on the native VIC-20 (vic20lite), shared: a game describes
// its moving things (each: some glyphs in neighbouring cells, and its place in whole or half cells) and this does the
// rest, as hg_view / lz20_view do for theirs - every thing sampled at each pass of the game's main loop, its steps
// turned into glides (glide.h), its cells hidden while the screen shows it as itself and its glyphs drawn at the
// glided place (offset from the cells by the glide's lag). A thing the screen doesn't show as described (exploding,
// overdrawn, mid-redraw) is left as the game drew it; nothing is drawn while the main loop isn't running.
// The game's view file (abd_view.cpp, ...) fills a Def and wraps these calls in its own namespace (the Native's).
#pragma once

#include <cstdint>
#include <vector>

#include "lr_host.h"   // lr::Frame

namespace cellview {

struct Glyph {
  int8_t dx = 0, dy = 0;   // its cell from the thing's first cell
  uint8_t ch = 0;
  int16_t under = -1;      // the character its cell shows while it's drawn elsewhere (-1: the Def's blank)
  int16_t under_col = -1;  // ... and its colour (-1: the cell's)
  int16_t ink = -1;        // drawn in this colour (-1: the Obj's col)
  float down = 0;          // drawn this many pixels lower than its cell (a frame that sits off its own step)
  bool hide_only = false;  // hidden where the screen shows it, never drawn (the thing's old cells, not yet erased)
};
struct Obj {
  bool live = false;
  uint8_t kind = 0;        // what it is (another kind in the same slot = a new thing)
  int x = 0, y = 0;        // the first cell
  int hx = 0, hy = 0;      // its place, in `unit` pixels (8: whole cells; 4: half cells)
  int unit = 8;
  // drawn even while the screen doesn't show it (a BASIC game's thing between its erase and its redraw), in this colour
  // (-1: its cell's); its cells hidden only where they show it
  bool always = false;
  int col = -1;
  int n = 0;
  static constexpr int kMaxGlyphs = 80;   // (Superdeflex's llama mid-print: its 23 cells + the next frame's to hide)
  Glyph g[kMaxGlyphs];
  // drawn as this one character instead of its glyphs (-1: its glyphs), draw_dx VIC pixels right of its first cell -
  // a game whose in-between frame is a different drawing of the same thing (Abductor's half-step ship: the same ship
  // 3 pixels over, not 4), drawn the one way at the place the glide puts it
  int draw_ch = -1, draw_dx = 0;
  // the thing paints the cell it moves into (Traxx's bike): the colour that cell had before (-1: it doesn't) - its
  // first glyph's cell keeps it, but for the part the gliding thing has reached
  int was_col = -1;
  // the game's view knows where it is between cells: drawn there (pixels), not glided from cell to cell (Rox III's rock)
  bool placed = false;
  float px = 0, py = 0;
  void Add(int dx, int dy, uint8_t ch, int under = -1, int under_col = -1, int ink = -1) {
    if (n < kMaxGlyphs) g[n++] = Glyph{int8_t(dx), int8_t(dy), ch, int16_t(under), int16_t(under_col), int16_t(ink)};
  }
  void Hide(int dx, int dy, uint8_t ch, int under = -1, int under_col = -1) {
    if (n < kMaxGlyphs) g[n++] = Glyph{int8_t(dx), int8_t(dy), ch, int16_t(under), int16_t(under_col), -1, 0, true};
  }
};

// The machine's text screen as the cell view sees it (nullptr in a Def: the VIC-20's, vic20lite). A cell's character:
// its code on the VIC-20; on the Spectrum (zxlite, a bitmap) the character whose 8 bytes the cell shows.
using SwapFn = bool (*)(int cell, uint8_t* ch, uint8_t* col);
struct Screen {
  int (*cols)();
  int (*rows)();
  bool (*shows)(int cell, uint8_t ch);                        // the cell shows character ch
  uint8_t (*color)(int cell);                                 // its colour (the machine's index)
  void (*render)(lr::Frame& out, SwapFn swap);                // the screen, some cells swapped (true: *ch / *col)
  void (*draw)(lr::Frame& out, int x, int y, uint8_t ch, uint8_t col);   // one character anywhere (set pixels)
  void (*observe)(void (*fn)(double clock), uint16_t pc);    // the sampling (pc: at that address; 0: every slice)
  void (*refine)(lr::Frame& out, int S) = nullptr;           // (Def.fine: the picture S times finer ...
  void (*draw_fine)(lr::Frame& out, float x, float y, uint8_t ch, uint8_t col) = nullptr;   // ... one character on it)
  void (*clip_fine)(const float* box) = nullptr;   // (draw_fine only inside box: x0, y0, x1, y1; nullptr: everywhere)
};
extern const Screen kZxScreen;   // (zx_screen.cpp)

struct Def {
  uint16_t main_loop;                 // sampled at each pass (the CPU reaching it)
  int tracks;                         // things (slots), at most kMaxTracks
  int player;                         // tracks [0, player): the player's (ship_motion steps; run-ahead's ship_from)
  uint8_t blank;                      // the character a hidden cell shows
  void (*object)(int i, Obj* o);      // thing i now
  double (*first_step)(int i);        // frames its step takes until measured (nullptr: 2)
  double (*known_step)(int i);        // frames its step takes, known (0 / nullptr: measured)
  int max_step;                       // units a step may move and still glide (more: placed at once)
  bool (*playing)();                  // nullptr: the main loop ran in the last half frame
  bool ship_glides = false;           // the player's thing glides whatever setting ship_motion says (Abductor's: a
                                      // step every ~3.6 frames, too coarse to keep as steps - owner 2026-12-14)
  const Screen* screen = nullptr;     // the machine's (nullptr: the VIC-20)
  bool fine = false;                  // its things drawn at quarter pixels (slow ones: whole pixels judder)
  float slack = 1;                    // each glide this much longer than its step: an uneven step is no stop
  // what the game's view remembers from sample to sample (plain data): kept in the snapshots with the tracks, so
  // run-ahead's look into the future leaves nothing behind in it; sampled() runs after each sample's object()s
  void* memory = nullptr;
  int memory_size = 0;
  void (*sampled)() = nullptr;
  // what the view draws itself, over the rest, while the main loop runs (a beam along its path: mll20_view.cpp)
  void (*paint)(lr::Frame& out, double clock) = nullptr;
  // thing i, just stepped to its cell: the cell it steps to next (true: known) - it is drawn centred on its cell, half a
  // step to it and half on (droids.h), not sliding in behind it; nullptr / false: as ever
  bool (*next)(int i, const Obj& o, int* nx, int* ny) = nullptr;
  // the game has stopped its main loop because the player's thing was caught: the glides go on to their ends, so that the
  // two are seen to meet, before the screen is the game's own again (Traxx)
  bool (*caught)() = nullptr;
};
constexpr int kMaxTracks = 96;

void Install(const Def* d);
void Reset();
void SetShipSteps(bool steps);
void Snapshot(std::vector<uint8_t>& out);
void Restore(const std::vector<uint8_t>& in);
void Reconcile(const std::vector<uint8_t>& old_state);
void SetShipFrom(const std::vector<uint8_t>* state, double frames_back);
void Render(lr::Frame& out, double clock);
double PassFrames();                  // frames a main-loop pass takes (measured)
bool DrawnAt(int i, double clock, float* x, float* y);   // where thing i is drawn (false: not in play)
double SampleClock();                 // the clock at the main loop's last pass (sampled()'s now)

}  // namespace cellview

// The games' views (same calls as gr20_view.h).
#define CELLVIEW_DECLARE(ns)                                         \
  namespace ns {                                                     \
  void Install();                                                    \
  void Reset();                                                      \
  void SetShipSteps(bool steps);                                     \
  void Snapshot(std::vector<uint8_t>& out);                          \
  void Restore(const std::vector<uint8_t>& in);                      \
  void Reconcile(const std::vector<uint8_t>& old_state);             \
  void SetShipFrom(const std::vector<uint8_t>* state, double back);  \
  void Render(lr::Frame& out, double clock);                         \
  }
#define CELLVIEW_DEFINE(ns, def)                                                                       \
  namespace ns {                                                                                       \
  void Install() { cellview::Install(&def); }                                                          \
  void Reset() { cellview::Reset(); }                                                                  \
  void SetShipSteps(bool steps) { cellview::SetShipSteps(steps); }                                     \
  void Snapshot(std::vector<uint8_t>& out) { cellview::Snapshot(out); }                                \
  void Restore(const std::vector<uint8_t>& in) { cellview::Restore(in); }                              \
  void Reconcile(const std::vector<uint8_t>& old_state) { cellview::Reconcile(old_state); }            \
  void SetShipFrom(const std::vector<uint8_t>* state, double back) { cellview::SetShipFrom(state, back); } \
  void Render(lr::Frame& out, double clock) { cellview::Render(out, clock); }                          \
  }

CELLVIEW_DECLARE(abd20view)
CELLVIEW_DECLARE(mll20view)
CELLVIEW_DECLARE(trx20view)
CELLVIEW_DECLARE(rox20view)
CELLVIEW_DECLARE(rat20view)
CELLVIEW_DECLARE(dfx20view)
CELLVIEW_DECLARE(blitz20view)
CELLVIEW_DECLARE(sdfxview)   // (the Spectrum's: zxlite)
CELLVIEW_DECLARE(hbhview)
double dfx20view_PassStretch();   // (Deflex V: a step across gets more time - dfx20_view.cpp)
