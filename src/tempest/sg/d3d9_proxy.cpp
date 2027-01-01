// d3d9_proxy.cpp - Space Giraffe helper (Steam app 27800, Llamasoft 2008): starts the game straight into the chosen
// flavour, in English, as a borderless window covering the monitor at the desktop's resolution.
//
// Built 32-bit as d3d9.dll and placed next to SpaceGiraffePC.exe; forwards Direct3D 9 to the system DLL. The exe is
// Steam-DRM wrapped (.bind section), so nothing is patched on disk: at load this DLL points the exe's imports of
// user32!DialogBoxParamA at a wrapper that answers the two start-up dialogs before they are shown -
//   131 "Choose Your Language": English (button 1008),
//   135 "Choose Flavour": the button whose label matches the flavour setting (labels are filled in at run time from
//       the *.chunk files: Acid-Mix.chunk = Acid, chunk.chunk = Nuxx).
// Direct3D: IDirect3D9::CreateDevice and IDirect3DDevice9::Reset are hooked (vtable) to log the game's presentation
// parameters and apply the window / size / vsync settings; Present is counted for a frames-per-second log.
// Settings: sg_helper.txt next to the exe (key = value lines; written by the Tempest Collection launcher):
//   flavour = acid | nuxx | ask      (ask: the game's own dialog)
//   borderless = 1                   (window without a frame covering the monitor)
//   vsync = 1                        (present once per display refresh; 0 = as fast as possible; -1 = the game's)
//   max_fps = 60                     (frame cap, 0 = none: the game steps once a frame - faster than 60 it runs too fast)
//   stick_deadzone = 20              (percent; the game sets none, so the slightest touch moves its menus)
//   input_log = 0                    (1: log the pad / mouse states the game reads)
// Hold Shift while the game starts to get the game's own dialogs.
// Steam Deck / Proton: launch option  WINEDLLOVERRIDES="d3d9=n,b" %command%
// Log: sg_helper.log next to the exe.
//
// THE MUSEUM (the Bootleg Llamasoft Collection's addition, built only with SG_MUSEUM: keep it through a sync): the
// museum (src/museum/room6.gd) starts the game through Steam (no command line reaches it), so it leaves
// sg_museum.txt next to the exe - "port = N", "time = <unix seconds>" - read and deleted at load (a stale one, over
// two minutes old, is ignored). Then: no window shown; 1280 x 720; each present waits for the museum's tick (and at
// most 60 a second); the picture goes to the museum before it's presented; the pad is the museum's (DirectInput
// answered as a 360 pad is: buttons A B X Y LB RB Back Start LS RS, X / Y the left stick, Z the triggers, Rx / Ry the
// right stick, the d-pad as the POV), the mouse and keyboard still; the sound at the museum's volume.
#define NOMINMAX
#include <windows.h>
#include <d3d9.h>
#ifdef SG_MUSEUM
#include <ctime>
#include <vector>
#include "../../exhibit.h"
#include "../../exhibit_front.h"   // (the museum keeps the keyboard: the game's windows never take it)
#include "../../exhibit_d3d9.h"    // (its picture to the museum; its size there)
#include "../../ps_dinput.h"       // (a PlayStation pad, from HID)
#include "../../exhibit_dinput.h"  // (the museum's pad)
#endif

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <cwchar>
#include <string>

