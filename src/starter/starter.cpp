// THE STARTER: build\starter.exe - the museum's programs started by a small process instead of by the museum.
//
// Why (owner 2026-12-21, the Steam Deck: a slow frame of 50-110 ms at every game's start, though the museum started
// each on a worker thread): under Proton a Windows program starts another the Unix way - Wine fork()s the caller
// (twice: the child forks the new program and leaves) and then exec()s. A fork copies the caller's whole page table,
// and while it does, every other thread of the caller that touches memory waits: the museum, 2 GB and more by then,
// stood still. This program is started once, at the museum's very beginning, while the museum is still small; it
// stays a few MB, and every later start is its fork, not the museum's. (On Windows it changes nothing but who
// starts the program: the same command line, the same flags as Godot's OS.create_process.)
//
// Its requests, one a line on stdin (UTF-8, fields split by 0x1F; src/museum/starter.gd):
//   env  NAME VALUE     its own environment set - the programs started after it inherit it     (no answer)
//   start ID CMDLINE    a program started: "pid ID N", or "fail ID ERROR"; and "gone N" once it has ended
//   run  ID CMDLINE     a program run to its end, its output caught: "out ID EXITCODE TEXT" (TEXT's lines split by
//                       0x1E) - OS.execute's place
//   open ID TARGET      ShellExecute's "open" (a steam:// link)                                    (no answer)
//   end  N              a program it started ended (TerminateProcess)                              (no answer)
//   reap 0 EXE          a game let go: THE REAPER below                          "reaped TEXT", once it is known
//   quit                "bye", then it ends - once its reaps are done                              (the museum's end)
// ID 0: no answer wanted. stdin closed (the museum gone): it ends; what it started goes on (each of the museum's
// programs ends by itself as its link to the museum goes).
#include <windows.h>
#include <setupapi.h>
#include <shellapi.h>
#include <tlhelp32.h>

#include <atomic>
#include <map>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

