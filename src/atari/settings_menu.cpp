#include "settings_menu.h"

#include <algorithm>
#include <cmath>
#include <cctype>
#include <cstring>
#include <cstdio>
#include <cstdlib>
#include <ctime>
#include <vector>

#include "crt.h"
#include "input.h"
#include "blmenu.h"
#include "lsmenu.h"
#include "log.h"
#include "glyphs.h"
#include "../pixfont.h"
#include "remap.h"
#include "savestate.h"
#include "settings.h"
#include "steam.h"

namespace menu {
namespace {

std::string g_steam_status;  // ADD TO STEAM's last outcome (shown on its row)
// Savestates: a save / load asked for (main takes it), the last outcome, and what the panel shows of the slot.
StateRequest g_state_request;
bool g_state_requested = false;
std::string g_state_status;
std::function<bool(int, savestate::Info*)> g_state_peek;
int g_peeked_slot = -1;  // the slot g_peek / g_thumb show (-1: look again)
bool g_peek_ok = false;
savestate::Info g_peek;
SDL_Texture* g_thumb = nullptr;

enum class Kind { kToggle, kSlider, kChoice, kFullscreen, kResetCrt, kInfo, kSteam, kSaveState, kLoadState };  // kInfo: a line to read (choices[0])
// kSteam: ADD TO STEAM (steam.h), done on A; the outcome shown on the row.
// kSaveState / kLoadState: the slot (state_slot) saved / loaded on A - main does it (TakeStateRequest).

struct Item {
  const char* section;  // "general", "crt" or a game id
  const char* label;
  const char* key;
  Kind kind;
  double def = 0, lo = 0, hi = 1, step = 0.05;
  std::vector<const char*> choices = {};  // kChoice: the names of 0, 1, 2...
  const char* help = "";
  bool next_start = false;  // read when the game starts, not while it runs
};

struct Section {
  const char* id;
  const char* title;
};

// Every section folds away ([+] / [-]). The Settings disk lists them in this order (not the save states or the
// controls: those are a game's); in a game the order is Open's: save states, the game's own, its controls, then
// GENERAL and the CRT looks (owner 2026-11-20: the most used nearest the top).
const Section kSections[] = {
    {"states", "SAVE STATES"},    {"general", "GENERAL"},       {"llamatron", "LLAMATRON"},
    {"gridrunner", "SUPER GRIDRUNNER"}, {"photonstorm", "PHOTON STORM"}, {"andes", "ANDES ATTACK"},
    {"rmc", "MUTANT CAMELS"},
    {"defender2", "DEFENDER 2"},  {"hardcore", "HARDCORE"},  {"llamazap", "LLAMAZAP"},
    {"tripatron", "TRIP-A-TRON"},
    {"tripkeys", "TRIP-A-TRON CONTROLS"},
    {"controls", "CONTROLS"},     {"crt", "CRT LOOK"},       {"crtpp", "CRT++"},
};

// The defaults here must match the ones where each setting is read.
const std::vector<Item>& Items() {
  static const std::vector<Item> items = {
      {"states", "SLOT", "state_slot", Kind::kChoice, 0, 0, 3, 1, {"1", "2", "3", "4"},
       "Which of the game's four slots SAVE STATE / LOAD STATE use (and F2 / F4 on the keyboard)."},
      {"states", "SAVE STATE", "", Kind::kSaveState, 0, 0, 1, 1, {},
       "Press {A}: the game as it is now goes into this slot (what was there goes). F2 on the keyboard."},
      {"states", "LOAD STATE", "", Kind::kLoadState, 0, 0, 1, 1, {},
       "Press {A}: back to the moment in this slot, and play on from there. F4 on the keyboard."},

      {"general", "CRT LOOK", "crt", Kind::kChoice, 2, 0, 2, 1, {"OFF", "CRT+", "CRT++"},
       "CRT+: scanlines, mask and glow, like a TV of the time. CRT++: psychedelic trails on top (F9). In a game: that game's own."},
      {"general", "VOLUME", "volume", Kind::kSlider, 1, 0, 1, 0.05, {},
       "Master volume for every game (0.5 is about half as loud)."},
      {"general", "REMASTER", "remaster", Kind::kToggle, 1, 0, 1, 1, {},
       "Sprites drawn smooth by the PC at 4x, sliding between frames (F8). Off: the ST's own picture."},
      {"general", "RUN-AHEAD", "remaster_ahead", Kind::kChoice, 2, 0, 3, 1, {"OFF", "1 FRAME", "2 FRAMES", "3 FRAMES"},
       "Remaster only: runs the game ahead to cut the delay between the pad and the picture (F7). 2 is the sweet spot."},
      {"general", "RUMBLE", "rumble", Kind::kToggle, 1, 0, 1, 1, {},
       "The pad rumbles when you lose a life (long) and on smart bombs (short). Trip-A-Tron has its own, on the "
       "music's beats (its section)."},
      {"general", "FULLSCREEN", "", Kind::kFullscreen, 1, 0, 1, 1, {}, "Fullscreen or a window (F11, Alt+Enter)."},
      {"general", "EVEN OUT GAME VOLUMES", "volume_normalise", Kind::kToggle, 1, 0, 1, 1, {},
       "Every game played at the same loudness (the loud ones turned down). Off: each as loud as the original."},
      {"general", "BUTTON NAMES", "button_names", Kind::kChoice, 0, 0, 3, 1, {"AUTO", "XBOX", "PLAYSTATION", "NINTENDO"},
       "How buttons are named on these pages and the hints: AUTO follows the pad (PlayStation and Switch pads get "
       "their own names)."},
      {"general", "EXCLUSIVE FULLSCREEN", "fullscreen_exclusive", Kind::kToggle, 0, 0, 1, 1, {},
       "Switches the display to a 50 / 100 Hz mode for even motion, at the cost of a blink when switching away.",
       true},
      {"general", "ADD TO STEAM", "", Kind::kSteam, 0, 0, 1, 1, {},
       "Press {A}: this program becomes a game in your Steam library, with its own library art. Started from Steam "
       "(Steam Deck), it adds the art to the shortcut you made. Adding a new shortcut needs Steam closed; Steam shows the art once restarted."},

      {"llamatron", "ANALOG AIM", "analog_aim", Kind::kToggle, 0, 0, 1, 1, {},
       "Twin-stick shots in any direction (off: the original 8). Also {RB} on the title screen."},
      {"llamatron", "KILL FLASH", "llamatron_kill_flash", Kind::kChoice, 0, 0, 2, 1, {"OFF", "WHITE", "BLUE"},
       "The background flashes for a frame on every kill. WHITE: as the original. BLUE: a softer flash. The other strobes stay off."},
      {"llamatron", "STOCK ST", "llamatron_stock", Kind::kToggle, 0, 0, 1, 1, {},
       "The ST as it was: 8 MHz on every screen, drawing at the game's own rate (16 to 25 frames a second in play), no remaster. Your controls stay. For purists and the brave.", true},

      {"gridrunner", "SHIP SPEED", "grid_stick_speed", Kind::kSlider, 6.0, 2, 12, 0.5, {},
       "Pixels a frame with the stick pushed all the way."},
      {"gridrunner", "RESTART WHERE YOU DIED", "grid_unlock_level_died", Kind::kToggle, 1, 0, 1, 1, {},
       "The level select starts where you died (the original: the level before, from level 6)."},
      {"gridrunner", "SWAP NOSECONE FLICK", "grid_fire_mode_swap", Kind::kToggle, 0, 0, 1, 1, {},
       "Which way a flick of the right stick turns the nosecone shot."},
      {"gridrunner", "STOCK ST", "gridrunner_stock", Kind::kToggle, 0, 0, 1, 1, {},
       "The ST as it was: 8 MHz on every screen, drawing at the game's own rate (25 frames a second at best), no remaster. Your controls stay. For purists and the brave.", true},

      {"photonstorm", "360 TWIN STICK", "ps_analog", Kind::kToggle, 1, 0, 1, 1, {},
       "Steer and aim in any direction, the right stick aims and fires (off: the original 16). Also {Y} on the title."},
      {"photonstorm", "STOCK ST", "photonstorm_stock", Kind::kToggle, 0, 0, 1, 1, {},
       "The ST as it was: 8 MHz on every screen, drawing at the game's own rate (25 frames a second), no remaster. Your controls stay. For purists and the brave.", true},

      {"andes", "CONTROL SCHEME", "andes_controls", Kind::kChoice, 1, 0, 1, 1, {"STICK THRUST", "ARCADE"},
       "Arcade: left / right only turn round, {RT} thrust (squeeze = speed), {X} / {Y} reverse. Stick thrust: the push moves you."},
      {"andes", "ALTITUDE", "andes_altitude", Kind::kChoice, 1, 0, 1, 1, {"DIRECT", "ORIGINAL"},
       "DIRECT: the stick moves the ship at the speed below. ORIGINAL: the stick is the mouse, as the game was made."},
      {"andes", "STOCK ST", "andes_stock", Kind::kToggle, 0, 0, 1, 1, {},
       "The ST as it was: 8 MHz on every screen, drawing at the game's own rate (13 to 19 frames a second in play), no remaster. Your controls stay. For purists and the brave.", true},

      {"defender2", "CONTROL SCHEME", "d2_controls", Kind::kChoice, 1, 0, 1, 1, {"STICK THRUST", "ARCADE"},
       "Arcade: left / right only turn round, {RT} thrust (squeeze = speed), {X} / {Y} reverse. Stick thrust: the push moves you."},
      {"defender2", "60 HZ (ARCADE SPEED)", "defender2_60hz", Kind::kToggle, 1, 0, 1, 1, {},
       "The game's 60 Hz mode, as the arcade (its speeds adjusted). Off: 50 Hz.", true},
      {"defender2", "STOCK ST", "defender2_stock", Kind::kToggle, 0, 0, 1, 1, {},
       "The ST as it was: 8 MHz on every screen, drawing at the game's own rate (25 frames a second), no remaster. Your controls stay. For purists and the brave.", true},

      {"rmc", "TWIN STICK", "rmc_twin_stick", Kind::kChoice, 2, 0, 2, 1, {"OFF", "8 WAYS", "360"},
       "Right stick aims the spit (any angle with 360), left stick moves, jumps, sits. Off: the stick does both."},
      {"rmc", "STOCK ST", "rmc_stock", Kind::kToggle, 0, 0, 1, 1, {},
       "The ST as it was: 8 MHz on every screen, drawing at the game's own rate (about 15 frames a second in play; the TT build 9), no remaster. Your controls stay. For purists and the brave.", true},

      {"hardcore", "STROBES", "hc_strobes", Kind::kToggle, 0, 0, 1, 1, {},
       "The game's flashing strobes (its S key still switches them).", true},
      {"hardcore", "STOCK ST", "hardcore_stock", Kind::kToggle, 0, 0, 1, 1, {},
       "The ST as it was: 8 MHz on every screen, drawing at the game's own rate (15 to 20 frames a second in play), no remaster. Your controls stay. For purists and the brave.", true},

      {"llamazap", "TWIN STICK (LLAMATRON)", "llamazap_twin_stick", Kind::kToggle, 1, 0, 1, 1, {},
       "Llamatronic and Son of Llamatron: the right stick aims the shots (off: the pad's A / C turn them round)."},
      {"llamazap", "START AT STAGE", "llamazap_stage", Kind::kChoice, 0, 0, 25, 1,
       {"THE GAME'S OWN", "1 BEASTIES: CAMELS", "2 BEASTIES: SPACE SHEEP", "3 BEASTIES: GET YOUR GOAT",
        "4 BEASTIES: CAMELS RETURN", "5 LLAMATRONIC", "6 AIR/SEA: CHASE", "7 AIR/SEA: SINKING FEELING",
        "8 AIR/SEA: GO, SUB", "9 AIR/SEA: MUTANT FISH", "10 METAGALACTIC", "11 SPACE: ASTEROIDS",
        "12 SPACE: YET ANOTHER STYLE", "13 SPACE: SCRAMBLE", "14 SPACE: ASTEROIDS II", "15 GRIDRUNNER",
        "16 FURRED: ATOMIC", "17 FURRED: INSECTS", "18 FURRED: BRAINS", "19 FURRED: DEATH TO CUTE",
        "20 LLAMA IN A JETPAC", "21 SON OF LLAMATRON", "22 EDGE OF TIME", "23 CONTINUAL HASSLE",
        "24 MEET YOUR NEMESIS", "25 FINAL FIGHT"},
       "Any level you pick in the game starts at this stage instead, then carries on in order (all 25 of them)."},
      {"llamazap", "EFFECTS VOLUME", "llamazap_fx_volume", Kind::kSlider, 1, 0, 1, 0.05, {},
       "The sound effects against the music. 1 = as the game plays them (about 10 dB over the music; 4-bit, recorded hot)."},
      {"llamazap", "STEREO", "llamazap_stereo", Kind::kToggle, 1, 0, 1, 1, {},
       "The music's voices left and right as the game pans them (the Falcon's own stereo). Off: mono."},
      {"llamazap", "STOCK FALCON", "llamazap_stock", Kind::kToggle, 0, 0, 1, 1, {},
       "The Falcon as it was: the game's own 25 frames a second on every screen, no remaster, no run-ahead. Your controls stay. For masochists.", true},

      {"tripatron", "REACT TO MUSIC", "trip_music", Kind::kChoice, 0, 0, 2, 1, {"OFF", "PULSE", "FULL"},
       "Follows whatever the PC is playing ({L3} / F12). Full also changes palettes and effects on the beat."},
      {"tripatron", "CALM FLASHES", "trip_calm_background", Kind::kToggle, 1, 0, 1, 1, {},
       "Background flashes and strobes softened into slow pulses."},
      {"tripatron", "LIGHT SPEED", "trip_stick_speed", Kind::kSlider, 5, 1, 12, 0.5, {},
       "How fast the left stick moves the light source."},
      {"tripatron", "SPIROGRAPH SIZE", "trip_spiro_size", Kind::kSlider, 0.9, 0.2, 1, 0.05, {},
       "How far the right stick reaches across the screen."},
      {"tripatron", "FLOW", "trip_flow", Kind::kSlider, 0, 0, 1, 0.1, {},
       "Inertia on the left stick: 0 = direct; higher = the light glides into and out of its moves."},
      {"tripatron", "PAINT PRESSURE", "trip_pressure", Kind::kToggle, 1, 0, 1, 1, {},
       "{RT}'s squeeze sets how thickly patterns flow: a light touch for sparse pulses, full for a stream."},
      {"tripatron", "RUMBLE ON BEATS", "trip_rumble", Kind::kToggle, 1, 0, 1, 1, {},
       "With REACT TO MUSIC on: a light rumble on each beat."},
      {"tripatron", "GYRO", "trip_gyro", Kind::kToggle, 0, 0, 1, 1, {},
       "Turn the pad to move the light, like a pen (pads with a gyro: Steam Deck, PlayStation, Switch)."},
      {"tripatron", "GYRO SPEED", "trip_gyro_speed", Kind::kSlider, 1, 0.2, 3, 0.1, {},
       "How far the light moves as the pad turns."},

      {"tripkeys", "LEFT STICK", "", Kind::kInfo, 0, 0, 1, 1, {"MOVE THE LIGHT"},
       "Moves the light source (LIGHT SPEED, STICK CURVE and FLOW above). On the panel: the pointer."},
      {"tripkeys", "RIGHT STICK", "", Kind::kInfo, 0, 0, 1, 1, {"SPIROGRAPH"},
       "The stick's position is the light's place on the screen. While a starfield runs it flies it: up faster, down backwards, left / right spin."},
      {"tripkeys", "{RT}", "", Kind::kInfo, 0, 0, 1, 1, {"PAINT"},
       "Squeeze lightly for sparse pulses, fully for a stream (PAINT PRESSURE). With a starfield: a speed boost."},
      {"tripkeys", "{LT}", "", Kind::kInfo, 0, 0, 1, 1, {"RIGHT BUTTON"},
       "The mouse's right button, as set in Global Parameters: VECTOR locks the light into a straight line, CENTRE brings it back, KML #128 runs that."},
      {"tripkeys", "{R3}", "", Kind::kInfo, 0, 0, 1, 1, {"LATCH PAINTING"},
       "Painting stays on until you press {R3} again."},
      {"tripkeys", "D-PAD LEFT / RIGHT", "", Kind::kInfo, 0, 0, 1, 1, {"STEP EFFECT"},
       "The previous / next effect key that does something in the loaded demo (its name shows at the top)."},
      {"tripkeys", "D-PAD UP / DOWN", "", Kind::kInfo, 0, 0, 1, 1, {"STEP SYMMETRY"},
       "The previous / next of the eight symmetries (the ST's cursor keys)."},
      {"tripkeys", "{LB} / {RB} TAP", "", Kind::kInfo, 0, 0, 1, 1, {"STEP PALETTE"},
       "The previous / next palette (the numeric pad)."},
      {"tripkeys", "{LB} HOLD", "", Kind::kInfo, 0, 0, 1, 1, {"EFFECT WHEEL"},
       "Point the right stick at a key and let go of {LB} to choose it. D-pad left / right: the Q, A and Z rows. Each key says what it does."},
      {"tripkeys", "{RB} HOLD", "", Kind::kInfo, 0, 0, 1, 1, {"SYMMETRY WHEEL"},
       "The eight symmetries round the stick; let go of {RB} to choose. Hold {Y} as well to set the pre-symmetry instead."},
      {"tripkeys", "{Y} TAP", "", Kind::kInfo, 0, 0, 1, 1, {"CONTROL PANEL"},
       "The Control Panel up / down (Esc)."},
      {"tripkeys", "{Y} HOLD", "", Kind::kInfo, 0, 0, 1, 1, {"PLOT ROUTINE"},
       "Shows the six stages ON / OFF: {LB} pre-sym, {A} remap, {X} cube, {B} shear, {START} resize, {RB} post-sym switch them. D-pad up / down: the pre-symmetry."},
      {"tripkeys", "{A}", "", Kind::kInfo, 0, 0, 1, 1, {"SURPRISE ME"},
       "A random effect, symmetry and palette."},
      {"tripkeys", "{X}", "", Kind::kInfo, 0, 0, 1, 1, {"PANIC"},
       "Stops all patterns (the Space bar)."},
      {"tripkeys", "{B}", "", Kind::kInfo, 0, 0, 1, 1, {"NUMBER ROW"},
       "Steps through the number row: random palettes in the first demo, the lasers in the other one."},
      {"tripkeys", "{START}", "", Kind::kInfo, 0, 0, 1, 1, {"OTHER DEMO"},
       "Loads the other demo (Yak's F10): the starfields (A and Z rows) and lasers (B), or back to the patterns."},
      {"tripkeys", "{L3}", "", Kind::kInfo, 0, 0, 1, 1, {"MUSIC MODE"},
       "Off / pulse / full: reacts to whatever the PC is playing (REACT TO MUSIC above)."},
      {"tripkeys", "GYRO", "", Kind::kInfo, 0, 0, 1, 1, {"MOVE THE LIGHT"},
       "With GYRO on: turn the pad like a pen (pads with a gyro; not through Steam Input)."},
      {"tripkeys", "{BACK}", "", Kind::kInfo, 0, 0, 1, 1, {"SETTINGS"},
       "This panel. {BACK} again: carry on; {B}: leave to the disks."},
      {"tripkeys", "PANEL: D-PAD", "", Kind::kInfo, 0, 0, 1, 1, {"JUMP TO AN ICON"},
       "On the Control Panel: from icon to icon; the hint names it with what {A} and {X} do there."},
      {"tripkeys", "PANEL: {A} / {X}", "", Kind::kInfo, 0, 0, 1, 1, {"LEFT / RIGHT CLICK"},
       "The mouse buttons: most icons do one thing with each (the bottom row: {A} on / off, {X} its settings)."},
      {"tripkeys", "PANEL: {B}", "", Kind::kInfo, 0, 0, 1, 1, {"BACK"},
       "Out of any tool screen to the Control Panel; closes alerts and the Sym / Cube panels; on the bare panel, puts it away."},
      {"tripkeys", "PANEL: {LB} HOLD", "", Kind::kInfo, 0, 0, 1, 1, {"SLOW POINTER"},
       "For the small buttons. In the tool screens the d-pad nudges the pointer a pixel at a time."},
      {"tripkeys", "PANEL: {Y}", "", Kind::kInfo, 0, 0, 1, 1, {"ESC"},
       "Puts the panel away; leaves the keyboard-driven screens (KML editor, Starfield edit)."},

      {"crt", "SCANLINES", "crt_scanlines", Kind::kSlider, 0.45, 0, 1, 0.05, {}, "How dark the gaps between the lines are."},
      {"crt", "BEAM, DARK COLOURS", "crt_beam_min", Kind::kSlider, 0.35, 0, 1, 0.05, {}, "How thick the lines of dark colours are."},
      {"crt", "BEAM, BRIGHT COLOURS", "crt_beam_max", Kind::kSlider, 1.0, 0, 1, 0.05, {}, "How thick the lines of bright colours are."},
      {"crt", "SOFTNESS", "crt_blur", Kind::kSlider, 0.4, 0, 1, 0.05, {}, "Horizontal softness of the beam (0 = sharp pixels)."},
      {"crt", "PHOSPHOR MASK", "crt_mask", Kind::kSlider, 0.35, 0, 1, 0.05, {}, "The red, green and blue stripes of the tube."},
      {"crt", "MASK BLEED", "crt_mask_bleed", Kind::kSlider, 0.5, 0, 1, 0.05, {}, "How much the stripes blend together."},
      {"crt", "GLOW", "crt_halation", Kind::kSlider, 0.04, 0, 0.2, 0.01, {}, "The light bright things spill around them (halation)."},
      {"crt", "GLOW SIZE", "crt_halation_size", Kind::kSlider, 0.98, 0, 1, 0.02, {}, "A tight halo (0) or a long, soft tail (1)."},
      {"crt", "CURVATURE", "crt_curvature", Kind::kSlider, 0.02, 0, 0.15, 0.01, {}, "A curved tube (0 = flat)."},
      {"crt", "BRIGHTNESS", "crt_brightness", Kind::kSlider, 0.01, -0.3, 0.3, 0.01, {}, "Overall brightness."},
      {"crt", "CONTRAST", "crt_contrast", Kind::kSlider, 0.35, 0, 1, 0.05, {}, "Deeper blacks and brighter whites."},
      {"crt", "SATURATION", "crt_saturation", Kind::kSlider, 0.95, 0, 1.5, 0.05, {}, "How strong the colours are."},
      {"crt", "WARMTH", "crt_temperature", Kind::kSlider, 0.3, -1, 1, 0.1, {}, "Cool blue (-1) to warm (1)."},
      {"crt", "BLOOM", "crt_overflow", Kind::kSlider, 0.85, 0, 1, 0.05, {}, "Very bright colours spilling into white."},
      {"crt", "RESET THE CRT LOOK", "", Kind::kResetCrt, 0, 0, 1, 1, {}, "Press {A}: every CRT setting back to its default."},

      {"crtpp", "TRAILS", "crt_psy_trails", Kind::kSlider, 0.9, 0, 2, 0.05, {}, "CRT++: how strongly the trails show."},
      {"crtpp", "TRAIL LENGTH", "crt_psy_length", Kind::kSlider, 0.4, 0, 1, 0.01, {}, "Seconds for a trail to fade to half."},
      {"crtpp", "TRAIL ZOOM", "crt_psy_zoom", Kind::kSlider, 0.25, -2, 2, 0.05, {},
       "Trails stream out from the centre (in: below 0)."},
      {"crtpp", "TRAIL TWIST", "crt_psy_twist", Kind::kSlider, 0, -2, 2, 0.05, {}, "Trails swirl round the centre."},
      {"crtpp", "TRAIL COLOUR", "crt_psy_hue", Kind::kSlider, 0.66, 0, 1, 0.02, {},
       "The colour trails turn into: red 0, yellow .17, green .33, cyan .5, blue .66, magenta .83."},
      {"crtpp", "TRAIL TINT", "crt_psy_tint", Kind::kSlider, 0.3, 0, 1, 0.05, {}, "How quickly trails take that colour."},
      {"crtpp", "COLOUR CYCLE", "crt_psy_cycle", Kind::kSlider, 0, 0, 3, 0.05, {}, "Trails run through the rainbow as they age (turns a second)."},
      {"crtpp", "TRAIL THRESHOLD", "crt_psy_threshold", Kind::kSlider, 0.1, 0, 1, 0.05, {},
       "Only things brighter than this leave trails (higher: dark backgrounds don't)."},
      {"crtpp", "TRAIL FEED", "crt_psy_gain", Kind::kSlider, 1, 0, 3, 0.1, {}, "How bright things are as they enter the trails."},
      {"crtpp", "GLOW BOOST", "crt_psy_glow", Kind::kSlider, 4, 1, 15, 0.5, {}, "The CRT glow, multiplied."},
      {"crtpp", "COLOUR BLEED", "crt_psy_bleed", Kind::kSlider, 0.5, 0, 3, 0.1, {}, "Colour smeared sideways, like a composite TV."},
      {"crtpp", "SATURATION BOOST", "crt_psy_saturation", Kind::kSlider, 1.3, 0.5, 2.5, 0.05, {}, "The CRT saturation, multiplied."},
      {"crtpp", "KEEP COLOURS", "crt_psy_keep", Kind::kSlider, 1, 0, 1, 0.05, {},
       "1: trails only where the picture is dark, things keep their own colour. 0: trails over everything."},
      {"crtpp", "RESET CRT++", "", Kind::kResetCrt, 0, 0, 1, 1, {}, "Press {A}: every CRT++ setting back to its default."},
  };
  return items;
}

struct Row {
  int section = -1;  // a heading (index into kSections)
  int item = -1;     // or a setting
  int control = -1;  // or one of the game's functions (remap::Functions)
  bool reset_controls = false;
  bool operator==(const Row& o) const {
    return section == o.section && item == o.item && control == o.control && reset_controls == o.reset_controls;
  }
};

std::function<void()> g_apply;
SDL_Window* g_window = nullptr;
bool g_open = false;
std::string g_game, g_title;
std::vector<int> g_sections;  // shown, in order
std::vector<Row> g_rows;
int g_sel = 0;  // row
int g_top = 0;  // first row shown
// Held directions (pad d-pad / stick, keyboard handled by its own repeat): repeat timers.
int g_held_y = 0, g_held_x = 0;
double g_wait_y = 0, g_wait_x = 0;
// A function row waiting for a button to attach (-1: none), and for how long.
int g_listen = -1;
double g_listen_left = 0;
float g_trigger[2] = {0, 0};  // LT / RT as last seen (the panel's axis events): a squeeze past half = a press
constexpr double kListenSeconds = 5;

bool IsSection(int s, const char* id) { return std::string(kSections[s].id) == id; }
// The game's own section (both Camels builds share one).
std::string OwnSection() { return g_game == "rmctt" ? "rmc" : g_game; }

// Open / closed, remembered: in a game (its own section starts open, the rest closed) apart from the Settings
// disk (all closed).
std::string OpenKey(int s) {
  if (g_game.empty()) return std::string("panel_disk_open_") + kSections[s].id;
  return std::string("panel_open_") + (IsSection(s, OwnSection().c_str()) ? "game" : kSections[s].id);
}
bool Foldable(int) { return true; }  // (GENERAL too, since 2026-11-20: closed until opened)
bool SectionOpen(int s) {
  if (!Foldable(s)) return true;
  // Open at first in a game: its own section and the save states (Trip-A-Tron: its controls list too).
  bool def = !g_game.empty() && (IsSection(s, OwnSection().c_str()) || IsSection(s, "states") ||
                                 (g_game == "tripatron" && IsSection(s, "tripkeys")));
  return settings::Get(OpenKey(s), def ? 1 : 0) != 0;
}

// The slot's time and picture, read once per slot (again after a save / load).
void Peek(int slot) {
  if (slot == g_peeked_slot) return;
  g_peeked_slot = slot;
  g_peek = {};
  g_peek_ok = g_state_peek && g_state_peek(slot, &g_peek);
  if (g_thumb) SDL_DestroyTexture(g_thumb), g_thumb = nullptr;
}
std::string When(std::time_t t) {
  std::tm tm{};
  localtime_s(&tm, &t);
  char buf[32];
  std::strftime(buf, sizeof(buf), "%d %b %H:%M", &tm);
  std::string s = buf;
  for (char& c : s) c = char(std::toupper(static_cast<unsigned char>(c)));
  return s;
}
bool Thumb(SDL_Renderer* r) {
  if (g_thumb) return true;
  if (!g_peek_ok || g_peek.pixels.empty()) return false;
  if (SDL_Surface* sf = SDL_CreateSurfaceFrom(g_peek.w, g_peek.h, SDL_PIXELFORMAT_ARGB8888, g_peek.pixels.data(),
                                              g_peek.w * 4)) {
    g_thumb = SDL_CreateTextureFromSurface(r, sf);
    SDL_DestroySurface(sf);
    if (g_thumb) SDL_SetTextureScaleMode(g_thumb, SDL_SCALEMODE_LINEAR);
  }
  return g_thumb != nullptr;
}

void Rebuild() {
  Row was = g_sel >= 0 && g_sel < int(g_rows.size()) ? g_rows[size_t(g_sel)] : Row{};
  g_rows.clear();
  for (int s : g_sections) {
    g_rows.push_back({s});
    if (!SectionOpen(s)) continue;
    if (IsSection(s, "controls")) {
      for (size_t f = 0; f < remap::Functions().size(); ++f) g_rows.push_back({-1, -1, int(f)});
      g_rows.push_back({-1, -1, -1, true});
      continue;
    }
    for (size_t i = 0; i < Items().size(); ++i)
      if (std::string(kSections[s].id) == Items()[i].section) g_rows.push_back({-1, int(i)});
  }
  g_sel = std::min(g_sel, int(g_rows.size()) - 1);
  for (size_t i = 0; i < g_rows.size(); ++i)
    if (g_rows[i] == was) g_sel = int(i);
}

void Applied() {
  if (g_apply) g_apply();
  Rebuild();  // (a control scheme changes the controls' list)
}

void SetOpen(int s, bool open) {
  if (!Foldable(s) || SectionOpen(s) == open) return;
  settings::Set(OpenKey(s), open ? 1 : 0);
  settings::Save();
  Rebuild();
}

bool Selectable(const Row& r) { return r.section < 0 || Foldable(r.section); }

// In a game, the look (crt) and the CRT++ sliders are the game's own: <id>_<key> once changed there, until then
// the shared key (what the Settings disk edits). Per key.
bool PerGame(const Item& it) {
  const std::string key = it.key;
  return !g_game.empty() && (key == "crt" || key.rfind("crt_psy_", 0) == 0);
}
std::string OwnKey(const Item& it) { return g_game + "_" + it.key; }

double Value(const Item& it) {
  if (it.kind == Kind::kFullscreen) return g_window && (SDL_GetWindowFlags(g_window) & SDL_WINDOW_FULLSCREEN) ? 1 : 0;
  if (!*it.key) return 0;
  if (PerGame(it) && settings::Has(OwnKey(it))) return settings::Get(OwnKey(it), it.def);
  double game_def;  // the game's built-in look (crt.cpp's table: the owner's tuning)
  if (PerGame(it) && crt::GameDefaultValue(g_game, it.key, &game_def)) return game_def;
  return settings::Get(it.key, it.def);
}

void SetValue(const Item& it, double v) {
  if (it.kind == Kind::kFullscreen) {
    if (g_window) SDL_SetWindowFullscreen(g_window, v != 0);
    return;
  }
  v = std::clamp(v, it.lo, it.hi);
  if (it.kind == Kind::kSlider) v = std::round(v / it.step) * it.step, v = std::round(v * 1000) / 1000;
  if (Value(it) == v && !(PerGame(it) && !settings::Has(OwnKey(it)))) return;
  const std::string key = PerGame(it) ? OwnKey(it) : std::string(it.key);
  settings::Set(key, v);
  settings::Save();
  LOG("settings: %s = %g", key.c_str(), v);
  Applied();
}

const Row* SelectedRow() {
  if (g_sel < 0 || g_sel >= int(g_rows.size())) return nullptr;
  return &g_rows[size_t(g_sel)];
}

const Item* Selected() {
  const Row* r = SelectedRow();
  if (!r || r->item < 0) return nullptr;
  return &Items()[size_t(r->item)];
}

void Change(int dir) {
  const Row* r = SelectedRow();
  if (r && r->section >= 0) {  // a heading: right opens, left closes
    SetOpen(r->section, dir > 0);
    return;
  }
  const Item* it = Selected();
  if (!it) return;
  switch (it->kind) {
    case Kind::kToggle: case Kind::kFullscreen: SetValue(*it, Value(*it) != 0 ? 0 : 1); break;
    case Kind::kChoice: SetValue(*it, std::clamp(Value(*it) + dir, it->lo, it->hi)); break;
    case Kind::kSlider: SetValue(*it, Value(*it) + dir * it->step); break;
    case Kind::kResetCrt: case Kind::kInfo: case Kind::kSteam: case Kind::kSaveState: case Kind::kLoadState: break;
  }
}

void StopListening(SDL_Gamepad* pad = nullptr) {
  g_listen = -1;
  // What's held now (the d-pad just attached) doesn't move the selection.
  g_held_x = g_held_y = 0;
  if (pad) {
    float sx = SDL_GetGamepadAxis(pad, SDL_GAMEPAD_AXIS_LEFTX) / 32767.0f;
    float sy = SDL_GetGamepadAxis(pad, SDL_GAMEPAD_AXIS_LEFTY) / 32767.0f;
    if (SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_UP) || sy < -0.5f) g_held_y = -1;
    if (SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_DOWN) || sy > 0.5f) g_held_y = 1;
    if (SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_LEFT) || sx < -0.5f) g_held_x = -1;
    if (SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_RIGHT) || sx > 0.5f) g_held_x = 1;
  }
  g_wait_x = g_wait_y = 0.35;
}

