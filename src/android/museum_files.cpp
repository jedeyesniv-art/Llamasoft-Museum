// museum_files.cpp - see museum_files.h.
//   <base>/museum/files      the files, whole; files.tsv beside it: the list they are of (written last: without it, not all there)
//   <base>/museum/getting    what came so far, each at its own path; moved into files when all of it is here
// Ended at any moment, it goes on from there: a file counts where it lies if its size and SHA-256 are the list's.
#include "android/museum_files.h"

#include <SDL3/SDL.h>

#include <algorithm>
#include <atomic>
#include <cstdio>
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <mutex>
#include <sstream>
#include <thread>

#include "android/shim.h"
#include "update/fetch.h"
#include "update/latest.h"

namespace fs = std::filesystem;
namespace update { bool Metered(); }   // (update_android.cpp)

namespace museum_files {
namespace {

enum class S { Looking, Here, Wanted, Getting, Placing, Done, Failed };
constexpr const char* kIn = "Collection/museum/files/";   // (the list's paths, as a PC release's)

struct State {
  std::string text, tag, releases;   // the list as it came, the release its zip is on
  update::List list, had;            // what this version wants; what is installed
  fs::path top;                      // <base>/museum
  std::atomic<S> s{S::Looking};
  std::atomic<bool> stop{false}, up{false};
  std::atomic<uint64_t> total{0}, got{0};
  std::mutex mutex;
  std::string error;
  std::thread thread;
  ~State() { stop = true; if (thread.joinable()) thread.join(); }
} g;

void Say(const std::string& s) { SDL_Log("museum files: %s", s.c_str()); }
std::string ReadAll(const fs::path& p) {
  std::ifstream f(p, std::ios::binary);
  std::stringstream s;
  s << f.rdbuf();
  return s.str();
}
std::string Rel(const std::string& path) { return path.substr(std::string(kIn).size()); }
bool Sized(const fs::path& p, uint64_t size) {
  std::error_code ec;
  return fs::is_regular_file(p, ec) && fs::file_size(p, ec) == size;
}
bool Fail(const std::string& why) {
  Say(why);
  std::lock_guard<std::mutex> l(g.mutex);
  g.error = why;
  return false;
}

const std::string& ListText() {   // (from the .apk: "" if it has none)
  static const std::string text = [] {
    size_t n = 0;
    void* p = SDL_LoadFile("museum_files.tsv", &n);
    std::string s(static_cast<const char*>(p ? p : ""), p ? n : 0);
    SDL_free(p);
    return s;
  }();
  return text;
}
// "tag<TAB>v1.4.0" is this list's own line (the zip may be an older release's, if nothing in it changed): taken out before Parse.
bool ReadList(const std::string& text, update::List* list, std::string* tag) {
  std::istringstream f(text);
  std::string rest, line;
  while (std::getline(f, line)) {
    if (line.rfind("tag\t", 0) == 0) *tag = line.substr(4);
    else rest += line + "\n";
  }
  if (!update::Parse(rest, list) || !update::PlainName(*tag) || !update::PlainName(list->zip)) return false;
  for (const auto& [path, x] : list->files) if (path.rfind(kIn, 0) != 0 || path.size() == std::string(kIn).size()) return false;
  return true;
}

// Is it the list's file that lies in files/? (by the list it was installed by; its size looked at too)
bool Kept(const std::string& path, const update::File& x) {
  const auto h = g.had.files.find(path);
  return h != g.had.files.end() && h->second.sha == x.sha && Sized(g.top / "files" / Rel(path), x.size);
}

void LookNow() {
  std::string tag;
  update::List had;
  if (ReadList(ReadAll(g.top / "files.tsv"), &had, &tag)) g.had = had;
  uint64_t total = 0, got = 0;
  bool all = !g.had.files.empty();
  for (const auto& [path, x] : g.list.files) {
    if (g.stop) return;
    if (Kept(path, x)) continue;
    all = false;
    total += x.packed;
    if (Sized(g.top / "getting" / Rel(path), x.size)) got += x.packed;   // (checked when it is asked for)
  }
  g.total = total, g.got = got;
  if (all && ReadAll(g.top / "files.tsv") != g.text) std::ofstream(g.top / "files.tsv", std::ios::binary) << g.text;   // (a new version, the same files)
  char m[120];
  std::snprintf(m, sizeof(m), all ? "all here (%d)" : "%d in the list, %.0f MB to come", int(g.list.files.size()), total / 1e6);
  Say(m);
  g.s = all ? S::Here : S::Wanted;
}

bool Place() {   // all of it is in getting/ (or already in files/)
  std::error_code ec;
  const fs::path files = g.top / "files", getting = g.top / "getting";
  for (const auto& [path, x] : g.list.files) {
    const fs::path from = getting / Rel(path), to = files / Rel(path);
    if (!fs::exists(from, ec)) continue;
    fs::create_directories(to.parent_path(), ec);
    fs::rename(from, to, ec);
    if (ec) return Fail("could not put a file in its place: " + ec.message());
  }
  for (const auto& [path, x] : g.had.files)
    if (!g.list.files.count(path)) fs::remove(files / Rel(path), ec);
  {
    std::ofstream f(g.top / "files.tsv.new", std::ios::binary | std::ios::trunc);
    f << g.text;
    f.close();
    if (f.fail()) return Fail("could not write to the storage");
  }
  fs::rename(g.top / "files.tsv.new", g.top / "files.tsv", ec);
  if (ec) return Fail("could not write to the storage");
  g.had = g.list;
  fs::remove_all(getting, ec);
  return true;
}

bool GetNow() {
  std::error_code ec;
  const fs::path getting = g.top / "getting";
  uint64_t total = 0, need = 0;
  std::vector<std::string> look;
  for (const auto& [path, x] : g.list.files) if (!Kept(path, x)) total += x.packed, look.push_back(path);
  g.total = total, g.got = 0;
  std::vector<update::Piece> want;
  for (const std::string& path : look) {
    if (g.stop) return false;
    const update::File& x = g.list.files[path];
    const fs::path at = getting / Rel(path), there = g.top / "files" / Rel(path);
    if ((Sized(at, x.size) && update::HashFile(at) == x.sha) || (Sized(there, x.size) && update::HashFile(there) == x.sha)) { g.got += x.packed; continue; }
    fs::create_directories(at.parent_path(), ec);
    want.push_back({Rel(path), x, at});
    need += x.size;
  }
  const fs::space_info room = fs::space(g.top, ec);
  if (!ec && room.available < need + (200ull << 20)) {
    char m[96];
    std::snprintf(m, sizeof(m), "not enough free space: %.0f MB needed", (need + (200ull << 20)) / 1e6);
    return Fail(m);
  }
  std::sort(want.begin(), want.end(), [](const auto& a, const auto& b) { return a.file.at < b.file.at; });
  const Uint64 t0 = SDL_GetTicks();
  std::string why;
  if (!update::FetchPieces(g.releases + "/download/" + g.tag + "/" + g.list.zip, want, g.got, g.stop, &why)) {
    if (g.stop) return false;
    return Fail(why == "the download stopped" ? "the download stopped: is this device online?" : why);
  }
  Say(std::to_string(want.size()) + " files came in " + std::to_string((SDL_GetTicks() - t0) / 1000) + " s");
  g.s = S::Placing;
  return Place();
}

void Run(void (*what)()) {
  g.stop = true;
  if (g.thread.joinable()) g.thread.join();
  g.stop = false;
  g.thread = std::thread(what);
}

}  // namespace

bool Known() { return android::HaveProgram("godot_android") && !ListText().empty(); }

void Look(const std::string& base, const std::string& releases) {
  if (!Known()) return;
  std::error_code ec;
  const char* outside = std::getenv("LM_OUTSIDE");
  g.top = fs::path(base) / "museum";
  g.releases = releases.empty() ? "" : releases;
  while (!g.releases.empty() && g.releases.back() == '/') g.releases.pop_back();
  g.text = ListText();
  // (put beside the player's files by hand: a test copy's - MuseumActivity.java takes those first)
  if (outside && fs::is_directory(fs::path(outside) / "museum" / "files", ec)) { g.s = S::Here; return; }
  if (!ReadList(g.text, &g.list, &g.tag)) { Fail("the list in the app is not right"); g.s = S::Failed; return; }
  fs::create_directories(g.top, ec);
  Run(LookNow);
}

bool Here() { return !Known() || g.s == S::Here || g.s == S::Done; }
void Open() { g.up = true; }
bool Up() { return g.up; }

void Prompt(std::string* title, std::vector<std::string>* lines, std::string* buttons, float* progress) {
  char m[120];
  const double mb = std::max(1.0, g.total / 1e6), got = g.got / 1e6;
  const bool update = !g.had.files.empty();
  *title = update ? "The museum has new files" : "Get the museum";
  switch (S(g.s)) {
    case S::Looking:
      *lines = {"Looking at what is here..."};
      *buttons = "B  NOT NOW";
      break;
    case S::Getting: case S::Placing:
      *title = "Getting the museum";
      std::snprintf(m, sizeof(m), "%.0f of %.0f MB", got, mb);
      *lines = {g.s == S::Placing ? "Putting it in its place..." : m, "Keep Llamasoft Museum open. If it stops, it carries on from here next time."};
      *progress = float(got / mb);
      *buttons = "B  STOP";
      break;
    case S::Here: case S::Done:
      *title = "The museum is ready";
      *lines = {"Everything is here."};
      *buttons = "A  WALK IN          B  LATER";
      break;
    case S::Failed: {
      *title = "The download did not work";
      std::lock_guard<std::mutex> l(g.mutex);
      std::string e = g.error;
      if (!e.empty() && e[0] >= 'a' && e[0] <= 'z') e[0] = char(e[0] - 32);
      *lines = {e, "What came is kept for the next try."};
      *buttons = "A  TRY AGAIN          B  NOT NOW";
      break;
    }
    case S::Wanted: {
      if (got >= 1) std::snprintf(m, sizeof(m), "%.0f MB to download: %.0f MB of it is here already.", mb, got);
      else std::snprintf(m, sizeof(m), "%.0f MB to download%s.", mb, update ? "" : ", once");
      *lines = {update ? "This version changed some of them." : "A 3D museum of the games, to walk around and play in.", m};
      static Uint64 at = 0;
      static bool metered = false;
      if (const Uint64 now = SDL_GetTicks(); !at || now - at > 1000) at = now ? now : 1, metered = update::Metered();
      if (metered) lines->push_back("You seem to be on mobile data.");
      *buttons = "A  DOWNLOAD          B  NOT NOW";
    }
  }
}

bool Answer(bool yes) {
  const S s = g.s;
  if (s == S::Here || s == S::Done) { g.up = false; return yes; }
  if (s == S::Getting) {
    if (yes) return false;
    g.stop = true;
    if (g.thread.joinable()) g.thread.join();
    if (g.s == S::Getting) g.s = S::Wanted;
    SDL_EnableScreenSaver();
    g.up = false;
    return false;
  }
  if (s == S::Placing) return false;   // (a moment)
  if (!yes) { g.up = false; return false; }
  if (s == S::Looking || g.list.files.empty()) return false;
  g.s = S::Getting;
  SDL_DisableScreenSaver();   // (asleep, Android would stop it)
  Run([] {
    const bool ok = GetNow();
    if (ok) g.s = S::Done;
    else if (!g.stop) g.s = S::Failed;
  });
  return false;
}

}  // namespace museum_files
