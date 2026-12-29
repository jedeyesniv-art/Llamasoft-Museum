// hg_view.cpp - see hg20_view.h / hg64_view.h: Hellgate on either machine (the C64's is a port of the VIC-20's code:
// the same variables and tables, the code's own tables moved - Mach below).
//
// Hellgate VIC-20 (mwenge's commented source: reference\hellgate\src\hellgate.asm, its labels used here; NOTES.md
// "Native Hellgate"). The screen: VIC-20 25 columns at $1000, C64 40 at $0400; blanked with $20. Things move in half
// cells: in a cell (one glyph) or halfway to the next (two glyphs across the two cells).
//   laserheads: bottom (a12, a13) $61, top (a10, a11) $64 - half (a19) right: $62 + $63 / $65 + $66; left (a16, a17)
//               $67, right (a14, a15) $6A - half (a18) down: $68 + $69 / $6B + $6C. The halves are the whole glyph
//               shifted 4 pixels: drawn as the whole glyph at the track.
//   bullets:    16 slots: live while bulletColorArray ($3FA0+i, the cells left) isn't 0; group $3FB0+i (0 up, 1 down,
//               2 right, 3 left), x $3FC0+i, y $3FD0+i, glyph c $3FF0+i, phase $3FE0+i (1: c+1 - c shifted 4 pixels
//               down / right - in the cell). Drawn as c at the track.
//   enemies:    32 slots: type f3E00+i (0 none, 1 four pieces closing in, $10 flying out: PIECES below; 7 the droids that
//               spin in one place: left as drawn; 6 the spokes, 9 the goat: below), x $3E20+i,
//               y $3E40+i; glyph g = enemyArray[type]: whole g, or a half pair (another animation frame, not a shift):
//               g+1 + g+2 across (left, right) or g+4 + g+3 down (above, below) - found on the screen by the slot's
//               cell, drawn as the pair with its midpoint at the track. The goat (9) is such a pair too, g = $AD.
//               A spoke (6) bounces round on the diagonals: a ball in one quarter of its cell with a tail through the
//               cell, two of $99-$9C a cell - the ball at the cell's near corner, then its far one, half a cell a step:
//               the ball is what is tracked, the character drawn with its ball there.
// Tracked in half cells (glide unit 4) at every pass of MainGameLoop ($1E96). The laserheads show in half-cell steps
// (ship_motion = steps, the original) or gliding; the rest glide. A thing is drawn by the view only while the screen
// shows it as itself (or blank for a moment: the game erases and redraws); nothing while the main loop isn't running.
#include "hg20_view.h"
#include "hg64_view.h"

#include <algorithm>
#include <cmath>
#include <cstdlib>
#include <cstring>
#include <iterator>

#include "droids.h"
#include "glide.h"
#include "c64lite.h"
#include "vic20lite.h"

