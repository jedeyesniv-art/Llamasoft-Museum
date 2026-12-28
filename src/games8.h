// games8.h - the 8-bit versions the collection plays through libretro cores (retro8.exe), one row each. The launcher
// shows them as a game's version sub-menu; retro8.exe --game=<id> runs one.
#pragma once
#include <cstdint>
#include <string>
#include <utility>
#include <vector>

namespace games8 {

enum class System { C64, Vic20, C16, Atari8, Spectrum };

struct Version {
  const char* id;        // gridrunner_c64 ...: --game=, the save-state / settings prefix
  const char* game;      // the series entry: gridrunner, matrix, voidrunner
  const char* name;      // shown: "Gridrunner (Commodore 64)"
  System system;
  // the image, first found wins (a zip is unpacked to userdata\cache\<id>\), in game\ next to the program or the repo root
  std::vector<const char*> files;
  std::vector<std::pair<const char*, const char*>> options;   // core options for this version
  bool tape = false;     // a .prg is loaded as a T64 tape (a real KERNAL LOAD, not injected into RAM)
  // Keys typed for the pad, read from the game's memory (cores with a peek: Fuse): when byte `addr` == `value`, a
  // press of fire or Start types `keys` one after another (' ' = Space). Voidrunner ZX: on its menu "20" (2 = Kempston
  // joystick, 0 = start), at GAME OVER a Space (fire doesn't leave it). Empty: Start holds the machine's start key.
  struct PadKeys { uint16_t addr; uint8_t value; const char* keys; int gap = 10; };   // gap: frames between keys
  std::vector<PadKeys> pad_keys;
  // Native: the game's own 6502 code on our core in a minimal C64 (src/native/c64lite), not a libretro core; the
  // joystick on this port (the game reads it).
  bool native = false;
  int joy_port = 1;
  // PAL only: the video setting's NTSC (60 Hz) doesn't apply (Matrix C16: on an NTSC machine fire never leaves its
  // title screen; Voidrunner C64: its once-a-frame raster IRQ work runs every other frame).
  bool pal_only = false;
  // The file to take out of the zip when it holds more than one program ("" = the first with a known extension).
  const char* member = "";
};

const std::vector<Version>& All();
const Version* Find(const std::string& id);
const char* CoreDll(System s);        // the libretro core in cores\ next to the program
const char* SystemName(System s);     // "Commodore 64"
// The launcher tile a game's versions are on: its own id, or the tile it shares (owner 2026-12-15: Defenda on Andes
// Attack's, Torus Two on Torus's, Rox 64 on Rox III's). Saves, settings and per-game rules keep the game's own id.
const char* TileOf(const char* game);

// Zoom (fill the screen): the part of the version's borderless picture (pic_w x pic_h) its game ever draws in - the
// rows below the bottom zapper and the like are never used, so zoom leaves them out. The box may reach past the
// picture (a margin, shown black). False: the whole picture.
// A version may have several (one per picture size: the video standard, the border VICE gives - FillBorder).
struct Box { int pic_w, pic_h, x, y, w, h; };
bool FillBox(const Version& v, int pic_w, int pic_h, Box* box);
// The border the core should keep when filling (VICE's crop: "maximum" = none, the default; "small" / "disabled"):
// more than none where the game moves its screen off the default place, so the box can follow it.
const char* FillBorder(const Version& v, bool ntsc);

// Bytes of a cartridge changed for a video standard (applied in the running core: VICE's attached cart ROM, through
// our vice-libretro patch's llama_vic20_cart_poke): `pal` on PAL, `ntsc` (the original) on NTSC.
struct CartFix { uint16_t addr; uint8_t ntsc, pal; };
std::vector<CartFix> CartFixes(const Version& v);
// A game's bug fixes (setting bug_fixes; every version of the game, native or emulated, Enhanced on or off - owner
// 2026-12-06): bytes of the game's code in RAM. Each frame, where RAM holds `was` it gets `fixed` (once the game has
// put its code there - after an unpack); off, `fixed` goes back to `was`.
struct RamFix {
  uint16_t addr;
  std::vector<uint8_t> was, fixed;
};
std::vector<RamFix> BugFixes(const Version& v);
// Bug fixes for an NTSC machine only (as BugFixes, setting bug_fixes): a game written for PAL that breaks on NTSC.
std::vector<RamFix> NtscBugFixes(const Version& v);
// Changes to the game's code that go with our smooth look (native, Enhanced, look = smooth; put back otherwise): as
// BugFixes' - e.g. a flash the game paints, left for the view to draw its own way.
std::vector<RamFix> EnhancedPatches(const Version& v);
// A game's own text rewritten to name the pad's buttons as well as its keys (owner 2026-12-10: "controller buttons or
// F keys"): RAM patches as BugFixes', applied always (both versions; not a setting - they only change words).
std::vector<RamFix> PadTexts(const Version& v);
// A game's own music switch (setting music = off): the byte at *flag is held at *off while the game is in memory (the
// bytes *check_at = check: its player's code). The game's own key may still flip it while music = on.
struct MusicSwitch {
  uint16_t flag = 0;
  uint8_t off = 0, on = 0;
  uint16_t check_at = 0;
  std::vector<uint8_t> check;
};
bool MusicSwitchOf(const Version& v, MusicSwitch* out);
// Setting video = auto: true = the game runs slower on a PAL machine than on NTSC (owner 2026-12-06: the slower one) -
// the C64 (its PAL CPU is slower, its frame longer); the VIC-20 and C16 run faster on PAL (flat-out games).
bool SlowerOnPal(const Version& v);
// A BASIC program that doesn't start where it loads (Rox III VIC-20: loads at $1201, its README "POKE44,36:RUN" - the
// BASIC at $2401): once its bytes `check` are at `at`, start-of-BASIC ($2B / $2C) is set to `at` and, if the machine
// is back at READY, RUN is typed. False: none.
struct BasicStartRule { uint16_t at = 0; std::vector<uint8_t> check; };
bool BasicStart(const Version& v, BasicStartRule* out);

// Native versions: a routine of the game's whose CPU time needn't count (vic20lite::SetFreeRoutine; setting
// laser_slowdown = removed / original): 0 none.
uint16_t NativeFreeRoutine(const Version& v);
// Native versions: the pass clock (vic20lite::SetPassClock; setting pace = even / original): the main loop's address
// and the machine cycles a pass takes (its average; follow: the start of a running average, c64lite; exit: where the
// game leaves the loop, 0 none - c64lite::SetPassExit) - false: none.
// Under the even pace, the machine's IRQs take no time (c64lite): their cost swings with what they do, the game's
// work doesn't depend on them (Laser Zone C64: the KERNAL's keyboard scan).
bool NativePassIrqFree(const Version& v);
bool NativePassClock(const Version& v, uint16_t* pc, int* cycles, bool* follow = nullptr, uint16_t* exit = nullptr);
// A BASIC game's pass clock (vic20lite::SetPassLine): the line its main loop starts each pass at and a first guess at
// a pass's machine cycles (the share then follows the game) - false: none.
bool NativePassLine(const Version& v, uint16_t* line, int* cycles);
// The Game speed setting's default (Enhanced, even pace; 1 = the original's).
double NativeSpeed(const Version& v);

// The stick's pulse length for this version (frames): about one of the game's own movement steps, so a pulse is a
// step and a nudge moves once (stick.h).
int StickPulse(const Version& v);
// The stick as a plain 8-way joystick now (stick::EightWay; Enhanced - off, every game's stick is plain already): a
// screen that wants an exact direction held steady, where the pulses' speed would flicker the bits. Returns the
// diagonals' width in degrees (EightWay::diag_deg; 45 = even), 0 = not now.
float StickEightWay(const Version& v, uint8_t (*peek)(uint16_t));
// Is the stick a digital joystick here (wide straight zones, no pulses: retro8 StickDiagonals), unless the player says
// otherwise? For the games on neither the grid stick (PlayerPos) nor direct control (NativePilot). peek may be null.
bool StickDigital(const Version& v, uint8_t (*peek)(uint16_t));
// The player's position in the game's memory (column, row bytes), where known: a stick pulse then lasts until the game
// has moved (exactly one step a pulse), up to twice StickPulse.
bool PlayerPos(const Version& v, uint16_t* x_addr, uint16_t* y_addr);
// A screen where the stick picks things one at a time (a high score's name entry) is up: the grid stick's steps (held
// until the ship moves) don't fit there - the stick taps instead (one tap = one letter / one place, held: repeats).
bool TapScreen(const Version& v, uint8_t (*peek)(uint16_t));
// Native versions whose ship we can steer directly (setting ship_control = direct: the stick moves it at its own
// speed, the game follows - vr64view::SetPilot).
bool NativePilot(const Version& v);
// Native versions: a decorative routine the frame's IRQ calls (the CPU at `call` to it, at `ret` back) whose steps may
// be kept on fewer frames (setting dots_speed: Voidrunner C16's background dots) - the RAM it writes, n ranges; on
// the other frames it runs (the same time) and what it wrote is put back. False: none.
struct SlowRule {
  uint16_t call, ret;
  uint16_t ranges[4][2];
  int n;
};
bool NativeSlowable(const Version& v, SlowRule* rule);
// The setting for how the smooth look moves the player's ship, for the versions that have the choice (false: none), and
// its default: Gridrunner's and Matrix's "ship_motion" in steps, as the originals feel; the others' own setting, smooth
// (owner 2026-12-28). Matrix C16's ship is always drawn as the game draws it.
bool ShipMotion(const Version& v, const char** key, const char** def);
// A version with its own run-ahead setting (*key, default *frames) instead of the shared run_ahead - false: shared.
// Such a version draws its ship as the game does (no ship run-ahead: ship_ahead isn't offered).
bool OwnRunAhead(const Version& v, const char** key, int* frames);
// Native versions whose sequences before play can be skipped (setting skip_intros): fire let go while the game
// isn't being played fast-forwards the machine to its main loop - the start of a game, a level's intro; not a death
// (busy != 0: the explosion - but a level's end, level_end != 0, is skipped, fly-away and all), the respawn after it
// (lives below their value in the last play) or GAME OVER (lives == game_over). False: none.
struct SkipRule { uint16_t busy, lives; uint8_t game_over; uint16_t level_end; };
bool Skip(const Version& v, SkipRule* rule);
// Native C64 versions with a long start - an unpacker running, a crack's "press fire" screen - fast-forwarded at load /
// restart (setting skip_intros, Enhanced) until the CPU reaches the returned address (0: none); hold_fire: fire held
// meanwhile (a screen that waits for it).
uint16_t BootSkip(const Version& v, bool* hold_fire);
// A BASIC game's start-up fast-forward: to the line its title waits on (0: none).
uint16_t BootSkipLine(const Version& v);
// A BASIC game's scene that A skips: while BASIC is on lines lo-hi, an A press fast-forwards (quiet) until it's on
// none of them (false: none).
bool SceneSkipLines(const Version& v, uint16_t* lo, uint16_t* hi);
std::vector<std::string> ImageExts(System s);   // what to take out of a zip, in order of preference

}  // namespace games8