namespace {

HANDLE g_in = nullptr, g_out = nullptr;
std::mutex g_say;
std::mutex g_procs_lock;
std::map<DWORD, HANDLE> g_procs;   // what it started and still runs (the handle kept: the pid not reused meanwhile)
std::mutex g_run;                  // one `run` at a time (its inheritable pipe must not leak into another's child)

const char US = '\x1f', RS = '\x1e';

void Say(std::string s) {
  s += '\n';
  std::lock_guard<std::mutex> g(g_say);
  DWORD n = 0;
  WriteFile(g_out, s.data(), DWORD(s.size()), &n, nullptr);
}

std::wstring Wide(const std::string& s) {
  if (s.empty()) return std::wstring();
  const int n = MultiByteToWideChar(CP_UTF8, 0, s.data(), int(s.size()), nullptr, 0);
  std::wstring w(size_t(n), L'\0');
  MultiByteToWideChar(CP_UTF8, 0, s.data(), int(s.size()), w.data(), n);
  return w;
}

std::vector<std::string> Split(const std::string& s, char c, size_t most) {
  std::vector<std::string> f;
  size_t at = 0;
  while (f.size() + 1 < most) {
    const size_t e = s.find(c, at);
    if (e == std::string::npos) break;
    f.push_back(s.substr(at, e - at));
    at = e + 1;
  }
  f.push_back(s.substr(at));
  return f;
}

// As Godot's OS.create_process: no handles inherited, no console window.
void Start(std::string id, std::string cmd) {
  std::wstring w = Wide(cmd);
  w.push_back(L'\0');
  STARTUPINFOW si{};
  si.cb = sizeof si;
  PROCESS_INFORMATION pi{};
  if (!CreateProcessW(nullptr, w.data(), nullptr, nullptr, FALSE, NORMAL_PRIORITY_CLASS | CREATE_NO_WINDOW, nullptr,
                      nullptr, &si, &pi)) {
    Say("fail" + std::string(1, US) + id + US + std::to_string(GetLastError()));
    return;
  }
  CloseHandle(pi.hThread);
  {
    std::lock_guard<std::mutex> g(g_procs_lock);
    g_procs[pi.dwProcessId] = pi.hProcess;
  }
  Say("pid" + std::string(1, US) + id + US + std::to_string(pi.dwProcessId));
  WaitForSingleObject(pi.hProcess, INFINITE);
  {
    std::lock_guard<std::mutex> g(g_procs_lock);
    g_procs.erase(pi.dwProcessId);
  }
  CloseHandle(pi.hProcess);
  Say("gone" + std::string(1, US) + std::to_string(pi.dwProcessId));
}

// As Godot's OS.execute with its output read (stderr too).
void Run(std::string id, std::string cmd) {
  std::lock_guard<std::mutex> one(g_run);
  SECURITY_ATTRIBUTES sa{sizeof sa, nullptr, TRUE};
  HANDLE r = nullptr, w = nullptr;
  HANDLE nul = CreateFileW(L"NUL", GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE, &sa, OPEN_EXISTING, 0, nullptr);
  if (!CreatePipe(&r, &w, &sa, 0)) {
    Say("out" + std::string(1, US) + id + US + "-1" + US);
    return;
  }
  SetHandleInformation(r, HANDLE_FLAG_INHERIT, 0);
  std::wstring c = Wide(cmd);
  c.push_back(L'\0');
  STARTUPINFOW si{};
  si.cb = sizeof si;
  si.dwFlags = STARTF_USESTDHANDLES;
  si.hStdInput = nul;
  si.hStdOutput = w;
  si.hStdError = w;
  PROCESS_INFORMATION pi{};
  const BOOL ok = CreateProcessW(nullptr, c.data(), nullptr, nullptr, TRUE, NORMAL_PRIORITY_CLASS | CREATE_NO_WINDOW,
                                 nullptr, nullptr, &si, &pi);
  CloseHandle(w);
  if (nul != INVALID_HANDLE_VALUE) CloseHandle(nul);
  std::string text;
  DWORD code = DWORD(-1);
  if (ok) {
    char buf[4096];
    DWORD n = 0;
    while (ReadFile(r, buf, sizeof buf, &n, nullptr) && n > 0) text.append(buf, n);
    WaitForSingleObject(pi.hProcess, INFINITE);
    GetExitCodeProcess(pi.hProcess, &code);
    CloseHandle(pi.hThread);
    CloseHandle(pi.hProcess);
  }
  CloseHandle(r);
  std::string flat;
  for (char ch : text) {
    if (ch == '\r') continue;
    flat += ch == '\n' ? RS : ch == US ? ' ' : ch;
  }
  Say("out" + std::string(1, US) + id + US + std::to_string(int(code)) + US + flat);
}

void End(DWORD pid) {
  std::lock_guard<std::mutex> g(g_procs_lock);
  auto it = g_procs.find(pid);
  if (it != g_procs.end()) {
    TerminateProcess(it->second, 1);
    return;
  }
  if (HANDLE h = OpenProcess(PROCESS_TERMINATE, FALSE, pid)) {
    TerminateProcess(h, 1);
    CloseHandle(h);
  }
}

// THE REAPER (owner 2026-12-22, the Deck: "the steam games were still running after leaving them"): a game's helper ends
// it when the museum's link goes, but under Wine a game's own ending can hang. Its processes are taken note of as it is
// let go - those alone: one started again meanwhile is not touched - and the ones still there kReapAfter ms on are
// ended. Under Wine also the Unix side, seen through Z:\\proc: a process gone for Wine can live on, its window with it.
constexpr DWORD kReapAfter = 5000;   // (the VR stand-in gives its game 3 s to close by itself)
std::atomic<int> g_reaping{0};

std::string ReadAll(const std::wstring& path) {
  std::string s;
  const HANDLE h = CreateFileW(path.c_str(), GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE, nullptr, OPEN_EXISTING, 0, nullptr);
  if (h == INVALID_HANDLE_VALUE) return s;
  char buf[4096];
  DWORD n = 0;
  while (s.size() < 65536 && ReadFile(h, buf, sizeof buf, &n, nullptr) && n > 0) s.append(buf, n);
  CloseHandle(h);
  return s;
}

// (which Proton a Unix process belongs to: Steam's own copy of the game has another prefix)
std::string Prefix(const std::wstring& pid) {
  const std::string e = std::string(1, '\0') + ReadAll(L"Z:\\proc\\" + pid + L"\\environ");
  const std::string key = std::string(1, '\0') + "WINEPREFIX=";
  const size_t at = e.find(key);
  return at == std::string::npos ? std::string() : std::string(e.c_str() + at + key.size());
}

// The Unix processes whose program is `exe`, of our own prefix: pid -> its start time (a pid used again is another).
std::map<std::wstring, std::string> UnixOnes(const std::string& exe) {
  std::map<std::wstring, std::string> m;
  static const bool wine = GetProcAddress(GetModuleHandleW(L"ntdll.dll"), "wine_get_version") != nullptr;
  if (!wine) return m;
  static const std::string ours = Prefix(L"self");
  WIN32_FIND_DATAW d;
  const HANDLE f = FindFirstFileW(L"Z:\\proc\\*", &d);
  if (f == INVALID_HANDLE_VALUE) return m;
  do {
    if (d.cFileName[0] < L'0' || d.cFileName[0] > L'9') continue;
    const std::wstring pid = d.cFileName;
    const std::string cmd = ReadAll(L"Z:\\proc\\" + pid + L"\\cmdline").c_str();   // (its first word)
    const size_t cut = cmd.find_last_of("/\\");
    if (_stricmp(cmd.c_str() + (cut == std::string::npos ? 0 : cut + 1), exe.c_str()) != 0) continue;
    if (ours.empty() || Prefix(pid) != ours) continue;
    const std::string stat = ReadAll(L"Z:\\proc\\" + pid + L"\\stat");
    const size_t e = stat.rfind(')');
    if (e == std::string::npos) continue;
    const std::vector<std::string> w = Split(stat.substr(e + 1), ' ', 60);   // ("", state, ppid, ...; the 22nd field: started)
    if (w.size() > 20 && w[1] != "Z") m[pid] = w[20];
  } while (FindNextFileW(f, &d));
  FindClose(f);
  return m;
}

void Reap(std::string exe) {
  std::vector<HANDLE> ones;
  const std::wstring name = Wide(exe);
  const HANDLE snap = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
  PROCESSENTRY32W e{};
  e.dwSize = sizeof e;
  if (snap != INVALID_HANDLE_VALUE) {
    for (BOOL ok = Process32FirstW(snap, &e); ok; ok = Process32NextW(snap, &e))
      if (_wcsicmp(e.szExeFile, name.c_str()) == 0)
        if (HANDLE h = OpenProcess(PROCESS_TERMINATE | SYNCHRONIZE, FALSE, e.th32ProcessID)) ones.push_back(h);
    CloseHandle(snap);
  }
  const auto unix_then = UnixOnes(exe);
  const auto left = [&] { int n = 0; for (HANDLE h : ones) n += WaitForSingleObject(h, 0) == WAIT_TIMEOUT; return n; };
  const auto unix_left = [&] {
    std::vector<std::wstring> v;
    for (const auto& u : UnixOnes(exe)) { const auto it = unix_then.find(u.first); if (it != unix_then.end() && it->second == u.second) v.push_back(u.first); }
    return v;
  };
  const ULONGLONG t0 = GetTickCount64();
  while (left() > 0 && GetTickCount64() - t0 < kReapAfter) Sleep(100);
  const int stayed = left();
  std::string say = exe + ": " + std::to_string(ones.size()) + " let go, ";
  if (stayed == 0) say += "closed by itself in " + std::to_string(GetTickCount64() - t0) + " ms";
  else {
    for (HANDLE h : ones) if (WaitForSingleObject(h, 0) == WAIT_TIMEOUT) TerminateProcess(h, 1);
    for (int i = 0; i < 20 && left() > 0; ++i) Sleep(100);
    say += std::to_string(stayed) + " still running after " + std::to_string(kReapAfter) + " ms: ended, " + std::to_string(left()) + " left";
  }
  for (HANDLE h : ones) CloseHandle(h);
  if (!unix_then.empty()) {
    Sleep(500);
    const auto u = unix_left();
    for (const auto& pid : u) {
      std::wstring c = L"start.exe /unix /bin/kill -9 " + pid;
      STARTUPINFOW si{};
      si.cb = sizeof si;
      PROCESS_INFORMATION pi{};
      if (CreateProcessW(nullptr, c.data(), nullptr, nullptr, FALSE, CREATE_NO_WINDOW, nullptr, nullptr, &si, &pi)) {
        WaitForSingleObject(pi.hProcess, 2000);
        CloseHandle(pi.hThread);
        CloseHandle(pi.hProcess);
      }
    }
    if (!u.empty()) Sleep(300);
    say += "; Unix: " + std::to_string(unix_then.size()) + " then, " + std::to_string(u.size()) + " stayed";
    int dead = 0;   // (ended, but nobody has asked how: to a watcher by its number it still lives)
    for (const auto& p : unix_then) {
      const std::string stat = ReadAll(L"Z:\\proc\\" + p.first + L"\\stat");
      const size_t e = stat.rfind(')');
      if (e != std::string::npos && e + 2 < stat.size() && stat[e + 2] == 'Z') ++dead;
      say += (&p == &*unix_then.begin() ? " (pid " : ", ") + std::string(p.first.begin(), p.first.end());
    }
    say += "), zombies " + std::to_string(dead);
    if (!u.empty()) say += " (killed: " + std::to_string(unix_left().size()) + " left)";
  }
  Say("reaped" + std::string(1, US) + say);
  --g_reaping;
}

void Do(const std::string& line) {
  const std::vector<std::string> f = Split(line, US, 3);
  if (f[0] == "env" && f.size() == 3) {
    SetEnvironmentVariableW(Wide(f[1]).c_str(), Wide(f[2]).c_str());
  } else if (f[0] == "start" && f.size() == 3) {
    std::thread(Start, f[1], f[2]).detach();
  } else if (f[0] == "run" && f.size() == 3) {
    std::thread(Run, f[1], f[2]).detach();
  } else if (f[0] == "open" && f.size() == 3) {
    ++g_reaping;   // (the end waits for it: a Steam link asked for as the museum quits)
    std::thread([t = f[2]] {
      CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED | COINIT_DISABLE_OLE1DDE);
      ShellExecuteW(nullptr, L"open", Wide(t).c_str(), nullptr, nullptr, SW_SHOWNORMAL);
      --g_reaping;
    }).detach();
  } else if (f[0] == "reap" && f.size() == 3) {
    ++g_reaping;
    std::thread(Reap, f[2]).detach();
  } else if (f[0] == "end" && f.size() >= 2) {
    End(DWORD(std::stoul("0" + f[1])));
  }
}

}  // namespace

