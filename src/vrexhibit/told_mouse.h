// told_mouse.h - THE MUSEUM'S MOUSE IN A FLAT GAME (owner 2026-12-22: "For Akka I use the trackpads as a mouse"). The
// game's window is off the screen and never in front: no mouse reaches it. The museum sends its own ("MOUS": dx, dy,
// buttons, wheel - exhibit.gd send_mouse), and the game has a pointer of ours: GetCursorPos / SetCursorPos answered from
// it, its moves and clicks posted to its window. GLFW then works as with a real one, its hidden pointer too (it puts it
// back in the middle and takes the distance). Only once the museum has sent any: a pad's player sees no change.
#pragma once
#include <windows.h>

#include <mutex>

namespace told_mouse {

inline std::mutex g_lock;
inline HWND g_window = nullptr;
inline POINT g_at{};             // (in the window)
inline long g_dx = 0, g_dy = 0, g_wheel = 0;
inline unsigned g_down = 0, g_told = 0, g_pressed = 0;
inline bool g_on = false;
inline void (*g_say)(const char*) = nullptr;

inline void Came(int dx, int dy, unsigned buttons, int wheel) {   // (the link's thread)
  std::lock_guard<std::mutex> l(g_lock);
  if (!g_on && g_say) g_say("mouse: the museum's");
  g_on = true;
  g_dx += dx, g_dy += dy, g_wheel += wheel;
  g_pressed |= buttons & ~g_down;   // (a click shorter than the game's frame isn't lost)
  g_down = buttons;
}

inline BOOL WINAPI GetHook(LPPOINT p) {
  std::lock_guard<std::mutex> l(g_lock);
  if (!g_on || !g_window) return GetCursorPos(p);
  *p = g_at;
  return ClientToScreen(g_window, p);
}
inline BOOL WINAPI SetHook(int x, int y) {   // (the real pointer is never moved)
  std::lock_guard<std::mutex> l(g_lock);
  if (!g_window) return TRUE;
  POINT p{x, y};
  if (ScreenToClient(g_window, &p)) g_at = p;
  return TRUE;
}

// Once a picture, on the game's own thread.
inline void Step(HWND w) {
  std::lock_guard<std::mutex> l(g_lock);
  RECT r{};
  GetClientRect(w, &r);
  if (!g_window) g_window = w, g_at = {r.right / 2, r.bottom / 2};
  if (!g_on) return;
  const unsigned now = g_down | g_pressed;
  g_pressed = 0;
  const WPARAM keys = (now & 1 ? MK_LBUTTON : 0) | (now & 2 ? MK_RBUTTON : 0) | (now & 4 ? MK_MBUTTON : 0);
  if (g_dx || g_dy) {
    g_at.x += g_dx, g_at.y += g_dy;
    g_at.x = g_at.x < 0 ? 0 : g_at.x >= r.right ? r.right - 1 : g_at.x;
    g_at.y = g_at.y < 0 ? 0 : g_at.y >= r.bottom ? r.bottom - 1 : g_at.y;
    g_dx = g_dy = 0;
    PostMessageW(w, WM_MOUSEMOVE, keys, MAKELPARAM(g_at.x, g_at.y));
  }
  static const UINT down[3] = {WM_LBUTTONDOWN, WM_RBUTTONDOWN, WM_MBUTTONDOWN}, up[3] = {WM_LBUTTONUP, WM_RBUTTONUP, WM_MBUTTONUP};
  for (int b = 0; b < 3; ++b)
    if ((now ^ g_told) >> b & 1) PostMessageW(w, (now >> b & 1) ? down[b] : up[b], keys, MAKELPARAM(g_at.x, g_at.y));
  g_told = now;
  if (g_wheel) {
    POINT s = g_at;
    ClientToScreen(w, &s);
    PostMessageW(w, WM_MOUSEWHEEL, MAKEWPARAM(keys, g_wheel * WHEEL_DELTA), MAKELPARAM(s.x, s.y));
    g_wheel = 0;
  }
}

}  // namespace told_mouse
