// touch.cpp - see touch.h (from mightyflub's Llamasoft-on-the-Atari-Android, src/touch.cpp, MIT-0). Fingers are tracked
// in an event watch (they may arrive on Android's own thread); the virtual pad's Update, called by SDL on the main
// thread, turns them into sticks and buttons.
#include "touch.h"

#include <algorithm>
#include <cmath>
#include <cstdlib>
#include <fstream>
#include <mutex>
#include <string>
#include <vector>

namespace controls {   // (a program without our bindings: every button is shown)
int FnOf(int button) __attribute__((weak));
}

namespace touch {
namespace {

enum class Kind { None, Left, Right, Button, Trigger };
struct Finger {
  SDL_FingerID id;
  Kind kind = Kind::None;
  int control = 0;          // an SDL_GamepadButton, or an SDL_GamepadAxis for a trigger
  Uint64 since = 0;         // when it came down
  bool up = false;          // lifted, but held for kLeastNs: a quick tap down and up between two frames counts
  float x0 = 0, y0 = 0, x = 0, y = 0;   // where it landed (a stick's centre) and is: 0..1 of the window
};
// A button's place, in units of u (the height x kUnit) from a corner: + from the left / top, - from the right / bottom.
// (All within the bars a 4:3 picture leaves on a phone, about 2.7 u a side - MENU and START too.)
struct Place {
  int control;
  bool trigger;
  int bind;                 // its controls:: number (a b x y lb rb lt rt start), -1: always there
  const char* label;
  float cx, cy, radius;
};
constexpr Uint64 kLeastNs = 100000000ull;
constexpr float kUnit = 0.115f, kStick = 1.3f;
const Place kPlaces[] = {
    {SDL_GAMEPAD_BUTTON_SOUTH, false, 0, "A", -1.5f, -1.4f, 0.8f},
    {SDL_GAMEPAD_BUTTON_EAST, false, 1, "B", -0.9f, -3.05f, 0.62f},
    {SDL_GAMEPAD_BUTTON_WEST, false, 2, "X", -2.2f, -2.7f, 0.6f},
    {SDL_GAMEPAD_BUTTON_NORTH, false, 3, "Y", -0.95f, -4.45f, 0.62f},
    {SDL_GAMEPAD_BUTTON_LEFT_SHOULDER, false, 4, "LB", 2.4f, 0.9f, 0.55f},
    {SDL_GAMEPAD_BUTTON_RIGHT_SHOULDER, false, 5, "RB", -2.4f, 0.9f, 0.55f},
    {SDL_GAMEPAD_AXIS_LEFT_TRIGGER, true, 6, "LT", 1.0f, 0.9f, 0.55f},
    {SDL_GAMEPAD_AXIS_RIGHT_TRIGGER, true, 7, "RT", -1.0f, 0.9f, 0.55f},
    {SDL_GAMEPAD_BUTTON_START, false, 8, "START", -0.95f, 2.15f, 0.5f},
    {SDL_GAMEPAD_BUTTON_BACK, false, -1, "MENU", 0.95f, 2.15f, 0.5f},
};

std::mutex g_mutex;
std::vector<Finger> g_fingers;
bool g_shown[std::size(kPlaces)];
float g_aspect = 16.f / 9.f;
bool g_suspended = false, g_watching = false;
SDL_JoystickID g_virtual = 0;
SDL_Joystick* g_joystick = nullptr;

void Centre(int k, float* x, float* y) {
  const Place& p = kPlaces[k];
  const float ux = kUnit / g_aspect, uy = kUnit;
  *x = p.cx >= 0 ? p.cx * ux : 1 + p.cx * ux;
  *y = p.cy >= 0 ? p.cy * uy : 1 + p.cy * uy;
}

const Place* PlaceAt(float x, float y) {
  for (int k = 0; k < int(std::size(kPlaces)); ++k) {
    if (!g_shown[k]) continue;
    float cx, cy;
    Centre(k, &cx, &cy);
    const float dx = (x - cx) * g_aspect, dy = y - cy, r = kPlaces[k].radius * kUnit * 1.2f;
    if (dx * dx + dy * dy <= r * r) return &kPlaces[k];
  }
  return nullptr;
}

bool SDLCALL Watch(void*, SDL_Event* e) {
  if (e->type < SDL_EVENT_FINGER_DOWN || e->type > SDL_EVENT_FINGER_CANCELED) return true;
  std::lock_guard<std::mutex> lock(g_mutex);
  if (g_suspended || !g_joystick) { g_fingers.clear(); return true; }
  const SDL_FingerID id = e->tfinger.fingerID;
  auto it = std::find_if(g_fingers.begin(), g_fingers.end(), [&](const Finger& f) { return f.id == id && !f.up; });
  const float x = e->tfinger.x, y = e->tfinger.y;
  if (e->type == SDL_EVENT_FINGER_DOWN) {
    if (it != g_fingers.end()) g_fingers.erase(it);
    Finger f{id};
    f.since = SDL_GetTicksNS();
    f.x0 = f.x = x, f.y0 = f.y = y;
    if (const Place* p = PlaceAt(x, y)) f.kind = p->trigger ? Kind::Trigger : Kind::Button, f.control = p->control;
    else if (y > 1.6f * kUnit) f.kind = x < 0.5f ? Kind::Left : Kind::Right;
    g_fingers.push_back(f);
  } else if (it != g_fingers.end()) {
    if (e->type != SDL_EVENT_FINGER_MOTION) { it->up = true; return true; }
    it->x = x, it->y = y;
    if (it->kind == Kind::Left || it->kind == Kind::Right) {   // the stick follows a thumb gone past its edge: a turn back is felt at once
      const float r = kStick * kUnit, dx = (x - it->x0) * g_aspect, dy = y - it->y0, len = std::sqrt(dx * dx + dy * dy);
      if (len > r) it->x0 += dx * (1 - r / len) / g_aspect, it->y0 += dy * (1 - r / len);
    }
  }
  return true;
}

void SDLCALL Update(void*) {
  if (!g_joystick) return;
  bool buttons[SDL_GAMEPAD_BUTTON_COUNT] = {}, triggers[2] = {};
  float sticks[4] = {};
  {
    std::lock_guard<std::mutex> lock(g_mutex);
    const Uint64 now = SDL_GetTicksNS();
    std::erase_if(g_fingers, [now](const Finger& f) { return f.up && now - f.since > kLeastNs; });
    for (const Finger& f : g_fingers) {
      if (f.kind == Kind::Button) buttons[f.control] = true;
      else if (f.kind == Kind::Trigger) triggers[f.control == SDL_GAMEPAD_AXIS_RIGHT_TRIGGER] = true;
      else if (f.kind != Kind::None) {
        const float r = kStick * kUnit;
        const int at = f.kind == Kind::Left ? 0 : 2;
        sticks[at] = std::clamp((f.x - f.x0) * g_aspect / r, -1.f, 1.f);
        sticks[at + 1] = std::clamp((f.y - f.y0) / r, -1.f, 1.f);
      }
    }
  }
  for (int b = 0; b < SDL_GAMEPAD_BUTTON_COUNT; ++b) SDL_SetJoystickVirtualButton(g_joystick, b, buttons[b]);
  for (int a = 0; a < 4; ++a) SDL_SetJoystickVirtualAxis(g_joystick, a, Sint16(sticks[a] * 32767));
  for (int t = 0; t < 2; ++t) SDL_SetJoystickVirtualAxis(g_joystick, 4 + t, triggers[t] ? 32767 : -32768);
}

void Attach() {
  SDL_VirtualJoystickDesc desc;
  SDL_INIT_INTERFACE(&desc);
  desc.type = SDL_JOYSTICK_TYPE_GAMEPAD;
  desc.naxes = SDL_GAMEPAD_AXIS_COUNT;
  desc.nbuttons = SDL_GAMEPAD_BUTTON_COUNT;
  desc.name = "Touch controls";
  desc.Update = Update;
  g_virtual = SDL_AttachVirtualJoystick(&desc);
  g_joystick = g_virtual ? SDL_OpenJoystick(g_virtual) : nullptr;
  SDL_Log("touch controls %s", g_joystick ? "on" : SDL_GetError());
}
void Detach() {
  {
    std::lock_guard<std::mutex> lock(g_mutex);
    g_fingers.clear();
  }
  if (g_joystick) SDL_CloseJoystick(g_joystick), g_joystick = nullptr;
  if (g_virtual) SDL_DetachVirtualJoystick(g_virtual), g_virtual = 0;
  SDL_Log("touch controls off");
}

// The launcher's settings: touch_controls (auto / on / off) and touch_strength (how plainly drawn, 0..1).
struct Wanted { std::string when = "auto"; float strength = 0.5f; };
const Wanted& Settings() {
  static const Wanted w = [] {
    Wanted v;
    const char* base = std::getenv("LM_BASE");
    std::ifstream f(std::string(base ? base : "") + "/userdata/launcher_settings.txt");
    for (std::string l; std::getline(f, l);) {
      const size_t eq = l.find('=');
      if (l.empty() || l[0] == '#' || eq == std::string::npos) continue;
      auto trim = [](std::string s) {
        while (!s.empty() && std::isspace(static_cast<unsigned char>(s.back()))) s.pop_back();
        while (!s.empty() && std::isspace(static_cast<unsigned char>(s.front()))) s.erase(0, 1);
        return s;
      };
      const std::string k = trim(l.substr(0, eq)), val = trim(l.substr(eq + 1));
      if (k == "touch_controls") v.when = val;
      if (k == "touch_strength") v.strength = std::clamp(float(std::atof(val.c_str())), 0.1f, 1.f);
    }
    return v;
  }();
  return w;
}

void Circle(SDL_Renderer* r, float cx, float cy, float radius, SDL_FColor c, bool filled) {
  constexpr int kSeg = 40;
  if (filled) {
    SDL_Vertex v[kSeg * 3];
    for (int i = 0; i < kSeg; ++i) {
      const float a0 = float(i) / kSeg * 6.2831853f, a1 = float(i + 1) / kSeg * 6.2831853f;
      v[i * 3] = {{cx, cy}, c, {}};
      v[i * 3 + 1] = {{cx + radius * std::cos(a0), cy + radius * std::sin(a0)}, c, {}};
      v[i * 3 + 2] = {{cx + radius * std::cos(a1), cy + radius * std::sin(a1)}, c, {}};
    }
    SDL_RenderGeometry(r, nullptr, v, kSeg * 3, nullptr, 0);
    return;
  }
  SDL_FPoint p[kSeg + 1];
  for (int i = 0; i <= kSeg; ++i) {
    const float a = float(i) / kSeg * 6.2831853f;
    p[i] = {cx + radius * std::cos(a), cy + radius * std::sin(a)};
  }
  SDL_SetRenderDrawColorFloat(r, c.r, c.g, c.b, c.a);
  SDL_RenderLines(r, p, kSeg + 1);
}

}  // namespace

bool RealPad() {
  int n = 0;
  bool real = false;
  if (SDL_JoystickID* ids = SDL_GetGamepads(&n)) {
    for (int i = 0; i < n; ++i) real |= ids[i] != g_virtual && !SDL_IsJoystickVirtual(ids[i]);
    SDL_free(ids);
  }
  return real;
}

void Suspend(bool on) {
  std::lock_guard<std::mutex> lock(g_mutex);
  if (on && !g_suspended) g_fingers.clear();
  g_suspended = on;
}

void Draw(SDL_Renderer* r) {
  if (!r || !SDL_WasInit(SDL_INIT_GAMEPAD)) return;
  if (!g_watching) g_watching = SDL_AddEventWatch(Watch, nullptr);
  const Wanted& w = Settings();
  const bool want = w.when == "on" || (w.when != "off" && !RealPad());
  if (want && !g_joystick) Attach();
  if (!want && g_joystick) Detach();
  if (!g_joystick || g_suspended) return;

  int lw = 0, lh = 0;
  SDL_RendererLogicalPresentation mode = SDL_LOGICAL_PRESENTATION_DISABLED;
  SDL_GetRenderLogicalPresentation(r, &lw, &lh, &mode);
  SDL_SetRenderLogicalPresentation(r, 0, 0, SDL_LOGICAL_PRESENTATION_DISABLED);
  int iw = 0, ih = 0;
  SDL_GetCurrentRenderOutputSize(r, &iw, &ih);
  if (iw > 0 && ih > 0) {
    const float W = float(iw), H = float(ih), u = kUnit * H, k = w.strength / 0.5f;
    std::vector<Finger> fingers;
    {
      std::lock_guard<std::mutex> lock(g_mutex);
      g_aspect = W / H;
      for (size_t i = 0; i < std::size(kPlaces); ++i)
        g_shown[i] = kPlaces[i].bind < 0 || !controls::FnOf || controls::FnOf(kPlaces[i].bind) != 0;
      fingers = g_fingers;
    }
    SDL_BlendMode old = SDL_BLENDMODE_NONE;
    SDL_GetRenderDrawBlendMode(r, &old);
    SDL_SetRenderDrawBlendMode(r, SDL_BLENDMODE_BLEND);
    auto fade = [k](SDL_FColor c) { c.a = std::min(1.f, c.a * k); return c; };
    const SDL_FColor idle = fade({1, 1, 1, 0.12f}), held = fade({1, 0.55f, 0.15f, 0.5f}), ring = fade({1, 1, 1, 0.32f});
    for (int i = 0; i < int(std::size(kPlaces)); ++i) {
      if (!g_shown[i]) continue;
      const Place& p = kPlaces[i];
      bool down = false;
      for (const Finger& f : fingers)
        down |= f.kind == (p.trigger ? Kind::Trigger : Kind::Button) && f.control == p.control;
      float cx, cy;
      Centre(i, &cx, &cy);
      cx *= W, cy *= H;
      Circle(r, cx, cy, p.radius * u, down ? held : idle, true);
      Circle(r, cx, cy, p.radius * u, ring, false);
      const float s = std::max(1.f, std::floor(u / (SDL_strlen(p.label) > 2 ? 48.f : 32.f)));
      SDL_SetRenderScale(r, s, s);
      SDL_SetRenderDrawColorFloat(r, 1, 1, 1, std::min(1.f, 0.7f * k));
      SDL_RenderDebugText(r, (cx - float(SDL_strlen(p.label)) * 4 * s) / s, (cy - 4 * s) / s, p.label);
      SDL_SetRenderScale(r, 1, 1);
    }
    for (const Finger& f : fingers) {
      if (f.kind != Kind::Left && f.kind != Kind::Right) continue;
      Circle(r, f.x0 * W, f.y0 * H, kStick * u, idle, true);
      Circle(r, f.x0 * W, f.y0 * H, kStick * u, ring, false);
      Circle(r, f.x * W, f.y * H, 0.5f * u, held, true);
    }
    SDL_SetRenderDrawBlendMode(r, old);
  }
  SDL_SetRenderLogicalPresentation(r, lw, lh, mode);
}

}  // namespace touch
