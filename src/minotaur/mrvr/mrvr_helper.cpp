// mrvr_helper.cpp - Minotaur Rescue VR (Llamasoft, PC beta 1.01, May 2014: Oculus-Minorescue.exe, 32-bit, D3D9)
// made for flat screens and a pad (owner 2026-12-14). Built as d3d9.dll (tools/minotaur/build_mrvr.bat ->
// build\mrvr\d3d9.dll), put beside the game's exe: it loads the system's d3d9.dll and forwards Direct3DCreate9 to it,
// and on load patches the game in memory (the exe on disk is never changed):
//   - the field of view: the game's D3DXMatrixPerspectiveFovLH / RH imports (d3dx9_43) replaced, the angle ours;
//   - the pad: the game keeps a PS Vita pad block (engine + 0x368: sticks as floats from +2, buttons at +0x146) that
//     the PC build never fills; the ship's control mode 3 (the Vita's stick: heading from the stick's vector, auto
//     fire) reads it. We fill it from XInput and choose mode 3.
// Findings: NOTES.md "Minotaur Rescue VR". Log: mrvr_helper.log beside the exe.
// THE MUSEUM (2026-12-16, the holodeck: src/museum/takeover_stand.gd): with MRVR_EXHIBIT=port in the environment
// the game is an exhibit - its picture goes down the museum's link (src/exhibit.h's FRAM, read off the back buffer
// at each Present; its "state" one byte: 1 in play), the pad is the museum's (TICK; real pads are not read), its
// window is MRVR_VIEW=width,height big and off the screen, the mouse is left alone, and the game closes when the
// museum goes. The link's volume byte is FMOD's master volume (the museum fades the sound with the picture).
#define WIN32_LEAN_AND_MEAN
#include <winsock2.h>
#include <ws2tcpip.h>
#include <windows.h>
#include <d3d9.h>
#include <mmsystem.h>

#include <atomic>
#include <thread>
#include <vector>

#include <cmath>
#include <cstdarg>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>

#include "../../pshid.h"   // (a PlayStation pad: XInput never sees one)
#include "../../exhibit_front.h"   // (THE MUSEUM keeps the keyboard: the game's windows never take it)

namespace {

// ---- log ----
FILE* g_log = nullptr;
void Log(const char* fmt, ...) {
  if (!g_log) {
    wchar_t path[MAX_PATH];
    GetModuleFileNameW(nullptr, path, MAX_PATH);
    std::wstring p(path);
    p = p.substr(0, p.find_last_of(L"\\/") + 1) + L"mrvr_helper.log";
    g_log = _wfopen(p.c_str(), L"w");
    if (!g_log) return;
  }
  va_list a;
  va_start(a, fmt);
  vfprintf(g_log, fmt, a);
  va_end(a);
  fflush(g_log);
}

// ---- the real d3d9 ----
HMODULE g_real = nullptr;
HMODULE Real() {
  if (!g_real) {
    wchar_t sys[MAX_PATH];
    GetSystemDirectoryW(sys, MAX_PATH);   // (a 32-bit process: SysWOW64)
    g_real = LoadLibraryW((std::wstring(sys) + L"\\d3d9.dll").c_str());
    if (!g_real) Log("real d3d9.dll not loaded (error %lu)\n", GetLastError());
  }
  return g_real;
}

// ---- patching ----
void Poke(void* at, const void* bytes, size_t n) {
  DWORD old = 0;
  VirtualProtect(at, n, PAGE_EXECUTE_READWRITE, &old);
  std::memcpy(at, bytes, n);
  VirtualProtect(at, n, old, &old);
  FlushInstructionCache(GetCurrentProcess(), at, n);
}

bool HookImport(const char* dll, const char* name, void* hook, void** real) {
  auto* base = reinterpret_cast<uint8_t*>(GetModuleHandleW(nullptr));
  auto* dos = reinterpret_cast<IMAGE_DOS_HEADER*>(base);
  auto* nt = reinterpret_cast<IMAGE_NT_HEADERS*>(base + dos->e_lfanew);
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
      return true;
    }
  }
  Log("%s!%s: import not found\n", dll, name);
  return false;
}

// The exe we know (its build: the imports' and code's addresses below are this one's)
bool KnownExe() {
  auto* base = reinterpret_cast<uint8_t*>(GetModuleHandleW(nullptr));
  auto* nt = reinterpret_cast<IMAGE_NT_HEADERS*>(base + reinterpret_cast<IMAGE_DOS_HEADER*>(base)->e_lfanew);
  return nt->FileHeader.Machine == IMAGE_FILE_MACHINE_I386 &&
         nt->OptionalHeader.AddressOfEntryPoint == 0x2da6c && nt->OptionalHeader.SizeOfImage == 0x4e000;
}

// The game is built to move (ASLR): its addresses below are as in the file (base 0x400000), moved by Va().
uintptr_t Va(uintptr_t file_va) { return reinterpret_cast<uintptr_t>(GetModuleHandleW(nullptr)) + (file_va - 0x400000); }

template <class T> T& At(void* p, size_t off) { return *reinterpret_cast<T*>(static_cast<uint8_t*>(p) + off); }

// ---- settings (mrvr_helper.txt beside the exe: key=value lines; the launcher writes it) ----
float g_fov_deg = 80;     // the flat view's vertical angle in play (the owner's, 2026-12-14: as the game's menus)
float g_turn = 0.2f;      // how far the heading eases toward the stick each frame (iOS: eased, not instant)
float g_dead = 0.2f;      // the stick's dead zone
bool g_flat = true;       // start in the flat view (the game starts in the Rift's two eyes; P switches)
float g_shot = 4.0f;      // the shots' trail size, times the game's (made for the Rift's view: thin on a flat screen)
float g_speed = 0.5f;     // the ship's top speed, times ours (ours: 60% of the game's - owner: "reduce the top speed
                          // by around 40% and then have a slider"; 0.5 the owner's choice)
bool g_invert = false;    // the stick's up / down the other way round when it moves the view (the game's menus)
bool g_crosshair = false; // the cursor's cross in play (off: owner)
float g_volume = 1.0f;    // the launcher's master volume: FMOD's master channel group (ApplyVolume)
void ApplyVolume(bool say = true);

std::wstring SettingsPath() {
  wchar_t path[MAX_PATH];
  GetModuleFileNameW(nullptr, path, MAX_PATH);
  std::wstring p(path);
  return p.substr(0, p.find_last_of(L"\\/") + 1) + L"mrvr_helper.txt";
}

// Read at the start, and again whenever the file changes (our menu over the game writes it when it closes).
void LoadSettings() {
  FILE* f = _wfopen(SettingsPath().c_str(), L"r");
  if (!f) return;
  char line[256];
  while (fgets(line, sizeof line, f)) {
    float v = 0;
    if (sscanf(line, "fov=%f", &v) == 1 && v >= 30 && v <= 110) g_fov_deg = v;
    else if (sscanf(line, "turn=%f", &v) == 1 && v > 0 && v <= 1) g_turn = v;
    else if (sscanf(line, "dead=%f", &v) == 1 && v >= 0 && v < 0.9f) g_dead = v;
    else if (sscanf(line, "shot=%f", &v) == 1 && v >= 1 && v <= 6) g_shot = v;
    else if (sscanf(line, "speed=%f", &v) == 1 && v >= 0.2f && v <= 2) g_speed = v;
    else if (sscanf(line, "invert=%f", &v) == 1) g_invert = v != 0;
    else if (sscanf(line, "crosshair=%f", &v) == 1) g_crosshair = v != 0;
    else if (sscanf(line, "volume=%f", &v) == 1 && v >= 0 && v <= 1.5f) g_volume = v;
    else if (!strncmp(line, "view=rift", 9)) g_flat = false;
  }
  fclose(f);
  Log("settings: fov %.0f turn %.2f dead %.2f shot %.1f speed %.2f invert %d crosshair %d volume %.2f\n", g_fov_deg,
      g_turn, g_dead, g_shot, g_speed, g_invert, g_crosshair, g_volume);
  ApplyVolume();
}

void ReloadSettingsIfChanged() {
  static FILETIME last{};
  WIN32_FILE_ATTRIBUTE_DATA a{};
  if (!GetFileAttributesExW(SettingsPath().c_str(), GetFileExInfoStandard, &a)) return;
  if (CompareFileTime(&a.ftLastWriteTime, &last) == 0) return;
  const bool first = last.dwLowDateTime == 0 && last.dwHighDateTime == 0;
  last = a.ftLastWriteTime;
  if (!first) LoadSettings();
}

