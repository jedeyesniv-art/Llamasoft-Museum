// menu.cpp - see menu.h. A panel sliding in from the left (half the window or more), drawn in the launcher's look
// (menu_look.h: shared by every menu of the collection); sections fold (+ / -), all folded at start.
#include "menu.h"

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <utility>
#include <vector>

#include "../menu_look_sdl.h"
#include "../pads.h"
#include "controls.h"
#include "settings.h"

namespace menu {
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
bool g_key_capture = false;           // a keyboard row waiting for a key (g_key_fn: function, or -1 - direction)
int g_key_fn = 0;
int g_reset_armed = -1;               // the ResetAll item waiting for its second A (-1 = none)
int g_reset_done = -1;                // the ResetAll item just used ("Done" until the selection moves)
std::string g_toast;
uint64_t g_toast_until = 0;
std::function<std::string()> g_slot_info;
// The open text entry (Text items): the item (-1 = none), its text and the cursor (0..size; at size = a new one).
int g_edit = -1;
std::string g_edit_text;
size_t g_edit_pos = 0;
const std::string kTextChars = " ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-.!&_";
SDL_Window* g_text_window = nullptr;   // the window SDL's text input was started on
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
    std::string cur = settings::Str(i.key, DefaultValue(i));
    for (size_t k = 0; k < i.values.size(); ++k)
      if (i.values[k] == cur) return i.names[k];
    return cur;
  }
  if (i.kind == Kind::Number) {
    char buf[32];
    std::snprintf(buf, sizeof buf, i.fmt, settings::Num(i.key, i.def));
    return buf;
  }
  if (i.kind == Kind::Bind) return g_capture == i.fn ? "press a button..." : controls::ButtonsFor(i.fn);
  if (i.kind == Kind::KeyBind) {
    if (g_key_capture && g_key_fn == i.fn) return "press a key...";
    return i.fn > 0 ? controls::KeysFor(i.fn) : controls::DirKeysFor(-1 - i.fn);
  }
  if (i.kind == Kind::Text) {
    if (g_edit != int(&i - g_items.data())) {
      const std::string v = settings::Str(i.key, i.def_value);
      return v.empty() ? "Not set" : v;
    }
    const std::string& t = g_edit_text;   // the cursor's character in brackets
    return t.substr(0, g_edit_pos) + "(" + (g_edit_pos < t.size() ? t.substr(g_edit_pos, 1) : "_") + ")" +
           (g_edit_pos < t.size() ? t.substr(g_edit_pos + 1) : "");
  }
  if (IsFullscreenItem(i) && g_window) return (SDL_GetWindowFlags(g_window) & SDL_WINDOW_FULLSCREEN) ? "On" : "Off";
  if (i.slot_info && g_slot_info) return g_slot_info();
  if (i.kind == Kind::ResetAll) {
    const int k = int(&i - g_items.data());
    return k == g_reset_armed ? "A again to confirm" : k == g_reset_done ? "Done" : "";
  }
  return "";
}

void Change(const Item& i, int dir) {
  if (i.kind == Kind::Choice) {
    std::string cur = settings::Str(i.key, DefaultValue(i));
    int k = 0;
    for (size_t n = 0; n < i.values.size(); ++n)
      if (i.values[n] == cur) k = int(n);
    k = (k + dir + int(i.values.size())) % int(i.values.size());
    settings::Save(i.key, i.values[k]);
  } else if (i.kind == Kind::Number) {
    double v = settings::Num(i.key, i.def) + dir * i.step;
    v = std::clamp(std::round(v / i.step) * i.step, i.lo, i.hi);
    char buf[32];
    std::snprintf(buf, sizeof buf, i.fmt, v);
    settings::Save(i.key, buf);
  }
}

// Defaults. A setting's default is what a fresh settings file gives it: the program's default text when it has the
// key, else the item's own default (the value used while the key is missing).
bool Resettable(const Item& i) { return (i.kind == Kind::Choice || i.kind == Kind::Number) && !i.key.empty(); }

std::string DefaultStored(const Item& i) {
  if (i.kind == Kind::Choice) return settings::Default(i.key, DefaultValue(i));
  char buf[32];
  std::snprintf(buf, sizeof buf, i.fmt, std::atof(settings::Default(i.key, std::to_string(i.def)).c_str()));
  return buf;   // stored as Change stores it
}

// Both read as numbers (all of them): compared as numbers ("1" == "1.0").
bool SameNumber(const std::string& a, const std::string& b) {
  char *ea = nullptr, *eb = nullptr;
  double x = std::strtod(a.c_str(), &ea), y = std::strtod(b.c_str(), &eb);
  return ea != a.c_str() && eb != b.c_str() && *ea == 0 && *eb == 0 && std::fabs(x - y) < 1e-9;
}

bool IsDefault(const Item& i) {
  if (!Resettable(i)) return true;
  const std::string def = DefaultStored(i);
  if (i.kind == Kind::Number)
    return std::fabs(settings::Num(i.key, i.def) - std::atof(def.c_str())) < std::max(i.step, 1e-6) * 0.5;
  const std::string cur = settings::Str(i.key, DefaultValue(i));
  return cur == def || SameNumber(cur, def);
}

