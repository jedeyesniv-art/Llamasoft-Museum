// minotaur.h - the Minotaur Project (Llamasoft's iOS games, 2011-2013; folded in from Minotaur Project Remastered,
// C:\Gridios, 2026-12-11): each game is its IPA in Minotaur\ run by our touchHLE (third_party/touchhle + our patches:
// build\touchhle\touchHLE.exe, tools/minotaur/build_touchhle.bat). The launcher hosts them (Game::host_menu): Back /
// Esc freeze the game and show our menu over it - these games have no options of their own, so every setting their
// touchHLE line can take is there, applied when the game restarts.
#pragma once
#include <filesystem>
#include <string>

struct SDL_Renderer;
namespace menu { struct Page; }

namespace minotaur {

struct Game {
  const char* id;        // the launcher's panel id (art, settings keys mino_<id>_*)
  const char* app_id;    // the IPA's bundle id (scores, achievements, saves)
  const char* ipa;       // its file in Minotaur\ (our name for it)
  const char* options;   // its touchHLE options (Minotaur Project Remastered's line, minus what our settings decide)
  const char* bezel;     // a picture in Minotaur\ its look uses (--bezel= / --edge-bars-texture=), or nullptr
  const char* look;      // what its picture's side bars are (the "Look" setting's first value)
  double volume;         // its own level (Goat Up 2 is loud: 0.5); our volume setting scales it
  double deadzone;       // its stick's dead zone (kStick)
  unsigned flags;        // kStick, kTilt, ...: which of the common settings it takes
};
enum : unsigned { kStick = 1, kTilt = 2, kSpeed = 4, kRescue = 8 };

const Game* Find(const char* id);
// Minotaur\ (the game files): next to the launcher, or in a folder above it (the repo's own, from build\).
std::filesystem::path Dir(const std::filesystem::path& base);
// Why the game can't start ("" = ready), with a line of help.
std::string Missing(const std::filesystem::path& base, const Game& g, std::string* help);
// touchHLE.exe's arguments: the IPA, its options, our settings, the saves folder (userdata\minotaur).
std::wstring Args(const std::filesystem::path& base, const Game& g);
// Android: Frogacuda's OpenMinotaur in place of touchHLE (the setting mino_host)?
bool OpenMinotaur();
// Android: OpenMinotaur's arguments (its own name for the game, its saves in userdata\openminotaur, our volume).
std::string AndroidArgs(const std::filesystem::path& base, const Game& g);
// Its settings in our menu over the game (applied on restart).
void AddSettings(menu::Page& p, const Game& g);
// The settings every Minotaur game shares (the launcher's settings page and each game's menu).
void AddCommonSettings(menu::Page& p);
// "Phone as touchscreen" on: the game's touch page (touchHLE --touch-remote serves it, port 8765) as a QR code with
// its address, drawn right of our menu over the game (ow x oh: the window). Nothing when the setting is off.
void DrawPhoneCode(SDL_Renderer* ren, float ow, float oh);

}  // namespace minotaur