// ---- the field of view ----
// The flat view (P) builds its camera with PerspectiveFovRH at 80 degrees vertical (1.3963): in play ours instead,
// eased in and out over half a second (g_fov_cur, set each frame by the cursor's update). The Rift view's 125.9
// degrees (its lenses) and the 45-degree LH ones are left alone.
using FovFn = void*(WINAPI*)(void*, float, float, float, float);
FovFn g_fov_lh = nullptr, g_fov_rh = nullptr;
float g_fov_cur = 80;
float g_roll = 0;   // the camera's roll (right stick; owner 2026-12-14): turned into the flat camera's projection
void* WINAPI FovLH(void* out, float fovy, float aspect, float zn, float zf) { return g_fov_lh(out, fovy, aspect, zn, zf); }
float g_aspect = 0;   // the borderless window's shape (0: the game's own)
void* WINAPI FovRH(void* out, float fovy, float aspect, float zn, float zf) {
  if (std::fabs(fovy - 1.3963f) > 0.001f) return g_fov_rh(out, fovy, aspect, zn, zf);
  void* r = g_fov_rh(out, g_fov_cur * 0.0174533f, g_aspect > 0 ? g_aspect : aspect, zn, zf);
  if (g_roll != 0) {   // roll about the view's axis: rows 0 / 1 of (roll * projection), the matrix row-major
    float* m = static_cast<float*>(out);
    const float c = std::cos(g_roll), sn = std::sin(g_roll);
    for (int k = 0; k < 4; ++k) {
      const float a = m[k], b = m[4 + k];
      m[k] = c * a + sn * b;
      m[4 + k] = -sn * a + c * b;
    }
  }
  return r;
}

// ---- the camera's eye (D3DXMatrixLookAtRH: the flat view's camera) ----
// The game moves the eye a little with the view (a head on a neck): the camera aims from it.
struct V3 { float x, y, z; };
using LookFn = void*(WINAPI*)(void*, const V3*, const V3*, const V3*);
LookFn g_look_rh = nullptr;
V3 g_eye{};
void* WINAPI LookRH(void* out, const V3* eye, const V3* at, const V3* up) {
  g_eye = *eye;
  return g_look_rh(out, eye, at, up);
}

// ---- the museum's link (MRVR_EXHIBIT) ----
int g_exhibit_port = 0;
int g_view_w = 1280, g_view_h = 720;
SOCKET g_sock = INVALID_SOCKET;
std::atomic<bool> g_linked{false};
std::atomic<uint32_t> g_link_buttons{0};
std::atomic<int> g_link_volume{255};
std::atomic<float> g_link_hz{60};   // the museum's screen: the pace the game is held to (as its own screen's would)
std::atomic<bool> g_link_playing{false};
int16_t g_link_axes[6] = {};
uint32_t g_link_seq = 0;
HWND g_exhibit_wnd = nullptr;

void LinkLoop() {
  WSADATA wsa;
  WSAStartup(MAKEWORD(2, 2), &wsa);
  SOCKET listener = socket(AF_INET, SOCK_STREAM, IPPROTO_TCP);
  sockaddr_in addr{};
  addr.sin_family = AF_INET;
  addr.sin_port = htons(static_cast<u_short>(g_exhibit_port));
  inet_pton(AF_INET, "127.0.0.1", &addr.sin_addr);
  if (bind(listener, reinterpret_cast<sockaddr*>(&addr), sizeof addr) != 0 || listen(listener, 1) != 0) {
    Log("link: port %d is taken\n", g_exhibit_port);
    return;
  }
  Log("link: waiting for the museum on port %d\n", g_exhibit_port);
  SOCKET s = accept(listener, nullptr, nullptr);
  if (s == INVALID_SOCKET) return;
  int one = 1, big = 16 << 20;
  setsockopt(s, IPPROTO_TCP, TCP_NODELAY, reinterpret_cast<const char*>(&one), sizeof one);
  setsockopt(s, SOL_SOCKET, SO_SNDBUF, reinterpret_cast<const char*>(&big), sizeof big);
  g_sock = s;
  g_linked = true;
  Log("link: the museum is here\n");
  std::vector<uint8_t> pending;
  uint8_t chunk[4096];
  for (;;) {
    const int n = recv(s, reinterpret_cast<char*>(chunk), sizeof chunk, 0);
    if (n <= 0) break;
    pending.insert(pending.end(), chunk, chunk + n);
    size_t at = 0;
    while (pending.size() - at >= 4) {
      const uint8_t* p = pending.data() + at;
      const size_t size = memcmp(p, "TICK", 4) == 0 ? 32 : memcmp(p, "VIEW", 4) == 0 ? 56 : 0;
      if (size == 0) { at = pending.size(); break; }
      if (pending.size() - at < size) break;
      if (size == 32) {
        uint32_t b;
        memcpy(&g_link_seq, p + 4, 4);
        float hz;
        memcpy(&hz, p + 8, 4);
        if (hz >= 30 && hz <= 480) g_link_hz = hz;
        memcpy(&b, p + 12, 4);
        memcpy(g_link_axes, p + 16, 12);
        g_link_buttons = b;
        g_link_playing = (p[28] & 1) != 0;
        g_link_volume = p[30];
      }
      at += size;
    }
    pending.erase(pending.begin(), pending.begin() + at);
  }
  g_linked = false;
  Log("link: the museum has gone - closing the game\n");
  exhibit_front::GiveBack();
  if (g_exhibit_wnd) PostMessageW(g_exhibit_wnd, WM_CLOSE, 0, 0);
  Sleep(1500);
  exhibit_front::GiveBack();
  TerminateProcess(GetCurrentProcess(), 0);
}

void LinkSend(const void* data, size_t bytes) {
  const char* p = static_cast<const char*>(data);
  while (bytes > 0 && g_linked) {
    const int n = send(g_sock, p, static_cast<int>(bytes), 0);
    if (n <= 0) return;
    p += n;
    bytes -= n;
  }
}

// ---- the pad (XInput) ----
struct XPad { DWORD packet; WORD buttons; BYTE lt, rt; SHORT lx, ly, rx, ry; };
using XGetFn = DWORD(WINAPI*)(DWORD, XPad*);
XGetFn g_xget = nullptr;
bool g_have_pad = false;
float g_lx = 0, g_ly = 0, g_rx = 0, g_ry = 0;   // -1..1, up positive
float g_lt = 0, g_rt = 0;                       // the triggers, 0..1 (LT the brake, RT the boost)
WORD g_buttons = 0;
float g_test_x = 0, g_test_y = 0, g_test_rx = 0;
bool g_test = false;
int g_frame = 0;

