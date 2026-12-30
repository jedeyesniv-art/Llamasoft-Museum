// pcvm: our OpenPTC 1.0 (ptc.dll) for Llamasoft's "Llamasoft Virtual Machine" PC games of 2000 - Deflex and Hover
// Bovver 2: Grand Theft Flymo, Pocket PC games (240x320 portrait) on a thin Windows layer. The original exe runs
// untouched; it loads this ptc.dll in place of Llamasoft's (OpenPTC on DirectDraw: a 480x640 window, no fullscreen
// that a modern screen has). See NOTES.md "Deflex and Hover Bovver 2".
//
// What the games use (traced with a logging proxy): one console opened 480x640 16-bit (565) "Windowed output", one
// 240x320 surface locked / filled / copied to the console / update, every 30 ms by GetTickCount busy-wait. Input
// never goes through PTC: GetAsyncKeyState (mouse buttons, arrows, Space, End, Home, Insert, Tab) and GetCursorPos
// against GetWindowRect(console window) (y - 26 for the title bar). Sound: PlaySoundA.
//
// Ours: a borderless fullscreen window (F11 / Alt+Enter: windowed), the picture fitted to the height, never
// stretched, sharp-scaled (nearest to an integer multiple, then smooth down); Direct2D. The exe's imports are hooked
// (IAT) so a pad drives it (XInput) and the keyboard counts only while our window is in front: GetAsyncKeyState,
// GetCursorPos / GetWindowRect (our pointer in the 480x640 space the game expects), GetTickCount (a precise clock:
// the 30 ms frames are 30 ms, not 31.25, and the busy-wait sleeps), CreateWindowExA / ShowWindow (the exe's own
// stray 240x320 "easyce" window stays hidden). Settings: pcvm.txt in the game's folder (key = value; see Load()).
#include <windows.h>
#include <mmsystem.h>
#include <d2d1.h>
#include <xinput.h>

#include "../pshid.h"   // (a PlayStation pad: XInput never sees one)
#include "../exhibit.h"  // (THE MUSEUM: --exhibit=<port> - no window; the pictures to the museum, its pad to the game)
#include <intrin.h>

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <vector>

#define PTC_API extern "C"

