// bx_view.cpp - see bx_view.h.
//
// Batalyx C64 (disasm/batalyx_decode.md). Every sub-game runs in a raster-IRQ chain, a tick a frame (PAL); the game
// picks its sub-game in selectedSubGame $40D9 (0-5). In-between pictures for each (2026-12-10; NOTES.md "Native
// Batalyx"): the view samples at the start of the sub-game's logic handler (in the IRQ) - the frame's sprites as the
// lines above that handler showed them, and its scroll as shown - and draws the moments between the game's frames
// 4 x finer (RenderScreenFine):
//  - sprites: a step seen in picture P glides from P - 1 over the frames since that sprite's last step (1 or 2: things
//    that move every tick glide straight between frames; Syncro II's spheres step X every 2nd tick). AMC II's ship's
//    Y (steps on 2 ticks of 3: its own track, 1.5 frames a step - its X glides tick by tick) and Syncro II's cursor (a
//    square every 3 ticks held) queue their steps instead, after the last one (continuous, up to half a frame behind).
//  - scrolls: AMC II's horizon (rows 1-9; up to ~45 pixels a frame) is a 40-column ring f9660 + $28 per row (screen
//    column c = ring (c - a60DD) mod 40; place 8 x a60DD + a6217, pixels moved right): drawn at the glided place
//    through c64lite's text-row hook (characters from the ring, fine X the place's low bits) plus the fine row shift
//    for the fraction. Iridis Base's landscape (rows 0-8; place a0E - 8 x a0D, a pixel every 2 frames) and Cippy's
//    corridor (place a09FD - 8 x (16 x a0CF8 + a0CF7), up to 7 a frame): the rows as shown, moved by the glided place
//    less the shown one (under 8 pixels: the gap is the columns the 38-column border hides). (Cippy's colours come
//    from a 1024-column ring too, but its paint changes during the frame - the shown rows are exact.)
//  - Syncro II's cursor (brackets of character $42 at columns 4 x col + 3 / + 7, rows 4 x row .. + 2): hidden in the
//    picture and drawn at the glided square (under the sprites).
// Hallucin-O-Bomblets: sprites only. Psychedelia: painted cell by cell, nothing to glide.
#include "bx_view.h"

#include <algorithm>
#include <cmath>
#include <cstring>

#include "c64lite.h"
#include "glide.h"