void ReadPad() {
  if (g_test) {   // MRVR_TEST=x,y: a held stick (0,0: a slow circle) for scripted runs
    g_have_pad = true;
    float t = (g_frame / 120) % 4 * 1.5708f;
    g_lx = (g_test_x || g_test_y) ? g_test_x : std::cos(t);
    g_ly = (g_test_x || g_test_y) ? g_test_y : std::sin(t);
    if (g_test_x == 9) {   // (9: up for 4 s - over a pole - then right)
      const bool up = g_frame % 1200 < 240 + 900;
      g_lx = up && g_frame < 1700 ? 0.f : 1.f;
      g_ly = up && g_frame < 1700 ? 1.f : 0.f;
    }
    g_rx = g_frame % 600 < 60 ? g_test_rx : 0;   // (a roll for one second in ten)
    g_ry = g_test_rx == 7 ? (g_frame % 600 < 120 ? 1.f : g_frame % 600 < 360 ? -1.f : 0.f) : 0;   // (7: zoom in, out)
    if (g_test_rx == 7) g_rx = 0;
    return;
  }
  if (g_exhibit_port) {   // the museum's pad (SDL's button bits and axes), and no other
    const uint32_t b = g_linked && g_link_playing ? g_link_buttons.load() : 0;
    int16_t a[6] = {};
    if (g_linked && g_link_playing) memcpy(a, g_link_axes, sizeof a);
    g_have_pad = g_linked;
    g_lx = a[0] / 32767.f; g_ly = -a[1] / 32767.f;
    g_rx = a[2] / 32767.f; g_ry = -a[3] / 32767.f;
    g_lt = a[4] > 0 ? a[4] / 32767.f : 0; g_rt = a[5] > 0 ? a[5] / 32767.f : 0;
    static const WORD to_xinput[15] = {0x1000, 0x2000, 0x4000, 0x8000, 0x0020, 0, 0x0010, 0x0040, 0x0080, 0x0100, 0x0200,
                                       0x0001, 0x0002, 0x0004, 0x0008};
    g_buttons = 0;
    for (int i = 0; i < 15; ++i)
      if (b & (1u << i)) g_buttons |= to_xinput[i];
    static int volume_was = -1;   // the link's volume: the master volume (the museum fades the sound in and out)
    const int v = g_link_volume;
    if (g_linked && v != volume_was) {
      volume_was = v;
      g_volume = v / 255.f;
      ApplyVolume(false);
    }
    return;
  }
  if (!g_xget) {
    HMODULE x = LoadLibraryW(L"xinput1_4.dll");
    if (!x) x = LoadLibraryW(L"xinput9_1_0.dll");
    if (x) g_xget = reinterpret_cast<XGetFn>(GetProcAddress(x, "XInputGetState"));
  }
  g_have_pad = false;
  g_buttons = 0;
  g_lt = g_rt = 0;
  bool in_use = false;
  for (DWORD i = 0; g_xget && i < 4; ++i) {
    XPad st{};
    if (g_xget(i, &st) != 0) continue;
    g_have_pad = true;
    g_lx = st.lx / 32767.f; g_ly = st.ly / 32767.f;
    g_rx = st.rx / 32767.f; g_ry = st.ry / 32767.f;
    g_buttons = st.buttons;
    g_lt = st.lt / 255.f; g_rt = st.rt / 255.f;
    in_use = std::fabs(g_lx) > 0.3f || std::fabs(g_ly) > 0.3f || st.buttons;
    if (in_use) break;   // the first pad in use
  }
  // A PlayStation pad (XInput never sees one: src/pshid.h), when no XInput pad is in use.
  pshid::Pad ps{};
  if (!in_use && pshid::Read(&ps) && (!g_have_pad || pshid::InUse(ps))) {
    static bool said = false;
    if (!said) said = true, Log("PlayStation pad (HID)\n");
    g_have_pad = true;
    g_lx = ps.lx / 32767.f; g_ly = ps.ly / 32767.f;
    g_rx = ps.rx / 32767.f; g_ry = ps.ry / 32767.f;
    g_buttons = ps.buttons;
    g_lt = ps.lt / 255.f; g_rt = ps.rt / 255.f;
  }
}

// The pad takes over once it is used (a pad left plugged in does not stop the mouse's gaze play).
bool g_pad_used = false;
void NotePadUse() {
  if (g_have_pad && (g_test || std::fabs(g_lx) > 0.5f || std::fabs(g_ly) > 0.5f || std::fabs(g_rx) > 0.5f ||
                     std::fabs(g_ry) > 0.5f || g_buttons)) {
    if (!g_pad_used) Log("pad in use\n");
    g_pad_used = true;
  }
}

float Wrap(float a) {
  while (a > 3.14159265f) a -= 6.2831853f;
  while (a < -3.14159265f) a += 6.2831853f;
  return a;
}