namespace {

// ---------------------------------------------------------------------------------------------------------------
// settings (pcvm.txt) and log

struct Settings {
  int fullscreen = 1;
  int vsync = 1;
  int sharp = 1;           // 1: nearest to an integer multiple then smooth down; 0: nearest all the way
  int integer_only = 0;    // 1: the largest whole multiple that fits (more border)
  int fast = 0;            // tests: a virtual clock (1 ms per GetTickCount call) - runs flat out, same every time
  DWORD tick0 = 0;      // fast: the clock's start (it seeds the games' chances: the same start, the same game)
  int hidden = 0;          // tests: no window shown, nothing drawn
  int mute = 0;
  int probe = 0;   // tests (Hover Bovver 2): log its grass count and the uncut tiles every N frames
  int probe_mow = 0, probe_count = -1;   // tests: at that frame mow the whole lawn and set the count (-1: as left)
  int probe_leave = 0;                   // tests: leave this many grass tiles uncut
  int quit = 0;            // tests: exit after this many frames
  double deadzone = 0.30;
  double pointer_speed = 1.0;
  std::string shots;       // tests: "F:file.bmp,F:file.bmp" (the 240x320 picture at frame F)
  std::string script;      // tests: a file of timed inputs (see Script)
  std::string game;        // deflex / hb2 (default from the exe's name)
  std::string pad[16];     // pad_<button> = key name (per-game defaults below)
  std::string stick;       // arrows / pointer
} S;
int g_museum_port = 0;   // THE MUSEUM: --exhibit=<port> on the exe's command line (0: none)

FILE* g_log;
void Log(const char* fmt, ...) {
  if (!g_log) return;
  va_list a;
  va_start(a, fmt);
  vfprintf(g_log, fmt, a);
  va_end(a);
  fputc('\n', g_log);
  fflush(g_log);
}

std::string Trim(std::string s) {
  while (!s.empty() && (s.back() == ' ' || s.back() == '\t' || s.back() == '\r' || s.back() == '\n')) s.pop_back();
  size_t i = 0;
  while (i < s.size() && (s[i] == ' ' || s[i] == '\t')) ++i;
  return s.substr(i);
}

// XInput buttons, in the order of Settings::pad (names for pad_<name>)
const struct { const char* name; WORD bit; } kPadButtons[] = {
    {"a", XINPUT_GAMEPAD_A},           {"b", XINPUT_GAMEPAD_B},
    {"x", XINPUT_GAMEPAD_X},           {"y", XINPUT_GAMEPAD_Y},
    {"lb", XINPUT_GAMEPAD_LEFT_SHOULDER}, {"rb", XINPUT_GAMEPAD_RIGHT_SHOULDER},
    {"start", XINPUT_GAMEPAD_START},   {"ls", XINPUT_GAMEPAD_LEFT_THUMB},
    {"rs", XINPUT_GAMEPAD_RIGHT_THUMB}, {"up", XINPUT_GAMEPAD_DPAD_UP},
    {"down", XINPUT_GAMEPAD_DPAD_DOWN}, {"left", XINPUT_GAMEPAD_DPAD_LEFT},
    {"right", XINPUT_GAMEPAD_DPAD_RIGHT}, {"lt", 0}, {"rt", 0},
};
const int kNumPad = sizeof kPadButtons / sizeof kPadButtons[0];

// key names for the pad bindings and the test script -> virtual keys the games read
int KeyByName(const std::string& n) {
  static const struct { const char* n; int vk; } k[] = {
      {"lbutton", VK_LBUTTON}, {"rbutton", VK_RBUTTON}, {"space", VK_SPACE}, {"end", VK_END},
      {"home", VK_HOME},       {"insert", VK_INSERT},   {"tab", VK_TAB},     {"left", VK_LEFT},
      {"right", VK_RIGHT},     {"up", VK_UP},           {"down", VK_DOWN},   {"none", 0}};
  for (auto& e : k)
    if (n == e.n) return e.vk;
  return 0;
}

// pcvm.txt (the launcher writes it each start, and when its menu over the game closes), then pcvm_test.txt (tests:
// the launcher never writes it)
std::vector<std::pair<std::string, std::string>> ReadSettings() {
  static char line[16384];   // (a test's list of shots is long)
  std::vector<std::pair<std::string, std::string>> kv;
  for (const char* name : {"pcvm.txt", "pcvm_test.txt"}) {
    FILE* f = std::fopen(name, "r");
    while (f && std::fgets(line, sizeof line, f)) {
      std::string s = line;
      if (auto h = s.find('#'); h != std::string::npos) s.resize(h);
      auto e = s.find('=');
      if (e == std::string::npos) continue;
      kv.emplace_back(Trim(s.substr(0, e)), Trim(s.substr(e + 1)));
    }
    if (f) std::fclose(f);
  }
  return kv;
}

double g_volume = 1;   // 0..1 (the launcher's master volume)

// the settings that may change while the game runs (read again when our window comes back to the front)
void ApplyLive(const std::vector<std::pair<std::string, std::string>>& kv) {
  for (auto& [k, v] : kv) {
    const double n = std::atof(v.c_str());
    if (k == "fullscreen") S.fullscreen = int(n);
    else if (k == "sharp") S.sharp = int(n);
    else if (k == "integer_only") S.integer_only = int(n);
    else if (k == "pointer_speed") S.pointer_speed = n;
    else if (k == "volume") g_volume = std::fmin(std::fmax(n, 0.0), 1.0);
  }
  // the sounds (PlaySound): this program's volume in the mixer
  const DWORD v = DWORD(g_volume * 0xFFFF);
  waveOutSetVolume(reinterpret_cast<HWAVEOUT>(static_cast<UINT_PTR>(WAVE_MAPPER)), v | (v << 16));
}

void Load() {
  char exe[MAX_PATH] = {};
  GetModuleFileNameA(nullptr, exe, MAX_PATH);
  const char* base = std::strrchr(exe, '\\');
  base = base ? base + 1 : exe;
  S.game = _strnicmp(base, "deflex", 6) == 0 ? "deflex" : _strnicmp(base, "hover", 5) == 0 ? "hb2" : "other";
  auto kv = ReadSettings();
  for (auto& [k, v] : kv)
    if (k == "game") S.game = v;
  if (const char* m = std::strstr(GetCommandLineA(), "--exhibit=")) g_museum_port = std::atoi(m + 10);
  // per-game pad defaults (pcvm.txt overrides)
  if (S.game == "deflex") {
    S.stick = "pointer";   // both sticks the pointer; the D-pad nudges it (PollPad)
    // the deflectors (owner 2026-12-14: A / X side by side, not A / B; LB / RB too): A, LB, LT the left button's,
    // X, RB, RT the right's; B nothing
    S.pad[0] = "lbutton"; S.pad[2] = "rbutton";
    S.pad[4] = "lbutton"; S.pad[5] = "rbutton";
    S.pad[13] = "lbutton"; S.pad[14] = "rbutton";
  } else {
    S.stick = "arrows";
    S.pad[0] = "space+lbutton";   // the dog; and a tap at the crosshair (its menus are tap-only)
    S.pad[9] = "up"; S.pad[10] = "down"; S.pad[11] = "left"; S.pad[12] = "right";
  }
  S.pad[6] = "end";   // Start: End - quits a game in progress (owner 2026-12-08)
  ApplyLive(kv);
  for (auto& [k, v] : kv) {
    auto num = [&] { return std::atof(v.c_str()); };
    if (k == "vsync") S.vsync = int(num());
    else if (k == "fast") S.fast = int(num());
    else if (k == "tick0") S.tick0 = DWORD(std::strtoul(v.c_str(), nullptr, 0));
    else if (k == "hidden") S.hidden = int(num());
    else if (k == "mute") S.mute = int(num());
    else if (k == "probe") S.probe = int(num());
    else if (k == "probe_mow") S.probe_mow = int(num());
    else if (k == "probe_count") S.probe_count = int(num());
    else if (k == "probe_leave") S.probe_leave = int(num());
    else if (k == "quit") S.quit = int(num());
    else if (k == "deadzone") S.deadzone = num();
    else if (k == "shots") S.shots = v;
    else if (k == "script") S.script = v;
    else if (k == "stick") S.stick = v;
    else if (k.rfind("pad_", 0) == 0)
      for (int i = 0; i < kNumPad; ++i)
        if (k.substr(4) == kPadButtons[i].name) S.pad[i] = v;
  }
  if (g_museum_port > 0) S.hidden = 1, S.quit = 0, S.fast = 0;   // (the museum: no window - it is the display)
}

// ---------------------------------------------------------------------------------------------------------------
// clock (GetTickCount hook)

LARGE_INTEGER g_qpf, g_qpc0;
DWORD g_tick0;
DWORD g_vtime;            // fast: the virtual clock
double g_last_call_ms;
int g_spins;
HANDLE g_timer;

double NowMs() {
  LARGE_INTEGER t;
  QueryPerformanceCounter(&t);
  return double(t.QuadPart - g_qpc0.QuadPart) * 1000.0 / double(g_qpf.QuadPart);
}

// a short sleep (the games busy-wait on GetTickCount for the 30 ms frame): half a millisecond, high resolution
void Nap() {
  if (g_timer) {
    LARGE_INTEGER due;
    due.QuadPart = -5000;   // 0.5 ms (100 ns units, relative)
    if (SetWaitableTimer(g_timer, &due, 0, nullptr, nullptr, FALSE)) {
      WaitForSingleObject(g_timer, 5);
      return;
    }
  }
  Sleep(0);
}

// Both games: each frame starts with a GetTickCount (the mark) and ends spinning on another call site until 30 whole
// milliseconds have passed. The spin's site is learnt (the one called again within a quarter millisecond); a call
// from anywhere else is the mark. The spin naps (no core burnt) until just before mark + 30 ms, then answers at once
// - each frame exactly 30 ms (33.3 a second, as on the Pocket PC; Windows' 15.6 ms GetTickCount made it 31.25), not
// a millisecond late from a nap's overshoot.
double g_mark_ms;
void* g_spin_site;
void* g_last_site;
DWORD WINAPI HookGetTickCount() {
  if (S.fast) return g_tick0 + g_vtime++;
  void* site = _ReturnAddress();
  double now = NowMs();
  if (site == g_last_site && now - g_last_call_ms < 0.25) g_spin_site = site;
  if (site != g_spin_site) {
    g_mark_ms = now;
    g_spins = 0;
  } else if (++g_spins > 2 && now < std::floor(g_mark_ms) + 30 - 1.25) {
    Nap();
  }
  g_last_site = site;
  g_last_call_ms = now = NowMs();
  return g_tick0 + DWORD(now);
}

// ---------------------------------------------------------------------------------------------------------------
// the picture and the window

const int kW = 240, kH = 320;      // the game's surface
const int kConW = 480, kConH = 640;  // the console it asked for (its mouse sums use this space)
const int kTitleBar = 26;           // what the games subtract from the cursor's y (the 2000 window's caption)

// The game's thread hands each picture over; our render thread draws it, then waits for the screen's refresh (vsync)
// - so presenting never adds to the game's 30 ms frame (it measures its own wait from the frame's start), and the
// pad's crosshair moves at the display's rate. The render thread polls the pad too.
uint32_t g_frame[kW * kH];          // BGRA, the last picture (g_cs)
exhibit::Tick g_tick;                // ... its last tick: its pad, the playing flag, the volume
int g_museum_volume = -1;
bool g_have_frame;
CRITICAL_SECTION g_cs;
HANDLE g_render;                    // the render thread (none: hidden)
volatile LONG g_reset_target;       // the window changed (size, fullscreen): the render thread remakes its target
long g_frames;                      // console updates so far
HWND g_hwnd;                        // our window (console_window)
HWND g_easyce;                      // the exe's own window (kept hidden)
bool g_fs;                          // fullscreen now
RECT g_windowed_rect;
std::string g_title = "Llamasoft Virtual Machine";

ID2D1Factory* g_d2d;
ID2D1HwndRenderTarget* g_rt;
ID2D1Bitmap* g_bmp;
ID2D1BitmapRenderTarget* g_big;
int g_big_k;
ID2D1SolidColorBrush* g_white;
ID2D1SolidColorBrush* g_black;
ID2D1SolidColorBrush* g_grey;   // (the guides)

template <class T> void Release(T*& p) {
  if (p) p->Release();
  p = nullptr;
}

void DropTarget() {
  Release(g_white);
  Release(g_black);
  Release(g_grey);
  Release(g_big);
  Release(g_bmp);
  Release(g_rt);
  g_big_k = 0;
}

bool MakeTarget() {
  if (g_rt) return true;
  if (!g_d2d && FAILED(D2D1CreateFactory(D2D1_FACTORY_TYPE_SINGLE_THREADED, &g_d2d))) return false;
  RECT rc;
  GetClientRect(g_hwnd, &rc);
  const auto pf = D2D1::PixelFormat(DXGI_FORMAT_B8G8R8A8_UNORM, D2D1_ALPHA_MODE_IGNORE);
  HRESULT hr = g_d2d->CreateHwndRenderTarget(
      D2D1::RenderTargetProperties(D2D1_RENDER_TARGET_TYPE_DEFAULT, pf, 96.f, 96.f),
      D2D1::HwndRenderTargetProperties(g_hwnd, D2D1::SizeU(rc.right, rc.bottom),
                                       S.vsync && !S.fast ? D2D1_PRESENT_OPTIONS_NONE
                                                          : D2D1_PRESENT_OPTIONS_IMMEDIATELY),
      &g_rt);
  if (FAILED(hr)) {
    Log("CreateHwndRenderTarget failed %08lx", hr);
    return false;
  }
  g_rt->CreateBitmap(D2D1::SizeU(kW, kH), nullptr, 0, D2D1::BitmapProperties(pf, 96.f, 96.f), &g_bmp);
  g_rt->CreateSolidColorBrush(D2D1::ColorF(1, 1, 1), &g_white);
  g_rt->CreateSolidColorBrush(D2D1::ColorF(0, 0, 0), &g_black);
  g_rt->CreateSolidColorBrush(D2D1::ColorF(0.75f, 0.75f, 0.75f), &g_grey);
  return g_bmp != nullptr;
}

// where the picture goes in the client area (aspect kept, centred)
D2D1_RECT_F PictureRect() {
  RECT rc;
  GetClientRect(g_hwnd, &rc);
  const float cw = float(rc.right), ch = float(rc.bottom);
  float s = std::fmin(cw / kW, ch / kH);
  if (S.integer_only && s >= 1) s = std::floor(s);
  const float w = kW * s, h = kH * s;
  const float x = std::floor((cw - w) / 2), y = std::floor((ch - h) / 2);
  return D2D1::RectF(x, y, x + w, y + h);
}

// the pointer (Deflex's stylus): game picture coordinates 0..240 x 0..320
double g_px = kW / 2.0, g_py = kH / 2.0;
bool g_pad_pointer;          // moved by the pad lately: draw our crosshair, hide the mouse's
double g_mouse_seen_ms = -1e9;
bool g_in_play;              // Deflex in a level (its score bar at the foot of the picture): no pointer shown
volatile bool g_arrow_hidden = true;   // the mouse's arrow: hidden unless the mouse moved in the last 2 s

// In a level: Deflex's score bar - the dark blue (0, 0, 66) at the picture's foot, which no menu has (the level's own
// start screen has it too). Its deflectors go where the ball is: the pointer has nothing to do there (owner
// 2026-12-14: "hide the mouse cursor in play").
// Hover Bovver 2 in a level: its gauges at the foot (Dog Loyalty / Tolerance), red at their left ends - the level's
// start screen has their labels on black (owner 2026-12-14: "hide the cursor").
bool InPlay() {
  if (S.game == "hb2") {
    for (int y : {293, 303}) {
      const uint32_t c = g_frame[y * kW + 6];
      if (((c >> 16) & 0xFF) < 140 || ((c >> 8) & 0xFF) > 110) return false;
    }
    return true;
  }
  if (S.game != "deflex") return false;
  for (int x : {30, 100, 150})
    if ((g_frame[306 * kW + x] & 0xFFFFFFu) != 0x000042u) return false;
  return true;
}

// The deflectors' guides in the black either side of the picture (owner 2026-12-14, as Deflex V's): each button's
// deflector - the left button's "/", the right's "\" (owner 2026-12-14, from play) - its buttons over it.
// A 3 x 5 pixel font (only what the labels need), the lines Direct2D's.
void GuideText(const char* t, float x, float y, float px) {   // centred at x
  static const struct { char c; uint16_t rows[5]; } kFont[] = {
      {'L', {4, 4, 4, 4, 7}}, {'B', {6, 5, 6, 5, 6}}, {'R', {6, 5, 6, 5, 5}}, {'A', {2, 5, 7, 5, 5}},
      {'X', {5, 5, 2, 5, 5}}, {'/', {1, 1, 2, 4, 4}}, {' ', {0, 0, 0, 0, 0}}};
  const float w = float(std::strlen(t)) * 4 * px - px;
  float cx = x - w / 2;
  for (const char* c = t; *c; ++c, cx += 4 * px)
    for (const auto& f : kFont)
      if (f.c == *c)
        for (int r = 0; r < 5; ++r)
          for (int k = 0; k < 3; ++k)
            if (f.rows[r] >> (2 - k) & 1) g_rt->FillRectangle(D2D1::RectF(cx + k * px, y + r * px, cx + (k + 1) * px, y + (r + 1) * px), g_grey);
}

void DrawGuides(const D2D1_RECT_F& dst) {
  const float bar = dst.left;   // (the black either side)
  if (bar < 40) return;
  const float size = std::fmin(bar * 0.5f, (dst.bottom - dst.top) * 0.12f), mid = (dst.top + dst.bottom) / 2;
  const float px = std::fmax(1.f, std::floor(size / 16));
  const float th = std::fmax(2.f, size / 10);
  for (int side = 0; side < 2; ++side) {
    const float cx = side ? dst.right + bar / 2 : bar / 2;
    GuideText(side ? "RB / X" : "LB / A", cx, mid - size / 2 - 9 * px, px);
    const float x0 = cx - size / 2, x1 = cx + size / 2, y0 = mid - size / 2, y1 = mid + size / 2;
    if (side) g_rt->DrawLine(D2D1::Point2F(x0, y0), D2D1::Point2F(x1, y1), g_grey, th);   // "\" (X / RB's)
    else g_rt->DrawLine(D2D1::Point2F(x0, y1), D2D1::Point2F(x1, y0), g_grey, th);        // "/" (A / LB's)
  }
}

// The render thread's drawing: the last picture (and the crosshair); EndDraw waits for the refresh (vsync).
void Draw() {
  if (InterlockedExchange(&g_reset_target, 0)) DropTarget();
  if (!g_have_frame || !MakeTarget()) return;
  EnterCriticalSection(&g_cs);
  g_bmp->CopyFromMemory(nullptr, g_frame, kW * 4);
  const bool play = InPlay();
  LeaveCriticalSection(&g_cs);
  // The mouse's arrow (owner 2026-12-14: "the mouse cursor still appears"): shown only for 2 s after the mouse
  // moves, never in a level, never while the pad points. Re-asked here when that changes - Windows only asks on a move,
  // so an arrow left resting stayed up.
  static bool was_hidden = false;
  const bool hidden = play || g_pad_pointer || NowMs() - g_mouse_seen_ms >= 2000;
  g_in_play = play;
  if (hidden != was_hidden) {
    was_hidden = hidden;
    g_arrow_hidden = hidden;
    PostMessageW(g_hwnd, WM_APP + 1, 0, 0);   // (the window's thread sets it)
  }
  const D2D1_RECT_F dst = PictureRect();
  const float scale = (dst.bottom - dst.top) / kH;
  const bool whole = std::fabs(scale - std::round(scale)) < 0.001f;
  ID2D1Bitmap* src = g_bmp;
  if (S.sharp && !whole && scale > 1) {
    const int k = int(std::ceil(scale));
    if (g_big_k != k) {
      Release(g_big);
      g_big_k = 0;
      if (SUCCEEDED(g_rt->CreateCompatibleRenderTarget(D2D1::SizeF(float(kW * k), float(kH * k)),
                                                       D2D1::SizeU(kW * k, kH * k), &g_big)))
        g_big_k = k;
    }
    if (g_big) {
      g_big->BeginDraw();
      g_big->DrawBitmap(g_bmp, D2D1::RectF(0, 0, float(kW * k), float(kH * k)), 1.f,
                        D2D1_BITMAP_INTERPOLATION_MODE_NEAREST_NEIGHBOR);
      g_big->EndDraw();
      g_big->GetBitmap(&src);
    }
  }
  g_rt->BeginDraw();
  g_rt->Clear(D2D1::ColorF(0, 0, 0));
  g_rt->DrawBitmap(src, dst, 1.f,
                   src == g_bmp ? D2D1_BITMAP_INTERPOLATION_MODE_NEAREST_NEIGHBOR
                                : D2D1_BITMAP_INTERPOLATION_MODE_LINEAR);
  if (src != g_bmp) src->Release();
  if (play && S.game == "deflex") DrawGuides(dst);   // (Deflex's deflectors only)
  if (g_pad_pointer && !play) {   // our crosshair at the pad's pointer (none in a level)
    const float x = dst.left + float(g_px) * scale, y = dst.top + float(g_py) * scale;
    const float r = 5 * scale, w = std::fmax(1.f, scale * 0.75f);
    for (int pass = 0; pass < 2; ++pass) {
      ID2D1SolidColorBrush* b = pass ? g_white : g_black;
      const float t = pass ? w : w + 2;
      g_rt->DrawLine(D2D1::Point2F(x - r, y), D2D1::Point2F(x - r * 0.35f, y), b, t);
      g_rt->DrawLine(D2D1::Point2F(x + r * 0.35f, y), D2D1::Point2F(x + r, y), b, t);
      g_rt->DrawLine(D2D1::Point2F(x, y - r), D2D1::Point2F(x, y - r * 0.35f), b, t);
      g_rt->DrawLine(D2D1::Point2F(x, y + r * 0.35f), D2D1::Point2F(x, y + r), b, t);
    }
  }
  if (g_rt->EndDraw() == D2DERR_RECREATE_TARGET) DropTarget();
}

void SetFullscreen(bool fs) {
  if (!g_hwnd) return;
  if (fs) {
    if (!g_fs) GetWindowRect(g_hwnd, &g_windowed_rect);
    MONITORINFO mi = {sizeof mi};
    GetMonitorInfoW(MonitorFromWindow(g_hwnd, MONITOR_DEFAULTTONEAREST), &mi);
    SetWindowLongW(g_hwnd, GWL_STYLE, WS_POPUP | WS_VISIBLE);
    SetWindowPos(g_hwnd, HWND_TOP, mi.rcMonitor.left, mi.rcMonitor.top, mi.rcMonitor.right - mi.rcMonitor.left,
                 mi.rcMonitor.bottom - mi.rcMonitor.top, SWP_FRAMECHANGED | SWP_SHOWWINDOW);
  } else {
    SetWindowLongW(g_hwnd, GWL_STYLE, WS_OVERLAPPEDWINDOW | WS_VISIBLE);
    const RECT& r = g_windowed_rect;
    SetWindowPos(g_hwnd, HWND_NOTOPMOST, r.left, r.top, r.right - r.left, r.bottom - r.top,
                 SWP_FRAMECHANGED | SWP_SHOWWINDOW);
  }
  g_fs = fs;
  InterlockedExchange(&g_reset_target, 1);
}

LRESULT CALLBACK WndProc(HWND h, UINT m, WPARAM w, LPARAM l) {
  switch (m) {
    case WM_CLOSE:
    case WM_DESTROY:
      Log("window closed after %ld frames", g_frames);
      ExitProcess(0);
    case WM_SIZE:
      InterlockedExchange(&g_reset_target, 1);
      return 0;
    case WM_ACTIVATE:
      // back in front (after the launcher's menu, say): its settings again; fullscreen only if the file's changed
      // (F11 here is the player's own choice until then)
      if (LOWORD(w) != WA_INACTIVE) {
        const int was = S.fullscreen;
        ApplyLive(ReadSettings());
        if (S.fullscreen != was && bool(S.fullscreen) != g_fs) SetFullscreen(S.fullscreen != 0);
        InterlockedExchange(&g_reset_target, 1);
      }
      break;
    case WM_ERASEBKGND:
      return 1;
    case WM_PAINT: {   // (the render thread draws every refresh)
      PAINTSTRUCT ps;
      BeginPaint(h, &ps);
      EndPaint(h, &ps);
      return 0;
    }
    case WM_SYSKEYDOWN:
      if (w == VK_RETURN) {
        SetFullscreen(!g_fs);
        return 0;
      }
      if (w == VK_F4) break;
      return 0;   // no menu-bar beep on Alt
    case WM_KEYDOWN:
      if (w == VK_F11) SetFullscreen(!g_fs);
      return 0;
    case WM_MOUSEMOVE: {
      static LPARAM last = -1;
      if (l != last) {
        last = l;
        const D2D1_RECT_F d = PictureRect();
        const double s = (d.bottom - d.top) / kH;
        g_px = std::fmin(std::fmax((short(LOWORD(l)) - d.left) / s, 0.0), kW - 0.5);
        g_py = std::fmin(std::fmax((short(HIWORD(l)) - d.top) / s, 0.0), kH - 0.5);
        g_pad_pointer = false;
        g_mouse_seen_ms = NowMs();
      }
      break;
    }
    case WM_APP + 1: {   // in / out of a level: the arrow again, if the mouse is over the picture
      POINT pt;
      RECT rc;
      GetCursorPos(&pt);
      ScreenToClient(h, &pt);
      GetClientRect(h, &rc);
      if (GetForegroundWindow() == h && PtInRect(&rc, pt)) SendMessageW(h, WM_SETCURSOR, WPARAM(h), MAKELPARAM(HTCLIENT, WM_MOUSEMOVE));
      return 0;
    }
    case WM_SETCURSOR:
      if (LOWORD(l) == HTCLIENT) {
        // the mouse's arrow: only for 2 s after the mouse moved; never in a level (Deflex) or while the pad points
        const bool show = !g_arrow_hidden && !g_in_play && !g_pad_pointer && NowMs() - g_mouse_seen_ms < 2000;
        SetCursor(show ? LoadCursor(nullptr, IDC_ARROW) : nullptr);
        return TRUE;
      }
      break;
  }
  return DefWindowProcW(h, m, w, l);
}

void PollPad();

// Draws every refresh (EndDraw waits for vsync); polls the pad first, so the crosshair is where it is now.
DWORD WINAPI RenderThread(void*) {
  for (;;) {
    const double t = NowMs();
    PollPad();
    Draw();
    if (NowMs() - t < 2) Sleep(4);   // (no wait for a refresh - minimised, or vsync off: don't spin)
  }
}

void OpenWindow() {
  if (g_hwnd) return;
  WNDCLASSW wc = {};
  wc.lpfnWndProc = WndProc;
  wc.hInstance = GetModuleHandleW(nullptr);
  wc.hIcon = LoadIconW(GetModuleHandleW(nullptr), MAKEINTRESOURCEW(1));
  wc.hCursor = LoadCursor(nullptr, IDC_ARROW);
  wc.lpszClassName = L"PcvmWindow";
  RegisterClassW(&wc);
  // windowed size: the largest whole multiple that fits 90% of the work area's height
  RECT wa;
  SystemParametersInfoW(SPI_GETWORKAREA, 0, &wa, 0);
  int k = std::max(1, int((wa.bottom - wa.top) * 0.9) / kH);
  RECT r = {0, 0, kW * k, kH * k};
  AdjustWindowRect(&r, WS_OVERLAPPEDWINDOW, FALSE);
  const int ww = r.right - r.left, wh = r.bottom - r.top;
  g_windowed_rect = {wa.left + (wa.right - wa.left - ww) / 2, wa.top + (wa.bottom - wa.top - wh) / 2, 0, 0};
  g_windowed_rect.right = g_windowed_rect.left + ww;
  g_windowed_rect.bottom = g_windowed_rect.top + wh;
  std::wstring title(g_title.begin(), g_title.end());
  g_hwnd = CreateWindowExW(0, wc.lpszClassName, title.c_str(), WS_OVERLAPPEDWINDOW, g_windowed_rect.left,
                           g_windowed_rect.top, ww, wh, nullptr, nullptr, wc.hInstance, nullptr);
  if (S.hidden) return;
  if (S.fullscreen) SetFullscreen(true);
  else ShowWindow(g_hwnd, SW_SHOW);
  SetForegroundWindow(g_hwnd);
  g_render = CreateThread(nullptr, 0, RenderThread, nullptr, 0, nullptr);
}

void Pump() {
  MSG msg;
  while (PeekMessageW(&msg, nullptr, 0, 0, PM_REMOVE)) {
    TranslateMessage(&msg);
    DispatchMessageW(&msg);
  }
}

// ---------------------------------------------------------------------------------------------------------------
// input: the keys the games read, from the keyboard (our window in front), the mouse, the pad and the test script

bool g_script_key[256];
bool g_pad_key[256];
double g_script_px = -1, g_script_py = -1;

typedef DWORD(WINAPI* XInputGetStateFn)(DWORD, XINPUT_STATE*);
XInputGetStateFn g_xinput;
SHORT(WINAPI* RealGetAsyncKeyState)(int);

struct ScriptEvent {
  long frame;
  std::string what;
  std::string a, b;
};
std::vector<ScriptEvent> g_script;
size_t g_script_at;

void LoadScript() {
  if (S.script.empty()) return;
  FILE* f = std::fopen(S.script.c_str(), "r");
  if (!f) {
    Log("script %s: not found", S.script.c_str());
    return;
  }
  char line[256];
  while (std::fgets(line, sizeof line, f)) {
    char w[64] = {}, a[64] = {}, b[64] = {};
    long fr;
    if (line[0] == '#' || std::sscanf(line, "%ld %63s %63s %63s", &fr, w, a, b) < 2) continue;
    g_script.push_back({fr, w, a, b});
  }
  std::fclose(f);
  Log("script: %d events", int(g_script.size()));
}

// "<frame> key <name> down|up", "<frame> tap <name>" (down 3 frames), "<frame> point <x> <y>" (game pixels)
void RunScript() {
  static std::vector<std::pair<long, int>> releases;
  for (auto it = releases.begin(); it != releases.end();)
    if (it->first <= g_frames) {
      g_script_key[it->second] = false;
      it = releases.erase(it);
    } else {
      ++it;
    }
  while (g_script_at < g_script.size() && g_script[g_script_at].frame <= g_frames) {
    const ScriptEvent& e = g_script[g_script_at++];
    if (e.what == "key") g_script_key[KeyByName(e.a)] = e.b != "up";
    else if (e.what == "tap") {
      g_script_key[KeyByName(e.a)] = true;
      releases.push_back({g_frames + 3, KeyByName(e.a)});
    } else if (e.what == "point") {
      g_script_px = std::atof(e.a.c_str());
      g_script_py = std::atof(e.b.c_str());
    } else if (e.what == "quit") {
      Log("script quit at frame %ld", g_frames);
      ExitProcess(0);
    }
  }
}

void PollPad() {
  static double last_ms = NowMs();
  const double now = NowMs();
  const double dt = std::fmin(now - last_ms, 100.0) / 1000.0;
  last_ms = now;
  bool keys[256] = {};
  // the pad: the first connected (an empty slot is slow to ask - those are tried again once a second)
  static int slot = -1;
  static double next_probe;
  XINPUT_STATE st;
  bool got = false;
  if (g_museum_port > 0) {   // THE MUSEUM: its pad (SDL's buttons and axes) as an XInput pad - while it's played
    std::memset(&st, 0, sizeof st);
    static const WORD kBits[15] = {XINPUT_GAMEPAD_A, XINPUT_GAMEPAD_B, XINPUT_GAMEPAD_X, XINPUT_GAMEPAD_Y,
                                   XINPUT_GAMEPAD_BACK, 0, XINPUT_GAMEPAD_START, 0, XINPUT_GAMEPAD_RIGHT_THUMB,
                                   XINPUT_GAMEPAD_LEFT_SHOULDER, XINPUT_GAMEPAD_RIGHT_SHOULDER, XINPUT_GAMEPAD_DPAD_UP,
                                   XINPUT_GAMEPAD_DPAD_DOWN, XINPUT_GAMEPAD_DPAD_LEFT, XINPUT_GAMEPAD_DPAD_RIGHT};
    if (g_tick.flags & 1) {
      for (int b = 0; b < 15; ++b)
        if (g_tick.buttons & (1u << b)) st.Gamepad.wButtons |= kBits[b];
      auto y = [](int16_t v) { return SHORT(v == -32768 ? 32767 : -v); };   // (SDL: down is +; XInput: up is +)
      st.Gamepad.sThumbLX = g_tick.axes[0], st.Gamepad.sThumbLY = y(g_tick.axes[1]);
      st.Gamepad.sThumbRX = g_tick.axes[2], st.Gamepad.sThumbRY = y(g_tick.axes[3]);
      st.Gamepad.bLeftTrigger = BYTE(g_tick.axes[4] / 128), st.Gamepad.bRightTrigger = BYTE(g_tick.axes[5] / 128);
      got = true;
    }
  } else {
  if (g_xinput && slot >= 0) got = g_xinput(DWORD(slot), &st) == ERROR_SUCCESS;
  if (g_xinput && !got && now >= next_probe) {
    next_probe = now + 1000;
    for (DWORD i = 0; i < 4 && !got; ++i)
      if (g_xinput(i, &st) == ERROR_SUCCESS) got = true, slot = int(i);
  }
  if (!got) slot = -1;
  // A PlayStation pad (XInput never sees one: src/pshid.h), when no XInput pad is in use.
  {
    pshid::Pad ps{};
    const XINPUT_GAMEPAD& x = st.Gamepad;
    const bool x_in_use = got && pshid::InUse({x.wButtons, x.bLeftTrigger, x.bRightTrigger, x.sThumbLX, x.sThumbLY,
                                               x.sThumbRX, x.sThumbRY});
    if (!x_in_use && pshid::Read(&ps) && (!got || pshid::InUse(ps))) {
      std::memset(&st, 0, sizeof(st));
      st.Gamepad.wButtons = ps.buttons;
      st.Gamepad.bLeftTrigger = ps.lt, st.Gamepad.bRightTrigger = ps.rt;
      st.Gamepad.sThumbLX = ps.lx, st.Gamepad.sThumbLY = ps.ly, st.Gamepad.sThumbRX = ps.rx, st.Gamepad.sThumbRY = ps.ry;
      got = true;
    }
  }
  }
  // (the pad is for the game in front)
  if (got && (S.hidden || GetForegroundWindow() == g_hwnd)) {
    const XINPUT_GAMEPAD& p = st.Gamepad;
    for (int i = 0; i < kNumPad; ++i) {
      const bool down = kPadButtons[i].bit ? (p.wButtons & kPadButtons[i].bit) != 0
                                           : (i == 13 ? p.bLeftTrigger : p.bRightTrigger) > 100;
      if (!down) continue;
      // a binding may name several keys: "space+lbutton"
      for (size_t at = 0; at <= S.pad[i].size();) {
        size_t e = S.pad[i].find('+', at);
        if (e == std::string::npos) e = S.pad[i].size();
        keys[KeyByName(S.pad[i].substr(at, e - at))] = true;
        at = e + 1;
      }
    }
    auto axis = [](SHORT v) { return std::fmax(-1.0, v / 32767.0); };
    const double lx = axis(p.sThumbLX), ly = -axis(p.sThumbLY);
    const double rx = axis(p.sThumbRX), ry = -axis(p.sThumbRY);
    // the pointer: the right stick always, the left too when stick = pointer (Deflex); speed rises with the push
    // (a fine touch just past the dead zone, across the screen in under a second at full push)
    // (Hover Bovver 2: the left stick points too on its menus - they're tap-only - and drives the mower in a level)
    const bool left_points = S.stick == "pointer" || (S.game == "hb2" && !g_in_play);
    for (int s = left_points ? 0 : 1; s < 2; ++s) {
      const double x = s ? rx : lx, y = s ? ry : ly;
      const double m = std::sqrt(x * x + y * y), dz = S.deadzone * 0.6;
      if (m <= dz) continue;
      const double t = std::fmin((m - dz) / (1 - dz), 1.0);
      const double speed = (40 + 260 * t * t) * S.pointer_speed;   // game pixels a second
      g_px = std::fmin(std::fmax(g_px + x / m * t * speed * dt, 0.0), kW - 0.5);
      g_py = std::fmin(std::fmax(g_py + y / m * t * speed * dt, 0.0), kH - 0.5);
      g_pad_pointer = true;
    }
    if (S.stick == "pointer") {   // the D-pad nudges the pointer: slow, for a precise spot
      const double nx = ((p.wButtons & XINPUT_GAMEPAD_DPAD_RIGHT) ? 1 : 0) - ((p.wButtons & XINPUT_GAMEPAD_DPAD_LEFT) ? 1 : 0);
      const double ny = ((p.wButtons & XINPUT_GAMEPAD_DPAD_DOWN) ? 1 : 0) - ((p.wButtons & XINPUT_GAMEPAD_DPAD_UP) ? 1 : 0);
      if (nx || ny) {
        g_px = std::fmin(std::fmax(g_px + nx * 50 * dt, 0.0), kW - 0.5);
        g_py = std::fmin(std::fmax(g_py + ny * 50 * dt, 0.0), kH - 0.5);
        g_pad_pointer = true;
      }
    } else if (!left_points) {
      if (lx < -S.deadzone) keys[VK_LEFT] = true;
      if (lx > S.deadzone) keys[VK_RIGHT] = true;
      if (ly < -S.deadzone) keys[VK_UP] = true;
      if (ly > S.deadzone) keys[VK_DOWN] = true;
    }
  }
  keys[0] = false;
  std::memcpy(g_pad_key, keys, sizeof keys);
}

SHORT WINAPI HookGetAsyncKeyState(int vk) {
  if (vk < 0 || vk > 255) return 0;
  bool down = g_script_key[vk] || g_pad_key[vk];
  if (!down && !S.hidden && GetForegroundWindow() == g_hwnd) {
    if (vk == VK_LBUTTON || vk == VK_RBUTTON) {
      // the mouse's buttons count over the picture only (a click on the border, or to bring the window forward,
      // places nothing) - and both mouse buttons follow the swap setting as GetAsyncKeyState does
      POINT pt;
      GetCursorPos(&pt);
      ScreenToClient(g_hwnd, &pt);
      const D2D1_RECT_F d = PictureRect();
      if (pt.x >= d.left && pt.x < d.right && pt.y >= d.top && pt.y < d.bottom)
        down = (RealGetAsyncKeyState(vk) & 0x8000) != 0;
    } else {
      down = (RealGetAsyncKeyState(vk) & 0x8000) != 0;
    }
  }
  return down ? SHORT(0x8000) : 0;
}

// the games: x = cursor - window left, y = cursor - window top - 26 (the 480x640 console's pixels) ...
BOOL WINAPI HookGetWindowRect(HWND h, RECT* r) {
  if (h == g_hwnd && r) {
    *r = {0, 0, kConW, kConH + kTitleBar};
    return TRUE;
  }
  return GetWindowRect(h, r);
}

// ... and scale by the client area: x * 240 / client width (the console's 480x640)
BOOL WINAPI HookGetClientRect(HWND h, RECT* r) {
  if (h == g_hwnd && r) {
    *r = {0, 0, kConW, kConH};
    return TRUE;
  }
  return GetClientRect(h, r);
}

BOOL WINAPI HookGetCursorPos(POINT* p) {
  if (!p) return FALSE;
  double x = g_px, y = g_py;
  if (g_script_px >= 0) x = g_script_px, y = g_script_py;
  p->x = LONG(x * kConW / kW);
  p->y = LONG(y * kConH / kH) + kTitleBar;
  return TRUE;
}

// the exe's own window (the Pocket PC template's, 240x320 at 0,0): made, never shown
HWND WINAPI HookCreateWindowExA(DWORD ex, LPCSTR cls, LPCSTR name, DWORD style, int x, int y, int w, int h, HWND parent,
                                HMENU menu, HINSTANCE inst, LPVOID param) {
  HWND r = CreateWindowExA(ex, cls, name, style & ~WS_VISIBLE, x, y, w, h, parent, menu, inst, param);
  if (!g_easyce) g_easyce = r;
  return r;
}

BOOL WINAPI HookShowWindow(HWND h, int cmd) {
  if (h == g_easyce || h == g_hwnd) return TRUE;
  return ShowWindow(h, cmd);
}

BOOL WINAPI HookUpdateWindow(HWND h) {
  if (h == g_easyce) return TRUE;
  return UpdateWindow(h);
}

BOOL WINAPI HookPlaySoundA(LPCSTR s, HMODULE m, DWORD f) {
  if (S.mute) return TRUE;
  return PlaySoundA(s, m, f);
}

BOOL WINAPI HookSndPlaySoundA(LPCSTR s, UINT f) {
  if (S.mute) return TRUE;
  return sndPlaySoundA(s, f);
}

// patch one import of the exe (by name)
void HookImport(HMODULE mod, const char* dll, const char* fn, void* to, void** orig = nullptr) {
  auto* base = reinterpret_cast<BYTE*>(mod);
  auto* dos = reinterpret_cast<IMAGE_DOS_HEADER*>(base);
  auto* nt = reinterpret_cast<IMAGE_NT_HEADERS*>(base + dos->e_lfanew);
  const auto& dir = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_IMPORT];
  if (!dir.VirtualAddress) return;
  for (auto* d = reinterpret_cast<IMAGE_IMPORT_DESCRIPTOR*>(base + dir.VirtualAddress); d->Name; ++d) {
    if (_stricmp(reinterpret_cast<char*>(base + d->Name), dll) != 0) continue;
    auto* names = reinterpret_cast<IMAGE_THUNK_DATA*>(base + (d->OriginalFirstThunk ? d->OriginalFirstThunk : d->FirstThunk));
    auto* iat = reinterpret_cast<IMAGE_THUNK_DATA*>(base + d->FirstThunk);
    for (; names->u1.AddressOfData; ++names, ++iat) {
      if (IMAGE_SNAP_BY_ORDINAL(names->u1.Ordinal)) continue;
      auto* ibn = reinterpret_cast<IMAGE_IMPORT_BY_NAME*>(base + names->u1.AddressOfData);
      if (std::strcmp(reinterpret_cast<char*>(ibn->Name), fn) != 0) continue;
      DWORD old;
      VirtualProtect(&iat->u1.Function, sizeof(void*), PAGE_READWRITE, &old);
      if (orig) *orig = reinterpret_cast<void*>(iat->u1.Function);
      iat->u1.Function = reinterpret_cast<ULONG_PTR>(to);
      VirtualProtect(&iat->u1.Function, sizeof(void*), old, &old);
      return;
    }
  }
  Log("hook: %s!%s not imported", dll, fn);
}