namespace {

HMODULE g_real = nullptr;
FILE* g_log = nullptr;
DLGPROC g_orig_proc = nullptr;
decltype(&DialogBoxParamA) g_real_dialog = nullptr;

std::string g_flavour = "acid";
int g_borderless = 1;
int g_vsync = 1;
int g_dpi_aware = 1;
int g_max_fps = 60;   // (the game steps once a frame and has no clock: at 120 it ran at double speed - measured 2026-12-23)
int g_deadzone = 20;   // stick deadzone, percent (DirectInput DIPROP_DEADZONE; the game sets none)
int g_input_log = 0;

HWND g_window = nullptr;

#ifdef SG_MUSEUM
int g_museum_port = 0;   // (THE MUSEUM) > 0: run as the museum's exhibit
HWND g_museum_front = nullptr;   // (THE MUSEUM) its window (the port file's "front = "): src/exhibit_front.h
exhibit::Tick g_tick{};
int g_museum_volume = -1;
WNDPROC g_game_proc = nullptr;
#endif

void Log(const char* fmt, ...) {
  if (!g_log) return;
  static const ULONGLONG since = GetTickCount64();
  std::fprintf(g_log, "%7.2f ", double(GetTickCount64() - since) / 1000.0);
  va_list ap;
  va_start(ap, fmt);
  std::vfprintf(g_log, fmt, ap);
  va_end(ap);
  std::fflush(g_log);
}

std::wstring ExeDir() {
  wchar_t path[MAX_PATH];
  GetModuleFileNameW(nullptr, path, MAX_PATH);
  if (wchar_t* slash = wcsrchr(path, L'\\')) slash[1] = 0;
  return path;
}

void LoadSettings() {
  FILE* f = _wfopen((ExeDir() + L"sg_helper.txt").c_str(), L"r");
  if (!f) { Log("no sg_helper.txt: defaults\n"); return; }
  char line[256];
  while (std::fgets(line, sizeof line, f)) {
    char key[64] = {}, val[128] = {};
    if (line[0] == '#' || std::sscanf(line, " %63[a-z_] = %127s", key, val) != 2) continue;
    if (!std::strcmp(key, "flavour")) g_flavour = val;
    else if (!std::strcmp(key, "borderless")) g_borderless = std::atoi(val);
    else if (!std::strcmp(key, "vsync")) g_vsync = std::atoi(val);
    else if (!std::strcmp(key, "dpi_aware")) g_dpi_aware = std::atoi(val);
    else if (!std::strcmp(key, "max_fps")) g_max_fps = std::atoi(val);
    else if (!std::strcmp(key, "stick_deadzone")) g_deadzone = std::atoi(val);
    else if (!std::strcmp(key, "input_log")) g_input_log = std::atoi(val);
  }
  std::fclose(f);
  Log("settings: flavour %s, borderless %d, vsync %d, dpi_aware %d, max_fps %d, stick_deadzone %d, input_log %d\n",
      g_flavour.c_str(), g_borderless, g_vsync, g_dpi_aware, g_max_fps, g_deadzone, g_input_log);
}

#ifdef SG_MUSEUM
// (THE MUSEUM) sg_museum.txt: the museum's port, when it was left; read and deleted.
void ReadMuseumFile() {
  const std::wstring path = ExeDir() + L"sg_museum.txt";
  FILE* f = _wfopen(path.c_str(), L"r");
  if (!f) return;
  long long port = 0, when = 0, front = 0, w = 0, h = 0, v = 0;
  char line[600], log[520] = {};
  while (std::fgets(line, sizeof line, f)) {
    if (std::sscanf(line, " port = %lld", &v) == 1) port = v;
    else if (std::sscanf(line, " time = %lld", &v) == 1) when = v;
    else if (std::sscanf(line, " front = %lld", &v) == 1) front = v;
    else if (std::sscanf(line, " width = %lld", &v) == 1) w = v;
    else if (std::sscanf(line, " height = %lld", &v) == 1) h = v;
    else std::sscanf(line, " log = %519[^\r\n]", log);
  }
  std::fclose(f);
  _wremove(path.c_str());
  const long long age = (long long)std::time(nullptr) - when;
  if (port > 0 && port < 65536 && age >= 0 && age < 120) {
    g_museum_port = int(port);
    g_museum_front = exhibit_front::HandleFrom(front);
    exhibit_d3d9::g_say = &Log;
    exhibit_d3d9::TellScreen(w, h);   // (the Steam Deck: 1280 x 800; a PC: nothing said, the game's own)
    if (log[0]) {   // (the Deck: the log where the museum's are - the play folder comes back to the PC)
      wchar_t wide[520] = {};
      MultiByteToWideChar(CP_UTF8, 0, log, -1, wide, 519);
      if (FILE* f2 = _wfopen(wide, L"w")) { if (g_log) std::fclose(g_log); g_log = f2; }
    }
    g_borderless = 0;   // (its own size, no window shown)
    g_vsync = 0;        // (the museum's tick paces it)
    g_max_fps = 60;
  }
  Log("the museum: port %lld, left %lld s ago -> %s\n", port, age, g_museum_port ? "an exhibit" : "ignored");
}

// The game's window stays "active" while hidden (a game may pause when it loses the front).
LRESULT CALLBACK MuseumProc(HWND w, UINT msg, WPARAM wp, LPARAM lp) {
  if (msg == WM_ACTIVATEAPP) wp = TRUE;
  else if (msg == WM_ACTIVATE) wp = WA_ACTIVE;
  else if (msg == WM_KILLFOCUS) return 0;
  return CallWindowProcA(g_game_proc, w, msg, wp, lp);
}

void MuseumHide() {
  if (!g_window) return;
  if (!g_game_proc)
    g_game_proc = reinterpret_cast<WNDPROC>(SetWindowLongPtrA(g_window, GWLP_WNDPROC, reinterpret_cast<LONG_PTR>(&MuseumProc)));
  if (IsWindowVisible(g_window)) ShowWindow(g_window, SW_HIDE);
}

// THE LEVEL PUT BACK (2027-01-01, the owner: Space Giraffe silent from the launcher; as Revolution's helper, 2026-12-17):
// Windows keeps a program's session volume between runs, so the museum's 0 outlasted it. The level from before the
// museum's waits in sg_volume.txt beside the game; put back when the museum lets go, or by the next run of any kind.
std::wstring VolumeFile() { return ExeDir() + L"sg_volume.txt"; }

void KeepVolume() {
  if (FILE* f = _wfopen(VolumeFile().c_str(), L"r")) {   // (a run that never put it back: that level stands)
    std::fclose(f);
    return;
  }
  DWORD v = 0;
  if (waveOutGetVolume(nullptr, &v) != MMSYSERR_NOERROR) return;
  if (v == 0) v = 0xFFFFFFFF;   // (an older helper's leftover)
  if (FILE* f = _wfopen(VolumeFile().c_str(), L"w")) {
    std::fprintf(f, "%lu\n", static_cast<unsigned long>(v));
    std::fclose(f);
  }
}

void PutVolumeBack() {
  unsigned long v = 0xFFFFFFFF;
  if (FILE* f = _wfopen(VolumeFile().c_str(), L"r")) {
    if (std::fscanf(f, "%lu", &v) != 1) v = 0xFFFFFFFF;
    std::fclose(f);
  } else {   // (no file: a 0 left by a helper from before this was kept)
    DWORD now = 0;
    if (waveOutGetVolume(nullptr, &now) != MMSYSERR_NOERROR || now != 0) return;
  }
  waveOutSetVolume(nullptr, DWORD(v));
  _wremove(VolumeFile().c_str());
  Log("the game's own level put back: %08lx\n", v);
}

// The museum's sound level for the whole game (its session's volume).
void MuseumVolume() {
  const int v = g_tick.volume;
  if (v == g_museum_volume) return;
  if (g_museum_volume < 0) KeepVolume();
  g_museum_volume = v;
  const DWORD w = DWORD(v * 257);
  waveOutSetVolume(nullptr, w | (w << 16));
}

#endif

HMODULE Real() {
  if (!g_real) {
    wchar_t sys[MAX_PATH];
    GetSystemDirectoryW(sys, MAX_PATH);   // 32-bit process: SysWOW64
    g_real = LoadLibraryW((std::wstring(sys) + L"\\d3d9.dll").c_str());
    if (!g_real) Log("real d3d9.dll not loaded (error %lu)\n", GetLastError());
  }
  return g_real;
}

// ---- start-up dialogs ----

bool Contains(const char* text, const char* word) {
  std::string t(text);
  for (auto& c : t) c = char(std::tolower(static_cast<unsigned char>(c)));
  return t.find(word) != std::string::npos;
}

void Click(HWND dlg, int id) {
  g_orig_proc(dlg, WM_COMMAND, MAKEWPARAM(id, BN_CLICKED), reinterpret_cast<LPARAM>(GetDlgItem(dlg, id)));
}

// True when it answered the dialog.
bool Answer(HWND dlg, int tmpl) {
  if (tmpl == 131) {
    Log("language dialog: English\n");
    Click(dlg, 1008);
    return true;
  }
  if (tmpl == 135) {
    static bool listed = false;
    if (!listed) {
      listed = true;
      for (HWND c = GetWindow(dlg, GW_CHILD); c; c = GetWindow(c, GW_HWNDNEXT)) {
        char cls[64] = {}, text[128] = {};
        GetClassNameA(c, cls, sizeof cls);
        GetWindowTextA(c, text, sizeof text);
        RECT r;
        GetWindowRect(c, &r);
        Log("  control %d %s \"%s\" visible %d style %08lx at %ld,%ld %ldx%ld\n", GetDlgCtrlID(c), cls, text,
            IsWindowVisible(c) ? 1 : 0, GetWindowLongA(c, GWL_STYLE), r.left, r.top, r.right - r.left, r.bottom - r.top);
      }
    }
    int pick = 0;
    for (int id = 1013; id <= 1017; ++id) {
      HWND b = GetDlgItem(dlg, id);
      char text[128] = {};
      // Own visible flag (the dialog itself is not shown yet, so IsWindowVisible is false for all of them).
      if (!b || !(GetWindowLongA(b, GWL_STYLE) & WS_VISIBLE) || !GetWindowTextA(b, text, sizeof text)) continue;
      const bool acid = Contains(text, "acid");
      Log("flavour button %d: \"%s\"\n", id, text);
      if (!pick && (g_flavour == "acid" ? acid : !acid)) pick = id;
    }
    if (!pick) { Log("flavour %s not found: the dialog stays\n", g_flavour.c_str()); return false; }
    Log("flavour: button %d\n", pick);
    PostMessageA(GetDlgItem(dlg, pick), BM_CLICK, 0, 0);   // a real click once the dialog runs
    return true;
  }
  return false;
}

int g_tmpl = 0;

INT_PTR CALLBACK WrapperProc(HWND dlg, UINT msg, WPARAM wp, LPARAM lp) {
  const INT_PTR r = g_orig_proc(dlg, msg, wp, lp);
  if (msg == WM_INITDIALOG) {
    // Buttons set up by now (else once more from the message loop); EndDialog here means it is never shown.
    if (!Answer(dlg, g_tmpl)) PostMessageA(dlg, WM_APP + 0x53, 0, 0);
  } else if (msg == WM_APP + 0x53) {
    Answer(dlg, g_tmpl);
  }
  return r;
}

INT_PTR WINAPI HookDialogBoxParamA(HINSTANCE inst, LPCSTR tmpl, HWND parent, DLGPROC proc, LPARAM lp) {
  const int id = IS_INTRESOURCE(tmpl) ? LOWORD(reinterpret_cast<ULONG_PTR>(tmpl)) : -1;
  Log("dialog %d\n", id);
  const bool ours = (id == 131) || (id == 135 && g_flavour != "ask");
  if (!ours || (GetAsyncKeyState(VK_SHIFT) & 0x8000)) return g_real_dialog(inst, tmpl, parent, proc, lp);
  g_orig_proc = proc;
  g_tmpl = id;
  return g_real_dialog(inst, tmpl, parent, WrapperProc, lp);
}

bool HookImport(const char* dll, const char* name, void* hook, void** real) {
  auto* base = reinterpret_cast<BYTE*>(GetModuleHandleW(nullptr));
  auto* nt = reinterpret_cast<IMAGE_NT_HEADERS*>(base + reinterpret_cast<IMAGE_DOS_HEADER*>(base)->e_lfanew);
  const auto& dir = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_IMPORT];
  for (auto* imp = reinterpret_cast<IMAGE_IMPORT_DESCRIPTOR*>(base + dir.VirtualAddress); imp->Name; ++imp) {
    if (_stricmp(reinterpret_cast<char*>(base + imp->Name), dll) != 0) continue;
    auto* names = reinterpret_cast<IMAGE_THUNK_DATA*>(base + (imp->OriginalFirstThunk ? imp->OriginalFirstThunk
                                                                                       : imp->FirstThunk));
    auto* slots = reinterpret_cast<IMAGE_THUNK_DATA*>(base + imp->FirstThunk);
    for (; names->u1.AddressOfData; ++names, ++slots) {
      if (IMAGE_SNAP_BY_ORDINAL(names->u1.Ordinal)) continue;
      auto* by_name = reinterpret_cast<IMAGE_IMPORT_BY_NAME*>(base + names->u1.AddressOfData);
      if (std::strcmp(reinterpret_cast<char*>(by_name->Name), name) != 0) continue;
      DWORD old = 0;
      VirtualProtect(&slots->u1.Function, sizeof(slots->u1.Function), PAGE_READWRITE, &old);
      *real = reinterpret_cast<void*>(slots->u1.Function);
      slots->u1.Function = reinterpret_cast<ULONG_PTR>(hook);
      VirtualProtect(&slots->u1.Function, sizeof(slots->u1.Function), old, &old);
      Log("%s hooked\n", name);
      return true;
    }
  }
  Log("%s import not found\n", name);
  return false;
}

