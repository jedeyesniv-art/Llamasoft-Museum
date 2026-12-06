// ml_view.cpp - see ml_view.h.
//
// Mama Llama C64 (disasm/mamallama_decode.md). In a level (a6D24 = 0) the main loop (j41D7, flat out, ~70-150 passes a
// frame) moves the jump: Mama's Y offset f46AD (signed; 4 lines a step at first, then 3, 2, 1 - a step every ~1.7
// frames), the kids' a46AE / a46AF (copied from Mama's history 15 / 30 entries back). The raster IRQ's band 1 (line 96)
// places sprites 5-7 - reused there as Mama and the kids - from them each frame: Y = $9D / $B2 / $B2 + the offset,
// kept in $4977-$4979. Everything else moves every frame already (the IRQ: scroll, enemies, zapper).
// The view tracks the three offsets at every pass (glides up to 4 lines a step; more is drawn as the game has it) and
// draws sprites 5-7's band-1 showing at the glided Y less the Y the IRQ set.
#include "ml_view.h"

#include <algorithm>
#include <cmath>
#include <cstring>

#include "c64lite.h"
#include "glide.h"

namespace mlview {
namespace {

constexpr uint16_t kLoop = 0x41D7;
constexpr uint16_t kOffset[3] = {0x46AD, 0x46AE, 0x46AF};   // Mama, kid 1, kid 2: the jump offsets (signed)
constexpr uint16_t kShownY[3] = {0x4977, 0x4978, 0x4979};   // the Y the IRQ put in the sprite registers
constexpr int kBaseY[3] = {0x9D, 0xB2, 0xB2};
constexpr int kSprite[3] = {5, 6, 7};
constexpr int kBand1 = 90;   // (sprites 5-7 shown from here down are the llamas; above, the top band's decor)

struct State {
  glide::Track t[3];
  double seen = -1;   // the clock at the last pass
};
State g_s;
glide::Shown g_shown[3];
double g_shown_clock = -1;

bool InLevel() { return c64lite::Ram()[0x6D24] == 0; }
int Off(int i) { return int(int8_t(c64lite::Ram()[kOffset[i]])); }

void Observe(double clock) {
  g_s.seen = clock;
  const bool on = InLevel();
  for (int i = 0; i < 3; ++i) glide::Observe(g_s.t[i], on, 0, Off(i), clock, 2.5, nullptr, 1, 0, 4);
}

}  // namespace

void Install() {
  Reset();
  c64lite::SetObserver(Observe, kLoop);
}

void Reset() {
  g_s = State{};
  for (auto& s : g_shown) s = glide::Shown{};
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
}

void SetShipFrom(const std::vector<uint8_t>*, double) {}   // (the llamas glide with the game's steps)

void Render(lr::Frame& out, double clock) {
  if (g_shown_clock >= 0)
    for (auto& s : g_shown) glide::Decay(s, clock - g_shown_clock);
  g_shown_clock = clock;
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
  c64lite::RenderScreen(out, nullptr);
  for (int i : kSprite) c64lite::SetSpriteDrawOffset(i, 0, 0);
}

}  // namespace mlview