void Attach(int input) {
  if (g_listen >= 0) remap::Toggle(size_t(g_listen), input);
  StopListening(input::FirstPad());
}

void Press() {
  const Row* r = SelectedRow();
  if (r && r->section >= 0) {
    SetOpen(r->section, !SectionOpen(r->section));
    return;
  }
  if (r && r->control >= 0) {
    g_listen = r->control, g_listen_left = kListenSeconds;
    return;
  }
  if (r && r->reset_controls) {
    remap::ResetAll();
    return;
  }
  const Item* it = Selected();
  if (!it) return;
  if (it->kind == Kind::kSaveState || it->kind == Kind::kLoadState) {
    const int slot = int(settings::Get("state_slot", 0)) + 1;
    if (it->kind == Kind::kLoadState && (Peek(slot), !g_peek_ok)) {
      g_state_status = "EMPTY";
      return;
    }
    g_state_request = {it->kind == Kind::kSaveState, slot};
    g_state_requested = true;
    return;
  }
  if (it->kind == Kind::kSteam) {
    g_steam_status = steam::AddToSteam();
    LOG("settings: add to Steam: %s", g_steam_status.c_str());
    return;
  }
  if (it->kind == Kind::kResetCrt && !g_game.empty() && std::string(it->section) == "crtpp") {
    for (const Item& i : Items())  // the player's own CRT++ for the game goes: its built-in look (or the shared)
      if (PerGame(i) && std::string(i.key) != "crt") settings::Erase(OwnKey(i));
    settings::Save();
    LOG("settings: %s back to its default CRT++ look", g_game.c_str());
    Applied();
    return;
  }
  if (it->kind == Kind::kResetCrt) {
    const bool pp = std::string(it->section) == "crtpp";
    settings::Set(pp ? "crt_psy_defaults" : "crt_defaults", 0);  // crt::LoadSettings puts its defaults back
    LOG("settings: the %s reset", pp ? "CRT++ look" : "CRT look");
    Applied();
    return;
  }
  if (it->kind == Kind::kChoice) {
    double v = Value(*it) + 1;
    SetValue(*it, v > it->hi ? it->lo : v);
    return;
  }
  Change(1);
}

