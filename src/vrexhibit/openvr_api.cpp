// A VR GAME AS AN EXHIBIT (the museum's spike 5, 2026-12-16): OUR openvr_api.dll - a stand-in for SteamVR's, put
// beside a COPY of a game that draws for a headset through OpenVR (Minotaur Arcade Volume 1's OpenGL version: Goat Up
// VR; it asks for IVRSystem_019, IVRCompositor_022, IVRInput_005 = third_party/openvr/openvr.h, v1.3.22).
// THE MUSEUM IS THE HEADSET: the visitor's eye in the museum, seen from the exhibit's place, is the head the game
// tracks, with the museum camera's own field of view; the picture the game submits for an eye is therefore the
// game's world AS SEEN FROM WHERE THE VISITOR STANDS, and the museum shows it inside the exhibit's volume (drawn by
// place on the screen: a window into the game's space that is right from every side).
// The link is the museum's usual one (src/exhibit.h), spoken here with Winsock (the game is not ours to build):
//   museum -> game   "TICK" (32 bytes: the pad)   "VIEW" (56 bytes: u32 number, the head's 3 x 4 matrix - where the
//                    eye is in the game's tracking space: metres, y up, -z ahead)
// (Goat Up takes the head's place, its turn AND its height - the spike's first note said not its height, wrongly:
// moving the game's space up lifts its tower, museum 2026-12-17. GetEyeToHeadTransform is asked once.)
//                    "MOUS" (16 bytes: dx, dy, buttons | wheel << 8 - a flat game played with the mouse: told_mouse.h)
//   game -> museum   "FRAM" (src/exhibit.h's header; the picture is the LEFT eye's, both eyes being the one eye; its
//                    "state" is the 48 bytes of the head matrix the picture was drawn for)
// Set by the museum in the game's environment: BLC_VR_EXHIBIT=port  BLC_VR_VIEW=width,height,fov_y_degrees
// BLC_VR_LOG=file  BLC_VR_HIDE=1 (the game's own window off the screen). Without BLC_VR_EXHIBIT this is a headset nobody wears (a fixed head): the game still runs.
// BLC_VR_FLAT=1 (owner 2026-12-16: "if we're playing flat we use the 2D version, VR only if the user is really in
// VR"): the game's own FLAT mode as the exhibit - its launcher's "Normal" pressed, not "VR Mode"; nothing is asked of
// OpenVR, and the picture is the game's window's, read at each SwapBuffers (the exe's import, replaced): the window
// BLC_VR_VIEW big, off the screen, never really swapped (a window off the screen swaps at Windows' own slow pace),
// the game held to the museum's screen's pace (TICK's hz). The mouse is left alone in both modes.
// Every OpenVR method the game calls is noted once in the log (openvr_stubs.inc, tools/vrexhibit/make_stubs.py).
// AS IT IS USED NOW (2026-12-20, owner: the games from their Steam install, no copies): this DLL is the game's
// xinput1_4.dll in its Steam folder - doing nothing unless the museum started the game - and OpenVR reaches it through
// the game's own openvr_api.dll and our vrclient_x64.dll (VR_OVERRIDE): the bottom of this file, vrclient.cpp.
#include <winsock2.h>
#include <ws2tcpip.h>
#include <windows.h>
#include <mmsystem.h>
#include <mmdeviceapi.h>
#include <audiopolicy.h>

#include <atomic>
#include <cmath>
#include <cstdarg>
#include <cstdio>
#include <cstdlib>
#include <condition_variable>
#include <cstring>
#include <mutex>
#include <algorithm>
#include <string>
#include <thread>
#include <vector>

#include "../session_level.h"
#include "../exhibit_front.h"   // (the museum keeps the keyboard: the game's windows never take it)
#include "../intro_skip.h"      // (the arcade's games: their intros and warnings run through fast, as from the launcher)
#include "told_mouse.h"
#include "told_screen.h"   // (the Deck: the size a flat game draws at)

// TWO BUILDS, one for each set of interfaces a game asks for (the header decides the classes' shapes):
//   build\vrexhibit\xinput1_4.dll        v1.3.22  IVRSystem_019 IVRCompositor_022 IVRInput_005  Minotaur Arcade, the arcade
//   build\vrexhibit\1.8\xinput1_4.dll    v1.8.19  IVRSystem_021 IVRCompositor_022 IVRInput_007  Polybius, Moose Life (BLC_OPENVR_1_8)
#define VR_API_EXPORT 1
#ifdef BLC_OPENVR_1_8
#include "../../third_party/openvr/1.8.19/openvr.h"
#else
#include "../../third_party/openvr/openvr.h"
#endif

