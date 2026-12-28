// minotaur.cpp - the Minotaur Project's games for the launcher (minotaur.h).
#include "minotaur/minotaur.h"

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <system_error>

#define NOMINMAX
#define WIN32_LEAN_AND_MEAN
#include <winsock2.h>
#include <ws2tcpip.h>

#include <SDL3/SDL.h>

#include "../../third_party/qrcodegen/qrcodegen.hpp"
#include "menu.h"
#include "pixfont.h"
#include "settings.h"

namespace fs = std::filesystem;

namespace minotaur {
namespace {

// Each game's line from Minotaur Project Remastered's touchHLE_options.txt (2026-12-11), as the owner played them,
// minus --fullscreen, --volume=, --deadzone= and --left-stick-tilt= (our settings) and with the pictures it names
// taken from Minotaur\ ({dir}). Common to all: --alloc-padding=16 (the games' mixers read past their blocks: pops),
// --device-family=ipad, --dpi-aware, --sharp-scaling, --record-scores, --record-achievements.
// --outside-touches=left,top,right,bottom (2026-12-28): a finger beside the picture (a phone's bars) counts too, landing
// this far in from the picture's edges - each game's own, where none of its buttons are (PORTING-NOTES.md).
constexpr const char* kCommon =
    "--alloc-padding=16 --device-family=ipad --dpi-aware --sharp-scaling --record-scores --record-achievements";
const Game kGames[] = {
    {"mino_rescue", "uk.co.llamasoft.minorescue", "minotaurrescue.ipa",
     "--fake-classes=OF --audio-resampler=bsinc24 --ambient-bars --rescue-pad --rescue-turn-fix "
     "--disable-analog-stick-tilt-controls --outside-touches=40,300,40,210",
     nullptr, "Glow of the picture", 1.0, 0.18, kRescue},
    {"mino_gridrunner", "uk.co.llamasoft.gridrunner", "gridrunner.ipa",
     "--disable-analog-stick-tilt-controls --stick-to-icade --icade-analog=0.12,1.782 --mouse-to-swipe=1 "
     "--swipe-origin=384,620 --button-to-touch=A,384,800 --button-to-touch=Y,384,432 --button-to-touch=X,384,432 "
     "--button-to-touch=DPadLeft,58,432 --button-to-touch=DPadRight,710,432 --button-to-touch=Start,384,307 "
     "--button-to-rotate=RightShoulder --rotate-three-ways --upright-landscape-right --exit-button=Back "
     "--landscape-button-to-touch=Start,512,285 --nearest-present --nearest-textures --smooth-render-textures "
     "--bezel={dir}/gridrunner_bezel.png --move-to-margin=60,6,190,62 --move-to-margin=250,6,295,62 "
     "--move-to-margin=600,6,168,62 --quit-button=B --speed-adjust "
     "--outside-touches=40,1010,40,8",
     "gridrunner_bezel.png", "Gridrunner art", 1.0, 0.18, kStick | kSpeed},
    {"mino_minotron", "uk.co.llamasoft.minotron", "minotron2112.ipa",
     "--fake-classes=OF --audio-resampler=bsinc24 --ambient-bars --minotron-pad --disable-analog-stick-tilt-controls "
     "--speed-adjust --outside-touches=40,300,40,170",
     nullptr, "Glow of the picture", 1.0, 0.18, kSpeed},
    {"mino_deflex", "uk.co.llamasoft.deflex", "deflex.ipa",
     "--ambient-bars --deflex-pad --disable-analog-stick-tilt-controls --fake-classes=OF "
     "--outside-touches=90,655,90,113",
     nullptr, "Glow of the picture", 1.0, 0.18, 0},
    {"mino_goatup", "uk.co.llamasoft.Goat", "goatup.ipa",
     "--fake-classes=OF --goat-pad --starfield-bars --outside-touches=40,1010,40,8",
     nullptr, "Falling stars", 1.0, 0.12, kStick | kTilt},
    {"mino_minos", "uk.co.llamasoft.minos", "cavernsofminos.ipa",
     "--stick-to-icade --minos-pad --right-stick-tilt --fake-classes=OF --edge-bars=10 "
     "--edge-bars-texture={dir}/minos_wall.png,2.6 --ambient-bars --outside-touches=40,890,40,129",
     "minos_wall.png", "The cavern walls", 1.0, 0.18, kStick},
    {"mino_fiveaday", "uk.co.llamasoft.tp", "fiveaday.ipa",
     "--stick-to-icade --button-to-touch=A,384,512 --button-to-touch=Start,384,150 --exit-button=Back "
     "--bezel={dir}/fiveaday_bezel.png --fake-classes=OF --quit-button=B --outside-touches=40,1010,40,8",
     "fiveaday_bezel.png", "Five A Day art", 1.0, 0.18, kStick},
    {"mino_superoxwars", "uk.co.llamasoft.sf", "superoxwars.ipa",
     "--stick-to-icade --icade-analog=0.18,1.2 --button-to-touch=A,384,748 --button-to-touch=Start,384,135 "
     "--exit-button=Back --audio-resampler=bsinc24 --bezel={dir}/superoxwars_bezel.png --quit-button=B "
     "--speed-adjust --outside-touches=40,1010,40,8",
     "superoxwars_bezel.png", "Mega Drive splash art", 1.0, 0.18, kStick | kSpeed},
    {"mino_goatup2", "co.uk.llamasoft.Grunt", "goatup2.ipa",
     "--audio-resampler=bsinc24 --goat2-pad --starfield-bars=warp --trim-edges=2 --outside-touches=40,1010,40,8",
     nullptr, "Warp stars", 0.5, 0.12, kStick | kTilt},
};

std::string Key(const Game& g, const char* what) { return std::string(g.id) + "_" + what; }

std::string Utf8(const fs::path& p) {
  const std::u8string s = p.generic_u8string();
  return std::string(s.begin(), s.end());
}

}  // namespace

const Game* Find(const char* id) {
  for (const Game& g : kGames)
    if (std::strcmp(g.id, id) == 0) return &g;
  return nullptr;
}

const Game* OfApp(const char* app_id) {
  for (const Game& g : kGames)
    if (std::strcmp(g.app_id, app_id) == 0) return &g;
  return nullptr;
}

fs::path Dir(const fs::path& base) {
  std::error_code ec;
  for (fs::path p = base; !p.empty(); p = p.parent_path()) {
    if (fs::is_directory(p / "library" / "Minotaur", ec)) return p / "library" / "Minotaur";   // (a play folder's)
    if (fs::is_directory(p / "Minotaur", ec)) return p / "Minotaur";
    if (p == p.parent_path()) break;
  }
  return {};
}

std::string Missing(const fs::path& base, const Game& g, std::string* help) {
  std::error_code ec;
#ifdef __ANDROID__   // (touchHLE is in the app)
  const bool host = true;
#else
  const bool host = fs::exists(base / "touchhle" / "touchHLE.exe", ec);
#endif
  if (!host) {
    *help = "Build it: tools\\minotaur\\build_touchhle.bat (build.bat runs it; after tools/get_third_party.sh).";
    return "touchhle\\touchHLE.exe not found";
  }
  const fs::path dir = Dir(base);
  if (dir.empty() || !fs::exists(dir / g.ipa, ec) || (g.bezel && !fs::exists(dir / g.bezel, ec))) {
    *help = std::string("Put the game in the Minotaur folder next to the launcher: ") + g.ipa +
            (g.bezel ? std::string(" and ") + g.bezel : std::string());
    return "game files needed";
  }
  return "";
}

std::wstring Args(const fs::path& base, const Game& g) {
  const fs::path dir = Dir(base);
  std::string opts = std::string(kCommon) + " " + g.options;
  for (size_t at; (at = opts.find("{dir}")) != std::string::npos;) opts.replace(at, 5, Utf8(dir));
  char buf[512];
  const double vol =
      std::clamp(g.volume * settings::Num(Key(g, "volume"), 1) * settings::Num("master_volume", 1), 0.0, 1.0);
  std::snprintf(buf, sizeof buf, " --volume=%.2f", vol);
  opts += buf;
  if (g.flags & kStick) {
    std::snprintf(buf, sizeof buf, " --deadzone=%.2f", std::clamp(settings::Num(Key(g, "deadzone"), g.deadzone), 0.0, 0.9));
    opts += buf;
  }
  if (g.flags & kTilt) {
    std::snprintf(buf, sizeof buf, " --left-stick-tilt=%d", int(settings::Num(Key(g, "tilt"), 20)));
    opts += buf;
  }
  if (g.flags & kRescue) {
    if (settings::Num(Key(g, "direct"), 1) != 0) opts += " --rescue-direct-stick";
    if (settings::Num(Key(g, "keep_speed"), 1) != 0) opts += " --rescue-keep-speed";
    std::snprintf(buf, sizeof buf, " --rescue-turn-speed=%.2f", settings::Num(Key(g, "turn"), 1.75));
    opts += buf;
  }
  if (settings::Str(Key(g, "look"), "game") == "plain") opts += " --plain-bars";
  if (settings::Num(Key(g, "detail"), 1) == 0) opts += " --no-enhancements";
  opts += settings::Num("mino_fullscreen", 1) != 0 ? " --fullscreen" : " --windowed";
  if (settings::Num("mino_phone", 0) != 0) opts += " --touch-remote";
  std::string name = settings::Str("player_name", "");   // (the launcher's name for every score; before it: mino_player)
  if (name.empty()) name = settings::Str("mino_player", "");
#ifdef __ANDROID__   // (the options are split at spaces there)
  std::replace(name.begin(), name.end(), ' ', '_');
#endif
  if (!name.empty()) opts += name.find(' ') == std::string::npos ? " --player-name=" + name : " \"--player-name=" + name + "\"";
#ifndef __ANDROID__   // (there Back is the game's own: TouchHLEActivity.java)
  opts += " --launcher-menu";
#endif
  const fs::path saves = base / "userdata" / "minotaur";
  std::wstring w = L"\"" + (dir / g.ipa).wstring() + L"\" --userdata=\"" + saves.wstring() + L"\" ";
  const fs::path o(std::u8string(opts.begin(), opts.end()));
  return w + o.wstring();
}

void AddSettings(menu::Page& p, const Game& g) {
  p.Header("SETTINGS - ON RESTART");
  p.Choice("Volume", Key(g, "volume"), {"0.25", "0.5", "0.75", "1"}, {"25%", "50%", "75%", "100%"})->def_value = "1";
  p.Choice("Beside the picture", Key(g, "look"), {"game", "plain"}, {g.look, "Black bars"});
  p.Choice("Enhancements", Key(g, "detail"), {"1", "0"}, {"On (sharp, our pad layout)", "Off (as the iPad drew it)"});
  if (g.flags & kStick)
    p.Number("Stick dead zone", Key(g, "deadzone"), 0.05, 0.5, 0.01, "%.2f", g.deadzone);
  if (g.flags & kTilt) p.Number("Tilt on the stick (degrees)", Key(g, "tilt"), 5, 45, 1, "%.0f", 20);
  if (g.flags & kRescue) {
    p.Choice("Steering", Key(g, "direct"), {"1", "0"}, {"Direct (the stick is the finger)", "The iPad's drag"});
    p.Choice("Top speed", Key(g, "keep_speed"), {"1", "0"}, {"Keeps sideways thrust", "As on the iPad"});
    p.Number("Turn speed", Key(g, "turn"), 0.5, 3.0, 0.05, "%.2f", 1.75);
  }
  AddCommonSettings(p);
}

void AddCommonSettings(menu::Page& p) {
#ifdef __ANDROID__   // (a phone is always full screen, and its own touchscreen)
  (void)p;
#else
  p.Header("ALL MINOTAUR GAMES - ON RESTART");
  p.Choice("Fullscreen", "mino_fullscreen", {"1", "0"}, {"On", "Off (a window)"});
  p.Choice("Phone as touchscreen", "mino_phone", {"0", "1"}, {"Off", "On (scan the code)"});
#endif
}

// This PC's address on the local network: the one a UDP socket "connected" outwards would send from (no packet is
// sent). Empty if there's none.
std::string LocalIp() {
  static std::string ip;
  static uint64_t at = 0;
  if (at && SDL_GetTicksNS() - at < 10000000000ull) return ip;   // (asked again every 10 s at most)
  at = SDL_GetTicksNS();
  ip.clear();
  WSADATA wsa;
  if (WSAStartup(MAKEWORD(2, 2), &wsa) != 0) return ip;
  const SOCKET s = socket(AF_INET, SOCK_DGRAM, IPPROTO_UDP);
  if (s != INVALID_SOCKET) {
    sockaddr_in to{};
    to.sin_family = AF_INET;
    to.sin_port = htons(53);
    inet_pton(AF_INET, "192.0.2.1", &to.sin_addr);   // (TEST-NET: never routed anywhere; only picks the interface)
    sockaddr_in me{};
    int len = sizeof me;
    if (connect(s, reinterpret_cast<sockaddr*>(&to), sizeof to) == 0 &&
        getsockname(s, reinterpret_cast<sockaddr*>(&me), &len) == 0) {
      char buf[INET_ADDRSTRLEN] = {};
      if (inet_ntop(AF_INET, &me.sin_addr, buf, sizeof buf) && std::strcmp(buf, "0.0.0.0") != 0) ip = buf;
    }
    closesocket(s);
  }
  WSACleanup();
  return ip;
}

void DrawPhoneCode(SDL_Renderer* ren, float ow, float oh) {
  if (settings::Num("mino_phone", 0) == 0) return;
  const std::string ip = LocalIp();
  const float cx = ow * 0.76f, unit = std::max(2.f, oh / 360.f);
  const pixfont::Col white{1, 1, 1}, amber{1, 170 / 255.f, 60 / 255.f};
  if (ip.empty()) {
    pixfont::Text(ren, "PHONE AS TOUCHSCREEN: NO NETWORK", cx, oh * 0.5f, unit, amber, 1);
    return;
  }
  const std::string url = "http://" + ip + ":8765/";
  static std::string made_for;
  static qrcodegen::QrCode code = qrcodegen::QrCode::encodeText("-", qrcodegen::QrCode::Ecc::LOW);
  if (made_for != url) code = qrcodegen::QrCode::encodeText(url.c_str(), qrcodegen::QrCode::Ecc::MEDIUM), made_for = url;
  const int n = code.getSize(), quiet = 3;
  const float side = std::min(oh * 0.42f, ow * 0.3f), m = std::floor(side / float(n + 2 * quiet));
  const float full = m * float(n + 2 * quiet), x0 = std::floor(cx - full / 2), y0 = std::floor(oh * 0.46f - full / 2);
  SDL_SetRenderDrawBlendMode(ren, SDL_BLENDMODE_NONE);
  SDL_SetRenderDrawColor(ren, 255, 255, 255, 255);
  const SDL_FRect back{x0, y0, full, full};
  SDL_RenderFillRect(ren, &back);
  SDL_SetRenderDrawColor(ren, 0, 0, 0, 255);
  for (int y = 0; y < n; ++y)
    for (int x = 0; x < n; ++x)
      if (code.getModule(x, y)) {
        const SDL_FRect r{x0 + m * float(x + quiet), y0 + m * float(y + quiet), m, m};
        SDL_RenderFillRect(ren, &r);
      }
  SDL_SetRenderDrawBlendMode(ren, SDL_BLENDMODE_BLEND);
  pixfont::Text(ren, "PHONE AS TOUCHSCREEN", cx, y0 - unit * 14, unit, amber, 1);
  pixfont::Text(ren, "same Wi-Fi: scan, or open", cx, y0 + full + unit * 6, unit, white, 0.85f);
  pixfont::Text(ren, url, cx, y0 + full + unit * 16, unit, white, 1);
}

}  // namespace minotaur
