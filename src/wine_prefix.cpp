// wine_prefix.cpp - see wine_prefix.h.
#include "wine_prefix.h"

#include <cctype>
#include <cstdio>
#include <cstdlib>
#include <ctime>

#include "launcher_win.h"

namespace fs = std::filesystem;

namespace wineprefix {
namespace {

std::string Narrow(const std::wstring& s) {   // (program and DLL names: plain ASCII)
  std::string out;
  for (wchar_t c : s) out += char(c);
  return out;
}

std::string Lower(std::string s) {
  for (char& c : s) c = char(std::tolower(static_cast<unsigned char>(c)));
  return s;
}

// steamapps\compatdata\<app>\pfx\user.reg: in the library the game is in, else another; empty if there is none.
fs::path RegFile(const char* app) {
  std::error_code ec;
  std::vector<fs::path> libs;
  if (const fs::path game = lwin::SteamGameDir(app); !game.empty())
    libs.push_back(game.parent_path().parent_path().parent_path());
  for (const fs::path& l : lwin::SteamLibraries()) libs.push_back(l);
  for (const fs::path& l : libs) {
    const fs::path f = l / "steamapps" / "compatdata" / app / "pfx" / "user.reg";
    if (fs::is_regular_file(f, ec)) return f;
  }
  return {};
}

// Is anything of that prefix running (the game, or its Wine server a few seconds after it)? Each process's environment
// (Z:\proc\<pid>\environ) names its compatdata folder.
bool InUse(const char* app) {
  const char* dir_env = std::getenv("LAUNCHER_PROC_DIR");
  const std::wstring dir = dir_env ? fs::path(dir_env).wstring() : L"Z:\\proc";
  const std::string want = std::string("/compatdata/") + app + "/";
  const std::string want_end = std::string("/compatdata/") + app + '\0';   // (STEAM_COMPAT_DATA_PATH: no slash after)
  WIN32_FIND_DATAW fd;
  HANDLE h = FindFirstFileW((dir + L"\\*").c_str(), &fd);
  if (h == INVALID_HANDLE_VALUE) return false;
  bool found = false;
  do {
    if (!(fd.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY) || fd.cFileName[0] < L'0' || fd.cFileName[0] > L'9') continue;
    std::string env = lwin::ReadFile(fs::path(dir) / fd.cFileName / "environ");
    env += '\0';
    found = env.find(want) != std::string::npos || env.find(want_end) != std::string::npos;
  } while (!found && FindNextFileW(h, &fd));
  FindClose(h);
  return found;
}

}  // namespace

const char* Name(State s) {
  switch (s) {
    case State::Ready: return "ready";
    case State::Written: return "written";
    case State::NoPrefix: return "no Proton folder yet";
    case State::Busy: return "its Proton is running";
    case State::Failed: return "failed";
  }
  return "";
}

std::vector<std::string> Dlls(const std::wstring& overrides) {
  std::vector<std::string> out(1);
  for (char c : Narrow(overrides.substr(0, overrides.find(L'=')))) {
    if (c == ',') out.emplace_back();
    else out.back() += c;
  }
  return out;
}

// The file: "WINE REGISTRY Version 2", then sections - "[Software\\Wine\\...] <time>", "#..." lines, "name"="value"
// lines - with an empty line between them.
bool Override(std::string& text, const std::string& exe, const std::vector<std::string>& dlls, bool* changed) {
  *changed = false;
  if (text.rfind("WINE REGISTRY Version", 0) != 0) return false;
  const std::string head = "[Software\\\\Wine\\\\AppDefaults\\\\" + exe + "\\\\DllOverrides]";
  const std::string low = Lower(text);
  size_t at = low.find("\n" + Lower(head));
  if (at == std::string::npos) {   // no such section: one at the end
    if (text.back() != '\n') text += '\n';
    text += "\n" + head + " " + std::to_string(static_cast<long long>(std::time(nullptr))) + "\n";
    for (const std::string& d : dlls) text += "\"" + d + "\"=\"native,builtin\"\n";
    *changed = true;
    return true;
  }
  const size_t body = text.find('\n', at + 1);
  if (body == std::string::npos) return false;
  size_t end = text.find("\n[", body);   // (the next section, or the file's end)
  if (end == std::string::npos) end = text.size();
  std::string out, left = end > body ? text.substr(body + 1, end - body - 1) : "";
  std::vector<bool> have(dlls.size(), false);
  for (size_t a = 0; a < left.size();) {
    size_t nl = left.find('\n', a);
    if (nl == std::string::npos) nl = left.size();
    std::string line = left.substr(a, nl - a);
    for (size_t i = 0; i < dlls.size(); ++i) {
      const std::string key = "\"" + dlls[i] + "\"=";
      if (Lower(line).rfind(Lower(key), 0) != 0) continue;
      have[i] = true;
      if (line != key + "\"native,builtin\"") {
        line = key + "\"native,builtin\"";
        *changed = true;
      }
    }
    out += line + "\n";
    a = nl + 1;
  }
  std::string add;
  for (size_t i = 0; i < dlls.size(); ++i)
    if (!have[i]) add += "\"" + dlls[i] + "\"=\"native,builtin\"\n";
  if (!add.empty()) *changed = true;
  if (*changed) text = text.substr(0, body + 1) + add + out + (end < text.size() ? text.substr(end) : "");
  return true;
}

State Look(const char* app, const std::wstring& exe, const std::wstring& overrides) {
  const fs::path file = RegFile(app);
  if (file.empty()) return State::NoPrefix;
  std::string text = lwin::ReadFile(file);
  bool changed = false;
  if (!Override(text, Narrow(exe), Dlls(overrides), &changed)) return State::Failed;
  return changed ? State::Written : State::Ready;
}

State Prepare(const char* app, const std::wstring& exe, const std::wstring& overrides, std::string* note) {
  const fs::path file = RegFile(app);
  if (file.empty()) return State::NoPrefix;
  const std::u8string u = file.u8string();
  *note = std::string(u.begin(), u.end());
  std::string text = lwin::ReadFile(file);
  const size_t was = text.size();
  bool changed = false;
  if (!Override(text, Narrow(exe), Dlls(overrides), &changed)) return State::Failed;
  if (!changed) return State::Ready;
  if (InUse(app) || lwin::LinuxProcessRunning(exe.c_str())) return State::Busy;
  std::error_code ec;
  const fs::path keep = file.parent_path() / "user.reg.before-museum", tmp = file.parent_path() / "user.reg.museum-new";
  if (!fs::exists(keep, ec) && !fs::copy_file(file, keep, ec)) return State::Failed;
  bool ok = false;
  if (FILE* f = _wfopen(tmp.c_str(), L"wb")) {
    ok = std::fwrite(text.data(), 1, text.size(), f) == text.size();
    ok = std::fclose(f) == 0 && ok;
  }
  // (read back whole, and the file still the one read, before it takes its place)
  ok = ok && lwin::ReadFile(tmp) == text && fs::file_size(file, ec) == was && !ec;
  ok = ok && MoveFileExW(tmp.c_str(), file.c_str(), MOVEFILE_REPLACE_EXISTING | MOVEFILE_WRITE_THROUGH);
  if (!ok) {
    fs::remove(tmp, ec);
    return State::Failed;
  }
  return State::Written;
}

bool PrepareOwn(const std::wstring& exe, const std::wstring& overrides) {
  const std::wstring key = L"Software\\Wine\\AppDefaults\\" + exe + L"\\DllOverrides";
  static const wchar_t kOrder[] = L"native,builtin";
  bool ok = true;
  for (const std::string& d : Dlls(overrides))
    ok = RegSetKeyValueW(HKEY_CURRENT_USER, key.c_str(), std::wstring(d.begin(), d.end()).c_str(), REG_SZ, kOrder,
                         sizeof kOrder) == ERROR_SUCCESS && ok;
  return ok;
}

}  // namespace wineprefix