void Shot(const char* path) {
  FILE* f = std::fopen(path, "wb");
  if (!f) return;
  const int row = kW * 3, size = 54 + row * kH;
  BYTE h[54] = {'B', 'M'};
  *reinterpret_cast<int*>(h + 2) = size;
  *reinterpret_cast<int*>(h + 10) = 54;
  *reinterpret_cast<int*>(h + 14) = 40;
  *reinterpret_cast<int*>(h + 18) = kW;
  *reinterpret_cast<int*>(h + 22) = kH;
  *reinterpret_cast<short*>(h + 26) = 1;
  *reinterpret_cast<short*>(h + 28) = 24;
  std::fwrite(h, 1, 54, f);
  std::vector<BYTE> line(row);
  for (int y = kH - 1; y >= 0; --y) {
    for (int x = 0; x < kW; ++x) {
      const uint32_t c = g_frame[y * kW + x];
      line[x * 3] = BYTE(c), line[x * 3 + 1] = BYTE(c >> 8), line[x * 3 + 2] = BYTE(c >> 16);
    }
    std::fwrite(line.data(), 1, row, f);
  }
  std::fclose(f);
}

// Hover Bovver 2's lawn (a test probe; addresses from its code): the level ends when the grass count at 0x4358a4 is
// below 1; the map object at 0x43f3d8 = {tiles, ?, ?, stride}; a tile's low byte under 4 = uncut grass (30 x 36).
void ProbeLawn() {
  const int count = *reinterpret_cast<volatile int*>(0x4358a4);
  const uint32_t* tiles = *reinterpret_cast<uint32_t* const*>(0x43f3d8);
  const int stride = *reinterpret_cast<const int*>(0x43f3d8 + 0xc);
  const int level = *reinterpret_cast<volatile int*>(0x4408a0);
  if (!tiles || stride <= 0 || stride > 64) return;
  std::string where;
  int n = 0;
  for (int y = 0; y < 36; ++y)
    for (int x = 0; x < 30; ++x)
      if ((tiles[y * stride + x] & 0xFF) < 4) {
        ++n;
        if (n <= 40) where += " " + std::to_string(x) + "," + std::to_string(y) + "=" +
                              std::to_string(tiles[y * stride + x] & 0xFF);
      }
  Log("probe frame %ld level %d count %d grass %d timer %x anger %x state %x flags %x:%s", g_frames, level + 1, count, n,
      *reinterpret_cast<volatile int*>(0x43588c), *reinterpret_cast<volatile int*>(0x4407a8),
      *reinterpret_cast<volatile int*>(0x4408b8), *reinterpret_cast<volatile int*>(0x4408bc), where.c_str());
}

