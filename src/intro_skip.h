// intro_skip.h - A GAME'S INTROS AND WARNINGS RUN THROUGH FAST, FROM INSIDE IT (owner 2026-12-18: "add helpers to akka,
// robot and polybius to skip their intro videos and warnings ... we have made helpers for games like GRR, Tempest 4000
// and Space Giraffe to tweak settings in the games themselves ... This would also apply to when we launch them via the
// Collection launcher, it's one of the many enhancements this whole megaproject can give").
// For a helper DLL inside the game's process: the launcher's (src/introskip: xinput1_4.dll beside the Steam game) and
// the museum's stand-in (src/vrexhibit). These games' starts are their own code - no video files to leave out, no
// switch: TIMED screens (the warnings take no button at all) drawn from images. So the game's CLOCK runs fast through
// them: its QueryPerformanceCounter import answered by a clock kSpeed times as fast from the start until the game's own
// time since its first picture (its SwapBuffers) reaches the title, then at the normal rate (never back: the time it
// gained is kept). No picture in a minute: normal again. Fast(): the helper keeps its sound off meanwhile (sound plays
// at its own pace, and would run on over the title) and, if it paces the frames, lets them run.
// Tried first (2026-12-18): keys posted to the window - their keyboard is DirectInput's, which never saw them; the
// pad's A - it skips the logos but not the warnings, and one press too many starts play.
// Windows-only and header-only (the helpers are built apart): include it in ONE file of a helper.
#pragma once
#include <windows.h>

#include <cstdint>
#include <cstdio>
#include <cstring>
#include <cwchar>
#include <mutex>