namespace {

FILE* g_log = nullptr;
std::mutex g_log_mutex;
void Log(const char* fmt, ...) {
  std::lock_guard<std::mutex> lock(g_log_mutex);
  if (!g_log) return;
  va_list ap;
  va_start(ap, fmt);
  vfprintf(g_log, fmt, ap);
  va_end(ap);
  fputc('\n', g_log);
  fflush(g_log);
}
// The log (BLC_VR_LOG), opened once: as the DLL loads in a museum start, else at the game's VR start.
void OpenLog() {
  std::lock_guard<std::mutex> lock(g_log_mutex);
  char value[512];
  if (!g_log && GetEnvironmentVariableA("BLC_VR_LOG", value, sizeof value) > 0) g_log = fopen(value, "w");
}
bool g_called[3][96];
void Stub(int n, const char* name) {
  const int which = name[3] == 'S' ? 0 : name[3] == 'C' ? 1 : 2;
  if (n < 96 && !g_called[which][n]) {
    g_called[which][n] = true;
    Log("called (does nothing here): %s", name);
  }
}
void Once(bool* said, const char* fmt, ...) {
  if (*said) return;
  *said = true;
  char line[512];
  va_list ap;
  va_start(ap, fmt);
  vsnprintf(line, sizeof line, fmt, ap);
  va_end(ap);
  Log("%s", line);
}

// The view the museum looks through: the eye picture's size and the camera's field of view.
int g_width = 1920, g_height = 1080;
float g_tan_x = 1.0264f, g_tan_y = 0.57735f;   // 60 degrees up and down, 16:9

// The link.
SOCKET g_sock = INVALID_SOCKET;
std::atomic<bool> g_linked{false};
std::mutex g_view_mutex;
float g_head[12] = {1, 0, 0, 0, 0, 1, 0, 1.6f, 0, 0, 1, 2.5f};   // (nobody there: 1.6 m up, 2.5 m back)
uint32_t g_view_seq = 0;
int g_eye_asks = 0;
HANDLE g_view_event = nullptr;
HANDLE g_tick_event = nullptr;          // (each TICK: the museum's frame - the flat games' clock)
std::atomic<uint32_t> g_tick_seq{0};    // (its number: a flat picture carries the one its frame began at)
uint32_t g_flat_tick = 0;
uint32_t g_buttons = 0;
int16_t g_axes[6] = {};
bool g_playing = false;
std::atomic<float> g_hz{60};
std::atomic<int> g_volume{255};   // (TICK's byte 30: the game's sound, 0..255 - the museum's by how near the visitor is)

// The game's sound at the museum's volume (2026-12-17, the arcade: a game started as the visitor comes near is quiet
// until played): its own audio session's volume, set again when it changes (and every few seconds: the session may
// come late, or the device change).
// THE LEVEL PUT BACK (2027-01-01: Minotaur Arcade's was found at 0): Windows keeps the session's volume between runs, so
// the game's own is kept here and put back when the museum goes (g_volume_end: the loop's last turn).
std::atomic<bool> g_volume_end{false}, g_volume_ended{false};
using session_level::SessionVolume;   // (src/session_level.h)

void VolumeLoop() {
  CoInitializeEx(nullptr, COINIT_MULTITHREADED);
  float own = -1;
  int set = -1;
  DWORD last = 0;
  for (;;) {
    Sleep(50);
    if (g_volume_end) {
      if (ISimpleAudioVolume* vol = own >= 0 ? SessionVolume() : nullptr) {
        vol->SetMasterVolume(own, nullptr);
        vol->Release();
        Log("sound: the game's own level put back (%d%%)", static_cast<int>(own * 100));
      }
      g_volume_ended = true;
      return;
    }
    const int v = intro_skip::Fast() ? 0 : g_volume.load();   // (its intros running fast: silent)
    if (v == set && GetTickCount() - last < 3000) continue;
    if (ISimpleAudioVolume* vol = SessionVolume()) {
      if (own < 0 && (FAILED(vol->GetMasterVolume(&own)) || own <= 0)) own = 1;   // (0: an older helper's leftover)
      vol->SetMasterVolume(static_cast<float>(v) / 255.0f, nullptr);
      if (v != set) Log("sound: the game's volume %d%%", v * 100 / 255);
      set = v;
      vol->Release();
    }
    last = GetTickCount();
  }
}

void ReadLoop(int port) {
  SOCKET listener = socket(AF_INET, SOCK_STREAM, IPPROTO_TCP);
  sockaddr_in addr{};
  addr.sin_family = AF_INET;
  addr.sin_port = htons(static_cast<u_short>(port));
  inet_pton(AF_INET, "127.0.0.1", &addr.sin_addr);
  if (bind(listener, reinterpret_cast<sockaddr*>(&addr), sizeof addr) != 0 || listen(listener, 1) != 0) {
    Log("link: port %d is taken", port);
    return;
  }
  Log("link: waiting for the museum on port %d", port);
  for (;;) {
    SOCKET s = accept(listener, nullptr, nullptr);
    if (s == INVALID_SOCKET) return;
    int one = 1;
    setsockopt(s, IPPROTO_TCP, TCP_NODELAY, reinterpret_cast<const char*>(&one), sizeof one);
    int big = 64 << 20;   // (a picture is 8.3 MB at 1920 x 1080: room for several, so a send never waits for the museum's next read - 8 MB made every one wait, 2026-12-18)
    setsockopt(s, SOL_SOCKET, SO_SNDBUF, reinterpret_cast<const char*>(&big), sizeof big);
    g_sock = s;
    g_linked = true;
    Log("link: the museum is here");
    std::vector<uint8_t> pending;
    uint8_t chunk[4096];
    for (;;) {
      const int n = recv(s, reinterpret_cast<char*>(chunk), sizeof chunk, 0);
      if (n <= 0) break;
      pending.insert(pending.end(), chunk, chunk + n);
      size_t at = 0;
      while (pending.size() - at >= 4) {
        const uint8_t* p = pending.data() + at;
        const size_t size = memcmp(p, "TICK", 4) == 0 ? 32 : memcmp(p, "VIEW", 4) == 0 ? 56 : memcmp(p, "MOUS", 4) == 0 ? 16 : 0;
        if (size == 0) {
          Log("link: out of step");
          at = pending.size();
          break;
        }
        if (pending.size() - at < size) break;
        if (size == 32) {
          float hz;
          memcpy(&hz, p + 8, 4);
          if (hz >= 30 && hz <= 480) g_hz = hz;
          uint32_t tseq;
          memcpy(&tseq, p + 4, 4);
          g_tick_seq = tseq;
          if (g_tick_event) SetEvent(g_tick_event);
          memcpy(&g_buttons, p + 12, 4);
          memcpy(g_axes, p + 16, 12);
          g_playing = (p[28] & 1) != 0;
          g_volume = p[30];
        } else if (size == 16) {
          int32_t d[2];
          memcpy(d, p + 4, 8);
          told_mouse::Came(d[0], d[1], p[12], static_cast<int8_t>(p[13]));
        } else {
          std::lock_guard<std::mutex> lock(g_view_mutex);
          memcpy(&g_view_seq, p + 4, 4);
          memcpy(g_head, p + 8, 48);
          SetEvent(g_view_event);
        }
        at += size;
      }
      pending.erase(pending.begin(), pending.begin() + at);
    }
    g_linked = false;
    g_sock = INVALID_SOCKET;
    closesocket(s);
    Log("link: the museum has gone - closing the game");
    g_volume_end = true;
    for (int k = 0; k < 20 && !g_volume_ended; ++k) Sleep(25);   // (half a second at most)
    exhibit_front::GiveBack();
    // (under Wine at once: on the Deck none ever closed by itself in the 3 s, and one's own ending hung - 2026-12-22)
    if (exhibit_front::detail::g_wine) exhibit_front::End();
    // (the game's own way out: its window closed)
    DWORD pid = GetCurrentProcessId();
    EnumWindows([](HWND w, LPARAM me) -> BOOL {
      DWORD p = 0;
      GetWindowThreadProcessId(w, &p);
      if (p == static_cast<DWORD>(me) && IsWindowVisible(w)) PostMessageW(w, WM_CLOSE, 0, 0);
      return TRUE;
    }, pid);
    Sleep(3000);
    exhibit_front::GiveBack();
    TerminateProcess(GetCurrentProcess(), 0);
  }
}

// THE FRAME'S PARTS (2026-12-18, Goat Up's pace): each part's time, summed and its worst, logged every 300
// pictures - waiting for the museum's head, the game's own drawing, the picture read back, sent, and the rest (from
// the picture sent to the next WaitGetPoses: the game's swap and whatever else it does).
enum Part { kWait, kDraw, kRead, kSend, kAfter, kParts };
struct Parts {
  double sum[kParts] = {}, most[kParts] = {};
  int n = 0, ready = 0;   // ready: the head was already there at WaitGetPoses (the game behind)
  LARGE_INTEGER mark{};
};
Parts g_parts;
LARGE_INTEGER g_qpf_parts{};
double PartMs(const LARGE_INTEGER& from, const LARGE_INTEGER& to) {
  if (!g_qpf_parts.QuadPart) QueryPerformanceFrequency(&g_qpf_parts);
  return (to.QuadPart - from.QuadPart) * 1000.0 / g_qpf_parts.QuadPart;
}
void PartAdd(Part p, double ms) {
  g_parts.sum[p] += ms;
  if (ms > g_parts.most[p]) g_parts.most[p] = ms;
}

void SendAll(const void* data, size_t bytes);

// (THE SENDER: SendEye's picture, made into its message and sent on this thread)
std::mutex g_send_mutex;
std::condition_variable g_send_cv;
bool g_send_job = false;
bool g_sender_on = false;
std::vector<uint8_t> g_send_pixels, g_send_message;
int g_send_w = 0, g_send_h = 0;
bool g_send_flip = true, g_send_flat = false;
uint32_t g_send_work_us = 0, g_send_seq = 0;
float g_send_head[12] = {};
std::atomic<double> g_sender_sum{0}, g_sender_most{0};

void SenderLoop() {
  for (;;) {
    std::unique_lock<std::mutex> lock(g_send_mutex);
    g_send_cv.wait(lock, [] { return g_send_job; });
    lock.unlock();   // (the job's buffers are the sender's until g_send_job is cleared)
    LARGE_INTEGER t0, t1;
    QueryPerformanceCounter(&t0);
    const int pw = g_send_w, ph = g_send_h;
    const bool flat = g_send_flat;   // (flat: no head after it, its alpha made whole)
    const size_t row = static_cast<size_t>(pw) * 4;
    g_send_message.resize(24 + row * ph + (flat ? 0 : 48));
    uint8_t* m = g_send_message.data();
    memcpy(m, "FRAM", 4);
    const uint16_t w16 = static_cast<uint16_t>(pw), h16 = static_cast<uint16_t>(ph);
    const uint32_t state_bytes = flat ? 0 : 48, sound_bytes = 0;
    memcpy(m + 4, &w16, 2);
    memcpy(m + 6, &h16, 2);
    memcpy(m + 8, &g_send_work_us, 4);
    memcpy(m + 12, &g_send_seq, 4);
    memcpy(m + 16, &state_bytes, 4);
    memcpy(m + 20, &sound_bytes, 4);
    for (int y = 0; y < ph; ++y) {
      uint8_t* to = m + 24 + row * y;
      memcpy(to, g_send_pixels.data() + row * (g_send_flip ? ph - 1 - y : y), row);
      if (flat) for (int x = 0; x < pw; ++x) to[x * 4 + 3] = 255;
    }
    if (!flat) memcpy(m + 24 + row * ph, g_send_head, 48);
    SendAll(m, g_send_message.size());
    QueryPerformanceCounter(&t1);
    const double ms = PartMs(t0, t1);
    g_sender_sum = g_sender_sum.load() + ms;
    if (ms > g_sender_most.load()) g_sender_most = ms;
    lock.lock();
    g_send_job = false;
    lock.unlock();
    g_send_cv.notify_all();
  }
}

void SendAll(const void* data, size_t bytes) {
  exhibit_front::Started();   // (pictures coming: Steam's windows no longer taken back from)
  const char* p = static_cast<const char*>(data);
  while (bytes > 0 && g_linked) {
    const int n = send(g_sock, p, static_cast<int>(bytes > (1u << 30) ? (1u << 30) : bytes), 0);
    if (n <= 0) return;
    p += n;
    bytes -= n;
  }
}

// ---- OpenGL, from the game's own context (the calling thread's) ----
typedef unsigned int GLenum, GLuint;
typedef int GLint, GLsizei;
#define GLAPI_(ret) typedef ret(WINAPI*
GLAPI_(void) GlGetIntegerv)(GLenum, GLint*);
GLAPI_(void) GlReadPixels)(GLint, GLint, GLsizei, GLsizei, GLenum, GLenum, void*);
GLAPI_(void) GlBindTexture)(GLenum, GLuint);
GLAPI_(void) GlGetTexLevelParameteriv)(GLenum, GLint, GLenum, GLint*);
GLAPI_(void) GlPixelStorei)(GLenum, GLint);
GLAPI_(void) GlReadBuffer)(GLenum);
GLAPI_(GLenum) GlGetError)();
GLAPI_(void) GlEnable)(GLenum);
GLAPI_(void) GlDisable)(GLenum);
GLAPI_(void) GlFlush)();
GLAPI_(void) GlGenFramebuffers)(GLsizei, GLuint*);
GLAPI_(void) GlBindFramebuffer)(GLenum, GLuint);
GLAPI_(void) GlFramebufferTexture2D)(GLenum, GLenum, GLenum, GLuint, GLint);
GLAPI_(void) GlFramebufferRenderbuffer)(GLenum, GLenum, GLenum, GLuint);
GLAPI_(GLenum) GlCheckFramebufferStatus)(GLenum);
GLAPI_(void) GlBlitFramebuffer)(GLint, GLint, GLint, GLint, GLint, GLint, GLint, GLint, unsigned, GLenum);
GLAPI_(void) GlGenTextures)(GLsizei, GLuint*);
GLAPI_(void) GlTexImage2D)(GLenum, GLint, GLint, GLsizei, GLsizei, GLint, GLenum, GLenum, const void*);
GLAPI_(void) GlBindRenderbuffer)(GLenum, GLuint);
GLAPI_(void) GlGetRenderbufferParameteriv)(GLenum, GLenum, GLint*);
GLAPI_(void) GlGenBuffers)(GLsizei, GLuint*);
GLAPI_(void) GlBindBuffer)(GLenum, GLuint);
GLAPI_(void) GlBufferData)(GLenum, ptrdiff_t, const void*, GLenum);
GLAPI_(void*) GlMapBufferRange)(GLenum, ptrdiff_t, ptrdiff_t, unsigned);
GLAPI_(unsigned char) GlUnmapBuffer)(GLenum);
struct Gl {
  bool tried = false, ok = false;
  GlGetIntegerv GetIntegerv;
  GlReadPixels ReadPixels;
  GlBindTexture BindTexture;
  GlGetTexLevelParameteriv GetTexLevelParameteriv;
  GlPixelStorei PixelStorei;
  GlReadBuffer ReadBuffer;
  GlGetError GetError;
  GlEnable Enable;
  GlDisable Disable;
  GlFlush Flush;
  GlGenFramebuffers GenFramebuffers;
  GlBindFramebuffer BindFramebuffer;
  GlFramebufferTexture2D FramebufferTexture2D;
  GlFramebufferRenderbuffer FramebufferRenderbuffer;
  GlCheckFramebufferStatus CheckFramebufferStatus;
  GlBlitFramebuffer BlitFramebuffer;
  GlGenTextures GenTextures;
  GlTexImage2D TexImage2D;
  GlBindRenderbuffer BindRenderbuffer;
  GlGetRenderbufferParameteriv GetRenderbufferParameteriv;
  GlGenBuffers GenBuffers = nullptr;            // (the picture read without waiting - THIN below; optional)
  GlBindBuffer BindBuffer = nullptr;
  GlBufferData BufferData = nullptr;
  GlMapBufferRange MapBufferRange = nullptr;
  GlUnmapBuffer UnmapBuffer = nullptr;
  bool pbo_ok = false;
  GLuint pbo = 0;
  size_t pbo_bytes = 0;
  GLuint fbo = 0, flat_fbo = 0, flat_tex = 0;
  int flat_w = 0, flat_h = 0;
  GLuint full_fbo = 0, full_tex = 0;   // (BLC_VR_FLAT=2: a multisampled window's picture resolved here first)
  int full_w = 0, full_h = 0;
} gl;
bool LoadGl() {
  if (gl.tried) return gl.ok;
  gl.tried = true;
  HMODULE lib = GetModuleHandleA("opengl32.dll");
  if (!lib) return false;
  typedef PROC(WINAPI * WglGetProcAddress)(LPCSTR);
  WglGetProcAddress ext = reinterpret_cast<WglGetProcAddress>(GetProcAddress(lib, "wglGetProcAddress"));
  bool all = ext != nullptr;
#define OLD(name) all = (gl.name = reinterpret_cast<Gl##name>(GetProcAddress(lib, "gl" #name))) != nullptr && all
#define NEW(name) all = (gl.name = reinterpret_cast<Gl##name>(ext ? ext("gl" #name) : nullptr)) != nullptr && all
  OLD(GetIntegerv); OLD(ReadPixels); OLD(BindTexture); OLD(GetTexLevelParameteriv); OLD(PixelStorei); OLD(ReadBuffer);
  OLD(GetError); OLD(GenTextures); OLD(TexImage2D); OLD(Enable); OLD(Disable); OLD(Flush);
  NEW(GenFramebuffers); NEW(BindFramebuffer); NEW(FramebufferTexture2D); NEW(FramebufferRenderbuffer);
  NEW(CheckFramebufferStatus); NEW(BlitFramebuffer); NEW(BindRenderbuffer); NEW(GetRenderbufferParameteriv);
  gl.ok = all;
  bool pbo = ext != nullptr;
#define OPT(name) pbo = (gl.name = reinterpret_cast<Gl##name>(ext ? ext("gl" #name) : nullptr)) != nullptr && pbo
  OPT(GenBuffers); OPT(BindBuffer); OPT(BufferData); OPT(MapBufferRange); OPT(UnmapBuffer);
  gl.pbo_ok = pbo;
  Log("OpenGL: %s%s", all ? "functions found" : "FUNCTIONS MISSING - no pictures", pbo ? "" : " (no pixel buffers: every read waits)");
  return all;
}
enum : GLenum {
  kTexture2D = 0x0DE1, kTexture2DMultisample = 0x9100, kTextureBinding2D = 0x8069, kTextureBinding2DMultisample = 0x9104,
  kTextureWidth = 0x1000, kTextureHeight = 0x1001, kTextureInternalFormat = 0x1003, kRgba = 0x1908, kRgba8 = 0x8058,
  kUnsignedByte = 0x1401, kPackAlignment = 0x0D05, kPackRowLength = 0x0D02, kPixelPackBufferBinding = 0x88ED,
  kReadFramebuffer = 0x8CA8, kDrawFramebuffer = 0x8CA9, kReadFramebufferBinding = 0x8CAA, kDrawFramebufferBinding = 0x8CA6,
  kColorAttachment0 = 0x8CE0, kFramebufferComplete = 0x8CD5, kRenderbuffer = 0x8D41, kRenderbufferBinding = 0x8CA7,
  kRenderbufferWidth = 0x8D42, kRenderbufferHeight = 0x8D43, kRenderbufferSamples = 0x8CAB, kColorBufferBit = 0x4000,
  kNearest = 0x2600, kPixelPackBuffer = 0x88EB, kStreamRead = 0x88E1, kMapReadBit = 0x0001,
  kRasterizerDiscard = 0x8C89,
};

// BLC_VR_HIDE: the game's own window (its mirror of the headset) moved off the screen - it goes on drawing.
bool g_hide = false;
void HideWindows() {
  if (!g_hide) return;
  EnumWindows([](HWND w, LPARAM me) -> BOOL {
    DWORD p = 0;
    GetWindowThreadProcessId(w, &p);
    if (p == static_cast<DWORD>(me) && IsWindowVisible(w))
      SetWindowPos(w, HWND_BOTTOM, -32000, -32000, 0, 0, SWP_NOSIZE | SWP_NOACTIVATE);
    return TRUE;
  }, GetCurrentProcessId());
  Log("the game's window: moved off the screen");
}

int GameHz();
// (THE GAME'S OWN CLOCK: its hidden window's swap waited for the screen - held to 120 by the owner's monitor, it would
// be held to 60 by a 60 Hz one, and lose time again. With our clock, the window's swap never waits: swap interval 0,
// set in the game's GL context, again every 600 pictures in case it sets it back.)
void NoVsync() {
  if (GameHz() <= 0) return;
  static int n = 0;
  if (n++ % 600 != 0) return;
  typedef BOOL(WINAPI * SwapInterval)(int);
  typedef PROC(WINAPI * WglGetProcAddress)(LPCSTR);
  static SwapInterval set = [] {
    HMODULE lib = GetModuleHandleA("opengl32.dll");
    WglGetProcAddress ext = lib ? reinterpret_cast<WglGetProcAddress>(GetProcAddress(lib, "wglGetProcAddress")) : nullptr;
    return ext ? reinterpret_cast<SwapInterval>(ext("wglSwapIntervalEXT")) : nullptr;
  }();
  const BOOL ok = set ? set(0) : FALSE;
  if (n == 1) Log("the game's window: its swap %s", ok ? "no longer waits for the screen" : "STILL WAITS (no wglSwapIntervalEXT)");
}

std::vector<uint8_t> g_pixels, g_message;
float g_drawn_head[12];
uint32_t g_drawn_seq = 0;
LARGE_INTEGER g_frame_start{}, g_qpf{};
int g_frames_sent = 0;