// THE MUSEUM: the game's sound at the museum's level (PlaySound's: this program's wave volume)
void MuseumVolume() {
  const int v = g_tick.volume;
  if (v == g_museum_volume) return;
  g_museum_volume = v;
  const DWORD w = DWORD(v * 257);
  waveOutSetVolume(nullptr, w | (w << 16));
}

// THE MUSEUM: the last picture (RGBA), our crosshair in it where the pad points outside a level (as Draw's).
void MuseumSend() {
  static uint32_t rgba[kW * kH];
  EnterCriticalSection(&g_cs);
  for (int i = 0; i < kW * kH; ++i) {
    const uint32_t c = g_frame[i];   // BGRA in a word: 0xAARRGGBB -> R, G, B, A in memory
    rgba[i] = 0xFF000000u | ((c & 0xFF) << 16) | (c & 0xFF00) | ((c >> 16) & 0xFF);
  }
  const bool play = g_have_frame && InPlay();
  LeaveCriticalSection(&g_cs);
  g_in_play = play;
  if (g_pad_pointer && !play) {
    const int x = int(g_px), y = int(g_py);
    auto dot = [&](int px, int py, uint32_t c) { if (px >= 0 && px < kW && py >= 0 && py < kH) rgba[py * kW + px] = c; };
    for (int d = 2; d <= 5; ++d)
      for (int o = -1; o <= 1; ++o) {
        const uint32_t c = o ? 0xFF000000u : 0xFFFFFFFFu;
        dot(x - d, y + o, c), dot(x + d, y + o, c), dot(x + o, y - d, c), dot(x + o, y + d, c);
      }
  }
  exhibit::SendFrame(rgba, kW, kH, kW * 4, 0);
}