// ---- the sphere and the camera ----
// Things are placed at x2 / y2 = their x plus the world's spin (engine + 0xd67), y (ship + 0x111 / 0x119 for the ship;
// 0x4122b0, 0x412740). In the stick mode the ship's update turns the spin against its sideways speed (0x40e921):
// the ship stays put and the world turns under it. Seen from the middle of the sphere it is at
//   Seen(x2, y2) = (cos y2 sin x2, -sin y2, -cos y2 cos x2)
// (where the game's cursor puts the middle of the view: x = pi - yaw, y = -pitch). The camera is the game's yaw / pitch: forward f = (cos P sin Y, sin P, cos P cos Y), the screen's right
// R = (-cos Y, 0, sin Y) and up U = (-sin P sin Y, cos P, -sin P cos Y) (the mouse: right lowers Y, up raises P).
// Our roll r turns the screen: its right is c R - s U, its up s R + c U (c / s of r).
struct Vec { float x, y, z; };
Vec Add(Vec a, Vec b, float k = 1) { return {a.x + b.x * k, a.y + b.y * k, a.z + b.z * k}; }
float Dot(Vec a, Vec b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
Vec Unit(Vec a) {
  const float n = std::sqrt(Dot(a, a));
  return n > 1e-6f ? Vec{a.x / n, a.y / n, a.z / n} : Vec{0, 0, -1};
}
Vec Seen(float x, float y) { return {std::cos(y) * std::sin(x), -std::sin(y), -std::cos(y) * std::cos(x)}; }
Vec CamRight(float Y) { return {-std::cos(Y), 0, std::sin(Y)}; }
Vec CamUp(float Y, float P) { return {-std::sin(P) * std::sin(Y), std::cos(P), -std::sin(P) * std::cos(Y)}; }

// ---- the ship ----
// The game's ship has four control modes (ship + 0x193d), chosen per level from engine + 0xd6b: 0 / 1 the PC's gaze
// (the ship chases the cursor), 2 rotate and thrust, 3 the PS Vita's stick (heading = the stick's direction, auto fire).
// The stick is the Vita pad block (engine + 0x368): floats at +2 / +6. With a pad we choose mode 3 and feed it an
// eased heading (as iOS turns: toward the stick, the short way round) and a thrust from how far the stick is pushed
// (its constant 0.1 at 0x43158c, loaded at 0x40f06f, pointed at g_thrust).
using ThisFn = void(__thiscall*)(void*);
ThisFn g_ship_update = nullptr, g_cursor_update = nullptr;
float g_thrust = 0.1f;
float g_heading = 0;
bool g_heading_set = false;
bool g_stick_held = false;          // the left stick out of its dead zone
float g_manual_roll = 0;            // all the right stick's rolling so far
float g_held_manual = 0;            // ... when the left stick was pushed
float g_top_speed = 0;              // the game's own top speed (ship + 0x198d: 0.02), read from the first ship
int g_ship_frame = -100;
void* g_ship = nullptr;
constexpr int kGraceFrames = 120;   // the invincible moment after a life (2 s at 60)
int g_grace_until = 0;

// The ship's state (+0xfb): 0 flying, 1 dying, 2 coming back in after a life (at the view's middle, from depth 0 out to
// its shell), 3 game over (owner 2026-12-14: "stuck ... we can't select an option" - the game over screen's options are
// picked by looking, so it is not play: the stick moves the view again).
int ShipState() { return g_ship ? At<int>(g_ship, 0xfb) : -1; }
bool InPlay() { return g_ship && g_frame - g_ship_frame <= 2 && ShipState() != 3; }
bool PadPlay() { return g_pad_used && InPlay(); }

void __fastcall ShipUpdate(void* ship, void*) {
  void* engine = At<void*>(ship, 0xf7);
  g_ship = ship;
  g_ship_frame = g_frame;
  if (g_pad_used && engine && At<void*>(engine, 0x368)) {
    void* pad = At<void*>(engine, 0x368);
    At<int>(engine, 0xd6b) = 3;
    At<int>(ship, 0x193d) = 3;
    if (g_top_speed == 0 && At<float>(ship, 0x198d) > 0) {
      g_top_speed = At<float>(ship, 0x198d);
      Log("top speed %.4f\n", g_top_speed);
    }
    // The top speed (ship + 0x198d: the game holds the ship's speed to it, scaling it down when over), from the menu's
    // slider, and the triggers (owner 2026-12-14: "the original game had no real speed limit, so you sometimes need a
    // boost or the ability to hold in place"): LT brakes, analog - a full pull holds the ship still, the stick still
    // turning it (its heading is the stick's, not its motion's); RT boosts up to 40% more, on a curve (t^2). Braking
    // takes speed off over about 1/3 s rather than at once (the cap only falls a step below the speed each frame).
    if (g_top_speed > 0) {
      const float lt = g_lt < 0.05f ? 0.f : (g_lt - 0.05f) / 0.95f, rt = g_rt < 0.05f ? 0.f : (g_rt - 0.05f) / 0.95f;
      const float base = g_top_speed * 0.6f * g_speed;
      const float target = base * (1 - lt) * (1 + 0.4f * rt * rt);
      const float v = static_cast<float>(std::sqrt(At<double>(ship, 0x1c) * At<double>(ship, 0x1c) +
                                                   At<double>(ship, 0x24) * At<double>(ship, 0x24)));
      At<float>(ship, 0x198d) = target >= v ? target : std::fmax(target, v - base * 0.15f);
    }
    float m = std::sqrt(g_lx * g_lx + g_ly * g_ly);
    if (m > 1) m = 1;
    if (m > g_dead) {
      // The stick on the screen -> a direction on the sphere -> the game's x / y there. The roll the player gives
      // the camera (right stick) after the stick was pushed is left out until it is let go (owner: the camera apart
      // from the ship - rolling it never turns the ship; "reset the relative left stick directions when the player
      // lets go of the stick", as the old Resident Evil games' cameras). (The camera's own turning as it follows -
      // its counter-roll near the poles - is kept in: that keeps the stick's directions fixed on the sphere.)
      if (!g_stick_held) {
        g_stick_held = true;
        g_held_manual = g_manual_roll;
      }
      const float roll = g_roll - (g_manual_roll - g_held_manual);
      const float Y = *reinterpret_cast<float*>(Va(0x444050)), P = *reinterpret_cast<float*>(Va(0x443ffc));
      const Vec R = CamRight(Y), U = CamUp(Y, P);
      const float c = std::cos(roll), sn = std::sin(roll);
      const Vec sr = Add({R.x * c, R.y * c, R.z * c}, U, -sn), su = Add({R.x * sn, R.y * sn, R.z * sn}, U, c);
      const Vec w = Add({sr.x * g_lx, sr.y * g_lx, sr.z * g_lx}, su, g_ly);
      // Where the ship is drawn: (x2, y2) = ship + 0x111 / 0x119 (its x plus the world's spin), at
      // p = r (sin x2 cos y2, sin y2, cos x2 cos y2) (0x4122b0). Moving x spins the world under the ship instead
      // (the Vita's stick mode): the same direction relative to it. So the stick goes into x2's and y2's directions.
      const float x = static_cast<float>(At<double>(ship, 0x111)), y = static_cast<float>(At<double>(ship, 0x119));
      // (Seen's derivatives: x2's direction (cos x2, 0, sin x2), times cos y2 - its sign flips past a pole; y2's
      // (-sin y2 sin x2, -cos y2, sin y2 cos x2))
      const float ex = Dot(w, {std::cos(x), 0, std::sin(x)}) * (std::cos(y) < 0 ? -1.f : 1.f);
      const float ey = Dot(w, {-std::sin(y) * std::sin(x), -std::cos(y), std::sin(y) * std::cos(x)});
      float want = std::atan2(ey, ex);
      if (!g_heading_set) { g_heading = want; g_heading_set = true; }
      g_heading = Wrap(g_heading + Wrap(want - g_heading) * g_turn);
      // analog thrust, curved (owner 2026-12-14: "a mid-push give much less thrust"): 10% at the dead zone's edge,
      // full at a full push, about 30% at half (was a straight 25% - 100%: 60% at half)
      float t = (m - g_dead) / (1 - g_dead);
      g_thrust = 0.1f * (0.1f + 0.9f * std::pow(t, 2.2f));
      At<float>(pad, 2) = std::cos(g_heading);
      At<float>(pad, 6) = std::sin(g_heading);
    } else {
      g_stick_held = false;
      At<float>(pad, 2) = 0;
      At<float>(pad, 6) = 0;
    }
    // Shots go from the ship toward the cursor (engine + 0x39c / 0x3a0, from ship + 0x111 / + 0xc: the fire at
    // 0x40dea0): the gaze aimed them. Here they go where the ship points, as on iOS (the right stick rolls the
    // camera). The cursor's update sets them again each frame.
    // (only while flying or coming back: at game over its options read the gaze from these same fields - writing the
    // aim there left "RETURN" unpickable; owner 2026-12-14)
    const float aim = g_heading;
    const int st = At<int>(ship, 0xfb);
    if (g_heading_set && (st == 0 || st == 2)) {
      At<float>(engine, 0x39c) = static_cast<float>(At<double>(ship, 0x111) + std::cos(aim) * 0.5);
      At<float>(engine, 0x3a0) = static_cast<float>(At<double>(ship, 0xc) + std::sin(aim) * 0.5);
    }
  }
  if (g_test && (g_frame % 30) == 0 && engine) {
    Log("spin %.3f x2 %.3f y2 %.3f fov %.1f\n", At<float>(engine, 0xd67), At<double>(ship, 0x111), At<double>(ship, 0x119), g_fov_cur);
    Log("f %d ship state %d mode %d x %.3f y %.3f ang %.3f v %.4f %.4f | yaw %.3f pitch %.3f | stick %.2f %.2f thrust %.3f lim %.3f %.3f | p %.3f %.3f %.3f | view %.3f %.3f %.3f\n",
        g_frame, At<int>(ship, 0xfb), At<int>(ship, 0x193d), At<double>(ship, 4), At<double>(ship, 0xc),
        At<double>(ship, 0x5c), At<double>(ship, 0x1c), At<double>(ship, 0x24),
        *reinterpret_cast<float*>(Va(0x444050)), *reinterpret_cast<float*>(Va(0x443ffc)), g_lx, g_ly, g_thrust, At<float>(ship, 0x1965), At<float>(ship, 0x1969),
        At<double>(ship, 0xd3), At<double>(ship, 0xdb), At<double>(ship, 0xe3),
        At<float>(engine, 0x36c), At<float>(engine, 0x370), At<float>(engine, 0x374));
  }
  g_ship_update(ship);
  // a moment of invincibility on coming back (owner 2026-12-14: "I died a couple of times while coming back to
  // life"): 2 s from flying again (state 2 -> 0), hits ignored and the ship blinking
  static int last_state = -1;
  const int st = At<int>(ship, 0xfb);
  if (last_state == 2 && st == 0) g_grace_until = g_frame + kGraceFrames;
  last_state = st;

}

// The cursor's update runs every frame, menus and play: the pad is read here. The view's turn and tilt are globals
// (0x444050 yaw, 0x443ffc pitch, what the mouse moves: the cursor sits at x = pi - yaw, y = -pitch). In play the view
// follows the ship; in the menus the sticks move it as the mouse would (look at an option, then at OK).
// ---- sound (owner 2026-12-14: "sound cuts out for a moment ... it gets to where I can't hear much of anything").
// The game starts FMOD with 32 channels (push 0x20 at 0x410764 -> 0x408440 -> System::init) but keeps its own table of
// up to 64 playing sounds (the object at [0x443bc0]: +0 count, +0xc per-sound counts - at most 6 of each, +0x10c the
// channels, +0x30c their sound ids), freed by FMOD's END callback (0x4088f0 -> 0x4083e0). Past 32, FMOD steals a
// playing channel; a stolen or dead channel the table never hears of keeps its slot and its sound's count, so effects
// fall silent one by one. FMOD now gets 256 channels (no stealing under the game's own 64), and once a second any slot
// whose channel no longer plays is freed through the game's own release.
using FmodInitFn = int(__stdcall*)(void*, int, unsigned, void*);
FmodInitFn g_fmod_init = nullptr;
void* g_fmod_sys = nullptr;   // (FMOD Ex: the C++ System is the C API's FMOD_SYSTEM)
// The master volume: FMOD's master channel group (every sound the game plays goes through it; the game's own levels
// per channel untouched).
void ApplyVolume(bool say) {
  HMODULE f = GetModuleHandleW(L"fmod.dll");
  if (!f || !g_fmod_sys) return;
  using GetMasterFn = int(__stdcall*)(void*, void**);
  using SetVolumeFn = int(__stdcall*)(void*, float);
  auto get = reinterpret_cast<GetMasterFn>(GetProcAddress(f, "FMOD_System_GetMasterChannelGroup"));
  auto set = reinterpret_cast<SetVolumeFn>(GetProcAddress(f, "FMOD_ChannelGroup_SetVolume"));
  void* group = nullptr;
  if (get && set && get(g_fmod_sys, &group) == 0 && group) {
    const int r = set(group, g_volume);
    if (say) Log("master volume %.2f (FMOD %d)\n", g_volume, r);
  }
}
int __stdcall FmodInit(void* sys, int channels, unsigned flags, void* extra) {
  Log("FMOD init: %d channels -> 256\n", channels);
  // (and real voices: past FMOD's software voices - 64 by default - the quietest playing sounds go virtual, silent)
  if (HMODULE f = GetModuleHandleW(L"fmod.dll")) {
    using SoftFn = int(__stdcall*)(void*, int);
    if (auto soft = reinterpret_cast<SoftFn>(GetProcAddress(f, "FMOD_System_SetSoftwareChannels")))
      Log("software voices 128: result %d\n", soft(sys, 128));
  }
  const int r = g_fmod_init(sys, channels < 256 ? 256 : channels, flags, extra);
  g_fmod_sys = sys;
  ApplyVolume();
  return r;
}
using IsPlayingFn = int(__stdcall*)(void*, int*);
IsPlayingFn g_is_playing = nullptr;
void SweepSounds() {
  if (!g_is_playing) {
    HMODULE f = GetModuleHandleW(L"fmod.dll");
    if (!f) return;
    g_is_playing = reinterpret_cast<IsPlayingFn>(GetProcAddress(f, "FMOD_Channel_IsPlaying"));
    if (!g_is_playing) return;
  }
  auto* mgr = *reinterpret_cast<uint8_t**>(Va(0x443bc0));
  if (!mgr) return;
  using ReleaseFn = void(__thiscall*)(void*, void*);
  const auto release = reinterpret_cast<ReleaseFn>(Va(0x4083e0));
  static int freed = 0;
  for (int i = 0; i < 64; ++i) {
    void* ch = At<void*>(mgr, 0x10c + 4 * i);
    if (!ch) continue;
    int playing = 0;
    if (g_is_playing(ch, &playing) != 0 || !playing) {
      if (freed++ < 20) Log("sound slot %d freed (sound %d)\n", i, At<int>(mgr, 0x30c + 4 * i));
      release(mgr, ch);
    }
  }
}

void __fastcall CursorUpdate(void* cursor, void*) {
  ++g_frame;
  ReadPad();
  NotePadUse();
  if (g_frame == 1 && g_flat) *reinterpret_cast<uint8_t*>(Va(0x443f9f)) = 0;   // the flat view: as P (1 = the Rift's)
  // the right stick's up / down zooms (owner 2026-12-14): the field of view in play, 30-100 degrees (R3: back to the
  // setting's); up zooms in (the invert setting turns it round)
  static float zoom = 0, zoom_saved = 0;
  static bool zoom_loaded = false;
  static int zoom_changed = -1;
  const std::wstring zoom_path = SettingsPath().substr(0, SettingsPath().size() - 4) + L"_zoom.txt";
  if (!zoom_loaded) {   // (the zoom kept between games: mrvr_helper_zoom.txt beside the exe; R3 forgets it)
    zoom_loaded = true;
    if (FILE* f = _wfopen(zoom_path.c_str(), L"r")) {
      if (fscanf(f, "zoom=%f", &zoom) != 1) zoom = 0;
      fclose(f);
      zoom_saved = zoom;
      Log("zoom %.1f (kept)\n", zoom);
    }
  }
  if (PadPlay() && std::fabs(g_ry) > g_dead) {
    const float d = (g_ry - (g_ry > 0 ? g_dead : -g_dead)) / (1 - g_dead);
    zoom += (g_invert ? d : -d) * 0.6f;
  }
  if (PadPlay() && (g_buttons & 0x0080)) zoom = 0;   // XINPUT_GAMEPAD_RIGHT_THUMB
  zoom = std::fmax(30.f - g_fov_deg, std::fmin(100.f - g_fov_deg, zoom));
  if (zoom != zoom_saved) {
    if (zoom_changed < 0) zoom_changed = g_frame;
    if (g_frame - zoom_changed > 60 && !g_test) {   // (a second after it settles)
      if (FILE* f = _wfopen(zoom_path.c_str(), L"w")) {
        fprintf(f, "zoom=%.1f\n", zoom);
        fclose(f);
      }
      zoom_saved = zoom;
      zoom_changed = -1;
    }
  } else {
    zoom_changed = -1;
  }
  g_fov_cur += ((InPlay() ? g_fov_deg + zoom : 80.f) - g_fov_cur) * 0.08f;
  if (g_frame % 30 == 0) ReloadSettingsIfChanged();   // (Back: the launcher's menu over the game; it writes the file)
  float& yaw = *reinterpret_cast<float*>(Va(0x444050));
  float& pitch = *reinterpret_cast<float*>(Va(0x443ffc));
  // In play the camera looks at the ship on a light spring (owner: "1:1, with a small amount of bounce on turns"),
  // anywhere on the sphere: its direction is followed in 3D and turned back into the game's yaw / pitch, the one of
  // the two (Y, P) / (Y + pi, pi - P) nearer the last, so it goes over the poles without a jump. Near a pole the yaw
  // swings fast as the ship passes; the camera is counter-rolled by that swing (sin P times it), so the picture
  // doesn't spin with it and the stick's directions stay put on the sphere.
  static Vec cam{0, 0, -1}, cam_v{0, 0, 0};
  static bool cam_on = false;
  // (followed while flying and while coming back in - not only flying: the view stood still as the ship came back at
  // its middle, then swung across the field to it; owner 2026-12-14: "lost control of the ship and we rotated")
  if (PadPlay() && (ShipState() == 0 || ShipState() == 2)) {
    // the ship where it is drawn: x2 / y2 (its x plus the world's spin) at its height r (ship + 0x121), from the
    // camera's eye (the game moves the eye a little with the view, a head on a neck: the last LookAt's)
    const float r = static_cast<float>(At<double>(g_ship, 0x121));
    const Vec want = Unit(Add(Seen(static_cast<float>(At<double>(g_ship, 0x111)), static_cast<float>(At<double>(g_ship, 0x119))),
                              {g_eye.x, g_eye.y, g_eye.z}, -1.f / (r > 0.1f ? r : 1.f)));
    if (!cam_on) {
      cam = {std::cos(pitch) * std::sin(yaw), std::sin(pitch), std::cos(pitch) * std::cos(yaw)};
      cam_v = {0, 0, 0};
      cam_on = true;
    }
    cam_v = Add(cam_v, Add(want, cam, -1), 0.3f);
    cam_v = {cam_v.x * 0.6f, cam_v.y * 0.6f, cam_v.z * 0.6f};
    cam = Unit(Add(cam, cam_v));
    const float P0 = std::asin(std::fmax(-1.f, std::fmin(1.f, cam.y))), Y0 = std::atan2(cam.x, cam.z);
    const float P1 = Wrap(3.14159265f - P0), Y1 = Wrap(Y0 + 3.14159265f);
    const bool alt = std::fabs(Wrap(Y1 - yaw)) + std::fabs(Wrap(P1 - pitch)) < std::fabs(Wrap(Y0 - yaw)) + std::fabs(Wrap(P0 - pitch));
    const float Y = alt ? Y1 : Y0, P = alt ? P1 : P0;
    g_roll = Wrap(g_roll - std::sin(P) * Wrap(Y - yaw));
    yaw = Y;
    pitch = P;
    // the right stick rolls the camera (R3: level again)
    if (std::fabs(g_rx) > g_dead) {
      const float d = (g_rx - (g_rx > 0 ? g_dead : -g_dead)) / (1 - g_dead) * 0.05f;
      g_roll = Wrap(g_roll + d);
      g_manual_roll += d;
    }
    if (g_buttons & 0x0080) {   // XINPUT_GAMEPAD_RIGHT_THUMB
      g_manual_roll -= g_roll;
      g_roll = 0;
    }
  } else {
    cam_on = false;
    g_roll *= 0.9f;   // (level again outside play: the menus are laid out upright)
    if (std::fabs(g_roll) < 0.001f) g_roll = 0;
  }
  if (!PadPlay() && g_pad_used && !g_test) {
    float sx = std::fabs(g_lx) > g_dead ? g_lx : 0;
    float sy = std::fabs(g_ly) > g_dead ? g_ly : 0;
    // (owner 2026-12-14: "super twitchy" - 40% slower than the 0.03 it was)
    yaw -= sx * 0.018f;   // (not wrapped here: see below)
    pitch += (g_invert ? -sy : sy) * 0.018f;
  }
  if (!PadPlay()) {   // (the mouse's limits, outside play; in play the view goes wherever the ship does)
    if (pitch > 1.5393f) pitch = 1.5393f;
    if (pitch < -1.5393f) pitch = -1.5393f;
  }
  g_cursor_update(cursor);
  if (g_frame % 60 == 0) SweepSounds();
  // Off play the menus compare the cursor's x (+4, from the yaw) with their items' x unwrapped: after play's camera
  // had taken the yaw round the sphere, the cursor sat a whole turn away (x 6.15 for items at -0.55..0.55) and
  // nothing could be picked (owner 2026-12-14, the high score letters). Keep it within a half turn of 0.
  // The cursor's x is -pi - yaw (it moves AGAINST the yaw): a whole turn ADDED to the yaw takes one off it. (Owner
  // 2026-12-15: stuck at game over again, the view pulling left by itself - the first version had the sign the wrong
  // way round, so each frame pushed the cursor a turn further out: the yaw ran away, -85000 and falling 750 a second.)
  // All the whole turns at once, from the yaw as it is (a runaway yaw comes back in one frame).
  if (!PadPlay()) {
    const double cx = At<double>(cursor, 4);
    if (std::fabs(cx) > 3.14159265) {
      const double turns = std::floor(cx / 6.283185307179586 + 0.5);
      yaw = static_cast<float>(static_cast<double>(yaw) + turns * 6.283185307179586);
    }
  }
}

// ---- the shots ----
// Things with trails (ship, rocks, shots) are drawn by 0x412920: a point sprite per trail position, sized from
// 24 (the float at 0x432ee0, loaded at 0x41296d) down to nothing. The load is pointed at g_trail_size, which is 24
// except while a shot (basicShot's vtable slot 2) draws.
using DrawFn = void(__thiscall*)(void*, void*);
DrawFn g_shot_draw = nullptr;

// ---- stray rocks (owner 2026-12-14: "all asteroids and minos are gone but the level has not ended ... movement is
// fighting something"). A rock (astRock, vtable 0x43249c, update slot 1 = 0x416b80) comes in from depth 9 (+0x14, a
// double) to its settled depth (+0x1941, a float: 6.9-7.2 x 0.15, about 1.05 - the ship's shell), then flies with
// depth speed (+0x2c, a double) 0: its update turns x / y at the edges and never touches depth. Found in the owner's
// stuck level: two rocks flying (+0xfb = 1) with depth speeds 0.012 / 0.006, at depths 370 / 204 and going out -
// unseen, unshootable, and still counted, so the level never ended. A flying rock with a depth speed or off its depth
// is put back (and logged: what gave it the speed is not yet known).
using HitFn = void(__thiscall*)(void*, void*);
HitFn g_ship_hit = nullptr;
void __fastcall ShipHit(void* ship, void*, void* other) {   // (astShip slot 9, 0x40e1f0: a collision kills it)
  if (g_frame < g_grace_until && At<int>(ship, 0xfb) == 0) return;
  g_ship_hit(ship, other);
}
DrawFn g_ship_draw = nullptr;
void __fastcall ShipDraw(void* ship, void*, void* list) {   // (slot 2: blinks while invincible)
  if (g_frame < g_grace_until && (g_frame / 5) % 2) return;
  g_ship_draw(ship, list);
}

ThisFn g_rock_update = nullptr;
void __fastcall RockUpdate(void* rock, void*) {
  if (At<int>(rock, 0xfb) == 1) {
    double& z = At<double>(rock, 0x14);
    double& vz = At<double>(rock, 0x2c);
    float& home = At<float>(rock, 0x1941);
    // Owner 2026-12-15, stuck again: two small pieces flying out (depths 227 / 370, speeds 0.013 / 0.021) with a
    // settled depth of 0.014 - a freed SHOT's value at that offset (the fire routine writes 0.014 there): the pieces'
    // fields are never set, they keep what the heap left. So a settled depth off the shell is not trusted: the shell's
    // (7 x 0.15, the middle of the game's 6.9-7.2 x 0.15). The saved depth speed (+0x195d, put back when a rock is
    // hit) is cleared too.
    const bool bad_home = !(home > 0.5f && home < 2.f);
    // (rocks sit a few hundredths either side of it in play - a split's pieces keep their parent's: left alone)
    if (bad_home || vz != 0 || std::fabs(z - home) > 0.5) {
      static int logged = 0;
      if (logged++ < 20)
        Log("stray rock put back: depth %.3f speed %.5f home %.4f -> %.3f\n", z, vz, home, bad_home ? 1.05f : home);
      if (bad_home) home = 1.05f;
      if (vz != 0 || std::fabs(z - home) > 0.5) z = home;
      vz = 0;
      At<double>(rock, 0x195d) = 0;
    }
  }
  g_rock_update(rock);
}
float g_trail_size = 24.0f;
// THE SHOTS' SIZE GOES WITH THE PICTURE'S (owner 2026-12-27: in the museum "our player bullets are too thick ... 2-3x
// too big"). A trail's size is in pixels whatever the picture's size, and shot = 4 was chosen on the owner's screen,
// 2160 lines; the museum's picture is 1080 at most (room8.gd MRVR_VIEW) - the same pixels on half the lines, twice as
// thick. So: the setting times the picture's lines / 2160 (set where the device's size is: Borderless, ExhibitWindow).
float g_shot_lines = 1.0f;
// The saucer's collision radius (owner 2026-12-15: "make the saucer hit radius larger, changing the game's rule").
// The game gives saucers 0.015 (the enemy bullets' size; ship, shots and the smallest rocks 0.045 / 0.03): with the
// pad's aim a shot had to pass within 3 degrees of its middle, and flying through it killed neither. The radius is
// used only by the collision test (0x412000: 3D distance < (r1 + r2) x scale), never for drawing.
float g_saucer_radius = 0.045f;

void __fastcall ShotDraw(void* shot, void*, void* list) {
  g_trail_size = 24.0f * g_shot * g_shot_lines;
  g_shot_draw(shot, list);
  g_trail_size = 24.0f;
}

// ---- the crosshair ----
// pcursor's draw (vtable slot 3): skipped in play unless asked for (the game's menus keep it: it is what picks).
using CursorDrawFn = void(__thiscall*)(void*, void*);
CursorDrawFn g_cursor_draw = nullptr;
void __fastcall CursorDraw(void* cursor, void*, void* list) {
  if (InPlay() && !g_crosshair) return;
  g_cursor_draw(cursor, list);
}

// The game's windows never take the keyboard (owner 2026-12-16: "its window takes focus and I need to click the
// museum"): src/exhibit_front.h (was: the front given back for the game's first minute, 50 ms after it went).

BOOL WINAPI NoSetCursorPos(int, int) { return TRUE; }
int WINAPI NoShowCursor(BOOL) { return 0; }
HWND WINAPI NoSetCapture(HWND) { return nullptr; }

void Install() {
  if (const char* t = getenv("MRVR_TEST")) { g_test = true; sscanf(t, "%f,%f,%f", &g_test_x, &g_test_y, &g_test_rx); }
  if (!KnownExe()) { Log("not the Minotaur Rescue VR 1.01 exe: nothing patched\n"); return; }
  LoadSettings();
  if (const char* e = getenv("MRVR_EXHIBIT")) {
    g_exhibit_port = atoi(e);
    if (const char* v = getenv("MRVR_VIEW")) {
      int w = 0, h = 0;
      if (sscanf(v, "%d,%d", &w, &h) == 2 && w >= 320 && h >= 200 && w <= 8192 && h <= 8192) g_view_w = w, g_view_h = h;
    }
    if (g_exhibit_port > 0) {
      // the mouse is the museum's: the game neither moves, hides nor takes it
      static void* real[3];
      HookImport("USER32.dll", "SetCursorPos", reinterpret_cast<void*>(&NoSetCursorPos), &real[0]);
      HookImport("USER32.dll", "ShowCursor", reinterpret_cast<void*>(&NoShowCursor), &real[1]);
      HookImport("USER32.dll", "SetCapture", reinterpret_cast<void*>(&NoSetCapture), &real[2]);
      timeBeginPeriod(1);
      exhibit_front::Install([](const char* s) { Log("%s\n", s); });
      std::thread(LinkLoop).detach();
      Log("the museum's exhibit: port %d, view %d x %d\n", g_exhibit_port, g_view_w, g_view_h);
    } else {
      g_exhibit_port = 0;
    }
  }
  if (!HookImport("fmod.dll", "?init@System@FMOD@@QAG?AW4FMOD_RESULT@@HIPAX@Z", reinterpret_cast<void*>(&FmodInit),
                  reinterpret_cast<void**>(&g_fmod_init)))
    Log("FMOD init not hooked\n");
  HookImport("d3dx9_43.dll", "D3DXMatrixPerspectiveFovLH", reinterpret_cast<void*>(&FovLH), reinterpret_cast<void**>(&g_fov_lh));
  HookImport("d3dx9_43.dll", "D3DXMatrixPerspectiveFovRH", reinterpret_cast<void*>(&FovRH), reinterpret_cast<void**>(&g_fov_rh));
  HookImport("d3dx9_43.dll", "D3DXMatrixLookAtRH", reinterpret_cast<void*>(&LookRH), reinterpret_cast<void**>(&g_look_rh));
  // astShip's and pcursor's vtables (RTTI .?AVastShip@@ / .?AVpcursor@@): slot 1 their updates
  void** ship_vt = reinterpret_cast<void**>(Va(0x4326d4));
  void** cursor_vt = reinterpret_cast<void**>(Va(0x4324fc));
  g_ship_update = reinterpret_cast<ThisFn>(ship_vt[1]);
  g_cursor_update = reinterpret_cast<ThisFn>(cursor_vt[1]);
  void* hook = reinterpret_cast<void*>(&ShipUpdate);
  Poke(&ship_vt[1], &hook, sizeof hook);
  hook = reinterpret_cast<void*>(&CursorUpdate);
  Poke(&cursor_vt[1], &hook, sizeof hook);
  g_cursor_draw = reinterpret_cast<CursorDrawFn>(cursor_vt[3]);
  hook = reinterpret_cast<void*>(&CursorDraw);
  Poke(&cursor_vt[3], &hook, sizeof hook);
  // the stick mode's thrust: fld dword [0x43158c] at 0x40f06f -> fld dword [g_thrust]
  auto* fld = reinterpret_cast<uint8_t*>(Va(0x40f06f));
  if (fld[0] == 0xd9 && fld[1] == 0x05) {
    float* to = &g_thrust;
    Poke(fld + 2, &to, sizeof to);
  } else {
    Log("thrust load not where expected\n");
  }
  // (slot 9 = 0x40e1f0. NOT slot 10: the vtable ends at 9 and the float after it, 0.3 at 0x4326fc, is the pickup
  // grunt's volume - hooking "slot 10" wrote a pointer there: the grunt played at 2.9e29 and deafened the mix for
  // half a second at each pickup; owner 2026-12-14)
  g_ship_hit = reinterpret_cast<HitFn>(ship_vt[9]);
  hook = reinterpret_cast<void*>(&ShipHit);
  Poke(&ship_vt[9], &hook, sizeof hook);
  g_ship_draw = reinterpret_cast<DrawFn>(ship_vt[2]);
  hook = reinterpret_cast<void*>(&ShipDraw);
  Poke(&ship_vt[2], &hook, sizeof hook);
  void** rock_vt = reinterpret_cast<void**>(Va(0x43249c));
  g_rock_update = reinterpret_cast<ThisFn>(rock_vt[1]);
  hook = reinterpret_cast<void*>(&RockUpdate);
  Poke(&rock_vt[1], &hook, sizeof hook);
  auto* size_load = reinterpret_cast<uint8_t*>(Va(0x41296d));
  void** shot_vt = reinterpret_cast<void**>(Va(0x432734));
  if (size_load[0] == 0xd9 && size_load[1] == 0x05) {
    float* to = &g_trail_size;
    Poke(size_load + 2, &to, sizeof to);
    g_shot_draw = reinterpret_cast<DrawFn>(shot_vt[2]);
    hook = reinterpret_cast<void*>(&ShotDraw);
    Poke(&shot_vt[2], &hook, sizeof hook);
  } else {
    Log("trail size load not where expected\n");
  }
  // the saucer's radius: fld dword [0x432f68] (0.015, shared with others) at 0x4168e4 -> fld dword [g_saucer_radius]
  auto* radius_load = reinterpret_cast<uint8_t*>(Va(0x4168e4));
  if (radius_load[0] == 0xd9 && radius_load[1] == 0x05 &&
      *reinterpret_cast<uintptr_t*>(radius_load + 2) == Va(0x432f68)) {
    float* to = &g_saucer_radius;
    Poke(radius_load + 2, &to, sizeof to);
  } else {
    Log("saucer radius load not where expected\n");
  }
  Log("installed\n");
}


// ---- borderless fullscreen (owner 2026-12-14) ----
// The game asks Direct3D for exclusive fullscreen at 1920x1080. Instead: a windowed device, its window a borderless
// popup over the whole monitor, the picture at the monitor's own size (the flat camera's shape follows it: g_aspect).
// The device's Reset (P, losing the front) is given the same.
using CreateDevFn = HRESULT(WINAPI*)(IDirect3D9*, UINT, D3DDEVTYPE, HWND, DWORD, D3DPRESENT_PARAMETERS*, IDirect3DDevice9**);
using ResetFn = HRESULT(WINAPI*)(IDirect3DDevice9*, D3DPRESENT_PARAMETERS*);
CreateDevFn g_create_dev = nullptr;
ResetFn g_reset = nullptr;
HWND g_game_wnd = nullptr;

void Borderless(D3DPRESENT_PARAMETERS* pp, HWND focus) {
  HWND w = pp->hDeviceWindow ? pp->hDeviceWindow : focus;
  if (!w) return;
  g_game_wnd = w;
  MONITORINFO mi{sizeof mi};
  if (!GetMonitorInfoW(MonitorFromWindow(w, MONITOR_DEFAULTTOPRIMARY), &mi)) return;
  const RECT r = mi.rcMonitor;
  const int cw = r.right - r.left, ch = r.bottom - r.top;
  SetWindowLongW(w, GWL_STYLE, WS_POPUP | WS_VISIBLE);
  SetWindowLongW(w, GWL_EXSTYLE, GetWindowLongW(w, GWL_EXSTYLE) & ~(WS_EX_WINDOWEDGE | WS_EX_CLIENTEDGE | WS_EX_DLGMODALFRAME));
  SetWindowPos(w, HWND_TOP, r.left, r.top, cw, ch, SWP_FRAMECHANGED | SWP_SHOWWINDOW);
  Log("borderless: asked %ux%u %s; now %dx%d windowed\n", pp->BackBufferWidth, pp->BackBufferHeight,
      pp->Windowed ? "windowed" : "fullscreen", cw, ch);
  pp->Windowed = TRUE;
  pp->FullScreen_RefreshRateInHz = 0;
  pp->BackBufferWidth = cw;
  pp->BackBufferHeight = ch;
  g_aspect = float(cw) / float(ch);
  g_shot_lines = float(ch) / 2160.f;
}

unsigned g_interval = 0;
// THE MUSEUM: a windowed device the size of the museum's view, its window off the screen (it goes on drawing).
void ExhibitWindow(D3DPRESENT_PARAMETERS* pp, HWND focus) {
  HWND w = pp->hDeviceWindow ? pp->hDeviceWindow : focus;
  if (!w) return;
  g_game_wnd = g_exhibit_wnd = w;
  exhibit_front::SetGameWindow(w);
  SetWindowLongW(w, GWL_STYLE, WS_POPUP | WS_VISIBLE);
  SetWindowLongW(w, GWL_EXSTYLE, (GetWindowLongW(w, GWL_EXSTYLE) & ~(WS_EX_WINDOWEDGE | WS_EX_CLIENTEDGE | WS_EX_DLGMODALFRAME | WS_EX_APPWINDOW)) | WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE);
  SetWindowPos(w, HWND_BOTTOM, -32000, -32000, g_view_w, g_view_h, SWP_FRAMECHANGED | SWP_NOACTIVATE);
  Log("the museum's window: asked %ux%u %s, multisample %d; now %dx%d windowed, off the screen\n", pp->BackBufferWidth,
      pp->BackBufferHeight, pp->Windowed ? "windowed" : "fullscreen", static_cast<int>(pp->MultiSampleType), g_view_w, g_view_h);
  pp->Windowed = TRUE;
  pp->FullScreen_RefreshRateInHz = 0;
  pp->BackBufferWidth = g_view_w;
  pp->BackBufferHeight = g_view_h;
  g_interval = pp->PresentationInterval;
  pp->PresentationInterval = D3DPRESENT_INTERVAL_IMMEDIATE;   // (no screen to wait for: the game's own clock paces it)
  g_aspect = float(g_view_w) / float(g_view_h);
  g_shot_lines = float(g_view_h) / 2160.f;
  Log("the shots: %.2f of their size (%d lines)\n", g_shot_lines, g_view_h);
}

using PresentFn = HRESULT(WINAPI*)(IDirect3DDevice9*, const RECT*, const RECT*, HWND, const RGNDATA*);
PresentFn g_present = nullptr;
IDirect3DSurface9* g_copy = nullptr;   // the back buffer's copy in memory
IDirect3DSurface9* g_resolved = nullptr;   // a multisampled back buffer resolved first
std::vector<uint8_t> g_message;
int g_pictures = 0;
LARGE_INTEGER g_last_present{};

void SendPicture(IDirect3DDevice9* dev) {
  static bool said_fail = false;
  IDirect3DSurface9* back = nullptr;
  if (FAILED(dev->GetBackBuffer(0, 0, D3DBACKBUFFER_TYPE_MONO, &back)) || !back) return;
  D3DSURFACE_DESC d{};
  back->GetDesc(&d);
  D3DSURFACE_DESC have{};
  if (g_copy) g_copy->GetDesc(&have);
  if (g_copy && (have.Width != d.Width || have.Height != d.Height || have.Format != d.Format)) {
    g_copy->Release();
    g_copy = nullptr;
    if (g_resolved) g_resolved->Release();
    g_resolved = nullptr;
  }
  if (!g_copy) dev->CreateOffscreenPlainSurface(d.Width, d.Height, d.Format, D3DPOOL_SYSTEMMEM, &g_copy, nullptr);
  IDirect3DSurface9* from = back;
  if (d.MultiSampleType != D3DMULTISAMPLE_NONE) {
    if (!g_resolved) dev->CreateRenderTarget(d.Width, d.Height, d.Format, D3DMULTISAMPLE_NONE, 0, FALSE, &g_resolved, nullptr);
    if (g_resolved && SUCCEEDED(dev->StretchRect(back, nullptr, g_resolved, nullptr, D3DTEXF_NONE))) from = g_resolved;
  }
  D3DLOCKED_RECT lock{};
  const bool four = d.Format == D3DFMT_X8R8G8B8 || d.Format == D3DFMT_A8R8G8B8;
  HRESULT hr = E_FAIL;
  if (g_copy && four && SUCCEEDED(hr = dev->GetRenderTargetData(from, g_copy)) &&
      SUCCEEDED(hr = g_copy->LockRect(&lock, nullptr, D3DLOCK_READONLY))) {
    const uint32_t w = d.Width, h = d.Height;
    g_message.resize(24 + size_t(w) * h * 4 + 1);
    uint8_t* m = g_message.data();
    LARGE_INTEGER now, qpf;
    QueryPerformanceCounter(&now);
    QueryPerformanceFrequency(&qpf);
    const uint32_t work_us = g_last_present.QuadPart ? static_cast<uint32_t>((now.QuadPart - g_last_present.QuadPart) * 1000000 / qpf.QuadPart) : 0;
    g_last_present = now;
    const uint16_t w16 = static_cast<uint16_t>(w), h16 = static_cast<uint16_t>(h);
    const uint32_t state_bytes = 1, sound_bytes = 0, seq = g_link_seq;
    memcpy(m, "FRAM", 4);
    memcpy(m + 4, &w16, 2);
    memcpy(m + 6, &h16, 2);
    memcpy(m + 8, &work_us, 4);
    memcpy(m + 12, &seq, 4);
    memcpy(m + 16, &state_bytes, 4);
    memcpy(m + 20, &sound_bytes, 4);
    uint8_t* out = m + 24;
    for (uint32_t y = 0; y < h; ++y) {   // B G R x -> R G B A
      const uint8_t* in = static_cast<const uint8_t*>(lock.pBits) + size_t(lock.Pitch) * y;
      for (uint32_t x = 0; x < w; ++x, in += 4, out += 4) {
        out[0] = in[2];
        out[1] = in[1];
        out[2] = in[0];
        out[3] = 255;
      }
    }
    *out = InPlay() ? 1 : 0;
    g_copy->UnlockRect();
    LARGE_INTEGER read;
    QueryPerformanceCounter(&read);
    LinkSend(m, g_message.size());
    exhibit_front::Started();
    LARGE_INTEGER sent;
    QueryPerformanceCounter(&sent);
    if (++g_pictures == 1 || g_pictures == 300)
      Log("pictures sent: %d (%u x %u, format %d, multisample %d, %u us a frame: %u to read, %u to send; interval %u)\n", g_pictures,
          w, h, static_cast<int>(d.Format), static_cast<int>(d.MultiSampleType), work_us,
          static_cast<unsigned>((read.QuadPart - now.QuadPart) * 1000000 / qpf.QuadPart),
          static_cast<unsigned>((sent.QuadPart - read.QuadPart) * 1000000 / qpf.QuadPart), g_interval);
  } else if (!said_fail) {
    said_fail = true;
    Log("the picture could not be read: format %d, multisample %d, 0x%08lx\n", static_cast<int>(d.Format),
        static_cast<int>(d.MultiSampleType), static_cast<unsigned long>(hr));
  }
  back->Release();
}

// A window off the screen is shown at Windows' own slow pace (30 a second here) if it waits for the screen, and the
// game flies (300 a second) if it does not: so it does not wait, and is held here to the museum's screen's pace.
HRESULT WINAPI PresentHook(IDirect3DDevice9* dev, const RECT* a, const RECT* b, HWND w, const RGNDATA* r) {
  if (g_linked) SendPicture(dev);
  const HRESULT hr = g_present(dev, a, b, w, r);
  static LARGE_INTEGER next{}, qpf{};
  if (!qpf.QuadPart) QueryPerformanceFrequency(&qpf);
  LARGE_INTEGER now;
  QueryPerformanceCounter(&now);
  const LONGLONG step = static_cast<LONGLONG>(qpf.QuadPart / g_link_hz.load());
  if (next.QuadPart == 0 || now.QuadPart - next.QuadPart > step * 4) next = now;
  next.QuadPart += step;
  while (now.QuadPart < next.QuadPart) {
    const LONGLONG left_ms = (next.QuadPart - now.QuadPart) * 1000 / qpf.QuadPart;
    if (left_ms > 2) Sleep(static_cast<DWORD>(left_ms - 1));
    else YieldProcessor();
    QueryPerformanceCounter(&now);
  }
  return hr;
}

HRESULT WINAPI ResetHook(IDirect3DDevice9* dev, D3DPRESENT_PARAMETERS* pp) {
  if (g_resolved) g_resolved->Release();   // (ours, in the device's own memory: gone before a Reset)
  g_resolved = nullptr;
  if (pp && g_exhibit_port) ExhibitWindow(pp, g_game_wnd);
  else if (pp) Borderless(pp, g_game_wnd);
  return g_reset(dev, pp);
}

HRESULT WINAPI CreateDevHook(IDirect3D9* d3d, UINT adapter, D3DDEVTYPE type, HWND focus, DWORD flags,
                             D3DPRESENT_PARAMETERS* pp, IDirect3DDevice9** out) {
  if (pp && KnownExe() && g_exhibit_port) ExhibitWindow(pp, focus);
  else if (pp && KnownExe() && !getenv("MRVR_EXCLUSIVE")) Borderless(pp, focus);
  const HRESULT hr = g_create_dev(d3d, adapter, type, focus, flags, pp, out);
  if (FAILED(hr)) Log("CreateDevice failed: 0x%08lx\n", static_cast<unsigned long>(hr));
  if (SUCCEEDED(hr) && out && *out && !g_reset && !getenv("MRVR_EXCLUSIVE")) {
    void** vt = *reinterpret_cast<void***>(*out);
    g_reset = reinterpret_cast<ResetFn>(vt[16]);   // IDirect3DDevice9::Reset
    void* hook = reinterpret_cast<void*>(&ResetHook);
    Poke(&vt[16], &hook, sizeof hook);
    if (g_exhibit_port) {
      g_present = reinterpret_cast<PresentFn>(vt[17]);   // IDirect3DDevice9::Present
      hook = reinterpret_cast<void*>(&PresentHook);
      Poke(&vt[17], &hook, sizeof hook);
    }
  }
  return hr;
}

}  // namespace