// THIN (owner 2026-12-21, the Steam Deck: Goat Up "ran well but too slow like many of our other VR games ... We need
// fullspeed gameplay as the most important factor"): this engine (Goat Up, Gridrunner 2018, Polybius, Moose Life)
// moves a fixed 1/120 s a frame - true speed only at 120 frames a second. On the Deck it made 60: each frame waited
// for its picture's read (9-11 ms) and the send before. Now, when the museum runs well below the game (its TICK's rate
// under 90: the Deck at 60), only ONE picture per museum frame is read and sent - the first frame after each tick;
// the others are drawn and let go. And that one is read into a pixel buffer (no wait) and taken from it at the next
// frame's Submit - the GPU done by then. The game keeps its 120 steps a second; the museum gets the 60 it shows.
// Off (as before) on a PC at 120. Its counts in the frame's-parts line: the game's own frames a second.
uint32_t g_sent_tick = 0xFFFFFFFF;
int g_thin_skipped = 0;
std::atomic<int> g_game_frames{0};
struct Pending {
  bool on = false;
  int w = 0, h = 0;
  bool flip = true;
  uint32_t work_us = 0, seq = 0;
  float head[12] = {};
} g_pending;
bool Thin() { return GameHz() > 0 && g_hz.load() < 90.0f; }

// THIN ON THE DECK (owner 2026-12-21, after THIN: Goat Up and Gridrunner 2018 "still very slow, it's like playing on
// the moon"). The Deck's log: the game made 58.5 frames a second, not 120 - its picture's read now 0.3 ms, but its
// hidden window still waited for the Deck's 60 Hz screen at each frame (GLFW's DwmFlush before its SwapBuffers, the
// swap itself: "the rest (its swap...)" 6-8 ms, and the GL calls after it held up), and the GPU had both the museum
// and every one of the game's frames to draw. So, THIN only:
// - the window never waits: its SwapBuffers is ours (VrSwapHook - a glFlush, nothing shown: nobody sees that window)
//   and DwmFlush answers at once (NoWindowWaits);
// - if the game still makes under 92 % of its rate (110 of 120) for two seconds running (after its first five), the frames
//   that are not read are not drawn either: GL_RASTERIZER_DISCARD for those frames (their steps still taken - the
//   game's speed - their pixels not made). Decided at the frame's start (WaitGetPoses): the first frame after each
//   museum tick is drawn and read, the others not. BLC_VR_DISCARD=1: on from the start (tests).
bool g_discard_on = false, g_discarding = false, g_frame_drawn = true;
uint32_t g_frame_tick = 0;
void NoWindowWaits() {
  static bool done;
  if (done) return;
  done = true;
  HMODULE dwm = GetModuleHandleA("dwmapi.dll");
  auto* f = dwm ? reinterpret_cast<uint8_t*>(GetProcAddress(dwm, "DwmFlush")) : nullptr;
  DWORD old = 0;
  if (f && VirtualProtect(f, 3, PAGE_EXECUTE_READWRITE, &old)) {
    f[0] = 0x31, f[1] = 0xC0, f[2] = 0xC3;   // xor eax, eax; ret - S_OK at once
    VirtualProtect(f, 3, old, &old);
    FlushInstructionCache(GetCurrentProcess(), f, 3);
  }
  Log("THIN: DwmFlush %s", f ? "answers at once" : "not loaded (nothing to do)");
}
void ThinFrameStart() {
  g_frame_tick = g_tick_seq.load();
  const bool thin = Thin() && LoadGl() && gl.pbo_ok;
  if (thin) NoWindowWaits();
  static bool forced = [] {
    char v[8];
    return GetEnvironmentVariableA("BLC_VR_DISCARD", v, sizeof v) > 0 && v[0] == '1';
  }();
  static LARGE_INTEGER since{};
  static int frames = 0, seconds = 0, short_ones = 0;
  LARGE_INTEGER now;
  QueryPerformanceCounter(&now);
  ++frames;
  if (!since.QuadPart) since = now;
  else if (PartMs(since, now) >= 1000.0) {
    const double rate = frames * 1000.0 / PartMs(since, now);
    since = now, frames = 0;
    if (thin && g_linked && !g_discard_on) {
      short_ones = ++seconds > 5 && rate < 0.92 * (GameHz() > 120 ? 120 : GameHz()) ? short_ones + 1 : 0;
      if (short_ones >= 2) {
        g_discard_on = true;
        Log("THIN: the game made %.1f frames a second - the frames not read are not drawn now", rate);
      }
    }
  }
  if (thin && forced && !g_discard_on) {
    g_discard_on = true;
    Log("THIN: the frames not read are not drawn (BLC_VR_DISCARD)");
  }
  const bool skip = thin && g_discard_on && g_frame_tick == g_sent_tick;
  g_frame_drawn = !skip;
  if (skip != g_discarding && gl.ok) {
    if (skip) gl.Enable(kRasterizerDiscard);
    else gl.Disable(kRasterizerDiscard);
    g_discarding = skip;
  }
}

extern int g_compiled, g_programs, g_refused;   // (WatchShaders, below)
void HandToSender(int pw, int ph, bool flip, uint32_t work_us, uint32_t seq, const float* head);

// The eye's picture, read out of the game's texture and sent.
void SendEye(const vr::Texture_t* tex, const vr::VRTextureBounds_t* bounds, vr::EVRSubmitFlags flags) {
  static bool said_kind, said_size, said_fail;
  if (!tex) return;
  if (tex->eType != vr::TextureType_OpenGL) {
    Once(&said_kind, "Submit: a texture of kind %d - only OpenGL is read here", static_cast<int>(tex->eType));
    return;
  }
  if (!LoadGl()) return;
  NoVsync();
  const bool thin = Thin() && gl.pbo_ok;
  if (g_pending.on) {   // (THIN: the last read picture, taken from its pixel buffer now - the GPU long done)
    LARGE_INTEGER m0, m1;
    QueryPerformanceCounter(&m0);
    GLint was_pack = 0;
    gl.GetIntegerv(kPixelPackBufferBinding, &was_pack);
    gl.BindBuffer(kPixelPackBuffer, gl.pbo);
    const size_t bytes = static_cast<size_t>(g_pending.w) * g_pending.h * 4;
    const void* p = gl.MapBufferRange(kPixelPackBuffer, 0, static_cast<ptrdiff_t>(bytes), kMapReadBit);
    if (p) {
      g_pixels.resize(bytes);
      memcpy(g_pixels.data(), p, bytes);
      gl.UnmapBuffer(kPixelPackBuffer);
    }
    gl.BindBuffer(kPixelPackBuffer, static_cast<GLuint>(was_pack));
    g_pending.on = false;
    QueryPerformanceCounter(&m1);
    PartAdd(kRead, PartMs(m0, m1));
    if (p) HandToSender(g_pending.w, g_pending.h, g_pending.flip, g_pending.work_us, g_pending.seq, g_pending.head);
  }
  if (thin) {   // (THIN: one picture a museum frame - the frames between drawn, not read)
    static bool said;
    Once(&said, "THIN: the museum at %.0f a second - one picture read a museum frame, the game's own frames kept", g_hz.load());
    if (g_discard_on) {   // (decided at the frame's start: drawn or not)
      if (!g_frame_drawn) {
        ++g_thin_skipped;
        return;
      }
      g_sent_tick = g_frame_tick;
    } else {
      const uint32_t t = g_tick_seq.load();
      if (t == g_sent_tick) {
        ++g_thin_skipped;
        return;
      }
      g_sent_tick = t;
    }
  }
  const GLuint name = static_cast<GLuint>(reinterpret_cast<uintptr_t>(tex->handle));
  GLint was_read = 0, was_draw = 0, w = 0, h = 0;
  gl.GetIntegerv(kReadFramebufferBinding, &was_read);
  gl.GetIntegerv(kDrawFramebufferBinding, &was_draw);
  while (gl.GetError() != 0) {}
  if (!gl.fbo) gl.GenFramebuffers(1, &gl.fbo);
  gl.BindFramebuffer(kReadFramebuffer, gl.fbo);
  bool multisampled = false;
  if (flags & vr::Submit_GlRenderBuffer) {
    GLint was_rb = 0, samples = 0;
    gl.GetIntegerv(kRenderbufferBinding, &was_rb);
    gl.BindRenderbuffer(kRenderbuffer, name);
    gl.GetRenderbufferParameteriv(kRenderbuffer, kRenderbufferWidth, &w);
    gl.GetRenderbufferParameteriv(kRenderbuffer, kRenderbufferHeight, &h);
    gl.GetRenderbufferParameteriv(kRenderbuffer, kRenderbufferSamples, &samples);
    gl.BindRenderbuffer(kRenderbuffer, was_rb);
    multisampled = samples > 0;
    gl.FramebufferRenderbuffer(kReadFramebuffer, kColorAttachment0, kRenderbuffer, name);
  } else {
    GLint was_tex = 0;
    gl.GetIntegerv(kTextureBinding2D, &was_tex);
    gl.BindTexture(kTexture2D, name);
    const bool plain = gl.GetError() == 0;
    if (plain) {
      gl.GetTexLevelParameteriv(kTexture2D, 0, kTextureWidth, &w);
      gl.GetTexLevelParameteriv(kTexture2D, 0, kTextureHeight, &h);
    }
    gl.BindTexture(kTexture2D, was_tex);
    if (plain) {
      gl.FramebufferTexture2D(kReadFramebuffer, kColorAttachment0, kTexture2D, name, 0);
    } else {   // a multisampled texture
      GLint was_ms = 0;
      gl.GetIntegerv(kTextureBinding2DMultisample, &was_ms);
      gl.BindTexture(kTexture2DMultisample, name);
      gl.GetTexLevelParameteriv(kTexture2DMultisample, 0, kTextureWidth, &w);
      gl.GetTexLevelParameteriv(kTexture2DMultisample, 0, kTextureHeight, &h);
      gl.BindTexture(kTexture2DMultisample, was_ms);
      multisampled = true;
      gl.FramebufferTexture2D(kReadFramebuffer, kColorAttachment0, kTexture2DMultisample, name, 0);
    }
  }
  static bool said_shaders;
  Once(&said_shaders, "the game's shaders: %d compiled, %d programs linked, %d refused by the driver", g_compiled, g_programs, g_refused);
  Once(&said_size, "Submit: OpenGL %s %u, %d x %d%s, colour space %d, flags %d, bounds %s", (flags & vr::Submit_GlRenderBuffer)
       ? "renderbuffer" : "texture", name, w, h, multisampled ? " (multisampled)" : "", static_cast<int>(tex->eColorSpace),
       static_cast<int>(flags), bounds ? "given" : "none");
  bool ok = w > 0 && h > 0 && w <= 16384 && h <= 16384 && gl.CheckFramebufferStatus(kReadFramebuffer) == kFramebufferComplete;
  if (ok && multisampled) {   // resolved into a flat texture of ours first
    if (!gl.flat_fbo || gl.flat_w != w || gl.flat_h != h) {
      GLint was_tex = 0;
      gl.GetIntegerv(kTextureBinding2D, &was_tex);
      if (!gl.flat_tex) gl.GenTextures(1, &gl.flat_tex);
      gl.BindTexture(kTexture2D, gl.flat_tex);
      gl.TexImage2D(kTexture2D, 0, kRgba8, w, h, 0, kRgba, kUnsignedByte, nullptr);
      gl.BindTexture(kTexture2D, was_tex);
      if (!gl.flat_fbo) gl.GenFramebuffers(1, &gl.flat_fbo);
      gl.BindFramebuffer(kDrawFramebuffer, gl.flat_fbo);
      gl.FramebufferTexture2D(kDrawFramebuffer, kColorAttachment0, kTexture2D, gl.flat_tex, 0);
      gl.flat_w = w;
      gl.flat_h = h;
    }
    gl.BindFramebuffer(kDrawFramebuffer, gl.flat_fbo);
    gl.BlitFramebuffer(0, 0, w, h, 0, 0, w, h, kColorBufferBit, kNearest);
    gl.BindFramebuffer(kReadFramebuffer, gl.flat_fbo);
  }
  // the part of the texture that is this eye's
  int x0 = 0, y0 = 0, pw = w, ph = h;
  bool flip = true;   // OpenGL's rows start at the bottom
  if (ok && bounds) {
    const float u0 = bounds->uMin < bounds->uMax ? bounds->uMin : bounds->uMax, u1 = bounds->uMin < bounds->uMax ? bounds->uMax : bounds->uMin;
    const float v0 = bounds->vMin < bounds->vMax ? bounds->vMin : bounds->vMax, v1 = bounds->vMin < bounds->vMax ? bounds->vMax : bounds->vMin;
    if (bounds->vMin > bounds->vMax) flip = false;
    x0 = static_cast<int>(u0 * w + 0.5f);
    y0 = static_cast<int>(v0 * h + 0.5f);
    pw = static_cast<int>((u1 - u0) * w + 0.5f);
    ph = static_cast<int>((v1 - v0) * h + 0.5f);
    ok = pw > 0 && ph > 0 && x0 + pw <= w && y0 + ph <= h;
  }
  if (ok) {
    GLint was_pack = 0, was_align = 4, was_row = 0;
    gl.GetIntegerv(kPixelPackBufferBinding, &was_pack);
    gl.GetIntegerv(kPackAlignment, &was_align);
    gl.GetIntegerv(kPackRowLength, &was_row);
    gl.PixelStorei(kPackAlignment, 1);
    gl.PixelStorei(kPackRowLength, 0);
    gl.ReadBuffer(kColorAttachment0);
    g_pixels.resize(static_cast<size_t>(pw) * ph * 4);
    LARGE_INTEGER r0, r1;
    QueryPerformanceCounter(&r0);
    PartAdd(kDraw, PartMs(g_frame_start, r0));
    if (thin) {   // (THIN: into our pixel buffer - no wait; taken at the next Submit)
      const size_t bytes = static_cast<size_t>(pw) * ph * 4;
      if (!gl.pbo) gl.GenBuffers(1, &gl.pbo);
      gl.BindBuffer(kPixelPackBuffer, gl.pbo);
      if (gl.pbo_bytes != bytes) {
        gl.BufferData(kPixelPackBuffer, static_cast<ptrdiff_t>(bytes), nullptr, kStreamRead);
        gl.pbo_bytes = bytes;
      }
      gl.ReadPixels(x0, y0, pw, ph, kRgba, kUnsignedByte, nullptr);
      gl.BindBuffer(kPixelPackBuffer, static_cast<GLuint>(was_pack));
    } else if (was_pack == 0) gl.ReadPixels(x0, y0, pw, ph, kRgba, kUnsignedByte, g_pixels.data());
    QueryPerformanceCounter(&r1);
    PartAdd(kRead, PartMs(r0, r1));
    gl.PixelStorei(kPackAlignment, was_align);
    gl.PixelStorei(kPackRowLength, was_row);
    ok = (thin || was_pack == 0) && gl.GetError() == 0;
  }
  gl.BindFramebuffer(kReadFramebuffer, was_read);
  gl.BindFramebuffer(kDrawFramebuffer, was_draw);
  if (!ok) {
    Once(&said_fail, "Submit: the picture could not be read (%d x %d)", w, h);
    return;
  }
  LARGE_INTEGER now;
  QueryPerformanceCounter(&now);
  const uint32_t work_us = g_qpf.QuadPart ? static_cast<uint32_t>((now.QuadPart - g_frame_start.QuadPart) * 1000000 / g_qpf.QuadPart) : 0;
  if (thin) {   // (sent at the next Submit, from the pixel buffer)
    g_pending.on = true;
    g_pending.w = pw, g_pending.h = ph, g_pending.flip = flip, g_pending.work_us = work_us, g_pending.seq = g_drawn_seq;
    memcpy(g_pending.head, g_drawn_head, 48);
    return;
  }
  HandToSender(pw, ph, flip, work_us, g_drawn_seq, g_drawn_head);
}