// ---- Direct3D ----

void** Vtbl(void* com) { return *static_cast<void***>(com); }

void PatchVtbl(void* com, int index, void* hook, void** real) {
  void** v = Vtbl(com);
  if (v[index] == hook) return;
  DWORD old = 0;
  VirtualProtect(&v[index], sizeof(void*), PAGE_READWRITE, &old);
  *real = v[index];
  v[index] = hook;
  VirtualProtect(&v[index], sizeof(void*), old, &old);
}

RECT MonitorRect(HWND w) {
  MONITORINFO mi{sizeof(mi)};
  GetMonitorInfoW(MonitorFromWindow(w, MONITOR_DEFAULTTOPRIMARY), &mi);
  return mi.rcMonitor;
}

void LogParams(const char* what, const D3DPRESENT_PARAMETERS* p) {
  Log("%s: %ux%u fmt %d count %u ms %d swap %d win %p windowed %d depth %d/%d flags %lx rate %u interval %x\n", what,
      p->BackBufferWidth, p->BackBufferHeight, p->BackBufferFormat, p->BackBufferCount, p->MultiSampleType,
      p->SwapEffect, p->hDeviceWindow, p->Windowed, p->EnableAutoDepthStencil, p->AutoDepthStencilFormat, p->Flags,
      p->FullScreen_RefreshRateInHz, p->PresentationInterval);
}