namespace bxview {
namespace {

constexpr uint16_t kSubGame = 0x40D9;
constexpr int kTopLine = 15;   // (c64lite: picture row 0's raster line)
constexpr int kScreenY = 36;   // (picture row of the screen's top)
constexpr int kFine = 4;

enum { kHB, kAMC, kIridis, kCippy, kSyncro, kPsy, kGames };

struct Cfg {
  uint16_t pc;       // the logic handler (sampled at its start)
  int sample_line;   // a line the frame's sprites showed on
  int cut_line;      // sprites shown from here down: written for the next frame already (not glided)
  int max_step;      // a jump past this: at once
};
constexpr Cfg kCfg[kGames] = {
    {0xAB82, 100, 0x200, 24},   // Hallucin-O-Bomblets: one IRQ at $E0, all logic
    {0x61ED, 0x60, 0xBC, 64},   // AMC II: the $BC handler (the camels move with the scroll: up to ~45 a frame)
    {0x454A, 0x80, 0xC0, 24},   // Iridis Base: the $C0 handler
    {0x0920, 0x80, 0xC4, 24},   // Cippy: the $C4 handler
    {0xA342, 100, 0x200, 24},   // Syncro II: one IRQ at $F0, all logic
    {0, 0, 0, 0},               // Psychedelia
};

struct Game {
  glide::Track t[8];
  float gap[8] = {};      // (queued steps: the gap they average)
  int cx[8] = {}, cy[8] = {};
  glide::Track scroll;
  int raw = 0;            // the place shown (wrapped)
  bool has_raw = false;
  int pos = 0;            // (unwrapped)
  glide::Track ship_y;    // (AMC II: the ship's Y on its own - t[0] has its X, y held at 0)
  float ship_y_gap = 1.5f;
  glide::Track cursor;    // (Syncro II: the selected square, in pixels)
  float cursor_gap = 1;
  double seen = -1;
};
struct State {
  Game g[kGames];
};
State g_s;
glide::Shown g_shown[kGames][8];
glide::Shown g_shown_y[kGames];   // (AMC II's ship's Y track)
double g_shown_clock = -1;

int SubGame() { return c64lite::Ram()[kSubGame]; }

// A step seen in picture P glides over the frames from P - 1 on, as long as the frames since its last step (at most
// 2; after a longer stop resume_dur) - from wherever the track shows then. A jump past max_step: at once.
void Step(glide::Track& t, bool live, int x, int y, int pic, int max_step, double resume_dur = 2.0) {
  if (!live) { t.live = false; return; }
  if (!t.live) {
    t = glide::Track{};
    t.live = true;
    t.unit = 1;
    t.cx = x, t.cy = y;
    t.last_step = pic;
    return;
  }
  if (x == t.cx && y == t.cy) return;
  glide::Seg sg;
  sg.t0 = pic - 1 - 1e-4;   // (glide::PosAt at a glide's very start gives its end: whole-frame clocks are asked)
  sg.ex = float(x), sg.ey = float(y);
  if (std::abs(x - t.cx) > max_step || std::abs(y - t.cy) > max_step) {
    sg.sx = sg.ex, sg.sy = sg.ey;
  } else {
    glide::PosAt(t, sg.t0, &sg.sx, &sg.sy);
    sg.dur = pic - t.last_step > 2.0 ? resume_dur : std::max(pic - t.last_step, 1.0);
  }
  glide::AddSeg(t, sg);
  t.cx = x, t.cy = y;
  t.last_step = pic;
}

// Steps at an uneven cadence: each glides over the gap its steps have lately averaged (up to max_gap frames; from
// usual_gap after a stop: AMC II's ship climbs 2 steps in 3 frames, Syncro II's cursor steps every 3 held), queued
// after the last one - continuous, up to half a frame behind. A queue more than a frame behind, a stop or a jump:
// from where it shows, over first_dur frames (or at once).
void StepQueue(glide::Track& t, float& gap_avg, bool live, int x, int y, int pic, int max_step, float max_gap,
               float usual_gap, float min_gap = 1.f, float first_dur = 1.f) {
  if (!live || !t.live || std::abs(x - t.cx) > max_step || std::abs(y - t.cy) > max_step) {
    Step(t, live, x, y, pic, max_step);
    gap_avg = usual_gap;
    return;
  }
  if (x == t.cx && y == t.cy) return;
  const double gap = pic - t.last_step;
  const double now = pic - 1 - 1e-4;
  glide::Seg sg;
  sg.ex = float(x), sg.ey = float(y);
  const glide::Seg* last = t.n ? &t.seg[t.n - 1] : nullptr;
  const double end = last ? last->t0 + last->dur : now;
  if (gap > max_gap + 1 || !last || end > now + 1.0) {
    sg.t0 = now;
    glide::PosAt(t, now, &sg.sx, &sg.sy);
    sg.dur = first_dur;
    gap_avg = usual_gap;
  } else {
    gap_avg = std::clamp(float(gap_avg * 0.6 + gap * 0.4), min_gap, max_gap);
    sg.t0 = std::max(now, end);
    if (sg.t0 > now) sg.sx = last->ex, sg.sy = last->ey;
    else glide::PosAt(t, now, &sg.sx, &sg.sy);
    sg.dur = gap_avg;
  }
  glide::AddSeg(t, sg);
  t.cx = x, t.cy = y;
  t.last_step = pic;
}

// The place shown (wrapped; modulus 0: none) and its scroll.
struct ScrollDef { int rows_lo, rows_hi, line_lo, line_hi, mod; };
constexpr ScrollDef kNoScroll{0, -1, 0, 0, 0};
ScrollDef ScrollOf(int game) {
  switch (game) {
    case kAMC: return {1, 9, 0x25, 0x84, 320};
    case kIridis: return {0, 8, 0x21, 0x80, 0};
    case kCippy: return {0, 17, 0x21, 0xC4, 8192};
    default: return kNoScroll;
  }
}
int Place(int game, const uint8_t* m) {
  switch (game) {
    case kAMC: return (m[0x60DD] % 40) * 8 + (m[0x6217] & 7);
    case kIridis: return (m[0x0E] & 7) - 8 * m[0x0D];
    case kCippy: return ((m[0x09FD] & 7) - 8 * (16 * (m[0x0CF8] & 63) + (m[0x0CF7] & 15)) + 8192 * 2) % 8192;
    default: return 0;
  }
}

void Observe(double clock) {
  const uint16_t pc = c64lite::Pc();
  const int game = SubGame();
  if (game < 0 || game >= kGames || kCfg[game].pc != pc) return;
  const Cfg& c = kCfg[game];
  Game& g = g_s.g[game];
  const int pic = int(std::floor(clock)) + 1;
  if (g.seen < 0 || clock - g.seen > 3) g = Game{};   // (back in this sub-game: from here)
  g.seen = clock;
  const int msb = c64lite::SpriteRegAt(c.sample_line, 0x10), en = c64lite::SpriteRegAt(c.sample_line, 0x15);
  for (int i = 0; i < 8; ++i) {
    const int x = c64lite::SpriteRegAt(c.sample_line, 2 * i) | ((msb >> i & 1) << 8);
    const int y = c64lite::SpriteRegAt(c.sample_line, 2 * i + 1);
    const bool live = (en >> i & 1) && y + 1 < c.cut_line;
    // AMC II's ship: X steps 4 px a tick when it turns (every tick), Y 4 px on 2 ticks of 3 (s638B; $62B1 counts the
    // 3) - one queue for both let X's every-tick steps set the pace, and Y went 4, 4, 0 in a diagonal. Each on its
    // own: X glides tick by tick, Y's steps queue a fixed 1.5 frames each (its real 2.67 px a frame); the first
    // after a stop over 2 (over 1 the queue ran dry half a frame when the next step came 2 ticks later).
    if (game == kAMC && i == 0) {
      Step(g.t[i], live, x, 0, pic, 24, 1.0);
      StepQueue(g.ship_y, g.ship_y_gap, live, 0, y, pic, 24, 1.5f, 1.5f, 1.5f, 2.f);
    } else {
      Step(g.t[i], live, x, y, pic, c.max_step);
    }
    g.cx[i] = x, g.cy[i] = y;
  }
  const ScrollDef sd = ScrollOf(game);
  if (sd.rows_hi >= sd.rows_lo) {
    const int raw = Place(game, c64lite::Ram());
    if (g.has_raw) g.pos += sd.mod ? ((raw - g.raw + sd.mod + sd.mod / 2) % sd.mod) - sd.mod / 2 : raw - g.raw;
    else g.pos = raw;
    g.raw = raw;
    g.has_raw = true;
    Step(g.scroll, true, g.pos, 0, pic, 120);
  }
  if (game == kSyncro) {
    const uint8_t* m = c64lite::Ram();
    StepQueue(g.cursor, g.cursor_gap, true, m[0xA40D] * 32, m[0xA40E] * 32, pic, 40, 3.f, 3.f);
  }
}

// --- Render's state ---------------------------------------------------------------------------------------------
int g_game = -1;          // the sub-game being drawn glided (-1: none)
float g_dx[8], g_dy[8];
bool g_ok[8];
float g_q = -1;           // the scroll's glided place (wrapped as Place)
float g_d = 0;            // (less the shown one)
int g_shown_xs = -1;      // its fine X as shown (the rows to redraw have it)
float g_cur_x = 0, g_cur_y = 0;   // Syncro II's cursor, glided (pixels)
bool g_cur_on = false;

bool FineOffset(int sprite, int line, float* dx, float* dy) {
  if (g_game < 0 || sprite < 0 || sprite > 7 || !g_ok[sprite]) return false;
  const Game& g = g_s.g[g_game];
  if (line >= kCfg[g_game].cut_line || line != g.cy[sprite] + 1) return false;
  const int x = c64lite::SpriteRegAt(line, 2 * sprite) | ((c64lite::SpriteRegAt(line, 0x10) >> sprite & 1) << 8);
  if (x != g.cx[sprite]) return false;
  *dx = g_dx[sprite];
  *dy = g_dy[sprite];
  return true;
}

int RowOf(int py) { return (py - kScreenY - ((c64lite::RowReg(py, 6) & 7) - 3)) / 8; }

bool ScrollRow(int py, int row) {
  if (g_game != kAMC || g_q < -100000) return false;
  const ScrollDef sd = ScrollOf(g_game);
  if (row < sd.rows_lo || row > sd.rows_hi) return false;
  const int line = py + kTopLine;
  return line >= sd.line_lo && line < sd.line_hi && (c64lite::RowReg(py, 0) & 7) == g_shown_xs;
}

int FloorDiv8(int v) { return v >= 0 ? v / 8 : -((-v + 7) / 8); }

bool Row(int py, int row, int* xs, uint8_t* ch, uint8_t* cl) {
  if (!ScrollRow(py, row)) return false;
  const uint8_t* m = c64lite::Ram();
  const int qi = int(std::floor(g_q));
  auto colour = [&](int col) { return c64lite::Peek(uint16_t(0xD800 + row * 40 + std::clamp(col, 0, 39))); };
  switch (g_game) {
    case kAMC: {
      const int coarse = (qi >> 3) % 40;
      *xs = qi & 7;
      for (int col = -1; col <= 40; ++col) {
        ch[col + 1] = m[0x9660 + 0x28 * (row - 1) + ((col - coarse) % 40 + 80) % 40];
        cl[col + 1] = colour(col);
      }
      return true;
    }
    default: return false;
  }
}

// AMC II: the fraction (the whole pixels are the row's). Iridis Base / Cippy (at most 7 pixels a frame): the rows as
// shown, moved by the glided place less the shown one (the gap: columns the 38-column border hides).
float Shift(int py) {
  if (g_game < 0 || g_q < -100000) return 0;
  const int line = py + kTopLine;
  const ScrollDef sd = ScrollOf(g_game);
  if (g_game != kAMC)
    return line >= sd.line_lo && line < sd.line_hi && (c64lite::RowReg(py, 0) & 7) == g_shown_xs ? g_d : 0;
  if (!ScrollRow(py, RowOf(py))) return 0;
  return g_q - std::floor(g_q);
}

// Syncro II's brackets: hidden where the game drew them, drawn at the glided square (c64lite calls `under` on the
// machine-pixel picture, before the sprites: whole pixels - plenty for a 32-pixel step).
bool HideBrackets(int cell, uint8_t* ch, uint8_t*) {
  if (!g_cur_on || *ch != 0x42 || cell >= 20 * 40 || (cell % 40) % 4 != 3) return false;
  *ch = 0x20;
  return true;
}
void DrawBrackets(lr::Frame& out) {
  if (!g_cur_on) return;
  const uint8_t* m = c64lite::Ram();
  const int c0 = m[0xA40D] * 4 + 3, r0 = m[0xA40E] * 4;
  const uint8_t col = c64lite::Peek(uint16_t(0xD800 + r0 * 40 + c0));
  for (int k = 0; k < 3; ++k) {
    c64lite::DrawGlyph(out, 3 * 8 + int(std::lround(g_cur_x)), int(std::lround(g_cur_y)) + 8 * k, 0x42, col);
    c64lite::DrawGlyph(out, 7 * 8 + int(std::lround(g_cur_x)), int(std::lround(g_cur_y)) + 8 * k, 0x42, col);
  }
}
// Syncro II's "sphere halted" flash as a throb (owner 2026-12-13; games8::EnhancedPatches keeps the game's own
// strobe black): while its counter aA8B8 runs, the picture's black - where the game painted border and background
// aA8BB, a frame on, 2-9 off, 9-40 times - glows that colour in a slow pulse (kPeriod frames: ~1.25 Hz), capped at
// kCap of the colour, fading in over kAttack frames and out over kRelease. Display state only.
struct Throb { double clock = -1, phase = 0; float env = 0; uint32_t rgb = 0; bool was = false; };
Throb g_throb;
constexpr double kPeriod = 40, kAttack = 6, kRelease = 20;
constexpr float kCap = 0.35f;
void DrawThrob(lr::Frame& out, double clock) {
  const uint8_t* m = c64lite::Ram();
  Throb& t = g_throb;
  const double dt = t.clock < 0 ? 0 : std::clamp(clock - t.clock, 0.0, 5.0);
  t.clock = clock;
  const bool patched = m[0xA8A5] == 0xA9;   // (Enhanced: the game's own flash kept black)
  const bool active = patched && SubGame() == kSyncro && m[0xA8B8] != 0;
  if (active) {
    if (!t.was && t.env <= 0) t.phase = 0;
    t.rgb = c64lite::kPalette[m[0xA8BB] & 15];
    t.env = float(std::min(1.0, t.env + dt / kAttack));
  } else {
    t.env = float(std::max(0.0, t.env - dt / kRelease));
  }
  t.was = active;
  if (t.env <= 0 || !patched || SubGame() != kSyncro) return;
  t.phase += dt * 2 * 3.14159265358979 / kPeriod;
  const float a = kCap * t.env * float(0.55 - 0.45 * std::cos(t.phase));
  const uint32_t r = uint32_t(float(t.rgb >> 16 & 255) * a), g = uint32_t(float(t.rgb >> 8 & 255) * a),
                 b = uint32_t(float(t.rgb & 255) * a);
  const uint32_t glow = r << 16 | g << 8 | b;
  for (uint32_t& p : out.pixels)
    if ((p & 0xFFFFFF) == 0) p = (p & 0xFF000000u) | glow;
}
}  // namespace

void Install() {
  Reset();
  c64lite::SetObserver(Observe, kCfg[0].pc);
  for (int k = 1; k < kGames; ++k)
    if (kCfg[k].pc) c64lite::AddSyncPc(kCfg[k].pc);
  c64lite::SetObserverInIrq(true);
  c64lite::SetFineRowShift(Shift);
  c64lite::SetTextRowFn(Row);
  c64lite::SetSpriteFineOffset(FineOffset);
}

void Reset() {
  g_s = State{};
  for (auto& a : g_shown)
    for (auto& s : a) s = glide::Shown{};
  for (auto& s : g_shown_y) s = glide::Shown{};
  g_throb = Throb{};
  g_shown_clock = -1;
  g_game = -1;
}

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
  for (int k = 0; k < kGames; ++k) {
    for (int i = 0; i < 8; ++i) glide::Correct(g_shown[k][i], old.g[k].t[i], g_s.g[k].t[i], g_shown_clock);
    glide::Correct(g_shown_y[k], old.g[k].ship_y, g_s.g[k].ship_y, g_shown_clock);
  }
}