void HandToSender(int pw, int ph, bool flip, uint32_t work_us, uint32_t seq, const float* head) {
  // THE SENDER (2026-12-18, Goat Up's pace: the game 6.3 ms, our read 1.1, our copy + send 1-2 more - over a 120 Hz
  // frame, so its pictures came now one frame, now two apart): the picture handed to our own thread, which turns it
  // the right way up and sends it while the game draws the next. (The one before still going: waited for here.)
  QueryPerformanceCounter(&g_parts.mark);
  {
    std::unique_lock<std::mutex> lock(g_send_mutex);
    g_send_cv.wait(lock, [] { return !g_send_job; });
    std::swap(g_pixels, g_send_pixels);
    g_send_w = pw, g_send_h = ph, g_send_flip = flip, g_send_flat = false, g_send_work_us = work_us, g_send_seq = seq;
    memcpy(g_send_head, head, 48);
    g_send_job = true;
    if (!g_sender_on) {   // (detached: never joined - the process ends round it)
      g_sender_on = true;
      std::thread(SenderLoop).detach();
    }
  }
  g_send_cv.notify_all();
  LARGE_INTEGER handed;
  QueryPerformanceCounter(&handed);
  PartAdd(kSend, PartMs(g_parts.mark, handed));
  g_parts.mark = handed;
  if (++g_parts.n == 300) {
    const char* names[kParts] = {"waiting for the head", "the game drawing", "read back", "handed to the sender", "the rest (its swap...)"};
    char line[900];
    int at = snprintf(line, sizeof line, "the frame's parts, 300 pictures (head there already: %d):", g_parts.ready);
    for (int p = 0; p < kParts; ++p)
      at += snprintf(line + at, sizeof line - at, "  %s %.2f ms (worst %.2f)", names[p], g_parts.sum[p] / 300.0, g_parts.most[p]);
    at += snprintf(line + at, sizeof line - at, "  [the sender: %.2f ms, worst %.2f]", g_sender_sum.load() / 300.0, g_sender_most.load());
    {   // (the game's own frames a second - its true speed at 120 - and, THIN, the ones drawn but not read)
      static LARGE_INTEGER since{};
      LARGE_INTEGER t;
      QueryPerformanceCounter(&t);
      const int frames = g_game_frames.exchange(0);
      if (since.QuadPart)
        snprintf(line + at, sizeof line - at, "  the game's frames: %.1f a second%s, %d not read", frames / PartMs(since, t) * 1000.0,
                 Thin() ? (g_discard_on ? " (THIN: one read a museum frame, the others not drawn)" : " (THIN: one read a museum frame)") : "", g_thin_skipped);
      since = t;
      g_thin_skipped = 0;
    }
    g_sender_sum = 0, g_sender_most = 0;
    Log("%s", line);
    const LARGE_INTEGER keep = g_parts.mark;
    g_parts = Parts{};
    g_parts.mark = keep;
  }
  if (g_frames_sent == 0) HideWindows();
  if (++g_frames_sent == 1 || g_frames_sent == 300)
    Log("pictures sent: %d (%d x %d, %u us a frame; the eye's place asked %d times)", g_frames_sent, pw, ph, work_us, g_eye_asks);
}

using namespace vr;
#ifdef BLC_OPENVR_1_8
#include "openvr_stubs_1_8.inc"
#else
#include "openvr_stubs.inc"
#endif

void Identity(HmdMatrix34_t* m) {
  memset(m, 0, sizeof *m);
  m->m[0][0] = m->m[1][1] = m->m[2][2] = 1;
}

struct System final : IVRSystemStubs {
  void GetRecommendedRenderTargetSize(uint32_t* w, uint32_t* h) override {
    if (w) *w = g_width;
    if (h) *h = g_height;
  }
  HmdMatrix44_t GetProjectionMatrix(EVREye, float n, float f) override {
    static bool said;
    Once(&said, "GetProjectionMatrix: near %g far %g", n, f);
    HmdMatrix44_t p{};   // OpenVR's: right-handed, depth 0..1
    p.m[0][0] = 1 / g_tan_x;
    p.m[1][1] = 1 / g_tan_y;
    p.m[2][2] = f / (n - f);
    p.m[2][3] = f * n / (n - f);
    p.m[3][2] = -1;
    return p;
  }
  void GetProjectionRaw(EVREye, float* l, float* r, float* t, float* b) override {
    if (l) *l = -g_tan_x;
    if (r) *r = g_tan_x;
    if (t) *t = -g_tan_y;   // (OpenVR's "top" is the negative one)
    if (b) *b = g_tan_y;
  }
  HmdMatrix34_t GetEyeToHeadTransform(EVREye) override {   // one eye: no distance between the two
    HmdMatrix34_t m;
    Identity(&m);
    ++g_eye_asks;
    return m;
  }
  bool GetTimeSinceLastVsync(float* seconds, uint64_t* frame) override {
    if (seconds) *seconds = 0;
    if (frame) *frame = g_frames_sent;
    return true;
  }
  bool IsDisplayOnDesktop() override { return false; }
  void GetDeviceToAbsoluteTrackingPose(ETrackingUniverseOrigin, float, TrackedDevicePose_t* poses, uint32_t count) override {
    FillPoses(poses, count);
  }
  ETrackedDeviceClass GetTrackedDeviceClass(TrackedDeviceIndex_t i) override {
    return i == 0 ? TrackedDeviceClass_HMD : TrackedDeviceClass_Invalid;
  }
  bool IsTrackedDeviceConnected(TrackedDeviceIndex_t i) override { return i == 0; }
  float GetFloatTrackedDeviceProperty(TrackedDeviceIndex_t, ETrackedDeviceProperty prop, ETrackedPropertyError* e) override {
    if (e) *e = TrackedProp_Success;
    static std::atomic<int> said_props{0};   // (each property's first ask logged: what a game reads)
    if (said_props.fetch_add(1) < 24) Log("GetFloatTrackedDeviceProperty: %d", static_cast<int>(prop));
    // THE HEADSET'S RATE (2026-12-19, owner: Polybius "play feels slow, at least 2x slow"): its engine steps its world
    // a headset frame per picture - told 90 while the museum held it to 60 pictures a second, it ran at two thirds.
    // BLC_VR_HZ: the rate the museum holds the game to (vr_game.gd); else 90 as before.
    if (prop == Prop_DisplayFrequency_Float) {
      static const float hz = [] {
        char v[32];
        const float f = GetEnvironmentVariableA("BLC_VR_HZ", v, sizeof v) > 0 ? static_cast<float>(atof(v)) : 90.0f;
        return f >= 30.0f && f <= 480.0f ? f : 90.0f;
      }();
      return hz;
    }
    if (prop == Prop_UserIpdMeters_Float) return 0;
    if (prop == Prop_SecondsFromVsyncToPhotons_Float) return 0;
    if (e) *e = TrackedProp_UnknownProperty;
    return 0;
  }
  uint32_t GetStringTrackedDeviceProperty(TrackedDeviceIndex_t, ETrackedDeviceProperty, char* out, uint32_t size, ETrackedPropertyError* e) override {
    static const char name[] = "The museum";
    if (e) *e = TrackedProp_Success;
    if (out && size >= sizeof name) memcpy(out, name, sizeof name);
    return sizeof name;
  }
  bool PollNextEvent(VREvent_t*, uint32_t) override { return false; }   // (a headset's pause - the dashboard up, the input
  // focus taken - was tried for the museum's pause, 2026-12-17: Minotaur Arcade's engine polls but ignores it; it has
  // its own pause, Y)
  bool IsInputAvailable() override { return true; }
  bool ShouldApplicationPause() override { return false; }

  static void FillPoses(TrackedDevicePose_t* poses, uint32_t count, const float* head = nullptr) {
    if (!poses) return;
    for (uint32_t i = 0; i < count; ++i) memset(&poses[i], 0, sizeof poses[i]);
    if (count == 0) return;
    std::unique_lock<std::mutex> lock(g_view_mutex, std::defer_lock);
    if (!head) {
      lock.lock();
      head = g_head;
    }
    memcpy(poses[0].mDeviceToAbsoluteTracking.m, head, 48);
    poses[0].eTrackingResult = TrackingResult_Running_OK;
    poses[0].bPoseIsValid = true;
    poses[0].bDeviceIsConnected = true;
  }
};

// THE GAME'S OWN CLOCK (2026-12-19, owner: Polybius's speed "fluctuating with framerate changes ... users playing this
// on all sorts of refresh rates, 60 and 144 ... elastic game timing is not acceptable"): Polybius's / Moose Life's
// engine moves by the clock but takes at most ~1/120 s of it a frame - started on the museum's heads (60 a second on
// a 60 Hz screen, or when the museum slowed) it lost time. BLC_VR_GAME_HZ: its frames started on our own steady clock
// at that rate instead (vr_game.gd: 144), whatever the museum's refresh, each with the newest head; the museum shows
// the newest picture each of its frames. Timed: its intro the same with the museum at 120 or 60, and at 120 or 144.
int GameHz() {
  static const int hz = [] {
    char v[32];
    const int f = GetEnvironmentVariableA("BLC_VR_GAME_HZ", v, sizeof v) > 0 ? atoi(v) : 0;
    if (f > 0) Log("the game's frames on our own clock: %d a second (not the museum's)", f);
    return f >= 30 && f <= 480 ? f : 0;
  }();
  return hz;
}

void PaceOwnClock() {
  static LARGE_INTEGER freq, next;
  static bool begun;
  LARGE_INTEGER now;
  QueryPerformanceCounter(&now);
  if (!begun) {
    begun = true;
    QueryPerformanceFrequency(&freq);
    timeBeginPeriod(1);
    next = now;
  }
  // (THIN ON THE DECK: with its window's waits gone the game's own 120 - which was the screen's - is gone too, so the
  // clock holds it to 120, its true speed; 144 stays the ceiling otherwise)
  const LONGLONG period = freq.QuadPart / (Thin() && GameHz() > 120 ? 120 : GameHz());
  next.QuadPart += period;
  if (now.QuadPart - next.QuadPart > period * 4) next = now;   // (fallen far behind - a stall: start again from now)
  for (;;) {   // (slept to within ~1.5 ms, then spun: a steady beat)
    QueryPerformanceCounter(&now);
    const LONGLONG left = next.QuadPart - now.QuadPart;
    if (left <= 0) break;
    const double ms = 1000.0 * static_cast<double>(left) / static_cast<double>(freq.QuadPart);
    if (ms > 1.5) Sleep(static_cast<DWORD>(ms - 1.0));
    else YieldProcessor();
  }
}