// The default as the menu shows it ("100%", "0.35").
std::string DefaultName(const Item& i) {
  const std::string def = DefaultStored(i);
  if (i.kind == Kind::Choice)
    for (size_t k = 0; k < i.values.size() && k < i.names.size(); ++k)
      if (i.values[k] == def || SameNumber(i.values[k], def)) return i.names[k];
  return def;
}

void ResetItem(const Item& i) {
  if (Resettable(i) && !IsDefault(i)) settings::Save(i.key, DefaultStored(i));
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
  Sub("Keyboard");
  for (int d = 0; d < controls::kDirCount; ++d) {
    Item i;
    i.kind = Kind::KeyBind;
    i.label = controls::DirName(d);
    i.fn = -1 - d;
    items.push_back(std::move(i));
  }
  for (int f = 1; f < controls::FnCount(); ++f) {
    Item i;
    i.kind = Kind::KeyBind;
    i.label = controls::FnName(f);
    i.fn = f;
    items.push_back(std::move(i));
  }
  Item k;
  k.kind = Kind::ResetKeys;
  k.label = "Reset keys to defaults";
  items.push_back(std::move(k));
}

void Page::ResetAll() {
  Item r;
  r.kind = Kind::ResetAll;
  r.label = "Reset all settings to defaults";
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
  g_prev = Nav{true, true, true, true, true, true, true, true};  // ignore buttons already held
  g_repeat_dir = 0;
  g_capture = 0;
  g_key_capture = false;
  g_reset_armed = g_reset_done = -1;
  EndEdit();
  // Tests: MENU_HOME=1 - every opening starts at the top with the sections closed (scripted presses that open the
  // menu more than once in a run).
  if (std::getenv("MENU_HOME")) {
    g_open_sections.assign(g_items.size(), false);
    g_sel = 0;
  }
  // Tests: MENU_SELECT=N starts with the selection N rows down (screenshots of a selected value).
  if (const char* e = std::getenv("MENU_SELECT"))
    for (int k = std::atoi(e); k > 0; --k) Move(g_items, 1);
  // Tests: MENU_EDIT=N opens the selected Text item's entry, the cursor N characters in.
  if (const char* e = std::getenv("MENU_EDIT"); e && g_items[size_t(g_sel)].kind == Kind::Text) {
    g_edit = g_sel;
    g_edit_text = settings::Str(g_items[size_t(g_sel)].key, g_items[size_t(g_sel)].def_value);
    g_edit_pos = std::min(size_t(std::atoi(e)), g_edit_text.size());
  }
  // Tests: MENU_RESET=item resets the selected setting (Y), =all every setting (Reset all, confirmed).
  if (const char* e = std::getenv("MENU_RESET")) {
    for (Item& i : g_items) {
      if (i.refresh) i.refresh(i);
      if (std::string(e) == "all" || &i == &g_items[size_t(g_sel)]) ResetItem(i);
    }
  }
}
void Close() {
  if (g_open) g_changed_at = SDL_GetTicksNS();
  g_open = false;
  g_capture = 0;
  g_key_capture = false;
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
    const bool changed = !t.empty() && t != settings::Str(it.key, it.def_value);
    if (changed) settings::Save(it.key, t);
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
}  // namespace

#ifdef __ANDROID__
#include "../android/menu_finger.h"
#endif

