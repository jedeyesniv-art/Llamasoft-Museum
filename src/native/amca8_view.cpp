// amca8_view.cpp - see amca8_view.h. The game's code: mwenge's reference/attackofthemutantcamels/src/atari800/aomc.asm
// (its addresses are where the code runs: the .xex loads it at $3000 and the game moves it down).
#include "amca8_view.h"

#include <algorithm>
#include <cmath>
#include <cstdlib>
#include <cstring>

#include "atarilite.h"
#include "glide.h"

namespace amca8view {
namespace {

using atarilite::kPicH;
// UpdateShipDirectionAndSpeed (DEC aCD: every pass of GamePlayLoop) - the jet's X read here, a pass at a time.
constexpr uint16_t kShipPass = 0x1DA6;
constexpr uint16_t kShipX = 0xCA;   // currentXPosition: HPOSP0 / HPOSM0 below the radar (the DLI's), 2 a step
// The jet's rows: player 0 and missile 0 below the radar (P0 above it is the radar's blip, placed by the VBI).
constexpr int kShipRow0 = 40;   // picture rows (scan line 48 on)
// The pyramids' rows repeat every 44 bytes (11 coarse steps of 4: ScrollPyramids / ResetScrollingPyramids) = 176
// colour clocks; a row's scroll in colour clocks: HSCROL - LMS x 4 (modulo that).
constexpr int kScrollPeriod = 176;
constexpr int kMaxMove = 24;   // colour clocks a frame: more is a jump (a new place, a wrap), not drawn between

struct State {
  glide::Track ship;
  double seen = -1;   // the last pass of the play loop
  uint8_t held = 0;   // left / right as the stick had them at the last pass (kLeft, kRight)
  uint8_t tap = 0;    // a push begun since the game last read the stick
};
State g_state;

// EVERY TAP COUNTS (owner 2026-12-29: "so it feels fair"): the game reads left / right once a speed step, every 1024
// passes (~5.7 frames), so a shorter tap was often never seen (2 frames: 4 of 6 lost). A push begun since the last read and
// let go before this one is put back in STICK0 for it: read once. (A stick still held is read as ever.)
constexpr uint16_t kStick0 = 0x0278, kPassCount = 0xCD, kStepCount = 0xD4;
constexpr uint8_t kLeft = 0x04, kRight = 0x08, kSides = kLeft | kRight;   // (0 = pushed)
bool g_every_tap = false;

void EveryTap() {
  uint8_t* m = atarilite::RamW();
  const uint8_t now = uint8_t(~m[kStick0]) & kSides;
  if (const uint8_t begun = now & ~g_state.held) g_state.tap = begun;
  g_state.held = now;
  if (m[kPassCount] != 1 || m[kStepCount] != 1) return;
  if (g_every_tap && !now && g_state.tap) {   // (the VBI writes STICK0 anew each frame)
    m[kStick0] &= uint8_t(~g_state.tap);
    g_state.held = g_state.tap;   // (ours till then: no new push)
  }
  g_state.tap = 0;
}

void Observe(double clock) {
  const uint8_t x = atarilite::Ram()[kShipX];
  // (a cell = 2 colour clocks: the jet's step, every 256 passes - measured 1.27-1.71 frames apart, ~1.45)
  glide::Observe(g_state.ship, true, x / 2, 0, clock, 1.45, nullptr, 2);
  g_state.seen = clock;
  EveryTap();
}

int Wrap(int d, int period) {
  d %= period;
  if (d >= period / 2) d -= period;
  if (d < -period / 2) d += period;
  return d;
}

// The first row from `from` on with player 0's bits (-1: none).
int Top(const atarilite::RowInfo* rows, int from) {
  for (int py = from; py < kPicH; ++py)
    if (rows[py].graf[0]) return py;
  return -1;
}

}  // namespace

void Install() {
  Reset();
  atarilite::SetObserver(Observe, kShipPass);
}

void Reset() { g_state = State{}; }
void SetEveryTap(bool on) { g_every_tap = on; }

void Snapshot(std::vector<uint8_t>& out) {
  const uint8_t* p = reinterpret_cast<const uint8_t*>(&g_state);
  out.assign(p, p + sizeof g_state);
}
void Restore(const std::vector<uint8_t>& in) {
  if (in.size() == sizeof g_state) std::memcpy(&g_state, in.data(), sizeof g_state);
}
void Reconcile(const std::vector<uint8_t>&) {}
void SetShipFrom(const std::vector<uint8_t>*, double) {}

void Render(lr::Frame& out, double clock) {
  static atarilite::RowInfo cur[kPicH], was[kPicH];
  static atarilite::RowTween tw[kPicH];
  bool ok = true;
  for (int py = 0; py < kPicH && ok; ++py) ok = atarilite::Row(py, false, &cur[py]) && atarilite::Row(py, true, &was[py]);
  if (!ok) {   // (no frame before: just loaded)
    atarilite::RenderScreen(out, nullptr);
    return;
  }
  // how far between the frame before (0) and the last (1) the picture is
  const double now = atarilite::Clock();
  const double f = std::clamp(clock - (now - 1.0), 0.0, 1.0), back = 1.0 - f;
  for (int py = 0; py < kPicH; ++py) {
    const atarilite::RowInfo &c = cur[py], &w = was[py];
    atarilite::RowTween& t = tw[py];
    t = atarilite::RowTween{};
    // the fine-scrolled rows (the pyramids): back along their move
    if (c.hscrol >= 0 && w.hscrol >= 0 && c.mode == w.mode) {
      const int d = Wrap((c.hscrol - c.addr * 4) - (w.hscrol - w.addr * 4), kScrollPeriod);
      if (std::abs(d) <= kMaxMove) t.pf_dx = int(std::lround(-d * back * 2.0));
    }
    // players and missiles: between their places (the camel, the shots ...)
    for (int n = 0; n < 8; ++n) {
      const bool on = n < 4 ? c.graf[n] != 0 : (c.graf[4] >> ((n - 4) * 2) & 3) != 0;
      const int d = int(c.hpos[n]) - int(w.hpos[n]);
      if (on && d && std::abs(d) <= kMaxMove) t.x2[n] = int(std::lround((c.hpos[n] - d * back) * 2.0));
    }
  }
  // The jet, in play: its drift a glide (the game's steps come between frames, unevenly), its climb and dive between
  // the two frames' rows.
  if (g_state.seen >= now - 1.5 && g_state.ship.live) {
    float sx = 0, sy = 0;
    glide::PosAt(g_state.ship, clock, &sx, &sy);   // (colour clocks)
    const int x2 = int(std::lround(sx * 2.0f));
    const int top_c = Top(cur, kShipRow0), top_w = Top(was, kShipRow0);
    const int dy = top_c >= 0 && top_w >= 0 ? top_c - top_w : 0;
    const int shift = std::abs(dy) <= 12 ? int(std::lround(dy * back)) : 0;
    for (int py = kShipRow0; py < kPicH; ++py) {
      atarilite::RowTween& t = tw[py];
      const atarilite::RowInfo& c = cur[py];
      if (shift) {
        const int from = py + shift;
        t.graf_from[0] = from >= kShipRow0 ? from : kPicH;   // (above the jet's rows: nothing)
        t.graf_from[4] = t.graf_from[0];
      }
      if (c.hpos[0] == atarilite::Ram()[kShipX] || std::abs(int(c.hpos[0]) - int(sx)) <= kMaxMove) {
        t.x2[0] = x2;
        if (c.hpos[4] == c.hpos[0]) t.x2[4] = x2;   // (missile 0: the jet's own, where it is)
      }
    }
  }
  atarilite::RenderTween(out, tw);
}

}  // namespace amca8view
