// c64lite.cpp - see c64lite.h.
#include "c64lite.h"

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <cstdlib>
#include <fstream>
#include <iterator>

#include "libretro.h"
#include "m6502.h"
#include "sid.h"   // reSID (third_party/resid)

namespace c64lite {

// VICE's "pepto-pal" palette.
const uint32_t kPalette[16] = {0x000000, 0xFFFFFF, 0x68372B, 0x70A4B2, 0x6F3D86, 0x588D43, 0x352879, 0xB8C76F,
                               0x6F4F25, 0x433900, 0x9A6759, 0x444444, 0x6C6C6C, 0x9AD284, 0x6C5EB5, 0x959595};

namespace {

// A 6526 CIA: the ports, timers A and B (one-shot / continuous, counting the clock), the interrupt flags and mask.
// (No TOD clock, no serial port: the KERNAL's IRQ and our games don't use them.)
struct Cia {
  uint8_t pra, prb, ddra, ddrb, cra, crb, icr, mask;
  int32_t ta, tb;         // counters
  uint16_t ta_latch, tb_latch;
};

struct State {
  uint8_t ram[65536];
  uint8_t color[1024];   // colour RAM ($D800, 4 bits)
  uint8_t vic[64];       // $D000.. (mirrored every 64 bytes; $D012 / $D011 bit 7 written = the raster compare)
  uint8_t vic_irq;       // $D019's flags (bit 0: the raster reached the compare line)
  uint8_t col_ss, col_sb;   // sprite-sprite / sprite-background collisions ($D01E / $D01F) since they were last read
  int coll_line;            // the raster line this frame's collisions are worked out to
  // The registers the picture uses, line by line as the last frame set them (raster effects: Voidrunner changes the
  // background every 3 lines from its raster IRQ): kLineRegs of them for each raster line; line_done = the lines
  // filled so far this frame (a write at line L holds from L on).
  uint8_t line_regs[312][8];
  int line_done;
  int last_line;
  uint16_t bgw[64], bgw_last[64];   // the raster lines of $D021 writes: this frame's, the last frame's
  int bgw_n, bgw_last_n;
  uint8_t sid[32];       // $D400.. (the last value written to each register)
  uint8_t port_ddr, port_data;   // the 6510's $00 / $01 (memory banking)
  Cia cia1, cia2;
  m6502::Cpu cpu;
  uint8_t joy[3];        // ports 1 / 2: active-high up down left right fire (bits 0-4)
  int cpu_carry;         // cycles the last frame ran over
  uint64_t cia_frac;     // CIA ticks owed (machine cycles x frame_cycles, in CPU-cycle units)
  uint64_t mt;           // machine time (cycles): the CPU's, less a free routine's / a pass clock's even share a pass
  uint64_t frame_mt;     // machine time at this frame's start (the raster)
  int frame_want;        // this frame's CPU budget (the raster: a frame's budget spans all its lines)
  bool in_free;          // in the free routine: until the stack rises above free_sp
  uint8_t free_sp;
  bool in_irq;           // in an interrupt's handler: until its RTI (the stack above irq_sp)
  uint8_t irq_sp;
  bool pass_on;          // the pass clock is counting (the game is in its main loop)
  bool pass_wait;        // at the loop's top, waiting out the last pass's share (IRQs taken meanwhile)
  uint16_t pass_hist[384];   // following: the last passes' CPU cycles (ring), their sum, how many
  int pass_hist_at, pass_hist_n;
  uint32_t pass_hist_sum;
  uint64_t pass_mt;      // machine time at the last pass's start
  int pass_real;         // the game's CPU cycles since then (the IRQs' not counted)
  // SetPassLine (a BASIC game): the line BASIC was on, the last passes' cycles (ring), their sum, how many
  uint16_t pass_line_prev;
  uint32_t line_hist[64];
  int line_hist_at, line_hist_n;
  uint64_t line_hist_sum;
  bool prg_pending;      // the program waits for BASIC's READY
  // The rows as the VIC showed them this frame (SetRowLatch): each character row's screen and colour codes taken when
  // the raster reached it (its bad line) - a later write to a row already shown waits for the next frame.
  uint8_t shown_ch[1000], shown_cl[1000];
  int shown_rows;        // rows taken so far this frame
  // The sprites' registers and pointers line by line this frame (SetSpriteLines: a game that moves / repoints its
  // sprites down the screen - a multiplexer): kSprRegs for each raster line, spr_done = the lines filled so far.
  uint8_t spr_lines[312][40];
  int spr_done;
};
State g;
bool g_row_latch = false;
bool g_spr_lines = false;
uint8_t g_basic[0x2000], g_kernal[0x2000], g_chargen[0x1000];
std::string g_rom_dir;
std::vector<uint8_t> g_prg;
bool (*g_keys)(unsigned) = nullptr;
Timing g_time = kPal;
// The SID: reSID (a 6581, the original C64's), fed the game's register writes at the moments they happen.
reSID::SID g_sid;
struct SidWrite { uint64_t cycle; uint8_t reg, value; };
std::vector<SidWrite> g_sid_writes;   // this frame's, machine-time stamped
uint8_t g_voices = 7;                  // the voices heard (bit 0: voice 1, ...; MuteVoices)
void SidInit() {
  g_sid.set_chip_model(reSID::MOS6581);
  g_sid.set_sampling_parameters(g_time.clock, reSID::SAMPLE_RESAMPLE, 48000);
  g_sid.reset();
  g_sid.set_voice_mask(reSID::reg4(g_voices));
  g_sid_writes.clear();
}
lr::Frame g_frame;
std::vector<int16_t> g_audio;
double g_clock = 0;                      // frames run (Clock)
bool g_quiet = false;                    // run-ahead frames: no sound
void (*g_observer)(double) = nullptr;
void (*g_frame_observer)(double) = nullptr;   // (SetFrameObserver)
bool g_sync_in_irq = false;   // (SetObserver: sync_pc is in an IRQ handler)
uint16_t g_boot_pc = 0;       // (SetBootPc: reached yet?)
bool g_boot_reached = false;
uint16_t g_sync_pc = 0;
uint16_t g_sync_also[4] = {0, 0, 0, 0};    // (AddSyncPc: more sync addresses)
bool IsSyncPc(uint16_t pc) {
  if (pc == g_sync_pc) return true;
  for (uint16_t a : g_sync_also)
    if (a && pc == a) return true;
  return false;
}
uint32_t g_sync_count = 0;                // (SyncCount)                  // the observer's moment: the CPU at this address (0: every slice)
uint16_t g_free_pc = 0, g_pass_pc = 0, g_log_pc = 0;
int g_pass_cycles = 0;
bool g_pass_follow = false;
double g_pass_scale = 1.0;   // (SetPassClock's scale: the Game speed)
constexpr int kPassHist = 384;           // (following: the passes averaged - a whole number of the game's work cycles)
// CPU cycles without a pass: out of the main loop (the time from there on is real - a fixed share's games: Matrix's
// death runs out of the loop). Following (Voidrunner C64): its long passes are the game's own - the enemy batch passes
// reach ~25000 every 288 passes; cut off at 16000 they ran at real time (~0.6 frame), made alternate enemy steps
// early / late and played ~13% fast - so they go in the share, and the pass exit (SetPassExit: where the game leaves
// its loop - a death, a level's end) says it's out at once. (The history ring is uint16_t: under 65536.)
constexpr int kPassOut = 16000, kPassOutFollow = 60000;
uint16_t g_pass_exit = 0;
uint16_t g_pass_line = 0;   // SetPassLine: a BASIC game's pass starts when BASIC reaches this line (0: off)
constexpr int kPassOutLine = 400000;   // (a BASIC game: its passes are long)
void (*g_log)(uint32_t, uint32_t) = nullptr;
uint32_t g_log_cycles = 0;

// A pass's share of machine time: fixed, or following the game - the mean of the last kPassHist passes' own cycles
// (the start value filling in until there are that many).
// (Scaled by this frame's sprite DMA: the VIC's sprite fetches shrink the frame's CPU time, and a fixed pace is a
// fixed share of the frame, however many sprites are shown.)
double g_dma_scale = 1.0;
// The IRQs' time free under the pass clock (SetPassIrqFree): the machine's time stands still while a handler runs.
bool g_irq_free = false;
int PassShare() {
  if (g_pass_line) {   // (a BASIC game: the mean of its last passes, the start value until there's one)
    if (g.line_hist_n == 0) return int(g_pass_cycles * g_pass_scale + 0.5);
    return int(double(g.line_hist_sum) / g.line_hist_n * g_pass_scale + 0.5);
  }
  if (!g_pass_follow) return int(g_pass_cycles * g_pass_scale * g_dma_scale + 0.5);
  const uint32_t sum = g.pass_hist_sum + uint32_t(kPassHist - g.pass_hist_n) * uint32_t(g_pass_cycles);
  return int(double(sum) / kPassHist * g_pass_scale * g_dma_scale);   // (truncated: at 1, exactly as before)
}
int Lines() { return g_time.frame_cycles / g_time.line_cycles; }
// The raster line: the frame's machine time so far (the CPU's budget is the frame), laid over the lines as a real
// C64 gives the CPU its time - a whole line's cycles, but 23 on a bad line (every 8th of the screen's, by $D011's
// vertical scroll). (Spread evenly, a raster IRQ handler's read of $D012 ~65 cycles in landed a line later than on
// the machine: Voidrunner's chain, which adds 3 to what it reads, stepped 4 lines and ran 50 lines too far.)
int RasterLine(int ahead = 0) {
  static int table_lines = 0;
  static uint16_t start[8][320];   // per vertical scroll: the CPU cycle each line starts at
  const int lines = Lines();
  if (table_lines != lines) {
    for (int ys = 0; ys < 8; ++ys) {
      int at = 0;
      for (int l = 0; l < lines; ++l) {
        start[ys][l] = uint16_t(at);
        at += g_time.line_cycles - ((l >= 0x30 && l <= 0xF7 && (l & 7) == ys) ? 40 : 0);
      }
    }
    table_lines = lines;
  }
  if (g.frame_want <= 0) return 0;
  const double e = double(g.mt - g.frame_mt + uint64_t(ahead)) * g_time.CpuCycles() / g.frame_want;
  const uint16_t* s = start[g.vic[0x11] & 7];
  const int l = int(std::upper_bound(s, s + lines, uint16_t(std::min(e, 65535.0))) - s) - 1;
  return std::clamp(l, 0, lines - 1);
}

// --- keyboard + joysticks: CIA 1 port A drives the keyboard's columns, port B reads its rows; joystick 2 is wired to
// port A, joystick 1 to port B - pins pulled low, as keys are ----------------------------------------------------
// kMatrix[column (PA bit)][row (PB bit)] (RETROK codes, 0: none); KERNAL key code = column x 8 + row.
const unsigned kMatrix[8][8] = {
    {RETROK_BACKSPACE, RETROK_RETURN, RETROK_RIGHT, RETROK_F7, RETROK_F1, RETROK_F3, RETROK_F5, RETROK_DOWN},
    {'3', 'w', 'a', '4', 'z', 's', 'e', RETROK_LSHIFT},
    {'5', 'r', 'd', '6', 'c', 'f', 't', 'x'},
    {'7', 'y', 'g', '8', 'b', 'h', 'u', 'v'},
    {'9', 'i', 'j', '0', 'm', 'k', 'o', 'n'},
    {'+', 'p', 'l', '-', '.', ';', '@', ','},
    {'\\', '*', '\'', RETROK_HOME, RETROK_RSHIFT, '=', '^', '/'},
    {'1', '`', RETROK_LCTRL, '2', RETROK_SPACE, RETROK_TAB, 'q', RETROK_ESCAPE}};
uint16_t g_joy_at[16];
int g_joy_at_n = 0;
uint8_t g_joy_alt = 0;
uint8_t Port2Joy() {
  const uint16_t at = uint16_t(g.cpu.pc - 3);   // (an absolute read: the instruction's 3 bytes are fetched)
  for (int i = 0; i < g_joy_at_n; ++i)
    if (g_joy_at[i] == at) return g_joy_alt;
  return g.joy[2];
}
void Pins(uint8_t* pa, uint8_t* pb) {
  uint8_t a = uint8_t((g.cia1.pra | ~g.cia1.ddra) & ~Port2Joy());
  uint8_t b = uint8_t((g.cia1.prb | ~g.cia1.ddrb) & ~g.joy[1]);
  if (g_keys)
    for (int pass = 0; pass < 2; ++pass)   // (a key joins its column and row lines: low on one pulls the other)
      for (int c = 0; c < 8; ++c)
        for (int r = 0; r < 8; ++r)
          if (kMatrix[c][r] && g_keys(kMatrix[c][r])) {
            if (!(a >> c & 1)) b &= uint8_t(~(1 << r));
            if (!(b >> r & 1)) a &= uint8_t(~(1 << c));
          }
  *pa = a;
  *pb = b;
}

// --- the CIAs ------------------------------------------------------------------------------------------------------
uint8_t CiaRead(Cia& c, int reg, bool is_cia1) {
  switch (reg) {
    case 0x0:
    case 0x1: {
      uint8_t pa = uint8_t(c.pra | ~c.ddra), pb = uint8_t(c.prb | ~c.ddrb);
      if (is_cia1) Pins(&pa, &pb);
      return reg == 0 ? pa : pb;
    }
    case 0x2: return c.ddra;
    case 0x3: return c.ddrb;
    case 0x4: return uint8_t(c.ta & 0xFF);
    case 0x5: return uint8_t((c.ta >> 8) & 0xFF);
    case 0x6: return uint8_t(c.tb & 0xFF);
    case 0x7: return uint8_t((c.tb >> 8) & 0xFF);
    case 0xD: {   // the flags (bit 7: one is enabled), cleared by the read
      const uint8_t v = uint8_t(c.icr | ((c.icr & c.mask) ? 0x80 : 0));
      c.icr = 0;
      return v;
    }
    case 0xE: return c.cra;
    case 0xF: return c.crb;
  }
  return 0;   // (TOD, serial)
}
void CiaWrite(Cia& c, int reg, uint8_t v) {
  switch (reg) {
    case 0x0: c.pra = v; break;
    case 0x1: c.prb = v; break;
    case 0x2: c.ddra = v; break;
    case 0x3: c.ddrb = v; break;
    case 0x4: c.ta_latch = uint16_t((c.ta_latch & 0xFF00) | v); break;
    case 0x5:
      c.ta_latch = uint16_t((c.ta_latch & 0xFF) | v << 8);
      if (!(c.cra & 1)) c.ta = c.ta_latch;   // (stopped: the counter loads)
      break;
    case 0x6: c.tb_latch = uint16_t((c.tb_latch & 0xFF00) | v); break;
    case 0x7:
      c.tb_latch = uint16_t((c.tb_latch & 0xFF) | v << 8);
      if (!(c.crb & 1)) c.tb = c.tb_latch;
      break;
    case 0xD:
      if (v & 0x80) c.mask |= v & 0x1F;
      else c.mask &= uint8_t(~v & 0x1F);
      break;
    case 0xE:
      if (v & 0x10) c.ta = c.ta_latch;   // force load (a strobe)
      c.cra = v & 0xEF;
      break;
    case 0xF:
      if (v & 0x10) c.tb = c.tb_latch;
      c.crb = v & 0xEF;
      break;
  }
}
// A timer counting `n` clocks: its underflows flag the ICR (bit) and reload from the latch (a period of latch + 1);
// one-shot stops at the first.
void TimerTick(int32_t& t, uint16_t latch, uint8_t& cr, uint8_t& icr, uint8_t bit, int n) {
  if (!(cr & 1) || (cr & 0x60)) return;   // (stopped, or counting something but the clock: not modelled)
  t -= n;
  while (t < 0) {
    icr |= bit;
    t += latch + 1;
    if (cr & 0x08) { cr &= 0xFE; t = latch; break; }
  }
}
void CiaTick(Cia& c, int n) {
  TimerTick(c.ta, c.ta_latch, c.cra, c.icr, 0x01, n);
  TimerTick(c.tb, c.tb_latch, c.crb, c.icr, 0x02, n);
}
bool CiaIrq(const Cia& c) { return (c.icr & c.mask) != 0; }

// --- the bus -------------------------------------------------------------------------------------------------------
// The 6510's port ($01; inputs float high): LORAM bit 0, HIRAM bit 1, CHAREN bit 2.
uint8_t PortBits() { return uint8_t(g.port_data | ~g.port_ddr); }
bool BasicIn() { return (PortBits() & 3) == 3; }
bool KernalIn() { return (PortBits() & 2) != 0; }
// $D000-$DFFF: 0 RAM, 1 I/O, 2 the character ROM
int DArea() {
  const uint8_t p = PortBits();
  if (!(p & 3)) return 0;
  return (p & 4) ? 1 : 2;
}

// The registers kept per line: $D016 (multicolour, X scroll), $D018 (screen / characters), $D020 - $D023 (colours),
// $D011 (Y scroll, rows, display, bitmap / extended colour), $D024 (extended colour's 4th background).
constexpr int kLineRegs = 8;
constexpr uint8_t kLineReg[kLineRegs] = {0x16, 0x18, 0x20, 0x21, 0x22, 0x23, 0x11, 0x24};
void FillLines(int to) {   // lines line_done + 1 .. to hold the registers as they are now
  to = std::min(to, 311);
  for (int l = g.line_done + 1; l <= to; ++l)
    for (int k = 0; k < kLineRegs; ++k) g.line_regs[l][k] = g.vic[kLineReg[k]];
  g.line_done = std::max(g.line_done, to);
}

void CollideTo(int line);
uint8_t VicRead(uint16_t va);
int RasterLine(int ahead);

// The character rows the raster has reached by `line`, taken as they are now (a row is fetched on its bad line:
// line 51 + 8 row with the vertical scroll at 3).
void LatchTo(int line) {
  const uint16_t screen = uint16_t((g.vic[0x18] >> 4) * 0x400);
  const int ys = (g.vic[0x11] & 7) - 3;
  while (g.shown_rows < 25 && 51 + g.shown_rows * 8 + ys <= line) {
    const int r = g.shown_rows++;
    for (int c = r * 40; c < r * 40 + 40; ++c) {
      g.shown_ch[c] = VicRead(uint16_t(screen + c));
      g.shown_cl[c] = g.color[c];
    }
  }
}
// The sprite registers kept per line (SetSpriteLines): $D000-$D010, $D015 $D017 $D01B $D01C $D01D, $D025-$D02E, then
// the 8 pointers (the screen's last 8 bytes).
constexpr int kSprRegs = 32;
constexpr uint8_t kSprReg[kSprRegs] = {0x00, 0x01, 0x02, 0x03, 0x04, 0x05, 0x06, 0x07, 0x08, 0x09, 0x0A, 0x0B,
                                       0x0C, 0x0D, 0x0E, 0x0F, 0x10, 0x15, 0x17, 0x1B, 0x1C, 0x1D, 0x25, 0x26,
                                       0x27, 0x28, 0x29, 0x2A, 0x2B, 0x2C, 0x2D, 0x2E};
uint16_t PointerBase() {
  const int bank = 3 - (uint8_t(g.cia2.pra | ~g.cia2.ddra) & 3);
  return uint16_t(bank * 0x4000 + (g.vic[0x18] >> 4) * 0x400 + 0x3F8);
}
void FillSprLines(int to) {   // lines spr_done + 1 .. to hold the sprite registers as they are now
  to = std::min(to, 311);
  if (to <= g.spr_done) return;
  uint8_t now[40];
  for (int k = 0; k < kSprRegs; ++k) now[k] = g.vic[kSprReg[k]];
  const uint16_t pb = PointerBase();
  for (int i = 0; i < 8; ++i) now[kSprRegs + i] = g.ram[uint16_t(pb + i)];
  for (int l = g.spr_done + 1; l <= to; ++l) std::memcpy(g.spr_lines[l], now, 40);
  g.spr_done = to;
}
bool IsSprReg(int r) { return r <= 0x10 || r == 0x15 || r == 0x17 || (r >= 0x1B && r <= 0x1D) || (r >= 0x25 && r <= 0x2E); }

// A write to the screen the VIC shows (its bank's $D018 screen) or to colour RAM: the rows already reached keep their
// codes for this frame.
inline void LatchBeforeWrite() { if (g_row_latch && g.shown_rows < 25) LatchTo(RasterLine(0)); }
bool InScreen(uint16_t a) {
  const int bank = 3 - (uint8_t(g.cia2.pra | ~g.cia2.ddra) & 3);
  const uint16_t base = uint16_t(bank * 0x4000 + (g.vic[0x18] >> 4) * 0x400);
  return uint16_t(a - base) < 1000;
}

uint8_t IoRead(uint16_t a) {
  if (a < 0xD400) {
    const int r = a & 0x3F;
    // (an absolute load reads on its 4th cycle: 3 after the instruction's start, which is the machine time we have -
    // it decides whether a raster IRQ handler's read is still on the IRQ's line: Voidrunner's chain steps 4 lines)
    if (r == 0x12) return uint8_t(RasterLine(3));
    if (r == 0x11) return uint8_t((g.vic[0x11] & 0x7F) | (RasterLine(3) >> 8) << 7);
    if (r == 0x19) return uint8_t(g.vic_irq | 0x70 | ((g.vic_irq & g.vic[0x1A] & 0x0F) ? 0x80 : 0));
    if (r == 0x1A) return uint8_t(g.vic[0x1A] | 0xF0);
    if (r == 0x1E || r == 0x1F) {   // the collisions as the raster has drawn so far (the read clears them)
      CollideTo(RasterLine(3));
      uint8_t& c = r == 0x1E ? g.col_ss : g.col_sb;
      const uint8_t v = c;
      c = 0;
      return v;
    }
    // (the bits the VIC doesn't have read as 1: Laser Zone C64 times its guns' charge by INC $D025 / $D026 up to $F3 /
    // $F8 - from $07 that's one step on a C64, 240 without these)
    if (r == 0x16) return uint8_t(g.vic[r] | 0xC0);
    if (r == 0x18) return uint8_t(g.vic[r] | 0x01);
    if (r >= 0x20 && r <= 0x2E) return uint8_t(g.vic[r] | 0xF0);
    if (r >= 0x2F) return 0xFF;
    return g.vic[r];
  }
  if (a < 0xD800) return 0;   // (the SID's readable registers: paddles / oscillator 3 - unused)
  if (a < 0xDC00) return uint8_t(0xF0 | g.color[a & 0x3FF]);
  if (a < 0xDD00) return CiaRead(g.cia1, a & 0x0F, true);
  if (a < 0xDE00) return CiaRead(g.cia2, a & 0x0F, false);
  return 0xFF;
}

uint8_t Read(void*, uint16_t a) {
  if (a < 2) return a == 0 ? g.port_ddr : uint8_t((g.port_data & g.port_ddr) | (0x17 & ~g.port_ddr));
  if (a >= 0xA000 && a < 0xC000 && BasicIn()) return g_basic[a & 0x1FFF];
  if (a >= 0xE000 && KernalIn()) return g_kernal[a & 0x1FFF];
  if (a >= 0xD000 && a < 0xE000) {
    const int area = DArea();
    if (area == 1) return IoRead(a);
    if (area == 2) return g_chargen[a & 0x0FFF];
  }
  return g.ram[a];
}

void Write(void*, uint16_t a, uint8_t v) {
  if (a < 2) {
    if (a == 0) g.port_ddr = v; else g.port_data = v;
    return;
  }
  if (a >= 0xD000 && a < 0xE000 && DArea() == 1) {
    if (a < 0xD400) {
      const int r = a & 0x3F;
      if (r == 0x19) g.vic_irq &= uint8_t(~v & 0x0F);   // (acknowledged)
      else {
        if (r == 0x11 || r == 0x16 || r == 0x18 || (r >= 0x20 && r <= 0x24)) FillLines(RasterLine() - 1);   // (from this line on)
        if (r == 0x18 || r == 0x11) LatchBeforeWrite();
        if (g_spr_lines && (IsSprReg(r) || r == 0x18)) {   // (the lines so far keep them; collisions to here first)
          CollideTo(RasterLine() - 1);
          FillSprLines(RasterLine() - 1);
        }
        if (r == 0x21 && g.bgw_n < 64) g.bgw[g.bgw_n++] = uint16_t(RasterLine());
        g.vic[r] = v;
      }
    } else if (a < 0xD800) {
      g.sid[a & 0x1F] = v;
      if (!g_quiet) g_sid_writes.push_back({g.mt, uint8_t(a & 0x1F), v});
    } else if (a < 0xDC00) {
      LatchBeforeWrite();
      g.color[a & 0x3FF] = v & 0x0F;
    } else if (a < 0xDD00) {
      CiaWrite(g.cia1, a & 0x0F, v);
    } else if (a < 0xDE00) {
      CiaWrite(g.cia2, a & 0x0F, v);
    }
    return;
  }
  if (g_row_latch && InScreen(a)) LatchBeforeWrite();
  if (g_spr_lines && uint16_t(a - PointerBase()) < 8) FillSprLines(RasterLine() - 1);
  g.ram[a] = v;   // (under the ROMs too)
}

const m6502::Bus kBus{nullptr, Read, Write};
uint64_t* g_pc_profile = nullptr;   // (tests: SetPcProfile)

// BASIC's main loop (MAIN: JMP ($0302) - the line input after READY.): the moment the program is loaded and RUN typed.
constexpr uint16_t kBasicMain = 0xA480;
void InjectProgram() {
  g.prg_pending = false;
  const uint16_t at = uint16_t(g_prg[0] | g_prg[1] << 8), end = uint16_t(at + g_prg.size() - 2);
  for (size_t i = 2; i < g_prg.size(); ++i) g.ram[uint16_t(at + i - 2)] = g_prg[i];
  for (int p : {0x2D, 0x2F, 0x31}) { g.ram[p] = uint8_t(end); g.ram[p + 1] = uint8_t(end >> 8); }
  // the KERNAL's own LOAD pointers too (STAL $AC/$AD, EAL $AE/$AF), as a real LOAD leaves them (vic20lite: 3D Labyrinth)
  g.ram[0xAC] = uint8_t(at); g.ram[0xAD] = uint8_t(at >> 8);
  g.ram[0xAE] = uint8_t(end); g.ram[0xAF] = uint8_t(end >> 8);
  const char run[] = {'R', 'U', 'N', 13};
  for (int i = 0; i < 4; ++i) g.ram[0x0277 + i] = uint8_t(run[i]);
  g.ram[0xC6] = 4;
}

// --- the picture ---------------------------------------------------------------------------------------------------
// What the VIC reads at its address (14 bits) in the bank CIA 2's port A picks; the character ROM shows at
// $1000-$1FFF of banks 0 and 2.
uint8_t VicRead(uint16_t va) {
  const int bank = 3 - (uint8_t(g.cia2.pra | ~g.cia2.ddra) & 3);
  va &= 0x3FFF;
  if ((bank == 0 || bank == 2) && va >= 0x1000 && va < 0x2000) return g_chargen[va & 0x0FFF];
  return g.ram[uint16_t(bank * 0x4000 + va)];
}

// --- sprites -------------------------------------------------------------------------------------------------------
// Sprite i's pixels on raster line `line` (false: not there): px[k] for X coordinates x0 + k (k < w: 24, 48 expanded),
// 0 transparent, 1 = $D025, 2 = its own colour, 3 = $D026 (hires: 2 only). Its first line is Y + 1; the registers as
// they are now (no multiplexing within a frame).
bool SpriteRow(int i, int line, uint8_t* px, int* x0, int* w) {
  if (!(g.vic[0x15] >> i & 1)) return false;
  const bool yexp = g.vic[0x17] >> i & 1, xexp = g.vic[0x1D] >> i & 1, mc = g.vic[0x1C] >> i & 1;
  int r = line - (g.vic[1 + 2 * i] + 1);
  if (r < 0) return false;
  if (yexp) r /= 2;
  if (r >= 21) return false;
  const uint16_t screen = uint16_t((g.vic[0x18] >> 4) * 0x400);
  const uint16_t data = uint16_t(VicRead(uint16_t(screen + 0x3F8 + i)) * 64 + r * 3);
  const uint32_t bits = uint32_t(VicRead(data)) << 16 | uint32_t(VicRead(uint16_t(data + 1))) << 8 |
                        VicRead(uint16_t(data + 2));
  uint8_t one[24];
  for (int k = 0; k < 24; ++k)
    one[k] = mc ? uint8_t((bits >> (22 - (k & ~1))) & 3) : ((bits >> (23 - k)) & 1 ? 2 : 0);
  *w = xexp ? 48 : 24;
  for (int k = 0; k < *w; ++k) px[k] = one[xexp ? k / 2 : k];
  *x0 = g.vic[2 * i] | ((g.vic[0x10] >> i & 1) << 8);
  return true;
}
uint32_t SpriteColor(int i, uint8_t v);   // (the palette's below)

// The background's foreground at screen pixel (sx, sy) (0..319, 0..199): a set bit in hires, %10 / %11 in multicolour
// - what sprites collide with and what sprites behind the background ($D01B) go under.
bool BgFore(int sx, int sy) {
  sx -= g.vic[0x16] & 7;   // (the fine X scroll: the characters from the left edge that far on)
  if (sx < 0) return false;
  const uint16_t screen = uint16_t((g.vic[0x18] >> 4) * 0x400), chars = uint16_t(((g.vic[0x18] >> 1) & 7) * 0x800);
  const int c = (sy / 8) * 40 + sx / 8;
  const uint8_t ch = VicRead(uint16_t(screen + c)), cl = g.color[c];
  const uint8_t bits = VicRead(uint16_t(chars + ch * 8 + sy % 8));
  if ((g.vic[0x16] & 0x10) && (cl & 8)) return ((bits >> (6 - (sx & 6))) & 3) >= 2;
  return (bits & (0x80 >> (sx & 7))) != 0;
}

// The collisions on one raster line: sprites' set pixels on the same X (sprite-sprite), on the background's
// foreground (sprite-background: the screen's lines only, the display on - $D011 bit 4).
bool g_pairs_on = false;     // (tests: PairPixels)
uint16_t g_pairs[8][8] = {};
void CollideLine(int line) {
  uint8_t px[8][48];
  int x0[8], w[8];
  uint8_t on = 0;
  for (int i = 0; i < 8; ++i)
    if (SpriteRow(i, line, px[i], &x0[i], &w[i])) on |= uint8_t(1 << i);
  if (!on) return;
  uint8_t occ[512 + 48] = {};
  const bool screen_line = (g.vic[0x11] & 0x10) && line >= 51 && line < 251;
  for (int i = 0; i < 8; ++i) {
    if (!(on >> i & 1)) continue;
    for (int k = 0; k < w[i]; ++k) {
      if (!px[i][k]) continue;
      const int x = x0[i] + k;
      occ[x] |= uint8_t(1 << i);
      const int sx = x - 24;
      if (screen_line && sx >= 0 && sx < 320 && !(g.col_sb >> i & 1) && BgFore(sx, line - 51))
        g.col_sb |= uint8_t(1 << i);
    }
  }
  for (uint8_t o : occ)
    if (o & (o - 1)) {
      g.col_ss |= o;
      if (g_pairs_on)
        for (int i = 0; i < 8; ++i)
          for (int j = 0; j < 8; ++j) g_pairs[i][j] += (o >> i & 1) && (o >> j & 1);
    }
}
// The CPU time the VIC takes for sprites this frame (sprite DMA: on each line a sprite is shown on - border included -
// its 3 data bytes, 2 cycles, and ~2.7 more for each run of sprites fetched together, as the VIC takes the bus:
// measured on VICE x64sc, a flat-out loop with sprites 42 lines tall - one sprite 4.8 cycles a line, 0+1 6.6, 0+4 9.2,
// 7+0 9.65 (the line's end parts them), all eight 17.7). From the registers at the frame's start.
int SpriteDmaCycles() {
  const int lines = Lines();
  // sprites reused down the screen (SetSpriteLines): each line's own registers, as the last frame had them - the
  // frame-start ones would count one use of each sprite (Sheep in Space shows sprites 4-7 in three bands)
  if (g_spr_lines && g.spr_done >= 311) {
    double cycles = 0;
    for (int l = 0; l < lines && l < 312; ++l) {
      const uint8_t* R = g.spr_lines[l];
      int run = 0;
      for (int i = 0; i <= 8; ++i) {
        bool shown = false;
        if (i < 8 && (R[17] >> i & 1)) {
          const int first = R[1 + 2 * i] + 1, h = (R[18] >> i & 1) ? 42 : 21;
          shown = l >= first && l < first + h;
        }
        if (shown) {
          ++run;
        } else if (run) {
          cycles += 2.0 * run + 2.7;
          run = 0;
        }
      }
    }
    return int(cycles + 0.5);
  }
  const uint8_t on = g.vic[0x15];
  if (!on) return 0;
  int first[8], last[8];
  for (int i = 0; i < 8; ++i) {
    first[i] = g.vic[1 + 2 * i] + 1;
    last[i] = (on >> i & 1) ? first[i] + ((g.vic[0x17] >> i & 1) ? 42 : 21) : first[i];
  }
  double cycles = 0;
  for (int l = 0; l < lines; ++l) {
    int run = 0;
    for (int i = 0; i <= 8; ++i) {
      const bool shown = i < 8 && l >= first[i] && l < last[i];
      if (shown) {
        ++run;
      } else if (run) {
        cycles += 2.0 * run + 2.7;
        run = 0;
      }
    }
  }
  return int(cycles + 0.5);
}

void CollideTo(int line) {
  line = std::min(line, Lines() - 1);
  for (int l = g.coll_line + 1; l <= line; ++l) CollideLine(l);
  g.coll_line = std::max(g.coll_line, line);
}

// The screen as the VIC shows it: standard / multicolour text from screen + colour memory and the character set
// ($D018 picks both in the VIC's bank), the border round it.
// The raster line of the picture's top row (the screen's first line, 51, is at kScreenY).
constexpr int kTopLine = 51 - kScreenY;
uint32_t SpriteColor(int i, uint8_t v) {
  return kPalette[(v == 1 ? g.vic[0x25] : v == 3 ? g.vic[0x26] : g.vic[0x27 + i]) & 15];
}
// The picture's foreground (a sprite behind the background goes under it): the characters' set pixels (multicolour
// %10 / %11), and the glyphs a renderer draws over them (DrawGlyph) - kPicW x kPicH, for the picture being made.
std::vector<uint8_t> g_fore;
void MarkFore(int px, int py) {
  if (px >= 0 && px < kPicW && py >= 0 && py < kPicH && !g_fore.empty()) g_fore[size_t(py) * kPicW + px] = 1;
}

// The registers for picture row py (as the last frame had them on that line).
const uint8_t* RowRegs(int py) {
  static uint8_t now[kLineRegs];
  const int line = py + kTopLine;
  if (g.line_done >= 311 && line >= 0 && line < 312) return g.line_regs[line];
  for (int k = 0; k < kLineRegs; ++k) now[k] = g.vic[kLineReg[k]];   // (none recorded yet: as they are)
  return now;
}

// A view's offsets for drawing the sprites (the picture only: the machine's registers, collisions untouched).
int g_spr_dx[8], g_spr_dy[8];
int g_spr_from[8];   // (by line: the offsets only for a showing of the sprite that starts on this line or lower)
bool (*g_spr_show_fn)(int, int, int*, int*) = nullptr;   // (by line: a view's offset for each line of a sprite)
RowFn g_row_fn = nullptr;                                 // (a view's text row at another scroll)
float (*g_row_shift_fn)(int) = nullptr;                   // (RenderScreenFine: a row's fine shift)
bool (*g_spr_fine_fn)(int, int, float*, float*) = nullptr;   // (RenderScreenFine + sprite lines: a showing's offset)
// The sprites over the picture: sprite 0 on top; one with its $D01B bit set goes behind the picture's foreground.
// SetSpriteLines: each line with its own sprite registers, a sprite shown as the VIC does - its display starts on the
// line after the one its Y matches (enabled), runs its 21 rows (42 lines expanded) with each line's registers, and
// stops if it's disabled; a sprite moved and shown again lower down (a multiplexer) is drawn there too.
void DrawSpritesByLine(lr::Frame& out) {
  bool active[8] = {};
  int row[8] = {}, half[8] = {}, sdx[8] = {}, sdy[8] = {};
  for (int line = 0; line < 312; ++line) {
    const uint8_t* R = g.spr_lines[line];
    const int py = line - kTopLine;
    const bool in_pic = py >= 0 && py < kPicH;
    uint32_t* row_px = in_pic ? &out.pixels[size_t(py) * kPicW] : nullptr;
    const uint8_t* fore = in_pic ? &g_fore[size_t(py) * kPicW] : nullptr;
    for (int i = 7; i >= 0; --i) {
      const bool en = R[17] >> i & 1;
      if (!en) { active[i] = false; continue; }
      if (!active[i] && R[2 * i + 1] + 1 == line) {
        active[i] = true; row[i] = 0; half[i] = 0;
        const bool off = line >= g_spr_from[i];
        sdx[i] = off ? g_spr_dx[i] : 0;
        sdy[i] = off ? g_spr_dy[i] : 0;
      }
      if (!active[i]) continue;
      const int r = row[i];
      const bool yexp = R[18] >> i & 1;
      if (yexp) { if (half[i]++ & 1) ++row[i]; } else ++row[i];
      if (row[i] >= 21) active[i] = false;
      int ldx = sdx[i], ldy = sdy[i];
      if (g_spr_show_fn) {   // (a view's offset for this line: replaces the showing's)
        int fx = 0, fy = 0;
        if (g_spr_show_fn(i, line, &fx, &fy)) { ldx = fx; ldy = fy; }
      }
      const int dl = line + ldy - kTopLine;   // (a view's offset: the row drawn that much lower)
      if (dl < 0 || dl >= kPicH) continue;
      uint32_t* dst = &out.pixels[size_t(dl) * kPicW];
      const uint8_t* fr = &g_fore[size_t(dl) * kPicW];
      (void)row_px; (void)fore;
      const bool xexp = R[21] >> i & 1, mc = R[20] >> i & 1, behind = R[19] >> i & 1;
      const uint16_t data = uint16_t(R[kSprRegs + i] * 64 + r * 3);
      const uint32_t bits = uint32_t(VicRead(data)) << 16 | uint32_t(VicRead(uint16_t(data + 1))) << 8 |
                            VicRead(uint16_t(data + 2));
      const int x0 = R[2 * i] | ((R[16] >> i & 1) << 8);
      const uint32_t cols[4] = {0, kPalette[R[22] & 15], kPalette[R[24 + i] & 15], kPalette[R[23] & 15]};
      const int w = xexp ? 48 : 24;
      for (int k = 0; k < w; ++k) {
        const int kk = xexp ? k / 2 : k;
        const int v = mc ? int((bits >> (22 - (kk & ~1))) & 3) : ((bits >> (23 - kk)) & 1 ? 2 : 0);
        if (!v) continue;
        const int pxx = kScreenX + x0 + k - 24 + ldx;
        if (pxx < 0 || pxx >= kPicW || (behind && fr[pxx])) continue;
        dst[pxx] = cols[v];
      }
    }
  }
}
// DrawSpritesByLine S times finer (RenderScreenFine with SetSpriteLines): each showing at the view's fractional offset
// (g_spr_fine_fn, asked when the showing starts), rounded to the fine pixels.
void DrawSpritesByLineFine(lr::Frame& out, int S) {
  const int W = kPicW * S, H = kPicH * S;
  bool active[8] = {};
  int row[8] = {}, half[8] = {}, ox[8] = {}, oy[8] = {};
  for (int line = 0; line < 312; ++line) {
    const uint8_t* R = g.spr_lines[line];
    for (int i = 7; i >= 0; --i) {
      const bool en = R[17] >> i & 1;
      if (!en) { active[i] = false; continue; }
      if (!active[i] && R[2 * i + 1] + 1 == line) {
        active[i] = true; row[i] = 0; half[i] = 0;
        float fx = 0, fy = 0;
        if (!g_spr_fine_fn || !g_spr_fine_fn(i, line, &fx, &fy)) fx = fy = 0;
        ox[i] = int(std::lround(fx * S));
        oy[i] = int(std::lround(fy * S));
      }
      if (!active[i]) continue;
      const int r = row[i];
      const bool yexp = R[18] >> i & 1;
      if (yexp) { if (half[i]++ & 1) ++row[i]; } else ++row[i];
      if (row[i] >= 21) active[i] = false;
      const bool xexp = R[21] >> i & 1, mc = R[20] >> i & 1, behind = R[19] >> i & 1;
      const uint16_t data = uint16_t(R[kSprRegs + i] * 64 + r * 3);
      const uint32_t bits = uint32_t(VicRead(data)) << 16 | uint32_t(VicRead(uint16_t(data + 1))) << 8 |
                            VicRead(uint16_t(data + 2));
      if (!bits) continue;
      const int x0 = R[2 * i] | ((R[16] >> i & 1) << 8);
      const uint32_t cols[4] = {0, kPalette[R[22] & 15], kPalette[R[24 + i] & 15], kPalette[R[23] & 15]};
      const int w = xexp ? 48 : 24;
      for (int sy = 0; sy < S; ++sy) {
        const int fy = (line - kTopLine) * S + sy + oy[i];
        if (fy < 0 || fy >= H) continue;
        uint32_t* dst = &out.pixels[size_t(fy) * W];
        const uint8_t* fr = &g_fore[size_t(fy / S) * kPicW];
        for (int k = 0; k < w; ++k) {
          const int kk = xexp ? k / 2 : k;
          const int v = mc ? int((bits >> (22 - (kk & ~1))) & 3) : ((bits >> (23 - kk)) & 1 ? 2 : 0);
          if (!v) continue;
          const int base = (kScreenX + x0 + k - 24) * S + ox[i];
          for (int s2 = 0; s2 < S; ++s2) {
            const int fx = base + s2;
            if (fx < 0 || fx >= W || (behind && fr[fx / S])) continue;
            dst[fx] = cols[v];
          }
        }
      }
    }
  }
}
// The side border in front of everything (as the VIC draws it): each row's display window - pixels kScreenX + [*x0, *x1)
// of the picture (38 columns: 7 .. 311); empty for rows outside the display's lines, left alone: the top / bottom border
// is a flip-flop games open (Laser Zone's llamas, Batalyx's camel show there), not modelled here.
bool g_cover_border = true;
// SetBorderFlipFlop: the vertical border flip-flop line by line this frame (true = the border covers the line).
bool g_vb_model = false;
bool g_vb[312];
void ComputeVBorder() {
  // twice round the frame: the flip-flop's state at line 0 is the one the frame ends with (the same each frame)
  bool vb = true;
  for (int pass = 0; pass < 2; ++pass)
    for (int line = 0; line < 312; ++line) {
      const uint8_t* r = RowRegs(line - kTopLine);
      const bool rsel = (r[6] & 8) != 0, den = (r[6] & 0x10) != 0;
      if (line == (rsel ? 251 : 247)) vb = true;
      if (line == (rsel ? 51 : 55) && den) vb = false;
      g_vb[line] = vb;
    }
}
// The line is past the screen's 200 but the flip-flop left it open (g_vb_model).
bool OpenBorderLine(int py) {
  const int line = py + kTopLine, sy = py - kScreenY;
  return g_vb_model && line >= 0 && line < 312 && !g_vb[line] && (sy < 0 || sy >= 200);
}
void DisplayWindow(int py, int* x0, int* x1) {
  *x0 = *x1 = 0;
  const uint8_t* r = RowRegs(py);
  const int sy = py - kScreenY;
  if (OpenBorderLine(py)) {
    *x0 = (r[0] & 8) ? 0 : 7;
    *x1 = (r[0] & 8) ? 320 : 311;
    return;
  }
  if (sy < 0 || sy >= 200 || !(r[6] & 0x10)) return;
  *x0 = (r[0] & 8) ? 0 : 7;
  *x1 = (r[0] & 8) ? 320 : 311;
}
// The border painted again over what was drawn after it (sprites, a view's glyphs) - out at scale S (1 or finer).
void CoverBorder(lr::Frame& out, int S) {
  if (!g_cover_border) return;
  const int W = kPicW * S;
  for (int py = 0; py < kPicH; ++py) {
    int x0 = 0, x1 = 0;
    DisplayWindow(py, &x0, &x1);
    const uint32_t b = kPalette[RowRegs(py)[2] & 15];
    if (g_vb_model && x1 <= x0) {   // (the flip-flop's border: in front of the sprites too)
      const int line = py + kTopLine;
      if (line >= 0 && line < 312 && g_vb[line])
        for (int k = 0; k < S; ++k) {
          uint32_t* row = &out.pixels[size_t(py * S + k) * W];
          std::fill(row, row + W, b);
        }
      continue;
    }
    if (x1 <= x0) continue;
    for (int k = 0; k < S; ++k) {
      uint32_t* row = &out.pixels[size_t(py * S + k) * W];
      std::fill(row, row + (kScreenX + x0) * S, b);
      std::fill(row + (kScreenX + x1) * S, row + W, b);
    }
  }
}
void DrawSprites(lr::Frame& out) {
  if (out.width != uint32_t(kPicW) || out.height != uint32_t(kPicH)) return;
  if (g_spr_lines && g.spr_done >= 311) { DrawSpritesByLine(out); return; }
  if (!g.vic[0x15]) return;
  uint8_t px[48];
  for (int py = 0; py < kPicH; ++py) {
    const int line = py + kTopLine;
    uint32_t* row_px = &out.pixels[size_t(py) * kPicW];
    const uint8_t* fore = &g_fore[size_t(py) * kPicW];
    for (int i = 7; i >= 0; --i) {
      int x0 = 0, w = 0;
      if (!SpriteRow(i, line - g_spr_dy[i], px, &x0, &w)) continue;
      const bool behind = g.vic[0x1B] >> i & 1;
      for (int k = 0; k < w; ++k) {
        if (!px[k]) continue;
        const int pxx = kScreenX + x0 + k - 24 + g_spr_dx[i];
        if (pxx < 0 || pxx >= kPicW || (behind && fore[pxx])) continue;
        row_px[pxx] = SpriteColor(i, px[k]);
      }
    }
  }
}

// The screen as the VIC shows it: standard / multicolour text from screen + colour memory and the character set
// ($D018 picks both in the VIC's bank), the border round it - each pixel row with its own line's registers.
bool g_no_sprites = false;   // (RenderScreenFine: the sprites drawn after, finer)
void RenderInto(lr::Frame& out, CellFn swap, BgFn bgfn = nullptr, void (*under)(lr::Frame&) = nullptr) {
  out.width = kPicW;
  out.height = kPicH;
  out.pixels.resize(size_t(kPicW) * kPicH);
  g_fore.assign(size_t(kPicW) * kPicH, 0);
  if (g_vb_model) ComputeVBorder();
  static uint8_t cell_ch[1000], cell_cl[1000];
  if (g_row_latch && g.shown_rows == 25) {   // the rows as the raster showed them
    std::memcpy(cell_ch, g.shown_ch, 1000);
    std::memcpy(cell_cl, g.shown_cl, 1000);
  } else {
    const uint16_t screen = uint16_t((g.vic[0x18] >> 4) * 0x400);
    for (int c = 0; c < 1000; ++c) {
      cell_ch[c] = VicRead(uint16_t(screen + c));
      cell_cl[c] = g.color[c];
    }
  }
  if (swap)
    for (int c = 0; c < 1000; ++c) swap(c, &cell_ch[c], &cell_cl[c]);
  for (int py = 0; py < kPicH; ++py) {
    const uint8_t* r = RowRegs(py);   // $D016 $D018 $D020 $D021 $D022 $D023 $D011 $D024
    uint32_t* row_px = &out.pixels[size_t(py) * kPicW];
    std::fill(row_px, row_px + kPicW, kPalette[r[2] & 15]);
    const int sy = py - kScreenY;
    if (g_vb_model) {
      const int line = py + kTopLine;
      if (line < 0 || line >= 312 || g_vb[line]) continue;     // the flip-flop's border
      if (sy < 0 || sy >= 200) {   // an opened border: the background and the idle byte (black), side borders kept
        const uint8_t idle = VicRead((r[6] & 0x40) ? 0x39FF : 0x3FFF);
        const uint32_t bg = kPalette[r[3] & 15];
        const int x0 = (r[0] & 8) ? 0 : 7, x1 = (r[0] & 8) ? 320 : 311;
        uint8_t* fore_row = &g_fore[size_t(py) * kPicW + kScreenX];
        for (int x = x0; x < x1; ++x) {
          const bool on = (idle & (0x80 >> (x & 7))) != 0;
          row_px[kScreenX + x] = on ? kPalette[0] : bg;
          fore_row[x] = on;
        }
        continue;
      }
    }
    if (sy < 0 || sy >= 200) continue;
    const uint8_t d011 = r[6];
    if (!(d011 & 0x10)) continue;                              // the display off: border colour
    if (!g_vb_model && !(d011 & 8) && (sy < 4 || sy >= 196)) continue;   // 24 rows: the border covers 4 lines top and bottom
    const uint16_t chars = uint16_t(((r[1] >> 1) & 7) * 0x800), bitmap = uint16_t((r[1] & 8) ? 0x2000 : 0);
    const bool multi = (r[0] & 0x10) != 0, ecm = (d011 & 0x40) != 0, bmm = (d011 & 0x20) != 0;
    const bool invalid = ecm && (bmm || multi);                // (the VIC shows black)
    uint32_t bg = kPalette[r[3] & 15];
    if (bgfn) bgfn(py + kTopLine, &bg);
    const uint32_t bg1 = kPalette[r[4] & 15], bg2 = kPalette[r[5] & 15], bg3 = kPalette[r[7] & 15];
    // the fine X scroll ($D016 bits 0-2): the characters start that many pixels on (the background before them);
    // 38 columns (bit 3 clear): the border covers the screen's first 7 pixels and its last 9
    const int xs = r[0] & 7;
    uint8_t* fore_row = &g_fore[size_t(py) * kPicW + kScreenX];
    // the fine Y scroll ($D011 bits 0-2; 3 the usual): the screen's lines start that much lower
    const int ty = sy - ((d011 & 7) - 3);
    int vxs = 0;
    uint8_t vch[42], vcl[42];
    if (ty < 0 || ty >= 200) {
      std::fill(row_px + kScreenX, row_px + kScreenX + 320, invalid ? 0 : bg);
    } else if (g_row_fn && !bmm && !ecm && !invalid && g_row_fn(py, ty / 8, &vxs, vch, vcl)) {
      // a view's row: columns -1..40 at fine X vxs, the screen's 320 pixels kept
      const int y = ty % 8;
      std::fill(row_px + kScreenX, row_px + kScreenX + 320, bg);
      std::fill(fore_row, fore_row + 320, 0);
      for (int col = -1; col <= 40; ++col) {
        const uint8_t ch = vch[col + 1], cl = vcl[col + 1];
        const uint8_t bits = VicRead(uint16_t(chars + ch * 8 + y));
        const bool mc = multi && (cl & 8);
        const uint32_t pal[4] = {bg, bg1, bg2, kPalette[cl & 7]};
        for (int x = 0; x < 8; ++x) {
          const int sx = col * 8 + vxs + x;
          if (sx < 0 || sx >= 320) continue;
          if (mc) {
            const int v = (bits >> (6 - (x & 6))) & 3;
            row_px[kScreenX + sx] = pal[v];
            fore_row[sx] = v >= 2;
          } else {
            const bool on = (bits & (0x80 >> x)) != 0;
            row_px[kScreenX + sx] = on ? kPalette[cl & 15] : bg;
            fore_row[sx] = on;
          }
        }
      }
    } else {
      const int row = ty / 8, y = ty % 8;
      std::fill(row_px + kScreenX, row_px + kScreenX + xs, invalid ? 0 : bg);
      for (int col = 0; col < 40; ++col) {
        const uint8_t ch = cell_ch[row * 40 + col], cl = cell_cl[row * 40 + col];
        const int x0 = col * 8 + xs;
        const int n = std::min(8, 320 - x0);
        uint32_t* px = row_px + kScreenX + x0;
        uint8_t* fore = fore_row + x0;
        if (bmm) {   // bitmap: 8 bytes a cell; the screen code's nibbles (and colour RAM) give the colours
          const uint8_t bits = VicRead(uint16_t(bitmap + row * 320 + col * 8 + y));
          if (multi) {
            const uint32_t pal[4] = {bg, kPalette[ch >> 4], kPalette[ch & 15], kPalette[cl & 15]};
            for (int x = 0; x < n; ++x) {
              const int v = (bits >> (6 - (x & 6))) & 3;
              px[x] = invalid ? 0 : pal[v];
              fore[x] = v >= 2;
            }
          } else {
            for (int x = 0; x < n; ++x) {
              const bool on = (bits & (0x80 >> x)) != 0;
              px[x] = invalid ? 0 : kPalette[on ? ch >> 4 : ch & 15];
              fore[x] = on;
            }
          }
          continue;
        }
        if (ecm) {   // extended colour: the code's top 2 bits pick the background, 64 characters
          const uint8_t bits = VicRead(uint16_t(chars + (ch & 63) * 8 + y));
          const uint32_t back[4] = {bg, bg1, bg2, bg3};
          for (int x = 0; x < n; ++x) {
            const bool on = (bits & (0x80 >> x)) != 0;
            px[x] = invalid ? 0 : on ? kPalette[cl & 15] : back[ch >> 6];
            fore[x] = on;
          }
          continue;
        }
        const uint8_t bits = VicRead(uint16_t(chars + ch * 8 + y));
        if (multi && (cl & 8)) {
          const uint32_t pal[4] = {bg, bg1, bg2, kPalette[cl & 7]};
          for (int x = 0; x < n; ++x) {
            const int v = (bits >> (6 - (x & 6))) & 3;
            px[x] = pal[v];
            fore[x] = v >= 2;
          }
        } else {
          for (int x = 0; x < n; ++x) {
            const bool on = (bits & (0x80 >> x)) != 0;
            px[x] = on ? kPalette[cl & 15] : bg;
            fore[x] = on;
          }
        }
      }
    }
    if (!(r[0] & 8)) {
      const uint32_t border = kPalette[r[2] & 15];
      for (int x = 0; x < 7; ++x) { row_px[kScreenX + x] = border; fore_row[x] = 0; }
      for (int x = 311; x < 320; ++x) { row_px[kScreenX + x] = border; fore_row[x] = 0; }
    }
  }
  if (under) under(out);
  if (!g_no_sprites) {
    DrawSprites(out);
    CoverBorder(out, 1);
  }
}

void Render() { RenderInto(g_frame, nullptr); }

bool ReadFile(const std::string& path, std::vector<uint8_t>* d) {
  std::ifstream f(path, std::ios::binary);
  if (!f) return false;
  d->assign(std::istreambuf_iterator<char>(f), {});
  return true;
}

bool LoadRoms(std::string* err) {
  struct { const char* name; uint8_t* to; size_t size; } roms[] = {
      {"kernal-901227-03.bin", g_kernal, sizeof g_kernal},
      {"basic-901226-01.bin", g_basic, sizeof g_basic},
      {"chargen-901225-01.bin", g_chargen, sizeof g_chargen}};
  for (auto& r : roms) {
    std::vector<uint8_t> d;
    const std::string p = g_rom_dir + "/" + r.name;
    if (!ReadFile(p, &d) || d.size() != r.size) { *err = "can't read the C64 ROM " + p; return false; }
    std::memcpy(r.to, d.data(), r.size);
  }
  return true;
}

}  // namespace

void SetRomDir(const std::string& dir) { g_rom_dir = dir; }
void SetBorderCovers(bool on) { g_cover_border = on; }
void SetBorderFlipFlop(bool on) { g_vb_model = on; }

bool Load(const std::string& prg, uint16_t start, std::string* err) {
  (void)start;
  if (!LoadRoms(err)) return false;
  std::vector<uint8_t> d;
  if (!ReadFile(prg, &d) || d.size() < 3) { *err = "can't read " + prg; return false; }
  if (d.size() >= 0x60 && std::memcmp(d.data(), "C64", 3) == 0) {   // a T64 tape image: its first program
    const uint8_t* e = &d[0x40];
    const uint16_t s0 = uint16_t(e[2] | e[3] << 8), e0 = uint16_t(e[4] | e[5] << 8);
    const size_t off = size_t(e[8] | e[9] << 8 | e[10] << 16), len = size_t(uint16_t(e0 - s0));
    if (off + len > d.size() || len == 0) { *err = prg + ": a T64 with no program"; return false; }
    std::vector<uint8_t> p = {uint8_t(s0), uint8_t(s0 >> 8)};
    p.insert(p.end(), d.begin() + long(off), d.begin() + long(off + len));
    d.swap(p);
  }
  const uint16_t at = uint16_t(d[0] | d[1] << 8);
  if (at + d.size() - 2 > 0x10000) { *err = prg + " doesn't fit in memory"; return false; }
  std::memset(&g, 0, sizeof g);
  // Power on: RAM all zeros (the games clear what they use; timing checked against VICE), then the KERNAL's reset.
  g.port_ddr = 0x2F;
  g.port_data = 0x37;
  g.cia1.ta = g.cia1.tb = g.cia2.ta = g.cia2.tb = 0xFFFF;
  g.cia1.ta_latch = g.cia1.tb_latch = g.cia2.ta_latch = g.cia2.tb_latch = 0xFFFF;
  g_prg = d;
  g.prg_pending = true;
  g_clock = 0;
  g_audio.clear();
  SidInit();
  m6502::Reset(g.cpu, kBus);
  // The boot to READY (the RAM test, BASIC's start-up) runs at once, unseen and silent: the game shows from the start,
  // as VICE's autostart warps through it
  const bool quiet = g_quiet;
  g_quiet = true;
  // (and on while the start-up screen shows - light blue border, blue background: Gridrunner runs the KERNAL's RAM
  // test itself first, a second and more of it)
  auto boot_screen = [] { return (g.vic[0x20] & 15) == 14 && (g.vic[0x21] & 15) == 6; };
  for (int f = 0; f < 900 && (g.prg_pending || boot_screen()) && !g.cpu.jammed; ++f) RunFrame();
  g_quiet = quiet;
  SidInit();
  for (int r = 0; r < 25; ++r) g_sid.write(reSID::reg8(r), g.sid[r]);   // (what the boot set)
  Render();
  return true;
}

// A new stick waits out an IRQ under way (applied at its RTI): port 1 shares CIA 1's port B with the keyboard rows,
// and the KERNAL's scan (in the IRQ) reads a held stick as keys - a stick that changed half-way through a scan left
// it a key no steady stick gives: down let go mid-scan read as P (row 1, column 5) and Gridrunner paused, waiting for
// P (owner, 2026-12-02: "the game crashed"). A real stick can do that too (it changes at any moment); ours changed
// only at frame ends, and an IRQ under way across one is when it happened. Not part of the state: set every frame.
uint8_t g_joy_next[3];
bool g_joy_due = false;
void ApplyJoystick() {
  g.joy[1] = g_joy_next[1];
  g.joy[2] = g_joy_next[2];
  g_joy_due = false;
}

uint8_t JoyBits(uint16_t b) {
  uint8_t v = 0;
  if (b & (1u << lr::UP)) v |= 1;
  if (b & (1u << lr::DOWN)) v |= 2;
  if (b & (1u << lr::LEFT)) v |= 4;
  if (b & (1u << lr::RIGHT)) v |= 8;
  if (b & (1u << lr::B)) v |= 16;
  return v;
}

void SetJoystickAt(const uint16_t* at, int n, uint16_t b) {
  g_joy_at_n = n < 0 ? 0 : n > 16 ? 16 : n;
  for (int i = 0; i < g_joy_at_n; ++i) g_joy_at[i] = at[i];
  g_joy_alt = JoyBits(b);
}

void SetJoystick(int port, uint16_t b) {
  uint8_t v = 0;
  if (b & (1u << lr::UP)) v |= 1;
  if (b & (1u << lr::DOWN)) v |= 2;
  if (b & (1u << lr::LEFT)) v |= 4;
  if (b & (1u << lr::RIGHT)) v |= 8;
  if (b & (1u << lr::B)) v |= 16;
  if (port < 1 || port > 2) return;
  if (!g_joy_due) g_joy_next[1] = g.joy[1], g_joy_next[2] = g.joy[2];
  g_joy_next[port] = v;
  if (g.in_irq) g_joy_due = true;
  else ApplyJoystick();
}

void SetKeyboard(bool (*held)(unsigned)) { g_keys = held; }
void SetRowLatch(bool on) { g_row_latch = on; }
void SetSpriteLines(bool on) { g_spr_lines = on; }
void SetSpriteShowOffset(bool (*fn)(int sprite, int line, int* dx, int* dy)) { g_spr_show_fn = fn; }
void SetSpriteFineOffset(bool (*fn)(int sprite, int line, float* dx, float* dy)) { g_spr_fine_fn = fn; }
void SetTextRowFn(RowFn fn) { g_row_fn = fn; }
void SetFineRowShift(float (*fn)(int py)) { g_row_shift_fn = fn; }
void SetSpriteDrawOffset(int i, int dx, int dy, int from_line) {
  if (i < 0 || i > 7) return;
  g_spr_dx[i] = dx;
  g_spr_dy[i] = dy;
  g_spr_from[i] = from_line;
}

void RunFrame() {
  const int frame_cycles = g_time.frame_cycles, cpu_cycles = g_time.CpuCycles();
  // (the last frame's last instruction ran over by cpu_carry; the sprites' DMA takes its share)
  const int dma = SpriteDmaCycles();
  const int want = cpu_cycles - dma - g.cpu_carry;
  g_dma_scale = double(cpu_cycles - dma) / cpu_cycles;
  const uint64_t start = g.mt;
  g.frame_mt = g.mt;
  g.line_done = -1;
  g.coll_line = -1;
  std::memset(g_pairs, 0, sizeof g_pairs);
  g.shown_rows = 0;
  g.spr_done = -1;
  g.frame_want = want;
  g.bgw_n = 0;
  // the observer told the clock (the frame's CPU work spread over its time): each time the CPU reaches the sync
  // address (the top of the game's main loop - its variables are all settled there), else after every slice
  const double base = g_clock;
  int ran = 0, slice = 0, free_run = 0;
  auto advance = [&](int cycles) {   // machine time: the CIAs (every clock: the bad lines' too), the raster
    if (cycles <= 0) return;
    g.mt += uint64_t(cycles);
    ran += cycles;
    slice += cycles;
    g.cia_frac += uint64_t(cycles) * uint64_t(frame_cycles);
    const int ticks = int(g.cia_frac / uint64_t(cpu_cycles));
    g.cia_frac %= uint64_t(cpu_cycles);
    if (ticks) {
      CiaTick(g.cia1, ticks);
      CiaTick(g.cia2, ticks);
    }
    const int line = RasterLine();
    if (line != g.last_line) {   // the raster passed the compare line (time may jump lines: the pass clock's top-ups)
      const int cmp = g.vic[0x12] | (g.vic[0x11] & 0x80) << 1;
      const bool passed = line > g.last_line ? (cmp > g.last_line && cmp <= line) : (cmp > g.last_line || cmp <= line);
      if (passed) g.vic_irq |= 1;
      g.last_line = line;
    }
  };
  while (ran < want && !g.cpu.jammed) {
    if (g_joy_due && !g.in_irq) ApplyJoystick();
    if (g.prg_pending && g.cpu.pc == kBasicMain) InjectProgram();
    g.cpu.irq_line = CiaIrq(g.cia1) || (g.vic_irq & g.vic[0x1A] & 0x0F);
    const bool nmi = CiaIrq(g.cia2);
    const bool takes_irq = !g.in_irq && g.cpu.irq_line && !(g.cpu.p & 0x04);
    // A pass starts when the last one's share is spent: the time passes as a CPU waiting at the loop's top would
    // spend it - a few cycles at a time, an IRQ taken the moment it comes (its handler outside the share). (Jumping
    // the time at once held each raster IRQ to the next pass: Voidrunner's 3-line chain ran 5.5 lines a step.)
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
    if (g_pc_profile) g_pc_profile[step_pc | (was_irq || takes_irq ? 0x10000u : 0u)] += uint64_t(n);
    if (g_boot_pc && g.cpu.pc == g_boot_pc) g_boot_reached = true;
    if (takes_irq) {   // its handler runs until RTI: the machine's time, not the game's
      g.in_irq = true;
      g.irq_sp = g.cpu.s;
    }
    if (g_log_pc && !g.in_irq) {   // (the game's own cycles: not the IRQs', not a free routine's)
      if (!g.in_free) g_log_cycles += uint32_t(n);
      if (g.cpu.pc == g_log_pc) { g_log(g_log_cycles, uint32_t(base)); g_log_cycles = 0; }
    }
    if (g.in_free) {   // the free routine: the CPU runs, the machine's time stands still
      free_run += n;
      if (g.cpu.s > g.free_sp || free_run > 4 * frame_cycles) g.in_free = false;   // returned (or stuck)
      if (g.in_irq && g.cpu.s > g.irq_sp) g.in_irq = false;
      continue;
    }
    // the machine time this instruction takes: its cycles, or under the pass clock (the game's own work only) as much
    // of the pass's even share as is left (as vic20lite); an IRQ's handler takes its real time (none: SetPassIrqFree)
    int d = n;
    if (g_irq_free && g_pass_pc && (takes_irq || was_irq)) d = 0;
    if ((g_pass_pc || g_pass_line) && g.pass_on && !g.in_irq) {
      g.pass_real += n;
      if (g.pass_real > (g_pass_line ? kPassOutLine : g_pass_follow ? kPassOutFollow : kPassOut)) {
        g.pass_on = false;
      } else {
        const uint64_t to = g.pass_mt + uint64_t(std::min(g.pass_real, PassShare()));
        d = int(to > g.mt ? to - g.mt : 0);
      }
    }
    advance(d);
    if (g_pass_exit && g.pass_on && !g.in_irq && g.cpu.pc == g_pass_exit) g.pass_on = false;   // (out of the loop)
    if (g.in_irq) {
      if (g.cpu.s > g.irq_sp) g.in_irq = false;   // (its RTI)
      if (g.pass_on) g.pass_mt += uint64_t(d);     // (the pass's share doesn't pay for it)
    }
    if (!nmi && CiaIrq(g.cia2)) g.cpu.nmi_pending = true;   // (CIA 2 drives the NMI: an edge)
    // the CPU reached the loop's top (not back there by an IRQ's RTI): the next pass starts once this one's share is
    // spent (above)
    bool at_top = g_pass_pc && g.cpu.pc == g_pass_pc;
    if (g_pass_line && !g.in_irq) {   // (BASIC's current line, $39 / $3A: a pass starts when it becomes the pass's line)
      const uint16_t line = g.ram[0x3A] == 0xFF ? 0 : uint16_t(g.ram[0x39] | g.ram[0x3A] << 8);
      at_top = line == g_pass_line && g.pass_line_prev != g_pass_line;
      g.pass_line_prev = line;
    }
    if ((g_pass_pc || g_pass_line) && !g.in_irq && !was_irq && !takes_irq && at_top && !g.pass_wait) {
      if (g.pass_on) {
        g.pass_wait = true;
        if (g_pass_line) {   // (this pass joins the average)
          uint32_t& h = g.line_hist[g.line_hist_at];
          if (g.line_hist_n == 64) g.line_hist_sum -= h;
          else ++g.line_hist_n;
          h = uint32_t(g.pass_real);
          g.line_hist_sum += h;
          g.line_hist_at = (g.line_hist_at + 1) % 64;
        } else if (g_pass_follow) {   // (this pass joins the average)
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
    // (at the sync address: once a pass - not again when an IRQ taken there returns to it)
    if (g_observer && (g_sync_pc ? IsSyncPc(g.cpu.pc) &&
                                       (!was_irq || g_sync_in_irq)
                                 : slice >= kSliceCycles)) {
      slice = 0;
      ++g_sync_count;
      g_observer(base + std::min(1.0, double(ran) / want));
    }
  }
  if (g_observer && !g_sync_pc) g_observer(base + 1.0);
  if (g_frame_observer) g_frame_observer(base + 1.0);
  CollideTo(Lines() - 1);
  FillLines(311);
  if (g_row_latch) LatchTo(311);
  if (g_spr_lines) FillSprLines(311);
  std::memcpy(g.bgw_last, g.bgw, sizeof g.bgw);
  g.bgw_last_n = g.bgw_n;
  g_clock = base + 1;
  g.cpu_carry = ran - want;
  if (g_quiet) { Render(); return; }
  // The sound: the frame's real time is frame_cycles (the CPU had `ran` of them - the VIC took the rest), so each
  // register write lands at its share of the frame, then reSID runs to the frame's end.
  short buf[2048];
  int pos = 0;
  auto clock_to = [&](int t) {
    reSID::cycle_count delta = t - pos;
    while (delta > 0) {
      const int n = g_sid.clock(delta, buf, int(std::size(buf)));
      for (int k = 0; k < n; ++k) {   // (x0.74: VICE's level - its emulated C64 next to us measured 1.35x quieter)
        const int16_t v = int16_t(buf[k] * 0.74f);
        g_audio.push_back(v);
        g_audio.push_back(v);
      }
    }
    pos = t;
  };
  for (const SidWrite& w : g_sid_writes) {
    const double share = ran > 0 ? double(w.cycle - start) / ran : 0.0;
    clock_to(std::clamp(int(share * frame_cycles), pos, frame_cycles));
    g_sid.write(w.reg, w.value);
  }
  g_sid_writes.clear();
  clock_to(frame_cycles);
  Render();
}

void SetNtsc(bool ntsc) { g_time = ntsc ? kNtsc : kPal; }
void SetFreeRoutine(uint16_t pc) { g_free_pc = pc; }
void SetPassClock(uint16_t pc, int cycles, bool follow, double scale) {
  g_pass_scale = scale;
  if (pc != g_pass_pc) g.pass_on = g.pass_wait = false;
  g_pass_pc = pc;
  g_pass_cycles = cycles;
  g_pass_follow = follow;
}
void SetPassExit(uint16_t pc) { g_pass_exit = pc; }
void SetPassLine(uint16_t line, int cycles, double scale) {
  if (line != g_pass_line) g.pass_on = g.pass_wait = false, g.line_hist_n = 0, g.line_hist_sum = 0, g.line_hist_at = 0;
  g_pass_line = line;
  if (line) g_pass_cycles = cycles, g_pass_scale = scale;
}
void SetPassLog(uint16_t pc, void (*log)(uint32_t, uint32_t)) {
  g_log_pc = log ? pc : 0;
  g_log = log;
  g_log_cycles = 0;
}
void TouchSprites(uint8_t bits) { g.col_ss |= bits; }
double Clock() { return g_clock; }
uint32_t SyncCount() { return g_sync_count; }
uint8_t VicPeek(uint16_t va) { return VicRead(va); }
void SetObserver(void (*observer)(double), uint16_t sync_pc) {
  g_observer = observer;
  g_frame_observer = nullptr;
  g_sync_pc = sync_pc;
  for (uint16_t& a : g_sync_also) a = 0;
  g_sync_in_irq = false;
}
void SetFrameObserver(void (*observer)(double)) { g_frame_observer = observer; }
void AddSyncPc(uint16_t pc) {
  for (uint16_t& a : g_sync_also)
    if (!a) { a = pc; return; }
}
uint16_t Pc() { return g.cpu.pc; }
uint8_t Sp() { return g.cpu.s; }
uint8_t RegX() { return g.cpu.x; }
uint8_t RegY() { return g.cpu.y; }
uint8_t RegA() { return g.cpu.a; }
void LoadA(uint8_t v) {
  g.cpu.a = v;
  g.cpu.p = uint8_t((g.cpu.p & ~0x82) | (v & 0x80) | (v ? 0 : 0x02));
}
void SetObserverInIrq(bool on) { g_sync_in_irq = on; }
void SetBootPc(uint16_t pc) { g_boot_pc = pc; g_boot_reached = false; }
bool BootReached() { return g_boot_reached; }
void RenderScreen(lr::Frame& out, CellFn swap) { RenderInto(out, swap); }
void RenderScreen(lr::Frame& out, CellFn swap, BgFn bg) { RenderInto(out, swap, bg); }
void RenderScreen(lr::Frame& out, CellFn swap, void (*under)(lr::Frame& out)) { RenderInto(out, swap, nullptr, under); }
int g_fine_cap = 0;
void SetFineCap(int cap) { g_fine_cap = cap; }
void RenderScreenFine(lr::Frame& out, CellFn swap, void (*under)(lr::Frame& out), int S, const float* dx,
                      const float* dy) {
  S = std::clamp(S, 1, g_fine_cap > 0 ? std::min(8, g_fine_cap) : 8);
  const bool by_line = g_spr_lines && g.spr_done >= 311;
  if ((g_spr_lines && !by_line) || S == 1) { RenderInto(out, swap, nullptr, under); return; }
  g_no_sprites = true;
  RenderInto(out, swap, nullptr, under);
  g_no_sprites = false;
  const int W = kPicW * S, H = kPicH * S;
  static std::vector<uint32_t> src;
  src.swap(out.pixels);
  out.pixels.resize(size_t(W) * H);
  for (int y = 0; y < kPicH; ++y) {
    uint32_t* row = &out.pixels[size_t(y * S) * W];
    for (int x = 0; x < kPicW; ++x) std::fill(row + x * S, row + x * S + S, src[size_t(y) * kPicW + x]);
    for (int k = 1; k < S; ++k) std::memcpy(row + size_t(k) * W, row, size_t(W) * 4);
  }
  out.width = unsigned(W), out.height = unsigned(H), out.scale = unsigned(S);
  if (g_row_shift_fn) {   // (a row's screen pixels moved by k fine pixels; the gap its edge pixel, under the border)
    static std::vector<uint32_t> tmp;
    tmp.resize(size_t(320) * S);
    for (int py = 0; py < kPicH; ++py) {
      const int k = int(std::lround(g_row_shift_fn(py) * S));
      if (k == 0 || std::abs(k) >= 8 * S) continue;
      // (the gap filled from the display window's edge pixel, not the side border's: 38 columns' first 7 pixels are
      // border - moved in, they showed as a sliver of border colour)
      int w0 = 0, w1 = 0;
      DisplayWindow(py, &w0, &w1);
      if (w1 <= w0) w0 = 0, w1 = 320;
      for (int f = 0; f < S; ++f) {
        uint32_t* row = &out.pixels[size_t(py * S + f) * W + size_t(kScreenX) * S];
        const int n = 320 * S;
        std::memcpy(tmp.data(), row, size_t(n) * 4);
        for (int x = 0; x < n; ++x) row[x] = tmp[size_t(std::clamp(x - k, w0 * S, w1 * S - 1))];
      }
    }
  }
  if (by_line) { DrawSpritesByLineFine(out, S); CoverBorder(out, S); return; }
  if (!g.vic[0x15]) { CoverBorder(out, S); return; }
  uint8_t px[48];
  for (int i = 7; i >= 0; --i) {   // (sprite 0 last: on top)
    if (!(g.vic[0x15] >> i & 1)) continue;
    const int ox = dx ? int(std::lround(dx[i] * S)) : 0, oy = dy ? int(std::lround(dy[i] * S)) : 0;
    const bool behind = g.vic[0x1B] >> i & 1;
    for (int fy = 0; fy < H; ++fy) {
      const int sy = int(std::floor(double(fy - oy) / S));   // (the sprite's row shown on this fine row)
      int x0 = 0, w = 0;
      if (!SpriteRow(i, sy + kTopLine, px, &x0, &w)) continue;
      uint32_t* row = &out.pixels[size_t(fy) * W];
      const uint8_t* fore = &g_fore[size_t(fy / S) * kPicW];
      for (int k = 0; k < w; ++k) {
        if (!px[k]) continue;
        const uint32_t c = SpriteColor(i, px[k]);
        const int base = (kScreenX + x0 + k - 24) * S + ox;
        for (int s = 0; s < S; ++s) {
          const int fx = base + s;
          if (fx < 0 || fx >= W || (behind && fore[fx / S])) continue;
          row[fx] = c;
        }
      }
    }
  }
  CoverBorder(out, S);
}
int BgWriteLines(const uint16_t** lines) {
  *lines = g.bgw_last;
  return g.bgw_last_n;
}
uint32_t Rgb(int color) { return kPalette[color & 15]; }

void DrawGlyph(lr::Frame& out, int x0, int y0, uint8_t ch, uint8_t cl) {
  DrawGlyphClipped(out, x0, y0, ch, cl, -kScreenX, int(out.width) - kScreenX);
}
void DrawGlyphClipped(lr::Frame& out, int x0, int y0, uint8_t ch, uint8_t cl, int clip0, int clip1) {
  const uint8_t d018 = g.vic[0x18], d016 = g.vic[0x16];
  const uint16_t chars = uint16_t(((d018 >> 1) & 7) * 0x800);
  const bool multi = (d016 & 0x10) != 0 && (cl & 8);
  const uint32_t pal[4] = {0, kPalette[g.vic[0x22] & 15], kPalette[g.vic[0x23] & 15], kPalette[cl & 7]};
  for (int y = 0; y < 8; ++y) {
    const int py = kScreenY + y0 + y;
    if (py < 0 || py >= int(out.height)) continue;
    const uint8_t bits = VicRead(uint16_t(chars + ch * 8 + y));
    for (int x = 0; x < 8; ++x) {
      const int px = kScreenX + x0 + x;
      if (px < 0 || px >= int(out.width) || x0 + x < clip0 || x0 + x >= clip1) continue;
      if (multi) {
        const int v = (bits >> (6 - (x & ~1))) & 3;
        if (v) out.pixels[size_t(py) * out.width + px] = pal[v];
        if (v >= 2) MarkFore(px, py);
      } else if (bits & (0x80 >> x)) {
        out.pixels[size_t(py) * out.width + px] = kPalette[cl & 15];
        MarkFore(px, py);
      }
    }
  }
}
void DrawGlyphFine(lr::Frame& out, float x0, float y0, uint8_t ch, uint8_t cl) {
  const int S = int(std::max(1u, out.scale));
  const uint8_t d018 = g.vic[0x18], d016 = g.vic[0x16];
  const uint16_t chars = uint16_t(((d018 >> 1) & 7) * 0x800);
  const bool multi = (d016 & 0x10) != 0 && (cl & 8);
  const uint32_t pal[4] = {0, kPalette[g.vic[0x22] & 15], kPalette[g.vic[0x23] & 15], kPalette[cl & 7]};
  // (the glyph's fine origin, rounded once: every machine pixel of it S fine ones)
  const int fx0 = int(std::lround((kScreenX + double(x0)) * S)), fy0 = int(std::lround((kScreenY + double(y0)) * S));
  const int W = int(out.width), H = int(out.height);
  for (int y = 0; y < 8; ++y) {
    const uint8_t bits = VicRead(uint16_t(chars + ch * 8 + y));
    if (!bits) continue;
    for (int x = 0; x < 8; ++x) {
      uint32_t c = 0;
      if (multi) {
        const int v = (bits >> (6 - (x & ~1))) & 3;
        if (!v) continue;
        c = pal[v];
      } else {
        if (!(bits & (0x80 >> x))) continue;
        c = kPalette[cl & 15];
      }
      for (int sy = 0; sy < S; ++sy) {
        const int py = fy0 + y * S + sy;
        if (py < 0 || py >= H) continue;
        for (int sx = 0; sx < S; ++sx) {
          const int px = fx0 + x * S + sx;
          if (px >= 0 && px < W) out.pixels[size_t(py) * W + px] = c;
        }
      }
    }
  }
}
uint8_t RowReg(int py, int k) { return RowRegs(py)[k]; }
uint8_t VicReg(int r) { return g.vic[r & 0x3F]; }
int PairPixels(int i, int j) {
  g_pairs_on = true;
  return g_pairs[i & 7][j & 7];
}
void PokeVic(int r, uint8_t v) { g.vic[r & 0x3F] = v; }
uint8_t SpriteRegAt(int line, int r) {
  if (g_spr_lines && line >= 0 && line <= g.spr_done && line < 312)
    for (int k = 0; k < kSprRegs; ++k)
      if (kSprReg[k] == r) return g.spr_lines[line][k];
  return g.vic[r & 0x3F];
}
const Timing& Time() { return g_time; }
const lr::Frame& LastFrame() { return g_frame; }
uint8_t Peek(uint16_t a) { return (a >= 0xD800 && a < 0xDC00) ? g.color[a & 0x3FF] : g.ram[a]; }
const uint8_t* Ram() { return g.ram; }
uint8_t* RamW() { return g.ram; }
void PokeColor(int cell, uint8_t v) {
  if (cell >= 0 && cell < 1000) g.color[cell] = v & 0x0F;
}
std::vector<int16_t>& Audio() { return g_audio; }

bool SaveState(std::vector<uint8_t>& out) {
  out.assign(reinterpret_cast<const uint8_t*>(&g), reinterpret_cast<const uint8_t*>(&g) + sizeof g);
  return true;
}
// (+ a stick waiting out an IRQ: 3 bytes next, 1 due; + the pass count - the views time steps by it: without it,
// run-ahead's frames counted into the real ones' and Voidrunner's enemy glides took ~16 frames for a 4-frame step)
constexpr size_t kSnapSize = sizeof(State) + sizeof(double) + 4 + sizeof(uint32_t);
void Snapshot(std::vector<uint8_t>& out) {
  out.resize(kSnapSize);
  std::memcpy(out.data(), &g, sizeof g);
  std::memcpy(out.data() + sizeof g, &g_clock, sizeof g_clock);
  std::memcpy(out.data() + sizeof g + sizeof g_clock, g_joy_next, 3);
  out[sizeof g + sizeof g_clock + 3] = g_joy_due ? 1 : 0;
  std::memcpy(out.data() + sizeof g + sizeof g_clock + 4, &g_sync_count, sizeof g_sync_count);
}
void Restore(const std::vector<uint8_t>& in) {
  if (in.size() != kSnapSize) return;
  std::memcpy(&g, in.data(), sizeof g);
  std::memcpy(&g_clock, in.data() + sizeof g, sizeof g_clock);
  std::memcpy(g_joy_next, in.data() + sizeof g + sizeof g_clock, 3);
  g_joy_due = in[sizeof g + sizeof g_clock + 3] != 0;
  std::memcpy(&g_sync_count, in.data() + sizeof g + sizeof g_clock + 4, sizeof g_sync_count);
}
void SetQuiet(bool quiet) { g_quiet = quiet; }
void MuteVoices(uint8_t muted) {
  const uint8_t heard = uint8_t(~muted & 7);
  if (heard == g_voices) return;
  g_voices = heard;
  g_sid.set_voice_mask(reSID::reg4(g_voices));
}

void SyncSid() {
  for (int r = 0; r < 25; ++r) g_sid.write(reSID::reg8(r), g.sid[r]);
}
bool LoadState(const std::vector<uint8_t>& in) {
  if (in.size() != sizeof g) return false;
  std::memcpy(&g, in.data(), sizeof g);
  g_joy_due = false;
  SidInit();   // (the registers again; the envelopes start over - a moment's difference in the sound)
  for (int r = 0; r < 25; ++r) g_sid.write(reSID::reg8(r), g.sid[r]);
  Render();
  return true;
}
bool Jammed(uint16_t* pc) {
  if (pc) *pc = g.cpu.pc;
  return g.cpu.jammed;
}

void SetPcProfile(uint64_t* counts) { g_pc_profile = counts; }


void SetPassIrqFree(bool on) { g_irq_free = on; }

}  // namespace c64lite
