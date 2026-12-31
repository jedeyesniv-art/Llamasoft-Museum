// retro8_main.cpp - the 8-bit Gridrunner games (C64, VIC-20, C16, Atari 8-bit) on PC: an SDL3 front end for the VICE
// (x64sc / xvic / xplus4) and Atari800 libretro cores, one version per run (games8.cpp lists them). Built from the
// Tempest Collection's t81.exe (C:\Tempest2k src/t81_main.cpp).
//
//   retro8.exe --game=<id> [image]        play in a window (image: games8 file in game\ next to the program, or the
//                                         repo root two folders up for build\retro8.exe)
//   --list                                print the versions
//   --headless --frames=N                 run N frames without a window (default 1500)
//   --shot=F:<file.bmp>                   save the core's picture after frame F (repeatable)
//   --press=F:<btn>[:len]                 hold a RetroPad button from frame F (default 6 frames; b fire, up, down, ...)
//   --stick=F:x,y[:len]                   hold the left stick at x, y (-1..1) from frame F (default 60 frames)
//   --dpad=F:dx,dy[:len]                  hold the d-pad (-1 / 0 / 1 each) from frame F (default 1 frame), through the controller
//   --fn=F:fire|start[:len]               hold a pad function from frame F (the real pad's path: remapping, PadKeys)
//   --key=F:<key>[:len]                   hold a key from frame F (f1, space, return, a..z, 0..9; default 6 frames)
//   --opt=key=value                       a core option for this run
//   --set=key=value                       a setting for this run (not saved)
//   --savestate=F:<file> / --loadstate=F:<file>
//   --ramdump=F:<file>                    (headless) the machine's 64K at frame F (cores with a peek: Fuse)
//   --timing=<file.csv>                   frame pacing: headless "frame,emu_us" per frame; in a window per present
//                                         "present,t_us,frames_run,emu_us,present_us,alpha,audio_queued_ms,
//                                         read_to_shown_us,late_margin_us"
//   --picdump=F0:F1:N:<file>              (headless) every frame F0..F1, N pictures through it (as a display at N x the
//                                         frame rate shows them), raw XRGB one after another
//   --glide=F:N:<prefix>                  (headless) after frame F, N pictures through that frame (<prefix>K.bmp):
//                                         the enhanced renderer's in-between moments
//   --enemylog=<file.csv>                 (Voidrunner C64 native) each picture's enemies as drawn (with --picdump=...:nul
//                                         for N pictures a frame): "clock,slot,type,x,y,cx,cy,timer"
//   --framelog=F0:F1:<file.csv>           (headless) per frame: pixels changed, first / last changed row
//   --pcprof=F0:F1:<file.csv>             (native C16 / VIC-20 / C64 / Atari, headless) CPU cycles by instruction address over frames F0..F1:
//                                         "pc,irq,cycles", busiest first
//   --passlog=<hex pc>:<file.csv>         (native) each pass of the loop at pc: "frame,cpu_cycles"
//   --poke=F:<hex addr>:<hex value>        (headless; native, or VICE's system RAM) write a RAM byte before frame F runs (tests)
//   --wav=<file.wav>                  (headless) dump the audio
//   --userdata=<dir>                      save folder (default userdata next to the program)
//   --exhibit-states=<dir>                the museum's own states (exhibit_start.state, exhibit_stateN.state) there,
//                                         not in the save folder: the museum shares the launcher's (owner 2026-12-16)
//   --from-launcher                       started by the launcher ("Return to launcher"; log in userdata\logs)
//   --winsize=WxH, --menu[=all], --winshot=N:<file.bmp>   (tests)
//   --fake-hz=N                           (window, tests) pace as a display of N Hz (vsync off, the present held to
//                                         an N Hz grid): the Deck OLED's 90, 144 ... on this one
// Settings: userdata\retro8_settings.txt. Pad: left stick / d-pad = joystick, A / RT = fire (remappable), Start =
// the game's start key, Back = settings menu (the game pauses). Keyboard: the machine's keyboard (Esc = menu, F11).
#include <SDL3/SDL.h>
#include <SDL3/SDL_main.h>

#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <ctime>
#include <filesystem>
#include <fstream>
#include <string>
#include <vector>

#include "controls.h"
#include "exhibit.h"
#include "exhibit_pad.h"
#include "crt.h"
#include "crt_menu.h"
#include "games8.h"
#include "scores8.h"
#include "libretro.h"
#include "lr_host.h"
#include "native/c16lite.h"
#include "native/atarilite.h"
#include "native/gra8_view.h"
#include "native/amca8_view.h"
#include "native/c64lite.h"
#include "native/gr64_view.h"
#include "native/gr20_view.h"
#include "native/lz20_view.h"
#include "native/lz64_view.h"
#include "native/plain_view.h"
#include "native/aa20_view.h"
#include "native/amc_view.h"
#include "native/anc_view.h"
#include "native/rmc_view.h"
#include "native/sis_view.h"
#include "native/romc_view.h"
#include "native/mll_view.h"
#include "native/ml_view.h"
#include "native/bx_view.h"
#include "native/ia_view.h"
#include "native/hb_view.h"
#include "native/rox64_view.h"
#include "native/hg20_view.h"
#include "native/cell_view.h"
#include "native/hg64_view.h"
#include "native/droids.h"
#include "native/glide.h"
#include "native/mx_view.h"
#include "native/vr16_view.h"
#include "native/vr64_view.h"
#include "native/vic20lite.h"
#include "native/zxlite.h"
#include "menu.h"
#include "radial.h"
#include "pads.h"
#include "runlog.h"
#include "settings.h"
#include "stick.h"
#include "unzip.h"
#include "volume.h"
#ifdef __ANDROID__
#include "android/touch.h"
#endif

namespace fs = std::filesystem;

namespace {

const char* kDefaults = R"(# Llamasoft Museum - 8-bit versions (retro8.exe) settings.

# 1 = start fullscreen (F11 toggles and saves it).
fullscreen = 1
# 1 = wait for the display when presenting (no tearing).
vsync = 1
# Picture scaling: sharp (whole pixels where they fit, then smooth) or smooth (bilinear).
picture_filter = sharp
# Fill the screen: zoom (no border, cropped to the game's screen, its shape kept - as big as fits) or off (the picture
# as the machine shows it, with `border`). Never stretched (owner).
fill = zoom
# Border (fill off): full (the machine's whole border), small, none (the game's screen only).
border = small
# Video: auto, ntsc (60 Hz) or pal (50 Hz) machines, on the next start / restart. auto = whichever runs the game
# SLOWER (owner 2026-12-06): the C64 games PAL (a flat-out game ~4% slower than NTSC - the CPU's 0.985 MHz - and
# anything done once a frame 17%), the VIC-20 games NTSC (PAL's CPU is 8% faster). (Spectrum: always 50 Hz; RMC,
# Mama Llama, Batalyx and Iridis Alpha are PAL only - they fail on NTSC machines.)
video = auto
# Enhanced mode (the native versions): on = our additions below (smooth look, run-ahead, even pace, the grid stick,
# low input lag, direct ship control, intro skips ...); off = the original game as it was, every one of them off.
enhanced = on
# The native (enhanced) versions' picture: smooth (things glide between cells, drawn at every display refresh) or
# original (the character screen as the machine shows it).
look = smooth
# The native versions' run-ahead (0..5 frames): the picture shows the game that many frames on, as it will be if the
# controls stay as they are - presses show sooner (the game and its sound are untouched).
run_ahead = 3
# ... and for the ship itself (0..run_ahead): the player's own moves guessed less far ahead - fewer steps shown and
# then taken back when the stick changes.
ship_ahead = 1
# Matrix C16 enhanced: its own run-ahead (0..5; the menu's Run-ahead sets this one while it plays) - the game moves so
# much in a frame that deeper guesses show the ship stepping back when the stick changes.
run_ahead_matrix_c16 = 1
# Gridrunner VIC-20 enhanced: the original slows to half speed, lurching, while its laser sweeps (the beam's redraw
# eats the CPU); removed = that redraw takes no time - the same game at an even speed. original = as the VIC-20 did.
laser_slowdown = removed
# Gridrunner VIC-20 enhanced: even = every main-loop pass takes the same time (the game's average), so every step is
# evenly spaced; original = each pass as long as the CPU took (uneven: steps land early and late).
pace = even
# Game speed (even pace), each native version its own: game_speed_<id> = 0.5 .. 1 (in 10% steps) (1 = the original's; Matrix C64's
# default 0.9). The whole game evenly slower; deaths and level intros at their own speed.
# The native versions' smooth look, the player's ship: smooth (gliding, as the rest) or steps (cell to cell, as the
# original). Gridrunner's and Matrix's ships have their own setting, steps unless you change it.
ship_motion = steps
ship_motion_others = smooth
# on = every frame's input (stick, d-pad, fire, the directions given, the ship's cell) to logs\input_<version>.csv
input_log = off
# Gridrunner Atari 8-bit: the game cycles its status line's (and title's) text brightness every frame - steady keeps it
# one colour; cycling = as the original.
text_colour = steady
# Left stick: the dead zone (no movement inside it, 0..1).
stick_inner = 0.24
# Left stick response: speed = (push past the dead zone) ^ curve (1..5) - 1 linear, higher gentler near the centre (a light push
# moves slowly, a nudge one step); a full push is the game's own top speed. (The games see a digital joystick: slow
# speeds are the direction held in short pulses.)
stick_curve = 3
# The other 8-bit games: the stick as a digital joystick (stick_mode_<game> = digital / analog in the menu; analog = the
# slow speeds above). Each straight direction is this many degrees wide, the diagonals the rest of 90.
stick_straight = 60
# Grid games (Gridrunner C64 / VIC-20): a light push is precise (a flick = one cell; held, slow steps - curve sets
# how they speed up), a push past stick_fast is the game's top speed in 8 directions, stopping when let go.
stick_fast = 0.8
# Voidrunner C64 enhanced: direct = the stick moves the ship itself (speed by how far it's pushed, up to the game's
# own top speed; drawn where you put it, the game's cell always its nearest), original = the game's own steps.
ship_control = direct
# Voidrunner C64 direct control: the stick's dead zone for the ship (wider than stick_inner: a resting thumb reads a
# little down).
ship_deadzone = 0.35
# ... and its response: speed = (push past the dead zone) ^ curve (1 = proportional).
ship_curve = 1
# Voidrunner C16 enhanced: the background's moving dots run at this share of the game's speed (0.1..1; 1 = as the
# game runs them - once a frame, fast at 60 Hz). Only the dots: the game's pace is its own.
dots_speed = 0.3
# Voidrunner C64 enhanced: on = fire (A) let go outside play skips to the play - the start of a game, each level's
# intro (not deaths, not GAME OVER).
skip_intros = on
# on = the games' known bugs fixed, Enhanced on or off and in the emulated versions too (Iridis Alpha: the bonus-stage
# crash; Batalyx: Syncro II's '5' relaunching it, RESTORE crashing the title's poster swap), off = as the original.
bug_fixes = on
# Iridis Alpha enhanced: on = the border pulses red while the flying gilby's energy is within 10% of either death
# (too low or too high), faster the nearer it is.
ia_energy_warning = on
# Input lag: low = the controls are read as late as possible before each refresh (the frame run and drawn just in
# time - the wait adjusts itself, backing off if a refresh is ever missed) and one frame in flight on the GPU;
# normal = read straight after the last refresh, two frames in flight (as before).
input_lag = low
)";

const games8::Version* g_ver = nullptr;

// Per-game CRT settings (owner 2026-12-14: "CRT++ settings unique to each game" - was a per-game choice, 2026-12-11):
// every CRT key - the look and every slider, crt*, CRT++'s too - is written as "<game>.<key>" (every version of the
// game shares it) and read from there, falling back to the shared one (an older file's) until it is changed
// (settings::SetKeyMap).
std::string CrtKeyMap(const std::string& key) {
  if (!g_ver || key.rfind("crt", 0) != 0) return key;
  return std::string(g_ver->game) + "." + key;
}
// The owner's per-game CRT tuning, shipped as those games' defaults (owner 2026-12-14, from build\userdata\retro8_settings.txt):
// a game's saved value wins, then these, then the shared one.
std::string CrtBuiltIn(const std::string& own) {
  struct Tuned { const char* key; const char* value; };
  static const Tuned kAbductor[] = {
      {"crt", "2"}, {"crt_psy_trails", "0.20"}, {"crt_psy_length", "0.10"}, {"crt_psy_zoom", "0.55"},
      {"crt_psy_saturation", "1.40"}, {"crt_psy_hue", "0.20"}, {"crt_psy_cycle", "0.00"}, {"crt_psy_threshold", "0.05"},
      {"crt_psy_gain", "0.4"}, {"crt_psy_glow", "2.0"}, {"crt_psy_bleed", "0.9"}, {"crt_halation", "0.02"},
      {"crt_halation_size", "0.70"}, {nullptr, nullptr}};
  static const Tuned kGridrunner[] = {
      {"crt", "2"}, {"crt_psy_hue", "0.64"}, {"crt_psy_trails", "0.25"}, {"crt_psy_length", "0.20"},
      {"crt_psy_zoom", "0.15"}, {"crt_psy_tint", "0.20"}, {nullptr, nullptr}};
  static const struct { const char* game; const Tuned* keys; } kGames[] = {{"abductor", kAbductor},
                                                                         {"gridrunner", kGridrunner}};
  const size_t dot = own.find('.');
  if (dot == std::string::npos) return "";
  for (const auto& g : kGames)
    if (own.compare(0, dot, g.game) == 0)
      for (const Tuned* t = g.keys; t->key; ++t)
        if (own.compare(dot + 1, std::string::npos, t->key) == 0) return t->value;
  return "";
}

// The grid stick's state, around run-ahead (defined with the input code below): the ahead copy steers its frames
// with the same controller, reading the player's cell from the copy.
void CtrlSave();
void CtrlRestore();
uint16_t CtrlAheadButtons();
uint16_t g_buttons = 0;      // all the buttons of this frame (emu::SetButtons)
void ApplyCartFixes();       // (games8::CartFixes, below with the core options)

// The machine behind the window: a libretro core (lr_host) or, for a native version (games8 Version::native), our own
// 6502 running the game's code in a minimal C64 (src/native/c64lite). Everything else - menu, CRT, save states, pad -
// is the same for both.
void HbOptionsText();   // (Hover Bovver's options screen: below, with the pad)
void SisOptionsText();  // (Sheep in Space's options screen: the same)
void MllTitleText();    // (Metagalactic Llamas' title: the same)
void Mll20TitleText();  // (its VIC-20 title: the same)
void TraxxOptionsText();   // (Traxx's options: the same)
void AmcA8TitleText();     // (AMC Atari 8-bit's title, Hover Bovver Atari's options: the same)
void HbA8OptionsText();
void BxTexts();         // (Batalyx's title and Psychedelia's key line: the same)
void MllNameText();     // (Metagalactic Llamas' name entry: the same)
void MamaTitleArrow();  // (Mama Llama's title: the settings' arrow)
void LzTitleArrow();    // (Laser Zone C64's title: the options' arrow)
uint8_t* WritableRam();  // (native or VICE's RAM: below)
extern int g_frame_now;

bool UseNtsc();
namespace emu {
// A native machine's own calls that the views don't need: the pass clock and free routine (pace, laser slowdown), the
// main loop's pass count (skips), the sound put back after quiet frames, RAM written (tests' pokes), the pass log.
struct Ops {
  void (*set_pass_clock)(uint16_t pc, int cycles, bool follow, double scale);
  void (*set_free_routine)(uint16_t pc);
  uint32_t (*sync_count)();
  void (*sync_sound)();
  uint8_t* (*ram_w)();   // (nullptr: no pokes)
  uint16_t ram_mask;
  void (*set_pass_log)(uint16_t pc, void (*log)(uint32_t, uint32_t));
  void (*set_pass_exit)(uint16_t pc) = nullptr;   // (c64lite, c16lite)
  void (*set_pass_irq_free)(bool on) = nullptr;   // (c64lite)
};
const Ops kOpsC64{c64lite::SetPassClock, c64lite::SetFreeRoutine, c64lite::SyncCount, c64lite::SyncSid,
                  c64lite::RamW, 0xFFFF, c64lite::SetPassLog, c64lite::SetPassExit, c64lite::SetPassIrqFree};
const Ops kOpsVic20{[](uint16_t pc, int cycles, bool, double scale) { vic20lite::SetPassClock(pc, cycles, scale); },
                    vic20lite::SetFreeRoutine, [] { return uint32_t(0); }, [] {}, vic20lite::RamW, 0x3FFF,
                    vic20lite::SetPassLog};
const Ops kOpsC16{c16lite::SetPassClock, c16lite::SetFreeRoutine, c16lite::SyncCount, c16lite::SyncSound,
                  c16lite::RamW, 0x3FFF, c16lite::SetPassLog, c16lite::SetPassExit};
const Ops kOpsAtari{atarilite::SetPassClock, atarilite::SetFreeRoutine, atarilite::SyncCount, atarilite::SyncSound,
                    atarilite::RamW, 0xFFFF, atarilite::SetPassLog};
const Ops kOpsPlus4{c16lite::SetPassClock, c16lite::SetFreeRoutine, c16lite::SyncCount, c16lite::SyncSound,
                    c16lite::RamW, 0xFFFF, c16lite::SetPassLog};
// A native machine (src/native): c64lite, vic20lite or c16lite, behind one set of calls.
struct Native {
  void (*set_ntsc)(bool);
  bool (*load)(const std::string& image, std::string* err);
  double (*fps)();
  double aspect;                       // the picture's display aspect
  void (*set_joystick)(uint16_t bits);
  void (*set_keyboard)(bool (*held)(unsigned));
  void (*run_frame)();
  std::vector<int16_t>& (*audio)();
  const lr::Frame& (*last_frame)();
  bool (*save)(std::vector<uint8_t>&);
  bool (*load_state)(const std::vector<uint8_t>&);
  uint8_t (*peek)(uint16_t);
  double (*clock)();
  int pic_w, pic_h;
  SDL_Rect screen;                     // the game's screen in the picture
  // the enhanced renderer (the smooth look): gr64_view / gr20_view
  void (*view_install)();
  void (*view_reset)();
  void (*view_render)(lr::Frame& out, double clock);
  // run-ahead: the machine raw (no sound reset), quiet frames, the renderer's tracks
  void (*snapshot)(std::vector<uint8_t>&);
  void (*restore)(const std::vector<uint8_t>&);
  void (*set_quiet)(bool);
  void (*view_snapshot)(std::vector<uint8_t>&);
  void (*view_restore)(const std::vector<uint8_t>&);
  void (*view_reconcile)(const std::vector<uint8_t>& old_tracks);
  void (*view_ship_from)(const std::vector<uint8_t>* tracks, double frames_back);
  const Ops* ops;
};
const Native kC64{
    c64lite::SetNtsc, [](const std::string& i, std::string* e) { return c64lite::Load(i, 0, e); },
    [] { return c64lite::Time().Fps(); }, 384.0 * 0.936 / 272.0,   // 384 x 272 PAL pixels, each 0.936 wide
    [](uint16_t b) { c64lite::SetJoystick(g_ver->joy_port, b); }, c64lite::SetKeyboard, c64lite::RunFrame,
    c64lite::Audio, c64lite::LastFrame, c64lite::SaveState, c64lite::LoadState, c64lite::Peek, c64lite::Clock,
    c64lite::kPicW, c64lite::kPicH, {c64lite::kScreenX, c64lite::kScreenY, 320, 200},
    gr64view::Install, gr64view::Reset, gr64view::Render, c64lite::Snapshot, c64lite::Restore, c64lite::SetQuiet,
    gr64view::Snapshot, gr64view::Restore, gr64view::Reconcile, gr64view::SetShipFrom, &kOpsC64};
const Native kVic20{
    vic20lite::SetNtsc, vic20lite::Load, [] { return vic20lite::Time().Fps(); }, vic20lite::AspectRatio(),
    vic20lite::SetJoystick, vic20lite::SetKeyboard, vic20lite::RunFrame, vic20lite::Audio, vic20lite::LastFrame,
    vic20lite::SaveState, vic20lite::LoadState, vic20lite::Peek, vic20lite::Clock, vic20lite::kPicW,
    vic20lite::kPicH, {vic20lite::kScreenX, vic20lite::kScreenY, vic20lite::kScreenW, vic20lite::kScreenH},
    gr20view::Install, gr20view::Reset, gr20view::Render, vic20lite::Snapshot, vic20lite::Restore, vic20lite::SetQuiet,
    gr20view::Snapshot, gr20view::Restore, gr20view::Reconcile, gr20view::SetShipFrom, &kOpsVic20};
// (the same machine, Matrix's renderer)
const Native kVic20Matrix{
    vic20lite::SetNtsc, vic20lite::Load, [] { return vic20lite::Time().Fps(); }, vic20lite::AspectRatio(),
    vic20lite::SetJoystick, vic20lite::SetKeyboard, vic20lite::RunFrame, vic20lite::Audio, vic20lite::LastFrame,
    vic20lite::SaveState, vic20lite::LoadState, vic20lite::Peek, vic20lite::Clock, vic20lite::kPicW,
    vic20lite::kPicH, {vic20lite::kScreenX, vic20lite::kScreenY, vic20lite::kScreenW, vic20lite::kScreenH},
    mx20view::Install, mxview::Reset, mxview::Render, vic20lite::Snapshot, vic20lite::Restore, vic20lite::SetQuiet,
    mxview::Snapshot, mxview::Restore, mxview::Reconcile, mxview::SetShipFrom, &kOpsVic20};
const Native kC64Matrix{
    c64lite::SetNtsc, [](const std::string& i, std::string* e) { return c64lite::Load(i, 0, e); },
    [] { return c64lite::Time().Fps(); }, 384.0 * 0.936 / 272.0,
    [](uint16_t b) { c64lite::SetJoystick(g_ver->joy_port, b); }, c64lite::SetKeyboard, c64lite::RunFrame,
    c64lite::Audio, c64lite::LastFrame, c64lite::SaveState, c64lite::LoadState, c64lite::Peek, c64lite::Clock,
    c64lite::kPicW, c64lite::kPicH, {c64lite::kScreenX, c64lite::kScreenY, 320, 200},
    mx64view::Install, mxview::Reset, mxview::Render, c64lite::Snapshot, c64lite::Restore, c64lite::SetQuiet,
    mxview::Snapshot, mxview::Restore, mxview::Reconcile, mxview::SetShipFrom, &kOpsC64};
const Native kC64Voidrunner{
    c64lite::SetNtsc, [](const std::string& i, std::string* e) { return c64lite::Load(i, 0, e); },
    [] { return c64lite::Time().Fps(); }, 384.0 * 0.936 / 272.0,
    [](uint16_t b) { c64lite::SetJoystick(g_ver->joy_port, b); }, c64lite::SetKeyboard, c64lite::RunFrame,
    c64lite::Audio, c64lite::LastFrame, c64lite::SaveState, c64lite::LoadState, c64lite::Peek, c64lite::Clock,
    c64lite::kPicW, c64lite::kPicH, {c64lite::kScreenX, c64lite::kScreenY, 320, 200},
    vr64view::Install, vr64view::Reset, vr64view::Render, c64lite::Snapshot, c64lite::Restore, c64lite::SetQuiet,
    vr64view::Snapshot, vr64view::Restore, vr64view::Reconcile, vr64view::SetShipFrom, &kOpsC64};
const Native kC16Voidrunner{
    c16lite::SetNtsc, c16lite::Load, [] { return c16lite::Time().Fps(); }, 384.0 * 0.936 / 272.0,
    [](uint16_t b) { c16lite::SetJoystick(g_ver->joy_port, b); }, c16lite::SetKeyboard, c16lite::RunFrame,
    c16lite::Audio, c16lite::LastFrame, c16lite::SaveState, c16lite::LoadState, c16lite::Peek, c16lite::Clock,
    c16lite::kPicW, c16lite::kPicH, {c16lite::kScreenX, c16lite::kScreenY, 320, 200},
    vr16view::Install, vr16view::Reset, vr16view::Render, c16lite::Snapshot, c16lite::Restore, c16lite::SetQuiet,
    vr16view::Snapshot, vr16view::Restore, vr16view::Reconcile, vr16view::SetShipFrom, &kOpsC16};
// (a Plus/4: 64K)
const Native kC16Matrix{
    c16lite::SetNtsc, c16lite::Load, [] { return c16lite::Time().Fps(); }, 384.0 * 0.936 / 272.0,
    [](uint16_t b) { c16lite::SetJoystick(g_ver->joy_port, b); }, c16lite::SetKeyboard, c16lite::RunFrame,
    c16lite::Audio, c16lite::LastFrame, c16lite::SaveState, c16lite::LoadState, c16lite::Peek, c16lite::Clock,
    c16lite::kPicW, c16lite::kPicH, {c16lite::kScreenX, c16lite::kScreenY, 320, 200},
    mx16view::Install, mxview::Reset, mxview::Render, c16lite::Snapshot, c16lite::Restore, c16lite::SetQuiet,
    mxview::Snapshot, mxview::Restore, mxview::Reconcile, mxview::SetShipFrom, &kOpsPlus4};
// Laser Zone (VIC-20): the same machine, its own view.
const Native kVic20LaserZone{
    vic20lite::SetNtsc, vic20lite::Load, [] { return vic20lite::Time().Fps(); }, vic20lite::AspectRatio(),
    vic20lite::SetJoystick, vic20lite::SetKeyboard, vic20lite::RunFrame, vic20lite::Audio, vic20lite::LastFrame,
    vic20lite::SaveState, vic20lite::LoadState, vic20lite::Peek, vic20lite::Clock, vic20lite::kPicW,
    vic20lite::kPicH, {vic20lite::kScreenX, vic20lite::kScreenY, vic20lite::kScreenW, vic20lite::kScreenH},
    lz20view::Install, lz20view::Reset, lz20view::Render, vic20lite::Snapshot, vic20lite::Restore, vic20lite::SetQuiet,
    lz20view::Snapshot, lz20view::Restore, lz20view::Reconcile, lz20view::SetShipFrom, &kOpsVic20};
// Laser Zone (C64): c64lite, its own view.
const Native kC64LaserZone{
    c64lite::SetNtsc, [](const std::string& i, std::string* e) { return c64lite::Load(i, 0, e); },
    [] { return c64lite::Time().Fps(); }, 384.0 * 0.936 / 272.0,
    [](uint16_t b) { c64lite::SetJoystick(g_ver->joy_port, b); }, c64lite::SetKeyboard, c64lite::RunFrame,
    c64lite::Audio, c64lite::LastFrame, c64lite::SaveState, c64lite::LoadState, c64lite::Peek, c64lite::Clock,
    c64lite::kPicW, c64lite::kPicH, {c64lite::kScreenX, c64lite::kScreenY, 320, 200},
    lz64view::Install, lz64view::Reset, lz64view::Render, c64lite::Snapshot, c64lite::Restore, c64lite::SetQuiet,
    lz64view::Snapshot, lz64view::Restore, lz64view::Reconcile, lz64view::SetShipFrom, &kOpsC64};
// Attack of the Mutant Camels (C64): c64lite, its own view (the mountains scroll smoothly).
const Native kC64Amc{
    c64lite::SetNtsc, [](const std::string& i, std::string* e) { return c64lite::Load(i, 0, e); },
    [] { return c64lite::Time().Fps(); }, 384.0 * 0.936 / 272.0,
    [](uint16_t b) { c64lite::SetJoystick(g_ver->joy_port, b); }, c64lite::SetKeyboard, c64lite::RunFrame,
    c64lite::Audio, c64lite::LastFrame, c64lite::SaveState, c64lite::LoadState, c64lite::Peek, c64lite::Clock,
    c64lite::kPicW, c64lite::kPicH, {c64lite::kScreenX, c64lite::kScreenY, 320, 200},
    amcview::Install, amcview::Reset, amcview::Render, c64lite::Snapshot, c64lite::Restore, c64lite::SetQuiet,
    amcview::Snapshot, amcview::Restore, amcview::Reconcile, amcview::SetShipFrom, &kOpsC64};
// Hover Bovver (C64): c64lite, its own view (the sprites glide between their 2-pixel steps).
const Native kC64HoverBovver{
    c64lite::SetNtsc, [](const std::string& i, std::string* e) { return c64lite::Load(i, 0, e); },
    [] { return c64lite::Time().Fps(); }, 384.0 * 0.936 / 272.0,
    [](uint16_t b) { c64lite::SetJoystick(g_ver->joy_port, b); }, c64lite::SetKeyboard, c64lite::RunFrame,
    c64lite::Audio, c64lite::LastFrame, c64lite::SaveState, c64lite::LoadState, c64lite::Peek, c64lite::Clock,
    c64lite::kPicW, c64lite::kPicH, {c64lite::kScreenX, c64lite::kScreenY, 320, 200},
    hbview::Install, hbview::Reset, hbview::Render, c64lite::Snapshot, c64lite::Restore, c64lite::SetQuiet,
    hbview::Snapshot, hbview::Restore, hbview::Reconcile, hbview::SetShipFrom, &kOpsC64};
// Rox 64 (C64): c64lite, its own view (the rock and the rockets glide between the BASIC's steps).
const Native kC64Rox64{
    c64lite::SetNtsc, [](const std::string& i, std::string* e) { return c64lite::Load(i, 0, e); },
    [] { return c64lite::Time().Fps(); }, 384.0 * 0.936 / 272.0,
    [](uint16_t b) { c64lite::SetJoystick(g_ver->joy_port, b); }, c64lite::SetKeyboard, c64lite::RunFrame,
    c64lite::Audio, c64lite::LastFrame, c64lite::SaveState, c64lite::LoadState, c64lite::Peek, c64lite::Clock,
    c64lite::kPicW, c64lite::kPicH, {c64lite::kScreenX, c64lite::kScreenY, 320, 200},
    rox64view::Install, rox64view::Reset, rox64view::Render, c64lite::Snapshot, c64lite::Restore, c64lite::SetQuiet,
    rox64view::Snapshot, rox64view::Restore, rox64view::Reconcile, rox64view::SetShipFrom, &kOpsC64};
// Ancipital (C64): c64lite, its own view (the player's walk glides between the game's steps).
const Native kC64Ancipital{
    c64lite::SetNtsc, [](const std::string& i, std::string* e) { return c64lite::Load(i, 0, e); },
    [] { return c64lite::Time().Fps(); }, 384.0 * 0.936 / 272.0,
    [](uint16_t b) { c64lite::SetJoystick(g_ver->joy_port, b); }, c64lite::SetKeyboard, c64lite::RunFrame,
    c64lite::Audio, c64lite::LastFrame, c64lite::SaveState, c64lite::LoadState, c64lite::Peek, c64lite::Clock,
    c64lite::kPicW, c64lite::kPicH, {c64lite::kScreenX, c64lite::kScreenY, 320, 200},
    ancview::Install, ancview::Reset, ancview::Render, c64lite::Snapshot, c64lite::Restore, c64lite::SetQuiet,
    ancview::Snapshot, ancview::Restore, ancview::Reconcile, ancview::SetShipFrom, &kOpsC64};
// Revenge of the Mutant Camels (C64): c64lite, its own view.
const Native kC64Rmc{
    c64lite::SetNtsc, [](const std::string& i, std::string* e) { return c64lite::Load(i, 0, e); },
    [] { return c64lite::Time().Fps(); }, 384.0 * 0.936 / 272.0,
    [](uint16_t b) { c64lite::SetJoystick(g_ver->joy_port, b); }, c64lite::SetKeyboard, c64lite::RunFrame,
    c64lite::Audio, c64lite::LastFrame, c64lite::SaveState, c64lite::LoadState, c64lite::Peek, c64lite::Clock,
    c64lite::kPicW, c64lite::kPicH, {c64lite::kScreenX, c64lite::kScreenY, 320, 200},
    rmcview::Install, rmcview::Reset, rmcview::Render, c64lite::Snapshot, c64lite::Restore, c64lite::SetQuiet,
    rmcview::Snapshot, rmcview::Restore, rmcview::Reconcile, rmcview::SetShipFrom, &kOpsC64};
// Metagalactic Llamas (C64): c64lite, its own view.
const Native kC64MetaLlamas{
    c64lite::SetNtsc, [](const std::string& i, std::string* e) { return c64lite::Load(i, 0, e); },
    [] { return c64lite::Time().Fps(); }, 384.0 * 0.936 / 272.0,
    [](uint16_t b) { c64lite::SetJoystick(g_ver->joy_port, b); }, c64lite::SetKeyboard, c64lite::RunFrame,
    c64lite::Audio, c64lite::LastFrame, c64lite::SaveState, c64lite::LoadState, c64lite::Peek, c64lite::Clock,
    c64lite::kPicW, c64lite::kPicH, {c64lite::kScreenX, c64lite::kScreenY, 320, 200},
    mllview::Install, mllview::Reset, mllview::Render, c64lite::Snapshot, c64lite::Restore, c64lite::SetQuiet,
    mllview::Snapshot, mllview::Restore, mllview::Reconcile, mllview::SetShipFrom, &kOpsC64};
// Sheep in Space (C64): c64lite, its own view.
const Native kC64Sheep{
    c64lite::SetNtsc, [](const std::string& i, std::string* e) { return c64lite::Load(i, 0, e); },
    [] { return c64lite::Time().Fps(); }, 384.0 * 0.936 / 272.0,
    [](uint16_t b) { c64lite::SetJoystick(g_ver->joy_port, b); }, c64lite::SetKeyboard, c64lite::RunFrame,
    c64lite::Audio, c64lite::LastFrame, c64lite::SaveState, c64lite::LoadState, c64lite::Peek, c64lite::Clock,
    c64lite::kPicW, c64lite::kPicH, {c64lite::kScreenX, c64lite::kScreenY, 320, 200},
    sisview::Install, sisview::Reset, sisview::Render, c64lite::Snapshot, c64lite::Restore, c64lite::SetQuiet,
    sisview::Snapshot, sisview::Restore, sisview::Reconcile, sisview::SetShipFrom, &kOpsC64};
// Return of the Mutant Camels (C64): c64lite, its own view.
const Native kC64Romc{
    c64lite::SetNtsc, [](const std::string& i, std::string* e) { return c64lite::Load(i, 0, e); },
    [] { return c64lite::Time().Fps(); }, 384.0 * 0.936 / 272.0,
    [](uint16_t b) { c64lite::SetJoystick(g_ver->joy_port, b); }, c64lite::SetKeyboard, c64lite::RunFrame,
    c64lite::Audio, c64lite::LastFrame, c64lite::SaveState, c64lite::LoadState, c64lite::Peek, c64lite::Clock,
    c64lite::kPicW, c64lite::kPicH, {c64lite::kScreenX, c64lite::kScreenY, 320, 200},
    romcview::Install, romcview::Reset, romcview::Render, c64lite::Snapshot, c64lite::Restore, c64lite::SetQuiet,
    romcview::Snapshot, romcview::Restore, romcview::Reconcile, romcview::SetShipFrom, &kOpsC64};
// Mama Llama (C64): c64lite, its own view (Mama's and the kids' jumps glide between the game's steps).
const Native kC64MamaLlama{
    c64lite::SetNtsc, [](const std::string& i, std::string* e) { return c64lite::Load(i, 0, e); },
    [] { return c64lite::Time().Fps(); }, 384.0 * 0.936 / 272.0,
    [](uint16_t b) { c64lite::SetJoystick(g_ver->joy_port, b); }, c64lite::SetKeyboard, c64lite::RunFrame,
    c64lite::Audio, c64lite::LastFrame, c64lite::SaveState, c64lite::LoadState, c64lite::Peek, c64lite::Clock,
    c64lite::kPicW, c64lite::kPicH, {c64lite::kScreenX, c64lite::kScreenY, 320, 200},
    mlview::Install, mlview::Reset, mlview::Render, c64lite::Snapshot, c64lite::Restore, c64lite::SetQuiet,
    mlview::Snapshot, mlview::Restore, mlview::Reconcile, mlview::SetShipFrom, &kOpsC64};
// Batalyx (C64): c64lite, its own view (Syncro II's spheres glide between the game's every-other-tick steps).
const Native kC64Batalyx{
    c64lite::SetNtsc, [](const std::string& i, std::string* e) { return c64lite::Load(i, 0, e); },
    [] { return c64lite::Time().Fps(); }, 384.0 * 0.936 / 272.0,
    [](uint16_t b) { c64lite::SetJoystick(g_ver->joy_port, b); }, c64lite::SetKeyboard, c64lite::RunFrame,
    c64lite::Audio, c64lite::LastFrame, c64lite::SaveState, c64lite::LoadState, c64lite::Peek, c64lite::Clock,
    c64lite::kPicW, c64lite::kPicH, {c64lite::kScreenX, c64lite::kScreenY, 320, 200},
    bxview::Install, bxview::Reset, bxview::Render, c64lite::Snapshot, c64lite::Restore, c64lite::SetQuiet,
    bxview::Snapshot, bxview::Restore, bxview::Reconcile, bxview::SetShipFrom, &kOpsC64};
// Iridis Alpha (C64): c64lite, its own view (the star field's bands glide between the game's steps).
const Native kC64IridisAlpha{
    c64lite::SetNtsc, [](const std::string& i, std::string* e) { return c64lite::Load(i, 0, e); },
    [] { return c64lite::Time().Fps(); }, 384.0 * 0.936 / 272.0,
    [](uint16_t b) { c64lite::SetJoystick(g_ver->joy_port, b); }, c64lite::SetKeyboard, c64lite::RunFrame,
    c64lite::Audio, c64lite::LastFrame, c64lite::SaveState, c64lite::LoadState, c64lite::Peek, c64lite::Clock,
    c64lite::kPicW, c64lite::kPicH, {c64lite::kScreenX, c64lite::kScreenY, 320, 200},
    iaview::Install, iaview::Reset, iaview::Render, c64lite::Snapshot, c64lite::Restore, c64lite::SetQuiet,
    iaview::Snapshot, iaview::Restore, iaview::Reconcile, iaview::SetShipFrom, &kOpsC64};
// Andes Attack (VIC-20): vic20lite, its own view.
const Native kVic20AndesAttack{
    vic20lite::SetNtsc, vic20lite::Load, [] { return vic20lite::Time().Fps(); }, vic20lite::AspectRatio(),
    vic20lite::SetJoystick, vic20lite::SetKeyboard, vic20lite::RunFrame, vic20lite::Audio, vic20lite::LastFrame,
    vic20lite::SaveState, vic20lite::LoadState, vic20lite::Peek, vic20lite::Clock, vic20lite::kPicW,
    vic20lite::kPicH, {vic20lite::kScreenX, vic20lite::kScreenY, vic20lite::kScreenW, vic20lite::kScreenH},
    aa20view::Install, aa20view::Reset, aa20view::Render, vic20lite::Snapshot, vic20lite::Restore, vic20lite::SetQuiet,
    aa20view::Snapshot, aa20view::Restore, aa20view::Reconcile, aa20view::SetShipFrom, &kOpsVic20};
// Hellgate (VIC-20): vic20lite, its own view.
const Native kVic20Hellgate{
    vic20lite::SetNtsc, vic20lite::Load, [] { return vic20lite::Time().Fps(); }, vic20lite::AspectRatio(),
    vic20lite::SetJoystick, vic20lite::SetKeyboard, vic20lite::RunFrame, vic20lite::Audio, vic20lite::LastFrame,
    vic20lite::SaveState, vic20lite::LoadState, vic20lite::Peek, vic20lite::Clock, vic20lite::kPicW,
    // (its own screen: 25 x 30 characters at origin 10 / 24 on a PAL VIC-20 - the picture's (16, 4), 400 x 240)
    vic20lite::kPicH, {vic20lite::kScreenX - 16, vic20lite::kScreenY - 28, 25 * 16, 30 * 8},
    hg20view::Install, hg20view::Reset, hg20view::Render, vic20lite::Snapshot, vic20lite::Restore, vic20lite::SetQuiet,
    hg20view::Snapshot, hg20view::Restore, hg20view::Reconcile, hg20view::SetShipFrom, &kOpsVic20};
// Hellgate (C64): c64lite, the same view (hg_view.cpp).
const Native kC64Hellgate{
    c64lite::SetNtsc, [](const std::string& i, std::string* e) { return c64lite::Load(i, 0, e); },
    [] { return c64lite::Time().Fps(); }, 384.0 * 0.936 / 272.0,
    [](uint16_t b) { c64lite::SetJoystick(g_ver->joy_port, b); }, c64lite::SetKeyboard, c64lite::RunFrame,
    c64lite::Audio, c64lite::LastFrame, c64lite::SaveState, c64lite::LoadState, c64lite::Peek, c64lite::Clock,
    c64lite::kPicW, c64lite::kPicH, {c64lite::kScreenX, c64lite::kScreenY, 280, 200},   // (the game uses 35 columns: centred on them)
    hg64view::Install, hg64view::Reset, hg64view::Render, c64lite::Snapshot, c64lite::Restore, c64lite::SetQuiet,
    hg64view::Snapshot, hg64view::Restore, hg64view::Reconcile, hg64view::SetShipFrom, &kOpsC64};
// The other Atari 8-bit games: atarilite, the machine's picture (the playfield's 320 x 192 from its first text row).
const Native kA8Plain{
    atarilite::SetNtsc, atarilite::Load, [] { return atarilite::Time().Fps(); }, atarilite::AspectRatio(),
    [](uint16_t b) { atarilite::SetJoystick(g_ver->joy_port, b); }, atarilite::SetKeyboard, atarilite::RunFrame,
    atarilite::Audio, atarilite::LastFrame, atarilite::SaveState, atarilite::LoadState, atarilite::Peek,
    atarilite::Clock, atarilite::kPicW, atarilite::kPicH, {atarilite::kScreenX, 16, 320, 208},
    plaina8view::Install, plaina8view::Reset, plaina8view::Render, atarilite::Snapshot, atarilite::Restore,
    atarilite::SetQuiet, plaina8view::Snapshot, plaina8view::Restore, plaina8view::Reconcile, plaina8view::SetShipFrom,
    &kOpsAtari};
// The VIC-20 games on the shared cell view (cell_view.h): vic20lite, each its own view.
#define VIC20_CELLVIEW(name, ns) VIC20_CELLVIEW_BOX(name, ns, vic20lite::kScreenX, vic20lite::kScreenY, \
                                                    vic20lite::kScreenW, vic20lite::kScreenH)
#define VIC20_CELLVIEW_BOX(name, ns, bx, by, bw, bh)                                                                \
  const Native name{vic20lite::SetNtsc, vic20lite::Load, [] { return vic20lite::Time().Fps(); },                  \
                    vic20lite::AspectRatio(), vic20lite::SetJoystick, vic20lite::SetKeyboard, vic20lite::RunFrame,  \
                    vic20lite::Audio, vic20lite::LastFrame, vic20lite::SaveState, vic20lite::LoadState,             \
                    vic20lite::Peek, vic20lite::Clock, vic20lite::kPicW, vic20lite::kPicH,                          \
                    {bx, by, bw, bh},                                                                               \
                    ns::Install, ns::Reset, ns::Render, vic20lite::Snapshot, vic20lite::Restore, vic20lite::SetQuiet, \
                    ns::Snapshot, ns::Restore, ns::Reconcile, ns::SetShipFrom, &kOpsVic20};
VIC20_CELLVIEW(kVic20MetaLlamas, mll20view)
VIC20_CELLVIEW(kVic20Abductor, abd20view)
VIC20_CELLVIEW(kVic20Rox, rox20view)
VIC20_CELLVIEW(kVic20Ratman, rat20view)
VIC20_CELLVIEW(kVic20DeflexV, dfx20view)
VIC20_CELLVIEW(kVic20Blitzkrieg, blitz20view)
// (Traxx: 25 x 30 characters at origin 9 / 26 on a PAL VIC-20 - the picture's (8, 8), 400 x 240)
VIC20_CELLVIEW_BOX(kVic20Traxx, trx20view, vic20lite::kScreenX - 24, vic20lite::kScreenY - 24, 25 * 16, 30 * 8)
// A game's first native version (no renderer of its own yet): the machine's picture.
const Native kVic20Plain{
    vic20lite::SetNtsc, vic20lite::Load, [] { return vic20lite::Time().Fps(); }, vic20lite::AspectRatio(),
    vic20lite::SetJoystick, vic20lite::SetKeyboard, vic20lite::RunFrame, vic20lite::Audio, vic20lite::LastFrame,
    vic20lite::SaveState, vic20lite::LoadState, vic20lite::Peek, vic20lite::Clock, vic20lite::kPicW,
    vic20lite::kPicH, {vic20lite::kScreenX, vic20lite::kScreenY, vic20lite::kScreenW, vic20lite::kScreenH},
    plain20view::Install, plain20view::Reset, plain20view::Render, vic20lite::Snapshot, vic20lite::Restore,
    vic20lite::SetQuiet, plain20view::Snapshot, plain20view::Restore, plain20view::Reconcile, plain20view::SetShipFrom,
    &kOpsVic20};
// The Spectrum (zxlite): one timing (PAL), no NTSC; its pass clock is set by line (below), not by pc.
const Ops kOpsZx{[](uint16_t, int, bool, double) {}, [](uint16_t) {}, [] { return uint32_t(0); }, [] {}, zxlite::RamW,
                 0xFFFF, [](uint16_t, void (*)(uint32_t, uint32_t)) {}};
const Native kZxPlain{
    [](bool) {}, zxlite::Load, zxlite::Fps, zxlite::AspectRatio(), zxlite::SetJoystick, zxlite::SetKeyboard,
    zxlite::RunFrame, zxlite::Audio, zxlite::LastFrame, zxlite::SaveState, zxlite::LoadState, zxlite::Peek,
    zxlite::Clock, zxlite::kPicW, zxlite::kPicH,
    {zxlite::kScreenX, zxlite::kScreenY, zxlite::kScreenW, zxlite::kScreenH}, plainzxview::Install, plainzxview::Reset,
    plainzxview::Render, zxlite::Snapshot, zxlite::Restore, zxlite::SetQuiet, plainzxview::Snapshot,
    plainzxview::Restore, plainzxview::Reconcile, plainzxview::SetShipFrom, &kOpsZx};
#define ZX_CELLVIEW(name, ns)                                                                                \
  const Native name{[](bool) {}, zxlite::Load, zxlite::Fps, zxlite::AspectRatio(), zxlite::SetJoystick,          \
                    zxlite::SetKeyboard, zxlite::RunFrame, zxlite::Audio, zxlite::LastFrame, zxlite::SaveState,   \
                    zxlite::LoadState, zxlite::Peek, zxlite::Clock, zxlite::kPicW, zxlite::kPicH,                 \
                    {zxlite::kScreenX, zxlite::kScreenY, zxlite::kScreenW, zxlite::kScreenH}, ns::Install,        \
                    ns::Reset, ns::Render, zxlite::Snapshot, zxlite::Restore, zxlite::SetQuiet, ns::Snapshot,    \
                    ns::Restore, ns::Reconcile, ns::SetShipFrom, &kOpsZx};
ZX_CELLVIEW(kZxSuperDeflex, sdfxview)
ZX_CELLVIEW(kZxHeadbangers, hbhview)
const Native kC64Plain{
    c64lite::SetNtsc, [](const std::string& i, std::string* e) { return c64lite::Load(i, 0, e); },
    [] { return c64lite::Time().Fps(); }, 384.0 * 0.936 / 272.0,
    [](uint16_t b) { c64lite::SetJoystick(g_ver->joy_port, b); }, c64lite::SetKeyboard, c64lite::RunFrame,
    c64lite::Audio, c64lite::LastFrame, c64lite::SaveState, c64lite::LoadState, c64lite::Peek, c64lite::Clock,
    c64lite::kPicW, c64lite::kPicH, {c64lite::kScreenX, c64lite::kScreenY, 320, 200},
    plain64view::Install, plain64view::Reset, plain64view::Render, c64lite::Snapshot, c64lite::Restore,
    c64lite::SetQuiet, plain64view::Snapshot, plain64view::Restore, plain64view::Reconcile, plain64view::SetShipFrom,
    &kOpsC64};
const Native* g_m = nullptr;   // the native machine, else null (a libretro core)

// The Atari 8-bit: atarilite, Gridrunner's renderer.
const Native kA8Gridrunner{
    atarilite::SetNtsc, atarilite::Load, [] { return atarilite::Time().Fps(); }, atarilite::AspectRatio(),
    [](uint16_t b) { atarilite::SetJoystick(g_ver->joy_port, b); }, atarilite::SetKeyboard, atarilite::RunFrame,
    atarilite::Audio, atarilite::LastFrame, atarilite::SaveState, atarilite::LoadState, atarilite::Peek,
    atarilite::Clock, atarilite::kPicW, atarilite::kPicH, {atarilite::kScreenX, 24, 320, 176},
    gra8view::Install, gra8view::Reset, gra8view::Render, atarilite::Snapshot, atarilite::Restore,
    atarilite::SetQuiet, gra8view::Snapshot, gra8view::Restore, gra8view::Reconcile, gra8view::SetShipFrom,
    &kOpsAtari};

// Attack of the Mutant Camels (Atari 8-bit): atarilite, its smooth look (amca8_view: the frames' motion drawn at the
// display's rate).
const Native kA8Amc{
    atarilite::SetNtsc, atarilite::Load, [] { return atarilite::Time().Fps(); }, atarilite::AspectRatio(),
    [](uint16_t b) { atarilite::SetJoystick(g_ver->joy_port, b); }, atarilite::SetKeyboard, atarilite::RunFrame,
    atarilite::Audio, atarilite::LastFrame, atarilite::SaveState, atarilite::LoadState, atarilite::Peek,
    atarilite::Clock, atarilite::kPicW, atarilite::kPicH, {atarilite::kScreenX, 16, 320, 208},
    amca8view::Install, amca8view::Reset, amca8view::Render, atarilite::Snapshot, atarilite::Restore,
    atarilite::SetQuiet, amca8view::Snapshot, amca8view::Restore, amca8view::Reconcile, amca8view::SetShipFrom,
    &kOpsAtari};

// The native machine for a version: its system, with the game's renderer (the Gridrunner Collection's three as
// templates; a new game starts on the plain picture until it has its own).
const Native* MachineFor(const games8::Version& v) {
  const std::string game = v.game;
  switch (v.system) {
    case games8::System::Atari8:
      if (game == "amc") return &kA8Amc;
      return game == "gridrunner" ? &kA8Gridrunner : &kA8Plain;
    case games8::System::Spectrum:
      if (game == "super_deflex") return &kZxSuperDeflex;
      if (game == "headbangers_heaven") return &kZxHeadbangers;
      return &kZxPlain;
    case games8::System::C16: return game == "matrix" ? &kC16Matrix : &kC16Voidrunner;
    case games8::System::Vic20:
      if (game == "laser_zone") return &kVic20LaserZone;
      if (game == "andes_attack" || game == "defenda") return &kVic20AndesAttack;   // (Defenda: its earlier form, the
                                                                                     // same code and layout)
      if (game == "ratman") return &kVic20Ratman;
      if (game == "deflex_v") return &kVic20DeflexV;
      if (game == "blitzkrieg") return &kVic20Blitzkrieg;
      if (game == "hellgate") return &kVic20Hellgate;
      if (game == "gridrunner") return &kVic20;
      if (game == "matrix") return &kVic20Matrix;
      if (game == "metagalactic_llamas") return &kVic20MetaLlamas;
      if (game == "abductor") return &kVic20Abductor;
      if (game == "traxx") return &kVic20Traxx;
      if (game == "rox_iii") return &kVic20Rox;
      return &kVic20Plain;
    default:
      if (game == "laser_zone") return &kC64LaserZone;
      if (game == "amc") return &kC64Amc;
      if (game == "ancipital") return &kC64Ancipital;
      if (game == "rmc") return &kC64Rmc;
      if (game == "romc") return &kC64Romc;
      if (game == "sheep_in_space") return &kC64Sheep;
      if (game == "metagalactic_llamas") return &kC64MetaLlamas;
      if (game == "mama_llama") return &kC64MamaLlama;
      if (game == "batalyx") return &kC64Batalyx;
      if (game == "iridis_alpha") return &kC64IridisAlpha;
      if (game == "hover_bovver") return &kC64HoverBovver;
      if (game == "rox_64") return &kC64Rox64;
      if (game == "hellgate") return &kC64Hellgate;
      if (game == "gridrunner") return &kC64;
      if (game == "matrix") return &kC64Matrix;
      if (game == "voidrunner") return &kC64Voidrunner;
      return &kC64Plain;
  }
}
bool IsVic20() { return g_m && g_ver && g_ver->system == games8::System::Vic20; }
bool g_native = false;
std::string g_native_image;   // (Reset loads it again)
double Fps() { return g_native ? g_m->fps() : lr::Fps(); }
double SampleRate() { return g_native ? 48000.0 : lr::SampleRate(); }
double AspectRatio() { return g_native ? g_m->aspect : lr::AspectRatio(); }
void SetButtons(uint16_t b) {
  g_buttons = b;
  if (g_native) g_m->set_joystick(b); else lr::SetButtons(b);
}
// A second joystick (games8::SecondStick's games; C64 port 2 beside port 1): native c64lite or the core's port 1.
void SetButtons2(uint16_t b) {
  if (g_native) c64lite::SetJoystick(2, b); else lr::SetButtons2(b);
}
// Enhanced mode (setting enhanced, the menu's ENHANCED section): off = every addition of ours off - the original look
// and pace, the laser's slowdown, no run-ahead, the original ship control, no intro skip, the status line cycling,
// normal input lag, a plain 8-way stick. (The emulated versions: our controls as before.)
// The museum asks for the original's own pace (the tick's flags bit 6): 3D Labyrinth's view drawn line by line.
bool g_original_pace = false;
bool Enhanced() { return !g_ver || !g_ver->native || settings::Str("enhanced", "on") != "off"; }
bool LowLag() { return Enhanced() && settings::Str("input_lag", "low") != "normal"; }
// Direct ship control (games8::NativePilot, setting ship_control): the stick's speeds this frame (ReadPad), the
// digital directions (d-pad, scripted presses) full speed on top.
bool Piloted() {
  return g_native && (g_m == &kC64Voidrunner || g_m == &kC16Voidrunner) && games8::NativePilot(*g_ver) &&
         Enhanced() && settings::Str("ship_control", "direct") != "original";
}
float g_pilot_sx = 0, g_pilot_sy = 0;
// Skipping to the play (games8::SkipAllowed, setting skip_intros): fire let go while the main loop hasn't run for a
// while fast-forwards - the machine runs on, untouched, controls let go, its sound dropped - until it reaches the
// main loop (kSkipCap frames at most). Quiet frames (no SID: ~0.3 ms each), the SID's registers put back after;
// g_skip_ms of them a display frame (a fast-forward blur, not a stall; 0 = all at once - headless, deterministic).
constexpr int kSkipCap = 4000, kSkipOut = 10;
double g_skip_ms = 12;
// The start-up fast-forward (games8::BootSkip; skip_intros, Enhanced): from a load / restart, quiet frames at full speed
// (g_skip_ms of them a display frame) until the CPU reaches the game's address - kBootCap frames at most.
constexpr int kBootCap = 6000;
int g_boot_left = 0;
bool g_boot_fire = false;
uint16_t g_boot_line = 0;   // (a BASIC game's: the line its title waits on - games8::BootSkipLine)
bool BootDone() {
  if (g_boot_line) return c64lite::Ram()[0x3A] != 0xFF && (c64lite::Ram()[0x39] | c64lite::Ram()[0x3A] << 8) == g_boot_line;
  return c64lite::BootReached();
}
void StartBootSkip() {
  g_boot_left = 0;
  if (!g_native || !g_ver || g_ver->system != games8::System::C64 || !Enhanced() ||
      settings::Str("skip_intros", "on") == "off")
    return;
  const uint16_t pc = games8::BootSkip(*g_ver, &g_boot_fire);
  g_boot_line = games8::BootSkipLine(*g_ver);
  c64lite::SetBootPc(pc);
  if (pc || g_boot_line) g_boot_left = kBootCap;
}
int g_out_of_play = 0;      // frames since the main loop last ran
int g_skip_left = 0;        // > 0: skipping
bool g_fire_was = false;
int g_play_lives = -1;      // the lives byte in the last frame of play
bool CanSkip() {
  games8::SkipRule r;
  if (!g_native || !Enhanced() || IsVic20() || settings::Str("skip_intros", "on") == "off" ||
      !games8::Skip(*g_ver, &r))
    return false;
  const int lives = g_m->peek(r.lives);
  if (g_m->peek(r.level_end)) return true;
  return g_m->peek(r.busy) == 0 && lives != r.game_over && !(g_play_lives >= 0 && lives < g_play_lives);
}
// On the title (2026-12-04, owner: "an A press will start the loading animations rather than skipping them outright.
// Then another A press will skip them"): a press that starts the game only starts it - the intro plays - and the next
// press skips it. The title: from boot / a reset until the game first plays, and after a GAME OVER (the lives digit
// at its game-over value out of play: back to the title). (The digit at the boot title is no use: "5" on the C64,
// "0" on the C16.)
bool g_at_title = true;
bool g_press_from_title = false;   // this press began on the title
// Hover Bovver: Jim's mower-borrowing scene (s8743: called from j8672 - a new game / player's turn - at $8706, and
// after a caught mower at $98CD - deeper in the stack) and the "PLAYER ONE" banner's tune before it (s8236 from $8700,
// waiting for the tune's end). In it: its return address ($8708 / $98CF / $8702) in the live stack (above SP).
// Owner 2026-12-10: A (fire) skips it - the press begun in the scene, let go: the fast-forward to the lawn.
bool HbInScene() {
  if (g_m != &kC64HoverBovver) return false;   // (native only)
  for (int a = c64lite::Sp() + 1; a < 0xFF; ++a) {
    const uint8_t lo = g_m->peek(uint16_t(0x0100 + a)), hi = g_m->peek(uint16_t(0x0101 + a));
    if ((hi == 0x87 && (lo == 0x08 || lo == 0x02)) || (hi == 0x98 && lo == 0xCF)) return true;
  }
  return false;
}
void WatchSkip() {   // once a frame, before it runs: fire let go outside play starts a skip
  const bool fire = g_buttons >> lr::B & 1;
  static bool hb_press_in_scene = false;
  if (fire && !g_fire_was) hb_press_in_scene = g_out_of_play > 0 && HbInScene();
  if (g_fire_was && !fire && hb_press_in_scene && !g_skip_left && g_native && Enhanced() &&
      settings::Str("skip_intros", "on") != "off" && g_out_of_play > 0 && HbInScene()) {
    std::fprintf(stderr, "skip: Hover Bovver's mower scene, fast-forward to the lawn\n");
    g_skip_left = kSkipCap;
  }
  if (!fire) hb_press_in_scene = false;
  games8::SkipRule r;
  if (g_native && g_out_of_play > 0 && g_ver && games8::Skip(*g_ver, &r) && g_m->peek(r.lives) == r.game_over)
    g_at_title = true;
  if (fire && !g_fire_was) g_press_from_title = g_at_title;
  if (g_fire_was && !fire && !g_skip_left && g_out_of_play >= kSkipOut && !g_press_from_title && CanSkip()) {
    std::fprintf(stderr, "skip: fast-forward to the play (out of play %d frames)\n", g_out_of_play);
    g_skip_left = kSkipCap;
  }
  if (g_fire_was && !fire && g_press_from_title) {
    g_press_from_title = false;
    g_at_title = false;   // (the game has started: a press from here on skips its intro)
  }
  g_fire_was = fire;
}
// A BASIC game's scene A skips (games8::SceneSkipLines; Enhanced, skip_intros): a press while BASIC is in it starts
// a quiet fast-forward until it's out (kBootCap frames at most).
int g_scene_left = 0;
uint32_t g_pad_raw = 0;   // the pad's buttons this frame, before any key mapping (kPad* bits)
int BasicLineNow() {
  if (!g_m || !g_native || g_m->peek(0x3A) == 0xFF) return -1;
  return g_m->peek(0x39) | g_m->peek(0x3A) << 8;
}
bool InSkipScene() {
  uint16_t lo = 0, hi = 0;
  if (!g_native || !g_ver || !games8::SceneSkipLines(*g_ver, &lo, &hi)) return false;
  const int line = BasicLineNow();
  return line >= lo && line <= hi;
}
void WatchSceneSkip() {
  static bool was = false;
  const bool fire = (g_pad_raw & 1u) || (g_buttons >> lr::B & 1);   // (1u: kPadA, declared later)
  if (fire && !was && !g_scene_left && Enhanced() && settings::Str("skip_intros", "on") != "off" && InSkipScene()) {
    std::fprintf(stderr, "skip: the scene at line %d, fast-forward\n", BasicLineNow());
    g_scene_left = kBootCap;
  }
  was = fire;
}
void SetPilot() {
  if (g_m != &kC64Voidrunner && g_m != &kC16Voidrunner) return;
  const bool on = Piloted();
  const uint16_t b = g_buttons;
  auto bit = [&](int k) { return (b >> k & 1) ? 1.f : 0.f; };
  const float vx = std::clamp(g_pilot_sx + bit(lr::RIGHT) - bit(lr::LEFT), -1.f, 1.f);
  const float vy = std::clamp(g_pilot_sy + bit(lr::DOWN) - bit(lr::UP), -1.f, 1.f);
  if (g_m == &kC16Voidrunner) vr16view::SetPilot(on, on ? vx : 0, on ? vy : 0);
  else vr64view::SetPilot(on, on ? vx : 0, on ? vy : 0);
}
// The stick for the picture about to be drawn, and the lead (frames past the moment drawn): see vr16view::SetLive.
void SetLive(bool on, float vx, float vy, double lead) {
  if (g_m == &kC16Voidrunner) vr16view::SetLive(on && Piloted(), vx, vy, lead);
  else if (g_m == &kC64Voidrunner) vr64view::SetLive(on && Piloted(), vx, vy, lead);
}
// The lead for a display of refresh_hz (0: unknown - none): the refreshes between two frames show the moments the
// next frame's stick reading would have steered.
double LiveLead(double refresh_hz) { return refresh_hz > 0 ? std::max(0.0, 1.0 - Fps() / refresh_hz) : 0.0; }
// Run-ahead (native versions, setting run_ahead 0..5 frames): after the real frames, a copy of the machine runs that
// many more with the controls as they are now (no sound), and the picture is that copy's - what the game will show
// if the controls stay as they are, so a press shows up that much sooner (the smooth look's glide trails a step: this
// takes it back). The real machine is put back as it was, so the game, its sound, save states and memory reads are the
// real ones; the ahead copy is swapped in only to draw.
bool g_ahead_due = false;                         // real frames ran since the copy was made
bool g_have_ahead = false;
bool g_have_prev_ahead = false;   // g_ahead_view holds the last prediction's tracks
std::vector<uint8_t> g_real, g_real_view, g_ahead, g_ahead_view;
// The ship's own run-ahead (setting ship_ahead, 0..run_ahead; owner: 1): its tracks after that many ahead frames -
// the player's own moves guessed less far, so fewer steps shown and taken back (the rest still run_ahead).
std::vector<uint8_t> g_ship_view;
int g_ship_n = 0, g_ahead_n = 0;
// The run-ahead setting for this version: its own (games8::OwnRunAhead), else the shared run_ahead.
const char* RunAheadKey(int* def) {
  const char* key = "run_ahead";
  *def = 3;
  if (g_ver) games8::OwnRunAhead(*g_ver, &key, def);
  return key;
}
// Game speed (Enhanced, the even pace; per version, games8::NativeSpeed's default - owner 2026-12-04: Matrix C64 at
// 90%, "the enemies are hard to keep up with"): the pass clock's share stretched by 1 / speed - the whole game slower,
// evenly (out of the main loop - deaths, level intros - real time, as before).
std::string GameSpeedKey() { return std::string("game_speed_") + (g_ver ? g_ver->id : ""); }
double GameSpeed() {
  if (!g_ver || !Enhanced()) return 1.0;
  return std::clamp(settings::Num(GameSpeedKey().c_str(), games8::NativeSpeed(*g_ver)), 0.5, 1.0);
}
int AheadFrames() {
  if (!g_native || !Enhanced()) return 0;
  int def = 3;
  const char* key = RunAheadKey(&def);
  return int(std::clamp(settings::Num(key, double(def)), 0.0, 5.0));
}
// Background dots speed (setting dots_speed, Voidrunner C16): the IRQ's call to the dot effects (games8::
// NativeSlowable) keeps its step on a share of the frames - frame F when floor((F + 1) x share) > floor(F x share),
// F the machine's own frame count (so run-ahead's replays and loaded states decide alike); on the others it runs and
// what it wrote is put back (c16lite::SetUndoCall - its time spent as ever: the game's pace is its own).
double g_slow_share = 1.0;
void SlowFrameHook() {
  const double f = std::floor(c16lite::Clock() + 0.5);
  const bool keep = g_slow_share >= 1.0 || std::floor((f + 1) * g_slow_share) > std::floor(f * g_slow_share);
  c16lite::SetUndoFrame(!keep);
}

// The machine's RAM to write: the native machine's, or the core's system RAM (*n: its size; xvic's is the low 32K,
// mapped straight). nullptr: none (yet).
uint8_t* MachineRam(size_t* n) {
  *n = 0x10000;
  if (emu::g_native) return emu::g_m->ops && emu::g_m->ops->ram_w ? emu::g_m->ops->ram_w() : nullptr;
  uint8_t* ram = lr::SystemRam(n);
  return *n < 0x2000 ? nullptr : ram;
}

// The games' bug fixes (games8::BugFixes; setting bug_fixes: on / off - whatever Enhanced is): in the native
// machine's RAM or VICE's (the core's system RAM, 64K).
void ApplyBugFixes() {
  static const auto fixes = [] {
    auto f = games8::BugFixes(*g_ver);
    if (::UseNtsc()) {   // (a PAL game's NTSC fixes: Rox III's screen origin)
      const auto n = games8::NtscBugFixes(*g_ver);
      f.insert(f.end(), n.begin(), n.end());
    }
    return f;
  }();
  if (fixes.empty()) return;
  size_t n = 0;   // (Rox III's fixes are in xvic's low 32K)
  uint8_t* ram = MachineRam(&n);
  if (!ram) return;
  // (Ratman unpacks itself - SYS 4621 at line 239, an LZ unpacker copying back from what it has written: a fix made
  // mid-unpack is copied on into other lines. Only once its BASIC runs.)
  if (std::string(g_ver->game) == "ratman" && (ram[0x3A] == 0xFF || (ram[0x39] | ram[0x3A] << 8) == 239)) return;
  // (Rox 64's move lines of its BASIC: only while none of them can be running or be returned to - before its first line, at
  // the title's or the table's wait for a key.)
  if (std::string(g_ver->game) == "rox_64") {
    const int line = ram[0x39] | ram[0x3A] << 8;
    if (ram[0x3A] != 0xFF && line >= 100 && line != 20140 && line != 11550) return;
  }
  const bool on = settings::Str("bug_fixes", "on") != "off";
  for (const auto& f : fixes) {
    if (size_t(f.addr) + std::max(f.was.size(), f.fixed.size()) > n) continue;
    const auto& from = on ? f.was : f.fixed;
    const auto& to = on ? f.fixed : f.was;
    bool match = true;
    for (size_t k = 0; k < from.size() && match; ++k) match = ram[uint16_t(f.addr + k)] == from[k];
    if (match)
      for (size_t k = 0; k < to.size(); ++k) ram[uint16_t(f.addr + k)] = to[k];
  }
}

// games8::EnhancedPatches: the native machine's RAM while the smooth look is drawn (Enhanced, look = smooth: the view
// draws what the patch leaves out); put back otherwise.
bool Smooth();
void ApplyEnhancedPatches() {
  static const auto fixes = games8::EnhancedPatches(*g_ver);
  if (fixes.empty() || !emu::g_native || !emu::g_m->ops || !emu::g_m->ops->ram_w) return;
  uint8_t* ram = emu::g_m->ops->ram_w();
  if (!ram) return;
  // (Rox III's move lines of its BASIC: only at its title, before its first line or as a game starts.)
  if (std::string(g_ver->game) == "rox_iii") {
    const int line = ram[0x39] | ram[0x3A] << 8;
    if (ram[0x3A] != 0xFF && line > 100 && line != 9560 && (line < 10000 || line > 10030)) return;
  }
  const bool on = Smooth();
  for (const auto& f : fixes) {
    const auto& from = on ? f.was : f.fixed;
    const auto& to = on ? f.fixed : f.was;
    bool match = true;
    for (size_t k = 0; k < from.size() && match; ++k) match = ram[uint16_t(f.addr + k)] == from[k];
    if (match)
      for (size_t k = 0; k < to.size(); ++k) ram[uint16_t(f.addr + k)] = to[k];
  }
}

// games8::PadTexts: always (the words only).
void ApplyPadTexts() {
  static const auto fixes = games8::PadTexts(*g_ver);
  if (fixes.empty()) return;
  uint8_t* ram = nullptr;
  if (emu::g_native) {
    if (emu::g_m->ops && emu::g_m->ops->ram_w) ram = emu::g_m->ops->ram_w();
  } else {
    size_t n = 0;
    ram = lr::SystemRam(&n);
    if (n < 0x10000) ram = nullptr;
  }
  if (!ram) return;
  for (const auto& f : fixes) {
    bool match = true;
    for (size_t k = 0; k < f.was.size() && match; ++k) match = ram[uint16_t(f.addr + k)] == f.was[k];
    if (match)
      for (size_t k = 0; k < f.fixed.size(); ++k) ram[uint16_t(f.addr + k)] = f.fixed[k];
  }
}

// Setting music = off: the game's own music switch held off (games8::MusicSwitchOf); turned on again, set on once.
void ApplyMusicSwitch() {
  static games8::MusicSwitch sw;
  static const bool has = games8::MusicSwitchOf(*g_ver, &sw);
  static int was_off = -1;
  if (!has) return;
  const bool off = settings::Str("music", "on") == "off";
  if (!off && was_off != 1) { was_off = 0; return; }   // (on, and never off: the game's own, its M key)
  uint8_t* ram = nullptr;
  if (emu::g_native) {
    if (emu::g_m->ops && emu::g_m->ops->ram_w) ram = emu::g_m->ops->ram_w();
  } else {
    size_t n = 0;
    ram = lr::SystemRam(&n);
    if (n < 0x10000) ram = nullptr;
  }
  if (!ram) return;
  for (size_t k = 0; k < sw.check.size(); ++k)
    if (ram[uint16_t(sw.check_at + k)] != sw.check[k]) return;   // (not in memory yet)
  ram[sw.flag] = off ? sw.off : sw.on;
  was_off = off ? 1 : 0;
}

// games8::BasicStart (Rox III VIC-20's POKE44,36:RUN): start-of-BASIC moved once the program is in; RUN typed if
// autostart's RUN had already run the old start (straight back to READY: CURLIN's high byte $3A = $FF, direct mode).
void ApplyBasicStart() {
  static games8::BasicStartRule rule;
  static const bool has = g_ver && games8::BasicStart(*g_ver, &rule);
  static int64_t run_at = -1;
  if (!has) return;
  uint8_t* ram = nullptr;   // (VICE's xvic shows 32K - enough: zero page to $2405)
  if (emu::g_native) {
    if (g_m->ops && g_m->ops->ram_w) ram = g_m->ops->ram_w();
  } else {
    size_t n = 0;
    ram = lr::SystemRam(&n);
    if (n < size_t(rule.at) + rule.check.size()) ram = nullptr;
  }
  if (!ram) return;
  bool there = true;
  for (size_t k = 0; k < rule.check.size() && there; ++k) there = ram[uint16_t(rule.at + k)] == rule.check[k];
  if (there && (ram[0x2B] | ram[0x2C] << 8) != rule.at) {
    ram[0x2B] = uint8_t(rule.at), ram[0x2C] = uint8_t(rule.at >> 8);
    run_at = g_frame_now + 30;   // (autostart's own RUN may still be to come)
  }
  if (run_at >= 0 && g_frame_now >= run_at) {
    run_at = -1;
    if (ram[0x3A] == 0xFF && ram[0xC6] == 0) {
      static const uint8_t kRun[] = {'R', 'U', 'N', 0x0D};
      for (size_t k = 0; k < sizeof kRun; ++k) ram[0x0277 + k] = kRun[k];
      ram[0xC6] = uint8_t(sizeof kRun);
    }
  }
}

void RunFrame() {
  if (g_ver && g_native && std::string(g_ver->game) == "iridis_alpha")
    iaview::SetEnergyWarning(settings::Str("ia_energy_warning", "on") != "off");
  ApplyCartFixes();
  ApplyMusicSwitch();
  ApplyBasicStart();
  ApplyBugFixes();
  ApplyEnhancedPatches();
  ApplyPadTexts();
  HbOptionsText();
  SisOptionsText();
  MllTitleText();
  Mll20TitleText();
  TraxxOptionsText();
  AmcA8TitleText();
  HbA8OptionsText();
  BxTexts();
  MllNameText();
  MamaTitleArrow();
  LzTitleArrow();
  if (g_native) {   // (the settings may change in the menu)
    games8::SlowRule slow{};
    if (games8::NativeSlowable(*g_ver, &slow)) {
      static bool set = false;
      if (!set) c16lite::SetUndoCall(slow.call, slow.ret, slow.ranges, slow.n), set = true;
      g_slow_share = Enhanced() ? std::clamp(settings::Num("dots_speed", 0.3), 0.1, 1.0) : 1.0;
      c16lite::SetFrameHook(SlowFrameHook);
    }
    uint16_t pc = 0;
    int cycles = 0;
    bool follow = false;
    uint16_t exit = 0;
    const bool even = Enhanced() && settings::Str("pace", "even") != "original" &&
                      games8::NativePassClock(*g_ver, &pc, &cycles, &follow, &exit);
    // (the even pace always keeps the laser's redraw free: a pass that long would leave the clock)
    const uint16_t free_pc = !even && (!Enhanced() || settings::Str("laser_slowdown", "removed") == "original")
                                 ? 0 : games8::NativeFreeRoutine(*g_ver);
    g_m->ops->set_pass_clock(even ? pc : 0, cycles, follow, 1.0 / GameSpeed());
    if (IsVic20()) {   // (a BASIC game's pass clock: its line)
      uint16_t line = 0;
      int line_cycles = 0;
      const bool by_line = Enhanced() && settings::Str("pace", "even") != "original" &&
                           games8::NativePassLine(*g_ver, &line, &line_cycles);
      vic20lite::SetPassLine(by_line ? line : 0, line_cycles, 1.0 / GameSpeed());
      vic20lite::SetPassStretch(by_line && std::string(g_ver->game) == "deflex_v" ? dfx20view_PassStretch : nullptr);
      // 3D Labyrinth (owner 2026-12-14: "massively speed up draw speed so it's instant ... a persistent space rather
      // than drawn in"): its view (lines 2-26, 28-78: the walls, the far wall, the graffiti, a turn's clear) and the
      // maze's making (85-98) in no machine time - each view shows whole, at once; the map (99-106, its delays the
      // game's "maps take up time!") and the waits for keys as they were.
      static const std::vector<std::pair<uint16_t, uint16_t>> kLabFree{{2, 26}, {28, 78}, {85, 98}}, kNone;
      vic20lite::SetFreeLines(Enhanced() && !g_original_pace && std::string(g_ver->game) == "3d_labyrinth" ? kLabFree : kNone);
    }
    if (g_m && g_ver && g_ver->system == games8::System::C64) {   // (a BASIC game's pass clock: its line - Rox 64)
      uint16_t line = 0;
      int line_cycles = 0;
      const bool by_line = Enhanced() && settings::Str("pace", "even") != "original" &&
                           games8::NativePassLine(*g_ver, &line, &line_cycles);
      c64lite::SetPassLine(by_line ? line : 0, line_cycles, 1.0 / GameSpeed());
    }
    if (g_m && g_ver && g_ver->system == games8::System::Spectrum) {   // (the Spectrum's BASIC games: their line)
      uint16_t line = 0;
      int line_t = 0;
      const bool by_line = Enhanced() && settings::Str("pace", "even") != "original" &&
                           games8::NativePassLine(*g_ver, &line, &line_t);
      zxlite::SetPassLine(by_line ? line : 0, line_t, 1.0 / GameSpeed());
    }
    if (g_m->ops->set_pass_irq_free) g_m->ops->set_pass_irq_free(even && games8::NativePassIrqFree(*g_ver));
    if (g_m->ops->set_pass_exit) g_m->ops->set_pass_exit(even ? exit : 0);
    g_m->ops->set_free_routine(free_pc);
  }
  if (g_native && g_boot_left > 0) {   // the start-up fast-forward
    const uint64_t t0 = SDL_GetTicksNS();
    g_m->set_joystick(g_boot_fire ? uint16_t(1u << lr::B) : uint16_t(0));
    g_m->set_quiet(true);
    while (g_boot_left > 0 && !BootDone()) {
      --g_boot_left;
      g_m->run_frame();
      if (g_skip_ms > 0 && double(SDL_GetTicksNS() - t0) / 1e6 >= g_skip_ms) break;
    }
    g_m->set_quiet(false);
    g_m->ops->sync_sound();
    g_m->set_joystick(g_buttons);
    if (BootDone() || g_boot_left <= 0) {
      std::fprintf(stderr, "boot: fast-forwarded to $%04X / line %d (%s)\n", games8::BootSkip(*g_ver, &g_boot_fire),
                   g_boot_line, BootDone() ? "reached" : "gave up");
      g_boot_left = 0;
      c64lite::SetBootPc(0);
      g_m->view_reset();
    }
  }
  if (g_native) {
    SetPilot();
    WatchSkip();
    WatchSceneSkip();
    const uint32_t passes = g_m->ops->sync_count();
    g_m->run_frame();
    g_ahead_due = true;
    if (g_scene_left > 0) {   // a BASIC scene's fast-forward (games8::SceneSkipLines): quiet, until it's over
      const uint64_t t0 = SDL_GetTicksNS();
      g_m->set_quiet(true);
      for (; g_scene_left > 0 && InSkipScene(); --g_scene_left) {
        g_m->run_frame();
        if (g_skip_ms > 0 && double(SDL_GetTicksNS() - t0) / 1e6 >= g_skip_ms) break;
      }
      g_m->set_quiet(false);
      g_m->ops->sync_sound();
      if (!InSkipScene()) {
        std::fprintf(stderr, "skip: the scene's over (line %d)\n", BasicLineNow());
        g_scene_left = 0;
        g_m->view_reset();
      }
    }
    bool played = g_m->ops->sync_count() != passes;
    if (g_skip_left > 0 && !played) {   // fast-forward (the frame above ran as usual)
      const uint64_t t0 = SDL_GetTicksNS();
      g_m->set_joystick(0);
      g_m->set_quiet(true);
      for (; g_skip_left > 0 && !played; --g_skip_left) {
        const uint32_t before = g_m->ops->sync_count();
        g_m->run_frame();
        played = g_m->ops->sync_count() != before;
        if (g_skip_ms > 0 && double(SDL_GetTicksNS() - t0) / 1e6 >= g_skip_ms) break;
      }
      g_m->set_quiet(false);
      g_m->ops->sync_sound();
      g_m->set_joystick(g_buttons);
      if (played) g_m->view_reset();   // (no glides from where things were before the jump)
      if (played) std::fprintf(stderr, "skip: in play (%d frames skipped)\n", kSkipCap - g_skip_left);
    }
    if (played) g_skip_left = 0, g_at_title = false;
    g_out_of_play = played ? 0 : g_out_of_play + 1;
    games8::SkipRule r;
    if (played && games8::Skip(*g_ver, &r)) g_play_lives = g_m->peek(r.lives);
  } else {
    lr::RunFrame();
  }
}
void MakeAhead() {
  g_ahead_due = false;
  const int n = AheadFrames();
  g_have_ahead = n > 0;
  if (!g_have_ahead) { g_have_prev_ahead = false; return; }
  g_m->snapshot(g_real);
  g_m->view_snapshot(g_real_view);
  g_m->set_quiet(true);
  g_ahead_n = n;
  // (a piloted ship is drawn from the real frames: it answers the stick at once, a guess would only be taken back)
  g_ship_n = Piloted() ? 0 : std::clamp(int(settings::Num("ship_ahead", 1)), 0, n);
  if (g_ship_n == 0) g_ship_view = g_real_view;
  CtrlSave();
  for (int k = 0; k < n; ++k) {
    g_m->set_joystick(CtrlAheadButtons());
    g_m->run_frame();
    if (k + 1 == g_ship_n) g_m->view_snapshot(g_ship_view);
  }
  CtrlRestore();
  g_m->set_quiet(false);
  g_m->snapshot(g_ahead);
  // the prediction may have changed (the controls did): ease from the last one instead of jumping
  if (g_have_prev_ahead) g_m->view_reconcile(g_ahead_view);
  g_m->view_snapshot(g_ahead_view);
  g_have_prev_ahead = true;
  g_m->restore(g_real);
  g_m->view_restore(g_real_view);
}
std::vector<int16_t>& Audio() { return g_native ? g_m->audio() : lr::Audio(); }
const lr::Frame& LastFrame() { return g_native ? g_m->last_frame() : lr::LastFrame(); }
bool SaveState(std::vector<uint8_t>& o) { return g_native ? g_m->save(o) : lr::SaveState(o); }
bool LoadState(const std::vector<uint8_t>& i) {
  if (!g_native) return lr::LoadState(i);
  g_ahead_due = true;
  g_skip_left = 0;
  g_play_lives = -1;
  g_at_title = false;   // (a state is mostly of play; one of the title: its first press skips, as before)
  g_press_from_title = false;
  g_m->view_reset();
  g_have_prev_ahead = false;
  return g_m->load_state(i);
}
void Reset() {
  std::string err;
  if (g_native) {
    g_skip_left = 0;
    g_play_lives = -1;
    g_at_title = true;
    g_press_from_title = false;
    g_m->view_reset();
    g_have_prev_ahead = false;
    g_m->load(g_native_image, &err);
    StartBootSkip();
    g_ahead_due = true;
  } else {
    lr::Reset();
  }
}
// The picture to show `alpha` (0..1) of the way through the last frame run: native with the smooth look, the
// enhanced renderer's (gr64_view / gr20_view); else the frame as it ended.
bool Smooth() { return g_native && Enhanced() && settings::Str("look", "smooth") != "original"; }
const lr::Frame& Picture(double alpha) {
  if (g_native) {   // (the menu may change it)
    const char* motion = nullptr;
    const char* motion_def = "steps";
    games8::ShipMotion(*g_ver, &motion, &motion_def);
    const bool steps = motion && settings::Str(motion, motion_def) != "smooth";
    droids::g_as_drawn = Smooth() && settings::Str("hits_as_drawn", "on") != "off";   // (only where things are drawn so)
    amca8view::SetEveryTap(emu::Enhanced());
    gr64view::SetShipSteps(steps);
    gr20view::SetShipSteps(steps);
    lz20view::SetShipSteps(steps);
    hg20view::SetShipSteps(steps);
    mxview::SetShipSteps(steps);
    gra8view::SetShipSteps(steps);
    cellview::SetShipSteps(steps);
    atarilite::SetSteadyText(!Enhanced() || settings::Str("text_colour", "steady") == "cycling" ? -1 : 0x0C);
  }
  if (g_native && g_ahead_due) MakeAhead();
  if (!g_native || !g_have_ahead) {
    if (!Smooth()) return LastFrame();
    static lr::Frame view;
    g_m->view_render(view, g_m->clock() - 1.0 + std::clamp(alpha, 0.0, 1.0));
    return view;
  }
  // the ahead copy's picture: its last frame as it ended, or the smooth look drawn from it
  static lr::Frame ahead;
  g_m->restore(g_ahead);
  g_m->view_restore(g_ahead_view);
  if (g_ship_n < g_ahead_n) g_m->view_ship_from(&g_ship_view, double(g_ahead_n - g_ship_n));
  if (Smooth()) g_m->view_render(ahead, g_m->clock() - 1.0 + std::clamp(alpha, 0.0, 1.0));
  else ahead = LastFrame();
  g_m->view_ship_from(nullptr, 0);
  g_m->restore(g_real);
  g_m->view_restore(g_real_view);
  return ahead;
}
void Unload() { if (!g_native) lr::Unload(); }
using PeekFn = unsigned char (*)(unsigned short);
PeekFn FusePeek() { return reinterpret_cast<PeekFn>(lr::CoreProc("llama_fuse_peek")); }
// the game's memory: native, Fuse's peek (our patch), else the core's system RAM (VICE: the 64K, xvic the low 32K)
bool CanPeek() {
  size_t n = 0;
  return g_native || FusePeek() != nullptr || (lr::SystemRam(&n) && n >= 0x2000);   // (xvic: 32K)
}
uint8_t Peek(uint16_t a) {
  if (g_native) return g_m->peek(a);
  static PeekFn f = FusePeek();
  if (f) return f(a);
  size_t n = 0;
  uint8_t* ram = lr::SystemRam(&n);
  return ram && a < n ? ram[a] : 0;
}
}  // namespace emu

// --- input ---------------------------------------------------------------------------------------------------------

enum Fn { kNone, kFire, kStartKey, kFnCount };

void InstallControls() {
  //                                             a      b      x      y      lb     rb     lt     rt     start      ls     rs
  const int defaults[controls::kButtonCount] = {kFire, kFire, kFire, kNone, kNone, kFire, kNone, kFire, kStartKey, kNone, kNone};
  controls::Setup({{"fire", "Fire"}, {"start", "Start key (F1 / F2 / Space)"}}, defaults);
}

// Scripted presses / keys (tests).
struct Timed { int frame; int what; int len; };
std::vector<Timed> g_presses, g_keys, g_fns;   // what: lr::Btn / RETROK id / controls function (--fn: the pad's path)
std::vector<Timed> g_padbtns;                  // --padbtn (tests): a pad button held (what: its index, a b x y ...)
int g_frame_now = 0;

unsigned RetroKByName(const std::string& n) {
  if (n.size() == 1 && ((n[0] >= 'a' && n[0] <= 'z') || (n[0] >= '0' && n[0] <= '9'))) return unsigned(n[0]);
  if (n.size() >= 2 && n[0] == 'f') { const int k = std::atoi(n.c_str() + 1); if (k >= 1 && k <= 12) return RETROK_F1 + k - 1; }
  if (n == "space") return RETROK_SPACE;
  if (n == "return") return RETROK_RETURN;
  if (n == "escape") return RETROK_ESCAPE;
  if (n == "lshift") return RETROK_LSHIFT;
  if (n == " ") return RETROK_SPACE;
  return 0;
}

// The game's start key: the C64 / C16 Llamasoft games start on F1 or fire; the Atari on START (F4 in the Atari800
// core - F2 is OPTION there, F3 SELECT: libretro/platform.c; F2 in our atarilite, src/native/atarilite.cpp);
// held while the pad's Start function is.
bool g_start_held = false;
// Defenda's BASIC opening ("DEFENDA IS NOW LOADING" and the points, then WAIT 198,1: any key - not fire - goes on to
// its machine code's title, which starts on fire).
bool DefendaLoadingShown() {
  if (!emu::CanPeek()) return false;
  static const uint8_t kWord[] = {12, 15, 1, 4, 9, 14, 7};   // "LOADING" in screen codes
  for (int c = 0; c + 7 <= 22 * 23; ++c) {
    int k = 0;
    while (k < 7 && emu::Peek(uint16_t(0x1000 + c + k)) == kWord[k]) ++k;
    if (k == 7) return true;
  }
  return false;
}
unsigned StartKey() {
  if (!g_ver) return RETROK_F1;
  if (std::string(g_ver->game) == "super_deflex") return RETROK_RETURN;   // (its title: "OR ELSE PRESS ENTER")
  if (std::string(g_ver->game) == "headbangers_heaven") return RETROK_b;   // ("PRESS B TO BEGIN")
  if (g_ver->system == games8::System::Spectrum) return RETROK_SPACE;
  const bool c64 = g_ver->system == games8::System::C64;
  if (c64 && std::string(g_ver->game) == "hover_bovver") return RETROK_F7;   // (its options screen: F7 starts the lawn)
  if (c64 && std::string(g_ver->game) == "metagalactic_llamas") return RETROK_F5;   // (its title: F5 one player; F1 the level)
  if (std::string(g_ver->game) == "metagalactic_llamas") return RETROK_F7;   // (VIC-20: "F1:LEVEL 00  F7:BEGIN")
  if (std::string(g_ver->game) == "rox_iii") return RETROK_RETURN;   // (its title: "PRESS 'RETURN'")
  // (the coverdisc games, 2026-12-14: Ratman's title "'P' TO START PLAYING", 3D Labyrinth's "PRESS B", Rox 64's
  // "PRESS S TO START GAME!", Deflex V's "PRESS A KEY"; Defenda starts on fire - ReadPad - its F1 steps the level)
  if (std::string(g_ver->game) == "ratman") return RETROK_p;
  if (std::string(g_ver->game) == "3d_labyrinth") return RETROK_b;
  if (std::string(g_ver->game) == "rox_64") return RETROK_s;
  if (std::string(g_ver->game) == "deflex_v") return RETROK_SPACE;
  if (std::string(g_ver->game) == "blitzkrieg") return RETROK_RETURN;   // (game over: "PRESS RETURN TO PLAY AGAIN")
  if (std::string(g_ver->game) == "defenda") return DefendaLoadingShown() ? RETROK_SPACE : RETROK_UNKNOWN;
  if (std::string(g_ver->game) == "sheep_in_space") return RETROK_F7;   // (the attract screens start on F1 / F7 / Space, but F1 on the options screen is the players)
  if (g_ver->system == games8::System::Atari8) return emu::g_native ? RETROK_F2 : RETROK_F4;
  return RETROK_F1;
}

// retro key -> SDL scancode for the keyboard pass-through.
SDL_Scancode ScancodeOf(unsigned k) {
  if (k >= RETROK_F1 && k <= RETROK_F12) return SDL_Scancode(SDL_SCANCODE_F1 + (k - RETROK_F1));
  switch (k) {
    case RETROK_UP: return SDL_SCANCODE_UP;
    case RETROK_DOWN: return SDL_SCANCODE_DOWN;
    case RETROK_LEFT: return SDL_SCANCODE_LEFT;
    case RETROK_RIGHT: return SDL_SCANCODE_RIGHT;
    case RETROK_LSHIFT: return SDL_SCANCODE_LSHIFT;
    case RETROK_RSHIFT: return SDL_SCANCODE_RSHIFT;
    case RETROK_LCTRL: return SDL_SCANCODE_LCTRL;
    case RETROK_RCTRL: return SDL_SCANCODE_RCTRL;
    case RETROK_LALT: return SDL_SCANCODE_LALT;
    case RETROK_BACKSPACE: return SDL_SCANCODE_BACKSPACE;
    case RETROK_TAB: return SDL_SCANCODE_TAB;
    case RETROK_HOME: return SDL_SCANCODE_HOME;
    case RETROK_DELETE: return SDL_SCANCODE_DELETE;
    case RETROK_ESCAPE: return SDL_SCANCODE_UNKNOWN;   // Esc opens our menu
    default: break;
  }
  if (k < 128) return SDL_GetScancodeFromKey(SDL_Keycode(k), nullptr);
  return SDL_SCANCODE_UNKNOWN;
}

bool g_window_keys = false;   // the real keyboard counts (not headless, menu closed)
unsigned g_pad_key = 0;   // (a key a pad button is typing on a game's screen - PadKeyPresses)
unsigned g_pick_key = 0;  // (Mama Llama's map: F3 / F5 typed after a direct plant's slides - MamaPickStep)
unsigned g_switch_key = 0;   // (Batalyx: the sub-game key the switcher is typing - BxSwitch)
bool KeyHeld(unsigned k) {
  for (auto& t : g_keys)
    if (t.what == int(k) && g_frame_now >= t.frame && g_frame_now < t.frame + t.len) return true;
  if (g_start_held && k == StartKey()) return true;
  if (g_pad_key && k == g_pad_key) return true;
  if (g_pick_key && k == g_pick_key) return true;
  if (g_switch_key && k == g_switch_key) return true;
  if (!g_window_keys) return false;
  const SDL_Scancode sc = ScancodeOf(k);
  if (sc == SDL_SCANCODE_UNKNOWN) return false;
  return SDL_GetKeyboardState(nullptr)[sc];
}

// The stick on a digital joystick (stick.h): the response curve, then each axis held in pulses for its share of the
// time - a light push moves slowly, a nudge one step, a full push holds the direction. Once a frame (ReadPad).
struct ScriptedStick { int frame, len; float x, y; };
std::vector<ScriptedStick> g_sticks;   // --stick (tests)
std::vector<ScriptedStick> g_rsticks;  // --rstick (tests: the right stick)
struct ScriptedDpad { int frame, len, dx, dy; };
std::vector<ScriptedDpad> g_dpads;     // --dpad (tests: the pad's d-pad, through the controller)
// Grid games (games8::PlayerPos known): stick::GridStick - light push precise (a flick = a cell), hard push fast
// 8-way, the d-pad's press a cell. Its input and last output are kept for run-ahead.
stick::GridStick g_grid, g_grid_saved;
struct GridInput { float x = 0, y = 0; int pad_dx = 0, pad_dy = 0; } g_grid_in;
uint16_t g_grid_out = 0;     // the directions it gave this frame
bool UseGrid() {
  uint16_t ax = 0, ay = 0;
  return emu::Enhanced() && games8::PlayerPos(*g_ver, &ax, &ay) && emu::CanPeek();
}
uint16_t GridDirections() {
  uint16_t ax = 0, ay = 0;
  games8::PlayerPos(*g_ver, &ax, &ay);
  stick::GridStick::Config c;
  c.deadzone = float(std::clamp(settings::Num("stick_inner", 0.24), 0.02, 0.6));
  c.fast = float(std::clamp(settings::Num("stick_fast", 0.8), double(c.deadzone) + 0.05, 0.98));
  c.power = float(std::clamp(settings::Num("stick_curve", 3.0), 1.0, 5.0));
  int dx = 0, dy = 0;
  g_grid.Update(c, g_grid_in.x, g_grid_in.y, g_grid_in.pad_dx, g_grid_in.pad_dy, emu::Peek(ax), emu::Peek(ay), &dx, &dy);
  uint16_t b = 0;
  if (dx) b |= 1u << (dx < 0 ? lr::LEFT : lr::RIGHT);
  if (dy) b |= 1u << (dy < 0 ? lr::UP : lr::DOWN);
  return b;
}
// games8::TapScreen (a name entry): a push or d-pad press is a 1-frame tap - one letter / one place - along its
// main axis only; held, it taps again after kTapDelay frames, then every kTapRepeat (past the game's 8-frame letter
// scroll, so no tap falls inside it and is lost). Plain data, kept for run-ahead with the grid stick.
struct Tapper {
  int dx = 0, dy = 0, wait = 0;
  uint16_t Update(float x, float y, int pad_dx, int pad_dy, float deadzone) {
    int nx = pad_dx, ny = pad_dy;
    if (!nx && !ny && x * x + y * y > deadzone * deadzone) {
      if (std::fabs(x) >= std::fabs(y)) nx = x < 0 ? -1 : 1;
      else ny = y < 0 ? -1 : 1;
    }
    if (nx && ny) ny = 0;   // (the d-pad's diagonal: across)
    bool tap = false;
    if (nx != dx || ny != dy) {
      dx = nx, dy = ny;
      tap = nx || ny;
      wait = kTapDelay;
    } else if ((nx || ny) && --wait <= 0) {
      tap = true;
      wait = kTapRepeat;
    }
    uint16_t b = 0;
    if (tap && dx) b |= 1u << (dx < 0 ? lr::LEFT : lr::RIGHT);
    if (tap && dy) b |= 1u << (dy < 0 ? lr::UP : lr::DOWN);
    return b;
  }
  static constexpr int kTapDelay = 20, kTapRepeat = 10;
};
Tapper g_tap, g_tap_saved;
bool UseTaps() { return emu::CanPeek() && games8::TapScreen(*g_ver, emu::Peek); }
uint16_t TapDirections() {
  const float dz = float(std::clamp(settings::Num("stick_inner", 0.24), 0.02, 0.6));
  return g_tap.Update(g_grid_in.x, g_grid_in.y, g_grid_in.pad_dx, g_grid_in.pad_dy, dz);
}
// Mama Llama's map stick (MamaMapStick, below): a push = a 2-frame pulse, held: repeats after 14 frames, every 6.
constexpr uint16_t kStickDirs = (1u << lr::UP) | (1u << lr::DOWN) | (1u << lr::LEFT) | (1u << lr::RIGHT);
struct MapStick { int last = 0, held = 0; } g_mms, g_mms_saved;
bool g_mms_on = false;   // (on the map this frame)
int g_mms_dir = -1;      // (this frame's direction: lr::UP ... or -1)
uint16_t MamaMapPulse(int d) {
  if (d < 0) { g_mms = MapStick{}; return 0; }
  if (d + 1 != g_mms.last) g_mms.last = d + 1, g_mms.held = 0;
  constexpr int kPulse = 2, kFirst = 14, kEvery = 6;
  const int h = g_mms.held++;
  return (h < kPulse || (h >= kFirst && (h - kFirst) % kEvery < kPulse)) ? uint16_t(1u << d) : 0;
}
// Batalyx's Syncro II cursor (owner 2026-12-13: "very fast ... add some clickiness"): sA405 reads $DC00 once every 3
// ticks and moves the brackets a square per direction held (16-17 squares a second held). Without fire: a push is a
// 3-frame pulse - exactly one of the game's reads, one square; held, it repeats after kFirst frames (0.3 s), then every
// kEvery (5.6 squares a second). With fire (the square's spin: sA48F reads stick + fire) the stick goes through as it
// is; after fire, the stick must come back to rest before the cursor moves again (no stray step at the end of a spin).
struct SyncroStick { uint16_t last = 0; int held = 0; bool wait_rest = false; } g_sync, g_sync_saved;
bool g_sync_on = false;     // (in Syncro II this frame)
uint16_t g_sync_dirs = 0;   // (this frame's directions, before the pulse)
bool g_sync_fire = false;
uint16_t SyncroPulse(uint16_t dirs, bool fire) {
  if (fire) {
    g_sync.wait_rest = dirs != 0;
    g_sync.last = dirs;
    g_sync.held = 0;
    return dirs;
  }
  if (!dirs) { g_sync = SyncroStick{}; return 0; }
  if (g_sync.wait_rest) return 0;
  if (dirs != g_sync.last) g_sync.last = dirs, g_sync.held = 0;
  constexpr int kPulse = 3, kFirst = 15, kEvery = 9;   // (multiples of the game's 3-frame read)
  const int h = g_sync.held++;
  return (h < kPulse || (h >= kFirst && (h - kFirst) % kEvery < kPulse)) ? dirs : 0;
}
uint16_t Scripted(int f);
uint16_t SyncroCursor(uint16_t b) {
  // (and Jeff's Syncro II demo, owner 2026-12-14: the same cursor code - s0B7E reads $DC00 every 3 ticks, fire the
  // spin - so the same clicks)
  const std::string game = g_ver->game;
  g_sync_on = emu::Enhanced() && emu::CanPeek() &&
              ((game == "batalyx" && emu::Peek(0x40D9) == 4) || game == "syncro_ii");
  if (!g_sync_on) { g_sync = SyncroStick{}; return b; }
  g_sync_dirs = uint16_t(b & kStickDirs);
  g_sync_fire = ((b | Scripted(g_frame_now)) >> lr::B & 1) != 0;   // (tests' --press joins the buttons later)
  return uint16_t((b & ~kStickDirs) | SyncroPulse(g_sync_dirs, g_sync_fire));
}
void CtrlSave() { g_grid_saved = g_grid; g_tap_saved = g_tap; g_mms_saved = g_mms; g_sync_saved = g_sync; }
void CtrlRestore() { g_grid = g_grid_saved; g_tap = g_tap_saved; g_mms = g_mms_saved; g_sync = g_sync_saved; }
bool MamaPickBusy();
uint16_t CtrlAheadButtons() {
  if (MamaPickBusy()) return uint16_t(g_buttons & ~(kStickDirs | 1u << lr::B));   // (the slides: the real frames')
  if (g_mms_on) return uint16_t((g_buttons & ~kStickDirs) | MamaMapPulse(g_mms_dir));
  if (g_sync_on) return uint16_t((g_buttons & ~kStickDirs) | SyncroPulse(g_sync_dirs, g_sync_fire));
  if (!UseGrid()) return g_buttons;
  return uint16_t((g_buttons & ~g_grid_out) | (UseTaps() ? TapDirections() : GridDirections()));
}

uint16_t StickDirections(float x, float y) {
  static stick::Pulse px, py;
  stick::Curve c;
  c.deadzone = float(std::clamp(settings::Num("stick_inner", 0.24), 0.02, 0.6));
  c.power = float(std::clamp(settings::Num("stick_curve", 3.0), 1.0, 5.0));
  float sx = 0, sy = 0;
  stick::Speeds(x, y, c, &sx, &sy);
  const int len = games8::StickPulse(*g_ver);
  int cap = len;
  // where the player's position is known: a pulse lasts until the game has moved on that axis (one pulse = one step)
  uint16_t ax = 0, ay = 0;
  static int start_x = -1, start_y = -1;
  if (games8::PlayerPos(*g_ver, &ax, &ay) && emu::CanPeek()) {
    const int nx = emu::Peek(ax), ny = emu::Peek(ay);
    if (px.Active() && start_x >= 0 && nx != start_x) px.Moved();
    if (py.Active() && start_y >= 0 && ny != start_y) py.Moved();
    if (!px.Active()) start_x = nx;
    if (!py.Active()) start_y = ny;
    cap = 2 * len;   // (the game's step ends it sooner)
  }
  uint16_t b = 0;
  if (const int d = px.Held(sx, len, cap)) b |= 1u << (d < 0 ? lr::LEFT : lr::RIGHT);
  if (const int d = py.Held(sy, len, cap)) b |= 1u << (d < 0 ? lr::UP : lr::DOWN);
  return b;
}

// The width in degrees of the stick's diagonals where it is a digital joystick (stick::EightWay), 0 = the pulsed analog
// stick. Owner 2026-12-24: the Defender-likes (Iridis Alpha, Ancipital, AMC ...) took a hold a few degrees off straight as
// the odd climb or turn - a pulsed axis has no straight zone at all. Setting stick_mode_<game>, stick_straight.
std::string StickModeKey() { return std::string("stick_mode_") + g_ver->game; }
float StickDiagonals() {
  if (!emu::Enhanced()) return 0;
  const bool peek = emu::CanPeek();
  if (const float d = peek ? games8::StickEightWay(*g_ver, emu::Peek) : 0.f; d > 0) return d;   // (measured for that screen)
  const std::string mode = settings::Str(StickModeKey().c_str(), "");
  if (mode == "analog" || (mode != "digital" && !games8::StickDigital(*g_ver, peek ? emu::Peek : nullptr))) return 0;
  return 90.f - float(std::clamp(settings::Num("stick_straight", 60), 45.0, 80.0));
}

// Enhanced mode off: the stick as a plain 8-way joystick - past the dead zone, the direction it points (45-degree
// sectors), held as long as it's pushed.
uint16_t PlainDirections(float x, float y) {
  const float dz = float(std::clamp(settings::Num("stick_inner", 0.24), 0.02, 0.6));
  const float r = std::sqrt(x * x + y * y);
  if (r <= dz) return 0;
  constexpr float kSin22 = 0.3827f;
  uint16_t b = 0;
  if (x / r > kSin22) b |= 1u << lr::RIGHT;
  if (x / r < -kSin22) b |= 1u << lr::LEFT;
  if (y / r > kSin22) b |= 1u << lr::DOWN;
  if (y / r < -kSin22) b |= 1u << lr::UP;
  return b;
}

// games8 PadKeys: a press of fire / Start types the keys of the first state the game's memory is in (once: not
// while earlier keys are still being typed).
void PadKeys() {
  if (!emu::CanPeek()) return;
  auto peek = emu::Peek;
  for (const auto& t : g_keys)
    if (t.frame + t.len > g_frame_now) return;
  for (const auto& pk : g_ver->pad_keys)
    if (peek(pk.addr) == pk.value) {
      std::fprintf(stderr, "pad keys at frame %d: $%04X = %02X -> \"%s\"\n", g_frame_now, pk.addr, pk.value, pk.keys);
      for (int k = 0; pk.keys[k]; ++k)
        g_keys.push_back({g_frame_now + 1 + k * pk.gap, int(RetroKByName(std::string(1, pk.keys[k]))), 6});
      return;
    }
}

uint16_t Scripted(int f);
// Direct ship control: the stick's speeds (its curve, ship_curve).
void PilotSpeeds(float x, float y, float* sx, float* sy) {
  stick::Curve c;
  // (Voidrunner C64: its own, wider - owner, 2026-12-03: the ship "continued down by itself". A thumb resting on the
  // stick, or the stick settling back slowly after a push down, read +0.17..0.30 down - 190 frames of a 37 s session
  // against ~10-25 for each other way - just past stick_inner: the ship crept down, then finished the row at top
  // speed when it dipped under. 0.35 = the dead zone the other games' sticks use. The C16: stick_inner, as approved.)
  const bool c64 = emu::g_m == &emu::kC64Voidrunner;
  c.deadzone = float(std::clamp(c64 ? settings::Num("ship_deadzone", 0.35) : settings::Num("stick_inner", 0.24), 0.02, 0.6));
  c.power = float(std::clamp(settings::Num("ship_curve", 1.0), 1.0, 5.0));
  stick::Speeds(x, y, c, sx, sy);
}
// Direct ship control: a stick let go springs back to centre over 1-5 frames, reading on the way (1.0 -> 0.5 ->
// 0.25 ...) - the ship went on through them as through a gentler push, most of a cell, up to 2 (owner, 2026-12-03:
// wants "complete, perfect control"). A push that falls by kDrop or more in a frame (from kDropFrom up) is a
// let go: the stick counts as centred at once, until it rises again (kRise over its lowest since) or is held steady
// (within kSteady, kSteadyFrames frames: a lighter push meant). Once a frame (ReadPad: replays the same).
struct ReleaseCatch { float last = 0, low = 0; bool on = false; int steady = 0; };
ReleaseCatch g_release;
constexpr float kDrop = 0.2f, kDropFrom = 0.4f, kRise = 0.05f, kSteady = 0.03f;
constexpr int kSteadyFrames = 2;
bool CatchRelease(float m) {
  ReleaseCatch& r = g_release;
  if (!r.on) {
    if (r.last >= kDropFrom && r.last - m >= kDrop) r.on = true, r.low = m, r.steady = 0;
  } else if (m > r.low + kRise) {
    r.on = false;
  } else {
    r.steady = std::fabs(m - r.last) < kSteady ? r.steady + 1 : 0;
    r.low = std::min(r.low, m);
    if (r.steady >= kSteadyFrames) r.on = false;
  }
  r.last = m;
  return r.on;
}
// ... the pilot's shares as the pad (or the script) has them now - stick and d-pad, as emu::SetPilot adds them - for
// the picture about to be drawn (emu::SetLive).
void LivePilot(SDL_Gamepad* pad, float* vx, float* vy) {
  float x = 0, y = 0;
  int dx = 0, dy = 0;
  if (pad) {
    x = SDL_GetGamepadAxis(pad, SDL_GAMEPAD_AXIS_LEFTX) / 32767.f;
    y = SDL_GetGamepadAxis(pad, SDL_GAMEPAD_AXIS_LEFTY) / 32767.f;
    dy = SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_UP) ? -1 : SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_DOWN) ? 1 : 0;
    dx = SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_LEFT) ? -1 : SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_RIGHT) ? 1 : 0;
  }
  for (const auto& s : g_sticks)
    if (g_frame_now >= s.frame && g_frame_now < s.frame + s.len) x = s.x, y = s.y;
  for (const auto& d : g_dpads)
    if (g_frame_now >= d.frame && g_frame_now < d.frame + d.len) dx = d.dx, dy = d.dy;
  // (springing back, as the last frame found it: centred - unless it has risen again since)
  if (emu::g_m == &emu::kC64Voidrunner && g_release.on && std::hypot(x, y) <= g_release.low + kRise) x = y = 0;
  float sx = 0, sy = 0;
  PilotSpeeds(x, y, &sx, &sy);
  // (scripted presses: the frame's buttons)
  const uint16_t b = Scripted(g_frame_now);
  auto bit = [&](int k) { return (b >> k & 1) ? 1.f : 0.f; };
  *vx = std::clamp(sx + float(dx) + bit(lr::RIGHT) - bit(lr::LEFT), -1.f, 1.f);
  *vy = std::clamp(sy + float(dy) + bit(lr::DOWN) - bit(lr::UP), -1.f, 1.f);
}

// Setting input_log = on: every game frame's input, one CSV line, to <userdata>\logs\input_<id>.csv - for chasing
// moves nobody made (owner, 2026-12-02: the ship stepping on its own after a move). frame, ms, the stick (x, y: + =
// right / down), the d-pad, fire, the directions given (U D L R), the player's cell (games8::PlayerPos) as the frame
// starts.
FILE* g_input_log = nullptr;
// --replay=<input log>: a log's stick, d-pad and fire fed back in, frame by frame (tests: a session again, headless).
struct ReplayRow { float x = 0, y = 0; int dx = 0, dy = 0; bool fire = false; };
std::vector<ReplayRow> g_replay;
bool LoadReplay(const std::string& path) {
  FILE* f = std::fopen(path.c_str(), "r");
  if (!f) return false;
  char line[256];
  std::fgets(line, sizeof line, f);   // (the header)
  while (std::fgets(line, sizeof line, f)) {
    int frame = 0, dx = 0, dy = 0, fire = 0;
    unsigned long long ms = 0;
    float x = 0, y = 0;
    if (std::sscanf(line, "%d,%llu,%f,%f,%d,%d,%d", &frame, &ms, &x, &y, &dx, &dy, &fire) != 7 || frame < 0) continue;
    if (size_t(frame) >= g_replay.size()) g_replay.resize(size_t(frame) + 1);
    g_replay[size_t(frame)] = {x, y, dx, dy, fire != 0};
  }
  std::fclose(f);
  return true;
}
void LogInput(float sx, float sy, int pdx, int pdy, uint16_t b) {
  if (!g_input_log) return;
  int px = -1, py = -1;
  uint16_t ax = 0, ay = 0;
  if (games8::PlayerPos(*g_ver, &ax, &ay) && emu::CanPeek()) px = emu::Peek(ax), py = emu::Peek(ay);
  std::fprintf(g_input_log, "%d,%llu,%.3f,%.3f,%d,%d,%d,%s%s%s%s,%d,%d\n", g_frame_now,
               (unsigned long long)(SDL_GetTicksNS() / 1000000), sx, sy, pdx, pdy, (b >> lr::B) & 1,
               (b >> lr::UP & 1) ? "U" : "", (b >> lr::DOWN & 1) ? "D" : "", (b >> lr::LEFT & 1) ? "L" : "",
               (b >> lr::RIGHT & 1) ? "R" : "", px, py);
  if (g_frame_now % 60 == 0) std::fflush(g_input_log);
}

// Laser Zone, Enhanced (owner 2026-12-08; NOTES.md "Laser Zone: the pad's help"). The game's own rules, unchanged:
// a gun locks into its diagonal when the stick read sees fire + up + right (the bottom gun) or fire + down + left (the
// side gun) together; VIC-20: the guns move in half cells and a gun left half-way can't fire (its turn goes by).
//  - diagonals: fire held and the stick in the up-right / down-left sector (8-way, 45 degrees) -> both directions
//    held in full (not the analog stick's separately pulsed axes, which seldom meet on one of the game's reads);
//  - VIC-20: a gun let go half-way is carried on in the direction it was going to the next whole cell (one more half
//    step, <= ~3 frames), so it always rests where it can fire (a light nudge = one cell).
uint16_t LaserZoneAssist(uint16_t b, float x, float y, bool vic) {
  constexpr uint16_t U = 1u << lr::UP, D = 1u << lr::DOWN, L = 1u << lr::LEFT, R = 1u << lr::RIGHT,
                     F = 1u << lr::B;
  if (b & F) {
    const float dz = float(std::clamp(settings::Num("stick_inner", 0.24), 0.02, 0.6));
    const float r = std::sqrt(x * x + y * y);
    if (r > dz) {
      constexpr float kSin22 = 0.3827f;
      const bool right = x / r > kSin22, left = x / r < -kSin22, up = y / r < -kSin22, down = y / r > kSin22;
      if (up && right) b = uint16_t((b & ~(D | L)) | U | R);
      else if (down && left) b = uint16_t((b & ~(U | R)) | D | L);
    }
  }
  if (!vic) return b;
  struct Gun {
    uint16_t phase, lock, dirs;   // its phase (1 whole cell, 2 half-way), its diagonal lock, its two directions
    uint16_t last;                // the direction it was last moved
    int held;                     // frames carried on
  };
  static Gun guns[2] = {{0x36, 0x3A, L | R, 0, 0}, {0x38, 0x3B, U | D, 0, 0}};
  constexpr int kCap = 9;   // (three of the game's stick reads)
  for (Gun& g : guns) {
    if (b & g.dirs) {
      g.last = uint16_t(b & g.dirs);
      g.held = 0;
    } else if (emu::Peek(g.phase) != 2 || emu::Peek(g.lock) || g.held >= kCap) {
      g.last = 0;
    } else if (g.last) {
      b |= g.last;
      ++g.held;
    }
  }
  return b;
}

// Hover Bovver's options screen (j7CDE: "USE F1,3,5 TO SET VALUES.. F7 TO START" at row 10, the values at row 13).
// Owner 2026-12-10: the pad's X / Y / B are F1 / F3 / F5 there (PadKeyPresses; fire - A - or Start: F7, ReadPad),
// and the screen says so.
constexpr uint16_t kHbRow10 = 0x0400 + 10 * 40, kHbRow13 = 0x0400 + 13 * 40;
bool HbOptionsShown() {
  if (!g_ver || std::string(g_ver->game) != "hover_bovver" || !emu::CanPeek()) return false;
  static const char kEntry[] = "ENTRY LAWN:";
  for (int c = 0; kEntry[c]; ++c)
    if (emu::Peek(uint16_t(kHbRow13 + 1 + c)) != (uint8_t(kEntry[c]) & 0x3F)) return false;
  return true;
}
// The screen's text, rewritten once the game has drawn it (row 10's prompt as the game wrote it): the buttons over
// their values (row 11), how to start below them (row 16); row 10 cleared.
void HbOptionsText() {
  if (!HbOptionsShown()) return;
  static const char kOld[] = "USE F1,3,5 TO SET VALUES.. F7 TO START";
  for (int c = 0; kOld[c]; ++c)
    if (emu::Peek(uint16_t(kHbRow10 + 1 + c)) != (uint8_t(kOld[c]) & 0x3F)) return;
  uint8_t* ram = nullptr;
  if (emu::g_native) {
    if (emu::g_m->ops && emu::g_m->ops->ram_w) ram = emu::g_m->ops->ram_w();
  } else {
    size_t n = 0;
    ram = lr::SystemRam(&n);
    if (n < 0x10000) ram = nullptr;
  }
  if (!ram) return;
  //                         0         1         2         3
  //                         0123456789012345678901234567890123456789
  static const char k11[] = "     X/F1           Y/F3        B/F5    ";
  static const char k16[] = "            A OR F7 TO START            ";
  for (int c = 0; c < 40; ++c) {
    ram[kHbRow10 + c] = 0x20;
    ram[kHbRow10 + 40 + c] = uint8_t(k11[c]) & 0x3F;
    ram[kHbRow10 + 6 * 40 + c] = uint8_t(k16[c]) & 0x3F;
    if (emu::g_native) {   // (white, as the game's text; VICE's colour RAM isn't reachable - see NOTES)
      c64lite::PokeColor(11 * 40 + c, 1);
      c64lite::PokeColor(16 * 40 + c, 1);
    }
  }
}
// Sheep in Space's options screen (j7BA5: row 9 "GAME PLAY OPTIONS..PRESS FIRE TO START"; F1 / F3 / F5 step the
// values at the rows' ends - players $05DE, planetbuster charge $062E, entry level $067E). Its font has no "/" (that's
// the ceiling's tile), so the rows say "X OR F1..." (owner 2026-12-10: the buttons as Hover Bovver's).
bool SisOptionsShown() {
  if (!g_ver || std::string(g_ver->game) != "sheep_in_space" || !emu::CanPeek()) return false;
  static const char kRow9[] = "GAME PLAY OPTIONS";
  for (int c = 0; kRow9[c]; ++c)
    if (emu::Peek(uint16_t(0x0400 + 9 * 40 + 1 + c)) != (uint8_t(kRow9[c]) & 0x3F)) return false;
  return true;
}
void SisOptionsText() {
  if (!SisOptionsShown()) return;
  uint8_t* ram = nullptr;
  if (emu::g_native) {
    if (emu::g_m->ops && emu::g_m->ops->ram_w) ram = emu::g_m->ops->ram_w();
  } else {
    size_t n = 0;
    ram = lr::SystemRam(&n);
    if (n < 0x10000) ram = nullptr;
  }
  if (!ram) return;
  struct Row { int row; const char* old; const char* now; };
  static const Row kRows[] = {{11, "F1..PLAYERS IN GAME", "X OR F1..PLAYERS IN GAME"},
                              {13, "F3..PLANETBUSTER INITIAL CHARGE", "Y OR F3..PLANETBUSTER CHARGE"},
                              {15, "F5..GAME ENTRY LEVEL", "B OR F5..GAME ENTRY LEVEL"}};
  auto code = [](char ch) { return ch == '.' ? uint8_t(0x1C) : uint8_t(uint8_t(ch) & 0x3F); };   // (its dot: $1C)
  for (const Row& r : kRows) {
    const uint16_t at = uint16_t(0x0400 + r.row * 40 + 1);
    bool same = true;
    for (int c = 0; r.old[c] && same; ++c)
      if (ram[at + c] != code(r.old[c])) same = false;
    if (!same) continue;
    // (columns 1-37: the label, then the game's dots up to its value in column 38)
    int c = 0;
    for (; r.now[c]; ++c) ram[at + c] = code(r.now[c]);
    for (; c < 37; ++c) ram[at + c] = 0x1C;
  }
}
// Batalyx (screen codes = ASCII & $3F): the title's rows 8 / 10 / 12 name the pad's buttons (RB the switcher, X = F1
// the level, Y = F3 the strobe - each from column 2; the level digit and ON / OFF, which the game rewrites, stay put);
// Psychedelia's row 20 "*** KLINGE MODE *** HAVE FUN- USE S,C,F1" names X = S, Y = C, B = F1.
void BxTexts() {
  if (!g_ver || std::string(g_ver->game) != "batalyx") return;
  uint8_t* ram = nullptr;
  if (emu::g_native) {
    if (emu::g_m->ops && emu::g_m->ops->ram_w) ram = emu::g_m->ops->ram_w();
  } else {
    size_t n = 0;
    ram = lr::SystemRam(&n);
    if (n < 0x10000) ram = nullptr;
  }
  if (!ram) return;
  struct Row { int row; const char* old; const char* now; };
  static const Row kRows[] = {
      {8, " PRESS KEYS 1-6 TO ACTIVATE SUBGAMES..", "  RB OR KEYS 1-6 TO ACTIVATE SUBGAMES."},
      {10, " PRESS F1 FOR LEVEL:", "  X OR F1 FOR LEVEL:"},
      {12, " PRESS F3 FOR STROB", "  Y OR F3 FOR STROB"},
      {20, "*** KLINGE MODE *** HAVE FUN- USE S,C,F1", "  KLINGE MODE  X OR S  Y OR C  B OR F1  "}};
  for (const Row& r : kRows) {
    const uint16_t at = uint16_t(0x0400 + r.row * 40);
    bool same = true;
    for (int c = 0; r.old[c] && same; ++c)
      if (ram[at + c] != (uint8_t(r.old[c]) & 0x3F)) same = false;
    if (!same) continue;
    for (int c = 0; r.now[c]; ++c) ram[at + c] = uint8_t(r.now[c]) & 0x3F;
  }
}

// The machine's RAM to write (native or VICE's system RAM; nullptr: none).
uint8_t* WritableRam() {
  if (emu::g_native) return emu::g_m->ops && emu::g_m->ops->ram_w ? emu::g_m->ops->ram_w() : nullptr;
  size_t n = 0;
  uint8_t* ram = lr::SystemRam(&n);
  return n >= 0x10000 ? ram : nullptr;
}

// Metagalactic Llamas' high-score name (s_57B0 / j_5820, decode in disasm/metagalacticllamas_c64.asm): the name at
// $1100 (screen codes = ASCII - $20, $0E the blank), the next slot in $57, read with the KERNAL's GETIN - A-Z, 0-9,
// space and punctuation ($20-$5A), DEL ($14), RETURN ($0D) ends; up to 20. Row 10 says "PLEASE TYPE YOUR NAME
// <MAX 20>" (from column 5; the game's font: ASCII - $20). On a pad (owner 2026-12-10): the stick spells it - up / down
// change the letter in the last slot (DEL and the new one typed), right the next slot (the letter again), left
// deletes, A (or Start) ends: keys put in the KERNAL's buffer ($0277, count $C6), both versions.
constexpr char kMllNameRow[] = "PLEASE TYPE YOUR NAME <MAX 20>";
constexpr char kMllNameNew[] = "STICK SPELLS IT  A ENDS IT";
bool MllRowIs(const uint8_t* ram, const char* text, int col) {
  for (int c = 0; text[c]; ++c)
    if (ram[0x0400 + 10 * 40 + col + c] != uint8_t(text[c] - 0x20)) return false;
  return true;
}
bool MllNameShown() {
  if (!g_ver || std::string(g_ver->game) != "metagalactic_llamas" || g_ver->system != games8::System::C64) return false;
  const uint8_t* ram = WritableRam();
  return ram && (MllRowIs(ram, kMllNameRow, 5) || MllRowIs(ram, kMllNameNew, 7));
}
void MllNameText() {
  uint8_t* ram = WritableRam();
  if (!ram || !g_ver || std::string(g_ver->game) != "metagalactic_llamas" || g_ver->system != games8::System::C64 ||
      !MllRowIs(ram, kMllNameRow, 5))
    return;
  for (int c = 0; c < 35; ++c) ram[0x0400 + 10 * 40 + c] = 0;   // (space)
  for (int c = 0; kMllNameNew[c]; ++c) ram[0x0400 + 10 * 40 + 7 + c] = uint8_t(kMllNameNew[c] - 0x20);
}

struct MllName { int dir = -1, held = 0; bool fire = true; } g_mlln;
constexpr char kMllAlpha[] = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 ";
uint16_t MllNameStick(uint16_t b, float sx, float sy, int pdx, int pdy, bool fire) {
  constexpr uint16_t kDirs = (1u << lr::UP) | (1u << lr::DOWN) | (1u << lr::LEFT) | (1u << lr::RIGHT);
  if (!MllNameShown()) { g_mlln = MllName{}; return b; }
  uint8_t* ram = WritableRam();
  int d = -1;
  if (pdx) d = pdx < 0 ? lr::LEFT : lr::RIGHT;
  else if (pdy) d = pdy < 0 ? lr::UP : lr::DOWN;
  else if (std::max(std::fabs(sx), std::fabs(sy)) > 0.5f)
    d = std::fabs(sx) >= std::fabs(sy) ? (sx < 0 ? lr::LEFT : lr::RIGHT) : (sy < 0 ? lr::UP : lr::DOWN);
  bool act = false;   // (a push: once; held: again after 14 frames, then every 6 - a menu's repeat)
  if (d != g_mlln.dir) g_mlln.dir = d, g_mlln.held = 0, act = d >= 0;
  else if (d >= 0 && ++g_mlln.held >= 14) act = (g_mlln.held - 14) % 6 == 0;
  const bool fire_press = fire && !g_mlln.fire;
  g_mlln.fire = fire;   // (starts true: the fire that ended the game doesn't end the name)
  const uint16_t out = uint16_t(b & ~kDirs & ~(1u << lr::B) & ~(1u << lr::A));
  if (!ram || ram[0xC6]) return out;   // (the last keys not taken yet)
  uint8_t keys[2];
  int n = 0;
  const int x = ram[0x57];
  const int alpha = int(sizeof kMllAlpha) - 1;
  const char cur = x > 0 ? char(ram[0x1100 + x - 1] + 0x20) : 0;
  const char* at = cur ? std::strchr(kMllAlpha, cur) : nullptr;
  const int i = at ? int(at - kMllAlpha) : -1;
  if (fire_press) {
    keys[n++] = 0x0D;
  } else if (act && (d == lr::UP || d == lr::DOWN)) {
    const char next = i < 0 ? (d == lr::UP ? 'A' : 'Z') : kMllAlpha[(i + (d == lr::UP ? 1 : alpha - 1)) % alpha];
    if (i >= 0) keys[n++] = 0x14;
    keys[n++] = uint8_t(next);
  } else if (act && d == lr::RIGHT) {
    keys[n++] = uint8_t(i >= 0 ? cur : 'A');
  } else if (act && d == lr::LEFT && x > 0) {
    keys[n++] = 0x14;
  }
  for (int k = 0; k < n; ++k) ram[0x0277 + k] = keys[k];
  if (n) ram[0xC6] = uint8_t(n);
  return out;
}

// Metagalactic Llamas' title (row 16 "F1:START AT LEVEL 01", row 18 "F5:ONE PLAYER GAME  F7:TWO PLAYER GAME"; its
// font: space $00, letters $20 + n, digits $10 + n, ":" $1A). Row 16 gets "X OR " before its F1 (the level's digits,
// which the game rewrites, stay where they are); row 18 becomes "A OR F5:1 PLAYER     Y OR F7:2 PLAYERS".
uint8_t MllCode(char ch) {
  if (ch == ' ') return 0x00;
  if (ch == ':') return 0x1A;
  if (ch >= '0' && ch <= '9') return uint8_t(0x10 + (ch - '0'));
  return uint8_t(0x20 + (ch - 'A' + 1));
}
bool MllRowIs(const uint8_t* ram, int row, int col, const char* text) {
  for (int c = 0; text[c]; ++c)
    if (ram[0x0400 + row * 40 + col + c] != MllCode(text[c])) return false;
  return true;
}
bool MllTitleShown() {
  if (!g_ver || std::string(g_ver->game) != "metagalactic_llamas" || g_ver->system != games8::System::C64 ||
      !emu::CanPeek())
    return false;
  static const char kRow20[] = "USE JOYSTICK IN PORT";
  for (int c = 0; kRow20[c]; ++c)
    if (emu::Peek(uint16_t(0x0400 + 20 * 40 + 9 + c)) != MllCode(kRow20[c])) return false;
  return true;
}
// Metagalactic Llamas VIC-20's title (mwenge: reference\metallama, TitleWaitForInput): row 10 "F1:LEVEL 00   F7:BEGIN"
// at $1EDC (reversed screen codes); F1 steps the start level (1-32), F7 begins - the KERNAL's last key ($C5: $27 / $3F).
// On a pad: X = F1, A (or Start) = F7, and the row says so: " X:LEVEL 00    A:BEGIN".
constexpr uint16_t kMll20Row10 = 0x1E00 + 10 * 22;
bool Mll20TitleShown() {
  if (!g_ver || std::string(g_ver->game) != "metagalactic_llamas" || g_ver->system != games8::System::Vic20 ||
      !emu::CanPeek())
    return false;
  static const uint8_t kLevel[] = {0x8C, 0x85, 0x96, 0x85, 0x8C};   // "LEVEL"
  for (int c = 0; c < 5; ++c)
    if (emu::Peek(uint16_t(kMll20Row10 + 3 + c)) != kLevel[c]) return false;
  return emu::Peek(kMll20Row10 + 2) == 0xBA && emu::Peek(kMll20Row10 + 16) == 0xBA;
}
void Mll20TitleText() {
  if (!Mll20TitleShown()) return;
  uint8_t* ram = nullptr;
  if (emu::g_native) {
    if (emu::g_m->ops && emu::g_m->ops->ram_w) ram = emu::g_m->ops->ram_w();
  } else {
    size_t n = 0;
    ram = lr::SystemRam(&n);
    if (n < 0x2000) ram = nullptr;
  }
  if (!ram) return;
  if (ram[kMll20Row10] == 0x86 && ram[kMll20Row10 + 1] == 0xB1) ram[kMll20Row10] = 0xA0, ram[kMll20Row10 + 1] = 0x98;
  if (ram[kMll20Row10 + 14] == 0x86 && ram[kMll20Row10 + 15] == 0xB7)
    ram[kMll20Row10 + 14] = 0xA0, ram[kMll20Row10 + 15] = 0x81;
}

// Traxx's options (disasm\traxx_vic20.asm $3063; its 25 x 30 screen at $1000): rows 15 / 17 / 19 from column 2 "F1: NO.
// PURSUERS", "F3: SPEED", "F5: NO. PLAYERS" - the keys ($C5: $27 / $2F / $37) step them (1-9, 1-9, 1-2), each once a
// press (it waits for the key's release); fire begins. On a pad: X / Y / B (as Hover Bovver C64's), the rows say so.
constexpr uint16_t kTrxRow = 0x1000 + 15 * 25 + 2;   // (row 15, column 2; the others 2 and 4 rows down)
bool TraxxOptionsShown() {
  if (!g_ver || std::string(g_ver->game) != "traxx" || !emu::CanPeek()) return false;
  static const uint8_t kSpeed[] = {0x13, 0x10, 0x05, 0x05, 0x04};   // "SPEED" (row 17, column 6)
  for (int c = 0; c < 5; ++c)
    if (emu::Peek(uint16_t(kTrxRow + 2 * 25 + 4 + c)) != kSpeed[c]) return false;
  return true;
}
void TraxxOptionsText() {
  if (!TraxxOptionsShown()) return;
  uint8_t* ram = nullptr;
  if (emu::g_native) {
    if (emu::g_m->ops && emu::g_m->ops->ram_w) ram = emu::g_m->ops->ram_w();
  } else {
    size_t n = 0;
    ram = lr::SystemRam(&n);
    if (n < 0x2000) ram = nullptr;
  }
  if (!ram) return;
  static const uint8_t kFn[3] = {0x31, 0x33, 0x35}, kPad[3] = {0x18, 0x19, 0x02};   // "1" "3" "5" -> X Y B
  for (int k = 0; k < 3; ++k) {
    uint8_t* r = ram + kTrxRow + 2 * 25 * k;
    if (r[0] == 0x06 && r[1] == kFn[k]) r[0] = 0x20, r[1] = kPad[k];
  }
}

// The Atari's console keys: atarilite has START / SELECT / OPTION on F2 / F3 / F4, the atari800 core OPTION / SELECT /
// START (its libretro platform.c).
unsigned A8Select() { return RETROK_F3; }
unsigned A8Option() { return emu::g_native ? RETROK_F4 : RETROK_F2; }
uint8_t* A8Ram() {   // (the machine's 64K to write: native or the core's)
  if (emu::g_native) return emu::g_m->ops && emu::g_m->ops->ram_w ? emu::g_m->ops->ram_w() : nullptr;
  size_t n = 0;
  uint8_t* r = lr::SystemRam(&n);
  return n >= 0x10000 ? r : nullptr;
}
// AMC Atari 8-bit's title (mwenge: aomc.asm TitleScreenInputLoop): OPTION steps the number of players (CONSOL 3),
// SELECT the difficulty (5), the stick's right the bullets' power, fire starts - none of it on the screen. Its text:
// mode 2 rows of internal codes at $147A (blasters), $14A2 (difficulty). On a pad: X / Y, "(X)" / "(Y)" put at the
// rows' right (columns 36-38: the values never reach them).
bool AmcA8TitleShown() {
  if (!g_ver || g_ver->system != games8::System::Atari8 || std::string(g_ver->game) != "amc" || !emu::CanPeek())
    return false;
  static const uint8_t kDiff[] = {0x24, 0x29, 0x26, 0x26, 0x29, 0x23, 0x35, 0x2C, 0x34, 0x39};   // "DIFFICULTY"
  for (int c = 0; c < 10; ++c)
    if (emu::Peek(uint16_t(0x14A2 + c)) != kDiff[c]) return false;
  return true;
}
void AmcA8TitleText() {
  if (!AmcA8TitleShown()) return;
  uint8_t* ram = A8Ram();
  if (!ram) return;
  static const uint8_t kX[] = {0x08, 0x38, 0x09}, kY[] = {0x08, 0x39, 0x09};   // "(X)" "(Y)"
  for (int c = 0; c < 3; ++c) ram[0x147A + 36 + c] = kX[c], ram[0x14A2 + 36 + c] = kY[c];
}
// Hover Bovver Atari 8-bit's options (its $50D4 loop): fire steps the entry lawn, OPTION the players, SELECT the
// sticks, START plays; row 10 says "USE FIRE,OPTION,SELECT TO SELECT VALUE". Its own font's codes: letters ASCII -
// $40, spaces, digits and punctuation as ASCII. Row 13 ($6208) "ENTRY LAWN". On a pad: X / Y, row 10 rewritten.
bool HbA8OptionsShown() {
  if (!g_ver || g_ver->system != games8::System::Atari8 || std::string(g_ver->game) != "hover_bovver" ||
      !emu::CanPeek())
    return false;
  static const uint8_t kEntry[] = {0x05, 0x0E, 0x14, 0x12, 0x19};   // "ENTRY"
  for (int c = 0; c < 5; ++c)
    if (emu::Peek(uint16_t(0x6209 + c)) != kEntry[c]) return false;
  return true;
}
void HbA8OptionsText() {
  if (!HbA8OptionsShown()) return;
  uint8_t* ram = A8Ram();
  if (!ram) return;
  static const char kRow[] = "   FIRE: LAWN   X: PLAYERS   Y: STICKS  ";   // (40)
  if (ram[0x6191] != 0x15 || ram[0x61B6] != 0x05) return;   // (the game types the row out: wait for its last "E";
                                                              // done: its "U" gone)
  for (int c = 0; c < 40; ++c) {
    const char ch = kRow[c];
    ram[0x6190 + c] = (ch >= 'A' && ch <= 'Z') ? uint8_t(ch - 0x40) : uint8_t(ch);
  }
}

void MllTitleText() {
  if (!MllTitleShown()) return;
  uint8_t* ram = nullptr;
  if (emu::g_native) {
    if (emu::g_m->ops && emu::g_m->ops->ram_w) ram = emu::g_m->ops->ram_w();
  } else {
    size_t n = 0;
    ram = lr::SystemRam(&n);
    if (n < 0x10000) ram = nullptr;
  }
  if (!ram) return;
  if (MllRowIs(ram, 16, 5, "     F1:START AT LEVEL")) {
    static const char kX[] = "X OR ";
    for (int c = 0; kX[c]; ++c) {
      ram[0x0400 + 16 * 40 + 5 + c] = MllCode(kX[c]);
      if (emu::g_native) c64lite::PokeColor(16 * 40 + 5 + c, c64lite::Peek(uint16_t(0xD800 + 16 * 40 + 10)));
    }
  }
  if (MllRowIs(ram, 18, 1, "F5:ONE PLAYER GAME  F7:TWO PLAYER GAME")) {
    static const char kNew[] = "A OR F5:1 PLAYER     Y OR F7:2 PLAYERS ";
    for (int c = 0; kNew[c]; ++c) ram[0x0400 + 18 * 40 + 1 + c] = MllCode(kNew[c]);
  }
}
// Pad buttons that type a game's keys on one of its screens (owner 2026-12-10; both versions, Enhanced or not: it's
// how those screens are driven). A press holds its key until the game has acted on it - the watched byte changes -
// or `cap` frames (watch 0: just `cap` frames): these games read a held key again after a pause and would act twice.
// not_fire: buttons that aren't fire on that screen (fire is the screen's own action there).
// A pad button typing a key on a game's screen (held until `watch` changes or `cap` frames pass), or - `text` set -
// typing that string once ('\r' RETURN, '?' shifted '/'), for a BASIC game's INPUT (Deflex V's skill level).
// A pad button's key on a screen: held until the byte at `watch` changes (0: none) or `cap` frames (-1: for as long as
// the button is held). `text`: a string typed instead, a key every 8 frames each held 5 (with a cap: each held cap
// frames, the next 10 after - for a game that reads its keys seldom).
struct PadKey { uint32_t button; unsigned key; uint16_t watch; int cap; const char* text = nullptr; };

// Mama Llama's title settings (s5756 draws them, s5889 steps them; decode sheet 5): each a byte per play mode
// ($5755 = the mode), stepped up by its key (W S G R A N), wrapping past its top to 1. On the screen (rows 17 / 19 / 21;
// labels from column 10 and 23): the arrow - the title font's own $21 - goes in column 9 or 22 (owner 2026-12-10).
struct MamaSetting { uint16_t addr; unsigned key; int top; int row, col; };
constexpr MamaSetting kMamaSettings[6] = {
    {0x586B, RETROK_w, 9, 17, 9},  {0x5870, RETROK_s, 9, 19, 9},  {0x5875, RETROK_g, 9, 21, 9},     // WARPTIME SHIELDS GEN RATE
    {0x587A, RETROK_r, 9, 17, 22}, {0x587F, RETROK_a, 9, 19, 22}, {0x5884, RETROK_n, 7, 21, 22}};  // REGEN ABORTS NOGOES
int g_mama_sel = 0;
// taken(first): the game has acted on the key typed (first: just typed - note how things are): let go of at once.
// latest: a new press takes the place of one the game hasn't acted on yet (else it is ignored).
struct ScreenPad {
  const PadKey* keys = nullptr;
  int n = 0;
  uint32_t not_fire = 0;
  bool (*taken)(bool first) = nullptr;
  bool latest = false;
};
// A simple BASIC variable (VIC-20 / C64: 7 bytes each from VARTAB $2D to ARYTAB $2F - two name bytes, a 5-byte float),
// rounded down; 0: none yet.
int BasicVar(char a, char b) {
  const int from = emu::Peek(0x2D) | emu::Peek(0x2E) << 8, to = emu::Peek(0x2F) | emu::Peek(0x30) << 8;
  for (int p = from, n = 0; p + 7 <= to && n < 200; p += 7, ++n) {
    if (emu::Peek(uint16_t(p)) != uint8_t(a) || emu::Peek(uint16_t(p + 1)) != uint8_t(b)) continue;
    const int e = emu::Peek(uint16_t(p + 2)), hi = emu::Peek(uint16_t(p + 3)), lo = emu::Peek(uint16_t(p + 4));
    if (e == 0) return 0;
    const double v = std::ldexp(double((hi | 0x80) << 8 | lo) / 65536.0, e - 128);
    return int(std::floor(hi & 0x80 ? -v : v));
  }
  return 0;
}
// The Rox games' keys (BASIC, one look at the keyboard a pass of a slow loop - none while a rock lands or blows up, and
// one rocket at a time): a press waits up to half a second until its rocket has gone (FI goes to 1) or its Panic is
// spent (the count drops: NS in Rox III, PA in Rox 64).
bool RoxTaken(bool first) {
  static bool flying = false;
  static int panics = 0;
  const int left = g_ver && std::string(g_ver->game) == "rox_64" ? BasicVar('P', 'A') : BasicVar('N', 'S');
  const bool now = BasicVar('F', 'I') == 1;
  if (first) {
    flying = now, panics = left;
    return false;
  }
  if (!now) flying = false;
  return (now && !flying) || left < panics;
}
constexpr uint32_t kPadA = 1u << 0;
constexpr uint32_t kPadB = 1u << 1, kPadX = 1u << 2, kPadY = 1u << 3, kPadLB = 1u << 4, kPadRB = 1u << 5;
// (directions as keys, for games that don't read the joystick: the d-pad or either stick past half way, its main
// axis - ReadPad adds them, see PadDirections)
constexpr uint32_t kPadUp = 1u << 16, kPadRight = 1u << 17, kPadDown = 1u << 18, kPadLeft = 1u << 19;   // (controls::Held's bits: a b x y lb rb ...)
// Mama Llama's title: is it showing its settings (row 17's WARPTIME from column 10)?
bool MamaTitleShown() {
  if (!g_ver || std::string(g_ver->game) != "mama_llama" || !emu::CanPeek() || emu::Peek(0x6D24) != 2) return false;
  static const uint8_t kWarp[] = {0x17, 0x01, 0x12, 0x10};   // "WARP" in its font
  for (int c = 0; c < 4; ++c)
    if (emu::Peek(uint16_t(0x0400 + 17 * 40 + 10 + c)) != kWarp[c]) return false;
  return true;
}
void MamaTitleArrow() {
  uint8_t* ram = WritableRam();
  if (!ram || !MamaTitleShown()) return;
  for (int i = 0; i < 6; ++i)
    ram[0x0400 + kMamaSettings[i].row * 40 + kMamaSettings[i].col] = i == g_mama_sel ? 0x21 : 0x20;
}
// The stick / d-pad move the arrow (a push once, held a menu's repeat); LB's first half (the value set two below).
struct MamaTitle { int dir = -1, held = 0; uint32_t last = 0; } g_mamat;
void MamaTitleStep(float sx, float sy, int pdx, int pdy, uint32_t pad_held) {
  if (!MamaTitleShown()) { g_mamat = MamaTitle{}; g_mamat.last = pad_held; return; }
  int d = -1;
  if (pdx) d = pdx < 0 ? lr::LEFT : lr::RIGHT;
  else if (pdy) d = pdy < 0 ? lr::UP : lr::DOWN;
  else if (std::max(std::fabs(sx), std::fabs(sy)) > 0.5f)
    d = std::fabs(sx) >= std::fabs(sy) ? (sx < 0 ? lr::LEFT : lr::RIGHT) : (sy < 0 ? lr::UP : lr::DOWN);
  bool act = false;
  if (d != g_mamat.dir) g_mamat.dir = d, g_mamat.held = 0, act = d >= 0;
  else if (d >= 0 && ++g_mamat.held >= 14) act = (g_mamat.held - 14) % 6 == 0;
  if (act) {
    int row = g_mama_sel % 3, col = g_mama_sel / 3;
    if (d == lr::UP) row = (row + 2) % 3;
    if (d == lr::DOWN) row = (row + 1) % 3;
    if (d == lr::LEFT || d == lr::RIGHT) col ^= 1;
    g_mama_sel = col * 3 + row;
  }
  const bool lb = (pad_held & kPadLB) && !(g_mamat.last & kPadLB);
  g_mamat.last = pad_held;
  uint8_t* ram = WritableRam();
  if (lb && ram) {   // one below (1 wraps to the top): the key adds one to (that - 1), its top + 1 wrapping to 1
    const MamaSetting& st = kMamaSettings[g_mama_sel];
    const uint16_t a = uint16_t(st.addr + ram[0x5755]);
    const int v = ram[a], t = v <= 1 ? st.top : v - 1;
    ram[a] = uint8_t(t == 1 ? st.top : t - 1);
  }
}

// Laser Zone C64's title (owner 2026-12-14: "options on the menu screen that we can't get with the pad"): F1 SOLO /
// COMPETITION (row 9), F3 INDIVIDUAL / CO OPERATIVE (11), F5 LEVEL 1-9 (13), F7 JOYSTICKS 1-2 (15), then PRESS FIRE
// TO BEGIN (18) - j92A1 reads $C5, steps the option and waits for the key's release. An arrow (LzTitleArrow) in
// column 4 (column 1 for BEGIN); up / down move it, A on an option types its key (held until its text changes), A on
// BEGIN is fire. It starts on BEGIN, so A starts the game as before.
struct LzOption { int row, col; unsigned key; uint16_t watch; };
constexpr LzOption kLzOptions[5] = {{9, 4, RETROK_F1, 0x0572},  {11, 4, RETROK_F3, 0x05C2}, {13, 4, RETROK_F5, 0x061D},
                                    {15, 4, RETROK_F7, 0x066D}, {18, 1, 0, 0}};
int g_lz_sel = 4;
bool LzTitleShown() {
  if (!g_ver || std::string(g_ver->game) != "laser_zone" || g_ver->system != games8::System::C64 || !emu::CanPeek())
    return false;
  return emu::Peek(0x0400 + 9 * 40 + 6) == 0x06 && emu::Peek(0x0400 + 9 * 40 + 7) == 0x31 &&
         emu::Peek(0x0400 + 9 * 40 + 8) == 0x3A;   // "F1:" (from column 6)
}
// The font's '>' is a thin bar, so the arrow is a glyph of ours (a solid triangle, the font's weight) in code $7F - blank
// and unused on the title and in play - of the charset at $2000, while the title shows; its bytes put back after.
constexpr uint8_t kLzArrowCode = 0x7F;
constexpr uint8_t kLzArrow[8] = {0x30, 0x38, 0x3C, 0x3E, 0x3C, 0x38, 0x30, 0x00};
uint8_t g_lz_glyph_was[8];
bool g_lz_glyph_set = false;
void LzTitleArrow() {
  uint8_t* ram = WritableRam();
  if (!ram) return;
  uint8_t* glyph = ram + 0x2000 + kLzArrowCode * 8;
  if (!LzTitleShown()) {
    if (g_lz_glyph_set) std::memcpy(glyph, g_lz_glyph_was, 8), g_lz_glyph_set = false;
    return;
  }
  if (!g_lz_glyph_set) std::memcpy(g_lz_glyph_was, glyph, 8), g_lz_glyph_set = true;
  std::memcpy(glyph, kLzArrow, 8);
  for (int i = 0; i < 5; ++i)
    ram[0x0400 + kLzOptions[i].row * 40 + kLzOptions[i].col] = i == g_lz_sel ? kLzArrowCode : 0x20;
}
struct LzTitle { int dir = 0, held = 0; } g_lzt;
void LzTitleStep(float sy, int pdy) {
  if (!LzTitleShown()) { g_lzt = LzTitle{}; return; }
  const int d = pdy ? pdy : (std::fabs(sy) > 0.5f ? (sy < 0 ? -1 : 1) : 0);
  bool act = false;
  if (d != g_lzt.dir) g_lzt.dir = d, g_lzt.held = 0, act = d != 0;
  else if (d && ++g_lzt.held >= 14) act = (g_lzt.held - 14) % 6 == 0;
  if (act) g_lz_sel = (g_lz_sel + d + 5) % 5;
}

int BxScreen();
bool MamaPickHolds();   // (the map's pick a square: a route drawn or slides under way - Y / B are its own then)
int SdfxCaller();
// Superdeflex's lines in play: its loop, and what that calls on its way round (the lasers 4000-4520, Grud 7000-7150).
bool SdfxInPlay(int line) {
  return (line >= 200 && line < 2500) || (line >= 4000 && line < 4600) || (line >= 7000 && line < 7200);
}
// Superdeflex: a bat put down since the key was typed - its count, BASIC's variable "batman" (line 1008), has changed (or
// line 1000's routine is running: the key has been read).
bool SdfxBatTaken(bool first) {
  static int was = 0;
  const auto word = [](int a) { return emu::Peek(uint16_t(a)) | emu::Peek(uint16_t(a + 1)) << 8; };
  // the variables from VARS on (the Spectrum manual, chapter 24): by the name's top three bits
  int bats = -1;
  for (int a = word(23627), k = 0; k < 400 && a > 0 && a < 0xFFF0 && emu::Peek(uint16_t(a)) != 0x80; ++k) {
    const int kind = emu::Peek(uint16_t(a)) >> 5;
    if (kind == 5) {   // a number, a long name: its last letter has bit 7 set
      static const uint8_t name[6] = {0xA2, 'a', 't', 'm', 'a', 'n' | 0x80};
      bool same = true;
      int n = 0;
      do {
        same = same && n < 6 && emu::Peek(uint16_t(a + n)) == name[n];
        ++n;
      } while (n < 64 && !(emu::Peek(uint16_t(a + n - 1)) & 0x80 && n > 1));
      if (same && n == 6) { bats = word(a + n + 2); break; }
      a += n + 5;
    } else if (kind == 3) {
      a += 6;                      // a number, one letter
    } else if (kind == 7) {
      a += 19;                     // a FOR's
    } else {
      a += 3 + word(a + 1);        // a string, an array
    }
  }
  if (first) { was = bats; return false; }
  const int line = word(23621);
  return bats != was || (line >= 1000 && line <= 1020);
}
ScreenPad CurrentScreenPad() {
  ScreenPad sp;
  if (!g_ver || !emu::CanPeek()) return sp;
  const std::string game = g_ver->game;
  if (game == "hover_bovver" && HbOptionsShown()) {
    // the options screen: lawn $0615, players $0622, sticks $062E (it reads $C5, then waits ~15 frames)
    static const PadKey k[] = {{kPadX, RETROK_F1, 0x0615, 40}, {kPadY, RETROK_F3, 0x0622, 40},
                               {kPadB, RETROK_F5, 0x062E, 40}};
    return {k, 3, kPadB | kPadX | kPadY};
  }
  if (game == "mama_llama") {
    // mode a6D24 ($6D24): 2 the title, 1 the map, 0 a wave (decode sheet 2)
    const uint8_t mode = emu::Peek(0x6D24);
    if (mode == 2) {   // the title: Space = the next preset (then a ~9-frame delay: s5889); RB / LB step the setting
      // the arrow points at (MamaTitleArrow) up / down - its key, until its value changes (LB: MamaTitleStep first
      // sets the value two below, so the key's step up lands one below)
      static PadKey k[] = {{kPadX, RETROK_SPACE, 0, 4}, {kPadRB, 0, 0, 30}, {kPadLB, 0, 0, 30}};
      const MamaSetting& st = kMamaSettings[g_mama_sel];
      k[1].key = k[2].key = st.key;
      k[1].watch = k[2].watch = uint16_t(st.addr + emu::Peek(0x5755));
      return {k, 3, kPadX | kPadRB | kPadLB};
    }
    if (mode == 1) {   // the map (s4F01): F1 enter (the mode changes), F3 / F5 plant / collect (cell 99: $7DFF)
      static const PadKey k[] = {{kPadX, RETROK_F1, 0x6D24, 12}, {kPadY, RETROK_F3, 0x7DFF, 12},
                                 {kPadB, RETROK_F5, 0x7DFF, 12}};
      if (MamaPickHolds()) return {k, 0, kPadB | kPadX | kPadY};   // (none typed: MamaPickStep's)
      return {k, 3, kPadB | kPadX | kPadY};
    }
    // a wave: F7 aborts it (s498A: one of the aborts a6E9C spent, the warp node opened - walk into it to leave)
    static const PadKey k[] = {{kPadY, RETROK_F7, 0x6E9C, 30}};
    return {k, 1, kPadY};
  }
  if (game == "laser_zone" && LzTitleShown() && g_lz_sel < 4) {   // (A on an option: its key; on BEGIN: fire)
    static PadKey k[] = {{kPadA, 0, 0, 40}};
    k[0].key = kLzOptions[g_lz_sel].key;
    k[0].watch = kLzOptions[g_lz_sel].watch;
    return {k, 1, kPadA};
  }
  if (game == "laser_zone" && g_ver->system == games8::System::C64 && !LzTitleShown()) {
    // the smart bomb (disasm\laserzone_c64.asm s8B7D): the Commodore key ($028D bit 1: Tab on
    // our machine, left Ctrl in VICE), one of those on the status line, none while the last still flashes ($24). (The
    // VIC-20 has none.)
    static const PadKey ours[] = {{kPadY, RETROK_TAB, 0, 6}}, vice[] = {{kPadY, RETROK_LCTRL, 0, 6}};
    return {emu::g_native ? ours : vice, 1, kPadY};
  }
  if (game == "sheep_in_space") {
    // the opening screen (row 13 "DESIGN AND PROGRAMMING BY JEFF"): fire does nothing there - F7 (Start's key) opens
    // the options screen, which says PRESS FIRE TO START; so A is F7 there too
    static const char kRow13[] = "DESIGN AND PROGRAMMING";
    bool title = true;
    for (int c = 0; kRow13[c] && title; ++c)
      if (emu::Peek(uint16_t(0x0400 + 13 * 40 + 6 + c)) != (uint8_t(kRow13[c]) & 0x3F)) title = false;
    if (title) {
      static const PadKey k[] = {{kPadA, RETROK_F7, 0, 6}};
      return {k, 1, kPadA};
    }
    if (SisOptionsShown()) {   // X / Y / B = F1 / F3 / F5 (the game waits for the key's release: s78D0)
      static const PadKey k[] = {{kPadX, RETROK_F1, 0x05DE, 12}, {kPadY, RETROK_F3, 0x062E, 12},
                                 {kPadB, RETROK_F5, 0x067E, 12}};
      return {k, 3, kPadB | kPadX | kPadY};
    }
  }
  // (both titles read the keys again ~3.5 frames after a step: each key let go as its value changes, or sooner)
  if (AmcA8TitleShown()) {   // players ($1497: its digit), difficulty (fire starts; the stick's right: the bullets)
    static PadKey k[2];
    k[0] = {kPadX, A8Option(), 0x1497, 20};
    k[1] = {kPadY, A8Select(), 0, 3};
    return {k, 2, kPadX | kPadY};
  }
  if (HbA8OptionsShown()) {   // players ($6222), sticks ($622E) (fire: the lawn; Start plays)
    static PadKey k[2];
    k[0] = {kPadX, A8Option(), 0x6222, 20};
    k[1] = {kPadY, A8Select(), 0x622E, 20};
    return {k, 2, kPadX | kPadY};
  }
  if (g_ver && g_ver->system == games8::System::Atari8 && game == "hover_bovver" && emu::CanPeek()) {
    // in play ($4C1D, from $4252): M flips $BB, the tune on / off (its player at $56CC / $5724 sets the volume only
    // while $BB is 0) - LB, as Ancipital's music; P pauses until a key (left to our menu's pause)
    static const PadKey k[] = {{kPadLB, RETROK_m, 0x00BB, 12}};
    return {k, 1, kPadLB};
  }
  if ((game == "torus" || game == "torus_two") && emu::CanPeek()) {
    // Jeff's Taurus / Torus demos read only keys ($C5): Z X C V step oscillators 1-4, Space auto on / off, F1 the text
    // display - each once, then the demo waits for the release (a tap each). The joystick isn't read: A is free.
    // The sticks are free too (owner 2026-12-14): the d-pad or either stick steps them clockwise from the top - up 1,
    // right 2, down 3, left 4.
    static const PadKey k[] = {{kPadX, RETROK_z, 0, 6},  {kPadY, RETROK_x, 0, 6},     {kPadB, RETROK_c, 0, 6},
                               {kPadA, RETROK_v, 0, 6},  {kPadLB, RETROK_SPACE, 0, 6}, {kPadRB, RETROK_F1, 0, 6},
                               {kPadUp, RETROK_z, 0, 6}, {kPadRight, RETROK_x, 0, 6}, {kPadDown, RETROK_c, 0, 6},
                               {kPadLeft, RETROK_v, 0, 6}};
    return {k, 10, kPadA | kPadB | kPadX | kPadY | kPadLB | kPadRB};
  }
  if (game == "syncro_ii" && emu::CanPeek()) {
    // Syncro II's demo: F7 steps the skill level ($10F6; once a press); F1 starts - the pad's Start already
    static const PadKey k[] = {{kPadY, RETROK_F7, 0x10F6, 12}};
    return {k, 1, kPadY};
  }
  if (game == "rox_iii" && emu::CanPeek()) {
    // Rox III (BASIC, disasm\rox_iii_vic20.bas) reads the keyboard only (PEEK(197)): V / B / N fire up-left / up /
    // up-right (lines 2000-2070), any other key is a Panic (11000: one of three, the rock destroyed); its title waits
    // for RETURN (line 9560). On a pad: X / A or Y / B fire left / up / right (X Y B as they sit on the pad), RB the
    // Panic; on the title A is RETURN.
    const int line = emu::Peek(0x39) | emu::Peek(0x3A) << 8;
    if (line == 9560) {
      static const PadKey k[] = {{kPadA, RETROK_RETURN, 0, 6}};
      return {k, 1, kPadA};
    }
    static const PadKey k[] = {{kPadX, RETROK_v, 0, 30}, {kPadA, RETROK_b, 0, 30}, {kPadY, RETROK_b, 0, 30},
                               {kPadB, RETROK_n, 0, 30}, {kPadRB, RETROK_SPACE, 0, 16}};
    return {k, 5, kPadA | kPadB | kPadX | kPadY | kPadRB, RoxTaken, true};
  }
  // ---- The coverdisc games (2026-12-14). Each read from its own code: the keys it reads, where. ----
  if (game == "ratman") {
    // (disasm\ratman_vic20.bas) In play SYS 7914 reads a key ($C5: "," left, "." right; SHIFT the hammer) or else the
    // joystick - the pad's stick and A already. The title waits for P (play) or I (the instructions: three pages,
    // each waiting for its own key - N, I, N, then P): A types whichever the screen waits for, X the instructions.
    const int line = emu::Peek(0x39) | emu::Peek(0x3A) << 8;
    if (line >= 10080 && line <= 10095) {
      static const PadKey k[] = {{kPadA, RETROK_p, 0, 6}, {kPadX, RETROK_i, 0, 6}};
      return {k, 2, kPadA | kPadX};
    }
    static const struct { int line; unsigned key; } kPage[] = {{10160, RETROK_n}, {10236, RETROK_i},
                                                              {10300, RETROK_n}, {10350, RETROK_p}};
    for (int i = 0; i < 4; ++i)
      if (line == kPage[i].line) {
        static PadKey k[1];
        k[0] = {kPadA, kPage[i].key, 0, 6};
        return {k, 1, kPadA};
      }
    return sp;
  }
  if (game == "3d_labyrinth") {
    // (disasm\3d_labyrinth_vic20.bas: keyboard only) I / J / K / M forward / left / right / back, ? the map (line
    // 27): the d-pad or a stick, Y the map. "PRESS B" (line 118): A. The maze number (line 81's INPUT): A = RETURN, a
    // random maze below 1; up / down pick a number: PickNumbers). The end (line 127): A = M, another maze (X there ends the
    // program: left to the keyboard).
    const int line = emu::Peek(0x39) | emu::Peek(0x3A) << 8;
    if (line == 118 || line == 119) {
      static const PadKey k[] = {{kPadA, RETROK_b, 0, 6}};
      return {k, 1, kPadA};
    }
    if (line == 81) {   // (the maze number: PickNumbers - up / down, A enters)
      static const PadKey k[] = {{0, 0, 0, 0}};
      return {k, 0, kPadA | kPadUp | kPadDown};
    }
    if (line == 127) {
      static const PadKey k[] = {{kPadA, RETROK_m, 0, 6}};
      return {k, 1, kPadA};
    }
    static const PadKey k[] = {{kPadUp, RETROK_i, 0, 6},   {kPadLeft, RETROK_j, 0, 6}, {kPadRight, RETROK_k, 0, 6},
                               {kPadDown, RETROK_m, 0, 6}, {kPadY, 0, 0, 0, "?"}};
    return {k, 5, kPadA | kPadY};
  }
  if (game == "deflex_v") {
    // (disasm\deflex_v_vic20.bas: keyboard only) In play (line 240) N pokes a "/" bat (screen code 78) at the ball,
    // M a "\" (77) - the ball is on it, so lines 605 / 610 flip it at once: what stays on the screen is N's "\", M's
    // "/". "\" on LB / A / X / left, "/" on RB / B / right - as the helpers drawn in the side bars (owner 2026-12-14:
    // "\" left, "/" right; DeflexHelpers). The skill question (line 3010's INPUT, 1 expert - 20 easy): up /
    // down step the number typed at it, A enters it (PickNumbers). Moving targets (line 3060): A yes, B no (shown
    // as "(A/B)": games8::PadTexts). "PRESS A KEY" (5085) and the score
    // table's "ANY KEY" (2070): A. A name for the table (1190's INPUT): A = RETURN (type one on the keyboard).
    const int line = emu::Peek(0x39) | emu::Peek(0x3A) << 8;
    if (line == 3010) {   // (PickNumbers does this screen's keys)
      static const PadKey k[] = {{0, 0, 0, 0}};
      return {k, 0, kPadA | kPadUp | kPadDown};
    }
    if (line == 3060) {
      static const PadKey k[] = {{kPadA, RETROK_y, 0, 6}, {kPadB, RETROK_n, 0, 6}};
      return {k, 2, kPadA | kPadB};
    }
    if (line == 5085 || line == 2070) {
      static const PadKey k[] = {{kPadA, RETROK_SPACE, 0, 6}};
      return {k, 1, kPadA};
    }
    if (line == 1190) {
      static const PadKey k[] = {{kPadA, RETROK_RETURN, 0, 6}};
      return {k, 1, kPadA};
    }
    static const PadKey k[] = {{kPadA, RETROK_n, 0, 6},  {kPadX, RETROK_n, 0, 6},    {kPadLB, RETROK_n, 0, 6},
                               {kPadLeft, RETROK_n, 0, 6}, {kPadB, RETROK_m, 0, 6}, {kPadRB, RETROK_m, 0, 6},
                               {kPadRight, RETROK_m, 0, 6}};
    return {k, 7, kPadA | kPadB | kPadX | kPadLB | kPadRB};
  }
  if (game == "super_deflex" || game == "headbangers_heaven") {
    // Jeff's Spectrum games (BASIC: disasm\super_deflex_zx.bas, disasm\headbangers_heaven_zx.bas by
    // tools/basic_list.py; the line running is PPC, system variable 23621). Neither reads a joystick.
    const int line = emu::Peek(23621) | emu::Peek(23622) << 8;
    if (game == "super_deflex") {
      // Its title, level question and the instructions' last page all wait in GOSUB 2500 (music: a key read once a
      // note, 0.2-0.4 s - so a key is held 30 frames), told apart by who called it (SdfxCaller). The title (8010):
      // A = ENTER, X = I (the instructions: owner 2026-12-15). The level (8040: 1-9, a digit taken at once): up /
      // down pick it, A enters it (SdfxPickLevel). In play (from line 200; 510 reads the key): N puts a "/" in front
      // of Sid, M a "\" - "\" on LB / A / X / left, "/" on RB / B / right, as Deflex V's (SdfxHelpers shows them).
      // Its INPUT pages, "PRESS ENTER" (7720) and a name for the table (3720: letters on the keyboard): A = ENTER.
      if (line >= 2500 && line < 3000) {
        const int caller = SdfxCaller();
        if (caller == 8040) {   // (SdfxPickLevel does this screen's keys)
          static const PadKey k[] = {{0, 0, 0, 0}};
          return {k, 0, kPadA | kPadUp | kPadDown};
        }
        if (caller == 8010) {
          static const PadKey k[] = {{kPadA, RETROK_RETURN, 0, 30}, {kPadX, RETROK_i, 0, 30}};
          return {k, 2, kPadA | kPadX};
        }
        static const PadKey k[] = {{kPadA, RETROK_RETURN, 0, 30}};
        return {k, 1, kPadA};
      }
      if (SdfxInPlay(line)) {
        // (held till the bat is there, then let go of: held a fixed 8 frames, one press in nine was read by two passes
        // of the loop - two bats, the second in Sid's way back: owner 2026-12-28)
        static const PadKey k[] = {{kPadA, RETROK_m, 0, 25},    {kPadX, RETROK_m, 0, 25},  {kPadLB, RETROK_m, 0, 25},
                                   {kPadLeft, RETROK_m, 0, 25}, {kPadB, RETROK_n, 0, 25},  {kPadRB, RETROK_n, 0, 25},
                                   {kPadRight, RETROK_n, 0, 25}};
        return {k, 7, kPadA | kPadB | kPadX | kPadLB | kPadRB, SdfxBatTaken};
      }
      static const PadKey k[] = {{kPadA, RETROK_RETURN, 0, 10}};
      return {k, 1, kPadA};
    }
    // Headbangers Heaven: in play (line 600: INKEY$ each pass, N left / M right) the stick or d-pad holds them. Its
    // title (6510): A = B (begin), Y = I (the story). The high score's three initials (1850: letters on the keyboard):
    // A = Space (its "@").
    if (line == 6510) {
      static const PadKey k[] = {{kPadA, RETROK_b, 0, 10}, {kPadY, RETROK_i, 0, 10}};
      return {k, 2, kPadA | kPadY};
    }
    if (line == 1850) {
      static const PadKey k[] = {{kPadA, RETROK_SPACE, 0, 10}};
      return {k, 1, kPadA};
    }
    static const PadKey k[] = {{kPadLeft, RETROK_n, 0, -1}, {kPadRight, RETROK_m, 0, -1}};
    return {k, 2, 0};
  }
  if (game == "blitzkrieg") {
    // (all BASIC: disasm\blitzkrieg_vic20.bas, tools/basic_list.py) In play (line 250) any key drops a bomb -
    // PEEK(197) - one in the air at a time: A / B / X = Space. The two questions (line 6100's GET, 1-5): PickDigit. Game over (5150):
    // A = RETURN (again), Y = R (the rules, then its title).
    const int line = emu::Peek(0x39) | emu::Peek(0x3A) << 8;
    if (line == 6100) {   // (PickDigit does this screen's keys)
      static const PadKey k[] = {{0, 0, 0, 0}};
      return {k, 0, kPadA | kPadUp | kPadDown};
    }
    if (line == 5150) {
      static const PadKey k[] = {{kPadA, RETROK_RETURN, 0, 6}, {kPadY, RETROK_r, 0, 6}};
      return {k, 2, kPadA | kPadY};
    }
    // (Space held 24 frames: the key is read once a pass, ~13 frames on the first wave - a tap was often missed; one
    // bomb at a time, so a long hold can't drop two)
    static const PadKey k[] = {{kPadA, RETROK_SPACE, 0, 24}, {kPadB, RETROK_SPACE, 0, 24}, {kPadX, RETROK_SPACE, 0, 24}};
    return {k, 3, kPadA | kPadB | kPadX};
  }
  if (game == "defenda") {
    // (Andes Attack's code: disasm\andesattack_vic20.asm) $C5 read at three places: the title's F1 steps the skill
    // level ($10EC, waiting for the release), F7 in play a smart bomb ($305F: one of those on the status line, then
    // waits for the release), P pauses ($3146: left to our menu's pause). Fire starts (A; Start too, ReadPad).
    if (DefendaLoadingShown()) {   // (its BASIC opening waits for any key: A = Space)
      static const PadKey k[] = {{kPadA, RETROK_SPACE, 0, 6}};
      return {k, 1, kPadA};
    }
    static const PadKey k[] = {{kPadX, RETROK_F1, 0x10EC, 20}, {kPadY, RETROK_F7, 0, 6}, {kPadRB, RETROK_F7, 0, 6}};
    return {k, 3, kPadX | kPadY | kPadRB};
  }
  if (game == "andes_attack") {   // (F7 the smart bomb, as Defenda's; X and RB stay fire here, F1 on the keyboard)
    static const PadKey k[] = {{kPadY, RETROK_F7, 0, 6}};
    return {k, 1, kPadY};
  }
  if (game == "rox_64") {
    // (disasm\rox_64_c64.bas: keyboard only, PEEK(197)) In play (line 400 on) V / B / N fire left / up / right, Space
    // the Panic destructor (three a game), A aborts the mission (left to the keyboard), P pauses (our menu's pause):
    // X / A or Y / B, RB - as Rox III's. The title (20140): A = S. A name for the table (11140's INPUT): A = RETURN.
    // "PRESS 'SPACE' FOR A NEW GAME" (11550): A. Each key held up to 10 frames: the BASIC reads it once a pass (~2-6
    // frames, longer with a rocket in flight); a fire key held on can't fire twice (one rocket at a time: FI).
    const int line = emu::Peek(0x39) | emu::Peek(0x3A) << 8;
    if (line == 20140) {
      static const PadKey k[] = {{kPadA, RETROK_s, 0, 6}};
      return {k, 1, kPadA};
    }
    if (line == 11140) {
      static const PadKey k[] = {{kPadA, RETROK_RETURN, 0, 6}};
      return {k, 1, kPadA};
    }
    if (line == 11550) {
      static const PadKey k[] = {{kPadA, RETROK_SPACE, 0, 6}};
      return {k, 1, kPadA};
    }
    static const PadKey k[] = {{kPadX, RETROK_v, 0, 30}, {kPadA, RETROK_b, 0, 30}, {kPadY, RETROK_b, 0, 30},
                               {kPadB, RETROK_n, 0, 30}, {kPadRB, RETROK_SPACE, 0, 16}};
    return {k, 5, kPadA | kPadB | kPadX | kPadY | kPadRB, RoxTaken, true};
  }
  if (game == "traxx" && TraxxOptionsShown()) {
    // pursuers, speed, players (fire begins)
    static const PadKey k[] = {{kPadX, RETROK_F1, 0, 6}, {kPadY, RETROK_F3, 0, 6}, {kPadB, RETROK_F5, 0, 6}};
    return {k, 3, kPadX | kPadY | kPadB};
  }
  if (game == "metagalactic_llamas" && Mll20TitleShown()) {
    // the VIC-20's title: X = F1 (the start level), A = F7 (begin; fire does nothing there)
    static const PadKey k[] = {{kPadX, RETROK_F1, 0x0028, 30}, {kPadA, RETROK_F7, 0, 6}};   // (F1 let go when the level steps)
    return {k, 2, kPadA | kPadX};
  }
  if (game == "metagalactic_llamas" && MllTitleShown()) {
    // the title: fire does nothing there - A = F5 (one player, as Start), X = F1 (the start level), Y = F7 (two)
    static const PadKey k[] = {{kPadA, RETROK_F5, 0, 6}, {kPadX, RETROK_F1, 0, 6}, {kPadY, RETROK_F7, 0, 6}};
    return {k, 3, kPadA | kPadX | kPadY};
  }
  if (game == "batalyx") {
    const int scr = BxScreen();
    if (scr == 6) {   // the title: X = F1 the level ($C003), Y = F3 the strobe (the byte at $412F: JMP / RTS)
      static const PadKey k[] = {{kPadX, RETROK_F1, 0xC003, 30}, {kPadY, RETROK_F3, 0x412F, 30}};
      return {k, 2, kPadX | kPadY};
    }
    if (scr == 5) {   // Psychedelia: X = S symmetry, Y = C cursor speed, B = F1 colour (each once: it waits for no key)
      static const PadKey k[] = {{kPadX, RETROK_s, 0, 6}, {kPadY, RETROK_c, 0, 6}, {kPadB, RETROK_F1, 0, 6}};
      return {k, 3, kPadX | kPadY | kPadB};
    }
  }
  if (game == "iridis_alpha") {
    // (decode sheet 6; owner 2026-12-13) the screen by the frame IRQ's handler ($0314): the title $08EE, the game
    // $6B52, the pause game Made in France $41E0. Start is F1 (pause / back) already.
    const uint16_t irq = uint16_t(emu::Peek(0x0314) | emu::Peek(0x0315) << 8);
    if (irq == 0x08EE) {   // the title: X = Space, easy / hard (difficultySelected $4001; it waits for the release)
      static const PadKey k[] = {{kPadX, RETROK_SPACE, 0x4001, 12}};
      return {k, 1, kPadX};
    }
    if (irq == 0x6B52) {   // the game: Y = Space, the progress chart (progressDisplaySelected $60EF; fire leaves it)
      static const PadKey k[] = {{kPadY, RETROK_SPACE, 0x60EF, 12}};
      return {k, 1, kPadY};
    }
    if (irq == 0x41E0) {   // Made in France: LB / RB = N / M, the left / right deflector; Y = Space, the snake's speed
      // (MIF_CheckInputForAddingDeflectors acts on a change of key: a short press each)
      static const PadKey k[] = {{kPadLB, RETROK_n, 0, 6}, {kPadRB, RETROK_m, 0, 6}, {kPadY, RETROK_SPACE, 0, 6}};
      return {k, 3, kPadLB | kPadRB | kPadY};
    }
  }
  if (game == "ancipital") {
    // a room (a5E56 0; $1D while H's hint shows - s5E01): X = H, the hint (the game waits for H's release, shows it,
    // then any key's press and release: a short press each time); LB = D, the music (waits for D's release: let go
    // once a5FF7 flips). X isn't fire there (A / B / RB / RT are).
    const uint8_t mode = emu::Peek(0x5E56);
    if (mode == 0 || mode == 0x1D) {
      static const PadKey k[] = {{kPadX, RETROK_h, 0, 6}, {kPadLB, RETROK_d, 0x5FF7, 12}};
      return {k, 2, kPadX | kPadLB};
    }
    // the title (sC800 sets a5E56 = 1; game over too, which reads no keys): X = F3, the difficulty (a5E57 2 EASY /
    // 3 HARD), Y = F1, the strobe (aC9AA). sC8DE reads $C5 once a pass (~5.3 frames) with no wait for the release -
    // a held key flips it every pass - so let go once the byte flips.
    if (mode == 1) {
      static const PadKey k[] = {{kPadX, RETROK_F3, 0x5E57, 12}, {kPadY, RETROK_F1, 0xC9AA, 12}};
      return {k, 2, kPadX | kPadY};
    }
  }
  return sp;
}
// Deflex V's control helpers (owner 2026-12-14): in the side bars beside the picture, in play (lines 200-650), the
// bat each side's buttons leave on the screen - the VIC's own characters 77 "\" and 78 "/", big - with the buttons.
void DeflexHelpers(SDL_Renderer* ren, const SDL_FRect& pic, int ww, int wh) {
  if (!g_ver || std::string(g_ver->game) != "deflex_v" || !emu::g_native || !emu::Enhanced() || !emu::CanPeek()) return;
  if (emu::Peek(0x3A) == 0xFF) return;
  const int line = emu::Peek(0x39) | emu::Peek(0x3A) << 8;
  if (line < 200 || line > 650) return;
  const float side = pic.x;
  if (side < wh / 12.f) return;   // (no room: the picture fills the width)
  // (the bat each side's buttons poke - N's "/", M's "\" - as the owner wants them shown, 2026-12-14: the ball flips
  // it the moment it lands, and that flip is the bounce the player is choosing)
  static const uint8_t kBats[2][8] = {{0x01, 0x02, 0x04, 0x08, 0x10, 0x20, 0x40, 0x80},    // 78 "/" (LB / A)
                                      {0x80, 0x40, 0x20, 0x10, 0x08, 0x04, 0x02, 0x01}};   // 77 "\" (RB / B)
  const std::string labels[2] = {pads::Say("{LB} / {A}"), pads::Say("{RB} / {B}")};   // (the pad in use)
  const float px = std::floor(std::min(side * 0.6f, wh * 0.3f) / 8.f);   // (a whole number of screen pixels a dot)
  if (px < 1) return;
  // the buttons above the bat, as big as the bar allows
  const float unit = std::max(1.f, std::floor(std::min(wh / 110.f, side * 0.85f / pixfont::TextWidth(labels[0], 1.f))));
  SDL_SetRenderDrawBlendMode(ren, SDL_BLENDMODE_BLEND);
  for (int s = 0; s < 2; ++s) {
    const float cx = s == 0 ? side / 2.f : ww - side / 2.f, cy = wh / 2.f;
    const float x0 = std::floor(cx - px * 4), y0 = std::floor(cy - px * 4);
    SDL_SetRenderDrawColor(ren, 200, 200, 210, 150);
    for (int r = 0; r < 8; ++r)
      for (int c = 0; c < 8; ++c)
        if (kBats[s][r] & (0x80 >> c)) {
          const SDL_FRect d{x0 + c * px, y0 + r * px, px, px};
          SDL_RenderFillRect(ren, &d);
        }
    pixfont::Text(ren, labels[s], cx, y0 - unit * 12.f, unit, pixfont::Col{1.f, 1.f, 1.f}, 1.f);
  }
}

// Superdeflex's (owner 2026-12-15: "like our other deflexes"): in play (lines 200-2499, not 1500-1999) the bat each side's buttons
// put in front of Sid - M's "\" left (LB / A), N's "/" right (RB / B), as the game draws them (the bounce he takes,
// before it flips) - and at the level question (SdfxPickLevel) the level chosen and the buttons.
extern int g_sdfx_level;
extern bool g_sdfx_picking;
void SdfxHelpers(SDL_Renderer* ren, const SDL_FRect& pic, int ww, int wh) {
  if (!g_ver || std::string(g_ver->game) != "super_deflex" || !emu::CanPeek()) return;   // (the level: any version)
  const int line = emu::Peek(23621) | emu::Peek(23622) << 8;
  const float side = pic.x;
  if (side < wh / 12.f) return;   // (no room: the picture fills the width)
  SDL_SetRenderDrawBlendMode(ren, SDL_BLENDMODE_BLEND);
  if (g_sdfx_picking) {
    const std::string lines[2][3] = {{"LEVEL", std::to_string(g_sdfx_level), pads::Say("^ v")},
                                     {pads::Say("{A}"), "START", ""}};
    for (int s = 0; s < 2; ++s) {
      const float cx = s == 0 ? side / 2.f : ww - side / 2.f;
      const float unit = std::max(1.f, std::floor(std::min(wh / 110.f, side * 0.85f / pixfont::TextWidth("LEVEL", 1.f))));
      float y = wh / 2.f - unit * 22.f;
      for (int k = 0; k < 3; ++k) {
        const float u = s == 0 && k == 1 ? unit * 3.f : unit;
        if (!lines[s][k].empty())
          pixfont::Text(ren, lines[s][k], cx, y, u, s == 0 && k == 1 ? pixfont::Col{1.f, 0.35f, 0.3f}
                                                                       : pixfont::Col{1.f, 1.f, 1.f}, 1.f);
        y += u * 12.f;
      }
    }
    return;
  }
  // (the bats: Enhanced, as Deflex V's; in play's lines - not the llama's 1500-1999, which the title runs too)
  if (!SdfxInPlay(line) || (line >= 1500 && line < 2000) || !emu::Enhanced()) return;
  static const uint8_t kBats[2][8] = {{0x80, 0x40, 0x20, 0x10, 0x08, 0x04, 0x02, 0x01},    // "\" (LB / A: M)
                                      {0x01, 0x02, 0x04, 0x08, 0x10, 0x20, 0x40, 0x80}};   // "/" (RB / B: N)
  const std::string labels[2] = {pads::Say("{LB} / {A}"), pads::Say("{RB} / {B}")};
  const float px = std::floor(std::min(side * 0.6f, wh * 0.3f) / 8.f);
  if (px < 1) return;
  const float unit = std::max(1.f, std::floor(std::min(wh / 110.f, side * 0.85f / pixfont::TextWidth(labels[0], 1.f))));
  for (int s = 0; s < 2; ++s) {
    const float cx = s == 0 ? side / 2.f : ww - side / 2.f, cy = wh / 2.f;
    const float x0 = std::floor(cx - px * 4), y0 = std::floor(cy - px * 4);
    SDL_SetRenderDrawColor(ren, 200, 200, 210, 150);
    for (int r = 0; r < 8; ++r)
      for (int c = 0; c < 8; ++c)
        if (kBats[s][r] & (0x80 >> c)) {
          const SDL_FRect d{x0 + c * px, y0 + r * px, px, px};
          SDL_RenderFillRect(ren, &d);
        }
    pixfont::Text(ren, labels[s], cx, y0 - unit * 12.f, unit, pixfont::Col{1.f, 1.f, 1.f}, 1.f);
  }
}

// A number picked at a BASIC game's INPUT with the stick (owner 2026-12-14): typed at the prompt, up / down step it -
// deleted and typed again, held: repeating - and A enters it. Each picker keeps its last number for next time.
//   Deflex V's skill (line 3010: 1 = expert - 20 = easy, from 10).
//   3D Labyrinth's maze (line 81: 1-18, below 1 nothing typed - RETURN alone is the game's random maze).
struct NumberPicker {
  const char* game;
  int line, lo, hi, n;
  bool blank;   // (lo - 1: nothing typed)
  int typed = 0, busy_until = 0, repeat_at = 0;
  bool shown = false, entered = false;
  uint32_t last = 0;
};
NumberPicker g_pickers[] = {{"deflex_v", 3010, 1, 20, 10, false}, {"3d_labyrinth", 81, 1, 18, 0, true}};

void PickNumbers(uint32_t pad_held) {
  for (auto& p : g_pickers) {
    if (!g_ver || std::string(g_ver->game) != p.game || !emu::CanPeek() || emu::Peek(0x3A) == 0xFF ||
        (emu::Peek(0x39) | emu::Peek(0x3A) << 8) != p.line) {
      p.shown = p.entered = false;
      p.last = pad_held;
      continue;
    }
    if (p.entered) continue;   // (RETURN typed: until BASIC has read it)
    const uint32_t pressed = pad_held & ~p.last;
    p.last = pad_held;
    auto type = [&](const std::string& s, int dels) {
      int at = std::max(g_frame_now + 1, p.busy_until);
      for (int k = 0; k < dels; ++k, at += 4) g_keys.push_back({at, int(RETROK_BACKSPACE), 2});
      for (char c : s) {
        g_keys.push_back({at, c == '\r' ? int(RETROK_RETURN) : int(c), 2});
        at += 4;
      }
      p.busy_until = at;
    };
    auto text = [&] { return p.n < p.lo ? std::string() : std::to_string(p.n); };
    if (!p.shown) {   // (once the question is up: the number at the prompt)
      p.shown = true;
      const std::string s = text();
      type(s, 0);
      p.typed = int(s.size());
      continue;
    }
    int step = 0;
    if (pressed & (kPadUp | kPadDown)) step = (pressed & kPadUp) ? 1 : -1, p.repeat_at = g_frame_now + 20;
    else if ((pad_held & (kPadUp | kPadDown)) && g_frame_now >= p.repeat_at && g_frame_now >= p.busy_until)
      step = (pad_held & kPadUp) ? 1 : -1, p.repeat_at = g_frame_now + 6;
    const int low = p.blank ? p.lo - 1 : p.lo;
    if (step && p.n + step >= low && p.n + step <= p.hi && g_frame_now >= p.busy_until - 4) {
      p.n += step;
      const std::string s = text();
      type(s, p.typed);
      p.typed = int(s.size());
    }
    if (pressed & kPadA) {
      type("\r", 0);
      p.entered = true;
    }
  }
}

// Superdeflex: the line that GOSUBed into its music wait (2500-2999, where the title, the level question and the
// instructions' end wait for a key): the GOSUB stack from ERR_SP up (the ROM's GO SUB: 2 bytes the error address,
// then each call's line - 2 bytes - and statement, most recent first). Not found (a GOSUB or RETURN under way):
// the last one found.
int SdfxCaller() {
  static int last = 0;
  if (!emu::CanPeek()) return last;
  const int sp = emu::Peek(23613) | emu::Peek(23614) << 8;
  for (int k = 0, a = sp + 2; k < 8 && a + 2 < 0x10000; ++k, a += 3) {
    const int line = emu::Peek(uint16_t(a)) | emu::Peek(uint16_t(a + 1)) << 8;
    if (line >= 10000) return last;   // (the stack's end marker: 0x3E00 and above)
    if (line < 2500 || line >= 3000) return last = line;
  }
  return last;
}

// Superdeflex's level question (8040: "WHICH LEVEL WILL YOU ENTER ON 1 TO 9", INKEY$ - a digit is the answer at once):
// up / down step a number (owner 2026-12-15) - shown beside the question (native: in its screen, at column 8 of the
// "1 TO 9" row; both: in the side bar, SdfxHelpers) - and A types it. It keeps its last number for next time.
int g_sdfx_level = 1;
bool g_sdfx_picking = false;
void SdfxPickLevel(uint32_t pad_held) {
  static uint32_t last = 0;
  static int typed_at = -1, repeat_at = 0;
  const uint32_t pressed = pad_held & ~last;
  last = pad_held;
  g_sdfx_picking = g_ver && std::string(g_ver->game) == "super_deflex" && emu::CanPeek() && [] {
    const int line = emu::Peek(23621) | emu::Peek(23622) << 8;
    return line >= 2500 && line < 3000 && SdfxCaller() == 8040;
  }();
  if (!g_sdfx_picking) { typed_at = -1; return; }
  if (typed_at >= 0 && g_frame_now < typed_at + 40) return;   // (typed: until BASIC has taken it)
  int step = 0;
  if (pressed & (kPadUp | kPadDown)) step = (pressed & kPadUp) ? 1 : -1, repeat_at = g_frame_now + 20;
  else if ((pad_held & (kPadUp | kPadDown)) && g_frame_now >= repeat_at)
    step = (pad_held & kPadUp) ? 1 : -1, repeat_at = g_frame_now + 8;
  g_sdfx_level = std::clamp(g_sdfx_level + step, 1, 9);
  if (emu::g_native) {   // (in its screen: the "1 TO 9" row's column 8, the digit in the game's font; CLS clears it)
    uint8_t* ram = zxlite::RamW();
    static const uint8_t kOne[6] = {'1', ' ', 'T', ';', ' ', '9'};
    for (int row = 0; row < 24; ++row) {
      bool here = true;
      for (int c = 0; c < 6 && here; ++c) here = zxlite::CellShows(row * 32 + c, kOne[c]);
      if (!here) continue;
      uint8_t b[8];
      zxlite::Glyph(uint8_t('0' + g_sdfx_level), b);
      for (int r = 0; r < 8; ++r)
        ram[0x4000 + ((row & 0x18) << 8) + (r << 8) + ((row & 7) << 5) + 8] = b[r];
      ram[0x5800 + row * 32 + 8] = (ram[0x5800 + row * 32 + 8] & 0x38) | 0x42;   // (red ink, bright)
      break;
    }
  }
  if (pressed & kPadA) {
    g_keys.push_back({g_frame_now + 1, int('0' + g_sdfx_level), 30});
    typed_at = g_frame_now;
  }
}

// Blitzkrieg's two questions (line 6100: GET A$, 1-5 - a digit is the answer at once, nothing shown till then): up /
// down step a number shown at the cursor (ours, in screen RAM; the game prints its own answer over it), A types it.
// Which question: they come in turn (line 10's GOSUB 6000: the difficulty, then the entry level - every game). Each
// keeps its last number for next time.
void PickDigit(uint32_t pad_held) {
  static int n[2] = {1, 1}, typed_at = -1, q = 1;
  static bool was_here = false;
  static uint32_t last = 0;
  const bool here = g_ver && std::string(g_ver->game) == "blitzkrieg" && emu::CanPeek() &&
                    (emu::Peek(0x39) | emu::Peek(0x3A) << 8) == 6100;
  const uint32_t pressed = pad_held & ~last;
  last = pad_held;
  if (!here) {
    typed_at = -1;
    was_here = false;
    return;
  }
  if (!was_here) q ^= 1, was_here = true;   // (the next question)
  size_t size = 0;
  uint8_t* ram = emu::MachineRam(&size);
  const int at = (emu::Peek(0xD1) | emu::Peek(0xD2) << 8) + emu::Peek(0xD3);
  if (!ram || at < 0x1E00 || at >= 0x1E00 + 22 * 23 || size_t(at) >= size) return;
  if (typed_at >= 0 && g_frame_now < typed_at + 30) return;   // (typed: until BASIC has taken it)
  int& k = n[q];
  if (pressed & kPadUp) k = std::min(5, k + 1);
  if (pressed & kPadDown) k = std::max(1, k - 1);
  ram[at] = uint8_t(0x30 + k);   // (the digit's screen code)
  if (pressed & kPadA) {
    g_keys.push_back({g_frame_now + 1, int('0' + k), 2});
    typed_at = g_frame_now;
  }
}

uint32_t PadKeyPresses(uint32_t pad_held) {
  PickNumbers(pad_held);
  PickDigit(pad_held);
  SdfxPickLevel(pad_held);
  static const PadKey* table = nullptr;
  static unsigned key = 0;
  static uint16_t addr = 0;
  static uint8_t was = 0;
  static int until = -1;
  static uint32_t last = 0, held = 0;   // (held: the button a cap -1 key is held for)
  const ScreenPad sp = CurrentScreenPad();
  if (sp.keys != table) table = sp.keys, key = 0, held = 0, last = pad_held;   // (another screen: presses from here on)
  const uint32_t pressed = pad_held & ~last;
  last = pad_held;
  if (key && ((addr && emu::Peek(addr) != was) || (sp.taken && sp.taken(false)) || g_frame_now >= until)) key = 0;
  if (key && held) {   // (let go - or another of the screen's buttons pressed: that one now)
    uint32_t others = 0;
    for (int i = 0; i < sp.n; ++i) others |= sp.keys[i].button;
    if (!(pad_held & held) || (pressed & others & ~held)) key = 0;
  }
  if (key && sp.latest)
    for (int i = 0; i < sp.n; ++i)
      if (pressed & sp.keys[i].button) key = 0;
  if (!key) held = 0;
  if (!key)
    for (int i = 0; i < sp.n; ++i)
      if (pressed & sp.keys[i].button) {
        if (sp.keys[i].text) {   // a string, typed a key every 8 frames (each held 5; with a cap, each cap + 10)
          int at = g_frame_now + 1;
          const int hold = sp.keys[i].cap > 0 ? sp.keys[i].cap : 5, step = sp.keys[i].cap > 0 ? hold + 10 : 8;
          for (const char* t = sp.keys[i].text; *t; ++t, at += step) {
            if (*t == '?') {
              g_keys.push_back({at, int(RETROK_LSHIFT), 5});
              g_keys.push_back({at, int('/'), 5});
              continue;
            }
            const unsigned k = *t == '\r' ? unsigned(RETROK_RETURN) : RetroKByName(std::string(1, *t));
            if (k) g_keys.push_back({at, int(k), hold});
          }
          break;
        }
        key = sp.keys[i].key, addr = sp.keys[i].watch;
        until = sp.keys[i].cap < 0 ? INT_MAX : g_frame_now + sp.keys[i].cap;
        held = sp.keys[i].cap < 0 ? sp.keys[i].button : 0;
        was = addr ? emu::Peek(addr) : 0;
        if (sp.taken) sp.taken(true);
        break;
      }
  g_pad_key = key;
  return pad_held & ~sp.not_fire;
}

// Batalyx's sub-game switcher (owner 2026-12-10). The game picks its sub-games on keys 1-6 (title and play alike;
// it remembers each one's state). Held RB pauses and shows a radial menu of the six, the left stick points at one,
// letting go of RB switches to it; LB steps to the next one. The key is typed until selectedSubGame $40D9 changes
// (the dissolve follows) or 40 frames pass. Not on the game-over sequence. RB / LB are not fire in Batalyx.
// The screen: the raster chain's first handler (rasterJumpTable lo $410A / hi $4116, index 0).
const std::vector<std::string> kBxNames = {"HALLUCIN-O-BOMBLETS", "AMC II", "IRIDIS BASE",
                                           "CIPPY ON THE RUN", "SYNCRO II", "PSYCHEDELIA"};
struct BxSwitch {
  bool open = false;
  int hi = -1, cur = -1;
  uint32_t last = 0;
  int key_until = -1;
  uint8_t key_was = 0;
} g_bx;

// -1: not a screen that takes 1-6 (not Batalyx, loading, game over); 6: the title; else the sub-game in play.
int BxScreen() {
  if (!g_ver || std::string(g_ver->game) != "batalyx" || !emu::CanPeek()) return -1;
  const uint16_t h = uint16_t(emu::Peek(0x410A) | emu::Peek(0x4116) << 8);
  static const uint16_t kHandler[6] = {0xAB82, 0x6196, 0x4413, 0x08F4, 0xA342, 0x78C5};
  if (h == 0xC055) return 6;
  for (int i = 0; i < 6; ++i)
    if (h == kHandler[i]) return emu::Peek(0x40D9) == i ? i : -1;
  return -1;
}

void BxType(int game) {
  g_switch_key = unsigned('1' + game);
  g_bx.key_until = g_frame_now + 40;
  g_bx.key_was = emu::Peek(0x40D9);
}

// Once a frame (before the frame runs): held = the pad's buttons, (sx, sy) the left stick. True while paused.
bool BxSwitchStep(uint32_t held, float sx, float sy) {
  constexpr uint32_t kLB = 1u << 4, kRB = 1u << 5;
  if (g_switch_key && (emu::Peek(0x40D9) != g_bx.key_was || g_frame_now >= g_bx.key_until)) g_switch_key = 0;
  const uint32_t pressed = held & ~g_bx.last;
  g_bx.last = held;
  const int scr = BxScreen();
  if (scr < 0) { g_bx.open = false; return false; }
  if (!g_bx.open && (pressed & kRB) && !g_switch_key) {
    g_bx.open = true;
    g_bx.cur = scr < 6 ? scr : -1;
    g_bx.hi = g_bx.cur;
  }
  if (g_bx.open) {
    g_bx.hi = radial::Pick(sx, sy, 6, g_bx.hi);
    if (held & kRB) return true;
    g_bx.open = false;   // (let go: switch, unless it's the one in play - the game ignores that anyway)
    if (g_bx.hi >= 0 && g_bx.hi != g_bx.cur) BxType(g_bx.hi);
    return false;
  }
  if ((pressed & kLB) && !g_switch_key) BxType(scr < 6 ? (scr + 1) % 6 : 0);
  return false;
}

// Mama Llama: a real pause (owner 2026-12-11, "Finally playable"). The game's own P only makes the aliens harmless
// (the border red; everything still moves). In a wave (a6D24 = 0) the pad's Start function toggles ours: the frames
// not run (as Batalyx's switcher) - the game, its clock and its sound stopped where they are. Any version (it changes
// nothing in the game). Start does nothing else in a wave (its key F1 isn't one of the wave's: decode sheet 2).
struct MlPause { bool on = false, was = false; } g_mlp;
bool MamaWave() { return g_ver && std::string(g_ver->game) == "mama_llama" && emu::CanPeek() && emu::Peek(0x6D24) == 0; }
bool MamaPauseStep(uint32_t held) {
  const bool start = controls::FnHeld(held, kStartKey), press = start && !g_mlp.was;
  g_mlp.was = start;
  if (!MamaWave()) { g_mlp.on = false; return false; }
  if (press) g_mlp.on = !g_mlp.on;
  return g_mlp.on;
}

uint32_t ScriptedPadBits() {
  uint32_t m = 0;
  for (auto& t : g_padbtns)
    if (g_frame_now >= t.frame && g_frame_now < t.frame + t.len) m |= 1u << t.what;
  return m;
}
void ScriptedStickAt(float* x, float* y) {
  for (const auto& s : g_sticks)
    if (g_frame_now >= s.frame && g_frame_now < s.frame + s.len) *x = s.x, *y = s.y;
}

// Mama Llama's map (mode a6D24 = 1; Enhanced - owner 2026-12-10: "hard to pick a square on purpose"): s4A84 acts on
// the stick at once (an arrow a cell, or with fire a row / column slid), then pauses ~3.6 frames (j4A9C) and reads it
// again - held, it stepped every 4-5 frames, so a push a little long went a square too far. Here a push is a 2-frame
// pulse = one step (or one slide); held, it repeats after 14 frames, then every 6 (a menu's repeat). One axis at a
// time (the game takes left / right before up / down anyway): the d-pad, else the stick past half way, its larger axis.
// (Run-ahead asks again for each frame it runs on - CtrlAheadButtons - so its prediction sees the pulse end too.)
uint16_t MamaMapStick(uint16_t b, float sx, float sy, int pdx, int pdy) {
  if (emu::Peek(0x6D24) != 1) { g_mms = MapStick{}, g_mms_on = false; return b; }
  int d = -1;
  if (pdx) d = pdx < 0 ? lr::LEFT : lr::RIGHT;
  else if (pdy) d = pdy < 0 ? lr::UP : lr::DOWN;
  else if (std::max(std::fabs(sx), std::fabs(sy)) > 0.5f)
    d = std::fabs(sx) >= std::fabs(sy) ? (sx < 0 ? lr::LEFT : lr::RIGHT) : (sy < 0 ? lr::UP : lr::DOWN);
  g_mms_on = true;
  g_mms_dir = d;
  return uint16_t((b & ~kStickDirs) | MamaMapPulse(d));
}

// Mama Llama's twin-stick droid (owner 2026-12-11; native, Enhanced, setting ml_droid = twin; in a wave, a6D24 = 0).
// The game reads port 2 ($DC00) at ten places; in a wave the KillDroid's are the fire read at $4550 (every 80 passes:
// fire -> a496A, the droid on) and the zapper's two in the IRQ ($531A up / down, $5355 left / right: its velocity).
// Those three see the right stick (pushed = fire + its direction, 8-way); the llamas' five ($457B / $45D4 speed,
// $4594 jump, $45A9 / $490F sit) see the left stick and never fire - so they run, jump and sit while the droid flies
// (the original: "while you hold fire the llamas can't jump or sit"). The game's own rule stays: the droid can't come
// on while the llamas sit (s4947). Fire (A) with the right stick idle: the original control - the left stick flies it.
// The right stick's input, analog (owner 2026-12-11: "can the pure input from the pad be true analog rather than a
// digital 8-way input? ... 1-1 stick/droid input would be boring" - the movement stays the game's). The game reads its
// stick for the droid's X only on frames its counter a5382 is 1 (j5344, in the IRQ once a frame: then reloaded from
// a54B4 = XI), Y when a54B3 is 1 (j52E8; a54B5 = YI): held, that axis's velocity changes by 1; not held, its spring
// pulls toward the middle ($60) instead (j5259). So on each frame it will read an axis the direction is given in the
// stick's share of those reads (that component past the dead zone, 0-1: an error accumulator - exact, no noise): any
// angle and any push reach the game's own movement - its inertia, spring and top speeds untouched. A full push is
// the 8-way input's; a light one mixes the game's acceleration with its spring. ml_droid = "twin": the 8-way input.
struct DroidInput { float ex = 0.5f, ey = 0.5f; } g_droid_in;
uint16_t MamaTwinStick(uint16_t b, float rx, float ry) {
  static const uint16_t kDroidReads[] = {0x4550, 0x531A, 0x5355};
  constexpr uint16_t kFireBit = 1u << lr::B;
  const std::string mode = settings::Str("ml_droid", "analog");
  const bool on = emu::g_native && emu::Enhanced() && emu::CanPeek() && emu::Peek(0x6D24) == 0 &&
                  (mode == "analog" || mode == "twin");
  if (!on) { c64lite::SetJoystickAt(nullptr, 0, 0); g_droid_in = DroidInput{}; return b; }
  uint16_t droid = 0;
  const float r = std::hypot(rx, ry);
  const float dz = float(std::clamp(settings::Num("stick_inner", 0.24), 0.02, 0.6));
  if (r > dz && mode == "analog") {
    droid = kFireBit;
    const float mag = std::min(1.f, (r - dz) / (1.f - dz)), ux = rx / r * mag, uy = ry / r * mag;
    if (emu::Peek(0x5382) == 1) {   // (this frame's IRQ reads X)
      g_droid_in.ex += std::fabs(ux);
      if (g_droid_in.ex >= 1.f) g_droid_in.ex -= 1.f, droid |= uint16_t(1u << (ux < 0 ? lr::LEFT : lr::RIGHT));
    }
    if (emu::Peek(0x54B3) == 1) {   // (... Y)
      g_droid_in.ey += std::fabs(uy);
      if (g_droid_in.ey >= 1.f) g_droid_in.ey -= 1.f, droid |= uint16_t(1u << (uy < 0 ? lr::UP : lr::DOWN));
    }
  } else if (r > dz) {
    droid = kFireBit;
    if (std::fabs(rx) > 0.383f * r) droid |= 1u << (rx < 0 ? lr::LEFT : lr::RIGHT);   // (8 ways: 22.5 degrees)
    if (std::fabs(ry) > 0.383f * r) droid |= 1u << (ry < 0 ? lr::UP : lr::DOWN);
  } else if (b & kFireBit) {
    droid = b & (kFireBit | kStickDirs);
    b &= ~kStickDirs;
  }
  if (r <= dz) g_droid_in = DroidInput{};
  c64lite::SetJoystickAt(kDroidReads, 3, droid);
  return uint16_t(b & ~kFireBit);
}

// Mama Llama's map: pick a square (owner 2026-12-11, "Finally playable": "Direct square grid picking could work on
// the menu with the dpad with a cell highlight of our own. It would begin on the home square and the player could move
// it to where they want, but still need to avoid the nogo squares. Selecting it would then make the grid shuffle
// everything down to the lower right, basically the route we took in reverse.") Native, Enhanced, ml_pick = on.
// The d-pad moves our highlight a square (a menu's repeat; wrapping as the game's slides do), from the home square
// (cell 99, bottom right) each time the map comes back; stepping back onto the last square takes that step off the
// route. A (fire) with no direction: the route replayed backwards as the game's own slides - each step's row (a step
// left / right) or column (up / down) slid one cell the other way, which brings the picked square one step back along
// the route; after the last it is home. The game does every slide (fire + a direction, j4B65 / j4C21): its penalty
// rules, time and redraw as ever, so a route over No Go squares drags them through home and costs. Its cursor
// arrows (a4A83 the row, a4A82 the column) are put on the slide's row / column first (their old blocks blanked as
// s4B3E does: $68-$6B) - the arrow moves themselves free. A slide: arrows set, fire + direction held 2 frames (the
// game acts on its first read, then j4A9C's ~3.6-frame pause), 4 frames let go. The left stick still moves the
// game's arrows, A + it slides as before; the d-pad no longer moves the arrows.
struct MamaPick {
  int col = 9, row = 9;
  std::vector<int> route;   // the squares passed (row * 10 + col), home first; the highlight's own square not in it
  int dir = -1, held = 0;   // (the d-pad's repeat)
  bool a_was = false;
  int t = -1;               // the replay: this slide's frame (-1: not replaying)
  int tries = 0;            // (this slide's: one the game missed - busy - is done again)
  uint8_t tgt[4] = {};      // the picked square's bytes (the four grid arrays): followed slide by slide
  int clear = 0;            // the free move out of home: 0 none, else the direction (lr:: + 1) - see MamaPickStep
  unsigned then = 0;        // the direct plant (owner 2026-12-11): the key typed once the square is home (F3 / F5)
  bool y_was = false, b_was = false;
  int key_until = -1;
  uint8_t key_was = 0;
  bool on_map = false;
} g_pick;
constexpr uint16_t kMlGrid[4] = {0x7C70, 0x7CD4, 0x7D38, 0x7D9C};   // the grid's arrays (100 each, slid together)
bool MamaCellIs(int cell, const uint8_t* v) {
  for (int k = 0; k < 4; ++k)
    if (emu::Peek(uint16_t(kMlGrid[k] + cell)) != v[k]) return false;
  return true;
}
bool MamaNoGo(int cell) { return (emu::Peek(uint16_t(0x7D9C + cell)) & 0x70) == 0x50; }   // (s4FED's test)
bool MamaPickBusy() { return g_pick.t >= 0; }
bool MamaPickHolds() { return g_pick.on_map && (g_pick.t >= 0 || !g_pick.route.empty() || g_pick_key); }
bool MamaPickOn() { return emu::g_native && settings::Str("ml_pick", "on") == "on"; }
void MamaPickShow() {
  mlview::SetPick(g_pick.on_map, g_pick.col, g_pick.row, g_pick.route.data(), int(g_pick.route.size()));
}
void MamaArrowTo(bool row_arrow, int v) {   // the game's arrow to v: its old block blanked, as s4B3E does
  uint8_t* ram = WritableRam();
  if (!ram) return;
  const uint16_t var = row_arrow ? 0x4A83 : 0x4A82;
  const int old = ram[var];
  if (old == v) return;
  const int at = row_arrow ? 2 * old * 40 : 20 * 40 + 2 + 2 * old;
  for (int k = 0; k < 4; ++k) ram[0x0400 + at + (k & 1) * 40 + (k >> 1)] = uint8_t(0x68 + k);
  ram[var] = uint8_t(v);
}
uint16_t MamaPickStep(uint16_t b, int pdx, int pdy, bool a, bool y, bool bb) {
  const bool on = emu::g_native && emu::Enhanced() && emu::CanPeek() && WritableRam() &&
                  settings::Str("ml_pick", "on") == "on";
  if (g_pick_key && (emu::Peek(0x7DFF) != g_pick.key_was || g_frame_now >= g_pick.key_until || !on ||
                     emu::Peek(0x6D24) != 1))
    g_pick_key = 0;   // (typed until the game acted on it - home's square changed - or 12 frames)
  const bool y_press = y && !g_pick.y_was, b_press = bb && !g_pick.b_was;
  g_pick.y_was = y, g_pick.b_was = bb;
  if (!on || !mlview::OnMap()) {
    if (g_pick.on_map || g_pick.t >= 0) g_pick = MamaPick{}, MamaPickShow();
    return b;
  }
  if (!g_pick.on_map) {
    g_pick = MamaPick{}, g_pick.on_map = true, g_pick.a_was = a;
    // Back from a wave its No Go sits on home, and the game counts a penalty after every slide that leaves one there
    // (s4FED: cell 99's type 5) - the book: "rotate it out first - that move is free". Made for the player: home's
    // row slid right (cell 98 comes home), or if that one is a No Go too its column down (89), else the row anyway.
    if (MamaNoGo(99)) g_pick.clear = (!MamaNoGo(98) || MamaNoGo(89) ? lr::RIGHT : lr::DOWN) + 1, g_pick.t = 0;
  }
  if (g_pick.t >= 0) {   // a slide: the free move out of home, or the replay's next
    const bool clearing = g_pick.clear != 0;
    int d = 0, line = 9, pc = 9, pr = 9;
    bool across = true;
    if (clearing) {
      d = g_pick.clear - 1, across = d == lr::RIGHT;
      if (g_pick.t == 0 && g_pick.tries == 0)
        for (int k = 0; k < 4; ++k) g_pick.tgt[k] = emu::Peek(uint16_t(kMlGrid[k] + 99));   // (home's: to see it go)
    } else {
      const int prev = g_pick.route.back();
      pc = prev % 10, pr = prev / 10;
      const int dx = (g_pick.col - pc + 10) % 10, dy = (g_pick.row - pr + 10) % 10;   // 1: the step went right / down
      across = dx != 0;
      d = across ? (dx == 1 ? lr::LEFT : lr::RIGHT) : (dy == 1 ? lr::UP : lr::DOWN);
      line = across ? g_pick.row : g_pick.col;
      if (g_pick.t == 0 && g_pick.tries == 0)
        for (int k = 0; k < 4; ++k) g_pick.tgt[k] = emu::Peek(uint16_t(kMlGrid[k] + g_pick.row * 10 + g_pick.col));
    }
    const int t = g_pick.t++;
    b &= uint16_t(~(kStickDirs | 1u << lr::B));
    if (t <= 1) MamaArrowTo(across, line);   // (twice: a pass part-way through s4AE0)
    if (t == 1 || t == 2) b |= uint16_t(1u << lr::B | 1u << d);
    if (t == 6) {
      // (the clear: done once home's square left - a No Go come home in its place is the game's penalty, as by hand)
      const bool done = clearing ? !MamaCellIs(99, g_pick.tgt) : MamaCellIs(pr * 10 + pc, g_pick.tgt);
      if (done || ++g_pick.tries > 20) {
        if (!done || clearing) {   // (missed 20 times - the map busy or gone - or the clear made: stop)
          g_pick.clear = 0, g_pick.t = -1, g_pick.tries = 0;
          if (!done) g_pick.route.clear(), g_pick.col = 9, g_pick.row = 9;
        } else {
          g_pick.col = pc, g_pick.row = pr;
          g_pick.route.pop_back();
          g_pick.tries = 0;
          g_pick.t = g_pick.route.empty() ? -1 : 0;
          if (g_pick.t < 0 && g_pick.then) {   // home: the device planted / collected by the game's own key
            g_pick_key = g_pick.then, g_pick.key_was = emu::Peek(0x7DFF), g_pick.key_until = g_frame_now + 12;
            g_pick.then = 0;
          }
        }
        if (g_pick.t < 0) g_pick.a_was = a;
      } else {
        g_pick.t = 0;   // again
      }
    }
    MamaPickShow();
    return b;
  }
  int d = -1;
  if (pdx) d = pdx < 0 ? 0 : 1;
  else if (pdy) d = pdy < 0 ? 2 : 3;
  bool step = false;
  if (d != g_pick.dir) g_pick.dir = d, g_pick.held = 0, step = d >= 0;
  else if (d >= 0 && ++g_pick.held >= 14) step = (g_pick.held - 14) % 6 == 0;
  if (step) {
    const int nc = (g_pick.col + (d == 0 ? 9 : d == 1 ? 1 : 0)) % 10;
    const int nr = (g_pick.row + (d == 2 ? 9 : d == 3 ? 1 : 0)) % 10;
    if (!g_pick.route.empty() && g_pick.route.back() == nr * 10 + nc) g_pick.route.pop_back();
    else if (g_pick.route.size() < 64) g_pick.route.push_back(g_pick.row * 10 + g_pick.col);
    else return b;
    g_pick.col = nc, g_pick.row = nr;
  }
  // A alone (no direction from the stick or the d-pad): go
  const bool a_press = a && !g_pick.a_was;
  g_pick.a_was = a;
  if (a_press && !(b & kStickDirs) && d < 0 && !g_pick.route.empty()) {
    g_pick.t = 0;
    b &= uint16_t(~(kStickDirs | 1u << lr::B));
  }
  // Y / B with a route (owner 2026-12-11, "Direct Plant then shuffle that tile back to the home square"): the same
  // slides, then F3 / F5 typed on it - the device planted (or a square's own device collected) by the game, and the
  // highlight back home to pick the next. Only where the game would do it: s4F01 plants a retroGenesis on any square
  // but an antiGenesis one, with one in stock (a4CFA), and collects its own; antiGenesis alike (a4CF9, type 7 refused).
  // Not on a No Go (the game would - pointless: it would count the No Go down and give it back). The readout says why.
  if ((y_press || b_press) && g_pick.t < 0 && !g_pick.route.empty() && !g_pick_key) {
    const int type = (emu::Peek(uint16_t(0x7D9C + g_pick.row * 10 + g_pick.col)) >> 4) & 7;
    const bool retro = y_press;
    const bool ok = retro ? (type == 7 || (type < 5 && emu::Peek(0x4CFA) > 0))
                          : (type == 6 || (type < 5 && emu::Peek(0x4CF9) > 0));
    if (ok) {
      g_pick.then = retro ? RETROK_F3 : RETROK_F5;
      g_pick.t = 0;
      b &= uint16_t(~(kStickDirs | 1u << lr::B));
    }
  }
  MamaPickShow();
  return b;
}

// The d-pad or either stick (past half way, its main axis) as kPadUp / Right / Down / Left (tests: --dpad, --stick).
uint32_t PadDirections(SDL_Gamepad* pad) {
  float x = 0, y = 0;
  if (pad) {
    x = SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_LEFT) ? -1.f : SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_RIGHT) ? 1.f : 0.f;
    y = SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_UP) ? -1.f : SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_DOWN) ? 1.f : 0.f;
    for (auto [ax, ay] : {std::pair{SDL_GAMEPAD_AXIS_LEFTX, SDL_GAMEPAD_AXIS_LEFTY},
                          std::pair{SDL_GAMEPAD_AXIS_RIGHTX, SDL_GAMEPAD_AXIS_RIGHTY}}) {
      const float sx = SDL_GetGamepadAxis(pad, ax) / 32767.f, sy = SDL_GetGamepadAxis(pad, ay) / 32767.f;
      if (std::max(std::fabs(sx), std::fabs(sy)) > std::max(std::fabs(x), std::fabs(y))) x = sx, y = sy;
    }
  }
  for (const auto& d : g_dpads)
    if (g_frame_now >= d.frame && g_frame_now < d.frame + d.len) x = float(d.dx), y = float(d.dy);
  for (const auto& s : g_sticks)
    if (g_frame_now >= s.frame && g_frame_now < s.frame + s.len) x = s.x, y = s.y;
  if (std::max(std::fabs(x), std::fabs(y)) < 0.5f) return 0;
  if (std::fabs(x) > std::fabs(y)) return x > 0 ? kPadRight : kPadLeft;
  return y > 0 ? kPadDown : kPadUp;
}

// Laser Zone C64's second joystick (owner 2026-12-14: "both, right stick and a second pad"). The game reads two ports
// for its two guns: s8363 reads $DC00 + $0F into $0D and $DC00 + $10 into $11 (0: port 2, 1: port 1); j9070 sets them
// per mode - SOLO both 1; COMPETITION with JOYSTICKS 2: player 2's turn both 0; CO OPERATIVE $0F 1 / $10 0, a gun a
// stick. Port 2 gets:
//   - a second controller, if one is connected: its left stick / d-pad and fire (its own bindings); the first pad stays
//     player 1's (pads::HoldCurrent - player 2's presses don't take its slot);
//   - else, co-operative: the first pad's right stick, fire on RB / RT (which then fire only that gun); a turn on port 2
//     alone: the first pad itself.
bool g_lz_coop = false;   // (the first pad's right stick is the second gun, now)
uint16_t LaserZoneSecondStick(SDL_Gamepad* pad, uint16_t b, uint32_t raw_held) {
  g_lz_coop = false;
  if (!g_ver || std::string(g_ver->game) != "laser_zone" || g_ver->system != games8::System::C64 || !emu::CanPeek())
    return b;
  SDL_Gamepad* pad2 = pad ? pads::Other(pad) : nullptr;
  pads::HoldCurrent(pad2 != nullptr);
  const bool title = LzTitleShown();
  const int p0 = emu::Peek(0x0F), p1 = emu::Peek(0x10);
  const bool coop = !title && p0 != p1, port2_only = !title && p0 == 0 && p1 == 0;
  uint16_t b2 = 0;
  g_lz_coop = coop && !pad2;
  if (pad2) {
    const uint32_t h2 = controls::Held(pad2);
    const float x = SDL_GetGamepadAxis(pad2, SDL_GAMEPAD_AXIS_LEFTX) / 32767.f;
    const float y = SDL_GetGamepadAxis(pad2, SDL_GAMEPAD_AXIS_LEFTY) / 32767.f;
    b2 = PlainDirections(x, y);   // (StickDirections' pulses are player 1's state: one stick only)
    if (SDL_GetGamepadButton(pad2, SDL_GAMEPAD_BUTTON_DPAD_UP)) b2 |= 1u << lr::UP;
    if (SDL_GetGamepadButton(pad2, SDL_GAMEPAD_BUTTON_DPAD_DOWN)) b2 |= 1u << lr::DOWN;
    if (SDL_GetGamepadButton(pad2, SDL_GAMEPAD_BUTTON_DPAD_LEFT)) b2 |= 1u << lr::LEFT;
    if (SDL_GetGamepadButton(pad2, SDL_GAMEPAD_BUTTON_DPAD_RIGHT)) b2 |= 1u << lr::RIGHT;
    if (controls::FnHeld(h2, kFire)) b2 |= 1u << lr::B;
  } else if (coop) {
    float rx = 0, ry = 0;
    if (pad) {
      rx = SDL_GetGamepadAxis(pad, SDL_GAMEPAD_AXIS_RIGHTX) / 32767.f;
      ry = SDL_GetGamepadAxis(pad, SDL_GAMEPAD_AXIS_RIGHTY) / 32767.f;
    }
    for (const auto& s : g_rsticks)
      if (g_frame_now >= s.frame && g_frame_now < s.frame + s.len) rx = s.x, ry = s.y;
    b2 = PlainDirections(rx, ry);
    constexpr uint32_t kRight = 1u << 5 | 1u << 7;   // RB, RT
    if (raw_held & kRight) {
      b2 |= 1u << lr::B;
      if (!controls::FnHeld(raw_held & ~kRight, kFire)) b &= uint16_t(~(1u << lr::B));   // (only that gun)
    }
  } else if (port2_only) {
    b2 = b;
  }
  emu::SetButtons2(b2);
  return b;
}

// Traxx's early turn (owner 2026-12-14; native, Enhanced). The runner moves a cell a step only while the stick is held,
// and only the ways the rail under it allows (j2620: $2602 the char under it - $50 up / down, $51 left / right, else
// the junction table $2348: char, up, right, down, left; masked with the stick's $0A) - a direction it can't take there
// stops it dead, so a turn had to be pushed exactly on the crossing. Now a push it can't take yet keeps it going the way
// it was moving ($2603: 0 up, 1 right, 2 down, 3 left) while that's open, and the turn is taken at the crossing. Let go:
// it stops, as before; a dead end: it stops.
uint16_t TraxxEarlyTurn(uint16_t b) {
  if (!emu::g_native || !emu::Enhanced() || !g_ver || std::string(g_ver->game) != "traxx" || !emu::CanPeek())
    return b;
  constexpr uint16_t U = 1u << lr::UP, R = 1u << lr::RIGHT, D = 1u << lr::DOWN, L = 1u << lr::LEFT;
  const uint16_t want = b & (U | R | D | L);
  if (!want) return b;
  const uint8_t under = emu::Peek(0x2602);
  uint16_t open = 0;
  if (under == 0x50) open = U | D;
  else if (under == 0x51) open = L | R;
  else
    for (int i = 0; i < 12; ++i)
      if (emu::Peek(uint16_t(0x2348 + 5 * i)) == under) {
        if (emu::Peek(uint16_t(0x2349 + 5 * i))) open |= U;
        if (emu::Peek(uint16_t(0x234A + 5 * i))) open |= R;
        if (emu::Peek(uint16_t(0x234B + 5 * i))) open |= D;
        if (emu::Peek(uint16_t(0x234C + 5 * i))) open |= L;
        break;
      }
  if (!open || (want & open)) return b;   // (not on the rails yet, or the push can be taken: as it is)
  static constexpr uint16_t kWas[4] = {U, R, D, L};
  const uint8_t dir = emu::Peek(0x2603);
  if (dir > 3 || !(kWas[dir] & open)) return b;   // (a dead end that way: it stops, as the game has it)
  return uint16_t((b & ~(U | R | D | L)) | kWas[dir]);
}

uint16_t ReadPad(SDL_Gamepad* pad, const bool* keys) {
  uint16_t b = 0;
  uint32_t pad_held = controls::Held(pad);
  for (auto& t : g_padbtns)
    if (g_frame_now >= t.frame && g_frame_now < t.frame + t.len) pad_held |= 1u << t.what;
  const uint32_t raw_held = pad_held;
  emu::g_pad_raw = raw_held;
  {   // the directions as keys (the Torus demos', 3D Labyrinth's, Deflex V's and Blitzkrieg's tables: none reads the
      // joystick)
    const std::string game = g_ver->game;
    if (game == "torus" || game == "torus_two" || game == "3d_labyrinth" || game == "deflex_v" || game == "blitzkrieg" ||
        game == "super_deflex" || game == "headbangers_heaven")
      pad_held |= PadDirections(pad);
  }
  pad_held = PadKeyPresses(pad_held);
  if (std::string(g_ver->game) == "batalyx") pad_held &= ~(1u << 4 | 1u << 5);   // (LB / RB: the switcher)
  auto fn_held = [&](int f) {
    if (controls::FnHeld(pad_held, f)) return true;
    for (auto& t : g_fns)
      if (t.what == f && g_frame_now >= t.frame && g_frame_now < t.frame + t.len) return true;
    return false;
  };
  // fire: RetroPad B (VICE, Atari800); A on Fuse (its B is "up")
  const bool fire_a = g_ver->system == games8::System::Spectrum;
  if (fn_held(kFire)) b |= 1u << (fire_a ? lr::A : lr::B);
  // Abductor's autofire (owner 2026-12-14; Enhanced): it fires when fire is down, $10 (its latch) clear and no shot
  // in flight; firing sets $10 until fire is let go ($1288). Held fire is let go for the game whenever $10 is set, so
  // the next shot leaves the moment the last one ends.
  if (emu::Enhanced() && std::string(g_ver->game) == "abductor" && emu::CanPeek() && emu::Peek(0x10) != 0)
    b &= uint16_t(~(1u << lr::B));
  const bool start = fn_held(kStartKey) && !MamaWave();   // (Mama Llama's wave: Start is our pause)
  // (Return of the Mutant Camels reads no keys at all - the stick only: its title and wave select start on fire, so
  // Start is fire)
  if (start && std::string(g_ver->game) == "romc") b |= 1u << lr::B;
  // ("PRESS FIRE TO BEGIN"; F1 is its level. Not on its BASIC opening: Space there, and VICE takes no key while fire
  // is held)
  if (start && std::string(g_ver->game) == "defenda" && !DefendaLoadingShown()) b |= 1u << lr::B;
  if (!g_ver->pad_keys.empty()) {
    // typed on the button's release: Voidrunner ZX ignores keys at GAME OVER while fire is still held
    static bool was = false;
    const bool now = start || fn_held(kFire);
    if (was && !now) PadKeys();
    was = now;
  } else {
    // (Hover Bovver's options screen reads the keys only every ~15 frames: a tap is held for 30. Fire there is F7
    // too - on the options screen (HbOptionsShown): fire starts it, as every other game.
    // F7 goes once fire is let go: port 1's fire shares the keyboard's lines, so with it held F7 reads as another key)
    static int start_until = -1;
    static bool hb_fire_pending = false;
    const bool hb = std::string(g_ver->game) == "hover_bovver" && g_ver->system == games8::System::C64;
    if (hb && fn_held(kFire) && HbOptionsShown()) hb_fire_pending = true;
    bool hb_fire_start = false;
    if (hb_fire_pending && !fn_held(kFire)) hb_fire_pending = false, hb_fire_start = true;
    if ((start || hb_fire_start) && hb) start_until = g_frame_now + 30;
    g_start_held = start || g_frame_now < start_until;
  }
  float stick_x = 0, stick_y = 0;
  if (pad) {
    stick_x = SDL_GetGamepadAxis(pad, SDL_GAMEPAD_AXIS_LEFTX) / 32767.f;
    stick_y = SDL_GetGamepadAxis(pad, SDL_GAMEPAD_AXIS_LEFTY) / 32767.f;
  }
  for (const auto& s : g_sticks)
    if (g_frame_now >= s.frame && g_frame_now < s.frame + s.len) stick_x = s.x, stick_y = s.y;
  int pad_dx = 0, pad_dy = 0;
  if (pad) {
    pad_dy = SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_UP) ? -1 : SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_DOWN) ? 1 : 0;
    pad_dx = SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_LEFT) ? -1 : SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_RIGHT) ? 1 : 0;
  }
  for (const auto& d : g_dpads)
    if (g_frame_now >= d.frame && g_frame_now < d.frame + d.len) pad_dx = d.dx, pad_dy = d.dy;
  if (g_frame_now >= 0 && size_t(g_frame_now) < g_replay.size()) {
    const ReplayRow& r = g_replay[size_t(g_frame_now)];
    stick_x = r.x, stick_y = r.y, pad_dx = r.dx, pad_dy = r.dy;
    if (r.fire) b |= 1u << (fire_a ? lr::A : lr::B);
  }
  if (emu::Piloted()) {   // the stick's speeds to the pilot (emu::SetPilot); the d-pad as directions
    // (the C64 only for now: the owner is happy with the C16 as it is)
    const bool released = emu::g_m == &emu::kC64Voidrunner && CatchRelease(std::hypot(stick_x, stick_y));
    PilotSpeeds(released ? 0.f : stick_x, released ? 0.f : stick_y, &emu::g_pilot_sx, &emu::g_pilot_sy);
    g_grid_out = 0;
    if (pad_dy) b |= 1u << (pad_dy < 0 ? lr::UP : lr::DOWN);
    if (pad_dx) b |= 1u << (pad_dx < 0 ? lr::LEFT : lr::RIGHT);
  } else if (UseGrid()) {
    g_grid_in = {stick_x, stick_y, pad_dx, pad_dy};
    g_grid_out = UseTaps() ? TapDirections() : GridDirections();
    b |= g_grid_out;
  } else {
    g_grid_out = 0;
    static stick::EightWay eight;
    const float diag = StickDiagonals();
    if (diag > 0) {
      int dx = 0, dy = 0;
      eight.diag_deg = diag;
      const float inner = float(std::clamp(settings::Num("stick_inner", 0.24), 0.02, 0.6));
      eight.on = inner + 0.21f, eight.off = inner + 0.08f;   // (0.45 / 0.32)
      eight.Update(stick_x, stick_y, &dx, &dy);
      if (dx) b |= 1u << (dx < 0 ? lr::LEFT : lr::RIGHT);
      if (dy) b |= 1u << (dy < 0 ? lr::UP : lr::DOWN);
    } else {
      int ux = 0, uy = 0;
      eight.Update(0, 0, &ux, &uy);   // (at rest: a push on coming back picks afresh)
      b |= emu::Enhanced() ? StickDirections(stick_x, stick_y) : PlainDirections(stick_x, stick_y);
    }
    if (pad_dy) b |= 1u << (pad_dy < 0 ? lr::UP : lr::DOWN);
    if (pad_dx) b |= 1u << (pad_dx < 0 ? lr::LEFT : lr::RIGHT);
  }
  b = TraxxEarlyTurn(b);
  if (emu::g_native && emu::Enhanced() && emu::CanPeek() && std::string(g_ver->game) == "laser_zone")
    b = LaserZoneAssist(b, stick_x, stick_y, g_ver->system == games8::System::Vic20);
  if (emu::Enhanced() && emu::CanPeek() && std::string(g_ver->game) == "mama_llama")
    b = MamaMapStick(b, stick_x, stick_y, MamaPickOn() ? 0 : pad_dx, MamaPickOn() ? 0 : pad_dy);
  if (std::string(g_ver->game) == "mama_llama")
    b = MamaPickStep(b, pad_dx, pad_dy, fn_held(kFire), (raw_held & kPadY) != 0, (raw_held & kPadB) != 0);
  if (std::string(g_ver->game) == "mama_llama") {
    float rx = 0, ry = 0;
    if (pad) {
      rx = SDL_GetGamepadAxis(pad, SDL_GAMEPAD_AXIS_RIGHTX) / 32767.f;
      ry = SDL_GetGamepadAxis(pad, SDL_GAMEPAD_AXIS_RIGHTY) / 32767.f;
    }
    for (const auto& s : g_rsticks)
      if (g_frame_now >= s.frame && g_frame_now < s.frame + s.len) rx = s.x, ry = s.y;
    b = MamaTwinStick(b, rx, ry);
  }
  MamaTitleStep(stick_x, stick_y, pad_dx, pad_dy, raw_held);
  LzTitleStep(stick_y, pad_dy);   // (LB's value set before the frame reads its key)
  if (std::string(g_ver->game) == "metagalactic_llamas")
    b = MllNameStick(b, stick_x, stick_y, pad_dx, pad_dy, fn_held(kFire) || start);
  b = SyncroCursor(b);
  b = LaserZoneSecondStick(pad, b, raw_held);
  LogInput(stick_x, stick_y, pad_dx, pad_dy, b);
  (void)keys;   // the keyboard goes to the machine itself (KeyHeld)
  return b;
}

#ifdef __ANDROID__
}  // namespace
// The touch pad for the screen the game is on (src/android/touch.h): fire, Start, and that screen's own buttons.
void touch::Describe(touch::Layout* l) {
  if (!g_ver) return;
  const std::string game = g_ver->game;
  const ScreenPad sp = CurrentScreenPad();
  uint32_t mask = kPadA | 1u << 8;
  std::vector<std::pair<unsigned, const char*>> seen;   // (a key on several buttons: the first)
  for (uint32_t b : {kPadA, kPadB, kPadX, kPadY, kPadLB, kPadRB})
    for (int i = 0; i < sp.n; ++i) {
      if (sp.keys[i].button != b) continue;
      const std::pair<unsigned, const char*> what{sp.keys[i].key, sp.keys[i].text};
      if (std::find(seen.begin(), seen.end(), what) == seen.end() || (!what.first && !what.second)) seen.push_back(what), mask |= b;
    }
  if (game == "mama_llama") {
    const uint8_t mode = emu::CanPeek() ? emu::Peek(0x6D24) : 2;
    l->twin = mode == 0;   // (a wave: the droid)
    if (mode == 2) mask |= kPadLB | kPadRB;
    if (mode == 1) mask |= sp.not_fire & (kPadB | kPadX | kPadY);
  }
  if (game == "batalyx") mask |= kPadLB | kPadRB;   // (the switcher)
  if (g_lz_coop) l->twin = true, mask |= kPadRB;
  l->buttons = mask;
  l->stick = emu::Piloted() ? touch::Stick::Smooth : UseGrid() ? touch::Stick::Steps : touch::Stick::Eight;
}
namespace {
#endif

uint16_t Scripted(int f) {
  uint16_t b = 0;
  for (auto& p : g_presses)
    if (f >= p.frame && f < p.frame + p.len) b |= uint16_t(1u << p.what);
  return b;
}

int BtnByName(const std::string& n) {
  static const char* names[] = {"b", "y", "select", "start", "up", "down", "left", "right",
                                "a", "x", "l", "r", "l2", "r2", "l3", "r3"};
  for (int i = 0; i < 16; ++i)
    if (n == names[i]) return i;
  return -1;
}

// --- files ---------------------------------------------------------------------------------------------------------

bool WriteBmp(const std::string& path, const lr::Frame& f) {
  if (f.width == 0) return false;
  std::ofstream o(path, std::ios::binary);
  if (!o) return false;
  uint32_t w = f.width, h = f.height, size = 54 + w * h * 4;
  uint8_t hdr[54] = {'B', 'M'};
  auto put32 = [&](int at, uint32_t v) { std::memcpy(hdr + at, &v, 4); };
  put32(2, size); put32(10, 54); put32(14, 40); put32(18, w); put32(22, uint32_t(-int32_t(h)));
  hdr[26] = 1; hdr[28] = 32;
  o.write(reinterpret_cast<char*>(hdr), 54);
  o.write(reinterpret_cast<const char*>(f.pixels.data()), std::streamsize(w) * h * 4);
  return true;
}

bool WriteWav(const std::string& path, const std::vector<int16_t>& s, uint32_t rate) {
  std::ofstream o(path, std::ios::binary);
  if (!o) return false;
  uint32_t data = uint32_t(s.size() * 2), v;
  uint16_t v16;
  o.write("RIFF", 4); v = 36 + data; o.write((char*)&v, 4); o.write("WAVEfmt ", 8);
  v = 16; o.write((char*)&v, 4); v16 = 1; o.write((char*)&v16, 2); v16 = 2; o.write((char*)&v16, 2);
  o.write((char*)&rate, 4); v = rate * 4; o.write((char*)&v, 4); v16 = 4; o.write((char*)&v16, 2);
  v16 = 16; o.write((char*)&v16, 2); o.write("data", 4); o.write((char*)&data, 4);
  o.write(reinterpret_cast<const char*>(s.data()), data);
  return true;
}

std::string FindImage(const std::string& given) {
  if (!given.empty()) return given;
  const fs::path base(SDL_GetBasePath());
  for (const char* file : g_ver->files)
    for (const fs::path& d : {base / "game", base / "library", base, base.parent_path().parent_path()})   // (library\: a play folder's)
      if (fs::exists(d / file)) return (d / file).string();
  return {};
}

// A program file wrapped in a T64 tape image (one entry), so VICE loads it through the KERNAL (games8 Version::tape).
// Same layout as tools/prg_to_t64.py.
bool WriteT64(const fs::path& prg, const fs::path& out) {
  std::ifstream f(prg, std::ios::binary);
  const std::vector<uint8_t> d((std::istreambuf_iterator<char>(f)), {});
  if (d.size() < 3) return false;
  const uint32_t start = d[0] | d[1] << 8, len = uint32_t(d.size() - 2);
  std::vector<uint8_t> t(96, 0);
  std::memcpy(t.data(), "C64S tape image file", 20);
  auto put16 = [&](size_t at, uint32_t v) { t[at] = uint8_t(v); t[at + 1] = uint8_t(v >> 8); };
  put16(32, 0x0101);
  put16(34, 1);
  put16(36, 1);
  std::memcpy(&t[40], "BOOTLEG LLAMASOFT       ", 24);
  t[64] = 1;      // a normal tape file
  t[65] = 0x82;   // PRG
  put16(66, start);
  put16(68, start + len);
  put16(72, 96);
  std::string name = fs::path(prg).stem().string();
  for (int i = 0; i < 16; ++i)
    t[80 + i] = uint8_t(i < int(name.size()) ? std::toupper(static_cast<unsigned char>(name[i])) : ' ');
  t.insert(t.end(), d.begin() + 2, d.end());
  std::ofstream o(out, std::ios::binary);
  o.write(reinterpret_cast<const char*>(t.data()), std::streamsize(t.size()));
  return bool(o);
}

fs::path StatePath(const fs::path& dir) {
  return dir / "states" /
         (std::string(g_ver->id) + "_slot" + std::to_string(int(settings::Num("state_slot", 1))) + ".state");
}

std::string SlotInfo(const fs::path& dir) {
  std::error_code ec;
  auto p = StatePath(dir);
  std::string slot = "slot " + std::to_string(int(settings::Num("state_slot", 1)));
  if (!fs::exists(p, ec)) return slot + ": empty";
  const auto t = std::chrono::system_clock::now() + std::chrono::duration_cast<std::chrono::system_clock::duration>(
                     fs::last_write_time(p, ec) - fs::file_time_type::clock::now());   // (no clock_cast in libc++)
  std::time_t tt = std::chrono::system_clock::to_time_t(t);
  char buf[64];
  std::strftime(buf, sizeof buf, "%d %b %H:%M", std::localtime(&tt));
  return slot + ": " + buf;
}

// The museum's 3D exhibits (src/museum; exhibit.h): the game's state as the machine has it now. A native C64:
//   "C64S", the main loop's pass count (u32: it moves while the game is played), the VIC's registers $D000-$D02F,
//   the screen's 1000 characters, their 1000 colours, the character set in use (256 x 8 bytes) and the eight
//   sprites' shapes (64 bytes each) - all as the VIC reads them.
// A native VIC-20: "V20S", the BASIC line being run (u16; 0xFFxx: none) and three of the program's variables as
// bytes - PX, PY, DI: 3D Labyrinth's place in its maze and the way it faces (1-4: north, east, south, west; 0: no
// such variable). The game waits for its keys at line 27: with these the museum knows a step was taken and its
// view is drawn.
// Other machines: nothing yet (the picture only).
void ExhibitState(std::vector<uint8_t>& out) {
  out.clear();
  if (emu::g_native && emu::IsVic20() && emu::CanPeek()) {
    const uint32_t magic = 0x53303256;   // "V20S"
    const uint16_t line = uint16_t(emu::Peek(0x39) | emu::Peek(0x3A) << 8);
    out.resize(9, 0);
    std::memcpy(&out[0], &magic, 4);
    std::memcpy(&out[4], &line, 2);
    // BASIC's simple variables: 7 bytes each from VARTAB ($2D) to ARYTAB ($2F) - two name bytes, a 5-byte float
    const uint16_t vars = uint16_t(emu::Peek(0x2D) | emu::Peek(0x2E) << 8), arrays = uint16_t(emu::Peek(0x2F) | emu::Peek(0x30) << 8);
    static const char kNames[3][3] = {"PX", "PY", "DI"};
    if (arrays > vars && arrays - vars < 0x2000)
      for (uint16_t at = vars; at + 7 <= arrays; at = uint16_t(at + 7))
        for (int k = 0; k < 3; ++k)
          if (emu::Peek(at) == uint8_t(kNames[k][0]) && emu::Peek(uint16_t(at + 1)) == uint8_t(kNames[k][1])) {
            const int e = emu::Peek(uint16_t(at + 2));
            const uint32_t m = uint32_t(emu::Peek(uint16_t(at + 3)) | 0x80) << 24 | uint32_t(emu::Peek(uint16_t(at + 4))) << 16;
            out[6 + k] = e > 0x80 && e <= 0x88 && !(emu::Peek(uint16_t(at + 3)) & 0x80) ? uint8_t(m >> (32 - (e - 0x80))) : 0;
          }
    return;
  }
  // Batalyx (the museum's Panopticon: its six faces are the six sub-games of ONE game): which screen is up -
  // "BXS1", then 0-5 the sub-game, 6 the title, 255 none of them (loading, game over)
  if (g_ver && std::string(g_ver->game) == "batalyx") {
    const uint32_t magic = 0x31535842;
    out.resize(5);
    std::memcpy(&out[0], &magic, 4);
    out[4] = uint8_t(BxScreen());
    return;
  }
  if (!emu::g_native || !emu::g_m || emu::g_m->ops != &emu::kOpsC64) return;
  out.reserve(8 + 0x30 + 2000 + 2048 + 512);
  const uint32_t magic = 0x53343643, passes = c64lite::SyncCount();   // "C64S"
  out.resize(8);
  std::memcpy(&out[0], &magic, 4);
  std::memcpy(&out[4], &passes, 4);
  for (int r = 0; r < 0x30; ++r) out.push_back(c64lite::VicReg(r));
  const uint8_t d018 = c64lite::VicReg(0x18);
  const uint16_t screen = uint16_t((d018 >> 4) * 0x400), chars = uint16_t((d018 >> 1 & 7) * 0x800);
  for (int i = 0; i < 1000; ++i) out.push_back(c64lite::VicPeek(uint16_t(screen + i)));
  for (int i = 0; i < 1000; ++i) out.push_back(c64lite::Peek(uint16_t(0xD800 + i)) & 15);
  for (int i = 0; i < 2048; ++i) out.push_back(c64lite::VicPeek(uint16_t(chars + i)));
  for (int s = 0; s < 8; ++s) {
    const uint16_t shape = uint16_t(c64lite::VicPeek(uint16_t(screen + 0x3F8 + s)) * 64);
    for (int i = 0; i < 64; ++i) out.push_back(c64lite::VicPeek(uint16_t(shape + i)));
  }
}

// After each real frame: the game's score, for the score log (scores8.h).
void KeepScore() {
  if (!emu::CanPeek()) return;
  std::string notes;
  if (emu::g_native && emu::Enhanced()) {
    notes = "enhanced";
    if (const double speed = emu::GameSpeed(); speed < games8::NativeSpeed(*g_ver) - 0.001) {   // (slower than we ship it)
      char s[24];
      std::snprintf(s, sizeof s, ",speed=%.2g", speed);
      notes += s;
    }
  }
  scores8::Frame(emu::Peek, notes);
}

bool SaveStateFile(const fs::path& path) {
  std::vector<uint8_t> st;
  if (!emu::SaveState(st)) return false;
  std::error_code ec;
  fs::create_directories(path.parent_path(), ec);
  std::ofstream o(path, std::ios::binary);
  o.write(reinterpret_cast<const char*>(st.data()), std::streamsize(st.size()));
  return bool(o);
}

bool LoadStateFile(const fs::path& path) {
  // (VICE mid-autostart: xvic hangs, x64sc's game freezes. Not caught here: xvic also hangs loading a state saved
  // later in its run - CLAUDE.md "KNOWN BUG".)
  if (!emu::g_native && lr::Starting()) {
    std::fprintf(stderr, "loadstate: the game is still starting\n");
    return false;
  }
  std::ifstream f(path, std::ios::binary);
  std::vector<uint8_t> st((std::istreambuf_iterator<char>(f)), {});
  if (!emu::LoadState(st)) return false;
  scores8::StateLoaded();
  ApplyCartFixes();   // (a state from the other video standard may carry the other bytes)
  return true;
}

// --- core options --------------------------------------------------------------------------------------------------

// Setting fill: zoom / off. Zoom takes the core's picture without its border.
std::string FillSetting() { return settings::Str("fill", "zoom"); }
std::string BorderSetting() { return FillSetting() == "off" ? settings::Str("border", "small") : "none"; }

// The game's screen inside the picture when filling (the core's borderless picture is that already, but for the
// Atari, whose 336 x 240 has the overscan round the 320 x 192 playfield, and our native C64's 384 x 272 with its
// border round 320 x 200).
bool UseNtsc();
SDL_Rect FillBox(const lr::Frame& f) {
  SDL_Rect r{0, 0, int(f.width), int(f.height)};
  if (FillSetting() == "off") return r;
  games8::Box b;
  if (games8::FillBox(*g_ver, int(f.width), int(f.height), &b)) return {b.x, b.y, b.w, b.h};
  // Rox III native (owner 2026-12-14: "when a rock hits the ground ... cuts the bottom off"): the game pokes the PAL
  // vertical origin ($9001 = 38) on any machine, so on NTSC its screen is drawn 26 lines below the KERNAL's - the
  // standard box cut its ground and base off. Its screen where it really is (vic20lite OrgY), with a few lines spare
  // for the landing shake ($9001 37 / 39: 2 lines either way).
  if (emu::g_native && std::string(g_ver->game) == "rox_iii" && int(f.width) == emu::g_m->pic_w &&
      int(f.height) == emu::g_m->pic_h) {
    // (with bug_fixes on, NtscBugFixes keeps it at the NTSC place: the standard box, the shake's lines spare)
    const bool dropped = UseNtsc() && settings::Str("bug_fixes", "on") == "off";
    const int top = emu::g_m->screen.y + (dropped ? (38 - 25) * 2 : 0) - 4;
    return {emu::g_m->screen.x, top, emu::g_m->screen.w, emu::g_m->screen.h + 8};
  }
  // (no box, or the picture isn't the borderless one yet - the core takes the border option a frame later)
  if (emu::g_native && int(f.width) == emu::g_m->pic_w && int(f.height) == emu::g_m->pic_h) return emu::g_m->screen;
  if (g_ver->system == games8::System::Atari8 && f.width == 336 && f.height == 240) return {8, 24, 320, 192};
  return r;
}

// Setting video: NTSC machines (60 Hz, the default) or PAL (50 Hz). Not the Spectrum: Fuse has no 60 Hz one.
bool UseNtsc() {
  return g_ver->system != games8::System::Spectrum && !g_ver->pal_only &&
         [] {
           const std::string v = settings::Str("video", "auto");
           return v == "ntsc" || (v != "pal" && !games8::SlowerOnPal(*g_ver));
         }();
}

// games8::CartFixes: the running cartridge's bytes for the video standard (after a load, a restart, a loaded state).
// Every frame (cheap, and VICE may re-attach the cartridge from its file a moment after a restart or a model change).
void ApplyCartFixes() {
  static const auto fixes = games8::CartFixes(*g_ver);
  static bool given_up = false;
  if (fixes.empty() || given_up) return;
  using PokeFn = unsigned char (*)(unsigned short, unsigned char);
  static PokeFn poke = emu::g_native ? [](unsigned short a, unsigned char v) -> unsigned char { return vic20lite::CartPoke(a, v); }
                                     : reinterpret_cast<PokeFn>(lr::CoreProc("llama_vic20_cart_poke"));
  if (!poke) {
    given_up = true; std::fprintf(stderr, "cart fixes: the core has no llama_vic20_cart_poke (rebuild the cores)\n"); return; }
  const bool ntsc = UseNtsc();
  for (const auto& f : fixes) {
    const uint8_t old = poke(f.addr, ntsc ? f.ntsc : f.pal);
    if (old == 0) return;   // no cartridge attached (yet - VICE re-attaching it): nothing was written
    if (old != f.ntsc && old != f.pal) {   // not the cartridge we know: put it back
      poke(f.addr, old);
      given_up = true;
      std::fprintf(stderr, "cart fixes: $%04X is $%02X, not this cartridge - left alone\n", f.addr, old);
      return;
    }
  }
}

void SetCoreOptions() {
  using games8::System;
  if (g_ver->system == System::Spectrum) {
    lr::SetOption("fuse_auto_load", "enabled");
    lr::SetOption("fuse_fast_load", "enabled");
    lr::SetOption("fuse_load_sound", "disabled");
    lr::SetOption("fuse_display_joystick_type", "disabled");
    const std::string border = BorderSetting();
    lr::SetOption("fuse_size_border", border == "full" ? "full" : border == "none" ? "none" : "small");
    // the joystick on port 1 (setting zx_joystick, the menu), the keyboard on port 3 (Fuse's default)
    const std::string j = settings::Str("zx_joystick", "kempston");
    const unsigned joy = RETRO_DEVICE_SUBCLASS(RETRO_DEVICE_JOYPAD, j == "cursor" ? 0 : j == "sinclair1" ? 2 : j == "sinclair2" ? 3 : 1);
    lr::SetPortDevices({joy, RETRO_DEVICE_NONE, RETRO_DEVICE_SUBCLASS(RETRO_DEVICE_KEYBOARD, 0)});
  } else if (g_ver->system == System::Atari8) {
    lr::SetOption("atari800_resolution", "336x240");
  } else {
    lr::SetOption("vice_autostart", "enabled");
    lr::SetOption("vice_autoloadwarp", "enabled");        // fast tape / disk loading (silent while it warps)
    lr::SetOption("vice_drive_true_emulation", "disabled");
    lr::SetOption("vice_read_vicerc", "disabled");
    lr::SetOption("vice_gfx_colors", "24bit");
    lr::SetOption("vice_aspect_ratio", "pal");   // the PAL pixel shape whichever video standard (owner: same shape for all)
    // our pad: B = fire, the rest of VICE's own pad / key hotkeys off (the menu, statusbar and keyboard are ours)
    for (const char* k : {"vice_mapper_select", "vice_mapper_start", "vice_mapper_a", "vice_mapper_x", "vice_mapper_y",
                          "vice_mapper_l", "vice_mapper_r", "vice_mapper_l2", "vice_mapper_r2", "vice_mapper_l3",
                          "vice_mapper_r3", "vice_mapper_vkbd", "vice_mapper_statusbar", "vice_mapper_reset",
                          "vice_mapper_joyport_switch", "vice_mapper_warp_mode", "vice_mapper_aspect_ratio_toggle",
                          "vice_mapper_crop_toggle", "vice_mapper_datasette_toggle_hotkey"})
      lr::SetOption(k, "---");
    lr::SetOption("vice_retropad_options", "disabled");
    const std::string border = BorderSetting();
    lr::SetOption("vice_crop", border == "full" ? "disabled" : border == "none" ? games8::FillBorder(*g_ver, UseNtsc())
                                                                               : "small");
  }
  // the machine's video standard (setting video): the versions name a PAL model, NTSC swaps it
  const bool ntsc = UseNtsc();
  for (auto& [k, v] : g_ver->options) {
    std::string val = v;
    const std::string key = k;
    if (ntsc && (key == "vice_c64_model" || key == "vice_vic20_model" || key == "vice_plus4_model" ||
                 key == "atari800_ntscpal"))
      if (const auto at = val.find("PAL"); at != std::string::npos) val.replace(at, 3, "NTSC");
    lr::SetOption(k, val);
  }
}

// --- menu ----------------------------------------------------------------------------------------------------------

enum Action { kReset = menu::kGameAction };

void InstallMenu(bool from_launcher) {
  menu::SetAccent(90 / 255.f, 1.f, 120 / 255.f);
  menu::Page p;
  p.Button("Resume", menu::kClose, true);
  p.Header("GAME");
  p.Choice("Volume", "volume", {"0", "0.25", "0.5", "0.75", "1", "1.25", "1.5"},
           {"Off", "25%", "50%", "75%", "100%", "125%", "150%"})->def_value = "1";
  p.Button("Restart the game", kReset, true);
  p.Choice("Save slot", "state_slot", {"1", "2", "3", "4", "5"}, {"1", "2", "3", "4", "5"});
  p.Button("  Save state", menu::kSaveState)->slot_info = true;
  p.Button("  Load state", menu::kLoadState, true)->slot_info = true;
  p.Header("CONTROLS");
  p.Choice("Controller", "controller", {"auto"}, {"Any (last used)"})->refresh = pads::FillChoice;
  p.Number("Stick dead zone", "stick_inner", 0.02, 0.5, 0.02, "%.2f", 0.24);
  uint16_t pos_x = 0, pos_y = 0;
  const bool grid = games8::PlayerPos(*g_ver, &pos_x, &pos_y);
  if (!grid) {   // (the grid games and Voidrunner have a stick of their own)
    auto enhanced = [] { return emu::Enhanced(); };
    menu::Item* mode = p.Choice("Stick (this game)", StickModeKey(), {"digital", "analog"},
                                {"Digital (8 ways, wide straight zones)", "Analog (a light push is slow)"});
    mode->def_value = games8::StickDigital(*g_ver, nullptr) ? "digital" : "analog";
    mode->when = enhanced;
    p.Number("  Straight zone (degrees)", "stick_straight", 45.0, 80.0, 5.0, "%.0f", 60.0)->when = [] { return StickDiagonals() > 0; };
  }
  p.Number("Stick curve (1 = linear)", "stick_curve", 1.0, 5.0, 0.25, "%.2f", 3.0)->when = [grid] { return grid || StickDiagonals() <= 0; };
  if (!g_ver->native) {   // (the emulated versions: our controls, no Enhanced section)
    if (grid) p.Number("Stick fast zone (push past it)", "stick_fast", 0.5, 0.95, 0.05, "%.2f", 0.8);
    p.Choice("Input lag", "input_lag", {"low", "normal"}, {"Low (controls read just in time)", "Normal"});
  }
  p.Binds();
  // Everything ours on top of the original game, under one switch (emu::Enhanced): off = the game as it was.
  if (g_ver->native) {
    p.Header("ENHANCED");
    if (std::string(g_ver->game) == "mama_llama")
      p.Choice("KillDroid", "ml_droid", {"analog", "twin", "original"},
               {"Right stick, analog", "Right stick, 8-way", "Original (hold fire, left stick)"});
    if (std::string(g_ver->game) == "mama_llama")
      p.Choice("Map: pick a square", "ml_pick", {"on", "off"},
               {"On (d-pad: a highlight, {A}: bring it home)", "Off (the arrows only)"});
    if (std::string(g_ver->game) == "iridis_alpha")
      p.Choice("Energy warning", "ia_energy_warning", {"on", "off"},
               {"On (the border pulses red near either limit)", "Off"});
    p.Choice("Enhanced mode", "enhanced", {"on", "off"}, {"On", "Off (the original, as it was)"});
    if (grid) p.Number("Stick fast zone (push past it)", "stick_fast", 0.5, 0.95, 0.05, "%.2f", 0.8);
    if (games8::NativePilot(*g_ver)) {
      p.Choice("Ship control", "ship_control", {"direct", "original"}, {"Direct (the stick moves it)", "Original steps"});
      if (g_ver->id == std::string("voidrunner_c64_native"))
        p.Number("Ship dead zone", "ship_deadzone", 0.1, 0.6, 0.05, "%.2f", 0.35);
      p.Number("Ship speed curve (1 = proportional)", "ship_curve", 1.0, 4.0, 0.25, "%.2f", 1.0);
      p.Choice("Skip intros (A)", "skip_intros", {"on", "off"}, {"On (fire skips to the play)", "Off"});
    }
    games8::SlowRule slow{};
    if (games8::NativeSlowable(*g_ver, &slow))
      p.Number("Background dots speed", "dots_speed", 0.1, 1.0, 0.1, "%.1f", 0.3);
    p.Choice("Input lag", "input_lag", {"low", "normal"}, {"Low (controls read just in time)", "Normal"});
    p.Choice("Look", "look", {"smooth", "original"}, {"Smooth motion", "Original"});
    const char* motion = nullptr;
    const char* motion_def = nullptr;
    if (games8::ShipMotion(*g_ver, &motion, &motion_def)) {   // (the default first: what a missing setting shows as)
      if (std::string(motion_def) == "smooth")
        p.Choice("Ship motion (smooth look)", motion, {"smooth", "steps"}, {"Smooth", "Steps (as the original)"});
      else
        p.Choice("Ship motion (smooth look)", motion, {"steps", "smooth"}, {"Steps (as the original)", "Smooth"});
    }
    const std::string hits_game = g_ver->game;
    if (hits_game == "gridrunner" || hits_game == "matrix" || hits_game == "hellgate" || hits_game == "abductor" || hits_game == "voidrunner" ||
        hits_game == "rox_iii" || std::string(g_ver->id) == "laser_zone_c64_native")   // (its VIC-20 version needs none: NOTES.md HITS AS DRAWN)
      p.Choice("Shots hit (smooth look)", "hits_as_drawn", {"on", "off"}, {"What they are drawn touching", "By the original's squares"});
    if (hits_game == "rmc" || hits_game == "romc" || std::string(g_ver->id) == "ancipital_c64_native" || hits_game == "mama_llama" || hits_game == "rox_64" || std::string(g_ver->id) == "amc_c64_native")
      p.Choice("Shots hit (smooth look)", "hits_as_drawn", {"on", "off"}, {"What they are drawn touching", "By the original's check"});
    int def = 3;
    const char* key = emu::RunAheadKey(&def);   // (a version's own, else the shared one)
    p.Number("Run-ahead (frames)", key, 0.0, 5.0, 1.0, "%.0f", double(def));
    if (std::string(key) == "run_ahead") p.Number("Run-ahead for the ship", "ship_ahead", 0.0, 5.0, 1.0, "%.0f", 1.0);
    uint16_t pc = 0;
    int cycles = 0;
    uint16_t pass_line = 0;
    if (games8::NativePassLine(*g_ver, &pass_line, &cycles) || games8::NativePassClock(*g_ver, &pc, &cycles)) {
      p.Choice("Pace", "pace", {"even", "original"}, {"Even (every step evenly spaced)", "Original (the CPU's)"});
      char def[16];
      std::snprintf(def, sizeof def, "%g", games8::NativeSpeed(*g_ver));
      // (every 10%, down to half - owner 2026-12-14, after Deflex V's)
      p.Choice("Game speed (even pace)", emu::GameSpeedKey(), {"1", "0.9", "0.8", "0.7", "0.6", "0.5"},
               {"100% (the original's)", "90%", "80%", "70%", "60%", "50%"})->def_value = def;
    }
    if (games8::NativeFreeRoutine(*g_ver))
      p.Choice("Laser slowdown (original pace)", "laser_slowdown", {"removed", "original"},
               {"Removed (even speed)", "Original"});
    if (g_ver->system == games8::System::Atari8)
      p.Choice("Status line colour", "text_colour", {"steady", "cycling"}, {"Steady", "Cycling (original)"});
  }
  {
    games8::MusicSwitch sw;
    if (games8::MusicSwitchOf(*g_ver, &sw)) {
      p.Header("SOUND");
      p.Choice("Music", "music", {"on", "off"}, {"On", "Off (sound effects only)"});
    }
  }
  p.Header("PICTURE");
  p.Button("Fullscreen", menu::kToggleFullscreen);
  p.Choice("Scaling", "picture_filter", {"sharp", "smooth"}, {"Sharp pixels", "Smooth (bilinear)"});
  if (g_ver->system == games8::System::Spectrum && !g_ver->native)   // (Fuse's; zxlite: Kempston, unread by both games)
    p.Choice("Spectrum joystick (on restart)", "zx_joystick", {"kempston", "cursor", "sinclair1", "sinclair2"},
             {"Kempston", "Cursor", "Sinclair 1", "Sinclair 2"});
  if (g_ver->system != games8::System::Spectrum && !g_ver->pal_only)
    p.Choice("Video (on restart)", "video", {"auto", "ntsc", "pal"},
             {games8::SlowerOnPal(*g_ver) ? "Auto (PAL 50 Hz)" : "Auto (NTSC 60 Hz)", "NTSC 60 Hz", "PAL 50 Hz"});
  if (std::string(g_ver->game) == "deflex_v")
    p.Choice("Colours", "deflex_colours", {"original", "inverted"}, {"Original (white)", "Inverted (black)"});
  p.Choice("Fill the screen", "fill", {"zoom", "off"}, {"Zoom", "Off (border)"});
  if (g_ver->system != games8::System::Atari8)
    p.Choice("Border (fill off)", "border", {"small", "full", "none"}, {"Small", "Full", "None"});
  crt_menu::Add(p, 2, 1);   // CRT+ by default; each game's own (CrtKeyMap)
  p.Header("");
  p.Button(from_launcher ? "Return to launcher" : "Quit", menu::kQuit, true);
  std::string title = g_ver->name;
  for (char& c : title) c = char(std::toupper(static_cast<unsigned char>(c)));
  menu::SetPage(title + " - SETTINGS", std::move(p));
}

}  // namespace

// Dropped frames, for the log: every cluster of refreshes missed (none for a second ends it) - when, how many, the longest
// and where its time went: asleep till the controls are read, the game's and the picture's work, or the present (the
// graphics card, the display, Windows).
class DropLog {
 public:
  void Present(double period_ns, uint64_t t_before, uint64_t t_work, uint64_t t_present, uint64_t t_done) {
    if (!first_) first_ = t_done;
    const double gap = double(t_done - t_before);
    if (t_before && t_done - first_ > 2000000000ull && gap > 1.5 * period_ns) {
      if (!count_) start_ = t_done;
      ++count_, missed_ += int(gap / period_ns + 0.5) - 1, last_ = t_done;
      if (gap > longest_)
        longest_ = gap, wait_ = double(t_work - t_before), did_ = double(t_present - t_work), shown_ = double(t_done - t_present);
    } else if (count_ && t_done - last_ > 1000000000ull) {
      Write();
    }
  }
  void Write() {
    if (count_ && lines_++ < 100)
      std::fprintf(stderr, "%8.2f dropped frames: %d refreshes missed in %d places over %.2f s; the longest %.1f ms (waiting %.1f, "
                           "game and picture %.1f, display %.1f)\n",
                   (start_ - first_) / 1e9, missed_, count_, (last_ - start_) / 1e9, longest_ / 1e6, wait_ / 1e6, did_ / 1e6, shown_ / 1e6);
    count_ = missed_ = 0, longest_ = 0;
  }

 private:
  uint64_t first_ = 0, start_ = 0, last_ = 0;
  int count_ = 0, missed_ = 0, lines_ = 0;
  double longest_ = 0, wait_ = 0, did_ = 0, shown_ = 0;
};

int main(int argc, char** argv) {
  std::string image, wav, userdata, winshot_file, game_id, exhibit_states;
  bool headless = false, from_launcher = false;
  int frames = -1, menu_test = 0, winshot_at = -1, win_w = 0, win_h = 0;
  double fake_hz = 0;   // --fake-hz (tests)
  bool exhibit_cpu = false;   // --exhibit-cpu: the exhibit's picture drawn in memory (no CRT look; no graphics card)
  int exhibit_port = 0;  // --exhibit=<port>: an exhibit in the museum (exhibit.h) - no window, the museum shows the picture
  // --exhibit-raw (the museum, 2026-12-20): the game's own picture and the CRT's settings sent, the museum draws the look
  // (exhibit.h SendRaw) - the picture with the CRT drawn here and read back only while something is drawn over it (the
  // menu, a toast, a pause, Deflex's helpers)
  bool exhibit_raw = false;
  bool exhibit_raw_always = false;   // (=always: Deflex V and Super Deflex too, without their helper marks - the museum's films)
  struct Shot { int frame; std::string path; };
  int glide_frame = -1, glide_n = 0;
  int pdump0 = -1, pdump1 = -1, pdump_n = 0;   // --picdump
  std::string pdump_file;
  std::string timing_file;
  std::vector<std::string> timing_rows;
  std::string glide_prefix;
  std::vector<Shot> shots, savestates, loadstates, ramdumps;
  // --passlog=<hex pc>:<file.csv>  (native VIC-20) every pass of the loop at pc: frame, CPU cycles
  static FILE* passlog = nullptr;
  struct Poke { int frame; uint16_t addr; uint8_t value; };
  std::vector<Poke> pokes;
  uint16_t passlog_pc = 0;
  int pcprof0 = -1, pcprof1 = -1;
  std::string pcprof_file;
  static std::vector<uint64_t> pcprof;
  // --trace=F0:F1:<addr,addr,...>:<file.csv>  (headless) those bytes every frame from F0 to F1 (hex addresses; native C64:
  // D000-D03F the VIC's registers, D100 + 8 i + j the pixels sprites i and j were on each other)
  int trace0 = -1, trace1 = -1;
  std::vector<uint16_t> trace_addrs;
  std::string trace_file;
  // --framelog=F0:F1:<file.csv>  (headless) per frame: changed pixels vs the frame before, first / last changed row,
  // new pictures from the core - the game's real update rate (and tearing: changes in a band of rows)
  int flog0 = -1, flog1 = -1;
  std::string flog_file;
  std::vector<std::pair<std::string, std::string>> opts, sets;
  for (int i = 1; i < argc; ++i) {
    std::string a = argv[i];
    auto val = [&](const char* p) { return a.substr(std::strlen(p)); };
    auto frame_file = [&](const char* p) {
      const std::string v = val(p);
      return Shot{std::atoi(v.substr(0, v.find(':')).c_str()), v.substr(v.find(':') + 1)};
    };
    auto timed = [&](const char* p, bool key, Timed* out) {
      const std::string v = val(p);
      const auto c1 = v.find(':'), c2 = v.find(':', c1 + 1);
      const std::string n = v.substr(c1 + 1, c2 == std::string::npos ? std::string::npos : c2 - c1 - 1);
      const int what = key ? int(RetroKByName(n)) : BtnByName(n);
      *out = {std::atoi(v.substr(0, c1).c_str()), what, c2 == std::string::npos ? 6 : std::atoi(v.substr(c2 + 1).c_str())};
      return key ? what > 0 : what >= 0;
    };
    auto kv = [&](const char* p, std::vector<std::pair<std::string, std::string>>& to) {
      const std::string v = val(p);
      const size_t eq = v.find('=');
      if (eq != std::string::npos) to.push_back({v.substr(0, eq), v.substr(eq + 1)});
    };
    Timed t{};
    if (a == "--headless") headless = true;
    else if (a == "--list") {
      for (auto& v : games8::All()) std::printf("%-18s %s  [%s]\n", v.id, v.name, v.files[0]);
      return 0;
    } else if (a == "--from-launcher") from_launcher = true;
    else if (a == "--menu" || a == "--menu=all") menu_test = a == "--menu" ? 1 : 2;
    else if (a.rfind("--game=", 0) == 0) game_id = val("--game=");
    else if (a.rfind("--frames=", 0) == 0) frames = std::atoi(val("--frames=").c_str());
    else if (a.rfind("--wav=", 0) == 0) wav = val("--wav=");
    else if (a.rfind("--replay=", 0) == 0) { if (!LoadReplay(val("--replay="))) std::fprintf(stderr, "replay: can't read it\n"); }
    else if (a.rfind("--userdata=", 0) == 0) userdata = val("--userdata=");
    else if (a.rfind("--exhibit-states=", 0) == 0) exhibit_states = val("--exhibit-states=");
    else if (a.rfind("--fake-hz=", 0) == 0) fake_hz = std::atof(val("--fake-hz=").c_str());
    else if (a == "--exhibit-cpu") exhibit_cpu = true;
    else if (a.rfind("--exhibit=", 0) == 0) exhibit_port = std::atoi(val("--exhibit=").c_str());
    else if (a == "--exhibit-raw") exhibit_raw = true;
    else if (a == "--exhibit-raw=always") exhibit_raw = exhibit_raw_always = true;
    else if (a.rfind("--winsize=", 0) == 0) std::sscanf(val("--winsize=").c_str(), "%dx%d", &win_w, &win_h);
    else if (a.rfind("--winshot=", 0) == 0) { auto s = frame_file("--winshot="); winshot_at = s.frame; winshot_file = s.path; }
    else if (a.rfind("--shot=", 0) == 0) shots.push_back(frame_file("--shot="));
    else if (a.rfind("--timing=", 0) == 0) timing_file = fs::absolute(val("--timing=")).string();
    else if (a.rfind("--enemylog=", 0) == 0) {
      const std::string to = fs::absolute(val("--enemylog=")).string();   // (Voidrunner C64's, Matrix's)
      vr64view::SetEnemyLog(to.c_str());
      glide::g_log = std::fopen((to + ".mx").c_str(), "w");
    }
    else if (a.rfind("--glide=", 0) == 0) {
      const std::string v = val("--glide=");
      const auto c1 = v.find(':'), c2 = v.find(':', c1 + 1);
      glide_frame = std::atoi(v.substr(0, c1).c_str());
      glide_n = std::atoi(v.substr(c1 + 1, c2 - c1 - 1).c_str());
      glide_prefix = fs::absolute(v.substr(c2 + 1)).string();
    }
    else if (a.rfind("--picdump=", 0) == 0) {   // F0:F1:N:<file>: every frame F0..F1, N pictures through it, raw XRGB
      const std::string v = val("--picdump=");
      char path[1024] = {};
      std::sscanf(v.c_str(), "%d:%d:%d:%1023s", &pdump0, &pdump1, &pdump_n, path);
      pdump_file = fs::absolute(path).string();
    }
    else if (a.rfind("--savestate=", 0) == 0) savestates.push_back(frame_file("--savestate="));
    else if (a.rfind("--ramdump=", 0) == 0) ramdumps.push_back(frame_file("--ramdump="));
    else if (a.rfind("--pcprof=", 0) == 0) {
      const std::string v = val("--pcprof=");
      const size_t c1 = v.find(':'), c2 = v.find(':', c1 + 1);
      pcprof0 = std::atoi(v.substr(0, c1).c_str());
      pcprof1 = std::atoi(v.substr(c1 + 1, c2 - c1 - 1).c_str());
      pcprof_file = fs::absolute(v.substr(c2 + 1)).string();
    }
    else if (a.rfind("--passlog=", 0) == 0) {
      const std::string v = val("--passlog=");
      passlog_pc = uint16_t(std::strtoul(v.substr(0, v.find(':')).c_str(), nullptr, 16));
      passlog = std::fopen(fs::absolute(v.substr(v.find(':') + 1)).string().c_str(), "w");
    }
    else if (a.rfind("--trace=", 0) == 0) {
      const std::string v = val("--trace=");
      const size_t c1 = v.find(':'), c2 = v.find(':', c1 + 1), c3 = v.find(':', c2 + 1);
      trace0 = std::atoi(v.substr(0, c1).c_str());
      trace1 = std::atoi(v.substr(c1 + 1, c2 - c1 - 1).c_str());
      std::string list = v.substr(c2 + 1, c3 - c2 - 1);
      for (size_t p = 0; p < list.size();) {
        const size_t comma = list.find(',', p);
        trace_addrs.push_back(uint16_t(std::strtoul(list.substr(p, comma - p).c_str(), nullptr, 16)));
        p = comma == std::string::npos ? list.size() : comma + 1;
      }
      trace_file = fs::absolute(v.substr(c3 + 1)).string();
    }
    else if (a.rfind("--framelog=", 0) == 0) {   // F0:F1:<file.csv>: per frame, pixels changed + their row span
      const std::string v = val("--framelog=");
      const auto c1 = v.find(':'), c2 = v.find(':', c1 + 1);
      flog0 = std::atoi(v.substr(0, c1).c_str());
      flog1 = std::atoi(v.substr(c1 + 1, c2 - c1 - 1).c_str());
      flog_file = fs::absolute(v.substr(c2 + 1)).string();
    }
    else if (a.rfind("--loadstate=", 0) == 0) loadstates.push_back(frame_file("--loadstate="));
    else if (a.rfind("--opt=", 0) == 0) kv("--opt=", opts);
    else if (a.rfind("--set=", 0) == 0) kv("--set=", sets);
    else if (a.rfind("--poke=", 0) == 0) {
      unsigned f = 0, ad = 0, va = 0;
      std::sscanf(val("--poke=").c_str(), "%u:%x:%x", &f, &ad, &va);
      pokes.push_back({int(f), uint16_t(ad), uint8_t(va)});
    }
    else if (a.rfind("--press=", 0) == 0) {
      if (!timed("--press=", false, &t)) { std::fprintf(stderr, "unknown button in %s\n", a.c_str()); return 1; }
      g_presses.push_back(t);
    } else if (a.rfind("--fn=", 0) == 0) {   // a pad function held from frame F, through the pad's code: fire / start
      const std::string v = val("--fn=");
      const auto c1 = v.find(':'), c2 = v.find(':', c1 + 1);
      const std::string n = v.substr(c1 + 1, c2 == std::string::npos ? std::string::npos : c2 - c1 - 1);
      g_fns.push_back({std::atoi(v.substr(0, c1).c_str()), n == "start" ? kStartKey : kFire,
                       c2 == std::string::npos ? 6 : std::atoi(v.substr(c2 + 1).c_str())});
    } else if (a.rfind("--padbtn=", 0) == 0) {   // F:a|b|x|y|lb|rb|start|up|down|left|right[:len] - a pad button held
      const std::string v = val("--padbtn=");
      const auto c1 = v.find(':'), c2 = v.find(':', c1 + 1);
      const std::string n = v.substr(c1 + 1, c2 == std::string::npos ? std::string::npos : c2 - c1 - 1);
      const int bi = n == "a" ? 0 : n == "b" ? 1 : n == "x" ? 2 : n == "y" ? 3 : n == "lb" ? 4 : n == "rb" ? 5
                     : n == "start" ? 8 : n == "up" ? 16 : n == "right" ? 17 : n == "down" ? 18 : n == "left" ? 19 : -1;
      if (bi < 0) { std::fprintf(stderr, "unknown pad button in %s\n", a.c_str()); return 1; }
      g_padbtns.push_back({std::atoi(v.substr(0, c1).c_str()), bi,
                           c2 == std::string::npos ? 6 : std::atoi(v.substr(c2 + 1).c_str())});
    } else if (a.rfind("--stick=", 0) == 0) {
      const std::string v = val("--stick=");
      const auto c1 = v.find(':'), comma = v.find(',', c1), c2 = v.find(':', c1 + 1);
      g_sticks.push_back({std::atoi(v.substr(0, c1).c_str()),
                          c2 == std::string::npos ? 60 : std::atoi(v.substr(c2 + 1).c_str()),
                          float(std::atof(v.substr(c1 + 1, comma - c1 - 1).c_str())),
                          float(std::atof(v.substr(comma + 1, c2 == std::string::npos ? std::string::npos
                                                                                      : c2 - comma - 1).c_str()))});
    } else if (a.rfind("--rstick=", 0) == 0) {   // F:x,y[:len] - the right stick (default 60 frames)
      const std::string v = val("--rstick=");
      const auto c1 = v.find(':'), comma = v.find(',', c1), c2 = v.find(':', c1 + 1);
      g_rsticks.push_back({std::atoi(v.substr(0, c1).c_str()),
                           c2 == std::string::npos ? 60 : std::atoi(v.substr(c2 + 1).c_str()),
                           float(std::atof(v.substr(c1 + 1, comma - c1 - 1).c_str())),
                           float(std::atof(v.substr(comma + 1, c2 == std::string::npos ? std::string::npos
                                                                                       : c2 - comma - 1).c_str()))});
    } else if (a.rfind("--dpad=", 0) == 0) {   // F:dx,dy[:len] - the d-pad held (default 1 frame)
      const std::string v = val("--dpad=");
      int f = 0, dx = 0, dy = 0, len = 1;
      std::sscanf(v.c_str(), "%d:%d,%d:%d", &f, &dx, &dy, &len);
      g_dpads.push_back({f, len, dx, dy});
    } else if (a.rfind("--key=", 0) == 0) {
      if (!timed("--key=", true, &t)) { std::fprintf(stderr, "unknown key in %s\n", a.c_str()); return 1; }
      g_keys.push_back(t);
    } else if (a.rfind("--", 0) == 0) { std::fprintf(stderr, "unknown option %s\n", a.c_str()); return 1; }
    else image = a;
  }
  g_ver = games8::Find(game_id.empty() ? "laser_zone_vic20" : game_id);
  if (!g_ver) { std::fprintf(stderr, "unknown game %s (--list)\n", game_id.c_str()); return 1; }
  if (!image.empty()) image = fs::absolute(image).string();
  if (!wav.empty()) wav = fs::absolute(wav).string();
  if (!winshot_file.empty()) winshot_file = fs::absolute(winshot_file).string();
  for (auto* v : {&shots, &savestates, &loadstates, &ramdumps})
    for (auto& s : *v) s.path = fs::absolute(s.path).string();

  SDL_SetHint(SDL_HINT_JOYSTICK_ENHANCED_REPORTS, "auto");   // (a Bluetooth DualSense left in its DirectInput
  // mode: SDL's enhanced reports break DirectInput for games without SDL - Gridrunner Revolution - until the
  // pad is switched off; "auto" switches only when rumble etc. is used)
  // (an exhibit's window is hidden, never focused: its pad - the museum's, a virtual one - counts all the same)
  if (exhibit_port > 0) SDL_SetHint(SDL_HINT_JOYSTICK_ALLOW_BACKGROUND_EVENTS, "1");
  if (!SDL_Init(SDL_INIT_VIDEO | (headless ? 0 : SDL_INIT_AUDIO | SDL_INIT_GAMEPAD))) {
    std::fprintf(stderr, "SDL_Init: %s\n", SDL_GetError());
    return 1;
  }
  const fs::path base(SDL_GetBasePath());
  const fs::path udir = userdata.empty() ? base / "userdata" : fs::absolute(userdata);
  fs::create_directories(udir);
  if (from_launcher) runlog::Start(udir, g_ver->id);
  settings::SetDefaultText(kDefaults);
  settings::SetKeyMap(CrtKeyMap);
  settings::SetBuiltIn(CrtBuiltIn);
  settings::Load((udir / "retro8_settings.txt").string());
  for (auto& [k, v] : sets) settings::Set(k, v);
  if (settings::Str("input_log", "off") == "on") {
    fs::create_directories(udir / "logs");
    const fs::path p = udir / "logs" / (std::string("input_") + g_ver->id + ".csv");
    g_input_log = std::fopen(p.string().c_str(), "w");
    if (g_input_log) {
      std::setvbuf(g_input_log, nullptr, _IOFBF, 1 << 16);
      std::fprintf(g_input_log, "frame,ms,stick_x,stick_y,dpad_x,dpad_y,fire,dirs,cell_x,cell_y\n");
      std::fprintf(stderr, "input log: %s\n", p.string().c_str());
    }
  }
  volume::Init(udir, g_ver->id);   // (each version its own measured level)
  InstallControls();
  InstallMenu(from_launcher);
  menu::SetSlotInfo([&] { return SlotInfo(udir); });
  image = FindImage(image);
  // (an exhibit - the museum is its display - never puts up a box of its own: the error goes to its log and it quits;
  // owner 2026-12-21, the Steam Deck: Psychedelia's missing program came up as a popup over the museum's far wall,
  // again each time the museum started it again)
  if (image.empty()) {
    const std::string msg = std::string("Put ") + g_ver->files[0] + " in the game folder next to the program.";
    std::fprintf(stderr, "%s\n", msg.c_str());
    if (!headless && exhibit_port <= 0) SDL_ShowSimpleMessageBox(SDL_MESSAGEBOX_ERROR, g_ver->name, msg.c_str(), nullptr);
    return 1;
  }
  {
    std::string uerr;
    const std::string unpacked = unzip::Image(image, udir / "cache" / g_ver->id, games8::ImageExts(g_ver->system), &uerr,
                                                g_ver->member);
    if (unpacked.empty()) {
      std::fprintf(stderr, "image: %s\n", uerr.c_str());
      if (!headless && exhibit_port <= 0) SDL_ShowSimpleMessageBox(SDL_MESSAGEBOX_ERROR, g_ver->name, uerr.c_str(), nullptr);
      return 1;
    }
    image = unpacked;
    if (g_ver->tape && fs::path(image).extension() == ".prg") {
      const fs::path t64 = udir / "cache" / g_ver->id / (fs::path(image).stem().string() + ".t64");
      if (!WriteT64(image, t64)) {
        std::fprintf(stderr, "image: can't write %s\n", t64.string().c_str());
        return 1;
      }
      image = t64.string();
    }
  }
  SetCoreOptions();
  for (auto& [k, v] : opts) lr::SetOption(k, v);
  lr::SetKeyboard(KeyHeld);

  // The cores' folders: system\ (ROMs the core may look for), saves per core in userdata\cores\.
  const fs::path system_dir = base / "system", save_dir = udir / "cores";
  fs::create_directories(system_dir);
  fs::create_directories(save_dir);
  std::string err;
  const std::string core_dll = (base / "cores" / games8::CoreDll(g_ver->system)).string();
  emu::g_native = g_ver->native;
  if (emu::g_native) {
    emu::g_native_image = image;
    const bool c16 = g_ver->system == games8::System::C16, matrix = std::string(g_ver->game) == "matrix";
    emu::g_m = emu::MachineFor(*g_ver);
    vic20lite::SetRomDir((base / "roms" / "vic20").string());
    c64lite::SetRomDir((base / "roms" / "c64").string());
    zxlite::SetRomDir((base / "roms" / "zx").string());
    // (rows the raster has passed keep their codes for the frame: the games that rewrite them behind the raster)
    // (Iridis Alpha: its frame work rewrites the planet rows from line ~181, after they're shown - else the picture
    // had the next frame's characters at this frame's fine scroll)
    // (Mama Llama: its band-2 IRQ shifts the landscape rows 3-12 from line 160 on a wrap - shown a frame early, the
    // drawn scroll went -14, -6, -6, +2 instead of -6 every frame)
    // (Sheep in Space: the $E9 IRQ moves the ceiling's and ground's rows a cell after they're shown - a frame early
    // they'd be drawn with the old fine X, 8 pixels out)
    // (Metagalactic Llamas' title: its IRQ at line $AA moves the scrollers' rows 10-14 a cell just after they're shown)
    // (Batalyx's AMC II: the $BC IRQ copies the horizon's rows 1-9 at the new coarse offset after they're shown - drawn
    // from the frame's end they had the next frame's characters at this frame's fine X, a frame ahead)
    c64lite::SetRowLatch(std::string(g_ver->game) == "rmc" || std::string(g_ver->game) == "iridis_alpha" ||
                         std::string(g_ver->game) == "mama_llama" || std::string(g_ver->game) == "sheep_in_space" ||
                         std::string(g_ver->game) == "metagalactic_llamas" || std::string(g_ver->game) == "batalyx" ||
                         std::string(g_ver->game) == "romc");
    // (the border in front of sprites, as the VIC; border_covers=0: the old look, for comparisons)
    c64lite::SetBorderCovers(settings::Num("border_covers", 1) != 0);
    // (the top / bottom border as the VIC's flip-flop has it: Return of the Mutant Camels opens it - its sky and
    // ground run on into the border, sprites shown there)
    c64lite::SetBorderFlipFlop(std::string(g_ver->game) == "romc");
    // (sprites reused down the screen: drawn line by line with each line's registers)
    {
      const std::string gm = g_ver->game;
      c64lite::SetSpriteLines(gm == "mama_llama" || gm == "batalyx" || gm == "iridis_alpha" || gm == "sheep_in_space" ||
                              gm == "romc");
    }
    c16lite::SetRomDir((base / "roms" / "c16").string());
    c16lite::SetRam64K(c16 && matrix);
    emu::g_m->set_keyboard(KeyHeld);
    emu::g_m->set_ntsc(UseNtsc());
    emu::g_m->view_install();
  }
  if (emu::g_native ? !emu::g_m->load(image, &err)
                    : !lr::Load(core_dll, image, system_dir.string(), save_dir.string(), &err)) {
    std::fprintf(stderr, "load: %s\n", err.c_str());
    if (!headless && exhibit_port <= 0) SDL_ShowSimpleMessageBox(SDL_MESSAGEBOX_ERROR, g_ver->name, err.c_str(), nullptr);
    return 1;
  }
  ApplyCartFixes();
  emu::StartBootSkip();
  if (passlog) {
    auto log = [](uint32_t cyc, uint32_t fr) { std::fprintf(passlog, "%u,%u\n", fr, cyc); };
    emu::g_m->ops->set_pass_log(passlog_pc, log);
  }
  std::fprintf(stderr, "%s: %s - %.3f fps, %.0f Hz audio, aspect %.3f\n", g_ver->id, image.c_str(), emu::Fps(),
               emu::SampleRate(), emu::AspectRatio());

  // (a headless run is a test: its scores only into a folder of its own)
  scores8::Start(*g_ver, headless && userdata.empty() ? fs::path() : udir);

  std::vector<int16_t> wav_samples;
  if (headless) {
    emu::g_skip_ms = 0;   // (a skip all at once: the same frames every run)
    if (frames < 0) frames = 1500;
    const uint64_t t0 = SDL_GetTicksNS();
    for (int f = 0; f < frames; ++f) {
      g_frame_now = f;
      {
        float sx = 0, sy = 0;
        ScriptedStickAt(&sx, &sy);
        if (BxSwitchStep(ScriptedPadBits(), sx, sy)) continue;   // (paused: the frame not run)
        if (MamaPauseStep(ScriptedPadBits())) continue;
      }
      emu::SetButtons(ReadPad(nullptr, nullptr) | Scripted(f));
      for (const Poke& pk : pokes) {
        if (pk.frame != f) continue;
        if (emu::g_native) {
          if (emu::g_m->ops->ram_w) emu::g_m->ops->ram_w()[pk.addr & emu::g_m->ops->ram_mask] = pk.value;
        } else {   // (an emulated version: the core's system RAM)
          size_t n = 0;
          if (uint8_t* ram = lr::SystemRam(&n); ram && pk.addr < n) ram[pk.addr] = pk.value;
        }
      }
      for (auto& s : loadstates)
        if (s.frame == f && !LoadStateFile(s.path)) std::fprintf(stderr, "loadstate %s failed\n", s.path.c_str());
      const uint64_t t_emu = SDL_GetTicksNS();
      emu::RunFrame();
      KeepScore();
      if (!timing_file.empty())
        timing_rows.push_back(std::to_string(f) + "," + std::to_string((SDL_GetTicksNS() - t_emu) / 1000));
      auto& au = emu::Audio();
      if (!wav.empty()) wav_samples.insert(wav_samples.end(), au.begin(), au.end());
      au.clear();
      if (!trace_file.empty() && f >= trace0 && f <= trace1 && emu::CanPeek()) {
        static FILE* tf = std::fopen(trace_file.c_str(), "w");
        if (tf) {
          std::fprintf(tf, "%d", f);
          for (uint16_t ad : trace_addrs) 
            std::fprintf(tf, ",%u", !emu::g_native || g_ver->system != games8::System::C64 || (ad >> 9) != 0xD000 >> 9 ? emu::Peek(ad)
                                    : ad < 0xD100 ? c64lite::VicReg(ad & 0x3F) : c64lite::PairPixels(ad >> 3 & 7, ad & 7));
          std::fprintf(tf, "\n");
          if (f == trace1) std::fclose(tf), tf = nullptr;
        }
      }
      if (!flog_file.empty() && f >= flog0 - 1 && f <= flog1) {
        static FILE* ff = std::fopen(flog_file.c_str(), "w");
        static std::vector<uint32_t> prev;
        const lr::Frame& fr = emu::LastFrame();
        if (ff && f >= flog0 && prev.size() == fr.pixels.size()) {
          long changed = 0;
          int y0 = -1, y1 = -1;
          for (unsigned y = 0; y < fr.height; ++y) {
            long row = 0;
            for (unsigned x = 0; x < fr.width; ++x) row += fr.pixels[y * fr.width + x] != prev[y * fr.width + x];
            if (row) { if (y0 < 0) y0 = int(y); y1 = int(y); changed += row; }
          }
          std::fprintf(ff, "%d,%ld,%d,%d\n", f, changed, y0, y1);
          if (f == flog1) std::fclose(ff), ff = nullptr;
        }
        prev = fr.pixels;
      }
      const bool prof16 = emu::g_m == &emu::kC16Matrix || emu::g_m == &emu::kC16Voidrunner;
      const bool prof64 = emu::g_native && g_ver->system == games8::System::C64;
      const bool profa8 = emu::g_native && g_ver->system == games8::System::Atari8;
      if (pcprof0 >= 0 && emu::g_native && (prof16 || prof64 || profa8 || emu::IsVic20())) {
        auto set_prof = [&](uint64_t* p) {
          if (prof16) c16lite::SetPcProfile(p);
          else if (prof64) c64lite::SetPcProfile(p);
          else if (profa8) atarilite::SetPcProfile(p);
          else vic20lite::SetPcProfile(p);
        };
        if (f + 1 == pcprof0) pcprof.assign(0x20000, 0), set_prof(pcprof.data());
        if (f == pcprof1) {
          set_prof(nullptr);
          std::vector<uint32_t> idx;
          for (uint32_t k = 0; k < pcprof.size(); ++k)
            if (pcprof[k]) idx.push_back(k);
          std::sort(idx.begin(), idx.end(), [](uint32_t a, uint32_t b) { return pcprof[a] > pcprof[b]; });
          if (FILE* pf = std::fopen(pcprof_file.c_str(), "w")) {
            std::fprintf(pf, "pc,irq,cycles\n");
            for (uint32_t k : idx) std::fprintf(pf, "%04X,%u,%llu\n", k & 0xFFFF, k >> 16, (unsigned long long)pcprof[k]);
            std::fclose(pf);
          }
        }
      }
      for (auto& s : ramdumps)   // the machine's 64K as its CPU sees it (Fuse: llama_fuse_peek)
        if (s.frame == f) {
          if (emu::CanPeek()) {
            std::ofstream o(s.path, std::ios::binary);
            for (int a = 0; a < 65536; ++a) o.put(char(emu::Peek(uint16_t(a))));
          }
        }
      for (auto& s : savestates)
        if (s.frame == f && !SaveStateFile(s.path)) std::fprintf(stderr, "savestate %s failed\n", s.path.c_str());
      mxview::SetFine(int(settings::Num("test_fine", 1)));   // (tests: --set=test_fine=4 = the CRT off's picture)
      vr64view::SetFine(int(settings::Num("test_fine", 1)));
      vr16view::SetFine(int(settings::Num("test_fine", 1)));
      for (auto& s : shots)
        if (s.frame == f && !WriteBmp(s.path, emu::Picture(1.0))) std::fprintf(stderr, "shot %s failed\n", s.path.c_str());
      if (f >= pdump0 && f <= pdump1) {
        static FILE* pf = std::fopen(pdump_file.c_str(), "wb");
        for (int k = 0; k < pdump_n && pf; ++k) {
          if (emu::LowLag()) {   // (as a display at N x the frame rate draws them)
            float lvx = 0, lvy = 0;
            LivePilot(nullptr, &lvx, &lvy);
            emu::SetLive(true, lvx, lvy, emu::LiveLead(emu::Fps() * pdump_n));
          }
          const lr::Frame& p = emu::Picture(double(k + 1) / pdump_n);
          std::fwrite(p.pixels.data(), 4, p.pixels.size(), pf);
        }
        if (f == pdump1 && pf) std::fclose(pf), pf = nullptr;
      }
      if (f == glide_frame)
        for (int k = 0; k < glide_n; ++k)
          WriteBmp(glide_prefix + std::to_string(k) + ".bmp", emu::Picture(double(k + 1) / glide_n));
    }
    std::fprintf(stderr, "%d frames in %.2f s, picture %ux%u, aspect %.3f\n", frames, (SDL_GetTicksNS() - t0) / 1e9,
                 emu::LastFrame().width, emu::LastFrame().height, emu::AspectRatio());
    if (!wav.empty()) WriteWav(wav, wav_samples, uint32_t(emu::SampleRate()));
    if (!timing_file.empty()) {
      std::ofstream o(timing_file);
      for (const std::string& row : timing_rows) o << row << "\n";
    }
    scores8::Over();
    emu::Unload();
    SDL_Quit();
    return 0;
  }

  if (exhibit_port > 0 && win_w <= 0) win_w = 1280, win_h = 960;   // (the picture's size on the museum's screen)
  if (exhibit_raw) vic20lite::SetFineCap(2), zxlite::SetFineCap(2);
  if (exhibit_raw) c64lite::SetFineCap(2);   // (the game's own picture to the museum: glides at half pixels, not quarters)
  SDL_Window* win = SDL_CreateWindow(g_ver->name, win_w > 0 ? win_w : 1280, win_h > 0 ? win_h : 960,
                                     SDL_WINDOW_RESIZABLE | (win_w > 0 ? 0 : SDL_WINDOW_HIGH_PIXEL_DENSITY) |
                                         (exhibit_port > 0 ? exhibit::kWindowFlags : 0));
  // An exhibit draws in its hidden window as any game does - the CRT looks and all - and the picture is read back
  // from the graphics card for the museum. --exhibit-cpu: on a surface in memory instead (SDL's software renderer;
  // no CRT look).
  SDL_Surface* exhibit_surface =
      exhibit_port > 0 && exhibit_cpu ? SDL_CreateSurface(win_w, win_h, SDL_PIXELFORMAT_RGBA32) : nullptr;
  SDL_Renderer* ren = exhibit_surface ? SDL_CreateSoftwareRenderer(exhibit_surface) : win ? crt::CreateRenderer(win) : nullptr;
  if (!ren) { std::fprintf(stderr, "window: %s\n", SDL_GetError()); return 1; }
  crt::SetModeDefault(exhibit_port > 0 ? 2 : 1, 2);   // (the museum's screens: CRT++ unless set otherwise - owner 2026-12-15)
  if (exhibit_surface) {}
  else if (!crt::Init(ren)) std::fprintf(stderr, "crt: unavailable on renderer %s\n", SDL_GetRendererName(ren));
  SDL_Texture* crt_scene = nullptr;
  if (settings::Num("fullscreen", 1) != 0 && win_w <= 0) SDL_SetWindowFullscreen(win, true);
  SDL_SetRenderVSync(ren, settings::Num("vsync", 1) != 0 && fake_hz <= 0 && exhibit_port <= 0 ? 1 : 0);
  SDL_HideCursor();
  SDL_Texture* tex = nullptr;
  unsigned tw = 0, th = 0;
  SDL_AudioSpec spec{SDL_AUDIO_S16, 2, int(emu::SampleRate())};
  SDL_AudioStream* audio = SDL_OpenAudioDeviceStream(SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK, &spec, nullptr, nullptr);
  if (audio) SDL_ResumeAudioStreamDevice(audio);
  SDL_Gamepad* pad = nullptr;
  bool running = true, prev_back = false;
  // An exhibit: the museum's pad arrives with its ticks and is played here as a virtual controller - the only one
  // listened to (the real pad is the museum's: the visitor may be walking with it).
  SDL_JoystickID exhibit_pad_id = 0;
  SDL_Joystick* exhibit_pad = nullptr;
  exhibit::VirtualPad exhibit_pad2;   // (the second player's, while there is one)
  bool exhibit_sound = false;      // the sound goes to the museum with the pictures (its recorder), not the speakers
  std::vector<int16_t> exhibit_audio;
  bool exhibit_hold = false;       // the museum holds the game still (its start state, waiting for a visitor)
  int exhibit_load = -1, exhibit_save = -1;   // the tick's counters as last seen (-1: none yet)
  int exhibit_do = 0;              // 1: load the start state, 2: save it (at the loop's top)
  int exhibit_slot = 0;            // ... or another of the exhibit's states (the tick's slot)
  std::vector<uint8_t> exhibit_state;
  auto exhibit_tick = [&]() {   // waits for the museum's next refresh; false: the museum is gone
    exhibit::Tick t;
    if (!exhibit::WaitTick(&t)) return false;
    fake_hz = t.hz > 1 ? t.hz : 60;
    exhibit_hold = t.flags & 2;
    exhibit_sound = t.flags & 32;
    emu::g_original_pace = t.flags & 64;
    if (emu::g_native && emu::g_m->ops == &emu::kOpsC64) c64lite::MuteVoices(uint8_t(t.flags >> 2 & 7));
    const int lc = t.flags >> 8 & 15, sc = t.flags >> 12 & 15;
    if (exhibit_load >= 0 && lc != exhibit_load) exhibit_do = 1;
    else if (exhibit_save >= 0 && sc != exhibit_save) exhibit_do = 2;
    exhibit_load = lc, exhibit_save = sc;
    if (exhibit_do) exhibit_slot = t.slot;
    // (bit 7: the slot is Batalyx's sub-game to go to, 1-6 - the museum's face picked, as our RB ring types it)
    if ((t.flags & 128) && t.slot >= 1 && t.slot <= 6 && !g_switch_key) {
      const int scr = BxScreen();
      if (scr >= 0 && scr != t.slot - 1) BxType(t.slot - 1);
    }
    if (audio) SDL_SetAudioStreamGain(audio, t.volume / 255.f);
    if (exhibit_pad) {
      const bool playing = t.flags & 1;
      for (int b = 0; b < SDL_GAMEPAD_BUTTON_COUNT; ++b)
        SDL_SetJoystickVirtualButton(exhibit_pad, b, playing && (t.buttons >> b & 1));
      for (int a = 0; a < 6; ++a) {
        int v = playing ? t.axes[a] : 0;
        if (a >= SDL_GAMEPAD_AXIS_LEFT_TRIGGER) v = v * 2 - 32768;   // (a virtual trigger rests at the axis's low end)
        SDL_SetJoystickVirtualAxis(exhibit_pad, a, Sint16(std::clamp(v, -32768, 32767)));
      }
      exhibit_pad2.Follow(exhibit::Second());
    }
    return true;
  };
  if (exhibit_port > 0) {
    if (!exhibit::Open(exhibit_port)) return 1;
    SDL_VirtualJoystickDesc desc;
    SDL_INIT_INTERFACE(&desc);
    desc.type = SDL_JOYSTICK_TYPE_GAMEPAD;
    desc.naxes = SDL_GAMEPAD_AXIS_COUNT;
    desc.nbuttons = SDL_GAMEPAD_BUTTON_COUNT;
    desc.name = "The museum's controller";
    exhibit_pad_id = SDL_AttachVirtualJoystick(&desc);
    exhibit_pad = exhibit_pad_id ? SDL_OpenJoystick(exhibit_pad_id) : nullptr;
    if (!exhibit_pad) std::fprintf(stderr, "exhibit: no virtual controller (%s)\n", SDL_GetError());
    if (!exhibit_tick()) running = false;
  }
  double frame_ns = 1e9 / emu::Fps();   // (again each frame: a restart may change the machine's video standard)
  uint64_t next = SDL_GetTicksNS();
  int frame = 0, presents = 0;
  uint32_t prev_held = 0;
  // Display-locked pacing: when the display's refresh is a near-whole multiple N of the game's frame rate (within 1%:
  // NTSC 60.285 / 59.83 / 59.92 on 60 / 120 / 240 Hz), one emulated frame every N refreshes - counted from the
  // presents (vsync), missed refreshes included - instead of a timer, which beat against the vsync: with the timer a
  // frame landed one refresh early or late every ~0.4 s on 120 Hz (retro8 --timing, tools/pacing.py). The game then
  // runs at refresh / N (60.285 -> 59.98: 0.5% slow) and the sound is resampled to match (SDL's frequency ratio, with
  // a nudge from the queue's level). Otherwise (PAL on 60 / 120 Hz, 144 Hz ...) the timer as before.
  int lock_n = 0, lock_phase = 0;
  double refresh_hz = 0;
  uint64_t last_present = 0;
  auto set_fullscreen = [&](bool on) {
    if (exhibit_port > 0) return;
    SDL_SetWindowFullscreen(win, on);
    settings::Save("fullscreen", on ? "1" : "0");
  };
  // Low input lag (setting input_lag): with the refresh locked, each loop's work (controls, frame, picture) is ~1 ms,
  // then it waited ~7 ms (120 Hz) for the refresh - the controls read straight after the last one. Now the loop
  // first sleeps until just before the next refresh is due (the last present's return + a period - the work, as
  // measured, - a margin), so what is shown was read that much later. A missed refresh (two periods between
  // presents) widens the margin by 1 ms. And the GPU keeps one frame in flight, not two (a frame drawn doesn't wait
  // behind another).
  uint64_t t_presented = 0;          // when the last present returned (~the refresh)
  double work_ns = 1.5e6;            // the loop's work, smoothed (top of the loop to the present)
  double late_margin_ns = 2e6;
  bool late_waited = false;
  int late_clean = 0;                // presents since the margin last changed
  int frames_in_flight = 0;
  DropLog drops;
  while (running) {
    const bool low_lag = emu::LowLag();
    if (const int want = low_lag ? 1 : 2; want != frames_in_flight) {
      if (SDL_GPUDevice* d = SDL_GetGPURendererDevice(ren)) SDL_SetGPUAllowedFramesInFlight(d, Uint32(want));
      frames_in_flight = want;
    }
    late_waited = false;
    // (the timer's pacing too - 90 Hz, 144 Hz, PAL: with vsync the present still returns at the refresh)
    // (an exhibit: the museum's tick has just come - nothing to wait for)
    if (low_lag && !exhibit::On() && (fake_hz > 0 || settings::Num("vsync", 1) != 0) && refresh_hz > 0 &&
        t_presented && !menu::IsOpen()) {
      const double period_ns = 1e9 / refresh_hz;
      const double wait = period_ns - work_ns - late_margin_ns - double(SDL_GetTicksNS() - t_presented);
      if (wait > 2e5) {
        SDL_DelayPrecise(uint64_t(wait));
        late_waited = true;
      }
    }
    const uint64_t t_work0 = SDL_GetTicksNS();
    if (exhibit_do) {   // (the museum: the exhibit's start state - the lawn at level 1, ready for a visitor)
      const fs::path sdir = exhibit_states.empty() ? udir : fs::absolute(exhibit_states);
      std::error_code sec;
      if (!exhibit_states.empty()) fs::create_directories(sdir, sec);
      const fs::path start =
          sdir / (exhibit_slot == 0 ? std::string("exhibit_start.state") : "exhibit_state" + std::to_string(exhibit_slot) + ".state");
      if (exhibit_do == 1 ? !LoadStateFile(start) : !SaveStateFile(start))
        std::fprintf(stderr, "exhibit: start state %s failed\n", exhibit_do == 1 ? "load" : "save");
      if (exhibit_do == 1) emu::Audio().clear();
      exhibit_do = 0;
    }
    SDL_Event e;
    while (SDL_PollEvent(&e)) {
      if (e.type == SDL_EVENT_QUIT) running = false;
      else if (e.type == SDL_EVENT_KEY_DOWN && e.key.scancode == SDL_SCANCODE_ESCAPE && !menu::IsOpen()) menu::Open();
      else if (e.type == SDL_EVENT_KEY_DOWN && e.key.scancode == SDL_SCANCODE_F11)
        set_fullscreen(!(SDL_GetWindowFlags(win) & SDL_WINDOW_FULLSCREEN));
      else if (e.type == SDL_EVENT_WINDOW_FOCUS_GAINED) SDL_HideCursor();
      else if (e.type == SDL_EVENT_WINDOW_FOCUS_LOST) SDL_ShowCursor();
      else if (exhibit_port > 0 && e.type >= SDL_EVENT_JOYSTICK_AXIS_MOTION && e.type < SDL_EVENT_FINGER_DOWN &&
               e.jdevice.which != exhibit_pad_id && (!exhibit_pad2.id || e.jdevice.which != exhibit_pad2.id) &&
               e.type != SDL_EVENT_GAMEPAD_REMOVED) {}   // (an exhibit: only the museum's controller)
      else pads::HandleEvent(e);
    }
    pad = pads::Current();
    const uint64_t now = SDL_GetTicksNS();
    {
      const bool back = pad && SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_BACK);
      const uint32_t held = controls::Held(pad), pressed = held & ~prev_held;
      prev_held = held;
      if (!menu::IsOpen() && back && !prev_back) menu::Open();
      prev_back = back;
      if (menu::IsOpen()) {
        menu::Nav nav = menu::ReadNav(pad, SDL_GetKeyboardState(nullptr));
        for (int b = 0; b < controls::kButtonCount; ++b)
          if (pressed >> b & 1) { nav.new_button = b; break; }
        switch (menu::Update(nav, now)) {
          case menu::kQuit: running = false; break;
          case menu::kToggleFullscreen: set_fullscreen(!(SDL_GetWindowFlags(win) & SDL_WINDOW_FULLSCREEN)); break;
          case kReset:
            SetCoreOptions();   // (the video standard: the core's model / our c64lite timing)
            if (emu::g_native) emu::g_m->set_ntsc(UseNtsc());
            scores8::Over();
            emu::Reset();
            ApplyCartFixes();
            menu::Toast("Restarting the game", now);
            break;
          case menu::kSaveState:
            menu::Toast(SaveStateFile(StatePath(udir)) ? "State saved (" + SlotInfo(udir) + ")" : "Save failed", now);
            break;
          case menu::kLoadState:
            if (!emu::g_native && lr::Starting())
              menu::Toast("The game is still starting - try again in a moment", now);
            else
              menu::Toast(LoadStateFile(StatePath(udir)) ? "State loaded (" + SlotInfo(udir) + ")"
                                                         : "No state in this slot", now);
            emu::Audio().clear();
            break;
          default: break;
        }
        next = now;   // paused: no catching up afterwards
        lock_phase = 0;
      }
    }
    // Batalyx's sub-game switcher: held RB pauses (the frames not run) with the radial menu up
    bool bx_paused = false, ml_paused = false;
    if (menu::IsOpen()) {
      g_bx.open = false;
    } else {
      float sx = 0, sy = 0;
      if (pad) {
        sx = SDL_GetGamepadAxis(pad, SDL_GAMEPAD_AXIS_LEFTX) / 32767.f;
        sy = SDL_GetGamepadAxis(pad, SDL_GAMEPAD_AXIS_LEFTY) / 32767.f;
        const float dx = float(SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_RIGHT)) -
                         float(SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_LEFT));
        const float dy = float(SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_DOWN)) -
                         float(SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_UP));
        if (dx != 0 || dy != 0) sx = dx, sy = dy;
      }
      ScriptedStickAt(&sx, &sy);
      bx_paused = BxSwitchStep(controls::Held(pad) | ScriptedPadBits(), sx, sy);
      ml_paused = !bx_paused && MamaPauseStep(controls::Held(pad) | ScriptedPadBits());
      if (bx_paused || ml_paused) next = now, lock_phase = 0;
    }
    int todo = 0;
    {
      const SDL_DisplayMode* mode = SDL_GetCurrentDisplayMode(SDL_GetDisplayForWindow(win));
      refresh_hz = mode && mode->refresh_rate_numerator > 0
                       ? double(mode->refresh_rate_numerator) / std::max(1, mode->refresh_rate_denominator)
                       : (mode ? double(mode->refresh_rate) : 0.0);
      if (fake_hz > 0) refresh_hz = fake_hz;
      const int n = refresh_hz > 0 ? int(std::lround(refresh_hz / emu::Fps())) : 0;
      const bool vsync_on = settings::Num("vsync", 1) != 0;
      lock_n = vsync_on && n >= 1 && std::fabs(refresh_hz / n / emu::Fps() - 1.0) < 0.01 ? n : 0;
    }
    if (!menu::IsOpen() && !bx_paused && !ml_paused) {
      frame_ns = 1e9 / emu::Fps();
      // the refreshes since the last present (1, or more when one was missed)
      int vsyncs = 1;
      if (last_present && refresh_hz > 0) {
        const double period_ns = 1e9 / refresh_hz;
        vsyncs = std::clamp(int(std::lround(double(now - last_present) / period_ns)), 1, 4 * std::max(1, lock_n));
        // Only misses that look like ours: two within half a second, the work short (the desktop's compositor
        // drops the odd refresh as often with input_lag normal - ~10 in 20 s windowed; a skip's long frames
        // miss either way), not in the first second (the window's creation stalls a few presents). After 5 s
        // clean, 0.25 ms back.
        const bool ours = vsyncs > 1 && late_waited && presents > int(refresh_hz) && work_ns < period_ns * 0.5;
        if (ours && late_clean < int(refresh_hz / 2)) {
          late_margin_ns = std::min(late_margin_ns + 1e6, period_ns * 0.6);
          late_clean = 0;
        } else if (ours) {
          late_clean = 0;
        } else if (++late_clean > int(refresh_hz * 5)) {
          late_margin_ns = std::max(late_margin_ns - 2.5e5, 2e6);
          late_clean = 0;
        }
      }
      if (lock_n > 0) {
        lock_phase += vsyncs;
        while (lock_phase >= lock_n && todo < 4) { lock_phase -= lock_n; ++todo; }
        if (lock_phase >= lock_n) lock_phase = 0;   // (far behind: don't run frames in a burst)
        next = now + uint64_t(frame_ns);            // (the timer picks up from here if the lock ends)
      } else {
        while (now >= next && todo < 4) { next += uint64_t(frame_ns); ++todo; }
        if (now > next + uint64_t(frame_ns * 8)) next = now;
      }
    }
    // The museum's recorder (the sound going with the pictures): the game's time is the film's, a tick = one film
    // frame - not this computer's clock (the film is written faster or slower than it plays: the game ran slow in
    // it, and its sound came short).
    if (exhibit_sound && fake_hz > 0 && !menu::IsOpen() && !bx_paused && !ml_paused) {
      static double film_phase = 0;
      film_phase += emu::Fps() / fake_hz;
      todo = 0;
      while (film_phase >= 1.0 && todo < 4) { film_phase -= 1.0; ++todo; }
      next = now + uint64_t(frame_ns), lock_phase = 0;
    }
    if (exhibit_hold) todo = 0, next = now, lock_phase = 0;
    g_window_keys = !menu::IsOpen();
    const uint64_t t_emu0 = SDL_GetTicksNS();
    for (int k = 0; k < todo; ++k) {
      g_frame_now = frame;
      emu::SetButtons(ReadPad(pad, SDL_GetKeyboardState(nullptr)) | Scripted(frame));
      for (auto& s : loadstates)
        if (s.frame == frame && !LoadStateFile(s.path)) std::fprintf(stderr, "loadstate %s failed\n", s.path.c_str());
      emu::RunFrame();
      KeepScore();
      ++frame;
      auto& au = emu::Audio();
      if (exhibit_sound && exhibit_audio.size() < 48000 * 2) exhibit_audio.insert(exhibit_audio.end(), au.begin(), au.end());
      if (audio && !au.empty() && !exhibit_sound) {
        if (SDL_GetAudioStreamQueued(audio) > int(emu::SampleRate()) * 4 / 10) SDL_ClearAudioStream(audio);
        // locked: the game makes its sound at refresh / N frames a second, not its own rate - play it that much
        // slower / faster, nudged toward ~50 ms queued so it never runs dry or piles up
        float ratio = 1.0f;
        if (lock_n > 0) {
          const double queued_s = SDL_GetAudioStreamQueued(audio) / (4.0 * emu::SampleRate());
          const double nudge = std::clamp((queued_s - 0.05) / 0.05, -1.0, 1.0) * 0.003;
          ratio = float(refresh_hz / lock_n / emu::Fps() * (1.0 + nudge));
        }
        SDL_SetAudioStreamFrequencyRatio(audio, ratio);
        // nearly dry (the start, after a pause): a little silence first, so the queue sits near its target at once
        // instead of crackling for the seconds the rate nudge would take to fill it
        if (SDL_GetAudioStreamQueued(audio) < int(4 * emu::SampleRate() * 0.01)) {
          static const std::vector<int16_t> silence(size_t(2 * 48000 * 0.04), 0);
          SDL_PutAudioStreamData(audio, silence.data(),
                                 int(std::min(silence.size(), size_t(2 * emu::SampleRate() * 0.04)) * sizeof(int16_t)));
        }
        volume::Put(audio, au.data(), au.size());
      }
      au.clear();
      for (auto& s : shots)
        if (s.frame == frame - 1) WriteBmp(s.path, emu::Picture(1.0));
      if (frames >= 0 && frame >= frames) running = false;
    }
    // how far real time is through the last frame run (it was due at next - frame_ns): the smooth look draws that moment
    const double alpha = menu::IsOpen() || bx_paused || ml_paused ? 1.0
                         : lock_n > 0 ? double(lock_phase + 1) / lock_n   // (refresh 1 of N shows 1/N of the frame ...)
                                      : 1.0 - double(int64_t(next - now)) / frame_ns;
    // every picture answers the stick (input_lag low): read it now for the ship's prediction past the last pass
    if (low_lag && !menu::IsOpen() && !bx_paused && !ml_paused) {
      float lvx = 0, lvy = 0;
      LivePilot(pad, &lvx, &lvy);
      emu::SetLive(true, lvx, lvy, emu::LiveLead(refresh_hz));
    } else {
      emu::SetLive(false, 0, 0, 0);
    }
    // Matrix C16's picture 4x finer: its scrolling grid solid at quarter pixels (the CRT takes it as a supersampled
    // picture; the same picture whatever the CRT setting - mx_view.cpp).
    mxview::SetFine(4);
    vr64view::SetFine(4);   // (Voidrunner C64 / C16: their dots and glides at quarter pixels)
    vr16view::SetFine(4);
    const lr::Frame& whole = emu::Picture(alpha);
    const int sc = int(std::max(1u, whole.scale));
    // the border option follows the fill setting as it changes (the cores take it on their next frame)
    static std::string applied_border;
    if (!emu::g_native && BorderSetting() != applied_border) {
      if (!applied_border.empty()) SetCoreOptions();
      applied_border = BorderSetting();
    }
    // filling: the game's screen cut out of the picture (its aspect follows)
    SDL_Rect box{0, 0, 0, 0};
    if (whole.width) {   // (the box in machine pixels, then in the frame's)
      lr::Frame logical;
      logical.width = whole.width / sc, logical.height = whole.height / sc;
      box = FillBox(logical);
      box = {box.x * sc, box.y * sc, box.w * sc, box.h * sc};
    }
    static lr::Frame cut;
    const bool cropped = box.w > 0 && (box.w != int(whole.width) || box.h != int(whole.height));
    if (cropped) {
      cut.width = unsigned(box.w);
      cut.height = unsigned(box.h);
      // (a box may reach past the picture: margins the game's screen doesn't have, black)
      cut.pixels.assign(size_t(box.w) * box.h, 0);
      const int x0 = std::max(box.x, 0), x1 = std::min(box.x + box.w, int(whole.width));
      for (int y = 0; y < box.h; ++y) {
        const int sy = box.y + y;
        if (sy < 0 || sy >= int(whole.height) || x1 <= x0) continue;
        std::memcpy(&cut.pixels[size_t(y) * box.w + (x0 - box.x)], &whole.pixels[size_t(sy) * whole.width + x0],
                    size_t(x1 - x0) * 4);
      }
    }
    const lr::Frame* fp = cropped ? &cut : &whole;
    // Deflex V's colours inverted (owner 2026-12-14: "from a bright white to a more sedate black"): the VIC's black and
    // white swapped in the picture, the other colours as they are - native and emulated alike.
    static lr::Frame inverted;
    if (fp->width && g_ver && std::string(g_ver->game) == "deflex_v" && settings::Str("deflex_colours", "original") == "inverted") {
      inverted.width = fp->width, inverted.height = fp->height, inverted.scale = fp->scale;
      inverted.pixels = fp->pixels;
      for (uint32_t& px : inverted.pixels) {
        const uint32_t c = px & 0xFFFFFFu;
        if (c == 0) px = (px & 0xFF000000u) | 0xFFFFFFu;
        else if (c == 0xFFFFFFu) px &= 0xFF000000u;
      }
      fp = &inverted;
    }
    const lr::Frame& f = *fp;
    // THE MUSEUM DRAWS THE LOOK (--exhibit-raw): nothing over the picture - the frame and how to draw it go as they are
    const std::string game_now = g_ver ? g_ver->game : "";
    const bool raw = exhibit_raw && exhibit::On() && !exhibit_surface && f.width && !menu::Shown() &&
                     !menu::ToastShown(SDL_GetTicksNS()) && !ml_paused && !bx_paused &&
                     (exhibit_raw_always || (game_now != "deflex_v" && game_now != "super_deflex"));
    if (raw) {
      int ww = 0, wh = 0;
      SDL_GetRenderOutputSize(ren, &ww, &wh);
      crt::LoadSettings();
      float aspect = emu::AspectRatio() > 0 ? float(emu::AspectRatio()) : float(whole.width) / float(whole.height);
      if (cropped) aspect *= (float(f.width) / whole.width) / (float(f.height) / whole.height);
      const bool sharp = settings::Str("picture_filter", "sharp") == "sharp";
      const int lines_w = int(f.width) / sc, lines_h = int(f.height) / sc;
      float h = float(wh), w = h * aspect;
      if (w > ww) { w = float(ww); h = w / aspect; }
      float look[exhibit::kLookFloats] = {};
      look[0] = float(ww), look[1] = float(wh);
      look[2] = std::floor((ww - w) / 2), look[3] = std::floor((wh - h) / 2), look[4] = w, look[5] = h;
      look[6] = float(lines_w), look[7] = float(lines_h), look[8] = sharp ? 1.f : 0.f;
      crt::Look(&look[16]);   // (16 ..: mode, then the CRT's numbers - crt.h)
      // (CRT off and sharp: a whole number of the game's lines, as drawn here)
      if (look[16] == 0 && sharp && FillSetting() == "off" && h >= lines_h) {
        h = std::floor(h / lines_h) * lines_h, w = h * aspect;
        look[2] = std::floor((ww - w) / 2), look[3] = std::floor((wh - h) / 2), look[4] = w, look[5] = h;
      }
      ++presents;
      const double work = double(SDL_GetTicksNS() - t_work0);
      work_ns = work > work_ns ? work : work_ns * 0.98 + work * 0.02;
      ExhibitState(exhibit_state);
      exhibit::SendRaw(f.pixels.data(), int(f.width), int(f.height), int(f.width * 4), look,
                       uint32_t((SDL_GetTicksNS() - t_work0) / 1000), exhibit_state.data(),
                       uint32_t(exhibit_state.size()), exhibit_audio.data(),
                       uint32_t(exhibit_audio.size() * sizeof(int16_t)));
      exhibit_audio.clear();
      if (!exhibit_tick()) running = false;
      t_presented = SDL_GetTicksNS();
      last_present = now;
      continue;
    }
    if (f.width) {
      if (!tex || tw != f.width || th != f.height) {
        if (tex) SDL_DestroyTexture(tex);
        tex = SDL_CreateTexture(ren, SDL_PIXELFORMAT_XRGB8888, SDL_TEXTUREACCESS_STREAMING, int(f.width), int(f.height));
        tw = f.width;
        th = f.height;
      }
      if (bx_paused) {   // (the game behind the switcher pixel-crunched: blocks of 6 of its pixels, dimmed)
        static std::vector<uint32_t> crunched;
        radial::Crunch(f.pixels.data(), int(f.width), int(f.height), std::max(1, int(f.width) / 64), 0.55f, crunched);
        SDL_UpdateTexture(tex, nullptr, crunched.data(), int(f.width * 4));
      } else {
        SDL_UpdateTexture(tex, nullptr, f.pixels.data(), int(f.width * 4));
      }
    }
    int ww = 0, wh = 0;
    SDL_GetRenderOutputSize(ren, &ww, &wh);
    crt::LoadSettings();
    const bool use_crt = crt::Mode() > 0 && ww > 0 && wh > 0 && tex && !exhibit_surface;
    SDL_SetRenderDrawColor(ren, 0, 0, 0, 255);
    SDL_RenderClear(ren);
    if (tex) {
      // the core's display aspect, as big as fits; "sharp" = a whole multiple of the lines when the CRT is off
      float aspect = emu::AspectRatio() > 0 ? float(emu::AspectRatio()) : float(whole.width) / float(whole.height);
      if (cropped) aspect *= (float(box.w) / whole.width) / (float(box.h) / whole.height);
      const std::string fill = FillSetting();
      float h = float(wh), w = h * aspect;
      if (w > ww) { w = float(ww); h = w / aspect; }
      const bool sharp = settings::Str("picture_filter", "sharp") == "sharp";
      const float lines = float(th / sc);
      if (sharp && !use_crt && fill == "off" && h >= lines) { h = std::floor(h / lines) * lines; w = h * aspect; }
      SDL_FRect dst{std::floor((ww - w) / 2), std::floor((wh - h) / 2), w, h};
      SDL_SetTextureScaleMode(tex, sharp ? SDL_SCALEMODE_NEAREST : SDL_SCALEMODE_LINEAR);
      if (use_crt) crt::DrawPicture(ren, tex, dst, float(tw / sc), float(th / sc));   // (finer: supersampled)
      else SDL_RenderTexture(ren, tex, nullptr, &dst);
      DeflexHelpers(ren, dst, ww, wh);
      SdfxHelpers(ren, dst, ww, wh);
    }
    (void)crt_scene;
    if (ml_paused) {   // (the picture stays as it stopped; a dark band across the middle with the word)
      const float unit = std::max(2.f, std::floor(wh / 160.f));
      SDL_SetRenderDrawBlendMode(ren, SDL_BLENDMODE_BLEND);
      SDL_SetRenderDrawColor(ren, 0, 0, 0, 170);
      const SDL_FRect band{0, wh / 2.f - unit * 14, float(ww), unit * 33};
      SDL_RenderFillRect(ren, &band);
      pixfont::Text(ren, "PAUSED", ww / 2.f, wh / 2.f - unit * 10, unit * 1.6f, pixfont::Col{1.f, 1.f, 1.f}, 1.f);
      pixfont::Text(ren, pads::Say("{START} TO CARRY ON"), ww / 2.f, wh / 2.f + unit * 4, unit * 0.8f,
                    pixfont::Col{0.7f, 0.7f, 0.7f}, 1.f);
      if (emu::g_native)   // (the wave's hint: its aliens' shortest way to a ZAP - mlview::HintFor)
        if (const mlview::WaveHint h = mlview::HintFor(99); h.ok)
          pixfont::Text(ren, std::string("HINT  ") + h.line1 + " - " + h.line2, ww / 2.f, wh / 2.f + unit * 12.f,
                        unit * 0.8f, pixfont::Col{0.45f, 0.85f, 1.f}, 1.f);
    }
    if (bx_paused)
      radial::Draw(ren, ww, wh, kBxNames, g_bx.hi, g_bx.cur, pixfont::Col{90 / 255.f, 1.f, 120 / 255.f},
                   pads::Say("STICK TO CHOOSE - LET GO OF {RB}"));
    if (menu::Shown()) menu::Draw(ren, ww, wh);
    menu::DrawToast(ren, ww, wh, SDL_GetTicksNS());
    if (menu_test && presents == 0) menu::Open(menu_test == 2);
    if (winshot_at >= 0 && presents == winshot_at) {
      if (SDL_Surface* sf = SDL_RenderReadPixels(ren, nullptr)) {
        if (!SDL_SaveBMP(sf, winshot_file.c_str())) std::fprintf(stderr, "winshot: %s\n", SDL_GetError());
        SDL_DestroySurface(sf);
      }
      running = false;
    }
    ++presents;
    const uint64_t t_present0 = SDL_GetTicksNS();
    // (the work: a slow one counts at once, a quick one eases the estimate down)
    const double work = double(t_present0 - t_work0);
    work_ns = work > work_ns ? work : work_ns * 0.98 + work * 0.02;
    if (exhibit::On() && !exhibit_surface) {   // (the museum is the display: the picture goes there)
      if (SDL_Surface* sf = SDL_RenderReadPixels(ren, nullptr)) {
        SDL_Surface* out = sf->format == SDL_PIXELFORMAT_RGBA32 ? sf : SDL_ConvertSurface(sf, SDL_PIXELFORMAT_RGBA32);
        ExhibitState(exhibit_state);
        if (out)
          exhibit::SendFrame(out->pixels, out->w, out->h, out->pitch, uint32_t((SDL_GetTicksNS() - t_work0) / 1000),
                             exhibit_state.data(), uint32_t(exhibit_state.size()), exhibit_audio.data(),
                             uint32_t(exhibit_audio.size() * sizeof(int16_t)));
        exhibit_audio.clear();
        if (out && out != sf) SDL_DestroySurface(out);
        SDL_DestroySurface(sf);
      }
    }
    // (an exhibit's hidden window is never shown: reading the picture back has already sent the frame's drawing to
    // the graphics card - presenting it as well only waits)
    if (exhibit_port <= 0 || exhibit_surface) SDL_RenderPresent(ren);
    if (exhibit::On() && exhibit_surface) {
      ExhibitState(exhibit_state);
      exhibit::SendFrame(exhibit_surface->pixels, exhibit_surface->w, exhibit_surface->h, exhibit_surface->pitch,
                         uint32_t((SDL_GetTicksNS() - t_work0) / 1000), exhibit_state.data(),
                         uint32_t(exhibit_state.size()));
    }
    if (exhibit_port > 0) {   // (its next refresh: the next tick)
      if (!exhibit_tick()) running = false;
    } else if (fake_hz > 0) {   // (a display of that refresh: the present returns at its next refresh)
      static uint64_t fake_next = 0;
      const uint64_t period = uint64_t(1e9 / fake_hz), t = SDL_GetTicksNS();
      if (!fake_next || t > fake_next + period) fake_next = t;
      while (fake_next <= t) fake_next += period;
      SDL_DelayPrecise(fake_next - t);
    }
    const uint64_t t_before = t_presented;
    t_presented = SDL_GetTicksNS();
    if (exhibit_port <= 0 && refresh_hz > 0 && !menu::IsOpen() && (fake_hz > 0 || settings::Num("vsync", 1) != 0))
      drops.Present(1e9 / refresh_hz, t_before, t_work0, t_present0, t_presented);
    last_present = now;
    if (!timing_file.empty()) {
      static uint64_t t_start = t_present0;
      const uint64_t t_done = SDL_GetTicksNS();
      char row[224];
      const double audio_ms = audio ? SDL_GetAudioStreamQueued(audio) / (4.0 * emu::SampleRate()) * 1000 : 0;
      std::snprintf(row, sizeof row, "%d,%llu,%d,%llu,%llu,%.3f,%.1f,%llu,%.0f", presents,
                    (unsigned long long)((t_done - t_start) / 1000), todo,
                    (unsigned long long)((t_present0 - t_emu0) / 1000),
                    (unsigned long long)((t_done - t_present0) / 1000), alpha, audio_ms,
                    (unsigned long long)((t_done - t_work0) / 1000), late_margin_ns / 1000);
      timing_rows.push_back(row);
    }
  }
  drops.Write();
  if (!timing_file.empty()) {
    std::ofstream o(timing_file);
    for (const std::string& row : timing_rows) o << row << "\n";
  }
  if (audio) SDL_DestroyAudioStream(audio);
  if (tex) SDL_DestroyTexture(tex);
  scores8::Over();
  emu::Unload();
  crt::Shutdown();
  SDL_DestroyRenderer(ren);
  SDL_DestroyWindow(win);
  SDL_Quit();
  return 0;
}