void Adjust(D3DPRESENT_PARAMETERS* p, HWND focus) {
  HWND w = p->hDeviceWindow ? p->hDeviceWindow : focus;
  if (w) g_window = w;
  if (g_borderless && g_window) {
    const RECT m = MonitorRect(g_window);
    SetWindowLongA(g_window, GWL_STYLE, WS_POPUP | WS_VISIBLE);
    SetWindowLongA(g_window, GWL_EXSTYLE, 0);
    SetWindowPos(g_window, HWND_TOP, m.left, m.top, m.right - m.left, m.bottom - m.top, SWP_FRAMECHANGED | SWP_SHOWWINDOW);
    // To the front: started by Steam, the game is not the foreground program (the launcher allows any to take it).
    const BOOL front = SetForegroundWindow(g_window);
    Log("to the front: %s\n", front ? "ok" : "refused");
    p->Windowed = TRUE;
    p->FullScreen_RefreshRateInHz = 0;
    // The picture at the window's own size (the game may ask for a mode the monitor doesn't have, e.g. 4096x2160).
    p->BackBufferWidth = UINT(m.right - m.left);
    p->BackBufferHeight = UINT(m.bottom - m.top);
    Log("borderless: window %ldx%ld at %ld,%ld\n", m.right - m.left, m.bottom - m.top, m.left, m.top);
  }
  if (g_vsync >= 0) p->PresentationInterval = g_vsync ? D3DPRESENT_INTERVAL_ONE : D3DPRESENT_INTERVAL_IMMEDIATE;
#ifdef SG_MUSEUM
  if (g_museum_port > 0) {   // (THE MUSEUM: the size the game asked for - exhibit_d3d9.h shrinks the picture; the window hidden)
    p->Windowed = TRUE;
    p->FullScreen_RefreshRateInHz = 0;
    MuseumHide();
  }
#endif
}

using ResetFn = HRESULT(STDMETHODCALLTYPE*)(IDirect3DDevice9*, D3DPRESENT_PARAMETERS*);
using PresentFn = HRESULT(STDMETHODCALLTYPE*)(IDirect3DDevice9*, const RECT*, const RECT*, HWND, const RGNDATA*);
using CreateDeviceFn = HRESULT(STDMETHODCALLTYPE*)(IDirect3D9*, UINT, D3DDEVTYPE, HWND, DWORD, D3DPRESENT_PARAMETERS*,
                                                   IDirect3DDevice9**);
ResetFn g_reset = nullptr;
PresentFn g_present = nullptr;
CreateDeviceFn g_create = nullptr;

HRESULT STDMETHODCALLTYPE HookReset(IDirect3DDevice9* dev, D3DPRESENT_PARAMETERS* p) {
  LogParams("Reset (game)", p);
  Adjust(p, nullptr);
  LogParams("Reset (used)", p);
#ifdef SG_MUSEUM
  exhibit_d3d9::Free();   // (our render targets let go first, or the Reset fails)
#endif
  const HRESULT hr = g_reset(dev, p);
  Log("Reset -> %08lx\n", hr);
  return hr;
}

// Frame cap (max_fps): each present waits until 1 / max_fps after the previous one's slot (Sleep to ~1 ms before,
// then spin). Windowed Direct3D 9 refuses an interval of two refreshes, so this is how 60 a second is done on a fast
// screen; with vsync on the present then lands on the next refresh.
void Cap() {
  if (g_max_fps <= 0) return;
  static LARGE_INTEGER freq{}, next{};
  if (!freq.QuadPart) {
    QueryPerformanceFrequency(&freq);
    timeBeginPeriod(1);
  }
  const LONGLONG period = freq.QuadPart / g_max_fps;
  LARGE_INTEGER now;
  QueryPerformanceCounter(&now);
  if (!next.QuadPart || now.QuadPart - next.QuadPart > period) next.QuadPart = now.QuadPart;   // first, or fell behind
  for (;;) {
    QueryPerformanceCounter(&now);
    const LONGLONG left = next.QuadPart - now.QuadPart;
    if (left <= 0) break;
    const LONGLONG ms = left * 1000 / freq.QuadPart;
    if (ms >= 2) Sleep(DWORD(ms - 1)); else YieldProcessor();
  }
  next.QuadPart += period;
}

