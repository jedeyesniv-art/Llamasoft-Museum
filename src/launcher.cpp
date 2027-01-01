// launcher.cpp - Llamasoft Museum's Collection: the game picker (llamasoft.exe = collection::kExe in the play
// folder). Copied 2026-12-06 from the Gridrunner Collection's launcher (C:\Gridrunner src/launcher.cpp, itself from the
// Tempest Collection's); now the home of every folded-in collection (CLAUDE.md): the 8-bit games (retro8.exe), the
// Atari games (llamatron.exe, d2k.exe), the Gridrunner Collection's (sgr.exe, Gridrunner++), the Minotaur Project's
// (touchHLE), the Lightsynth and Tempest Collections' programs (ls_tiles, tempest_tiles), Deflex / Hover Bovver 2
// (pcvm) and every Llamasoft game on Steam (some with their collections' helper DLLs: kSteamHelpers). Views: grid,
// mosaic, list (launcher_view.cpp); what is known about each game: catalogue.cpp.
//
// The Gridrunner Collection's notes follow:
//
// The series in order of release, one panel each. The 8-bit games (Gridrunner, Matrix, Voidrunner) run in retro8.exe;
// a game with several versions shows one under its panel, Up / Down cycle them (remembered: setting ver_<game>), A
// starts the one shown. Our remasters first (VIC-20, then C64), then the emulated versions. Each game is its own
// process: the launcher stays underneath it (fullscreen, "Starting ..."), hands it the front when its window appears
// and takes the front back when it quits. Steam games (Gridrunner Revolution; Gridrunner 2018 in Minotaur Arcade
// Volume 1) start through Steam (A on one not installed opens its store page). Gridrunner++: Frogacuda's Enhanced
// Edition (grpp\grpp_enhanced.exe, tools/gridrunner/build_grpp.bat), its two editions on X, each with its own cover.
// Super Gridrunner: sgr.exe (src/gridrunner/sgr). Gridrunner iOS: the Minotaur Project's tile (our touchHLE).
//
// userdata\launcher_settings.txt: fullscreen, volumes, motion, hide_missing, ver_<game>.
// Art: art\ next to the program (the play folder), else the repo's art\panels (<id>.png 3:4 cover, <id>_logo.png);
// missing art is drawn as the title. Sounds: sounds\ or art\sounds (<id>_move.wav, <id>_launch.wav); missing = silent.
// Tests: --shot=<file.bmp> saves the 90th frame and exits; --select=N; --version=K (the selected game's version K
// shown, not saved); --menu[=all]; --autostart=<version id> starts it at
// once (logs the focus hand-over; a program's edition: <game>/<edition>, e.g. grpp/aof). LAUNCHER_DRY_URL=1: print
// steam:// links instead of opening them. --game-menu-at=S: a hosted game's menu (Gridrunner iOS) opens S seconds
// after it starts; with --shot the menu is saved after 60 frames and "Return to launcher" chosen (environment
// LAUNCHER_GAME_MENU_ACTION=resume / restart: that instead). --autostart=museum (museum-vr: in a headset): the museum (more of its arguments in
// LAUNCHER_MUSEUM_ARGS, e.g. -- --quit-after=600).
// --script=<frame>:<what>,... (with --shot; the shot waits 30 frames past the last): up / down / left / right / a /
// x / y / lb / rb / v / d / h / back as key presses, wheel+ / wheel-, game<N> / shelf<N> / hint<N> / doc<N> a tap on that game,
// shelf, hint (lview::HintAct) or document; update = the update's question, menu = the menu; saves<N> = the saves of
// the Nth older collection found (src/save_import.h);
// the shot's run then prints "state: sel N id ... shelf ... view ..." on stderr.
// --disc-test=<answers> (Tempest 3000's disc offer): starts the selected game; each question is answered after 30
// frames by the next letter (y = A, n = B, c = B two seconds into the compression), a shot of each saved first
// (--disc-shots=<prefix>: <prefix>N.bmp); exits instead of starting the game, saying what happened on stderr.
// --steam-button presses Y at start (logs the result); LAUNCHER_STEAM_NOT_RUNNING=1 never closes the real Steam.
// The list's documents (launcher_docs.h): LS / D goes to them, Left / Right picks, Enter / A opens, Backspace / B back.
// Keys: Left / Right choose, Up / Down the version, Enter / A start, Y (keyboard S) add to Steam with its library
// art (Steam is closed for it and started again; in Steam already: the art again), F11 fullscreen, Esc / Back
// settings, B quit.
#include <SDL3/SDL.h>

#include <cstdarg>
#include <SDL3/SDL_main.h>

#include "launcher_win.h"
#include "wine_prefix.h"

#include <algorithm>
#include <thread>
#include <utility>
#include <atomic>
#include <cmath>
#include <cctype>
#include <ctime>
#include <cstdio>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <map>
#include <mutex>
#include <sstream>
#include <string>
#include <vector>

#include "catalogue.h"
#include "collection.h"
#include "games8.h"
#include "steam_shortcut.h"
#include "unzip.h"
#include "launcher_sound.h"
#include "launcher_docs.h"
#include "launcher_scores.h"
#include "launcher_view.h"
#include "sansfont.h"
#include "gamefiles.h"
#include "games_text.h"
#include "android/museum_files.h"
#include "museum_start.h"
#include "save_import.h"
#include "update/update.h"
#include "menu.h"
#include "pads.h"
#include "minotaur/minotaur.h"
#include "minotaur/mrvr/mrvr.h"
#include "lightsynth/ls_tiles.h"
#include "tempest/tempest_tiles.h"
#include "vr_runtime.h"
#include "runlog.h"
#include "settings.h"

namespace fs = std::filesystem;

