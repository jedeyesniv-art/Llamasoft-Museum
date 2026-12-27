// scores.h - THE SCORE LOG (part of the shared kit; owner 2026-12-27: "keep high scores for every game"): one file,
// <userdata>\scores.tsv, a line for each run of a game that keeps no table of its own. Programs add lines; the launcher
// (src/launcher_scores.cpp) reads it beside the tables other games save themselves.
//   run id <tab> unix time <tab> version id <tab> board <tab> score <tab> player <tab> notes
// A run may have several lines (written as it goes, so a program that is killed loses little): the last one counts.
// Notes, separated by commas: "enhanced" (our Enhanced on), "state" (a save state was loaded in it), "speed=0.8",
// "time" (the score is a time in seconds: the lowest is the best).
#pragma once
#include <cstdint>
#include <filesystem>
#include <string>
#include <vector>

namespace scores {

struct Run {
  std::string id;        // its own, for life: the time it started and a random part
  int64_t time = 0;      // when the score was last reached (unix)
  std::string version;   // "gridrunner_c64_native"
  std::string board;     // "" = the game's only one
  int64_t score = 0;
  std::string player, notes;
};

// The name in the launcher's settings (player_name; "" = none yet): goes with each run.
std::string PlayerName(const std::filesystem::path& userdata);
std::string NewId();
std::filesystem::path File(const std::filesystem::path& userdata);
bool Add(const std::filesystem::path& userdata, const Run& r);   // one line at the file's end
std::vector<Run> Load(const std::filesystem::path& userdata);    // each run once (its last line), oldest first

}  // namespace scores
