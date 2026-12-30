// vm.h - Deflex and Hover Bovver 2 (Llamasoft, PC 2000: the Pocket PC games' Windows versions) without Windows: their
// programs run on our 386 (x86.h), and the few Windows and OpenPTC calls they make are answered here (src/pcvm does the
// same for the real thing, on Windows). No window, no sound of its own: the front end (main.cpp) gives it both.
#pragma once
#include <cstdint>
#include <filesystem>
#include <functional>
#include <string>
#include <vector>

#include "../unzip.h"

namespace vm {

constexpr int kW = 240, kH = 320;   // the picture

struct Front {
  // A finished picture, 565. Called on the game's thread, once a frame; may take its time (the menu is open).
  std::function<void(const uint16_t* px)> frame;
  std::function<bool(int vk)> key;                          // is this Windows key held
  std::function<void(double* x, double* y)> pointer;        // the stylus, in the picture's pixels
  // One sound at a time, as PlaySound: the .wav file's bytes (null: silence). Returns its length in ms.
  std::function<int(const uint8_t* wav, size_t bytes, bool loop)> sound;
  std::function<bool()> sounding;
};

struct Setup {
  std::vector<unzip::Entry> files;   // Llamasoft's zip
  std::filesystem::path saves;       // what the game writes; a file here stands in front of the zip's
  bool fast = false;                 // tests: a clock that counts the calls (src/pcvm's "fast"), not the time
  bool pure = false;                 // tests: every instruction the program's own (vm.cpp UseOurs)
  uint32_t tick0 = 0;                // the clock at the start (it seeds the games' chances); 0 with fast off: any
  Front front;
};

bool Load(Setup setup, std::string* err);
// Plays until the program ends or Stop(): on a thread of its own. False: it went wrong (err).
bool Run(std::string* err);
void Stop();
uint64_t Instructions();
uint32_t Peek32(uint32_t at);
// Where the program is: the addresses it will return to, innermost first (its functions all keep frame pointers). In
// Front::frame alone.
std::vector<uint32_t> Callers();

}  // namespace vm