struct Compositor final : IVRCompositorStubs {
  ETrackingUniverseOrigin space = TrackingUniverseStanding;
  void SetTrackingSpace(ETrackingUniverseOrigin o) override {
    Log("SetTrackingSpace: %d", static_cast<int>(o));
    space = o;
  }
  ETrackingUniverseOrigin GetTrackingSpace() override { return space; }
  // The frame's start: waits for the museum's next view (its refresh is the headset's), then that is the head.
  EVRCompositorError WaitGetPoses(TrackedDevicePose_t* render, uint32_t render_count, TrackedDevicePose_t* game, uint32_t game_count) override {
    static bool said;
    Once(&said, "WaitGetPoses: the game draws for the headset");
    LARGE_INTEGER w0, w1;
    QueryPerformanceCounter(&w0);
    if (g_parts.mark.QuadPart) PartAdd(kAfter, PartMs(g_parts.mark, w0));
    if (g_linked && GameHz() > 0) PaceOwnClock();
    else if (g_linked) {
      if (WaitForSingleObject(g_view_event, 0) == WAIT_OBJECT_0) ++g_parts.ready;
      else WaitForSingleObject(g_view_event, 50);
    } else Sleep(11);
    QueryPerformanceCounter(&w1);
    PartAdd(kWait, PartMs(w0, w1));
    {   // (the head the game draws for and the one sent back with its picture: one and the same - taken at once)
      std::lock_guard<std::mutex> lock(g_view_mutex);
      memcpy(g_drawn_head, g_head, 48);
      g_drawn_seq = g_view_seq;
    }
    System::FillPoses(render, render_count, g_drawn_head);
    System::FillPoses(game, game_count, g_drawn_head);
    QueryPerformanceCounter(&g_frame_start);
    ++g_game_frames;
    if (g_linked) ThinFrameStart();
    return VRCompositorError_None;
  }
  EVRCompositorError GetLastPoses(TrackedDevicePose_t* render, uint32_t render_count, TrackedDevicePose_t* game, uint32_t game_count) override {
    System::FillPoses(render, render_count);
    System::FillPoses(game, game_count);
    return VRCompositorError_None;
  }
  EVRCompositorError Submit(EVREye eye, const Texture_t* tex, const VRTextureBounds_t* bounds, EVRSubmitFlags flags) override {
    if (eye == Eye_Left && g_linked) SendEye(tex, bounds, flags);
    else if (eye == Eye_Left) {
      static bool said;
      Once(&said, "Submit: an eye's picture came (kind %d) - no museum to send it to", tex ? static_cast<int>(tex->eType) : -1);
    }
    return VRCompositorError_None;
  }
  void PostPresentHandoff() override {}
  bool CanRenderScene() override { return true; }
  bool IsFullscreen() override { return true; }
  float GetFrameTimeRemaining() override { return 0.005f; }
  bool ShouldAppRenderWithLowResources() override { return false; }
};

#ifdef BLC_OPENVR_1_8
// THE GAME'S VR CONTROLS, from the museum's pad (owner 2026-12-20, the holodeck: Moose Life "boots but our controls
// don't work to play it"). Moose Life in VR reads no XInput: its pad is SteamVR input's actions (its
// gilesvr_actions.json - /actions/demo/in/ AnalogInputL / AnalogInputR (vector2), trigright "'A' button", menuright
// "'Y' button", the hands' poses), which these stubs left empty. Answered here: the sticks (it asks for the right one
// alone: either pad stick), A (or the right trigger)
// and Y. The hands' poses: none. Polybius
// asks for none of it (its pad is XInput: xinput.cpp). The 1.8 build only: Minotaur Arcade keeps its stubs.
// ITS PAUSE (owner 2026-12-27: "neither start nor L3 pause the game"). Its text says "Y BUTTON TO PAUSE", but its
// pauser (0x140040be0, called from 0x140040ab0 when a button of its mask 0x2781 is pressed) asks for START - bit 13
// of the buttons (bt eax, 0xd at 0x140040c22 to pause, at 0x140040e3f to play on) - and in VR its pad is two actions
// alone: trigright -> bit 0 (fire), menuright -> bit 3 (0x14008f5c3: in VR its JUMP, whatever the label says), XInput
// skipped (0x14008f6b1). So no button it reads in VR can pause it.
// (Two tries the same day: the pauser's tests turned to bit 3 and menuright given Start - it paused only with A held,
// the mask; the mask's gate opened as well - it paused, and "we've lost the jump button": bit 3 was the jump.)
// NOW, NOTHING OF THE GAME'S CODE CHANGED: its VR input (0x14008f320) clears its pad's buttons ([pad + 0x1a0], pad =
// [0x1401b6e98]; 0x14008f4da), asks for trigright, then menuright, and puts each one's bit in beside the rest. As it
// asks for menuright, the pad's Start is put into that word as its own bit 13 - what its XInput code would have made
// of it (0x14008f7ff). menuright is Y again, as it was.
// AND THE JUMP (owner, the same day: "still not working - fire, pause and movement work. Let's put jump on X/Square
// anyway"): menuright's bit 3 is not its jump after all (pressed, in the log, and no jump). The flat game's jump is
// B - its bit 1 (0x14008f7fc: XInput's B -> 2) - which nothing in VR sets. Put in the same way: the pad's X (Square)
// or B -> bit 1. The d-pad too (-> 0x80 / 0x400 / 0x100 / 0x200: the pause's "UP/DOWN/LEFT/RIGHT MORE OPTIONS").
uint32_t* g_moose_buttons_at = nullptr;   // (where the game's pad pointer is; null: not that Moose Life)
void MoosePause() {
  auto* base = reinterpret_cast<uint8_t*>(GetModuleHandleW(nullptr));
  static const uint8_t bt13[4] = {0x0f, 0xba, 0xe0, 0x0d};                    // bt eax, 0xd
  static const uint8_t clear[6] = {0x89, 0xb3, 0xa0, 0x01, 0x00, 0x00};       // mov [rbx + 0x1a0], esi
  static const uint8_t pad[7] = {0x48, 0x8b, 0x1d, 0x4d, 0x7b, 0x12, 0x00};   // mov rbx, [0x1401b6e98]
  struct Check { uint32_t rva; const uint8_t* is; size_t n; };
  const Check checks[] = {{0x40c22, bt13, 4}, {0x40e3f, bt13, 4}, {0x8f4da, clear, 6}, {0x8f344, pad, 7}};
  MEMORY_BASIC_INFORMATION mi{};
  for (const Check& c : checks)
    if (!VirtualQuery(base + c.rva, &mi, sizeof mi) || mi.State != MEM_COMMIT || memcmp(base + c.rva, c.is, c.n) != 0) {
      Log("the pause: not the Moose Life this was made for - no pause from the pad");
      return;
    }
  g_moose_buttons_at = reinterpret_cast<uint32_t*>(base + 0x1b6e98);
  Log("the pause: Start, the jump: X / B - put into the game's own buttons as it reads its VR pad");
}
// (called as the game asks for menuright, on its own thread, between its clearing of the word and its use)
void MooseButtons(uint32_t b) {   // (b: SDL's buttons)
  if (!g_moose_buttons_at) return;
  uint32_t more = 0;
  if (b & 0x40u) more |= 0x2000u;          // Start: its pause
  if (b & (4u | 2u)) more |= 2u;           // X (Square) or B: its jump
  if (b & (1u << 11)) more |= 0x80u;       // the d-pad: up, down, left, right
  if (b & (1u << 12)) more |= 0x400u;
  if (b & (1u << 13)) more |= 0x100u;
  if (b & (1u << 14)) more |= 0x200u;
  auto* pad = *reinterpret_cast<uint8_t**>(g_moose_buttons_at);
  if (pad && more) *reinterpret_cast<uint32_t*>(pad + 0x1a0) |= more;
}
struct Input final : IVRInputStubs {
  enum Kind { kOther, kStickL, kStickR, kFire, kMenu };
  std::vector<std::string> names;
  bool last[64] = {};
  float last_x[64] = {}, last_y[64] = {};
  static Kind KindOf(const std::string& n) {
    auto has = [&](const char* s) { return n.find(s) != std::string::npos; };
    if (has("AnalogInputL")) return kStickL;
    if (has("AnalogInputR")) return kStickR;
    if (has("trigright")) return kFire;
    if (has("menuright")) return kMenu;
    return kOther;
  }
  Kind KindOf(VRActionHandle_t h) const { return h >= 1 && h <= names.size() ? KindOf(names[h - 1]) : kOther; }
  EVRInputError SetActionManifestPath(const char* path) override {
    Log("IVRInput: the game's actions %s - answered from the museum's pad", path ? path : "(none)");
    MoosePause();
    return VRInputError_None;
  }
  EVRInputError GetActionSetHandle(const char*, VRActionSetHandle_t* h) override {
    if (h) *h = 1;
    return VRInputError_None;
  }
  EVRInputError GetActionHandle(const char* name, VRActionHandle_t* h) override {
    if (!name || !h) return VRInputError_InvalidHandle;
    for (size_t i = 0; i < names.size(); ++i)
      if (names[i] == name) { *h = i + 1; return VRInputError_None; }
    if (names.size() >= 63) return VRInputError_InvalidHandle;
    names.push_back(name);
    *h = names.size();
    static const char* what[] = {"nothing", "the left stick", "the right stick", "A / the right trigger", "Y"};
    Log("IVRInput: action %s -> %s", name, what[KindOf(name)]);
    return VRInputError_None;
  }
  EVRInputError UpdateActionState(VRActiveActionSet_t*, uint32_t, uint32_t) override { return VRInputError_None; }
  EVRInputError GetDigitalActionData(VRActionHandle_t action, InputDigitalActionData_t* d, uint32_t size,
                                     VRInputValueHandle_t) override {
    if (!d || size < sizeof *d) return VRInputError_InvalidParam;
    memset(d, 0, sizeof *d);
    uint32_t b = 0;
    int16_t a[6] = {};
    const bool live = BLC_VR_Pad_(&b, a);
    const Kind k = KindOf(action);
    bool on = false;
    if (k == kFire) on = (b & 1u) != 0 || a[5] > 16000;   // (SDL's A; the right trigger past half)
    else if (k == kMenu) {
      on = (b & 8u) != 0;                                 // (SDL's Y)
      if (live) MooseButtons(b);                          // (Start: its pause; X / B: its jump - MoosePause)
    }
    const size_t i = action < 64 ? size_t(action) : 0;
    d->bActive = live && k != kOther;
    d->activeOrigin = 1;
    d->bState = on;
    d->bChanged = on != last[i];
    static int told = 0, told_menu = 0;
    if (d->bChanged && (k == kMenu ? told_menu++ < 12 : told++ < 6)) {
      Log("IVRInput: %s %s", names[action - 1].c_str(), on ? "pressed" : "let go");
    }
    last[i] = on;
    return VRInputError_None;
  }
  EVRInputError GetAnalogActionData(VRActionHandle_t action, InputAnalogActionData_t* d, uint32_t size,
                                    VRInputValueHandle_t) override {
    if (!d || size < sizeof *d) return VRInputError_InvalidParam;
    memset(d, 0, sizeof *d);
    uint32_t b = 0;
    int16_t a[6] = {};
    const bool live = BLC_VR_Pad_(&b, a);
    const Kind k = KindOf(action);
    if (k == kStickL || k == kStickR) {
      // (Moose Life asks for the right hand's stick alone - its controller does it all: here the pad's stick pushed
      // further, left or right, so either stick plays)
      auto mag = [&](int o) { return float(a[o]) * a[o] + float(a[o + 1]) * a[o + 1]; };
      const int o = mag(0) >= mag(2) ? 0 : 2;
      d->x = (std::max)(-1.0f, a[o] / 32767.0f);
      d->y = (std::max)(-1.0f, -a[o + 1] / 32767.0f);   // (SDL's down is positive; a stick's up here)
    }
    const size_t i = action < 64 ? size_t(action) : 0;
    d->bActive = live && (k == kStickL || k == kStickR);
    d->activeOrigin = 1;
    d->deltaX = d->x - last_x[i];
    d->deltaY = d->y - last_y[i];
    last_x[i] = d->x;
    last_y[i] = d->y;
    return VRInputError_None;
  }
  EVRInputError GetPoseActionDataRelativeToNow(VRActionHandle_t, ETrackingUniverseOrigin, float, InputPoseActionData_t* d,
                                               uint32_t size, VRInputValueHandle_t) override {
    if (d && size >= sizeof *d) memset(d, 0, sizeof *d);
    return VRInputError_None;
  }
  EVRInputError GetPoseActionDataForNextFrame(VRActionHandle_t, ETrackingUniverseOrigin, InputPoseActionData_t* d,
                                              uint32_t size, VRInputValueHandle_t) override {
    if (d && size >= sizeof *d) memset(d, 0, sizeof *d);
    return VRInputError_None;
  }
  // (the pad as BLC_VR_Pad gives it)
  static bool BLC_VR_Pad_(uint32_t* buttons, int16_t* axes) {
    const bool live = g_linked && g_playing;
    *buttons = live ? g_buttons : 0;
    for (int i = 0; i < 6; ++i) axes[i] = live ? g_axes[i] : 0;
    return live;
  }
};
#else
using Input = IVRInputStubs;
#endif

System g_system;
Compositor g_compositor;
Input g_input;
uint32_t g_token = 0;