namespace hgview {
namespace {

// The machine: its calls, the screen, and where the code's own tables are.
struct Mach {
  uint16_t main_loop, screen, colour;
  int cols, rows;
  uint16_t a1A80, a1A81, f2274, enemy_array;
  const uint8_t* (*ram)();
  uint8_t (*peek)(uint16_t);
  void (*render)(lr::Frame&, bool (*)(int, uint8_t*, uint8_t*));
  void (*glyph)(lr::Frame&, int, int, uint8_t, uint8_t);
  void (*set_observer)(void (*)(double), uint16_t);
  uint8_t* (*ram_w)();
};
const Mach kVic{0x1E96, 0x1000, 0x9400, 25, 20, 0x1A80, 0x1A81, 0x2274, 0x23EB, vic20lite::Ram, vic20lite::Peek,
                [](lr::Frame& o, bool (*f)(int, uint8_t*, uint8_t*)) { vic20lite::RenderScreen(o, f); },
                vic20lite::DrawGlyph, vic20lite::SetObserver, vic20lite::RamW};
const Mach kC64{0x548A, 0x0400, 0xD800, 40, 25, 0x5083, 0x5084, 0x5868, 0x59DF, c64lite::Ram, c64lite::Peek,
                [](lr::Frame& o, bool (*f)(int, uint8_t*, uint8_t*)) { c64lite::RenderScreen(o, f); },
                c64lite::DrawGlyph, c64lite::SetObserver, c64lite::RamW};
const Mach* g_m = &kVic;

constexpr int kMaxCells = 40 * 25;
constexpr uint8_t kBlank = 0x20;

constexpr int kGuns = 4, kBullets = 16, kEnemies = 32;
constexpr int kFirstBullet = kGuns, kFirstEnemy = kGuns + kBullets, kTracks = kFirstEnemy + kEnemies;

struct State {
  glide::Track t[kTracks];
  uint8_t glyph[kTracks];      // the thing's glyph (whole; enemies: g) when sampled
  double seen = -1;            // the clock at the main loop's last pass
  double pass_dt = 0.0295;     // frames a pass takes (measured)
  glide::Track piece[kEnemies];      // an explosion's four pieces: how far out (x, half cells)
  uint8_t piece_on[kEnemies];        // ... which of them the screen shows
  uint8_t piece_col[kEnemies][4];    // ... their colours
  uint8_t piece_x[kEnemies], piece_y[kEnemies];   // the cell they are round
};
State g_s;
glide::Shown g_shown[kTracks];
bool g_steps = true;
State g_from;
bool g_from_on = false;
double g_from_back = 0;
double g_shown_clock = -1;
bool g_seen_self[kTracks];

// A thing now. form: 0 whole (glyph at the cell), 1 shifted half (glyph+1 at the cell, or a laserhead's pair from it),
// 2 enemy pair across (g+1 at cell, g+2 right), 3 enemy pair down (g+4 at cell, g+3 below), kSpokeForm + 0..3 a spoke's.
constexpr uint8_t kSpoke = 0x99, kGoat = 0xAD;
constexpr int kSpokeForm = 4;
// $99-$9C: the quarter of the cell the spoke has come to, and the character with its ball there. The game has $9B and $9C
// the wrong way round: on the way down-right and up-left its ball jumps on three quarters and back one, every step.
constexpr struct { int x, y; uint8_t ch; } kBall[4] = {{0, 1, 0x99}, {1, 0, 0x9A}, {0, 0, 0x9C}, {1, 1, 0x9B}};
struct Obj {
  bool live = false;
  uint8_t glyph = 0;
  int form = 0;
  int x = 0, y = 0;       // the (first) cell
  int hx = 0, hy = 0;     // the place in half cells
  int ax = 0, ay = 0;     // a laserhead's half: its second cell's direction
};

uint8_t Scr(int x, int y) {
  if (x < 0 || x >= g_m->cols || y < 0 || y >= g_m->rows) return 0xFF;
  return g_m->ram()[g_m->screen + y * g_m->cols + x];
}
uint8_t Col(int x, int y) { return g_m->peek(uint16_t(g_m->colour + y * g_m->cols + x)) & 15; }

Obj Gun(int i) {
  const uint8_t* m = g_m->ram();
  static const struct { uint16_t x, y, half; uint8_t whole; int ax, ay; } g[kGuns] = {
      {0x12, 0x13, 0x19, 0x61, 1, 0}, {0x10, 0x11, 0x19, 0x64, 1, 0},
      {0x16, 0x17, 0x18, 0x67, 0, 1}, {0x14, 0x15, 0x18, 0x6A, 0, 1}};
  Obj o;
  o.x = m[g[i].x];
  o.y = m[g[i].y];
  if (o.x >= g_m->cols || o.y >= g_m->rows) return o;
  const bool half = m[g[i].half] != 0;
  o.live = true;
  o.glyph = g[i].whole;
  o.form = half ? 1 : 0;
  o.ax = g[i].ax;
  o.ay = g[i].ay;
  o.hx = 2 * o.x + (half ? o.ax : 0);
  o.hy = 2 * o.y + (half ? o.ay : 0);
  return o;
}

Obj Bullet(int k) {
  const uint8_t* m = g_m->ram();
  Obj o;
  if (!m[0x3FA0 + k]) return o;
  const uint8_t grp = m[0x3FB0 + k];
  if (grp > 3) return o;
  o.x = m[0x3FC0 + k];
  o.y = m[0x3FD0 + k];
  if (o.x >= g_m->cols || o.y >= g_m->rows) return o;
  const int ph = m[0x3FE0 + k] & 1;
  o.live = true;
  o.glyph = m[0x3FF0 + k];
  o.form = ph;
  const bool vertical = grp < 2;
  o.ax = vertical ? 0 : 1;
  o.ay = vertical ? 1 : 0;
  o.hx = 2 * o.x + (vertical ? 0 : ph);
  o.hy = 2 * o.y + (vertical ? ph : 0);
  return o;
}

// enemyArray[type] (its glyph); 0: not one that moves about (1 exploding; 7, $10).
uint8_t EnemyGlyph(uint8_t type) {
  if (type == 6) return kSpoke;
  if (type == 9) return kGoat;
  if (type < 2 || type >= 12 || type == 7) return 0;
  return g_m->ram()[g_m->enemy_array + type];
}

// An enemy, placed by what the screen shows round its cell (whole there, or a pair through it).
Obj Enemy(int k) {
  const uint8_t* m = g_m->ram();
  Obj o;
  const uint8_t g = EnemyGlyph(m[0x3E00 + k]);
  if (!g) return o;
  const int x = m[0x3E20 + k], y = m[0x3E40 + k];
  if (x >= g_m->cols || y >= g_m->rows) return o;
  o.glyph = g;
  if (g == kSpoke) {
    const int f = Scr(x, y) - kSpoke;
    o.live = f >= 0 && f < 4;
    const auto& b = kBall[o.live ? f : 0];
    o.x = x, o.y = y, o.form = o.live ? kSpokeForm + f : -1, o.hx = 2 * x + b.x, o.hy = 2 * y + b.y;
    return o;
  }
  if (Scr(x, y) == g) {
    o.live = true;
    o.x = x, o.y = y, o.form = 0, o.hx = 2 * x, o.hy = 2 * y;
    return o;
  }
  for (int cx = x - 1; cx <= x; ++cx)
    if (Scr(cx, y) == g + 1 && Scr(cx + 1, y) == g + 2) {
      o.live = true;
      o.x = cx, o.y = y, o.form = 2, o.hx = 2 * cx + 1, o.hy = 2 * y;
      return o;
    }
  for (int cy = y - 1; cy <= y; ++cy)
    if (Scr(x, cy) == g + 4 && Scr(x, cy + 1) == g + 3) {
      o.live = true;
      o.x = x, o.y = cy, o.form = 3, o.hx = 2 * x, o.hy = 2 * cy + 1;
      return o;
    }
  // blank where it was (the game erasing, then redrawing it): the cell, as a whole one (the view decides)
  o.x = x, o.y = y, o.form = -1, o.hx = 2 * x, o.hy = 2 * y;
  return o;
}

Obj ObjAt(int i) {
  if (i < kGuns) return Gun(i);
  if (i < kFirstEnemy) return Bullet(i - kFirstBullet);
  return Enemy(i - kFirstEnemy);
}

double FirstStep(int i) {
  const uint8_t* m = g_m->ram();
  if (i < kGuns) return 2;
  if (i < kFirstEnemy) return std::max<int>(1, m[g_m->a1A80]) * g_s.pass_dt;
  const uint8_t type = m[0x3E00 + i - kFirstEnemy];
  return std::max<int>(1, m[g_m->f2274 + std::min<int>(type, 18)]) * std::max<int>(1, m[g_m->a1A81]) * g_s.pass_dt * 2;
}

// A bullet's ink from the middle of its character: 4 pixels long at the near end, and to one side if its laserhead was half
// way ($77 left, $73 low). A spoke's is its ball, a quarter of a cell.
void Ink(uint8_t c, float* x, float* y) {
  const bool vertical = c >= 0x75;
  *x = vertical ? (c >= 0x77 ? -3.5f : 0.f) : -2.f;
  *y = vertical ? -2.f : (c >= 0x73 ? 3.5f : 0.f);
}
constexpr float kSpokeInk = -2;

// HITS AS DRAWN (droids.h): in the pass the bullets step ($1D runs out), a bullet drawn on an enemy is put in that enemy's own
// cell - the only one the game looks for it in, though half way it is drawn over two - and the game's own hit follows.
void HitAsDrawn(double clock) {
  uint8_t* m = g_m->ram_w();
  if (!droids::g_as_drawn || m[0x1D] != 1) return;
  bool taken[kEnemies] = {};
  for (int b = 0; b < kBullets; ++b) {
    const Obj o = Bullet(b);
    if (!o.live || !g_s.t[kFirstBullet + b].live) continue;
    float sx = 0, sy = 0, ix = 0, iy = 0;
    glide::PosAt(g_s.t[kFirstBullet + b], clock, &sx, &sy);
    Ink(o.glyph, &ix, &iy);
    const bool vertical = o.ay != 0;
    int best = -1;
    float least = 99;
    for (int k = 0; k < kEnemies; ++k) {
      const glide::Track& t = g_s.t[kFirstEnemy + k];
      // (one the screen has lost for a step - a bullet through its other half wipes it - is still there)
      const uint8_t g = EnemyGlyph(m[0x3E00 + k]);
      if (taken[k] || !t.live || !g || g != g_s.glyph[kFirstEnemy + k] || Scr(m[0x3E20 + k], m[0x3E40 + k]) == 0xFF) continue;
      const bool spoke = g_s.glyph[kFirstEnemy + k] == kSpoke;
      float x = 0, y = 0;
      glide::PosAt(t, clock, &x, &y);
      if (spoke) x += kSpokeInk, y += kSpokeInk;
      const float dx = std::fabs(x - sx - ix), dy = std::fabs(y - sy - iy);
      const float across = spoke ? 3.f : droids::kTouchX, along = spoke ? 4.f : droids::kTouchY;
      if (dx <= (vertical ? across : along) && dy <= (vertical ? along : across) && dx + dy < least)
        least = dx + dy, best = k;
    }
    if (best < 0) continue;
    taken[best] = true;
    if (Scr(o.x, o.y) == o.glyph + o.form) m[g_m->screen + o.y * g_m->cols + o.x] = kBlank;
    uint8_t& at = m[g_m->screen + m[0x3E40 + best] * g_m->cols + m[0x3E20 + best]];
    if (at < 0x80) at = g_s.glyph[kFirstEnemy + best];
    m[0x3FC0 + b] = m[0x3E20 + best];
    m[0x3FD0 + b] = m[0x3E40 + best];
  }
}

// PIECES (an enemy coming into being, type 1, or blown up, type $10): four on the diagonals round its cell, $3EA0+i cells out,
// drawn as the first of two characters or - $3EC0+i, back half a cell toward the middle - the second. So they go half a cell a step:
// 2 x cells - half. The screen says which are there (the game draws them on blanks and on each other alone).
constexpr struct { int x, y; uint8_t ch; } kPiece[4] = {{-1, -1, 0x1B}, {1, -1, 0x1D}, {-1, 1, 0x25}, {1, 1, 0x27}};
bool IsPiece(uint8_t c) { return (c >= 0x1B && c <= 0x1E) || (c >= 0x25 && c <= 0x28); }
bool PiecesNow(int k, int* out, int* half) {
  const uint8_t* m = g_m->ram();
  const uint8_t type = m[0x3E00 + k];
  if (type != 1 && type != 0x10) return false;
  *out = m[0x3EA0 + k], *half = m[0x3EC0 + k] & 1;
  return *out < 0x20;
}
void ObservePieces(double clock) {
  const uint8_t* m = g_m->ram();
  for (int k = 0; k < kEnemies; ++k) {
    int r = 0, half = 0;
    const bool on = PiecesNow(k, &r, &half) && !(m[0x3E00 + k] == 0x10 && r == 0x10);   // ($10: hit, not begun)
    g_s.piece_on[k] = 0;
    if (g_s.piece_x[k] != m[0x3E20 + k] || g_s.piece_y[k] != m[0x3E40 + k]) g_s.piece[k].live = false;   // (another one)
    g_s.piece_x[k] = m[0x3E20 + k], g_s.piece_y[k] = m[0x3E40 + k];
    for (int p = 0; on && p < 4; ++p) {
      const int x = m[0x3E20 + k] + kPiece[p].x * r, y = m[0x3E40 + k] + kPiece[p].y * r;
      if (Scr(x, y) != kPiece[p].ch + half) continue;
      g_s.piece_on[k] |= uint8_t(1 << p);
      g_s.piece_col[k][p] = Col(x, y);
    }
    const double step = std::max<int>(1, m[g_m->f2274 + m[0x3E00 + k] % 19]) * std::max<int>(1, m[g_m->a1A81]) * g_s.pass_dt;
    glide::Observe(g_s.piece[k], on, 2 * r - half, 0, clock, step, nullptr, 4, step);
  }
}

void Observe(double clock) {
  if (g_s.seen >= 0) {
    const double d = clock - g_s.seen;
    if (d > 0.001 && d < 1) g_s.pass_dt = g_s.pass_dt * 0.95 + d * 0.05;
  }
  g_s.seen = clock;
  const uint8_t* m = g_m->ram();
  for (int i = 0; i < kTracks; ++i) {
    const Obj o = ObjAt(i);
    bool live = o.live;
    if (i >= kFirstEnemy && o.form < 0) {   // (blank: keep the track where it is; dead if it stays so)
      live = g_s.t[i].live && g_s.glyph[i] == o.glyph;
      if (live) continue;
    }
    if (live && g_s.glyph[i] != o.glyph && i >= kFirstBullet) g_s.t[i].live = false;   // (another thing in the slot)
    g_s.glyph[i] = live ? o.glyph : 0;
    const double known = i >= kFirstBullet && i < kFirstEnemy ? std::max<int>(1, m[g_m->a1A80]) * g_s.pass_dt : 0;
    glide::Observe(g_s.t[i], live, o.hx, o.hy, clock, FirstStep(i), nullptr, 4, known);
  }
  ObservePieces(clock);
  HitAsDrawn(clock);
}

bool g_swap[kMaxCells];
bool SwapCell(int cell, uint8_t* ch, uint8_t*) {
  if (cell < 0 || cell >= kMaxCells || !g_swap[cell]) return false;
  *ch = kBlank;
  return true;
}

}  // namespace

void Reset();
void Install(const Mach* m) {
  g_m = m;
  Reset();
  g_m->set_observer(Observe, g_m->main_loop);
}

void Reset() {
  g_s = State{};
  for (glide::Shown& s : g_shown) s = glide::Shown{};
  g_shown_clock = -1;
  std::fill(std::begin(g_seen_self), std::end(g_seen_self), false);
}

void SetShipSteps(bool steps) { g_steps = steps; }

void Snapshot(std::vector<uint8_t>& out) {
  const uint8_t* p = reinterpret_cast<const uint8_t*>(&g_s);
  out.assign(p, p + sizeof g_s);
}
void Restore(const std::vector<uint8_t>& in) {
  if (in.size() == sizeof g_s) std::memcpy(&g_s, in.data(), sizeof g_s);
}

void Reconcile(const std::vector<uint8_t>& old_state) {
  if (old_state.size() != sizeof g_s || g_shown_clock < 0) return;
  State old;
  std::memcpy(&old, old_state.data(), sizeof old);
  for (int i = 0; i < kTracks; ++i)
    if (old.glyph[i] == g_s.glyph[i]) glide::Correct(g_shown[i], old.t[i], g_s.t[i], g_shown_clock);
}

void SetShipFrom(const std::vector<uint8_t>* state, double frames_back) {
  g_from_on = state && state->size() == sizeof g_s;
  if (!g_from_on) return;
  std::memcpy(&g_from, state->data(), sizeof g_from);
  g_from_back = frames_back;
}

void Render(lr::Frame& out, double clock) {
  if (g_shown_clock >= 0)
    for (glide::Shown& s : g_shown) glide::Decay(s, clock - g_shown_clock);
  g_shown_clock = clock;
  std::fill(std::begin(g_swap), std::end(g_swap), false);
  struct Draw { int track; Obj o; uint8_t col, col_b; bool blank; };
  static Draw draws[kTracks];
  int nd = 0;
  const bool playing = g_s.seen >= 0 && clock - g_s.seen < 0.5;
  int blanks = 0, blank_at = -1;
  for (int i = 0; playing && i < kTracks; ++i) {
    if (!g_s.t[i].live) continue;
    Obj o = ObjAt(i);
    if (i >= kFirstEnemy && o.form < 0) o.live = false;
    // its cells now, and whether they show it
    int c0x = o.x, c0y = o.y, c1x = o.x, c1y = o.y;
    bool shown = false, blank = false;
    if (o.live && o.glyph == g_s.glyph[i]) {
      if (i < kGuns) {
        if (o.form == 1) {
          c1x += o.ax, c1y += o.ay;
          shown = Scr(c0x, c0y) == o.glyph + 1 && Scr(c1x, c1y) == o.glyph + 2;
        } else {
          shown = Scr(c0x, c0y) == o.glyph;
        }
        blank = Scr(c0x, c0y) == kBlank && Scr(c1x, c1y) == kBlank;
      } else if (i < kFirstEnemy) {
        shown = Scr(c0x, c0y) == o.glyph + o.form;
        blank = Scr(c0x, c0y) == kBlank;
      } else {
        shown = true;   // (found on the screen)
        if (o.form == 2) c1x += 1;
        if (o.form == 3) c1y += 1;
      }
    } else if (i >= kFirstEnemy && g_s.glyph[i]) {   // an enemy blank where it was
      const uint8_t* m = g_m->ram();
      const int k = i - kFirstEnemy;
      if (EnemyGlyph(m[0x3E00 + k]) == g_s.glyph[i]) {
        c0x = c1x = m[0x3E20 + k];
        c0y = c1y = m[0x3E40 + k];
        blank = Scr(c0x, c0y) == kBlank;
        o.glyph = g_s.glyph[i];
        o.form = 0;
      }
    }
    if (!shown && blank && (g_seen_self[i] && ++blanks <= 1)) {
      shown = true;
      blank_at = nd;
    } else if (!shown) {
      continue;
    }
    Draw d{i, o, Col(c0x, c0y), Col(c1x, c1y), !shown || blank};
    d.blank = blank && blank_at == nd;
    if (d.blank) {   // (drawn as it last was: whole, the screen's colour unknown - the last's)
      d.o.form = d.o.glyph == kSpoke ? kSpokeForm : 0;
    }
    g_swap[c0y * g_m->cols + c0x] = g_swap[c1y * g_m->cols + c1x] = true;
    draws[nd++] = d;
  }
  if (blanks > 1 && blank_at >= 0) {
    for (int k = blank_at; k + 1 < nd; ++k) draws[k] = draws[k + 1];
    --nd;
  }
  std::fill(std::begin(g_seen_self), std::end(g_seen_self), false);
  for (int k = 0; k < nd; ++k) g_seen_self[draws[k].track] = !draws[k].blank;
  // the pieces: their cells blanked (as sampled, and as they are now if the pass running has moved them)
  for (int k = 0; k < kEnemies; ++k) {
    int r = 0, half = 0;
    if (!playing || !g_s.piece[k].live || !g_s.piece_on[k]) continue;
    const int was = (g_s.piece[k].cx + 1) / 2, now = PiecesNow(k, &r, &half) ? r : was;
    for (int p = 0; p < 4; ++p)
      for (const int d : {was, now}) {
        const int x = g_s.piece_x[k] + kPiece[p].x * d, y = g_s.piece_y[k] + kPiece[p].y * d;
        if (IsPiece(Scr(x, y))) g_swap[y * g_m->cols + x] = true;
      }
  }
  g_m->render(out, SwapCell);
  for (int k = 0; k < kEnemies; ++k) {
    if (!playing || !g_s.piece[k].live || !g_s.piece_on[k]) continue;
    float d = 0, none = 0;
    glide::PosAt(g_s.piece[k], clock, &d, &none);
    if (glide::g_log) glide::LogDraw(clock, 7, k, d, float(g_s.piece_on[k]), float(4 * g_s.piece[k].cx), float(g_m->ram()[0x3E00 + k]));
    for (int p = 0; p < 4; ++p)
      if (g_s.piece_on[k] >> p & 1)
        g_m->glyph(out, g_s.piece_x[k] * 8 + int(std::lround(kPiece[p].x * d)), g_s.piece_y[k] * 8 + int(std::lround(kPiece[p].y * d)),
                   kPiece[p].ch, g_s.piece_col[k][p]);
  }
  // enemies, then bullets, then the laserheads on top
  for (int pass = 0; pass < 3; ++pass)
    for (int k = 0; k < nd; ++k) {
      const Draw& d = draws[k];
      const int i = d.track;
      const int group = i < kGuns ? 2 : i < kFirstEnemy ? 1 : 0;
      if (group != pass) continue;
      const bool gun = i < kGuns;
      glide::Track t = gun && g_from_on ? g_from.t[i] : g_s.t[i];
      const double at = gun && g_from_on ? clock - g_from_back : clock;
      // moved since the last sample (in the pass running now - the next sample will see it): its step from that pass
      // (on a copy: the tracks are the samples' alone)
      if (!(gun && g_from_on) && !d.blank && (d.o.hx != t.cx || d.o.hy != t.cy) && std::abs(d.o.hx - t.cx) <= 1 &&
          std::abs(d.o.hy - t.cy) <= 1)
        glide::Observe(t, true, d.o.hx, d.o.hy, std::max(g_s.seen, t.last_step), FirstStep(i), nullptr, 4);
      float x = 0, y = 0;
      if (gun && g_steps) {
        glide::CellAt(t, at, &x, &y);
      } else {
        glide::PosAt(t, at, &x, &y);
        if (!(gun && g_from_on)) x += g_shown[i].ox, y += g_shown[i].oy;
      }
      if (glide::g_log) {   // (tests: the ink's middle)
        float ix = 0, iy = 0;
        if (!gun && i < kFirstEnemy) Ink(d.o.glyph, &ix, &iy);
        else if (d.o.glyph == kSpoke) ix = iy = kSpokeInk;
        glide::LogDraw(clock, gun ? 3 : i < kFirstEnemy ? 1 : 5, i, x + ix, y + iy, float(t.cx * 4) + ix, float(t.cy * 4) + iy);
      }
      const int px = int(std::lround(x)), py = int(std::lround(y));
      const uint8_t g = d.o.glyph;
      if (d.o.form == 2) {
        g_m->glyph(out, px - 4, py, uint8_t(g + 1), d.col);
        g_m->glyph(out, px + 4, py, uint8_t(g + 2), d.col_b);
      } else if (d.o.form == 3) {
        g_m->glyph(out, px, py - 4, uint8_t(g + 4), d.col);
        g_m->glyph(out, px, py + 4, uint8_t(g + 3), d.col_b);
      } else if (d.o.form >= kSpokeForm) {
        const auto& b = kBall[d.o.form - kSpokeForm];
        g_m->glyph(out, px - 4 * b.x, py - 4 * b.y, b.ch, d.col);
      } else {
        g_m->glyph(out, px, py, g, d.col);
      }
    }
}

}  // namespace hgview