// starter.exe --uncab CAB NAME OUT: one file out of a .cab (steam_games.gd D3DX: a game's own DirectX file out of its
// installer's archive - Windows' and Wine's unpacking tools take different words; this is setupapi, in both).
struct Uncab { const wchar_t* name; std::wstring part; bool found; };
UINT CALLBACK UncabStep(PVOID ctx, UINT what, UINT_PTR p1, UINT_PTR) {
  auto* u = static_cast<Uncab*>(ctx);
  if (what == SPFILENOTIFY_FILEINCABINET) {
    auto* f = reinterpret_cast<FILE_IN_CABINET_INFO_W*>(p1);
    if (_wcsicmp(f->NameInCabinet, u->name) != 0) return FILEOP_SKIP;
    if (u->part.size() >= MAX_PATH) return FILEOP_ABORT;
    wcscpy_s(f->FullTargetName, MAX_PATH, u->part.c_str());
    return FILEOP_DOIT;
  }
  if (what == SPFILENOTIFY_FILEEXTRACTED) {
    const DWORD e = reinterpret_cast<FILEPATHS_W*>(p1)->Win32Error;
    if (e == NO_ERROR) u->found = true;
    return e;
  }
  return NO_ERROR;
}
int DoUncab(const wchar_t* cab, const wchar_t* name, const wchar_t* out) {
  Uncab u{name, std::wstring(out) + L".part", false};
  const bool ok = SetupIterateCabinetW(cab, 0, &UncabStep, &u) && u.found;
  if (ok && MoveFileExW(u.part.c_str(), out, MOVEFILE_REPLACE_EXISTING)) return 0;
  DeleteFileW(u.part.c_str());
  return 1;
}

