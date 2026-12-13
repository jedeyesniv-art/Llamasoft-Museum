// ia_view.cpp - see ia_view.h.
//
// Iridis Alpha C64 (disasm/iridisalpha_decode.md; mwenge's labels). The game is frame-locked by raster IRQs at 50 Hz;
// its frame work (PerformMainGameUpdate, from raster line ~181, ending at $6C6B) sets what the NEXT picture shows. The
// view samples it there and files each sample under the picture it shows in (frame floor(clock + 0.5) + 1: the work
// ends either just before the machine's frame does or ~0.1 into the next - both shown in the following picture).
// Everything is then drawn on one timeline, the moment between two pictures the display refresh stands at (a 50 Hz
// game on a 60 Hz display steps every 5th refresh twice as far otherwise - the landscape, 11-25 px a frame, juddered):
// - the planets: one scroll position U = 8 * texture index - fine X (the upper planet's cell i at x = 8i - U; the
//   lower one mirrored - cell X shows index ptr + 39 - X, fine 7 - f, character | $C0), drawn from the texture rings
//   ($8000 + layer * $400, 984 cells) at U between the two pictures (c64lite::SetTextRowFn);
// - the attack ships and bullets (sprites 1-6, an upper set and a lower set): their own place on the planet
//   (X + U upper, X - U lower) glides between its steps, drawn at the in-between U;
// - the gilby's Y (sprite 0; mirrored below: $107 - Y): landing / take-off step every 2nd frame - glides;
// - the star field (sprite 7, 15 bands, each stepping every 2-4 frames): each band's X glides.
// At the end of a picture's time everything is where the game has it; only the in-between moments are drawn.
#include "ia_view.h"

#include <algorithm>
#include <cmath>
#include <cstring>

#include "c64lite.h"
#include "glide.h"

