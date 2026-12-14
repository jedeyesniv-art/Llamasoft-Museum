// ls_tiles.h - the Lightsynth Collection's programs as tiles in the Bootleg Llamasoft Collection's launcher (the
// Lightsynth fold, owner 2026-12-14). The small table joining them to llamasoft.exe (as kAtariGames for the Atari
// fold): what each tile starts, what it needs, its history card and its manual (shown in the info panel), and the
// files a player drops on the launcher (VLM-2's firmware, Neon's dashboard). Built into llamasoft.exe only.
#pragma once
#include <atomic>
#include <filesystem>
#include <string>
#include <thread>
#include <vector>

namespace lstiles {

struct Tile {
  const char* id;     // the launcher's game id (catalogue, art)
  const char* prog;   // the Lightsynth Collection's id: manuals\<prog>.txt, lightsynth.exe --run=<prog>
  const char* exe;    // under the launcher's folder: "lightsynth\\psychedelia.exe"
  const char* args;   // given to it
  bool ours;          // takes our --from-launcher (else its own, in args)
};

const Tile* Find(const char* id);
// Why it can't start ("" = ready) and what to do; have_revolution: Gridrunner Revolution is installed (Neon Rev).
std::string Missing(const std::filesystem::path& base, const Tile& t, bool have_revolution,
                    std::vector<std::string>* help);
// Its history card (paragraphs) and its manual (lines, ASCII; empty: none), for the info panel.
const std::vector<std::string>& Card(const char* id);
const std::vector<std::string>& Manual(const std::filesystem::path& base, const char* id);

// A file dropped on the launcher: VLM-2's firmware update (nuon.zip / NUON.CD / nuon.bin: vlm2.exe --install=) or
// Neon's dashboard (dash.xex or the Internet Archive's zip: neon.exe --neon_install=); a zip is tried by both. On its
// own thread: poll State() each frame.
class Drop {
 public:
  ~Drop();
  // false: not a file either takes (by its extension) - nothing started.
  bool Start(const std::filesystem::path& base, const std::filesystem::path& file);
  int State() const { return state_; }   // 0 idle, 1 working, 2 done (Took()), 3 failed (Error())
  const std::string& Took() const { return took_; }    // the tile's id that took it
  const std::string& Error() const { return error_; }
  void Clear() { if (state_ != 1) state_ = 0; }

 private:
  std::atomic<int> state_{0};
  std::string took_, error_;
  std::thread worker_;
};

}  // namespace lstiles