HRESULT STDMETHODCALLTYPE HookPresent(IDirect3DDevice9* dev, const RECT* src, const RECT* dst, HWND w, const RGNDATA* rgn) {
  static LARGE_INTEGER freq, t0;
  static int frames = 0;
  if (!freq.QuadPart) { QueryPerformanceFrequency(&freq); QueryPerformanceCounter(&t0); }
  ++frames;
  LARGE_INTEGER now;
  QueryPerformanceCounter(&now);
  const double s = double(now.QuadPart - t0.QuadPart) / double(freq.QuadPart);
  if (s >= 5.0) {
    Log("%.1f presents/s%s%s\n", frames / s, src ? " (src rect)" : "", dst ? " (dst rect)" : "");
    frames = 0;
    t0 = now;
  }
  bool museum_paced = false;   // (THE MUSEUM: its ticks pace the frames, not Cap)
#ifdef SG_MUSEUM
  if (g_museum_port > 0 && exhibit::On()) {   // (THE MUSEUM: its ticks, then the picture to it)
    // The museum's ticks alone are the clock (as Revolution's helper, 2026-12-17): a frame every hz / max_fps of them
    // (max_fps 60: two at 120 Hz), each picture's tick even - the museum shows them steadily (exhibit.gd). A late
    // frame slips a tick rather than catching up. (Before: one tick, then Cap's own timer - two clocks beating.)
    museum_paced = true;
    int ticks = 0;
    for (;;) {
      int missed = 0;
      if (!exhibit::WaitTick(&g_tick, &missed)) {   // (the museum has gone: so does the game, its own level back)
        PutVolumeBack();
        Log("the museum has gone: quitting\n");
        exhibit_front::GiveBack();
        exhibit_front::End();
      }
      ticks += 1 + (missed > 0 ? missed : 0);
      const int need = g_max_fps > 0 ? (std::max)(1, int(double(g_tick.hz) / g_max_fps + 0.5)) : 1;
      if (ticks >= need) break;
    }
    MuseumVolume();
    MuseumHide();
    exhibit_d3d9::Send(dev);
  } else if (g_museum_port == 0) {   // (not the museum's: a level it left behind put back, once)
    static bool checked = false;
    if (!checked) checked = true, PutVolumeBack();
  }
#endif
  if (!museum_paced) Cap();
  return g_present(dev, src, dst, w, rgn);
}

HRESULT STDMETHODCALLTYPE HookCreateDevice(IDirect3D9* d3d, UINT adapter, D3DDEVTYPE type, HWND focus, DWORD flags,
                                           D3DPRESENT_PARAMETERS* p, IDirect3DDevice9** out) {
  LogParams("CreateDevice (game)", p);
#ifdef SG_MUSEUM
  if (g_museum_port > 0 && !exhibit::On()) {   // (THE MUSEUM: the museum connects; nobody came: no game on the screen)
    if (!exhibit::Open(g_museum_port, 60000)) {
      Log("the museum didn't connect: quitting\n");
      ExitProcess(0);
    }
    Log("the museum: connected\n");
    exhibit::Watch([](const char* s) { Log("%s\n", s); });   // (it ends even if it is stuck when the museum goes)
  }
#endif
  Adjust(p, focus);
  LogParams("CreateDevice (used)", p);
  const HRESULT hr = g_create(d3d, adapter, type, focus, flags, p, out);
  Log("CreateDevice -> %08lx\n", hr);
  if (SUCCEEDED(hr) && out && *out) {
    PatchVtbl(*out, 16, reinterpret_cast<void*>(&HookReset), reinterpret_cast<void**>(&g_reset));
    PatchVtbl(*out, 17, reinterpret_cast<void*>(&HookPresent), reinterpret_cast<void**>(&g_present));
  }
  return hr;
}

// ---- DirectInput (investigation: how the game reads the pad) ----
// Vtable indices: IDirectInput8 CreateDevice 3; IDirectInputDevice8 SetProperty 6, Acquire 7, GetDeviceState 9,
// GetDeviceData 10, SetDataFormat 11, Poll 25.

void* g_joy = nullptr;   // the game's joystick device (not keyboard / mouse)
bool g_joy_sony = false;   // (a PlayStation pad: read from HID, as an Xbox pad - src/ps_dinput.h)
bool g_di_patched = false;
using CoopFn = HRESULT(STDMETHODCALLTYPE*)(void*, HWND, DWORD);
CoopFn g_di_coop = nullptr;
LONG g_range_lo = 0, g_range_hi = 65535;   // the joystick's axis range (DIPROP_RANGE; the game sets -1000..1000)
using CreateDevFn = HRESULT(STDMETHODCALLTYPE*)(void*, REFGUID, void**, void*);
using SetPropFn = HRESULT(STDMETHODCALLTYPE*)(void*, REFGUID, const void*);
using GetStateFn = HRESULT(STDMETHODCALLTYPE*)(void*, DWORD, void*);
using GetDataFn = HRESULT(STDMETHODCALLTYPE*)(void*, DWORD, void*, DWORD*, DWORD);
using SetFmtFn = HRESULT(STDMETHODCALLTYPE*)(void*, const void*);
CreateDevFn g_di_create = nullptr;
SetPropFn g_di_setprop = nullptr;
GetStateFn g_di_getstate = nullptr;
GetDataFn g_di_getdata = nullptr;
SetFmtFn g_di_setfmt = nullptr;

