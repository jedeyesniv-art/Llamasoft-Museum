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
  Glyph g[24];
  // drawn as this one character instead of its glyphs (-1: its glyphs), draw_dx VIC pixels right of its first cell -
  // a game whose in-between frame is a different drawing of the same thing (Abductor's half-step ship: the same ship
  // 3 pixels over, not 4), drawn the one way at the place the glide puts it
  int draw_ch = -1, draw_dx = 0;
  void Add(int dx, int dy, uint8_t ch, int under = -1, int under_col = -1) {
    if (n < 24) g[n++] = Glyph{int8_t(dx), int8_t(dy), ch, int16_t(under), int16_t(under_col)};
  }
};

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
double dfx20view_PassStretch();   // (Deflex V: a step across gets more time - dfx20_view.cpp)