void SetShipFrom(const std::vector<uint8_t>*, double) {}

void Render(lr::Frame& out, double clock) {
  if (g_shown_clock >= 0)
    for (auto& s : g_shown_y) glide::Decay(s, clock - g_shown_clock);
  if (g_shown_clock >= 0)
    for (auto& a : g_shown)
      for (auto& s : a) glide::Decay(s, clock - g_shown_clock);
  g_shown_clock = clock;
  const int game = SubGame();
  g_game = -1;
  if (game >= 0 && game < kGames && kCfg[game].pc && g_s.g[game].seen >= 0 && clock - g_s.g[game].seen < 2.5)
    g_game = game;
  if (g_game < 0) {   // (the title, Psychedelia, the game over, a dissolve: as the game draws it)
    c64lite::RenderScreenFine(out, nullptr, nullptr, kFine, nullptr, nullptr);
    DrawThrob(out, clock);
    return;
  }
  const Game& g = g_s.g[g_game];
  const int max_step = kCfg[g_game].max_step;
  for (int i = 0; i < 8; ++i) {
    g_ok[i] = false;
    const glide::Track& t = g.t[i];
    if (!t.live) continue;
    float gx = 0, gy = 0;
    glide::PosAt(t, clock, &gx, &gy);
    float dx = gx + g_shown[g_game][i].ox - float(t.cx), dy = gy + g_shown[g_game][i].oy - float(t.cy);
    if (g_game == kAMC && i == 0) {   // (the ship's Y: its own track)
      if (!g.ship_y.live) continue;
      float yx = 0, yy = 0;
      glide::PosAt(g.ship_y, clock, &yx, &yy);
      dy = yy + g_shown_y[g_game].oy - float(g.ship_y.cy);
    }
    if (std::fabs(dx) > max_step || std::fabs(dy) > max_step) continue;
    g_dx[i] = dx, g_dy[i] = dy, g_ok[i] = true;
  }
  g_q = -1e9f;
  g_shown_xs = -1;
  const ScrollDef sd = ScrollOf(g_game);
  if (sd.rows_hi >= sd.rows_lo && g.has_raw && g.scroll.live) {
    float gx = 0, gy = 0;
    glide::PosAt(g.scroll, clock, &gx, &gy);
    const float d = gx - float(g.scroll.cx);
    const float lim = g_game == kAMC ? 120.f : 7.5f;
    if (std::fabs(d) < lim) {
      g_d = d;
      g_q = float(g.raw) + d;
      if (sd.mod) g_q = std::fmod(g_q + float(sd.mod) * 2, float(sd.mod));
      g_shown_xs = ((g.raw % 8) + 8) % 8;
    }
  }
  g_cur_on = false;
  if (g_game == kSyncro && g.cursor.live) {
    glide::PosAt(g.cursor, clock, &g_cur_x, &g_cur_y);
    g_cur_on = true;
  }
  c64lite::RenderScreenFine(out, g_cur_on ? HideBrackets : nullptr, g_cur_on ? DrawBrackets : nullptr, kFine,
                            nullptr, nullptr);
  DrawThrob(out, clock);
  g_game = -1;
  g_cur_on = false;
}

}  // namespace bxview
