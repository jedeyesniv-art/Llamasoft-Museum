// catalogue.h - what the launcher knows ABOUT each game (owner 2026-12-14): when it came out, on which machines, which
// series it belongs to. Kept apart from how a game is started (launcher.cpp's MakeGames) so the views can sort and
// filter on it: release order, machine shelves, series, the kind filter. One row per launcher game id.
#pragma once
#include <cstdint>
#include <string>
#include <vector>

namespace catalogue {

// The machine shelves, in shelf order. A game on two machines sits on both.
enum class Machine : uint8_t { Vic20, C16, C64, Atari8, Spectrum, AtariST, Amiga, Falcon, Jaguar, Nuon, Xbox360, PSVita, PC,
                               iOS, kCount };   // (Nuon, Xbox 360: the Lightsynth fold's VLM-2, Neon; PS Vita: TxK)
const char* MachineName(Machine m);    // shelf label: "VIC-20", "COMMODORE 64", "ATARI ST" ...
const char* MachineShort(Machine m);   // a list row's tag: "VIC-20", "C64", "ST" ...

// Series / tags (a game may carry several). A first draft - the owner corrects.
enum Series : uint32_t {
  kCamels = 1u << 0,       // the Mutant Camels games
  kGridrunner = 1u << 1,   // Gridrunner and its line
  kTempest = 1u << 2,      // Tempest and the tube shooters
  kDefender = 1u << 3,     // Defender-likes
  kRobotron = 1u << 4,     // Robotron-likes (twin-stick arenas)
  kHoverBovver = 1u << 5,
  kGoatUp = 1u << 6,
  kDeflex = 1u << 7,
  kLightSynth = 1u << 8,   // light synthesizers
  kMinotaur = 1u << 9,     // the Minotaur Project (iOS)
  kAtari = 1u << 10,       // made for / with Atari
  kSeriesCount = 11,
};
const char* SeriesName(int bit);   // "MUTANT CAMELS" ...

// A date as precise as its source: month / day 0 = not known.
struct Date {
  int16_t year = 0;
  int8_t month = 0, day = 0;
  std::string Text() const;     // "1983", "1996-02", "2011-01-05"
  std::string Pretty() const;   // "1983", "FEB 1996", "5 JAN 2011"
};

struct Release {
  Machine machine;
  const char* label;    // shown: "VIC-20", "C64", "ATARI STE - TT"
  Date date;
  const char* source;   // where the date comes from
};

struct Entry {
  const char* id;                  // the launcher's game id
  std::vector<Release> releases;   // the machines it is here on, earliest first
  uint32_t series = 0;
  const char* note = "";           // after the machines: "BATTLE AT THE EDGE OF TIME"
  Date first{};                    // first release anywhere, when before every release here (Space Giraffe: 2007,
  const char* first_on = "";       //   Xbox 360); else year 0
  int order = 0;                   // release order: its place in the table (set by All())
  Date When() const;               // first release anywhere
  uint32_t Machines() const;       // bit per Machine
};

// Every game, in release order (ties within a year: the table's hand order).
const std::vector<Entry>& All();
const Entry* Find(const std::string& id);
// A game's "how to play" in short paragraphs, for the list's info panel (empty: none) - where the game itself doesn't
// make plain what it's about (owner 2026-12-14, Traxx). The long versions are docs/howto/<id>.md.
const std::vector<std::string>& HowTo(const std::string& id);
// The info line: "1983 - VIC-20 - C64 - BATTLE AT THE EDGE OF TIME"; steam adds "STEAM" after the machines.
std::string Detail(const std::string& id, bool steam = false);
// The release on that machine (nullptr: none).
const Release* On(const Entry& e, Machine m);
// Problems in the table (dates out of order, duplicates); empty = fine. Written out by llamasoft --catalogue=<file>.
std::vector<std::string> Check();
std::string Dump();

}  // namespace catalogue