void Start() {
  static bool started;
  if (started) return;
  started = true;
  QueryPerformanceFrequency(&g_qpf);
  char value[512];
  OpenLog();
  Log("the museum's OpenVR (the Bootleg Llamasoft Collection): a VR game as an exhibit");
  {  // (under Wine - the Steam Deck, 2026-12-21: which of each DLL the game has - ours beside it, or Wine's own)
    typedef const char*(__cdecl * WineVersion)();
    HMODULE nt = GetModuleHandleW(L"ntdll.dll");
    WineVersion wv = nt ? reinterpret_cast<WineVersion>(GetProcAddress(nt, "wine_get_version")) : nullptr;
    Log("under Wine: %s", wv ? wv() : "no");
    for (const wchar_t* name : {L"xinput1_4.dll", L"opengl32.dll", L"openvr_api.dll"}) {
      wchar_t path[MAX_PATH] = L"(not loaded)";
      if (HMODULE m = GetModuleHandleW(name)) GetModuleFileNameW(m, path, MAX_PATH);
      Log("  %ls: %ls", name, path);
    }
  }
  if (GetEnvironmentVariableA("BLC_VR_VIEW", value, sizeof value) > 0) {
    int w = 0, h = 0;
    float fov = 0;
    if (sscanf(value, "%d,%d,%f", &w, &h, &fov) == 3 && w >= 64 && h >= 64 && fov > 5 && fov < 170) {
      g_width = w;
      g_height = h;
      g_tan_y = std::tan(fov * 0.5f * 3.14159265f / 180);
      g_tan_x = g_tan_y * w / h;
    }
  }
  g_hide = GetEnvironmentVariableA("BLC_VR_HIDE", value, sizeof value) > 0 && value[0] == '1';
  Log("the view: %d x %d, tangents %.4f x %.4f", g_width, g_height, g_tan_x, g_tan_y);
  g_view_event = CreateEventW(nullptr, FALSE, FALSE, nullptr);
  g_tick_event = CreateEventW(nullptr, FALSE, FALSE, nullptr);
  if (GetEnvironmentVariableA("BLC_VR_EXHIBIT", value, sizeof value) > 0 && atoi(value) > 0) {
    WSADATA wsa;
    WSAStartup(MAKEWORD(2, 2), &wsa);
    std::thread(ReadLoop, atoi(value)).detach();
    std::thread(VolumeLoop).detach();
  } else {
    Log("no BLC_VR_EXHIBIT: a headset nobody wears");
  }
}

// ---- the flat mode (BLC_VR_FLAT) ----
void Start();
bool HookImport(const char* dll, const char* name, void* hook, void** real) {
  auto* base = reinterpret_cast<uint8_t*>(GetModuleHandleW(nullptr));
  auto* nt = reinterpret_cast<IMAGE_NT_HEADERS*>(base + reinterpret_cast<IMAGE_DOS_HEADER*>(base)->e_lfanew);
  const auto& dir = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_IMPORT];
  if (!dir.VirtualAddress) return false;
  for (auto* imp = reinterpret_cast<IMAGE_IMPORT_DESCRIPTOR*>(base + dir.VirtualAddress); imp->Name; ++imp) {
    if (_stricmp(reinterpret_cast<char*>(base + imp->Name), dll) != 0) continue;
    auto* names = reinterpret_cast<IMAGE_THUNK_DATA*>(base + (imp->OriginalFirstThunk ? imp->OriginalFirstThunk : imp->FirstThunk));
    auto* slots = reinterpret_cast<IMAGE_THUNK_DATA*>(base + imp->FirstThunk);
    for (; names->u1.AddressOfData; ++names, ++slots) {
      if (IMAGE_SNAP_BY_ORDINAL(names->u1.Ordinal)) continue;
      if (strcmp(reinterpret_cast<IMAGE_IMPORT_BY_NAME*>(base + names->u1.AddressOfData)->Name, name) != 0) continue;
      DWORD old = 0;
      VirtualProtect(&slots->u1.Function, sizeof(void*), PAGE_READWRITE, &old);
      if (real) *real = reinterpret_cast<void*>(slots->u1.Function);
      slots->u1.Function = reinterpret_cast<ULONG_PTR>(hook);
      VirtualProtect(&slots->u1.Function, sizeof(void*), old, &old);
      return true;
    }
  }
  return false;
}

// THE SHADERS THE DRIVER REFUSES, SAID (2026-12-21: Gridrunner's picture shrank on the Deck for a shader Mesa refused
// and NVIDIA took - only Minotaur Arcade's own GL fix said so). The game's wglGetProcAddress is ours: each shader or
// program that fails is logged, and their count with the first picture. Nothing is changed.
using GetProcFn = PROC(WINAPI*)(LPCSTR);
using GlObjectFn = void(WINAPI*)(GLuint);
using GlObjectivFn = void(WINAPI*)(GLuint, GLenum, GLint*);
using GlObjectLogFn = void(WINAPI*)(GLuint, GLsizei, GLsizei*, char*);
GetProcFn g_get_proc = nullptr;
GlObjectFn g_compile = nullptr, g_link = nullptr;
int g_compiled = 0, g_programs = 0, g_refused = 0;
void SayRefused(const char* what, GLuint id, const char* iv, GLenum status, const char* log) {
  const auto get = reinterpret_cast<GlObjectivFn>(g_get_proc(iv));
  const auto text = reinterpret_cast<GlObjectLogFn>(g_get_proc(log));
  GLint ok = 1;
  if (get) get(id, status, &ok);
  if (ok) return;
  char info[400] = {};
  if (text) text(id, sizeof info, nullptr, info);
  if (++g_refused <= 40) Log("THE DRIVER REFUSED %s %u: %s", what, id, info);
}
void WINAPI CompileHook(GLuint id) {
  ++g_compiled;
  g_compile(id);
  SayRefused("shader", id, "glGetShaderiv", 0x8B81, "glGetShaderInfoLog");
}
void WINAPI LinkHook(GLuint id) {
  ++g_programs;
  g_link(id);
  SayRefused("program", id, "glGetProgramiv", 0x8B82, "glGetProgramInfoLog");
}
PROC WINAPI GetProcHook(LPCSTR name) {
  PROC p = g_get_proc(name);
  if (!p || reinterpret_cast<ULONG_PTR>(name) <= 0xFFFF) return p;
  if (strcmp(name, "glCompileShader") == 0) {
    g_compile = reinterpret_cast<GlObjectFn>(p);
    return reinterpret_cast<PROC>(&CompileHook);
  }
  if (strcmp(name, "glLinkProgram") == 0) {
    g_link = reinterpret_cast<GlObjectFn>(p);
    return reinterpret_cast<PROC>(&LinkHook);
  }
  return p;
}
void WatchShaders() { HookImport("OPENGL32.dll", "wglGetProcAddress", reinterpret_cast<void*>(&GetProcHook), reinterpret_cast<void**>(&g_get_proc)); }
BOOL WINAPI NoClipCursor(const RECT*) { return TRUE; }
BOOL WINAPI NoSetCursorPos(int, int) { return TRUE; }