extern "C" {

IDirect3D9* WINAPI Direct3DCreate9(UINT sdk) {
  using Fn = IDirect3D9*(WINAPI*)(UINT);
  static auto f = Real() ? reinterpret_cast<Fn>(GetProcAddress(Real(), "Direct3DCreate9")) : nullptr;
  IDirect3D9* d = f ? f(sdk) : nullptr;
  if (d && !g_create_dev) {
    void** vt = *reinterpret_cast<void***>(d);
    g_create_dev = reinterpret_cast<CreateDevFn>(vt[16]);   // IDirect3D9::CreateDevice
    void* hook = reinterpret_cast<void*>(&CreateDevHook);
    Poke(&vt[16], &hook, sizeof hook);
  }
  return d;
}

HRESULT WINAPI Direct3DCreate9Ex(UINT sdk, IDirect3D9Ex** out) {
  using Fn = HRESULT(WINAPI*)(UINT, IDirect3D9Ex**);
  static auto f = Real() ? reinterpret_cast<Fn>(GetProcAddress(Real(), "Direct3DCreate9Ex")) : nullptr;
  return f ? f(sdk, out) : E_FAIL;
}

}  // extern "C"

BOOL WINAPI DllMain(HINSTANCE, DWORD reason, LPVOID) {
  if (reason == DLL_PROCESS_ATTACH) Install();
  return TRUE;
}
