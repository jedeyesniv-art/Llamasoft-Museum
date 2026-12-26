// Saves from the older collections (owner 2026-12-26: "we do have some dedicated players"): Llamasoft on the Atari,
// the Gridrunner Collection and the Tempest Collection keep their saves in <their folder>\userdata, in the same files
// their programs use here - only the folder differs. Import() copies the games' own saves (score tables, cartridge
// memories, progress, save states) from one such folder to where our programs look; settings, logs and caches stay
// behind (ours differ). A file we already have is replaced only by a newer one, and is kept beside it as
// <name>.before-import. Save states carry their format: one from another version is refused by its program when
// loaded, nothing worse.
#pragma once
#include <filesystem>
#include <string>
#include <vector>

namespace save_import {

struct Result {
  std::string collection;   // "Tempest Collection", ... ; empty: the folder is none of them
  int copied = 0;           // new here, or newer than ours
  int same = 0;             // already here, the same
  int kept = 0;             // ours is newer: left alone
  int failed = 0;
  std::vector<std::string> what;   // a line per kind of save brought ("Tempest 2000's cartridge memory")
  std::string error;               // why nothing could be done
};

// `picked`: the old collection's folder (or its userdata); `base`: the launcher's folder. `dry`: count only.
Result Import(const std::filesystem::path& picked, const std::filesystem::path& base, bool dry = false);

// The older collections found beside the launcher's own folder and in the usual places (for the menu's offer).
std::vector<std::filesystem::path> Find(const std::filesystem::path& base);

// Which collection a folder is ("the Tempest Collection", "Llamasoft on the Atari": as it reads in a sentence), or "".
std::string Name(const std::filesystem::path& folder);

}  // namespace save_import