void EveryFrame() {
  ++g_frames;
  if (S.probe && S.game == "hb2" && g_frames % S.probe == 0) ProbeLawn();
  if (S.probe_mow && S.game == "hb2" && g_frames == S.probe_mow) {
    uint32_t* tiles = *reinterpret_cast<uint32_t* const*>(0x43f3d8);
    const int stride = *reinterpret_cast<const int*>(0x43f3d8 + 0xc);
    int left = 0;
    for (int y = 0; y < 36; ++y)
      for (int x = 0; x < 30; ++x)
        if ((tiles[y * stride + x] & 0xFF) < 4) {
          if (left < S.probe_leave && x % 7 == 3) ++left;
          else tiles[y * stride + x] = 0xff11;
        }
    *reinterpret_cast<volatile int*>(0x4358a4) = S.probe_count < 0 ? left : S.probe_count;
    Log("probe: lawn mown, count set to %d", S.probe_count);
  }
  Pump();
  RunScript();
  if (g_museum_port > 0) {   // THE MUSEUM: its next frame (and pad), the game's picture to it
    if (!exhibit::WaitTick(&g_tick)) ExitProcess(0);   // (the museum is gone)
    MuseumVolume();
  }
  if (!g_render) PollPad();   // (hidden: no render thread - the pad from here)
  if (g_museum_port > 0) MuseumSend();
  // tests: pictures and the end
  for (size_t at = 0; at < S.shots.size();) {
    size_t e = S.shots.find(',', at);
    if (e == std::string::npos) e = S.shots.size();
    const std::string one = S.shots.substr(at, e - at);
    at = e + 1;
    const size_t c = one.find(':');
    if (c != std::string::npos && std::atol(one.c_str()) == g_frames) Shot(one.substr(c + 1).c_str());
  }
  if (S.quit && g_frames >= S.quit) {
    Log("quit at frame %ld (%.1f s)", g_frames, NowMs() / 1000);
    ExitProcess(0);
  }
  static double last = 0;
  static long last_frames = 0;
  const double now = NowMs();
  if (now - last >= 10000) {
    Log("%ld frames, %.2f a second", g_frames, (g_frames - last_frames) * 1000.0 / (now - last));
    last = now, last_frames = g_frames;
  }
}