namespace intro_skip {

struct Game {
  const wchar_t* exe;
  double title_s;   // the game's own seconds from its first picture until its title (fast until a little before)
};
// Measured 2026-12-18 in the museum (--x=arcadeN,arcsave: logs\shots\arcsave_<id>; MUSEUM.md "THE ARCADE'S INTROS"):
//   Akka Arrh: the photosensitivity warning 1-4, Atari, Atari 50, Llamasoft, its logo 6-21, the title 22.
//   I, Robot: the photosensitivity warning 1-3, Atari, Llamasoft, its splash 4-12, the title 13.
// With it: their titles at 3 and 4 s (frames paced as usual; unpaced, the museum's: 2-3 and 1.5). (Polybius - its
// splash, the autosave warning, "Llamasoft presents", the title at 15 s - as it is, owner: "polybius is very short,
// let's skip that"; it times them by no clock it imports: fast QueryPerformanceCounter, timeGetTime and the wall
// clock changed nothing.)
// (title_s counts from its first SwapBuffers, which comes a little before the museum's first picture: Akka Arrh's
// logo ran at its own pace with 21, its title at 6.5 s. A little over is harmless: its title runs fast a moment.)
static const Game kGames[] = {
    {L"Project-A.exe", 24.0},   // Akka Arrh
    {L"Project-I.exe", 13.5},   // I, Robot
};
static const double kSpeed = 12.0;

namespace detail {
static std::mutex g_lock;
static LONGLONG g_freq = 0;
static LONGLONG g_base_real = 0, g_base_fake = 0;   // fake = base_fake + (real - base_real) * speed
static double g_speed = 1.0;
static LONGLONG g_first_fake = 0;                   // the game's time at its first picture (0: none yet)
static double g_title_s = 0;
static BOOL(WINAPI* g_qpc)(LARGE_INTEGER*) = nullptr;
static BOOL(WINAPI* g_swap)(HDC) = nullptr;
static void (*g_log)(const char*) = nullptr;
static char g_said[200] = "intros: not one of ours";   // (Install's line, for a log opened later: Said())
static int g_reads = 0;                              // (the game's clock read while fast)

static LONGLONG Fake(LONGLONG real) {   // (under g_lock)
  const LONGLONG fake = g_base_fake + static_cast<LONGLONG>(static_cast<double>(real - g_base_real) * g_speed);
  if (g_speed > 1.0 && ((g_first_fake && fake - g_first_fake >= static_cast<LONGLONG>(g_title_s * g_freq)) ||
                        real - g_base_real > 60 * g_freq)) {
    g_base_real = real, g_base_fake = fake, g_speed = 1.0;   // (its title: the normal rate from here)
    if (g_log) {
      char line[160];
      std::snprintf(line, sizeof line, "intros: the game's clock at its own pace again (%s; read %d times while fast)",
                    g_first_fake ? "its title" : "no picture in a minute", g_reads);
      g_log(line);
    }
  }
  return fake;
}
static BOOL WINAPI Qpc(LARGE_INTEGER* out) {
  LARGE_INTEGER r;
  const BOOL ok = g_qpc(&r);
  if (!ok || !out) return ok;
  std::lock_guard<std::mutex> l(g_lock);
  out->QuadPart = Fake(r.QuadPart);
  if (g_speed > 1.0) ++g_reads;
  return ok;
}
static void Pictured() {
  if (!g_qpc) return;
  LARGE_INTEGER r;
  g_qpc(&r);
  std::lock_guard<std::mutex> l(g_lock);
  if (!g_first_fake) g_first_fake = Fake(r.QuadPart);
}
static BOOL WINAPI Swap(HDC dc) {
  Pictured();
  return g_swap(dc);
}
static bool HookImport(const char* dll, const char* name, void* hook, void** real) {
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
}  // namespace detail

// This process's game, if it is one with intros to run through.
inline const Game* ThisGame() {
  wchar_t path[MAX_PATH] = {};
  GetModuleFileNameW(nullptr, path, MAX_PATH);
  const wchar_t* name = wcsrchr(path, L'\\');
  name = name ? name + 1 : path;
  for (const Game& g : kGames)
    if (_wcsicmp(g.exe, name) == 0) return &g;
  return nullptr;
}

// Early, before the game has drawn (from DllMain is fine: no library loaded). False: not one of ours, or its clock not
// found. A helper that takes its SwapBuffers over afterwards (the museum's stand-in) and doesn't pass them on calls
// Pictured() itself.
inline bool Install(void (*log)(const char*)) {
  using namespace detail;
  const Game* g = ThisGame();
  if (!g) return false;
  g_log = log;
  LARGE_INTEGER f, now;
  QueryPerformanceFrequency(&f);
  QueryPerformanceCounter(&now);
  {
    std::lock_guard<std::mutex> l(g_lock);
    g_freq = f.QuadPart;
    g_base_real = g_base_fake = now.QuadPart;
    g_title_s = g->title_s;
    g_qpc = &QueryPerformanceCounter;
  }
  const bool q = HookImport("KERNEL32.dll", "QueryPerformanceCounter", reinterpret_cast<void*>(&Qpc), nullptr);
  const bool s = HookImport("GDI32.dll", "SwapBuffers", reinterpret_cast<void*>(&Swap), reinterpret_cast<void**>(&g_swap));
  if (q) {
    std::lock_guard<std::mutex> l(g_lock);
    g_speed = kSpeed;
  }
  std::snprintf(g_said, sizeof g_said, "intros: %ls - its clock x%.0f until %.0f s after its first picture (its clock %s, its pictures %s)",
                g->exe, kSpeed, g->title_s, q ? "ours" : "NOT FOUND - as it is", s ? "seen" : "not seen");
  if (log) log(g_said);
  return q;
}

inline const char* Said() { return detail::g_said; }

// The game's first picture: its time from here to its title.
inline void Pictured() { detail::Pictured(); }

// Still running fast: its sound off, its frames unpaced (where the helper paces them).
inline bool Fast() {
  using namespace detail;
  if (!g_qpc) return false;
  LARGE_INTEGER r;
  g_qpc(&r);
  std::lock_guard<std::mutex> l(g_lock);
  Fake(r.QuadPart);
  return g_speed > 1.0;
}

}  // namespace intro_skip