const GUID kSysKeyboard = {0x6F1D2B61, 0xD5A0, 0x11CF, {0xBF, 0xC7, 0x44, 0x45, 0x53, 0x54, 0x00, 0x00}};
const GUID kSysMouse = {0x6F1D2B60, 0xD5A0, 0x11CF, {0xBF, 0xC7, 0x44, 0x45, 0x53, 0x54, 0x00, 0x00}};

bool RealDev(void* dev) {   // (false: the museum's pad, exhibit_dinput.h)
#ifdef SG_MUSEUM
  return !exhibit_dinput::Ours(dev);
#else
  return true;
#endif
}

HRESULT STDMETHODCALLTYPE HookSetProp(void* dev, REFGUID prop, const void* hdr) {
  const auto* h = static_cast<const DWORD*>(hdr);   // DIPROPHEADER: size, header size, obj, how; then data
  const uintptr_t id = reinterpret_cast<uintptr_t>(&prop);
  Log("SetProperty dev %p prop %u obj %lu how %lu data %ld %ld\n", dev, unsigned(id < 0x10000 ? id : 0), h[2], h[3],
      long(h[4]), long(h[0] > 20 ? h[5] : 0));
  if (dev == g_joy && id == 4 && h[0] >= 24) g_range_lo = LONG(h[4]), g_range_hi = LONG(h[5]);   // (DIPROP_RANGE)
  return !RealDev(dev) ? S_OK : g_di_setprop(dev, prop, hdr);
}

HRESULT STDMETHODCALLTYPE HookSetFmt(void* dev, const void* fmt) {
  const auto* f = static_cast<const DWORD*>(fmt);   // DIDATAFORMAT: size, objsize, flags, datasize, numobjs, objs
  Log("SetDataFormat dev %p flags %lx datasize %lu objects %lu\n", dev, f[2], f[3], f[4]);
  const HRESULT hr = !RealDev(dev) ? S_OK : g_di_setfmt(dev, fmt);
  if (dev == g_joy && SUCCEEDED(hr) && g_deadzone > 0) {
    // DIPROPDWORD for the whole device: DirectInput reports 0 inside the deadzone and rescales the rest to the full
    // range, so the game keeps its whole travel. DIPROP_DEADZONE is MAKEDIPROP(5): a GUID "reference" of value 5.
    struct { DWORD size, header, obj, how, value; } dz = {20, 16, 0, 0 /*DIPH_DEVICE*/, DWORD(g_deadzone) * 100};
    const HRESULT r = !RealDev(dev) ? S_OK : g_di_setprop(dev, *reinterpret_cast<const GUID*>(uintptr_t(5)), &dz);
    Log("stick deadzone %d%% -> %08lx\n", g_deadzone, r);
  }
  return hr;
}

#ifdef SG_MUSEUM
// (THE MUSEUM) The museum's pad as DirectInput shows a 360 pad: DIJOYSTATE(2) - X Y Z Rx Ry Rz, 2 sliders, 4 POVs,
// buttons. Tick buttons: SDL's order (0 A, 1 B, 2 X, 3 Y, 4 Back, 6 Start, 7 LS, 8 RS, 9 LB, 10 RB, 11-14 d-pad up
// down left right); axes: left x y, right x y (y down: as DirectInput), the triggers 0..32767.
void MuseumJoy(DWORD size, void* data) {
  std::memset(data, 0, size);
  if (size < 80) return;
  auto* l = static_cast<LONG*>(data);
  const bool played = (g_tick.flags & 1) != 0;
  auto axis = [&](int v) {   // -32767..32767 -> the game's range, a 20% deadzone (as the real pad's)
    float f = played ? float(v) / 32767.0f : 0.0f;
    const float dz = float(g_deadzone) / 100.0f;
    f = std::fabs(f) < dz ? 0.0f : (f - (f > 0 ? dz : -dz)) / (1.0f - dz);
    const float mid = (float(g_range_lo) + float(g_range_hi)) / 2.0f, half = (float(g_range_hi) - float(g_range_lo)) / 2.0f;
    return LONG(mid + f * half);
  };
  l[0] = axis(g_tick.axes[0]);
  l[1] = axis(g_tick.axes[1]);
  l[2] = axis(int(g_tick.axes[4]) - int(g_tick.axes[5]));   // (Z: the left trigger one way, the right the other)
  l[3] = axis(g_tick.axes[2]);
  l[4] = axis(g_tick.axes[3]);
  l[5] = axis(0);
  const uint32_t b = played ? g_tick.buttons : 0;
  const bool up = b & (1u << 11), down = b & (1u << 12), left = b & (1u << 13), right = b & (1u << 14);
  DWORD pov = 0xFFFFFFFF;
  if (up) pov = right ? 4500 : left ? 31500 : 0;
  else if (down) pov = right ? 13500 : left ? 22500 : 18000;
  else if (right) pov = 9000;
  else if (left) pov = 27000;
  l[8] = LONG(pov), l[9] = l[10] = l[11] = LONG(0xFFFFFFFF);
  BYTE* btn = static_cast<BYTE*>(data) + 48;
  const int from[10] = {0, 1, 2, 3, 9, 10, 4, 6, 7, 8};   // A B X Y LB RB Back Start LS RS
  for (int i = 0; i < 10; ++i) btn[i] = (b & (1u << from[i])) ? 0x80 : 0;
}
#endif

