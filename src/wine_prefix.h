// wine_prefix.h - THE STEAM DECK: OUR HELPERS LET IN WITHOUT A LAUNCH OPTION (owner 2026-12-23: "the command line
// arguments Steam Deck needs to run Steam Games. Can we automate that process at all?").
// Under Proton a DLL beside a program is used only when Wine is told "native first" for it. Wine looks (ntdll's
// loadorder.c) in WINEDLLOVERRIDES - Steam's launch option, which the launcher can't set: Steam holds its settings in
// memory and writes over them -, then in the registry: HKCU\Software\Wine\AppDefaults\<exe>\DllOverrides. Each Steam
// game has a Wine folder of its own (steamapps\compatdata\<app>\pfx), its HKCU a text file there, user.reg: the
// setting is written into that file before Steam starts the game.
//  - Wine's server reads user.reg as a game starts and writes it back as it ends: never touched while it runs.
//  - No folder until Steam has started the game once: that start is without the fixes.
//  - d3d9 / d3d11: Proton itself says native for them (DXVK) in WINEDLLOVERRIDES, so ours beside the game is taken
//    anyway; written all the same, for a Proton told to use its own Direct3D.
// A launch option typed before still works (it says the same).
#pragma once
#include <filesystem>
#include <string>
#include <vector>

namespace wineprefix {

enum class State {
  Ready,      // there already
  Written,    // (Prepare) written now; (Look) a prefix without it - Prepare will write it
  NoPrefix,   // Steam has never started the game under Proton
  Busy,       // the game's Wine is running: not touched
  Failed,     // couldn't read or write it
};
const char* Name(State s);

// `text` = a user.reg; its `exe`'s `dlls` made "native,builtin". False: not a registry file (text left alone).
// *changed: something had to be added.
bool Override(std::string& text, const std::string& exe, const std::vector<std::string>& dlls, bool* changed);
// The DLLs of "d3d11,opengl32=n,b".
std::vector<std::string> Dlls(const std::wstring& overrides);

State Look(const char* app, const std::wstring& exe, const std::wstring& overrides);      // reads only
// Writes it (the file as it was kept once, user.reg.before-museum). *note: what happened, for the log.
State Prepare(const char* app, const std::wstring& exe, const std::wstring& overrides, std::string* note);
// The same for a program started by us (a copy from outside Steam), in our own prefix: Wine's registry itself. (Set in
// our environment WINEDLLOVERRIDES never reaches a child: Wine reads it on the Linux side.)
bool PrepareOwn(const std::wstring& exe, const std::wstring& overrides);

}  // namespace wineprefix
