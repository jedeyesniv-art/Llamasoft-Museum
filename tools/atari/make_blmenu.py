# Makes src/atari/blmenu.cpp / .h from src/menu.cpp / .h (our shared menu), for llamatron.exe: namespace blmenu,
# Llamatron's numeric settings through a store the panel sets, the Buttons rows through its remap, an Info row kind.
import re, sys
root = sys.argv[1]
h = open(root + "/src/menu.h", encoding="utf-8").read()
c = open(root + "/src/menu.cpp", encoding="utf-8").read()

def must(s, a, b):
    assert a in s, a
    return s.replace(a, b, 1)

# --- header
h = must(h, "// menu.h - the in-game settings menu", "// blmenu.h - src/menu.h (the Bootleg Llamasoft Collection's in-game menu) for llamatron.exe: namespace blmenu,\n// settings through SetStore, the Buttons rows through SetBinds, Info rows. KEEP ALIKE with src/menu.h (copy fixes).\n// Made by tools/atari/make_blmenu.py; then edited only where marked \"(llamatron)\".\n// menu.h - the in-game settings menu")
h = must(h, "namespace menu {", "namespace blmenu {")
h = must(h, "}  // namespace menu", "}  // namespace blmenu")
h = must(h, "enum class Kind { Header, Sub, Choice, Number, Button, Bind, ResetBinds, Text };",
         "enum class Kind { Header, Sub, Choice, Number, Button, Bind, ResetBinds, Text, Info };   // (llamatron: Info)")
h = must(h, "  void Binds(const std::string& label = \"Buttons\");",
         "  void Binds(const std::string& label = \"Buttons\");\n"
         "  // (llamatron) A line to read: label and its text, nothing to change.\n"
         "  Item* Info(const std::string& label, const std::string& text);")
h = must(h, "void SetSlotInfo(std::function<std::string()> f);",
         "void SetSlotInfo(std::function<std::string()> f);\n\n"
         "// (llamatron) Where settings live: get(key, missing) -> the value as text (\"\" = missing), set(key, text).\n"
         "void SetStore(std::function<std::string(const std::string&)> get,\n"
         "              std::function<void(const std::string&, const std::string&)> set);\n"
         "// (llamatron) The Buttons rows: how many functions, each one's name, its buttons as text, a button pressed\n"
         "// while its row listens (toggled on / off it), and reset all.\n"
         "struct BindsApi {\n"
         "  std::function<int()> count;\n"
         "  std::function<std::string(int)> name, buttons;\n"
         "  std::function<void(int, int)> assign;\n"
         "  std::function<void()> reset;\n"
         "};\n"
         "void SetBinds(BindsApi api);\n"
         "// (llamatron) The buttons' names in texts ({A}, {LB}, ...: src/pads.h Say), as its remap names them.\n"
         "void SetSay(std::function<std::string(const std::string&)> say);")

# --- implementation
c = must(c, "// menu.cpp - see menu.h.", "// blmenu.cpp - see blmenu.h (src/menu.cpp for llamatron.exe; KEEP ALIKE). menu.cpp:")
c = must(c, '#include "menu.h"', '#include "blmenu.h"')
c = must(c, '#include "controls.h"\n#include "pads.h"\n#include "sansfont.h"\n#include "settings.h"\n',
         '#include <functional>\n#include <string>\n\n#include "../sansfont.h"   // (src/sansfont: the shared kit)\n')
c = must(c, "namespace menu {\nnamespace {\n", """namespace blmenu {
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
""")
c = c.replace("settings::Str(", "SStr(").replace("settings::Num(", "SNum(").replace("settings::Save(", "SSave(")
assert "settings::" not in c
c = must(c, "  if (i.kind == Kind::Bind) return g_capture == i.fn",
         "  if (i.kind == Kind::Info) return i.names.empty() ? std::string() : i.names[0];   // (llamatron)\n"
         "  if (i.kind == Kind::Bind) return g_capture == i.fn")
c = must(c, "void Page::Sub(const std::string& label) {", """Item* Page::Info(const std::string& label, const std::string& text) {   // (llamatron)
  Item i;
  i.kind = Kind::Info;
  i.label = label;
  i.names = {text};
  items.push_back(std::move(i));
  return &items.back();
}

void Page::Sub(const std::string& label) {""")
c = c.replace("pads::Say(", "Say(")
assert "pads::" not in c
c = must(c, "}  // namespace menu", "void SetSay(std::function<std::string(const std::string&)> say) { g_say = std::move(say); }   // (llamatron)\n\n}  // namespace blmenu")
open(root + "/src/atari/blmenu.h", "w", encoding="utf-8").write(h)
open(root + "/src/atari/blmenu.cpp", "w", encoding="utf-8").write(c)
print("ok")