// The two machines' calls.
namespace hg20view {
void Install() { hgview::Install(&hgview::kVic); }
void Reset() { hgview::Reset(); }
void SetShipSteps(bool steps) { hgview::SetShipSteps(steps); }
void Snapshot(std::vector<uint8_t>& out) { hgview::Snapshot(out); }
void Restore(const std::vector<uint8_t>& in) { hgview::Restore(in); }
void Reconcile(const std::vector<uint8_t>& old_state) { hgview::Reconcile(old_state); }
void SetShipFrom(const std::vector<uint8_t>* state, double back) { hgview::SetShipFrom(state, back); }
void Render(lr::Frame& out, double clock) { hgview::Render(out, clock); }
}  // namespace hg20view
namespace hg64view {
void Install() { hgview::Install(&hgview::kC64); }
void Reset() { hgview::Reset(); }
void SetShipSteps(bool steps) { hgview::SetShipSteps(steps); }
void Snapshot(std::vector<uint8_t>& out) { hgview::Snapshot(out); }
void Restore(const std::vector<uint8_t>& in) { hgview::Restore(in); }
void Reconcile(const std::vector<uint8_t>& old_state) { hgview::Reconcile(old_state); }
void SetShipFrom(const std::vector<uint8_t>* state, double back) { hgview::SetShipFrom(state, back); }
void Render(lr::Frame& out, double clock) { hgview::Render(out, clock); }
}  // namespace hg64view
