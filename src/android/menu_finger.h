// menu_finger.h - a finger on the older menus (the pixel-letter ones: Lightsynth's, Tempest's, Defender 2000's,
// Trip-A-Tron's). Included INSIDE each menu's namespace, after its variables; Android only (src/menu.cpp has its own,
// and says what the touches do: menu.h Finger). A tap becomes the pad's press: Touched() in Update.
struct HitRow { int item; float y0, y1, value_x0, value_mid; };
static std::vector<HitRow> g_hits;
static float g_hit_x0 = 0, g_hit_x1 = 0, g_hit_lh = 40;
// The window's corners where the menu is drawn (native Tempest 2000's has a place of its own inside the picture).
static float g_win_x0 = 0, g_win_y0 = 0, g_win_x1 = 1, g_win_y1 = 1;

static void HitFrame(SDL_Renderer* ren) {
  int w = 1, h = 1;
  if (SDL_Window* win = SDL_GetRenderWindow(ren)) SDL_GetWindowSize(win, &w, &h);
  SDL_RenderCoordinatesFromWindow(ren, 0, 0, &g_win_x0, &g_win_y0);
  SDL_RenderCoordinatesFromWindow(ren, float(w), float(h), &g_win_x1, &g_win_y1);
  g_hits.clear();
}
static bool g_finger = false, g_finger_dragged = false, g_tap_close = false;
static float g_finger_y0 = 0, g_finger_y = 0, g_finger_rows = 0;
static int g_tap = -1, g_tap_dir = 0;

void Finger(int what, float x, float y) {
  if (!g_open) { g_finger = false; return; }
  const float px = g_win_x0 + x * (g_win_x1 - g_win_x0), py = g_win_y0 + y * (g_win_y1 - g_win_y0);
  if (what == 0) {
    g_finger = true, g_finger_dragged = false;
    g_finger_y0 = g_finger_y = py, g_finger_rows = 0;
  } else if (what == 1 && g_finger) {
    if (std::fabs(py - g_finger_y0) > g_hit_lh * 0.6f) g_finger_dragged = true;
    g_finger_rows += (py - g_finger_y) / g_hit_lh;
    g_finger_y = py;
    if (g_finger_dragged && g_capture == 0)
      for (; std::fabs(g_finger_rows) >= 1; g_finger_rows -= g_finger_rows > 0 ? 1.f : -1.f) Move(g_items, g_finger_rows > 0 ? -1 : 1);
  } else if (what >= 2 && g_finger) {
    g_finger = false;
    if (what != 2 || g_finger_dragged) return;
    if (px < g_hit_x0 || px > g_hit_x1) { g_tap_close = true; return; }
    for (const HitRow& r : g_hits)
      if (py >= r.y0 && py < r.y1) {
        const Kind k = g_items[size_t(r.item)].kind;
        g_tap = r.item;
        g_tap_dir = (k == Kind::Choice || k == Kind::Number) ? (px >= r.value_x0 && px < r.value_mid ? -1 : 1) : 0;
      }
  }
}

// The tap since the last Update as a fresh press (nav, p: this frame's input and the last one's).
static void Touched(Nav& nav, Nav& p) {
  const int tap = std::exchange(g_tap, -1);
  const bool close = std::exchange(g_tap_close, false);
  if (!close && (tap < 0 || tap >= int(g_items.size()) || !Selectable(g_items[size_t(tap)]))) return;
  nav = p = Nav{};
  g_repeat_dir = 0;
  if (close || g_capture != 0) { nav.back = nav.cancel = true; return; }
  g_sel = tap;
  if (g_tap_dir < 0) nav.left = true;
  else if (g_tap_dir > 0) nav.right = true;
  else if (IsFullscreenItem(g_items[size_t(tap)])) nav.right = true;
  else nav.ok = true;
}