// ---------------------------------------------------------------------------------------------------------------
// OpenPTC objects

struct Format { int bits = 0, r = 0, g = 0, b = 0, a = 0; };
struct Area { int l = 0, t = 0, r = 0, b = 0; };
struct Palette { uint32_t c[256] = {}; };
struct Mode { bool valid = false; int w = 0, h = 0; Format f; };
struct Surface {
  int w = 0, h = 0;
  Format f;
  std::vector<uint8_t> px;
  bool console = false;
};

// the surface's 16-bit 565 picture -> g_frame (BGRA)
void TakeFrame(const Surface& s) {
  if (s.w != kW || s.h != kH || s.f.bits != 16) {
    static bool said;
    if (!said) Log("copy of a %dx%d %d-bit surface: not shown", s.w, s.h, s.f.bits), said = true;
    return;
  }
  const uint16_t* p = reinterpret_cast<const uint16_t*>(s.px.data());
  EnterCriticalSection(&g_cs);
  for (int i = 0; i < kW * kH; ++i) {
    const uint32_t v = p[i];
    const uint32_t r = (v >> 11) & 31, g = (v >> 5) & 63, b = v & 31;
    g_frame[i] = 0xFF000000u | ((r << 3 | r >> 2) << 16) | ((g << 2 | g >> 4) << 8) | (b << 3 | b >> 2);
  }
  g_have_frame = true;
  LeaveCriticalSection(&g_cs);
}

