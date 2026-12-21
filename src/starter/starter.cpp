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
// ID 0: no answer wanted. stdin closed (the museum gone): it ends; what it started goes on (each of the museum's
// programs ends by itself as its link to the museum goes).
#include <windows.h>
#include <shellapi.h>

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

void Do(const std::string& line) {
  const std::vector<std::string> f = Split(line, US, 3);
  if (f[0] == "env" && f.size() == 3) {
    SetEnvironmentVariableW(Wide(f[1]).c_str(), Wide(f[2]).c_str());
  } else if (f[0] == "start" && f.size() == 3) {
    std::thread(Start, f[1], f[2]).detach();
  } else if (f[0] == "run" && f.size() == 3) {
    std::thread(Run, f[1], f[2]).detach();
  } else if (f[0] == "open" && f.size() == 3) {
    std::thread([t = f[2]] {
      CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED | COINIT_DISABLE_OLE1DDE);
      ShellExecuteW(nullptr, L"open", Wide(t).c_str(), nullptr, nullptr, SW_SHOWNORMAL);
    }).detach();
  } else if (f[0] == "end" && f.size() >= 2) {
    End(DWORD(std::stoul("0" + f[1])));
  }
}

}  // namespace

int main() {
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
      if (!line.empty()) Do(line);
    }
  }
  TerminateProcess(GetCurrentProcess(), 0);   // (not ExitProcess: nothing to tidy, and under Wine that can hang)
  return 0;
}
