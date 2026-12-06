// amc_view.cpp - see amc_view.h.
//
// Attack of the Mutant Camels C64 (mwenge's source: reference/attackofthemutantcamels/src/c64/amc.asm; NOTES.md
// "Native Attack of the Mutant Camels"). The mountains are screen rows 11-14 ($05B8 on): DrawLandscape ($1196) writes
// each row from its table (landscapeRow0..3: $21FF $2227 $224F $2277, entries 1..40) - column c shows entry
// landscapePosition ($10) - 39 + c, wrapped into 1..40: the 40 entries go round the 40 columns, a rotation. MoveLandscape
// steps landscapePosition by one (+1 flying right: the mountains move left a cell) then redraws: at full speed a step
// every ~3.3 frames (8 pixels at once), faster in the hyperdrive (its own loop: MainHyperDriveLoop - the view watches
// DrawLandscape itself, which both loops reach).
// The view tracks the position, unwrapped, as a glide (cells); a row is drawn by the view - from its table, shifted to
// the glided place, the cells at the edges going round - only while the screen shows that row exactly as the table
// gives it at the game's position - or, each cell, at the one before (DrawLandscape part way through: a row half
// redrawn is drawn whole); anything else there is drawn as the game has it.
#include "amc_view.h"

#include <cmath>
#include <cstring>

#include "c64lite.h"
#include "glide.h"

namespace amcview {
namespace {

constexpr uint16_t kDrawLandscape = 0x1196;
constexpr uint16_t kPosition = 0x10;              // landscapePosition, 1..40
constexpr uint16_t kRowTable[4] = {0x21FF, 0x2227, 0x224F, 0x2277};   // entry i at table + i
constexpr uint16_t kRowScreen = 0x05B8;           // row 11, column 0 (screen $0400)
constexpr int kTopRow = 11, kRows = 4, kCols = 40, kWidth = 40;
constexpr uint8_t kSpace = 0x20;

struct State {
  glide::Track t;
  int cam = 0;      // the position, unwrapped (cells)
  int last_p = 0;   // landscapePosition at the last step (0: none yet)
  int prev_p = 0;   // ... and before it (DrawLandscape part way: a row's cells show one or the other)
};
State g_s;
glide::Shown g_shown;
double g_shown_clock = -1;

int Wrap(int i) { return ((i - 1) % kWidth + kWidth) % kWidth + 1; }   // into 1..40

void Observe(double clock) {   // DrawLandscape: landscapePosition is the new one, the rows not yet written
  const int p = c64lite::Ram()[kPosition];
  if (p < 1 || p > kWidth) return;
  if (g_s.last_p == 0) {
    g_s.cam = p;
  } else {
    int d = p - g_s.last_p;
    if (d > kWidth / 2) d -= kWidth;
    if (d < -kWidth / 2) d += kWidth;
    g_s.cam += d;
  }
  g_s.prev_p = g_s.last_p ? g_s.last_p : p;
  g_s.last_p = p;
  glide::Observe(g_s.t, true, g_s.cam, 0, clock, 4.0);
}

bool g_swap[kRows];
bool SwapCell(int cell, uint8_t* ch, uint8_t*) {
  const int r = cell / kCols - kTopRow;
  if (r < 0 || r >= kRows || !g_swap[r]) return false;
  *ch = kSpace;
  return true;
}

int g_base = 0;   // the glided place, in pixels from the game's: pixel px shows the game's pixel px + g_base
int g_p = 1;      // landscapePosition as the picture has it
uint8_t g_col[kRows];

void Under(lr::Frame& out) {
  const uint8_t* m = c64lite::Ram();
  const int k0 = int(std::floor(g_base / 8.0));
  for (int r = 0; r < kRows; ++r) {
    if (!g_swap[r]) continue;
    for (int k = k0; k <= k0 + kCols; ++k) {   // the game's column k (beyond the edges: going round)
      const uint8_t ch = m[kRowTable[r] + Wrap(g_p - (kCols - 1) + k)];
      c64lite::DrawGlyphClipped(out, k * 8 - g_base, (kTopRow + r) * 8, ch, g_col[r], 0, kCols * 8);
    }
  }
}

}  // namespace

void Install() {
  Reset();
  c64lite::SetObserver(Observe, kDrawLandscape);
}

void Reset() {
  g_s = State{};
  g_shown = glide::Shown{};
  g_shown_clock = -1;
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
  if (old.cam - old.t.cx != g_s.cam - g_s.t.cx) { g_shown = glide::Shown{}; return; }
  glide::Correct(g_shown, old.t, g_s.t, g_shown_clock);
}

void SetShipFrom(const std::vector<uint8_t>*, double) {}   // (the ship is a sprite: the machine draws it)

void Render(lr::Frame& out, double clock) {
  if (g_shown_clock >= 0) glide::Decay(g_shown, clock - g_shown_clock);
  g_shown_clock = clock;
  for (bool& s : g_swap) s = false;
  const uint8_t* m = c64lite::Ram();
  const int p = m[kPosition];
  if (g_s.t.live && p == g_s.last_p) {
    float x = 0, y = 0;
    glide::PosAt(g_s.t, clock, &x, &y);
    g_base = int(std::lround(x + g_shown.ox)) - g_s.cam * 8;
    g_p = p;
    if (g_base != 0) {
      for (int r = 0; r < kRows; ++r) {
        bool same = true;
        const uint8_t col = c64lite::Peek(uint16_t(0xD800 + (kTopRow + r) * kCols)) & 15;
        for (int c = 0; c < kCols && same; ++c) {
          const uint8_t ch = m[kRowScreen + r * kCols + c];
          same = (ch == m[kRowTable[r] + Wrap(p - (kCols - 1) + c)] ||
                  ch == m[kRowTable[r] + Wrap(g_s.prev_p - (kCols - 1) + c)]) &&
                 (c64lite::Peek(uint16_t(0xD800 + (kTopRow + r) * kCols + c)) & 15) == col;
        }
        g_swap[r] = same;
        g_col[r] = col;
      }
    }
  }
  c64lite::RenderScreen(out, SwapCell, Under);
}

}  // namespace amcview