Surface g_console_surface;   // the console as a surface (lock / copy onto it)

}  // namespace

// ---------------------------------------------------------------------------------------------------------------
// the C API (stdcall, as OpenPTC 1.0's ptc.dll; the games' C++ wrapper calls these)

#define H(T, x) (reinterpret_cast<T*>(x))
typedef void* PTC;

PTC_API void __stdcall ptc_use_exceptions() {}

PTC_API PTC __stdcall ptc_format_create() { return new Format; }
PTC_API PTC __stdcall ptc_format_create_indexed(int bits) { auto* f = new Format; f->bits = bits; return f; }
PTC_API PTC __stdcall ptc_format_create_direct(int bits, int r, int g, int b, int a) {
  auto* f = new Format;
  *f = {bits, r, g, b, a};
  return f;
}
PTC_API void __stdcall ptc_format_destroy(PTC f) { delete H(Format, f); }
PTC_API void __stdcall ptc_format_assign(PTC f, PTC from) { *H(Format, f) = *H(Format, from); }
PTC_API int __stdcall ptc_format_bits(PTC f) { return H(Format, f)->bits; }
PTC_API int __stdcall ptc_format_bytes(PTC f) { return H(Format, f)->bits / 8; }
PTC_API int __stdcall ptc_format_r(PTC f) { return H(Format, f)->r; }
PTC_API int __stdcall ptc_format_g(PTC f) { return H(Format, f)->g; }
PTC_API int __stdcall ptc_format_b(PTC f) { return H(Format, f)->b; }
PTC_API int __stdcall ptc_format_a(PTC f) { return H(Format, f)->a; }
PTC_API int __stdcall ptc_format_direct(PTC f) { return H(Format, f)->bits > 8; }
PTC_API int __stdcall ptc_format_indexed(PTC f) { return H(Format, f)->bits == 8; }
PTC_API int __stdcall ptc_format_equals(PTC a, PTC b) {
  const Format &x = *H(Format, a), &y = *H(Format, b);
  return x.bits == y.bits && x.r == y.r && x.g == y.g && x.b == y.b && x.a == y.a;
}

PTC_API PTC __stdcall ptc_area_create(int l, int t, int r, int b) { return new Area{l, t, r, b}; }
PTC_API void __stdcall ptc_area_destroy(PTC a) { delete H(Area, a); }
PTC_API void __stdcall ptc_area_assign(PTC a, PTC from) { *H(Area, a) = *H(Area, from); }
PTC_API int __stdcall ptc_area_left(PTC a) { return H(Area, a)->l; }
PTC_API int __stdcall ptc_area_top(PTC a) { return H(Area, a)->t; }
PTC_API int __stdcall ptc_area_right(PTC a) { return H(Area, a)->r; }
PTC_API int __stdcall ptc_area_bottom(PTC a) { return H(Area, a)->b; }
PTC_API int __stdcall ptc_area_width(PTC a) { return H(Area, a)->r - H(Area, a)->l; }
PTC_API int __stdcall ptc_area_height(PTC a) { return H(Area, a)->b - H(Area, a)->t; }

PTC_API PTC __stdcall ptc_palette_create() { return new Palette; }
PTC_API void __stdcall ptc_palette_destroy(PTC p) { delete H(Palette, p); }
PTC_API void __stdcall ptc_palette_assign(PTC p, PTC from) { *H(Palette, p) = *H(Palette, from); }

PTC_API PTC __stdcall ptc_mode_create_invalid() { return new Mode; }
PTC_API void __stdcall ptc_mode_destroy(PTC m) { delete H(Mode, m); }
PTC_API void __stdcall ptc_mode_assign(PTC m, PTC from) { *H(Mode, m) = *H(Mode, from); }
PTC_API int __stdcall ptc_mode_valid(PTC m) { return H(Mode, m)->valid; }

PTC_API PTC __stdcall ptc_surface_create(int w, int h, PTC format) {
  auto* s = new Surface;
  s->w = w, s->h = h, s->f = *H(Format, format);
  s->px.assign(size_t(w) * h * std::max(1, s->f.bits / 8), 0);
  return s;
}
PTC_API void __stdcall ptc_surface_destroy(PTC s) { delete H(Surface, s); }
PTC_API void* __stdcall ptc_surface_lock(PTC s) { return H(Surface, s)->px.data(); }
PTC_API void __stdcall ptc_surface_unlock(PTC) {}
PTC_API int __stdcall ptc_surface_width(PTC s) { return H(Surface, s)->w; }
PTC_API int __stdcall ptc_surface_height(PTC s) { return H(Surface, s)->h; }
PTC_API int __stdcall ptc_surface_pitch(PTC s) { return H(Surface, s)->w * std::max(1, H(Surface, s)->f.bits / 8); }
PTC_API PTC __stdcall ptc_surface_format(PTC s) { return &H(Surface, s)->f; }
// the copy to the console: the picture (the original stretched 240x320 to the 480x640 console; ours is drawn later)
PTC_API void __stdcall ptc_surface_copy(PTC s, PTC to) {
  Surface* src = H(Surface, s);
  if (to == &g_console_surface || reinterpret_cast<Surface*>(to)->console) TakeFrame(*src);
  else if (to) *H(Surface, to) = *src;
}