namespace iaview {
namespace {

constexpr uint16_t kFrameDone = 0x6C6B;
constexpr uint16_t kNextRaster = 0x6D53, kStarX = 0x6D62, kStarMsb = 0x6D71;
constexpr uint16_t kTexPtr = 0x10, kFine = 0x6E11, kLowerOff = 0x797D, kGilbyY = 0x760C;
// the attack ships' tables, index 1-6 = sprite 1-6 (DrawUpper / DrawLowerPlanetAttackShips)
constexpr uint16_t kUpX = 0x67C7, kUpMsb = 0x67E1, kUpY = 0x67FB;
constexpr uint16_t kLoX = 0x67CF, kLoMsb = 0x67E9, kLoY = 0x6803;
constexpr int kRing = 984, kRingPx = kRing * 8;
constexpr int kBands = 15;
constexpr int kStar = 7;

struct Sample {
  int frame = -1;
  int u = 0;          // the scroll, unwrapped (consecutive samples differ by the frame's move)
  bool lower = false;  // the lower planet drawn
};
struct State {
  glide::Track star[kBands];
  glide::Track ship[2][7];   // [upper, lower][sprite]: x = own place (X + U / X - U), y = Y
  glide::Track gilby;        // y = Y
  Sample h[3];               // the latest samples, newest last
  double seen = -1;
};
State g_s;
glide::Shown g_shown_star[kBands], g_shown_ship[2][7], g_shown_gilby;
double g_shown_clock = -1;
// the picture being drawn
double g_clock = 0;   // the moment (frames)
// (the glides read just before it: a glide starting at the moment itself - the next picture's - reads as arrived)
double g_glide_clock = 0;
int g_pic = 0;        // the frame whose picture is the newest shown (the moment is between it and the one before)
bool g_active = false;

int Wrap(int v, int m) { return ((v % m) + m) % m; }
int BandY(const uint8_t* m, int k) { return k == 0 ? 0x60 : m[kNextRaster + k - 1]; }
int StarX(const uint8_t* m, int k) { return m[kStarX + k] | ((m[kStarMsb + k] & 1) << 8); }
int ShipX(const uint8_t* m, int set, int i) {
  const uint16_t x = set ? kLoX : kUpX, msb = set ? kLoMsb : kUpMsb;
  return m[x + i] | ((m[msb + i] >> i & 1) << 8);
}
int ShipY(const uint8_t* m, int set, int i) { return m[(set ? kLoY : kUpY) + i]; }

const Sample* SampleFor(int frame) {
  for (const auto& s : g_s.h)
    if (s.frame == frame) return &s;
  return nullptr;
}

// The scroll at the moment drawn (false: not known for the newest picture).
bool ScrollAt(double* u) {
  const Sample* b = SampleFor(g_pic);
  if (!b) return false;
  const Sample* a = SampleFor(g_pic - 1);
  const double f = std::clamp(g_clock - (g_pic - 1), 0.0, 1.0);
  *u = a ? a->u + (b->u - a->u) * f : b->u;
  return true;
}

void Observe(double clock) {
  g_s.seen = clock;
  const uint8_t* m = c64lite::Ram();
  const int frame = int(std::floor(clock + 0.5)) + 1;
  const double t = frame - 1;   // (its glides start as the picture before it ends)
  // the scroll
  const int ptr = m[kTexPtr] | m[kTexPtr + 1] << 8;
  const int raw = Wrap(8 * Wrap(ptr - 0x8000, kRing) - (m[kFine] & 7), kRingPx);
  Sample s;
  s.frame = frame;
  s.lower = m[kLowerOff] == 0;
  const bool again = g_s.h[2].frame == frame;   // (the same picture's work seen twice: the later one stands)
  const Sample& prev = again ? g_s.h[1] : g_s.h[2];
  const int d = Wrap(raw - Wrap(prev.u, kRingPx) + kRingPx / 2, kRingPx) - kRingPx / 2;
  // (unwrapped from the picture before; a new planet or a gap: from here)
  s.u = prev.frame == frame - 1 && std::abs(d) <= 64 ? prev.u + d : raw;
  if (again) g_s.h[2] = s;
  else {
    g_s.h[0] = g_s.h[1];
    g_s.h[1] = g_s.h[2];
    g_s.h[2] = s;
  }
  // the star bands
  for (int k = 0; k < kBands; ++k)
    glide::Observe(g_s.star[k], BandY(m, k) != 0, StarX(m, k), 0, t, 3.0, nullptr, 1, 0, 32);
  // the ships, by their place on the planet
  for (int set = 0; set < 2; ++set)
    for (int i = 1; i <= 6; ++i) {
      const int own = ShipX(m, set, i) + (set ? -s.u : s.u);
      glide::Observe(g_s.ship[set][i], true, own, ShipY(m, set, i), t, 1.0, nullptr, 1, 0, 40);
    }
  // the gilby (lands / takes off a step every 2nd frame, flies a step every frame)
  glide::Track& g = g_s.gilby;
  const double gap = g.live && g.last_step >= 0 ? t - g.last_step : 1;
  glide::Observe(g, true, 0, m[kGilbyY], t, 1.0, nullptr, 1, std::clamp(gap, 1.0, 2.0), 10);
}

// Each line of a sprite shown: its glided place less the place the line was drawn at.
bool ShowOffset(int sprite, int line, int* dx, int* dy) {
  if (!g_active) return false;
  const int yr = c64lite::SpriteRegAt(line, 2 * sprite + 1);
  const int xr = c64lite::SpriteRegAt(line, 2 * sprite) | ((c64lite::SpriteRegAt(line, 0x10) >> sprite & 1) << 8);
  const double pic_t = g_pic - 1;   // (the newest picture's glides start here: its own place is the cell then)
  if (sprite == kStar) {   // (the band whose IRQ last set the line's registers: its Y register says which)
    const uint8_t* m = c64lite::Ram();
    for (int k = 0; k < kBands; ++k) {
      if (BandY(m, k) != yr || !g_s.star[k].live) continue;
      float gx = 0, gy = 0;
      glide::PosAt(g_s.star[k], g_glide_clock, &gx, &gy);
      const int d = int(std::lround(gx + g_shown_star[k].ox)) - xr;
      if (std::abs(d) > 32) return false;
      *dx = d;
      *dy = 0;
      return true;
    }
    return false;
  }
  if (sprite == 0) {
    const glide::Track& g = g_s.gilby;
    if (!g.live) return false;
    float cx = 0, cy = 0, gx = 0, gy = 0;
    glide::CellAt(g, pic_t, &cx, &cy);
    glide::PosAt(g, g_glide_clock, &gx, &gy);
    const int d = int(std::lround(gy + g_shown_gilby.oy - cy));
    const Sample* s = SampleFor(g_pic);
    if (yr == int(cy)) *dy = d;                                                  // the upper planet's
    else if (s && s->lower && yr == ((0x107 - int(cy)) & 0xFF)) *dy = -d;      // the lower planet's, mirrored
    else return false;
    *dx = 0;
    return std::abs(d) <= 10;
  }
  double u = 0;
  if (!ScrollAt(&u)) return false;
  const Sample* s = SampleFor(g_pic);
  for (int set = 0; set < 2; ++set) {
    const glide::Track& t = g_s.ship[set][sprite];
    if (!t.live || (set == 1 && !s->lower)) continue;
    float cx = 0, cy = 0, gx = 0, gy = 0;
    glide::CellAt(t, pic_t, &cx, &cy);
    if (int(cy) != yr) continue;
    glide::PosAt(t, g_glide_clock, &gx, &gy);
    gx += g_shown_ship[set][sprite].ox;
    gy += g_shown_ship[set][sprite].oy;
    const double x = set ? gx + u : gx - u;
    const int ddx = Wrap(int(std::lround(x)) - xr + 256, 512) - 256;
    const int ddy = int(std::lround(gy)) - yr;
    if (std::abs(ddx) > 48 || std::abs(ddy) > 24) return false;
    *dx = ddx;
    *dy = ddy;
    return true;
  }
  return false;
}

// The planets' rows (7-10 upper: layers 0-3; 15-12 lower, mirrored) at the in-between scroll.
bool PlanetRow(int py, int row, int* xs, uint8_t* ch, uint8_t* cl) {
  if (!g_active) return false;
  const bool upper = row >= 7 && row <= 10, lower = row >= 12 && row <= 15;
  if (!upper && !lower) return false;
  const Sample* s = SampleFor(g_pic);
  double u = 0;
  if (!s || (lower && !s->lower) || !ScrollAt(&u)) return false;
  // (the row as the game drew it must be the planet at the newest picture's scroll)
  const int f_pic = Wrap(-s->u, 8);
  if ((c64lite::RowReg(py, 0) & 7) != (upper ? f_pic : 7 - f_pic)) return false;
  const int um = Wrap(int(std::lround(u)), kRingPx);
  const int p8 = (um + 7) / 8, f = 8 * p8 - um;   // (the cell at the screen's left, the fine X: 8 * p8 - f = U)
  const int layer = upper ? row - 7 : 15 - row;
  const uint8_t* m = c64lite::Ram();
  *xs = upper ? f : 7 - f;
  for (int c = -1; c <= 40; ++c) {
    const int i = Wrap(upper ? p8 + c : p8 + 39 - c, kRing);
    const uint8_t t = m[0x8000 + layer * 0x400 + i];
    ch[c + 1] = upper ? t : uint8_t(t | 0xC0);
    cl[c + 1] = c64lite::Peek(uint16_t(0xD800 + row * 40 + std::clamp(c, 0, 39)));
  }
  return true;
}

// The energy warning (owner 2026-12-13: "a red pulse perhaps when the ship is within 10% of death"). The energy bars
// (InitializeEnergyBars): currEnergyTop $53B4 / currEnergyBottom $53B5 = the last cell's index (0-7) on rows 22 / 23
// from column 3 ($0773 / $079B); that cell's character $80 (full) .. $87 (an eighth): energy E = 8 * index + 8 -
// (char - $80), 1-64. One eighth less than 1: GilbyDiedBecauseEnergyDepleted; more than 64: GilbyDiesFromExcessEnergy.
// The flying gilby's: setToZeroIfOnUpperPlanet $4F57 (0 upper). Danger within 10% (6 eighths) of either end: E <= 6
// or E >= 59. Only in play: the main game's IRQ ($0314 = $6B52), not the attract demo (attractModeCountdown $7EE1),
// the progress chart (progressDisplaySelected $60EF), a death (gilbyHasJustDied $40D2) or a level restart ($59B9).
// Drawn as a red pulse over the border, fading a little way into the picture: a cosine, its period 30 frames at the
// edge of the danger zone down to 12 one step from death, stronger nearer; in over 4 frames, out over 12. Added on
// top: the game's own cues (the gilby's colour, the bars) as they are. Display state only.
bool g_warn_on = true;
struct Warn { double clock = -1, phase = 0; float env = 0, level = 0; };
Warn g_warn;
float EnergyDanger() {   // 0 safe, else (0, 1]: how near death
  const uint8_t* m = c64lite::Ram();
  if ((m[0x0314] | m[0x0315] << 8) != 0x6B52) return 0;
  if (m[0x7EE1] || m[0x60EF] || m[0x40D2] || m[0x59B9]) return 0;
  const bool lower = m[0x4F57] != 0;
  const int x = m[lower ? 0x53B5 : 0x53B4];
  if (x > 7) return 0;
  const int ch = m[(lower ? 0x079B : 0x0773) + x];
  if (ch < 0x80 || ch > 0x87) return 0;
  const int e = 8 * x + 8 - (ch - 0x80);
  constexpr int kZone = 6;   // (10% of the 64 eighths)
  if (e <= kZone) return float(kZone + 1 - e) / kZone;
  if (e >= 65 - kZone) return float(e - (64 - kZone)) / kZone;
  return 0;
}
void DrawWarning(lr::Frame& out, double clock) {
  Warn& w = g_warn;
  const double dt = w.clock < 0 ? 0 : std::clamp(clock - w.clock, 0.0, 5.0);
  w.clock = clock;
  const float d = g_warn_on ? EnergyDanger() : 0.f;
  if (d > 0) {
    if (w.env <= 0) w.phase = 0;
    w.level = d;
    w.env = float(std::min(1.0, w.env + dt / 4));
  } else {
    w.env = float(std::max(0.0, w.env - dt / 12));
  }
  if (w.env <= 0 || out.width == 0) return;
  const double period = 30 - 18 * (w.level - 1.f / 6) / (5.f / 6);
  w.phase += dt * 2 * 3.14159265358979 / period;
  const float a = w.env * (0.45f + 0.4f * w.level) * float(0.5 - 0.5 * std::cos(w.phase));
  const int S = int(out.width / c64lite::kPicW), W = int(out.width), H = int(out.height);
  const int x0 = c64lite::kScreenX * S, y0 = c64lite::kScreenY * S, x1 = x0 + 320 * S, y1 = y0 + 200 * S;
  const int fade = 10 * S;   // (into the picture)
  for (int y = 0; y < H; ++y) {
    uint32_t* row = &out.pixels[size_t(y) * W];
    const int dy = y < y0 ? 0 : y >= y1 ? 0 : std::min(y - y0, y1 - 1 - y) + 1;
    for (int x = 0; x < W; ++x) {
      const int dx = x < x0 ? 0 : x >= x1 ? 0 : std::min(x - x0, x1 - 1 - x) + 1;
      const int in = (dx == 0 || dy == 0) ? 0 : std::min(dx, dy);   // 0: the border
      if (in >= fade) { x = std::max(x, x1 - fade - 1); continue; }
      const float k = a * (in == 0 ? 1.f : 0.6f * (1.f - float(in) / fade));
      const uint32_t p = row[x];
      const float r = float(p >> 16 & 255), g = float(p >> 8 & 255), b = float(p & 255);
      const uint32_t nr = uint32_t(r + (255 - r) * k), ng = uint32_t(g * (1 - k)), nb = uint32_t(b * (1 - k));
      row[x] = (p & 0xFF000000u) | nr << 16 | ng << 8 | nb;
    }
  }
}

}  // namespace

void SetEnergyWarning(bool on) { g_warn_on = on; }

void Install() {
  Reset();
  c64lite::SetObserver(Observe, kFrameDone);
  c64lite::SetObserverInIrq(true);
  c64lite::SetSpriteShowOffset(ShowOffset);
  c64lite::SetTextRowFn(PlanetRow);
}

void Reset() {
  g_s = State{};
  for (auto& s : g_shown_star) s = glide::Shown{};
  for (auto& set : g_shown_ship)
    for (auto& s : set) s = glide::Shown{};
  g_shown_gilby = glide::Shown{};
  g_shown_clock = -1;
  g_active = false;
  g_warn = Warn{};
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
  for (int k = 0; k < kBands; ++k) glide::Correct(g_shown_star[k], old.star[k], g_s.star[k], g_shown_clock);
  for (int set = 0; set < 2; ++set)
    for (int i = 1; i <= 6; ++i)
      glide::Correct(g_shown_ship[set][i], old.ship[set][i], g_s.ship[set][i], g_shown_clock);
  glide::Correct(g_shown_gilby, old.gilby, g_s.gilby, g_shown_clock);
}

void SetShipFrom(const std::vector<uint8_t>*, double) {}

void Render(lr::Frame& out, double clock) {
  if (g_shown_clock >= 0) {
    const double dt = clock - g_shown_clock;
    for (auto& s : g_shown_star) glide::Decay(s, dt);
    for (auto& set : g_shown_ship)
      for (auto& s : set) glide::Decay(s, dt);
    glide::Decay(g_shown_gilby, dt);
  }
  g_shown_clock = clock;
  g_clock = clock;
  g_glide_clock = clock - 1e-6;
  g_pic = int(std::ceil(clock - 1e-6));
  g_active = g_s.seen >= 0 && clock - g_s.seen < 2.5;
  c64lite::RenderScreen(out, nullptr);
  g_active = false;
  DrawWarning(out, clock);
}

}  // namespace iaview
