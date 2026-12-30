// gamefiles.cpp - see gamefiles.h.
#include "gamefiles.h"

#include <cstdint>
#include <cstdio>
#include <fstream>
#include <map>
#include <set>
#include <sstream>
#include <vector>

#include "collection.h"
#include "settings.h"
#include "tempest/vita_pkg.h"

namespace fs = std::filesystem;

namespace gamefiles {
namespace {

struct Entry {
  std::string kind, path;   // path: from the library's root, / separated
};
using Key = std::pair<uint64_t, uint32_t>;   // size, CRC-32

uint32_t Crc32(const fs::path& p) {
  static uint32_t table[256];
  static bool made = false;
  if (!made) {
    for (uint32_t i = 0; i < 256; ++i) {
      uint32_t c = i;
      for (int k = 0; k < 8; ++k) c = c & 1 ? 0xEDB88320u ^ (c >> 1) : c >> 1;
      table[i] = c;
    }
    made = true;
  }
  std::ifstream f(p, std::ios::binary);
  std::vector<char> buf(1 << 20);
  uint32_t c = 0xFFFFFFFFu;
  while (f) {
    f.read(buf.data(), std::streamsize(buf.size()));
    const std::streamsize n = f.gcount();
    for (std::streamsize i = 0; i < n; ++i) c = table[(c ^ uint8_t(buf[size_t(i)])) & 0xFF] ^ (c >> 8);
  }
  return c ^ 0xFFFFFFFFu;
}

// res/gamefiles.tsv beside the launcher (the build copies it there): kind, size, crc, path.
std::multimap<Key, Entry> ReadTable(const fs::path& base, bool* ok) {
  std::multimap<Key, Entry> t;
  std::ifstream f(base / "gamefiles.tsv");
  *ok = bool(f);
  std::string line;
  while (std::getline(f, line)) {
    if (line.empty() || line[0] == '#') continue;
    if (!line.empty() && line.back() == '\r') line.pop_back();
    std::istringstream s(line);
    std::string kind, size, crc, path;
    if (!std::getline(s, kind, '\t') || !std::getline(s, size, '\t') || !std::getline(s, crc, '\t') ||
        !std::getline(s, path))
      continue;
    t.insert({{std::stoull(size), uint32_t(std::stoul(crc, nullptr, 16))}, {kind, path}});
  }
  return t;
}

// The cache: a file's path, size and time -> its CRC-32 (so a later start reads only new or changed files).
struct Cached {
  uint64_t size;
  int64_t time;
  uint32_t crc;
};

std::map<std::string, Cached> ReadCache(const fs::path& file) {
  std::map<std::string, Cached> c;
  std::ifstream f(file);
  std::string line;
  while (std::getline(f, line)) {
    std::istringstream s(line);
    std::string size, time, crc, path;
    if (std::getline(s, size, '\t') && std::getline(s, time, '\t') && std::getline(s, crc, '\t') &&
        std::getline(s, path))
      c[path] = {std::stoull(size), std::stoll(time), uint32_t(std::stoul(crc, nullptr, 16))};
  }
  return c;
}

void WriteCache(const fs::path& file, const std::map<std::string, Cached>& c) {
  std::ofstream f(file, std::ios::trunc);
  for (const auto& [path, v] : c) {
    char head[64];
    std::snprintf(head, sizeof(head), "%llu\t%lld\t%08x\t", static_cast<unsigned long long>(v.size),
                  static_cast<long long>(v.time), v.crc);
    f << head << path << "\n";
  }
}

std::string U8(const fs::path& p) {
  const std::u8string s = p.generic_u8string();
  return std::string(s.begin(), s.end());
}
fs::path FromU8(const std::string& s) { return fs::path(std::u8string(s.begin(), s.end())); }

// Tempest 3000's disc, by what is on it: an image (its first volume descriptor: system "NUON", volume "Tempest (NUON)")
// or the compressed .nuz (LLNUONZ1: t3k_compress.cpp; its last piece's place). Any pressing, any name.
enum class Disc { No, Iso, Nuz, CutShort };
Disc T3kDisc(const fs::path& p, uint64_t size) {
  if (size < (16u << 20)) return Disc::No;
  std::ifstream f(p, std::ios::binary);
  auto u = [](const char* b, int n) {
    uint64_t v = 0;
    for (int i = n; i-- > 0;) v = v << 8 | uint8_t(b[i]);
    return v;
  };
  char h[128] = {};
  f.read(h, 32);
  if (f && std::string(h, 8) == "LLNUONZ1") {
    const uint64_t n = u(h + 16, 4);
    if (!n || n > 4096) return Disc::CutShort;
    f.seekg(std::streamoff(32 + (n - 1) * 32));
    if (!f.read(h, 32)) return Disc::CutShort;
    return u(h + 16, 8) + u(h + 24, 8) <= size ? Disc::Nuz : Disc::CutShort;
  }
  f.clear();
  f.seekg(16 * 2048);
  if (!f.read(h, sizeof(h)) || std::string(h + 1, 5) != "CD001" || std::string(h + 8, 4) != "NUON" ||
      std::string(h + 40, 7) != "Tempest")
    return Disc::No;
  return u(h + 80, 4) * 2048 <= size ? Disc::Iso : Disc::CutShort;
}

// `from` put at `dst`: a link where the disk allows (no second copy), else a copy under another name first, so one
// stopped half way is never taken for the file.
bool Put(const fs::path& from, const fs::path& dst, std::error_code& ec) {
  fs::create_directories(dst.parent_path(), ec);
  fs::create_hard_link(from, dst, ec);
  if (!ec) return true;
  fs::path part = dst;
  part += ".part";
  ec.clear();
  fs::copy_file(from, part, fs::copy_options::overwrite_existing, ec);
  if (!ec) fs::rename(part, dst, ec);
  std::error_code gone;
  if (ec) fs::remove(part, gone);
  return !ec;
}

// TxK (PS Vita) as players have it: the table knows one dump of the European one, file by file; any other is taken whole.
// A dump's title ID, from its param.sfo ("" - not TxK's).
std::string TxkId(const fs::path& dump) {
  const std::string sfo = vitapkg::ReadBytes(dump / "sce_sys" / "param.sfo");
  for (const char* id : {"PCSB00494", "PCSE00397"})
    if (sfo.find(id) != std::string::npos) return id;
  return "";
}

void PlaceTxkFile(const fs::path& from, const fs::path& dst, const fs::path& root, Report& r) {
  std::error_code ec;
  const std::string name = U8(dst.lexically_relative(root));
  r.what[U8(from)] = {Report::Known, name};
  if (fs::exists(dst, ec)) return;
  if (Put(from, dst, ec)) ++r.placed;
  else std::fprintf(stderr, "game files: %s not placed (%s)\n", name.c_str(), ec.message().c_str());
}

// Its folder (eboot.bin, sce_sys\param.sfo), any name: to Tempest\<title ID>, beside what the table put there - unless
// another dump is there. (Not a Vitamin dump: Vita3K refuses it.)
void PlaceTxkFolder(const fs::path& dump, const fs::path& root, Report& r) {
  std::error_code ec;
  const std::string id = TxkId(dump);
  if (id.empty() || fs::exists(dump / "sce_module" / "steroid.suprx", ec)) return;
  const fs::path to = root / "Tempest" / id, mine = dump / "eboot.bin", there = to / "eboot.bin";
  if (fs::exists(there, ec) && (fs::file_size(there, ec) != fs::file_size(mine, ec) || Crc32(there) != Crc32(mine))) return;
  std::fprintf(stderr, "game files: TxK (%s) <- %s\n", id.c_str(), U8(dump).c_str());
  for (fs::recursive_directory_iterator it(dump, fs::directory_options::skip_permission_denied, ec), end;
       !ec && it != end; it.increment(ec))
    if (std::error_code e2; it->is_regular_file(e2) && it->path() != mine)
      PlaceTxkFile(it->path(), to / it->path().lexically_relative(dump), root, r);
  PlaceTxkFile(mine, there, root, r);   // (last: without it the folder is no game)
}

// Its PSN package and the licence beside it, under the package's name (a corrected key replaces the one there).
void PlaceTxkPackage(const fs::path& pkg, const vitapkg::Info& info, const fs::path& root, Report& r) {
  const fs::path dir = root / "Tempest";
  std::fprintf(stderr, "game files: TxK's package (%s) <- %s\n", info.title_id.c_str(), U8(pkg).c_str());
  PlaceTxkFile(pkg, dir / pkg.filename(), root, r);
  const fs::path lic = vitapkg::FindLicence(pkg, info, {});
  if (lic.empty()) return;
  const std::string ext = vitapkg::LowerExt(lic);
  fs::path name = lic.filename();
  if (ext != ".bin") name = pkg.stem(), name += ext;
  std::error_code ec;
  if (fs::exists(dir / name, ec) && vitapkg::ReadBytes(dir / name) != vitapkg::ReadBytes(lic)) fs::remove(dir / name, ec);
  PlaceTxkFile(lic, dir / name, root, r);
}

}  // namespace

// The top: the launcher's folder (a play folder / release: base is its Collection\), or the repo's root (a build).
fs::path Top(const fs::path& base) {
  const fs::path b = base.has_filename() ? base : base.parent_path();
  std::error_code ec;
  if (b.filename() == "build" && fs::exists(b.parent_path() / "CLAUDE.md", ec)) return b.parent_path();   // (a build)
  if (b.filename() == collection::kInside && fs::exists(b.parent_path() / collection::kExe, ec)) return b.parent_path();
  return b;
}

// The library: the repo's root in a build; library\ beside the programs in a play folder (owner 2026-12-17: the
// game files in one folder of their own, not among the programs).
fs::path LibraryRoot(const fs::path& base) {
  const fs::path b = base.has_filename() ? base : base.parent_path();
  std::error_code ec;
  if (b.filename() == "build" && fs::exists(b.parent_path() / "CLAUDE.md", ec)) return b.parent_path();   // (a build)
  return b / "library";
}

fs::path Inside(const fs::path& exe_dir) {
  std::error_code ec;
  const fs::path in = exe_dir / collection::kInside / "";
  if (!fs::exists(in / "gamefiles.tsv", ec)) return exe_dir;
  // The saves of a play folder from before 2026-12-22 (everything beside the launcher): carried inside once. (The
  // Deck's, when its launcher starts before Syncthing has moved them.) Never over any that are there.
  for (const char* d : {"userdata", "tempest/userdata", "lightsynth/userdata", "lightsynth/Neon/userdata",
                        "lightsynth/Trip-A-Tron/userdata"}) {
    const fs::path from = exe_dir / d, to = in / d;
    if (!fs::is_directory(from, ec) || fs::exists(to, ec)) continue;
    fs::create_directories(to.parent_path(), ec);
    fs::rename(from, to, ec);
    std::fprintf(stderr, "play folder: %s %s\n", d, ec ? "could not be moved inside" : "moved inside");
  }
  return in;
}

fs::path Folder(const fs::path& base) {
  const std::string s = settings::Str("game_files", "");
  if (!s.empty()) return FromU8(s);
  return Top(base) / "Game Files";
}

Report Sort(const fs::path& base, const fs::path& userdata, const fs::path& folder) {
  Report r;
  bool ok = false;
  const std::multimap<Key, Entry> table = ReadTable(base, &ok);
  if (!ok) {
    r.no_table = true;
    return r;
  }
  std::set<uint64_t> sizes;
  for (const auto& [k, e] : table) sizes.insert(k.first);
  const fs::path root = LibraryRoot(base);
  std::error_code ec;
  const fs::path cache_file = userdata / "gamefiles_cache.tsv";
  std::map<std::string, Cached> cache = ReadCache(cache_file), seen_cache;
  if (!fs::is_directory(folder, ec)) {
    r.no_folder = true;
    if (folder == Top(base) / "Game Files" && fs::create_directories(folder, ec)) {   // (the first start: where to put them)
      std::ofstream f(folder / "README.txt");
      f << "Put your game files in here - any names, any folders inside - and start the collection again\n"
           "(or choose \"Look through the game files folder now\" in its settings: Back > Game files).\n"
           "Each file is known by its contents and put where its game looks for it.\n"
           "Your own music for the music players: MP3, FLAC, Ogg or WAV, a folder an album, in Music.\n"
           "Heart of Neon, the film about Jeff Minter: your copy (unpacked from its zip) in Films; the museum's holodeck shows it.\n";
    }
  } else {
    std::vector<fs::path> txk_dumps;
    std::vector<std::pair<fs::path, vitapkg::Info>> txk_pkgs;
    for (fs::recursive_directory_iterator it(folder, fs::directory_options::skip_permission_denied, ec), end;
         it != end; it.increment(ec)) {
      if (ec) break;
      if (!it->is_regular_file(ec)) continue;
      ++r.seen;
      const fs::path p = it->path();
      const uint64_t size = it->file_size(ec);
      if (ec) continue;
      if (vitapkg::Info info; vitapkg::LowerExt(p) == ".pkg" && vitapkg::ReadInfo(p, &info) && vitapkg::IsTxK(info))
        txk_pkgs.emplace_back(p, info);
      if (p.filename() == "eboot.bin" && !TxkId(p.parent_path()).empty()) txk_dumps.push_back(p.parent_path());
      // Tempest 3000's disc: beside the one .nuz the table has, any image of it
      if (const Disc disc = T3kDisc(p, size); disc == Disc::CutShort) {
        r.what[U8(p)] = {Report::CutShort, "Tempest/Tempest 3000.iso"};
        std::fprintf(stderr, "game files: %s is Tempest 3000's disc, cut short\n", U8(p).c_str());
        continue;
      } else if (disc == Disc::Iso || (disc == Disc::Nuz && !sizes.count(size))) {
        const fs::path dir = root / "Tempest";
        ++r.known;
        r.what[U8(p)] = {Report::Known, disc == Disc::Iso ? "Tempest/Tempest 3000.iso" : "Tempest/Tempest 3000.nuz"};
        if (fs::exists(dir / "Tempest 3000.iso", ec) || fs::exists(dir / "Tempest 3000.nuz", ec)) continue;
        const fs::path dst = root / FromU8(r.what[U8(p)].second);
        Put(p, dst, ec);
        if (!ec) ++r.placed;
        std::fprintf(stderr, "game files: Tempest 3000's disc <- %s%s\n", U8(p).c_str(), ec ? ": not placed" : "");
        ec.clear();
        continue;
      }
      if (!sizes.count(size)) continue;   // (no game file of ours is that size: not read)
      const int64_t time = int64_t(it->last_write_time(ec).time_since_epoch().count());
      const std::string key = U8(p);
      uint32_t crc;
      if (auto c = cache.find(key); c != cache.end() && c->second.size == size && c->second.time == time)
        crc = c->second.crc;
      else
        crc = Crc32(p);
      seen_cache[key] = {size, time, crc};
      auto [a, b] = table.equal_range({size, crc});
      if (a == b) {
        for (const auto& [k, e] : table)
          if (k.first == size && e.kind != "ship") { r.what[key] = {Report::OtherDump, e.path}; break; }
        continue;
      }
      ++r.known;
      r.what[key] = {Report::Known, a->second.path};
      for (auto e = a; e != b; ++e) {   // (the same file may be wanted in more than one place)
        const fs::path dst = root / FromU8(e->second.path);
        if (fs::exists(dst, ec) && fs::file_size(dst, ec) == 0) fs::remove(dst, ec);   // (what a stopped copy left)
        if (fs::exists(dst, ec)) {
          if (fs::file_size(dst, ec) != size || Crc32(dst) != crc) {
            ++r.clashes;
            std::fprintf(stderr, "game files: %s is already there (another file): left alone\n", e->second.path.c_str());
          }
          continue;
        }
        Put(p, dst, ec);
        if (!ec) {
          ++r.placed;
          std::fprintf(stderr, "game files: %s <- %s\n", e->second.path.c_str(), key.c_str());
        } else {
          std::fprintf(stderr, "game files: %s not placed (%s)\n", e->second.path.c_str(), ec.message().c_str());
        }
      }
    }
    WriteCache(cache_file, seen_cache);
    try {   // (a name the system's code page can't write)
      for (const fs::path& d : txk_dumps) PlaceTxkFolder(d, root, r);
      for (const auto& [p, info] : txk_pkgs) PlaceTxkPackage(p, info, root, r);
    } catch (const std::exception& e) {
      std::fprintf(stderr, "game files: TxK not placed (%s)\n", e.what());
    }
  }
  std::set<std::string> counted;
  for (const auto& [k, e] : table)
    if (counted.insert(e.path).second && !fs::exists(root / FromU8(e.path), ec)) ++r.needed;
  std::fprintf(stderr, "game files: %s - %d files, %d known, %d placed, %d clashes; %d of the collection's not here\n",
               U8(folder).c_str(), r.seen, r.known, r.placed, r.clashes, r.needed);
  return r;
}

Sorter::~Sorter() {
  if (worker_.joinable()) worker_.join();
}

void Sorter::Start(const fs::path& base, const fs::path& userdata) {
  if (state_ == 1) return;
  if (worker_.joinable()) worker_.join();
  state_ = 1;
  const fs::path folder = Folder(base);   // (the setting read here, not on the worker)
  worker_ = std::thread([this, base, userdata, folder] {
    report_ = Sort(base, userdata, folder);
    state_ = 2;
  });
}

}  // namespace gamefiles