namespace {

#ifdef __ANDROID__
constexpr bool kAndroid = true;
#else
constexpr bool kAndroid = false;
#endif
// the Minotaur Project's games: the iOS ones on our touchHLE
constexpr const char* kMinoProgram = kAndroid ? "touchhle" : "touchhle\\touchHLE.exe";

const char kDefaults[] =
    "# Llamasoft Museum - the Collection launcher settings (key = value; '#' starts a comment).\n"
    "\n"
    "# 1 = start fullscreen (F11 toggles and remembers).\n"
    "fullscreen = 1\n"
    "\n"
    "# Sound (the settings menu: Back / Esc): every game's volume, 0 .. 1.5, 1 = the collection's normal level (read\n"
    "# by the games when they start); 1 = every game at the same loudness; the launcher's own sounds, 0 (off) .. 1.\n"
    "master_volume = 1\n"
    "even_loudness = 1\n"
    "sting_volume = 1\n"
    "\n"
    "# How much the backgrounds move: full, reduced or still; 1 = leave out the games that can't start here.\n"
    "motion = full\n"
    "hide_missing = 0\n"
    "\n"
    "# The games shown as: mosaic (icons), grid (cover tiles) or list (titles + the one in focus). LT / RT.\n"
    "view = mosaic\n";

enum class Kind { Versions, Program, Steam, NotYet, Link };   // Link: a MORE LLAMASOFT page (A opens it)

struct Game {
  const char* id;        // art and look (launcher_view)
  const char* title;
  const char* by;
  Kind kind;
  const char* target = "";              // Program: its exe; Steam: the app ID; Link: its page
  const wchar_t* steam_exe = nullptr;   // Steam: the program it runs as (waited for), when known
  std::string status;                   // why it can't start (empty = ready)
  std::vector<std::string> help;
  bool store = false;                   // Steam, not installed: A opens the store page
  fs::path exe;                         // Steam game from elsewhere (OwnCopy): the launcher runs this program itself
  std::vector<const games8::Version*> versions;   // Versions: the 8-bit versions (games8.cpp)
  struct Edition {
    const char* id;     // the ver_<game> setting's value
    const char* name;   // shown: "ARSE ON FIRE SPECIAL EDITION"
    const char* args;   // given to the program
    const char* art;    // its cover (art\<art>.png)
    bool scores = true;   // false: it keeps none (the tile's are another edition's)
  };
  std::vector<Edition> editions;   // Program: its editions (Up / Down), when it has several
  std::vector<std::string> missing;   // per edition: the game file it needs that isn't there ("" = there)
  // Program without our menu inside (Gridrunner iOS: touchHLE): the launcher hosts it - Back (or Esc) freezes the
  // program and shows our menu over its last picture (resume, settings for its next start, restart, return here).
  bool host_menu = false;
  std::string detail;    // the info line: year, machines (catalogue::Detail)
  std::string group;     // its heading in the list, by the sort (reload_games)
};


// Gridrunner++ (Frogacuda's Enhanced Edition, our patch's --edition): the front end opens in that edition.
const Game::Edition kGrppEditions[] = {
    {"standard", "STANDARD", "--edition standard", "grpp"},
    {"aof", "ARSE ON FIRE SPECIAL EDITION", "--edition aof", "grpp_aof"},
};

// Super Gridrunner: the Atari ST (the Llamatron disk) and the Amiga (sgr.exe --amiga: its own disk). The Amiga's box
// was the ST's (the same cover).
const Game::Edition kSgrEditions[] = {
    {"st", "ATARI ST", "", "super_gridrunner"},
    {"amiga", "AMIGA", "--amiga", "super_gridrunner"},
};

// Space Giraffe's flavours (the Tempest Collection's sg_flavour: Up / Down on its panel; our helper's sg_helper.txt).
const Game::Edition kSgEditions[] = {
    {"acid", "ACID", "", "sg"},
    {"nuxx", "NUXX", "", "sg"},
};

// MORE LLAMASOFT: our other collections (the free ones on GitHub) and Frogacuda's, link panels on a shelf of their
// own (owner 2026-12-14); A opens the page. The Steam games have their own panels (owner 2026-12-08).
struct MoreGame {
  const char* id;    // its panel; its picture art\panels\<id>.png (tools/more_art.py)
  const char* title;
  const char* line;
  const char* url;
};
const MoreGame kMore[] = {
    {"more_tempest", "THE TEMPEST COLLECTION", "TEMPEST 1981 TO TEMPEST 4000, REMASTERED FOR PC",
     "https://github.com/jedeyesniv-art/Tempest-Collection"},
    // (Llamasoft on the Atari: folded into this collection 2026-12-08 - its games have their own panels)
    {"more_minotaur_project", "MINOTAUR PROJECT REMASTERED", "JEFF MINTER'S MINOTAUR PROJECT iOS GAMES ON PC",
     "https://github.com/jedeyesniv-art/MinotaurProjectRemastered"},
    {"more_lightsynth", "THE LIGHTSYNTH COLLECTION", "JEFF MINTER'S LIGHT SYNTHS ON PC, AND A LIVE LIGHTSHOW",
     "https://github.com/jedeyesniv-art/Lightsynth-Collection"},
    {"more_openminotaur", "OPENMINOTAUR - BY FROGACUDA", "MINOTAUR PROJECT iOS GAMES: WINDOWS, ANDROID, ARM",
     "https://github.com/Frogacuda/OpenMinotaur"},
};

// Where a version's image is (as retro8.exe searches: game\ next to the program, next to it, the repo root), or empty.
fs::path FindImage(const games8::Version& v, const fs::path& base) {
  std::error_code ec;
  for (const char* file : v.files)
    for (const fs::path& d : {base / "game", base / "library", base, base.parent_path().parent_path()})   // (base ends in a slash; library\: a play folder's, as retro8 looks)
      if (fs::exists(d / file, ec)) return d / file;
  return {};
}

// "Gridrunner (Commodore 64)" -> "COMMODORE 64"
std::string Machine(const games8::Version& v) {
  std::string n = v.name;
  const size_t a = n.find('('), b = n.rfind(')');
  if (a != std::string::npos && b != std::string::npos && b > a) n = n.substr(a + 1, b - a - 1);
  for (char& c : n) c = char(std::toupper(static_cast<unsigned char>(c)));
  return n;
}

// A version's name on its tile: the machine ("VIC-20"); on a tile holding more than one game (games8::TileOf: Andes
// Attack + Defenda, the two Torus demos, Rox III + Rox 64) the game's name before it ("DEFENDA - VIC-20").
std::string VersionLabel(const std::vector<const games8::Version*>& versions, const games8::Version& v) {
  const bool mixed = std::any_of(versions.begin(), versions.end(),
                                 [&](const games8::Version* w) { return std::strcmp(w->game, v.game) != 0; });
  if (!mixed) return Machine(v);
  std::string n = v.name;
  n = n.substr(0, n.find(" ("));
  for (char& c : n) c = char(std::toupper(static_cast<unsigned char>(c)));
  if (n.rfind("TAURUS / ", 0) == 0) n = n.substr(9);   // ("TORUS", "TORUS TWO")
  return n + " - " + Machine(v);
}

fs::path AtariDir(const fs::path& base);
// Where sgr.exe looks for Super Gridrunner's disks (its SearchDirs): game\Gridrunner, game\, here, the repo's
// Gridrunner\ and root, the Atari folder (the Llamatron disk).
std::vector<fs::path> SgrDirs(const fs::path& base) {
  const fs::path root = base.parent_path().parent_path();
  std::vector<fs::path> d = {base / "game" / "Gridrunner", base / "game", base / "library" / "Gridrunner", base,
                             root / "Gridrunner", root};   // (library\: a play folder's)
  if (const fs::path a = AtariDir(base); !a.empty()) d.push_back(a);
  return d;
}

// Super Gridrunner's disk (sgr.exe looks for the .msa / .st holding GRIDRUNR.PRG): an ST disk image where it looks.
bool HaveStDisk(const fs::path& base) {
  std::error_code ec;
  for (const fs::path& d : SgrDirs(base))
    for (const auto& e : fs::directory_iterator(d, ec)) {
      std::string ext = e.path().extension().string();
      for (char& c : ext) c = char(std::tolower(static_cast<unsigned char>(c)));
      if (ext == ".msa" || ext == ".st") return true;
    }
  return false;
}

// Super Gridrunner's Amiga disk (sgr.exe --amiga): an .adf, or a .zip with one in it (its directory names it).
bool HaveAmigaDisk(const fs::path& base) {
  std::error_code ec;
  for (const fs::path& d : SgrDirs(base))
    for (const auto& e : fs::directory_iterator(d, ec)) {
      std::string ext = e.path().extension().string();
      for (char& c : ext) c = char(std::tolower(static_cast<unsigned char>(c)));
      if (ext == ".adf") return true;
      if (ext != ".zip" || fs::file_size(e.path(), ec) > (8u << 20)) continue;
      std::ifstream f(e.path(), std::ios::binary);
      std::string bytes((std::istreambuf_iterator<char>(f)), std::istreambuf_iterator<char>());
      for (char& c : bytes) c = char(std::tolower(static_cast<unsigned char>(c)));
      if (bytes.find(".adf") != std::string::npos) return true;
    }
  return false;
}

// Steam games' helpers (the Tempest Collection's way): DLLs we build, copied next to the game's program before Steam
// starts it (when missing or different; Steam's "verify files" and updates leave extra DLLs alone). Under Proton a
// helper DLL is only used when Wine is told "native first" for it: written into the game's own Proton folder before each
// start (src/wine_prefix.h, 2026-12-23; it was a launch option typed by hand). Only when that fails does the panel ask
// for the launch option ("setup needed"; A still starts the game).
// The helpers are the other collections' (owner 2026-12-08: "use those here"): their DLLs are taken from the bundled
// collection's folder (HelperDir), not built here - their fixes ship with their collections.
struct SteamHelper {
  const char* app;
  const char* name;                 // as Steam lists it
  const char* collection;           // whose helper: its play folder's name (collections\<collection>\ in the bundle);
                                    // "" = ours (the Gridrunner Collection's, folded in: <folder>\ next to the launcher)
  const char* folder;               // the DLLs: <collection>\<folder>\ (grrev, ma, "Space Giraffe helper" ...)
  std::vector<const char*> dlls;    // (the first must be there; the rest are copied when they are)
  const char* override;             // the launch option that does the same (asked for when the setting can't be written)
  const char* needle;               // what that option must contain
  const wchar_t* exe;               // the game's program (a copy from elsewhere: looked for by this name)
  const wchar_t* wine_dlls;         // under Proton: ours first for these (src/wine_prefix.h)
  const char* own_key;              // the launcher setting naming a copy from elsewhere ("" = none chosen)
  const char* game_id;              // its panel (MakeGames)
};
const SteamHelper kSteamHelpers[] = {
    // (Space Giraffe, Tempest 4000: the Tempest Collection's, folded in 2026-12-14 - built here into build\tempest\sg, t4k)
    // Space Giraffe (the Tempest Collection's src/sg): d3d9.dll - its picture fixes; sg_helper.txt says the flavour
    // (Acid / Nuxx: Up / Down on its panel).
    {"27800", "Space Giraffe", "", "tempest\\sg", {"d3d9.dll"},
     "WINEDLLOVERRIDES=\"d3d9=n,b\" %command%", "d3d9", L"SpaceGiraffePC.exe", L"d3d9=n,b", "sg_exe", "sg"},
    // Tempest 4000 (the Tempest Collection's src/t4k): xinput1_4 / xinput1_3.dll into both its program folders (Win10,
    // Win7-8). Under Proton the Win7-8 build (its music as WAVs: PrepareT4kMusic).
    {"688140", "Tempest 4000", "", "tempest\\t4k", {"xinput1_4.dll", "xinput1_3.dll"},
     "WINEDLLOVERRIDES=\"xinput1_3,xinput1_4=n,b\" bash -c 'exec \"${@/Win10/Win7-8}\"' -- %command%", "Win7-8",
     L"Tempest4000.exe", L"xinput1_3,xinput1_4=n,b", "t4k_exe", "t4k"},
    // Minotaur Arcade Volume 1 (Gridrunner 2018): the owner's fixes (src/ma) - d3d11.dll for the DirectX 11 version
    // (every display mode listed: 4K; the launcher skipped; fullscreen), opengl32.dll for the OpenGL beta (its
    // shaders fixed; 60 fps at 120 Hz). Each does nothing in the other version: both go in.
    {"906110", "Minotaur Arcade Volume 1", "", "ma", {"d3d11.dll", "opengl32.dll"},
     "WINEDLLOVERRIDES=\"d3d11,opengl32=n,b\" %command%", "d3d11", L"MinotaurArcade.exe", L"d3d11,opengl32=n,b",
     "gr2018_exe", "gr2018"},
    // Gridrunner Revolution: src/grrev (the Tempest Collection's Space Giraffe helper for it) - a borderless window at
    // the desktop's mode instead of its exclusive fullscreen (no TV re-sync around our menu; frames at the display's
    // rate, not 60).
    {"27810", "Gridrunner Revolution", "", "grrev", {"d3d9.dll"},
     "WINEDLLOVERRIDES=\"d3d9=n,b\" %command%", "d3d9", L"GridRunnerRev_PC.exe", L"d3d9=n,b", "grrev_exe", "grrev"},
    // Akka Arrh, I, Robot (ours, 2026-12-18: src/introskip): xinput1_4.dll - the pad passed through, their warnings and
    // logos run through fast to the title (src/intro_skip.h; the setting skip_intros -> introskip.txt beside it).
    {"2005680", "Akka Arrh", "", "introskip", {"xinput1_4.dll"},
     "WINEDLLOVERRIDES=\"xinput1_4=n,b\" %command%", "xinput1_4", L"Project-A.exe", L"xinput1_4=n,b", "akka_exe",
     "akka_arrh"},
    {"2932910", "I, Robot", "", "introskip", {"xinput1_4.dll"},
     "WINEDLLOVERRIDES=\"xinput1_4=n,b\" %command%", "xinput1_4", L"Project-I.exe", L"xinput1_4=n,b", "irobot_exe",
     "i_robot"},
    // Polybius, Moose Life (2027-01-01): the same xinput1_4.dll presses a button of their own start dialog, which the pad
    // can't reach (WriteStartChoice).
    {"906120", "Polybius", "", "introskip", {"xinput1_4.dll"},
     "WINEDLLOVERRIDES=\"xinput1_4=n,b\" %command%", "xinput1_4", L"Polybius.exe", L"xinput1_4=n,b", "polybius_exe",
     "polybius"},
    {"1342740", "Moose Life", "", "introskip", {"xinput1_4.dll"},
     "WINEDLLOVERRIDES=\"xinput1_4=n,b\" %command%", "xinput1_4", L"MooselifeGL.exe", L"xinput1_4=n,b", "moose_exe",
     "moose_life"},
};
// Under Proton: the games whose setting couldn't be written this session.
std::map<std::string, bool> g_wine_failed;
const SteamHelper* HelperFor(const char* app) {
  for (const SteamHelper& h : kSteamHelpers)
    if (std::strcmp(h.app, app) == 0) return &h;
  return nullptr;
}
// Where a helper's DLLs are (empty: nowhere): the bundled collection (collections\<collection>\<folder>), its play
// folder beside ours (C:\JohnGames\<collection>\ next to C:\JohnGames\<ours>\), else - development - the play folders
// in \JohnGames on our drive.
fs::path HelperDir(const SteamHelper& h, const fs::path& base) {
  std::error_code ec;
  if (!*h.collection) return fs::exists(base / h.folder / h.dlls[0], ec) ? base / h.folder : fs::path();
  const fs::path dirs[] = {base / "collections" / h.collection / h.folder,
                           gamefiles::Top(base).parent_path() / h.collection / h.folder,
                           base.root_path() / "JohnGames" / h.collection / h.folder};
  for (const fs::path& d : dirs)
    if (fs::exists(d / h.dlls[0], ec)) return d;
  return {};
}
bool HaveHelpers(const SteamHelper& h, const fs::path& base) { return !HelperDir(h, base).empty(); }
// The help shown while they're missing.
std::vector<std::string> HelperMissing(const SteamHelper& h) {
  if (!*h.collection)
    return {std::string("Its fixes (") + h.folder + "\\" + h.dlls[0] + ") are missing next to the launcher:",
            "build.bat builds them.", "(A starts it anyway, as it is)"};
  return {std::string("Its fixes (the ") + h.collection + "'s " + h.folder + "\\) are missing:",
          std::string("    collections\\") + h.collection + "\\" + h.folder + "\\" + h.dlls[0],
          "(A starts it anyway, as it is)"};
}
// ---- copies from outside Steam (owner 2026-12-05, as the Tempest Collection: "if they got them from a different
// store") ----
fs::path Utf8Path(const std::string& s) { return fs::path(reinterpret_cast<const char8_t*>(s.c_str())); }
std::string PathUtf8(const fs::path& p) {
  const std::u8string u = p.u8string();
  return std::string(u.begin(), u.end());
}

// A copy found in the usual places of other stores (each fixed drive's Amazon Games\Library, GOG Games, GOG Galaxy's
// Games, 3 folders deep), looked up once a session; empty if none. LAUNCHER_NO_DETECT=1 skips it (tests).
fs::path DetectOwnCopy(const char* app) {
  static std::map<std::string, fs::path> cache;
  if (auto it = cache.find(app); it != cache.end()) return it->second;
  const SteamHelper* h = HelperFor(app);
  fs::path pick;
  if (h && !std::getenv("LAUNCHER_NO_DETECT")) {
    const DWORD drives = GetLogicalDrives();
    for (int d = 2; d < 26 && pick.empty(); ++d) {   // C: .. Z: (not A: / B:)
      if (!(drives & (1u << d))) continue;
      const fs::path drive = std::wstring(1, wchar_t(L'A' + d)) + L":\\";
      if (GetDriveTypeW(drive.c_str()) != DRIVE_FIXED) continue;   // (no network / card / disc waits)
      for (const wchar_t* sub : {L"Amazon Games\\Library", L"GOG Games", L"Program Files (x86)\\GOG Galaxy\\Games",
                                 L"Program Files\\GOG Galaxy\\Games"}) {
        std::error_code ec;
        const fs::path root = drive / sub;
        if (!fs::is_directory(root, ec)) continue;
        for (auto it = fs::recursive_directory_iterator(root, fs::directory_options::skip_permission_denied, ec);
             !ec && it != fs::recursive_directory_iterator() && pick.empty(); it.increment(ec)) {
          if (it.depth() >= 3) it.disable_recursion_pending();
          if (_wcsicmp(it->path().filename().c_str(), h->exe) == 0) pick = it->path();
        }
      }
    }
  }
  return cache[app] = pick;
}

// The program a Steam game runs from when it comes from elsewhere: the one chosen in the settings menu (even if it
// is gone: `missing` then says so), else - only when Steam doesn't have it - one found by DetectOwnCopy.
fs::path OwnCopy(const char* app, bool steam_has_it, bool* missing) {
  *missing = false;
  const SteamHelper* h = HelperFor(app);
  const std::string chosen = h ? settings::Str(h->own_key, "") : "";
  if (!chosen.empty()) {
    std::error_code ec;
    *missing = !fs::is_regular_file(Utf8Path(chosen), ec);
    return Utf8Path(chosen);
  }
  return steam_has_it ? fs::path{} : DetectOwnCopy(app);
}

// The game's folder: a copy from elsewhere's (when it is there), else Steam's install; empty if neither.
fs::path GameFolder(const char* app) {
  const fs::path steam = lwin::SteamGameDir(app);
  bool gone = false;
  const fs::path own = OwnCopy(app, !steam.empty(), &gone);
  if (!own.empty()) return gone ? fs::path{} : own.parent_path();
  return steam;
}

// The file dialog's answer (SDL calls back on its own thread): the chosen program, read by the main loop.
struct ExePick {
  std::mutex lock;
  std::string app, path;   // app = whose program (Steam app ID); path = "" when cancelled
  bool done = false;
};
ExePick g_pick;
void SDLCALL OnExePicked(void*, const char* const* files, int) {
  std::lock_guard<std::mutex> hold(g_pick.lock);
  g_pick.path = files && files[0] ? files[0] : "";
  g_pick.done = true;
}

// The launcher menu's own actions (menu::Update returns them).
// kPickOwn + k: choose kSteamHelpers[k]'s program from elsewhere; kSteamAgain + k: Steam's again.
enum LauncherAction : int { kPickOwn = menu::kGameAction + 10, kSteamAgain = menu::kGameAction + 30,
                            kAddToSteam = menu::kGameAction + 50, kCompressT3k = menu::kGameAction + 70,
                            kSortGameFiles = menu::kGameAction + 71, kPickGameFiles = menu::kGameAction + 72,
                            kDefaultGameFiles = menu::kGameAction + 73, kCredits = menu::kGameAction + 74,
                            kMuseum = menu::kGameAction + 75, kMuseumVr = menu::kGameAction + 76,
                            kUpdate = menu::kGameAction + 77, kLookForUpdate = menu::kGameAction + 78,
                            kPickOldSaves = menu::kGameAction + 79, kOldSaves = menu::kGameAction + 80 /* + k: old_found[k] */,
                            kHighScores = menu::kGameAction + 90, kNameSaved = menu::kGameAction + 91,
                            kForgetScores = menu::kGameAction + 92 };

// The folders a helper goes into: the game's program folder - Tempest 4000's two (Steam's install has Win10 and
// Win7-8, each with Tempest4000.exe; a copy from elsewhere is laid out the same way when its program's folder is one
// of them, else it is flat). Empty: the game isn't found (Steam then starts it as it is).
std::vector<fs::path> HelperTargets(const SteamHelper& h) {
  const fs::path dir = GameFolder(h.app);
  if (dir.empty()) return {};
  if (std::strcmp(h.app, "688140") != 0) return {dir};
  fs::path root = dir;
  const std::wstring name = dir.filename().wstring();
  const bool own = dir != lwin::SteamGameDir(h.app);
  if (own && _wcsicmp(name.c_str(), L"Win10") != 0 && _wcsicmp(name.c_str(), L"Win7-8") != 0) return {dir};
  if (own) root = dir.parent_path();
  std::vector<fs::path> out;
  std::error_code ec;
  for (const char* sub : {"Win10", "Win7-8"})
    if (fs::exists(root / sub, ec)) out.push_back(root / sub);
  return out;
}

// Space Giraffe's flavour (Acid / Nuxx: its panel's Up / Down, setting ver_sg) into sg_helper.txt next to it (other
// lines kept), as the Tempest Collection does. "" or what went wrong.
std::string WriteSgFlavour(const fs::path& dir) {
  const std::string flavour = settings::Str("ver_sg", "acid") == "nuxx" ? "nuxx" : "acid";
  const fs::path cfg = dir / "sg_helper.txt";
  std::string text, out;
  if (std::ifstream f{cfg, std::ios::binary}) text.assign(std::istreambuf_iterator<char>(f), {});
  bool done = false;
  for (size_t at = 0; at < text.size();) {
    size_t nl = text.find('\n', at);
    if (nl == std::string::npos) nl = text.size();
    std::string line = text.substr(at, nl - at);
    if (line.rfind("flavour", 0) == 0) { line = "flavour = " + flavour; done = true; }
    out += line + "\n";
    at = nl + 1;
  }
  if (!done) out += "flavour = " + flavour + "\n";
  std::ofstream f(cfg, std::ios::binary);
  if (!(f << out)) return "could not write sg_helper.txt";
  return "";
}

// Tempest 4000 under Proton (the Deck): no music - the game plays Tracks_xwma when it is there, and Proton can't
// decode xWMA. The Win7-8 build also has the music as ADPCM WAVs (Tracks_adpcm), used when Tracks_xwma is missing, so
// that folder is renamed out of the way (kept: a rename back restores it; a "verify files" brings it back and the next
// start renames it again). The Tempest Collection's PrepareT4K.
std::string PrepareT4kMusic(const std::vector<fs::path>& dirs) {
  if (!lwin::UnderWine()) return "";
  for (const fs::path& dir : dirs) {
    const fs::path snd = dir / "Assets" / "Sounds";
    std::error_code ec;
    if (fs::exists(snd / "Tracks_xwma", ec) && fs::exists(snd / "Tracks_adpcm", ec)) {
      const fs::path off = snd / "Tracks_xwma.proton-off";
      if (fs::exists(off, ec)) fs::remove_all(off, ec);
      fs::rename(snd / "Tracks_xwma", off, ec);
      if (ec) return "could not switch Tempest 4000 to its WAV music (" + ec.message() + ")";
    }
  }
  return "";
}

// Tempest 4000's music (our settings t4k_*) into t4k_helper.txt beside each of its builds, read by its helper at the
// game's start (src/tempest/t4k: THE MUSIC). The file's other lines are kept: the Tempest Collection's launcher writes
// its own there. "" or what went wrong.
std::string WriteT4kSettings(const std::vector<fs::path>& dirs) {
  const std::pair<std::string, std::string> ours[] = {{"soundtrack", settings::Str("t4k_soundtrack", "t4k")},
                                                      {"music_wav", settings::Str("t4k_music_wav", "1")}};
  for (const fs::path& dir : dirs) {
    const fs::path cfg = dir / "t4k_helper.txt";
    std::string text, out;
    if (std::ifstream f{cfg, std::ios::binary}) text.assign(std::istreambuf_iterator<char>(f), {});
    std::istringstream lines(text);
    for (std::string line; std::getline(lines, line);) {
      const std::string key = line.substr(0, line.find_first_of(" =\t\r"));
      if (key != ours[0].first && key != ours[1].first) out += line + "\n";
    }
    for (const auto& [key, value] : ours) out += key + " = " + value + "\n";
    if (out == text) continue;
    std::ofstream f(cfg, std::ios::binary);
    if (!(f << out)) return "could not write t4k_helper.txt";
  }
  return "";
}

// The master volume (every game) and "even out the games' loudness", for the programs that don't read our settings
// file: on the command line (llamatron.exe / d2k.exe: --master, --even) ...
double MasterVolume() { return std::clamp(settings::Num("master_volume", 1), 0.0, 1.5); }
bool EvenLoudness() { return settings::Num("even_loudness", 1) != 0; }
std::wstring VolumeArgs() {
  char b[64];
  std::snprintf(b, sizeof b, " --master=%.3f --even=%d", MasterVolume(), EvenLoudness() ? 1 : 0);
  return std::wstring(b, b + std::strlen(b));
}
// ... or in the settings file of their own folder (userdata\launcher_settings.txt), which the Tempest and Lightsynth
// programs read for their own launchers' master volume (their sources unchanged): our two keys there, set before
// each start (the file's other lines kept).
void ShareVolume(const fs::path& udir) {
  std::error_code ec;
  fs::create_directories(udir, ec);
  const fs::path file = udir / "launcher_settings.txt";
  std::vector<std::string> lines;
  {
    std::ifstream in(file);
    for (std::string line; std::getline(in, line);) {
      const size_t eq = line.find('=');
      std::string key = eq == std::string::npos ? "" : line.substr(0, eq);
      while (!key.empty() && std::isspace(static_cast<unsigned char>(key.back()))) key.pop_back();
      while (!key.empty() && std::isspace(static_cast<unsigned char>(key.front()))) key.erase(0, 1);
      if (key != "master_volume" && key != "even_loudness") lines.push_back(line);
    }
  }
  char b[96];
  std::snprintf(b, sizeof b, "master_volume = %.3f\neven_loudness = %d", MasterVolume(), EvenLoudness() ? 1 : 0);
  lines.push_back("# (set by Llamasoft Museum's launcher before each start)");
  lines.push_back(b);
  std::ofstream out(file, std::ios::trunc);
  for (const std::string& l : lines) out << l << "\n";
}

// Once (setting seeded_collections): the helper games' settings taken from the other collections' launchers
// (<collection>\userdata\launcher_settings.txt, where HelperDir looks): the Gridrunner Collection's grrev_* / gr2018_*
// (the same keys: our menu's sections are its), the Tempest Collection's sg_flavour (our ver_sg). Their settings
// files in the game folders (grrev_helper.txt, gr2018_launch.txt, sg_helper.txt) are written by whichever launcher
// starts the game - so ours start from the player's choices there, not from defaults. Keys we have already are kept.
void SeedCollectionSettings(const fs::path& base) {
  if (settings::Str("seeded_collections", "") == "1") return;
  struct From { const char* collection; std::vector<std::string> prefixes; };
  const From froms[] = {{"GridrunnerCollection", {"grrev_", "gr2018_"}}, {"TempestCollection", {"sg_flavour"}}};
  std::error_code ec;
  for (const From& f : froms) {
    const fs::path dirs[] = {base / "collections" / f.collection, gamefiles::Top(base).parent_path() / f.collection,
                             base.root_path() / "JohnGames" / f.collection};
    for (const fs::path& d : dirs) {
      const fs::path file = d / "userdata" / "launcher_settings.txt";
      if (!fs::exists(file, ec)) continue;
      std::ifstream in(file);
      for (std::string line; std::getline(in, line);) {
        const size_t eq = line.find('=');
        if (line.empty() || line[0] == '#' || eq == std::string::npos) continue;
        auto trim = [](std::string s) {
          while (!s.empty() && std::isspace(static_cast<unsigned char>(s.back()))) s.pop_back();
          while (!s.empty() && std::isspace(static_cast<unsigned char>(s.front()))) s.erase(0, 1);
          return s;
        };
        const std::string key = trim(line.substr(0, eq)), value = trim(line.substr(eq + 1));
        bool want = false;
        for (const std::string& p : f.prefixes) want = want || key.rfind(p, 0) == 0;
        if (!want) continue;
        const std::string ours = key == "sg_flavour" ? "ver_sg" : key;
        if (settings::Str(ours, "\x01") == "\x01") settings::Save(ours, value);
      }
      break;
    }
  }
  settings::Save("seeded_collections", "1");
}

// A helper DLL into the game's folder: when it's missing there or ours is newer (its collection's own launcher - or
// a newer build of it - may have put a newer one there: never swapped back for an older one). false: copy failed.
bool CopyIfNewer(const fs::path& src, const fs::path& dst) {
  std::error_code ec;
  if (fs::exists(dst, ec)) {
    const auto s = fs::last_write_time(src, ec), d = fs::last_write_time(dst, ec);
    if (ec || s <= d) return true;
  }
  fs::copy_file(src, dst, fs::copy_options::overwrite_existing, ec);
  return !ec;
}

// The helpers next to the game's program (and their settings): "" or what went wrong.
std::string PrepareHelpers(const SteamHelper& h, const fs::path& base) {
  const std::vector<fs::path> dirs = HelperTargets(h);
  const fs::path from = HelperDir(h, base);
  if (dirs.empty() || from.empty()) return "";
  std::error_code ec;
  for (const fs::path& dir : dirs)
    for (const char* dll : h.dlls)
      // (introskip: the museum puts its own xinput1_4.dll there, newer or not)
      if (fs::exists(from / dll, ec) && !(std::strcmp(h.folder, "introskip") == 0 ? lwin::CopyIfDifferent(from / dll, dir / dll)
                                                                                  : CopyIfNewer(from / dll, dir / dll)))
        return std::string("could not copy ") + dll + " into " + h.name + "'s folder";
  if (std::strcmp(h.app, "27800") == 0) return WriteSgFlavour(dirs[0]);
  if (std::strcmp(h.app, "688140") == 0) {
    const std::string err = WriteT4kSettings(dirs);
    return err.empty() ? PrepareT4kMusic(dirs) : err;
  }
  if (std::strcmp(h.folder, "introskip") == 0) {   // (src/introskip: the setting skip_intros, on unless set off)
    const std::string text = std::string("# written by the launcher (its setting skip_intros)\nskip_intros = ") +
                             (settings::Str("skip_intros", "on") == "off" ? "0" : "1") + "\n";
    for (const fs::path& dir : dirs)
      if (FILE* f = _wfopen((dir / "introskip.txt").c_str(), L"wb")) {
        std::fwrite(text.data(), 1, text.size(), f);
        std::fclose(f);
      }
  }
  return "";
}

// Gridrunner Revolution's settings (owner 2026-12-04: its own section - controls, the right stick, the sliders):
// launcher settings grrev_* -> grrev_helper.txt next to the game's program, read by our helper (src/grrev) at its
// start and again whenever the file changes (live: applied when the game resumes). Lines with other keys (the
// helper's investigation switches) are kept. Written before each start and when one of our menus closes; only when
// it would change.
void WriteGrrevSettings() {
  const fs::path dir = GameFolder("27810");
  if (dir.empty()) return;
  const std::string controls = settings::Str("grrev_controls", "pad");
  const std::string rotate = settings::Str("grrev_rotate", "aim");
  char ours[512];
  std::snprintf(ours, sizeof ours,
                "pad_blocks_mouse = %d\nrotate_analog = %d\nrotate_mode = %s\nrotate_aim_speed = %d\n"
                "rotate_aim_threshold = %d\nrotate_deadzone = %d\nrotate_curve = %.1f\nrotate_speed = %d\nscore_name = %s\n"
                "crisp_sprites = %d\n",
                controls == "mouse" ? 0 : 1, rotate == "game" ? 0 : 1, rotate == "speed" ? "speed" : "aim",
                int(std::lround(settings::Num("grrev_aim_speed", 198))),
                int(std::lround(settings::Num("grrev_aim_threshold", 50))),
                int(std::lround(settings::Num("grrev_deadzone", 10))), settings::Num("grrev_curve", 2.0),
                int(std::lround(settings::Num("grrev_speed", 110))), settings::Str("grrev_name", "").c_str(),
                settings::Str("grrev_sprites", "smooth") == "crisp" ? 1 : 0);
  static const char* kOurs[] = {"pad_blocks_mouse", "rotate_analog", "rotate_mode", "rotate_aim_speed",
                                "rotate_aim_threshold",
                                "rotate_deadzone", "rotate_curve", "rotate_speed", "score_name", "crisp_sprites"};
  const fs::path file = dir / "grrev_helper.txt";
  std::string old, kept;
  if (FILE* f = _wfopen(file.c_str(), L"rb")) {
    char line[512];
    while (std::fgets(line, sizeof line, f)) {
      old += line;
      std::string k = line;
      k = k.substr(0, k.find_first_of(" =\t\r\n"));
      bool mine = k == "#";
      for (const char* o : kOurs) mine = mine || k == o;
      if (!mine && line[0] != '#' && line[0] != '\r' && line[0] != '\n') kept += line;
    }
    std::fclose(f);
  }
  if (!kept.empty() && kept.back() != '\n') kept += '\n';
  const std::string text =
      std::string("# Gridrunner Revolution helper settings - written by the Gridrunner Collection launcher (its\n"
                  "# Gridrunner Revolution settings); other lines are kept.\n") + ours + kept;
  if (text == old) return;
  if (FILE* f = _wfopen(file.c_str(), L"wb")) {
    std::fwrite(text.data(), 1, text.size(), f);
    std::fclose(f);
  }
}

// Gridrunner 2018's start (owner 2026-12-05: "We bypass the launcher that selects the res and fps ... add options in
// the launcher to set that ... the ability to launch into VR mode"). Our d3d11.dll / opengl32.dll (src/ma, one per
// version of the game; src/ma/launch_choice.h) skip its own launcher dialog by pressing one of its buttons; they read
// gr2018_launch.txt next to the game first:
//   mode = 3840x2160@120  (picked in the dialog's list - "Full Screen Video Mode ( closest of )" - before starting;
//                          by default the display's current mode, read at each start; "last" = the dialog's own)
//   fullscreen = 1 / 0 / last   (its "Start FullScreen" box)
//   start = normal / vr          (its "Normal" or "VR Mode" button)
// Written before each start and when the launcher's menu closes; only when it would change.
// The mode to start in: the one picked, else the display's current mode (read at each start - owner 2026-12-05: "the
// default mode should be your current display's settings, set every time we launch").
std::string DisplayMode() {
  const SDL_DisplayMode* d = SDL_GetDesktopDisplayMode(SDL_GetPrimaryDisplay());
  if (!d) return "last";
  const float density = d->pixel_density > 0 ? d->pixel_density : 1.f;
  char v[48];
  std::snprintf(v, sizeof v, "%dx%d@%d", int(std::lround(d->w * density)), int(std::lround(d->h * density)),
                int(std::lround(d->refresh_rate)));
  return v;
}
std::string Gr2018Mode() {
  const std::string m = settings::Str("gr2018_mode", "display");
  return m == "display" ? DisplayMode() : m;
}
void WriteGr2018Settings() {
  const fs::path dir = GameFolder("906110");
  if (dir.empty()) return;
  const std::string text =
      "# Gridrunner 2018's start - written by the Gridrunner Collection launcher (its Gridrunner 2018 settings),\n"
      "# read by its opengl32.dll when it skips the game's own launcher.\n"
      "mode = " + Gr2018Mode() + "\nfullscreen = " + settings::Str("gr2018_fullscreen", "1") +
      "\nstart = " + settings::Str("gr2018_start", "normal") + "\n";
  const fs::path file = dir / "gr2018_launch.txt";
  std::string old;
  if (FILE* f = _wfopen(file.c_str(), L"rb")) {
    char buf[1024];
    size_t n;
    while ((n = std::fread(buf, 1, sizeof buf, f)) > 0) old.append(buf, n);
    std::fclose(f);
  }
  if (old == text) return;
  if (FILE* f = _wfopen(file.c_str(), L"wb")) {
    std::fwrite(text.data(), 1, text.size(), f);
    std::fclose(f);
  }
}

// Polybius and Moose Life: their own start dialog (the same as Gridrunner 2018's) answered by our introskip helper -
// start_choice.txt beside the game, for ONE start: the helper takes it away as it reads it, so a start from Steam itself
// still asks (Normal / VR Mode / 3DTV).
void WriteStartChoice(const char* app) {
  const bool moose = std::strcmp(app, "1342740") == 0;
  const fs::path dir = GameFolder(app);
  if (dir.empty() || (!moose && std::strcmp(app, "906120") != 0)) return;
  const std::string text = "mode = " + DisplayMode() + "\nfullscreen = 1\nstart = " +
                           settings::Str(moose ? "moose_start" : "polybius_start", "normal") + "\n";
  if (FILE* f = _wfopen((dir / "start_choice.txt").c_str(), L"wb")) {
    std::fwrite(text.data(), 1, text.size(), f);
    std::fclose(f);
  }
}

// The Gridrunner 2018 section: the display's own modes (the game's list holds the same ones), biggest first.
void AddGr2018Settings(menu::Page& p) {
  p.Header("GRIDRUNNER 2018 - ON ITS NEXT START");
  int dw = 0, dh = 0, dhz = 0;
  std::string now_name = "Your display's";
  if (std::sscanf(DisplayMode().c_str(), "%dx%d@%d", &dw, &dh, &dhz) == 3)
    now_name += " (now " + std::to_string(dw) + " x " + std::to_string(dh) + ", " + std::to_string(dhz) + " Hz)";
  std::vector<std::string> values = {"display", "last"}, names = {now_name, "The game's last choice"};
  int count = 0;
  if (SDL_DisplayMode** modes = SDL_GetFullscreenDisplayModes(SDL_GetPrimaryDisplay(), &count)) {
    for (int i = 0; i < count; ++i) {
      const SDL_DisplayMode* d = modes[i];
      const float density = d->pixel_density > 0 ? d->pixel_density : 1.f;
      const int w = int(std::lround(d->w * density)), h = int(std::lround(d->h * density));
      const int hz = int(std::lround(d->refresh_rate));
      char v[48], n[48];
      std::snprintf(v, sizeof v, "%dx%d@%d", w, h, hz);
      std::snprintf(n, sizeof n, "%d x %d, %d Hz", w, h, hz);
      if (std::find(values.begin(), values.end(), v) == values.end()) values.push_back(v), names.push_back(n);
    }
    SDL_free(modes);
  }
  const std::string now = settings::Str("gr2018_mode", "display");   // (a mode from another display stays offered)
  if (std::find(values.begin(), values.end(), now) == values.end()) values.push_back(now), names.push_back(now);
  p.Choice("Screen mode", "gr2018_mode", values, names);
  p.Choice("Fullscreen", "gr2018_fullscreen", {"1", "0", "last"}, {"On", "Off (a window)", "The game's last choice"});
  p.Choice("Start in", "gr2018_start", {"normal", "vr"}, {"Normal", "VR mode (a headset)"});
}

// The Gridrunner Revolution section (the launcher's settings, whichever panel is chosen; our menu over the game).
void AddGrrevSettings(menu::Page& p) {
  p.Header("GRIDRUNNER REVOLUTION");
  p.Choice("Controls", "grrev_controls", {"pad", "mouse"}, {"Pad", "Mouse & keys"});
  p.Choice("Sprites", "grrev_sprites", {"smooth", "crisp"}, {"Smooth (the game's)", "Crisp"});
  p.Choice("Right stick", "grrev_rotate", {"aim", "speed", "game"},
           {"Aim", "Turn speed", "Game's own"});
  p.Number("Aim turn speed (0 = instant)", "grrev_aim_speed", 0, 400, 10, "%.0f%%", 198)->when = [] {
    return settings::Str("grrev_rotate", "aim") == "aim";
  };
  p.Number("Aim needs a push of", "grrev_aim_threshold", 20, 90, 5, "%.0f%%", 50)->when = [] {
    return settings::Str("grrev_rotate", "aim") == "aim";
  };
  p.Number("Top turn speed", "grrev_speed", 50, 200, 5, "%.0f%%", 110)->when = [] {
    return settings::Str("grrev_rotate", "aim") == "speed";
  };
  p.Number("Turn curve", "grrev_curve", 1.0, 3.0, 0.1, "%.1f", 2.0)->when = [] {
    return settings::Str("grrev_rotate", "aim") == "speed";
  };
  p.Number("Right stick dead zone", "grrev_deadzone", 0, 25, 1, "%.0f%%", 10)->when = [] {
    return settings::Str("grrev_rotate", "aim") != "game";
  };
  // (owner 2026-12-04: "set our GRRev name, and have it auto-fill and complete"; not set = its own letter picker)
  p.Text("High-score name", "grrev_name", "", 12, menu::kNone);
}

void AddT4kSettings(menu::Page& p) {
  p.Header("TEMPEST 4000");   // (read at the game's start: WriteT4kSettings)
  p.Choice("Soundtrack ({Y} swaps on level select)", "t4k_soundtrack", {"t4k", "mod", "txk"}, {"Tempest 4000", "Tempest 2000 (MOD)", "TxK"});
  p.Choice("Music quality", "t4k_music_wav", {"1", "0"}, {"Best", "As the game picks"});
}

// Deflex / Hover Bovver 2 (PC, 2000): Llamasoft's zip, set up in userdata\<id>\ (their high scores live there)
// with our ptc.dll (pcvm) in place of theirs; pcvm.txt there = its settings from ours.
bool IsPcvm(const char* id) { return std::strcmp(id, "deflex") == 0 || std::strcmp(id, "hover_bovver_2") == 0; }

// Llamasoft on the Atari (folded in 2026-12-08, src/atari): llamatron.exe runs each ST / STE / TT / Falcon game
// straight from its disk (--program=<its program>; it finds the disks in Atari\ - the release's folder - up the
// tree), our menu inside (--from-launcher); d2k.exe runs Defender 2000 from its cartridge. Saves in
// userdatatari (llamatron.exe's own layout: settings.txt, a folder per game).
struct AtariGame {
  const char* id;
  const char* program;   // llamatron.exe --program= (nullptr: Defender 2000, d2k.exe)
  const char* file;      // what it needs in Atari\ (the release's name)
};
const AtariGame kAtariGames[] = {
    {"andes_attack_st", "ANDES.BOY", "Andes Attack.st"},
    {"defender_2", "DEFENDR2.PRG", "Defender 2.st"},
    {"photon_storm", "PHOTON.YAK", "Photon Storm.st"},
    {"llamatron", "TRON1MEG.PRG", "Llamatron ST.msa"},
    {"rmc_st", "REVSTE1M.TOS", "Revenge of the Mutant Camels (1MB STE).stx"},
    {"hardcore", "HARDCORE.PRG", "Hardcore.st"},
    {"llamazap", "LLAMAZAP.PRG", "Llamazap (Falcon030).st"},
    {"defender_2000", nullptr, "Defender 2000 (1996).jag"},
};
const AtariGame* AtariFor(const char* id) {
  for (const AtariGame& a : kAtariGames)
    if (std::strcmp(a.id, id) == 0) return &a;
  return nullptr;
}
// The Camels' two builds (Up / Down on its panel).
const Game::Edition kRmcStEditions[] = {
    {"ste", "1 MB STE", "--program=REVSTE1M.TOS", "rmc_st"},
    {"tt", "TT MEGAMIX", "--program=REVTT.TOS", "rmc_tt"},
};
// Defender 2000, and the Gridrunner Jeff Minter left unfinished in its cartridge (src/atari/d2k/d2k_hidden.cpp).
const Game::Edition kD2kEditions[] = {
    {"d2k", "DEFENDER 2000", "", "defender_2000"},
    {"gridrunner", "HIDDEN GRIDRUNNER", "--gridrunner ", "defender_2000", false},
};
// Atari\ (the game files): next to the launcher, or in a folder above it (the repo's own, from build\).
fs::path AtariDir(const fs::path& base) {
  std::error_code ec;
  for (fs::path p = base; !p.empty(); p = p.parent_path()) {
    if (fs::is_directory(p / "library" / "Atari", ec)) return p / "library" / "Atari";   // (a play folder's)
    if (fs::is_directory(p / "Atari", ec)) return p / "Atari";
    if (p == p.parent_path()) break;
  }
  return {};
}

fs::path PcvmZip(const Game& g, const fs::path& base) {
  std::error_code ec;
  for (const fs::path& d : {base / "game", base / "library", base, base.parent_path().parent_path()})
    if (fs::exists(d / g.target, ec)) return d / g.target;
  return {};
}

// pcvm's settings (pcvm.cpp: ApplyLive - read at its start and when its window is back in front, so the settings in
// our menu over the game apply on Resume) from ours: pcvm_* + the master volume.
void WritePcvmSettings(const Game& g, const fs::path& base) {
  char txt[512];
  std::snprintf(txt, sizeof txt,
                "# written by the launcher (its settings: pcvm_*)\n"
                "fullscreen = %d\ninteger_only = %d\npointer_speed = %.2f\nvolume = %.2f\n",
                int(settings::Num("pcvm_fullscreen", 1)), settings::Str("pcvm_scale", "fit") == "whole" ? 1 : 0,
                settings::Num("pcvm_pointer_speed", 1), std::clamp(settings::Num("master_volume", 1), 0.0, 1.0));
  if (FILE* f = _wfopen((base / "userdata" / g.id / "pcvm.txt").c_str(), L"wb")) {
    std::fputs(txt, f);
    std::fclose(f);
  }
}

// Their section of our menu over the game (and the launcher's settings).
void AddPcvmSettings(menu::Page& p) {
  p.Header("DEFLEX / HOVER BOVVER 2");
  p.Choice("Fullscreen", "pcvm_fullscreen", {"1", "0"}, {"On", "Off (a window)"});
  p.Choice("Picture", "pcvm_scale", {"fit", "whole"}, {"Fill the height (sharp)", "Whole pixels (a little smaller)"});
  p.Number("Pad pointer speed", "pcvm_pointer_speed", 0.5, 2.0, 0.1, "%.1f", 1.0);
}

// The game's folder made ready: the zip's files (once; again if the zip is newer), our ptc.dll, pcvm.txt.
// Returns its exe, or empty with err set.
fs::path PreparePcvm(const Game& g, const fs::path& base, std::string* err) {
  std::error_code ec;
  const fs::path zip = PcvmZip(g, base);
  const fs::path dir = base / "userdata" / g.id;
  const fs::path stamp = dir / "pcvm_unzipped";
  if (!fs::exists(stamp, ec) || fs::last_write_time(zip, ec) > fs::last_write_time(stamp, ec)) {
    std::vector<unzip::Entry> files = unzip::ReadAll(zip, err);
    if (files.empty()) return {};
    for (const unzip::Entry& e : files) {
      if (e.name.empty() || e.name.back() == '/') continue;
      // the zip's top folder ("Deflex/", "Hover Bovver 2/") dropped
      std::string rel = e.name;
      if (const size_t slash = rel.find('/'); slash != std::string::npos) rel = rel.substr(slash + 1);
      if (rel.empty() || rel.find("..") != std::string::npos) continue;
      if (rel == "hst.txt" && fs::exists(dir / rel, ec)) continue;   // (the player's high scores stay)
      const fs::path out = dir / fs::path(std::u8string(rel.begin(), rel.end()));
      fs::create_directories(out.parent_path(), ec);
      FILE* f = _wfopen(out.c_str(), L"wb");
      if (!f) {
        *err = "could not write " + PathUtf8(out);
        return {};
      }
      std::fwrite(e.data.data(), 1, e.data.size(), f);
      std::fclose(f);
    }
    if (FILE* f = _wfopen(stamp.c_str(), L"wb")) std::fclose(f);
  }
  fs::copy_file(base / "pcvm" / "ptc.dll", dir / "ptc.dll", fs::copy_options::overwrite_existing, ec);
  if (ec) {
    *err = "could not copy ptc.dll: " + ec.message();
    return {};
  }
  WritePcvmSettings(g, base);
  for (const fs::directory_entry& e : fs::directory_iterator(dir, ec)) {
    std::string ext = e.path().extension().string();
    for (char& c : ext) c = char(std::tolower(static_cast<unsigned char>(c)));
    if (ext == ".exe") return e.path();
  }
  *err = "no program in " + PathUtf8(zip.filename());
  return {};
}

std::vector<Game> MakeGames(const fs::path& base) {
  std::vector<Game> g = {
      // The 8-bit games, in order of release (games8.cpp: their versions).
      // Retro Gamer 12's coverdisc (Llamasoft's 1996 set; owner 2026-12-14)
      {"deflex_v", "DEFLEX V", "JEFF MINTER", Kind::Versions},
      {"3d_labyrinth", "3D LABYRINTH", "LLAMASOFT", Kind::Versions},
      {"ratman", "RATMAN", "LLAMASOFT", Kind::Versions},
      {"super_deflex", "SUPERDEFLEX", "LLAMASOFT", Kind::Versions},
      {"blitzkrieg", "BLITZKRIEG", "LLAMASOFT", Kind::Versions},
      {"headbangers_heaven", "HEADBANGERS HEAVEN", "LLAMASOFT", Kind::Versions},
      {"andes_attack", "ANDES ATTACK", "LLAMASOFT", Kind::Versions},
      {"abductor", "ABDUCTOR", "LLAMASOFT", Kind::Versions},
      {"laser_zone", "LASER ZONE", "LLAMASOFT", Kind::Versions},
      {"amc", "ATTACK OF THE MUTANT CAMELS", "LLAMASOFT", Kind::Versions},
      {"traxx", "TRAXX", "LLAMASOFT", Kind::Versions},
      {"rox_iii", "ROX III / ROX 64", "LLAMASOFT", Kind::Versions},
      // (the Gridrunner Collection's, folded in 2026-12-14)
      {"gridrunner", "GRIDRUNNER", "LLAMASOFT", Kind::Versions},
      {"matrix", "MATRIX", "LLAMASOFT", Kind::Versions},
      {"voidrunner", "VOIDRUNNER", "LLAMASOFT - MASTERTRONIC", Kind::Versions},
      {"metagalactic_llamas", "METAGALACTIC LLAMAS", "LLAMASOFT",
       Kind::Versions},
      {"hellgate", "HELLGATE", "LLAMASOFT", Kind::Versions},
      {"hover_bovver", "HOVER BOVVER", "LLAMASOFT", Kind::Versions},
      {"rmc", "REVENGE OF THE MUTANT CAMELS", "LLAMASOFT", Kind::Versions},
      {"ancipital", "ANCIPITAL", "LLAMASOFT", Kind::Versions},
      {"sheep_in_space", "SHEEP IN SPACE", "LLAMASOFT", Kind::Versions},
      {"mama_llama", "MAMA LLAMA", "LLAMASOFT", Kind::Versions},
      {"batalyx", "BATALYX", "LLAMASOFT", Kind::Versions},
      {"iridis_alpha", "IRIDIS ALPHA", "LLAMASOFT", Kind::Versions},
      // Jeff's demos (Llamasoft's 1996 set; owner 2026-12-14)
      {"syncro", "SYNCRO", "LLAMASOFT", Kind::Versions},
      {"syncro_ii", "SYNCRO II", "LLAMASOFT", Kind::Versions},
      {"torus", "TAURUS / TORUS", "LLAMASOFT", Kind::Versions},
      {"romc", "RETURN OF THE MUTANT CAMELS", "LLAMASOFT - MASTERTRONIC",
       Kind::Versions},
      // Llamasoft on the Atari (kAtariGames: llamatron.exe / d2k.exe), in order of release.
      {"andes_attack_st", "ANDES ATTACK", "LLAMASOFT", Kind::Program, "llamatron.exe"},
      // (Trip-A-Tron: the Lightsynth Collection's tripatron.exe since its fold - owner 2026-12-14; below)
      // (sgr.exe: the Gridrunner Collection's, ST and Amiga - owner 2026-12-14; no longer llamatron.exe's)
      {"super_gridrunner", "SUPER GRIDRUNNER", "LLAMASOFT", Kind::Program, "sgr.exe"},
      {"defender_2", "DEFENDER II", "LLAMASOFT - ARC", Kind::Program, "llamatron.exe"},
      {"photon_storm", "PHOTON STORM", "LLAMASOFT - ARC", Kind::Program, "llamatron.exe"},
      {"llamatron", "LLAMATRON", "LLAMASOFT", Kind::Program, "llamatron.exe"},
      {"rmc_st", "REVENGE OF THE MUTANT CAMELS", "LLAMASOFT", Kind::Program, "llamatron.exe"},
      {"hardcore", "HARDCORE", "LLAMASOFT", Kind::Program, "llamatron.exe"},
      {"llamazap", "LLAMAZAP", "LLAMASOFT - ATARI", Kind::Program, "llamatron.exe"},
      {"defender_2000", "DEFENDER 2000", "LLAMASOFT - ATARI", Kind::Program, "d2k.exe"},
      // The Lightsynth Collection (folded in 2026-12-14; src/lightsynth, lstiles: its programs in build\lightsynth\,
      // started as its launcher did; Neon Rev and the Lightshow through lightsynth.exe, hosted).
      {"psychedelia", "PSYCHEDELIA", "LLAMASOFT", Kind::Program, "lightsynth\\psychedelia.exe"},
      {"colourspace", "COLOURSPACE", "LLAMASOFT", Kind::Program, "lightsynth\\colourspace.exe"},
      {"colourspace_st", "COLOURSPACE ST", "LLAMASOFT", Kind::Program, "lightsynth\\Trip-A-Tron\\tripatron.exe"},
      {"trip_a_tron", "TRIP-A-TRON", "LLAMASOFT", Kind::Program, "lightsynth\\Trip-A-Tron\\tripatron.exe"},
      {"vlm", "VIRTUAL LIGHT MACHINE", "LLAMASOFT - ATARI", Kind::Program, "lightsynth\\vlm.exe"},
      {"vlm2", "VLM-2", "LLAMASOFT - VM LABS", Kind::Program, "lightsynth\\vlm2.exe"},
      {"neon", "NEON", "LLAMASOFT - MICROSOFT", Kind::Program, "lightsynth\\Neon\\neon.exe"},
      {"neon_rev", "NEON REV", "LLAMASOFT", Kind::Program, "lightsynth\\lightsynth.exe"},
      {"lightshow", "LIGHTSHOW", "THE LIGHTSYNTH COLLECTION", Kind::Program, "lightsynth\\lightsynth.exe"},
      // The Tempest Collection (folded in 2026-12-14; src/tempest, ttiles: its programs in build\tempest\, versions on
      // X - each version's program, needs and card come from ttiles)
      {"t2k", "TEMPEST 2000", "LLAMASOFT - ATARI", Kind::Program, "tempest\\t2k_native.exe"},
      {"t2500", "TEMPEST 2500: SPACE HORSE", "FROGACUDA AND JEDEYESNIV", Kind::Program, "tempest\\t2k_native.exe"},
      {"t3k", "TEMPEST 3000", "LLAMASOFT - VM LABS", Kind::Program, "tempest\\t3k.exe"},
      {"txk", "TxK", "LLAMASOFT", Kind::Program, "tempest\\txk.exe"},
      // The Pocket PC games' PC versions (2000): Llamasoft's exe on our ptc.dll (pcvm), set up from the zip.
      {"deflex", "DEFLEX", "LLAMASOFT", Kind::Program, "deflex-windows.zip"},
      {"hover_bovver_2", "HOVER BOVVER 2", "LLAMASOFT", Kind::Program,
       "hover-bovver-2-grand-theft-flymo-windows.zip"},
      // Gridrunner++ (2002): Frogacuda's Enhanced Edition (the Gridrunner Collection's: tools/gridrunner/build_grpp.bat)
      {"grpp", "GRIDRUNNER++", "LLAMASOFT", Kind::Program, "grpp\\grpp_enhanced.exe"},
      // Every Llamasoft game on Steam (owner 2026-12-08; bring your own: started through Steam, A on one not installed
      // opens its store page). The four with the other collections' helpers (kSteamHelpers) get them first.
      {"sg", "SPACE GIRAFFE", "LLAMASOFT", Kind::Steam, "27800", L"SpaceGiraffePC.exe"},
      {"grrev", "GRIDRUNNER REVOLUTION", "LLAMASOFT", Kind::Steam, "27810",
       L"GridRunnerRev_PC.exe"},
      // The Minotaur Project (iOS, 2011-2013; src/minotaur: its IPAs in Minotaur\ on our touchHLE, our menu over it).
      {"mino_rescue", "MINOTAUR RESCUE", "LLAMASOFT", Kind::Program, kMinoProgram},
      {"mino_gridrunner", "GRIDRUNNER", "LLAMASOFT", Kind::Program, kMinoProgram},
      {"mino_minotron", "MINOTRON: 2112", "LLAMASOFT", Kind::Program, kMinoProgram},
      {"mino_deflex", "DEFLEX", "LLAMASOFT", Kind::Program, kMinoProgram},
      {"mino_goatup", "GOAT UP", "LLAMASOFT", Kind::Program, kMinoProgram},
      {"mino_minos", "CAVERNS OF MINOS", "LLAMASOFT", Kind::Program, kMinoProgram},
      {"mino_fiveaday", "FIVE A DAY", "LLAMASOFT", Kind::Program, kMinoProgram},
      {"mino_superoxwars", "SUPER OX WARS", "LLAMASOFT", Kind::Program, kMinoProgram},
      {"mino_goatup2", "GOAT UP 2", "LLAMASOFT", Kind::Program, kMinoProgram},
      // Minotaur Rescue VR (PC beta, 2014; src/minotaur/mrvr: its exe in Minotaur\MinotaurRescueVR with our helper)
      {"mino_rescue_vr", "MINOTAUR RESCUE VR", "LLAMASOFT", Kind::Program, "Oculus-Minorescue.exe"},
      {"gr2018", "GRIDRUNNER 2018", "LLAMASOFT", Kind::Steam, "906110",
       L"MinotaurArcade.exe"},
      {"t4k", "TEMPEST 4000", "LLAMASOFT - ATARI", Kind::Steam, "688140", L"Tempest4000.exe"},
      {"polybius", "POLYBIUS", "LLAMASOFT", Kind::Steam, "906120", L"Polybius.exe"},
      {"moose_life", "MOOSE LIFE", "LLAMASOFT", Kind::Steam, "1342740", L"MooselifeGL.exe"},
      {"akka_arrh", "AKKA ARRH", "LLAMASOFT - ATARI", Kind::Steam, "2005680", L"Project-A.exe"},
      // (its program is llamasoft.exe - our launcher's name too: lwin::FindProcess skips our own process)
      {"jeff_minter_story", "THE JEFF MINTER STORY",
       "DIGITAL ECLIPSE - LLAMASOFT",
       Kind::Steam, "2236680", L"llamasoft.exe"},
      {"i_robot", "I, ROBOT", "LLAMASOFT - ATARI", Kind::Steam, "2932910", L"Project-I.exe"},
  };
#ifdef __ANDROID__   // the Steam games and Windows programs can't run here; a program not in this app isn't offered
  std::erase_if(g, [](const Game& x) {
    return x.kind == Kind::Steam || (x.kind == Kind::Program && !android::HaveProgram(IsPcvm(x.id) ? "pocketpc" : x.target));
  });
#endif
  // MORE LLAMASOFT (owner 2026-12-14: a shelf of its own): our other collections and Frogacuda's, A opens the page.
  for (const MoreGame& m : kMore) {
    Game x{m.id, m.title, m.line, Kind::Link, m.url};
    g.push_back(x);
  }
  // In release order (the catalogue's); anything it doesn't know (MORE LLAMASOFT) after.
  std::stable_sort(g.begin(), g.end(), [](const Game& a, const Game& b) {
    const catalogue::Entry *ea = catalogue::Find(a.id), *eb = catalogue::Find(b.id);
    return (ea ? ea->order : 1 << 20) < (eb ? eb->order : 1 << 20);
  });
  std::error_code ec;
  for (Game& x : g) {
    x.detail = x.kind == Kind::Link ? "FREE ON GITHUB" : catalogue::Detail(x.id, x.kind == Kind::Steam);
    if (x.kind == Kind::NotYet) {
      x.status = "coming soon";
    } else if (x.kind == Kind::Versions) {
      for (const games8::Version& v : games8::All())
        if (std::strcmp(games8::TileOf(v.game), x.id) == 0) x.versions.push_back(&v);
      // an emulated version with our own machine's twin (same game, same machine) isn't offered: the native one is it,
      // its menu's Enhanced mode off the original as it was (retro8 --game=<id> still runs the emulated one)
      std::erase_if(x.versions, [&](const games8::Version* v) {
        if (v->native) return false;
        for (const games8::Version* w : x.versions)
          if (w->native && w->system == v->system && std::strcmp(w->game, v->game) == 0) return true;
        return false;
      });
      // our remasters first (VIC-20 / C16, then C64), then any emulated ones in the table's order
      auto rank = [](const games8::Version* v) {   // (our remasters: VIC-20 / C16, then C64; then emulated)
        return !v->native ? 2 : v->system == games8::System::Vic20 || v->system == games8::System::C16 ? 0 : 1;
      };
      std::stable_sort(x.versions.begin(), x.versions.end(),
                       [&](const games8::Version* a, const games8::Version* b) { return rank(a) < rank(b); });
      int have = 0;
      for (const auto* v : x.versions)
        if (!FindImage(*v, base).empty()) ++have;
      if (!fs::exists(base / "retro8.exe", ec)) {
        x.status = "retro8.exe not found";
      } else if (have == 0) {
        x.status = "game files needed";
        x.help = {kAndroid ? "Add the game file from the menu (Add game files) - any name:" : "Put the game file in the Game Files folder (beside the launcher, or the one chosen in its settings) - any name:"};
        for (const auto* v : x.versions) x.help.push_back(std::string("    ") + v->files[0]);
      }
    } else if (x.kind == Kind::Program) {
      if (std::strcmp(x.id, "grpp") == 0) x.editions.assign(std::begin(kGrppEditions), std::end(kGrppEditions));
      if (std::strcmp(x.id, "defender_2000") == 0) x.editions.assign(std::begin(kD2kEditions), std::end(kD2kEditions));
      if (std::strcmp(x.id, "rmc_st") == 0) x.editions.assign(std::begin(kRmcStEditions), std::end(kRmcStEditions));
      if (std::strcmp(x.id, "super_gridrunner") == 0) {
        x.editions.assign(std::begin(kSgrEditions), std::end(kSgrEditions));
        x.missing = {HaveStDisk(base) ? "" : "Llamatron ST.msa", HaveAmigaDisk(base) ? "" : "the Amiga disk (.adf or .zip)"};
      }
      x.host_menu = std::strcmp(x.id, "grpp") == 0 || IsPcvm(x.id) || std::strcmp(x.id, mrvr::kId) == 0 ||
                    minotaur::Find(x.id);
      if (ttiles::IsTile(x.id)) {   // (the Tempest fold: each version's own needs, shown by ViewEntries)
        for (const ttiles::Version& v : ttiles::Versions(x.id)) x.editions.push_back({v.id, v.name, "", v.art});
      } else if (const lstiles::Tile* t = lstiles::Find(x.id)) {
        x.status = lstiles::Missing(base, *t, !lwin::SteamGameDir("27810").empty(), &x.help);
      } else if (const AtariGame* a = AtariFor(x.id)) {
        const fs::path dir = AtariDir(base);
        if (std::strcmp(x.id, "rmc_st") == 0)   // (either build will do)
          x.missing = {fs::exists(dir / a->file, ec) ? "" : a->file,
                       fs::exists(dir / "Revenge of the Mutant Camels (TT Megamix).st", ec)
                           ? "" : "Revenge of the Mutant Camels (TT Megamix).st"};
        if (!fs::exists(base / x.target, ec)) {
          x.status = std::string(x.target) + " not found";
        } else if (dir.empty() || (!fs::exists(dir / a->file, ec) && !(x.missing.size() == 2 && x.missing[1].empty()))) {
          x.status = "game files needed";
          x.help = {kAndroid ? "Add the game's disk from the menu (Add game files) - any name:" : "Put the game's disk in the Game Files folder (beside the launcher, or the one chosen in its settings) - any name:", std::string("    ") + a->file};
        }
      } else if (const minotaur::Game* m = minotaur::Find(x.id)) {
        std::string help;
        x.status = minotaur::Missing(base, *m, &help);
        if (!x.status.empty()) x.help = {help};
      } else if (std::strcmp(x.id, mrvr::kId) == 0) {
        std::string help;
        x.status = mrvr::Missing(base, &help);
        if (!x.status.empty()) x.help = {help};
      } else if (IsPcvm(x.id)) {
        if (PcvmZip(x, base).empty()) {
          x.status = "game files needed";
          x.help = {"Put the game's zip in the Game Files folder (beside the launcher, or the one chosen in its settings) - any name:", std::string("    ") + x.target};
        } else if (!kAndroid && !fs::exists(base / "pcvm" / "ptc.dll", ec)) {
          x.status = "pcvm\\ptc.dll not found";
          x.help = {"Build it: tools\\build_pcvm.bat (build.bat runs it)."};
        }
      } else if (!fs::exists(base / x.target, ec)) {
        x.status = std::string(x.target) + " not found";
        if (std::strcmp(x.id, "grpp") == 0) x.help = {"Build it: tools\\gridrunner\\build_grpp.bat (after tools/get_third_party.sh)."};
      } else if (std::strcmp(x.id, "super_gridrunner") == 0 && !x.missing[0].empty() && !x.missing[1].empty()) {
        x.status = "game files needed";
        x.help = {"Put the Llamatron disk (Llamatron ST.msa - Super Gridrunner is on it) or the Amiga disk",
                  "(super-gridrunner-amiga.zip) in the Game Files folder (beside the launcher, or the one chosen",
                  "in its settings) - any name."};
      }
    } else if (x.kind == Kind::Steam) {
      x.host_menu = std::strcmp(x.id, "gr2018") == 0 || std::strcmp(x.id, "grrev") == 0;   // (our menu over them)
      if (std::strcmp(x.id, "sg") == 0) x.editions.assign(std::begin(kSgEditions), std::end(kSgEditions));
      const SteamHelper* h = HelperFor(x.target);
      const bool steam = !lwin::SteamGameDir(x.target).empty();
      bool gone = false;
      const fs::path own = OwnCopy(x.target, steam, &gone);
      if (gone) {
        x.status = "program not found";
        x.help = {"The program chosen for it is gone:", "    " + PathUtf8(own),
                  "Choose it again (or use Steam again) in the settings: {Back}."};
      } else if (!own.empty()) {   // from elsewhere: the launcher runs it itself
        x.exe = own;
        x.detail = catalogue::Detail(x.id);   // (not through Steam)
        if (h && !HaveHelpers(*h, base)) {
          x.status = "helper missing";
          x.help = HelperMissing(*h);
        }
      } else if (!steam) {
        x.status = "not installed";
        x.store = true;
        x.help = {std::string("Buy and install it in Steam (A opens its store page)."),
                  h ? "Then come back here: the launcher sets it up each time it starts it."
                    : "Then come back here: the launcher starts it through Steam."};
        if (h) x.help.push_back("Have it from elsewhere? {Back} > settings > choose its program.");
      } else if (h && !HaveHelpers(*h, base)) {
        x.status = "helper missing";
        x.help = HelperMissing(*h);
      } else if (h && lwin::UnderWine()) {
        const std::string opts = lwin::SteamLaunchOptions(x.target);
        const bool typed = opts.find(h->needle) != std::string::npos;   // (the launch option, from before)
        const wineprefix::State st = typed ? wineprefix::State::Ready : wineprefix::Look(h->app, h->exe, h->wine_dlls);
        if (st == wineprefix::State::NoPrefix) {
          x.help = {"Its first start from Steam sets it up: the fixes are in from the second start."};
        } else if (st == wineprefix::State::Failed || (!typed && g_wine_failed[h->app])) {
          x.status = "setup needed";
          x.help = {"One-time setup on the Steam Deck - in Steam:",
                    std::string(h->name) + " > Properties > General > Launch Options:",
                    std::string("    ") + h->override,
                    "(A starts it anyway, without the fixes)"};
        }
      }
    }
  }
  return g;
}

// A game's choices on Up / Down: its 8-bit versions, or its program's editions.
int Choices(const Game& g) { return g.kind == Kind::Versions ? int(g.versions.size()) : int(g.editions.size()); }
std::string ChoiceId(const Game& g, int k) { return g.kind == Kind::Versions ? g.versions[k]->id : g.editions[k].id; }

// The choice shown under a game's panel: the last one chosen (setting ver_<game>), else the first. (--version=K
// overrides it in tests.)
int g_version_test = -1;
int LastChoice(const Game& g) {
  const int n = Choices(g);
  if (n == 0) return 0;
  if (g_version_test >= 0) return std::min(g_version_test, n - 1);
  const std::string want = settings::Str(std::string("ver_") + g.id, "");
  for (int k = 0; k < n; ++k)
    if (want == ChoiceId(g, k)) return k;
  return 0;
}

// ---- favourites (Y) and shelves (LB / RB), owner 2026-12-14 ----
// favourites = the game ids, comma-separated (settings)
std::vector<std::string> Favourites() {
  std::vector<std::string> out;
  const std::string v = settings::Str("favourites", "");
  size_t a = 0;
  while (a <= v.size()) {
    const size_t b = std::min(v.find(',', a), v.size());
    std::string id = v.substr(a, b - a);
    while (!id.empty() && id.front() == ' ') id.erase(0, 1);
    while (!id.empty() && id.back() == ' ') id.pop_back();
    if (!id.empty()) out.push_back(id);
    a = b + 1;
  }
  return out;
}
bool IsFavourite(const std::string& id) {
  for (const std::string& f : Favourites())
    if (f == id) return true;
  return false;
}
void ToggleFavourite(const std::string& id) {
  std::vector<std::string> f = Favourites();
  if (std::erase(f, id) == 0) f.push_back(id);
  std::string v;
  for (const std::string& x : f) v += (v.empty() ? "" : ",") + x;
  settings::Save("favourites", v);
}

// Play history (owner 2026-12-14: the sorts "recently played" / "most played"): played_<id> = "<count> <unix time>",
// counted when a game starts from here.
struct Played {
  int count = 0;
  long long last = 0;
};
Played PlayedOf(const std::string& id) {
  Played p;
  std::sscanf(settings::Str("played_" + id, "").c_str(), "%d %lld", &p.count, &p.last);
  return p;
}
void NotePlayed(const std::string& id) {
  const Played p = PlayedOf(id);
  settings::Save("played_" + id, std::to_string(p.count + 1) + " " + std::to_string((long long)std::time(nullptr)));
}

// The sort orders (Start's overlay; setting sort) and their names.
const char* const kSorts[] = {"release", "newest", "az", "recent", "most"};
const char* const kSortNames[] = {"Release date (oldest first)", "Release date (newest first)", "A to Z",
                                  "Recently played", "Most played"};
const char* const kSortNotes[] = {"", "NEWEST FIRST", "A TO Z", "RECENTLY PLAYED", "MOST PLAYED"};

// A shelf: "all", "fav", "m<N>" (catalogue::Machine N), "steam", "more".
struct Shelf {
  std::string key, name;
  int machine = -1;
};
bool OnShelf(const Game& g, const Shelf& s) {
  if (s.key == "all") return g.kind != Kind::Link;
  if (s.key == "fav") return g.kind != Kind::Link && IsFavourite(g.id);
  if (s.key == "steam") return g.kind == Kind::Steam;
  if (s.key == "more") return g.kind == Kind::Link;
  if (s.machine >= 0 && g.kind != Kind::Steam && g.kind != Kind::Link)
    if (const catalogue::Entry* c = catalogue::Find(g.id)) return catalogue::On(*c, catalogue::Machine(s.machine));
  return false;
}
// Every shelf with something on it (Favourites always: Y fills it), in order: All, Favourites, the machines, Steam,
// More Llamasoft.
// (short, so the whole bar fits: the info panel names the machine in full)
const char* const kShelfNames[] = {"VIC-20", "C16", "C64", "ATARI 8-BIT", "SPECTRUM", "ATARI ST", "AMIGA", "FALCON",
                                   "JAGUAR", "NUON", "XBOX 360", "PS VITA", "PC", "iOS"};
static_assert(std::size(kShelfNames) == size_t(catalogue::Machine::kCount));
std::vector<Shelf> Shelves(const std::vector<Game>& all) {
  std::vector<Shelf> c = {{"all", "ALL"}, {"fav", "FAVOURITES"}};
  for (int m = 0; m < int(catalogue::Machine::kCount); ++m)
    c.push_back({"m" + std::to_string(m), kShelfNames[m], m});
  c.push_back({"steam", "STEAM"});
  c.push_back({"more", "MORE"});
  std::vector<Shelf> out;
  for (const Shelf& s : c)
    if (s.key == "fav" || std::any_of(all.begin(), all.end(), [&](const Game& g) { return OnShelf(g, s); }))
      out.push_back(s);
  return out;
}
// games8's machine as the catalogue's
int MachineOf(games8::System s) {
  using M = catalogue::Machine;
  switch (s) {
    case games8::System::C64: return int(M::C64);
    case games8::System::Vic20: return int(M::Vic20);
    case games8::System::C16: return int(M::C16);
    case games8::System::Atari8: return int(M::Atari8);
    case games8::System::Spectrum: return int(M::Spectrum);
  }
  return -1;
}

std::vector<lview::Entry> ViewEntries(const std::vector<Game>& games, const fs::path& base, int machine = -1) {
  std::vector<lview::Entry> out;
  for (const Game& g : games) {
    lview::Entry e;
    e.id = g.id;
    e.title = g.title;
    e.line1 = g.detail;
    e.line2 = g.by;
    e.status = g.status;
    e.help = g.help;
    // (not ready = drawn dimmed, GitHub #32: a Steam game that is not installed too, though A opens its store page)
    e.ready = g.status.empty() || g.status == "setup needed" || g.status == "helper missing";
    if (g.kind == Kind::Link) e.action = "OPEN THE PAGE", e.can_favourite = false;
    e.favourite = IsFavourite(g.id);
    if (g.store) e.action = "OPEN THE STORE PAGE";
    if (g.kind == Kind::Program && !g.editions.empty()) e.art = g.editions[LastChoice(g)].art;
    // An 8-bit version with a cover of its own (<version id>.png, "_native" left off: metagalactic_llamas_vic20) shows
    // it while chosen; the others the game's.
    if (g.kind == Kind::Versions && !g.versions.empty()) {
      std::string key = g.versions[LastChoice(g)]->id;
      if (key.size() > 7 && key.compare(key.size() - 7, 7, "_native") == 0) key.resize(key.size() - 7);
      const fs::path art = fs::exists(base / "art") ? base / "art" : base / ".." / "art" / "panels";
      if (key != g.id && fs::exists(art / (key + ".png"))) e.art = key;
    }
    if (g.status.empty() && Choices(g) > 1) {
      const int k = LastChoice(g);
      std::string name;
      if (g.kind == Kind::Versions) {
        const games8::Version& v = *g.versions[k];
        name = VersionLabel(g.versions, v);
        if (FindImage(v, base).empty()) e.status = std::string("game file missing: ") + v.files[0];
      } else {
        name = g.editions[k].name;
        if (k < int(g.missing.size()) && !g.missing[k].empty()) e.status = "game file missing: " + g.missing[k];
      }
      if (!e.status.empty()) e.ready = false;   // (the version chosen)
      e.variant = "^  " + name + "  v";
      e.variant_name = name;
      e.variant_count = std::to_string(k + 1) + " OF " + std::to_string(Choices(g));
    }
    if (ttiles::IsTile(g.id)) {   // the Tempest fold: the chosen version's needs and card
      const char* ver = g.editions.empty() ? "" : g.editions[LastChoice(g)].id;
      std::vector<std::string> help;
      e.status = ttiles::Missing(base, g.id, ver, &help);
      e.help = help;
      e.ready = e.status.empty();
      e.notes = ttiles::Notes(g.id, ver);
    }
    if (!std::strcmp(g.id, "sg") || !std::strcmp(g.id, "t4k")) e.notes = ttiles::Notes(g.id, "");   // (their cards too)
    e.group = g.group;
    if (const catalogue::Entry* c = catalogue::Find(g.id)) {
      e.year = c->When().year;
      if (machine >= 0)
        if (const catalogue::Release* r = catalogue::On(*c, catalogue::Machine(machine))) e.year = r->date.year;
      for (const catalogue::Release& r : c->releases) {
        const std::string tag = g.kind == Kind::Steam ? "STEAM" : catalogue::MachineShort(r.machine);
        if (e.machines.find(tag) == std::string::npos) e.machines += (e.machines.empty() ? "" : "  ") + tag;
      }
      if (*c->note) e.info.push_back(c->note);
      for (const catalogue::Release& r : c->releases)
        e.releases.push_back(std::string(catalogue::MachineName(r.machine)) + " " + r.date.Pretty());
      if (c->first.year) e.info.push_back(std::string("FIRST ON ") + c->first_on + "   " + c->first.Pretty());
    }
    // The game's own text (docs/games: games_text.h) - in place of the older notes it covers: the catalogue's how
    // to play, the Tempest and Lightsynth history cards. A Lightsynth manual still follows it.
    const std::vector<std::string> text = games_text::Notes(base, g.id);
    if (!text.empty()) {
      e.notes = text;
    } else if (const auto& how = catalogue::HowTo(g.id); !how.empty()) {   // how to play, where the game doesn't say
      e.notes.push_back("\x01HOW TO PLAY");
      for (const std::string& p : how) e.notes.push_back(p);
    }
    if (lstiles::Find(g.id)) {   // the Lightsynth fold: its history card and manual, in the list's info panel
      const auto& card = lstiles::Card(g.id);
      if (!card.empty() && text.empty()) e.notes.push_back("\x01HISTORY");
      if (text.empty()) for (const std::string& p : card) e.notes.push_back(p);
      const auto& manual = lstiles::Manual(base, g.id);
      if (!manual.empty()) e.notes.push_back("\x01MANUAL");
      for (const std::string& l : manual) e.notes.push_back("\x02" + l);
    }
    if (g.kind == Kind::Link) {
      e.machines = "GITHUB";
      e.info = {"", "FREE ON GITHUB", "{A} OPENS THE PAGE"};
    }
    out.push_back(e);
  }
  return out;
}

bool Missing(const Game& g) { return g.store || (g.kind != Kind::Steam && !g.status.empty()); }

SDL_Gamepad* FirstPad() {
  int n = 0;
  SDL_JoystickID* ids = SDL_GetGamepads(&n);
  SDL_Gamepad* pad = nullptr;
  for (int k = 0; k < n && !pad; ++k) pad = SDL_GetGamepadFromID(ids[k]);
  SDL_free(ids);
  return pad;
}

// Starts a program next to the launcher with arguments; its process handle, or nullptr.
// ours = one of our programs (they take --from-launcher; others reject arguments they don't know).
// log: a file for its stdout / stderr (the programs that aren't ours keep no log of their own: Gridrunner++ printed
// why it wouldn't start on the Deck to nowhere), or empty (ours write their own).
HANDLE StartProgram(const fs::path& exe, const std::wstring& args, bool ours = true, const fs::path& log = {}) {
#ifdef __ANDROID__   // (the program is a library in the app, run in a process of its own: src/android/shim.h)
  (void)log;
  std::vector<std::string> list;
  std::string line = PathUtf8(fs::path(args)), one;
  bool quoted = false, any = false;
  for (const char c : line + " ") {   // (split as Windows does for these: spaces, and quotes around a path)
    if (c == '"') quoted = !quoted, any = true;
    else if (c == ' ' && !quoted) { if (any) list.push_back(one); one.clear(), any = false; }
    else one += c, any = true;
  }
  if (ours) list.push_back("--from-launcher");
  static int started = 0;
  return android::Start(PathUtf8(exe.filename()), list) ? HANDLE(&started) : nullptr;
#else
  AllowSetForegroundWindow(ASFW_ANY);   // we have the foreground, so the game may take it
  STARTUPINFOW si{};
  si.cb = sizeof(si);
  PROCESS_INFORMATION pi{};
  HANDLE out = INVALID_HANDLE_VALUE;
  if (!log.empty()) {
    SECURITY_ATTRIBUTES sa{sizeof(sa), nullptr, TRUE};
    out = CreateFileW(log.c_str(), GENERIC_WRITE, FILE_SHARE_READ | FILE_SHARE_WRITE, &sa, CREATE_ALWAYS,
                      FILE_ATTRIBUTE_NORMAL, nullptr);
    if (out != INVALID_HANDLE_VALUE) {
      si.dwFlags = STARTF_USESTDHANDLES;
      si.hStdInput = GetStdHandle(STD_INPUT_HANDLE);
      si.hStdOutput = si.hStdError = out;
    }
  }
  std::wstring cmd = L"\"" + exe.wstring() + L"\" " + args + (ours ? L" --from-launcher" : L"");
  const BOOL ok = CreateProcessW(exe.c_str(), cmd.data(), nullptr, nullptr, out != INVALID_HANDLE_VALUE, 0, nullptr,
                                 exe.parent_path().c_str(), &si, &pi);
  if (out != INVALID_HANDLE_VALUE) CloseHandle(out);
  if (!ok) return nullptr;
  CloseHandle(pi.hThread);
  return pi.hProcess;
#endif
}

std::wstring Widen(const std::string& s) { return std::wstring(s.begin(), s.end()); }

// A line in the launcher's log (stderr: userdata/logs/launcher.log), with the seconds since it started.
void Note(const char* fmt, ...) {
  std::fprintf(stderr, "%8.2f launcher: ", SDL_GetTicks() / 1000.0);
  va_list args;
  va_start(args, fmt);
  std::vfprintf(stderr, fmt, args);
  va_end(args);
}

// Esc over a hosted game: a global hotkey while it runs (its window has the keyboard), seen here as WM_HOTKEY.
constexpr int kEscHotkey = 1;
bool g_hotkey = false;
bool SDLCALL MessageHook(void*, MSG* msg) {
  if (msg->message == WM_HOTKEY && msg->wParam == kEscHotkey) g_hotkey = true;
  return true;
}

}  // namespace

