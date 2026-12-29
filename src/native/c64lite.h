// c64lite.h - a Commodore 64 for the native C64 ports: our 6502 (m6502.h) runs the game's own code with the machine's
// real ROMs (KERNAL 901227-03, BASIC, character set - VICE's copies, copied to build\roms\c64), so start-up and the
// KERNAL's timer IRQ (keyboard scan, jiffy clock) are the real thing - including what a joystick in port 1 does to
// it: port 1 shares CIA 1's port B with the keyboard's rows, so a held stick reads as keys held in every column the
// KERNAL scans (the "port 1 problem"), and its IRQ works much harder - the game slows while you play, as on the
// hardware. Around it: 64K of RAM with the ROMs banked by the $01 port, the VIC's registers (the raster, its
// compare flag), colour RAM, CIA 1 (timers, interrupt, keyboard + joysticks) and CIA 2's port A (the VIC's bank),
// the SID (reSID) and the picture drawn from the text screen at the end of each frame.
//
// Timing: a PAL C64 runs 19656 cycles a frame (312 lines x 63); the VIC takes 40 of them on each of the 25 bad lines
// while the screen is on, so the CPU gets 18656 - its speed is the game's speed. The CIAs count every cycle (the bad
// lines' too): they're ticked at frame_cycles / CPU cycles of the machine's time.
#pragma once
#include <cstdint>
#include <string>
#include <vector>

#include "lr_host.h"   // lr::Frame, the RetroPad bits

