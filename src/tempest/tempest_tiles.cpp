// tempest_tiles.cpp - see tempest_tiles.h. Taken from the Tempest Collection's launcher (src/tempest/launcher.cpp, not
// built here): its version choices, MissingGameFiles, FindT3kDisc, FindTxkPc, the OpenXR check, the PC beta's start
// and CardFor (the INFO text).
#include "tempest_tiles.h"

#define NOMINMAX
#include <windows.h>

#include <algorithm>
#include <cstdio>
#include <cstring>
#include <fstream>
#include <sstream>

#include "../launcher_win.h"
#include "../settings.h"
#include "../vr_runtime.h"
#include "t3k_compress.h"
#include "vita_pkg.h"

namespace fs = std::filesystem;

namespace ttiles {
namespace {

using lwin::UnderWine;

std::string Lower(std::string s) {
  for (char& c : s) c = char(std::tolower(static_cast<unsigned char>(c)));
  return s;
}
std::string Utf8(const fs::path& p) {
  const std::u8string u = p.u8string();
  return std::string(u.begin(), u.end());
}

// The launcher's folder (no trailing slash) and the Tempest programs' (build\tempest\ or a package's tempest\).
fs::path Root(const fs::path& base) { return base.has_filename() ? base : base.parent_path(); }
fs::path TempestDir(const fs::path& base) { return Root(base) / "tempest"; }
// Where the game files are looked for, as the programs search: beside them, their game\, and the repo's Tempest\.
std::vector<fs::path> GameDirs(const fs::path& base) {
  const fs::path t = TempestDir(base);
  return {t, t / "game", Root(base) / "library" / "Tempest", Root(base) / "Tempest", Root(base).parent_path() / "Tempest"};
}

const std::vector<Version> kT2k = {{"native", "NATIVE", "t2k"}, {"jaguar", "JAGUAR", "t2k"}};
// Tempest 2500, or Space Horse (the Tempest Collection's bonus mode): its own tile (owner 2026-12-14), started as
// native Tempest 2000 with --t2500 - inside, the tile "t2500" is Tempest 2000's version "t2500"
void SpaceHorse(std::string& g, std::string& v) {
  if (g == "t2500") g = "t2k", v = "t2500";
}
const std::vector<Version> kT3k = {};
const std::vector<Version> kTxk = {{"vita", "PS VITA", "txk"}, {"pc", "PC BETA", "txk_pc"}, {"vr", "PC BETA VR", "txk_pc"}};

// Tempest 3000's disc: the image (.iso, .mdf / .img) or the .nuz (compressed), as t3k.exe searches.
bool HaveT3kDisc(const fs::path& base) {
  for (const fs::path& d : GameDirs(base)) {
    std::error_code ec;
    for (auto& e : fs::directory_iterator(d, ec)) {
      const std::string ext = Lower(e.path().extension().string()), name = Lower(e.path().filename().string());
      if (name.find("tempest") == std::string::npos && name.find("t3k") == std::string::npos) continue;
      if (name.rfind("._", 0) == 0) continue;   // macOS metadata beside a copied file
      if (ext == ".iso" || ext == ".mdf" || ext == ".img" || ext == ".nuz") return true;
    }
  }
  return false;
}

// TxK's 2015 PC beta: the January 2015 TxK VR demo (TxK-DK2.exe) in a folder named "TxK VR Demo", run by Frogacuda's
// TxKLauncher.exe in that folder (github.com/Frogacuda/TxK-VR-Demo-OpenXR-and-2D-Mod).
fs::path FindTxkPc(const fs::path& base) {
  for (const fs::path& d : GameDirs(base)) {
    std::error_code ec;
    if (fs::exists(d / "TxK VR Demo" / "TxK-DK2.exe", ec)) return d / "TxK VR Demo";
  }
  return {};
}

// An OpenXR runtime is set up (a VR headset's software); LAUNCHER_FAKE_OPENXR=1 pretends there is one. Under Proton
// the registry always names Proton's own wineopenxr, which only passes VR on to a Linux OpenXR runtime: one must be
// set up on the Linux side (its active_runtime.json, seen through Wine's Z: drive).
bool LinuxOpenXrRuntime() {
  std::vector<fs::path> homes;
  if (const char* w = std::getenv("WINEHOMEDIR")) {   // "\\??\\Z:\\home\\deck"
    std::string h = w;
    if (h.rfind("\\??\\", 0) == 0) h = h.substr(4);
    homes.push_back(h);
  }
  if (const char* u = std::getenv("USER")) homes.push_back(fs::path("Z:\\home") / u);
  std::vector<fs::path> files;
  if (const char* x = std::getenv("XDG_CONFIG_HOME"); x && *x == '/') files.push_back(fs::path("Z:") / x / "openxr/1/active_runtime.json");
  for (const fs::path& h : homes) files.push_back(h / ".config" / "openxr" / "1" / "active_runtime.json");
  files.push_back("Z:\\etc\\xdg\\openxr\\1\\active_runtime.json");
  for (const fs::path& f : files) {
    std::error_code ec;
    if (fs::exists(f, ec)) return true;
  }
  return false;
}
bool OpenXrRuntime() {
  const char* fake = std::getenv("LAUNCHER_FAKE_OPENXR");
  if ((fake && std::strcmp(fake, "reg") != 0) || std::getenv("XR_RUNTIME_JSON")) return true;
  wchar_t buf[1024] = {};
  DWORD size = sizeof(buf);
  const bool reg = fake || (RegGetValueW(HKEY_LOCAL_MACHINE, L"SOFTWARE\\Khronos\\OpenXR\\1", L"ActiveRuntime",
                                         RRF_RT_REG_SZ, nullptr, buf, &size) == ERROR_SUCCESS && buf[0]);
  if (!reg) return vrrt::SteamVrHere();   // (none named: SteamVR's is given to it at its start)
  return !UnderWine() || LinuxOpenXrRuntime();
}

// A key = value from another program's settings file (the PC beta helper's own txkpc_settings.txt), or def.
std::string FileSetting(const fs::path& file, const std::string& key, const std::string& def) {
  std::ifstream f(file);
  std::string line;
  auto trim = [](std::string t) {
    while (!t.empty() && std::isspace(static_cast<unsigned char>(t.back()))) t.pop_back();
    size_t i = 0;
    while (i < t.size() && std::isspace(static_cast<unsigned char>(t[i]))) ++i;
    return t.substr(i);
  };
  while (std::getline(f, line)) {
    if (const size_t h = line.find('#'); h != std::string::npos) line.resize(h);
    const size_t eq = line.find('=');
    if (eq != std::string::npos && trim(line.substr(0, eq)) == key) return trim(line.substr(eq + 1));
  }
  return def;
}

// Under Wine (the Steam Deck): an override for the programs started from here, and Wine's per-program DLL setting in
// the prefix's registry (the environment way did not reach the PC beta's game on the Deck - the owner, 2026-12-04).
void WineEnvOverride(const wchar_t* add) {
  if (!UnderWine()) return;
  std::vector<wchar_t> b(32768);
  const bool had = GetEnvironmentVariableW(L"WINEDLLOVERRIDES", b.data(), DWORD(b.size())) > 0;
  const std::wstring now = had && b[0] ? std::wstring(add) + L";" + b.data() : std::wstring(add);
  SetEnvironmentVariableW(L"WINEDLLOVERRIDES", now.c_str());
}
std::string WineAppOverride(const wchar_t* exe, const wchar_t* dll, const wchar_t* order) {
  if (!UnderWine()) return {};
  const std::wstring key = std::wstring(L"Software\\Wine\\AppDefaults\\") + exe + L"\\DllOverrides";
  HKEY k = nullptr;
  LONG r = RegCreateKeyExW(HKEY_CURRENT_USER, key.c_str(), 0, nullptr, 0, KEY_SET_VALUE, nullptr, &k, nullptr);
  if (r == ERROR_SUCCESS) {
    r = RegSetValueExW(k, dll, 0, REG_SZ, reinterpret_cast<const BYTE*>(order),
                       DWORD((std::wcslen(order) + 1) * sizeof(wchar_t)));
    RegCloseKey(k);
  }
  return Utf8(fs::path(key)) + " " + Utf8(fs::path(dll)) + (r == ERROR_SUCCESS ? ": ok\n" : ": error\n");
}

// Space Horse's info page (owner 2026-12-14: "how it works mixing T2K and VLM1"; the Tempest NOTES, 2026-12-09)
const char* const kSpaceHorse[] = {
    "TEMPEST 2500, OR SPACE HORSE is this collection's bonus mode, made in December 2026: two of Jeff Minter's Jaguar "
    "programs played at once. Native Tempest 2000 runs the game; behind its web, in place of the starfield, runs the "
    "VLM-1 - the Virtual Light Machine built into the Jaguar CD (1995), Jeff's light synth - fed by the game's own "
    "music, so the soundtrack plays the lights.",
    "\x01" "THE LIGHT SYNTH",
    "The VLM is Lightsynth's native rebuild of Jeff's original code, read from VirtualLightMachine.jag. Each web gets "
    "an effect of its own, picked at random; Y swaps it for another. The few effects found too much to play over are "
    "never picked. Bonus rounds keep the game's own look.",
    "The claw plays it too: moving around the web works the VLM's own d-pad, so 34 of its 81 effects bend, turn "
    "or shift as you move.",
    "\x01" "THE WEB AND THE WARP",
    "The web is drawn see-through so the light synth shows inside it (\"Web translucency\" in the settings, 30% at "
    "first). Leaving a web, the light synth falls into a black hole around the warp tunnel and slams back with a "
    "small overshoot as the next web arrives.",
    "\x01" "WHAT IT NEEDS",
    "The Tempest 2000 cartridge and VirtualLightMachine.jag (free: mwenge's VLM releases on GitHub, built from the "
    "published source) in the game folder. Controls, settings and saves are native Tempest 2000's own.",
    "\x01" "CREDITS",
    "Native Tempest 2000 by Frogacuda and jedeyesniv; the light synth layer by jedeyesniv. Tempest "
    "2000 and the VLM-1 by Jeff Minter."};
std::vector<std::string> CardFor(const std::string& id, const std::string& variant) {
  const std::string mouse_tempest =
      "|SPINNER / MOUSE: turns the claw; left click fires, right click jumps, middle click is the Superzapper.";
  const std::string settings_line = "|BACK (or ESC): the settings menu, where every button and key can be changed.";
  if (id == "t2k") {
    std::vector<std::string> c = {
        "Jeff Minter's Tempest 2000 (Llamasoft, Atari Jaguar, 1994) took the arcade game and turned it up to eleven: "
        "jumping, power-ups, an AI droid, particle explosions, warp bonus rounds between the webs, and a pounding "
        "techno soundtrack by Imagitec Design. It is still the game the Jaguar is best remembered for.",
        "It has four games: Tempest 2000 itself, Tempest Plus (with a droid on your side), Traditional Tempest (the "
        "arcade rules) and Tempest Duel, two players fighting on one web."};
    if (variant == "JAGUAR")
      c.push_back("JAGUAR: the cartridge itself, emulated (Virtual Jaguar), with our Remaster renderer drawing the "
                  "web, the shapes and the effects natively in high resolution at your screen's refresh rate.");
    else
      c.push_back("NATIVE: the cartridge's own code rebuilt as a PC program by Frogacuda and jedeyesniv - no "
                  "emulator - with the Remaster graphics, smooth motion at any refresh rate and the full set of "
                  "settings. The Jaguar version is one press of X away.");
    c.insert(c.end(), {"# CONTROLS",
                       "|PAD: left stick or d-pad moves the claw; A fires; X or RT jumps; B or RB is the Superzapper; "
                       "Y is the Option button; START pauses; LB changes the camera view.",
                       "|KEYBOARD: arrows move; Z fires; X jumps; C is the Superzapper; O Option; P or ENTER pauses; V "
                       "the camera view."});
    if (variant != "JAGUAR")
      c.push_back("|TWO PLAYERS (Tempest Duel and the two-player games): plug in a second pad.");
    c.push_back(mouse_tempest);
    c.push_back(settings_line);
    return c;
  }
  if (id == "t3k") {
    return {"Tempest 3000 (Llamasoft, 2000) was made for VM Labs' Nuon, a games chip built into a handful of DVD "
            "players. Few people ever played it on the hardware: the Nuon never caught on, and the game became a "
            "cult rarity with its own light-synth-driven look and a long, fast campaign.",
            "Here: Frogacuda's native reconstruction of the game's code (see his OpenMinotaur project), drawn by our "
            "GPU renderer in high resolution - no Nuon emulator needed, only the game's disc as a file.",
            "# CONTROLS",
            "|PAD: left stick moves the claw; A fires; B is the Superzapper; RB jumps; X / Y / LT / RT are the Nuon's "
            "C buttons; LB is the Nuon button; START starts and pauses.",
            "|KEYBOARD: arrows move; Z fires; X is the Superzapper; E jumps; J / I / K / L the C buttons; Q the L "
            "button; TAB the Nuon button; ENTER start; V the camera view.",
            "|TWO PLAYERS take turns on one pad.",
            mouse_tempest, settings_line};
  }
  if (id == "sg") {
    return {"Space Giraffe (Llamasoft, Xbox 360 Live Arcade 2007, PC 2008) is not Tempest - says Jeff - though it "
            "looks like it: a web, a claw-like Giraffe and things climbing up the lanes. But the Giraffe can bull "
            "enemies off the rim, a power zone rewards risk, and the screen is a wall of light synth effects you "
            "learn to read.",
            "Here: your own copy (Steam, or another store's), started with a small helper that gives it borderless "
            "full screen at your desktop's resolution and refresh rate, picks English and your flavour (ACID or "
            "NUXX, X on its tile), and adds a stick deadzone for its menus.",
            "# CONTROLS",
            "|The game's own pad and keyboard controls, as its menus show them."};
  }
  if (id == "txk") {
    if (variant.rfind("PC BETA", 0) == 0)
      return {"TxK was due on PC and consoles after the PS Vita; those versions were never released. In January "
              "2015 Llamasoft put out a free VR demo for the Oculus Rift DK2, the last PC TxK there was.",
              "Frogacuda found it and opened it up: his TxKLauncher runs it on a normal monitor in 2D or in today's "
              "VR headsets (OpenXR), and he gave it to this collection. Our helper adds a settings menu (BACK), "
              "remapping, save states, the PS Vita's camera, warps and bonus rounds, and spinner / mouse controls.",
              "# CONTROLS",
              "|PAD: left stick or d-pad moves the claw; A fires; B is the Superzapper; RT jumps; LT holds the "
              "claw; START pauses.",
              "|KEYBOARD: arrows move; Z fires; X is the Superzapper; W jumps; Q holds; ENTER pauses.",
              "|SPINNER / MOUSE: turns the claw; left click fires, right click jumps, middle click is the "
              "Superzapper (all five buttons can be changed).",
              "|BACK: the settings menu, where every button and key can be changed.",
              "|IN VR: BACK opens the menu in the headset; LB recentres the view; RB is the game's own BACK."};
    return {"TxK (Llamasoft, PS Vita, 2014) was Jeff Minter's next tube shooter after Space Giraffe, made for the "
            "Vita's bright OLED screen: smooth, fast and colourful, with a 100-level campaign, a pure score mode and "
            "a soundtrack of rave anthems. A dispute with Atari over its likeness to Tempest stopped the PC and "
            "console versions; Llamasoft went on to make Tempest 4000 for Atari instead.",
            "Here: the PS Vita game, emulated (Vita3K), with the on-screen prompts showing your pad's buttons, "
            "spinner / mouse controls, your own player name on the score boards, and the 2015 PC beta one press of "
            "X away.",
            "# CONTROLS",
            "|PAD: left stick or d-pad moves the claw; A fires; B is the Supertapper (the smart bomb); RT jumps; LT "
            "holds the claw; START pauses; LB is the Vita's SELECT.",
            "|KEYBOARD: arrows move; Z fires; X is the Supertapper; W jumps; Q holds; ENTER start; TAB select.",
            "|TOUCH: a tap on the screen (or a left click, with the mouse controls off) is the Supertapper too.",
            "|SPINNER / MOUSE: turns the claw; left click fires, right click jumps, middle click is the "
            "Supertapper (each button can be changed).",
            settings_line};
  }
  if (id == "t4k") {
    return {"Tempest 4000 (2018) is Llamasoft's tube shooter made for Atari, the owner of Tempest, after TxK: the "
            "TxK style of play in Tempest's name, with 100 webs, classic Tempest enemies and online score boards.",
            "Here: your own copy (Steam, or another store's), started with a small helper that adds spinner / mouse "
            "controls (set up in this launcher's settings, BACK) and keeps the launcher's pad when you come back.",
            "# CONTROLS",
            "|PAD: the game's own: left stick moves the claw; A fires; B is the Superzapper; RT jumps.",
            "|KEYBOARD: the game's own keys. To change them, hold SHIFT while the game starts: its start-up "
            "window comes back, with Configure Keyboard.",
            "|SPINNER / MOUSE: turns the claw; left click fires, right click jumps, middle click is the "
            "Superzapper (set in the launcher's settings)."};
  }
  return {};
}

}  // namespace

bool IsTile(const char* id) {
  return !std::strcmp(id, "t2k") || !std::strcmp(id, "t2500") || !std::strcmp(id, "t3k") || !std::strcmp(id, "txk");
}

const std::vector<Version>& Versions(const char* id) {
  static const std::vector<Version> none;
  return !std::strcmp(id, "t2k") ? kT2k : !std::strcmp(id, "txk") ? kTxk : !std::strcmp(id, "t3k") ? kT3k : none;
}

fs::path Exe(const fs::path& base, const char* id, const char* version) {
  std::string g = id, v = version ? version : "";
  SpaceHorse(g, v);
  const fs::path t = TempestDir(base);
  if (g == "t2k") return t / (v == "jaguar" ? "t2k.exe" : "t2k_native.exe");
  if (g == "t3k") return t / "t3k.exe";
  if (g == "txk" && (v == "pc" || v == "vr")) {
    const fs::path d = FindTxkPc(base);
    return d.empty() ? fs::path() : d / "TxKLauncher.exe";
  }
  return t / "txk.exe";
}

std::string Missing(const fs::path& base, const char* id, const char* version, std::vector<std::string>* help) {
  std::string g = id, v = version ? version : "";
  SpaceHorse(g, v);
  const fs::path t = TempestDir(base);
  const std::string where = "    the Game Files folder (beside the launcher, or the one in its settings)";
  std::error_code ec;
  if (g == "txk" && (v == "pc" || v == "vr")) {
    const fs::path dir = FindTxkPc(base);
    if (dir.empty()) {
      *help = {"Needs the January 2015 TxK VR demo (TxK-DK2.exe) in a folder named \"TxK VR Demo\"",
               "in the game files folder:", where, "(or X: the PS Vita version)"};
      return "game files needed";
    }
    if (!fs::exists(dir / "TxKLauncher.exe", ec)) {
      *help = {"Needs Frogacuda's TxKLauncher.exe (github.com/Frogacuda/", "TxK-VR-Demo-OpenXR-and-2D-Mod) in",
               "    " + Utf8(dir)};
      return "TxKLauncher.exe not found";
    }
    if (!fs::exists(t / "txkpc" / "xinput1_3.dll", ec)) {
      *help = {"Build it: build.bat (tools\\tempest\\build_txkpc_helper.bat)."};
      return "the PC beta's helper not found";
    }
    if (v == "vr" && !OpenXrRuntime()) {
      *help = {"VR needs a headset and its OpenXR runtime set up (SteamVR, Meta Quest",
               "Link, Windows Mixed Reality ...; the headset's app makes it the active one).",
               "(or X: PC BETA on the monitor)"};
      return "no VR runtime";
    }
    return "";
  }
  const fs::path exe = Exe(base, id, version);
  if (!fs::exists(exe, ec)) {
    *help = {"Build it: build.bat."};
    return exe.filename().string() + " not found";
  }
  auto any = [&](auto pred) {
    for (const fs::path& d : GameDirs(base))
      for (auto& e : fs::directory_iterator(d, ec))
        if (pred(e)) return true;
    return false;
  };
  if (g == "t2k") {
    const bool cart = any([](const fs::directory_entry& e) {
      const std::string ext = Lower(e.path().extension().string()), name = Lower(e.path().filename().string());
      return (ext == ".jag" || ext == ".j64" || ext == ".rom") && name.rfind("._", 0) != 0 &&
             name.find("tempest") != std::string::npos;
    });
    if (!cart) {
      *help = {"Needs the Tempest 2000 cartridge image (.jag or .j64, the name", "containing \"Tempest\") in:", where};
      return "game files needed";
    }
    if (v == "t2500" && !any([](const fs::directory_entry& e) {
          return Lower(e.path().filename().string()) == "virtuallightmachine.jag";
        })) {
      *help = {"Download VirtualLightMachine.jag from mwenge (free, built from the published",
               "VLM source): github.com/mwenge/vlm/releases - and put it in:", where,
               "(or X: Tempest 2000 without the light synth)"};
      return "game files needed";
    }
    return "";
  }
  if (g == "t3k") {
    if (HaveT3kDisc(base)) return "";
    *help = {"Needs the Tempest 3000 disc image (.iso or .mdf, or the compressed .nuz;", "the name containing \"Tempest\") in:", where};
    return "game files needed";
  }
  if (g == "txk") {
    const std::vector<fs::path> dirs = GameDirs(base);
    auto is_game = [](const fs::directory_entry& e) {
      return e.is_directory() && e.path().filename().string().rfind("PCS", 0) == 0 &&
             fs::exists(e.path() / "eboot.bin") && fs::exists(e.path() / "sce_sys" / "param.sfo");
    };
    // A Vitamin dump (its loader sce_module\steroid.suprx): Vita3K refuses it.
    auto vitamin = [](const fs::directory_entry& e) { return fs::exists(e.path() / "sce_module" / "steroid.suprx"); };
    bool game = any([&](const fs::directory_entry& e) { return is_game(e) && !vitamin(e); });
    if (!game) {   // TxK's PSN package (vita_pkg.h): fine with its licence beside it (or installed)
      vitapkg::Info info;
      const fs::path pkg = vitapkg::FindTxK(dirs, &info);
      if (!pkg.empty()) {
        if (!vitapkg::FindLicence(pkg, info, t / "system" / "vita3k").empty()) {
          game = true;
        } else {
          const std::string stem = pkg.stem().string();
          *help = {"TxK's package (" + info.title_id + ") needs its licence: the zRIF text in a file named",
                   "    " + (stem.size() > 40 ? stem.substr(0, 40) + "..." : stem) + ".zrif",
                   "(any name is fine if it is the only .zrif there), or its work.bin / .rif licence,",
                   "next to the package in:", where};
          return "licence needed";
        }
      }
    }
    if (!game && any([&](const fs::directory_entry& e) { return is_game(e) && vitamin(e); })) {
      *help = {"A Vitamin dump (sce_module\\steroid.suprx): Vita3K can't run it.",
               "Make a NoNpDrm / FAGDec dump (or use the .pkg + zRIF key)", "and put its folder (e.g. PCSB00494) in:", where};
      return "unsupported game dump";
    }
    bool firmware = fs::exists(t / "system" / "vita3k" / "vs0", ec);
    for (const fs::path& d : dirs) firmware = firmware || fs::exists(d / "vita_firmware" / "PSVUPDAT.PUP", ec);
    help->clear();
    if (!game) help->push_back("Needs the TxK game folder (with eboot.bin; not a Vitamin dump) or its .pkg + .zrif");
    if (!firmware) {
      help->push_back(std::string(game ? "Needs" : "and") + " the Vita firmware PSVUPDAT.PUP + font PSP2UPDAT.PUP");
      help->push_back("(both free from Sony's site) in vita_firmware\\");
    }
    if (help->empty()) return "";
    help->push_back("in" + where);
    return "game files needed";
  }
  return "";
}

std::vector<std::string> Notes(const char* id, const char* version) {
  if (!std::strcmp(id, "t2500")) {   // Space Horse: its own card
    std::vector<std::string> out = {"\x01" "HOW IT WORKS"};
    for (const char* line : kSpaceHorse) out.push_back(line);
    return out;
  }
  const std::string v = version ? version : "";
  const std::string variant = v == "t2500" ? "TEMPEST 2500" : v == "jaguar" ? "JAGUAR" : v == "pc" ? "PC BETA"
                            : v == "vr" ? "PC BETA VR" : v == "vita" ? "PS VITA" : "NATIVE";
  std::vector<std::string> out = {"\x01" "HISTORY"};
  for (const std::string& c : CardFor(id, variant)) {
    if (c.rfind("# ", 0) == 0) out.push_back("\x01" + c.substr(2));
    else if (!c.empty() && c[0] == '|') out.push_back(c.substr(1));
    else out.push_back(c);
  }
  return out.size() > 1 ? out : std::vector<std::string>{};
}

// The Tempest programs' shared settings (userdata\settings.txt): the Tempest Collection's own launcher writes it with
// fullscreen = 1 on its first start, and t2k_native.exe reads fullscreen from it with 0 as its default. Folded in, that
// launcher never runs: a fresh play folder had no line, so T2K opened as a 960 x 720 window - 4:3 on the Steam Deck,
// the window scaled to fit (owner 2026-12-17). The line is added when there isn't one; a choice made (F11) is kept.
void SeedFullscreen(const fs::path& udir) {
  std::error_code ec;
  const fs::path file = udir / "settings.txt";
  std::string text;
  if (std::ifstream f(file, std::ios::binary); f) text.assign(std::istreambuf_iterator<char>(f), {});
  std::istringstream lines(text);
  for (std::string line; std::getline(lines, line);) {
    const size_t k = line.find_first_not_of(" \t");
    if (k != std::string::npos && line.compare(k, 10, "fullscreen") == 0 &&
        line.find_first_not_of(" \t", k + 10) != std::string::npos && line[line.find_first_not_of(" \t", k + 10)] == '=')
      return;
  }
  fs::create_directories(udir, ec);
  std::ofstream f(file, std::ios::binary | std::ios::app);
  if (!text.empty() && text.back() != '\n') f << "\n";
  f << "\n# 1 = start fullscreen (F11 toggles and remembers). (added by the launcher: the Tempest launcher's default)\n"
       "fullscreen = 1\n";
}

bool Prepare(const fs::path& base, const char* id, const char* version, Command* out, std::string* error) {
  std::string g = id, v = version ? version : "";
  SpaceHorse(g, v);
  const fs::path t = TempestDir(base);
  *out = {};
  SeedFullscreen(t / "userdata");
  if (!(g == "txk" && (v == "pc" || v == "vr"))) {
    out->exe = Exe(base, g.c_str(), v.c_str());
    out->dir = t;
    if (v == "t2500") out->args = L"--t2500";
    return true;
  }
  // The 2015 PC beta: Frogacuda's launcher (monitor / VR), its data in the Tempest programs' userdata\txk_pc
  const bool vr = v == "vr";
  const fs::path dir = FindTxkPc(base), udir = t / "userdata";
  const fs::path vr_file = udir / "txk_pc_vr.txt";
  const bool srgb = vr && FileSetting(vr_file, "color", "auto") == "srgb";
  SetEnvironmentVariableW(L"TXK_OPENXR_SRGB", srgb ? L"1" : nullptr);   // (inherited by his launcher and its probe)
  std::wstring args = std::wstring(L"--launch ") + (vr ? L"vr" : L"monitor") + L" --source \"" + dir.wstring() +
                      L"\" --data-dir \"" + (udir / "txk_pc").wstring() + L"\"";
  // the settings its menu keeps for the next start (src/tempest/txkpc/txkpc_helper.cpp): the halo, the game speed
  const fs::path own = udir / "txkpc_settings.txt";
  if (FileSetting(own, "halo", "t4k") == "original" && fs::exists(dir / "Assets" / "TheDot64.dds"))
    args += L" --halo \"" + (dir / "Assets" / "TheDot64.dds").wstring() + L"\"";
  if (FileSetting(own, "gameplay_hz", "60") == "75") args += L" --gameplay-hz 75";
  // our helper (the menu on Back, the bindings, the volume): xinput1_3.dll into the game copy his launcher makes
  std::string log;
  std::error_code ec;
  const fs::path helper = t / "txkpc" / "xinput1_3.dll", game_dir = udir / "txk_pc" / "Game";
  log += "helper " + Utf8(helper) + (fs::exists(helper, ec) ? " found\n" : " NOT FOUND\n");
  if (fs::exists(helper, ec)) {
    fs::create_directories(game_dir, ec);
    fs::copy_file(helper, game_dir / "xinput1_3.dll", fs::copy_options::overwrite_existing, ec);
    log += "copied to " + Utf8(game_dir / "xinput1_3.dll") + ": " + (ec ? ec.message() : "ok") + "\n";
  }
  WineEnvOverride(L"xinput1_3=n,b");
  for (const wchar_t* game_exe : {L"TxK-Desktop.exe", L"TxK-Desktop.fixed.exe", L"TxK-Stereo-Capture.exe"})
    log += WineAppOverride(game_exe, L"xinput1_3", L"native,builtin");
  log += std::string("under Wine: ") + (UnderWine() ? "yes" : "no") + "\nrun " + Utf8(dir / "TxKLauncher.exe") + " " +
         Utf8(fs::path(args)) + "\n";
  fs::create_directories(udir / "logs", ec);
  if (std::FILE* f = _wfopen((udir / "logs" / "txk_pc_start.log").c_str(), L"wb")) {
    std::fwrite(log.data(), 1, log.size(), f);
    std::fclose(f);
  }
  out->exe = dir / "TxKLauncher.exe";
  out->args = args;
  out->dir = dir;
  out->ours = false;
  out->headset = vr;
  out->window = vr ? L"TxK-Stereo-Capture.exe" : L"TxK-Desktop.exe";
  (void)error;
  return true;
}

// (From the Tempest Collection's launcher, 2026-12-06: a player's PSVR2 through SteamVR - docs/tempest/NOTES.md)
fs::file_time_type VrLogTime(const fs::path& base) {
  std::error_code ec;
  const auto t = fs::last_write_time(TempestDir(base) / "userdata" / "txk_pc" / "openxr.log", ec);
  return ec ? fs::file_time_type{} : t;
}
bool VrColourRefused(const fs::path& base, fs::file_time_type before) {
  const fs::path udir = TempestDir(base) / "userdata", keep = udir / "txk_pc_vr.txt";
  if (VrLogTime(base) == before || FileSetting(keep, "color", "auto") == "srgb") return false;
  std::ifstream f(udir / "txk_pc" / "openxr.log", std::ios::binary);
  const std::string text((std::istreambuf_iterator<char>(f)), {});
  // (LAUNCHER_TEST_VR_RETRY_ON=<text>, tests: another line - without a headset it stops at "Enumerate runtime extensions")
  const char* test = std::getenv("LAUNCHER_TEST_VR_RETRY_ON");
  if (text.find(test ? test : "does not support the selected TxK projection color format") == std::string::npos) return false;
  std::ofstream o(keep, std::ios::binary | std::ios::trunc);
  o << "# TxK's PC beta in VR: srgb = the headset's runtime takes sRGB colour only (found by the launcher).\ncolor = srgb\n";
  o.close();
  return bool(o);   // (not kept: no second start, or it would go on for ever)
}

// ---- Tempest 3000's disc offer (the Tempest launcher's questions, as they were) ----
namespace {
struct T3kDisc { fs::path iso, nuz; };
// The image and the .nuz beside it, in the first folder (as t3k.exe searches) that has either.
T3kDisc FindT3kDisc(const fs::path& base) {
  for (const fs::path& d : GameDirs(base)) {
    std::error_code ec;
    fs::path iso, nuz;
    for (auto& e : fs::directory_iterator(d, ec)) {
      const std::string ext = Lower(e.path().extension().string());
      const std::string name = Lower(e.path().filename().string());
      if (name.find("tempest") == std::string::npos && name.find("t3k") == std::string::npos) continue;
      if (name.rfind("._", 0) == 0) continue;   // macOS metadata (AppleDouble) beside a copied file
      if ((ext == ".iso" || ext == ".mdf" || ext == ".img") && (iso.empty() || ext == ".iso")) iso = e.path();
      if (ext == ".nuz") nuz = e.path();
    }
    if (!iso.empty()) return {iso, fs::path(iso).replace_extension(".nuz")};
    if (!nuz.empty()) return {{}, nuz};
  }
  return {};
}
}  // namespace

enum class Ask { None, Compress, Compressing, Delete };
struct DiscOffer::State {
  Ask ask = Ask::None;
  bool on_start = true;
  T3kDisc disc;
  bool iso = false, nuz = false;
  double iso_mb = 0;
  int links = 1;
  fs::path sndfile;
  std::unique_ptr<t3kc::Job> job;
  std::string message;
  void Look(const fs::path& base) {
    disc = FindT3kDisc(base);
    std::error_code ec;
    iso = !disc.iso.empty() && fs::exists(disc.iso, ec);
    nuz = !disc.nuz.empty() && fs::exists(disc.nuz, ec);
    if (iso) {
      iso_mb = double(fs::file_size(disc.iso, ec)) / 1e6;
      links = t3kc::LinkCount(disc.iso);
    }
    sndfile = TempestDir(base) / "libsndfile_x64.dll";
  }
};

DiscOffer::DiscOffer() : s_(std::make_unique<State>()) {}
DiscOffer::~DiscOffer() = default;
bool DiscOffer::Up() const { return s_->ask != Ask::None; }

bool DiscOffer::CanCompress(const fs::path& base) const {
  if (s_->ask != Ask::None) return false;
  State look;
  look.Look(base);
  return look.iso && !look.nuz;
}

bool DiscOffer::Begin(const fs::path& base, bool on_start) {
  if (s_->ask != Ask::None) return true;
  s_->Look(base);
  s_->on_start = on_start;
#ifdef __ANDROID__   // (no libsndfile there to compress with: the image is played as it is)
  const bool can = false;
#else
  const bool can = true;
#endif
  if (can && s_->iso && !s_->nuz && (!on_start || settings::Num("t3k_offer_compress", 1) != 0)) s_->ask = Ask::Compress;
  else if (s_->iso && s_->nuz && on_start && settings::Num("t3k_offer_delete", 1) != 0) s_->ask = Ask::Delete;
  return s_->ask != Ask::None;
}

bool DiscOffer::Answer(bool yes) {
  State& s = *s_;
  if (s.ask == Ask::Compress) {
    if (yes) {
      s.job = std::make_unique<t3kc::Job>();
      t3kc::Start(s.job.get(), s.disc.iso, s.disc.nuz, s.sndfile);
      s.ask = Ask::Compressing;
      return false;
    }
    s.ask = Ask::None;
    if (s.on_start) settings::Save("t3k_offer_compress", "0");
    return s.on_start;
  }
  if (s.ask == Ask::Compressing) {
    if (!yes && s.job) s.job->cancel = true;
    return false;
  }
  if (s.ask == Ask::Delete) {
    if (yes) {
      std::error_code ec;
      fs::remove(s.disc.iso, ec);
      s.message = ec ? "could not delete the disc image: " + ec.message() : "deleted " + Utf8(s.disc.iso.filename());
      if (!ec && Lower(s.disc.iso.extension().string()) == ".mdf") {   // its .mds (the layout) is no use alone
        std::error_code ec2;
        fs::remove(fs::path(s.disc.iso).replace_extension(".mds"), ec2);
      }
    } else if (s.on_start) {
      settings::Save("t3k_offer_delete", "0");
    }
    s.ask = Ask::None;
    return s.on_start;
  }
  return false;
}

bool DiscOffer::Update() {
  State& s = *s_;
  if (s.ask != Ask::Compressing || !s.job || s.job->phase != 3) return false;
  s.job->worker.join();
  const bool ok = s.job->ok;
  std::string err;
  {
    std::lock_guard<std::mutex> l(s.job->m);
    err = s.job->error;
  }
  s.job.reset();
  if (ok) {
    s.nuz = true;
    if (!s.on_start || settings::Num("t3k_offer_delete", 1) != 0) {
      s.ask = Ask::Delete;
      return false;
    }
    s.ask = Ask::None;
    return s.on_start;
  }
  s.ask = Ask::None;
  s.message = "Tempest 3000 disc not compressed: " + err;
  return false;   // (failed or cancelled: the game does not start; A again plays the image)
}

void DiscOffer::Prompt(std::string* title, std::vector<std::string>* lines, std::string* buttons,
                       float* progress) const {
  const State& s = *s_;
  char mb[96];
  *progress = -1.f;
  if (s.ask == Ask::Compress) {
    std::snprintf(mb, sizeof mb, "%.0f MB -> ABOUT %.0f MB", s.iso_mb, s.iso_mb * 0.263);
    *title = "COMPRESS THE TEMPEST 3000 DISC?";
    *lines = {mb, "THE MUSIC BECOMES OGG VORBIS (ABOUT 260 KBPS).", "THE GAME ITSELF IS UNCHANGED. IT TAKES A MINUTE OR TWO."};
    *buttons = s.on_start ? "A  COMPRESS          B  NO - DON'T ASK AGAIN" : "A  COMPRESS          B  NOT NOW";
  } else if (s.ask == Ask::Compressing && s.job) {
    const int ph = s.job->phase, done = s.job->tracks_done, n = s.job->tracks;
    std::snprintf(mb, sizeof mb, "MUSIC TRACK %d OF %d", std::min(done + 1, n), n);
    *title = "COMPRESSING TEMPEST 3000...";
    *lines = {ph == 0 ? std::string(mb) : ph == 1 ? "WRITING THE NEW DISC..." : "CHECKING IT..."};
    *buttons = "B  CANCEL";
    *progress = 0.9f * done / float(n) + (ph >= 1 ? 0.05f : 0.f) + (ph >= 2 ? 0.05f : 0.f);
  } else if (s.ask == Ask::Delete) {
    std::snprintf(mb, sizeof mb, "DELETING IT FREES %.0f MB.", s.iso_mb);
    const std::string frees = s.links > 1
        ? "IT HAS " + std::to_string(s.links - 1) + " MORE NAME(S) ON THIS DISK: DELETING THIS ONE FREES NOTHING."
        : std::string(mb);
    *title = "DELETE THE ORIGINAL DISC IMAGE?";
    *lines = {Utf8(s.disc.iso.filename()), "THE COMPRESSED DISC IS PLAYED EITHER WAY.", frees};
    *buttons = s.on_start ? "A  DELETE          B  KEEP IT - DON'T ASK AGAIN" : "A  DELETE          B  KEEP IT";
  }
}

std::string DiscOffer::TakeMessage() {
  std::string m;
  m.swap(s_->message);
  return m;
}

}  // namespace ttiles
