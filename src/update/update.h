// update.h - the launcher brings itself up to date (owner 2026-12-23). A release on the web is its one zip and two small
// lists (tools/release_manifest.py): latest-<edition>.tsv (the newest version, what is new) and that version's own list
// of files, with where each lies in the zip - so only the files that changed are fetched, out of the middle of the zip.
//
// Only a release has Collection\installed.tsv (the list it was installed by): without it (a build, a private play
// folder) nothing here does anything. Only files of those two lists are ever touched; never a userdata\ or Game Files\.
//
// The install can be undone at every step: the new files wait in Collection\update\, checked; journal.tsv there says what
// will be moved; the old files are kept until the new launcher has shown its picture (Started). If it never does, the
// old launcher (still running, unseen: Watch) or the next start (Recover) puts everything back.
#pragma once
#include <atomic>
#include <cstdint>
#include <filesystem>
#include <map>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

namespace update {

struct File {
  uint64_t size = 0;
  std::string sha;
  uint64_t at = 0, packed = 0;   // in the zip: its data's place and length
  int method = 0;                // 0 stored, 8 deflated
};
struct List {
  std::string version, edition, zip;
  std::map<std::string, File> files;   // by path from the top ("Collection/retro8.exe")
};
bool Parse(const std::string& text, List* out);   // false: not ours, or a path that isn't allowed
bool Allowed(const std::string& path);
int Compare(const std::string& a, const std::string& b);   // versions: < 0, 0, > 0
std::string Installed(const std::filesystem::path& top);   // the installed version ("" : not a release)

extern bool g_no_replace;  // (tests: a file in use can be renamed but not replaced, as on some Windows / Wine / disks)
extern int g_die_after;   // (tests: Install ends the program after so many renames, as a power cut would; -1: never)

// ---- the start of the program, before anything else ----
enum class At { Normal, GoneBack };   // GoneBack: the old version is back - start the launcher again and leave
At Recover(const std::filesystem::path& top);
bool Pending(const std::filesystem::path& top);   // an update's first start: the old launcher is watching THIS process
void Started(const std::filesystem::path& top);   // it runs: the old files go (on a thread)

// ---- while it runs ----
class Updater {
 public:
  ~Updater();
  enum class State { Idle, Checking, UpToDate, NoAnswer, Offer, Elsewhere, Getting, Ready, Failed };
  // Elsewhere: newer than this updater understands - to be fetched by hand from the page
  void Check(const std::filesystem::path& top, const std::string& releases);   // the releases page's address
  void Fetch();        // after Offer / Failed: gets and checks the changed files -> Ready
  void Cancel();       // what is here already is used the next time
  bool Install(std::string* err);   // after Ready: everything moved into place, or everything as it was
  // (Android: hands the .apk to the system's installer and says false: the state stays Ready while it asks, then Failed -
  // or the app is replaced under us)
  State state() const { return state_; }
  std::string version();
  std::vector<std::string> notes();
  uint64_t size() const { return total_; }   // to download
  uint64_t got() const { return got_; }
  std::string error();
  std::string hint();   // Android: what else to know before saying yes ("": nothing)
 private:
  void Run(bool fetch);
  bool FindNew();
  bool FetchAll();
  bool Fail(const std::string& why);
  void Join();
  void InstallNow();   // (Android)
  std::filesystem::path top_;
  std::string releases_, tag_, list_text_;
  List now_, next_;
  std::vector<std::string> get_, drop_;   // paths
  std::string version_, error_;
  std::vector<std::string> notes_;
  std::mutex mutex_;
  std::thread thread_;
  std::atomic<State> state_{State::Idle};
  std::atomic<uint64_t> total_{0}, got_{0};
  std::atomic<bool> stop_{false};
};

// After Install: starts the new launcher and waits, unseen, until it runs - or puts the old version back and starts
// that. Then the program ends. (args: what to give the new one)
void Watch(const std::filesystem::path& top, const std::wstring& args);

}  // namespace update