int main(int argc, char** argv) {
  std::string shot, autostart, disc_test, disc_shots, list_tiles, list_scores, list_boards, script, userdata_arg, import_test;
  std::string releases = collection::kReleases;   // (--releases=ADDRESS: the tests' own)
  std::string scores_at = collection::kScores;    // (--scores=ADDRESS: server/scores/local.mjs)
  bool undone = false;   // (an update that did not start: src/update)
  bool sort_test = false;
  int credits_test = -1;
  bool disc_testing = false;
  std::vector<std::string> sets;
  int select_arg = -1, menu_test = 0;
  float notes_scroll_arg = 0;
  double game_menu_at = -1;   // tests: the hosted game's menu opens this many seconds after it starts
  std::string steam_game, back_to;   // (the second launcher, outside Steam: the game's app ID; our number in Steam)
  DWORD after = 0;                   // (the first one's process)
  bool steam_button_arg = false;   // --steam-button: press Y (add to Steam / its art) at start (tests)
  for (int i = 1; i < argc; ++i) {
    const std::string a = argv[i];
    if (a.rfind("--shot=", 0) == 0) shot = a.substr(7);
    else if (a.rfind("--script=", 0) == 0) script = a.substr(9);
    else if (a.rfind("--userdata=", 0) == 0) userdata_arg = a.substr(11);
    else if (a.rfind("--autostart=", 0) == 0) autostart = a.substr(12);
    else if (a.rfind("--disc-test=", 0) == 0) disc_test = a.substr(12), disc_testing = true;
    else if (a.rfind("--disc-shots=", 0) == 0) disc_shots = a.substr(13);
    else if (a.rfind("--select=", 0) == 0) select_arg = std::atoi(a.c_str() + 9);
    else if (a.rfind("--notes-scroll=", 0) == 0) notes_scroll_arg = float(std::atof(a.c_str() + 15));   // (tests: the
    // list's notes scrolled N lines)
    else if (a == "--menu") menu_test = 1;
    else if (a == "--menu=all") menu_test = 2;
    else if (a == "--filter") menu_test = 3;
    else if (a.rfind("--version=", 0) == 0) g_version_test = std::atoi(a.c_str() + 10);
    else if (a.rfind("--game-menu-at=", 0) == 0) game_menu_at = std::atof(a.c_str() + 15);
    else if (a == "--steam-button") steam_button_arg = true;
    else if (a.rfind("--steam-game=", 0) == 0) steam_game = a.substr(13);   // (these three: lwin::HandOver)
    else if (a.rfind("--back-to=", 0) == 0) back_to = a.substr(10);
    else if (a.rfind("--after=", 0) == 0) after = DWORD(std::strtoul(a.c_str() + 8, nullptr, 10));
    else if (a == "--update-undone") undone = true;
    else if (a.rfind("--releases=", 0) == 0) releases = a.substr(11);
    else if (a.rfind("--set=", 0) == 0) sets.push_back(a.substr(6));   // key=value, in memory only (tests)
    else if (a.rfind("--list-tiles=", 0) == 0) list_tiles = a.substr(13);
    else if (a.rfind("--list-scores=", 0) == 0) list_scores = a.substr(14);   // (tests: every board to a file, then quit)
    else if (a.rfind("--scores=", 0) == 0) scores_at = a.substr(9);
    else if (a.rfind("--list-boards=", 0) == 0) list_boards = a.substr(14);   // (server/scores/make_boards.py)
    else if (a == "--sort-game-files") sort_test = true;
    else if (a.rfind("--import-saves=", 0) == 0) import_test = a.substr(15);   // FROM,TO,OUT (tests: save_import)
    else if (a.rfind("--credits", 0) == 0) credits_test = a.size() > 10 ? std::atoi(a.c_str() + 10) : 0;   // (tests:
    // the credits page open, scrolled N pixels: --credits or --credits=N)   // (tests: look through the game files folder, then quit)
    else if (a.rfind("--catalogue=", 0) == 0) {   // the catalogue and its problems to a file, then quit (checks)
      std::ofstream(fs::path(a.substr(12)), std::ios::binary) << catalogue::Dump();
      return catalogue::Check().empty() ? 0 : 2;
    }
  }
  // The updater before anything else (src/update): an update cut short, or one that never came up, is put back now.
  const fs::path top = fs::path(SDL_GetBasePath()).parent_path();
  std::wstring again;   // (what the launcher is started again with: the tests' own)
  if (!userdata_arg.empty()) again += L" --userdata=\"" + fs::path(userdata_arg).wstring() + L"\"";
  if (releases != collection::kReleases) again += L" --releases=" + std::wstring(releases.begin(), releases.end());
  if (update::Recover(top) == update::At::GoneBack) {
    lwin::RunDetached(top / collection::kExe, L"--update-undone" + again);
    return 0;
  }
  bool update_now = false;
  SetProcessDPIAware();
  // The pad in the background too: Back over a game with our menu hosted here (Gridrunner iOS); the Deck's Steam
  // games. (The launcher's own controls still need the focus on Windows: pad_ours.)
  SDL_SetHint(SDL_HINT_JOYSTICK_ALLOW_BACKGROUND_EVENTS, "1");
  SDL_SetHint(SDL_HINT_JOYSTICK_ENHANCED_REPORTS, "auto");   // (a Bluetooth DualSense left in its DirectInput
  // mode: SDL's enhanced reports break DirectInput for games without SDL - Gridrunner Revolution - until the
  // pad is switched off; "auto" switches only when rumble etc. is used)
  // (the second launcher, outside Steam, leaves the pads alone: the game's, through Steam)
  if (!SDL_Init(SDL_INIT_VIDEO | (back_to.empty() ? SDL_INIT_GAMEPAD : 0))) {
    std::fprintf(stderr, "SDL_Init: %s\n", SDL_GetError());
    return 1;
  }
  const fs::path base = gamefiles::Inside(fs::path(SDL_GetBasePath()));   // (a play folder: its Collection\)
  // (--userdata=DIR, tests: the launcher's own settings and logs there - the games it starts keep theirs)
  const fs::path udir = userdata_arg.empty() ? base / "userdata" : fs::path(userdata_arg);
  fs::create_directories(udir);
  // A log (userdata/logs/launcher.log; the last run's kept): what happened around a game - found, its menu, ended.
  // Not in tests (--autostart / --shot read stderr themselves).
  if (autostart.empty() && shot.empty() && disc_test.empty() && list_tiles.empty() && !sort_test)
    runlog::Start(udir, back_to.empty() ? "launcher" : "launcher_steam");   // (the second launcher, outside Steam: its own)
  settings::SetDefaultText(kDefaults);
  settings::Load((udir / "launcher_settings.txt").string());
  SeedCollectionSettings(base);
  for (const std::string& kv : sets)
    if (const size_t eq = kv.find('='); eq != std::string::npos) settings::Set(kv.substr(0, eq), kv.substr(eq + 1));
  if (sort_test) {   // the game files folder looked through once (stderr says what happened), then quit
    const gamefiles::Report r = gamefiles::Sort(base, udir, gamefiles::Folder(base));
    return r.no_table ? 2 : 0;
  }
  if (!import_test.empty()) {   // (tests) an older collection's saves from FROM into TO (a stand-in for our folder), the result to OUT
    std::vector<std::string> part;
    std::istringstream in(import_test);
    for (std::string x; std::getline(in, x, ',');) part.push_back(x);
    if (part.size() != 3) return 2;
    const save_import::Result r = save_import::Import(fs::path(part[0]), fs::path(part[1]));
    std::ofstream f(fs::path(part[2]), std::ios::binary);
    f << "collection=" << r.collection << "\ncopied=" << r.copied << "\nsame=" << r.same << "\nkept=" << r.kept << "\nfailed=" << r.failed
      << "\nerror=" << r.error << "\n";
    for (const std::string& w : r.what) f << "what=" << w << "\n";
    for (const fs::path& o : save_import::Find(fs::path(part[1]))) f << "found=" << PathUtf8(o) << "\n";
    return 0;
  }
  if (!list_scores.empty()) {
    lscores::Init(nullptr, base, udir, userdata_arg.empty() ? base / "tempest" / "userdata" : udir / "tempest");
    std::vector<std::string> ids;
    for (const Game& g : MakeGames(base)) ids.push_back(g.id);
    std::ofstream(fs::path(list_scores), std::ios::binary) << lscores::Dump(ids);
    return 0;
  }
  if (!list_boards.empty()) {
    std::ofstream f(fs::path(list_boards), std::ios::binary);
    for (const auto& [key, low] : lscores::OnlineBoards()) f << key << "\t" << (low ? 1 : 0) << "\n";
    return 0;
  }
  if (!list_tiles.empty()) {   // every tile, its versions / editions and status, then quit (tools/smoke_all.py's coverage)
    static const char* const kKind[] = {"versions", "program", "steam", "notyet", "link"};
    std::ofstream f(fs::path(list_tiles), std::ios::binary);
    for (const Game& g : MakeGames(base)) {
      f << g.id << '\t' << kKind[int(g.kind)] << '\t' << g.target << '\t';
      for (const auto* v : g.versions) f << v->id << ' ';
      for (const Game::Edition& e : g.editions) f << e.id << ' ';
      f << '\t' << g.status;   // (its status: "" = ready; e.g. "game files needed" - a play folder's check)
      for (const std::string& m : g.missing) if (!m.empty()) f << " [missing " << m << "]";
      f << '\n';
    }
    return 0;
  }

  SDL_Window* win = SDL_CreateWindow(collection::kName, 1280, 720, SDL_WINDOW_RESIZABLE | SDL_WINDOW_HIGH_PIXEL_DENSITY);
  SDL_Renderer* ren = win ? SDL_CreateRenderer(win, nullptr) : nullptr;
  if (!ren) {
    std::fprintf(stderr, "window: %s\n", SDL_GetError());
    return 1;
  }
  SDL_SetRenderVSync(ren, 1);
  SDL_HideCursor();
  if (settings::Num("fullscreen", 1) != 0 && shot.empty()) SDL_SetWindowFullscreen(win, true);

  const fs::path art = fs::exists(base / "art") ? base / "art" : base / ".." / "art" / "panels";
  lview::Init(ren, art);
  ldocs::Init(ren, base);
  lscores::Init(ren, base, udir, userdata_arg.empty() ? base / "tempest" / "userdata" : udir / "tempest");
  online::Init(scores_at, udir);
  auto sharing = [] { return online::Ready() && settings::Str("online_scores", "0") == "1" && !settings::Str("player_name", "").empty(); };
  auto share_scores = [&] {   // (at the start, after a game, and when the name or the sharing changes)
    if (sharing()) online::Send(settings::Str("player_name", ""), lscores::Bests(settings::Str("player_name", "")));
  };
  bool shared = sharing(), scores_page = false;
  share_scores();
  std::vector<Game> games;
  int sel = 0;
  std::vector<Shelf> shelves;
  int shelf = 0;
  std::string filter_sig;   // the shelf / filter / sort the list was made with (a change in the menu remakes it)
  auto filter_now = [] {
    return settings::Str("shelf", "all") + "|" + settings::Str("filter_series", "") + "|" +
           settings::Str("filter_decade", "") + "|" + settings::Str("sort", "release") + "|" +
           settings::Str("hide_missing", "0");
  };
  // A filter in use (the shelf, series, decade, hiding): B clears it back to All before it quits. The sort stays.
  auto filtered = [&] {   // (the shelf shown, not the setting: one that no longer exists shows All)
    return (!shelves.empty() && shelves[shelf].key != "all") || !settings::Str("filter_series", "").empty() ||
           !settings::Str("filter_decade", "").empty() || settings::Str("hide_missing", "0") != "0";
  };
  auto clear_filter = [] {
    settings::Save("shelf", "all");
    settings::Save("filter_series", "");
    settings::Save("filter_decade", "");
    settings::Save("hide_missing", "0");
  };
  auto view_entries = [&] {
    lview::SetEntries(ViewEntries(games, base, shelves.empty() ? -1 : shelves[shelf].machine));
  };
  // The shown shelf's games (settings: shelf). An empty one (Favourites before any Y): All.
  auto reload_games = [&] {
    const std::string was = sel < int(games.size()) ? games[sel].id : "";
    const int was_sel = sel;
    std::vector<Game> all = MakeGames(base);
    if (settings::Num("hide_missing", 0) != 0) {
      std::vector<Game> ok;
      for (Game& g : all)
        if (!Missing(g)) ok.push_back(g);
      if (!ok.empty()) all = ok;
    }
    shelves = Shelves(all);
    const std::string want = settings::Str("shelf", "all");
    shelf = 0;
    for (int k = 0; k < int(shelves.size()); ++k)
      if (shelves[k].key == want) shelf = k;
    std::vector<Game> shown;
    for (Game& g : all)
      if (OnShelf(g, shelves[shelf])) shown.push_back(g);
    if (shown.empty()) {   // (Favourites, empty)
      shelf = 0;
      for (Game& g : all)
        if (OnShelf(g, shelves[0])) shown.push_back(g);
    }
    if (const int m = shelves[shelf].machine; m >= 0) {   // a machine's shelf: in that machine's release order
      auto when = [&](const Game& g) {
        const catalogue::Entry* c = catalogue::Find(g.id);
        const catalogue::Release* r = c ? catalogue::On(*c, catalogue::Machine(m)) : nullptr;
        return r ? r->date.year : 1 << 20;
      };
      std::stable_sort(shown.begin(), shown.end(), [&](const Game& a, const Game& b) { return when(a) < when(b); });
    }
    // ---- the filter (Start; owner 2026-12-14): a series, a decade - nothing left: the shelf unfiltered, said so ----
    const int m = shelves[shelf].machine;
    auto year_of = [&](const Game& g) {   // (on a machine's shelf: that machine's release)
      const catalogue::Entry* c = catalogue::Find(g.id);
      if (!c) return 0;
      if (m >= 0)
        if (const catalogue::Release* r = catalogue::On(*c, catalogue::Machine(m))) return int(r->date.year);
      return int(c->When().year);
    };
    const std::string f_series = settings::Str("filter_series", ""), f_decade = settings::Str("filter_decade", "");
    std::vector<std::string> note;
    if (!f_series.empty()) note.push_back(catalogue::SeriesName(std::atoi(f_series.c_str())));
    if (!f_decade.empty()) note.push_back(f_decade + "S");
    if (!note.empty()) {
      std::vector<Game> kept;
      for (Game& g : shown) {
        const catalogue::Entry* c = catalogue::Find(g.id);
        if (!f_series.empty() && !(c && (c->series >> std::atoi(f_series.c_str()) & 1u))) continue;
        if (!f_decade.empty() && !(c && year_of(g) / 10 * 10 == std::atoi(f_decade.c_str()))) continue;
        kept.push_back(g);
      }
      if (kept.empty()) note = {"NOTHING MATCHES - ALL SHOWN"};
      else shown = kept;
    }
    // ---- the sort, and each game's heading in the list ----
    const std::string sort = settings::Str("sort", "release");
    for (int k = 1; k < int(std::size(kSorts)); ++k)
      if (sort == kSorts[k]) note.push_back(kSortNotes[k]);
    std::stable_partition(shown.begin(), shown.end(), [](const Game& g) { return g.kind != Kind::Link; });
    auto links = std::find_if(shown.begin(), shown.end(), [](const Game& g) { return g.kind == Kind::Link; });
    auto plain = [](const char* t) {   // A to Z: "THE JEFF MINTER STORY" under J
      std::string s;
      for (const char* c = t; *c; ++c) s += char(std::toupper((unsigned char)*c));
      if (s.rfind("THE ", 0) == 0) s = s.substr(4);
      return s;
    };
    const long long now = (long long)std::time(nullptr);
    if (sort == "newest")
      std::stable_sort(shown.begin(), links, [&](const Game& a, const Game& b) { return year_of(a) > year_of(b); });
    else if (sort == "az")
      std::stable_sort(shown.begin(), links, [&](const Game& a, const Game& b) { return plain(a.title) < plain(b.title); });
    else if (sort == "recent")
      std::stable_sort(shown.begin(), links,
                       [&](const Game& a, const Game& b) { return PlayedOf(a.id).last > PlayedOf(b.id).last; });
    else if (sort == "most")
      std::stable_sort(shown.begin(), links,
                       [&](const Game& a, const Game& b) { return PlayedOf(a.id).count > PlayedOf(b.id).count; });
    for (Game& g : shown) {
      if (g.kind == Kind::Link) { g.group = "MORE LLAMASOFT - FREE ON GITHUB"; continue; }
      const Played pl = PlayedOf(g.id);
      if (sort == "az") {
        const std::string t = plain(g.title);
        g.group = t.empty() || !std::isalpha((unsigned char)t[0]) ? "0-9" : t.substr(0, 1);
      } else if (sort == "recent") {
        const long long ago = now - pl.last;
        g.group = !pl.last ? "NOT PLAYED YET" : ago < 86400 ? "PLAYED TODAY" : ago < 7 * 86400 ? "THIS WEEK"
                  : ago < 31 * 86400 ? "THIS MONTH" : "EARLIER";
      } else if (sort == "most") {
        g.group = !pl.count ? "NOT PLAYED YET" : pl.count == 1 ? "PLAYED ONCE" : pl.count < 5 ? "PLAYED 2 - 4 TIMES"
                  : pl.count < 20 ? "PLAYED 5 - 19 TIMES" : "PLAYED 20 TIMES OR MORE";
      } else {
        const int y = year_of(g);
        g.group = y ? std::to_string(y) : "";
      }
    }
    std::string note_text;
    for (const std::string& n : note) note_text += (note_text.empty() ? "" : "   ") + n;
    lview::SetFilterNote(note_text);
    lview::SetBClears(filtered());
    lview::SetMuseumDoor(!museum_start::Find(base).exe.empty());
    lview::SetJumpHint(sort == "az" ? "LETTER" : sort == "release" || sort == "newest" ? "YEAR" : "GROUP");
    filter_sig = filter_now();
    games = shown;
    sel = std::clamp(was_sel, 0, int(games.size()) - 1);   // (a game gone from the shelf: the one now in its place)
    for (int k = 0; k < int(games.size()); ++k)
      if (was == games[k].id) sel = k;
    std::vector<std::string> names;
    for (const Shelf& s : shelves) names.push_back(s.name);
    lview::SetShelves(names, shelf);
    view_entries();
  };
  reload_games();
  {
    const fs::path snd = fs::exists(base / "sounds") ? base / "sounds" : base / ".." / "art" / "sounds";
    std::vector<std::string> ids;
    for (const Game& g : MakeGames(base)) ids.push_back(g.id);   // (every shelf's)
    lsound::Init(snd, ids);
  }
  // It opens on the game started last, on the shelf and version left (owner 2026-12-19); the first start: game 1.
  if (const std::string last = settings::Str("last_game", ""); !last.empty())
    for (int k = 0; k < int(games.size()); ++k)
      if (last == games[k].id) sel = k;
  if (select_arg >= 0 && select_arg < int(games.size())) sel = select_arg;
  if (notes_scroll_arg > 0) lview::ScrollNotes(notes_scroll_arg);
  std::string message;
  lstiles::Drop ls_drop;   // a file dropped on the window (the Lightsynth fold)
  // The game files folder (src/gamefiles.h): looked through at every start; its files put where their games look.
  gamefiles::Sorter game_files;
  game_files.Start(base, udir);
  std::mutex picked_mutex;   // (the folder picker answers on another thread)
  std::string picked_folder;
  std::pair<std::mutex*, std::string*> picked_user{&picked_mutex, &picked_folder};
  // What could not be used of the files just added: a panel naming them (any button closes it).
  std::string note_title;
  std::vector<std::string> note_lines;
  // The flashing lights, said once: at the first start, never again once it is answered (owner 2027-01-01). Not in
  // tests, unless LAUNCHER_FIRST_START is set.
  bool flash_note = settings::Num("flash_note_seen", 0) == 0 &&
                    ((shot.empty() && autostart.empty() && disc_test.empty()) || std::getenv("LAUNCHER_FIRST_START"));
  if (flash_note) {
    note_title = "FLASHING LIGHTS";
    note_lines = {"Many of these games and light synths have fast flashing lights and patterns.",
                  "They may trigger seizures in people with photosensitive epilepsy.",
                  "If you feel dizzy or unwell while playing, stop at once."};
  }
  // Saves from the older collections (src/save_import.h): those found near us get a button each; any other folder
  // is picked (picking_saves: the folder dialog's answer is theirs, not the game files').
  std::vector<fs::path> old_found;
  bool picking_saves = false;
  auto bring_saves = [&](const fs::path& from) {
    const save_import::Result r = save_import::Import(from, base);
    std::fprintf(stderr, "saves from %s: %s, %d copied, %d the same, %d ours kept, %d failed%s%s\n", PathUtf8(from).c_str(),
                 r.collection.empty() ? "not a collection" : r.collection.c_str(), r.copied, r.same, r.kept, r.failed,
                 r.error.empty() ? "" : ": ", r.error.c_str());
    note_lines.clear();
    if (!r.error.empty()) {
      note_title = "NO SAVES BROUGHT OVER";
      note_lines.push_back(r.error);
      return;
    }
    // (written as it reads: the panel keeps a title that has small letters)
    const std::string the = r.collection.rfind("Llamasoft", 0) == 0 ? "" : "the ";
    note_title = (r.copied ? "Saves brought from " : "Nothing new from ") + the + r.collection;
    {   // (what came, a few to a line: the panel has room for about six lines)
      std::string line;
      for (const std::string& w : r.what) {
        if (!line.empty() && line.size() + w.size() > 72) note_lines.push_back(line + ","), line.clear();
        line += (line.empty() ? "" : ", ") + w;
      }
      if (!line.empty()) note_lines.push_back(line + ".");
    }
    char m[160];
    if (r.same) std::snprintf(m, sizeof m, "%d already here.", r.same), note_lines.push_back(m);
    if (r.kept) std::snprintf(m, sizeof m, "%d left alone: the ones here are newer.", r.kept), note_lines.push_back(m);
    if (r.failed) std::snprintf(m, sizeof m, "%d could not be copied.", r.failed), note_lines.push_back(m);
    if (!r.copied && !r.same && !r.kept && !r.failed) note_lines.push_back("It has no saves yet.");
    if (r.copied) note_lines.push_back("A save state from an older version may not load. Nothing there was changed.");
  };
#ifdef __ANDROID__
  std::vector<android::Taken> taken;     // the files picked last: copied on a thread, then looked at by game_files
  std::thread taking;
  std::atomic<int> taking_state{0};      // 1 copying, 2 copied, 3 being looked at
  struct TakingEnd { std::thread& t; ~TakingEnd() { if (t.joinable()) t.join(); } } taking_end{taking};   // (quit meanwhile)
#endif
  // The credits page (Back > Credits): res/credits.txt beside the launcher, read when opened.
  bool credits_open = false;
  float credits_scroll = 0, credits_max = 0;
  std::vector<std::string> credits_lines;
  auto open_credits = [&] {
    credits_lines.clear();
    std::ifstream f(base / "credits.txt");
    for (std::string l; std::getline(f, l);) credits_lines.push_back(l);
    if (credits_lines.empty()) credits_lines = {"# CREDITS", "", "(credits.txt is missing beside the launcher)"};
    credits_open = true;
    credits_scroll = 0;
    credits_max = 1e9f;   // (its length is known once drawn)
  };
#ifdef __ANDROID__   // (once: how it is best played)
  if (settings::Str("told_controller", "") != "1") {
    settings::Save("told_controller", "1");
    message = "A CONTROLLER IS ADVISED - WITHOUT ONE, TOUCH CONTROLS APPEAR IN THE GAMES (MENU: ON / OFF)";
  }
#endif
  if (credits_test >= 0) open_credits(), credits_scroll = float(credits_test);
  HANDLE child = nullptr;
  uint64_t child_started = 0, child_first_push = 0, last_push = 0;
  int txk_vr = -1, txk_vr_k = -1;   // TxK's PC beta started in VR (its game, its version): may have to start again
  fs::file_time_type txk_vr_log{};
  int child_pushed = 0;
  std::string starting;
  int starting_i = -1;
  bool museum_on = false;   // (the museum is the program running: its own Back menu, not ours over it)
  uint64_t ignore_until = 0;
  bool tap_down = false, tap_dragged = false;   // touch / mouse: a press under way (see the event loop)
  float tap_drag = 0, tap_moved = 0, tap_y = 0;
  lview::SetTouch(settings::Num("touch_ui", kAndroid ? 1 : 0) != 0);
  lview::Hit tap_hit;
  const wchar_t* steam_wait = nullptr;
  uint64_t steam_wait_start = 0;
  const wchar_t* deck_exe = nullptr;   // the Deck: a Steam game watched in Linux's process list
  uint64_t deck_start = 0, deck_check = 0;
  bool deck_seen = false, bg_ok = true;
  int deck_misses = 0;
  bool running = true;
  uint64_t last_frame = 0;
  int frames = 0, script_last = 0;
  // The list's documents: doc_pick = the one picked (LS / D goes to them; -1: the games have the pad). A opens it.
  int doc_pick = -1;
  std::string doc_of;   // the game they are of
  auto open_doc = [&](int k) {
    if (games.empty()) return;
    const std::vector<ldocs::Doc>& docs = ldocs::For(games[sel].id);
    if (k < 0 || k >= int(docs.size())) return;
    doc_pick = k;
    ldocs::Open(docs[k], sans::Titled(games[sel].title));
  };
  auto open_scores = [&] {   // the selected game's, the others with scores beside it
    if (games.empty()) return;
    std::vector<std::pair<std::string, std::string>> tiles;
    for (const Game& g : games)
      if (g.kind != Kind::Link) tiles.push_back({g.id, sans::Titled(g.title)});
    lscores::Open(tiles, games[sel].id);
  };
  auto docs_here = [&] {
    return lview::GetLayout() == lview::Layout::List && !games.empty() && !ldocs::For(games[sel].id).empty();
  };
  uint64_t y_down = 0;   // when the pad's Y went down (0: it is up, or used)
  float stick_x = 0.f, stick_y = 0.f, trigger_l = 0.f, trigger_r = 0.f;
  // The list / grid: a direction held on the pad repeats (after 0.4 s, every 0.07 s)
  enum { kRepNone, kRepUp, kRepDown, kRepLeft, kRepRight };
  int repeat_dir = kRepNone;
  uint64_t repeat_at = 0;

  auto draw_starting = [&] {
    lview::DrawStarting(ren, starting_i, starting);
    SDL_RenderPresent(ren);
  };
  // Runs an 8-bit version in retro8.exe.
  auto start_version = [&](int i, const games8::Version& v) {
    starting_i = i;
    message.clear();
    if (FindImage(v, base).empty()) {
      message = std::string("put ") + v.files[0] + (kAndroid ? " in from the menu: Add game files" : " in the game folder");
      return;
    }
    settings::Save(std::string("ver_") + games[i].id, v.id);
    lview::SetEntries(ViewEntries(games, base));
    starting = std::string("STARTING ") + games[i].title + " - " + VersionLabel(games[i].versions, v) + "...";
    draw_starting();
    child = StartProgram(base / "retro8.exe", L"--game=" + Widen(v.id));
    Note("started retro8.exe --game=%s: %s\n", v.id, child ? "ok" : "failed");
    if (!child) {
      starting.clear();
      message = "could not start retro8.exe";
      return;
    }
    child_started = SDL_GetTicksNS();
    child_pushed = 0;
  };
  // Runs a program, in edition k if it has editions: Super Gridrunner (sgr.exe: ours, --from-launcher), Gridrunner++
  // (grpp\grpp_enhanced.exe: its saves in userdata\grpp, fullscreen until its own display setting is saved), the
  // Minotaur Project's iOS games (touchHLE).
  auto start_program = [&](int i, int k) {
    const Game& g = games[i];
    starting_i = i;
    message.clear();
    std::wstring args;
    std::string name = g.title;
    if (k >= 0 && k < int(g.editions.size())) {
      args = Widen(g.editions[k].args);
      if (g.editions.size() > 1) name += std::string(" - ") + g.editions[k].name;
    }
    // Ours take --from-launcher; Frogacuda's Gridrunner++ and touchHLE only their own arguments.
    const minotaur::Game* mino = minotaur::Find(g.id);
    const lstiles::Tile* lst = lstiles::Find(g.id);
    if (lst) {   // (the Lightsynth fold: its programs' own arguments; the volume in their folder's settings, Neon's on
                 // its command line - percent, 100 at most)
      args = Widen(lst->args);
      ShareVolume(base / "lightsynth" / "userdata");   // (psychedelia / colourspace / vlm / lightsynth.exe's)
      if (std::strcmp(g.id, "neon_rev") == 0 && lwin::UnderWine()) {   // (its d3d9.dll in Gridrunner Revolution: as its helper)
        const SteamHelper* rev = HelperFor("27810");
        std::string file;
        const wineprefix::State st = wineprefix::Prepare(rev->app, rev->exe, rev->wine_dlls, &file);
        Note("Neon Rev: Proton told ours first - %s %s\n", wineprefix::Name(st), file.c_str());
        SetEnvironmentVariableW(L"LLAMASOFT_WINE_SET", st == wineprefix::State::Failed ? nullptr : L"1");
      }
      if (std::strcmp(g.id, "neon") == 0)
        args += Widen(" --neon_audio_volume=" + std::to_string(int(std::lround(std::min(1.0, MasterVolume()) * 100))));
    }
    ttiles::Command tc;   // (the Tempest fold: each version's own program)
    const bool tempest = ttiles::IsTile(g.id);
    if (tempest) {
      std::string err;
      ttiles::Prepare(base, g.id, k >= 0 && k < int(g.editions.size()) ? g.editions[k].id : "", &tc, &err);
      args = tc.args;
      ShareVolume(base / "tempest" / "userdata");   // (their volume: as the Lightsynth programs')
    }
    const bool vr = std::strcmp(g.id, mrvr::kId) == 0;
    const bool ours = std::strcmp(g.id, "grpp") != 0 && !vr && !mino && !(lst && !lst->ours) && !(tempest && !tc.ours);
    if (mino) args = minotaur::Args(base, *mino);   // (touchHLE: the IPA, its options, ours; saves userdata\minotaur)
    if (std::strcmp(g.id, "grpp") == 0) {
      std::error_code ec;
      const fs::path saves = base / "userdata" / g.id;
      fs::create_directories(saves, ec);
      // (--quit-on-close, our patch: our menu's "Return to launcher" closes its window - it saves and quits at once,
      // no replay prompt we couldn't show)
      args += L" --default-fullscreen --quit-on-close --save-dir \"" + saves.wstring() + L"\"";
      if (kAndroid) args += L" --assets \"" + (base / "grpp" / "assets").wstring() + L"\"" + Widen(" --volume " + std::to_string(std::min(1.0, MasterVolume())));
    }
    if (const AtariGame* a = AtariFor(g.id)) {   // (saves: userdatatari, llamatron.exe's own layout)
      std::error_code aec;
      const fs::path saves = base / "userdata" / "atari";
      fs::create_directories(saves, aec);
      if (a->program && g.editions.empty()) args += Widen(std::string("--program=") + a->program);
      if (!a->program) {   // Defender 2000: d2k.exe, the cartridge first; its saves where llamatron.exe kept them
        args += L"\"" + (AtariDir(base) / a->file).wstring() + L"\" --userdata=\"" + (saves / "defender2000").wstring() + L"\"";
        fs::create_directories(saves / "defender2000", aec);
      } else {
        args += L" --userdata=\"" + saves.wstring() + L"\"";
      }
      args += VolumeArgs();
    }
    starting = "STARTING " + name + "...";
    draw_starting();
    std::error_code lec;
    fs::create_directories(base / "userdata" / "logs", lec);
    fs::path exe = tempest ? tc.exe : base / g.target;
    if (kAndroid && IsPcvm(g.id)) {   // (no Windows to run the programs themselves: src/pocketpc, our 386)
      exe = base / "pocketpc.exe";
      args = Widen(std::string(" --from-launcher --game=") + g.id);
    } else if (vr || IsPcvm(g.id)) {
      std::string err;
      exe = vr ? mrvr::Prepare(base, &err) : PreparePcvm(g, base, &err);
      if (exe.empty()) {
        Note("%s: %s\n", g.id, err.c_str());
        starting.clear();
        message = err;
        return;
      }
    }
    const vrrt::ForStart runtime(tempest && tc.headset);
    if (!runtime.Say().empty()) Note("VR runtime: %s\n", runtime.Say().c_str());
    txk_vr = tempest && tc.headset ? i : -1;
    txk_vr_k = k;
    if (txk_vr >= 0) txk_vr_log = ttiles::VrLogTime(base);
    child = StartProgram(exe, args, ours && !IsPcvm(g.id),
                         ours ? fs::path() : base / "userdata" / "logs" / (std::string(g.id) + ".log"));
    Note("started %s: %s\n", PathUtf8(exe.filename()).c_str(), child ? "ok" : "failed");
    if (!child) {
      starting.clear();
      message = std::string("could not start ") + g.target;
      return;
    }
    child_started = SDL_GetTicksNS();
    child_pushed = 0;
  };
  // The museum (src/museum_start.h; owner 2026-12-16: "let the launcher start the museum"): its games share our saves
  // (src/museum/exhibit.gd); what we set up when a game is first played is set up first (the Pocket PC games).
  // vr: in a headset (src/museum/vr.gd): the engine's own VR switched on, and the museum told.
  auto start_museum = [&](bool vr = false) {
    message.clear();
    if (!museum_files::Here()) { museum_files::Open(); return; }   // (Android: its files fetched first)
    const museum_start::Command mc = museum_start::Find(base);
    if (mc.exe.empty()) {
      Note("museum: not found beside %s\n", PathUtf8(base).c_str());
      message = "the museum isn't here";
      return;
    }
    for (const char* id : museum_start::kSetUp)
      for (const Game& g : games)
        if (std::strcmp(g.id, id) == 0) {
          std::string err;
          if (PreparePcvm(g, base, &err).empty()) Note("museum: %s not set up: %s\n", id, err.c_str());
        }
    starting = "STARTING THE MUSEUM...";
    draw_starting();
    std::error_code lec;
    fs::create_directories(base / "userdata" / "logs", lec);
    std::wstring args = vr ? L"--xr-mode on " + mc.args + L" -- --x=vr" : mc.args;
    if (const char* more = std::getenv("LAUNCHER_MUSEUM_ARGS")) args += L" " + Widen(more);
    // (the last visits' logs kept, .1 the newest: a crash's was written over by the next start - Jeff Minter's, 2026-12-24)
    const fs::path mlogs = base / "userdata" / "logs";
    for (int k = 5; k > 0; --k) {
      const fs::path was = mlogs / (k == 1 ? std::string("museum.log") : "museum." + std::to_string(k - 1) + ".log");
      if (fs::exists(was, lec)) fs::rename(was, mlogs / ("museum." + std::to_string(k) + ".log"), lec);
    }
    const vrrt::ForStart runtime(vr);
    if (vr) Note("VR runtime: %s\n", runtime.Say().c_str());
    child = StartProgram(mc.exe, args, false, mlogs / "museum.log");
    Note("started the museum (%s): %s\n", PathUtf8(mc.exe.filename()).c_str(), child ? "ok" : "failed");
    if (!child) {
      starting.clear();
      message = "could not start the museum";
      return;
    }
    museum_on = true;
    child_started = SDL_GetTicksNS();
    child_pushed = 0;
  };
  auto start_steam = [&](int i) {
    const Game& g = games[i];
    starting_i = i;
    message.clear();
    if (g.store) {
      const std::string url = std::string("steam://store/") + g.target;
      if (std::getenv("LAUNCHER_DRY_URL")) Note("would open %s\n", url.c_str());
      else message = SDL_OpenURL(url.c_str()) ? "opening the Steam store page..." : "could not open Steam";
      return;
    }
    if (!g.exe.empty()) {   // from elsewhere: its fixes next to it, then run it ourselves (watched as our own games)
      const SteamHelper* h = HelperFor(g.target);
      if (h && HaveHelpers(*h, base)) {
        const std::string err = PrepareHelpers(*h, base);
        if (!err.empty()) {
          message = err;
          return;
        }
        if (std::strcmp(g.target, "27810") == 0) WriteGrrevSettings();
        if (std::strcmp(g.target, "906110") == 0) WriteGr2018Settings();
        WriteStartChoice(g.target);
      }
      if (std::getenv("LAUNCHER_DRY_URL")) {   // tests: don't really start it
        Note("would run %s\n", PathUtf8(g.exe).c_str());
        return;
      }
      // Under Proton a helper DLL next to the program is used only when Wine is told so (WINEDLLOVERRIDES set here
      // never reached it: src/wine_prefix.h)
      if (h && lwin::UnderWine() && !wineprefix::PrepareOwn(h->exe, h->wine_dlls))
        Note("%s: Wine's setting not written\n", h->name);
      starting = std::string("STARTING ") + g.title + "...";
      draw_starting();
      fs::path exe = g.exe;
      std::error_code ec;
      if (std::strcmp(g.target, "688140") == 0 && lwin::UnderWine() &&
          _wcsicmp(exe.parent_path().filename().c_str(), L"Win10") == 0 &&
          fs::exists(exe.parent_path().parent_path() / "Win7-8" / exe.filename(), ec))
        exe = exe.parent_path().parent_path() / "Win7-8" / exe.filename();   // (Tempest 4000: its music plays there)
      child = StartProgram(exe, L"", false);
      Note("started %s (not Steam): %s\n", PathUtf8(g.exe).c_str(), child ? "ok" : "failed");
      if (!child) {
        starting.clear();
        message = "could not start " + PathUtf8(g.exe.filename());
        return;
      }
      child_started = SDL_GetTicksNS();
      child_pushed = 0;
      return;
    }
    // Run by Steam: a second launcher outside it starts the game, and we quit (lwin: THE LAUNCHER RUN BY STEAM)
    if (const std::string me_there = lwin::RunBySteam(); !me_there.empty() && g.steam_exe && !std::getenv("LAUNCHER_DRY_URL")) {
      starting = std::string("STARTING ") + g.title + "...";
      draw_starting();
      const std::string args = std::string("--steam-game=") + g.target + " --back-to=" + me_there;
      const bool ok = lwin::HandOver(std::wstring(args.begin(), args.end()) + again);
      Note("run by Steam: a second launcher starts the game: %s\n", ok ? "ok" : "failed - started from here");
      if (ok) {
        running = false;
        return;
      }
      starting.clear();
    }
    std::string wine_note;
    if (const SteamHelper* h = HelperFor(g.target); h && HaveHelpers(*h, base)) {   // its fixes next to it first
      const std::string err = PrepareHelpers(*h, base);
      if (!err.empty()) {
        message = err;
        return;
      }
      if (std::strcmp(g.target, "27810") == 0) WriteGrrevSettings();
      if (std::strcmp(g.target, "906110") == 0) WriteGr2018Settings();
      WriteStartChoice(g.target);
      if (lwin::UnderWine() && lwin::SteamLaunchOptions(h->app).find(h->needle) == std::string::npos) {
        std::string file;
        const wineprefix::State st = wineprefix::Prepare(h->app, h->exe, h->wine_dlls, &file);
        Note("%s: Proton told ours first - %s %s\n", h->name, wineprefix::Name(st), file.c_str());
        g_wine_failed[h->app] = st == wineprefix::State::Failed;
        if (st == wineprefix::State::NoPrefix || st == wineprefix::State::Busy) wine_note = " (its fixes: from the next start)";
        else if (st == wineprefix::State::Failed) wine_note = " (without its fixes: see its panel)";
      }
    }
    AllowSetForegroundWindow(ASFW_ANY);
    // (launch/<id>/0: the first of its starts, without Steam's "which one" question or its "Launching..." window.
    // Gridrunner 2018 as the player chose in Steam: DirectX 11 / OpenGL / VR)
    const bool plain = lwin::UnderWine() || std::strcmp(g.target, "906110") == 0;
    const std::string url = plain ? std::string("steam://rungameid/") + g.target : std::string("steam://launch/") + g.target + "/0";
    if (std::getenv("LAUNCHER_DRY_URL")) {
      Note("would open %s\n", url.c_str());
      return;   // (tests: nothing to wait for)
    } else if (!SDL_OpenURL(url.c_str())) {
      message = "could not open Steam";
      return;
    }
    if (g.steam_exe && !lwin::UnderWine()) {   // wait for its program underneath, as for our own games
      starting = std::string("STARTING ") + g.title + "...";
      draw_starting();
      steam_wait = g.steam_exe;
      steam_wait_start = SDL_GetTicksNS();
    } else {
      message = std::string("starting ") + g.title + " in Steam..." + wine_note;
      if (lwin::UnderWine() && g.steam_exe) {
        deck_exe = g.steam_exe;
        deck_start = SDL_GetTicksNS();
        deck_seen = false;
        deck_misses = 0;
        bg_ok = false;
      }
    }
  };

  // MORE LLAMASOFT's links (a shelf of their own): A opens the project's page
  auto open_link = [&](const Game& g) {
    std::string url = g.target;   // (a Link: its page)
    if (lwin::UnderWine()) url = "steam://openurl/" + url;
    if (std::getenv("LAUNCHER_DRY_URL")) Note("would open %s\n", url.c_str());
    else if (!SDL_OpenURL(url.c_str())) { message = "could not open " + url; return; }
    message = "opening the project page...";
  };

  // ---- Add to Steam (Y; keyboard S): this program as a non-Steam game, with its library art (steam_art\ next to it,
  // else the repo's art\steam - tools/steam_art.py). Steam keeps its shortcuts in memory and writes them back on
  // exit, so a new one is only written with Steam closed: it is closed (asked first: press Y again) and started
  // again. In Steam already (always on the Deck, which runs it from Steam): Y writes the art again. As the Tempest
  // Collection's launcher (steam_shortcut.cpp from there). ----
  wchar_t self_buf[MAX_PATH] = {};
  GetModuleFileNameW(nullptr, self_buf, MAX_PATH);
  const fs::path self_exe(self_buf);
  const fs::path steam_art = fs::exists(base / "steam_art") ? base / "steam_art" : base / ".." / "art" / "steam";
  steamsc::Shortcut shortcut;
  uint64_t steam_confirm_until = 0;   // "press Y again" (Steam is running and has to close)
  auto refresh_steam = [&] {
    shortcut = steamsc::Find(lwin::SteamRoots(), self_exe.filename().wstring());
    std::string hint;
    if (!shortcut.config.empty() && fs::exists(steam_art)) {
      if (shortcut.found) hint = "{Y}  STEAM ART";
      else if (!lwin::UnderWine()) hint = "{Y}  ADD TO STEAM";
    }
    (void)hint;   // (Add to Steam is in the Back menu now: no hint on the picker)
    lview::SetExtraHint("");
  };
  refresh_steam();
  auto steam_button = [&] {
    message.clear();
    if (shortcut.config.empty()) { message = "Steam not found"; return; }
    if (!fs::exists(steam_art)) { message = "no steam_art folder next to the launcher"; return; }
    if (shortcut.found) {   // in Steam already: the art only (Steam may run)
      const std::string err = steamsc::WriteArt(shortcut, steam_art);
      message = err.empty() ? "Steam art set - Steam shows it after a restart" : err;
      return;
    }
    if (lwin::UnderWine()) {   // the Deck: it runs from Steam, so it is in there under another name or account
      message = std::string("add ") + collection::kExe + " to Steam in desktop mode";
      return;
    }
    const fs::path steam_exe = lwin::SteamExePath();
    bool reopen = false;
    HANDLE running_steam = std::getenv("LAUNCHER_STEAM_NOT_RUNNING") ? nullptr : lwin::FindProcess(L"steam.exe");
    if (HANDLE h = running_steam) {   // Steam keeps the list in memory: it has to close first
      CloseHandle(h);
      const uint64_t now = SDL_GetTicksNS();
      if (now > steam_confirm_until) {
        steam_confirm_until = now + 6000000000ull;
        message = "Steam closes for a moment to add it - choose Add to Steam again ({Back})";
        return;
      }
      steam_confirm_until = 0;
      if (steam_exe.empty() || !lwin::RunDetached(steam_exe, L"-shutdown")) { message = "could not close Steam"; return; }
      const uint64_t t0 = SDL_GetTicksNS();
      bool closed = false;
      while (SDL_GetTicksNS() - t0 < 40000000000ull) {   // up to 40 s
        lview::DrawStarting(ren, -1, "CLOSING STEAM...");
        SDL_RenderPresent(ren);
        SDL_Event e;
        while (SDL_PollEvent(&e)) {}
        SDL_Delay(250);
        HANDLE s = lwin::FindProcess(L"steam.exe");
        if (!s) { closed = true; break; }
        CloseHandle(s);
      }
      if (!closed) { message = "Steam did not close - try again with Steam closed"; return; }
      SDL_Delay(1000);   // (its last writes)
      reopen = true;
    }
    // the icon = the exe (res/gridrunner.ico is in it): Steam's desktop shortcut (.url) copies it, and Windows shows no
    // icon for a .png there (steam_art\icon_256.png gave a blank one)
    std::string err = steamsc::Add(shortcut, collection::kName, self_exe, self_exe);
    if (err.empty()) err = steamsc::WriteArt(shortcut, steam_art);
    if (reopen && !steam_exe.empty()) lwin::RunDetached(steam_exe, L"");
    message = err.empty() ? std::string("added to Steam as ") + collection::kName : err;
    Note("steam: %s\n", message.c_str());
    refresh_steam();
  };

  if (steam_button_arg) {
    steam_button();
    std::fprintf(stderr, "steam button: %s\n", message.c_str());
  }

  int pending = -1, pending_version = -1;   // started once the start warp has played
  auto go = [&](int i, int version) {
    pending = i;
    pending_version = version;
    lview::StartWarp(i);
    lsound::Launch(games[i].id);
    NotePlayed(games[i].id);
    settings::Save("last_game", games[i].id);
  };
  auto move = [&](int d) {
    if (pending >= 0) return;
    const int was = sel;
    sel = std::clamp(sel + d, 0, int(games.size()) - 1);
    if (sel != was) lsound::Move(games[sel].id);
    message.clear();
  };
  // The list's Left / Right: to the first game of the previous / next heading (a year; by the sort: a letter ...).
  auto jump_year = [&](int d) {
    if (pending >= 0 || games.empty()) return;
    auto year = [&](int i) { return games[i].group; };
    int i = sel;
    if (d > 0) {
      while (i < int(games.size()) - 1 && year(i) == year(sel)) ++i;
    } else {
      if (i > 0 && year(i - 1) == year(sel)) {   // first of this year
        while (i > 0 && year(i - 1) == year(sel)) --i;
      } else if (i > 0) {   // already first: the previous year's first
        --i;
        while (i > 0 && year(i - 1) == year(sel - 1)) --i;
      }
    }
    move(i - sel);
  };
  // On a machine's shelf its games show that machine's version (chosen on the way there: LB / RB, the filter).
  auto preset_versions = [&](int m) {
    if (m < 0) return;
    for (const Game& g : MakeGames(base)) {
      if (g.kind != Kind::Versions || g.versions.empty()) continue;
      if (MachineOf(g.versions[LastChoice(g)]->system) == m) continue;
      for (const games8::Version* v : g.versions)
        if (MachineOf(v->system) == m) {
          settings::Save(std::string("ver_") + g.id, v->id);
          break;
        }
    }
  };
  // LB / RB: the previous / next shelf (round).
  auto step_shelf = [&](int d) {
    if (pending >= 0 || shelves.empty()) return;
    const int n = int(shelves.size());
    int k = shelf;
    for (int tries = 0; tries < n; ++tries) {   // (Favourites is skipped while empty)
      k = (k + d + n) % n;
      if (shelves[k].key != "fav" || !Favourites().empty()) break;
    }
    preset_versions(shelves[k].machine);
    settings::Save("shelf", shelves[k].key);
    sel = 0;
    games.clear();
    reload_games();
    if (!games.empty()) lsound::Move(games[sel].id);
    message.clear();
  };
  auto toggle_favourite = [&] {
    if (pending >= 0 || games.empty() || games[sel].kind == Kind::Link) return;
    const std::string id = games[sel].id;
    ToggleFavourite(id);
    message = IsFavourite(id) ? std::string(games[sel].title) + " - ADDED TO FAVOURITES"
                              : std::string(games[sel].title) + " - TAKEN OFF FAVOURITES";
    const std::string msg = message;
    reload_games();   // (on the Favourites shelf it goes)
    message = msg;
  };
  auto grid_down = [&](bool round = false) {
    const int cols = lview::GridColumns(), n = int(games.size());
    if (sel / cols < (n - 1) / cols) move(std::min(cols, n - 1 - sel));
    else if (round) move(sel % cols - sel);   // the last row: the top of its column
  };
  auto grid_up = [&](bool round = false) {
    const int cols = lview::GridColumns(), n = int(games.size());
    if (sel >= cols) move(-cols);
    else if (round) move(std::min((n - 1) / cols * cols + sel, n - 1) - sel);   // the top row: its column's foot
  };
  // One game on / back; at the ends a fresh press goes round to the other end.
  auto step_round = [&](int d) {
    const int n = int(games.size());
    if (n > 0) move((sel + d + n) % n - sel);
  };
  auto set_view = [&](lview::Layout l) {
    lview::SetLayout(l);
    settings::Save("view", l == lview::Layout::List ? "list" : l == lview::Layout::Mosaic ? "mosaic" : "grid");
  };
  // Up / Down on a game with several versions / editions: the next / previous one (round), remembered at once.
  auto cycle_version = [&](int d) {
    if (pending >= 0) return;
    const Game& g = games[sel];
    const int n = Choices(g);
    if (!g.status.empty() || n < 2) return;
    const int k = (LastChoice(g) + d + n) % n;
    g_version_test = -1;
    settings::Save(std::string("ver_") + g.id, ChoiceId(g, k));
    view_entries();
    lsound::Move(g.id);
    message.clear();
  };
  // Tempest 3000's disc offer (the Tempest fold): compress an .iso on starting it, then delete it (ttiles::DiscOffer)
  ttiles::DiscOffer disc_offer;
  int disc_game = -1;
  auto t3k_tile = [&] {
    for (int k = 0; k < int(games.size()); ++k)
      if (!std::strcmp(games[k].id, "t3k")) return k;
    return -1;
  };
  auto request_start = [&](int i) {
    if (pending >= 0) return;
    const Game& g = games[i];
    if (g.kind == Kind::Link) {   // MORE LLAMASOFT: its page
      open_link(g);
      return;
    }
    const bool steam_ok = g.kind == Kind::Steam && (g.status == "setup needed" || g.status == "helper missing");
    if (g.kind == Kind::NotYet || (!g.status.empty() && !g.store && !steam_ok)) {
      message = std::string(g.title) + ": " + g.status;
      return;
    }
    if (g.store) { start_steam(i); return; }
    if (ttiles::IsTile(g.id)) {   // (the Tempest fold: the chosen version's needs)
      std::vector<std::string> help;
      const std::string st = ttiles::Missing(base, g.id, g.editions.empty() ? "" : g.editions[LastChoice(g)].id, &help);
      if (!st.empty()) {
        message = std::string(g.title) + ": " + st;
        return;
      }
    }
    if (g.kind == Kind::Versions) {
      const games8::Version& v = *g.versions[LastChoice(g)];
      if (FindImage(v, base).empty()) {
        message = std::string("put ") + v.files[0] + (kAndroid ? " in from the menu: Add game files" : " in the game folder");
        return;
      }
    }
    if (const int k = LastChoice(g); k < int(g.missing.size()) && !g.missing[k].empty()) {
      message = "put " + g.missing[k] + " in the game folder";
      return;
    }
    if (!std::strcmp(g.id, "t3k") && disc_offer.Begin(base, true)) {   // its questions first; it starts after
      disc_game = i;
      return;
    }
    go(i, LastChoice(g));
  };

  // ---- the updates (src/update): a note when there is a newer version, its question, the download ----
  museum_files::Look(PathUtf8(base), releases);
  update::Updater updater;
  using Up = update::Updater::State;
  const bool can_update = !releases.empty() && !update::Installed(top).empty();
  Up up_was = Up::Idle;
  bool up_ask = false, up_by_hand = false, up_menu_old = false;
  uint64_t up_note_until = 0;
  if (undone) message = "THE NEW VERSION DID NOT START: THE ONE BEFORE IS BACK";
  else if (can_update && settings::Str("look_for_updates", "1") != "0") updater.Check(top, releases);
  auto up_offered = [&] { const Up s = updater.state(); return s == Up::Offer || s == Up::Elsewhere || s == Up::Failed; };
  auto up_prompt = [&](std::string* title, std::vector<std::string>* lines, std::string* buttons, float* progress) {
    char m[96];
    *title = "Version " + updater.version() + " is out";
    switch (updater.state()) {
      case Up::Elsewhere:
        *lines = {"This one has to be downloaded by hand.", "Your saves and settings carry over: README.txt says how."};
        *buttons = "A  OPEN ITS PAGE          B  NOT NOW";
        break;
      case Up::Getting: case Up::Ready:
        *title = "Getting version " + updater.version();
        std::snprintf(m, sizeof(m), "%.0f of %.0f MB", updater.got() / 1e6, std::max(1.0, updater.size() / 1e6));
        if (!kAndroid) *lines = {m, "The launcher starts again when it is done."};
        else if (updater.state() == Up::Getting) *lines = {m, "Android asks before it installs it. Then open Llamasoft Museum again."};
        else *lines = {"Android installs it now: say yes when it asks.", "Then open Llamasoft Museum again. Your saves and settings stay."};
        *progress = updater.size() ? float(double(updater.got()) / double(updater.size())) : 0.f;
        *buttons = "B  STOP";
        break;
      case Up::Failed:
        *title = "The update did not work";
        lines->push_back(updater.error());
        if (std::string& e = lines->back(); !e.empty() && e[0] >= 'a' && e[0] <= 'z') e[0] = char(e[0] - 32);
        lines->push_back("Nothing has changed. What was downloaded is kept for the next try.");
        *buttons = "A  TRY AGAIN          B  NOT NOW";
        break;
      default: {
        const std::string hint = updater.hint();
        for (const std::string& n : updater.notes()) if (lines->size() < (hint.empty() ? 5 : 4)) lines->push_back(n);
        std::snprintf(m, sizeof(m), "%.0f MB to download. Your saves and settings stay as they are.", std::max(1.0, updater.size() / 1e6));
        lines->push_back(m);
        if (!hint.empty()) lines->push_back(hint);
        *buttons = "A  UPDATE NOW          B  NOT NOW";
        }
    }
  };
  auto up_answer = [&](bool yes) {
    const Up s = updater.state();
    if (s == Up::Getting) { if (!yes) updater.Cancel(), up_ask = false; return; }
    if (s == Up::Ready) { if (kAndroid && !yes) updater.Cancel(), up_ask = false; return; }   // (Android's installer was left open)
    if (!yes) { up_ask = false; return; }
    if (s == Up::Elsewhere) { SDL_OpenURL((releases + "/latest").c_str()); up_ask = false; return; }
    updater.Fetch();
  };

  // ---- the settings menu (Back / Esc) ----
  auto install_launcher_menu = [&] {
    menu::SetAccent(90 / 255.f, 1.f, 120 / 255.f);
    menu::SetPausedNote(false);
    menu::Page p;
    p.Button("Resume", menu::kClose, true);
    if (up_offered()) p.Button("Update to version " + updater.version(), kUpdate, true);
    p.Button("High scores", kHighScores, true);
    p.Button("Walk the museum", kMuseum, true)->when = [&] { return !museum_start::Find(base).exe.empty(); };
    p.Button("Walk the museum in VR (experimental)", kMuseumVr, true)->when = [&] { return !kAndroid && !museum_start::Find(base).exe.empty(); };
    p.Header("SOUND");
    p.Choice("Master volume (every game)", "master_volume",
             {"0", "0.1", "0.2", "0.3", "0.4", "0.5", "0.6", "0.7", "0.8", "0.9", "1", "1.1", "1.2", "1.3", "1.4", "1.5"},
             {"Off", "10%", "20%", "30%", "40%", "50%", "60%", "70%", "80%", "90%", "100%", "110%", "120%", "130%",
              "140%", "150%"})->def_value = "1";
    p.Choice("Even out the games' loudness", "even_loudness", {"1", "0"}, {"On", "Off"});
    p.Choice("Launcher sounds", "sting_volume", {"0", "0.25", "0.5", "0.75", "1"}, {"Off", "25%", "50%", "75%", "Full"})
        ->def_value = "1";
    if (kAndroid) {
      p.Header("CONTROLS (A CONTROLLER IS ADVISED)");
      p.Choice("Touch controls in the games", "touch_controls", {"auto", "on", "off"},
               {"When no controller is connected", "Always", "Off"});
      p.Choice("How plainly they are drawn", "touch_strength", {"0.25", "0.5", "0.75", "1"}, {"Faint", "Normal", "Clear", "Strong"})
          ->def_value = "0.5";
    }
    p.Header("LAUNCHER");
    if (!kAndroid) p.Button("Fullscreen", menu::kToggleFullscreen);
    p.Choice("View ({LT} / {RT})", "view", {"grid", "mosaic", "list"}, {"Grid", "Mosaic", "List"});
    // Add to Steam (was Y; owner 2026-12-14: used once, so here): this program as a non-Steam game, or its art again
    if (!shortcut.config.empty() && fs::exists(steam_art) && (shortcut.found || !lwin::UnderWine()))
      p.Button(shortcut.found ? "Steam library art again" : "Add the collection to Steam", kAddToSteam, true);
    p.Button("Compress the Tempest 3000 disc", kCompressT3k, true)->when = [&] { return disc_offer.CanCompress(base); };
    p.Choice("Background motion", "motion", {"full", "reduced", "still"}, {"Full", "Reduced", "Still"});
    p.Choice("Hide games that can't start here", "hide_missing", {"0", "1"}, {"Off", "On"});
    if (can_update) {
      p.Choice("Look for updates at the start", "look_for_updates", {"1", "0"}, {"On", "Off"});
      p.Button("Look for updates now (this is version " + update::Installed(top) + ")", kLookForUpdate);
    }
    p.Header("GAME FILES");   // (the one folder: src/gamefiles.h)
    if (kAndroid) p.Button("Add game files or music (pick them, or a zip)", kPickGameFiles, true);
    p.Button("Look through the game files folder now", kSortGameFiles, true);
    if (!kAndroid) p.Button("Choose the game files folder", kPickGameFiles, true);
    p.Button("  Use \"Game Files\" beside the launcher again", kDefaultGameFiles, true)->when = [] {
      return !settings::Str("game_files", "").empty();
    };
    if (kAndroid) minotaur::AddCommonSettings(p);
    if (!kAndroid) {   // (the older collections were Windows programs)
      p.Header("SAVES FROM AN OLDER COLLECTION");   // (src/save_import.h)
      old_found = save_import::Find(base);
      if (old_found.size() > 6) old_found.resize(6);
      for (int k = 0; k < int(old_found.size()); ++k)
        p.Button("Bring " + save_import::Name(old_found[k]) + "'s saves", kOldSaves + k, true);
      p.Button(old_found.empty() ? "Choose its folder (Tempest, Gridrunner, Llamasoft on the Atari)" : "Choose another folder", kPickOldSaves, true);
    }
    if (!kAndroid) {   // (Steam's games, and the iOS games' settings)
      p.Header("POLYBIUS, MOOSE LIFE - ON THEIR NEXT START");
      p.Choice("Polybius starts in", "polybius_start", {"normal", "vr"}, {"Normal", "VR mode (a headset)"});
      p.Choice("Moose Life starts in", "moose_start", {"normal", "vr"}, {"Normal", "VR mode (a headset)"});
      AddGr2018Settings(p);   // (the Gridrunner Collection's sections: its Steam games' helper settings)
      AddGrrevSettings(p);
      AddT4kSettings(p);
      p.Header("AKKA ARRH, I, ROBOT");   // (src/introskip: written to introskip.txt beside them before each start)
      p.Choice("Warnings and logos at the start", "skip_intros", {"on", "off"}, {"Run through fast", "As they are"});
      minotaur::AddCommonSettings(p);
      p.Header("GAMES FROM OUTSIDE STEAM");   // (another store, a backup: the launcher runs the program itself)
      for (int k = 0; k < int(std::size(kSteamHelpers)); ++k) {
        const SteamHelper& h = kSteamHelpers[k];
        p.Button(std::string("Choose ") + h.name + "'s .exe", kPickOwn + k, true);
        const std::string key = h.own_key;
        p.Button(std::string("  Use Steam's ") + h.name + " again", kSteamAgain + k)->when = [key] {
          return !settings::Str(key, "").empty();
        };
      }
    }
    p.Header("");
    p.Button("Credits", kCredits, true);
    p.Button("Quit the collection", menu::kQuit, true);
    menu::SetPage(std::string(collection::kNameUpper) + " - SETTINGS", std::move(p));
  };
  install_launcher_menu();
  // ---- the high scores' page: the name that goes with them, and sharing them (X in the panel) ----
  auto open_scores_page = [&] {
    menu::SetAccent(236 / 255.f, 140 / 255.f, 74 / 255.f);
    menu::SetPausedNote(false);
    menu::Page p;
    p.Button("Done", menu::kClose, true);
    p.Button("High scores", kHighScores, true);
    p.Header("YOUR SCORES");
    p.Text("Your name", "player_name", "", 16, kNameSaved);
    if (online::Ready()) {
      p.Choice("Share my best scores online", "online_scores", {"0", "1"}, {"Off", "On"});
      p.Button("Delete my online scores", kForgetScores);
    }
    menu::SetPage(std::string(collection::kNameUpper) + " - HIGH SCORES", std::move(p));
    menu::Open(true);
    scores_page = true;
  };
  // ---- the filter and sort overlay (Start; owner 2026-12-14): shelf, series, decade, the order, the view ----
  bool filter_open = false;
  enum { kClearFilter = menu::kGameAction + 60 };
  auto install_filter_menu = [&] {
    menu::SetAccent(1.f, 190 / 255.f, 60 / 255.f);
    menu::SetPausedNote(false);
    menu::Page p;
    p.Button("Done ({Start})", menu::kClose, true);
    p.Header("SHOW");
    {
      std::vector<std::string> v, n;
      for (const Shelf& s : shelves)
        if (s.key != "fav" || !Favourites().empty()) v.push_back(s.key), n.push_back(s.name);
      p.Choice("Shelf ({LB} / {RB})", "shelf", v, n);
    }
    {   // the series and decades the catalogue has
      std::vector<std::string> v{""}, n{"Any"};
      unsigned have = 0;
      int lo = 9999, hi = 0;
      for (const catalogue::Entry& c : catalogue::All()) {
        have |= c.series;
        for (const catalogue::Release& r : c.releases)
          if (r.date.year) lo = std::min(lo, int(r.date.year)), hi = std::max(hi, int(r.date.year));
      }
      for (int b = 0; b < catalogue::kSeriesCount; ++b)
        if (have >> b & 1u) v.push_back(std::to_string(b)), n.push_back(catalogue::SeriesName(b));
      p.Choice("Series", "filter_series", v, n);
      v = {""}, n = {"Any"};
      for (int d = lo / 10 * 10; d <= hi; d += 10) v.push_back(std::to_string(d)), n.push_back(std::to_string(d) + "s");
      p.Choice("Decade", "filter_decade", v, n);
    }
    p.Choice("Hide games that can't start here", "hide_missing", {"0", "1"}, {"Off", "On"});
    p.Header("ORDER");
    p.Choice("Sort by", "sort", {std::begin(kSorts), std::end(kSorts)}, {std::begin(kSortNames), std::end(kSortNames)});
    p.Choice("View ({LT} / {RT})", "view", {"grid", "mosaic", "list"}, {"Grid", "Mosaic", "List"});
    p.Header("");
    p.Button("Clear the filter and sort", kClearFilter);
    menu::SetPage("FILTER AND SORT - {START} CLOSES", std::move(p));
  };
  auto open_filter = [&] {
    install_filter_menu();
    menu::SetRightSide(true);   // (owner 2026-12-14: the filter comes out from the right)
    menu::Open(true);
    filter_open = true;
  };
  // A hosted game's menu (Game::host_menu: Gridrunner iOS, Gridrunner 2018), over its frozen picture.
  enum { kGameRestart = menu::kGameAction, kGameBack };
  auto install_game_menu = [&](const Game& g) {
    menu::SetPausedNote(true);
    menu::Page p;
    p.Button("Resume", menu::kClose, true);
    if (const minotaur::Game* m = minotaur::Find(g.id)) {   // (touchHLE --launcher-menu: Back is ours; F7 is the game's)
      menu::SetAccent(1.f, 170 / 255.f, 60 / 255.f);
      p.Button("The game's {Back} (pause: exit - title: quit)", kGameBack, true);
      p.Button("Restart the game (applies the settings)", kGameRestart, true);
      minotaur::AddSettings(p, *m);
      p.Header("");
      p.Button("Return to launcher", menu::kQuit, true);
      menu::SetPage(std::string(g.title) + " - MINOTAUR PROJECT", std::move(p));
      return;
    }
    {   // Gridrunner 2018, Revolution, Gridrunner++, Deflex, Hover Bovver 2: a way out (their own options)
      if (std::strcmp(g.id, "grrev") == 0) {   // (their launcher colours)
        menu::SetAccent(80 / 255.f, 200 / 255.f, 1.f);
        AddGrrevSettings(p);   // (applied when it resumes: the helper reads its file again)
      }
      else if (std::strcmp(g.id, "grpp") == 0) menu::SetAccent(1.f, 90 / 255.f, 170 / 255.f);
      else if (std::strcmp(g.id, mrvr::kId) == 0) {   // (applied on Resume: the helper reads its file again)
        menu::SetAccent(120 / 255.f, 1.f, 60 / 255.f);
        mrvr::AddSettings(p);
      }
      else if (IsPcvm(g.id)) {   // (applied on Resume: pcvm reads pcvm.txt again when its window is back in front)
        if (std::strcmp(g.id, "deflex") == 0) menu::SetAccent(1.f, 60 / 255.f, 170 / 255.f);
        else menu::SetAccent(120 / 255.f, 230 / 255.f, 90 / 255.f);
        AddPcvmSettings(p);
      }
      else menu::SetAccent(1.f, 80 / 255.f, 80 / 255.f);
      p.Header("");
      p.Button("Return to launcher", menu::kQuit, true);
      menu::SetPage(std::string(g.title) + (std::strcmp(g.id, "gr2018") == 0 ? " - MINOTAUR ARCADE" : ""), std::move(p));
      return;
    }
  };
  auto apply_settings = [&] {
    lsound::SetVolume(float(settings::Num("sting_volume", 1) * settings::Num("master_volume", 1)));
    {
      const std::string v = settings::Str("view", "mosaic");   // (a saved "strip" - the view that went: the mosaic)
      lview::SetLayout(v == "list" ? lview::Layout::List : v == "grid" ? lview::Layout::Grid : lview::Layout::Mosaic);
    }
    const std::string m = settings::Str("motion", "full");
    lview::SetMotion(m == "still" ? 0.f : m == "reduced" ? 0.35f : 1.f);
    if (const std::string now = filter_now(); now != filter_sig) {   // (the shelf, filter, sort or hide changed)
      if (now.substr(0, now.find('|')) != filter_sig.substr(0, filter_sig.find('|')))   // another shelf: its versions
        for (const Shelf& s : shelves)
          if (s.key == settings::Str("shelf", "all")) preset_versions(s.machine);
      reload_games();
    }
  };
  auto toggle_fullscreen = [&] {
    const bool on = !(SDL_GetWindowFlags(win) & SDL_WINDOW_FULLSCREEN);
    SDL_SetWindowFullscreen(win, on);
    settings::Save("fullscreen", on ? "1" : "0");
  };
  if (menu_test == 3) open_filter();
  else if (menu_test) install_launcher_menu(), menu::Open(menu_test == 2);
  if (autostart == "museum") start_museum();
  if (autostart == "museum-vr") start_museum(true);
  if (!autostart.empty()) {
    for (int i = 0; i < int(games.size()); ++i) {
      for (const auto* v : games[i].versions)
        if (autostart == v->id) start_version(i, *v);
      for (int k = 0; k < int(games[i].editions.size()); ++k)   // a program's edition: <game>/<edition>
        if (autostart == std::string(games[i].id) + "/" + games[i].editions[k].id) start_program(i, k);
      if (games[i].kind == Kind::Program && games[i].editions.empty() && autostart == games[i].id) start_program(i, -1);
      if (games[i].kind == Kind::Steam && autostart == games[i].id) start_steam(i);   // (its helpers first)
    }
  }

  HWND me = static_cast<HWND>(
      SDL_GetPointerProperty(SDL_GetWindowProperties(win), SDL_PROP_WINDOW_WIN32_HWND_POINTER, nullptr));
  uint64_t reclaim_until = 0, reclaim_last = 0, front_since = 0;
  uint64_t reclaim_hold = 1500000000ull;   // (the front held this long: ours)
  auto reclaim_front = [&] {
    reclaim_until = SDL_GetTicksNS() + 6000000000ull;
    reclaim_last = front_since = 0;
  };
  // Back from a game: the pad is ignored until every button is let go (+ 0.3 s) - a press that ended the game (its
  // menu's "Return to launcher") or one made while it was closing would start it again here (owner's test).
  bool wait_release = false;
  uint64_t shown_ns = 0;   // (how long the last picture took to be shown: the log)
  auto back_from_game = [&] {
    starting.clear();
    SDL_ShowWindow(win);   // (unmapped on the Deck while a game ran after its menu)
    reload_games();
    SDL_RaiseWindow(win);
    lwin::ForceForeground(me);
    reclaim_front();
    ignore_until = SDL_GetTicksNS() + 400000000ull;
    wait_release = true;
  };
  auto any_button_held = [] {
    int n = 0;
    SDL_JoystickID* ids = SDL_GetGamepads(&n);
    bool held = false;
    for (int k = 0; k < n && !held; ++k)
      if (SDL_Gamepad* p = SDL_GetGamepadFromID(ids[k]))
        for (int b = 0; b < SDL_GAMEPAD_BUTTON_COUNT && !held; ++b) held = SDL_GetGamepadButton(p, SDL_GamepadButton(b));
    SDL_free(ids);
    return held;
  };

  // ---- a hosted game's menu (Game::host_menu) ----
  bool game_menu = false, back_pressed = false, game_menu_tested = false, hotkey_on = false;
  SDL_JoystickID menu_pad = 0;   // the controller Back came from: the menu reads it (0: the first)
  HWND game_hwnd = nullptr;       // the game's window when its menu opened (FindGameWindow)
  int game_menu_frames = 0, game_restart = -1;
  uint64_t game_closing_until = 0;
  SDL_Texture* game_menu_tex = nullptr;
  SDL_SetWindowsMessageHook(MessageHook, nullptr);
  auto set_hotkey = [&](bool on) {   // Esc: ours while the hosted game runs (not while our menu is up)
    if (on == hotkey_on) return;
    if (on) hotkey_on = RegisterHotKey(me, kEscHotkey, MOD_NOREPEAT, VK_ESCAPE) != 0;
    else UnregisterHotKey(me, kEscHotkey), hotkey_on = false;
  };
  // Freezes the game (every thread: no frames, no sound), keeps its picture, and brings our window up with its menu.
  auto open_game_menu = [&](const Game& g) {
    game_hwnd = lwin::FindGameWindow(GetProcessId(child));
    const HWND gw = game_hwnd;
    {
      wchar_t cls[64] = {};
      RECT r{};
      if (gw) GetClassNameW(gw, cls, 64), GetWindowRect(gw, &r);
      char c8[64] = {};
      for (int k = 0; k < 63 && cls[k]; ++k) c8[k] = char(cls[k] < 128 ? cls[k] : '?');
      Note("its window: %s %ldx%ld at %ld,%ld%s\n", gw ? c8 : "(none)", r.right - r.left, r.bottom - r.top, r.left,
           r.top, gw && GetForegroundWindow() == gw ? " (in front)" : "");
    }
    std::vector<uint32_t> px;
    int pw = 0, ph = 0;
    bool lit = false;   // (a capture that's all black - a GL window under Wine - is no picture)
    if (gw && lwin::CaptureWindow(gw, &px, &pw, &ph))
      for (size_t k = 0; k < px.size() && !lit; k += 97) lit = (px[k] & 0xFFFFFF) != 0;
    if (!lit) Note("no picture of the game\n");
    if (lit) {
      game_menu_tex = SDL_CreateTexture(ren, SDL_PIXELFORMAT_XRGB8888, SDL_TEXTUREACCESS_STATIC, pw, ph);
      if (game_menu_tex) {
        SDL_UpdateTexture(game_menu_tex, nullptr, px.data(), pw * 4);
        SDL_SetTextureScaleMode(game_menu_tex, SDL_SCALEMODE_LINEAR);
      }
    }
    // Our window to the front BEFORE the game is frozen: taking the front sends the game's window activation messages
    // (synchronously - ForceForeground even joins its input queue), which a frozen thread never answers: the
    // launcher hung there (owner's test, 2026-12-01). So: the front first, waited for, then the freeze.
    // Under Proton on the Deck, gamescope shows the app's most recently MAPPED window and ignores raises (owner's
    // test: the menu worked, unseen, under the game): our window is unmapped and mapped again - the newest.
    if (lwin::UnderWine()) {
      SDL_HideWindow(win);
      SDL_ShowWindow(win);
      Note("our window mapped again (gamescope shows the newest)\n");
    }
    SDL_RaiseWindow(win);
    lwin::ForceForeground(me);
    for (uint64_t until = SDL_GetTicksNS() + (lwin::UnderWine() ? 0ull : 500000000ull);
         GetForegroundWindow() != me && SDL_GetTicksNS() < until;) {
      SDL_PumpEvents();
      SDL_Delay(5);
    }
    if (GetForegroundWindow() != me && !lwin::UnderWine()) Note("didn't get the front before pausing the game\n");
    // A game in exclusive fullscreen (Gridrunner 2018: the GL beta's "Start FullScreen") keeps the display until it
    // has handled losing the front - it minimises and gives the desktop mode back. Frozen before that, its picture
    // stayed over our menu (owner's test: "the picture would pause but no menu"). So: a hosted Steam game filling the
    // screen (Gridrunner 2018, Revolution) is waited for to minimise.
    // (Revolution with its helper is a borderless window: it never minimises - no wait. Without it: exclusive.)
    const SteamHelper* sh = g.kind == Kind::Steam ? HelperFor(g.target) : nullptr;
    const bool exclusive =
        std::strcmp(g.id, "gr2018") == 0 || (std::strcmp(g.id, "grrev") == 0 && !(sh && HaveHelpers(*sh, base)));
    if (exclusive && gw && lwin::CoversMonitor(gw)) {
      const uint64_t t0 = SDL_GetTicksNS();
      while (!IsIconic(gw) && SDL_GetTicksNS() - t0 < 1500000000ull) {
        SDL_PumpEvents();
        SDL_Delay(10);
      }
      Note("the game %s after %.2f s\n", IsIconic(gw) ? "minimised" : "did not minimise",
                   (SDL_GetTicksNS() - t0) / 1e9);
    }
    if (!lwin::SuspendProcess(child)) Note("couldn't pause the game\n");
    set_hotkey(false);
    install_game_menu(g);
    menu::Open();
    game_menu = true;
    game_menu_frames = 0;
    Note("%s's menu opened\n", g.id);
  };
  // 0 resume, 1 restart (closed, then started again with the settings now), 2 return to the launcher. Closing is the
  // game's window closed (touchHLE quits as iOS would: applicationWillTerminate - it saves), ended after 5 s if not.
  auto close_game_menu = [&](int how) {
    menu::Close();
    if (starting_i >= 0 && starting_i < int(games.size()) && std::strcmp(games[starting_i].id, "grrev") == 0)
      WriteGrrevSettings();
    if (starting_i >= 0 && starting_i < int(games.size()) && IsPcvm(games[starting_i].id))
      WritePcvmSettings(games[starting_i], base);
    if (starting_i >= 0 && starting_i < int(games.size()) && std::strcmp(games[starting_i].id, mrvr::kId) == 0)
      mrvr::WriteSettings(base);
    install_launcher_menu();
    game_menu = false;
    if (game_menu_tex) SDL_DestroyTexture(game_menu_tex), game_menu_tex = nullptr;
    if (how == 0)   // the button that chose Resume let go first (else the game sees it pressed: a touch)
      for (uint64_t until = SDL_GetTicksNS() + 500000000ull; SDL_GetTicksNS() < until;) {
        SDL_UpdateGamepads();
        SDL_Gamepad* p = menu_pad ? SDL_GetGamepadFromID(menu_pad) : nullptr;
        if (!p) p = FirstPad();
        bool held = false;
        for (int b = 0; p && b < SDL_GAMEPAD_BUTTON_COUNT; ++b) held |= SDL_GetGamepadButton(p, SDL_GamepadButton(b));
        if (!held) break;
        SDL_Delay(5);
      }
    lwin::ResumeProcess(child);
    const HWND gw = game_hwnd && IsWindow(game_hwnd) ? game_hwnd : lwin::FindProcessWindow(GetProcessId(child));
    if (how == 0) {
      // (the Deck: our window unmapped, so gamescope shows the game's again; mapped back when the game ends)
      if (lwin::UnderWine()) SDL_HideWindow(win), Note("our window unmapped: the game shown\n");
      AllowSetForegroundWindow(GetProcessId(child));
      if (gw && IsIconic(gw)) ShowWindow(gw, SW_RESTORE);   // (a fullscreen game minimised when it lost the front)
      if (gw) SetForegroundWindow(gw);
      child_started = SDL_GetTicksNS(), child_pushed = 0;   // (pushed to the front again, as at its start)
      back_pressed = g_hotkey = false;
      return;
    }
    game_restart = how == 1 ? starting_i : -1;
    starting = how == 1 ? "RESTARTING " + std::string(games[starting_i].title) + "..." : "RETURNING TO THE LAUNCHER...";
    if (gw && std::strcmp(games[starting_i].id, mrvr::kId) == 0)
      PostMessageW(gw, WM_CHAR, 'q', 0);   // (Minotaur Rescue VR quits on Q: its sound and Direct3D freed first)
    if (gw) PostMessageW(gw, WM_CLOSE, 0, 0);
    game_closing_until = SDL_GetTicksNS() + 5000000000ull;
    Note("closing the game (%s)\n", how == 1 ? "restart" : "back to the launcher");
  };
  if (!back_to.empty()) {   // the second launcher, outside Steam: its one game
    const bool free = lwin::SteamLetsGo(after, 8);
    Note("outside Steam for one game (%s): Steam %s\n", steam_game.c_str(), free ? "has let us go" : "still counts a game as running");
    message = "the game was not found";
    for (int i = 0; i < int(games.size()); ++i)
      if (games[i].kind == Kind::Steam && steam_game == games[i].target) {
        start_steam(i);
        break;
      }
  } else if (const std::string back = settings::Str("steam_return", ""); !back.empty()) {   // back from it, by Steam
    settings::Save("steam_return", "");
    if (back != "-") message = back;
    reclaim_front(), reclaim_hold = 4000000000ull;   // (Steam's own window comes up as the game and the second one quit)
    wait_release = true;
  }
  while (running) {
    if (!back_to.empty() && !child && !steam_wait) {   // the second launcher: the game is over - back into Steam
      starting = "RETURNING TO THE LAUNCHER...";
      draw_starting();
      lwin::SteamLetsGo(0, 8);
      settings::Save("steam_return", message.empty() ? "-" : message);
      const bool ok = lwin::BackThroughSteam(back_to);
      Note("back through Steam: %s\n", ok ? "ok" : "failed - going on here");
      if (ok) break;
      settings::Save("steam_return", "");   // (Steam is gone: an ordinary launcher from here)
      back_to.clear();
      starting.clear();
      SDL_InitSubSystem(SDL_INIT_GAMEPAD);
      reclaim_front();
    }
    if (reclaim_until && !child && !steam_wait) {   // after a game: take the front back for a few seconds
      const uint64_t now = SDL_GetTicksNS();
      if (now > reclaim_until) {
        reclaim_until = 0;
      } else if (GetForegroundWindow() == me) {
        if (!front_since) front_since = now;
        else if (now - front_since > reclaim_hold) reclaim_until = 0, reclaim_hold = 1500000000ull;
      } else if (now - reclaim_last > 250000000ull) {
        front_since = 0;
        reclaim_last = now;
        SDL_RaiseWindow(win);
        lwin::ForceForeground(me);
      }
    }
    if (steam_wait && !child) {   // Steam is starting a game: wait for its program (60 s; Esc gives up)
      SDL_Delay(100);
      bool give_up = SDL_GetTicksNS() - steam_wait_start > 60000000000ull;
      SDL_Event e;
      while (SDL_PollEvent(&e)) {
        if (e.type == SDL_EVENT_GAMEPAD_ADDED) SDL_OpenGamepad(e.gdevice.which);
        if (e.type == SDL_EVENT_KEY_DOWN && e.key.scancode == SDL_SCANCODE_ESCAPE) give_up = true;
      }
      if (HANDLE h = lwin::FindProcess(steam_wait)) {
        Note("Steam started it - process %lu\n", GetProcessId(h));
        child = h;
        child_started = SDL_GetTicksNS();
        child_pushed = 0;
        steam_wait = nullptr;
      } else if (give_up) {
        steam_wait = nullptr;
        starting.clear();
        message = "the game did not start (Steam)";
      } else {
        draw_starting();
      }
      continue;
    }
    if (child && game_menu) {   // our menu over the hosted game, frozen (its last picture behind, dimmed)
      SDL_Event e;
      while (SDL_PollEvent(&e)) {
        if (menu::IsOpen() && menu::HandleEvent(e)) continue;   // (a text entry's typing)
        if (e.type == SDL_EVENT_GAMEPAD_ADDED) SDL_OpenGamepad(e.gdevice.which);
      }
      const uint64_t now = SDL_GetTicksNS();
      SDL_Gamepad* mp = menu_pad ? SDL_GetGamepadFromID(menu_pad) : nullptr;
      int act = menu::Update(menu::ReadNav(mp ? mp : FirstPad(), SDL_GetKeyboardState(nullptr)), now);
      ++game_menu_frames;
      int ow = 0, oh = 0;
      SDL_GetRenderOutputSize(ren, &ow, &oh);
      SDL_SetRenderDrawColor(ren, 0, 0, 0, 255);
      SDL_RenderClear(ren);
      if (game_menu_tex) {
        float tw = 0, th = 0;
        SDL_GetTextureSize(game_menu_tex, &tw, &th);
        const float k = std::min(ow / tw, oh / th);
        const SDL_FRect dst{(ow - tw * k) / 2, (oh - th * k) / 2, tw * k, th * k};
        SDL_RenderTexture(ren, game_menu_tex, nullptr, &dst);
        SDL_SetRenderDrawBlendMode(ren, SDL_BLENDMODE_BLEND);
        SDL_SetRenderDrawColor(ren, 0, 0, 0, 150);   // dimmed: paused
        SDL_RenderFillRect(ren, nullptr);
      }
      if (starting_i >= 0 && starting_i < int(games.size()) && minotaur::Find(games[starting_i].id))
        minotaur::DrawPhoneCode(ren, float(ow), float(oh));   // (Phone as touchscreen on: its code beside the menu)
      if (menu::Shown()) menu::Draw(ren, ow, oh);
      menu::DrawToast(ren, ow, oh, now);
      if (!shot.empty() && game_menu_at >= 0 && game_menu_frames == 60) {   // (tests: the menu, then leave)
        if (SDL_Surface* img = SDL_RenderReadPixels(ren, nullptr)) {
          SDL_SaveBMP(img, shot.c_str());
          SDL_DestroySurface(img);
        }
        const char* how = std::getenv("LAUNCHER_GAME_MENU_ACTION");   // resume / restart (else return)
        act = how && std::strcmp(how, "resume") == 0    ? int(menu::kClose)
              : how && std::strcmp(how, "restart") == 0 ? int(kGameRestart)
                                                        : int(menu::kQuit);
        game_menu_at = -1;   // (once)
      }
      SDL_RenderPresent(ren);
      if (act == menu::kQuit) close_game_menu(2);
      else if (act == kGameRestart) close_game_menu(1);
      else if (act == kGameBack) {   // resumed, then the game's own Back (F7: our touchHLE patch's --launcher-menu)
        const HWND gw = game_hwnd;
        close_game_menu(0);
        if (gw) {
          PostMessageW(gw, WM_KEYDOWN, VK_F7, LPARAM(0x41 << 16 | 1));
          SDL_Delay(80);
          PostMessageW(gw, WM_KEYUP, VK_F7, LPARAM(0xC0000001u | 0x41 << 16));
          Note("the game's Back sent\n");
        }
      }
      else if (act == menu::kClose || !menu::IsOpen()) close_game_menu(0);
      continue;
    }
    if (child) {   // a game is running on top: give it the front, wait for it, then come back
      if (WaitForSingleObject(child, 50) == WAIT_OBJECT_0) {
        DWORD code = 0;
        GetExitCodeProcess(child, &code);
        Note("the game ended (process %lu, exit code %lu)\n", GetProcessId(child), code);
        CloseHandle(child);
        child = nullptr;
        museum_on = false;
        set_hotkey(false);
        game_closing_until = 0;
        back_pressed = g_hotkey = false;   // (nothing carried over to the next game)
        if (const int i = std::exchange(txk_vr, -1); i >= 0 && ttiles::VrColourRefused(base, txk_vr_log)) {
          Note("TxK in VR: its colour format refused - started again with sRGB\n");
          start_program(i, txk_vr_k);
          continue;
        }
        if (game_restart >= 0) {   // (the menu's Restart: again, with the settings as they are now)
          const int i = game_restart;
          game_restart = -1;
          start_program(i, -1);
          continue;
        }
        back_from_game();
        lscores::Reread(false);
        share_scores();
        if (!autostart.empty()) running = false;   // (tests: one game, then out)
      } else if (game_closing_until) {   // asked to close (the menu): keep the front; force it after 5 s
        draw_starting();
        if (SDL_GetTicksNS() > game_closing_until) {
          Note("the game didn't close - ended\n");
          TerminateProcess(child, 0);
          game_closing_until = 0;
        }
      } else {
        const Game& hosted = games[std::clamp(starting_i, 0, int(games.size()) - 1)];
        if (hosted.host_menu && !museum_on) {
          set_hotkey(minotaur::Find(hosted.id) != nullptr);   // (Esc: the Steam game's own)
          const double secs = (SDL_GetTicksNS() - child_started) / 1e9;
          if (g_hotkey || back_pressed || (game_menu_at >= 0 && secs >= game_menu_at && !game_menu_tested)) {
            Note("menu asked for by %s\n",
                         g_hotkey ? "Esc" : back_pressed ? "Back" : "the test");
            game_menu_tested |= game_menu_at >= 0 && secs >= game_menu_at;
            g_hotkey = back_pressed = false;
            open_game_menu(hosted);
            continue;
          }
        }
        const uint64_t t = SDL_GetTicksNS() - child_started;
        if (child_pushed < 2 && t < 20000000000ull && (child_pushed == 0 || t > child_first_push + 1000000000ull)) {
          if (HWND h = lwin::FindProcessWindow(GetProcessId(child))) {
            const BOOL ok = SetForegroundWindow(h);
            Note("game window to the front at %.2f s: %s\n", t / 1e9, ok ? "ok" : "refused");
            if (child_pushed++ == 0) child_first_push = t;
          }
        }
        const uint64_t now = SDL_GetTicksNS();
        if (t < 30000000000ull && now - last_push > 500000000ull && GetForegroundWindow() == me) {
          if (HWND h = lwin::FindProcessWindow(GetProcessId(child))) {
            last_push = now;
            SetForegroundWindow(h);
          }
        }
      }
      SDL_Event e;
      while (SDL_PollEvent(&e)) {
        if (e.type == SDL_EVENT_GAMEPAD_ADDED) SDL_OpenGamepad(e.gdevice.which);
        // Back: our menu - only over a game we host it for (others have their own on Back; a press noted then would
        // open ours at once over the next hosted game).
        if (e.type == SDL_EVENT_GAMEPAD_BUTTON_DOWN && e.gbutton.button == SDL_GAMEPAD_BUTTON_BACK && starting_i >= 0 &&
            starting_i < int(games.size()) && games[starting_i].host_menu && !game_closing_until) {
          back_pressed = true;
          menu_pad = e.gbutton.which;
          SDL_Gamepad* gp = SDL_GetGamepadFromID(e.gbutton.which);
          Note("Back on %s (id %u) at %.2f s\n", gp ? SDL_GetGamepadName(gp) : "?", unsigned(e.gbutton.which),
               (SDL_GetTicksNS() - child_started) / 1e9);
        }
      }
      continue;
    }
    if (deck_exe && SDL_GetTicksNS() - deck_check > 1000000000ull) {   // the Deck: is the Steam game still running?
      deck_check = SDL_GetTicksNS();
      if (lwin::LinuxProcessRunning(deck_exe)) {
        deck_seen = true;
        deck_misses = 0;
      } else if (deck_seen && ++deck_misses >= 2) {
        deck_exe = nullptr;
        bg_ok = true;
        message.clear();
        back_from_game();
      } else if (!deck_seen && SDL_GetTicksNS() - deck_start > 90000000000ull) {
        deck_exe = nullptr;
      }
    }
    if (wait_release) {   // (see back_from_game)
      if (any_button_held()) {
        ignore_until = std::max<uint64_t>(ignore_until, SDL_GetTicksNS() + 300000000ull);
      } else {
        wait_release = false;
        ignore_until = std::max<uint64_t>(ignore_until, SDL_GetTicksNS() + 300000000ull);
      }
    }
    const bool focused = (SDL_GetWindowFlags(win) & SDL_WINDOW_INPUT_FOCUS) != 0 || !script.empty();
    for (size_t at = 0; at < script.size();) {   // (tests: --script)
      size_t end = script.find(',', at);
      if (end == std::string::npos) end = script.size();
      const std::string item = script.substr(at, end - at);
      at = end + 1;
      const size_t colon = item.find(':');
      if (colon == std::string::npos) continue;
      const int when = std::atoi(item.c_str());
      script_last = std::max(script_last, when);
      if (when != frames) continue;
      const std::string what = item.substr(colon + 1);
      static const std::pair<const char*, SDL_Scancode> keys[] = {
          {"up", SDL_SCANCODE_UP}, {"down", SDL_SCANCODE_DOWN}, {"left", SDL_SCANCODE_LEFT}, {"right", SDL_SCANCODE_RIGHT},
          {"a", SDL_SCANCODE_RETURN}, {"x", SDL_SCANCODE_X}, {"lb", SDL_SCANCODE_PAGEUP}, {"rb", SDL_SCANCODE_PAGEDOWN},
          {"v", SDL_SCANCODE_V}, {"d", SDL_SCANCODE_D}, {"h", SDL_SCANCODE_H}, {"y", SDL_SCANCODE_Y}, {"back", SDL_SCANCODE_BACKSPACE}};
      if (what == "update") {   // (the update's question, as its menu row opens it)
        up_ask = up_offered();
        continue;
      }
      if (what == "pady+" || what == "pady-") {   // the pad's Y, down / up
        SDL_Event ev{};
        ev.type = what == "pady+" ? SDL_EVENT_GAMEPAD_BUTTON_DOWN : SDL_EVENT_GAMEPAD_BUTTON_UP;
        ev.gbutton.button = SDL_GAMEPAD_BUTTON_NORTH;
        ev.gbutton.down = what == "pady+";
        SDL_PushEvent(&ev);
        continue;
      }
      if (what == "menu") {
        menu::Open();
        continue;
      }
      if (what.rfind("saves", 0) == 0) {   // saves<N>: the Nth older collection found, as its menu row
        const int k = std::atoi(what.c_str() + 5);
        if (k >= 0 && k < int(old_found.size())) bring_saves(old_found[k]);
        else std::fprintf(stderr, "script: no older collection %d (%d found)\n", k, int(old_found.size()));
        continue;
      }
      if (what == "wheel+" || what == "wheel-") {
        SDL_Event ev{};
        ev.type = SDL_EVENT_MOUSE_WHEEL;
        ev.wheel.y = what == "wheel+" ? 1.f : -1.f;
        SDL_PushEvent(&ev);
      }
      for (const auto& [name, code] : keys)
        if (what == name) {
          SDL_Event ev{};
          ev.type = SDL_EVENT_KEY_DOWN;
          ev.key.scancode = code;
          ev.key.down = true;
          SDL_PushEvent(&ev);
        }
      const lview::HitKind kind = what.rfind("game", 0) == 0    ? lview::HitKind::Game
                                  : what.rfind("shelf", 0) == 0 ? lview::HitKind::Shelf
                                  : what.rfind("hint", 0) == 0  ? lview::HitKind::Hint
                                  : what.rfind("doc", 0) == 0   ? lview::HitKind::Doc
                                                                : lview::HitKind::None;
      float px = 0, py = 0;
      if (kind != lview::HitKind::None &&
          lview::CentreOf(kind, std::atoi(what.c_str() + (kind == lview::HitKind::Shelf ? 5 : kind == lview::HitKind::Doc ? 3 : 4)), &px, &py)) {
        int ww = 1, wh = 1, ow = 1, oh = 1;
        SDL_GetWindowSize(win, &ww, &wh);
        SDL_GetRenderOutputSize(ren, &ow, &oh);
        for (const bool down : {true, false}) {
          SDL_Event ev{};
          ev.type = down ? SDL_EVENT_MOUSE_BUTTON_DOWN : SDL_EVENT_MOUSE_BUTTON_UP;
          ev.button.button = SDL_BUTTON_LEFT;
          ev.button.down = down;
          ev.button.x = px * ww / ow;
          ev.button.y = py * wh / oh;
          SDL_PushEvent(&ev);
        }
      } else if (kind != lview::HitKind::None) {
        std::fprintf(stderr, "script: %s is not on screen\n", what.c_str());
      }
    }
    const bool pad_ours = !(deck_exe && deck_seen) && (focused || (bg_ok && lwin::UnderWine()));
    // one step per stick push past half way (x: the picker; y: the lists)
    auto stick_step = [](float v, float& was) {
      int d = 0;
      if (v > 0.5f && was <= 0.5f) d = 1;
      if (v < -0.5f && was >= -0.5f) d = -1;
      was = v;
      return d;
    };
    // STUCK? (2026-12-30: up on the screen, deaf to the pad and the keyboard for minutes, then well again - and nothing in
    // the log to say why): the focus coming and going, a press not listened to and a slow turn of this loop are written down.
    {
      static uint64_t turn_was = 0;
      static int slow_told = 0;
      const uint64_t turn = SDL_GetTicksNS();
      if (turn_was && frames > 2 && turn - turn_was > 250000000ull && slow_told < 40) {
        ++slow_told;
        Note("a slow turn: %.2f s at %.1f s (showing the picture: %.2f s)\n", (turn - turn_was) / 1e9, turn / 1e9, shown_ns / 1e9);
      }
      turn_was = turn;
      static int focus_was = -1;
      if (const int f = focused ? 1 : 0; f != focus_was) {
        focus_was = f;
        Note("focus %s at %.1f s\n", f ? "ours" : "elsewhere", turn / 1e9);
      }
    }
    SDL_Event e;
    while (SDL_PollEvent(&e)) {
      pads::Track(e);   // (the button names shown: the pad used last)
      // ONE PAD SEEN TWICE (2027-01-01: every press moved two tiles after Polybius): Steam Input shows a pad again as a
      // virtual one. The same button from another pad within a moment is the same press.
      if (e.type == SDL_EVENT_GAMEPAD_BUTTON_DOWN) {
        static SDL_JoystickID was_pad = 0;
        static int was_button = -1;
        static uint64_t was_at = 0;
        const bool echo = e.gbutton.which != was_pad && e.gbutton.button == was_button && e.gbutton.timestamp - was_at < 80000000ull;
        if (echo) continue;
        was_pad = e.gbutton.which, was_button = e.gbutton.button, was_at = e.gbutton.timestamp;
      }
      if (e.type == SDL_EVENT_GAMEPAD_ADDED || e.type == SDL_EVENT_GAMEPAD_REMOVED)
        Note("a pad %s at %.1f s: %s\n", e.type == SDL_EVENT_GAMEPAD_ADDED ? "came" : "went", SDL_GetTicksNS() / 1e9,
             e.type == SDL_EVENT_GAMEPAD_ADDED && SDL_GetGamepadNameForID(e.gdevice.which) ? SDL_GetGamepadNameForID(e.gdevice.which) : "");
      if (static uint64_t deaf_told = 0; (e.type == SDL_EVENT_KEY_DOWN && !focused) || (e.type == SDL_EVENT_KEY_DOWN && SDL_GetTicksNS() < ignore_until) ||
          (e.type == SDL_EVENT_GAMEPAD_BUTTON_DOWN && focused && SDL_GetTicksNS() < ignore_until)) {
        if (SDL_GetTicksNS() - deaf_told > 5000000000ull) {
          deaf_told = SDL_GetTicksNS();
          Note("a press not listened to at %.1f s: %s\n", deaf_told / 1e9, focused ? "just back from a game" : "no focus");
        }
      }
      const bool live = SDL_GetTicksNS() >= ignore_until && (e.type == SDL_EVENT_KEY_DOWN ? focused : pad_ours);
      const bool key = e.type == SDL_EVENT_KEY_DOWN && live, btn = e.type == SDL_EVENT_GAMEPAD_BUTTON_DOWN && live;
      const SDL_Scancode sc = key ? e.key.scancode : SDL_SCANCODE_UNKNOWN;
      const int b = btn ? e.gbutton.button : -1;
      const bool up = sc == SDL_SCANCODE_UP || b == SDL_GAMEPAD_BUTTON_DPAD_UP;
      const bool down = sc == SDL_SCANCODE_DOWN || b == SDL_GAMEPAD_BUTTON_DPAD_DOWN;
      const bool left = sc == SDL_SCANCODE_LEFT || b == SDL_GAMEPAD_BUTTON_DPAD_LEFT;
      const bool right = sc == SDL_SCANCODE_RIGHT || b == SDL_GAMEPAD_BUTTON_DPAD_RIGHT;
      bool ok = sc == SDL_SCANCODE_RETURN || sc == SDL_SCANCODE_KP_ENTER || sc == SDL_SCANCODE_SPACE ||
                      b == SDL_GAMEPAD_BUTTON_SOUTH;
      bool cancel = sc == SDL_SCANCODE_ESCAPE || sc == SDL_SCANCODE_BACKSPACE || b == SDL_GAMEPAD_BUTTON_EAST;
      if (e.type == SDL_EVENT_MOUSE_BUTTON_DOWN && !menu::IsOpen() && (!note_title.empty() || up_ask || museum_files::Up() || disc_offer.Up())) {
        int ww = 1, wh = 1, ow = 1, oh = 1;   // a finger on a panel's buttons (window points -> picture pixels)
        SDL_GetWindowSize(win, &ww, &wh);
        SDL_GetRenderOutputSize(ren, &ow, &oh);
        const int hit = lview::PromptHit(e.button.x * ow / std::max(1, ww), e.button.y * oh / std::max(1, wh));
        (hit == 0 ? ok : cancel) |= hit >= 0;
      }
      if (e.type == SDL_EVENT_GAMEPAD_BUTTON_UP && e.gbutton.button == SDL_GAMEPAD_BUTTON_NORTH && std::exchange(y_down, 0)) toggle_favourite();
      int view_step = 0;   // LT -1, RT +1
      if (e.type == SDL_EVENT_GAMEPAD_AXIS_MOTION && live &&
          (e.gaxis.axis == SDL_GAMEPAD_AXIS_LEFT_TRIGGER || e.gaxis.axis == SDL_GAMEPAD_AXIS_RIGHT_TRIGGER)) {
        float& was = e.gaxis.axis == SDL_GAMEPAD_AXIS_LEFT_TRIGGER ? trigger_l : trigger_r;
        const float v = e.gaxis.value / 32767.f;
        if (v > 0.5f && was <= 0.5f) view_step = e.gaxis.axis == SDL_GAMEPAD_AXIS_LEFT_TRIGGER ? -1 : 1;
        was = v;
      }
      int sy = 0;
      if (e.type == SDL_EVENT_GAMEPAD_AXIS_MOTION && e.gaxis.axis == SDL_GAMEPAD_AXIS_LEFTY && live)
        sy = stick_step(e.gaxis.value / 32767.f, stick_y);
      int sx = 0;
      if (e.type == SDL_EVENT_GAMEPAD_AXIS_MOTION && e.gaxis.axis == SDL_GAMEPAD_AXIS_LEFTX && live)
        sx = stick_step(e.gaxis.value / 32767.f, stick_x);

      if (credits_open && e.type != SDL_EVENT_QUIT) {   // the credits page: scroll, and B / Back / A / Start closes
        if (cancel || ok || b == SDL_GAMEPAD_BUTTON_BACK || b == SDL_GAMEPAD_BUTTON_START) credits_open = false;
        else if (e.type == SDL_EVENT_MOUSE_WHEEL) credits_scroll -= e.wheel.y * 60.f;
        else if (lview::Touch() && e.type == SDL_EVENT_MOUSE_MOTION && (e.motion.state & SDL_BUTTON_LMASK)) {   // a finger
          int wh = 1, oh = 1;
          SDL_GetWindowSize(win, nullptr, &wh);
          SDL_GetRenderOutputSize(ren, nullptr, &oh);
          credits_scroll = std::clamp(credits_scroll - e.motion.yrel * oh / std::max(1, wh), 0.f, credits_max);
        }
        else if (sc == SDL_SCANCODE_PAGEDOWN) credits_scroll += 400.f;
        else if (sc == SDL_SCANCODE_PAGEUP) credits_scroll -= 400.f;
        else if (sc == SDL_SCANCODE_HOME) credits_scroll = 0;
        else if (sc == SDL_SCANCODE_END) credits_scroll = credits_max;
        continue;
      }
      if (ldocs::IsOpen() && e.type != SDL_EVENT_QUIT && e.type != SDL_EVENT_GAMEPAD_ADDED && e.type != SDL_EVENT_DROP_FILE) {
        if (sc == SDL_SCANCODE_F11) toggle_fullscreen();
        else ldocs::HandleEvent(e, (key || btn) ? live : focused);
        tap_down = false;
        continue;
      }
      if (lscores::IsOpen() && e.type != SDL_EVENT_QUIT && e.type != SDL_EVENT_GAMEPAD_ADDED && e.type != SDL_EVENT_DROP_FILE) {
        if (sc == SDL_SCANCODE_F11) toggle_fullscreen();
        else lscores::HandleEvent(e, (key || btn) ? live : focused);
        tap_down = false;
        continue;
      }
      if (doc_pick >= 0 && !menu::IsOpen() && !disc_offer.Up() && docs_here()) {   // among the documents
        const int nd = int(ldocs::For(games[sel].id).size());
        const bool ls = b == SDL_GAMEPAD_BUTTON_LEFT_STICK || (sc == SDL_SCANCODE_D && !e.key.repeat);
        if (left || sx < 0 || right || sx > 0) { doc_pick = std::clamp(doc_pick + (left || sx < 0 ? -1 : 1), 0, nd - 1); continue; }
        if (ok) { open_doc(doc_pick); continue; }
        if (cancel || ls) { doc_pick = -1; continue; }
        if (key || btn || sy) doc_pick = -1;   // (anything else is the games' again)
      }
      if (menu::IsOpen() && menu::HandleEvent(e)) continue;   // (a text entry's typing)
      if (e.type == SDL_EVENT_QUIT) running = false;
      else if (e.type == SDL_EVENT_DROP_FILE && e.drop.data) {   // VLM-2's firmware, Neon's dashboard (lstiles::Drop)
        if (ls_drop.Start(base, fs::path(std::u8string(reinterpret_cast<const char8_t*>(e.drop.data))))) message = "TAKING IT IN...";
        else message = "DROP VLM-2'S FIRMWARE OR NEON'S dash.xex HERE";
      } else if (e.type == SDL_EVENT_GAMEPAD_ADDED) SDL_OpenGamepad(e.gdevice.which);
      else if (!note_title.empty() && !menu::IsOpen()) {   // (what was wrong with the files added)
        if (ok || cancel) {
          note_title.clear();
          if (std::exchange(flash_note, false)) settings::Save("flash_note_seen", "1");
        }
      } else if (up_ask && !menu::IsOpen()) {   // the update's question: A yes, B no / stop
        if (ok || cancel) up_answer(ok);
      } else if (museum_files::Up() && !menu::IsOpen()) {   // the museum's files, on Android
        if ((ok || cancel) && museum_files::Answer(ok)) start_museum();
      } else if (disc_offer.Up() && !menu::IsOpen()) {   // Tempest 3000's disc question: A yes, B no / cancel
        if ((ok || cancel) && disc_offer.Answer(ok) && disc_game >= 0) go(disc_game, LastChoice(games[disc_game]));
      } else if (menu::IsOpen()) {   // the menu reads the held state itself (below); Start closes the filter
        if (filter_open && (b == SDL_GAMEPAD_BUTTON_START || (sc == SDL_SCANCODE_TAB && !e.key.repeat))) menu::Close();
      } else {
        const lview::Layout lay = lview::GetLayout();
        const uint64_t first_repeat = SDL_GetTicksNS() + 400000000ull;
        // Touch / mouse (owner 2026-12-19, tapping icons on the Deck; a touch arrives as the mouse): a tap on a game
        // selects it, a tap on the selected game starts it; the shelves and the hint row's parts are buttons; a drag
        // or the wheel moves the selection by rows. Menus stay the pad's and the keys'.
        const bool mouse_ok = focused && SDL_GetTicksNS() >= ignore_until && pending < 0 && !games.empty();
        auto at = [&](float mx, float my) {   // window points -> picture pixels
          int ww = 1, wh = 1, ow = 1, oh = 1;
          SDL_GetWindowSize(win, &ww, &wh);
          SDL_GetRenderOutputSize(ren, &ow, &oh);
          return lview::HitAt(mx * ow / std::max(1, ww), my * oh / std::max(1, wh));
        };
        auto rows = [&](int d) {   // d rows down (+) / up (-), no going round
          for (; d > 0; --d) { if (lay == lview::Layout::List) move(1); else grid_down(); }
          for (; d < 0; ++d) { if (lay == lview::Layout::List) move(-1); else grid_up(); }
        };
        if (e.type == SDL_EVENT_MOUSE_MOTION && e.motion.which != SDL_TOUCH_MOUSEID) SDL_ShowCursor();
        if (key || btn || sx || sy) SDL_HideCursor(), lview::SetByTouch(false);
        auto window_h = [&] { int wh = 1; SDL_GetWindowSize(win, nullptr, &wh); return float(std::max(1, wh)); };
        auto to_picture = [&](float v) { int oh = 1; SDL_GetRenderOutputSize(ren, nullptr, &oh); return v * oh / window_h(); };
        if (e.type == SDL_EVENT_MOUSE_BUTTON_DOWN && e.button.button == SDL_BUTTON_LEFT && mouse_ok) {
          tap_down = true;
          tap_dragged = false;
          tap_drag = tap_moved = 0;
          tap_hit = at(e.button.x, e.button.y);
          tap_y = e.button.y;
          if (lview::Touch()) {
            const float k = to_picture(1.f);
            lview::TouchDown(e.button.x * k, e.button.y * k);
            tap_dragged = lview::Glided();   // (it stopped a page gliding: no tap)
          }
        } else if (e.type == SDL_EVENT_MOUSE_MOTION && tap_down && lview::Touch()) {   // the page under the finger
          const float dy = to_picture(e.motion.y - tap_y), start = to_picture(24.f / 1080 * window_h());
          if (!tap_dragged && std::fabs(dy) < start) {}   // (a tap's own wobble)
          else if (mouse_ok) tap_dragged = true, tap_y = e.motion.y, lview::TouchPull(dy);
        } else if (e.type == SDL_EVENT_MOUSE_MOTION && tap_down) {
          int wh = 1, oh = 1;
          SDL_GetWindowSize(win, nullptr, &wh);
          SDL_GetRenderOutputSize(ren, nullptr, &oh);
          const float dy = e.motion.yrel * oh / std::max(1, wh), pitch = std::max(8.f, lview::RowPitch());
          tap_moved += std::fabs(dy) + std::fabs(e.motion.xrel * oh / std::max(1, wh));
          if (tap_moved > pitch * 0.3f) tap_dragged = true;
          tap_drag += dy;
          if (tap_dragged && mouse_ok)   // the finger pulls the page: up = further down the games
            for (; std::fabs(tap_drag) >= pitch; tap_drag -= tap_drag > 0 ? pitch : -pitch) rows(tap_drag > 0 ? -1 : 1);
        } else if (e.type == SDL_EVENT_MOUSE_BUTTON_UP && e.button.button == SDL_BUTTON_LEFT && tap_down) {
          tap_down = false;
          lview::TouchUp();
          const lview::Hit hit = at(e.button.x, e.button.y);
          if (!tap_dragged && mouse_ok && hit.kind == tap_hit.kind && hit.index == tap_hit.index) {
            if (hit.kind == lview::HitKind::Game && hit.index >= 0 && hit.index < int(games.size())) {
              if (hit.index == sel) request_start(sel);
              else lview::SetByTouch(lview::Touch()), move(hit.index - sel);
            } else if (hit.kind == lview::HitKind::Doc) {
              open_doc(hit.index);
            } else if (hit.kind == lview::HitKind::Shelf) {
              for (int tries = 0; tries < int(shelves.size()) && shelf != hit.index; ++tries) step_shelf(1);
            } else if (hit.kind == lview::HitKind::Hint) {
              switch (hit.index) {
                case lview::kHintVersion: cycle_version(1); break;
                case lview::kHintStart:
                  if (doc_pick >= 0) open_doc(doc_pick);
                  else request_start(sel);
                  break;
                case lview::kHintDocs: doc_pick = 0; break;
                case lview::kHintFavourite: toggle_favourite(); break;
                case lview::kHintScores: open_scores(); break;
                case lview::kHintShelfPrev: step_shelf(-1); break;
                case lview::kHintShelfNext: step_shelf(1); break;
                case lview::kHintView: set_view(lview::Layout((int(lay) + 1) % 3)); break;
                case lview::kHintFilter: open_filter(); break;
                case lview::kHintMenu: install_launcher_menu(), menu::Open(); break;
                case lview::kHintMuseum: start_museum(); break;
                case lview::kHintB:
                  if (doc_pick >= 0) { doc_pick = -1; break; }
                  if (filtered()) clear_filter(), menu::Toast("Filter cleared - all games", SDL_GetTicksNS());
                  else running = false;
                  break;
              }
            }
          }
        } else if (e.type == SDL_EVENT_MOUSE_WHEEL && mouse_ok) {
          rows(e.wheel.y > 0 ? -1 : e.wheel.y < 0 ? 1 : 0);
        }
        if (lay == lview::Layout::List) {   // Up / Down = the games, Left / Right = a year at a time
          if (up || sy < 0) step_round(-1), repeat_dir = kRepUp, repeat_at = first_repeat;
          if (down || sy > 0) step_round(1), repeat_dir = kRepDown, repeat_at = first_repeat;
          if (left || sx < 0) jump_year(-1);
          if (right || sx > 0) jump_year(1);
        } else if (lay == lview::Layout::Grid || lay == lview::Layout::Mosaic) {   // a row up / down, a tile left / right
          if (up || sy < 0) { grid_up(true); repeat_dir = kRepUp, repeat_at = first_repeat; }
          if (down || sy > 0) { grid_down(true); repeat_dir = kRepDown, repeat_at = first_repeat; }
          if (left || sx < 0) step_round(-1), repeat_dir = kRepLeft, repeat_at = first_repeat;
          if (right || sx > 0) step_round(1), repeat_dir = kRepRight, repeat_at = first_repeat;
        }
        if (b == SDL_GAMEPAD_BUTTON_WEST || (sc == SDL_SCANCODE_X && !e.key.repeat)) cycle_version(1);
        if (b == SDL_GAMEPAD_BUTTON_NORTH) y_down = SDL_GetTicksNS();   // (let go: a favourite; held: the high scores)
        if ((sc == SDL_SCANCODE_F && !e.key.repeat)) toggle_favourite();
        if (b == SDL_GAMEPAD_BUTTON_LEFT_SHOULDER || (sc == SDL_SCANCODE_PAGEUP && !e.key.repeat)) step_shelf(-1);
        if (b == SDL_GAMEPAD_BUTTON_RIGHT_SHOULDER || (sc == SDL_SCANCODE_PAGEDOWN && !e.key.repeat)) step_shelf(1);
        if ((b == SDL_GAMEPAD_BUTTON_LEFT_STICK || (sc == SDL_SCANCODE_D && !e.key.repeat)) && pending < 0 && docs_here()) doc_pick = 0;
        if (sc == SDL_SCANCODE_H && !e.key.repeat && pending < 0) open_scores();
        if (sc == SDL_SCANCODE_V && !e.key.repeat) view_step = 1;
        if (view_step) {   // Grid -> Mosaic -> List, round
          const int k = (int(lay) + view_step + 3) % 3;
          set_view(lview::Layout(k));
        }
        if (ok) request_start(sel);
        if (sc == SDL_SCANCODE_ESCAPE && !e.key.repeat && pending < 0) install_launcher_menu(), menu::Open();
        if (b == SDL_GAMEPAD_BUTTON_BACK && pending < 0) install_launcher_menu(), menu::Open();
        // the museum's door in the header (owner 2026-12-19: on R3; M on the keyboard) - there in the museum's edition
        if ((b == SDL_GAMEPAD_BUTTON_RIGHT_STICK || (sc == SDL_SCANCODE_M && !e.key.repeat)) && pending < 0 &&
            !museum_start::Find(base).exe.empty())
          start_museum();
        if ((b == SDL_GAMEPAD_BUTTON_START || (sc == SDL_SCANCODE_TAB && !e.key.repeat)) && pending < 0) open_filter();
        if (b == SDL_GAMEPAD_BUTTON_EAST) {   // B: a filter in use cleared back to All first (owner 2026-12-14), else quit
          if (filtered()) {
            clear_filter();
            menu::Toast("Filter cleared - all games", SDL_GetTicksNS());
          } else {
            running = false;
          }
        }
        if (sc == SDL_SCANCODE_F11) toggle_fullscreen();
      }
    }

    if (lscores::WantsPage()) open_scores_page();
    if (online::Ready()) {
      if (settings::Str("online_scores", "0") == "1" && settings::Str("player_name", "").empty()) {
        settings::Save("online_scores", "0");
        menu::Toast("Choose a name first", SDL_GetTicksNS());
      }
      if (const bool on = sharing(); on != shared) {
        shared = on;
        if (on) menu::Toast("Your name and best scores go online when you leave this page", SDL_GetTicksNS());
      }
      if (scores_page && !menu::IsOpen()) scores_page = false, share_scores();   // (not before: time to think again)
      switch (online::News()) {
        case online::Said::Sent: Note("the online scores: sent\n"), lscores::Reread(true); break;
        case online::Said::NameRefused:
          settings::Save("online_scores", "0");
          shared = false;
          menu::Toast("That name can't be used online - choose another", SDL_GetTicksNS());
          break;
        case online::Said::Blocked: settings::Save("online_scores", "0"), shared = false; break;
        case online::Said::Forgotten: menu::Toast("Your online scores are deleted", SDL_GetTicksNS()); break;
        case online::Said::NotForgotten: menu::Toast("No answer: nothing was deleted. Try again later", SDL_GetTicksNS()); break;
        case online::Said::Nothing: break;
      }
    }

    if (menu::IsOpen()) {
      const menu::Nav nav = pad_ours ? menu::ReadNav(FirstPad(), focused ? SDL_GetKeyboardState(nullptr) : nullptr)
                                     : menu::Nav{};
      switch (const int action = menu::Update(nav, SDL_GetTicksNS())) {
        case menu::kQuit: running = false; break;
        case menu::kToggleFullscreen: toggle_fullscreen(); break;
        case kAddToSteam: steam_button(); break;
        case kHighScores:
          menu::Close();
          open_scores();
          break;
        case kNameSaved: break;   // (sent when the page closes)
        case kForgetScores:   // (sharing off first: else they would go up again)
          settings::Save("online_scores", "0");
          shared = false;
          online::Forget();
          break;
        case kCredits:
          open_credits();
          break;
        case kUpdate: up_ask = true; break;
        case kLookForUpdate:
          if (up_offered()) { menu::Close(); up_ask = true; break; }
          up_by_hand = true;
          up_was = Up::Idle;   // (the same answer again is an answer)
          updater.Check(top, releases);
          break;
        case kMuseum:
          start_museum();
          break;
        case kMuseumVr:
          start_museum(true);
          break;
        case kSortGameFiles:
          game_files.Start(base, udir);
          message = "LOOKING THROUGH THE GAME FILES...";
          break;
        case kPickGameFiles: {
          picking_saves = false;
#ifdef __ANDROID__   // (files, not a folder: Android gives an app the ones picked - copied into Game Files below)
          SDL_ShowOpenFileDialog(
              [](void* user, const char* const* list, int) {
                auto* out = static_cast<std::pair<std::mutex*, std::string*>*>(user);
                std::string all;
                for (; list && *list; ++list) all += (all.empty() ? "" : "\n") + std::string(*list);
                std::lock_guard<std::mutex> lock(*out->first);
                *out->second = all;
              },
              &picked_user, win, nullptr, 0, nullptr, true);
          break;
#endif
          const std::u8string now8 = gamefiles::Folder(base).u8string();
          const std::string now(now8.begin(), now8.end());
          SDL_ShowOpenFolderDialog(
              [](void* user, const char* const* list, int) {
                auto* out = static_cast<std::pair<std::mutex*, std::string*>*>(user);
                std::lock_guard<std::mutex> lock(*out->first);
                *out->second = list && list[0] ? list[0] : "";
              },
              &picked_user, win, now.c_str(), false);
          break;
        }
        case kPickOldSaves: {
          picking_saves = true;
          const std::string beside = PathUtf8(top.parent_path());
          SDL_ShowOpenFolderDialog(
              [](void* user, const char* const* list, int) {
                auto* out = static_cast<std::pair<std::mutex*, std::string*>*>(user);
                std::lock_guard<std::mutex> lock(*out->first);
                *out->second = list && list[0] ? list[0] : "";
              },
              &picked_user, win, beside.c_str(), false);
          break;
        }
        case kDefaultGameFiles:
          settings::Save("game_files", "");
          game_files.Start(base, udir);
          menu::Toast("Game files: the \"Game Files\" folder beside the launcher", SDL_GetTicksNS());
          break;
        case kCompressT3k:
          menu::Close();
          disc_game = t3k_tile();
          disc_offer.Begin(base, false);
          break;
        case kClearFilter:
          settings::Save("filter_series", "");
          settings::Save("filter_decade", "");
          settings::Save("sort", "release");
          menu::Toast("Filter cleared - release order", SDL_GetTicksNS());
          break;
        default:
          if (action >= kOldSaves && action < kOldSaves + int(old_found.size())) {
            menu::Close();
            bring_saves(old_found[action - kOldSaves]);
            break;
          }
          if (action >= kPickOwn && action < kPickOwn + int(std::size(kSteamHelpers))) {
          const char* app = kSteamHelpers[action - kPickOwn].app;
          {
            std::lock_guard<std::mutex> hold(g_pick.lock);
            g_pick.app = app;
            g_pick.done = false;
          }
          static const SDL_DialogFileFilter filter[] = {{"Programs (*.exe)", "exe"}};
          // start where it was, or in a usual place for it
          bool gone = false;
          fs::path at = OwnCopy(app, true, &gone);
          std::error_code ec;
          if (at.empty())
            for (const char* d : {"C:\\Amazon Games\\Library", "C:\\GOG Games", "C:\\Program Files (x86)\\GOG Galaxy\\Games"})
              if (fs::is_directory(d, ec)) { at = fs::path(d) / ""; break; }
          const std::string from = at.empty() ? "" : PathUtf8(at);
          SDL_ShowOpenFileDialog(OnExePicked, nullptr, win, filter, 1, from.empty() ? nullptr : from.c_str(), false);
          } else if (action >= kSteamAgain && action < kSteamAgain + int(std::size(kSteamHelpers))) {
            const SteamHelper& h = kSteamHelpers[action - kSteamAgain];
            settings::Save(h.own_key, "");
            reload_games();
            menu::Toast(std::string(h.name) + " starts in Steam again", SDL_GetTicksNS());
          }
          break;
      }
      if (!menu::IsOpen() && filter_open) menu::SetRightSide(false), filter_open = false;   // (the settings: left)
      if (!menu::IsOpen()) {
        filter_open = false;
        ignore_until = SDL_GetTicksNS() + 150000000ull;
        WriteGrrevSettings();
        WriteGr2018Settings();
        if (const SteamHelper* h = HelperFor("688140")) WriteT4kSettings(HelperTargets(*h));   // (the museum starts it by itself)
      }
    }
    apply_settings();
    {   // a program chosen in the file dialog
      std::string app, path;
      {
        std::lock_guard<std::mutex> hold(g_pick.lock);
        if (g_pick.done) {
          g_pick.done = false;
          app = g_pick.app;
          path = g_pick.path;
        }
      }
      if (const SteamHelper* h = path.empty() ? nullptr : HelperFor(app.c_str())) {
        settings::Save(h->own_key, path);
        reload_games();
        std::string name;
        for (const Game& g : games)
          if (std::strcmp(g.id, h->game_id) == 0) name = g.title;
        message = name + " starts " +
                  PathUtf8(Utf8Path(path).filename()) + " (not Steam)";
        if (_wcsicmp(Utf8Path(path).filename().c_str(), h->exe) != 0)
          message += " - its usual program is " + PathUtf8(fs::path(h->exe));
        Note("own copy chosen for %s: %s\n", app.c_str(), path.c_str());
      }
    }
    if (pending >= 0 && !lview::Warping()) {   // the start warp has played: start the game
      const int i = pending;
      pending = -1;
      const Game& g = games[i];
      if (g.kind == Kind::Versions) start_version(i, *g.versions[std::max(0, pending_version)]);
      else if (g.kind == Kind::Program) start_program(i, pending_version);
      else if (g.kind == Kind::Steam) start_steam(i);
      continue;
    }
    const uint64_t now_ns = SDL_GetTicksNS();
    if (repeat_dir) {   // held: the d-pad or the stick, the pad ours and nothing over the games
      SDL_Gamepad* pad = FirstPad();
      const bool focused_now = (SDL_GetWindowFlags(win) & SDL_WINDOW_INPUT_FOCUS) != 0;
      const float lx = pad ? SDL_GetGamepadAxis(pad, SDL_GAMEPAD_AXIS_LEFTX) / 32767.f : 0.f;
      const float ly = pad ? SDL_GetGamepadAxis(pad, SDL_GAMEPAD_AXIS_LEFTY) / 32767.f : 0.f;
      const lview::Layout lay = lview::GetLayout();
      bool dir_held = false;
      if (pad) switch (repeat_dir) {
        case kRepUp: dir_held = SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_UP) || ly < -0.5f; break;
        case kRepDown: dir_held = SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_DOWN) || ly > 0.5f; break;
        case kRepLeft: dir_held = SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_LEFT) || lx < -0.5f; break;
        case kRepRight: dir_held = SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_RIGHT) || lx > 0.5f; break;
      }
      const bool held = dir_held && focused_now && !menu::IsOpen() && !ldocs::IsOpen() && !lscores::IsOpen() && doc_pick < 0;
      if (!held) {
        repeat_dir = kRepNone;
      } else if (now_ns >= repeat_at) {
        const int cols = lay == lview::Layout::Grid || lay == lview::Layout::Mosaic ? lview::GridColumns() : 1;
        if (repeat_dir == kRepUp) { if (sel >= cols) move(-cols); }
        else if (repeat_dir == kRepDown) { if (cols == 1) move(1); else grid_down(); }
        else move(repeat_dir == kRepLeft ? -1 : 1);
        repeat_at = now_ns + (cols > 1 ? 120000000ull : 70000000ull);   // (the grid: a row is a bigger step)
      }
    }
    const double dt = last_frame ? (now_ns - last_frame) / 1e9 : 1.0 / 60;
    last_frame = now_ns;
    if (y_down) {   // Y held: this game's high scores (owner 2026-12-27)
      if (menu::IsOpen() || ldocs::IsOpen() || lscores::IsOpen() || credits_open || pending >= 0 || !pad_ours) y_down = 0;
      else if (SDL_GetTicksNS() - y_down > 450000000ull) {
        y_down = 0;
        if (!games.empty() && games[sel].kind != Kind::Link) open_scores();
      }
    }
    if (SDL_Gamepad* pad = FirstPad(); pad && !menu::IsOpen() && !ldocs::IsOpen() && !lscores::IsOpen() && (SDL_GetWindowFlags(win) & SDL_WINDOW_INPUT_FOCUS)) {
      const float ry = SDL_GetGamepadAxis(pad, SDL_GAMEPAD_AXIS_RIGHTY) / 32767.f;   // the list's notes: the right stick
      if (std::fabs(ry) > 0.25f) lview::ScrollNotes(float(ry * std::fabs(ry) * dt * 40));
    }