HRESULT STDMETHODCALLTYPE HookGetState(void* dev, DWORD size, void* data) {
  HRESULT hr = !RealDev(dev) ? S_OK : g_di_getstate(dev, size, data);
#ifdef SG_MUSEUM
  if (g_museum_port > 0) {   // (THE MUSEUM: the pad the museum's, the mouse and keyboard still)
    if (dev == g_joy) MuseumJoy(size, data);
    else std::memset(data, 0, size);
    return S_OK;   // (DI_OK)
  }
#endif
  if (dev == g_joy && ps_dinput::State(g_joy_sony, SUCCEEDED(hr), data, size, g_range_lo, g_range_hi, g_deadzone)) {
    hr = S_OK;
    static bool said = false;
    if (!said) said = true, Log("the PlayStation pad: read from HID\n");
  }
  if (g_input_log && dev != g_joy && SUCCEEDED(hr) && size >= 12) {   // mouse (shares the vtable): log any movement / button
    const auto* l = static_cast<const LONG*>(data);
    const BYTE* b = static_cast<const BYTE*>(data) + 12;
    bool any = l[0] || l[1] || l[2];
    for (DWORD i = 12; i < size; ++i) any |= b[i - 12] != 0;
    static int logged = 0;
    if (any && logged < 400) {
      ++logged;
      Log("mouse state dev %p: dx %ld dy %ld dz %ld b %02x %02x %02x\n", dev, l[0], l[1], l[2], b[0], b[1], b[2]);
    }
  }
  if (g_input_log && dev == g_joy) {
    static BYTE last[64];
    static int calls = 0;
    ++calls;
    const DWORD n = size < 64 ? size : 64;
    if (SUCCEEDED(hr) && std::memcmp(last, data, n) != 0) {
      std::memcpy(last, data, n);
      const auto* l = static_cast<const LONG*>(data);
      Log("joy state (call %d, size %lu): X %ld Y %ld Z %ld Rx %ld Ry %ld Rz %ld pov %ld\n", calls, size, l[0], l[1],
          l[2], l[3], l[4], l[5], size >= 36 ? l[8] : -2);
    } else if (FAILED(hr)) {
      static int fails = 0;
      if (++fails <= 20) Log("joy GetDeviceState -> %08lx\n", hr);
    }
  }
  return hr;
}

HRESULT STDMETHODCALLTYPE HookGetData(void* dev, DWORD objsize, void* data, DWORD* count, DWORD flags) {
  const DWORD want = count ? *count : 0;
  const HRESULT hr = !RealDev(dev) ? S_OK : g_di_getdata(dev, objsize, data, count, flags);
#ifdef SG_MUSEUM
  if (g_museum_port > 0 && dev != g_joy && count) {   // (THE MUSEUM: no mouse / key events)
    *count = 0;
    return S_OK;   // (DI_OK)
  }
#endif
  if (dev == g_joy) {
    static int logged = 0;
    if (logged < 200 && count && *count) {
      ++logged;
      Log("joy GetDeviceData want %lu got %lu hr %08lx\n", want, *count, hr);
    }
  }
  return hr;
}

#ifdef SG_MUSEUM
// (THE MUSEUM) The window is hidden, never the front: every device read in the background, shared.
HRESULT STDMETHODCALLTYPE HookCoop(void* dev, HWND w, DWORD flags) {
  const HRESULT hr = !RealDev(dev) ? S_OK : g_di_coop(dev, w, 0x8 /*DISCL_BACKGROUND*/ | 0x2 /*DISCL_NONEXCLUSIVE*/);
  Log("the museum: SetCooperativeLevel dev %p %lx -> background, shared: %08lx\n", dev, flags, hr);
  return hr;
}
#endif

HRESULT STDMETHODCALLTYPE HookCreateDev(void* di, REFGUID guid, void** out, void* outer) {
  bool ours = false;
#ifdef SG_MUSEUM
  ours = g_museum_port > 0 && exhibit_dinput::Create(guid, out);
#endif
  const HRESULT hr = ours ? S_OK : g_di_create(di, guid, out, outer);
  const bool kb = IsEqualGUID(guid, kSysKeyboard), mouse = IsEqualGUID(guid, kSysMouse);
  Log("DirectInput CreateDevice %s -> %08lx dev %p\n", kb ? "keyboard" : mouse ? "mouse" : "joystick", hr,
      out ? *out : nullptr);
  if (SUCCEEDED(hr) && out && *out && !kb && !mouse && !g_joy) {
    g_joy = *out;   // the first joystick only
    if (!ours) {
      char name[260];
      g_joy_sony = ps_dinput::IsSony(*out, name);
      Log("  the pad: \"%s\"%s\n", name, g_joy_sony ? " - a PlayStation pad, read as an Xbox pad" : "");
    }
  }
  // (the devices share one vtable: patched once, at the first device made - the museum needs the mouse's
  // cooperative level too, and the mouse may come first; one saved original each)
  bool patch = SUCCEEDED(hr) && out && *out && !g_di_patched && (g_joy == *out);
#ifdef SG_MUSEUM
  patch = SUCCEEDED(hr) && out && *out && !g_di_patched && (g_joy == *out || g_museum_port > 0);
#endif
  if (patch && !ours) {
    g_di_patched = true;
    PatchVtbl(*out, 6, reinterpret_cast<void*>(&HookSetProp), reinterpret_cast<void**>(&g_di_setprop));
    PatchVtbl(*out, 9, reinterpret_cast<void*>(&HookGetState), reinterpret_cast<void**>(&g_di_getstate));
    PatchVtbl(*out, 10, reinterpret_cast<void*>(&HookGetData), reinterpret_cast<void**>(&g_di_getdata));
    PatchVtbl(*out, 11, reinterpret_cast<void*>(&HookSetFmt), reinterpret_cast<void**>(&g_di_setfmt));
#ifdef SG_MUSEUM
    if (g_museum_port > 0) PatchVtbl(*out, 13, reinterpret_cast<void*>(&HookCoop), reinterpret_cast<void**>(&g_di_coop));
#endif
  }
  return hr;
}

