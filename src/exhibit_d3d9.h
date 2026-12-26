// exhibit_d3d9.h - what our 32-bit d3d9.dll helpers (Space Giraffe, Gridrunner Revolution) share in the museum
// (2026-12-21): the game's picture sent to it, and THE SCREEN THE GAME IS TOLD OF.
//  - Send: the back buffer, halved on the GPU until it fits the museum's picture (1280 x 720, or the told screen),
//    read back and sent. The game keeps the size it asked for: it sizes its point sprites in pixels for that size (a
//    smaller back buffer behind its back made Revolution's 3x too big - 2026-12-17).
//  - TellScreen / SetSize (owner 2026-12-21: "for deck only ... make them 800p so we're not wasting overhead"; on a PC
//    the game's own settings, untouched): the game's own screen setting made W x H.
// `g_say` is the helper's log.
#pragma once
#include <d3d9.h>

#include <algorithm>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <vector>

#include "exhibit.h"
#include "exhibit_front.h"

namespace exhibit_d3d9 {

using SayFn = void (*)(const char*, ...);
inline SayFn g_say = nullptr;
inline UINT g_max_w = 1280, g_max_h = 720;   // the largest picture sent
inline UINT g_told_w = 0, g_told_h = 0;      // the screen the game is told of (0: its own)

// ---- the picture ----
inline volatile LONG g_pictures = 0;   // (sent so far: StallWatch)
inline IDirect3DSurface9* g_sys = nullptr;
inline IDirect3DSurface9* g_steps[8] = {};
inline int g_nsteps = 0;
inline UINT g_bw = 0, g_bh = 0;

template <class T> void Let(T*& p) { if (p) p->Release(); p = nullptr; }

inline void KeepWide();

// THE DECK'S WAY (2026-12-22: the game stood still 24-29 ms of each frame for its picture - for the graphics card, busy
// with the museum and Neon too, then for the link). Told a screen, the copies go round three surfaces, each with a
// query that says when the card has made it: a fresh one is waited for kReadWait ms at most, else the frame goes on
// and it is sent with the next; the sending is a thread's (exhibit::SendLater). On a PC: as it was, at once.
constexpr double kReadWait = 3.0;
struct Copy { IDirect3DSurface9* s = nullptr; IDirect3DQuery9* q = nullptr; uint32_t n = 0; };   // (n: its picture's number; 0: free)
inline Copy g_copies[3];
inline uint32_t g_copy_n = 0;
inline int g_late = 0, g_stood = 0;   // (pictures sent a frame late; frames that had to wait it out)
// A FRAME HELD BACK (2026-12-26, the Deck: Space Giraffe and Revolution "framey" - 60 drawn, 39-45 shown). A copy not
// ready in kReadWait was to go with the next frame; but the next frame's own copy, ready in time, went in its place and
// the older one never - one picture in three there, and no line said so. Now the first copy that isn't ready in time
// sets the helper a frame back: every frame sends the one before it (made by then), none is passed over. Once the
// card has answered inside kQuick for kQuickFrames frames running it sends the fresh one again.
constexpr double kQuick = 2.0;
constexpr int kQuickFrames = 180;
inline bool g_back = false;           // (a frame held back now)
inline int g_quick = 0;
inline int g_none = 0, g_passed = 0;  // (frames with no picture to send; pictures passed over for a newer one)

// Before a Reset: our render targets let go, or it fails.
inline void Free() {
  Let(g_sys);
  for (Copy& c : g_copies) Let(c.s), Let(c.q), c.n = 0;
  for (auto*& s : g_steps) Let(s);
  g_nsteps = 0;
  g_bw = g_bh = 0;
}

inline void Pixels(const D3DLOCKED_RECT& r, UINT w, UINT h, std::vector<uint32_t>& out) {
  out.resize(size_t(w) * h);
  for (UINT y = 0; y < h; ++y) {   // (BGRX -> RGBA, a pixel at a time: the compiler does eight at once)
    const uint32_t* s = reinterpret_cast<const uint32_t*>(static_cast<const uint8_t*>(r.pBits) + size_t(y) * r.Pitch);
    uint32_t* o = out.data() + size_t(y) * w;
    for (UINT x = 0; x < w; ++x) {
      const uint32_t p = s[x];
      o[x] = 0xff000000u | (p & 0xff00u) | ((p >> 16) & 0xffu) | ((p & 0xffu) << 16);
    }
  }
}

// The Deck's: `from` copied, the newest copy that is ready sent. False: this card can't (then the plain way).
inline bool SendRound(IDirect3DDevice9* dev, IDirect3DSurface9* from, UINT w, UINT h, D3DFORMAT f, double per_ms, double* waited) {
  static std::vector<uint32_t> rgba;
  static const double slow = [] { char v[16] = {}; return GetEnvironmentVariableA("MUSEUM_TEST_SLOWREAD", v, sizeof v) > 0 ? atof(v) : 0.0; }();
  // (tests: MUSEUM_TEST_SLOWEVERY=3 - only every third copy that slow, the Deck's pattern of 2026-12-26;
  //  MUSEUM_TEST_NOBACK=1 - no frame held back, as it was)
  static const int every = [] { char v[16] = {}; return GetEnvironmentVariableA("MUSEUM_TEST_SLOWEVERY", v, sizeof v) > 0 ? (std::max)(1, atoi(v)) : 1; }();
  static const bool no_back = GetEnvironmentVariableA("MUSEUM_TEST_NOBACK", nullptr, 0) != 0;
  static LARGE_INTEGER made[3];   // (tests: a copy taken as ready only so many ms after it was asked for)
  LARGE_INTEGER t0, now;
  for (Copy& c : g_copies) {
    if (!c.s && FAILED(dev->CreateOffscreenPlainSurface(w, h, f, D3DPOOL_SYSTEMMEM, &c.s, nullptr))) return false;
    if (!c.q && FAILED(dev->CreateQuery(D3DQUERYTYPE_EVENT, &c.q))) return false;
  }
  QueryPerformanceCounter(&t0);
  const auto ms = [&](const LARGE_INTEGER& since) { QueryPerformanceCounter(&now); return double(now.QuadPart - since.QuadPart) * per_ms; };
  const auto ready = [&](int i) {
    return g_copies[i].q->GetData(nullptr, 0, D3DGETDATA_FLUSH) != S_FALSE && ms(made[i]) >= (g_copies[i].n % every == 0 ? slow : 0.0);
  };
  int at = -1;
  for (int i = 0; i < 3; ++i) if (!g_copies[i].n) at = i;
  if (at < 0) {   // (all three on their way: the oldest waited out - no more than three frames behind)
    at = 0;
    for (int i = 1; i < 3; ++i) if (g_copies[i].n < g_copies[at].n) at = i;
    ++g_stood;
    while (!ready(at) && ms(t0) < 200) Sleep(1);
  }
  Copy& mine = g_copies[at];
  mine.n = 0;
  if (FAILED(dev->GetRenderTargetData(from, mine.s))) return false;
  mine.q->Issue(D3DISSUE_END);
  mine.n = ++g_copy_n;
  QueryPerformanceCounter(&made[at]);
  const bool back = g_back;   // (this frame: the one before it sent - at once -, the fresh one only timed, after)
  if (!back) {
    while (!ready(at) && ms(made[at]) < kReadWait) Sleep(0);
    if (!ready(at) && !no_back) g_back = true, g_quick = 0;
  }
  int best = -1;
  for (int i = 0; i < 3; ++i)
    if (g_copies[i].n && (!back || i != at) && (best < 0 || g_copies[i].n > g_copies[best].n) && ready(i)) best = i;
  if (best < 0) ++g_none;
  if (best >= 0) {
    D3DLOCKED_RECT r;
    if (best != at) ++g_late;
    if (SUCCEEDED(g_copies[best].s->LockRect(&r, nullptr, D3DLOCK_READONLY))) {
      *waited = ms(t0);
      Pixels(r, w, h, rgba);
      g_copies[best].s->UnlockRect();
      exhibit::SendLater(rgba, int(w), int(h));
      exhibit_front::Started();
    }
    const uint32_t done = g_copies[best].n;
    for (Copy& c : g_copies) {   // (older ones: never shown)
      if (c.n && c.n < done) ++g_passed;
      if (c.n && c.n <= done) c.n = 0;
    }
  } else {
    *waited = ms(t0);
  }
  if (back) {
    while (!ready(at) && ms(made[at]) < kQuick) Sleep(0);
    g_quick = ready(at) ? g_quick + 1 : 0;
    if (g_quick >= kQuickFrames) g_back = false, g_quick = 0;   // (from the next frame: the fresh one again)
    *waited = ms(t0);
  }
  return true;
}

// The picture before it's presented (swap DISCARD: afterwards it's gone).
inline void Send(IDirect3DDevice9* dev) {
  static UINT sw = 0, sh = 0;
  static D3DFORMAT sf = D3DFMT_UNKNOWN;
  static std::vector<uint32_t> rgba;
  static LARGE_INTEGER freq{}, since{};
  static double total_ms = 0, read_ms = 0;
  static int sent = 0;
  LARGE_INTEGER t0, t1;
  if (!freq.QuadPart) { QueryPerformanceFrequency(&freq); QueryPerformanceCounter(&since); }
  KeepWide();
  QueryPerformanceCounter(&t0);
  IDirect3DSurface9* bb = nullptr;
  if (FAILED(dev->GetBackBuffer(0, 0, D3DBACKBUFFER_TYPE_MONO, &bb)) || !bb) return;
  D3DSURFACE_DESC d;
  bb->GetDesc(&d);
  if (!g_sys || d.Width != g_bw || d.Height != g_bh || d.Format != sf) {   // (the chain made again for a new size)
    Free();
    g_bw = d.Width, g_bh = d.Height, sf = d.Format;
    UINT w = g_bw, h = g_bh;
    while (w >= g_max_w * 2 && h >= g_max_h * 2 && g_nsteps < 7) {
      w /= 2, h /= 2;
      if (FAILED(dev->CreateRenderTarget(w, h, sf, D3DMULTISAMPLE_NONE, 0, FALSE, &g_steps[g_nsteps], nullptr))) {
        w *= 2, h *= 2;
        break;
      }
      ++g_nsteps;
    }
    if (w > g_max_w || h > g_max_h) {   // (the last step: to fit, its shape kept)
      const float k = (std::min)(float(g_max_w) / w, float(g_max_h) / h);
      const UINT fw = (std::max)(1u, UINT(w * k + 0.5f)), fh = (std::max)(1u, UINT(h * k + 0.5f));
      if (SUCCEEDED(dev->CreateRenderTarget(fw, fh, sf, D3DMULTISAMPLE_NONE, 0, FALSE, &g_steps[g_nsteps], nullptr))) {
        ++g_nsteps;
        w = fw, h = fh;
      }
    }
    sw = w, sh = h;
    if (FAILED(dev->CreateOffscreenPlainSurface(sw, sh, sf, D3DPOOL_SYSTEMMEM, &g_sys, nullptr))) g_sys = nullptr;
    g_say("the museum: the game draws %ux%u, pictures %ux%u (%d steps) fmt %d\n", g_bw, g_bh, sw, sh, g_nsteps, int(sf));
  }
  IDirect3DSurface9* from = bb;
  for (int i = 0; i < g_nsteps; ++i) {
    if (FAILED(dev->StretchRect(from, nullptr, g_steps[i], nullptr, D3DTEXF_LINEAR))) break;
    from = g_steps[i];
  }
  const bool can = sf == D3DFMT_X8R8G8B8 || sf == D3DFMT_A8R8G8B8;
  static bool round = GetEnvironmentVariableA("MUSEUM_TEST_ONEWAY", nullptr, 0) == 0;   // (tests: the plain way there too)
  double waited = 0;
  if (can && round && g_told_w > 0) {
    round = SendRound(dev, from, sw, sh, sf, 1000.0 / double(freq.QuadPart), &waited);
    read_ms += waited;
    if (!round) g_say("the museum: no pictures in turns here - one at a time\n");
  } else if (g_sys && can && SUCCEEDED(dev->GetRenderTargetData(from, g_sys))) {
    D3DLOCKED_RECT r;
    if (SUCCEEDED(g_sys->LockRect(&r, nullptr, D3DLOCK_READONLY))) {
      for (const char* t : {"MUSEUM_TEST_SLOWREAD", "MUSEUM_TEST_SLOWSEND"}) {   // (tests: the same delays, stood through)
        char v[16] = {};
        if (GetEnvironmentVariableA(t, v, sizeof v) > 0) Sleep(DWORD(atoi(v)));
      }
      QueryPerformanceCounter(&t1);
      read_ms += double(t1.QuadPart - t0.QuadPart) * 1000.0 / double(freq.QuadPart);
      Pixels(r, sw, sh, rgba);
      g_sys->UnlockRect();
      exhibit::SendFrame(rgba.data(), int(sw), int(sh), int(sw) * 4, 0);
      exhibit_front::Started();
    }
  }
  bb->Release();
  g_pictures = g_pictures + 1;
  QueryPerformanceCounter(&t1);
  total_ms += double(t1.QuadPart - t0.QuadPart) * 1000.0 / double(freq.QuadPart);
  ++sent;
  if (t1.QuadPart - since.QuadPart > 10 * freq.QuadPart) {
    g_say("the museum: a picture takes %.2f ms to read and send (%.2f waiting for the graphics card)\n", total_ms / sent, read_ms / sent);
    if (g_told_w > 0 && round) {
      int n = 0, dropped = 0;
      double each = 0;
      exhibit::SentLater(&n, &dropped, &each);
      g_say("the museum: in turns: %d of %d frames sent (%d a frame late, %d with none ready, %d pictures passed over%s), "
            "%d frames stood waiting; the link %.2f ms a picture, %d dropped\n",
            n, sent, g_late, g_none, g_passed, g_back ? "; a frame held back now" : "", g_stood, each, dropped);
      g_late = g_stood = g_none = g_passed = 0;
    }
    total_ms = read_ms = 0, sent = 0, since = t1;
  }
}

// ---- a start that doesn't come through, said ----
// (the Deck, 2026-12-21: Space Giraffe one core busy, no picture, and nothing in the log to say where.) From Direct3D
// made: whenever 4 s pass with no picture, where the game's thread is - its place, and the code addresses on its stack
// by module - ten times at most.
inline DWORD g_main_thread = 0;
inline void PlaceOf(DWORD at, char* out, size_t n) {
  HMODULE m = nullptr;
  char path[MAX_PATH] = "?";
  MEMORY_BASIC_INFORMATION mi{};
  if (VirtualQuery(reinterpret_cast<void*>(at), &mi, sizeof mi) && mi.Type == MEM_IMAGE) m = static_cast<HMODULE>(mi.AllocationBase);
  if (m) GetModuleFileNameA(m, path, sizeof path);
  const char* name = strrchr(path, '\\');
  snprintf(out, n, "%s+%lx", name ? name + 1 : path, m ? at - DWORD(reinterpret_cast<uintptr_t>(m)) : at);
}
inline DWORD WINAPI StallWatch(LPVOID) {
  LONG had = -1;
  for (int said = 0, still = 0; said < 10;) {
    Sleep(1000);
    const LONG n = g_pictures;
    if (n != had) { had = n; still = 0; continue; }
    if (++still % 4) continue;
    ++said;
    HANDLE t = OpenThread(THREAD_SUSPEND_RESUME | THREAD_GET_CONTEXT, FALSE, g_main_thread);
    if (!t) return 0;
    CONTEXT c{};
    c.ContextFlags = CONTEXT_CONTROL;
    static DWORD stack[1024];
    SIZE_T got = 0;
    SuspendThread(t);   // (nothing that takes a lock until it runs again: it may hold it)
    const BOOL ok = GetThreadContext(t, &c);
    if (ok) ReadProcessMemory(GetCurrentProcess(), reinterpret_cast<void*>(c.Esp), stack, sizeof stack, &got);
    ResumeThread(t);
    CloseHandle(t);
    if (!ok) continue;
    char line[900], one[MAX_PATH + 16];
    PlaceOf(c.Eip, one, sizeof one);
    int at = snprintf(line, sizeof line, "%s; stack", one), k = 0;
    for (size_t i = 0; i < got / 4 && k < 14 && at < 800; ++i) {
      MEMORY_BASIC_INFORMATION mi{};
      if (stack[i] < 0x10000 || !VirtualQuery(reinterpret_cast<void*>(stack[i]), &mi, sizeof mi) || mi.Type != MEM_IMAGE ||
          !(mi.Protect & (PAGE_EXECUTE | PAGE_EXECUTE_READ | PAGE_EXECUTE_READWRITE | PAGE_EXECUTE_WRITECOPY)))
        continue;
      PlaceOf(stack[i], one, sizeof one);
      at += snprintf(line + at, sizeof line - at, " %.60s", one);
      ++k;
    }
    g_say("no picture for %d s (%ld so far): the game is at %s\n", still, n, line);
  }
  return 0;
}
// THE FIRST MESSAGE (2026-12-22, the Deck: Space Giraffe stood still with everything loaded). Before its first real frame
// the game waits for a message - any (0x4068a0: Sleep(0) until PeekMessage finds one). Windows always has one for it;
// under Wine our window, off the screen and never active, gets none, and it waited for ever. So the game's thread is
// posted an empty one (WM_NULL: it does nothing) four times a second until its pictures come.
inline DWORD WINAPI FirstMessage(LPVOID) {
  for (int i = 0; i < 480 && g_pictures < 30; ++i) {
    PostThreadMessageA(g_main_thread, WM_NULL, 0, 0);
    Sleep(250);
  }
  return 0;
}
// (tests: MUSEUM_TEST_NOMSG=1 = the Deck's silence: until 30 pictures are out the game finds no message but ours; =2:
// ours not posted either - the hang itself)
using PeekFn = BOOL(WINAPI*)(LPMSG, HWND, UINT, UINT, UINT);
inline PeekFn g_peek = nullptr;
inline BOOL WINAPI HookSilentPeek(LPMSG m, HWND w, UINT lo, UINT hi, UINT how) {
  if (g_pictures >= 30 || w) return g_peek(m, w, lo, hi, how);
  while (g_peek(m, nullptr, 0, 0, PM_NOREMOVE)) {
    if (!m->hwnd && m->message == WM_NULL) return g_peek(m, nullptr, 0, 0, how);
    if (g_peek(m, nullptr, 0, 0, PM_REMOVE)) DispatchMessageA(m);
  }
  return FALSE;
}
inline int TestSilence() {
  char v[8] = {};
  return GetEnvironmentVariableA("MUSEUM_TEST_NOMSG", v, sizeof v) > 0 ? atoi(v) : 0;
}

inline void WatchStall() {
  g_main_thread = GetCurrentThreadId();
  if (TestSilence() != 2) CloseHandle(CreateThread(nullptr, 0, &FirstMessage, nullptr, 0, nullptr));
  char mod[MAX_PATH] = "";
  for (const char* d : {"d3dx9_40.dll", "d3dx9_41.dll"})
    if (HMODULE m = GetModuleHandleA(d)) GetModuleFileNameA(m, mod, sizeof mod), g_say("its shader compiler: %s\n", mod);
  CloseHandle(CreateThread(nullptr, 0, &StallWatch, nullptr, 0, nullptr));
}

// ---- the game's size set (the Steam Deck) ----
// Both games keep their screen setting as four numbers (width, height, 60, 1) in the exe's data, read from the profile
// before Direct3D is made, and the profile's own copy of them after it. Set there - as the game's options would - the
// game sizes everything for it. A first start's own choice is 800 x 600 in a window. Things that did NOT work: the
// lists of modes faked (a saved mode not in them: "Oh Dear !", the game stops).
// The window: the setting is used as it is when it is SMALLER than the screen both ways, else a size from a table
// (1024 x 768) - so the screen is told twice as large. The games ask Direct3D (IDirect3D9::GetAdapterDisplayMode: Space
// Giraffe 0x40561d, compared at 0x405647) - only the desktop's window was answered at first, and the Deck's 1280 x 800
// gave Space Giraffe 1024 x 768 (2026-12-21; a big PC screen hid it: MUSEUM_TEST_SCREEN=1280x800 shows it here).
using RectFn = BOOL(WINAPI*)(HWND, LPRECT);
using FolderFn = HRESULT(WINAPI*)(HWND, int, HANDLE, DWORD, LPSTR);
using DialogFn = INT_PTR(WINAPI*)(HINSTANCE, LPCSTR, HWND, DLGPROC, LPARAM);
inline RectFn g_window_rect = nullptr;
inline FolderFn g_folder = nullptr;
inline DialogFn g_dialog = nullptr;
inline DLGPROC g_dialog_proc = nullptr;

inline bool Told() { return g_told_w > 0; }

using ModeFn = HRESULT(STDMETHODCALLTYPE*)(IDirect3D9*, UINT, D3DDISPLAYMODE*);
inline ModeFn g_mode = nullptr;
inline HRESULT STDMETHODCALLTYPE HookMode(IDirect3D9* d3d, UINT adapter, D3DDISPLAYMODE* m) {
  const HRESULT hr = g_mode(d3d, adapter, m);
  if (FAILED(hr) || !m) return hr;
  char v[32] = {};
  UINT w = 0, h = 0;
  if (GetEnvironmentVariableA("MUSEUM_TEST_SCREEN", v, sizeof v) > 0 && sscanf_s(v, "%ux%u", &w, &h) == 2) m->Width = w, m->Height = h;
  static bool said = false;
  const UINT was_w = m->Width, was_h = m->Height;
  if (Told() && GetEnvironmentVariableA("MUSEUM_TEST_OLDMODE", nullptr, 0) == 0)
    m->Width = (std::max)(was_w, g_told_w * 2), m->Height = (std::max)(was_h, g_told_h * 2);
  if (!said) said = true, g_say("the screen: %u x %u, told %u x %u\n", was_w, was_h, m->Width, m->Height);
  return hr;
}
// As Direct3D is made: patch = the helper's (object, index, ours, &real).
template <class Patch> void HookAdapter(IDirect3D9* d3d, Patch patch) {
  WatchStall();
  patch(d3d, 8, reinterpret_cast<void*>(&HookMode), reinterpret_cast<void**>(&g_mode));
}

inline BOOL WINAPI HookWindowRect(HWND w, LPRECT r) {
  const BOOL ok = g_window_rect(w, r);
  if (ok && w == GetDesktopWindow()) SetRect(r, 0, 0, int(g_told_w) * 2, int(g_told_h) * 2);
  return ok;
}
// (tests: MUSEUM_TEST_PROFILE = a folder in place of AppData\Roaming - a first start, or a copy of the profile)
inline HRESULT WINAPI HookFolder(HWND w, int id, HANDLE t, DWORD f, LPSTR out) {
  const HRESULT hr = g_folder(w, id, t, f, out);
  if (out) GetEnvironmentVariableA("MUSEUM_TEST_PROFILE", out, MAX_PATH);
  return hr;
}
// The language box of a first start (131): English - nobody sees it in the museum, the game would wait for ever.
inline INT_PTR CALLBACK LanguageProc(HWND d, UINT m, WPARAM w, LPARAM l) {
  const INT_PTR r = g_dialog_proc(d, m, w, l);
  if (m == WM_INITDIALOG) PostMessageA(GetDlgItem(d, 1008), BM_CLICK, 0, 0);
  return r;
}
inline INT_PTR WINAPI HookDialog(HINSTANCE i, LPCSTR t, HWND p, DLGPROC proc, LPARAM l) {
  if (!IS_INTRESOURCE(t) || LOWORD(reinterpret_cast<ULONG_PTR>(t)) != 131) return g_dialog(i, t, p, proc, l);
  g_say("the language box: English\n");
  g_dialog_proc = proc;
  return g_dialog(i, t, p, LanguageProc, l);
}

// From the port file (width / height).
inline void TellScreen(long long w, long long h) {
  if (w < 320 || h < 200 || w > 4096 || h > 4096) return;
  g_told_w = g_max_w = UINT(w), g_told_h = g_max_h = UINT(h);
}

// hook(dll, name, ours, &real): the helper's import hook. language: this game's language box is ours to answer.
template <class Hook> void HookScreen(Hook hook, bool language) {
  if (language) hook("USER32.dll", "DialogBoxParamA", reinterpret_cast<void*>(&HookDialog), reinterpret_cast<void**>(&g_dialog));
  if (GetEnvironmentVariableA("MUSEUM_TEST_PROFILE", nullptr, 0) > 0)
    hook("SHELL32.dll", "SHGetFolderPathA", reinterpret_cast<void*>(&HookFolder), reinterpret_cast<void**>(&g_folder));
  else if (steam_saves::On())   // (the Deck: its own saves)
    g_say(hook("SHELL32.dll", "SHGetFolderPathA", reinterpret_cast<void*>(&steam_saves::FolderHook), reinterpret_cast<void**>(&steam_saves::g_folder))
              ? "its saves: its own Steam folder's\n" : "its saves: NOT its own (SHGetFolderPathA not imported)\n");
  if (TestSilence()) hook("USER32.dll", "PeekMessageA", reinterpret_cast<void*>(&HookSilentPeek), reinterpret_cast<void**>(&g_peek));
  if (Told()) hook("USER32.dll", "GetWindowRect", reinterpret_cast<void*>(&HookWindowRect), reinterpret_cast<void**>(&g_window_rect));
}

// THE WIDE FLAG: beside the size the game is drawing at (flag, width, height): 1 = a wide layout, 0 = 4:3, which a first
// start has until a wide mode is picked in the options - and stretches over the wide picture. Held at 1 (before each
// picture: the game writes it as it sets a mode up), when the size beside it is the one we set.
inline UINT* g_drawn = nullptr;
inline void KeepWide() {
  if (!g_drawn || g_drawn[0] != 0 || g_drawn[1] != g_told_w || g_drawn[2] != g_told_h || g_told_w * 3 <= g_told_h * 4) return;
  g_say("the game's layout: 4:3 -> wide\n");
  g_drawn[0] = 1;
}

// As Direct3D is made: the setting (its place in the exe) and the profile's copy, each only if it looks like one;
// drawn: where the wide flag is.
inline void SetSize(DWORD setting, DWORD profile, DWORD drawn) {
  if (!Told()) return;
  auto* base = reinterpret_cast<BYTE*>(GetModuleHandleW(nullptr));
  const DWORD image = reinterpret_cast<IMAGE_NT_HEADERS*>(base + reinterpret_cast<IMAGE_DOS_HEADER*>(base)->e_lfanew)->OptionalHeader.SizeOfImage;
  for (const DWORD at : {setting, profile}) {
    if (at + 12 > image) continue;
    UINT* v = reinterpret_cast<UINT*>(base + at);
    const bool ok = v[0] >= 320 && v[0] <= 16384 && v[1] >= 200 && v[1] <= 16384 && v[2] >= 24 && v[2] <= 500;
    g_say("the game's %s: %u x %u at %u%s\n", at == setting ? "screen setting" : "profile's copy", v[0], v[1], v[2],
          ok ? " -> the museum's size" : " (left alone)");
    if (ok) v[0] = g_told_w, v[1] = g_told_h, v[2] = 60;
    // (a first start's "in a window" switch, 10 numbers on: off, as a played profile has it)
    if (ok && at == setting && at + 44 <= image) {
      g_say("the game's window switch: %u -> 0\n", v[10]);
      if (v[10] == 1) v[10] = 0;
    }
  }
  if (drawn + 12 <= image) g_drawn = reinterpret_cast<UINT*>(base + drawn);
}

}  // namespace exhibit_d3d9