int Update(const Nav& input, uint64_t now) {
  Nav nav = input;
  for (Item& it : g_items)
    if (it.refresh) it.refresh(it);
  const auto& items = Items();
  if (items.empty()) return kNone;
  if (!Selectable(items[g_sel])) Move(items, 1);
  Nav p = g_prev;
  g_prev = nav;
#ifdef __ANDROID__
  Touched(nav, p);
#endif

  if (g_key_capture) {             // waiting for a key to bind (Esc / Back cancels)
    if (nav.cancel && !p.cancel) g_key_capture = false;
    else if (SDL_Scancode k = controls::NewKey(); k != SDL_SCANCODE_UNKNOWN) {
      controls::AssignKey(g_key_fn, k);
      g_key_capture = false;
    }
    return kNone;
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
  if (nav.reset && !p.reset) ResetItem(items[g_sel]);
  if (nav.ok && !p.ok) {
    const Item& it = items[g_sel];
    if (Folds(it)) { g_open_sections[g_sel] = !g_open_sections[g_sel]; return kNone; }
    if (it.kind == Kind::Bind) { g_capture = it.fn; return kNone; }
    if (it.kind == Kind::ResetBinds) { controls::ResetDefaults(); return kNone; }
    if (it.kind == Kind::KeyBind) {
      controls::NewKey();   // (keys already down, the Enter that chose the row among them, don't count)
      g_key_capture = true;
      g_key_fn = it.fn;
      return kNone;
    }
    if (it.kind == Kind::ResetKeys) { controls::ResetKeys(); return kNone; }
    if (it.kind == Kind::ResetAll) {
      if (g_reset_armed != g_sel) { g_reset_armed = g_sel; g_reset_done = -1; return kNone; }
      for (Item& i : g_items) {
        if (i.refresh) i.refresh(i);
        ResetItem(i);
      }
      g_reset_armed = -1;
      g_reset_done = g_sel;
      return kNone;
    }
    if (it.kind == Kind::Button) {
      if (it.closes) Close();
      return it.action;
    }
    if (it.kind == Kind::Text) {
      g_edit = g_sel;
      g_edit_text = settings::Str(it.key, it.def_value);
      g_edit_pos = g_edit_text.size();
      g_repeat_dir = 0;
      if (g_window && SDL_StartTextInput(g_window)) g_text_window = g_window;
      return kNone;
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
    if (dir == -2 || dir == 2) { Move(items, dir / 2); g_reset_armed = g_reset_done = -1; }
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

template <class P>
static void Paint(P& paint, [[maybe_unused]] SDL_Renderer* ren, int w, int h) {
  for (Item& it : g_items)
    if (it.refresh) it.refresh(it);
  const auto& items = Items();
  if (items.empty()) return;
  menulook::Panel m;
  m.shown = menulook::Shown01(g_open, SDL_GetTicksNS() - g_changed_at, kSlideNs);
  if (m.shown <= 0) return;
  m.title = pads::Say(g_title);
  m.paused_note = g_paused_note;
  const Kind sel_kind = items[g_sel].kind;
  const Item& sel_item = items[g_sel];
  m.help = pads::Say(g_edit >= 0
      ? "Up / Down change the letter, Left / Right move, {Y} deletes - or type. {A} / Enter saves, {B} / Esc cancels."
      : g_key_capture
      ? "Press the key to bind (Esc / {Back} cancels). A bound key pressed again is removed."
      : g_capture != 0
      ? "Press the button to bind ({Back} cancels). A bound button pressed again is removed."
      : menulook::Fingers()
      ? menulook::kFingerHelp
      : sel_kind == Kind::Text
      ? "{A}: change it (pad or keyboard). {B} / {Back} closes."
      : sel_kind == Kind::KeyBind
      ? "{A} / Enter, then press a key to bind it to this (pressing a bound one again removes it). Arrows, Enter and Esc "
        "always work in this menu."
      : sel_kind == Kind::Bind
      ? "{A}, then press a button to bind it to this (pressing a bound one again removes it). {B} / {Back} closes."
      : sel_kind == Kind::ResetAll
      ? "{A}, then {A} again: every setting on this page back to its default (buttons have their own reset). "
        "{B} / {Back} closes."
      : Resettable(sel_item)
      ? (IsDefault(sel_item) ? "Left / Right change. This is the default (" + DefaultName(sel_item) + ")."
                             : "Left / Right change. {Y} / Delete: back to the default (" + DefaultName(sel_item) +
                                   "). * = changed.") + " {B} / {Back} closes."
      : "Up / Down choose. Left / Right change, or fold / open a section. {A} selects. {B} / {Back} closes.");
  for (size_t k = 0; k < items.size(); ++k) {
    const Item& it = items[k];
    if (!Shown(it)) continue;
    m.lines.push_back(menulook::LineOf(it, int(k), g_sel, Folds(it), Folds(it) && g_open_sections[k], IsFullscreenItem(it),
                                       pads::Say(it.label), Folds(it) ? "" : pads::Say(ValueText(it))));
    m.lines.back().changed = !IsDefault(it);
  }
#ifdef __ANDROID__
  HitFrame(ren);
  m.fingers = menulook::Fingers(), m.free = g_touch.free;
  const menulook::Hits hits = menulook::Draw(paint, w, h, m, g_scroll, HitRow);
  g_touch.x0 = hits.x0, g_touch.x1 = hits.x1, g_touch.line = hits.line;
#else
  menulook::Draw(paint, w, h, m, g_scroll, [](int, float, float, float, float) {});
#endif
}

void Draw(SDL_Renderer* ren, int w, int h) {
  g_window = SDL_GetRenderWindow(ren);
  menulook::SdlPainter paint{ren};
  Paint(paint, ren, w, h);
}

void Toast(const std::string& text, uint64_t now) {
  g_toast = text;
  g_toast_until = now + 1500000000ull;
}

void DrawToast(SDL_Renderer* ren, int w, int h, uint64_t now) {
  if (now >= g_toast_until || g_toast.empty()) return;
  menulook::SdlPainter paint{ren};
  menulook::DrawToast(paint, w, h, g_toast, now, g_toast_until);
}

uint64_t Picture(SDL_Renderer* ren, int w, int h, uint64_t now) {
  menulook::HashPainter paint;
  Paint(paint, ren, w, h);
  if (now < g_toast_until && !g_toast.empty()) menulook::DrawToast(paint, w, h, g_toast, now, g_toast_until);
  return paint.hash;
}

}  // namespace menu
