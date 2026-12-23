// exhibit_front.h - THE MUSEUM KEEPS THE KEYBOARD (2026-12-18). For the helpers that make another program's game an
// exhibit: the Steam games through our helpers (src/tempest/sg Space Giraffe, src/gridrunner/grrev Revolution,
// src/tempest/t4k Tempest 4000) and the VR games' copies (src/vrexhibit: Goat Up, Gridrunner 2018, Moose Life,
// Polybius, the arcade; src/tempest/txkpc TxK; src/minotaur/mrvr Minotaur Rescue VR).
// Owner: "When testing SG and GRR, and coming in and out of the Goatup area, we get focus loss in the museum ... it was
// pressing buttons on this terminal window." The game's own windows took the front (each helper had its own partial
// answer: a hand-back polled every 50 ms, one only at the exit, one none), and when a window that had it was hidden
// or closed, Windows gave the front to the next window in line - the terminal, Explorer - which the museum could not
// take back (Godot's plain SetForegroundWindow is refused from behind). Steam Input's desktop layout then drives that
// window with the pad.
// Now, in the game's process:
//  1. ITS WINDOWS NEVER TAKE THE FRONT. The exe's own calls (its imports, replaced): top-level windows made
//     WS_EX_NOACTIVATE, shown without activating and never minimised (an exhibit would stop drawing), moved without
//     activating; SetForegroundWindow / BringWindowToTop on them do nothing. The game is told its window is the
//     active and the foreground one (some games pause without it).
//  2. A WATCH (a thread: Windows' foreground events, and a look every 100 ms): one of ours has the front anyway (a
//     dialog Windows makes, a window from a DLL) -> to the museum at once. While the game starts (until 3 s after its
//     first picture - Started() - 30 s at most) a Steam window that takes it (its "launching" note) -> back too,
//     joining the front window's input (allowed from behind). Any other window is the visitor's own doing: left
//     alone, and logged - a run's log says who took the front.
//  3. GiveBack() as the game ends: the front, if ours or nobody's, to the museum first.
// UNDER WINE (the Steam Deck, 2026-12-21 - owner: TxK PC VR in the holodeck "will run with audio but the screen is
// black and I can't get control back"): the Deck's compositor (gamescope) shows ONE window - the newest of the app's
// normal ones, full screen - whatever has Windows' front: TxK's own window (black: it draws for the headset) took the
// screen, and the hand-back above moves Wine's front but not gamescope. Gamescope ranks below the museum's window one
// that is "skip taskbar and pager" (Wine's mark for a tool / no-activate window) and NOT full screen (Wine's mark for
// one covering the monitor). So, under Wine only: the game's top-level windows made tool windows, never topmost, and
// made off every screen (moved there by the helpers only later, TxK's covered the screen first); and one that takes the
// front anyway is HIDDEN (unmapped: gamescope cannot show it) as well as handed back - each step logged.
// The museum's window: Install's `hint` (a Steam game: the port file's "front = "), else BLC_MUSEUM_FRONT /
// BLC_VR_FRONT in the environment (exhibit.gd, vr_game.gd), else found: Godot's class "Engine", the title
// "Llamasoft Museum...".
// Windows-only and header-only (the helpers are built apart, some as C++14): include it in ONE file of a helper.
#pragma once
#include <windows.h>

#include <cstdarg>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <cwchar>

#include "steam_saves.h"

