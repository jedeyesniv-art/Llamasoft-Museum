// aa20_view.cpp - see aa20_view.h.
//
// Andes Attack VIC-20 (our disassembly: disasm/andesattack_vic20.asm; NOTES.md "Native Andes Attack"). The screen
// ($1000, 22 x 23; colour $9400) is a window on the landscape map ($3200 + window + row * $B0, 20 rows; the colour a
// character's low 3 bits): $02 is the window's left column ($41-$D9, wrapping). Every pass of the main loop ($1E00)
// counts $0C down; at 0 (every $0B passes: the speed) the window steps a cell ($02 +/- 1), the screen is copied from
// the map (s_1C00, most of a frame), and the objects move - the whole game moves on that tick. The ship is a 3 x 2
// block of characters at the screen pointer $07 / $08 (s_1E71), moving about the screen by cells.
// The view draws from the live screen (the laser and the explosions are drawn and erased inside a pass: a copy taken
// between passes would miss them). The camera (the window's column, unwrapped, sampled at each pass) and the ship (its
// cell, sampled there too) glide behind as the other views' things do, a step lasting $0B passes. Each playfield row is
// shifted by the camera's glide for the window it shows - the old one or the new while s_1C00 is part way (whichever
// the row's cells match on the map; a row the same in both can't tear), the cell scrolled in drawn from the map. The
// ship's cells show the map under them and the ship (its characters as last sampled) is drawn opaque, as its cells
// are, at its glided place; not while its cells show anything but the ship or the map (an explosion). The other objects
// (aliens, llamas, shots) are drawn as the screen has them: they ride the smooth scroll and keep their own (rare) cell
// steps.
#include "aa20_view.h"

#include <algorithm>
#include <cmath>
#include <cstring>
#include <iterator>

#include "glide.h"
#include "vic20lite.h"

