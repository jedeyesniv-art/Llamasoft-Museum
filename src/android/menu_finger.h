// menu_finger.h - a finger on the folded-in collections' menus (Lightsynth's, Tempest's, Defender 2000's, Trip-A-Tron's).
// Included INSIDE each menu's namespace, after its variables; Android only. src/menu_touch.h says what the touches do
// (each menu's file includes it, outside its namespace, with menu_look_sdl.h). A tap becomes the pad's press: Touched()
// in Update.
static menulook::Touch g_touch;
// The window's corners where the menu is drawn (native Tempest 2000's has a place of its own inside the picture).
static float g_win_x0 = 0, g_win_y0 = 0, g_win_x1 = 1, g_win_y1 = 1;

static void HitFrame(SDL_Renderer* ren) {
  int w = 1, h = 1;
  if (SDL_Window* win = SDL_GetRenderWindow(ren)) SDL_GetWindowSize(win, &w, &h);
  SDL_RenderCoordinatesFromWindow(ren, 0, 0, &g_win_x0, &g_win_y0);
  SDL_RenderCoordinatesFromWindow(ren, float(w), float(h), &g_win_x1, &g_win_y1);
  g_touch.rows.clear();
  g_touch.Step(SDL_GetTicksNS(), g_changed_at, g_scroll);
}

static void HitRow(int item, float y0, float y1, float x0, float mid) {
  const Kind k = g_items[size_t(item)].kind;
  g_touch.rows.push_back({item, y0, y1, x0, mid, k == Kind::Choice, k == Kind::Number});
}

void Finger(int what, float x, float y) {
  if (!g_open) return;
  g_touch.Finger(what, g_win_x0 + x * (g_win_x1 - g_win_x0), g_win_y0 + y * (g_win_y1 - g_win_y0), g_capture == 0,
                 SDL_GetTicksNS());
}

// The tap since the last Update as a fresh press (nav, p: this frame's input and the last one's).
static void Touched(Nav& nav, Nav& p) {
  if (nav.up || nav.down || nav.left || nav.right || nav.ok) g_touch.free = false;
  const menulook::Touch::Tap tap = g_touch.Take(SDL_GetTicksNS());
  if (!tap.close && (tap.item < 0 || tap.item >= int(g_items.size()) || !Selectable(g_items[size_t(tap.item)]))) return;
  nav = p = Nav{};
  g_repeat_dir = 0;
  if (tap.close || g_capture != 0) { nav.back = nav.cancel = true; return; }
  g_sel = tap.item;
  if (tap.dir == menulook::Touch::kSelect) return;
  if (tap.dir < 0) nav.left = true;
  else if (tap.dir > 0) nav.right = true;
  else if (IsFullscreenItem(g_items[size_t(tap.item)])) nav.right = true;
  else nav.ok = true;
}
