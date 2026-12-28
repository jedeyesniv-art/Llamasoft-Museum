// zxlite.cpp - a 48K ZX Spectrum (zxlite.h).
#include "zxlite.h"

#include <algorithm>
#include <cmath>
#include <cstring>
#include <fstream>
#include <iterator>

#include "libretro.h"

#define CHIPS_IMPL
#if defined(__clang__)
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wgnu-anonymous-struct"
#pragma clang diagnostic ignored "-Wnested-anon-types"
#pragma clang diagnostic ignored "-Wunused-parameter"
#pragma clang diagnostic ignored "-Wmissing-field-initializers"
#endif
#include "chips/z80.h"
#if defined(__clang__)
#pragma clang diagnostic pop
#endif

namespace zxlite {
namespace {

constexpr uint16_t kBeeperLo = 0x03B5, kBeeperHi = 0x03F8;   // the ROM's BEEPER routine (BEEP's tone loop)
constexpr int kLineT = 224;
constexpr int kScreenT = 14335;   // the first screen line's first contended T-state (48K)
constexpr int kPassOutLine = 1400000;   // T-states without a pass: out of the main loop (the title, a level's end)

struct State {
  z80_t cpu;
  uint64_t pins;
  uint8_t mem[0x10000];
  uint64_t mt;           // machine time (T-states): the frames, the interrupt, the contention, the sound
  uint64_t frame_end;    // machine time this frame ends
  uint64_t int_frame;    // the last frame an interrupt was raised for
  int int_left;          // T-states the interrupt line is still held
  uint8_t border;
  uint8_t fe;            // the last OUT to port $FE (bit 4: the beeper)
  uint8_t joy;           // Kempston: right left down up fire (bits 0-4), active high
  int flash;             // frames, for FLASH (16 on, 16 off)
  double clock;
  // the pass clock (SetPassLine)
  bool pass_on;
  uint64_t pass_mt;
  int pass_real;
  uint16_t pass_last_line;
  int pass_hist[64];
  int64_t pass_sum;
  int pass_n, pass_ring;
  uint64_t frame_start;  // machine time this frame started (the clock's frame fraction: from here, capped at 1)
  uint16_t mark_pc;      // SetMarkPc
  double mark_time;
  // the beeper's sound: integrated over each sample's time
  double snd_t;          // machine time integrated to
  double snd_next;       // ... this sample ends
  double snd_acc;
  double hp_x, hp_y;     // a DC-blocking high-pass (as a speaker's coupling)
};
State g;
uint8_t g_rom[0x4000];
bool g_rom_ok = false;
std::string g_rom_dir;
bool (*g_keys)(unsigned) = nullptr;
bool g_quiet = false;
void (*g_observer)(double) = nullptr;
uint16_t g_pass_line = 0;
int g_pass_t = 0;
double g_pass_scale = 1.0;
lr::Frame g_frame;
std::vector<int16_t> g_audio;
constexpr double kSampleT = kClock / 48000.0;

const uint32_t kPalette[16] = {0x000000, 0x0000C6, 0xC60000, 0xC600C6, 0x00C600, 0x00C6C6, 0xC6C600, 0xC6C6C6,
                               0x000000, 0x0000FF, 0xFF0000, 0xFF00FF, 0x00FF00, 0x00FFFF, 0xFFFF00, 0xFFFFFF};

// --- the keyboard: 8 half-rows, address bits A8-A15 low select them, bits 0-4 read (low = pressed) ----------------
// kRows[half-row][bit]: RETROK codes; CAPS SHIFT and SYMBOL SHIFT marked 1 / 2.
constexpr unsigned kCaps = 1, kSym = 2;
const unsigned kRows[8][5] = {{kCaps, 'z', 'x', 'c', 'v'}, {'a', 's', 'd', 'f', 'g'}, {'q', 'w', 'e', 'r', 't'},
                              {'1', '2', '3', '4', '5'},   {'0', '9', '8', '7', '6'}, {'p', 'o', 'i', 'u', 'y'},
                              {RETROK_RETURN, 'l', 'k', 'j', 'h'}, {RETROK_SPACE, kSym, 'm', 'n', 'b'}};
bool Held(unsigned k) { return g_keys && g_keys(k); }
bool KeyDown(unsigned code) {
  if (code == kCaps)   // (the PC's cursor keys and backspace: CAPS SHIFT with 5-8 / 0)
    return Held(RETROK_LSHIFT) || Held(RETROK_RSHIFT) || Held(RETROK_BACKSPACE) || Held(RETROK_LEFT) ||
           Held(RETROK_RIGHT) || Held(RETROK_UP) || Held(RETROK_DOWN);
  if (code == kSym) return Held(RETROK_LCTRL) || Held(RETROK_RCTRL);
  if (Held(code)) return true;
  switch (code) {
    case '0': return Held(RETROK_BACKSPACE);
    case '5': return Held(RETROK_LEFT);
    case '6': return Held(RETROK_DOWN);
    case '7': return Held(RETROK_UP);
    case '8': return Held(RETROK_RIGHT);
    default: return false;
  }
}
uint8_t ReadKeyboard(uint16_t port) {
  uint8_t v = 0x1F;
  for (int r = 0; r < 8; ++r)
    if (!(port >> (8 + r) & 1))
      for (int b = 0; b < 5; ++b)
        if (KeyDown(kRows[r][b])) v &= uint8_t(~(1u << b));
  // bits 5 / 7 high; bit 6 (EAR) follows the last OUT's bit 4 (an issue 3 machine with no tape playing)
  return uint8_t(v | 0xA0 | ((g.fe & 0x10) ? 0x40 : 0));
}

// The ULA's contention: the extra T-states an access to $4000-$7FFF (or the ULA's port) waits at this moment.
int Contention() {
  const int ft = int(g.mt % uint64_t(kFrameT)) - kScreenT;
  if (ft < 0 || ft >= 192 * kLineT || ft % kLineT >= 128) return 0;
  static const int kDelay[8] = {6, 5, 4, 3, 2, 1, 0, 0};
  return kDelay[ft % 8];
}

// --- the beeper ----------------------------------------------------------------------------------------------------
double Level() { return (g.fe & 0x10) ? 1.0 : 0.0; }
void SoundTo(uint64_t t) {
  const double to = double(t);
  while (g.snd_t < to) {
    const double end = std::min(to, g.snd_next);
    g.snd_acc += Level() * (end - g.snd_t);
    g.snd_t = end;
    if (end >= g.snd_next) {
      const double x = g.snd_acc / kSampleT;
      g.snd_acc = 0;
      g.snd_next += kSampleT;
      const double y = x - g.hp_x + 0.995 * g.hp_y;
      g.hp_x = x, g.hp_y = y;
      if (!g_quiet) {
        const int16_t s = int16_t(std::clamp(y * 12000.0, -32000.0, 32000.0));
        g_audio.push_back(s);
        g_audio.push_back(s);
      }
    }
  }
}

// --- the pass clock -------------------------------------------------------------------------------------------------
int PassShare() {
  if (g.pass_n == 0) return int(g_pass_t * g_pass_scale + 0.5);
  return int(double(g.pass_sum) / g.pass_n * g_pass_scale + 0.5);
}

void RenderInto(lr::Frame& f) {
  f.width = kPicW;
  f.height = kPicH;
  f.scale = 1;
  f.pixels.assign(size_t(kPicW) * kPicH, kPalette[g.border & 7]);
  const bool flash_on = (g.flash & 16) != 0;
  for (int y = 0; y < 192; ++y) {
    uint32_t* row = &f.pixels[size_t(kScreenY + y) * kPicW + kScreenX];
    const int pix = 0x4000 | (y & 0xC0) << 5 | (y & 7) << 8 | (y & 0x38) << 2;
    for (int c = 0; c < 32; ++c) {
      const uint8_t a = g.mem[0x5800 + (y >> 3) * 32 + c];
      uint8_t bits = g.mem[pix + c];
      if ((a & 0x80) && flash_on) bits = uint8_t(~bits);
      const int bright = (a & 0x40) ? 8 : 0;
      const uint32_t ink = kPalette[(a & 7) + bright], paper = kPalette[((a >> 3) & 7) + bright];
      for (int b = 0; b < 8; ++b) row[c * 8 + b] = (bits & (0x80 >> b)) ? ink : paper;
    }
  }
}
void Render() { RenderInto(g_frame); }

bool ReadFile(const std::string& path, std::vector<uint8_t>* d) {
  std::ifstream f(path, std::ios::binary);
  if (!f) return false;
  d->assign(std::istreambuf_iterator<char>(f), {});
  return true;
}

// A .z80 block's bytes: ED ED n b = n times b; version 1 ends with 00 ED ED 00.
void Unpack(const uint8_t* p, size_t n, uint8_t* out, size_t size) {
  size_t i = 0, o = 0;
  while (i < n && o < size) {
    if (i + 3 < n && p[i] == 0xED && p[i + 1] == 0xED) {
      for (int k = 0; k < p[i + 2] && o < size; ++k) out[o++] = p[i + 3];
      i += 4;
    } else {
      out[o++] = p[i++];
    }
  }
}

// One T-state's work after the CPU's tick (memory, ports, the interrupt acknowledge): the T-states it took (with
// contention).
int Bus() {
  uint64_t& pins = g.pins;
  int t = 1;
  if (pins & Z80_MREQ) {
    const uint16_t a = Z80_GET_ADDR(pins);
    if ((pins & Z80_M1) && a == g.mark_pc && g.mark_pc) g.mark_time = TimeNow();   // (an opcode fetch)
    if (a >= 0x4000 && a < 0x8000) t += Contention();
    if (pins & Z80_RD) {
      Z80_SET_DATA(pins, g.mem[a]);
    } else if (pins & Z80_WR) {
      if (a >= 0x4000) g.mem[a] = Z80_GET_DATA(pins);
    }
  } else if (pins & Z80_IORQ) {
    const uint16_t port = Z80_GET_ADDR(pins);
    if (pins & Z80_M1) {   // the interrupt's acknowledge (IM 1: the bus floats high)
      Z80_SET_DATA(pins, 0xFF);
    } else if (!(port & 1)) {   // the ULA
      t += Contention();
      if (pins & Z80_RD) {
        Z80_SET_DATA(pins, ReadKeyboard(port));
      } else if (pins & Z80_WR) {
        const uint8_t v = Z80_GET_DATA(pins);
        if ((v ^ g.fe) & 0x10) SoundTo(g.mt);
        g.fe = v;
        g.border = v & 7;
      }
    } else if (pins & Z80_RD) {
      Z80_SET_DATA(pins, (port & 0xFF) == 0x1F ? g.joy : 0xFF);   // (Kempston; else the bus floats)
    }
  }
  return t;
}

}  // namespace

void SetRomDir(const std::string& dir) { g_rom_dir = dir; }

bool Load(const std::string& path, std::string* err) {
  std::vector<uint8_t> rom;
  if (!ReadFile(g_rom_dir + "/48.rom", &rom) || rom.size() != 0x4000) {
    *err = "can't read the Spectrum ROM " + g_rom_dir + "/48.rom";
    return false;
  }
  std::memcpy(g_rom, rom.data(), sizeof g_rom);
  g_rom_ok = true;
  std::vector<uint8_t> d;
  if (!ReadFile(path, &d) || d.size() < 31) { *err = "can't read " + path; return false; }
  g = State{};
  std::memcpy(g.mem, g_rom, sizeof g_rom);
  z80_init(&g.cpu);
  z80_t& c = g.cpu;
  auto w = [&](size_t i) { return uint16_t(d[i] | d[i + 1] << 8); };
  c.a = d[0], c.f = d[1];
  c.bc = w(2), c.hl = w(4);
  uint16_t pc = w(6);
  c.sp = w(8);
  c.i = d[10];
  const uint8_t b12 = d[12] == 0xFF ? 1 : d[12];
  c.r = uint8_t((d[11] & 0x7F) | (b12 & 1) << 7);
  g.border = (b12 >> 1) & 7;
  c.de = w(13);
  c.bc2 = w(15), c.de2 = w(17), c.hl2 = w(19);
  c.af2 = uint16_t(d[22] | d[21] << 8);   // (A' then F')
  c.iy = w(23), c.ix = w(25);
  c.iff1 = d[27] != 0, c.iff2 = d[28] != 0;
  c.im = d[29] & 3;
  if (pc) {   // version 1: 48K in one block from $4000
    if (b12 & 0x20) Unpack(&d[30], d.size() - 30, &g.mem[0x4000], 0xC000);
    else std::memcpy(&g.mem[0x4000], &d[30], std::min<size_t>(0xC000, d.size() - 30));
  } else {   // versions 2 / 3: PC in the extra header, then 16K pages (48K: 8 = $4000, 4 = $8000, 5 = $C000)
    const size_t extra = w(30);
    pc = w(32);
    const uint8_t hw = d[34];
    if ((extra == 23 && hw > 1) || (extra >= 54 && hw > 3)) { *err = path + ": not a 48K snapshot"; return false; }
    size_t p = 32 + extra;
    while (p + 3 <= d.size()) {
      const uint16_t n = w(p);
      const uint8_t page = d[p + 2];
      const size_t len = n == 0xFFFF ? 0x4000 : n;
      if (p + 3 + len > d.size()) break;
      const int at = page == 8 ? 0x4000 : page == 4 ? 0x8000 : page == 5 ? 0xC000 : -1;
      if (at >= 0) {
        if (n == 0xFFFF) std::memcpy(&g.mem[at], &d[p + 3], 0x4000);
        else Unpack(&d[p + 3], n, &g.mem[at], 0x4000);
      }
      p += 3 + len;
    }
  }
  g.pins = z80_prefetch(&c, pc);
  g.frame_end = 0;
  g.int_frame = ~uint64_t(0);   // (the first frame's interrupt at once)
  g.snd_next = kSampleT;
  g_audio.clear();
  Render();
  return true;
}

void SetJoystick(uint16_t b) {
  uint8_t v = 0;
  if (b & (1u << lr::RIGHT)) v |= 1;
  if (b & (1u << lr::LEFT)) v |= 2;
  if (b & (1u << lr::DOWN)) v |= 4;
  if (b & (1u << lr::UP)) v |= 8;
  if (b & (1u << lr::B)) v |= 16;
  g.joy = v;
}
void SetKeyboard(bool (*held)(unsigned)) { g_keys = held; }

void RunFrame() {
  const uint64_t start = g.frame_end;
  g.frame_start = start;
  g.frame_end += uint64_t(kFrameT);
  const double base = g.clock;
  int slice = 0;
  while (g.mt < g.frame_end) {
    // the interrupt: held for 32 T-states once each frame of machine time
    const uint64_t frame = g.mt / uint64_t(kFrameT);
    if (frame != g.int_frame) g.int_left = 32, g.int_frame = frame;
    if (g.int_left > 0) g.pins |= Z80_INT;
    else g.pins &= ~Z80_INT;
    g.pins = z80_tick(&g.cpu, g.pins);
    const int n = Bus();
    g.int_left = std::max(0, g.int_left - n);
    // the machine time this T-state takes: its own, or under the pass clock as much of the pass's share as is left
    // (a long pass waits at the share's end; a short one is topped up when the next starts). In the ROM's BEEPER a
    // tone plays in real time: the share's window moves on with it.
    int d = n;
    const uint16_t pc = g.cpu.pc;
    if (g_pass_line && g.pass_on) {
      if (pc >= kBeeperLo && pc < kBeeperHi) {
        g.pass_mt += uint64_t(n);
      } else {
        g.pass_real += n;
        if (g.pass_real > kPassOutLine) {
          g.pass_on = false;
        } else {
          const uint64_t to = g.pass_mt + uint64_t(std::min(g.pass_real, PassShare()));
          d = int(to > g.mt ? to - g.mt : 0);
        }
      }
    }
    g.mt += uint64_t(d);
    slice += d;
    if (g_pass_line && z80_opdone(&g.cpu)) {   // (PPC: a pass starts when BASIC comes to the pass's line)
      const uint16_t line = uint16_t(g.mem[23621] | g.mem[23622] << 8);
      if (line == g_pass_line && g.pass_last_line != g_pass_line) {
        if (g.pass_on) {
          if (g.pass_n == 64) g.pass_sum -= g.pass_hist[g.pass_ring];
          else ++g.pass_n;
          g.pass_hist[g.pass_ring] = g.pass_real;
          g.pass_sum += g.pass_real;
          g.pass_ring = (g.pass_ring + 1) % 64;
          const uint64_t to = g.pass_mt + uint64_t(PassShare());
          if (to > g.mt) g.mt = to;
        }
        g.pass_on = true;
        g.pass_mt = g.mt;
        g.pass_real = 0;
      }
      g.pass_last_line = line;
    }
    if (g_observer && slice >= kSliceT) {
      slice = 0;
      g_observer(TimeNow());
    }
  }
  g.clock = base + 1;
  ++g.flash;
  if (g_observer) g_observer(g.clock);
  SoundTo(g.frame_end);
  Render();
}

const lr::Frame& LastFrame() { return g_frame; }
std::vector<int16_t>& Audio() { return g_audio; }
double Clock() { return g.clock; }
// (as the observer's clock: the frame's start + its share run, at most the frame - a pass clock's top-up can run the
// machine on into the next frames, which then run nothing)
double TimeNow() {
  return g.clock + std::clamp(double(int64_t(g.mt) - int64_t(g.frame_start)) / kFrameT, 0.0, 1.0);
}
void SetMarkPc(uint16_t pc) {
  if (pc != g.mark_pc) g.mark_time = -1;
  g.mark_pc = pc;
}
double MarkTime() { return g.mark_pc ? g.mark_time : -1; }
void SetObserver(void (*observer)(double)) { g_observer = observer; }

void SetPassLine(uint16_t line, int t, double scale) {
  if (line != g_pass_line) g.pass_on = false, g.pass_n = 0, g.pass_sum = 0, g.pass_ring = 0;
  g_pass_line = line;
  if (line) g_pass_t = t, g_pass_scale = scale;
}

uint8_t Peek(uint16_t a) { return g.mem[a]; }
uint8_t* RamW() { return g.mem; }
int BasicLine() {
  const int line = g.mem[23621] | g.mem[23622] << 8;
  return line < 10000 ? line : -1;
}

namespace {
double Number(const uint8_t* p) {   // the 5-byte form: a small integer, or exponent + 4-byte mantissa
  if (p[0] == 0) {
    int v = p[2] | p[3] << 8;
    if (p[1] == 0xFF) v -= 65536;
    return v;
  }
  const uint32_t m = uint32_t(p[1] | 0x80) << 24 | uint32_t(p[2]) << 16 | uint32_t(p[3]) << 8 | p[4];
  const double v = std::ldexp(double(m), int(p[0]) - 128 - 32);
  return (p[1] & 0x80) ? -v : v;
}
}  // namespace

bool NumVar(const char* name, double* v) {
  const size_t len = std::strlen(name);
  if (!len) return false;
  uint32_t p = uint32_t(g.mem[23627] | g.mem[23628] << 8);
  for (int guard = 0; guard < 4096 && p < 0xFFF0; ++guard) {
    const uint8_t b = g.mem[p];
    if (b == 0x80) return false;   // (the end)
    const int kind = b >> 5;
    const char first = char((b & 0x1F) | 0x60);
    auto w = [&](uint32_t a) { return uint32_t(g.mem[a] | g.mem[a + 1] << 8); };
    switch (kind) {
      case 3:   // one letter, a number
        if (len == 1 && first == name[0]) { *v = Number(&g.mem[p + 1]); return true; }
        p += 6;
        break;
      case 5: {   // a longer name, a number: the last letter with bit 7 set
        uint32_t q = p + 1;
        std::string n(1, first);
        while (q < 0xFFF0 && !(g.mem[q] & 0x80)) n += char(g.mem[q++]);
        n += char(g.mem[q] & 0x7F);
        if (n == name) { *v = Number(&g.mem[q + 1]); return true; }
        p = q + 6;
        break;
      }
      case 7:   // a FOR loop's variable: value, limit, step, line, statement
        if (len == 1 && first == name[0]) { *v = Number(&g.mem[p + 1]); return true; }
        p += 19;
        break;
      case 2: case 4: case 6:   // a string, an array of numbers, an array of characters: their length next
        p += 3 + w(p + 1);
        break;
      default: return false;
    }
  }
  return false;
}

bool SaveState(std::vector<uint8_t>& out) {
  out.assign(reinterpret_cast<const uint8_t*>(&g), reinterpret_cast<const uint8_t*>(&g) + sizeof g);
  return true;
}
bool LoadState(const std::vector<uint8_t>& in) {
  if (in.size() != sizeof g) return false;
  std::memcpy(&g, in.data(), sizeof g);
  Render();
  return true;
}
void Snapshot(std::vector<uint8_t>& out) { SaveState(out); }
void Restore(const std::vector<uint8_t>& in) {
  if (in.size() == sizeof g) std::memcpy(&g, in.data(), sizeof g);
}
void SetQuiet(bool quiet) { g_quiet = quiet; }

uint8_t Attr(int row, int col) { return g.mem[0x5800 + row * 32 + col]; }
void CellBytes(int row, int col, uint8_t out[8]) {
  const int y0 = row * 8;
  for (int k = 0; k < 8; ++k) {
    const int y = y0 + k;
    out[k] = g.mem[0x4000 | (y & 0xC0) << 5 | (y & 7) << 8 | (y & 0x38) << 2 | col];
  }
}
uint32_t Colour(int index) { return kPalette[index & 15]; }

void Glyph(uint8_t ch, uint8_t out[8]) {
  uint16_t at;
  if (ch >= 144 && ch <= 164) at = uint16_t((g.mem[23675] | g.mem[23676] << 8) + (ch - 144) * 8);
  else if (ch >= 32 && ch < 128) at = uint16_t((g.mem[23606] | g.mem[23607] << 8) + ch * 8);
  else { std::memset(out, 0, 8); return; }
  for (int k = 0; k < 8; ++k) out[k] = g.mem[uint16_t(at + k)];
}
bool CellShows(int cell, uint8_t ch) {
  if (cell < 0 || cell >= 32 * 24) return false;
  uint8_t a[8], b[8];
  CellBytes(cell / 32, cell % 32, a);
  Glyph(ch, b);
  return std::memcmp(a, b, 8) == 0;
}
uint8_t CellInk(int cell) {
  const uint8_t a = g.mem[0x5800 + (cell & 1023)];
  return uint8_t((a & 7) + ((a & 0x40) ? 8 : 0));
}
void RenderScreen(lr::Frame& out, CellFn swap) {
  RenderInto(out);
  if (!swap) return;
  for (int cell = 0; cell < 32 * 24; ++cell) {
    uint8_t ch = 0, col = CellInk(cell);
    if (!swap(cell, &ch, &col)) continue;
    const uint8_t a = g.mem[0x5800 + cell];
    const uint32_t paper = kPalette[((a >> 3) & 7) + ((a & 0x40) ? 8 : 0)];
    const int x0 = kScreenX + (cell % 32) * 8, y0 = kScreenY + (cell / 32) * 8;
    for (int y = 0; y < 8; ++y)
      for (int x = 0; x < 8; ++x) out.pixels[size_t(y0 + y) * kPicW + x0 + x] = paper;
    if (ch) DrawGlyph(out, (cell % 32) * 8, (cell / 32) * 8, ch, col);
  }
}
void DrawBytes(lr::Frame& out, int x, int y, const uint8_t bytes[8], uint8_t col) {
  const uint32_t ink = kPalette[col & 15];
  for (int r = 0; r < 8; ++r) {
    const int py = kScreenY + y + r;
    if (py < 0 || py >= kPicH) continue;
    for (int b = 0; b < 8; ++b) {
      const int px = kScreenX + x + b;
      if (px >= 0 && px < kPicW && (bytes[r] & (0x80 >> b))) out.pixels[size_t(py) * kPicW + px] = ink;
    }
  }
}
void DrawGlyph(lr::Frame& out, int x, int y, uint8_t ch, uint8_t col) {
  uint8_t b[8];
  Glyph(ch, b);
  DrawBytes(out, x, y, b, col);
}

int g_fine_cap = 0;
void SetFineCap(int cap) { g_fine_cap = cap; }
void Refine(lr::Frame& out, int S) {
  if (g_fine_cap > 0) S = std::min(S, g_fine_cap);
  if (S <= 1 || out.scale > 1) return;
  const int w = int(out.width), h = int(out.height), W = w * S;
  static std::vector<uint32_t> src;
  src.swap(out.pixels);
  out.pixels.resize(size_t(W) * h * S);
  for (int y = 0; y < h; ++y) {
    uint32_t* row = &out.pixels[size_t(y * S) * W];
    for (int x = 0; x < w; ++x) std::fill(row + x * S, row + x * S + S, src[size_t(y) * w + x]);
    for (int k = 1; k < S; ++k) std::copy(row, row + W, row + size_t(k) * W);
  }
  out.width = unsigned(W), out.height = unsigned(h * S), out.scale = unsigned(S);
}
void DrawBytesFine(lr::Frame& out, float x, float y, const uint8_t bytes[8], uint8_t col) {
  const uint32_t ink = kPalette[col & 15];
  const int S = int(std::max(1u, out.scale)), W = int(out.width), H = int(out.height);
  const int left = kScreenX * S + int(std::lround(x * S)), top = kScreenY * S + int(std::lround(y * S));
  for (int r = std::max(0, -top); r < 8 * S && top + r < H; ++r) {
    uint32_t* row = &out.pixels[size_t(top + r) * W];
    for (int b = 0; b < 8; ++b)
      if (bytes[r / S] & (0x80 >> b)) {
        const int x0 = std::max(0, left + b * S), x1 = std::min(W, left + (b + 1) * S);
        if (x0 < x1) std::fill(row + x0, row + x1, ink);
      }
  }
}
void DrawGlyphFine(lr::Frame& out, float x, float y, uint8_t ch, uint8_t col) {
  uint8_t b[8];
  Glyph(ch, b);
  DrawBytesFine(out, x, y, b, col);
}

}  // namespace zxlite
