// ml_view.cpp - see ml_view.h.
//
// Mama Llama C64 (disasm/mamallama_decode.md). In a level (a6D24 = 0) the main loop (j41D7, flat out, ~70-150 passes a
// frame) moves the jump: Mama's Y offset f46AD (signed; 4 lines a step at first, then 3, 2, 1 - a step every ~1.7
// frames), the kids' a46AE / a46AF (copied from Mama's history 15 / 30 entries back). The raster IRQ's band 1 (line 96)
// places sprites 5-7 - reused there as Mama and the kids - from them each frame: Y = $9D / $B2 / $B2 + the offset,
// kept in $4977-$4979. Everything else moves every frame already (the IRQ: scroll, enemies, zapper).
// The view tracks the three offsets at every pass (glides up to 4 lines a step; more is drawn as the game has it) and
// draws sprites 5-7's band-1 showing at the glided Y less the Y the IRQ set.
// Between pictures (owner 2026-12-10: the wave "scrolls choppily ... move at a low frame rate"). The game moves almost
// everything once a frame from its raster IRQ: the landscape (rows 3-12, hardware fine scroll, up to 6 px a frame), the
// enemies (sprites 0-3), the zapper (4), the mountains (band 0's sprites 5-7, a 2 px step per 8 px of landscape). A
// 50 Hz picture on a faster display repeats one every few refreshes: the view draws the moments between (as ia_view):
// - each picture's state is sampled at the end of band 0's work (j42C8 with a05 = 0, line ~32-45 of its frame - the
//   scroll and sprite registers that picture shows): S = the landscape's world X at the screen's left (screen column c
//   shows map half H - 38 + c, H = a12 * 2 + a11, at x = 8c + a0E; so S = 8(H - 38) - a0E; unwrapped);
// - the landscape rows are drawn from the map (page a25 + map row, offset $43E1 + map column: lo nibble * 4 + $40 +
//   half * 2 (+1 lower), colour hi nibble) at S between the two pictures - while the screen held the map there (a
//   check each sample: else the rows as the game has them). Drawn from the map, the left edge's gap of a0E pixels has
//   its column and column 39 its own cells (walking right the game leaves 39 a copy of 38);
// - the sprites' X / Y go between their two pictures' places (a step over 24 px: as the game has it); the mountains
//   ride the in-between S at a quarter (x + 2W stays put as they step: W = H - 38 = wraps).
// At a picture's own moment everything is where the game has it (but the two edge columns).
// The map (a6D24 = 1; owner 2026-12-10: the arrows "don't move smoothly"): its cursor is two arrows of 2 x 2
// characters drawn by s6D27 (c, c+1 below, c+2 right, c+3 right below) - the row arrow $60-$63 at columns 0-1, rows
// 2 x a4A83 (+1); the column arrow $64-$67 at row 20, columns 2 + 2 x a4A82 (+1); $68-$6B blanks a spot. They step a
// whole map cell (16 pixels). The view tracks a4A82 / a4A83 at every pass of the map loop (b6D16) and at j4A9C (the
// ~3.6-frame pause after each step: else the step went unseen until it ended) and, while the
// screen shows both arrows where the game has them, blanks those cells and draws the arrows at the glided place (a
// wrap 9 <-> 0 jumps). Rows / columns slid by fire + a direction are left as the game draws them.
// HITS AS DRAWN (the setting "Shots hit"): the KillDroid (sprite 4) zaps an enemy (0-3) when the VIC says they touch AND a box
// agrees (s63F9): in truth under 32 pixels across and 16 lines - of sprites 21 high, the enemies often doubled to 48 x 42. Where the
// box says no and the two have pixels on each other as drawn (this picture or the last), it is a zap: A set as the box returns.
#include "ml_view.h"

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <iterator>
#include <vector>

#include "c64lite.h"
#include "droids.h"
#include "glide.h"
#include "sprite_touch.h"

