// scores8.h - the 8-bit games' scores (retro8): where each game shows its score in its memory, read after every frame
// and kept in the score log (scores.h). Nothing in the game is changed. New rows: tools/score_find.py finds the place.
#pragma once
#include <cstdint>
#include <filesystem>
#include <string>

#include "games8.h"

namespace scores8 {

bool Known(const games8::Version& v);
// Start: `userdata` empty = nothing kept (tests without a folder of their own).
void Start(const games8::Version& v, const std::filesystem::path& userdata);
void Frame(uint8_t (*peek)(uint16_t), const std::string& notes);   // after each real frame; notes: as scores::Run's
void StateLoaded();   // the run so far is over; what follows is marked
void Over();          // the game restarted or left: the run is written
}  // namespace scores8
