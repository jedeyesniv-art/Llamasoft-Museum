// shim.h - what Android does differently, in one place, so the programs' own sources stay as they are. Every program's
// sources are compiled with a few SDL functions renamed to ours (android/CMakeLists.txt, WRAPPED): ours do the Android
// part, then call SDL's.
//   SDL_GetBasePath       the app's own folder (files/app/: what the play folder's Collection\ is on a PC), from LM_BASE
//   SDL_PollEvent         Android's Back button is Esc; touches go to our menu while it is open
//   SDL_GetKeyboardState  Back / the screen keyboard's Enter held long enough to be seen (they come down and up at once)
//   SDL_RenderPresent     the touch controls drawn over the picture (touch.h)
// The environment, set by the Java side (App.java) before anything runs: LM_BASE, LM_LIBS (the programs' folder),
// LM_PROGRAM (launcher / retro8 / ...).
#pragma once
#include <string>
#include <vector>

namespace android {

bool IsLauncher();
// A program of ours ("retro8") is in this app.
bool HaveProgram(const std::string& name);
// The launcher: starts a program in a process of its own over us (args without the program's name); Running() until it
// has ended. Its name: "retro8.exe" / "sgr" - the folder and .exe are dropped.
bool Start(const std::string& program, const std::vector<std::string>& args);
bool Running();
void Kill();
// Files the player chose (Android gives an address, not a path) copied into `dir`; zips unpacked. Slow for a disc: call it
// on a thread of its own.
struct Taken {
  std::string name;                  // as the player knows it
  std::vector<std::string> files;    // where it went: itself, then what was in it (empty: it could not be copied)
  bool music = false;                // for the light synths, not a game file
};
std::vector<Taken> TakeFiles(const std::vector<std::string>& uris, const std::string& dir);

}  // namespace android