bool g_flat = false;
// BLC_VR_FLAT=2 (the arcade's Akka Arrh, I, Robot, 2026-12-17): the game keeps its window's size - they draw at the
// size they chose (the screen's: 3840 x 2160 here) whatever the window becomes - and its picture is scaled down to the
// view's size on the GPU before it is read. The window is only moved off the screen.
bool g_keep_size = false;
HWND g_game_window = nullptr;
// (GLFW asks GetActiveWindow whether its window has the focus - and these games pause without it; the museum keeps
// the keyboard: the game is told its window is the active one - src/exhibit_front.h, told the window here)
// (and they open in fullscreen, where GLFW minimises its window when the focus goes - the museum has it at once: the
// game drew one picture and stopped. Its minimising is ignored (exhibit_front.h), it is told it is not minimised, and
// the messages of the focus going are not passed on)
BOOL WINAPI IsIconicHook(HWND w) { return w == g_game_window ? FALSE : IsIconic(w); }
WNDPROC g_game_proc = nullptr;
LRESULT CALLBACK KeepFocusProc(HWND w, UINT m, WPARAM wp, LPARAM lp) {
  if (m == WM_KILLFOCUS || (m == WM_ACTIVATE && LOWORD(wp) == WA_INACTIVE) || (m == WM_ACTIVATEAPP && !wp) ||
      (m == WM_SIZE && wp == SIZE_MINIMIZED))
    return 0;
  return CallWindowProcW(g_game_proc, w, m, wp, lp);
}
using SwapFn = BOOL(WINAPI*)(HDC);
SwapFn g_swap = nullptr;
// (THIN ON THE DECK, above: in VR the game's own window - its mirror, hidden - is not swapped while THIN)
SwapFn g_vr_swap = nullptr;
// (Tried on the Deck, 2026-12-21: swapped in alternate minutes - 58 frames a second swapped, 120 not; Gridrunner's
// picture shrank both ways: a shader Mesa refuses, glfix.cpp's Instancing2.vert.)
BOOL WINAPI VrSwapHook(HDC dc) {
  if (g_linked && GameHz() > 0 && Thin()) {
    static bool said;
    Once(&said, "THIN: the game's window no longer swapped (nobody sees it; its swap waited for the screen)");
    if (gl.ok) gl.Flush();
    return TRUE;
  }
  return g_vr_swap ? g_vr_swap(dc) : FALSE;
}
BOOL WINAPI SwapHook(HDC dc) {
  static bool sized, said;
  HWND w = WindowFromDC(dc);
  if (w && !sized) {   // the window: the view's size inside, off the screen
    sized = true;
    RECT was{};
    GetClientRect(w, &was);
    GLint vp[4] = {};
    if (LoadGl()) gl.GetIntegerv(0x0BA2, vp);   // GL_VIEWPORT
    Log("flat: the game's window was %d x %d inside, its viewport %d,%d %d x %d", int(was.right), int(was.bottom),
        vp[0], vp[1], vp[2], vp[3]);
    g_game_window = w;
    exhibit_front::SetGameWindow(w);
    if (g_keep_size) {
      g_game_proc = reinterpret_cast<WNDPROC>(SetWindowLongPtrW(w, GWLP_WNDPROC, reinterpret_cast<LONG_PTR>(&KeepFocusProc)));
      ShowWindow(w, SW_SHOWNOACTIVATE);   // (if it was minimised already: restored, not activated)
      SetWindowPos(w, HWND_BOTTOM, -32000, -32000, 0, 0, SWP_NOSIZE | SWP_NOACTIVATE);
      Log("flat: the game's window kept its size, off the screen; its picture scaled to %d x %d", g_width, g_height);
    } else {
      RECT r{0, 0, g_width, g_height};
      AdjustWindowRectEx(&r, static_cast<DWORD>(GetWindowLongW(w, GWL_STYLE)), FALSE, static_cast<DWORD>(GetWindowLongW(w, GWL_EXSTYLE)));
      SetWindowPos(w, HWND_BOTTOM, -32000, -32000, r.right - r.left, r.bottom - r.top, SWP_NOACTIVATE);
      Log("flat: the game's window made %d x %d inside, off the screen", g_width, g_height);
    }
  }
  if (!g_linked) return g_swap(dc);
  if (w) told_mouse::Step(w);
  // (THE FRAME'S PARTS, flat: the game's own work = from our last return to this swap; then ours)
  LARGE_INTEGER f0;
  QueryPerformanceCounter(&f0);
  if (g_parts.mark.QuadPart) PartAdd(kDraw, PartMs(g_parts.mark, f0));
  RECT c{};
  GetClientRect(w, &c);
  int pw = c.right, ph = c.bottom;
  if (LoadGl() && pw > 0 && ph > 0) {
    GLint was_read = 0, was_draw = 0, was_pack = 0, was_align = 4, was_row = 0;
    gl.GetIntegerv(kReadFramebufferBinding, &was_read);
    gl.GetIntegerv(kDrawFramebufferBinding, &was_draw);
    gl.GetIntegerv(kPixelPackBufferBinding, &was_pack);
    gl.GetIntegerv(kPackAlignment, &was_align);
    gl.GetIntegerv(kPackRowLength, &was_row);
    gl.BindFramebuffer(kReadFramebuffer, 0);
    gl.ReadBuffer(0x0405);   // GL_BACK
    if (g_keep_size && (pw != g_width || ph != g_height)) {   // (scaled down to the view's size first: BLC_VR_FLAT=2)
      if (!gl.flat_fbo || gl.flat_w != g_width || gl.flat_h != g_height) {
        GLint was_tex = 0;
        gl.GetIntegerv(kTextureBinding2D, &was_tex);
        if (!gl.flat_fbo) gl.GenFramebuffers(1, &gl.flat_fbo);
        if (!gl.flat_tex) gl.GenTextures(1, &gl.flat_tex);
        gl.BindTexture(kTexture2D, gl.flat_tex);
        gl.TexImage2D(kTexture2D, 0, static_cast<GLint>(kRgba8), g_width, g_height, 0, kRgba, kUnsignedByte, nullptr);
        gl.BindTexture(kTexture2D, static_cast<GLuint>(was_tex));
        gl.BindFramebuffer(kDrawFramebuffer, gl.flat_fbo);
        gl.FramebufferTexture2D(kDrawFramebuffer, kColorAttachment0, kTexture2D, gl.flat_tex, 0);
        gl.flat_w = g_width, gl.flat_h = g_height;
        Log("flat: the scaling target %d x %d %s", g_width, g_height,
            gl.CheckFramebufferStatus(kDrawFramebuffer) == kFramebufferComplete ? "ready" : "NOT COMPLETE");
      }
      while (gl.GetError() != 0) {}   // (the game's own, not ours)
      static int probes = 0;
      if (probes < 5 && (g_frames_sent % 200) == 0) {   // (what the window holds: its middle pixel)
        ++probes;
        uint8_t px[4] = {};
        gl.ReadPixels(pw / 2, ph / 2, 1, 1, kRgba, kUnsignedByte, px);
        GLint rb = 0, db = 0;
        gl.GetIntegerv(0x0C02, &rb);   // GL_READ_BUFFER
        gl.GetIntegerv(kDrawFramebufferBinding, &db);
        Log("flat: frame %d, the window's middle %d %d %d (read buffer 0x%x, the game's draw framebuffer %d, error 0x%x)",
            g_frames_sent, px[0], px[1], px[2], rb, was_draw, gl.GetError());
      }
      // (a multisampled picture can't be scaled in one go: resolved at its own size first)
      GLint samples = 0;
      gl.GetIntegerv(0x80A9, &samples);   // GL_SAMPLES (of the window's framebuffer)
      static bool said_samples = false;
      if (!said_samples) said_samples = true, Log("flat: the game's window has %d samples", samples);
      if (samples > 0) {
        if (!gl.full_fbo || gl.full_w != pw || gl.full_h != ph) {
          GLint was_tex = 0;
          gl.GetIntegerv(kTextureBinding2D, &was_tex);
          if (!gl.full_fbo) gl.GenFramebuffers(1, &gl.full_fbo);
          if (!gl.full_tex) gl.GenTextures(1, &gl.full_tex);
          gl.BindTexture(kTexture2D, gl.full_tex);
          gl.TexImage2D(kTexture2D, 0, static_cast<GLint>(kRgba8), pw, ph, 0, kRgba, kUnsignedByte, nullptr);
          gl.BindTexture(kTexture2D, static_cast<GLuint>(was_tex));
          gl.BindFramebuffer(kDrawFramebuffer, gl.full_fbo);
          gl.FramebufferTexture2D(kDrawFramebuffer, kColorAttachment0, kTexture2D, gl.full_tex, 0);
          gl.full_w = pw, gl.full_h = ph;
        }
        gl.BindFramebuffer(kDrawFramebuffer, gl.full_fbo);
        gl.BlitFramebuffer(0, 0, pw, ph, 0, 0, pw, ph, kColorBufferBit, kNearest);
        gl.BindFramebuffer(kReadFramebuffer, gl.full_fbo);
        gl.ReadBuffer(kColorAttachment0);
      }
      gl.BindFramebuffer(kDrawFramebuffer, gl.flat_fbo);
      gl.BlitFramebuffer(0, 0, pw, ph, 0, 0, g_width, g_height, kColorBufferBit, 0x2601);   // (GL_LINEAR)
      static bool said_err = false;
      if (const GLenum e = gl.GetError(); e && !said_err) said_err = true, Log("flat: the scaling: GL error 0x%x", e);
      gl.BindFramebuffer(kDrawFramebuffer, static_cast<GLuint>(was_draw));
      gl.BindFramebuffer(kReadFramebuffer, gl.flat_fbo);
      gl.ReadBuffer(kColorAttachment0);
      pw = g_width, ph = g_height;
    }
    // THE FLAT GAMES' PACE (2026-12-18, Polybius ~100 of the museum's 120): each picture went out numbered 0 - the
    // museum's steady take waited 2 ms in every frame for one numbered after it, and showed them as they came - and was
    // copied and sent on the game's own thread. Now numbered with the museum's tick the frame began at, and handed to
    // the sender, as SendEye's are; the game paced by the museum's ticks (below). (Tried: the read started into a
    // pixel-pack buffer and taken after the next tick - the light games' pictures came a frame later, Polybius's no
    // sooner: its GPU work is its own, the museum's on low made no difference.)
    gl.PixelStorei(kPackAlignment, 1);
    gl.PixelStorei(kPackRowLength, 0);
    g_pixels.resize(static_cast<size_t>(pw) * ph * 4);
    while (gl.GetError() != 0) {}
    if (was_pack == 0) gl.ReadPixels(0, 0, pw, ph, kRgba, kUnsignedByte, g_pixels.data());
    const bool ok = was_pack == 0 && gl.GetError() == 0;
    gl.PixelStorei(kPackAlignment, was_align);
    gl.PixelStorei(kPackRowLength, was_row);
    gl.BindFramebuffer(kReadFramebuffer, was_read);
    LARGE_INTEGER f1;
    QueryPerformanceCounter(&f1);
    PartAdd(kRead, PartMs(f0, f1));
    const uint32_t own_tick = g_flat_tick;
    if (ok) {
      {
        std::unique_lock<std::mutex> lock(g_send_mutex);
        g_send_cv.wait(lock, [] { return !g_send_job; });
        std::swap(g_pixels, g_send_pixels);
        g_send_w = pw, g_send_h = ph, g_send_flip = true, g_send_flat = true;
        g_send_work_us = static_cast<uint32_t>(PartMs(g_parts.mark.QuadPart ? g_parts.mark : f0, f1) * 1000);
        g_send_seq = own_tick;
        g_send_job = true;
        if (!g_sender_on) {
          g_sender_on = true;
          std::thread(SenderLoop).detach();
        }
      }
      g_send_cv.notify_all();
      LARGE_INTEGER f2;
      QueryPerformanceCounter(&f2);
      PartAdd(kSend, PartMs(f1, f2));
      if (++g_frames_sent == 1 || g_frames_sent % 300 == 0) {
        GLint vp[4] = {};
        gl.GetIntegerv(0x0BA2, vp);
        Log("flat: pictures sent: %d (%d x %d; the game's viewport %d,%d %d x %d)", g_frames_sent, pw, ph, vp[0], vp[1], vp[2], vp[3]);
      }
    } else {
      Once(&said, "flat: the picture could not be read (%d x %d)", pw, ph);
    }
  }
  // (not swapped: nobody sees this window) - held to the museum's frames: the next frame begun when its next tick has
  // come (at once if one came while this one was drawn - it is late), so one picture a museum frame, made from the pad
  // that tick brought. (No tick for 50 ms - the museum paused or loading: on, at that pace.)
  LARGE_INTEGER s1, now;
  QueryPerformanceCounter(&s1);
  intro_skip::Pictured();
  // (its intros running fast: unpaced, sooner still - paced, as from the launcher, Akka Arrh's title came at 3 s and
  // I, Robot's at 4; unpaced 2-3 and 1.5)
  if (!intro_skip::Fast()) WaitForSingleObject(g_tick_event, 50);
  g_flat_tick = g_tick_seq.load();
  QueryPerformanceCounter(&now);
  PartAdd(kWait, PartMs(s1, now));
  g_parts.mark = now;
  if (++g_parts.n == 300) {
    const char* names[kParts] = {"waiting for the museum's tick", "the game's own work", "scaled + read back", "handed to the sender", "-"};
    char line[700];
    int at = snprintf(line, sizeof line, "flat: the frame's parts, 300 pictures:");
    for (int p = 0; p < kAfter; ++p)
      at += snprintf(line + at, sizeof line - at, "  %s %.2f ms (worst %.2f)", names[p], g_parts.sum[p] / 300.0, g_parts.most[p]);
    snprintf(line + at, sizeof line - at, "  [the sender: %.2f ms, worst %.2f]", g_sender_sum.load() / 300.0, g_sender_most.load());
    g_sender_sum = 0, g_sender_most = 0;
    Log("%s", line);
    const LARGE_INTEGER keep = g_parts.mark;
    g_parts = Parts{};
    g_parts.mark = keep;
  }
  return TRUE;
}

// The game's own launcher (Llamasoft's dialog: Normal / VR Mode / 3DTV - Polybius shows it whatever its command
// line says): as an exhibit its "VR Mode" button (flat: "Normal") is pressed for the visitor, the dialog never seen.
void PressVrMode() {
  HookImport("USER32.dll", "ClipCursor", reinterpret_cast<void*>(&NoClipCursor), nullptr);
  HookImport("USER32.dll", "SetCursorPos", reinterpret_cast<void*>(&NoSetCursorPos), nullptr);
  char flat[8];
  g_flat = GetEnvironmentVariableA("BLC_VR_FLAT", flat, sizeof flat) > 0 && (flat[0] == '1' || flat[0] == '2');
  g_keep_size = g_flat && flat[0] == '2';
  if (g_flat) {   // (the museum's mouse: told_mouse.h)
    told_mouse::g_say = [](const char* s) { Log("%s", s); };
    HookImport("USER32.dll", "SetCursorPos", reinterpret_cast<void*>(&told_mouse::SetHook), nullptr);
    HookImport("USER32.dll", "GetCursorPos", reinterpret_cast<void*>(&told_mouse::GetHook), nullptr);
  }
  if (g_flat) {
    Start();
    Log("%s", intro_skip::Said());
    timeBeginPeriod(1);
    if (g_keep_size) {   // (GetActiveWindow and ShowWindow: exhibit_front.h's, for every game)
      const bool c = HookImport("USER32.dll", "IsIconic", reinterpret_cast<void*>(&IsIconicHook), nullptr);
      Log("flat: the game kept thinking it is not minimised: IsIconic %s", c ? "ours" : "NOT FOUND");
    }
    const bool ok = HookImport("GDI32.dll", "SwapBuffers", reinterpret_cast<void*>(&SwapHook), reinterpret_cast<void**>(&g_swap));
    Log("flat: the game's own flat mode is the exhibit; SwapBuffers %s", ok ? "is ours" : "NOT FOUND - no pictures");
  }
  for (int tries = 0; tries < 300; ++tries) {
    Sleep(100);
    HWND button = nullptr;
    EnumWindows([](HWND w, LPARAM out) -> BOOL {
      DWORD p = 0;
      GetWindowThreadProcessId(w, &p);
      char cls[32] = "";
      GetClassNameA(w, cls, sizeof cls);
      if (p != GetCurrentProcessId() || strcmp(cls, "#32770") != 0) return TRUE;
      SetWindowPos(w, HWND_BOTTOM, -32000, -32000, 0, 0, SWP_NOSIZE | SWP_NOACTIVATE);
      EnumChildWindows(w, [](HWND c, LPARAM out2) -> BOOL {
        char text[64] = "";
        GetWindowTextA(c, text, sizeof text);
        if (strcmp(text, g_flat ? "Normal" : "VR Mode") == 0) *reinterpret_cast<HWND*>(out2) = c;
        return TRUE;
      }, out);
      return TRUE;
    }, reinterpret_cast<LPARAM>(&button));
    if (button) {
      Sleep(300);
      // (the dialog is told its button was clicked - a BM_CLICK is ignored while the dialog is not the active
      // window, and exhibit_front.h sees that it never is)
      PostMessageW(GetParent(button), WM_COMMAND, MAKEWPARAM(GetDlgCtrlID(button), BN_CLICKED), reinterpret_cast<LPARAM>(button));
      Log("the game's launcher: \"%s\" pressed", g_flat ? "Normal" : "VR Mode");
      return;
    }
  }
}

}  // namespace

// The game's windows never take the keyboard (owner 2026-12-16: "its window takes focus and I need to click the
// museum"; 2026-12-18: "coming in and out of the Goatup area, we get focus loss ... it was pressing buttons on this
// terminal window"): src/exhibit_front.h, before the game makes a window - the museum's window from BLC_VR_FRONT.
// (Was: a thread giving the front back 50 ms after one of ours took it.)
BOOL WINAPI DllMain(HINSTANCE, DWORD reason, LPVOID) {
  char value[16];
  if (reason == DLL_PROCESS_ATTACH && GetEnvironmentVariableA("BLC_VR_EXHIBIT", value, sizeof value) > 0) {
    OpenLog();   // (from the start: the Deck's Goat Up stopped before VR - its window lines were lost, 2026-12-21)
    Log("loaded in the game (the stand-in, beside it)");
    WatchShaders();
    exhibit_front::Install([](const char* s) { Log("%s", s); });
    intro_skip::Install([](const char* s) { Log("%s", s); });   // (its intros and warnings: src/intro_skip.h)
    told_screen::Install(HookImport, [](const char* s) { Log("%s", s); });
    std::thread(PressVrMode).detach();
  } else if (reason == DLL_PROCESS_ATTACH) {
    if (HANDLE t = CreateThread(nullptr, 0, &session_level::UnmuteLeftover, nullptr, 0, nullptr)) CloseHandle(t);
  }
  return TRUE;
}

