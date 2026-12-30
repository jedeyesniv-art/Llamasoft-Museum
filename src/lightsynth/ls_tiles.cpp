// ls_tiles.cpp - see ls_tiles.h. The cards are the Lightsynth launcher's (src/lightsynth/ls_launcher.cpp Progs()),
// its manuals from Lightsynth\manuals\ up the tree (the game files), or lightsynth\manuals\ beside the programs.
#include "ls_tiles.h"

#include <windows.h>

#include <algorithm>
#include <cstring>
#include <fstream>
#include <map>

namespace fs = std::filesystem;

namespace lstiles {
namespace {

const Tile kTiles[] = {
    {"psychedelia", "psy", "lightsynth\\psychedelia.exe", "", true},
    {"colourspace", "csp", "lightsynth\\colourspace.exe", "", true},
    {"colourspace_st", "cst", "lightsynth\\Trip-A-Tron\\tripatron.exe", "--program=YAK.PRG --from-launcher=lightsynth", false},
    {"trip_a_tron", "trip", "lightsynth\\Trip-A-Tron\\tripatron.exe", "--program=TRIP.PRG --from-launcher=lightsynth", false},
    {"vlm", "vlm", "lightsynth\\vlm.exe", "", true},
    {"vlm2", "vlm2", "lightsynth\\vlm2.exe", "", true},
    {"neon", "neon", "lightsynth\\Neon\\neon.exe", "--neon_from_launcher=true", false},
    // (Neon Rev and the Lightshow: lightsynth.exe hosted - --from-launcher: it quits when they end)
    {"neon_rev", "nrev", "lightsynth\\lightsynth.exe", "--run=nrev", true},
    {"lightshow", "show", "lightsynth\\lightsynth.exe", "--lightshow", true},
};

struct CardText { const char* id; std::vector<std::string> text; };
const std::vector<CardText>& Cards() {
  static const std::vector<CardText> c = {
      {"psychedelia", {"Jeff Minter's first light synthesiser. Instead of a game, a joystick-driven instrument for light: move the "
        "cursor, hold fire, and a pattern of coloured pixels blooms out of it, mirrored by the symmetry you choose, "
        "pulsing and fading in trails. The keys load presets (patterns, speeds, pulse widths), switch the symmetry "
        "and the shape, and record and play back sequences.",
        "It came out on the Commodore 64 in 1984 (with versions for the VIC-20 and C16) as 'a light synthesiser' - "
        "meant to be played along to music on the stereo. Everything Jeff made in this line since grew from it.",
        "Here: the original disk on an emulated C64 (VICE). The music the PC plays can play it for you - moving "
        "the cursor, holding fire on the beats, choosing presets at breakdowns and drops - and the pad makes it an "
        "instrument: the right stick pushes pulse, slow-motion, rush and shrink out from the preset, the d-pad "
        "steps symmetry and shape, LB / RB the presets. Readouts beside the picture show what is on.",
        "Source: mwenge's commented disassembly (github.com/mwenge/psychedelia)."}},
      {"colourspace", {"The Atari 8-bit follow-up to Psychedelia. The same idea - a cursor that leaves mirrored, pulsing light - "
        "with much more to play: two dozen lightforms, explosion mode, trails up to 64 steps long, a choice of "
        "screen modes from chunky to fine, a strobe, and presets on the keys. It starts in its own demo until you "
        "touch the stick.",
        "Colourspace ST followed on the Atari ST in 1986, and Trip-A-Tron after that.",
        "Here: the original disk on an emulated Atari 800 (Atari800, Altirra's OS). As with Psychedelia, the music "
        "can play it or you can: the right stick pushes pulse, slow-motion, rush and shrink, the d-pad steps "
        "symmetry and lightform, B strobes while held, Y changes the screen mode.",
        "Source: mwenge's commented disassembly (github.com/mwenge/psychedelia)."}},
      {"colourspace_st", {"Colourspace on the Atari ST, and Jeff's first program for it - his first 68000 code, 'in those days there "
        "were no guru-books to help you figure it all out'. The mouse moves the light and the left button paints; "
        "six symmetries, eight pattern shapes, nine palettes, a starfield, strobes, and twenty presets, some with "
        "NeoChrome pictures as foregrounds and backdrops.",
        "It was one of the first ST products in 1986, and in 1991 Llamasoft released it as shareware as 'an "
        "excellent advertisement for Trip-A-Tron' - a lightsynth being hard to describe to anyone who has never "
        "seen one. Its readme is the manual below.",
        "Here: the shareware disk on our own ST machine, Trip-A-Tron's. The music the PC plays can move the light "
        "and choose presets, palettes and symmetries; the left stick moves it yourself, RT paints, LB / RB the "
        "presets, the d-pad symmetry and shape, A a surprise. Its strobes are softened to a glow."}},
      {"trip_a_tron", {"Jeff's big light synth for the Atari ST: two disks and a thick manual in a ring binder. Presets and demos "
        "on the keys, pop-up menus 'lightened by Jeff Minter's sense of humour', DEGAS and NEOchrome pictures that "
        "can be loaded and animated, and KML - a language of 120 commands for writing your own light shows.",
        "Its advert said it was 'not a sound to light program': it gave its users an interactive link between the "
        "ST and their imaginations, to enjoy along with music of all kinds. It became shareware in 1992.",
        "Here: the original disks on our own ST machine (from our Llamasoft on the ST project), with REACT TO "
        "MUSIC - the music the PC plays drives it, as the advert never promised - and the manual."}},
      {"vlm", {"Built into the Atari Jaguar CD: put in a music CD and the Virtual Light Machine turned it into light. The "
        "Jaguar's DSP listened to the CD (a fast Fourier transform of the audio) and its GPU drew one of 81 effects "
        "- nine banks of nine on the pad's keypad - reacting to the bass, the beats and the spectrum. A hidden "
        "tenth bank and an edit mode for making your own effects were left in for those who found them.",
        "It was the first light synth that listened by itself. A VLM-2 followed in 2000, inside Nuon DVD players.",
        "Here: the VLM rebuilt natively - every frame the same as the Jaguar's, checked against an emulated "
        "Jaguar - listening to the music the PC is playing in place of the CD drive, and as wide as your screen. "
        "D-pad: effect and bank, left stick steers the effect, Y random, Start automatic changes.",
        "Source: mwenge's reconstructed source (github.com/mwenge/vlm)."}},
      {"vlm2", {"The Virtual Light Machine's successor, written by Jeff Minter for VM Labs' Nuon - a media processor built "
        "into DVD players such as Samsung's DVD-N501. Put a music CD in the player and VLM-2 turned it into light: "
        "152 effects of feedback, flowing lines, discs and warps, steered by the music's spectrum and beats, the "
        "remote choosing effects and the controller's stick playing them.",
        "Here: VLM-2 rebuilt natively from what the player's firmware does - every effect drawn pixel for pixel as "
        "the N501 drew it, listening to the music the PC plays - then remastered: drawn again at the screen's "
        "resolution, 60 pictures a second and widescreen. The settings turn all that off for the Nuon's own 176 x "
        "120 picture. It needs a player's firmware, which you supply: the RCA DRC480N's (2002, the newest VLM-2 "
        "known, found by the Nuon Nerds) or the Samsung N501's update (nuon.zip, from nuon-dome.com).",
        "D-pad: effect (up / down ten at a time); both sticks: VLM-2's joystick, added together; Y random; A auto "
        "change; X beat detection; B remaster on / off.",
        "Thanks to MoparStephen's VLM2-Nuon research (github.com/MoparStephen/VLM2-Nuon)."}},
      {"neon", {"The music visualiser of the original Xbox 360 dashboard: play music on the console and Neon filled the "
        "screen with layered, feedback-driven light reacting to it - a hundred presets, with the pads able to "
        "steer layers live. For many people it was the first Jeff Minter light synth they ever saw.",
        "Here: Neon itself, running natively on the PC, "
        "listening to whatever the PC plays (or files dropped on its window), at full resolution and 60 frames a "
        "second. D-pad: preset and bank; Back: the readout; Esc twice quits."}},
      {"neon_rev", {"Gridrunner Revolution, Llamasoft's 2010 shooter for the PC, runs on Neon - the Xbox 360 dashboard's light "
        "synth, grown into a game engine - and carries 113 Neon scenes of its own: layered feedback, ribbons, "
        "tunnels and plasma, made for the PC five years after the dashboard.",
        "Here: those scenes alone, without the game, following whatever the PC plays. Neon Rev runs inside your "
        "own copy of Gridrunner Revolution (Steam): the launcher puts one small file of ours (d3d9.dll) beside the "
        "game while it runs and takes it away again afterwards. Nothing of the game is changed or shipped.",
        "RB / LB or the d-pad: scene (up / down: ten at a time); Y: a random one; left stick: turn the 3D shapes and tubes; right stick: fly in / out and turn; the triggers: stretch; Back: the settings "
        "(scenes on a timer, how strongly the music plays it)."}},
      {"lightshow", {"Forty years of Jeff Minter's light synths on one screen. The Lightshow runs them behind the scenes, each "
        "playing itself to the music the PC is playing, and cuts between them like a vision mixer: a new synth "
        "with a new look every so often, the next one always warming up out of sight.",
        "The music chooses the moment: a drop brings the next one in with a burst, a breakdown dissolves slowly "
        "into it, the end of a phrase crossfades or cuts on the beat.",
        "Any button or key brings you back here. How long each one stays on air and the captions are in the "
        "settings (Back)."}},
  };
  return c;
}

// A file the programs look for: beside the launcher's lightsynth\ (its folders, their game\), or in a Lightsynth\ up
// the tree (the repo's game files: Private\'s layout).
bool Have(const fs::path& base, const std::vector<std::string>& names, const std::vector<std::string>& subs) {
  std::error_code ec;
  std::vector<fs::path> dirs = {base / "lightsynth", base / "lightsynth" / "game"};
  for (const std::string& s : subs) dirs.push_back(base / "lightsynth" / s), dirs.push_back(base / "lightsynth" / s / "game");
  for (fs::path d = base; d.has_relative_path(); d = d.parent_path()) {
    dirs.push_back(d / "Lightsynth");
    for (const std::string& s : subs) dirs.push_back(d / "Lightsynth" / s);
    dirs.push_back(d / "library" / "Lightsynth");   // (a play folder's)
    for (const std::string& s : subs) dirs.push_back(d / "library" / "Lightsynth" / s);
    if (d == d.parent_path()) break;
  }
  for (const fs::path& d : dirs)
    for (const std::string& n : names)
      if (fs::exists(d / n, ec)) return true;
  return false;
}

}  // namespace

const Tile* Find(const char* id) {
  for (const Tile& t : kTiles)
    if (std::strcmp(t.id, id) == 0) return &t;
  return nullptr;
}

std::string Missing(const fs::path& base, const Tile& t, bool have_revolution, std::vector<std::string>* help) {
  std::error_code ec;
  const std::string p = t.prog;
  if (!fs::exists(base / t.exe, ec)) {
    *help = {p == "neon" ? "Build it: src\\lightsynth\\neon\\Tools\\package_portable.ps1, then build.bat."
                         : "Build it: build.bat."};
    return fs::path(t.exe).filename().string() + " not found";
  }
  auto files = [&](const std::string& what) {
    *help = {"Put it in the Game Files folder (beside the launcher, or the one chosen in its settings) - any name:", "    " + what};
    return std::string("game files needed");
  };
  if (p == "psy" && !Have(base, {"Psychedelia (1984)(Llamasoft).d64", "psychedelia.d64", "psychedelia.prg"}, {}))
    return files("Psychedelia (1984)(Llamasoft).d64");
  if (p == "csp" && !Have(base, {"Colourspace A.atr", "colourspace.atr", "colourspace.xex"}, {"Antic Colourspace"}))
    return files("Colourspace A.atr");
  if (p == "cst" && !Have(base, {"colour_space_llamasoft.msa"}, {"Trip-A-Tron\\game\\Colourspace ST", "ColourspaceST"}))
    return files("colour_space_llamasoft.msa");
  if (p == "trip" && !Have(base, {"TRIP1.TOS", "TRIP.PRG"}, {"Trip-A-Tron", "Trip-A-Tron\\game"}))
    return files("Trip-A-Tron\\ (its disks' files)");
  if (p == "vlm" && !Have(base, {"VirtualLightMachine.jag"}, {}))
    return files("VirtualLightMachine.jag");
  if (p == "vlm2" && !Have(base, {"vlm2.bin", "nuon.zip", "NUON.CD", "nuon.bin"}, {"VLM2"})) {
    *help = {"VLM-2 lives in a Nuon DVD player's firmware: the RCA DRC480N's (the newest VLM-2),",
             "or the Samsung DVD-N501's update.",
             "Download nuon.zip from www.nuon-dome.com/n501firmware.html",
             "and drop it on this window - no need to unzip it."};
    return "firmware needed";
  }
  if (p == "neon" && !Have(base, {"neon_core.xex"}, {"Neon"}) && !Have(base, {"dash.xex"}, {"Neon"})) {
    *help = {"Drop dash.xex, or the whole \"Xbox 360 Dashboard.zip\", on this window:",
             "the Internet Archive has it - archive.org/details/xbox360dashboardxexformat.",
             "Neon takes out only the part it needs (1.3 MB); the rest is left behind."};
    return "dashboard file needed";
  }
  if (p == "nrev") {
    if (!fs::exists(base / "lightsynth" / "Neon Rev" / "d3d9.dll", ec)) {
      *help = {"Build it: build.bat (src\\lightsynth\\neonrev\\build.bat)."};
      return "Neon Rev's d3d9.dll not found";
    }
    if (!have_revolution) {
      *help = {"Neon Rev runs inside your own Gridrunner Revolution (Llamasoft, 2009):",
               "install it from Steam (app 27810). Nothing of the game is changed or shipped."};
      return "Gridrunner Revolution needed";
    }
  }
  return "";
}

const std::vector<std::string>& Card(const char* id) {
  static const std::vector<std::string> none;
  for (const CardText& c : Cards())
    if (std::strcmp(c.id, id) == 0) return c.text;
  return none;
}

// (the Lightsynth launcher's LoadManuals: the pixel font is ASCII - typographic quotes and dashes become plain ones,
// anything else '?'; tabs four spaces)
const std::vector<std::string>& Manual(const fs::path& base, const char* id) {
  static std::map<std::string, std::vector<std::string>> cache;
  static const std::vector<std::string> none;
  const Tile* t = Find(id);
  if (!t) return none;
  if (auto it = cache.find(id); it != cache.end()) return it->second;
  std::vector<std::string>& lines = cache[id];
  std::error_code ec;
  fs::path file = base / "lightsynth" / "manuals" / (std::string(t->prog) + ".txt");
  for (fs::path d = base; !fs::exists(file, ec) && d.has_relative_path(); d = d.parent_path()) {
    file = d / "Lightsynth" / "manuals" / (std::string(t->prog) + ".txt");
    if (!fs::exists(file, ec)) file = d / "library" / "Lightsynth" / "manuals" / (std::string(t->prog) + ".txt");
    if (d == d.parent_path()) break;
  }
  std::ifstream f(file, std::ios::binary);
  if (!f) return lines;
  const std::string all((std::istreambuf_iterator<char>(f)), std::istreambuf_iterator<char>());
  std::string line;
  for (size_t k = 0; k < all.size(); ++k) {
    const unsigned char c = all[k];
    if (c == '\n') {
      lines.push_back(line);
      line.clear();
    } else if (c == '\r') {
    } else if (c == '\t') {
      line += "    ";
    } else if (c < 0x80) {
      line += char(c);
    } else if (c == 0xE2 && k + 2 < all.size() && uint8_t(all[k + 1]) == 0x80) {
      const uint8_t d = all[k + 2];
      line += d == 0x98 || d == 0x99 ? "'" : d == 0x9C || d == 0x9D ? "\"" : d == 0x93 || d == 0x94 ? "-"
            : d == 0xA6 ? "..." : "?";
      k += 2;
    } else if (c >= 0xC0) {
      line += '?';
      while (k + 1 < all.size() && (uint8_t(all[k + 1]) & 0xC0) == 0x80) ++k;
    } else {
      line += '?';
    }
  }
  if (!line.empty()) lines.push_back(line);
  return lines;
}

// (the Lightsynth launcher's DropInstall: the programs take the file in themselves, each writing only into its own
// game\; their output in userdata\logs\<id>_install.txt)
Drop::~Drop() {
  if (worker_.joinable()) worker_.join();
}

bool Drop::Start(const fs::path& base, const fs::path& file) {
  if (state_ == 1) return true;
  std::string ext = file.extension().string();
  std::transform(ext.begin(), ext.end(), ext.begin(), [](unsigned char c) { return char(std::tolower(c)); });
  struct Try { std::string id; fs::path exe; std::wstring arg; };
  const Try vlm2{"vlm2", base / "lightsynth" / "vlm2.exe", L"--install="};
  const Try neon{"neon", base / "lightsynth" / "Neon" / "neon.exe", L"--neon_install="};
  std::vector<Try> tries;
  if (ext == ".zip") tries = {vlm2, neon};
  else if (ext == ".cd" || ext == ".bin") tries = {vlm2};
  else if (ext == ".xex") tries = {neon};
  else return false;
  if (worker_.joinable()) worker_.join();
  state_ = 1;
  took_.clear();
  error_.clear();
  const fs::path logs = base / "userdata" / "logs";
  worker_ = std::thread([this, tries, file, logs] {
    std::error_code ec;
    fs::create_directories(logs, ec);
    std::string last_error;
    for (const Try& t : tries) {
      if (!fs::exists(t.exe, ec)) continue;
      const fs::path out = logs / (t.id + "_install.txt");
      SECURITY_ATTRIBUTES sa{sizeof(sa), nullptr, TRUE};
      HANDLE h = CreateFileW(out.c_str(), GENERIC_WRITE, FILE_SHARE_READ, &sa, CREATE_ALWAYS, 0, nullptr);
      STARTUPINFOW si{sizeof(si)};
      si.dwFlags = STARTF_USESTDHANDLES;
      si.hStdOutput = si.hStdError = h;
      PROCESS_INFORMATION pi{};
      std::wstring cmd = L"\"" + t.exe.wstring() + L"\" \"" + t.arg + file.wstring() + L"\"";
      DWORD code = DWORD(-1);
      if (CreateProcessW(t.exe.c_str(), cmd.data(), nullptr, nullptr, TRUE, CREATE_NO_WINDOW, nullptr,
                         t.exe.parent_path().c_str(), &si, &pi)) {
        WaitForSingleObject(pi.hProcess, INFINITE);
        GetExitCodeProcess(pi.hProcess, &code);
        CloseHandle(pi.hProcess);
        CloseHandle(pi.hThread);
      }
      if (h != INVALID_HANDLE_VALUE) CloseHandle(h);
      std::ifstream f(out);
      std::string line, last;
      while (std::getline(f, line))
        if (!line.empty()) last = line;
      if (code == 0) {
        took_ = t.id == "neon" ? "neon" : "vlm2";
        state_ = 2;
        return;
      }
      last_error = (t.id == "neon" ? "Neon: " : "VLM-2: ") + (last.empty() ? std::string("it couldn't use that file") : last);
    }
    error_ = tries.size() > 1 ? "that file is neither Neon's dashboard nor a VLM-2 player's firmware" : last_error;
    state_ = 3;
  });
  return true;
}

}  // namespace lstiles
