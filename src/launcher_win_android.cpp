// launcher_win_android.cpp - launcher_win.h, wine_prefix.h, steam_shortcut.h and the updater on Android: there is no
// Steam, no Proton and no other program's window; the app is brought up to date by installing its next .apk.
#include "launcher_win.h"

#include <SDL3/SDL.h>

#include <chrono>
#include <fstream>
#include <iterator>
#include <thread>

#include "steam_shortcut.h"
#include "update/update.h"
#include "wine_prefix.h"

namespace fs = std::filesystem;

DWORD WaitForSingleObject(HANDLE, DWORD ms) {
  if (!android::Running()) return WAIT_OBJECT_0;
  std::this_thread::sleep_for(std::chrono::milliseconds(ms > 1000 ? 1000 : ms));
  return android::Running() ? WAIT_TIMEOUT : WAIT_OBJECT_0;
}

namespace lwin {
HANDLE FindProcess(const wchar_t*) { return nullptr; }
std::string ReadFile(const fs::path& p) {
  std::ifstream f(p, std::ios::binary);
  return std::string(std::istreambuf_iterator<char>(f), {});
}
std::string VdfValue(const std::string&, const std::string&, size_t) { return {}; }
bool UnderWine() { return false; }
bool LinuxProcessRunning(const wchar_t*) { return false; }
fs::path HostPath(std::string p) { return p; }
std::vector<fs::path> SteamRoots() { return {}; }
std::vector<fs::path> SteamLibraries() { return {}; }
fs::path SteamGameDir(const char*) { return {}; }
fs::path SteamExePath() { return {}; }
bool RunDetached(const fs::path&, const std::wstring&) { return false; }
HWND FindProcessWindow(DWORD) { return nullptr; }
HWND FindGameWindow(DWORD) { return nullptr; }
bool CoversMonitor(HWND) { return false; }
bool ForceForeground(HWND) { return true; }
bool CopyIfDifferent(const fs::path& src, const fs::path& dst) {
  std::error_code ec;
  fs::copy_file(src, dst, fs::copy_options::overwrite_existing, ec);
  return !ec;
}
std::string SteamLaunchOptions(const char*) { return {}; }
bool SuspendProcess(HANDLE) { return false; }
bool ResumeProcess(HANDLE) { return false; }
bool CaptureWindow(HWND, std::vector<uint32_t>*, int*, int*) { return false; }
}  // namespace lwin

namespace wineprefix {
const char* Name(State) { return "none"; }
State Look(const char*, const std::wstring&, const std::wstring&) { return State::Failed; }
State Prepare(const char*, const std::wstring&, const std::wstring&, std::string*) { return State::Failed; }
bool PrepareOwn(const std::wstring&, const std::wstring&) { return false; }
}  // namespace wineprefix

namespace steamsc {
Shortcut Find(const std::vector<fs::path>&, const std::wstring&) { return {}; }
std::string Add(Shortcut&, const std::string&, const fs::path&, const fs::path&) { return "no Steam here"; }
std::string WriteArt(const Shortcut&, const fs::path&) { return "no Steam here"; }
}  // namespace steamsc

namespace update {
std::string Installed(const fs::path&) { return {}; }
At Recover(const fs::path&) { return At::Normal; }
void Started(const fs::path&) {}
void Watch(const fs::path&, const std::wstring&) {}
Updater::~Updater() {}
void Updater::Check(const fs::path&, const std::string&) {}
void Updater::Fetch() {}
void Updater::Cancel() {}
bool Updater::Install(std::string*) { return false; }
std::string Updater::version() { return {}; }
std::vector<std::string> Updater::notes() { return {}; }
std::string Updater::error() { return {}; }
}  // namespace update