using DI8CreateFn = HRESULT(WINAPI*)(HINSTANCE, DWORD, REFIID, void**, void*);
DI8CreateFn g_di8_create = nullptr;

HRESULT WINAPI HookDirectInput8Create(HINSTANCE inst, DWORD ver, REFIID iid, void** out, void* outer) {
  const HRESULT hr = g_di8_create(inst, ver, iid, out, outer);
  Log("DirectInput8Create(%lx) -> %08lx\n", ver, hr);
#ifdef SG_MUSEUM
  if (SUCCEEDED(hr) && out && *out && g_museum_port > 0)
    exhibit_dinput::Install(*out, PatchVtbl, {&HookGetState, &HookSetProp, &HookSetFmt});
#endif
  if (SUCCEEDED(hr) && out && *out)
    PatchVtbl(*out, 3, reinterpret_cast<void*>(&HookCreateDev), reinterpret_cast<void**>(&g_di_create));
  return hr;
}

}  // namespace

extern "C" {

IDirect3D9* WINAPI Direct3DCreate9(UINT sdk) {
  using Fn = IDirect3D9*(WINAPI*)(UINT);
  static auto f = Real() ? reinterpret_cast<Fn>(GetProcAddress(Real(), "Direct3DCreate9")) : nullptr;
  IDirect3D9* d3d = f ? f(sdk) : nullptr;
  Log("Direct3DCreate9(%u) -> %p\n", sdk, static_cast<void*>(d3d));
#ifdef SG_MUSEUM
  if (g_museum_port > 0) exhibit_d3d9::SetSize(0xd94a4, 0x11d190, 0x1155d8);
  if (g_museum_port > 0 && d3d) exhibit_d3d9::HookAdapter(d3d, PatchVtbl);
#endif
  if (d3d) PatchVtbl(d3d, 16, reinterpret_cast<void*>(&HookCreateDevice), reinterpret_cast<void**>(&g_create));
  return d3d;
}

// Everything else the system d3d9.dll exports by name, forwarded by jump stubs (same arguments, same stack): D3DX
// looks some up at run time (Direct3DShaderValidatorCreate9 when it assembles shaders - missing, the game's engine
// set-up fails with "Impossible to initialise the Neon engine").
#define SG_FORWARDS(X) X(Direct3DCreate9Ex) X(Direct3DCreate9On12) X(Direct3DCreate9On12Ex) \
  X(Direct3DShaderValidatorCreate9) X(Direct3D9EnableMaximizedWindowedModeShim) X(DebugSetLevel) X(DebugSetMute) \
  X(PSGPError) X(PSGPSampleTexture) X(D3DPERF_BeginEvent) X(D3DPERF_EndEvent) X(D3DPERF_GetStatus) \
  X(D3DPERF_QueryRepeatFrame) X(D3DPERF_SetMarker) X(D3DPERF_SetOptions) X(D3DPERF_SetRegion)
#define SG_PTR(n) void* g_fwd_##n = nullptr;
SG_FORWARDS(SG_PTR)
#define SG_STUB(n) __declspec(naked) void fwd_##n() { __asm { jmp dword ptr [g_fwd_##n] } }
SG_FORWARDS(SG_STUB)

void ResolveForwards() {
  if (!Real()) return;
#define SG_RESOLVE(n) g_fwd_##n = reinterpret_cast<void*>(GetProcAddress(Real(), #n));
  SG_FORWARDS(SG_RESOLVE)
}

}  // extern "C"

BOOL WINAPI DllMain(HINSTANCE inst, DWORD reason, LPVOID) {
  if (reason == DLL_PROCESS_ATTACH) {
    DisableThreadLibraryCalls(inst);
    g_log = _wfopen((ExeDir() + L"sg_helper.log").c_str(), L"w");
    LoadSettings();
#ifdef SG_MUSEUM
    ReadMuseumFile();
    if (g_museum_port > 0) exhibit_front::Install([](const char* s) { Log("%s\n", s); }, g_museum_front);
#endif
    // Not DPI aware on its own: with display scaling it would see a scaled-down desktop (see the T4K helper).
    HMODULE u32 = GetModuleHandleW(L"user32.dll");
    using SetCtx = BOOL(WINAPI*)(HANDLE);
    auto set_process = reinterpret_cast<SetCtx>(GetProcAddress(u32, "SetProcessDpiAwarenessContext"));
    if (g_dpi_aware) Log("DPI aware: %s\n", set_process && set_process(reinterpret_cast<HANDLE>(-4)) ? "yes" : "no");
    ResolveForwards();
#ifdef SG_MUSEUM
    if (g_museum_port > 0) exhibit_d3d9::HookScreen(HookImport, false);   // (its boxes: HookDialogBoxParamA)
#endif
    HookImport("USER32.dll", "DialogBoxParamA", reinterpret_cast<void*>(&HookDialogBoxParamA),
               reinterpret_cast<void**>(&g_real_dialog));
    HookImport("DINPUT8.dll", "DirectInput8Create", reinterpret_cast<void*>(&HookDirectInput8Create),
               reinterpret_cast<void**>(&g_di8_create));
  }
  return TRUE;
}
