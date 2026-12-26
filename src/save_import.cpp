// Saves from the older collections: see save_import.h.
#include "save_import.h"

#include <algorithm>
#include <cstdint>
#include <cstdio>
#include <fstream>
#include <iterator>

namespace fs = std::filesystem;

namespace save_import {
namespace {

// One kind of save: a file or a folder under the old userdata, by name; `only` = the ending its files must have ("" =
// every file). `to` = where it goes under our folder for that collection ("" = the same place).
struct Kind {
  const char* from;
  const char* only;
  const char* what;
};

struct Old {
  const char* name;
  const char* dest;                 // under the launcher's folder
  std::vector<const char*> marks;   // a file in its folder that tells it (any one)
  std::vector<Kind> kinds;
};

const std::vector<Old>& Collections() {
  static const std::vector<Old> all = {
      {"Tempest Collection", "tempest/userdata", {"TempestCollection.exe", "t2k_native.exe", "t3k.exe"},
       {{"tempest2000.eeprom", "", "Tempest 2000's cartridge memory"},
        {"tempest2000-native.eeprom", "", "Tempest 2000's cartridge memory (the native version)"},
        {"t3k_highscores.txt", "", "Tempest 3000's high scores"},
        {"t3k_progress.txt", "", "Tempest 3000's progress"},
        {"vita3k/ux0/user/00/savedata", "", "TxK's save"},
        {"vita3k/ux0/user/00/trophy/data", "", "TxK's trophies"},
        {"txk_scores_backup", "", "TxK's save"},
        {"txk_pc/Game/debug_savedata.dat", "", "TxK PC's save"},
        {"states", ".state", "Save states"}}},
      {"Gridrunner Collection", "userdata", {"GridrunnerCollection.exe", "sgr.exe"},
       {{"grpp/hst.txt", "", "Gridrunner++'s high scores"},
        {"grpp/aof-hst.txt", "", "Gridrunner++'s high scores"},
        {"sgr_amiga", "", "Super Gridrunner's saves"},
        {"states", ".state", "Save states"}}},
      // (llamatron.exe's own layout: a score file or a folder per game. Last: our own folder has llamatron.exe too.)
      {"Llamasoft on the Atari", "userdata/atari", {"llamatron.exe"},
       {{"HISCORES.COW", "", "Llamatron's high scores"},
        {"SCORES.YAK", "", "High scores"},
        {"andes", "", "Andes Attack's high scores"},
        {"defender2", "", "Defender II's high scores"},
        {"photonstorm", "", "Photon Storm's high scores"},
        {"hardcore", "", "Hardcore's saves"},
        {"llamazap", "", "Llamazap's saves"},
        {"rmc", "", "Revenge of the Mutant Camels' saves"},
        {"rmctt", "", "Revenge of the Mutant Camels' saves"},
        {"defender2000/defender2000.eeprom", "", "Defender 2000's cartridge memory"},
        {"defender2000/states", ".state", "Save states"},
        {"states", ".state", "Save states"}}},
  };
  return all;
}

bool SameBytes(const fs::path& a, const fs::path& b) {
  std::error_code ec;
  if (fs::file_size(a, ec) != fs::file_size(b, ec) || ec) return false;
  std::ifstream fa(a, std::ios::binary), fb(b, std::ios::binary);
  char ba[65536], bb[65536];
  while (fa && fb) {
    fa.read(ba, sizeof ba);
    fb.read(bb, sizeof bb);
    if (fa.gcount() != fb.gcount() || !std::equal(ba, ba + fa.gcount(), bb)) return false;
  }
  return true;
}

bool EndsWith(const std::string& s, const std::string& end) {
  if (end.empty()) return true;
  if (s.size() < end.size()) return false;
  for (size_t i = 0; i < end.size(); ++i) {
    char a = s[s.size() - end.size() + i], b = end[i];
    if (a >= 'A' && a <= 'Z') a = char(a + 32);
    if (a != b) return false;
  }
  return true;
}

// 1 copied, 0 the same, -1 ours kept, -2 failed
int One(const fs::path& from, const fs::path& to, bool dry) {
  std::error_code ec;
  if (fs::exists(to, ec)) {
    if (SameBytes(from, to)) return 0;
    const auto theirs = fs::last_write_time(from, ec);
    const auto ours = fs::last_write_time(to, ec);
    if (ec || ours >= theirs) return -1;
    if (dry) return 1;
    fs::path before = to;
    before += ".before-import";
    fs::copy_file(to, before, fs::copy_options::overwrite_existing, ec);
    if (ec) return -2;
  }
  if (dry) return 1;
  fs::create_directories(to.parent_path(), ec);
  ec.clear();
  fs::copy_file(from, to, fs::copy_options::overwrite_existing, ec);
  if (ec) return -2;
  fs::last_write_time(to, fs::last_write_time(from, ec), ec);   // (its own date: a second import changes nothing)
  return 1;
}

const Old* Tell(const fs::path& dir) {
  std::error_code ec;
  if (!fs::is_directory(dir / "userdata", ec)) return nullptr;
  // (ours: a play folder, its Collection\ - the Atari and the 8-bit programs together -, a build)
  if (fs::exists(dir / "LlamasoftMuseum.exe", ec) || fs::exists(dir / "llamasoft.exe", ec)) return nullptr;
  if (fs::exists(dir / "llamatron.exe", ec) && fs::exists(dir / "retro8.exe", ec)) return nullptr;
  for (const Old& o : Collections())
    for (const char* m : o.marks)
      if (fs::exists(dir / m, ec)) return &o;
  return nullptr;
}

}  // namespace

Result Import(const fs::path& picked, const fs::path& base, bool dry) {
  Result r;
  std::error_code ec;
  fs::path dir = picked;
  const Old* old = Tell(dir);
  if (!old && dir.filename() == "userdata") old = Tell(dir = dir.parent_path());   // (its userdata picked)
  if (!old) {
    r.error = "That folder is not the Tempest Collection, the Gridrunner Collection or Llamasoft on the Atari.";
    return r;
  }
  r.collection = old->name;
  const fs::path src = dir / "userdata", dst = base / old->dest;
  if (fs::equivalent(src, dst, ec)) {
    r.error = "Those are this collection's own saves.";
    return r;
  }
  for (const Kind& k : old->kinds) {
    const fs::path from = src / k.from;
    std::vector<fs::path> files;   // (relative to src)
    if (fs::is_regular_file(from, ec)) {
      files.push_back(k.from);
    } else if (fs::is_directory(from, ec)) {
      for (fs::recursive_directory_iterator it(from, fs::directory_options::skip_permission_denied, ec), end; !ec && it != end;
           it.increment(ec)) {
        if (!it->is_regular_file(ec)) continue;
        const std::string name = it->path().filename().string();
        if (!EndsWith(name, k.only) || EndsWith(name, ".log") || EndsWith(name, ".bak") || EndsWith(name, ".before-import")) continue;
        files.push_back(fs::relative(it->path(), src, ec));
      }
    }
    int brought = 0;
    for (const fs::path& f : files) {
      switch (One(src / f, dst / f, dry)) {
        case 1: ++r.copied, ++brought; break;
        case 0: ++r.same; break;
        case -1: ++r.kept; break;
        default: ++r.failed;
      }
    }
    if (brought && std::find(r.what.begin(), r.what.end(), k.what) == r.what.end()) r.what.push_back(k.what);
  }
  return r;
}

std::string Name(const fs::path& folder) {
  const Old* old = Tell(folder);
  if (!old) return "";
  const std::string n = old->name;
  return n.rfind("Llamasoft", 0) == 0 ? n : "the " + n;
}

std::vector<fs::path> Find(const fs::path& base) {
  std::vector<fs::path> out;
  std::error_code ec;
  // beside our own folder (a play folder's top is one above its Collection\), and one above that
  fs::path top = base;
  if (!top.has_filename()) top = top.parent_path();   // (a path ending in a slash)
  if (top.filename() == "Collection" || top.filename() == "build") top = top.parent_path();
  for (const fs::path& where : {top.parent_path(), top.parent_path().parent_path()}) {
    if (where.empty() || !fs::is_directory(where, ec)) continue;
    for (fs::directory_iterator it(where, fs::directory_options::skip_permission_denied, ec), end; !ec && it != end; it.increment(ec)) {
      if (!it->is_directory(ec) || fs::equivalent(it->path(), top, ec)) continue;
      if (Tell(it->path()) && std::find(out.begin(), out.end(), it->path()) == out.end()) out.push_back(it->path());
      if (out.size() >= 6) return out;
    }
  }
  return out;
}

}  // namespace save_import
