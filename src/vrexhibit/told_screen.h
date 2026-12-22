// told_screen.h - THE SCREEN A FLAT GAME IS TOLD OF (owner 2026-12-21: "for deck only ... make them 800p so we're not
// wasting overhead"; on a PC nothing is said and the game keeps its own). The arcade's games (Akka Arrh, I, Robot,
// Polybius: GLFW) open at the screen's size, draw at it whatever their window becomes, and have no setting for it. With
// BLC_VR_SCREEN=WxH in the environment the monitor and its modes are W x H to them; a change of the real screen's mode
// is answered "done" and not made. Installed in DllMain, before GLFW looks.
// (tests: BLC_VR_TEST_SAVES = a folder in place of Documents and the others: a first start.)
#pragma once
#include <windows.h>
#include <intrin.h>
#include <objbase.h>
#include <shlobj.h>

#include <cstdio>
#include <cstring>
#include <cwchar>

#include "../steam_saves.h"

namespace told_screen {

inline int g_w = 0, g_h = 0;
inline decltype(&GetMonitorInfoW) g_info = nullptr;
inline decltype(&EnumDisplaySettingsW) g_enum = nullptr;
inline decltype(&EnumDisplaySettingsExW) g_enum_ex = nullptr;
inline decltype(&GetSystemMetrics) g_metrics = nullptr;
inline decltype(&SHGetKnownFolderPath) g_folder = nullptr;

inline BOOL WINAPI InfoHook(HMONITOR m, LPMONITORINFO i) {
  const BOOL ok = g_info(m, i);
  if (ok) {
    i->rcMonitor.right = i->rcMonitor.left + g_w, i->rcMonitor.bottom = i->rcMonitor.top + g_h;
    i->rcWork = i->rcMonitor;
  }
  return ok;
}
inline void Shrink(DWORD mode, DEVMODEW* d) {   // (the current mode always; of the list, those larger)
  const bool now = mode == ENUM_CURRENT_SETTINGS || mode == ENUM_REGISTRY_SETTINGS;
  if (!now && d->dmPelsWidth <= DWORD(g_w) && d->dmPelsHeight <= DWORD(g_h)) return;
  d->dmPelsWidth = DWORD(g_w), d->dmPelsHeight = DWORD(g_h), d->dmDisplayFrequency = 60;
}
inline BOOL WINAPI EnumHook(LPCWSTR n, DWORD mode, DEVMODEW* d) {
  const BOOL ok = g_enum(n, mode, d);
  if (ok) Shrink(mode, d);
  return ok;
}
inline BOOL WINAPI EnumExHook(LPCWSTR n, DWORD mode, DEVMODEW* d, DWORD f) {
  const BOOL ok = g_enum_ex(n, mode, d, f);
  if (ok) Shrink(mode, d);
  return ok;
}
inline LONG WINAPI ChangeHook(LPCWSTR, DEVMODEW*, HWND, DWORD, LPVOID) { return DISP_CHANGE_SUCCESSFUL; }
inline int WINAPI MetricsHook(int i) {
  if (i == SM_CXSCREEN || i == SM_CXVIRTUALSCREEN) return g_w;
  if (i == SM_CYSCREEN || i == SM_CYVIRTUALSCREEN) return g_h;
  return g_metrics(i);
}
inline HRESULT WINAPI FolderHook(REFKNOWNFOLDERID, DWORD, HANDLE, PWSTR* out) {
  wchar_t v[MAX_PATH] = {};
  const DWORD n = GetEnvironmentVariableW(L"BLC_VR_TEST_SAVES", v, MAX_PATH);
  *out = static_cast<PWSTR>(CoTaskMemAlloc((n + 1) * sizeof(wchar_t)));
  if (!*out) return E_OUTOFMEMORY;
  wcscpy_s(*out, n + 1, v);
  return S_OK;
}

// AKKA ARRH, I, ROBOT IN A WINDOW (2026-12-22, the Deck: Akka Arrh's picture cut off): their saves keep "in a window" and
// a size, and with it they open a framed window - two thirds of the screen when the size saved is larger (853 x 480 of
// 1280 x 720). In the museum they always take the whole screen they are told of. The saved switch is read before we are
// loaded (GLFW loads xinput1_4 as it starts), so not that code but what it wrote is changed: three bytes, "the whole
// screen" - read again as the window is made. Their saves are left as they are.
// THE SIZE SAVED with it (the owner's: 3840 x 2160, from a PC) is made the told one too: larger than the screen, I, Robot
// draws at an EIGHTH of the screen (204 x 115: its mush on the Deck), else at 1.2 x the size saved.
// (tests: BLC_VR_TEST_WINDOW=1 = the other way: a window, the size as saved)
inline void WholeScreen(void (*say)(const char*)) {
  wchar_t exe[MAX_PATH] = {};
  GetModuleFileNameW(nullptr, exe, MAX_PATH);
  const wchar_t* name = wcsrchr(exe, L'\\');
  if (!name) return;
  const bool akka = _wcsicmp(name + 1, L"Project-A.exe") == 0;
  if (!akka && _wcsicmp(name + 1, L"Project-I.exe") != 0) return;
  // (Akka Arrh: test al,al / sete r12b / mov [a],r12b / mov [b],r12b / mov [c],r12b; I, Robot: cmp [rcx+4],r13b / sete al /
  // mov [a],al / mov [b],al / mov [c],al)
  static const unsigned char kAkka[] = {0x84, 0xc0, 0x41, 0x0f, 0x94, 0xc4}, kRobot[] = {0x44, 0x38, 0x69, 0x04, 0x0f, 0x94, 0xc0};
  static const unsigned char kAkkaMov[] = {0x44, 0x88, 0x25}, kRobotMov[] = {0x88, 0x05};
  const unsigned char* head = akka ? kAkka : kRobot;
  const unsigned char* mov = akka ? kAkkaMov : kRobotMov;
  const size_t nh = akka ? sizeof kAkka : sizeof kRobot, nm = akka ? sizeof kAkkaMov : sizeof kRobotMov, all = nh + 3 * (nm + 4);
  auto* base = reinterpret_cast<unsigned char*>(GetModuleHandleW(nullptr));
  auto* nt = reinterpret_cast<IMAGE_NT_HEADERS*>(base + reinterpret_cast<IMAGE_DOS_HEADER*>(base)->e_lfanew);
  unsigned char* code = base + nt->OptionalHeader.BaseOfCode;
  unsigned char* at = nullptr;
  int found = 0;
  for (size_t i = 0; i + all <= nt->OptionalHeader.SizeOfCode; ++i) {
    if (code[i] != head[0] || memcmp(code + i, head, nh) != 0) continue;
    bool ok = true;
    for (int k = 0; k < 3; ++k) ok = ok && memcmp(code + i + nh + k * (nm + 4), mov, nm) == 0;
    if (ok) at = code + i, ++found;
  }
  if (found != 1) {
    say("its saved window switch: NOT FOUND (another version of the game?) - left as it is");
    return;
  }
  const bool window = GetEnvironmentVariableW(L"BLC_VR_TEST_WINDOW", nullptr, 0) > 1;
  int was = -1;
  for (int k = 0; k < 3; ++k) {
    unsigned char* next = at + nh + (k + 1) * (nm + 4);
    int away = 0;
    memcpy(&away, next - 4, 4);
    unsigned char* flag = next + away;
    if (flag < base || flag >= base + nt->OptionalHeader.SizeOfImage || *flag > 1) continue;
    was = *flag;
    *flag = window ? 0 : 1;
  }
  char line[120];
  snprintf(line, sizeof line, "its saved window switch: %s -> %s", was == 1 ? "the whole screen" : was == 0 ? "in a window" : "NOT UNDERSTOOD",
           window ? "in a window (a test)" : "the whole screen");
  say(line);
  if (window || !g_w) return;
  // (after the three: Akka Arrh mov word [..],0101 / mov [w],edx / mov [h],ecx; I, Robot mov [..],r15b / mov eax,[rcx+8] /
  // mov [w],eax / mov eax,[rcx+0c] / mov [h],eax)
  const unsigned char* c = at + all;
  const unsigned char* ends[2] = {};
  if (akka && c[0] == 0x66 && c[1] == 0xc7 && c[2] == 0x05 && c[9] == 0x89 && c[10] == 0x15 && c[15] == 0x89 && c[16] == 0x0d)
    ends[0] = c + 15, ends[1] = c + 21;
  else if (!akka && c[0] == 0x44 && c[1] == 0x88 && c[2] == 0x3d && memcmp(c + 7, "\x8b\x41\x08\x89\x05", 5) == 0 &&
           memcmp(c + 16, "\x8b\x41\x0c\x89\x05", 5) == 0)
    ends[0] = c + 16, ends[1] = c + 25;
  if (!ends[0]) {
    say("its saved size: NOT FOUND - left as it is");
    return;
  }
  int* size[2] = {};
  for (int k = 0; k < 2; ++k) {
    int away = 0;
    memcpy(&away, ends[k] - 4, 4);
    size[k] = reinterpret_cast<int*>(const_cast<unsigned char*>(ends[k]) + away);
    auto* b = reinterpret_cast<unsigned char*>(size[k]);
    if (b < base || b + 4 > base + nt->OptionalHeader.SizeOfImage || *size[k] < 0 || *size[k] > 16384) {
      say("its saved size: NOT UNDERSTOOD - left as it is");
      return;
    }
  }
  snprintf(line, sizeof line, "its saved size: %d x %d -> %d x %d", *size[0], *size[1], g_w, g_h);
  *size[0] = g_w, *size[1] = g_h;
  say(line);
}

// (tests: BLC_VR_TEST_SIZES=1: each new picture size the game makes or draws to, and the place in its code)
using ViewportFn = void(WINAPI*)(int, int, int, int);
using TexImageFn = void(WINAPI*)(unsigned, int, int, int, int, int, unsigned, unsigned, const void*);
inline ViewportFn g_viewport = nullptr;
inline TexImageFn g_tex_image = nullptr;
inline void (*g_say_size)(const char*) = nullptr;
inline void SaySize(const char* what, int w, int h, void* from) {
  static struct { const char* what; int w, h; void* from; } seen[200];
  static int n = 0;
  for (int i = 0; i < n; ++i) if (seen[i].what == what && seen[i].w == w && seen[i].h == h && seen[i].from == from) return;
  if (n == 200) return;
  seen[n++] = {what, w, h, from};
  char line[120];
  snprintf(line, sizeof line, "size: %s %d x %d from +%llx", what, w, h,
           static_cast<unsigned long long>(static_cast<char*>(from) - reinterpret_cast<char*>(GetModuleHandleW(nullptr))));
  g_say_size(line);
}
inline void WINAPI ViewportHook(int x, int y, int w, int h) {
  SaySize("viewport", w, h, _ReturnAddress());
  g_viewport(x, y, w, h);
}
inline void WINAPI TexImageHook(unsigned t, int l, int i, int w, int h, int b, unsigned f, unsigned ty, const void* p) {
  if (!p) SaySize("texture", w, h, _ReturnAddress());
  g_tex_image(t, l, i, w, h, b, f, ty, p);
}

// hook(dll, name, ours, &real)
template <class Hook> void Install(Hook hook, void (*say)(const char*)) {
  if (GetEnvironmentVariableW(L"BLC_VR_TEST_SAVES", nullptr, 0) > 1) {
    const bool ok = hook("SHELL32.dll", "SHGetKnownFolderPath", reinterpret_cast<void*>(&FolderHook), reinterpret_cast<void**>(&g_folder));
    say(ok ? "its saves: the test's folder" : "its saves: NOT the test's folder (not imported)");
  } else if (steam_saves::On()) {   // (the Deck: its own saves)
    const bool ok = hook("SHELL32.dll", "SHGetKnownFolderPath", reinterpret_cast<void*>(&steam_saves::KnownHook), reinterpret_cast<void**>(&steam_saves::g_known));
    say(ok ? "its saves: its own Steam folder's" : "its saves: NOT its own (SHGetKnownFolderPath not imported)");
  }
  if (GetEnvironmentVariableW(L"BLC_VR_TEST_SIZES", nullptr, 0) > 1) {
    g_say_size = say;
    hook("OPENGL32.dll", "glViewport", reinterpret_cast<void*>(&ViewportHook), reinterpret_cast<void**>(&g_viewport));
    hook("OPENGL32.dll", "glTexImage2D", reinterpret_cast<void*>(&TexImageHook), reinterpret_cast<void**>(&g_tex_image));
  }
  char v[32] = {}, line[160];
  const bool told = GetEnvironmentVariableA("BLC_VR_SCREEN", v, sizeof v) > 0 && sscanf_s(v, "%dx%d", &g_w, &g_h) == 2 && g_w >= 320 && g_h >= 200;
  if (!told) g_w = g_h = 0;
  WholeScreen(say);
  if (!told) return;
  const bool a = hook("USER32.dll", "GetMonitorInfoW", reinterpret_cast<void*>(&InfoHook), reinterpret_cast<void**>(&g_info));
  const bool b = hook("USER32.dll", "EnumDisplaySettingsW", reinterpret_cast<void*>(&EnumHook), reinterpret_cast<void**>(&g_enum));
  const bool c = hook("USER32.dll", "EnumDisplaySettingsExW", reinterpret_cast<void*>(&EnumExHook), reinterpret_cast<void**>(&g_enum_ex));
  const bool d = hook("USER32.dll", "ChangeDisplaySettingsExW", reinterpret_cast<void*>(&ChangeHook), nullptr);
  hook("USER32.dll", "GetSystemMetrics", reinterpret_cast<void*>(&MetricsHook), reinterpret_cast<void**>(&g_metrics));
  snprintf(line, sizeof line, "the screen it is told of: %d x %d (monitor %d, modes %d %d, changes %d)", g_w, g_h, a, b, c, d);
  say(line);
}

}  // namespace told_screen
