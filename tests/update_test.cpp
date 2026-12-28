// update_test.cpp - the updater's test (tools/update_check.py drives it). Copied into made-up play folders as
// LlamasoftMuseum.exe: as the launcher does, it puts a broken update back at its start, says what version it is
// (userdata\ran.txt) and counts as started - unless Collection\behaviour.txt says "crash".
//   (nothing)            a start
//   --get=ADDRESS        look, download, install, watch; --stop-at=N: stop after N bytes, then go on;
//                        --die=N: the program ends after N renames of the install, as a power cut would
//   --no-replace         a file in use can be renamed but not replaced (an older Windows, Wine)
//   --web=ADDRESS        by hand: 200000 bytes from the 1000th of a file on the real web, their SHA-256
//   --units              versions, paths, SHA-256
#include <windows.h>

#include <cstdio>
#include <fstream>
#include <string>

#include "collection.h"
#include "update/net.h"
#include "update/sha256.h"
#include "update/update.h"

namespace fs = std::filesystem;
using update::Updater;

static int Units() {
  int bad = 0;
  auto is = [&](bool ok, const char* what) { if (!ok) ++bad, std::printf("WRONG: %s\n", what); };
  Sha256 a, b, c;
  a.Add("abc", 3);
  is(a.Hex() == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad", "sha abc");
  is(b.Hex() == "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855", "sha of nothing");
  for (int i = 0; i < 1000; ++i) c.Add("aaaaaaaaaa", 10);
  is(c.Hex() == "27dd1f61b867b6a0f6e9d8a41c43231de52107e53ae424de8f847b821db4b711", "sha of 10000 a");
  is(update::Compare("1.0.9", "1.0.10") < 0 && update::Compare("1.1", "1.0.9") > 0 && update::Compare("1.0", "1.0.0") == 0, "versions");
  for (const char* p : {"README.txt", "Collection/library/C64/a b (1984).prg", "Collection/update.txt"}) is(update::Allowed(p), p);
  for (const char* p : {"", "/a", "../a", "Collection/../../a", "C:/a", "a\\b", "Collection/userdata/x", "Collection/tempest/UserData/x",
                        "Game Files/a", "game files/README.txt", "Collection/update/x", "a/", "a//b", "a./b", "a /b", "a:b"})
    is(!update::Allowed(p), p);
  std::printf("units: %d wrong\n", bad);
  return bad;
}

int main(int argc, char** argv) {
  wchar_t me[1024];
  GetModuleFileNameW(nullptr, me, 1024);
  const fs::path top = fs::path(me).parent_path(), in = top / collection::kInside;
  std::string url, how;
  uint64_t stop_at = 0;
  bool undone = false;
  for (int i = 1; i < argc; ++i) {
    const std::string a = argv[i];
    if (a == "--units") return Units();
    if (a.rfind("--web=", 0) == 0) {
      net::Get g;
      const bool ok = g.Open(a.substr(6), 1000, 200000);
      Sha256 h;
      char b[8192];
      int all = 0;
      for (int n; ok && (n = g.Read(b, sizeof(b))) > 0; all += n) h.Add(b, size_t(n));
      std::printf("%s status %d, %d bytes, %s\n", ok ? "ok" : "failed", g.status(), all, h.Hex().c_str());
      return ok ? 0 : 1;
    }
    if (a.rfind("--get=", 0) == 0) url = a.substr(6);
    if (a.rfind("--stop-at=", 0) == 0) stop_at = std::stoull(a.substr(10));
    if (a.rfind("--die=", 0) == 0) update::g_die_after = std::atoi(a.c_str() + 6);
    if (a == "--update-undone") undone = true;
    if (a == "--no-replace") update::g_no_replace = true;
  }
  if (update::Recover(top) == update::At::GoneBack) {
    std::system(("\"\"" + (top / collection::kExe).string() + "\" --update-undone\"").c_str());
    return 0;
  }
  std::getline(std::ifstream(in / "behaviour.txt"), how);
  if (url.empty() && how == "crash") return 3;
  std::ofstream(in / "userdata" / "ran.txt", std::ios::app) << update::Installed(top) << (undone ? " undone" : "") << "\n";
  update::Started(top);
  Sleep(url.empty() ? 1500 : 200);
  if (url.empty()) return 0;
  Updater u;
  u.Check(top, url);
  while (u.state() == Updater::State::Checking) Sleep(5);
  std::printf("state %d version %s size %llu\n", int(u.state()), u.version().c_str(), static_cast<unsigned long long>(u.size()));
  for (const std::string& n : u.notes()) std::printf("new: %s\n", n.c_str());
  if (u.state() != Updater::State::Offer) return 10 + int(u.state());
  u.Fetch();
  while (u.state() == Updater::State::Getting) {
    if (stop_at && u.got() >= stop_at) {
      u.Cancel();
      std::printf("stopped at %llu\n", static_cast<unsigned long long>(u.got()));
      stop_at = 0;
      u.Fetch();
    }
    Sleep(1);
  }
  if (u.state() != Updater::State::Ready) { std::printf("failed: %s\n", u.error().c_str()); return 20; }
  std::string err;
  if (!u.Install(&err)) { std::printf("not installed: %s\n", err.c_str()); return 21; }
  std::printf("installed\n");
  std::fflush(stdout);
  update::Watch(top, L"");
  return 0;
}