PTC_API PTC __stdcall ptc_console_create() {
  g_console_surface.console = true;
  return &g_console_surface;
}
PTC_API void __stdcall ptc_console_destroy(PTC) {}
PTC_API int __stdcall ptc_console_option(PTC, const char* opt) {
  Log("console option \"%s\"", opt ? opt : "");
  return 1;
}
void OpenConsole(const char* title, int w, int h, PTC format) {
  if (title && *title) g_title = title;
  if (S.game == "deflex") g_title = "Deflex";
  if (S.game == "hb2") g_title = "Hover Bovver 2: Grand Theft Flymo";
  g_console_surface.w = w, g_console_surface.h = h;
  if (format) g_console_surface.f = *H(Format, format);
  if (g_console_surface.f.bits == 0) g_console_surface.f = {16, 0xF800, 0x7E0, 0x1F, 0};
  g_console_surface.px.assign(size_t(w) * h * 2, 0);
  Log("console open %dx%d %d-bit \"%s\"", w, h, g_console_surface.f.bits, title ? title : "");
  if (g_museum_port > 0 && !exhibit::On()) {   // THE MUSEUM: it is our display (none came: leave)
    if (!exhibit::Open(g_museum_port)) ExitProcess(0);
    Log("the museum: port %d", g_museum_port);
  }
  OpenWindow();
}
PTC_API void __stdcall ptc_console_open(PTC, const char* title, int) { OpenConsole(title, kConW, kConH, nullptr); }
PTC_API void __stdcall ptc_console_open_format(PTC, const char* title, PTC f, int) { OpenConsole(title, kConW, kConH, f); }
PTC_API void __stdcall ptc_console_open_resolution(PTC, const char* title, int w, int h, PTC f, int) { OpenConsole(title, w, h, f); }
PTC_API void __stdcall ptc_console_open_mode(PTC, const char* title, PTC, int) { OpenConsole(title, kConW, kConH, nullptr); }
PTC_API void __stdcall ptc_console_open_window(PTC, const char* title, int) { OpenConsole(title, kConW, kConH, nullptr); }
PTC_API void __stdcall ptc_console_open_window_format(PTC, const char* title, PTC f, int) { OpenConsole(title, kConW, kConH, f); }
PTC_API void __stdcall ptc_console_open_window_resolution(PTC, const char* title, int w, int h, PTC f, int) { OpenConsole(title, w, h, f); }
PTC_API void __stdcall ptc_console_open_window_mode(PTC, const char* title, PTC, int) { OpenConsole(title, kConW, kConH, nullptr); }
PTC_API void __stdcall ptc_console_close(PTC) {}
PTC_API void __stdcall ptc_console_flush(PTC) {}
PTC_API void __stdcall ptc_console_finish(PTC) {}
PTC_API void __stdcall ptc_console_update(PTC) { EveryFrame(); }
PTC_API void __stdcall ptc_console_update_area(PTC, PTC) { EveryFrame(); }
PTC_API int __stdcall ptc_console_key(PTC) { return 0; }
PTC_API void __stdcall ptc_console_read(PTC, PTC) {}
PTC_API HWND __stdcall ptc_console_window(PTC) { return g_hwnd; }
PTC_API int __stdcall ptc_console_width(PTC) { return g_console_surface.w; }
PTC_API int __stdcall ptc_console_height(PTC) { return g_console_surface.h; }
PTC_API int __stdcall ptc_console_pitch(PTC) { return g_console_surface.w * 2; }
PTC_API int __stdcall ptc_console_pages(PTC) { return 2; }
PTC_API PTC __stdcall ptc_console_format(PTC) { return &g_console_surface.f; }
PTC_API const char* __stdcall ptc_console_name(PTC) { return "pcvm"; }
PTC_API const char* __stdcall ptc_console_title(PTC) { return g_title.c_str(); }
PTC_API const char* __stdcall ptc_console_information(PTC) { return "pcvm: Llamasoft Museum's OpenPTC"; }
PTC_API void* __stdcall ptc_console_lock(PTC) { return g_console_surface.px.data(); }
PTC_API void __stdcall ptc_console_unlock(PTC) {}

// the rest: stubs (tools/gen_ptc_def.py)
#define PTC_STUB0(n) PTC_API int __stdcall n() { return 0; }
#define PTC_STUB1(n) PTC_API int __stdcall n(int) { return 0; }
#define PTC_STUB2(n) PTC_API int __stdcall n(int, int) { return 0; }
#define PTC_STUB3(n) PTC_API int __stdcall n(int, int, int) { return 0; }
#define PTC_STUB4(n) PTC_API int __stdcall n(int, int, int, int) { return 0; }
#define PTC_STUB5(n) PTC_API int __stdcall n(int, int, int, int, int) { return 0; }
#define PTC_STUB6(n) PTC_API int __stdcall n(int, int, int, int, int, int) { return 0; }
#define PTC_STUB7(n) PTC_API int __stdcall n(int, int, int, int, int, int, int) { return 0; }
#define PTC_STUB8(n) PTC_API int __stdcall n(int, int, int, int, int, int, int, int) { return 0; }
#define PTC_STUB9(n) PTC_API int __stdcall n(int, int, int, int, int, int, int, int, int) { return 0; }
#define PTC_STUB10(n) PTC_API int __stdcall n(int, int, int, int, int, int, int, int, int, int) { return 0; }
#define PTC_STUB13(n) PTC_API int __stdcall n(int, int, int, int, int, int, int, int, int, int, int, int, int) { return 0; }
#include "ptc_stubs.inc"

BOOL WINAPI DllMain(HINSTANCE, DWORD why, LPVOID) {
  if (why != DLL_PROCESS_ATTACH) return TRUE;
  if (std::strstr(GetCommandLineA(), "--exhibit=")) {   // THE MUSEUM starts the exe from its own folder
    wchar_t dir[MAX_PATH] = {};
    GetModuleFileNameW(nullptr, dir, MAX_PATH);
    if (wchar_t* e = std::wcsrchr(dir, L'\\')) *e = 0, SetCurrentDirectoryW(dir);
  }
  g_log = std::fopen("pcvm.log", "w");
  InitializeCriticalSection(&g_cs);
  Load();
  Log("pcvm: game %s%s%s", S.game.c_str(), S.fast ? ", fast clock" : "", S.hidden ? ", hidden" : "");
  QueryPerformanceFrequency(&g_qpf);
  QueryPerformanceCounter(&g_qpc0);
  g_tick0 = S.tick0 ? S.tick0 : GetTickCount();
  timeBeginPeriod(1);
  g_timer = CreateWaitableTimerExW(nullptr, nullptr, 0x00000002 /* CREATE_WAITABLE_TIMER_HIGH_RESOLUTION */,
                                   TIMER_ALL_ACCESS);
  if (!g_timer) g_timer = CreateWaitableTimerW(nullptr, FALSE, nullptr);
  // DPI aware: our window's pixels are the screen's
  if (auto* u = GetModuleHandleW(L"user32.dll"))
    if (auto f = reinterpret_cast<BOOL(WINAPI*)(HANDLE)>(GetProcAddress(u, "SetProcessDpiAwarenessContext")))
      f(reinterpret_cast<HANDLE>(-4) /* PER_MONITOR_AWARE_V2 */);
  for (const char* x : {"xinput1_4.dll", "xinput1_3.dll", "xinput9_1_0.dll"})
    if (HMODULE m = LoadLibraryA(x)) {
      g_xinput = reinterpret_cast<XInputGetStateFn>(GetProcAddress(m, "XInputGetState"));
      if (g_xinput) break;
    }
  RealGetAsyncKeyState = GetAsyncKeyState;
  HMODULE exe = GetModuleHandleW(nullptr);
  HookImport(exe, "USER32.dll", "GetAsyncKeyState", reinterpret_cast<void*>(HookGetAsyncKeyState));
  HookImport(exe, "USER32.dll", "GetCursorPos", reinterpret_cast<void*>(HookGetCursorPos));
  HookImport(exe, "USER32.dll", "GetWindowRect", reinterpret_cast<void*>(HookGetWindowRect));
  HookImport(exe, "USER32.dll", "GetClientRect", reinterpret_cast<void*>(HookGetClientRect));
  HookImport(exe, "USER32.dll", "CreateWindowExA", reinterpret_cast<void*>(HookCreateWindowExA));
  HookImport(exe, "USER32.dll", "ShowWindow", reinterpret_cast<void*>(HookShowWindow));
  HookImport(exe, "USER32.dll", "UpdateWindow", reinterpret_cast<void*>(HookUpdateWindow));
  HookImport(exe, "KERNEL32.dll", "GetTickCount", reinterpret_cast<void*>(HookGetTickCount));
  HookImport(exe, "WINMM.dll", "PlaySoundA", reinterpret_cast<void*>(HookPlaySoundA));
  HookImport(exe, "WINMM.dll", "sndPlaySoundA", reinterpret_cast<void*>(HookSndPlaySoundA));
  LoadScript();
  return TRUE;
}
