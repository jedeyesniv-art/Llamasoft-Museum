// gamefiles.h - the game files folder (owner 2026-12-15: "one folder with all roms and bios, dump and the launcher
// deals with them"). The player puts every game file they have in one folder ("Game Files" beside the launcher, or
// the setting game_files), named and arranged any way; the launcher knows each file by its size and CRC-32
// (res/gamefiles.tsv, made by tools/gamefiles.py) and puts a hard link to it (a copy when the folder is on another
// drive) where its program looks for it - the library's layout (Vic\, C64\, Atari\, Tempest\, Lightsynth\,
// Minotaur\, ... from the library's root: the release's folder; the repo's root in a build). A file already there is
// left alone. Looked through at every start, in the background (a cache of what each file is keeps that quick).
#pragma once

#include <atomic>
#include <filesystem>
#include <map>
#include <string>
#include <thread>

namespace gamefiles {

// Where everything but the launcher is: its folder's Collection\ in a play folder (collection.h kInside; ends in a
// slash), else the launcher's own folder (a build). Saves left in the old places are moved inside.
std::filesystem::path Inside(const std::filesystem::path& exe_dir);
// A play folder's top (the launcher, Game Files\), or the repo's root (a build).
std::filesystem::path Top(const std::filesystem::path& base);
// Where the programs look: library\ in the programs' folder, or the repo's root when base is its build\ folder.
std::filesystem::path LibraryRoot(const std::filesystem::path& base);
// The folder looked through: the setting game_files, else "Game Files" beside the launcher (a build: in the repo's root).
std::filesystem::path Folder(const std::filesystem::path& base);

struct Report {
  int seen = 0;        // files in the folder
  int known = 0;       // ... the table knows
  int placed = 0;      // new in the library
  int clashes = 0;     // where one goes, another file is (left alone)
  int needed = 0;      // the table's files not in the library (after this)
  bool no_folder = false, no_table = false;
  // What each file in the folder is (by its path, UTF-8; one that is not here is nothing of ours):
  enum What { Known, CutShort, OtherDump };   // OtherDump: the size of a file the player brings, other contents
  std::map<std::string, std::pair<What, std::string>> what;   // ... and that file's path in the library
};

class Sorter {
 public:
  ~Sorter();
  void Start(const std::filesystem::path& base, const std::filesystem::path& userdata);
  int State() const { return state_; }   // 0 idle, 1 working, 2 done
  Report Result() const { return report_; }
  void Clear() { if (state_ == 2) state_ = 0; }

 private:
  std::atomic<int> state_{0};
  Report report_;
  std::thread worker_;
};

// Once, without a thread (tests: llamasoft.exe --sort-game-files).
Report Sort(const std::filesystem::path& base, const std::filesystem::path& userdata,
            const std::filesystem::path& folder);

}  // namespace gamefiles