void Default() {
  const Row* r = SelectedRow();
  if (r && r->control >= 0) {
    remap::ResetFunction(size_t(r->control));
    return;
  }
  const Item* it = Selected();
  if (it && PerGame(*it)) {  // the player's own value for the game goes: the game's built-in one (or the shared)
    settings::Erase(OwnKey(*it));
    settings::Save();
    Applied();
    return;
  }
  if (it && *it->key && it->kind != Kind::kFullscreen) SetValue(*it, it->def);
}

void Move(int dir) {
  for (int i = g_sel + dir; i >= 0 && i < int(g_rows.size()); i += dir)
    if (Selectable(g_rows[size_t(i)])) {
      g_sel = i;
      return;
    }
}

// The next / previous section's heading.
void JumpSection(int dir) {
  for (int i = g_sel + dir; i >= 0 && i < int(g_rows.size()); i += dir)
    if (g_rows[size_t(i)].section >= 0 && Selectable(g_rows[size_t(i)])) {
      g_sel = i;
      g_top = i;  // at the top (Render keeps it in range)
      return;
    }
  if (dir < 0) g_sel = -1, g_top = 0, Move(1);  // above the first: the top of the list
}

// ---- The Lightsynth Collection's menu (lsmenu.h) for Trip-A-Tron when its launcher started us (UseLightsynth):
// the same page layout as the collection's other programs, built from this file's rows. Open / IsOpen / Update /
// Render / Close hand over to it; its outcome reaches main through TakeResult. ----
bool g_ls = false;
Result g_ls_result = Result::kNone;