namespace c64lite {

// The machine's timing: a PAL C64 (985248 Hz, 312 lines x 63 cycles = 19656 a frame, 50.125 fps) or an NTSC one
// (1022727 Hz, 263 x 65 = 17095, 59.826 fps). The VIC takes 25 x 40 bad-line cycles of each frame either way; the
// KERNAL sets CIA 1's timer A for its IRQ every 16421 (PAL $4025 + 1) / 17046 (NTSC $4295 + 1) cycles.
struct Timing {
  double clock;         // CPU clock (Hz)
  int frame_cycles;     // a frame's cycles
  int irq_period;       // the KERNAL's timer IRQ
  int line_cycles;
  double Fps() const { return clock / frame_cycles; }
  int CpuCycles() const { return frame_cycles - 25 * 40; }   // the CPU's share (no bad lines)
};
constexpr Timing kPal{985248.0, 19656, 16421, 63}, kNtsc{1022727.0, 17095, 17046, 65};
constexpr int kIrqCycles = 219;              // an idle KERNAL IRQ's CPU time (no keys held: measured)
void SetNtsc(bool ntsc);                     // before Load (default PAL)
const Timing& Time();

// The picture: the PAL visible area, 384 x 272 (the 320 x 200 screen and its border).
constexpr int kPicW = 384, kPicH = 272, kScreenX = 32, kScreenY = 36;

// The ROMs' folder (kernal-901227-03.bin, basic-901226-01.bin, chargen-901225-01.bin), then a BASIC program (.prg at
// $0801 - a SYS line - or a T64 tape image's first program): the machine boots, the program is put in RAM when BASIC is READY and RUN typed (as VICE's
// autostart; the boot runs inside Load, unseen). (`start` is unused - kept for the callers.)
void SetRomDir(const std::string& dir);
// The border drawn in front of sprites / views' glyphs, as the VIC has it (default on; off: the old look, for checks).
void SetBorderCovers(bool on);
// The top / bottom border as the VIC's flip-flop has it (each line's $D011): set where the raster meets the display's
// bottom (line 251, or 247 with 24 rows), cleared at its top (51, or 55) with the display on - so a game that drops to
// 24 rows between 247 and 251 (Return of the Mutant Camels) never closes it: those lines show the background colour
// and the idle byte ($3FFF), and sprites, between the side borders. Covered lines hide sprites too. Off (default):
// the old rule - border colour outside the 200 lines (or 192 with 24 rows), sprites drawn over it.
void SetBorderFlipFlop(bool on);
bool Load(const std::string& prg, uint16_t start, std::string* err);
void SetJoystick(int port, uint16_t retropad_bits);   // port 1 or 2: up / down / left / right / fire (B)
// A second stick for port 2, seen only by the reads ($DC00) made by the instructions at `at` (n of them; n = 0:
// none) - Mama Llama's twin-stick droid: its droid and fire reads get the right stick, the llamas' the left one.
// Not part of the state: set every frame.
void SetJoystickAt(const uint16_t* at, int n, uint16_t retropad_bits);
void SetKeyboard(bool (*held)(unsigned retrok));      // the keyboard (the C64's matrix)
void RunFrame();                                      // one frame of CPU time, then the picture
const lr::Frame& LastFrame();

// The machine's clock in frames: N after N frames (RunFrame), fractions while one runs (a frame's CPU work spread
// over its real time, as the sound is). An observer sees it after every slice of CPU time (kSliceCycles) - an
// enhanced renderer uses it to time-stamp the game's moves.
constexpr int kSliceCycles = 256;
double Clock();
// sync_pc: tell it only when the CPU reaches that address (the game's main loop: no half-done updates seen - a pointer
// stepped in a loop, X written but not Y yet); 0: after every slice.
void SetObserver(void (*observer)(double clock), uint16_t sync_pc = 0);
// After SetObserver (which clears it): told at each frame's end, whatever the sync address.
void SetFrameObserver(void (*observer)(double clock));
// After SetObserver: sync_pc is code an IRQ handler runs (a game whose logic is all in its raster IRQs).
void SetObserverInIrq(bool on);
// After SetObserver: one more sync address (up to four; SetObserver clears them) - the observer is told at any of them
// and reads Pc() to know which.
void AddSyncPc(uint16_t pc);
uint8_t Sp();    // ... and its stack pointer
uint8_t RegX();  // ... its X
uint8_t RegY();  // ... its Y
uint8_t RegA();  // ... its A
void LoadA(uint8_t v);   // ... put a value in A, as LDA does (its flags too)
uint16_t Pc();   // the CPU's program counter (in an observer: the sync address reached)
// The start-up fast-forward (retro8): has the CPU reached pc since SetBootPc (0: off)?
void SetBootPc(uint16_t pc);
bool BootReached();
// Times the CPU has reached the sync address (the game's main loop: it changes while the game is being played).
uint32_t SyncCount();

// Drawing for enhanced renderers (out: kPicW x kPicH, the screen at kScreenX / kScreenY):
// the text screen with some cells swapped (cell 0..999 -> true and *ch / *col changed: draw those instead) ...
using CellFn = bool (*)(int cell, uint8_t* ch, uint8_t* col);
// (bg: each raster line's background colour, as the last frame had it - may be changed, an RGB)
using BgFn = void (*)(int line, uint32_t* rgb);
void RenderScreen(lr::Frame& out, CellFn swap);
void RenderScreen(lr::Frame& out, CellFn swap, BgFn bg);
// The same, with `under` called between the characters and the sprites: an enhanced renderer's things drawn there
// (with DrawGlyph) go under the sprites, and a sprite behind the background ($D01B) goes behind their pixels too.
void RenderScreen(lr::Frame& out, CellFn swap, void (*under)(lr::Frame& out));
// A view's text row drawn at another scroll (a scroll shown at a moment between two frames): for picture row py
// (screen row `row`, standard or multicolour text) fn returns true with *xs (the fine X, 0-7, replacing $D016's) and
// the cells of columns -1..40 (ch[c + 1], cl[c + 1]: one more each side than the screen has). nullptr: none.
using RowFn = bool (*)(int py, int row, int* xs, uint8_t* ch, uint8_t* cl);
void SetTextRowFn(RowFn fn);
// RenderScreenFine: a view's horizontal shift of picture row py's screen pixels (machine pixels, fractions kept: a
// scroll shown at a moment between its steps) - before the sprites; the side border is drawn over after. nullptr: none.
void SetFineRowShift(float (*fn)(int py));
// The raster lines of the last frame's $D021 writes, in order (raster bars: where each starts).
int BgWriteLines(const uint16_t** lines);
uint32_t Rgb(int color);   // the palette
// ... and one character at any pixel of the screen area (x, y from the screen's top left; may be off the cells),
// its set pixels only.
void DrawGlyph(lr::Frame& out, int x, int y, uint8_t ch, uint8_t col);
// ... the same, its pixels kept to screen columns x0 <= x < x1 (a scrolled row's cells at the screen's edges).
void DrawGlyphClipped(lr::Frame& out, int x, int y, uint8_t ch, uint8_t col, int x0, int x1);
// ... the same in a finer picture (out.scale pixels a machine pixel each way): at fractional x, y (machine pixels).
void DrawGlyphFine(lr::Frame& out, float x, float y, uint8_t ch, uint8_t col);
// The registers picture row py was drawn with ($D016 $D018 $D020 $D021 $D022 $D023 $D011 $D024: k 0..7, as the last
// frame had them on its raster line).
uint8_t RowReg(int py, int k);
// A VIC register as the game last wrote it ($D000 + r; Peek reads RAM there, not the I/O).
uint8_t VicReg(int r);
// A view's own word that sprites have touched (a bit each): added to what the VIC has seen since $D01E was last read. In an
// observer (part of the run, as its other writes).
void TouchSprites(uint8_t bits);
int PairPixels(int i, int j);   // (tests: the pixels sprites i and j had on each other in the last frame - counted from the first call on)
void PokeVic(int r, uint8_t v);   // (a sprite's place: lz64_view's hits)
// A sprite register ($D000-$D010, $D015 ...) as raster line `line` of the last frame had it (SetSpriteLines; else as
// VicReg).
uint8_t SpriteRegAt(int line, int r);
// As vic20lite: a routine whose CPU time doesn't count (0: none), the pass clock (pc 0: off) and the pass log (tests).
// Machine time - the frame's budget, the CIAs, the sound's timing, the raster - is the CPU's cycles less a free
// routine's, or under the pass clock a pass's even share of the GAME's work plus the IRQs' real time (the KERNAL's
// IRQ is the machine's, and its cost changes with the controls held - it stays as it is).
void SetFreeRoutine(uint16_t pc);
// follow: a pass's share is the mean of the last 384 passes' own cycles (cycles: the start), not fixed - the game's
// own speed kept whatever it's doing (busy: slower, as the machine), the passes evened within it.
// scale: a pass's share times this (the Game speed setting: 1 / speed - 1.111 = 90%)
void SetPassClock(uint16_t pc, int cycles, bool follow = false, double scale = 1.0);
// Where the game leaves its main loop (0: none): a pass reaching it is out at once - its time from there real (else
// only after kPassOut cycles; following, that's long enough for the game's own longest passes).
void SetPassExit(uint16_t pc);
// A BASIC game's pass clock (0: off): a pass starts when BASIC reaches `line` ($39 / $3A) from another; its share the
// mean of the last 64 passes' own cycles (cycles until there's one), times scale - every pass the same length, at
// the game's own average pace (as vic20lite::SetPassLine).
void SetPassLine(uint16_t line, int cycles, double scale = 1.0);
// Under the pass clock, the IRQs take no machine time (a KERNAL IRQ whose cost swings - Laser Zone: 219 cycles, or
// ~1800 while port 1's fire reads as Space in its keyboard scan - would otherwise swing the pace).
void SetPassIrqFree(bool on);
// (the log's cycles: the game's own - the IRQs' and a free routine's left out)
void SetPassLog(uint16_t pc, void (*log)(uint32_t cpu_cycles, uint32_t frame));

uint8_t Peek(uint16_t addr);
// What the VIC reads at its own address (14 bits, in the bank CIA 2 picks; the character ROM where it shows): the
// screen at ($D018 >> 4) x $400, the characters' shapes at (($D018 >> 1) & 7) x $800, a sprite's at pointer x 64.
uint8_t VicPeek(uint16_t va);
const uint8_t* Ram();                                 // the 64K RAM (screen at $0400, colours at $D800 via Peek)
// ... to write (an enhanced port steering the game: only from the observer, at the main loop's top)
uint8_t* RamW();
void PokeColor(int cell, uint8_t v);   // colour RAM ($D800 + cell, 0..999): a view / host's own text
std::vector<int16_t>& Audio();                        // interleaved stereo int16 since the last clear (48 kHz)
bool SaveState(std::vector<uint8_t>& out);
// Run-ahead: the whole machine but the sound (its state, the clock) - Restore puts it back as it was, untouched by
// the frames run in between; quiet frames make no sound at all (the SID doesn't run).
void Snapshot(std::vector<uint8_t>& out);
void Restore(const std::vector<uint8_t>& in);
void SetQuiet(bool quiet);
// After quiet frames that are kept (a skip): the SID given the registers as the game last wrote them.
void SyncSid();
// Voices not heard (bit 0: voice 1, bit 1: voice 2, bit 2: voice 3) - the museum silences a game's tune, where the
// tune has voices of its own, to play a recording in its place. The game runs as ever.
void MuteVoices(uint8_t muted);
bool LoadState(const std::vector<uint8_t>& in);
bool Jammed(uint16_t* pc);                            // the CPU met an undocumented opcode (an error)
// The picture's characters as the raster fetched each row this frame (a game that rewrites rows the raster has passed -
// Revenge of the Mutant Camels' scroll - shows them changed from the next frame on, as the VIC does); off: the screen
// as it is at the frame's end (the views' checks are made against that).
void SetRowLatch(bool on);
// The sprites drawn line by line with the registers and pointers each line had (a multiplexer reusing sprites down the
// screen - Mama Llama, Batalyx, Iridis Alpha); off: the frame-end registers (the views' checks are made against that).
void SetSpriteLines(bool on);
// SetSpriteLines: a view's offset for each raster line of a sprite shown (a sprite repositioned down the screen - one
// X per band): fn gets the sprite and the line; true = draw that line's row moved by (dx, dy) (else
// SetSpriteDrawOffset's). nullptr: none.
void SetSpriteShowOffset(bool (*fn)(int sprite, int line, int* dx, int* dy));
// RenderScreenFine with SetSpriteLines: a view's fractional offset (machine pixels) for a sprite's showing - fn gets the
// sprite and the raster line its display starts on; false: none. nullptr: none.
void SetSpriteFineOffset(bool (*fn)(int sprite, int line, float* dx, float* dy));
// A view's offset for drawing sprite i in the pictures it makes (pixels; the machine's registers and collisions are
// untouched) - until set back to 0, 0.
// from_line (SetSpriteLines only): just the sprite's showings that start on that raster line or lower (a multiplexed
// sprite's lower use).
void SetSpriteDrawOffset(int i, int dx, int dy, int from_line = 0);
// The screen as RenderScreen(out, swap, under) makes it, S times finer each way (out.scale = S), the sprites drawn at
// fractional offsets (dx[i], dy[i] machine pixels; nullptr: none) - rounded to the fine pixels, so a sprite gliding at
// a fraction of a pixel a frame moves on every picture. Sprites behind the background go under the picture's
// foreground as RenderScreen's do (the machine pixel's). With SetSpriteLines: dx / dy unused - each showing's offset
// from SetSpriteFineOffset's fn.
// THE FINE PICTURE'S CAP (2026-12-20): a view asks for S times the machine's pixels (4 in most); a museum exhibit sent
// as the game's own picture (retro8 --exhibit-raw) caps it at 2 - four times as many bytes for glides finer than the
// museum's screens show (Batalyx's box: 4 MB a picture, more than its finished 960 x 720 one). 0: no cap.
void SetFineCap(int cap);
void RenderScreenFine(lr::Frame& out, CellFn swap, void (*under)(lr::Frame& out), int S, const float* dx,
                      const float* dy);
void SetPcProfile(uint64_t* counts);                  // tests: CPU cycles by instruction address (+0x10000 in an IRQ)

// The C64's colours (VICE's "Pepto" PAL palette), XRGB8888.
extern const uint32_t kPalette[16];

}  // namespace c64lite
