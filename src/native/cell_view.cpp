// cell_view.cpp - see cell_view.h.
#include "cell_view.h"

#include <algorithm>
#include <cmath>
#include <cstdlib>
#include <cstring>
#include <iterator>

#include "droids.h"
#include "glide.h"
#include "vic20lite.h"

namespace cellview {
namespace {

const Def* g_d = nullptr;
constexpr int kMaxCells = 32 * 32;

struct State {
  glide::Track t[kMaxTracks];
  uint8_t kind[kMaxTracks];
  double seen = -1;            // the clock at the main loop's last pass
  double pass_dt = 0.15;       // frames a pass takes (measured)
};
State g_s;
glide::Shown g_shown[kMaxTracks];
bool g_steps = true;
State g_from;
bool g_from_on = false;
double g_from_back = 0;
double g_shown_clock = -1;
bool g_shown_last[kMaxTracks];   // drawn by us in the last picture (a one-frame blank is the game redrawing it)
bool g_swap[kMaxCells];
uint8_t g_under[kMaxCells];
int16_t g_under_col[kMaxCells];

const Screen kVicScreen{
    vic20lite::ScreenCols, vic20lite::ScreenRows,
    [](int cell, uint8_t ch) { return vic20lite::ScreenChar(cell) == ch; }, vic20lite::ScreenColor,
    vic20lite::RenderScreen, vic20lite::DrawGlyph,
    [](void (*fn)(double), uint16_t pc) { vic20lite::SetObserver(fn, pc); },
    vic20lite::Refine, vic20lite::DrawGlyphFine, vic20lite::ClipGlyphFine};
const Screen& Scr() { return g_d && g_d->screen ? *g_d->screen : kVicScreen; }
int Cols() { return std::max(1, Scr().cols()); }
int Rows() { return std::max(1, Scr().rows()); }

double FirstStep(int i) { return g_d->first_step ? g_d->first_step(i) : 2.0; }
double KnownStep(int i) { return g_d->known_step ? g_d->known_step(i) : 0.0; }

// glide::Observe, its new glide made longer by the Def's slack (the next one starts from wherever the thing shows: a
// steady rate settles at the same speed, a little further behind).
void Step1(glide::Track& t, bool live, int x, int y, double clock, int i, int unit) {
  const int cx = t.cx, cy = t.cy;
  const bool was = t.live;
  glide::Observe(t, live, x, y, clock, FirstStep(i), nullptr, unit, KnownStep(i), std::max(1, g_d->max_step));
  if (was && live && t.n > 0 && (t.cx != cx || t.cy != cy)) t.seg[t.n - 1].dur *= g_d->slack;
}

void Observe(double clock) {
  if (g_s.seen >= 0) {
    const double d = clock - g_s.seen;
    if (d > 0.001 && d < 2) g_s.pass_dt = g_s.pass_dt * 0.95 + d * 0.05;
  }
  g_s.seen = clock;
  for (int i = 0; i < g_d->tracks; ++i) {
    Obj o;
    g_d->object(i, &o);
    if (o.live && g_s.t[i].live && g_s.kind[i] != o.kind) g_s.t[i].live = false;   // (another thing in the slot)
    g_s.kind[i] = o.live ? o.kind : 0;
    int nx = 0, ny = 0;
    glide::Track& t = g_s.t[i];
    if (g_d->next && o.live && t.live && t.unit == o.unit && g_d->next(i, o, &nx, &ny)) {
      if (o.hx != t.cx || o.hy != t.cy) droids::StepCentred(t, o.hx, o.hy, nx, ny, clock);
      continue;
    }
    Step1(t, o.live, o.hx, o.hy, clock, i, o.unit);
  }
  if (g_d->sampled) g_d->sampled();
}

size_t MemorySize() { return g_d && g_d->memory ? size_t(g_d->memory_size) : 0; }

bool SwapCell(int cell, uint8_t* ch, uint8_t* col) {
  if (cell < 0 || cell >= kMaxCells || !g_swap[cell]) return false;
  *ch = g_under[cell];
  if (g_under_col[cell] >= 0) *col = uint8_t(g_under_col[cell]);
  return true;
}

}  // namespace

double PassFrames() { return g_s.pass_dt; }
double SampleClock() { return g_s.seen; }
bool DrawnAt(int i, double clock, float* x, float* y) {
  if (!g_s.t[i].live) return false;
  glide::PosAt(g_s.t[i], clock, x, y);
  return true;
}

void Install(const Def* d) {
  g_d = d;
  Reset();
  Scr().observe(Observe, d->main_loop);
}

void Reset() {
  g_s = State{};
  if (MemorySize()) std::memset(g_d->memory, 0, MemorySize());
  for (glide::Shown& s : g_shown) s = glide::Shown{};
  g_shown_clock = -1;
  std::fill(std::begin(g_shown_last), std::end(g_shown_last), false);
}

void SetShipSteps(bool steps) { g_steps = steps; }

void Snapshot(std::vector<uint8_t>& out) {
  const uint8_t* p = reinterpret_cast<const uint8_t*>(&g_s);
  out.assign(p, p + sizeof g_s);   // (the tracks, then the view's memory)
  if (MemorySize()) {
    const uint8_t* m = static_cast<const uint8_t*>(g_d->memory);
    out.insert(out.end(), m, m + MemorySize());
  }
}
void Restore(const std::vector<uint8_t>& in) {
  if (in.size() != sizeof g_s + MemorySize()) return;
  std::memcpy(&g_s, in.data(), sizeof g_s);
  if (MemorySize()) std::memcpy(g_d->memory, in.data() + sizeof g_s, MemorySize());
}

void Reconcile(const std::vector<uint8_t>& old_state) {
  if (!g_d || old_state.size() != sizeof g_s + MemorySize() || g_shown_clock < 0) return;
  static State old;
  std::memcpy(&old, old_state.data(), sizeof old);
  for (int i = 0; i < g_d->tracks; ++i)
    if (old.kind[i] == g_s.kind[i]) glide::Correct(g_shown[i], old.t[i], g_s.t[i], g_shown_clock);
}

void SetShipFrom(const std::vector<uint8_t>* state, double frames_back) {
  g_from_on = state && state->size() == sizeof g_s + MemorySize();
  if (!g_from_on) return;
  std::memcpy(&g_from, state->data(), sizeof g_from);
  g_from_back = frames_back;
}

void Render(lr::Frame& out, double clock) {
  if (!g_d) { kVicScreen.render(out, nullptr); return; }
  if (g_shown_clock >= 0)
    for (glide::Shown& s : g_shown) glide::Decay(s, clock - g_shown_clock);
  g_shown_clock = clock;
  std::fill(std::begin(g_swap), std::end(g_swap), false);
  const int cols = Cols(), rows = Rows();
  bool playing = g_d->playing ? g_d->playing() : (g_s.seen >= 0 && clock - g_s.seen < 0.5);
  const bool caught = !playing && g_d->caught && g_s.seen >= 0 && g_d->caught() &&
                      clock - g_s.seen < KnownStep(0) * g_d->slack + (g_from_on ? g_from_back : 0) + 1;
  if (caught) playing = true;
  const bool fine = g_d->fine && Scr().refine && Scr().draw_fine;
  struct Draw { int track; Obj o; bool shown; };
  static Draw draws[kMaxTracks];
  int nd = 0;
  for (int i = 0; playing && i < g_d->tracks; ++i) {
    if (!g_s.t[i].live) continue;
    Obj o;
    g_d->object(i, &o);
    if (!o.live || o.kind != g_s.kind[i] || o.n == 0) continue;
    bool in = true, shown = true, blank = true;
    for (int k = 0; k < o.n; ++k) {
      const int cx = o.x + o.g[k].dx, cy = o.y + o.g[k].dy;
      if (o.g[k].hide_only) continue;   // (not part of the thing's look)
      if (cx < 0 || cx >= cols || cy < 0 || cy >= rows) { in = false; break; }
      if (!Scr().shows(cy * cols + cx, o.g[k].ch)) shown = false;
      if (!Scr().shows(cy * cols + cx, o.g[k].under >= 0 ? uint8_t(o.g[k].under) : g_d->blank)) blank = false;
    }
    if (!in) continue;
    // (blank all over for a frame after we showed it: the game erasing it to redraw - drawn on)
    if (!shown && !(blank && g_shown_last[i]) && !o.always) continue;
    for (int k = 0; k < o.n; ++k) {
      const int cx = o.x + o.g[k].dx, cy = o.y + o.g[k].dy;
      if (cx < 0 || cx >= cols || cy < 0 || cy >= rows) continue;
      const int c = cy * cols + cx;
      if ((o.always || o.g[k].hide_only) && !Scr().shows(c, o.g[k].ch)) continue;
      g_swap[c] = true;
      g_under[c] = o.g[k].under >= 0 ? uint8_t(o.g[k].under) : g_d->blank;
      g_under_col[c] = k == 0 && fine && o.was_col >= 0 ? int16_t(o.was_col) : o.g[k].under_col;
    }
    draws[nd++] = Draw{i, o, shown};
  }
  std::fill(std::begin(g_shown_last), std::end(g_shown_last), false);
  for (int k = 0; k < nd; ++k) g_shown_last[draws[k].track] = draws[k].shown;
  Scr().render(out, SwapCell);   // (at its own size, or made finer already: the hammers of Headbanger's Heaven)
  if (fine) Scr().refine(out, 4);
  // the others first, the player's on top
  for (int pass = 0; pass < 2; ++pass)
    for (int k = 0; k < nd; ++k) {
      const Draw& d = draws[k];
      const int i = d.track;
      const bool player = i < g_d->player;
      if (player != (pass == 1)) continue;
      glide::Track t = player && g_from_on ? g_from.t[i] : g_s.t[i];
      const double at = player && g_from_on ? clock - g_from_back : clock;
      // moved since the last sample (in the pass running now): its step from that pass, on a copy
      // (run-ahead's player: once its own game, some frames back, has stopped too)
      const bool from = player && g_from_on;
      const double seen = from ? g_from.seen : g_s.seen;
      if ((!from || (caught && at - seen > 0.5)) && (d.o.hx != t.cx || d.o.hy != t.cy) &&
          std::abs(d.o.hx - t.cx) <= std::max(1, g_d->max_step) && std::abs(d.o.hy - t.cy) <= std::max(1, g_d->max_step))
        Step1(t, true, d.o.hx, d.o.hy, std::max(seen, t.last_step), i, d.o.unit);
      float x = 0, y = 0;
      if (player && g_steps && !g_d->ship_glides) {
        glide::CellAt(t, at, &x, &y);
      } else {
        glide::PosAt(t, at, &x, &y);
        if (!(player && g_from_on)) x += g_shown[i].ox, y += g_shown[i].oy;
      }
      if (d.o.placed) x = d.o.px, y = d.o.py;
      glide::LogDraw(clock, d.o.kind, i, x, y, float(d.o.hx * d.o.unit), float(d.o.hy * d.o.unit));   // (tests)
      // the glyphs where the game has them, moved by the glide's lag behind the thing's place now
      const float ox = x - float(d.o.hx * d.o.unit), oy = y - float(d.o.hy * d.o.unit);
      const int px = int(std::lround(ox)), py = int(std::lround(oy));
      if (d.o.was_col >= 0 && fine && Scr().clip_fine && d.o.g[0].under >= 0 && d.o.g[0].under_col >= 0) {
        // (the paint as far as the thing has come: its cell where the thing's own square covers it)
        const float cx = float((d.o.x + d.o.g[0].dx) * 8), cy = float((d.o.y + d.o.g[0].dy) * 8);
        const float box[4] = {std::max(cx, cx + ox), std::max(cy, cy + oy), std::min(cx, cx + ox) + 8, std::min(cy, cy + oy) + 8};
        if (box[0] < box[2] && box[1] < box[3]) {
          Scr().clip_fine(box);
          Scr().draw_fine(out, cx, cy, uint8_t(d.o.g[0].under), uint8_t(d.o.g[0].under_col));
          Scr().clip_fine(nullptr);
        }
      }
      if (d.o.draw_ch >= 0) {
        const int c0 = (d.o.y + d.o.g[0].dy) * cols + d.o.x + d.o.g[0].dx;
        const uint8_t col = d.o.col >= 0 ? uint8_t(d.o.col & 15) : uint8_t(Scr().color(c0) & 15);
        if (fine) Scr().draw_fine(out, float(d.o.x * 8 + d.o.draw_dx) + ox, float(d.o.y * 8) + oy, uint8_t(d.o.draw_ch), col);
        else Scr().draw(out, d.o.x * 8 + d.o.draw_dx + px, d.o.y * 8 + py, uint8_t(d.o.draw_ch), col);
        continue;
      }
      for (int g = 0; g < d.o.n; ++g) {
        if (d.o.g[g].hide_only) continue;
        const int cx = d.o.x + d.o.g[g].dx, cy = d.o.y + d.o.g[g].dy;
        const uint8_t col = d.o.g[g].ink >= 0 ? uint8_t(d.o.g[g].ink & 15)
                            : d.o.col >= 0    ? uint8_t(d.o.col & 15)
                                              : uint8_t(Scr().color(cy * cols + cx) & 15);
        if (fine) Scr().draw_fine(out, float(cx * 8) + ox, float(cy * 8) + oy + d.o.g[g].down, d.o.g[g].ch, col);
        else Scr().draw(out, cx * 8 + px, cy * 8 + py + int(d.o.g[g].down), d.o.g[g].ch, col);
      }
    }
  if (playing && g_d->paint) g_d->paint(out, clock);
}

}  // namespace cellview