int wmain(int argc, wchar_t** argv) {
  if (argc == 5 && wcscmp(argv[1], L"--uncab") == 0) return DoUncab(argv[2], argv[3], argv[4]);
  // Its own pipes kept to itself; what it starts gets NUL for stdin / stdout / stderr - never the museum's pipe
  // (under Wine a child's Unix stdout is set from the parent's standard handle).
  g_in = GetStdHandle(STD_INPUT_HANDLE);
  g_out = GetStdHandle(STD_OUTPUT_HANDLE);
  SetHandleInformation(g_in, HANDLE_FLAG_INHERIT, 0);
  SetHandleInformation(g_out, HANDLE_FLAG_INHERIT, 0);
  HANDLE nul = CreateFileW(L"NUL", GENERIC_READ | GENERIC_WRITE, FILE_SHARE_READ | FILE_SHARE_WRITE, nullptr,
                           OPEN_EXISTING, 0, nullptr);
  HANDLE err = GetStdHandle(STD_ERROR_HANDLE);
  SetStdHandle(STD_INPUT_HANDLE, nul);
  SetStdHandle(STD_OUTPUT_HANDLE, nul);
  SetStdHandle(STD_ERROR_HANDLE, nul);
  if (err && err != INVALID_HANDLE_VALUE) CloseHandle(err);
  Say("ready");

  std::string pending;
  char buf[4096];
  DWORD n = 0;
  while (ReadFile(g_in, buf, sizeof buf, &n, nullptr) && n > 0) {
    pending.append(buf, n);
    size_t e;
    while ((e = pending.find('\n')) != std::string::npos) {
      std::string line = pending.substr(0, e);
      pending.erase(0, e + 1);
      if (!line.empty() && line.back() == '\r') line.pop_back();
      if (line == "quit") Say("bye");
      else if (!line.empty()) Do(line);
    }
  }
  for (int i = 0; i < 150 && g_reaping > 0; ++i) Sleep(100);   // (the games just let go)
  TerminateProcess(GetCurrentProcess(), 0);   // (not ExitProcess: nothing to tidy, and under Wine that can hang)
  return 0;
}
