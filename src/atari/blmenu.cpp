// blmenu.cpp - see blmenu.h (src/menu.cpp for llamatron.exe; KEEP ALIKE). menu.cpp: A panel sliding in from the left (half the window or more), drawn in the launcher's look
// (the clean sans, sansfont.h); sections fold (+ / -), all folded at start.
#include "blmenu.h"

#include <algorithm>
#include <cctype>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <utility>
#include <vector>

#include <functional>
#include <string>

#include "../sansfont.h"   // (src/sansfont: the shared kit)

namespace blmenu {
namespace {
// (llamatron) the settings store and the Buttons rows, set by the panel (settings_menu.cpp)
std::function<std::string(const std::string&)> g_get;
std::function<void(const std::string&, const std::string&)> g_set;
std::function<std::string(const std::string&)> g_say;   // {A} and the like: its remap's names
std::string Say(const std::string& s) { return g_say ? g_say(s) : s; }
BindsApi g_binds;
std::string SStr(const std::string& key, const std::string& def) {
  const std::string v = g_get ? g_get(key) : std::string();
  return v.empty() ? def : v;
}
double SNum(const std::string& key, double def) {
  const std::string v = g_get ? g_get(key) : std::string();
  return v.empty() ? def : std::atof(v.c_str());
}
void SSave(const std::string& key, const std::string& value) { if (g_set) g_set(key, value); }
}  // namespace
namespace controls {   // (llamatron) our menu's controls:: calls, through BindsApi
int FnCount() { return g_binds.count ? g_binds.count() + 1 : 1; }   // (function 0 = none)
std::string FnName(int f) { return g_binds.name ? g_binds.name(f - 1) : std::string(); }
std::string ButtonsFor(int f) { return g_binds.buttons ? g_binds.buttons(f - 1) : std::string("-"); }
void Assign(int f, int button) { if (g_binds.assign) g_binds.assign(f - 1, button); }
void ResetDefaults() { if (g_binds.reset) g_binds.reset(); }
}  // namespace controls
void SetStore(std::function<std::string(const std::string&)> get,
              std::function<void(const std::string&, const std::string&)> set) {
  g_get = std::move(get), g_set = std::move(set);
}
void SetBinds(BindsApi api) { g_binds = std::move(api); }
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
// The open text entry (Text items): the item (-1 = none), its text and the cursor (0..size; at size = a new one).
int g_edit = -1;
std::string g_edit_text;
size_t g_edit_pos = 0;
const std::string kTextChars = " ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-.!&_";
SDL_Window* g_text_window = nullptr;   // the window SDL's text input was started on
// The rows as last drawn and the finger on them (Finger): in pixels of the output g_hit_w x g_hit_h.
struct HitRow { int item; float y0, y1, value_x0, value_mid; };
std::vector<HitRow> g_hits;
float g_hit_x0 = 0, g_hit_x1 = 0, g_hit_w = 1, g_hit_h = 1, g_hit_lh = 40;
bool g_finger = false, g_finger_dragged = false;
float g_finger_y0 = 0, g_finger_y = 0, g_finger_rows = 0;
int g_tap = -1, g_tap_dir = 0;   // a row tapped, for the next Update: 0 = A, -1 / +1 = its value down / up
bool g_tap_close = false;
void EndEdit() {
  g_edit = -1;
  if (g_text_window) SDL_StopTextInput(g_text_window);
  g_text_window = nullptr;
}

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
bool Selectable(const Item& i) { return Shown(i); }

const std::string& DefaultValue(const Item& i) { return i.def_value.empty() ? i.values[0] : i.def_value; }

std::string ValueText(const Item& i) {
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
  if (i.kind == Kind::Info) return i.names.empty() ? std::string() : i.names[0];   // (llamatron)
  if (i.kind == Kind::Bind) return g_capture == i.fn ? "press a button..." : controls::ButtonsFor(i.fn);
  if (i.kind == Kind::Text) {
    if (g_edit != int(&i - g_items.data())) {
      const std::string v = SStr(i.key, i.def_value);
      return v.empty() ? "Not set" : v;
    }
    const std::string& t = g_edit_text;   // the cursor's character in brackets
    return t.substr(0, g_edit_pos) + "(" + (g_edit_pos < t.size() ? t.substr(g_edit_pos, 1) : "_") + ")" +
           (g_edit_pos < t.size() ? t.substr(g_edit_pos + 1) : "");
  }
  if (IsFullscreenItem(i) && g_window) return (SDL_GetWindowFlags(g_window) & SDL_WINDOW_FULLSCREEN) ? "On" : "Off";
  if (i.slot_info && g_slot_info) return g_slot_info();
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

Item* Page::Text(const std::string& label, const std::string& key, const std::string& def, int max_chars,
                 int action) {
  Item i;
  i.kind = Kind::Text;
  i.label = label;
  i.key = key;
  i.def_value = def;
  i.hi = max_chars;
  i.action = action;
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

Item* Page::Info(const std::string& label, const std::string& text) {   // (llamatron)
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

void Page::Binds(const std::string& label) {
  Sub(label);
  for (int f = 1; f < controls::FnCount(); ++f) {
    Item i;
    i.kind = Kind::Bind;
    i.label = controls::FnName(f);
    i.fn = f;
    items.push_back(std::move(i));
  }
  Item r;
  r.kind = Kind::ResetBinds;
  r.label = "Reset buttons to defaults";
  items.push_back(std::move(r));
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
    n.reset = btn(SDL_GAMEPAD_BUTTON_NORTH);
  }
  if (keys) {
    n.up |= keys[SDL_SCANCODE_UP];
    n.down |= keys[SDL_SCANCODE_DOWN];
    n.left |= keys[SDL_SCANCODE_LEFT];
    n.right |= keys[SDL_SCANCODE_RIGHT];
    // (while a text entry is open, Z / Backspace / Delete are typing: HandleEvent)
    const bool typing = g_edit >= 0;
    n.ok |= keys[SDL_SCANCODE_RETURN] || (!typing && keys[SDL_SCANCODE_Z]);
    n.back |= keys[SDL_SCANCODE_ESCAPE] || (!typing && keys[SDL_SCANCODE_BACKSPACE]);
    n.cancel |= keys[SDL_SCANCODE_ESCAPE];
    n.reset |= !typing && keys[SDL_SCANCODE_DELETE];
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
  EndEdit();
}

bool HandleEvent(const SDL_Event& e) {
  if (g_edit < 0) return false;
  const size_t max = size_t(g_items[size_t(g_edit)].hi);
  if (e.type == SDL_EVENT_TEXT_INPUT && e.text.text) {
    for (const char* c = e.text.text; *c; ++c)
      if (kTextChars.find(*c) != std::string::npos && g_edit_text.size() < max)
        g_edit_text.insert(g_edit_pos++, 1, *c);
    return true;
  }
  if (e.type == SDL_EVENT_KEY_DOWN) {
    if (e.key.scancode == SDL_SCANCODE_BACKSPACE && g_edit_pos > 0) g_edit_text.erase(--g_edit_pos, 1);
    else if (e.key.scancode == SDL_SCANCODE_DELETE && g_edit_pos < g_edit_text.size()) g_edit_text.erase(g_edit_pos, 1);
    else if (e.key.scancode == SDL_SCANCODE_HOME) g_edit_pos = 0;
    else if (e.key.scancode == SDL_SCANCODE_END) g_edit_pos = g_edit_text.size();
    else return false;
    return true;
  }
  return false;
}
void SetSlotInfo(std::function<std::string()> f) { g_slot_info = std::move(f); }

void Finger(int what, float x, float y) {
  if (!g_open) { g_finger = false; return; }
  const float px = x * g_hit_w, py = y * g_hit_h;
  if (what == 0) {
    g_finger = true, g_finger_dragged = false;
    g_finger_y0 = g_finger_y = py, g_finger_rows = 0;
  } else if (what == 1 && g_finger) {
    if (std::fabs(py - g_finger_y0) > g_hit_lh * 0.6f) g_finger_dragged = true;
    g_finger_rows += (py - g_finger_y) / g_hit_lh;
    g_finger_y = py;
    if (g_finger_dragged && g_edit < 0 && g_capture == 0)   // (the finger pulls the list)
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

namespace {
// Repeat for held directions: the direction to act on this frame (-2 up, 2 down, -1 left, 1 right; 0 = none).
int RepeatDir(const Nav& nav, const Nav& p, uint64_t now) {
  int dir = nav.up ? -2 : nav.down ? 2 : nav.left ? -1 : nav.right ? 1 : 0;
  if (dir != g_repeat_dir) {
    g_repeat_dir = dir;
    bool was = (dir == -2 && p.up) || (dir == 2 && p.down) || (dir == -1 && p.left) || (dir == 1 && p.right);
    g_repeat_at = now + 350000000ull;
    return dir != 0 && !was ? dir : 0;
  }
  if (dir != 0 && now >= g_repeat_at) {
    g_repeat_at = now + 70000000ull;
    return dir;
  }
  return 0;
}

// The open text entry: pad / arrows edit (typing comes through HandleEvent), A / Enter saves, B / Esc cancels.
int UpdateEdit(const Nav& nav, const Nav& p, uint64_t now) {
  const Item& it = g_items[size_t(g_edit)];
  std::string& t = g_edit_text;
  if (nav.back && !p.back) { EndEdit(); return kNone; }
  if (nav.ok && !p.ok) {
    while (!t.empty() && t.back() == ' ') t.pop_back();
    while (!t.empty() && t.front() == ' ') t.erase(0, 1);
    const bool changed = t != SStr(it.key, it.def_value);   // (empty too: the name cleared)
    if (changed) SSave(it.key, t);
    EndEdit();
    return changed ? it.action : kNone;
  }
  if (nav.reset && !p.reset) {   // Y: delete the cursor's character (at the end: the one before it)
    if (g_edit_pos < t.size()) t.erase(g_edit_pos, 1);
    else if (!t.empty()) t.erase(--g_edit_pos, 1);
  }
  const int dir = RepeatDir(nav, p, now);
  if (dir == -1 && g_edit_pos > 0) --g_edit_pos;
  if (dir == 1 && g_edit_pos < t.size()) ++g_edit_pos;
  if (dir == -2 || dir == 2) {   // the cursor's character to the next / previous one (at the end: a new one)
    if (g_edit_pos == t.size()) {
      if (t.size() >= size_t(it.hi)) return kNone;
      t.push_back(' ');
    }
    size_t k = kTextChars.find(t[g_edit_pos]);
    if (k == std::string::npos) k = 0;
    const int n = int(kTextChars.size());
    t[g_edit_pos] = kTextChars[size_t((int(k) + (dir < 0 ? 1 : -1) + n) % n)];
  }
  return kNone;
}

// A on the selected row (not a choice or number: those step).
int Chosen(const Item& it) {
  if (Folds(it)) { g_open_sections[g_sel] = !g_open_sections[g_sel]; return kNone; }
  if (it.kind == Kind::Bind) { g_capture = it.fn; return kNone; }
  if (it.kind == Kind::ResetBinds) { controls::ResetDefaults(); return kNone; }
  if (it.kind == Kind::Button) {
    if (it.closes) Close();
    return it.action;
  }
  if (it.kind == Kind::Text) {
    g_edit = g_sel;
    g_edit_text = SStr(it.key, it.def_value);
    g_edit_pos = g_edit_text.size();
    g_repeat_dir = 0;
    if (g_window && SDL_StartTextInput(g_window)) g_text_window = g_window;
  }
  return kNone;
}
}  // namespace

int Update(const Nav& nav, uint64_t now) {
  for (Item& it : g_items)
    if (it.refresh) it.refresh(it);
  const auto& items = Items();
  if (items.empty()) return kNone;
  if (!Selectable(items[g_sel])) Move(items, 1);
  Nav p = g_prev;
  g_prev = nav;
  const int tap = std::exchange(g_tap, -1);
  if (std::exchange(g_tap_close, false)) {   // (a tap beside the panel: out of the entry / the capture first)
    if (g_capture != 0) g_capture = 0;
    else if (g_edit >= 0) EndEdit();
    else { Close(); return kClose; }
    return kNone;
  }
  if (tap >= 0 && tap < int(items.size()) && Selectable(items[tap])) {
    if (g_capture != 0) { g_capture = 0; return kNone; }
    if (g_edit >= 0) return UpdateEdit(Nav{.ok = true}, Nav{}, now);   // (saved)
    g_sel = tap;
    if (g_tap_dir != 0) { Change(items[g_sel], g_tap_dir); return kNone; }
    if (IsFullscreenItem(items[g_sel])) return kToggleFullscreen;
    return Chosen(items[g_sel]);
  }

  if (g_capture != 0) {            // waiting for a button to bind
    if (nav.cancel && !p.cancel) g_capture = 0;
    else if (nav.new_button >= 0) {
      controls::Assign(g_capture, nav.new_button);
      g_capture = 0;
    }
    return kNone;
  }

  if (g_edit >= 0) return UpdateEdit(nav, p, now);
  if (nav.back && !p.back) { Close(); return kClose; }
  if (nav.ok && !p.ok) {
    const Item& it = items[g_sel];
    if (it.kind != Kind::Choice && it.kind != Kind::Number) return Chosen(it);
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

// Word-wraps text to lines of at most `cols` characters (long words are cut).
std::vector<std::string> Wrap(const std::string& text, int cols) {
  std::vector<std::string> out;
  if (cols < 1) cols = 1;
  std::string line, word;
  auto flush_word = [&]() {
    while (int(word.size()) > cols) {
      if (!line.empty()) out.push_back(line), line.clear();
      out.push_back(word.substr(0, size_t(cols)));
      word.erase(0, size_t(cols));
    }
    if (word.empty()) return;
    if (line.empty()) line = word;
    else if (int(line.size() + 1 + word.size()) <= cols) line += " " + word;
    else out.push_back(line), line = word;
    word.clear();
  };
  for (char c : text) {
    if (c == ' ') flush_word();
    else word.push_back(c);
  }
  flush_word();
  if (!line.empty() || out.empty()) out.push_back(line);
  return out;
}

// The look (owner 2026-12-19, the launcher's new look - the Steam key art's): a near-black panel, warm white text in
// the clean sans (sansfont), the selection a warm white bar with rust red text; square, still, no glow. The game's
// colour (SetAccent) is no longer shown: one look in every game. Sizes in units of a 1080-line screen.
namespace {
using sans::Col;
constexpr Col kPanel{24 / 255.f, 20 / 255.f, 18 / 255.f}, kInk{250 / 255.f, 238 / 255.f, 214 / 255.f};
constexpr Col kSoft{200 / 255.f, 188 / 255.f, 168 / 255.f}, kRust{170 / 255.f, 70 / 255.f, 20 / 255.f};
bool g_paused_note = true;   // "game paused" next to the subtitle

void FillRect(SDL_Renderer* ren, float x, float y, float w, float h, Col c, float a) {
  SDL_SetRenderDrawBlendMode(ren, SDL_BLENDMODE_BLEND);
  SDL_SetRenderDrawColorFloat(ren, c.r, c.g, c.b, a);
  const SDL_FRect r{std::round(x), std::round(y), std::round(w), std::round(h)};
  SDL_RenderFillRect(ren, &r);
}
#ifdef __ANDROID__   // (a phone: read closer, its rows tapped with a finger - about 5 mm each)
constexpr float kRow = 58;
float Unit(int h) { return std::max(0.5f, h / 1080.f) * 1.35f; }
#else
constexpr float kRow = 40;
float Unit(int h) { return std::max(0.5f, h / 1080.f); }
#endif
// Steps in from the left: sections' items 2, a fold's items 4.
int Indent(const Item& i) { return i.kind == Kind::Header || i.section < 0 ? 0 : i.sub >= 0 ? 4 : 2; }
// Titles and section names arrive in capitals (the old look's): shown as "Sound", "Game Files".
std::string Lower(const std::string& s) { return sans::Titled(s); }
}  // namespace

void SetAccent(float, float, float) {}
static bool g_right = false;
void SetRightSide(bool right) { g_right = right; }
void SetPausedNote(bool on) { g_paused_note = on; }

void Draw(SDL_Renderer* ren, int w, int h) {
  for (Item& it : g_items)
    if (it.refresh) it.refresh(it);
  const auto& items = Items();
  if (items.empty()) return;
  g_window = SDL_GetRenderWindow(ren);
  // Slide: eased in over kSlideNs when opening, out when closing.
  uint64_t now = SDL_GetTicksNS();
  float t = std::clamp(float(double(now - g_changed_at) / double(kSlideNs)), 0.f, 1.f);
  float shown = g_open ? t : 1 - t;
  shown = 1 - (1 - shown) * (1 - shown);   // ease out
  if (shown <= 0) return;

  const float u = Unit(h);
  const float ts = 26 * u, lh = std::round(kRow * u), step = 15 * u;   // text size / line height / one indent step
  const float pad = 40 * u;
  const float pw = std::floor(std::min(float(w), std::max(w * 0.46f, 880 * u)));   // panel width
  const float ox = std::round(g_right ? w - pw * shown : -pw * (1 - shown));     // the slide (in from its side)
  const float x0 = ox + pad, room = pw - 2 * pad;

  FillRect(ren, 0, 0, float(w), float(h), kPanel, 0.45f * shown);   // the game behind, dimmed
  FillRect(ren, ox, 0, pw, float(h), kPanel, 0.97f);

  // Title: the game (big) and "Settings - game paused" under it; a rule.
  const std::string title = Say(g_title);
  std::string name = title, sub = "Settings";
  if (size_t d = title.find(" - "); d != std::string::npos) name = title.substr(0, d), sub = title.substr(d + 3);
  name = Lower(name), sub = Lower(sub);
  const bool covered = g_edit >= 0 && SDL_ScreenKeyboardShown(g_window);   // (a phone's keyboard over the rows: typed up here)
  if (covered) {
    sub = items[size_t(g_edit)].label + ":  Enter saves it";
    name = g_edit_text.substr(0, g_edit_pos) + "_" + g_edit_text.substr(g_edit_pos);
  }
  float tu = 40 * u;
  if (sans::Width(name, tu, sans::SemiBold) > room) tu *= room / sans::Width(name, tu, sans::SemiBold);
  sans::Text(ren, name, x0, pad - 6 * u, tu, kInk, 1.f, -1, sans::SemiBold);
  const float sub_y = pad + 46 * u;
  sans::Text(ren, g_paused_note && !covered ? sub + "  -  game paused" : sub, x0, sub_y, 22 * u, kSoft, 1.f, -1);
  const float rule_y = sub_y + 44 * u;
  FillRect(ren, x0, rule_y, room, std::max(1.f, std::round(2 * u)), kInk, 0.5f);

  // Help at the bottom (wrapped), under its own faint rule.
  const Kind sel_kind = items[g_sel].kind;
  bool fingers = false;
#ifdef __ANDROID__
  {   // no pad but the one drawn on the screen (src/android/shim.cpp's, a virtual one)
    int n = 0;
    SDL_JoystickID* ids = SDL_GetGamepads(&n);
    fingers = true;
    for (int k = 0; ids && k < n; ++k) fingers = fingers && SDL_IsJoystickVirtual(ids[k]);
    SDL_free(ids);
  }
#endif
  const std::string help = Say(fingers
      ? (g_edit >= 0 ? "Type, then Enter saves. A tap beside the menu leaves it as it was."
         : g_capture != 0 ? "Press the button to bind. A tap beside the menu leaves it as it was."
         : "Tap a line to choose or change it: a value's left half goes back, its right half on. Drag to scroll. Tap beside the menu to close it.")
      : g_edit >= 0
      ? "Up / Down change the letter, Left / Right move, {Y} deletes - or type. {A} / Enter saves, {B} / Esc cancels."
      : sel_kind == Kind::Text
      ? "{A}: change it (pad or keyboard). {B} / {Back} closes."
      : g_capture != 0
      ? "Press the button to bind ({Back} cancels). A bound button pressed again is removed."
      : sel_kind == Kind::Bind
      ? "{A}, then press a button to bind it to this (pressing a bound one again removes it). {B} / {Back} closes."
      : "Up / Down choose. Left / Right change, or fold / open a section. {A} selects. {B} / {Back} closes.");
  const float hs = 20 * u, hlh = std::round(30 * u);
  auto help_lines = sans::Wrap(help, hs, room);
  const float help_top = h - pad - float(help_lines.size()) * hlh + 6 * u;
  for (size_t k = 0; k < help_lines.size(); ++k)
    sans::Text(ren, help_lines[k], x0, help_top + float(k) * hlh, hs, kSoft, 1.f, -1);
  const float help_rule = help_top - 20 * u;
  FillRect(ren, x0, help_rule, room, std::max(1.f, std::round(1 * u)), kInk, 0.25f);
  const float list_top = rule_y + 24 * u, list_bottom = help_rule - 16 * u;

  // Lay out the shown items: label wrapped beside a right-aligned value; a long value gets its own line.
  struct Row { int item; std::vector<std::string> label; std::string value; bool value_below; int indent; bool folds, open; };
  std::vector<Row> rows;
  int sel_line0 = 0, sel_lines = 1, total = 0;
  for (size_t k = 0; k < items.size(); ++k) {
    const Item& it = items[k];
    if (!Shown(it)) continue;
    Row r{int(k), {}, "", false, 0, false, false};
    bool sel = int(k) == g_sel;
    const bool head = it.kind == Kind::Header || it.kind == Kind::Sub || Folds(it);
    const sans::Weight wt = head || sel ? sans::SemiBold : sans::Regular;
    // a label's own leading spaces indent it further (an option that belongs to the one above it)
    const size_t lead = std::min(it.label.find_first_not_of(' '), it.label.size());
    std::string text = Say(it.label.substr(lead));   // ({LB} and the like: the pad in use)
    if (head) text = Lower(text);
    const int indent = Indent(it) + int(lead);
    r.indent = indent;
    const float avail = room - indent * step;
    if (Folds(it)) {
      r.folds = true, r.open = g_open_sections[k];
      r.label = sans::Wrap(text, ts, avail - 2 * step, wt);
    } else {
      r.value = Say(ValueText(it));
      if (sel && !r.value.empty() && (it.kind == Kind::Choice || it.kind == Kind::Number || IsFullscreenItem(it)))
        r.value = "<  " + r.value + "  >";
      const float vw = r.value.empty() ? 0 : sans::Width(r.value, ts, sans::Medium) + 2 * step;
      float lw = avail - vw;
      if (vw > 0 && sans::Width(text, ts, wt) > lw && lw < avail / 2) { r.value_below = true; lw = avail; }
      r.label = sans::Wrap(text, ts, lw, wt);
    }
    if (r.label.empty()) r.label.push_back("");
    int n = int(r.label.size()) + (r.value_below ? 1 : 0);
    if (sel) sel_line0 = total, sel_lines = n;
    total += n;
    rows.push_back(std::move(r));
  }
  // Scroll so the selection is in view.
  const int view_lines = std::max(1, int((list_bottom - list_top) / lh));
  if (sel_line0 < g_scroll) g_scroll = float(sel_line0);
  if (sel_line0 + sel_lines > g_scroll + view_lines) g_scroll = float(sel_line0 + sel_lines - view_lines);
  g_scroll = std::clamp(g_scroll, 0.f, float(std::max(0, total - view_lines)));

  const float text_dy = std::round((lh - ts) / 2 - 2 * u);
  float y = list_top - g_scroll * lh;
  g_hits.clear();
  g_hit_x0 = ox, g_hit_x1 = ox + pw, g_hit_w = float(w), g_hit_h = float(h), g_hit_lh = lh;
  for (const Row& r : rows) {
    const Item& it = items[r.item];
    int n = int(r.label.size()) + (r.value_below ? 1 : 0);
    bool sel = r.item == g_sel;
    if (const float y0 = std::max(y, list_top), y1 = std::min(y + n * lh, list_bottom); y1 > y0) {
      const float vw = r.value.empty() ? 0 : sans::Width(r.value, ts, sans::Medium);
      g_hits.push_back({r.item, y0, y1, ox + pw - pad - vw - 2 * step, ox + pw - pad - vw / 2});
    }
    auto in_view = [&](float ly) { return ly >= list_top - 0.5f && ly + lh <= list_bottom + 0.5f; };
    if (sel) {   // the selection: a warm white bar, its text rust red
      float y0 = std::max(y, list_top), y1 = std::min(y + n * lh, list_bottom);
      if (y1 > y0) FillRect(ren, ox + pad - 14 * u, y0, room + 28 * u, y1 - y0, kInk, 1.f);
    }
    const bool header = it.kind == Kind::Header, sub_head = it.kind == Kind::Sub;
    const bool head = header || sub_head || r.folds;
    float lx = x0 + r.indent * step;
    const Col lc = sel ? kRust : head ? kInk : kSoft;
    const sans::Weight wt = head || sel ? sans::SemiBold : sans::Regular;
    if (r.folds) {
      if (in_view(y)) sans::Text(ren, r.open ? "\xe2\x80\x93" : "+", lx + step * 0.6f, y + text_dy, ts, lc, 1.f, 0, sans::SemiBold);
      lx += 2 * step;
    }
    for (size_t k = 0; k < r.label.size(); ++k)
      if (in_view(y + k * lh)) sans::Text(ren, r.label[k], lx, y + k * lh + text_dy, ts, lc, 1.f, -1, wt);
    if (!r.value.empty()) {
      float vy = r.value_below ? y + r.label.size() * lh : y;
      if (in_view(vy)) sans::Text(ren, r.value, ox + pw - pad, vy + text_dy, ts, sel ? kRust : kInk, 1.f, 1, sans::Medium);
    }
    y += n * lh;
  }
  // Where in the list: a thin bar at the panel's edge.
  if (total > view_lines) {
    const float view = view_lines * lh, bh = view * view_lines / total, by = list_top + (view - bh) * g_scroll / (total - view_lines);
    FillRect(ren, ox + pw - 14 * u, list_top, 5 * u, view, kInk, 0.15f);
    FillRect(ren, ox + pw - 14 * u, by, 5 * u, bh, kInk, 1.f);
  }
}

void Toast(const std::string& text, uint64_t now) {
  g_toast = text;
  g_toast_until = now + 1500000000ull;
}

bool ToastShown(uint64_t now) { return now < g_toast_until && !g_toast.empty(); }

void DrawToast(SDL_Renderer* ren, int w, int h, uint64_t now) {
  if (now >= g_toast_until || g_toast.empty()) return;
  const float u = Unit(h), ts = 24 * u;
  const std::string text = Lower(g_toast);
  const float tw = sans::Width(text, ts, sans::Medium);
  const float bw = tw + 56 * u, bh = 56 * u, bx = std::round((w - bw) / 2), by = std::round(h - bh - 200 * u);
  FillRect(ren, bx, by, bw, bh, kInk, 1.f);
  sans::Text(ren, text, w / 2.f, by + (bh - ts) / 2 - 2 * u, ts, kRust, 1.f, 0, sans::Medium);
}

void SetSay(std::function<std::string(const std::string&)> say) { g_say = std::move(say); }   // (llamatron)

}  // namespace blmenu
