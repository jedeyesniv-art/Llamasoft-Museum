// update.cpp - see update.h.
#define NOMINMAX
#include <windows.h>

#include "update/update.h"

#include <zlib.h>

#include <algorithm>
#include <chrono>
#include <cstdarg>
#include <cstdio>
#include <ctime>
#include <fstream>
#include <sstream>

#include "collection.h"
#include "update/net.h"
#include "update/sha256.h"

namespace fs = std::filesystem;

namespace update {
namespace {

constexpr const char* kInstalled = "installed.tsv";
// What happened, in userdata\logs\update.log too (the launcher's own log is not open yet at its start, or is the next one's).
fs::path g_log;
void Say(const char* fmt, ...) {
  char m[600];
  va_list a;
  va_start(a, fmt);
  std::vsnprintf(m, sizeof(m), fmt, a);
  va_end(a);
  std::fprintf(stderr, "update: %s\n", m);
  if (g_log.empty()) return;
  std::error_code ec;
  fs::create_directories(g_log.parent_path(), ec);
  const std::time_t now = std::time(nullptr);
  char when[32] = {};
  std::strftime(when, sizeof(when), "%Y-%m-%d %H:%M:%S", std::localtime(&now));
  std::ofstream(g_log, std::ios::app) << when << "  " << m << "\n";
}
void LogIn(const fs::path& top);

constexpr uint64_t kGap = 256 * 1024;   // pieces of the zip this near each other come in one request

fs::path U8(const std::string& s) { return fs::path(std::u8string(s.begin(), s.end())); }
fs::path In(const fs::path& top) { return top / collection::kInside; }
fs::path Work(const fs::path& top) { return In(top) / "update"; }
void LogIn(const fs::path& top) { g_log = In(top) / "userdata" / "logs" / "update.log"; }

std::string ReadAll(const fs::path& p) {
  std::ifstream f(p, std::ios::binary);
  std::stringstream s;
  s << f.rdbuf();
  return s.str();
}

// Written whole or not at all (a new file renamed over the old), and on the disk before it returns.
bool WriteAll(const fs::path& p, const std::string& text) {
  const fs::path n = p.wstring() + L".new";
  HANDLE h = CreateFileW(n.c_str(), GENERIC_WRITE, 0, nullptr, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, nullptr);
  if (h == INVALID_HANDLE_VALUE) return false;
  DWORD put = 0;
  const bool ok = WriteFile(h, text.data(), DWORD(text.size()), &put, nullptr) && put == text.size() && FlushFileBuffers(h);
  CloseHandle(h);
  return ok && MoveFileExW(n.c_str(), p.c_str(), MOVEFILE_REPLACE_EXISTING | MOVEFILE_WRITE_THROUGH);
}

std::vector<std::string> Split(const std::string& line) {
  std::vector<std::string> v;
  size_t a = 0;
  for (size_t b; (b = line.find('\t', a)) != std::string::npos; a = b + 1) v.push_back(line.substr(a, b - a));
  v.push_back(line.substr(a));
  return v;
}

bool Number(const std::string& s, uint64_t* out) {
  if (s.empty() || s.size() > 18 || s.find_first_not_of("0123456789") != std::string::npos) return false;
  *out = std::stoull(s);
  return true;
}

// A name put into an address: letters, digits, . - _ alone.
bool PlainName(const std::string& s) {
  return !s.empty() && s[0] != '.' && s.find_first_not_of("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.-_") == std::string::npos;
}

std::string Hash(const std::string& s) {
  Sha256 h;
  h.Add(s.data(), s.size());
  return h.Hex();
}

std::string HashFile(const fs::path& p) {
  std::ifstream f(p, std::ios::binary);
  if (!f) return "";
  Sha256 h;
  std::vector<char> b(1 << 20);
  while (f.read(b.data(), std::streamsize(b.size())), f.gcount() > 0) h.Add(b.data(), size_t(f.gcount()));
  return h.Hex();
}

// Where a new / an old file waits: flat in update\, named by its path (and contents) - a play folder deep in a disk has no
// room for longer paths.
fs::path NewAt(const fs::path& top, const std::string& path, const std::string& sha) {
  return Work(top) / ("n" + Hash(path + "\n" + sha).substr(0, 24));
}
fs::path OldAt(const fs::path& top, const std::string& path) { return Work(top) / ("o" + Hash(path).substr(0, 24)); }

// ---- the journal ----
// "applying" / "applied", then a move a line: what, the new file's name in update\, the path. R replace, N new, D gone, K a file
// of the player's own where a new one goes: kept beside it as <name>.yours
struct Move {
  char what;
  std::string fresh, path;
};
struct Journal {
  std::string state;
  std::vector<Move> moves;
};
fs::path JournalAt(const fs::path& top) { return Work(top) / "journal.tsv"; }

bool ReadJournal(const fs::path& top, Journal* j) {
  std::istringstream f(ReadAll(JournalAt(top)));
  std::string line;
  if (!std::getline(f, j->state)) return false;
  while (std::getline(f, line)) {
    const auto v = Split(line);
    if (v.size() != 3 || v[0].size() != 1 || !Allowed(v[2])) return false;
    j->moves.push_back({v[0][0], v[1], v[2]});
  }
  return true;
}
bool WriteJournal(const fs::path& top, const Journal& j) {
  std::string s = j.state + "\n";
  for (const Move& m : j.moves) s += std::string(1, m.what) + "\t" + m.fresh + "\t" + m.path + "\n";
  return WriteAll(JournalAt(top), s);
}

fs::path Yours(const fs::path& p) { return p.wstring() + L".yours"; }

// (a virus scanner or the Deck's indexer may hold a file for a moment)
bool MoveIt(const fs::path& from, const fs::path& to, int tries = 12) {
  for (int k = 0;; ++k) {
    if (MoveFileExW(from.c_str(), to.c_str(), 0)) return true;
    if (k + 1 >= tries) return false;
    Sleep(100);
  }
}

// `next` takes the place of `at`, which is kept as `aside`: never a moment without a file there (a power cut between two
// renames of the launcher left none to start) - a second name for the old file first, then the new one over the first.
// A running program too. (A disk without hard links: the two renames.)
bool Swap(const fs::path& next, const fs::path& at, const fs::path& aside, void (*step)() = [] {}) {
  if (!CreateHardLinkW(aside.c_str(), at.c_str(), nullptr)) {
    if (!MoveIt(at, aside)) return false;
    step();
    return MoveIt(next, at);
  }
  step();
  for (int k = 0; k < 12; ++k) {
    if (MoveFileExW(next.c_str(), at.c_str(), MOVEFILE_REPLACE_EXISTING)) return true;
    Sleep(100);
  }
  const DWORD e = GetLastError();
  DeleteFileW(aside.c_str());   // (only its second name)
  SetLastError(e);
  return false;
}

// Every move undone that was done (what was done is read from the disk: right after a power cut too).
bool Undo(const fs::path& top, const Journal& j) {
  bool ok = true;
  std::error_code ec;
  for (auto m = j.moves.rbegin(); m != j.moves.rend(); ++m) {
    const fs::path at = top / U8(m->path), fresh = Work(top) / m->fresh;
    const fs::path old = m->what == 'K' ? Yours(at) : OldAt(top, m->path);
    const bool placed = m->what != 'D' && !fs::exists(fresh, ec) && fs::exists(at, ec);
    if (m->what == 'N') {
      if (placed) ok = MoveIt(at, fresh) && ok;
    } else if (fs::exists(old, ec)) {
      // (old and at two names of one file: Swap stopped before the new one came; fresh and at: this stopped there)
      if (fs::exists(at, ec) && fs::equivalent(at, old, ec)) fs::remove(old, ec);
      else if (placed) ok = Swap(old, at, fresh) && ok;
      else if (fs::exists(at, ec)) ok = MoveFileExW(old.c_str(), at.c_str(), MOVEFILE_REPLACE_EXISTING) && ok;
      else ok = MoveIt(old, at) && ok;
    }
  }
  return ok;
}

bool AllInPlace(const fs::path& top, const Journal& j) {
  std::error_code ec;
  for (const Move& m : j.moves) {
    if (m.what != 'D' && (fs::exists(Work(top) / m.fresh, ec) || !fs::exists(top / U8(m.path), ec))) return false;
    if (m.what == 'D' && fs::exists(top / U8(m.path), ec)) return false;
  }
  return true;
}

// One launcher at a time in update\: the file held open.
struct Lock {
  HANDLE h = INVALID_HANDLE_VALUE;
  explicit Lock(const fs::path& top) {
    h = CreateFileW((Work(top) / "lock").c_str(), GENERIC_WRITE, 0, nullptr, OPEN_ALWAYS, FILE_ATTRIBUTE_NORMAL, nullptr);
  }
  ~Lock() { if (h != INVALID_HANDLE_VALUE) CloseHandle(h); }
  explicit operator bool() const { return h != INVALID_HANDLE_VALUE; }
};

HANDLE Start(const fs::path& exe, const std::wstring& args) {
  std::wstring cmd = L"\"" + exe.wstring() + L"\"" + (args.empty() ? L"" : L" " + args);
  STARTUPINFOW si{};
  si.cb = sizeof(si);
  PROCESS_INFORMATION pi{};
  if (!CreateProcessW(exe.c_str(), cmd.data(), nullptr, nullptr, FALSE, 0, nullptr, exe.parent_path().c_str(), &si, &pi))
    return nullptr;
  CloseHandle(pi.hThread);
  return pi.hProcess;
}

}  // namespace

int g_die_after = -1;
static void Die() { if (g_die_after >= 0 && g_die_after-- == 0) TerminateProcess(GetCurrentProcess(), 77); }

bool Allowed(const std::string& path) {
  if (path.empty() || path.size() > 400 || path[0] == '/' || path.find_first_of("\\:*?\"<>|\r\n\t") != std::string::npos)
    return false;
  std::string low = path;
  for (char& c : low) c = c >= 'A' && c <= 'Z' ? char(c + 32) : c;
  if (low.rfind("game files", 0) == 0 || low.rfind("collection/update/", 0) == 0) return false;
  std::istringstream s(low);
  for (std::string part; std::getline(s, part, '/');)
    if (part.empty() || part == "." || part == ".." || part == "userdata" || part.back() == '.' || part.back() == ' ') return false;
  return low.back() != '/';
}

bool Parse(const std::string& text, List* out) {
  *out = {};
  std::istringstream f(text);
  std::string line;
  if (!std::getline(f, line) || line != "llamasoft-museum-files\t1") return false;
  while (std::getline(f, line)) {
    if (line.empty()) continue;
    const auto v = Split(line);
    if (v[0] == "version" && v.size() == 2) out->version = v[1];
    else if (v[0] == "edition" && v.size() == 2) out->edition = v[1];
    else if (v[0] == "zip" && v.size() == 2) out->zip = v[1];
    else if (v[0] == "file" && v.size() == 7) {
      File x;
      uint64_t method = 0;
      if (!Number(v[1], &x.size) || v[2].size() != 64 || !Number(v[3], &x.at) || !Number(v[4], &x.packed) ||
          !Number(v[5], &method) || (method != 0 && method != 8) || !Allowed(v[6]))
        return false;
      x.sha = v[2], x.method = int(method);
      out->files[v[6]] = x;
    } else return false;
  }
  return PlainName(out->version) && PlainName(out->edition) && !out->files.empty();
}

int Compare(const std::string& a, const std::string& b) {
  size_t i = 0, k = 0;
  while (i < a.size() || k < b.size()) {
    uint64_t x = 0, y = 0;
    for (; i < a.size() && a[i] != '.'; ++i) if (a[i] >= '0' && a[i] <= '9') x = x * 10 + uint64_t(a[i] - '0');
    for (; k < b.size() && b[k] != '.'; ++k) if (b[k] >= '0' && b[k] <= '9') y = y * 10 + uint64_t(b[k] - '0');
    if (x != y) return x < y ? -1 : 1;
    ++i, ++k;
  }
  return 0;
}

std::string Installed(const fs::path& top) {
  std::error_code ec;
  if (!fs::exists(In(top) / kInstalled, ec)) return "";
  List l;
  return Parse(ReadAll(In(top) / kInstalled), &l) ? l.version : "";
}

At Recover(const fs::path& top) {
  std::error_code ec;
  if (!fs::exists(JournalAt(top), ec)) return At::Normal;
  LogIn(top);
  Journal j;
  if (!ReadJournal(top, &j)) return At::Normal;
  Lock lock(top);
  if (!lock) return At::Normal;   // (another launcher is at it)
  const fs::path tried = Work(top) / "tried";
  if (j.state == "applying" && AllInPlace(top, j)) {   // (stopped between the last move and the word of it)
    j.state = "applied";
    WriteJournal(top, j);
  }
  if (j.state == "applied" && !fs::exists(tried, ec)) {   // the new version's first start
    std::ofstream(tried) << "1";
    return At::Normal;
  }
  Say("%s - the version before is put back",
      j.state == "applied" ? "the new version never came up" : "the install was cut short");
  if (!Undo(top, j)) Say("not everything could be put back");
  else fs::remove(JournalAt(top), ec);
  fs::remove(tried, ec);
  return At::GoneBack;
}

void Started(const fs::path& top) {
  std::error_code ec;
  if (!fs::exists(Work(top), ec)) return;
  Journal j;
  if (ReadJournal(top, &j)) {
    if (j.state != "applied") return;
    fs::remove(JournalAt(top), ec);
    LogIn(top), Say("the new version runs; the old files go");
  }
  // (the old launcher runs from there a moment longer. The new files of a stopped download stay: used the next time)
  std::thread([top] {
    for (int k = 0; k < 40; ++k) {
      bool left = false;
      std::error_code e;
      for (fs::directory_iterator it(Work(top), e), end; !e && it != end; it.increment(e)) {
        const std::string n = it->path().filename().string();
        if (n[0] != 'o' && n != "tried") continue;
        std::error_code r;
        if (!fs::remove(it->path(), r)) left = true;
      }
      if (!left) break;
      std::this_thread::sleep_for(std::chrono::milliseconds(500));
    }
    std::error_code e;
    fs::remove(Work(top) / "lock", e);
    fs::remove(Work(top), e);   // (only when empty)
  }).detach();
}

// ---------------------------------------------------------------------------------------------------- the updater

Updater::~Updater() { stop_ = true, Join(); }
void Updater::Join() { if (thread_.joinable()) thread_.join(); }

bool Updater::Fail(const std::string& why) {
  Say("%s", why.c_str());
  std::lock_guard<std::mutex> l(mutex_);
  error_ = why;
  return false;
}
std::string Updater::error() { std::lock_guard<std::mutex> l(mutex_); return error_; }
std::string Updater::version() { std::lock_guard<std::mutex> l(mutex_); return version_; }
std::vector<std::string> Updater::notes() { std::lock_guard<std::mutex> l(mutex_); return notes_; }

void Updater::Check(const fs::path& top, const std::string& releases) {
  if (state_ == State::Checking || state_ == State::Getting || state_ == State::Ready) return;
  Join();
  if (releases.empty() || Installed(top).empty()) return;
  LogIn(top);
  top_ = top, releases_ = releases;
  while (!releases_.empty() && releases_.back() == '/') releases_.pop_back();
  stop_ = false;
  state_ = State::Checking;
  thread_ = std::thread([this] { Run(false); });
}

void Updater::Fetch() {
  if (state_ != State::Offer && state_ != State::Failed) return;
  Join();
  stop_ = false;
  got_ = 0;
  state_ = State::Getting;
  thread_ = std::thread([this] { Run(true); });
}

void Updater::Cancel() {
  if (state_ != State::Getting) return;
  stop_ = true;
  Join();
  state_ = State::Offer;
}

void Updater::Run(bool fetch) {
  if (!fetch) { FindNew(); return; }
  const bool ok = FetchAll();
  state_ = ok ? State::Ready : stop_ ? State::Offer : State::Failed;
}

static bool GetText(const std::string& url, size_t most, std::string* out, const std::atomic<bool>& stop) {
  net::Get g;
  out->clear();
  if (!g.Open(url)) return false;
  char b[65536];
  for (int n; (n = g.Read(b, sizeof(b))) != 0;) {
    if (n < 0 || stop || out->size() + size_t(n) > most) return false;
    out->append(b, size_t(n));
  }
  return true;
}

bool Updater::FindNew() {
  if (!Parse(ReadAll(In(top_) / kInstalled), &now_)) { state_ = State::NoAnswer; return false; }
  std::string text;
  if (!GetText(releases_ + "/latest/download/latest-" + now_.edition + ".tsv", 256 * 1024, &text, stop_)) {
    state_ = State::NoAnswer;   // (offline, or nothing there: silent)
    return false;
  }
  std::istringstream f(text);
  std::string line, version, name, sha;
  std::vector<std::string> notes;
  bool known = std::getline(f, line) && line == "llamasoft-museum-latest\t1";
  const bool ours = line.rfind("llamasoft-museum-latest\t", 0) == 0;
  while (std::getline(f, line)) {
    const auto v = Split(line);
    if (v[0] == "version" && v.size() == 2) version = v[1];
    else if (v[0] == "tag" && v.size() == 2) tag_ = v[1];
    else if (v[0] == "files" && v.size() == 3) name = v[1], sha = v[2];
    else if (v[0] == "new" && v.size() == 2 && notes.size() < 12) notes.push_back(v[1]);
  }
  if (!ours || !PlainName(version)) { state_ = State::NoAnswer; return false; }
  if (Compare(version, now_.version) <= 0) { state_ = State::UpToDate; return true; }
  {
    std::lock_guard<std::mutex> l(mutex_);
    version_ = version, notes_ = notes;
  }
  if (!known) { state_ = State::Elsewhere; return true; }   // (a later kind of release)
  if (!PlainName(tag_) || !PlainName(name) || !GetText(releases_ + "/download/" + tag_ + "/" + name, 16 << 20, &text, stop_) ||
      Hash(text) != sha || !Parse(text, &next_) || next_.version != version || next_.edition != now_.edition ||
      !PlainName(next_.zip) || !next_.files.count(collection::kExe)) {
    state_ = State::NoAnswer;
    return Fail("the new version's list of files is not right");
  }
  list_text_ = text;
  // What is to come: each file not as the new version has it. (As installed: known without reading it.)
  get_.clear(), drop_.clear();
  uint64_t total = 0;
  std::error_code ec;
  for (const auto& [path, x] : next_.files) {
    if (stop_) { state_ = State::Idle; return false; }
    const fs::path at = top_ / U8(path);
    if (fs::is_regular_file(at, ec) && fs::file_size(at, ec) == x.size) {
      const auto was = now_.files.find(path);
      if (was != now_.files.end() ? was->second.sha == x.sha : HashFile(at) == x.sha) continue;
    }
    get_.push_back(path);
    total += x.packed;
  }
  for (const auto& [path, x] : now_.files)
    if (!next_.files.count(path)) drop_.push_back(path);
  total_ = total;
  Say("%s is out (this is %s): %zu files to get, %.1f MB, %zu to go", version.c_str(), now_.version.c_str(), get_.size(), total / 1e6, drop_.size());
  state_ = State::Offer;
  return true;
}

bool Updater::FetchAll() {
  std::error_code ec;
  fs::create_directories(Work(top_), ec);
  Lock lock(top_);
  if (!lock) return Fail("another launcher is updating");
  if (fs::exists(JournalAt(top_), ec)) return Fail("an update is not finished: start the launcher again");
  // what an earlier try left is used
  uint64_t need = 0;
  std::vector<std::string> want;
  for (const std::string& path : get_) {
    const File& x = next_.files[path];
    const fs::path at = NewAt(top_, path, x.sha);
    if (fs::exists(at, ec) && fs::file_size(at, ec) == x.size && HashFile(at) == x.sha) { got_ += x.packed; continue; }
    want.push_back(path);
    need += x.size;
    if (stop_) return false;
  }
  const fs::space_info room = fs::space(Work(top_), ec);
  if (!ec && room.available < need + (64ull << 20)) {
    char m[96];
    std::snprintf(m, sizeof(m), "not enough room on the disk: %.0f MB needed", (need + (64ull << 20)) / 1e6);
    return Fail(m);
  }
  std::sort(want.begin(), want.end(), [&](const auto& a, const auto& b) { return next_.files[a].at < next_.files[b].at; });
  const std::string url = releases_ + "/download/" + tag_ + "/" + next_.zip;
  std::vector<uint8_t> in(256 * 1024), out(256 * 1024);
  size_t i = 0;
  int tries = 0;
  std::string why = "the download stopped";
  while (i < want.size()) {
    if (stop_) return false;
    if (tries > 0) {   // (1, 2, 4, 8 s)
      for (int k = 0; k < 10 << (tries - 1); ++k) {
        if (stop_) return false;
        std::this_thread::sleep_for(std::chrono::milliseconds(100));
      }
    }
    size_t last = i;   // the files got in one go
    uint64_t end = next_.files[want[i]].at + next_.files[want[i]].packed;
    while (last + 1 < want.size()) {
      const File& x = next_.files[want[last + 1]];
      if (x.at < end || x.at - end > kGap) break;
      end = x.at + x.packed;
      ++last;
    }
    uint64_t pos = next_.files[want[i]].at;
    net::Get g;
    size_t have = 0, used = 0;
    const bool empty = end == pos;   // (nothing but empty files)
    bool ok = empty || g.Open(url, pos, end - pos);
    if (!ok && g.status() == 200) return Fail("the server cannot send a part of a file");
    for (; ok && i <= last; ++i) {
      const File& x = next_.files[want[i]];
      const uint64_t started = got_;
      const fs::path at = NewAt(top_, want[i], x.sha);
      std::ofstream f(at, std::ios::binary | std::ios::trunc);
      z_stream z{};
      if (x.method == 8 && inflateInit2(&z, -MAX_WBITS) != Z_OK) return Fail("out of memory");
      Sha256 h;
      uint64_t left = x.packed, made = 0;
      while (ok && (left || pos < x.at)) {
        if (used == have) {
          const int n = stop_ ? -1 : g.Read(in.data(), int(in.size()));
          if (n <= 0) { ok = false; break; }
          have = size_t(n), used = 0;
        }
        if (pos < x.at) {   // (what lies between two files)
          const size_t k = size_t(std::min<uint64_t>(x.at - pos, have - used));
          used += k, pos += k;
          continue;
        }
        const size_t k = size_t(std::min<uint64_t>(left, have - used));
        if (x.method == 0) {
          f.write(reinterpret_cast<const char*>(&in[used]), std::streamsize(k)), h.Add(&in[used], k), made += k;
        } else {
          z.next_in = &in[used], z.avail_in = uInt(k);
          do {
            z.next_out = out.data(), z.avail_out = uInt(out.size());
            const int r = inflate(&z, Z_NO_FLUSH);
            const size_t n = out.size() - z.avail_out;
            f.write(reinterpret_cast<const char*>(out.data()), std::streamsize(n)), h.Add(out.data(), n), made += n;
            if (r != Z_OK && r != Z_STREAM_END && r != Z_BUF_ERROR) ok = false;
            if (r == Z_STREAM_END) break;
          } while (ok && made <= x.size && (z.avail_in || z.avail_out == 0));
        }
        used += k, pos += k, left -= k, got_ += k;
      }
      if (x.method == 8) inflateEnd(&z);
      f.close();
      if (ok && f.fail()) return Fail("could not write to the disk");
      if (ok && (made != x.size || h.Hex() != x.sha)) ok = false, why = "a file came damaged: " + want[i];
      if (!ok) {
        got_ = started;
        fs::remove(at, ec);
        break;
      }
      tries = 0;
    }
    if (!ok && ++tries > 4) return Fail(why);
  }
  return true;
}

bool Updater::Install(std::string* err) {
  Join();
  if (state_ != State::Ready) return false;
  std::error_code ec;
  Lock lock(top_);
  auto bad = [&](const std::string& why) {
    Fail(why);
    *err = why;
    state_ = State::Failed;
    return false;
  };
  if (!lock) return bad("another launcher is updating");
  for (fs::directory_iterator it(Work(top_), ec), end; !ec && it != end; it.increment(ec))   // (an older install's)
    if (const std::string n = it->path().filename().string(); n[0] == 'o' || n == "tried") {
      std::error_code r;
      fs::remove(it->path(), r);
    }
  Journal j;
  j.state = "applying";
  Move launcher{0, "", ""};
  for (const std::string& path : get_) {
    const fs::path at = top_ / U8(path);
    const char what = !fs::exists(at, ec) ? 'N' : now_.files.count(path) ? 'R' : 'K';
    if (what == 'K' && fs::exists(Yours(at), ec)) return bad(path + ".yours is in the way");
    const Move m{what, NewAt(top_, path, next_.files[path].sha).filename().string(), path};
    if (path == collection::kExe) launcher = m;
    else j.moves.push_back(m);
  }
  for (const std::string& path : drop_) {   // gone from the new version: only as it was installed
    const fs::path at = top_ / U8(path);
    if (fs::exists(at, ec) && HashFile(at) == now_.files[path].sha) j.moves.push_back({'D', "-", path});
  }
  const std::string list = std::string(collection::kInside) + "/" + kInstalled;
  if (!WriteAll(Work(top_) / "list", list_text_)) return bad("could not write to the disk");
  j.moves.push_back({'R', "list", list});
  if (launcher.what) j.moves.push_back(launcher);   // (the launcher itself last)
  if (!WriteJournal(top_, j)) return bad("could not write to the disk");
  Die();
  for (const Move& m : j.moves) {
    const fs::path at = top_ / U8(m.path), fresh = Work(top_) / m.fresh;
    fs::create_directories(at.parent_path(), ec);
    bool ok = true;
    if (m.what == 'N') ok = MoveIt(fresh, at);
    else if (m.what == 'D') ok = MoveIt(at, OldAt(top_, m.path));
    else ok = Swap(fresh, at, m.what == 'K' ? Yours(at) : OldAt(top_, m.path), Die);
    Die();
    if (!ok) {
      const DWORD e = GetLastError();
      const bool back = Undo(top_, j);
      if (back) fs::remove(JournalAt(top_), ec);
      const std::string name = U8(m.path).filename().string();
      return bad((e == ERROR_SHARING_VIOLATION || e == ERROR_ACCESS_DENIED ? name + " is in use: close the other programs of the collection"
                                                                          : "could not put " + name + " in place") +
                 (back ? "" : " (start the launcher again)"));
    }
  }
  j.state = "applied";
  WriteJournal(top_, j);
  Die();
  Say("%s in place (%zu moves)", next_.version.c_str(), j.moves.size());
  return true;
}

void Watch(const fs::path& top, const std::wstring& args) {
  const fs::path exe = top / collection::kExe;
  HANDLE p = Start(exe, args);
  std::error_code ec;
  const uint64_t until = GetTickCount64() + 120000;
  while (p && GetTickCount64() < until) {
    if (!fs::exists(JournalAt(top), ec)) { CloseHandle(p); return; }   // it runs
    if (WaitForSingleObject(p, 200) == WAIT_OBJECT_0) break;
  }
  if (p && WaitForSingleObject(p, 0) != WAIT_OBJECT_0) { CloseHandle(p); return; }   // (slow, but there: the next start sees)
  if (p) CloseHandle(p);
  Journal j;
  if (!fs::exists(JournalAt(top), ec) || !ReadJournal(top, &j)) return;
  Say("the new version did not start - the version before is put back");
  if (Undo(top, j)) fs::remove(JournalAt(top), ec);
  fs::remove(Work(top) / "tried", ec);
  if (HANDLE q = Start(exe, L"--update-undone")) CloseHandle(q);
}

}  // namespace update