namespace mlview {
namespace {

constexpr uint16_t kLoop = 0x41D7;
constexpr uint16_t kMapLoop = 0x6D16, kMapPause = 0x4A9C;   // (j4A9C: the pause after a step - its new place seen)
constexpr uint16_t kCol = 0x4A82, kRow = 0x4A83;   // the cursor: the column arrow's column, the row arrow's row (0-9)
constexpr uint8_t kRowArrow = 0x60, kColArrow = 0x64, kBlank = 0x68;
constexpr uint16_t kBandDone = 0x42C8;   // j42C8: every IRQ band's end (a05 = the band that ran)
constexpr uint16_t kBoxDone = 0x63EE;    // j63EB: s63F9 has answered in A (X: the enemy)
constexpr int kWorld = 512 * 8;          // the map's width in pixels (a12 is 8 bits, 16 px a column)
constexpr uint16_t kOffset[3] = {0x46AD, 0x46AE, 0x46AF};   // Mama, kid 1, kid 2: the jump offsets (signed)
constexpr uint16_t kShownY[3] = {0x4977, 0x4978, 0x4979};   // the Y the IRQ put in the sprite registers
constexpr int kBaseY[3] = {0x9D, 0xB2, 0xB2};
constexpr int kSprite[3] = {5, 6, 7};
constexpr int kBand1 = 90;   // (sprites 5-7 shown from here down are the llamas; above, the top band's decor)

struct Pic {   // a picture's state (Sample)
  int frame = -1;
  int s = 0;              // the landscape's X (unwrapped)
  int a0e = 0, h = 0;     // its fine scroll, map half (H)
  bool map_ok = false;    // rows 3-12 were the map's
  int16_t x[8] = {}, y[8] = {};
  uint8_t on = 0;         // $D015
};
struct State {
  Pic pic[3];   // newest last
  glide::Track t[3];
  double seen = -1;   // the clock at the last pass
  glide::Track arrow;     // the map's cursor: x = column, y = row (cells of 16 pixels)
  double map_seen = -1;   // the clock at the map loop's last pass
};
State g_s;
glide::Shown g_shown[3];
glide::Shown g_arrow_shown;
double g_shown_clock = -1;

bool InLevel() { return c64lite::Ram()[0x6D24] == 0; }
int Off(int i) { return int(int8_t(c64lite::Ram()[kOffset[i]])); }

int Wrap(int v, int m) { return ((v % m) + m) % m; }
uint8_t MapByte(const uint8_t* m, int map_row, int half) {
  return m[uint16_t(((m[0x25] + map_row) << 8) + m[0x43E1] + ((half >> 1) & 0xFF))];
}
void MapCell(const uint8_t* m, int row, int half, uint8_t* ch, uint8_t* cl) {   // screen row 3-12, map half
  const uint8_t b = MapByte(m, (row - 3) >> 1, half);
  *ch = uint8_t((b & 15) * 4 + 0x40 + (half & 1) * 2 + ((row - 3) & 1));
  *cl = uint8_t(b >> 4);
}
const Pic* PicFor(int frame) {
  for (const Pic& p : g_s.pic)
    if (p.frame == frame) return &p;
  return nullptr;
}
void Sample(double clock) {
  const uint8_t* m = c64lite::Ram();
  Pic p;
  p.frame = int(std::floor(clock)) + 1;
  p.a0e = m[0x0E] & 7;
  p.h = m[0x12] * 2 + (m[0x11] & 1);
  const int raw = Wrap(8 * (p.h - 38) - p.a0e, kWorld);
  const bool again = g_s.pic[2].frame == p.frame;
  const Pic& prev = again ? g_s.pic[1] : g_s.pic[2];
  const int d = Wrap(raw - Wrap(prev.s, kWorld) + kWorld / 2, kWorld) - kWorld / 2;
  p.s = prev.frame == p.frame - 1 && std::abs(d) <= 16 ? prev.s + d : raw;
  p.map_ok = true;
  for (int row = 3; row <= 12 && p.map_ok; ++row)
    for (int c = 0; c < 39; ++c) {
      uint8_t ch = 0, cl = 0;
      MapCell(m, row, p.h - 38 + c, &ch, &cl);
      const int cell = row * 40 + c;
      if (m[0x0400 + cell] != ch || (c64lite::Peek(uint16_t(0xD800 + cell)) & 15) != cl) { p.map_ok = false; break; }
    }
  const int msb = c64lite::VicReg(0x10);
  for (int i = 0; i < 8; ++i) {
    p.x[i] = int16_t(c64lite::VicReg(2 * i) | ((msb >> i & 1) << 8));
    p.y[i] = int16_t(c64lite::VicReg(2 * i + 1));
  }
  p.on = c64lite::VicReg(0x15);
  if (again) g_s.pic[2] = p;
  else {
    g_s.pic[0] = g_s.pic[1];
    g_s.pic[1] = g_s.pic[2];
    g_s.pic[2] = p;
  }
}

void ZapAsDrawn(double clock) {
  const uint8_t* m = c64lite::Ram();
  const int e = c64lite::RegX();
  // (enemy against enemy asks the same box: the droid's own place is what tells this one)
  if (e > 3 || !m[0x496A] || m[0x63E9] != m[0x4957] || m[0x63EA] != m[0x4958]) return;
  int n = 0;
  for (const Pic& p : g_s.pic)
    if (p.frame > g_s.pic[2].frame - 2 && (p.on >> e & 1) && (p.on >> 4 & 1))
      n = std::max(n, sprites::Over(4, m[0x07FC], p.x[4], p.y[4], e, m[0x07F8 + e], p.x[e], p.y[e]));
  const bool box = c64lite::RegA() != 0;
  if (glide::g_log) std::fprintf(glide::g_log, "Z,%.3f,%d,%d,%d,%d,%d,%d\n", clock, e, box, n, int(m[0x63E7]) - m[0x63E9],
                                 int(m[0x63E8]) - m[0x63EA], c64lite::VicReg(0x17) >> e & 1);
  if (droids::g_as_drawn && !box && n >= sprites::kTouchPixels) c64lite::LoadA(0xFF);
}

void Observe(double clock) {
  if (c64lite::Pc() == kBoxDone) return ZapAsDrawn(clock);
  if (c64lite::Pc() == kBandDone) {
    if (InLevel() && c64lite::Ram()[0x05] == 0) Sample(clock);
    return;
  }
  if (c64lite::Pc() == kMapLoop || c64lite::Pc() == kMapPause) {
    const uint8_t* m = c64lite::Ram();
    const bool on = m[0x6D24] == 1 && m[kCol] < 10 && m[kRow] < 10;
    glide::Observe(g_s.arrow, on, m[kCol], m[kRow], clock, 3.0, nullptr, 16, 0, 1);
    g_s.map_seen = clock;
    return;
  }
  g_s.seen = clock;
  const bool on = InLevel();
  for (int i = 0; i < 3; ++i) glide::Observe(g_s.t[i], on, 0, Off(i), clock, 2.5, nullptr, 1, 0, 4);
}

// The picture being drawn: the moment between pictures g_pic - 1 and g_pic.
bool g_between = false;
int g_pic = 0;
double g_f = 1;   // (0: picture g_pic - 1, 1: g_pic)

// The landscape's X at the moment drawn (false: the newest picture not sampled).
bool LandAt(double* s) {
  const Pic* b = PicFor(g_pic);
  if (!b) return false;
  const Pic* a = PicFor(g_pic - 1);
  *s = a && std::abs(b->s - a->s) <= 16 ? a->s + (b->s - a->s) * g_f : b->s;
  return true;
}

// Rows 3-12 at the in-between X, from the map.
bool LandRow(int py, int row, int* xs, uint8_t* ch, uint8_t* cl) {
  if (!g_between || row < 3 || row > 12) return false;
  const Pic* b = PicFor(g_pic);
  double sf = 0;
  if (!b || !b->map_ok || !LandAt(&sf)) return false;
  if ((c64lite::RowReg(py, 0) & 7) != b->a0e) return false;   // (the line as that picture drew it)
  const int s = int(std::lround(sf));
  const int vxs = Wrap(-s, 8);              // (half h at x = 8h - s: column k at 8k + vxs)
  const int h0 = (s + vxs) / 8;             // (exact: s + vxs is a multiple of 8)
  const uint8_t* m = c64lite::Ram();
  *xs = vxs;
  for (int k = -1; k <= 40; ++k) MapCell(m, row, Wrap(h0 + k, 512), &ch[k + 1], &cl[k + 1]);
  return true;
}

// Each line of a sprite shown: its in-between place less the one the line was drawn at.
bool ShowOffset(int sprite, int line, int* dx, int* dy) {
  if (!g_between) return false;
  const Pic* b = PicFor(g_pic);
  if (!b || !(b->on >> sprite & 1)) return false;
  const int yr = c64lite::SpriteRegAt(line, 2 * sprite + 1);
  const int xr = c64lite::SpriteRegAt(line, 2 * sprite) | ((c64lite::SpriteRegAt(line, 0x10) >> sprite & 1) << 8);
  double tx = b->x[sprite], ty = b->y[sprite];
  if (sprite >= 5) {   // band 0's (the mountains); below line 96 the llamas (their own glide)
    if (yr != b->y[sprite] || xr != b->x[sprite]) return false;
    double sf = 0;
    if (!LandAt(&sf)) return false;
    // x + 2W is the same in every picture (a 2 px step a wrap): at the in-between X, W = (S + 4) / 8 (at the
    // picture's own moment within a pixel of the game's place)
    tx = b->x[sprite] + 2.0 * ((b->s + b->a0e) / 8.0) - (sf + 4) / 4.0;
  } else {
    const Pic* a = PicFor(g_pic - 1);
    if (a && (a->on >> sprite & 1) && std::abs(b->x[sprite] - a->x[sprite]) <= 24 &&
        std::abs(b->y[sprite] - a->y[sprite]) <= 24) {
      tx = a->x[sprite] + (b->x[sprite] - a->x[sprite]) * g_f;
      ty = a->y[sprite] + (b->y[sprite] - a->y[sprite]) * g_f;
    }
  }
  const int ddx = int(std::lround(tx)) - xr, ddy = int(std::lround(ty)) - yr;
  if (std::abs(ddx) > 24 || std::abs(ddy) > 24) return false;
  *dx = ddx;
  *dy = ddy;
  return true;
}

}  // namespace

void Install() {
  Reset();
  c64lite::SetObserver(Observe, kLoop);
  c64lite::AddSyncPc(kMapLoop);
  c64lite::AddSyncPc(kMapPause);
  c64lite::AddSyncPc(kBandDone);
  c64lite::AddSyncPc(kBoxDone);
  c64lite::SetObserverInIrq(true);   // (kBandDone is in the IRQ; the others never are)
  c64lite::SetSpriteShowOffset(ShowOffset);
  c64lite::SetTextRowFn(LandRow);
}

void Reset() {
  g_s = State{};
  for (auto& s : g_shown) s = glide::Shown{};
  g_arrow_shown = glide::Shown{};
  g_shown_clock = -1;
  for (int i : kSprite) c64lite::SetSpriteDrawOffset(i, 0, 0);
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
  for (int i = 0; i < 3; ++i) glide::Correct(g_shown[i], old.t[i], g_s.t[i], g_shown_clock);
  glide::Correct(g_arrow_shown, old.arrow, g_s.arrow, g_shown_clock);
}

void SetShipFrom(const std::vector<uint8_t>*, double) {}   // (the llamas glide with the game's steps)

namespace {
bool g_hide[1000];
bool HideCell(int cell, uint8_t* ch, uint8_t*) {
  if (cell < 0 || cell >= 1000 || !g_hide[cell]) return false;
  *ch = uint8_t(kBlank + (*ch & 3));   // (the game's own blank block, same corner)
  return true;
}
float g_ax = 0, g_ay = 0;   // the arrows' glided cursor (pixels: 16 a cell)
uint8_t g_rc[4], g_cc[4];   // their colours (as on screen)
void DrawArrows(lr::Frame& out) {
  for (int k = 0; k < 4; ++k) {   // k: 0 top-left, 1 below, 2 right, 3 right below
    const int dx = (k >> 1) * 8, dy = (k & 1) * 8;
    c64lite::DrawGlyph(out, dx, int(std::lround(g_ay)) + dy, uint8_t(kRowArrow + k), g_rc[k]);
    c64lite::DrawGlyph(out, 16 + int(std::lround(g_ax)) + dx, 160 + dy, uint8_t(kColArrow + k), g_cc[k]);
  }
}
// The map's arrows glided: true when drawn so (the screen showed both where the game has them).
bool MapArrows(double clock) {
  // (seen within the pause after a step - j4A9C, ~3.1 frames, no passes - and still the map)
  if (g_s.map_seen < 0 || clock - g_s.map_seen > 4.5 || !g_s.arrow.live) return false;
  const uint8_t* m = c64lite::Ram();
  if (m[0x6D24] != 1) return false;
  const int col = m[kCol], row = m[kRow];
  if (col != g_s.arrow.cx || row != g_s.arrow.cy) return false;   // (moved in the pass running now: as the game)
  int rcell[4], ccell[4];
  for (int k = 0; k < 4; ++k) {
    rcell[k] = (2 * row + (k & 1)) * 40 + (k >> 1);
    ccell[k] = (20 + (k & 1)) * 40 + 2 + 2 * col + (k >> 1);
    if (m[0x0400 + rcell[k]] != kRowArrow + k || m[0x0400 + ccell[k]] != kColArrow + k) return false;
  }
  float x = 0, y = 0;
  glide::PosAt(g_s.arrow, clock, &x, &y);
  g_ax = x + g_arrow_shown.ox;
  g_ay = y + g_arrow_shown.oy;
  std::fill(std::begin(g_hide), std::end(g_hide), false);
  for (int k = 0; k < 4; ++k) {
    g_hide[rcell[k]] = g_hide[ccell[k]] = true;
    g_rc[k] = c64lite::Peek(uint16_t(0xD800 + rcell[k]));
    g_cc[k] = c64lite::Peek(uint16_t(0xD800 + ccell[k]));
  }
  return true;
}
// The pick highlight: map cell (c, r) is screen columns 2 + 2c, rows 2r (2 x 2 characters, 16 pixels).
bool g_pick_on = false;
int g_pick_c = 9, g_pick_r = 9, g_route_n = 0;
int g_route[64];
void Fill(lr::Frame& out, int x, int y, int w, int h, uint32_t c) {   // (screen pixels; a finer frame: S each)
  const int S = int(std::max(1u, out.scale));
  for (int py = (c64lite::kScreenY + y) * S; py < (c64lite::kScreenY + y + h) * S; ++py)
    for (int px = (c64lite::kScreenX + x) * S; px < (c64lite::kScreenX + x + w) * S; ++px)
      if (py >= 0 && px >= 0 && py < int(out.height) && px < int(out.width)) out.pixels[size_t(py) * out.width + px] = c;
}
// The readout (owner 2026-12-11): the highlighted square's details right of the grid, under DANGER (screen rows
// 18-21, columns 23-39: empty on the map), in the map's own font (screen codes: A-Z 1-26, digits $30-$39, space $20).
// From the grid arrays: f7D9C bits 4-6 the type (0-4 the planets - the how-to's order - 5 No Go, 6 antiGenesis,
// 7 retroGenesis), f7D38 the aliens (s50C9 adds one now and then; at 57 the square becomes a No Go).
void Text(lr::Frame& out, int col, int row, const char* t, uint8_t colour) {
  for (int i = 0; t[i]; ++i) {
    const char c = t[i];
    const uint8_t ch = c >= 'A' && c <= 'Z' ? uint8_t(c - 'A' + 1) : c >= '0' && c <= '9' ? uint8_t(0x30 + c - '0') : 0x20;
    if (ch != 0x20) c64lite::DrawGlyph(out, (col + i) * 8, row * 8, ch, colour);
  }
}
// The penalties the replay would cost: its slides done on a copy of the types, one for each that leaves a No Go on
// home (s4FED's rule).
int RouteCost() {
  uint8_t ty[100];
  for (int i = 0; i < 100; ++i) ty[i] = uint8_t((c64lite::Ram()[0x7D9C + i] >> 4) & 7);
  int c = g_pick_c, r = g_pick_r, cost = 0;
  for (int i = g_route_n - 1; i >= 0; --i) {
    const int pc = g_route[i] % 10, pr = g_route[i] / 10;
    const int dx = (c - pc + 10) % 10, dy = (r - pr + 10) % 10;
    uint8_t line[10];
    for (int k = 0; k < 10; ++k) line[k] = dx ? ty[r * 10 + k] : ty[k * 10 + c];
    const int shift = dx ? (dx == 1 ? 1 : 9) : (dy == 1 ? 1 : 9);   // (a step right / down: slid left / up)
    for (int k = 0; k < 10; ++k) {
      const uint8_t v = line[(k + shift) % 10];
      if (dx) ty[r * 10 + k] = v; else ty[k * 10 + c] = v;
    }
    if (ty[99] == 5) ++cost;
    c = pc, r = pr;
  }
  return cost;
}
// A device's slot (the square's f7D38 byte while it's on) -> its saved square: retroGenesis f4FCC (type byte) /
// f4FD4 (aliens, counted down 6 a breeding tick: at 0 the square comes back with 1, the device to stock); antiGenesis
// f4FDC / f4FE4 (frozen). s4F01 / s50C9.
bool Device(int cell, int* type, int* under, int* aliens) {
  const uint8_t* m = c64lite::Ram();
  *type = (m[0x7D9C + cell] >> 4) & 7;
  if (*type != 6 && *type != 7) return false;
  const int slot = m[0x7D38 + cell];
  if (slot > 7) return false;
  *under = (m[(*type == 7 ? 0x4FCC : 0x4FDC) + slot] >> 4) & 7;
  *aliens = m[(*type == 7 ? 0x4FD4 : 0x4FE4) + slot];
  return true;
}
// Small numbers on the device squares: a 3 x 5 font (8-bit games' small digits), bottom right of the square on black.
void Digits(lr::Frame& out, int x, int y, int v) {
  static const uint16_t kFont[10] = {0x7B6F, 0x2C97, 0x73E7, 0x73CF, 0x5BC9, 0x79CF, 0x79EF, 0x7292, 0x7BEF, 0x7BCF};
  char t[4];
  std::snprintf(t, sizeof t, "%d", std::clamp(v, 0, 99));
  const int n = int(std::strlen(t)), w = n * 4 + 1;
  Fill(out, x - w, y - 7, w, 7, 0x000000);
  for (int k = 0; k < n; ++k)
    for (int r = 0; r < 5; ++r)
      for (int c = 0; c < 3; ++c)
        if (kFont[t[k] - '0'] >> (14 - r * 3 - c) & 1) Fill(out, x - w + 1 + k * 4 + c, y - 6 + r, 1, 1, 0xFFFFFF);
}
void DrawReadout(lr::Frame& out) {
  static const char* kPlanet[5][2] = {{"INCA CITY", "EARTH GRAVITY"}, {"EGYPTIAN CITY", "EARTH GRAVITY"},
                                      {"LUNAR COLONY", "LOW GRAVITY"}, {"ROCK CITY", "HEAVY GRAVITY"},
                                      {"INCA HOMEWORLD", "REDUCED GRAVITY"}};
  constexpr uint8_t kWhite = 1, kGrey = 15, kRed = 10, kYellow = 7, kCyan = 3;
  const uint8_t* m = c64lite::Ram();
  const int cell = g_pick_r * 10 + g_pick_c, type = (m[0x7D9C + cell] >> 4) & 7, aliens = m[0x7D38 + cell];
  const int antis = m[0x4CF9], retros = m[0x4CFA];
  char line[24];
  // Above the strip (rows 0-1, columns 23-39: empty on the map) - the visit's clock and penalties (owner 2026-12-11).
  // The clock (s5454 / j545A, refilled on every arrival by s5420) is the strip's left column: 144 steps (a5450 rows
  // 2-17, a5451 0-8 in each); a step every a5453 ticks (WARPTIME's: f5973), a59F6 the ticks to the next; a tick every
  // $20 map passes (a5452) - measured natively ~1.62 frames (an idle map ran out 1390 frames after its first step, PAL) - and one more for each move. At the end:
  // game over (j6E9D). Penalties: a4FEC set from NOGOES on every arrival, +1 a costly slide, 8 = game over.
  const int steps_left = 144 - ((m[0x5450] - 2) * 9 + m[0x5451]);
  const int ticks = std::max(0, (steps_left - 1) * m[0x5453] + m[0x59F6]);
  const int secs = int(ticks * 1.62 / 50.0 + 0.5);
  const int pens_left = std::max(0, 8 - m[0x4FEC]);
  if (secs < 100) std::snprintf(line, sizeof line, "TIME LEFT %d SECS", secs);
  else std::snprintf(line, sizeof line, "TIME LEFT %d MINS", (secs + 59) / 60);
  Text(out, 23, 1, line, secs <= 10 ? kRed : kGrey);
  std::snprintf(line, sizeof line, "PENALTIES LEFT %d", pens_left);
  Text(out, 23, 0, line, pens_left <= 1 ? kRed : kGrey);
  int dt = 0, under = 0, saved = 0;
  const bool device = Device(cell, &dt, &under, &saved);
  if (type < 5) {
    Text(out, 23, 18, kPlanet[type][0], kWhite);
    Text(out, 23, 19, kPlanet[type][1], kGrey);
    std::snprintf(line, sizeof line, "ALIENS %d OF 57", aliens);
    Text(out, 23, 20, line, aliens >= 48 ? kRed : kGrey);
  } else if (type == 5) {
    Text(out, 23, 18, "NO GO", kRed);
    Text(out, 23, 19, "CANNOT ENTER", kGrey);
  } else {
    Text(out, 23, 18, type == 6 ? "ANTIGENESIS" : "RETROGENESIS", kCyan);
    if (device) {
      Text(out, 23, 19, kPlanet[std::min(under, 4)][0], kWhite);
      std::snprintf(line, sizeof line, type == 6 ? "ALIENS %d FROZEN" : "ALIENS %d FALLING", saved);
      Text(out, 23, 20, line, kGrey);
    }
  }
  if (g_route_n > 0) {
    const int cost = RouteCost();
    if (cost) std::snprintf(line, sizeof line, cost == 1 ? "COSTS 1 PENALTY" : "COSTS %d PENALTIES", cost);
    if (cost && cost >= pens_left) std::snprintf(line, sizeof line, "ENDS THE GAME");   // (the 8th: j6E9D)
    Text(out, 23, 21, cost ? line : "A BRINGS IT HOME", cost ? kRed : kYellow);
  } else if (type == 7) {
    Text(out, 23, 21, "DONE AT 1 ALIEN", kGrey);
  } else if (type == 6) {
    Text(out, 23, 21, "B FIRST TO ENTER", kGrey);
  }
  // Beside the devices' icons (antiGenesis rows 4-5, retroGenesis rows 14-15; their stock digits in column 28): what
  // each would do to the highlighted square - Y / B there (from anywhere, with pick a square: it comes home first).
  auto tip = [&](int row, const char* a, const char* b, uint8_t c) {
    Text(out, 27, row, a, c);
    Text(out, 27, row + 1, b, c);
  };
  if (type < 5) {
    if (antis) tip(6, "B FREEZES IT", "NO BREEDING", kGrey); else tip(6, "NO ANTIS", "LEFT", kGrey);
    if (retros) tip(12, "Y DRAINS IT", "6 A TICK", kGrey); else tip(12, "NO RETROS", "LEFT", kGrey);
    if (retros && aliens >= 40) tip(9, "NEARLY 57", "DRAIN IT", kYellow);
    else if (const WaveHint wh = HintFor(cell); wh.ok) tip(9, wh.line1, wh.line2, kCyan);
    else tip(9, "TIME PASSES", "IN WAVES ONLY", kGrey);
  } else if (type == 6) {
    tip(6, "B TAKES IT", "BACK", kWhite);
    tip(12, "NOT ON AN", "ANTI SQUARE", kGrey);
  } else if (type == 7) {
    tip(6, "NOT ON A", "RETRO SQUARE", kGrey);
    tip(12, "Y TAKES IT", "BACK", kWhite);
  }
}

// On the map, not the game over screen: j6E9D (game over) also sets a6D24 = 1, but clears the screen - the map's clock
// column (screen column 23) has its strip characters $70-$78 at row 17, game over a space there (owner 2026-12-11:
// "on the game over screen our text still shows").
}  // namespace
// The wave hints (owner 2026-12-11, "Finally playable"). A square's wave is a tree of alien states (40-byte records;
// the root at f7C70 hi / f7CD4 lo of its cell - s5ED2), each run by s612C: +$16/$17 the next state when hit (by the
// droid; with +$22 bit 7 only by another alien whose +$13 has bit 3 - s6370 / b63B5), and ZAP - 1 first if +$00 bit 7
// (s5038: ZAP is the square's alien count, f7D38); +$24 when it touches a llama, ZAP - 1 if +$22 bit 5; +$18 when it's
// over / under its llama (same column: j5E67 bit $20), +$1A level with it (bit $10), +$1C when it lands (bit $40,
// b5D08), +$1E when its time (+$09) ends, +$20 a new alien it drops / fires (s60B3, every +$0A). The hint is the
// shortest way from the root to a ZAP (breadth first), in words. NOTES.md "Mama Llama: the wave hints".
WaveHint HintFor(int cell) {
  const uint8_t* m = c64lite::Ram();
  enum Step { kShot, kOver, kLevel, kGround, kWait, kChild, kTouch };
  static const uint8_t kOff[] = {0x16, 0x18, 0x1A, 0x1C, 0x1E, 0x20, 0x24};
  auto ptr = [&](int a, int o) { return m[a + o] ? (m[a + o] << 8 | m[a + o + 1]) : 0; };
  const int root = m[0x7C70 + cell] << 8 | m[0x7CD4 + cell];
  WaveHint h;
  if (root < 0x2000 || root > 0xFFD0) return h;
  std::vector<int> seen{root};   // (the states reachable: is there an alien that hits others?)
  bool hitters = false;
  for (size_t i = 0; i < seen.size(); ++i) {
    const int a = seen[i];
    hitters |= (m[a + 0x13] & 0x08) != 0;
    for (uint8_t o : kOff)
      if (const int p = ptr(a, o); p && p <= 0xFFD0 && seen.size() < 64 &&
                                   std::find(seen.begin(), seen.end(), p) == seen.end())
        seen.push_back(p);
  }
  struct From { int state, prev, step; };
  std::vector<From> q{{root, -1, -1}};
  int end = -1, how = 0;   // how: 1 shoot, 2 touch, 3 another alien hits it
  for (size_t i = 0; i < q.size() && q.size() < 256; ++i) {
    const int a = q[i].state;
    const bool shield = (m[a + 0x22] & 0x80) != 0;
    if ((m[a] & 0x80) && ptr(a, 0x16) && (!shield || hitters)) { end = int(i), how = shield ? 3 : 1; break; }
    if ((m[a + 0x22] & 0x20) && ptr(a, 0x24)) { end = int(i), how = 2; break; }
    for (int k = 0; k < 7; ++k) {
      const int p = ptr(a, kOff[k]);
      if (!p || p > 0xFFD0 || (k == kShot && shield && !hitters)) continue;
      bool known = false;
      for (const From& f : q) known |= f.state == p;
      if (!known) q.push_back({p, int(i), k});
    }
  }
  if (end < 0) return h;
  std::vector<int> steps;
  for (int i = end; q[i].prev >= 0; i = q[i].prev) steps.insert(steps.begin(), q[i].step);
  const bool drops = std::find(steps.begin(), steps.end(), int(kChild)) != steps.end();
  int first = -1;
  for (int st : steps)
    if (st != kChild) { first = st; break; }
  const char* obj = drops ? "DROPS" : "THEM";
  std::snprintf(h.line2, sizeof h.line2, "%s %s", how == 1 ? "SHOOT" : how == 2 ? "TOUCH" : "COLLIDE", obj);
  static const char* kFirst[] = {"SHOOT ONCE", "WHEN OVERHEAD", "WHEN LEVEL", "WHEN LANDED", "WAIT A WHILE", "",
                                 "AFTER A TOUCH"};
  std::snprintf(h.line1, sizeof h.line1, "%s", first >= 0 ? kFirst[first] : drops ? "THEY DROP" : "TO ZAP");
  if (first == kShot && how == 1 && !drops) std::snprintf(h.line2, sizeof h.line2, "THEN AGAIN");
  h.ok = true;
  return h;
}

bool OnMap() {
  const uint8_t* m = c64lite::Ram();
  return m[0x6D24] == 1 && m[0x0400 + 17 * 40 + 23] >= 0x70 && m[0x0400 + 17 * 40 + 23] <= 0x78;
}

namespace {

void DrawPick(lr::Frame& out) {
  if (!g_pick_on || !OnMap()) return;
  constexpr uint32_t kWhite = 0xFFFFFF, kBlack = 0x000000;   // (the C64's own)
  for (int i = 0; i < g_route_n; ++i) {   // the route: a white dot edged black in each square passed
    const int x = 16 + 16 * (g_route[i] % 10) + 5, y = 16 * (g_route[i] / 10) + 5;
    Fill(out, x, y, 6, 6, kBlack);
    Fill(out, x + 1, y + 1, 4, 4, kWhite);
  }
  for (int cell = 0; cell < 100; ++cell) {   // the device squares' aliens: frozen / falling, live (not under the box: the readout says)
    int dt = 0, under = 0, saved = 0;
    if (cell != g_pick_r * 10 + g_pick_c && Device(cell, &dt, &under, &saved)) Digits(out, 16 + 16 * (cell % 10) + 16, 16 * (cell / 10) + 16, saved);
  }
  const int x = 16 + 16 * g_pick_c, y = 16 * g_pick_r;   // the highlight: 2 pixels white, edged black inside
  Fill(out, x, y, 16, 3, kBlack), Fill(out, x, y + 13, 16, 3, kBlack);
  Fill(out, x, y, 3, 16, kBlack), Fill(out, x + 13, y, 3, 16, kBlack);
  Fill(out, x, y, 16, 2, kWhite), Fill(out, x, y + 14, 16, 2, kWhite);
  Fill(out, x, y, 2, 16, kWhite), Fill(out, x + 14, y, 2, 16, kWhite);
  DrawReadout(out);
}
}  // namespace

void SetPick(bool on, int col, int row, const int* route, int n) {
  g_pick_on = on, g_pick_c = col, g_pick_r = row;
  g_route_n = std::clamp(n, 0, 64);
  for (int i = 0; i < g_route_n; ++i) g_route[i] = route[i];
}

void Render(lr::Frame& out, double clock) {
  if (g_shown_clock >= 0) {
    for (auto& s : g_shown) glide::Decay(s, clock - g_shown_clock);
    glide::Decay(g_arrow_shown, clock - g_shown_clock);
  }
  g_shown_clock = clock;
  if (MapArrows(clock)) {
    c64lite::RenderScreen(out, HideCell, DrawArrows);
    DrawPick(out);
    return;
  }
  for (int i : kSprite) c64lite::SetSpriteDrawOffset(i, 0, 0);
  if (g_s.seen >= 0 && clock - g_s.seen < 0.5 && InLevel()) {
    const uint8_t* m = c64lite::Ram();
    for (int i = 0; i < 3; ++i) {
      const glide::Track& t = g_s.t[i];
      if (!t.live) continue;
      float gx = 0, gy = 0;
      glide::PosAt(t, clock, &gx, &gy);
      // the glided Y less the one the sprite was given (from the offset as it was at line 96)
      const int dy = int(std::lround(kBaseY[i] + gy + g_shown[i].oy)) - m[kShownY[i]];
      if (std::abs(dy) <= 6) c64lite::SetSpriteDrawOffset(kSprite[i], 0, dy, kBand1);
    }
  }
  g_pic = int(std::ceil(clock - 1e-6));
  g_f = std::clamp(clock - (g_pic - 1), 0.0, 1.0);
  g_between = InLevel() && PicFor(g_pic) != nullptr;
  c64lite::RenderScreen(out, nullptr);
  g_between = false;
  DrawPick(out);
  for (int i : kSprite) c64lite::SetSpriteDrawOffset(i, 0, 0);
}

}  // namespace mlview