// "REACT TO MUSIC" -> "React to music"; button names in braces stay as they are ("{LB} TAP" -> "LB tap").
std::string Sentence(const std::string& s) {
  std::string out;
  bool brace = false;
  for (char ch : s) {
    if (ch == '{') { brace = true; continue; }
    if (ch == '}') { brace = false; continue; }
    out += brace ? ch : char(std::tolower(static_cast<unsigned char>(ch)));
  }
  // (Start and Back as the collection's other programs write them)
  for (const auto& [from, to] : {std::pair<std::string, std::string>{"START", "Start"}, {"BACK", "Back"}})
    for (size_t at; (at = out.find(from)) != std::string::npos;) out.replace(at, from.size(), to);
  if (!out.empty()) out[0] = char(std::toupper(static_cast<unsigned char>(out[0])));
  return out;
}

void BuildLightsynthPage(const std::string& title) {
  lsmenu::SetAccent(1.f, 210 / 255.f, 60 / 255.f);   // Trip-A-Tron's gold (the launcher's too)
  lsmenu::SetPausedNote(true);
  lsmenu::Page p;
  p.Button("Resume", lsmenu::kClose, true);
  auto num = [](double v) {
    char b[32];
    std::snprintf(b, sizeof b, "%g", v);
    return std::string(b);
  };
  auto add_rows = [&](const char* section) {
    for (const Item& it : Items()) {
      if (std::string(it.section) != section) continue;
      const std::string label = Sentence(it.label);
      if (it.kind == Kind::kInfo) {
        p.Info(label, it.choices.empty() ? "" : Sentence(it.choices[0]));
      } else if (it.kind == Kind::kToggle) {
        p.Choice(label, it.key, {"0", "1"}, {"Off", "On"})->def_value = num(it.def);
      } else if (it.kind == Kind::kChoice) {
        std::vector<std::string> values, names;
        for (size_t k = 0; k < it.choices.size(); ++k) values.push_back(num(double(k))), names.push_back(Sentence(it.choices[k]));
        p.Choice(label, it.key, values, names)->def_value = num(it.def);
      } else if (it.kind == Kind::kSlider) {
        p.Number(label, it.key, it.lo, it.hi, it.step, it.step < 0.1 ? "%.2f" : it.step < 1 ? "%.1f" : "%.0f", it.def);
      }
    }
  };
  p.Header("TRIP-A-TRON");
  add_rows("tripatron");
  p.Header("CONTROLS");
  add_rows("tripkeys");
  p.Header("PICTURE");
  p.Button("Fullscreen", lsmenu::kToggleFullscreen);
  p.Choice("CRT look", "crt", {"0", "1", "2"}, {"Off", "CRT+", "CRT++"})->def_value = "2";
  p.Header("SOUND");
  p.Number("Volume", "volume", 0, 1, 0.05, "%.2f", 1);
  if (g_state_peek) {
    p.Header("SAVE STATES");
    p.Choice("Slot", "state_slot", {"0", "1", "2", "3"}, {"1", "2", "3", "4"});
    p.Button("Save state", lsmenu::kSaveState, true);
    p.Button("Load state", lsmenu::kLoadState, true);
  }
  p.Header("");
  p.Button("Return to launcher", lsmenu::kQuit, true);
  std::string t = title.empty() ? "TRIP-A-TRON" : title;
  for (char& ch : t) ch = char(std::toupper(static_cast<unsigned char>(ch)));
  lsmenu::SetPage(t + " - SETTINGS", std::move(p));
}

