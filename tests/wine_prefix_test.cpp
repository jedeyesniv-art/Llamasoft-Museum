// wine_prefix_test.cpp - src/wine_prefix.cpp on a made-up Steam Deck: a Steam folder with two games and their Proton
// folders in the folder given. Prints each check; the exit code is how many went wrong.
#include <cstdio>
#include <cstdlib>
#include <filesystem>
#include <fstream>

#include "../src/launcher_win.h"
#include "../src/wine_prefix.h"

namespace fs = std::filesystem;
using wineprefix::State;

static int g_bad = 0;
static void Check(const char* what, bool ok) {
  std::printf("%s  %s\n", ok ? "ok   " : "WRONG", what);
  g_bad += !ok;
}
static void Write(const fs::path& p, const std::string& s) {
  fs::create_directories(p.parent_path());
  std::ofstream(p, std::ios::binary) << s;
}

int main(int argc, char** argv) {
  if (argc < 2) return 99;
  const fs::path top = fs::absolute(argv[1]);
  std::error_code ec;
  fs::remove_all(top / "deck", ec);
  const fs::path steam = top / "deck" / "steam", card = top / "deck" / "card", proc = top / "deck" / "proc";
  const std::string reg =
      "WINE REGISTRY Version 2\n;; All keys relative to \\\\User\\\\S-1-5-21-0-0-0-1000\n\n#arch=win64\n\n"
      "[Software\\\\Wine\\\\DllOverrides] 1700000000\n#time=1da1\n\"atl100\"=\"native,builtin\"\n\n"
      "[Volatile Environment] 1700000000\n\"A\"=\"[not a section]\"\n";
  Write(steam / "steamapps" / "libraryfolders.vdf", "\"libraryfolders\"\n{\n \"1\"\n {\n  \"path\"  \"/card\"\n }\n}\n");
  Write(card / "steamapps" / "appmanifest_906110.acf", "\"AppState\"\n{\n \"installdir\"  \"Minotaur Arcade\"\n}\n");
  Write(card / "steamapps" / "common" / "Minotaur Arcade" / "x.txt", "x");
  Write(card / "steamapps" / "appmanifest_27800.acf", "\"AppState\"\n{\n \"installdir\"  \"Space Giraffe\"\n}\n");
  Write(card / "steamapps" / "common" / "Space Giraffe" / "x.txt", "x");
  const fs::path pfx = card / "steamapps" / "compatdata" / "906110" / "pfx", file = pfx / "user.reg";
  Write(file, reg);
  Write(proc / "77" / "environ", std::string("A=1\0STEAM_COMPAT_DATA_PATH=/card/steamapps/compatdata/906110\0B=2\0", 66));
  Write(proc / "77" / "cmdline", "wineserver");
  // (Linux paths: on "Z:" - here the folder itself)
  _putenv_s("LAUNCHER_LINUX_DRIVE", (top / "deck").string().c_str());
  _putenv_s("STEAM_COMPAT_CLIENT_INSTALL_PATH", "/steam");
  _putenv_s("LAUNCHER_NO_REGISTRY", "1");
  _putenv_s("LAUNCHER_FAKE_WINE", "1");
  _putenv_s("LAUNCHER_PROC_DIR", proc.string().c_str());

  const wchar_t* exe = L"MinotaurArcade.exe";
  const wchar_t* dlls = L"d3d11,opengl32=n,b";
  std::string note;
  Check("the DLLs' names", wineprefix::Dlls(dlls) == std::vector<std::string>{"d3d11", "opengl32"});
  Check("a game never started: no folder", wineprefix::Prepare("27800", L"SpaceGiraffePC.exe", L"d3d9=n,b", &note) == State::NoPrefix);
  Check("seen as not set", wineprefix::Look("906110", exe, dlls) == State::Written);
  Check("its Wine running: not touched", wineprefix::Prepare("906110", exe, dlls, &note) == State::Busy && lwin::ReadFile(file) == reg);
  fs::remove_all(proc / "77", ec);
  Check("written", wineprefix::Prepare("906110", exe, dlls, &note) == State::Written);
  const std::string after = lwin::ReadFile(file);
  Check("everything before is as it was", after.rfind(reg, 0) == 0);
  Check("our section", after.substr(reg.size()).rfind("\n[Software\\\\Wine\\\\AppDefaults\\\\MinotaurArcade.exe\\\\DllOverrides] ", 0) == 0 &&
                           after.find("\n\"d3d11\"=\"native,builtin\"\n\"opengl32\"=\"native,builtin\"\n") != std::string::npos);
  Check("the file from before is kept", lwin::ReadFile(pfx / "user.reg.before-museum") == reg);
  Check("nothing left behind", !fs::exists(pfx / "user.reg.museum-new"));
  Check("then ready", wineprefix::Look("906110", exe, dlls) == State::Ready &&
                          wineprefix::Prepare("906110", exe, dlls, &note) == State::Ready && lwin::ReadFile(file) == after);

  // our section there already, with another value, another DLL and other sections round it
  bool ch = false;
  std::string t = "WINE REGISTRY Version 2\n\n[A] 1\n\"q\"=\"1\"\n\n[software\\\\wine\\\\appdefaults\\\\minotaurarcade.exe\\\\dlloverrides] 2\n"
                  "#time=5\n\"d3d11\"=\"builtin\"\n\"other\"=\"native\"\n\n[B] 3\n\"z\"=\"2\"\n";
  Check("a section there: mended", wineprefix::Override(t, "MinotaurArcade.exe", {"d3d11", "opengl32"}, &ch) && ch &&
      t == "WINE REGISTRY Version 2\n\n[A] 1\n\"q\"=\"1\"\n\n[software\\\\wine\\\\appdefaults\\\\minotaurarcade.exe\\\\dlloverrides] 2\n"
           "\"opengl32\"=\"native,builtin\"\n#time=5\n\"d3d11\"=\"native,builtin\"\n\"other\"=\"native\"\n\n[B] 3\n\"z\"=\"2\"\n");
  std::string e = "WINE REGISTRY Version 2\n\n[Software\\\\Wine\\\\AppDefaults\\\\X.exe\\\\DllOverrides] 2\n[B] 3\n";
  Check("an empty section", wineprefix::Override(e, "X.exe", {"a"}, &ch) && ch && e.find("2\n\"a\"=\"native,builtin\"\n") != std::string::npos &&
                                e.find("\n[B] 3\n") != std::string::npos);
  std::string bad = "nonsense";
  Check("not a registry file: left alone", !wineprefix::Override(bad, "X.exe", {"a"}, &ch) && bad == "nonsense");
  Write(file, "");
  Check("an empty file: failed, left alone", wineprefix::Prepare("906110", exe, dlls, &note) == State::Failed && lwin::ReadFile(file).empty());
  std::printf("%d wrong\n", g_bad);
  return g_bad;
}
