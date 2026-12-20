// atarilite.cpp - see atarilite.h.
#include "atarilite.h"

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <fstream>
#include <iterator>

#include "libretro.h"
#include "m6502.h"

extern "C" const unsigned char ROM_altirraos_xl[0x4000];   // (third_party/atari800: roms/altirraos_xl.c)

namespace atarilite {

namespace {

// atari800's NTSC palette (colours_ntsc.c at its standard preset: colour delay 26.8, gamma 2.35, levels 16..235):
// index = the register value / 2 (hue x 8 + luminance / 2).
const uint32_t kPalette[128] = {
    0x040404, 0x1B1B1B, 0x333333, 0x4F4F4F, 0x686868, 0x898989, 0xABABAB, 0xD3D3D3,
    0x041600, 0x1B2D00, 0x334600, 0x4F6200, 0x687B08, 0x899B29, 0xABBE4C, 0xD3E574,
    0x1C0800, 0x331F00, 0x4B3700, 0x675300, 0x806C12, 0xA18D34, 0xC3B057, 0xEBD77E,
    0x2F0000, 0x460F00, 0x5E2800, 0x7A4416, 0x935D2F, 0xB47E51, 0xD6A173, 0xFDC89B,
    0x390000, 0x50040A, 0x681B23, 0x84373F, 0x9D5058, 0xBD7179, 0xE0949C, 0xFFBBC3,
    0x380020, 0x4E0037, 0x66134F, 0x822F6B, 0x9B4884, 0xBC6AA5, 0xDE8CC7, 0xFFB4EF,
    0x2B0047, 0x42005E, 0x5A1276, 0x762E91, 0x8E47AA, 0xAF69CB, 0xD18BED, 0xF9B3FF,
    0x16005F, 0x2D0275, 0x45188D, 0x6135A9, 0x7A4EC1, 0x9B6FE2, 0xBD91FF, 0xE4B9FF,
    0x010063, 0x130B7A, 0x2C2492, 0x4840AD, 0x6159C6, 0x827AE7, 0xA49DFF, 0xCCC4FF,
    0x000453, 0x011B6A, 0x143382, 0x314F9E, 0x4A68B6, 0x6B89D7, 0x8DACF9, 0xB5D3FF,
    0x001332, 0x002A49, 0x044261, 0x205E7D, 0x397796, 0x5A98B7, 0x7DBAD9, 0xA4E2FF,
    0x001F07, 0x00361E, 0x014E36, 0x196A53, 0x32836B, 0x54A38C, 0x76C6AF, 0x9EEDD6,
    0x002500, 0x003C00, 0x03540A, 0x1E7027, 0x378840, 0x59A961, 0x7BCC84, 0xA3F3AB,
    0x002400, 0x003B00, 0x115300, 0x2E6F04, 0x47871D, 0x68A83E, 0x8ACA61, 0xB2F289,
    0x001C00, 0x103300, 0x284B00, 0x446700, 0x5D8009, 0x7EA12B, 0xA1C34E, 0xC8EA76,
    0x120E00, 0x292600, 0x413E00, 0x5D5A00, 0x76730B, 0x97942D, 0xB9B650, 0xE1DD78};

constexpr int kMaxLines = 312;
constexpr int kLineBytes = 48;   // a line's fetched screen bytes (a wide playfield's 48)
constexpr uint16_t kSiov = 0xE7F7;   // AltirraOS's SIO (SIOV $E459 jumps here; its own callers use $E459)

// What ANTIC showed on one scan line: its mode (0: blank), the line within the mode line, the registers then, the
// screen bytes it read for the mode line.
struct Line {
  uint8_t mode, sub, width;
  uint8_t colpf[4], colbk, chbase, chactl;
  uint16_t addr;   // where its screen bytes were read
  uint8_t data[kLineBytes];
  uint8_t fetch;   // the bytes read (more than the width's with HSCROL: the next width's)
  int8_t hscrol;   // its fine scroll in colour clocks (-1: none)
  uint8_t gt[0x1C];   // GTIA's registers then ($00-$1B: positions, sizes, GRAF*, colours, PRIOR - the P/M DMA's bytes in)
};

struct State {
  uint8_t ram[65536];
  uint8_t gtia[32];          // as written (COLPF0-3 $16-$19, COLBK $1A, PRIOR $1B ...)
  uint8_t antic[16];         // DMACTL, CHACTL, HSCROL, VSCROL, PMBASE, CHBASE, NMIEN
  uint8_t nmist;
  uint8_t coll[16];          // GTIA's collisions: M0PF-M3PF, P0PF-P3PF, M0PL-M3PL, P0PL-P3PL (HITCLR clears)
  int line_budget0;          // the CPU's budget as the line began (its cycles since: line_budget0 - budget)
  uint16_t dl;               // the display list counter
  uint16_t memscan;          // the screen memory counter
  uint16_t row_addr;         // the mode line's screen bytes' address
  uint8_t dl_mode, dl_cmd;   // the mode line in progress, its instruction
  int dl_left, dl_sub, dl_rows;   // its scan lines to go, the one now, its height
  bool dl_wait;              // JVB: blank until the vertical blank
  uint8_t row_data[kLineBytes];
  uint8_t row_fetch;
  uint8_t audf[4], audc[4], audctl;
  uint8_t irqen, irqst, kbcode, skstat, skctl;
  uint8_t porta_ddr, porta_out, portb_ddr, portb_out, pactl, pbctl;
  uint8_t joy[3];            // active-high up down left right fire (bits 0-4)
  uint8_t consol;            // held: bit 0 Start, 1 Select, 2 Option
  unsigned key_down;         // the RETROK key down (0: none)
  int line;                  // the scan line now
  int budget;                // the CPU's cycles left on it
  uint64_t mt;               // CPU cycles since power-on
  uint64_t frame_mt;
  uint64_t line_tick;        // machine cycles (1.79 MHz) at the line's start since power-on
  bool wsync;
  Line lines[kMaxLines];
  m6502::Cpu cpu;
  uint32_t frames;
  bool in_free;
  uint8_t free_sp;
  bool in_irq;
  uint8_t irq_sp;
  bool pass_on, pass_wait;
  uint16_t pass_hist[384];
  int pass_hist_at, pass_hist_n;
  uint32_t pass_hist_sum;
  uint64_t pass_mt;
  int pass_real;
};
State g;
// The frame before's lines (RenderTween's from-pictures; not in a save state: run-ahead's Snapshot carries them).
Line g_prev_lines[kMaxLines];
bool g_prev_ok = false;
std::vector<uint8_t> g_disk;    // the .atr's sectors
int g_sector_size = 128;
// An .xex (a binary load file): booted from a one-sector disk of our own whose code at kXexTrap loops; the CPU there,
// the file's segments go into RAM one by one - each INITAD set by a segment run (it returns to the trap) - then RUNAD.
constexpr uint16_t kXexTrap = 0x0706;
std::vector<uint8_t> g_xex;
size_t g_xex_at = 0;
bool g_xex_on = false;
bool g_booting = false;   // (Load's boot: Option held - no BASIC)
bool (*g_keys)(unsigned) = nullptr;
Timing g_time = kNtsc;
uint64_t* g_pc_profile = nullptr;

lr::Frame g_frame;
std::vector<int16_t> g_audio;
double g_clock = 0;
bool g_quiet = false;
void (*g_observer)(double) = nullptr;
uint16_t g_sync_pc = 0;
uint32_t g_sync_count = 0;
uint16_t g_free_pc = 0, g_pass_pc = 0, g_log_pc = 0;
int g_pass_cycles = 0;
bool g_pass_follow = false;
double g_pass_scale = 1.0;   // (SetPassClock's scale: the Game speed)
constexpr int kPassHist = 384;
constexpr int kPassOut = 16000;
void (*g_log)(uint32_t, uint32_t) = nullptr;
uint32_t g_log_cycles = 0;

int PassShare() {
  if (!g_pass_follow) return int(g_pass_cycles * g_pass_scale + 0.5);
  const uint32_t sum = g.pass_hist_sum + uint32_t(kPassHist - g.pass_hist_n) * uint32_t(g_pass_cycles);
  return int(double(sum) / kPassHist * g_pass_scale);   // (truncated: at 1, exactly as before)
}

// ---- POKEY's poly counters (clocked at 1.79 MHz: the bit at a machine cycle is the table's at its index mod length) --
uint8_t g_poly4[15], g_poly5[31], g_poly9[511];
std::vector<uint8_t> g_poly17;
void MakePolys() {
  if (!g_poly17.empty()) return;
  unsigned r = 0;
  for (int i = 0; i < 15; ++i) { g_poly4[i] = uint8_t(r & 1); r = ((r << 1) | (~((r >> 2) ^ (r >> 3)) & 1)) & 15; }
  r = 0;
  for (int i = 0; i < 31; ++i) { g_poly5[i] = uint8_t(r & 1); r = ((r << 1) | (~((r >> 2) ^ (r >> 4)) & 1)) & 31; }
  r = 0x1FF;
  for (int i = 0; i < 511; ++i) { g_poly9[i] = uint8_t(r & 1); r = (r >> 1) | (((r << 8) ^ (r << 3)) & 0x100); }
  r = 0x1FFFF;
  g_poly17.resize(131071);
  for (int i = 0; i < 131071; ++i) { g_poly17[i] = uint8_t(r & 1); r = (r >> 1) | (((r << 16) ^ (r << 11)) & 0x10000); }
}
uint64_t Tick();   // (below: machine cycles since power-on)
uint8_t Random() {
  const uint64_t t = Tick();
  uint8_t v = 0;
  if (g.audctl & 0x80) {
    for (int b = 0; b < 8; ++b) v = uint8_t(v << 1 | g_poly9[(t + uint64_t(b)) % 511]);
  } else {
    for (int b = 0; b < 8; ++b) v = uint8_t(v << 1 | g_poly17[(t + uint64_t(b)) % 131071]);
  }
  return v;
}

// ---- POKEY's sound -------------------------------------------------------------------------------------------------
struct Pokey {
  uint8_t audf[4], audc[4], audctl;
  int count[4];
  uint8_t out[4], hp[2];
  int base_div;       // 1.79 MHz cycles to the next 64 / 15 kHz tick
  uint64_t tick;      // machine cycles run (the poly counters' index)
  double dc;          // the AC coupling's level
};
Pokey g_snd;
constexpr int kRate = 48000;
void SndInit() {
  std::memset(&g_snd, 0, sizeof g_snd);
  for (int c = 0; c < 4; ++c) g_snd.count[c] = 1;
  g_snd.base_div = 1;
}
void SndWrite(int reg, uint8_t v) {
  if (reg < 8) {
    if (reg & 1) g_snd.audc[reg >> 1] = v;
    else g_snd.audf[reg >> 1] = v;
  } else if (reg == 8) {
    g_snd.audctl = v;
  } else if (reg == 9) {   // STIMER: the counters restart
    for (int c = 0; c < 4; ++c) g_snd.count[c] = 1;
  }
}
// A channel's counter passing zero: its output as AUDC's distortion has it.
void SndEvent(int c) {
  Pokey& s = g_snd;
  const uint8_t a = s.audc[c];
  const uint64_t t = s.tick;
  if ((a & 0x80) || g_poly5[t % 31]) {
    if (a & 0x20) s.out[c] ^= 1;
    else if (a & 0x40) s.out[c] = g_poly4[t % 15];
    else s.out[c] = (s.audctl & 0x80) ? g_poly9[t % 511] : g_poly17[t % 131071];
  }
  if (c == 2 && (s.audctl & 4)) s.hp[0] = s.out[0];   // the high-pass filters: channel 1 by 3, 2 by 4
  if (c == 3 && (s.audctl & 2)) s.hp[1] = s.out[1];
}
// One 1.79 MHz cycle.
void SndCycle() {
  Pokey& s = g_snd;
  bool base = false;
  if (--s.base_div <= 0) {
    base = true;
    s.base_div = (s.audctl & 1) ? 114 : 28;
  }
  const bool join12 = (s.audctl & 0x10) != 0, join34 = (s.audctl & 0x08) != 0;
  const bool fast1 = (s.audctl & 0x40) != 0, fast3 = (s.audctl & 0x20) != 0;
  // channels 1 + 2, 3 + 4: each pair separate or one 16-bit counter (its event: the high channel's)
  for (int pair = 0; pair < 2; ++pair) {
    const int lo = pair * 2, hi = lo + 1;
    const bool fast = pair ? fast3 : fast1, join = pair ? join34 : join12;
    const bool lo_clock = fast || base;
    if (join) {
      if (lo_clock && --s.count[lo] <= 0) {
        s.count[lo] = (s.audf[hi] << 8 | s.audf[lo]) + (fast ? 7 : 1);
        SndEvent(hi);
      }
    } else {
      if (lo_clock && --s.count[lo] <= 0) {
        s.count[lo] = s.audf[lo] + (fast ? 4 : 1);
        SndEvent(lo);
      }
      if (base && --s.count[hi] <= 0) {
        s.count[hi] = s.audf[hi] + 1;
        SndEvent(hi);
      }
    }
  }
  ++s.tick;
}
int SndLevel() {
  const Pokey& s = g_snd;
  int sum = 0;
  for (int c = 0; c < 4; ++c) {
    const uint8_t a = s.audc[c];
    const int vol = a & 15;
    if (!vol) continue;
    if (a & 0x10) { sum += vol; continue; }   // volume only
    uint8_t o = s.out[c];
    if (c < 2 && (s.audctl & (c ? 2 : 4))) o ^= s.hp[c];
    if (o) sum += vol;
  }
  return sum;
}
struct SndWriteAt { uint64_t tick; uint8_t reg, value; };
std::vector<SndWriteAt> g_snd_writes;
double g_snd_carry = 0;

// ---- ANTIC ---------------------------------------------------------------------------------------------------------
uint64_t Tick() { return g.line_tick + uint64_t(std::clamp(g_time.line_ticks - g.budget, 0, g_time.line_ticks - 1)); }

// A mode's scan lines and bytes (normal width: 40-byte modes) - character modes 2..7, map modes 8..F.
int ModeLines(int m) {
  static const int kLines[16] = {1, 1, 8, 10, 8, 16, 8, 16, 8, 4, 4, 2, 1, 2, 1, 1};
  return kLines[m & 15];
}
int ModeBytes(int m, int width) {
  static const int kBytes[16] = {0, 0, 40, 40, 40, 40, 20, 20, 10, 10, 20, 20, 20, 40, 40, 40};
  const int b = kBytes[m & 15];
  return width == 1 ? b * 4 / 5 : width == 3 ? b * 6 / 5 : width == 0 ? 0 : b;
}
// ANTIC on the line starting: the display list, its DMA (the CPU's cycles left on the line), the NMIs.
void StartLine() {
  const int l = g.line;
  Line& ln = g.lines[l];
  ln.mode = 0;
  ln.sub = 0;
  ln.width = g.antic[0] & 3;
  std::memcpy(ln.colpf, &g.gtia[0x16], 4);
  ln.colbk = g.gtia[0x1A];
  ln.chbase = g.antic[9];
  ln.chactl = g.antic[1];
  ln.hscrol = -1;
  ln.fetch = 0;
  int steal = 9;   // memory refresh
  // the players' and missiles' DMA (DMACTL bits 3 / 2, GRACTL bits 1 / 0): a byte each from PMBASE's area into GRAF*
  if (l >= 8 && l < 248) {
    const uint8_t dmactl = g.antic[0], gractl = g.gtia[0x1D];
    const bool single = (dmactl & 0x10) != 0;
    const uint16_t base = uint16_t(single ? (g.antic[7] & 0xF8) << 8 : (g.antic[7] & 0xFC) << 8);
    const int at = single ? l : l >> 1;
    if ((dmactl & 0x04) || (dmactl & 0x08)) {   // (the missiles' DMA runs with the players' too)
      steal += 1;
      if (gractl & 1) g.gtia[0x11] = g.ram[uint16_t(base + (single ? 0x300 : 0x180) + at)];
    }
    if (dmactl & 0x08) {
      steal += 4;
      if (gractl & 2)
        for (int n = 0; n < 4; ++n)
          g.gtia[0x0D + n] = g.ram[uint16_t(base + (single ? 0x400 + n * 0x100 : 0x200 + n * 0x80) + at)];
    }
  }
  std::memcpy(ln.gt, g.gtia, sizeof ln.gt);
  if (l == 248) {   // the vertical blank (its status bit set, the DLI's cleared - as ANTIC: the OS's NMI handler
                    // tests the DLI bit first)
    g.nmist = uint8_t((g.nmist & 0x20) | 0x40);
    if (g.antic[14] & 0x40) g.cpu.nmi_pending = true;
    g.dl_wait = false;
  }
  if (l == 0) g.dl_left = 0;
  const bool dl_on = (g.antic[0] & 0x20) != 0;
  if (l >= 8 && l < 248 && dl_on && !g.dl_wait) {
    if (g.dl_left <= 0) {   // the next instruction
      const uint8_t c = g.ram[g.dl];
      g.dl = uint16_t((g.dl & 0xFC00) | ((g.dl + 1) & 0x3FF));
      steal += 1;
      g.dl_cmd = c;
      g.dl_mode = c & 15;
      g.dl_sub = 0;
      if (g.dl_mode == 0) {
        g.dl_rows = ((c >> 4) & 7) + 1;
      } else if (g.dl_mode == 1) {
        const uint16_t to = uint16_t(g.ram[g.dl] | g.ram[uint16_t(g.dl + 1)] << 8);
        steal += 2;
        g.dl = to;
        g.dl_rows = 1;
        if (c & 0x40) g.dl_wait = true;   // JVB: the list again from here after the vertical blank
        g.dl_mode = 0;
      } else {
        if (c & 0x40) {   // LMS
          g.memscan = uint16_t(g.ram[g.dl] | g.ram[uint16_t(g.dl + 1)] << 8);
          g.dl = uint16_t(g.dl + 2);
          steal += 2;
        }
        g.dl_rows = ModeLines(g.dl_mode);
        // (HSCROL: the next width's bytes - a normal playfield reads a wide one's 48)
        const int n = ModeBytes(g.dl_mode, (c & 0x10) ? std::min(ln.width + 1, 3) : ln.width);
        g.row_fetch = uint8_t(n);
        g.row_addr = g.memscan;
        for (int i = 0; i < n && i < kLineBytes; ++i)
          g.row_data[i] = g.ram[uint16_t((g.memscan & 0xF000) | ((g.memscan + i) & 0x0FFF))];
        // (the character modes' names: their first line's refresh cycles fall in them - atari800's 8 fewer)
        steal += g.dl_mode <= 5 ? std::max(0, n - 8) : n;
        g.memscan = uint16_t((g.memscan & 0xF000) | ((g.memscan + n) & 0x0FFF));
      }
      g.dl_left = g.dl_rows;
    }
    ln.mode = g.dl_mode;
    ln.sub = uint8_t(g.dl_sub);
    if (g.dl_mode >= 2) {
      std::memcpy(ln.data, g.row_data, kLineBytes);
      ln.addr = g.row_addr;
      ln.fetch = g.row_fetch;
      ln.hscrol = (g.dl_cmd & 0x10) ? int8_t(g.antic[4] & 15) : int8_t(-1);
      if (g.dl_mode <= 5) steal += ModeBytes(g.dl_mode, ln.width);              // the characters' data, every line
      else if (g.dl_mode <= 7 && g.dl_sub == 0) steal += ModeBytes(g.dl_mode, ln.width);
    }
    ++g.dl_sub;
    if (--g.dl_left == 0 && (g.dl_cmd & 0x80)) {   // a display list interrupt on the mode line's last scan line
      g.nmist = uint8_t((g.nmist & 0x20) | 0x80);   // (the VBI's cleared)
      if (g.antic[14] & 0x80) g.cpu.nmi_pending = true;
    }
  }
  g.budget += g_time.line_ticks - std::min(steal, g_time.line_ticks - 8);
  g.line_budget0 = g.budget;
}
void Collide(int l);   // (the picture, below: a finished line's players and missiles against the rest)
void NextLine() {
  if (g.line >= 8 && g.line < 248) Collide(g.line);
  g.line_tick += uint64_t(g_time.line_ticks);
  if (++g.line >= g_time.lines) g.line = 0;
  StartLine();
}

// ---- keyboard + joysticks --------------------------------------------------------------------------------------------
struct KeyCode { unsigned key; uint8_t code; };
const KeyCode kKeys[] = {
    {'l', 0x00}, {'j', 0x01}, {';', 0x02}, {'k', 0x05}, {'+', 0x06}, {'*', 0x07}, {'o', 0x08}, {'p', 0x0A},
    {'u', 0x0B}, {RETROK_RETURN, 0x0C}, {'i', 0x0D}, {'-', 0x0E}, {'=', 0x0F}, {'v', 0x10}, {'c', 0x12},
    {'b', 0x15}, {'x', 0x16}, {'z', 0x17}, {'4', 0x18}, {'3', 0x1A}, {'6', 0x1B}, {RETROK_ESCAPE, 0x1C},
    {'5', 0x1D}, {'2', 0x1E}, {'1', 0x1F}, {',', 0x20}, {RETROK_SPACE, 0x21}, {'.', 0x22}, {'n', 0x23},
    {'m', 0x25}, {'/', 0x26}, {'r', 0x28}, {'e', 0x2A}, {'y', 0x2B}, {RETROK_TAB, 0x2C}, {'t', 0x2D},
    {'w', 0x2E}, {'q', 0x2F}, {'9', 0x30}, {'0', 0x32}, {'7', 0x33}, {RETROK_BACKSPACE, 0x34}, {'8', 0x35},
    {'f', 0x38}, {'h', 0x39}, {'d', 0x3A}, {'g', 0x3D}, {'s', 0x3E}, {'a', 0x3F}};
void IrqUpdate() { g.cpu.irq_line = (uint8_t(~g.irqst) & g.irqen) != 0; }
// Once a frame: the keys held - a new one gives its code and the keyboard IRQ; Start / Select / Option.
void PollKeys() {
  g.consol = 0;
  if (!g_keys) return;
  if (g_keys(RETROK_F2)) g.consol |= 1;
  if (g_keys(RETROK_F3)) g.consol |= 2;
  if (g_keys(RETROK_F4)) g.consol |= 4;
  const bool shift = g_keys(RETROK_LSHIFT) || g_keys(RETROK_RSHIFT);
  const bool ctrl = g_keys(RETROK_LCTRL) || g_keys(RETROK_RCTRL);
  unsigned down = 0;
  uint8_t code = 0;
  for (const KeyCode& k : kKeys)
    if (g_keys(k.key)) { down = k.key; code = k.code; break; }
  g.skstat = uint8_t((g.skstat | 0x0C) & ~((down ? 4 : 0) | (shift ? 8 : 0)));
  if (down && down != g.key_down) {
    g.kbcode = uint8_t(code | (shift ? 0x40 : 0) | (ctrl ? 0x80 : 0));
    if (g.irqen & 0x40) g.irqst &= uint8_t(~0x40);
    IrqUpdate();
  }
  g.key_down = down;
}

// ---- the bus -----------------------------------------------------------------------------------------------------
bool OsOn() { return ((g.portb_out & g.portb_ddr) | uint8_t(~g.portb_ddr)) & 1; }
bool SelfTestOn() { return OsOn() && !(((g.portb_out & g.portb_ddr) | uint8_t(~g.portb_ddr)) & 0x80); }

uint8_t IoRead(uint16_t a) {
  switch (a & 0xFF00) {
    case 0xD000: {   // GTIA
      const int r = a & 0x1F;
      if (r == 0x10) return (g.joy[1] & 16) ? 0 : 1;
      if (r == 0x11) return (g.joy[2] & 16) ? 0 : 1;
      if (r == 0x12) return 1;
      if (r == 0x13) return 0;   // (no cartridge)
      if (r == 0x14) return g_time.lines == kPal.lines ? 0x01 : 0x0F;
      if (r < 0x10) return g.coll[r];
      if (r == 0x1F) {
        uint8_t held = g.consol;
        if (g_booting) held |= 4;   // Option held through the boot: no BASIC (as atari800's "BASIC disabled") - not
                                    // after (AMC's title reads it as "more players")
        // (a 1 written to a CONSOL bit makes it read 0: the OS writes 8 each frame - the keyboard click's speaker bit -
        // so bit 3 reads 0, and Hover Bovver's CPX #6 for Start holds)
        return uint8_t((0x08 | (~held & 7)) & ~(g.gtia[0x1F] & 0x0F));
      }
      return r < 0x10 ? 0 : 0x0F;
    }
    case 0xD200: {   // POKEY
      const int r = a & 0x0F;
      if (r < 8) return 228;   // (the paddles: none)
      if (r == 0x08) return 0;
      if (r == 0x09) return g.kbcode;
      if (r == 0x0A) return Random();
      if (r == 0x0D) return 0xFF;
      if (r == 0x0E) return g.irqst;
      if (r == 0x0F) return g.skstat;
      return 0xFF;
    }
    case 0xD300: {   // PIA
      const int r = a & 3;
      if (r == 0) {
        if (!(g.pactl & 4)) return g.porta_ddr;
        const uint8_t in = uint8_t(~((g.joy[1] & 15) | (g.joy[2] & 15) << 4));
        return uint8_t((in & ~g.porta_ddr) | (g.porta_out & g.porta_ddr));
      }
      if (r == 1) {
        if (!(g.pbctl & 4)) return g.portb_ddr;
        return uint8_t((g.portb_out & g.portb_ddr) | uint8_t(~g.portb_ddr));
      }
      return uint8_t((r == 2 ? g.pactl : g.pbctl) & 0x3F);
    }
    case 0xD400: {   // ANTIC
      const int r = a & 0x0F;
      if (r == 0x0B) return uint8_t(g.line >> 1);
      if (r == 0x0F) return uint8_t(g.nmist | 0x1F);
      return 0xFF;
    }
  }
  return 0xFF;
}
void IoWrite(uint16_t a, uint8_t v) {
  switch (a & 0xFF00) {
    case 0xD000: {
      const int r = a & 0x1F;
      g.gtia[r] = v;
      if (r == 0x1E) std::memset(g.coll, 0, sizeof g.coll);   // HITCLR
      // (written early in a visible line - a display list interrupt's STA WSYNC then the colours: this line's already)
      if (r < 0x1C && g.line >= 8 && g.line < 248 && g.line_budget0 - g.budget < 16) {
        Line& ln = g.lines[g.line];
        ln.gt[r] = v;
        if (r >= 0x16 && r <= 0x19) ln.colpf[r - 0x16] = v;
        if (r == 0x1A) ln.colbk = v;
      }
      return;
    }
    case 0xD200: {
      const int r = a & 0x0F;
      if (r < 8) { if (r & 1) g.audc[r >> 1] = v; else g.audf[r >> 1] = v; }
      if (r == 0x08) g.audctl = v;
      if (r == 0x0E) { g.irqen = v; g.irqst |= uint8_t(~v); IrqUpdate(); }
      if (r == 0x0F) g.skctl = v;
      if (r <= 0x09 && !g_quiet) g_snd_writes.push_back({Tick(), uint8_t(r), v});
      return;
    }
    case 0xD300: {
      const int r = a & 3;
      if (r == 0) { if (g.pactl & 4) g.porta_out = v; else g.porta_ddr = v; }
      if (r == 1) { if (g.pbctl & 4) g.portb_out = v; else g.portb_ddr = v; }
      if (r == 2) g.pactl = v;
      if (r == 3) g.pbctl = v;
      return;
    }
    case 0xD400: {
      const int r = a & 0x0F;
      if (r == 0x02) g.dl = uint16_t((g.dl & 0xFF00) | v);
      else if (r == 0x03) g.dl = uint16_t((g.dl & 0x00FF) | v << 8);
      else if (r == 0x0A) g.wsync = true;
      else if (r == 0x0F) g.nmist = 0;   // NMIRES
      else g.antic[r] = v;
      // (CHBASE / CHACTL written early in a visible line: this line's already, as the colours)
      if ((r == 0x09 || r == 0x01) && g.line >= 8 && g.line < 248 && g.line_budget0 - g.budget < 16) {
        if (r == 0x09) g.lines[g.line].chbase = v;
        else g.lines[g.line].chactl = v;
      }
      return;
    }
  }
}

uint8_t Read(void*, uint16_t a) {
  if (a >= 0xD000 && a < 0xD800) return IoRead(a);
  if (a >= 0xC000 && OsOn()) return ROM_altirraos_xl[a - 0xC000];
  if (a >= 0x5000 && a < 0x5800 && SelfTestOn()) return ROM_altirraos_xl[a - 0x5000 + 0x1000];
  return g.ram[a];
}
void Write(void*, uint16_t a, uint8_t v) {
  if (a >= 0xD000 && a < 0xD800) { IoWrite(a, v); return; }
  if (a >= 0xC000 && OsOn()) return;
  if (a >= 0x5000 && a < 0x5800 && SelfTestOn()) return;
  g.ram[a] = v;
}
const m6502::Bus kBus{nullptr, Read, Write};

// ---- the disk: the OS's SIO call answered from the .atr ------------------------------------------------------------
// The device control block ($0300-$030B): the drive's read sector / status (write, put and format: done, unchanged);
// anything else times out. Then as SIO returns: Y = DSTATS, N set on an error.
void ServeSio() {
  uint8_t* r = g.ram;
  const uint8_t dev = r[0x300], unit = r[0x301], cmd = r[0x302];
  const uint16_t buf = uint16_t(r[0x304] | r[0x305] << 8), len = uint16_t(r[0x308] | r[0x309] << 8);
  const unsigned sector = unsigned(r[0x30A] | r[0x30B] << 8);
  uint8_t status = 0x8A;   // (timeout)
  if (dev == 0x31 && unit == 1 && !g_disk.empty()) {
    if (cmd == 0x52) {   // read a sector
      const int size = sector <= 3 ? 128 : g_sector_size;
      const size_t at = sector <= 3 ? size_t(sector - 1) * 128 : 384 + size_t(sector - 4) * size_t(g_sector_size);
      if (sector >= 1 && at + size_t(size) <= g_disk.size()) {
        for (int i = 0; i < size && i < len; ++i) g.ram[uint16_t(buf + i)] = g_disk[at + size_t(i)];
        status = 1;
      } else {
        status = 0x90;   // (device error)
      }
    } else if (cmd == 0x53) {   // status
      const uint8_t st[4] = {uint8_t(g_sector_size == 256 ? 0x30 : 0x10), 0xFF, 0xE0, 0x00};
      for (int i = 0; i < 4 && i < len; ++i) g.ram[uint16_t(buf + i)] = st[i];
      status = 1;
    } else if (cmd == 0x50 || cmd == 0x57 || cmd == 0x21 || cmd == 0x22) {
      status = 1;
    }
  }
  r[0x303] = status;
  r[0x42] = 0;   // CRITIC
  g.cpu.y = status;
  g.cpu.p = uint8_t((g.cpu.p & ~0x82) | (status & 0x80) | (status ? 0 : 2));
  // RTS
  const uint8_t lo = g.ram[0x100 | uint8_t(g.cpu.s + 1)], hi = g.ram[0x100 | uint8_t(g.cpu.s + 2)];
  g.cpu.s = uint8_t(g.cpu.s + 2);
  g.cpu.pc = uint16_t((lo | hi << 8) + 1);
}

// The CPU at kXexTrap with an .xex loading: its next segments into RAM, up to one with an INITAD (run, returning
// here) or the end (RUNAD's program started).
void XexStep() {
  const std::vector<uint8_t>& d = g_xex;
  while (g_xex_at + 4 <= d.size()) {
    if (d[g_xex_at] == 0xFF && d[g_xex_at + 1] == 0xFF) { g_xex_at += 2; continue; }
    const uint16_t from = uint16_t(d[g_xex_at] | d[g_xex_at + 1] << 8), to = uint16_t(d[g_xex_at + 2] | d[g_xex_at + 3] << 8);
    g_xex_at += 4;
    if (to < from) break;
    g.ram[0x2E2] = g.ram[0x2E3] = 0;
    for (unsigned a = from; a <= to && g_xex_at < d.size(); ++a) g.ram[a] = d[g_xex_at++];
    const uint16_t init = uint16_t(g.ram[0x2E2] | g.ram[0x2E3] << 8);
    if (init) {   // JSR init: back to the trap
      const uint16_t ret = uint16_t(kXexTrap - 1);
      g.ram[0x100 | g.cpu.s] = uint8_t(ret >> 8);
      g.cpu.s = uint8_t(g.cpu.s - 1);
      g.ram[0x100 | g.cpu.s] = uint8_t(ret & 0xFF);
      g.cpu.s = uint8_t(g.cpu.s - 1);
      g.cpu.pc = init;
      return;
    }
  }
  g_xex_on = false;
  const uint16_t run = uint16_t(g.ram[0x2E0] | g.ram[0x2E1] << 8);
  if (run) g.cpu.pc = run;
}

// ---- the picture ----------------------------------------------------------------------------------------------------
// atari800's PAL palette (colours_pal.c at its standard preset, colour delay 23.2): measured from the core - a scan
// line per register value (tools: NOTES.md "Native Atari 8-bit AMC and Hover Bovver"). PAL GTIAs show other hues than
// NTSC ones for the same values: AMC's sky is red on PAL, yellow on NTSC.
const uint32_t kPalettePal[128] = {
    0x000400, 0x181818, 0x313031, 0x4A4D4A, 0x6B696B, 0x8C8A8C, 0xADAAAD, 0xD6D3D6,
    0x290000, 0x421000, 0x5A2C00, 0x734908, 0x946121, 0xB58242, 0xD6A66B, 0xFFCF94,
    0x390000, 0x4A0400, 0x631C10, 0x843C29, 0x9C5542, 0xBD7563, 0xDE9A8C, 0xFFC3B5,
    0x390000, 0x520408, 0x6B1821, 0x843439, 0x9C515A, 0xBD717B, 0xE7969C, 0xFFBAC6,
    0x310021, 0x4A0039, 0x631052, 0x84306B, 0x9C498C, 0xBD69AD, 0xDE8ECE, 0xFFB6F7,
    0x290042, 0x42005A, 0x5A1073, 0x732C8C, 0x8C49A5, 0xAD69CE, 0xD68EEF, 0xFFB6FF,
    0x18005A, 0x290073, 0x4A188C, 0x6334A5, 0x7B4DBD, 0x9C6DDE, 0xC692FF, 0xE7BAFF,
    0x00005A, 0x001473, 0x182C8C, 0x3949A5, 0x5261BD, 0x7382DE, 0x94A6FF, 0xBDCFFF,
    0x000842, 0x00205A, 0x083873, 0x29558C, 0x426DA5, 0x6392CE, 0x84B2EF, 0xADDBFF,
    0x001421, 0x002C39, 0x004552, 0x18616B, 0x31798C, 0x5A9AAD, 0x7BBECE, 0xA5E7F7,
    0x002000, 0x003808, 0x005121, 0x186D39, 0x31865A, 0x52A67B, 0x73CB9C, 0x9CF3C6,
    0x002400, 0x003C00, 0x085500, 0x217108, 0x428A21, 0x63AA42, 0x84CF6B, 0xADF794,
    0x002000, 0x003800, 0x185100, 0x396D00, 0x528608, 0x73A629, 0x94CB52, 0xBDEF7B,
    0x001400, 0x182C00, 0x314500, 0x4A6100, 0x6B7900, 0x8C9E21, 0xADBE4A, 0xD6E773,
    0x180800, 0x312000, 0x4A3800, 0x635500, 0x7B6D08, 0x9C8E29, 0xC6B252, 0xEFDB7B,
    0x290000, 0x421000, 0x5A2C00, 0x734908, 0x946121, 0xB58242, 0xD6A66B, 0xFFCF94};
inline uint32_t Col(uint8_t v) { return (g_time.lines == kPal.lines ? kPalettePal : kPalette)[(v >> 1) & 0x7F]; }
int g_steady_lum = -1;   // SetSteadyText
// The hi-res text's luminance: COLPF1's, or the steady one.
inline uint8_t TextLum(uint8_t colpf1) { return uint8_t(g_steady_lum >= 0 ? g_steady_lum : colpf1 & 0x0E); }

// One scan line, in the picture's hi-res pixels (kPicW: colour clocks 44..211, two pixels each): the playfield's class
// per pixel - 0 the background, 1-4 PF0-PF3, kHiFg / kHiBg a hi-res mode's set / clear pixel (PF2's colour, PF1's
// luminance for set ones) - then the players and missiles over it by PRIOR, their collisions noted (GTIA's registers).
constexpr uint8_t kHiFg = 0x10, kHiBg = 0x20;
constexpr int kCcLeft = 44;   // the picture's first colour clock
int WindowLeft(int width) { return width == 1 ? 64 : width == 3 ? 32 : 48; }   // a playfield's first colour clock
int WindowCcs(int width) { return width == 1 ? 128 : width == 3 ? 192 : 160; }

// The playfield's classes for line ln (swap / text_row: an enhanced renderer's cells, as before).
void Playfield(const Line& ln, uint8_t* pf, CellFn swap, int text_row, int dx = 0) {
  std::memset(pf, 0, kPicW);
  const int m = ln.mode;
  if (m < 2 || m > 7 || ln.width == 0) return;
  const int lines = ModeLines(m);
  int y = ln.sub;
  if (m == 7 || m == 5) y >>= 1;
  if (m == 3) y = y < 8 ? y : y - 8;   // (mode 3's descenders: simplified)
  if (ln.chactl & 4) y = (lines > 8 ? lines / 2 : lines) - 1 - y;
  y &= 7;
  // the bytes' first colour clock: the window they were read for (wider with HSCROL), moved right by HSCROL
  const int fetch_w = ln.hscrol >= 0 ? std::min(ln.width + 1, 3) : ln.width;
  const int cc0 = WindowLeft(fetch_w) + std::max(0, int(ln.hscrol));
  const int win0 = (WindowLeft(ln.width) - kCcLeft) * 2, win1 = win0 + WindowCcs(ln.width) * 2;   // shown: this
  const int nbytes = ln.fetch ? ln.fetch : ModeBytes(m, ln.width);
  const int per = m <= 5 ? 8 : 16;   // a byte's hi-res pixels
  auto put = [&](int x, uint8_t c) {
    if (x >= win0 && x < win1 && x >= 0 && x < kPicW) pf[x] = c;
  };
  for (int i = 0; i < nbytes && i < kLineBytes; ++i) {
    // (the machine's picture: the bytes as ANTIC read them; an enhanced one: memory now, as its tracks)
    uint8_t ch = swap ? g.ram[uint16_t((ln.addr & 0xF000) | ((ln.addr + i) & 0x0FFF))] : ln.data[i];
    if (swap && text_row >= 0 && (m == 2 || m == 4) && ln.width == 2 && ln.hscrol < 0) swap(text_row * 40 + i, &ch);
    const int x0 = (cc0 - kCcLeft) * 2 + i * per + dx;   // (dx: RenderTween's shift; the window stays)
    if (m <= 5) {
      const uint8_t bits0 = g.ram[uint16_t(((ln.chbase & 0xFC) << 8) + (ch & 0x7F) * 8 + y)];
      if (m == 2 || m == 3) {
        uint8_t bits = bits0;
        if (ch & 0x80) {
          if (ln.chactl & 1) bits = 0;
          if (ln.chactl & 2) bits = uint8_t(~bits);
        }
        for (int x = 0; x < 8; ++x) put(x0 + x, (bits & (0x80 >> x)) ? kHiFg : kHiBg);
      } else {
        for (int x = 0; x < 4; ++x) {
          int v = (bits0 >> (6 - x * 2)) & 3;
          if (v == 3 && (ch & 0x80)) v = 4;
          put(x0 + x * 2, uint8_t(v));
          put(x0 + x * 2 + 1, uint8_t(v));
        }
      }
    } else {   // modes 6 / 7: 20 characters, each bit two colour clocks, its colour by the character's top bits
      const uint8_t bits = g.ram[uint16_t(((ln.chbase & 0xFE) << 8) + (ch & 0x3F) * 8 + y)];
      for (int x = 0; x < 8; ++x)
        if (bits & (0x80 >> x)) put(x0 + x * 2, uint8_t((ch >> 6) + 1)), put(x0 + x * 2 + 1, uint8_t((ch >> 6) + 1));
    }
  }
}

// The players' and missiles' pixels on line ln: bit n of pm / mm (player / missile n). False: none on the line.
// tw (RenderTween): a player's / missile's bits from another row, its place in hi-res pixels.
bool PlayersMissiles(const Line& ln, uint8_t* pm, uint8_t* mm, const RowTween* tw = nullptr) {
  const uint8_t* t = ln.gt;
  uint8_t graf[4], grafm = 0;
  for (int n = 0; n < 4; ++n) {
    const int from = tw ? tw->graf_from[n] : -1;   // (-1: its own row; off the picture: nothing)
    graf[n] = from == -1 ? t[0x0D + n] : from >= 0 && from < kPicH ? g.lines[from + kTopLine].gt[0x0D + n] : 0;
    const int mfrom = tw ? tw->graf_from[4 + n] : -1;
    const uint8_t gm = mfrom == -1 ? t[0x11] : mfrom >= 0 && mfrom < kPicH ? g.lines[mfrom + kTopLine].gt[0x11] : 0;
    grafm = uint8_t(grafm | (gm & (3 << (n * 2))));
  }
  if (!(graf[0] | graf[1] | graf[2] | graf[3] | grafm)) return false;
  std::memset(pm, 0, kPicW);
  std::memset(mm, 0, kPicW);
  static const int kW[4] = {1, 2, 1, 4};
  bool any = false;
  for (int n = 0; n < 4; ++n) {
    const uint8_t bits = graf[n];
    if (!bits) continue;
    const int w = kW[t[0x08 + n] & 3];
    const int x2 = tw && tw->x2[n] >= 0 ? tw->x2[n] : t[n] * 2;
    for (int b = 0; b < 8; ++b) {
      if (!(bits & (0x80 >> b))) continue;
      const int x = x2 + (b * w - kCcLeft) * 2;
      for (int k = 0; k < w * 2; ++k)
        if (x + k >= 0 && x + k < kPicW) pm[x + k] |= uint8_t(1 << n), any = true;
    }
  }
  for (int n = 0; n < 4; ++n) {
    const int bits = (grafm >> (n * 2)) & 3;
    if (!bits) continue;
    const int w = kW[(t[0x0C] >> (n * 2)) & 3];
    const int x2 = tw && tw->x2[4 + n] >= 0 ? tw->x2[4 + n] : t[0x04 + n] * 2;
    for (int b = 0; b < 2; ++b) {
      if (!(bits & (2 >> b))) continue;
      const int x = x2 + (b * w - kCcLeft) * 2;
      for (int k = 0; k < w * 2; ++k)
        if (x + k >= 0 && x + k < kPicW) mm[x + k] |= uint8_t(1 << n), any = true;
    }
  }
  return any;
}

// A finished line's collisions (as the line ends, the registers as it showed them).
void Collide(int l) {
  const Line& ln = g.lines[l];
  static uint8_t pm[kPicW], mm[kPicW], pf[kPicW];
  if (!PlayersMissiles(ln, pm, mm)) return;
  Playfield(ln, pf, nullptr, -1);
  for (int x = 0; x < kPicW; ++x) {
    if (!(pm[x] | mm[x])) continue;
    const uint8_t c = pf[x];
    const uint8_t pfbit = c == kHiFg ? 4 : (c >= 1 && c <= 4) ? uint8_t(1 << (c - 1)) : 0;
    for (int n = 0; n < 4; ++n) {
      if (pm[x] & (1 << n)) {
        g.coll[4 + n] |= pfbit;
        g.coll[0x0C + n] |= uint8_t(pm[x] & ~(1 << n));
      }
      if (mm[x] & (1 << n)) {
        g.coll[n] |= pfbit;
        g.coll[0x08 + n] |= pm[x];
      }
    }
  }
}

void RenderInto(lr::Frame& out, CellFn swap, const RowTween* tween = nullptr) {
  out.width = kPicW;
  out.height = kPicH;
  out.pixels.resize(size_t(kPicW) * kPicH);
  int text_row = -1;   // the 40-column rows so far (for swap's cell numbers)
  static uint8_t pf[kPicW], pm[kPicW], mm[kPicW];
  for (int py = 0; py < kPicH; ++py) {
    const Line& ln = g.lines[py + kTopLine];
    uint32_t* row = &out.pixels[size_t(py) * kPicW];
    if (ln.sub == 0 && (ln.mode == 2 || ln.mode == 4) && ln.width == 2) ++text_row;
    const RowTween* tw = tween ? &tween[py] : nullptr;
    Playfield(ln, pf, swap, text_row, tw ? tw->pf_dx : 0);
    const bool pmo = PlayersMissiles(ln, pm, mm, tw);
    const uint8_t* t = ln.gt;
    const uint8_t prior = t[0x1B];
    const uint32_t cls[5] = {Col(ln.colbk), Col(ln.colpf[0]), Col(ln.colpf[1]), Col(ln.colpf[2]), Col(ln.colpf[3])};
    const uint32_t hifg = Col(uint8_t((ln.colpf[2] & 0xF0) | TextLum(ln.colpf[1])));
    for (int x = 0; x < kPicW; ++x) {
      uint8_t c = pf[x];
      uint8_t p = pmo ? pm[x] : 0;
      const uint8_t mi = pmo ? mm[x] : 0;
      if (mi) {
        if (prior & 0x10) c = 4;   // the fifth player: the missiles in PF3's colour, as playfield
        else p |= mi;
      }
      const bool hi = c == kHiFg || c == kHiBg;
      const int pfc = hi ? 3 : c;   // (its place in the priorities: a hi-res line is PF2)
      uint32_t col = c == kHiFg ? hifg : cls[hi ? 3 : c];
      if (p) {
        const int n = (p & 1) ? 0 : (p & 2) ? 1 : (p & 4) ? 2 : 3;
        const int grp = n < 2 ? 0 : 1;
        bool pf_over = false;
        if (pfc >= 1 && !(prior & 1)) {
          if (prior & 4) pf_over = true;
          else if ((prior & 8) && pfc <= 2) pf_over = true;
          else if ((prior & 2) && grp == 1) pf_over = true;
        }
        if (!pf_over) {
          uint8_t pc = t[0x12 + n];
          if (prior & 0x20) {   // multicolour players: P0 | P1, P2 | P3
            const uint8_t a = grp == 0 ? p & 3 : (p >> 2) & 3;
            if (a == 3) pc = uint8_t(t[0x12 + grp * 2] | t[0x13 + grp * 2]);
          }
          col = c == kHiFg ? Col(uint8_t((pc & 0xF0) | TextLum(ln.colpf[1]))) : Col(pc);
        }
      }
      row[x] = col;
    }
  }
}
void Render() { RenderInto(g_frame, nullptr); }

bool ReadFile(const std::string& path, std::vector<uint8_t>* d) {
  std::ifstream f(path, std::ios::binary);
  if (!f) return false;
  d->assign(std::istreambuf_iterator<char>(f), {});
  return true;
}

void PowerOn() {
  std::memset(&g, 0, sizeof g);
  g.portb_ddr = 0;
  g.portb_out = 0xFF;
  g.pactl = g.pbctl = 0x3C;
  g.irqst = 0xFF;
  g.skstat = 0xFF;
  g.kbcode = 0xFF;
  g.line = 0;
  g.budget = 0;
  m6502::Reset(g.cpu, kBus);
  StartLine();
}

}  // namespace

void SetNtsc(bool ntsc) { g_time = ntsc ? kNtsc : kPal; }
const Timing& Time() { return g_time; }
double AspectRatio() { return kPicW * 1.04 / kPicH; }

bool Load(const std::string& atr, std::string* err) {
  MakePolys();
  std::vector<uint8_t> d;
  if (!ReadFile(atr, &d) || d.size() < 6) { *err = "can't read " + atr; return false; }
  g_xex_on = false;
  g_xex.clear();
  if (d[0] == 0xFF && d[1] == 0xFF) {   // an .xex: our boot sector (1 sector to $0700, then JMP kXexTrap there)
    g_xex = d;
    g_xex_at = 0;
    g_xex_on = true;
    g_sector_size = 128;
    g_disk.assign(384, 0);
    const uint8_t boot[] = {0x00, 0x01, 0x00, 0x07, 0x06, 0x07, 0x4C, uint8_t(kXexTrap & 0xFF), uint8_t(kXexTrap >> 8)};
    std::memcpy(g_disk.data(), boot, sizeof boot);
  } else {
    if (d.size() < 16 + 384) { *err = "can't read " + atr; return false; }
    if (d[0] != 0x96 || d[1] != 0x02) { *err = atr + ": not an .atr disk image or .xex"; return false; }
    g_sector_size = d[4] | d[5] << 8;
    if (g_sector_size != 128 && g_sector_size != 256) g_sector_size = 128;
    g_disk.assign(d.begin() + 16, d.end());
  }
  PowerOn();
  g_clock = 0;
  g_audio.clear();
  g_snd_writes.clear();
  SndInit();
  // The boot: unseen and silent, until the program's own code runs (out of the ROM and the boot sectors' page).
  const bool quiet = g_quiet;
  g_quiet = true;
  g_booting = true;
  int f = 0;
  for (; f < 900 && !g.cpu.jammed && (g.frames < 30 || g_xex_on || g.cpu.pc >= 0xC000 || g.cpu.pc < 0x0800); ++f)
    RunFrame();
  if (g.cpu.jammed || f == 900)
    std::fprintf(stderr, "atarilite: %s at $%04X after %d frames\n", g.cpu.jammed ? "CPU jammed" : "program not started",
                 g.cpu.pc, f);
  g_booting = false;
  g_quiet = quiet;
  SndInit();
  SyncSound();
  Render();
  return true;
}

void SetJoystick(int port, uint16_t b) {
  uint8_t v = 0;
  if (b & (1u << lr::UP)) v |= 1;
  if (b & (1u << lr::DOWN)) v |= 2;
  if (b & (1u << lr::LEFT)) v |= 4;
  if (b & (1u << lr::RIGHT)) v |= 8;
  if (b & (1u << lr::B)) v |= 16;
  if (port >= 1 && port <= 2) g.joy[port] = v;
}
void SetKeyboard(bool (*held)(unsigned)) { g_keys = held; }

void RunFrame() {
  PollKeys();
  std::memcpy(g_prev_lines, g.lines, sizeof g_prev_lines);   // (the frame just shown: RenderTween's "before")
  g_prev_ok = true;
  const int frame_ticks = g_time.FrameTicks();
  const uint64_t frame_tick0 = g.line_tick - uint64_t(g.line) * uint64_t(g_time.line_ticks);
  g.frame_mt = g.mt;
  const double base = g_clock;
  int slice = 0, free_run = 0;
  bool wrapped = false;
  auto advance = [&](int cycles) {
    if (cycles <= 0) return;
    g.mt += uint64_t(cycles);
    slice += cycles;
    g.budget -= cycles;
    while (g.budget <= 0) {
      const int was = g.line;
      NextLine();
      if (g.line < was) wrapped = true;
    }
  };
  auto frac = [&]() {
    return std::min(1.0, double(g.line * g_time.line_ticks + (g_time.line_ticks - std::max(g.budget, 0))) /
                             frame_ticks);
  };
  if (g.cpu.jammed) {
    static uint16_t told = 0;
    if (told != g.cpu.pc + 1u)
      std::fprintf(stderr, "atarilite: CPU jammed at $%04X (opcode $%02X)\n", g.cpu.pc, Read(nullptr, g.cpu.pc));
    told = uint16_t(g.cpu.pc + 1);
  }
  while (!wrapped && !g.cpu.jammed) {
    if (g.cpu.pc == kSiov && OsOn()) ServeSio();
    if (g_xex_on && g.cpu.pc == kXexTrap) XexStep();
    const bool takes_irq = !g.in_irq && (g.cpu.nmi_pending || (g.cpu.irq_line && !(g.cpu.p & 0x04)));
    if (g.pass_wait && !g.in_irq && !takes_irq) {
      const uint64_t to = g.pass_mt + uint64_t(PassShare());
      if (to > g.mt) {
        advance(int(std::min<uint64_t>(to - g.mt, 4)));
        continue;
      }
      g.pass_wait = false;
      g.pass_on = true;
      g.pass_mt = g.mt;
      g.pass_real = 0;
    }
    const bool was_irq = g.in_irq;
    const uint16_t step_pc = g.cpu.pc;
    const int n = m6502::Step(g.cpu, kBus);
    if (g_pc_profile) g_pc_profile[(was_irq || takes_irq ? 0x10000u : 0u) + step_pc] += uint64_t(n);
    if (takes_irq) {
      g.in_irq = true;
      g.irq_sp = g.cpu.s;
    }
    if (g_log_pc && !g.in_irq) {
      if (!g.in_free) g_log_cycles += uint32_t(n);
      if (g.cpu.pc == g_log_pc) { g_log(g_log_cycles, uint32_t(base)); g_log_cycles = 0; }
    }
    if (g.in_free) {
      free_run += n;
      if (g.cpu.s > g.free_sp || free_run > 4 * frame_ticks) g.in_free = false;
      if (g.in_irq && g.cpu.s > g.irq_sp) g.in_irq = false;
      continue;
    }
    int d = n;
    if (g_pass_pc && g.pass_on && !g.in_irq) {
      g.pass_real += n;
      if (g.pass_real > kPassOut) {
        g.pass_on = false;
      } else {
        const uint64_t to = g.pass_mt + uint64_t(std::min(g.pass_real, PassShare()));
        d = int(to > g.mt ? to - g.mt : 0);
      }
    }
    advance(d);
    if (g.wsync) {   // WSYNC: the CPU waits for the line's end
      g.wsync = false;
      if (g.budget > 0) advance(g.budget);
    }
    if (g.in_irq) {
      if (g.cpu.s > g.irq_sp) g.in_irq = false;
      if (g.pass_on) g.pass_mt += uint64_t(d);
    }
    if (g_pass_pc && !g.in_irq && !was_irq && !takes_irq && g.cpu.pc == g_pass_pc && !g.pass_wait) {
      if (g.pass_on) {
        g.pass_wait = true;
        if (g_pass_follow) {
          uint16_t& h = g.pass_hist[g.pass_hist_at];
          if (g.pass_hist_n == kPassHist) g.pass_hist_sum -= h;
          else ++g.pass_hist_n;
          h = uint16_t(g.pass_real);
          g.pass_hist_sum += h;
          g.pass_hist_at = (g.pass_hist_at + 1) % kPassHist;
        }
      } else {
        g.pass_on = true;
        g.pass_mt = g.mt;
        g.pass_real = 0;
      }
    }
    if (g_free_pc && g.cpu.pc == g_free_pc) {
      g.in_free = true;
      g.free_sp = g.cpu.s;
      free_run = 0;
    }
    if (g_observer && (g_sync_pc ? g.cpu.pc == g_sync_pc && !was_irq : slice >= 256)) {
      slice = 0;
      ++g_sync_count;
      g_observer(base + (wrapped ? 1.0 : frac()));
    } else if (!g_observer && g_sync_pc && g.cpu.pc == g_sync_pc && !was_irq) {
      ++g_sync_count;
    }
  }
  if (g_observer && !g_sync_pc) g_observer(base + 1.0);
  ++g.frames;
  g_clock = base + 1;
  if (g_quiet) {
    g_snd_writes.clear();
    Render();
    return;
  }
  // The sound: the frame's machine cycles run through POKEY, each register write at its cycle; a sample the average of
  // its cycles' level, AC coupled.
  const double samples = kRate / g_time.Fps() + g_snd_carry;
  const int count = int(samples);
  g_snd_carry = samples - count;
  size_t wi = 0;
  const double per = double(frame_ticks) / count;
  double at = 0;
  uint64_t t = frame_tick0;
  for (int k = 0; k < count; ++k) {
    at += per;
    const uint64_t to = frame_tick0 + uint64_t(at);
    int sum = 0, n = 0;
    for (; t < to; ++t) {
      while (wi < g_snd_writes.size() && g_snd_writes[wi].tick <= t) {
        SndWrite(g_snd_writes[wi].reg, g_snd_writes[wi].value);
        ++wi;
      }
      SndCycle();
      sum += SndLevel();
      ++n;
    }
    const double level = n ? double(sum) / n : 0.0;
    g_snd.dc += (level - g_snd.dc) * 0.0026;   // (~20 Hz)
    const int16_t v = int16_t(std::clamp((level - g_snd.dc) * 360.0, -32767.0, 32767.0));
    g_audio.push_back(v);
    g_audio.push_back(v);
  }
  for (; wi < g_snd_writes.size(); ++wi) SndWrite(g_snd_writes[wi].reg, g_snd_writes[wi].value);
  g_snd_writes.clear();
  Render();
}

void SetFreeRoutine(uint16_t pc) { g_free_pc = pc; }
void SetPassClock(uint16_t pc, int cycles, bool follow, double scale) {
  g_pass_scale = scale;
  if (pc != g_pass_pc) g.pass_on = g.pass_wait = false;
  g_pass_pc = pc;
  g_pass_cycles = cycles;
  g_pass_follow = follow;
}
void SetPassLog(uint16_t pc, void (*log)(uint32_t, uint32_t)) {
  g_log_pc = log ? pc : 0;
  g_log = log;
  g_log_cycles = 0;
}
double Clock() { return g_clock; }
uint32_t SyncCount() { return g_sync_count; }
void SetObserver(void (*observer)(double), uint16_t sync_pc) {
  g_observer = observer;
  g_sync_pc = sync_pc;
}
void RenderScreen(lr::Frame& out, CellFn swap) { RenderInto(out, swap); }
void RenderTween(lr::Frame& out, const RowTween* rows) { RenderInto(out, nullptr, rows); }
bool Row(int py, bool before, RowInfo* out) {
  if (py < 0 || py >= kPicH || (before && !g_prev_ok)) return false;
  const Line& ln = (before ? g_prev_lines : g.lines)[py + kTopLine];
  out->mode = ln.mode;
  out->addr = ln.addr;
  out->hscrol = ln.hscrol;
  for (int n = 0; n < 8; ++n) out->hpos[n] = ln.gt[n];
  for (int n = 0; n < 4; ++n) out->graf[n] = ln.gt[0x0D + n];
  out->graf[4] = ln.gt[0x11];
  return true;
}
uint32_t Rgb(int color) { return Col(uint8_t(color)); }
void DrawGlyph(lr::Frame& out, int x0, int y0, uint8_t ch) {
  for (int y = 0; y < 8; ++y) {
    const int py = kScreenY + y0 + y;
    if (py < 0 || py >= int(out.height)) continue;
    const Line& ln = g.lines[py + kTopLine];
    const bool hires = ln.mode == 2 || ln.mode == 3;
    if (!hires && ln.mode != 4 && ln.mode != 5) continue;
    int gy = y;
    if (ln.chactl & 4) gy = 7 - gy;
    uint8_t bits = g.ram[uint16_t(((ln.chbase & 0xFC) << 8) + (ch & 0x7F) * 8 + gy)];
    uint32_t* row = &out.pixels[size_t(py) * out.width];
    auto put = [&](int x, uint32_t c) {
      x += kScreenX + x0;
      if (x >= 0 && x < int(out.width)) row[x] = c;
    };
    if (hires) {
      if (ch & 0x80) {
        if (ln.chactl & 1) bits = 0;
        if (ln.chactl & 2) bits = uint8_t(~bits);
      }
      const uint32_t fg = Col(uint8_t((ln.colpf[2] & 0xF0) | TextLum(ln.colpf[1])));
      for (int x = 0; x < 8; ++x)
        if (bits & (0x80 >> x)) put(x, fg);
    } else {
      const uint32_t pal[4] = {0, Col(ln.colpf[0]), Col(ln.colpf[1]), Col(ln.colpf[(ch & 0x80) ? 3 : 2])};
      for (int x = 0; x < 4; ++x) {
        const int v = (bits >> (6 - x * 2)) & 3;
        if (v) put(x * 2, pal[v]), put(x * 2 + 1, pal[v]);
      }
    }
  }
}
const lr::Frame& LastFrame() { return g_frame; }
uint8_t Peek(uint16_t a) { return g.ram[a]; }
const uint8_t* Ram() { return g.ram; }
uint8_t* RamW() { return g.ram; }
std::vector<int16_t>& Audio() { return g_audio; }

bool SaveState(std::vector<uint8_t>& out) {
  out.assign(reinterpret_cast<const uint8_t*>(&g), reinterpret_cast<const uint8_t*>(&g) + sizeof g);
  return true;
}
// (+ the pass count, as c64lite / c16lite: a view timing steps by it sees only the real frames' passes)
// (+ the frame before's lines: RenderTween's)
void Snapshot(std::vector<uint8_t>& out) {
  constexpr size_t kAt = sizeof g + sizeof g_clock + sizeof g_sync_count;
  out.resize(kAt + sizeof g_prev_lines + 1);
  std::memcpy(out.data(), &g, sizeof g);
  std::memcpy(out.data() + sizeof g, &g_clock, sizeof g_clock);
  std::memcpy(out.data() + sizeof g + sizeof g_clock, &g_sync_count, sizeof g_sync_count);
  std::memcpy(out.data() + kAt, g_prev_lines, sizeof g_prev_lines);
  out[kAt + sizeof g_prev_lines] = g_prev_ok;
}
void Restore(const std::vector<uint8_t>& in) {
  constexpr size_t kAt = sizeof g + sizeof g_clock + sizeof g_sync_count;
  if (in.size() != kAt + sizeof g_prev_lines + 1) return;
  std::memcpy(&g, in.data(), sizeof g);
  std::memcpy(&g_clock, in.data() + sizeof g, sizeof g_clock);
  std::memcpy(&g_sync_count, in.data() + sizeof g + sizeof g_clock, sizeof g_sync_count);
  std::memcpy(g_prev_lines, in.data() + kAt, sizeof g_prev_lines);
  g_prev_ok = in[kAt + sizeof g_prev_lines] != 0;
}
void SetQuiet(bool quiet) { g_quiet = quiet; }
void SetSteadyText(int lum) { g_steady_lum = lum < 0 ? -1 : lum & 0x0E; }
void SyncSound() {
  for (int c = 0; c < 4; ++c) { SndWrite(c * 2, g.audf[c]); SndWrite(c * 2 + 1, g.audc[c]); }
  SndWrite(8, g.audctl);
}
bool LoadState(const std::vector<uint8_t>& in) {
  if (in.size() != sizeof g) return false;
  std::memcpy(&g, in.data(), sizeof g);
  g_prev_ok = false;   // (no frame before it: RenderTween draws it as it is)
  SndInit();
  SyncSound();
  Render();
  return true;
}
void SetPcProfile(uint64_t* counts) { g_pc_profile = counts; }
bool Jammed(uint16_t* pc) {
  if (pc) *pc = g.cpu.pc;
  return g.cpu.jammed;
}

}  // namespace atarilite