// ---- what the game's openvr.h calls ----
extern "C" {

// The museum's pad, for our xinput1_4.dll (xinput.cpp): SDL's button bits and six axes. False: nobody is playing.
__declspec(dllexport) bool BLC_VR_Pad(uint32_t* buttons, int16_t* axes) {
  const bool live = g_linked && g_playing;
  *buttons = live ? g_buttons : 0;
  for (int i = 0; i < 6; ++i) axes[i] = live ? g_axes[i] : 0;
  return live;
}

__declspec(dllexport) uint32_t VR_InitInternal2(vr::EVRInitError* error, vr::EVRApplicationType type, const char*) {
  Start();
  static bool hooked;
  if (!hooked && !g_flat && GameHz() > 0) {   // (THIN ON THE DECK: the game's window swap, ours - VrSwapHook)
    hooked = true;
    const bool ok = HookImport("GDI32.dll", "SwapBuffers", reinterpret_cast<void*>(&VrSwapHook), reinterpret_cast<void**>(&g_vr_swap));
    Log("the game's window: SwapBuffers %s", ok ? "ours (not swapped while THIN)" : "not imported (left as it is)");
  }
  Log("VR_InitInternal: application type %d", static_cast<int>(type));
  if (error) *error = vr::VRInitError_None;
  return ++g_token;
}
__declspec(dllexport) uint32_t VR_InitInternal(vr::EVRInitError* error, vr::EVRApplicationType type) {
  return VR_InitInternal2(error, type, nullptr);
}
__declspec(dllexport) void VR_ShutdownInternal() { Log("VR_ShutdownInternal"); }
__declspec(dllexport) bool VR_IsHmdPresent() { return true; }
__declspec(dllexport) bool VR_IsRuntimeInstalled() { return true; }
__declspec(dllexport) uint32_t VR_GetInitToken() { return g_token; }
__declspec(dllexport) bool VR_IsInterfaceVersionValid(const char* version) {
  Start();
  const bool ok = version && (strcmp(version, vr::IVRSystem_Version) == 0 || strcmp(version, vr::IVRCompositor_Version) == 0 ||
                              strcmp(version, vr::IVRInput_Version) == 0);
  Log("VR_IsInterfaceVersionValid(%s): %s", version ? version : "null", ok ? "yes" : "no");
  return ok;
}
__declspec(dllexport) void* VR_GetGenericInterface(const char* version, vr::EVRInitError* error) {
  Start();
  void* got = nullptr;
  if (version && strcmp(version, vr::IVRSystem_Version) == 0) got = static_cast<vr::IVRSystem*>(&g_system);
  else if (version && strcmp(version, vr::IVRCompositor_Version) == 0) got = static_cast<vr::IVRCompositor*>(&g_compositor);
  else if (version && strcmp(version, vr::IVRInput_Version) == 0) got = static_cast<vr::IVRInput*>(&g_input);
  Log("VR_GetGenericInterface(%s): %s", version ? version : "null", got ? "ours" : "NOT OFFERED");
  if (error) *error = got ? vr::VRInitError_None : vr::VRInitError_Init_InterfaceNotFound;
  return got;
}
__declspec(dllexport) const char* VR_GetVRInitErrorAsEnglishDescription(vr::EVRInitError error) {
  return error == vr::VRInitError_None ? "No error" : "The museum's OpenVR does not offer this";
}
__declspec(dllexport) const char* VR_GetVRInitErrorAsSymbol(vr::EVRInitError error) {
  return error == vr::VRInitError_None ? "VRInitError_None" : "VRInitError_Init_InterfaceNotFound";
}
__declspec(dllexport) const char* VR_RuntimePath() { return ""; }

}  // extern "C"

// ---- AS A RUNTIME: the game's own openvr_api.dll (Valve's) loading this as SteamVR's vrclient_x64.dll ----
// (2026-12-20, owner: run the games from their Steam install, no copies.) The museum starts the game with VR_OVERRIDE
// = build\vrexhibit[\1.8]\runtime (this DLL again, as runtime\bin\vrclient_x64.dll): Valve's openvr_api.dll looks
// there instead of SteamVR's install and asks its VRClientCoreFactory for IVRClientCore_003 - the calls above, behind
// the interface it expects. (Its shape, from Valve's openvr source - src/ivrclientcore.h; not in the public headers.)
namespace {
class ClientCore {
 public:
  virtual vr::EVRInitError Init(vr::EVRApplicationType type, const char* startup) {
    vr::EVRInitError e = vr::VRInitError_None;
    VR_InitInternal2(&e, type, startup);
    return e;
  }
  virtual void Cleanup() { VR_ShutdownInternal(); }
  virtual vr::EVRInitError IsInterfaceVersionValid(const char* version) {
    return VR_IsInterfaceVersionValid(version) ? vr::VRInitError_None : vr::VRInitError_Init_InterfaceNotFound;
  }
  virtual void* GetGenericInterface(const char* version, vr::EVRInitError* error) { return VR_GetGenericInterface(version, error); }
  virtual bool BIsHmdPresent() { return true; }
  virtual const char* GetEnglishStringForHmdError(vr::EVRInitError e) { return VR_GetVRInitErrorAsEnglishDescription(e); }
  virtual const char* GetIDForVRInitError(vr::EVRInitError e) { return VR_GetVRInitErrorAsSymbol(e); }
};
ClientCore g_core;
}  // namespace

extern "C" __declspec(dllexport) void* VRClientCoreFactory(const char* name, int* code) {
  Log("VRClientCoreFactory(%s): the game's own openvr_api.dll found the museum as its runtime", name ? name : "null");
  if (name && strcmp(name, "IVRClientCore_003") == 0) {
    if (code) *code = 0;
    return &g_core;
  }
  if (code) *code = 105;   // (VRInitError_Init_InterfaceNotFound)
  return nullptr;
}

// ---- THE GAME'S PAD: this DLL is the game's xinput1_4.dll (2026-12-20) ----
// Built as xinput1_4.dll and put beside the game IN ITS STEAM FOLDER by the museum (vr_game.gd, arcade.gd), as the
// launcher puts its helpers beside Tempest 4000 and Minotaur Arcade: Polybius, Moose Life and Minotaur Arcade import
// XINPUT1_4.dll (by ordinal 2: XInputGetState), so this loads as the game starts - before its launcher dialog and its
// windows, which is when the stand-in must be there (exhibit_front.h, the cursor, the dialog's button); Akka Arrh and
// I, Robot load it by name through GLFW, before their windows. The exports keep Windows' own ordinals
// (xinput1_4.def).
// NOT STARTED BY THE MUSEUM (no BLC_VR_EXHIBIT - the game played from Steam): every call goes on to Windows' own
// xinput1_4.dll (System32): the visitor's real pads, as if we were not here.
// STARTED BY THE MUSEUM: the pad is the museum's, from the link's ticks; pad 0 is always there, no real pad reaches
// the game. OpenVR reaches this same DLL through Valve's openvr_api.dll -> VR_OVERRIDE -> our vrclient_x64.dll
// (vrclient.cpp), which hands its VRClientCoreFactory on to here.
namespace {

struct PadState {   // XINPUT_STATE
  DWORD packet;
  WORD buttons;
  BYTE lt, rt;
  SHORT lx, ly, rx, ry;
};
bool Museum() {
  static int is = -1;
  if (is < 0) {
    char v[16];
    is = GetEnvironmentVariableA("BLC_VR_EXHIBIT", v, sizeof v) > 0 ? 1 : 0;
  }
  return is == 1;
}
FARPROC Real(const char* name_or_ordinal) {   // Windows' own (System32's), for a game not started by the museum
  static HMODULE sys = [] {
    wchar_t path[MAX_PATH];
    UINT n = GetSystemDirectoryW(path, MAX_PATH);
    wcscpy(path + n, L"\\xinput1_4.dll");
    return LoadLibraryW(path);
  }();
  return sys ? GetProcAddress(sys, name_or_ordinal) : nullptr;
}
typedef uintptr_t(WINAPI* Fn4)(uintptr_t, uintptr_t, uintptr_t, uintptr_t);
uintptr_t Pass(const char* name_or_ordinal, uintptr_t a, uintptr_t b, uintptr_t c, uintptr_t d) {
  if (FARPROC f = Real(name_or_ordinal)) return reinterpret_cast<Fn4>(f)(a, b, c, d);
  return ERROR_DEVICE_NOT_CONNECTED;
}
#define PASS(n, a, b, c, d) Pass(n, (uintptr_t)(a), (uintptr_t)(b), (uintptr_t)(c), (uintptr_t)(d))
SHORT Flip(int16_t v) { return v == -32768 ? 32767 : static_cast<SHORT>(-v); }
PadState g_last_pad{};
DWORD OurState(DWORD user, PadState* out) {
  if (user != 0 || !out) return ERROR_DEVICE_NOT_CONNECTED;
  uint32_t b = 0;
  int16_t a[6] = {};
  BLC_VR_Pad(&b, a);
  // the link's bits are SDL's buttons
  static const WORD map[15] = {0x1000, 0x2000, 0x4000, 0x8000, 0x0020, 0, 0x0010, 0x0040, 0x0080, 0x0100, 0x0200,
                               0x0001, 0x0002, 0x0004, 0x0008};
  PadState st{};
  for (int i = 0; i < 15; ++i)
    if (b >> i & 1) st.buttons |= map[i];
  st.lx = a[0];
  st.ly = Flip(a[1]);   // (XInput's up is positive)
  st.rx = a[2];
  st.ry = Flip(a[3]);
  st.lt = static_cast<BYTE>((a[4] < 0 ? 0 : a[4]) >> 7);
  st.rt = static_cast<BYTE>((a[5] < 0 ? 0 : a[5]) >> 7);
  st.packet = g_last_pad.packet + (memcmp(&st.buttons, &g_last_pad.buttons, sizeof st - sizeof st.packet) != 0);
  g_last_pad = st;
  *out = st;
  return ERROR_SUCCESS;
}

}  // namespace

extern "C" {

DWORD WINAPI XInputGetState(DWORD user, PadState* out) {
  return Museum() ? OurState(user, out) : static_cast<DWORD>(PASS("XInputGetState", user, out, 0, 0));
}
DWORD WINAPI XInputGetStateEx(DWORD user, PadState* out) {   // (ordinal 100: the guide button too)
  return Museum() ? OurState(user, out) : static_cast<DWORD>(PASS(MAKEINTRESOURCEA(100), user, out, 0, 0));
}
DWORD WINAPI XInputSetState(DWORD user, void* vib) {
  if (Museum()) return user == 0 ? ERROR_SUCCESS : ERROR_DEVICE_NOT_CONNECTED;
  return static_cast<DWORD>(PASS("XInputSetState", user, vib, 0, 0));
}
DWORD WINAPI XInputGetCapabilities(DWORD user, DWORD flags, void* caps) {
  if (!Museum()) return static_cast<DWORD>(PASS("XInputGetCapabilities", user, flags, caps, 0));
  if (user != 0 || !caps) return ERROR_DEVICE_NOT_CONNECTED;
  // XINPUT_CAPABILITIES: Type 1 (gamepad), SubType 1 (gamepad), Flags, then a full gamepad and vibration
  uint8_t c[20] = {1, 1, 0, 0, 0xFF, 0xF3, 0xFF, 0xFF, 0xFF, 0x7F, 0xFF, 0x7F, 0xFF, 0x7F, 0xFF, 0x7F, 0xFF, 0xFF, 0xFF, 0xFF};
  memcpy(caps, c, sizeof c);
  return ERROR_SUCCESS;
}
void WINAPI XInputEnable(BOOL on) {
  if (!Museum()) PASS("XInputEnable", on, 0, 0, 0);
}
DWORD WINAPI XInputGetBatteryInformation(DWORD user, BYTE type, void* info) {
  return Museum() ? ERROR_DEVICE_NOT_CONNECTED : static_cast<DWORD>(PASS("XInputGetBatteryInformation", user, type, info, 0));
}
DWORD WINAPI XInputGetKeystroke(DWORD user, DWORD reserved, void* key) {
  return Museum() ? ERROR_EMPTY : static_cast<DWORD>(PASS("XInputGetKeystroke", user, reserved, key, 0));
}
DWORD WINAPI XInputGetAudioDeviceIds(DWORD user, void* a, UINT* b, void* c, UINT* d) {
  if (Museum()) return ERROR_DEVICE_NOT_CONNECTED;
  typedef DWORD(WINAPI * F)(DWORD, void*, UINT*, void*, UINT*);
  if (FARPROC f = Real("XInputGetAudioDeviceIds")) return reinterpret_cast<F>(f)(user, a, b, c, d);
  return ERROR_DEVICE_NOT_CONNECTED;
}
// (the rest Windows exports by number only: passed on, none for the museum's pad)
uintptr_t WINAPI XInputOrdinal101(uintptr_t a, uintptr_t b, uintptr_t c, uintptr_t d) { return Museum() ? ERROR_DEVICE_NOT_CONNECTED : PASS(MAKEINTRESOURCEA(101), a, b, c, d); }
uintptr_t WINAPI XInputOrdinal102(uintptr_t a, uintptr_t b, uintptr_t c, uintptr_t d) { return Museum() ? ERROR_DEVICE_NOT_CONNECTED : PASS(MAKEINTRESOURCEA(102), a, b, c, d); }
uintptr_t WINAPI XInputOrdinal103(uintptr_t a, uintptr_t b, uintptr_t c, uintptr_t d) { return Museum() ? ERROR_DEVICE_NOT_CONNECTED : PASS(MAKEINTRESOURCEA(103), a, b, c, d); }
uintptr_t WINAPI XInputOrdinal104(uintptr_t a, uintptr_t b, uintptr_t c, uintptr_t d) { return Museum() ? ERROR_DEVICE_NOT_CONNECTED : PASS(MAKEINTRESOURCEA(104), a, b, c, d); }
uintptr_t WINAPI XInputOrdinal108(uintptr_t a, uintptr_t b, uintptr_t c, uintptr_t d) { return Museum() ? ERROR_DEVICE_NOT_CONNECTED : PASS(MAKEINTRESOURCEA(108), a, b, c, d); }
uintptr_t WINAPI XInputOrdinal109(uintptr_t a, uintptr_t b, uintptr_t c, uintptr_t d) { return Museum() ? ERROR_DEVICE_NOT_CONNECTED : PASS(MAKEINTRESOURCEA(109), a, b, c, d); }

}  // extern "C"