void LightsynthUpdate(SDL_Gamepad* pad) {
  const lsmenu::Nav nav = lsmenu::ReadNav(pad, SDL_GetKeyboardState(nullptr));
  const int act = lsmenu::Update(nav, SDL_GetTicksNS());
  switch (act) {
    case lsmenu::kClose: g_ls_result = Result::kClose; break;
    case lsmenu::kQuit: g_ls_result = Result::kQuit; break;
    case lsmenu::kToggleFullscreen:
      if (g_window) SDL_SetWindowFullscreen(g_window, !(SDL_GetWindowFlags(g_window) & SDL_WINDOW_FULLSCREEN));
      break;
    case lsmenu::kSaveState: case lsmenu::kLoadState:   // main does it between frames (TakeStateRequest)
      g_state_request = {act == lsmenu::kSaveState, int(settings::Get("state_slot", 0)) + 1};
      g_state_requested = true;
      g_ls_result = Result::kClose;   // (the button closed the menu: back to the program)
      break;
    default: break;
  }
}

// ---- The Bootleg Llamasoft Collection's menu (blmenu.h = src/menu.h, the one its other games show) when its
// launcher started us (--from-launcher=bootleg, owner 2026-12-08: "new-look settings menus to match the other
// games"): every game's page laid out as theirs - GAME (volume, save states), CONTROLS (the remap as Buttons rows),
// the game's own rows, ENHANCED (remaster, run-ahead, stock), PICTURE (CRT looks). Built from this file's rows;
// settings through the same per-game rules (the CRT look and CRT++ are the game's own once changed). ----
bool g_bl = false;
Result g_bl_result = Result::kNone;
bool g_bl_was[32] = {};   // pad inputs held last frame (SDL buttons, remap::kLt / kRt): presses for the Buttons rows

// The panel's accent per game (the launcher's colours for their panels).
void BootlegAccent(const std::string& id) {
  struct A { const char* id; float r, g, b; };
  static const A kA[] = {{"llamatron", 1.f, .35f, .25f}, {"gridrunner", .35f, .55f, 1.f}, {"tripatron", 1.f, .82f, .24f},
                         {"rmc", 1.f, .8f, .3f}, {"rmctt", 1.f, .8f, .3f}, {"andes", .4f, .85f, 1.f},
                         {"defender2", .45f, 1.f, .5f}, {"photonstorm", 1.f, .4f, .9f}, {"hardcore", 1.f, .5f, .2f},
                         {"llamazap", .6f, 1.f, .4f}};
  for (const A& a : kA)
    if (id == a.id) { blmenu::SetAccent(a.r, a.g, a.b); return; }
  blmenu::SetAccent(1.f, .7f, .3f);
}

std::string Num(double v) {
  char b[32];
  std::snprintf(b, sizeof b, "%g", v);
  return b;
}

// The store blmenu reads and writes: numbers as text; the CRT look and CRT++ per game (PerGame, as Value / SetValue).
std::string BlGet(const std::string& key) {
  const bool per = !g_game.empty() && (key == "crt" || key.rfind("crt_psy_", 0) == 0);
  const std::string own = g_game + "_" + key;
  if (per && settings::Has(own)) return Num(settings::Get(own, 0));
  double game_def;
  if (per && crt::GameDefaultValue(g_game, key.c_str(), &game_def)) return Num(game_def);
  return settings::Has(key) ? Num(settings::Get(key, 0)) : std::string();
}
void BlSet(const std::string& key, const std::string& value) {
  const bool per = !g_game.empty() && (key == "crt" || key.rfind("crt_psy_", 0) == 0);
  const std::string k = per ? g_game + "_" + key : key;
  settings::Set(k, std::atof(value.c_str()));
  settings::Save();
  LOG("settings: %s = %s", k.c_str(), value.c_str());
  Applied();
}

// "{LB} TAP" -> "LB tap", "STOCK ST" -> "Stock ST" (the collection's other menus write sentences).
std::string BlSentence(const std::string& s) {
  std::string out = Sentence(s);
  for (const char* keep : {" st", " tt", " ste", " crt", " hz", " ui"}) {   // (names that stay capitals)
    std::string k = keep, up = k;
    for (char& ch : up) ch = char(std::toupper(static_cast<unsigned char>(ch)));
    for (size_t at = 0; (at = out.find(k, at)) != std::string::npos; at += k.size())
      if (at + k.size() == out.size() || !std::isalpha(static_cast<unsigned char>(out[at + k.size()])))
        out.replace(at, k.size(), up);
  }
  return out;
}

void BuildBootlegPage(const std::string& game, const std::string& title) {
  BootlegAccent(game);
  blmenu::SetPausedNote(true);
  blmenu::Page p;
  auto row = [&](const Item& it) {
    const std::string label = BlSentence(it.label);
    if (it.kind == Kind::kInfo) {
      p.Info(label, it.choices.empty() ? "" : BlSentence(it.choices[0]));
    } else if (it.kind == Kind::kToggle) {
      p.Choice(label, it.key, {"0", "1"}, {"Off", "On"})->def_value = Num(it.def);
    } else if (it.kind == Kind::kChoice) {
      std::vector<std::string> values, names;
      for (size_t k = 0; k < it.choices.size(); ++k)
        values.push_back(Num(it.lo + double(k))), names.push_back(BlSentence(it.choices[k]));
      p.Choice(label, it.key, values, names)->def_value = Num(it.def);
    } else if (it.kind == Kind::kSlider) {
      p.Number(label, it.key, it.lo, it.hi, it.step, it.step < 0.1 ? "%.2f" : it.step < 1 ? "%.1f" : "%.0f", it.def);
    }
  };
  auto rows = [&](const char* section, bool stock) {   // stock: only the <game>_stock row / everything else
    for (const Item& it : Items())
      if (std::string(it.section) == section && (std::string(it.key).ends_with("_stock") == stock)) row(it);
  };
  auto item = [&](const char* key) -> const Item* {
    for (const Item& it : Items())
      if (std::string(it.key) == key) return &it;
    return nullptr;
  };
  const std::string own = OwnSection();
  p.Button("Resume", blmenu::kClose, true);
  p.Header("GAME");
  p.Number("Volume", "volume", 0, 1, 0.05, "%.2f", 1);
  if (const Item* it = item("volume_normalise")) row(*it);
  if (g_state_peek) {
    p.Choice("Save slot", "state_slot", {"0", "1", "2", "3"}, {"1", "2", "3", "4"});
    p.Button("  Save state", blmenu::kSaveState)->slot_info = true;
    p.Button("  Load state", blmenu::kLoadState, true)->slot_info = true;
  }
  p.Header("CONTROLS");
  if (const Item* it = item("rumble")) row(*it);
  if (const Item* it = item("button_names")) row(*it);
  if (!remap::Functions().empty()) p.Binds();
  if (own == "tripatron") {   // (its pad controls to read: no remapping - too many)
    p.Sub("Pad controls");
    rows("tripkeys", false);
  }
  std::string t = title.empty() ? own : title;
  for (char& ch : t) ch = char(std::toupper(static_cast<unsigned char>(ch)));
  bool has_own = false;
  for (const Item& it : Items())
    has_own = has_own || (std::string(it.section) == own && !std::string(it.key).ends_with("_stock"));
  if (has_own) {
    p.Header(t);
    rows(own.c_str(), false);
  }
  p.Header("ENHANCED");
  if (const Item* it = item("remaster")) row(*it);
  if (const Item* it = item("remaster_ahead")) row(*it);
  rows(own.c_str(), true);   // STOCK ST / STOCK FALCON: the original machine, as it was
  p.Header("PICTURE");
  p.Button("Fullscreen", blmenu::kToggleFullscreen);
  if (const Item* it = item("fullscreen_exclusive")) row(*it);
  if (const Item* it = item("crt")) row(*it);
  p.Sub("Fine-tune CRT+");
  rows("crt", false);
  p.Sub("Fine-tune CRT++ (this game's)");
  rows("crtpp", false);
  p.Header("");
  p.Button("Return to launcher", blmenu::kQuit, true);
  blmenu::SetPage(t + " - SETTINGS", std::move(p));
}