namespace exhibit_front {
namespace detail {

static void (*g_log)(const char*) = nullptr;
static HWND g_museum = nullptr;
static HWND g_game = nullptr;          // the game's window (the last top-level one it showed): "active" to the game
static ULONGLONG g_installed = 0;
static bool g_wine = false;            // (ntdll's wine_get_version: the Steam Deck's Proton)
static ULONGLONG g_started = 0;
static const ULONGLONG kStartMost = 30000;      // ms: Steam's windows taken back from, at most this long ...
static const ULONGLONG kAfterPictures = 3000;   // ... or until this long after the first picture

static void Say(const char* fmt, ...) {
  if (!g_log) return;
  char line[512];
  va_list ap;
  va_start(ap, fmt);
  std::vsnprintf(line, sizeof line, fmt, ap);
  va_end(ap);
  g_log(line);
}

static bool Ours(HWND w) {
  DWORD p = 0;
  if (!w) return false;
  GetWindowThreadProcessId(w, &p);
  return p == GetCurrentProcessId();
}

static bool TopLevel(HWND w) { return w && !(GetWindowLongW(w, GWL_STYLE) & WS_CHILD); }

static BOOL CALLBACK FindMuseumProc(HWND w, LPARAM out) {
  wchar_t cls[32] = {}, title[64] = {};
  GetClassNameW(w, cls, 32);
  GetWindowTextW(w, title, 64);
  if (std::wcscmp(cls, L"Engine") == 0 && std::wcsncmp(title, L"Llamasoft Museum", 16) == 0 && IsWindowVisible(w)) {
    *reinterpret_cast<HWND*>(out) = w;
    return FALSE;
  }
  return TRUE;
}

static HWND Museum() {
  if (g_museum && IsWindow(g_museum)) return g_museum;
  HWND found = nullptr;
  EnumWindows(&FindMuseumProc, reinterpret_cast<LPARAM>(&found));
  if (found) g_museum = found;
  return found;
}

static void ExeOf(HWND w, char* out, size_t n) {
  out[0] = 0;
  DWORD pid = 0;
  GetWindowThreadProcessId(w, &pid);
  HANDLE h = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, pid);
  if (!h) return;
  wchar_t path[MAX_PATH];
  DWORD len = MAX_PATH;
  if (QueryFullProcessImageNameW(h, 0, path, &len)) {
    const wchar_t* name = std::wcsrchr(path, L'\\');
    WideCharToMultiByte(CP_UTF8, 0, name ? name + 1 : path, -1, out, int(n), nullptr, nullptr);
  }
  CloseHandle(h);
}

static bool IsSteam(const char* exe) {
  return _stricmp(exe, "steam.exe") == 0 || _stricmp(exe, "steamwebhelper.exe") == 0 ||
         _strnicmp(exe, "gameoverlayui", 13) == 0;
}

// "exe 'title' (class)" - the title for the game's own windows alone: another program's can be anything (a browser tab, a
// chat), and players send us these logs
static void Describe(HWND w, char* out, size_t n) {
  char exe[64], title[64] = "", cls[48] = "";
  ExeOf(w, exe, sizeof exe);
  const bool ours = Ours(w);   // (never asked for otherwise)
  if (ours) GetWindowTextA(w, title, sizeof title);
  GetClassNameA(w, cls, sizeof cls);
  if (ours) std::snprintf(out, n, "%s '%s' (%s)", exe[0] ? exe : "?", title, cls);
  else std::snprintf(out, n, "%s (%s)", exe[0] ? exe : "?", cls);
}

// The museum's window to the front: plainly (allowed while we have the front), else joined to the front window's input.
static bool GiveTo(HWND m) {
  if (!m || !IsWindow(m)) return false;
  if (GetForegroundWindow() == m) return true;
  if (SetForegroundWindow(m) && GetForegroundWindow() == m) return true;
  const HWND fg = GetForegroundWindow();
  const DWORD fg_thread = fg ? GetWindowThreadProcessId(fg, nullptr) : 0, me = GetCurrentThreadId();
  const bool attached = fg_thread && fg_thread != me && AttachThreadInput(me, fg_thread, TRUE);
  BringWindowToTop(m);
  SetForegroundWindow(m);
  if (attached) AttachThreadInput(me, fg_thread, FALSE);
  return GetForegroundWindow() == m;
}

static bool Starting() {
  const ULONGLONG now = GetTickCount64();
  if (now > g_installed + kStartMost) return false;
  return !g_started || now < g_started + kAfterPictures;
}

static HWND g_said = nullptr;   // (the last window logged: each change said once)

static void Look(HWND fg) {
  if (!fg) return;   // (nobody's: a moment between two)
  const HWND m = Museum();
  if (fg == m) {
    g_said = nullptr;
    return;
  }
  char who[192], exe[64];
  ExeOf(fg, exe, sizeof exe);
  if (Ours(fg) || (Starting() && IsSteam(exe))) {
    // (under Wine the hand-back moves Wine's front, not gamescope's screen: ours is hidden too - UNDER WINE above.
    // Never a dialog (#32770): Minotaur Arcade's launcher is one, and its skipper presses it only while it is visible -
    // hidden, the Deck's Goat Up waited behind the museum for a press that never came, owner 2026-12-21 "didn't load")
    wchar_t cls[16] = {};
    GetClassNameW(fg, cls, 16);
    const bool hide = g_wine && Ours(fg) && TopLevel(fg) && IsWindowVisible(fg) && wcscmp(cls, L"#32770") != 0;
    RECT r = {};
    if (hide) {
      GetWindowRect(fg, &r);
      ShowWindowAsync(fg, SW_HIDE);   // (async: this thread never waits on the game's, which may be waiting on the museum)
    }
    const bool ok = GiveTo(m);
    if (fg != g_said || hide) {
      Describe(fg, who, sizeof who);
      Say("the front: %s took it - to the museum: %s%s", who, ok ? "given back" : m ? "REFUSED" : "no museum window found",
          hide ? " (Wine: the window hidden)" : "");
      if (hide) Say("the front (Wine): it was at %ld,%ld %ldx%ld, style %08lx ex %08lx", r.left, r.top, r.right - r.left,
                    r.bottom - r.top, GetWindowLongW(fg, GWL_STYLE), GetWindowLongW(fg, GWL_EXSTYLE));
      g_said = fg;
    }
    return;
  }
  if (fg != g_said) {
    Describe(fg, who, sizeof who);
    Say("the front: %s (not the game's: left alone)", who);
    g_said = fg;
  }
}

static void CALLBACK OnForeground(HWINEVENTHOOK, DWORD, HWND w, LONG object, LONG, DWORD, DWORD) {
  if (object == OBJID_WINDOW) Look(w);
}

static DWORD WINAPI Watch(LPVOID) {
  const HWINEVENTHOOK hook = SetWinEventHook(EVENT_SYSTEM_FOREGROUND, EVENT_SYSTEM_FOREGROUND, nullptr, &OnForeground, 0,
                                             0, WINEVENT_OUTOFCONTEXT);
  Say("the front: watched (%s); the museum's window %s", hook ? "Windows' events + a look every 100 ms" : "a look every 100 ms",
      Museum() ? "known" : "not found yet");
  for (;;) {
    MsgWaitForMultipleObjects(0, nullptr, FALSE, 100, QS_ALLINPUT);
    MSG msg;
    while (PeekMessageW(&msg, nullptr, 0, 0, PM_REMOVE)) DispatchMessageW(&msg);
    Look(GetForegroundWindow());
  }
}

// ---- the game's own calls ----
typedef HWND(WINAPI* CreateAFn)(DWORD, LPCSTR, LPCSTR, DWORD, int, int, int, int, HWND, HMENU, HINSTANCE, LPVOID);
typedef HWND(WINAPI* CreateWFn)(DWORD, LPCWSTR, LPCWSTR, DWORD, int, int, int, int, HWND, HMENU, HINSTANCE, LPVOID);
typedef BOOL(WINAPI* ShowFn)(HWND, int);
typedef BOOL(WINAPI* PosFn)(HWND, HWND, int, int, int, int, UINT);
typedef BOOL(WINAPI* MoveFn)(HWND, int, int, int, int, BOOL);
typedef BOOL(WINAPI* HwndFn)(HWND);
typedef HWND(WINAPI* GetFn)();
static CreateAFn g_create_a = nullptr;
static CreateWFn g_create_w = nullptr;
static ShowFn g_show = nullptr;
static PosFn g_pos = nullptr;
static HwndFn g_set_fg = nullptr, g_to_top = nullptr;
static GetFn g_get_active = nullptr, g_get_fg = nullptr;

// Under Wine: a top-level window of the game's never ranked over the museum's by gamescope (UNDER WINE above).
static void WineAway(DWORD& ex, DWORD style, int& x, int& y, int w, int h) {
  if (!g_wine || (style & WS_CHILD)) return;
  ex = (ex | WS_EX_TOOLWINDOW) & ~DWORD(WS_EX_APPWINDOW | WS_EX_TOPMOST);
  x = y = -32000;
  Say("the front (Wine): the game's window %dx%d made off the screen, a tool window", w, h);
}
static HWND WINAPI CreateA(DWORD ex, LPCSTR cls, LPCSTR name, DWORD style, int x, int y, int w, int h, HWND parent,
                           HMENU menu, HINSTANCE inst, LPVOID param) {
  if (!(style & WS_CHILD)) ex |= WS_EX_NOACTIVATE;
  WineAway(ex, style, x, y, w, h);
  const HWND r = g_create_a(ex, cls, name, style, x, y, w, h, parent, menu, inst, param);
  if (r && !(style & WS_CHILD) && (style & WS_VISIBLE)) g_game = r;
  return r;
}
static HWND WINAPI CreateW(DWORD ex, LPCWSTR cls, LPCWSTR name, DWORD style, int x, int y, int w, int h, HWND parent,
                           HMENU menu, HINSTANCE inst, LPVOID param) {
  if (!(style & WS_CHILD)) ex |= WS_EX_NOACTIVATE;
  WineAway(ex, style, x, y, w, h);
  const HWND r = g_create_w(ex, cls, name, style, x, y, w, h, parent, menu, inst, param);
  if (r && !(style & WS_CHILD) && (style & WS_VISIBLE)) g_game = r;
  return r;
}
static BOOL WINAPI Show(HWND w, int cmd) {
  if (TopLevel(w)) {
    switch (cmd) {
      case SW_MINIMIZE: case SW_SHOWMINIMIZED: case SW_SHOWMINNOACTIVE: case SW_FORCEMINIMIZE:
        return TRUE;   // (never minimised: it would stop drawing)
      case SW_SHOWNORMAL: case SW_RESTORE: case SW_SHOWDEFAULT: case SW_SHOWMAXIMIZED:
        cmd = SW_SHOWNOACTIVATE;
        break;
      case SW_SHOW:
        cmd = SW_SHOWNA;
        break;
      default:
        break;
    }
    if (cmd != SW_HIDE) g_game = w;
  }
  return g_show(w, cmd);
}
// (UNDER WINE a game's own move of its window brings it back over the museum: Space Giraffe makes a small one, then
// centres it - "a black 4:3 window in the middle of my screen", the Deck 2026-12-21. Kept off the screen.)
static BOOL WINAPI Pos(HWND w, HWND after, int x, int y, int cx, int cy, UINT flags) {
  if (TopLevel(w)) flags |= SWP_NOACTIVATE;
  if (g_wine && TopLevel(w) && !(flags & SWP_NOMOVE)) x = y = -32000;
  return g_pos(w, after, x, y, cx, cy, flags);
}
static MoveFn g_move = nullptr;
static BOOL WINAPI Move(HWND w, int x, int y, int cx, int cy, BOOL paint) {
  if (g_wine && TopLevel(w)) x = y = -32000;
  return g_move(w, x, y, cx, cy, paint);
}
static BOOL WINAPI SetFg(HWND w) {
  if (Ours(w)) return TRUE;   // (the game's own: it believes it has the front)
  return g_set_fg(w);
}
static BOOL WINAPI ToTop(HWND w) {
  if (Ours(w) && TopLevel(w)) return SetWindowPos(w, HWND_TOP, 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE);
  return g_to_top(w);
}
static HWND WINAPI GetActive() {
  const HWND r = g_get_active();
  return r ? r : g_game && IsWindow(g_game) ? g_game : r;
}
static HWND WINAPI GetFg() {
  const HWND r = g_get_fg();
  if (Ours(r)) return r;
  return g_game && IsWindow(g_game) ? g_game : r;
}

// One import of the game's exe replaced (every descriptor of that DLL): the one it had is kept in *real.
static bool HookExe(const char* dll, const char* name, void* hook, void** real) {
  BYTE* base = reinterpret_cast<BYTE*>(GetModuleHandleW(nullptr));
  const IMAGE_NT_HEADERS* nt = reinterpret_cast<IMAGE_NT_HEADERS*>(base + reinterpret_cast<IMAGE_DOS_HEADER*>(base)->e_lfanew);
  const IMAGE_DATA_DIRECTORY& dir = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_IMPORT];
  if (!dir.VirtualAddress) return false;
  bool done = false;
  for (IMAGE_IMPORT_DESCRIPTOR* imp = reinterpret_cast<IMAGE_IMPORT_DESCRIPTOR*>(base + dir.VirtualAddress); imp->Name; ++imp) {
    if (_stricmp(reinterpret_cast<char*>(base + imp->Name), dll) != 0) continue;
    IMAGE_THUNK_DATA* names = reinterpret_cast<IMAGE_THUNK_DATA*>(base + (imp->OriginalFirstThunk ? imp->OriginalFirstThunk : imp->FirstThunk));
    IMAGE_THUNK_DATA* slots = reinterpret_cast<IMAGE_THUNK_DATA*>(base + imp->FirstThunk);
    for (; names->u1.AddressOfData; ++names, ++slots) {
      if (IMAGE_SNAP_BY_ORDINAL(names->u1.Ordinal)) continue;
      const IMAGE_IMPORT_BY_NAME* by_name = reinterpret_cast<IMAGE_IMPORT_BY_NAME*>(base + names->u1.AddressOfData);
      if (std::strcmp(reinterpret_cast<const char*>(by_name->Name), name) != 0) continue;
      if (reinterpret_cast<void*>(slots->u1.Function) == hook) return true;
      DWORD old = 0;
      VirtualProtect(&slots->u1.Function, sizeof(slots->u1.Function), PAGE_READWRITE, &old);
      if (!*real) *real = reinterpret_cast<void*>(slots->u1.Function);
      slots->u1.Function = reinterpret_cast<ULONG_PTR>(hook);
      VirtualProtect(&slots->u1.Function, sizeof(slots->u1.Function), old, &old);
      done = true;
    }
  }
  return done;
}

