// vr_runtime.cpp - see vr_runtime.h.
#include "vr_runtime.h"

#ifdef __ANDROID__   // (no PC headset there)

namespace vrrt {
bool SteamVrHere() { return false; }
ForStart::ForStart(bool) {}
ForStart::~ForStart() {}
}  // namespace vrrt

#else

#include <cstdlib>
#include <filesystem>

#include "launcher_win.h"

namespace fs = std::filesystem;

namespace vrrt {
namespace {

constexpr const wchar_t* kVar = L"XR_RUNTIME_JSON";

std::string Utf8(const fs::path& p) {
  const std::u8string u = p.u8string();
  return std::string(u.begin(), u.end());
}

fs::path Manifest(const fs::path& steamvr) {
  std::error_code ec;
  const fs::path f = steamvr / "steamxr_win64.json";
  return !steamvr.empty() && fs::exists(f, ec) ? f : fs::path();
}

// SteamVR's server running (LAUNCHER_FAKE_STEAMVR=<its folder>: tests, as if it ran from there); its folder if told.
bool Running(fs::path* dir) {
  if (const wchar_t* t = _wgetenv(L"LAUNCHER_FAKE_STEAMVR")) {
    *dir = t;
    return true;
  }
  HANDLE h = lwin::FindProcess(L"vrserver.exe");
  if (!h) return false;
  wchar_t path[1024];
  DWORD len = 1024;
  if (QueryFullProcessImageNameW(h, 0, path, &len))   // (SteamVR\bin\win64\vrserver.exe)
    *dir = fs::path(std::wstring(path, len)).parent_path().parent_path().parent_path();
  CloseHandle(h);
  return true;
}

// Where SteamVR is: the "runtime" list of OpenVR's own openvrpaths.vrpath, else Steam's folder for it.
fs::path Installed() {
  if (const wchar_t* local = _wgetenv(L"LOCALAPPDATA")) {
    const std::string s = lwin::ReadFile(fs::path(local) / "openvr" / "openvrpaths.vrpath");
    size_t i = s.find("\"runtime\"");
    i = i == std::string::npos ? i : s.find('[', i);
    std::string one;
    for (bool in = false; i != std::string::npos && ++i < s.size();) {
      if (!in && s[i] == ']') break;
      if (s[i] == '"') {
        if (in) {
          if (const fs::path m = Manifest(fs::path(std::u8string(one.begin(), one.end()))); !m.empty()) return m;
        }
        one.clear();
        in = !in;
      } else if (in) {
        if (s[i] == '\\' && i + 1 < s.size()) ++i;
        one += s[i];
      }
    }
  }
  return Manifest(lwin::SteamGameDir("250820"));
}

// The runtime the PC names ("" = none).
fs::path Named() {
  wchar_t buf[1024] = {};
  DWORD size = sizeof(buf);
  if (RegGetValueW(HKEY_LOCAL_MACHINE, L"SOFTWARE\\Khronos\\OpenXR\\1", L"ActiveRuntime", RRF_RT_REG_SZ, nullptr, buf,
                   &size) != ERROR_SUCCESS)
    return {};
  return buf;
}

}  // namespace

bool SteamVrHere() {
  if (lwin::UnderWine()) return false;
  fs::path dir;
  return (Running(&dir) && !Manifest(dir).empty()) || !Installed().empty();
}

ForStart::ForStart(bool wanted) {
  if (!wanted) return;
  if (const wchar_t* own = _wgetenv(kVar); own && *own) {
    say_ = "XR_RUNTIME_JSON is set already: " + Utf8(own);
    return;
  }
  if (lwin::UnderWine()) {
    say_ = "Proton's own";
    return;
  }
  const fs::path named = Named();
  std::error_code ec;
  const bool named_ok = !named.empty() && fs::exists(named, ec);
  fs::path dir;
  const bool running = Running(&dir);
  fs::path steam = Manifest(dir);
  if (steam.empty()) steam = Installed();
  say_ = "the PC names " + (named.empty() ? std::string("none") : Utf8(named) + (named_ok ? "" : " (not there)")) +
         "; SteamVR " + (running ? "running" : "not running") + (steam.empty() ? ", its runtime not found" : "");
  if (!steam.empty() && (running || !named_ok)) {
    set_ = SetEnvironmentVariableW(kVar, steam.c_str()) != 0;
    say_ += " -> SteamVR's: " + Utf8(steam);
  } else {
    say_ += " -> left as it is";
  }
}

ForStart::~ForStart() {
  if (set_) SetEnvironmentVariableW(kVar, nullptr);
}

}  // namespace vrrt

#endif