void BootlegUpdate(SDL_Gamepad* pad) {
  blmenu::Nav nav = blmenu::ReadNav(pad, SDL_GetKeyboardState(nullptr));
  // A pad input pressed this frame, for a Buttons row listening (the remap's numbering: SDL buttons, kLt / kRt)
  for (int b = 0; b < 32; ++b) {
    bool held = false;
    if (pad && b < SDL_GAMEPAD_BUTTON_COUNT) held = SDL_GetGamepadButton(pad, SDL_GamepadButton(b));
    if (pad && (b == remap::kLt || b == remap::kRt))
      held = SDL_GetGamepadAxis(pad, b == remap::kLt ? SDL_GAMEPAD_AXIS_LEFT_TRIGGER : SDL_GAMEPAD_AXIS_RIGHT_TRIGGER) > 16000;
    if (held && !g_bl_was[b] && nav.new_button < 0 && remap::Attachable(b)) nav.new_button = b;
    g_bl_was[b] = held;
  }
  const int act = blmenu::Update(nav, SDL_GetTicksNS());
  switch (act) {
    case blmenu::kClose: g_bl_result = Result::kClose; break;
    case blmenu::kQuit: g_bl_result = Result::kQuit; break;
    case blmenu::kToggleFullscreen:
      if (g_window) SDL_SetWindowFullscreen(g_window, !(SDL_GetWindowFlags(g_window) & SDL_WINDOW_FULLSCREEN));
      break;
    case blmenu::kSaveState: case blmenu::kLoadState:   // main does it between frames (TakeStateRequest)
      g_state_request = {act == blmenu::kSaveState, int(settings::Get("state_slot", 0)) + 1};
      g_state_requested = true;
      if (act == blmenu::kLoadState) g_bl_result = Result::kClose;   // (the load closed the menu)
      break;
    default: break;
  }
}

std::string BootlegSlotInfo() {
  if (!g_state_peek) return "";
  savestate::Info info;
  if (!g_state_peek(int(settings::Get("state_slot", 0)) + 1, &info) || !info.when) return "empty";
  char b[64];
  std::strftime(b, sizeof b, "%d %b %H:%M", std::localtime(&info.when));
  return b;
}

}  // namespace

// remap's names drawn in our menu's font (src/pixfont): its PlayStation glyphs (glyphs.h, \x01..\x06) are other codes
// there (\x01 / \x02 are the sections' arrows) - before this a PlayStation pad's Buttons rows showed arrows.
std::string BlGlyphs(std::string s) {
  std::string out;
  for (char c : s) {
    switch (c) {
      case glyphs::kCross: out += pixfont::kCross; break;
      case glyphs::kCircle: out += pixfont::kCircle; break;
      case glyphs::kSquare: out += pixfont::kSquare; break;
      case glyphs::kTriangle: out += pixfont::kTriangle; break;
      case glyphs::kOptions: out += "OPTIONS"; break;
      case glyphs::kShare: out += "CREATE"; break;
      default: out += c;
    }
  }
  return out;
}

void UseBootleg(bool on) {
  g_bl = on;
  blmenu::SetStore(BlGet, BlSet);
  blmenu::SetSay([](const std::string& s) {
    std::string t = s;   // {Back}, {Start}: as written in a sentence (UiText's are capitals)
    for (const char* tok : {"{Back}", "{Start}"})
      for (size_t at; (at = t.find(tok)) != std::string::npos;) {
        std::string name = BlGlyphs(remap::UiText(tok));
        for (size_t k = 1; k < name.size(); ++k) name[k] = char(std::tolower(static_cast<unsigned char>(name[k])));
        t.replace(at, std::strlen(tok), name);
      }
    return BlGlyphs(remap::UiText(t));
  });
  blmenu::SetSlotInfo(BootlegSlotInfo);
  blmenu::SetBinds({[] { return int(remap::Functions().size()); },
                    [](int f) {
                      const auto& fns = remap::Functions();
                      return f >= 0 && f < int(fns.size()) ? BlSentence(fns[size_t(f)].label) : std::string();
                    },
                    [](int f) {
                      const auto& fns = remap::Functions();
                      if (f < 0 || f >= int(fns.size())) return std::string("-");
                      const std::string s = remap::MaskNames(remap::Attached(size_t(f)));
                      return s.empty() ? std::string("-") : BlGlyphs(s);
                    },
                    [](int f, int input) {
                      if (f >= 0 && f < int(remap::Functions().size())) remap::Toggle(size_t(f), input);
                    },
                    [] { remap::ResetAll(); }});
}

void UseLightsynth(bool on) {
  g_ls = on;
  lsmenu::SetApply([] { if (g_apply) g_apply(); });
}
Result TakeResult() {
  const Result r = g_bl_result != Result::kNone ? g_bl_result : g_ls_result;
  g_ls_result = g_bl_result = Result::kNone;
  return r;
}

void SetApply(std::function<void()> apply) { g_apply = std::move(apply); }
void SetWindow(SDL_Window* window) { g_window = window; }

void Open(const std::string& game_id, const std::string& title) {
  if (g_ls && game_id == "tripatron") {   // (only Trip-A-Tron is in the Lightsynth Collection)
    BuildLightsynthPage(title);
    g_ls_result = Result::kNone;
    lsmenu::Open(std::getenv("MENU_ALL") != nullptr);   // (tests: MENU_ALL=1 opens every section)
    LOG("settings opened (Lightsynth menu, %s)", game_id.c_str());
    return;
  }
  if (g_bl && !game_id.empty()) {   // (the Bootleg Llamasoft Collection: its menu in every game)
    g_game = game_id, g_title = title;
    BuildBootlegPage(game_id, title);
    g_bl_result = Result::kNone;
    for (bool& w : g_bl_was) w = true;   // (what's held as it opens presses nothing)
    blmenu::Open(std::getenv("MENU_ALL") != nullptr);   // (tests: MENU_ALL=1 opens every section)
    LOG("settings opened (collection menu, %s)", game_id.c_str());
    return;
  }
  g_game = game_id, g_title = title;
  g_sections.clear();
  if (game_id.empty()) {  // the Settings disk: everything but the controls (those are per game, set in a game)
    for (int s = 0; s < int(std::size(kSections)); ++s)
      if (!IsSection(s, "controls") && !IsSection(s, "states")) g_sections.push_back(s);
  } else {  // in a game: general, the game's own, its controls, then the CRT looks
    const std::string own = OwnSection();
    const char* keys = own == "tripatron" ? "tripkeys" : "";  // (a list to read: its controls aren't remapped)
    for (const char* id : {"states", own.c_str(), keys, "controls", "general", "crt", "crtpp"})
      for (int s = 0; s < int(std::size(kSections)); ++s) {
        if (!IsSection(s, id)) continue;
        if (IsSection(s, "controls") && remap::Functions().empty()) continue;  // (no list for this program)
        if (IsSection(s, "states") && !g_state_peek) continue;  // (no savestates here: the docs readers)
        if (std::string(id) == own && (own == "general" || own == "controls" || own == "crt" || own == "crtpp" ||
                                       own == "tripkeys" || own == "states"))
          continue;
        g_sections.push_back(s);
      }
  }
  g_rows.clear();
  g_sel = -1;
  Rebuild();
  g_top = 0, g_sel = -1;
  Move(1);  // the first row; an open section's heading: its first setting
  if (const Row* first = SelectedRow(); first && first->section >= 0 && SectionOpen(first->section)) Move(1);
  g_held_x = g_held_y = 0;
  g_listen = -1;
  g_state_status.clear(), g_peeked_slot = -1;
  g_open = true;
  LOG("settings opened (%s)", game_id.empty() ? "all" : game_id.c_str());
}

void Close() {
  if (g_ls) lsmenu::Close();
  if (g_bl) blmenu::Close();
  if (g_open) LOG("settings closed");
  g_open = false;
  g_listen = -1;
}

bool IsOpen() { return g_open || (g_ls && lsmenu::IsOpen()) || (g_bl && blmenu::IsOpen()); }