static HWND FromEnv(const char* name) {
  char value[32];
  if (GetEnvironmentVariableA(name, value, sizeof value) == 0) return nullptr;
  const HWND w = reinterpret_cast<HWND>(static_cast<uintptr_t>(_strtoui64(value, nullptr, 10)));
  return w && IsWindow(w) ? w : nullptr;
}

}  // namespace detail

// A window's handle as the museum writes it (a number).
inline HWND HandleFrom(long long v) { return reinterpret_cast<HWND>(static_cast<uintptr_t>(v)); }

// In museum mode only, as early as can be (DllMain: before the game makes a window). log: one line, no newline.
inline void Install(void (*log)(const char*), HWND hint = nullptr) {
  using namespace detail;
  static bool done = false;
  if (done) return;
  done = true;
  g_log = log;
  g_installed = GetTickCount64();
  const HMODULE ntdll = GetModuleHandleW(L"ntdll.dll");
  g_wine = ntdll && GetProcAddress(ntdll, "wine_get_version") != nullptr;
  if (GetEnvironmentVariableA("MUSEUM_TEST_WINE", nullptr, 0) > 0) g_wine = true;   // (tests: Wine's ways on Windows)
  if (!hint || !IsWindow(hint)) hint = FromEnv("BLC_MUSEUM_FRONT");
  if (!hint) hint = FromEnv("BLC_VR_FRONT");
  if (hint) g_museum = hint;
  struct One { const char* name; void* hook; void** real; };
  const One calls[] = {
      {"CreateWindowExA", reinterpret_cast<void*>(&CreateA), reinterpret_cast<void**>(&g_create_a)},
      {"CreateWindowExW", reinterpret_cast<void*>(&CreateW), reinterpret_cast<void**>(&g_create_w)},
      {"ShowWindow", reinterpret_cast<void*>(&Show), reinterpret_cast<void**>(&g_show)},
      {"SetWindowPos", reinterpret_cast<void*>(&Pos), reinterpret_cast<void**>(&g_pos)},
      {"MoveWindow", reinterpret_cast<void*>(&Move), reinterpret_cast<void**>(&g_move)},
      {"SetForegroundWindow", reinterpret_cast<void*>(&SetFg), reinterpret_cast<void**>(&g_set_fg)},
      {"BringWindowToTop", reinterpret_cast<void*>(&ToTop), reinterpret_cast<void**>(&g_to_top)},
      {"GetActiveWindow", reinterpret_cast<void*>(&GetActive), reinterpret_cast<void**>(&g_get_active)},
      {"GetForegroundWindow", reinterpret_cast<void*>(&GetFg), reinterpret_cast<void**>(&g_get_fg)},
  };
  char which[256] = "";
  int at = 0;
  for (const One& c : calls)
    if (HookExe("USER32.dll", c.name, c.hook, c.real) && at < int(sizeof which))
      at += std::snprintf(which + at, sizeof which - size_t(at), "%s%s", at ? ", " : "", c.name);
  Say("the front: the museum's (window %s); the game's own calls replaced: %s%s", hint ? "given" : "to be found",
      which[0] ? which : "none (its windows come from elsewhere: the watch alone)", g_wine ? "; under Wine" : "");
  CloseHandle(CreateThread(nullptr, 0, &Watch, nullptr, 0, nullptr));
}

// The game's window, when the helper knows it better (told active to the game).
inline void SetGameWindow(HWND w) { detail::g_game = w; }

// The game's first picture: Steam's windows are taken back from for a moment more, then left.
inline void Started() {
  if (!detail::g_started) detail::g_started = GetTickCount64();
}

// The game ends (before ExitProcess / TerminateProcess): the front, if ours or nobody's, to the museum first.
inline void GiveBack() {
  using namespace detail;
  if (!g_installed) return;
  const HWND fg = GetForegroundWindow();
  if (fg && !Ours(fg)) return;
  const bool ok = GiveTo(Museum());
  Say("the front: the game ends with it %s - to the museum: %s", fg ? "ours" : "nobody's", ok ? "given" : "REFUSED");
}

// The game's end when the museum has gone, after GiveBack: at once. Never ExitProcess: it stops every other thread (our
// watch too), then runs each DLL's own ending, and under Wine one of those hangs - TxK (2026-12-21), then Space Giraffe,
// Revolution and Tempest 4000 left running behind the museum on the Deck (2026-12-22).
// (but not in the middle of writing a save: steam_saves.h)
inline void End() {
  steam_saves::Settle();
  TerminateProcess(GetCurrentProcess(), 0);
}

}  // namespace exhibit_front
