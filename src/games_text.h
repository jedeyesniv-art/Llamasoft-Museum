// games_text.h - THE GAMES' OWN TEXT in the launcher (owner 2026-12-20: "the per-game information ... add that in";
// "notes about questions on the sources, we should not include those in the launcher"): docs/games/<tile id>.md
// (the format: docs/games/README.md) read as the list view's info notes. Shown: About, How to play, Controls,
// Versions, In this collection. Never shown: To check, Sources (the owner's working notes) - nor Summary / Plaque
// (the museum's). Found beside the launcher in games\ (a play folder: tools/games_text.py ship, those two parts taken
// out) or, in the repo, in docs\games\ (edits seen at once).
#pragma once
#include <filesystem>
#include <string>
#include <vector>

namespace games_text {

// The notes in launcher_view's encoding (launcher_view.h Entry::notes): "\x01" a heading, "\x06" a small heading,
// "\x03" a bullet, else a paragraph; a line may start with "\x04" (shown only while a pad is connected) or "\x05" (only
// while none is) - the Controls' pad and keyboard lines. Empty: no text for this tile.
std::vector<std::string> Notes(const std::filesystem::path& base, const std::string& id);

}  // namespace games_text