Result HandleEvent(const SDL_Event& e) {
  if (!g_open) return Result::kNone;   // (the Lightsynth menu reads the pad / keys itself: Update, TakeResult)
  if (e.type == SDL_EVENT_GAMEPAD_AXIS_MOTION &&
      (e.gaxis.axis == SDL_GAMEPAD_AXIS_LEFT_TRIGGER || e.gaxis.axis == SDL_GAMEPAD_AXIS_RIGHT_TRIGGER)) {
    const bool right = e.gaxis.axis == SDL_GAMEPAD_AXIS_RIGHT_TRIGGER;
    float v = e.gaxis.value / 32767.0f, was = g_trigger[right];
    g_trigger[right] = v;
    if (g_listen >= 0 && was <= 0.5f && v > 0.5f) Attach(right ? remap::kRt : remap::kLt);
    return Result::kNone;
  }
  if (g_listen >= 0) {  // waiting for the button to attach: Start / Back / Guide, Esc cancel
    if (e.type == SDL_EVENT_GAMEPAD_BUTTON_DOWN) {
      if (remap::Attachable(e.gbutton.button)) Attach(e.gbutton.button);
      else StopListening(input::FirstPad());
    } else if (e.type == SDL_EVENT_KEY_DOWN && !e.key.repeat &&
               (e.key.scancode == SDL_SCANCODE_ESCAPE || e.key.scancode == SDL_SCANCODE_BACKSPACE ||
                e.key.scancode == SDL_SCANCODE_F1)) {
      StopListening(input::FirstPad());
    }
    return Result::kNone;
  }
  if (e.type == SDL_EVENT_GAMEPAD_BUTTON_DOWN) {
    switch (e.gbutton.button) {
      // (owner 2026-11-20: B was pressed by accident and left the game - B now only closes the panel, X leaves)
      case SDL_GAMEPAD_BUTTON_SOUTH: Press(); break;
      case SDL_GAMEPAD_BUTTON_NORTH: Default(); break;
      case SDL_GAMEPAD_BUTTON_LEFT_SHOULDER: JumpSection(-1); break;
      case SDL_GAMEPAD_BUTTON_RIGHT_SHOULDER: JumpSection(1); break;
      case SDL_GAMEPAD_BUTTON_WEST: return Result::kQuit;
      case SDL_GAMEPAD_BUTTON_EAST: case SDL_GAMEPAD_BUTTON_BACK: case SDL_GAMEPAD_BUTTON_START: return Result::kClose;
      default: break;  // the d-pad: Update (repeats while held)
    }
  } else if (e.type == SDL_EVENT_KEY_DOWN) {
    switch (e.key.scancode) {
      case SDL_SCANCODE_UP: Move(-1); break;
      case SDL_SCANCODE_DOWN: Move(1); break;
      case SDL_SCANCODE_LEFT: Change(-1); break;
      case SDL_SCANCODE_RIGHT: Change(1); break;
      case SDL_SCANCODE_PAGEUP: JumpSection(-1); break;
      case SDL_SCANCODE_PAGEDOWN: JumpSection(1); break;
      case SDL_SCANCODE_RETURN: case SDL_SCANCODE_SPACE: if (!e.key.repeat) Press(); break;
      case SDL_SCANCODE_DELETE: case SDL_SCANCODE_BACKSPACE: if (!e.key.repeat) Default(); break;
      case SDL_SCANCODE_X: if (!e.key.repeat) return Result::kQuit; break;
      case SDL_SCANCODE_ESCAPE: case SDL_SCANCODE_F1: if (!e.key.repeat) return Result::kClose; break;
      default: break;
    }
  } else if (e.type == SDL_EVENT_MOUSE_WHEEL && e.wheel.y != 0) {
    Move(e.wheel.y > 0 ? -1 : 1);
  }
  return Result::kNone;
}

void Update(SDL_Gamepad* pad, double dt) {
  if (g_ls && lsmenu::IsOpen()) {
    LightsynthUpdate(pad);
    return;
  }
  if (g_bl && blmenu::IsOpen()) {
    BootlegUpdate(pad);
    return;
  }
  if (!g_open) return;
  if (g_listen >= 0) {  // the d-pad is a button to attach now, not a move
    if ((g_listen_left -= dt) <= 0) StopListening(pad);
    return;
  }
  int x = 0, y = 0;
  if (pad) {
    float sx = SDL_GetGamepadAxis(pad, SDL_GAMEPAD_AXIS_LEFTX) / 32767.0f;
    float sy = SDL_GetGamepadAxis(pad, SDL_GAMEPAD_AXIS_LEFTY) / 32767.0f;
    if (SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_UP) || sy < -0.5f) y = -1;
    if (SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_DOWN) || sy > 0.5f) y = 1;
    if (SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_LEFT) || sx < -0.5f) x = -1;
    if (SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_RIGHT) || sx > 0.5f) x = 1;
  }
  // A press acts at once; held, it repeats after a pause (faster for left / right: sliders). Headings and the
  // controls don't repeat left / right.
  const Row* r = SelectedRow();
  const bool repeat_x = !(r && (r->section >= 0 || r->control >= 0 || r->reset_controls));
  if (y != g_held_y) g_held_y = y, g_wait_y = 0.35, y ? Move(y) : void();
  else if (y && (g_wait_y -= dt) <= 0) g_wait_y = 0.08, Move(y);
  if (x != g_held_x) g_held_x = x, g_wait_x = 0.35, x ? Change(x) : void();
  else if (x && repeat_x && (g_wait_x -= dt) <= 0) g_wait_x = 0.05, Change(x);
}