#ifdef __ANDROID__
    if (taking_state == 2 && game_files.State() != 1) {   // copied: what are they?
      taking.join();
      taking_state = 3;
      message = "LOOKING THROUGH THE GAME FILES...";
      game_files.Clear();
      game_files.Start(base, udir);
    }
#endif
    if (game_files.State() == 2) {   // the game files folder looked through: anything new can start now
      const gamefiles::Report r = game_files.Result();
      game_files.Clear();
      if (r.placed > 0) {
        char m[96];
        std::snprintf(m, sizeof(m), "GAME FILES: %d PUT IN PLACE", r.placed);
        message = m;
        reload_games();
      } else if (message == "LOOKING THROUGH THE GAME FILES...") {
        char m[96];
        std::snprintf(m, sizeof(m), r.no_folder ? "NO GAME FILES FOLDER" : "GAME FILES: NOTHING NEW (%d KNOWN)", r.known);
        message = m;
      }
#ifdef __ANDROID__
      if (taking_state == 3) {   // the files just added: say which are no use, and why
        taking_state = 0;
        using What = gamefiles::Report::What;
        std::vector<std::string> bad;
        std::string needed;
        int good = 0, music = 0;
        for (const android::Taken& t : taken) {
          if (t.music) { t.files.empty() ? bad.push_back(t.name + ": could not be read") : void(++music); continue; }
          if (t.files.empty()) { bad.push_back(t.name + ": could not be read (is there room on the phone?)"); continue; }
          bool known = false, cut = false, other = false;
          for (const std::string& f : t.files) {
            const auto w = r.what.find(f);
            if (w == r.what.end()) continue;
            known |= w->second.first == What::Known;
            cut |= w->second.first == What::CutShort;
            if (w->second.first == What::OtherDump) other = true, needed = fs::path(w->second.second).filename().string();
          }
          std::error_code ec;
          for (const std::string& f : t.files) {   // (our copies of what is no use: the player's own file stays)
            const auto w = r.what.find(f);
            if (w == r.what.end() || w->second.first != What::Known) { fs::remove(f, ec); continue; }
            // A disc is not kept twice: Android has no hard links there, so the library's is a copy.
            const uintmax_t size = fs::file_size(f, ec);
            if (ec || size < (64u << 20)) continue;
            const uintmax_t placed = fs::file_size(gamefiles::LibraryRoot(base) / w->second.second, ec);
            if (!ec && placed == size) fs::remove(f, ec);
          }
          if (known) { ++good; continue; }
          bad.push_back(t.name + (cut ? ": the disc image is not complete" : other ? ": not the version needed" : ": not a file any game here uses"));
        }
        taken.clear();
        if (!bad.empty()) {
          if (r.placed == 0) message.clear();
          note_title = good + music ? "SOME FILES COULD NOT BE USED" : bad.size() == 1 ? "THAT FILE COULD NOT BE USED" : "THOSE FILES COULD NOT BE USED";
          const size_t n = bad.size() > 4 ? 3 : bad.size();
          note_lines.assign(bad.begin(), bad.begin() + n);
          if (bad.size() > n) note_lines.push_back("and " + std::to_string(bad.size() - n) + " more");
          note_lines.push_back(needed.empty() ? "A dimmed game's page says which file it needs." : "Needed: an exact copy of " + needed);
        } else if (r.placed == 0) {
          message = good ? "ALREADY HERE: NOTHING NEW" : "MUSIC ADDED FOR THE LIGHT SYNTHS";
        }
      }
#endif
    }
    {
      std::string got;
      {
        std::lock_guard<std::mutex> lock(picked_mutex);
        got.swap(picked_folder);
      }
      if (!got.empty() && picking_saves) {   // an older collection's folder chosen: its saves
        picking_saves = false;
        menu::Close();
        bring_saves(fs::path(std::u8string(reinterpret_cast<const char8_t*>(got.c_str()))));
      } else if (!got.empty()) {   // a game files folder chosen: look through it
#ifdef __ANDROID__
        std::vector<std::string> uris;
        std::istringstream in(got);
        for (std::string l; std::getline(in, l);) uris.push_back(l);
        if (taking_state == 0) {
          message = "COPYING THE FILES...";
          taking_state = 1;
          taking = std::thread([&taken, &taking_state, uris, dir = PathUtf8(gamefiles::Folder(base))] {
            taken = android::TakeFiles(uris, dir);
            taking_state = 2;
          });
        }
#else
        message = "LOOKING THROUGH THE GAME FILES...";
        settings::Save("game_files", got);
        game_files.Start(base, udir);
#endif
      }
    }
    if (ls_drop.State() >= 2) {   // a dropped file taken in (or not): say so, and look again at what can start
      message = ls_drop.State() == 2 ? (ls_drop.Took() == "neon" ? "NEON'S DASHBOARD INSTALLED" : "VLM-2'S FIRMWARE INSTALLED")
                                     : ls_drop.Error();
      ls_drop.Clear();
      reload_games();
    }
    if (disc_offer.Update() && disc_game >= 0) go(disc_game, LastChoice(games[disc_game]));   // compressed: play
    if (std::string m = disc_offer.TakeMessage(); !m.empty()) message = m, reload_games();
    if (!games.empty() && doc_of != games[sel].id) {   // (another game: its documents wait)
      doc_of = games[sel].id;
      if (!ldocs::IsOpen()) doc_pick = -1;
    }
    if (lview::GetLayout() != lview::Layout::List) doc_pick = -1;
    lview::SetDocPick(doc_pick);
    if (!games.empty()) {
      const Game& g = games[sel];
      const bool eight = g.kind == Kind::Versions && !g.versions.empty();
      const bool scored = g.editions.empty() || g.editions[LastChoice(g)].scores;
      lview::SetGlance(!scored ? nullptr : &lscores::Look(g.id, eight ? g.versions[LastChoice(g)]->id : "", !eight && !g.editions.empty() ? g.editions[LastChoice(g)].name : "",
                                      sharing(), shot.empty() ? dt : 1.0 / 60));
    }
    const bool up_note = message.empty() && !up_ask && now_ns < up_note_until;
    lview::Draw(ren, sel, shot.empty() ? dt : 1.0 / 60, up_note ? "Version " + updater.version() + " is out - update from the menu" : message);
    if (ldocs::IsOpen()) {
      const bool front = (SDL_GetWindowFlags(win) & SDL_WINDOW_INPUT_FOCUS) != 0;
      ldocs::Draw(dt, pad_ours ? FirstPad() : nullptr, front);
    }
    if (lscores::IsOpen()) {
      const bool front = (SDL_GetWindowFlags(win) & SDL_WINDOW_INPUT_FOCUS) != 0;
      lscores::Draw(dt, pad_ours ? FirstPad() : nullptr, front);
    }
    if (credits_open) {   // held: the stick, the d-pad or the arrow keys scroll it smoothly
      float v = 0;
      if (SDL_Gamepad* pad = FirstPad(); pad && (SDL_GetWindowFlags(win) & SDL_WINDOW_INPUT_FOCUS)) {
        const float ly = SDL_GetGamepadAxis(pad, SDL_GAMEPAD_AXIS_LEFTY) / 32767.f;
        const float ry = SDL_GetGamepadAxis(pad, SDL_GAMEPAD_AXIS_RIGHTY) / 32767.f;
        v = std::fabs(ly) > std::fabs(ry) ? ly : ry;
        if (std::fabs(v) < 0.2f) v = 0;
        if (SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_DOWN)) v = 1;
        if (SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_UP)) v = -1;
      }
      if (SDL_GetWindowFlags(win) & SDL_WINDOW_INPUT_FOCUS) {
        const bool* keys = SDL_GetKeyboardState(nullptr);
        if (keys[SDL_SCANCODE_DOWN]) v = 1;
        if (keys[SDL_SCANCODE_UP]) v = -1;
      }
      int oh = 0;
      SDL_GetRenderOutputSize(ren, nullptr, &oh);
      credits_scroll += v * std::fabs(v) * float(dt) * oh * 0.6f;
      credits_scroll = std::clamp(credits_scroll, 0.f, credits_max);
      credits_max = lview::DrawCredits(ren, credits_lines, credits_scroll);
    }
    if (const Up s = updater.state(); s != up_was) {   // the updater has news
      up_was = s;
      if (s == Up::Offer || s == Up::Elsewhere) {
        if (up_by_hand && menu::IsOpen()) menu::Close();
        if (up_by_hand) up_ask = true;
        else up_note_until = SDL_GetTicksNS() + 20000000000ull;   // (a note for a while; the menu has it from then on)
        up_by_hand = false;
      } else if (up_by_hand && (s == Up::UpToDate || s == Up::NoAnswer)) {
        menu::Toast(s == Up::UpToDate ? "This is the newest version" : kAndroid ? "No answer: is this device online?" : "No answer: is this PC online?", SDL_GetTicksNS());
        up_by_hand = false;
      } else if (s == Up::Ready) {
        std::string err;
        if (updater.Install(&err)) update_now = true, running = false;   // (then: update::Watch, below)
        up_was = updater.state();
      }
      up_menu_old = true;
    }
    if (up_menu_old && !menu::Shown()) install_launcher_menu(), up_menu_old = false;
    if (!note_title.empty()) {
      lview::DrawPrompt(ren, sel, note_title, note_lines, "A  OK", -1.f);
    } else if (up_ask) {
      std::string title, buttons;
      std::vector<std::string> lines;
      float progress = -1.f;
      up_prompt(&title, &lines, &buttons, &progress);
      lview::DrawPrompt(ren, sel, title, lines, buttons, progress);
    } else if (museum_files::Up() && !menu::Shown()) {
      std::string title, buttons;
      std::vector<std::string> lines;
      float progress = -1.f;
      museum_files::Prompt(&title, &lines, &buttons, &progress);
      lview::DrawPrompt(ren, sel, title, lines, buttons, progress);
    } else if (disc_offer.Up()) {
      std::string title, buttons;
      std::vector<std::string> lines;
      float progress = -1.f;
      disc_offer.Prompt(&title, &lines, &buttons, &progress);
      lview::DrawPrompt(ren, disc_game >= 0 ? disc_game : sel, title, lines, buttons, progress);
    }
    {
      int ow = 0, oh = 0;
      SDL_GetRenderOutputSize(ren, &ow, &oh);
      if (menu::Shown()) menu::Draw(ren, ow, oh);
      menu::DrawToast(ren, ow, oh, SDL_GetTicksNS());
    }
    ++frames;
    if (disc_testing) {   // (tests: --disc-test)
      static int asked = 0, in_q = 0, shots = 0;
      static std::string last_title;
      if (frames == 2) request_start(sel);
      if (disc_offer.Up()) {
        std::string title, buttons;
        std::vector<std::string> lines;
        float progress = -1.f;
        disc_offer.Prompt(&title, &lines, &buttons, &progress);
        if (title != last_title) {
          last_title = title, in_q = 0;
          std::fprintf(stderr, "disc test: %s%s%s\n", title.c_str(), lines.empty() ? "" : " - ",
                       lines.empty() ? "" : lines[0].c_str());
        }
        ++in_q;
        if (in_q == 20 && !disc_shots.empty()) {
          if (SDL_Surface* img = SDL_RenderReadPixels(ren, nullptr)) {
            SDL_SaveBMP(img, (disc_shots + std::to_string(++shots) + ".bmp").c_str());
            SDL_DestroySurface(img);
          }
        }
        const bool compressing = progress >= 0.f;
        const char want = asked < int(disc_test.size()) ? disc_test[asked] : 0;
        if (want && ((!compressing && in_q == 30 && want != 'c') || (compressing && want == 'c' && in_q == 120))) {
          ++asked;
          std::fprintf(stderr, "disc test: answer %c\n", want);
          if (disc_offer.Answer(want == 'y') && disc_game >= 0) go(disc_game, LastChoice(games[disc_game]));
        }
        if (compressing && in_q % 600 == 0) std::fprintf(stderr, "disc test: %s %.0f%%\n", lines[0].c_str(), progress * 100);
      } else if (frames > 2) {
        if (const std::string m = message; !m.empty()) std::fprintf(stderr, "disc test: message: %s\n", m.c_str());
        std::fprintf(stderr, "disc test: %s\n", pending >= 0 ? "the game would start now" : "no question up; nothing starts");
        running = false;
      }
    }
    if (!shot.empty() && frames >= std::max(90, script_last + 30) && (ldocs::Ready() || frames > 2000)) {
      if (!script.empty())
        std::fprintf(stderr, "state: sel %d id %s shelf %s view %s\n", sel, games.empty() ? "-" : games[sel].id,
                     settings::Str("shelf", "all").c_str(), settings::Str("view", "mosaic").c_str());
      if (!script.empty()) std::fprintf(stderr, "documents: picked %d, %s\n", doc_pick, ldocs::State().c_str());
      if (!script.empty()) std::fprintf(stderr, "high scores: %s\n", lscores::State().c_str());
      if (SDL_Surface* img = SDL_RenderReadPixels(ren, nullptr)) {
        SDL_SaveBMP(img, shot.c_str());
        SDL_DestroySurface(img);
      }
      running = false;
    }
    const uint64_t show_from = SDL_GetTicksNS();
    SDL_RenderPresent(ren);
    shown_ns = SDL_GetTicksNS() - show_from;
    if (frames == 60) update::Started(top);   // (an update's first start: it runs)
  }
  online::Close();
  if (!update_now) update::Started(top);
  ldocs::Shutdown();
  lview::Shutdown();
  lsound::Shutdown();
  SDL_DestroyRenderer(ren);
  SDL_DestroyWindow(win);
  SDL_Quit();
  if (update_now) {   // the new launcher; this one, unseen, puts things back if it does not come up
    std::freopen("NUL", "w", stderr);   // (its log is the new one's now)
    update::Watch(top, again);
  }
  return 0;
}
