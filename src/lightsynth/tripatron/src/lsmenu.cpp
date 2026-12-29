// lsmenu.cpp - see lsmenu.h (the collection's src/menu.cpp, renamed; keep alike). A panel sliding in from the left
// (half the window or more), drawn in the launcher's look
// (menu_look.h: shared by every menu of the collection); sections fold (+ / -), all folded at start.
#include "lsmenu.h"

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <utility>
#include <vector>

#include "../../../menu_look_sdl.h"
#include "../../../pads.h"   // (Say)
#include "settings.h"   // Llamatron's: numbers

namespace lsmenu {
// Llamatron's settings hold numbers: a Choice's values are "0", "1"... and Numbers are numbers; the adapter below
// gives the menu the text API it was written for. Every change is saved and applied at once (SetApply).
namespace {
std::function<void()> g_apply_cb;
std::string SStr(const std::string& key, const std::string& def) {
  if (!settings::Has(key)) return def;
  char buf[32];
  std::snprintf(buf, sizeof buf, "%g", settings::Get(key, 0));
  return buf;
}
double SNum(const std::string& key, double def) { return settings::Get(key, def); }
void SSave(const std::string& key, const std::string& value) {
  settings::Set(key, std::atof(value.c_str()));
  settings::Save();
  if (g_apply_cb) g_apply_cb();
}
}  // namespace
void SetApply(std::function<void()> apply) { g_apply_cb = std::move(apply); }
// (No button remapping here: Llamatron has its own. The menu's Bind rows are never made.)
namespace controls {
inline std::string ButtonsFor(int) { return {}; }
inline void Assign(int, int) {}
inline void ResetDefaults() {}
}  // namespace controls
namespace {

std::string g_title = "SETTINGS";
std::vector<Item> g_items;
std::vector<bool> g_open_sections;      // per item index (headers); folded at start

const std::vector<Item>& Items() { return g_items; }

bool g_open = false;
int g_sel = 0;
uint64_t g_changed_at = 0;           // when it last opened / closed (the slide)
constexpr uint64_t kSlideNs = 180000000ull;
float g_scroll = 0;                   // first shown line (in lines)
Nav g_prev;
int g_repeat_dir = 0;      // -1 left / +1 right / -2 up / +2 down
uint64_t g_repeat_at = 0;
int g_capture = 0;                    // the function waiting for a button (0 = none)
std::string g_toast;
uint64_t g_toast_until = 0;
std::function<std::string()> g_slot_info;

bool Visible(const Item& i) { return !i.when || i.when(); }

bool Open(int section) { return section < 0 || (section < int(g_open_sections.size()) && g_open_sections[section]); }
bool Shown(const Item& i) {
  if (i.kind == Kind::Header) return !i.label.empty() && Visible(i);
  if (!Visible(i) || !Open(i.section)) return false;
  if (i.kind == Kind::Sub) {   // only while something in it can show
    if (i.label.empty()) return false;
    const int k = int(&i - g_items.data());
    for (size_t j = size_t(k) + 1; j < g_items.size() && g_items[j].sub == k; ++j)
      if (Visible(g_items[j])) return true;
    return false;
  }
  return i.sub < 0 || Open(i.sub);
}
bool Folds(const Item& i) { return i.kind == Kind::Header || i.kind == Kind::Sub; }
SDL_Window* g_window = nullptr;   // the window drawn into last (Fullscreen's On / Off)
bool IsFullscreenItem(const Item& i) { return i.kind == Kind::Button && i.action == kToggleFullscreen; }
bool Selectable(const Item& i) { return Shown(i) && i.kind != Kind::Info; }

const std::string& DefaultValue(const Item& i) { return i.def_value.empty() ? i.values[0] : i.def_value; }

std::string ValueText(const Item& i) {
  if (i.text) return i.text();
  if (i.kind == Kind::Choice) {
    std::string cur = SStr(i.key, DefaultValue(i));
    for (size_t k = 0; k < i.values.size(); ++k)
      if (i.values[k] == cur) return i.names[k];
    return cur;
  }
  if (i.kind == Kind::Number) {
    char buf[32];
    std::snprintf(buf, sizeof buf, i.fmt, SNum(i.key, i.def));
    return buf;
  }
  if (i.kind == Kind::Bind) return g_capture == i.fn ? "press a button..." : controls::ButtonsFor(i.fn);
  if (IsFullscreenItem(i) && g_window) return (SDL_GetWindowFlags(g_window) & SDL_WINDOW_FULLSCREEN) ? "On" : "Off";
  if (i.slot_info && g_slot_info) return g_slot_info();
  if (i.kind == Kind::Info) return i.names.empty() ? "" : i.names[0];
  return "";
}

void Change(const Item& i, int dir) {
  if (i.kind == Kind::Choice) {
    std::string cur = SStr(i.key, DefaultValue(i));
    int k = 0;
    for (size_t n = 0; n < i.values.size(); ++n)
      if (i.values[n] == cur) k = int(n);
    k = (k + dir + int(i.values.size())) % int(i.values.size());
    SSave(i.key, i.values[k]);
  } else if (i.kind == Kind::Number) {
    double v = SNum(i.key, i.def) + dir * i.step;
    v = std::clamp(std::round(v / i.step) * i.step, i.lo, i.hi);
    char buf[32];
    std::snprintf(buf, sizeof buf, i.fmt, v);
    SSave(i.key, buf);
  }
}

void Move(const std::vector<Item>& items, int dir) {
  int n = int(items.size());
  for (int k = 1; k <= n; ++k) {
    int s = ((g_sel + dir * k) % n + n) % n;
    if (Selectable(items[s])) { g_sel = s; return; }
  }
}

}  // namespace

void Page::Header(const std::string& label) {
  Item i;
  i.kind = Kind::Header;
  i.label = label;
  items.push_back(std::move(i));
}

Item* Page::Choice(const std::string& label, const std::string& key, std::vector<std::string> values,
                   std::vector<std::string> names) {
  Item i;
  i.kind = Kind::Choice;
  i.label = label;
  i.key = key;
  i.values = std::move(values);
  i.names = std::move(names);
  items.push_back(std::move(i));
  return &items.back();
}

Item* Page::Number(const std::string& label, const std::string& key, double lo, double hi, double step,
                   const char* fmt, double def) {
  Item i;
  i.kind = Kind::Number;
  i.label = label;
  i.key = key;
  i.lo = lo; i.hi = hi; i.step = step; i.fmt = fmt; i.def = def;
  items.push_back(std::move(i));
  return &items.back();
}

Item* Page::Button(const std::string& label, int action, bool closes) {
  Item i;
  i.kind = Kind::Button;
  i.label = label;
  i.action = action;
  i.closes = closes;
  items.push_back(std::move(i));
  return &items.back();
}

Item* Page::Info(const std::string& label, const std::string& text) {
  Item i;
  i.kind = Kind::Info;
  i.label = label;
  i.names = {text};
  items.push_back(std::move(i));
  return &items.back();
}

void Page::Sub(const std::string& label) {
  Item i;
  i.kind = Kind::Sub;
  i.label = label;
  items.push_back(std::move(i));
}

void SetPage(const std::string& title, Page page) {
  g_title = title;
  g_items = std::move(page.items);
  int sec = -1, sub = -1;
  for (size_t k = 0; k < g_items.size(); ++k) {
    Item& it = g_items[k];
    if (it.kind == Kind::Header) {
      sec = it.label.empty() ? -1 : int(k);
      sub = -1;
    } else if (it.kind == Kind::Sub) {
      it.section = sec;
      sub = it.label.empty() ? -1 : int(k);
    } else {
      it.section = sec;
      it.sub = sub;
    }
  }
  g_open_sections.assign(g_items.size(), false);
  g_sel = 0;
}

Nav ReadNav(SDL_Gamepad* pad, const bool* keys) {
  Nav n;
  if (pad) {
    auto btn = [&](SDL_GamepadButton b) { return SDL_GetGamepadButton(pad, b); };
    int lx = SDL_GetGamepadAxis(pad, SDL_GAMEPAD_AXIS_LEFTX), ly = SDL_GetGamepadAxis(pad, SDL_GAMEPAD_AXIS_LEFTY);
    n.up = btn(SDL_GAMEPAD_BUTTON_DPAD_UP) || ly < -20000;
    n.down = btn(SDL_GAMEPAD_BUTTON_DPAD_DOWN) || ly > 20000;
    n.left = btn(SDL_GAMEPAD_BUTTON_DPAD_LEFT) || lx < -20000;
    n.right = btn(SDL_GAMEPAD_BUTTON_DPAD_RIGHT) || lx > 20000;
    n.ok = btn(SDL_GAMEPAD_BUTTON_SOUTH);
    n.back = btn(SDL_GAMEPAD_BUTTON_EAST) || btn(SDL_GAMEPAD_BUTTON_BACK);
    n.cancel = btn(SDL_GAMEPAD_BUTTON_BACK);
  }
  if (keys) {
    n.up |= keys[SDL_SCANCODE_UP];
    n.down |= keys[SDL_SCANCODE_DOWN];
    n.left |= keys[SDL_SCANCODE_LEFT];
    n.right |= keys[SDL_SCANCODE_RIGHT];
    n.ok |= keys[SDL_SCANCODE_RETURN] || keys[SDL_SCANCODE_Z];
    n.back |= keys[SDL_SCANCODE_ESCAPE] || keys[SDL_SCANCODE_BACKSPACE];
    n.cancel |= keys[SDL_SCANCODE_ESCAPE];
  }
  return n;
}

bool IsOpen() { return g_open; }
bool Shown() {
  if (g_open) return true;
  return SDL_GetTicksNS() < g_changed_at + kSlideNs;   // sliding out
}
void Open(bool expand_all) {
  if (expand_all) {   // (tests) every section open; the folds inside too with MENU_ALL_SUBS=1
    const bool subs = std::getenv("MENU_ALL_SUBS") != nullptr;
    for (size_t k = 0; k < g_items.size(); ++k)
      if (g_items[k].kind == Kind::Header || (subs && g_items[k].kind == Kind::Sub)) g_open_sections[k] = true;
  }
  if (!g_open) g_changed_at = SDL_GetTicksNS();
  g_open = true;
  g_prev = Nav{true, true, true, true, true, true, true};  // ignore buttons already held
  g_repeat_dir = 0;
  g_capture = 0;
  // Tests: MENU_SELECT=N starts with the selection N rows down (screenshots of a selected value).
  if (const char* e = std::getenv("MENU_SELECT"))
    for (int k = std::atoi(e); k > 0; --k) Move(g_items, 1);
}
void Close() {
  if (g_open) g_changed_at = SDL_GetTicksNS();
  g_open = false;
  g_capture = 0;
}
void SetSlotInfo(std::function<std::string()> f) { g_slot_info = std::move(f); }

#ifdef __ANDROID__
#include "../../../android/menu_finger.h"
#endif

int Update(const Nav& input, uint64_t now) {
  Nav nav = input;
  const auto& items = Items();
  if (items.empty()) return kNone;
  if (!Selectable(items[g_sel])) Move(items, 1);
  Nav p = g_prev;
  g_prev = nav;
#ifdef __ANDROID__
  Touched(nav, p);
#endif

  if (g_capture != 0) {            // waiting for a button to bind
    if (nav.cancel && !p.cancel) g_capture = 0;
    else if (nav.new_button >= 0) {
      controls::Assign(g_capture, nav.new_button);
      g_capture = 0;
    }
    return kNone;
  }

  if (nav.back && !p.back) { Close(); return kClose; }
  if (nav.ok && !p.ok) {
    const Item& it = items[g_sel];
    if (Folds(it)) { g_open_sections[g_sel] = !g_open_sections[g_sel]; return kNone; }
    if (it.kind == Kind::Bind) { g_capture = it.fn; return kNone; }
    if (it.kind == Kind::ResetBinds) { controls::ResetDefaults(); return kNone; }
    if (it.kind == Kind::Button) {
      if (it.closes) Close();
      return it.action;
    }
    Change(it, 1);
  }
  int dir = nav.up ? -2 : nav.down ? 2 : nav.left ? -1 : nav.right ? 1 : 0;
  bool fire = false;
  if (dir != g_repeat_dir) {
    g_repeat_dir = dir;
    // A fresh press only when it was not already held when the menu opened.
    bool was = (dir == -2 && p.up) || (dir == 2 && p.down) || (dir == -1 && p.left) || (dir == 1 && p.right);
    fire = dir != 0 && !was;
    g_repeat_at = now + 350000000ull;
  } else if (dir != 0 && now >= g_repeat_at) {
    fire = true;
    g_repeat_at = now + 70000000ull;
  }
  if (fire) {
    const bool fresh = g_repeat_at == now + 350000000ull;   // (not a held repeat)
    if (dir == -2 || dir == 2) Move(items, dir / 2);
    else if (Folds(items[g_sel])) g_open_sections[g_sel] = dir > 0;   // right opens, left folds
    else if (IsFullscreenItem(items[g_sel])) { if (fresh) return kToggleFullscreen; }
    else Change(items[g_sel], dir);
  }
  return kNone;
}

// The look: menu_look.h's, shared by every menu of the collection.
namespace {
bool g_paused_note = true;   // "game paused" next to the subtitle
}  // namespace

void SetAccent(float, float, float) {}   // (a game's own colour is no longer shown: one look in every game)
void SetPausedNote(bool on) { g_paused_note = on; }

void Draw(SDL_Renderer* ren, int w, int h) {
  const auto& items = Items();
  if (items.empty()) return;
  menulook::Panel m;
  m.shown = menulook::Shown01(g_open, SDL_GetTicksNS() - g_changed_at, kSlideNs);
  if (m.shown <= 0) return;
  m.title = pads::Say(g_title);
  m.paused_note = g_paused_note;
  const Kind sel_kind = items[g_sel].kind;
  m.help = pads::Say(g_capture != 0
      ? "Press the button to bind ({Back} cancels). A bound button pressed again is removed."
      : menulook::Fingers()
      ? menulook::kFingerHelp
      : sel_kind == Kind::Bind
      ? "{A}, then press a button to bind it to this (pressing a bound one again removes it). {B} / {Back} closes."
      : "Up / Down choose. Left / Right change, or fold / open a section. {A} selects. {B} / {Back} closes.");
  for (size_t k = 0; k < items.size(); ++k) {
    const Item& it = items[k];
    if (!Shown(it)) continue;
    m.lines.push_back(menulook::LineOf(it, int(k), g_sel, Folds(it), Folds(it) && g_open_sections[k], IsFullscreenItem(it),
                                       pads::Say(it.label), Folds(it) ? "" : pads::Say(ValueText(it))));
  }
  menulook::SdlPainter paint{ren};
#ifdef __ANDROID__
  HitFrame(ren);
  const menulook::Hits hits = menulook::Draw(paint, w, h, m, g_scroll, [](int item, float y0, float y1, float x0, float mid) {
    g_hits.push_back({item, y0, y1, x0, mid});
  });
  g_hit_x0 = hits.x0, g_hit_x1 = hits.x1, g_hit_lh = hits.line;
#else
  menulook::Draw(paint, w, h, m, g_scroll, [](int, float, float, float, float) {});
#endif
}

void Toast(const std::string& text, uint64_t now) {
  g_toast = text;
  g_toast_until = now + 1500000000ull;
}

void DrawToast(SDL_Renderer* ren, int w, int h, uint64_t now) {
  if (now >= g_toast_until || g_toast.empty()) return;
  menulook::SdlPainter paint{ren};
  menulook::DrawToast(paint, w, h, g_toast);
}

}  // namespace lsmenu