namespace aa20view {
namespace {

constexpr uint16_t kMainLoop = 0x1E00;
constexpr int kCols = 22, kRows = 23, kField = 20, kCells = kCols * kRows;
constexpr uint16_t kScreen = 0x1000, kColour = 0x9400, kMap = 0x3200, kMapStride = 0xB0;
constexpr int kWinN = 0xD9 - 0x41 + 1;   // the window's columns ($41-$D9: 153), wrapping
// The aliens (and llamas): slots of 4 at $227A (x: the map column less $40, y: the row, state, the character under
// it), $17 of them; each written into the map ($3240 + x + y * $B0: s_22E0) and so onto the screen by the copy.
constexpr uint16_t kSlots = 0x227A;
constexpr int kMaxSlots = 16;

struct State {
  glide::Track cam, ship;
  double seen = -1;           // the clock at the main loop's last pass
  double pass_dt = 0.0867;    // frames a pass takes (measured)
  int cam_x = 0;              // the window's column, unwrapped
  uint8_t win = 0;            // $02 then
  bool ship_ok = false;       // the ship's block found at (ship_c, ship_r) then
  int ship_c = 0, ship_r = 0;
  uint8_t ship_ch[6], ship_cl[6];
  glide::Track al[kMaxSlots];   // the aliens: world column (the camera's count + the screen column) and row
  int al_n = 0;
};
State g_s;
glide::Shown g_cam_shown, g_ship_shown;
double g_shown_clock = -1;

bool ShipChar(uint8_t c) { return c >= 0xA8 && c <= 0xBF; }

// Frames a step takes: $0B passes (the speed).
double StepFrames() {
  const uint8_t speed = vic20lite::Ram()[0x0B];
  return (speed >= 1 && speed <= 0x40 ? speed : 0x30) * g_s.pass_dt;
}

void Observe(double clock) {
  const uint8_t* m = vic20lite::Ram();
  if (g_s.seen >= 0) {
    const double d = clock - g_s.seen;
    if (d > 0.01 && d < 1) g_s.pass_dt = g_s.pass_dt * 0.9 + d * 0.1;
  }
  const bool fresh = g_s.seen < 0 || clock - g_s.seen > 2;   // back in the loop after the title / a death
  g_s.seen = clock;
  const uint8_t win = m[0x02];
  if (fresh) {
    g_s.cam_x = 0;
  } else {
    int d = int(win) - int(g_s.win);
    if (d < -kWinN / 2) d += kWinN;
    if (d > kWinN / 2) d -= kWinN;
    g_s.cam_x += d;
  }
  g_s.win = win;
  const int off = (m[0x07] | m[0x08] << 8) - kScreen;
  g_s.ship_ok = false;
  if (off >= 0 && off < kCols * kField) {
    g_s.ship_c = off % kCols;
    g_s.ship_r = off / kCols;
    g_s.ship_ok = g_s.ship_c + 2 < kCols && g_s.ship_r + 1 < kField;
    for (int k = 0; g_s.ship_ok && k < 6; ++k) {
      const int cell = (g_s.ship_r + k / 3) * kCols + g_s.ship_c + k % 3;
      g_s.ship_ch[k] = m[kScreen + cell];
      g_s.ship_cl[k] = vic20lite::Peek(uint16_t(kColour + cell)) & 15;
      if (!ShipChar(g_s.ship_ch[k])) g_s.ship_ok = false;
    }
  }
  const double step = StepFrames();
  glide::Observe(g_s.cam, true, g_s.cam_x, 0, clock, step, nullptr, 8, step);
  // (the ship: a turn carries it several cells in a step - glided too, owner 2026-12-14 "the ship turning ... not
  // smooth"; a bigger move, a new life, is placed)
  glide::Observe(g_s.ship, g_s.ship_ok, g_s.ship_c, g_s.ship_r, clock, step, nullptr, 8, step, 6);
  // the aliens (owner 2026-12-14, Defenda: "enemies step and jitter"): each slot's place, glided as the ship
  const int n = std::clamp(int(m[0x17]), 0, kMaxSlots);
  g_s.al_n = n;
  for (int k = 0; k < kMaxSlots; ++k) {
    const uint8_t x = m[kSlots + 4 * k], y = m[kSlots + 4 * k + 1];
    const bool live = k < n && y < kField && x != 0 && x != 0xFF;
    int c = 0x40 + int(x) - int(win);
    while (c < -kWinN / 2) c += kWinN;
    while (c > kWinN / 2) c -= kWinN;
    glide::Observe(g_s.al[k], live, g_s.cam_x + c, y, clock, step, nullptr, 8, step, 2);
  }
}

// An alien's cell on the screen now (-1: not on it), for a row showing window `win`.
int AlienCell(int k, uint8_t win) {
  const uint8_t* m = vic20lite::Ram();
  const uint8_t x = m[kSlots + 4 * k], y = m[kSlots + 4 * k + 1];
  if (y >= kField || x == 0 || x == 0xFF) return -1;
  int c = 0x40 + int(x) - int(win);
  while (c < 0) c += kWinN;
  while (c >= kWinN) c -= kWinN;
  return c < kCols ? int(y) * kCols + c : -1;
}

// The map's character at (row, column from window `win`'s left - -1 and 22 the cells either side).
uint8_t MapChar(uint8_t win, int row, int c) {
  const int a = kMap + row * kMapStride + int(win) + c;
  return vic20lite::Ram()[a & 0x3FFF];
}

// The picture's rows: the window each shows; the ship's cells to show as the map; the aliens' cells, what's under them.
uint8_t g_row_win[kField];
bool g_hide[kCells];
int16_t g_under[kCells];
bool g_edge = false;   // the swap: the edge render (column 0: the cell left of the row's window, 21: the one right)
bool SwapCell(int cell, uint8_t* ch, uint8_t* cl) {
  if (cell < 0 || cell >= kCells) return false;
  const int r = cell / kCols, c = cell % kCols;
  if (r >= kField) return false;
  if (g_edge) {
    if (c != 0 && c != kCols - 1) return false;
    *ch = MapChar(g_row_win[r], r, c == 0 ? -1 : kCols);
  } else {
    if (g_under[cell] >= 0) {
      *ch = uint8_t(g_under[cell]);
    } else {
      if (!g_hide[cell]) return false;
      *ch = MapChar(g_row_win[r], r, c);
    }
  }
  *cl = *ch & 7;
  return true;
}

lr::Frame g_scratch;
std::vector<uint32_t> g_row;

}  // namespace

void Install() {
  Reset();
  vic20lite::SetObserver(Observe, kMainLoop);
}

void Reset() {
  g_s = State{};
  g_cam_shown = glide::Shown{};
  g_ship_shown = glide::Shown{};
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
  if (old.cam_x != g_s.cam_x && std::abs(old.cam.cx - g_s.cam.cx) > 2) {
    g_cam_shown = glide::Shown{};   // (a different count: a new life - nothing to ease)
  } else {
    glide::Correct(g_cam_shown, old.cam, g_s.cam, g_shown_clock);
  }
  glide::Correct(g_ship_shown, old.ship, g_s.ship, g_shown_clock);
}

void SetShipFrom(const std::vector<uint8_t>*, double) {}   // (the ship steps with the game's tick, as the camera)

void Render(lr::Frame& out, double clock) {
  if (g_shown_clock >= 0) {
    glide::Decay(g_cam_shown, clock - g_shown_clock);
    glide::Decay(g_ship_shown, clock - g_shown_clock);
  }
  g_shown_clock = clock;
  // the main loop stopped (the title, a death, between waves) for longer than a step: any glide's over - the screen
  // as it is (it may not be the map's window at all). Shorter stops (a long pass: the laser's sound) keep the look.
  if (g_s.seen < 0 || clock - g_s.seen > StepFrames() + 1) {
    vic20lite::RenderScreen(out, nullptr);
    return;
  }
  const uint8_t* m = vic20lite::Ram();
  // each row's window: the one sampled, or $02 now if the row matches that better (the copy's got past it)
  const uint8_t now = m[0x02];
  int d_now = int(now) - int(g_s.win);
  if (d_now < -kWinN / 2) d_now += kWinN;
  if (d_now > kWinN / 2) d_now -= kWinN;
  int row_dx[kField];
  for (int r = 0; r < kField; ++r) {
    g_row_win[r] = g_s.win;
    row_dx[r] = 0;
    if (d_now == 0 || std::abs(d_now) > 1) continue;
    int old_n = 0, new_n = 0;
    for (int c = 0; c < kCols; ++c) {
      const uint8_t a = MapChar(g_s.win, r, c), b = MapChar(now, r, c);
      if (a == b) continue;
      const uint8_t s = m[kScreen + r * kCols + c];
      old_n += s == a;
      new_n += s == b;
    }
    if (new_n > old_n) {
      g_row_win[r] = now;
      row_dx[r] = d_now;
    }
  }
  // the ship: drawn while its cells show the ship (or the map: the copy's been over them, it's redrawn next)
  std::fill(std::begin(g_hide), std::end(g_hide), false);
  bool ship = g_s.ship_ok && g_s.ship.live;
  bool any_ship = false;
  for (int k = 0; ship && k < 6; ++k) {
    const int r = g_s.ship_r + k / 3, c = g_s.ship_c + k % 3, cell = r * kCols + c;
    const uint8_t s = m[kScreen + cell];
    if (ShipChar(s)) any_ship = true;
    else if (s != MapChar(g_row_win[r], r, c)) ship = false;
  }
  if (ship && !any_ship && clock - g_s.seen > 0.5) ship = false;
  if (ship) {
    // its cells, sampled and now (it may have moved since the sample), show the map
    const int off = (m[0x07] | m[0x08] << 8) - kScreen;
    for (int k = 0; k < 6; ++k) {
      const int cell = (g_s.ship_r + k / 3) * kCols + g_s.ship_c + k % 3;
      if (ShipChar(m[kScreen + cell])) g_hide[cell] = true;
      const int cell2 = off + (k / 3) * kCols + k % 3;
      if (off >= 0 && cell2 < kCols * kField && ShipChar(m[kScreen + cell2])) g_hide[cell2] = true;
    }
  }
  // the aliens: each shown on the screen (its cell holds the map's character for it) is drawn at its glided place, its
  // cell showing what's under it ($227D); one that isn't (exploding, being drawn) is left as the screen has it
  std::fill(std::begin(g_under), std::end(g_under), int16_t(-1));
  struct Al { int k; uint8_t ch, cl; };
  Al als[kMaxSlots];
  int na = 0;
  for (int k = 0; k < g_s.al_n && k < kMaxSlots; ++k) {
    if (!g_s.al[k].live) continue;
    const uint8_t y = m[kSlots + 4 * k + 1];
    if (y >= kField) continue;
    const int cell = AlienCell(k, g_row_win[y]);
    if (cell < 0 || g_hide[cell]) continue;
    const uint8_t ch = m[kScreen + cell];
    const uint8_t x = m[kSlots + 4 * k];
    const uint8_t on_map = vic20lite::Ram()[(0x3240 + x + y * kMapStride) & 0x3FFF];
    if (ch != on_map || ch == 0x20) continue;
    g_under[cell] = m[kSlots + 4 * k + 3];
    als[na++] = {k, ch, uint8_t(vic20lite::Peek(uint16_t(kColour + cell)) & 15)};
  }
  g_edge = false;
  vic20lite::RenderScreen(out, SwapCell);
  // the camera's glide: where each row's window is less where the display has the camera (VIC pixels; + = right).
  // If the window's stepped since the sample (in that pass - the next sample will see it; or the loop's stopped, a
  // death), its glide starts from that pass (on a copy: the tracks are the samples' alone).
  glide::Track cam = g_s.cam;
  if (d_now != 0 && std::abs(d_now) <= 1)
    glide::Observe(cam, true, g_s.cam_x + d_now, 0, g_s.seen, StepFrames(), nullptr, 8, StepFrames());
  float cx = 0, cy = 0;
  glide::PosAt(cam, clock, &cx, &cy);
  cx += g_cam_shown.ox;
  bool edge_done = false;
  const int x0 = vic20lite::kScreenX, w = kCols * 16;
  g_row.resize(size_t(w));
  for (int r = 0; r < kField; ++r) {
    float shift = float((g_s.cam_x + row_dx[r]) * 8) - cx;
    if (std::fabs(shift) > 8) shift = shift > 0 ? 8.f : -8.f;
    const int sp = int(std::lround(shift * 2));   // picture pixels
    if (sp == 0) continue;
    if (!edge_done) {
      g_edge = true;
      vic20lite::RenderScreen(g_scratch, SwapCell);
      g_edge = false;
      edge_done = true;
    }
    for (int py = vic20lite::kScreenY + r * 8; py < vic20lite::kScreenY + r * 8 + 8; ++py) {
      uint32_t* row = &out.pixels[size_t(py) * out.width + x0];
      const uint32_t* edge = &g_scratch.pixels[size_t(py) * g_scratch.width + x0];
      for (int x = 0; x < w; ++x) {
        const int src = x - sp;
        g_row[size_t(x)] = src < 0 ? edge[src + 16] : src >= w ? edge[w - 16 + (src - w)] : row[src];
      }
      std::copy(g_row.begin(), g_row.end(), row);
    }
  }
  if (glide::g_log) {   // (tests: --enemylog) the beams' cells and the aliens as drawn, the falling things, the shots
    std::fprintf(glide::g_log, "A,%.3f,%d,%d", clock, now, m[0x17]);
    std::fprintf(glide::g_log, ",B");
    for (int c = 0; c < kCols * kField; ++c)
      if (m[kScreen + c] == 0x47) {
        const float sh = float((g_s.cam_x + row_dx[c / kCols]) * 8) - cx;
        std::fprintf(glide::g_log, " %.1f:%d", c % kCols * 8 + std::clamp(sh, -8.f, 8.f), c / kCols * 8);
      }
    std::fprintf(glide::g_log, ",E");
    for (int k = 0; k < g_s.al_n && k < kMaxSlots; ++k) {
      float ax = -999, ay = -999;
      if (g_s.al[k].live) glide::PosAt(g_s.al[k], clock, &ax, &ay), ax -= cx;
      bool drawn = false;
      for (int i = 0; i < na; ++i) drawn |= als[i].k == k;
      std::fprintf(glide::g_log, " %d:%.1f:%.1f:%d:%d:%d", m[kSlots + 4 * k + 2], ax, ay, drawn, m[kSlots + 4 * k], m[kSlots + 4 * k + 1]);
    }
    std::fprintf(glide::g_log, ",F");
    for (int k = 0; k < 16; ++k) {
      const int row = m[0x27A4 + 4 * k], sc = 0x40 + m[0x27A3 + 4 * k] - (row < kField ? g_row_win[row] : now);
      const float sh = row < kField ? std::clamp(float((g_s.cam_x + row_dx[row]) * 8) - cx, -8.f, 8.f) : 0;
      std::fprintf(glide::g_log, " %d:%.1f:%d:%d", m[0x27A5 + 4 * k], sc * 8 + sh, row * 8, sc >= 0 && sc < kCols && row < kField ? m[kScreen + row * kCols + sc] : 0);
    }
    std::fprintf(glide::g_log, ",S");
    for (int k = 0; k < 4; ++k)
      std::fprintf(glide::g_log, " %d:%d:%d", (m[0x2087 + 4 * k] | m[0x2088 + 4 * k] << 8) - kScreen, m[0x2089 + 4 * k], m[0x208A + 4 * k]);
    std::fprintf(glide::g_log, ",%d,%d,", g_s.ship_c, g_s.ship_r);
    for (int c = 0; c < 6; ++c) std::fprintf(glide::g_log, "%c", m[0x11BD + c] >= 0x30 && m[0x11BD + c] < 0x3A ? m[0x11BD + c] : '?');
    std::fprintf(glide::g_log, "\n");
  }
  for (int i = 0; i < na; ++i) {   // (their world place less the camera's)
    float ax = 0, ay = 0;
    glide::PosAt(g_s.al[als[i].k], clock, &ax, &ay);
    const int px = int(std::lround(ax - cx)), py = int(std::lround(ay));
    if (px < 0 || px > (kCols - 1) * 8) continue;   // (inside the screen: the border is not the field)
    vic20lite::DrawGlyph(out, px, py, als[i].ch, als[i].cl);
  }
  if (ship) {
    float x = 0, y = 0;
    glide::PosAt(g_s.ship, clock, &x, &y);
    x += g_ship_shown.ox;
    y += g_ship_shown.oy;
    const int px = int(std::lround(x)), py = int(std::lround(y));
    for (int k = 0; k < 6; ++k)
      // (see-through: the hills show round it - owner 2026-12-14, "a black box around our ship ... over the hills")
      vic20lite::DrawGlyph(out, px + (k % 3) * 8, py + (k / 3) * 8, g_s.ship_ch[k], g_s.ship_cl[k]);
  }
}

}  // namespace aa20view