void Render(SDL_Renderer* r) {
  if (g_bl && r && blmenu::Shown()) {   // at the output's resolution, as the panel
    int lw = 0, lh = 0;
    SDL_RendererLogicalPresentation mode = SDL_LOGICAL_PRESENTATION_DISABLED;
    SDL_GetRenderLogicalPresentation(r, &lw, &lh, &mode);
    SDL_SetRenderLogicalPresentation(r, 0, 0, SDL_LOGICAL_PRESENTATION_DISABLED);
    int iw = 0, ih = 0;
    SDL_GetRenderOutputSize(r, &iw, &ih);
    blmenu::Draw(r, iw, ih);
    blmenu::DrawToast(r, iw, ih, SDL_GetTicksNS());
    SDL_SetRenderLogicalPresentation(r, lw, lh, mode);
    return;
  }
  if (g_ls && r && lsmenu::Shown()) {   // at the output's resolution, as the panel
    int lw = 0, lh = 0;
    SDL_RendererLogicalPresentation mode = SDL_LOGICAL_PRESENTATION_DISABLED;
    SDL_GetRenderLogicalPresentation(r, &lw, &lh, &mode);
    SDL_SetRenderLogicalPresentation(r, 0, 0, SDL_LOGICAL_PRESENTATION_DISABLED);
    int iw = 0, ih = 0;
    SDL_GetRenderOutputSize(r, &iw, &ih);
    lsmenu::Draw(r, iw, ih);
    lsmenu::DrawToast(r, iw, ih, SDL_GetTicksNS());
    SDL_SetRenderLogicalPresentation(r, lw, lh, mode);
    return;
  }
  if (!g_open || !r) return;
  int lw = 0, lh = 0;
  SDL_RendererLogicalPresentation mode = SDL_LOGICAL_PRESENTATION_DISABLED;
  SDL_GetRenderLogicalPresentation(r, &lw, &lh, &mode);
  SDL_SetRenderLogicalPresentation(r, 0, 0, SDL_LOGICAL_PRESENTATION_DISABLED);
  int iw = 0, ih = 0;
  SDL_GetRenderOutputSize(r, &iw, &ih);
  const float w = float(iw), h = float(ih);
  constexpr int kCols = 42, kLabelCols = 24, kBarCols = 10;
  float s = std::max(1.0f, std::floor(h / 300));
  while (s > 1 && (kCols + 4) * 8 * s > w) s -= 1;
  const float glyph = 8 * s, row_h = 12 * s, pad = 2 * glyph;
  const float pw = std::min(w, kCols * glyph + 2 * pad);
  SDL_SetRenderDrawBlendMode(r, SDL_BLENDMODE_BLEND);
  SDL_SetRenderDrawColor(r, 0, 0, 0, 236);
  SDL_FRect panel{0, 0, pw, h};
  SDL_RenderFillRect(r, &panel);
  SDL_SetRenderDrawColor(r, 90, 90, 105, 255);
  SDL_RenderLine(r, pw - 1, 0, pw - 1, h);
  auto text = [&](const std::string& t, float x, float y, SDL_Color c, float scale = 1) {
    SDL_SetRenderScale(r, s * scale, s * scale);
    SDL_SetRenderDrawColor(r, c.r, c.g, c.b, c.a);
    glyphs::Text(r, x / (s * scale), y / (s * scale), remap::UiText(t));
    SDL_SetRenderScale(r, 1, 1);
  };
  const SDL_Color kWhite{255, 255, 255, 255}, kDim{140, 140, 155, 255}, kLabel{205, 205, 215, 255},
      kAccent{255, 200, 90, 255}, kOn{120, 230, 140, 255};

  float y = pad;
  text("SETTINGS", pad, y, kWhite, 1.5f);
  if (!g_title.empty()) text(g_title, pad + 10 * glyph * 1.5f, y + 4 * s, kDim);
  y += 2.5f * row_h;

  // Help for the picked row and the controls, at the bottom.
  std::string help;
  const Row* sel_row = SelectedRow();
  if (sel_row && sel_row->section >= 0) {
    help = SectionOpen(sel_row->section) ? "{A} or left: fold this section away." : "{A} or right: open this section.";
  } else if (sel_row && sel_row->control >= 0) {
    help = g_listen >= 0 ? "Press the button for this (one already on the row comes off). {START} / {BACK}: cancel."
                         : std::string(remap::Functions()[size_t(sel_row->control)].help) +
                               " {A}: attach a button. {Y}: its own buttons.";
  } else if (sel_row && sel_row->reset_controls) {
    help = "Press {A}: every button back to what the game had.";
  } else if (const Item* it = Selected()) {
    help = it->help;
    if (it->next_start) help += " Applies when the game next starts.";
  }
  std::vector<std::string> foot;
  help = remap::UiText(help);  // (the pad's button names before the wrap)
  for (size_t at = 0; at < help.size();) {  // word wrap to the panel
    size_t n = std::min(help.size() - at, size_t(kCols));
    if (at + n < help.size()) {
      size_t sp = help.rfind(' ', at + n);
      if (sp != std::string::npos && sp > at) n = sp - at;
    }
    foot.push_back(help.substr(at, n));
    at += n;
    while (at < help.size() && help[at] == ' ') ++at;
  }
  const char* keys1 = "UP/DOWN PICK   LEFT/RIGHT CHANGE   {A} TOGGLE";
  const char* keys2 = g_game.empty() ? "{Y} DEFAULT   {LB}/{RB} SECTION   {B} BACK" : "{Y} DEFAULT   {LB}/{RB} SECTION";
  const char* keys3 = g_game.empty() ? nullptr : "{B}/{BACK} RESUME   {X} QUIT TO THE DISKS";
  float foot_h = (float(foot.size()) + (keys3 ? 4.5f : 3.5f)) * row_h;
  float list_bottom = h - pad - foot_h;
  int visible = std::max(1, int((list_bottom - y) / row_h));
  if (g_sel < g_top + 1) g_top = std::max(0, g_sel - 1);  // keep the heading above the first row in view
  if (g_sel >= g_top + visible - 1) g_top = std::max(g_top, g_sel - visible + 2);  // a row of what's next
  g_top = std::clamp(g_top, 0, std::max(0, int(g_rows.size()) - visible));

  for (int i = g_top; i < int(g_rows.size()) && i < g_top + visible; ++i) {
    const Row& row = g_rows[size_t(i)];
    float ry = y + float(i - g_top) * row_h;
    bool sel = i == g_sel;
    if (sel) {
      SDL_FRect bar{pad / 2, ry - 2 * s, pw - pad, row_h};
      SDL_SetRenderDrawColor(r, 255, 200, 90, 50);
      SDL_RenderFillRect(r, &bar);
    }
    if (row.section >= 0) {
      const bool own = !g_game.empty() && IsSection(row.section, "crtpp");
      std::string title = own ? "CRT++ FOR THIS GAME" : kSections[row.section].title;
      if (IsSection(row.section, "controls") && remap::Changed()) title += " (CHANGED)";
      if (Foldable(row.section)) title = (SectionOpen(row.section) ? "[-] " : "[+] ") + title;
      text(title, pad, ry + 2 * s, sel ? kWhite : kAccent);
      SDL_SetRenderDrawColor(r, 255, 200, 90, 90);
      float lx = pad + (float(title.size()) + 1) * glyph;
      if (lx < pw - pad) SDL_RenderLine(r, lx, ry + 6 * s, pw - pad, ry + 6 * s);
      continue;
    }
    const float vx = pad + kLabelCols * glyph;
    if (row.control >= 0) {  // a function: its buttons
      const remap::Function& f = remap::Functions()[size_t(row.control)];
      text(f.label, pad, ry, sel ? kWhite : kLabel);
      if (g_listen == row.control) {
        if (int(g_listen_left * 3) % 2 == 0) text("PRESS A BUTTON", vx, ry, kAccent);
      } else {
        uint32_t m = remap::Attached(size_t(row.control));
        std::string names = m ? remap::MaskNames(m) : "-";
        if (names.size() > size_t(kCols - kLabelCols)) names = names.substr(0, size_t(kCols - kLabelCols - 2)) + "..";
        text(names, vx, ry, !m ? kDim : m == f.StartMask() ? kOn : kAccent);
      }
      continue;
    }
    if (row.reset_controls) {
      text("RESET CONTROLS", pad, ry, sel ? kWhite : kLabel);
      continue;
    }
    const Item& it = Items()[size_t(row.item)];
    const bool shared_reset = it.kind == Kind::kResetCrt && !g_game.empty() && std::string(it.section) == "crtpp";
    text(shared_reset ? "THE GAME'S OWN CRT++ AGAIN" : it.label, pad, ry, sel ? kWhite : kLabel);
    double v = Value(it);
    char buf[32];
    switch (it.kind) {
      case Kind::kToggle: case Kind::kFullscreen:
        text(v != 0 ? "ON" : "OFF", vx, ry, v != 0 ? kOn : kDim);
        break;
      case Kind::kChoice: {
        int k = std::clamp(int(std::lround(v)), 0, int(it.choices.size()) - 1);
        std::snprintf(buf, sizeof(buf), sel ? "< %s >" : "  %s", it.choices[size_t(k)]);
        text(buf, vx, ry, sel ? kWhite : kLabel);
        break;
      }
      case Kind::kSlider: {
        float bw = kBarCols * glyph, bh = 4 * s;
        SDL_FRect track{vx, ry + 2 * s, bw, bh};
        SDL_SetRenderDrawColor(r, 70, 70, 85, 255);
        SDL_RenderFillRect(r, &track);
        float f = float((v - it.lo) / (it.hi - it.lo));
        SDL_FRect fill{vx, ry + 2 * s, bw * std::clamp(f, 0.0f, 1.0f), bh};
        SDL_SetRenderDrawColor(r, sel ? 255 : 200, sel ? 200 : 170, sel ? 90 : 110, 255);
        SDL_RenderFillRect(r, &fill);
        if (it.def > it.lo && it.def < it.hi) {  // a tick at the default
          float dx = vx + bw * float((it.def - it.lo) / (it.hi - it.lo));
          SDL_SetRenderDrawColor(r, 255, 255, 255, 160);
          SDL_RenderLine(r, dx, ry, dx, ry + 7 * s);
        }
        std::snprintf(buf, sizeof(buf), "%.2f", v);
        std::string num = buf;  // trim trailing zeros: 6.50 -> 6.5, 2.00 -> 2
        if (num.find('.') != std::string::npos) {
          while (num.back() == '0') num.pop_back();
          if (num.back() == '.') num.pop_back();
        }
        text(num, vx + bw + glyph, ry, sel ? kWhite : kLabel);
        break;
      }
      case Kind::kResetCrt:
        break;
      case Kind::kSteam:
        text(g_steam_status.empty() ? (sel ? "PRESS {A}" : "") : g_steam_status, vx, ry, g_steam_status.empty() ? kDim : kOn);
        break;
      case Kind::kInfo:
        text(it.choices.empty() ? "" : it.choices[0], vx, ry, sel ? kWhite : kOn);
        break;
      case Kind::kSaveState:
        text(!g_state_status.empty() && sel ? g_state_status : (sel ? "PRESS {A}" : ""), vx, ry,
             g_state_status.empty() ? kDim : kOn);
        break;
      case Kind::kLoadState: {
        Peek(int(settings::Get("state_slot", 0)) + 1);
        text(g_peek_ok ? When(g_peek.when) : "EMPTY", vx, ry, g_peek_ok ? (sel ? kWhite : kLabel) : kDim);
        break;
      }
    }
    if (it.next_start) text("*", pw - pad - glyph, ry, kDim);
  }
  // A save state row picked: its slot's picture over the game's, to the right.
  if (const Item* it = Selected(); it && std::string(it->section) == "states") {
    const int slot = int(settings::Get("state_slot", 0)) + 1;
    Peek(slot);
    const float area_x = pw + pad, area_w = w - pw - 2 * pad;
    std::string title = "SLOT " + std::to_string(slot) + (g_peek_ok ? "   " + When(g_peek.when) : "   EMPTY");
    if (area_w > 20 * glyph) {
      SDL_SetRenderDrawColor(r, 0, 0, 0, 200);
      const float tw = area_w * 0.7f, th = tw / 1.6f, tx = area_x + (area_w - tw) / 2, ty = (h - th) / 2;
      SDL_FRect back{tx - glyph, ty - 2.5f * row_h, tw + 2 * glyph, th + 3.5f * row_h};
      SDL_RenderFillRect(r, &back);
      text(title, tx, ty - 1.6f * row_h, kWhite);
      SDL_FRect pic{tx, ty, tw, th};
      if (g_peek_ok && Thumb(r)) {
        SDL_RenderTexture(r, g_thumb, nullptr, &pic);
      } else {
        SDL_SetRenderDrawColor(r, 40, 40, 50, 255);
        SDL_RenderFillRect(r, &pic);
      }
      SDL_SetRenderDrawColor(r, 140, 140, 155, 255);
      SDL_RenderRect(r, &pic);
    }
  }
  // Scroll marks.
  if (g_top > 0) text("^", pw - pad, y - row_h, kDim);
  if (g_top + visible < int(g_rows.size())) text("v", pw - pad, list_bottom, kDim);

  float fy = h - pad - foot_h + row_h;
  for (const std::string& l : foot) text(l, pad, fy, kLabel), fy += row_h;
  fy += row_h / 2;
  text(keys1, pad, fy, kDim), fy += row_h;
  text(keys2, pad, fy, kDim), fy += row_h;
  if (keys3) text(keys3, pad, fy, kAccent);
  SDL_SetRenderLogicalPresentation(r, lw, lh, mode);
}

bool TakeStateRequest(StateRequest* r) {
  if (!g_state_requested) return false;
  g_state_requested = false;
  *r = g_state_request;
  return true;
}
void SetStateStatus(const std::string& status) {
  g_state_status = status, g_peeked_slot = -1;
  if (g_bl && !status.empty()) blmenu::Toast(status, SDL_GetTicksNS());   // (the collection menu: a toast)
}
void SetStatePeek(std::function<bool(int, savestate::Info*)> peek) { g_state_peek = std::move(peek), g_peeked_slot = -1; }

}  // namespace menu
