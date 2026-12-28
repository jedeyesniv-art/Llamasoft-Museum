// zxlite.h - a 48K ZX Spectrum for the native Spectrum versions (2026-12-15): a Z80 (floooh/chips z80.h, zlib licence,
// third_party/chips) runs the game with the machine's own 48K ROM (Amstrad's, distributable for emulators - Fuse's
// copy, third_party/fuse-libretro/fuse/roms/48.rom, copied to build\roms\zx), so BASIC and the 50 Hz interrupt are the
// real thing and so is the game's speed. Around it: 48K of RAM, the ULA (its 69888 T-state frame, the interrupt, the
// contended memory and port that slow the CPU while it draws, the border, the keyboard, the beeper), a Kempston
// joystick, and the picture drawn from the screen memory at the end of each frame.
//
// Images: .z80 snapshots (version 1, 2 and 3; 48K) - the games come that way (Llamasoft's 1996 set).
#pragma once
#include <cstdint>
#include <string>
#include <vector>

#include "lr_host.h"   // lr::Frame, the RetroPad bits

namespace zxlite {

constexpr double kClock = 3500000.0;
constexpr int kFrameT = 69888;   // 312 lines x 224 T-states: 50.08 Hz
inline double Fps() { return kClock / kFrameT; }

// The picture: the 256 x 192 screen and a border (32 each side, 24 above and below: 320 x 240), square pixels.
constexpr int kPicW = 320, kPicH = 240, kScreenX = 32, kScreenY = 24, kScreenW = 256, kScreenH = 192;
inline double AspectRatio() { return double(kPicW) / kPicH; }

void SetRomDir(const std::string& dir);   // 48.rom
bool Load(const std::string& z80, std::string* err);
void SetJoystick(uint16_t retropad_bits);   // Kempston: up / down / left / right / fire (B)
void SetKeyboard(bool (*held)(unsigned retrok));   // CAPS SHIFT = left shift, SYMBOL SHIFT = left / right ctrl
void RunFrame();
const lr::Frame& LastFrame();
std::vector<int16_t>& Audio();   // interleaved stereo int16 since the last clear (48 kHz)

// The clock in frames (fractional while a frame runs) and an observer told it every kSliceT T-states.
constexpr int kSliceT = 1024;
double Clock();
double TimeNow();   // the clock now, while a frame runs too (machine time / a frame's)
// A moment to keep: the clock when the CPU last came to `pc` (0: none) - a game's routine run (MarkTime; -1: not yet).
void SetMarkPc(uint16_t pc);
double MarkTime();
void SetObserver(void (*observer)(double clock));

// The pass clock for a BASIC game (line 0: off), as vic20lite's: a pass starts each time BASIC comes to `line` (PPC,
// system variable 23621); each pass takes the mean of the last 64 passes' machine time (starting at `t`), times scale.
// The ROM's BEEP (its BEEPER routine) runs in real time, outside the passes' shares: a tone keeps its length and pitch.
void SetPassLine(uint16_t line, int t, double scale = 1.0);

uint8_t Peek(uint16_t addr);
uint8_t* RamW();   // the whole 64K (the ROM's 16K too: written only by bug fixes that mean to)
int BasicLine();   // PPC (the line BASIC is on; -1: none)
// A BASIC numeric variable's value (name lower case, letters / digits; false: not set yet).
bool NumVar(const char* name, double* v);

bool SaveState(std::vector<uint8_t>& out);
bool LoadState(const std::vector<uint8_t>& in);
void Snapshot(std::vector<uint8_t>& out);
void Restore(const std::vector<uint8_t>& in);
void SetQuiet(bool quiet);

// Drawing for enhanced renderers: the screen as the ULA shows it now (attribute cell (row, column): 24 x 32).
uint8_t Attr(int row, int col);
// The 8 bytes of character cell (row, column) as shown (row 0 at the top).
void CellBytes(int row, int col, uint8_t out[8]);
// The palette (0-7, bright 8-15) as XRGB.
uint32_t Colour(int index);
// A character's 8 bytes as the game has them now: 32-127 from its font (CHARS, 23606), 144-164 its UDGs (23675).
void Glyph(uint8_t ch, uint8_t out[8]);
// The cell view's screen (cellview::kZxScreen): 32 x 24 cells; a cell shows ch when its bytes are ch's; its colour is
// its ink (bright: + 8).
bool CellShows(int cell, uint8_t ch);
uint8_t CellInk(int cell);
// The screen drawn now (out: kPicW x kPicH), some cells swapped (true: paper, then *ch's set pixels in *col's ink;
// *ch 0: paper only) ...
using CellFn = bool (*)(int cell, uint8_t* ch, uint8_t* col);
void RenderScreen(lr::Frame& out, CellFn swap);
// ... and 8 bytes / a character anywhere (x, y in pixels from the screen's top left), set pixels only.
void DrawBytes(lr::Frame& out, int x, int y, const uint8_t bytes[8], uint8_t col);
void DrawGlyph(lr::Frame& out, int x, int y, uint8_t ch, uint8_t col);
// Slow things at parts of a pixel (as vic20lite's): the picture made S times finer (out.scale = S; one finer already is
// left), then drawn on it.
void SetFineCap(int cap);        // (0: none)
void Refine(lr::Frame& out, int S);
void DrawBytesFine(lr::Frame& out, float x, float y, const uint8_t bytes[8], uint8_t col);
void DrawGlyphFine(lr::Frame& out, float x, float y, uint8_t ch, uint8_t col);

}  // namespace zxlite
