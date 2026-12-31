// main.cpp - pocketpc: Deflex and Hover Bovver 2 (Llamasoft, PC 2000) where there is no Windows to run them on: the
// window, the sound, the pad and the fingers around vm.h. (On Windows the launcher runs the programs themselves:
// src/pcvm, whose controls these are.)
//
// usage: pocketpc --game=deflex | hover_bovver_2 [--from-launcher] [--userdata=DIR] [--zip=FILE] [--master=N] [--even=N]
//        [--window=WxH] [--set=key=value]
// tests: --headless --frames=N --fast --pure --tick0=N --script=FILE --shot=FRAME:FILE.bmp   (src/pcvm's pcvm_test.txt: the
//        same names, the same script; tools/pocketpc/check_games.py holds the two side by side)
#include <SDL3/SDL.h>
#include <SDL3/SDL_main.h>

#include <algorithm>
#include <atomic>
#include <chrono>
#include <cmath>
#include <condition_variable>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <map>
#include <mutex>
#include <sstream>
#include <string>
#include <thread>
#include <vector>

#include "../crt.h"
#include "../exhibit_link.h"
#include "../menu.h"
#include "../pads.h"
#include "../pixfont.h"
#include "../runlog.h"
#include "../sansfont.h"
#include "../settings.h"
#include "../volume.h"
#include "vm.h"
#ifdef __ANDROID__
#include "../android/touch.h"
#endif

namespace fs = std::filesystem;

namespace {

constexpr int kW = vm::kW, kH = vm::kH;
// the Windows keys the games ask for
enum Vk { kLeftButton = 1, kRightButton = 2, kTab = 9, kSpace = 32, kEnd = 35, kHome = 36, kLeft = 37, kUp = 38, kRight = 39, kDown = 40, kInsert = 45 };

struct Game {
  const char *id, *title, *zip;
  float r, g, b;   // the menu's colour
};
const Game kGames[] = {
    {"deflex", "Deflex", "deflex-windows.zip", 0.45f, 0.70f, 1.f},
    {"hover_bovver_2", "Hover Bovver 2", "hover-bovver-2-grand-theft-flymo-windows.zip", 0.50f, 0.90f, 0.35f},
};
const Game* g_game = &kGames[0];
bool Deflex() { return g_game == &kGames[0]; }

// ---- between the game's thread and ours ----
std::mutex g_mutex;
std::condition_variable g_go;
std::vector<uint32_t> g_picture(size_t(kW) * kH, 0xFF000000u);
bool g_fresh = false, g_paused = false, g_quit = false;
std::atomic<int> g_frames{0};
std::atomic<bool> g_play{false};              // in a level (InPlay)
std::atomic<bool> g_keys[256];                // held now (pad, keyboard, fingers, script)
std::atomic<int> g_taps[256];                 // ... or for this many more of the game's frames
std::atomic<float> g_px{kW / 2.f}, g_py{kH / 2.f};

// In a level: where the program is - Deflex's level loop, Hover Bovver 2's. (src/pcvm goes by colours; Deflex's level
// select has its score bar too, and is all taps.)
bool InPlay() {
  const std::vector<uint32_t> at = vm::Callers();
  return std::find(at.begin(), at.end(), Deflex() ? 0x414970u : 0x4156ecu) != at.end();
}

// ---- tests: a script, pictures ----
struct Event { int frame; std::string what, a, b; };
std::vector<Event> g_script;
size_t g_script_at = 0;
std::map<int, std::vector<std::string>> g_shots;
int g_last_frame = 0, g_trace = 0;

int KeyByName(const std::string& n) {
  static const std::map<std::string, int> k = {{"lbutton", kLeftButton}, {"rbutton", kRightButton}, {"space", kSpace}, {"end", kEnd}, {"home", kHome},
      {"insert", kInsert}, {"tab", kTab}, {"left", kLeft}, {"right", kRight}, {"up", kUp}, {"down", kDown}};
  const auto it = k.find(n);
  return it == k.end() ? 0 : it->second;
}
void RunScript(int frame) {
  while (g_script_at < g_script.size() && g_script[g_script_at].frame <= frame) {
    const Event& e = g_script[g_script_at++];
    if (e.what == "key") g_keys[KeyByName(e.a)] = e.b != "up";
    else if (e.what == "tap") g_taps[KeyByName(e.a)] = 3;
    else if (e.what == "point") g_px = float(std::atof(e.a.c_str())), g_py = float(std::atof(e.b.c_str()));
    else if (e.what == "quit") vm::Stop();
  }
}

// The game's picture is ready: on its own thread.
void OnFrame(const uint16_t* px) {
  const int frame = ++g_frames;
  static std::vector<uint32_t> p(size_t(kW) * kH);
  for (size_t i = 0; i < p.size(); ++i) {
    const uint32_t v = px[i], r = v >> 11 & 31, g = v >> 5 & 63, b = v & 31;
    p[i] = 0xFF000000u | (r << 3 | r >> 2) << 16 | (g << 2 | g >> 4) << 8 | (b << 3 | b >> 2);
  }
  if (g_trace && frame % g_trace == 0) {   // (tests: where it is)
    std::fprintf(stderr, "%d%s:", frame, InPlay() ? " play" : "");
    for (uint32_t a : vm::Callers()) std::fprintf(stderr, " %x", a);
    std::fprintf(stderr, "\n");
  }
  g_play = InPlay();
  for (auto& t : g_taps)
    if (t > 0) --t;
  RunScript(frame);
  if (const auto it = g_shots.find(frame); it != g_shots.end())
    for (const std::string& f : it->second)
      if (SDL_Surface* s = SDL_CreateSurfaceFrom(kW, kH, SDL_PIXELFORMAT_XRGB8888, p.data(), kW * 4)) SDL_SaveBMP(s, f.c_str()), SDL_DestroySurface(s);
  if (g_last_frame && frame >= g_last_frame) vm::Stop();
  std::unique_lock<std::mutex> lock(g_mutex);
  g_picture = p, g_fresh = true;
  g_go.wait(lock, [] { return !g_paused || g_quit; });
}

// ---- sound: one at a time ----
class Sound {
 public:
  void Open() {
    const SDL_AudioSpec spec{SDL_AUDIO_F32, 2, 48000};
    stream_ = SDL_OpenAudioDeviceStream(SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK, &spec, Feed, this);
    if (stream_) SDL_ResumeAudioStreamDevice(stream_);
    else SDL_Log("no sound: %s", SDL_GetError());
  }
  void Close() {
    if (stream_) SDL_DestroyAudioStream(stream_), stream_ = nullptr;
  }
  int Play(const uint8_t* wav, size_t bytes, bool loop) {   // its length, ms
    std::vector<float> d;
    if (wav) {
      SDL_AudioSpec from, to{SDL_AUDIO_F32, 2, 48000};
      Uint8 *raw = nullptr, *out = nullptr;
      Uint32 n = 0;
      int m = 0;
      if (SDL_LoadWAV_IO(SDL_IOFromConstMem(wav, bytes), true, &from, &raw, &n) && SDL_ConvertAudioSamples(&from, raw, int(n), &to, &out, &m))
        d.assign(reinterpret_cast<float*>(out), reinterpret_cast<float*>(out) + size_t(m) / 4);
      else SDL_Log("a sound of %d bytes: %s", int(bytes), SDL_GetError());
      SDL_free(raw), SDL_free(out);
    }
    std::lock_guard<std::mutex> lock(mutex_);
    data_ = std::move(d), at_ = 0, loop_ = loop;
    return int(data_.size() / 96);
  }
  bool Sounding() {
    std::lock_guard<std::mutex> lock(mutex_);
    return at_ < data_.size();
  }
  void Hold(bool on) {
    std::lock_guard<std::mutex> lock(mutex_);
    held_ = on;
  }
  std::atomic<float> gain{1};

 private:
  static void SDLCALL Feed(void* self, SDL_AudioStream* s, int need, int) {
    Sound& me = *static_cast<Sound*>(self);
    static std::vector<float> out;
    out.assign(size_t(std::max(need, 0)) / 4, 0.f);
    {
      std::lock_guard<std::mutex> lock(me.mutex_);
      const float g = me.gain;
      for (size_t i = 0; i < out.size() && !me.held_ && me.at_ < me.data_.size(); ++i) {
        out[i] = std::clamp(me.data_[me.at_] * g, -1.f, 1.f);
        if (++me.at_ == me.data_.size() && me.loop_) me.at_ = 0;
      }
    }
    SDL_PutAudioStreamData(s, out.data(), int(out.size() * 4));
  }
  SDL_AudioStream* stream_ = nullptr;
  std::mutex mutex_;
  std::vector<float> data_;
  size_t at_ = 0;
  bool loop_ = false, held_ = false;
};
Sound g_sound;

// ---- the fingers ----
struct Finger { SDL_FingerID id; int key; int since; bool up; };   // key: the button it holds; since: the game's frame
std::vector<Finger> g_fingers;
float g_menu_row = 0;      // held upright: the middle of the room over the picture, 0..1 of the window's height (MENU)
bool g_touched = false;    // a finger was the last to play (its guides, no crosshair)

// ---- drawing ----
SDL_FRect g_view{};
bool Upright(int ww, int wh) { return wh > ww; }
SDL_FRect Place(SDL_Window* window, int ww, int wh) {
  float top = 0, h = float(wh);
  if (Upright(ww, wh)) {   // in the middle, clear of the camera's notch
    SDL_Rect safe;
    int lw = 0, lh = 0;
    SDL_GetWindowSize(window, &lw, &lh);
    if (lh > 0 && SDL_GetWindowSafeArea(window, &safe)) top = float(safe.y) * float(wh) / float(lh);
    h -= top;
  }
  float s = std::min(float(ww) / kW, h / kH);
  if (settings::Str("pcvm_scale", "fit") == "whole" && s >= 1) s = std::floor(s);
  const SDL_FRect v{std::floor((float(ww) - kW * s) / 2), std::max(top, std::floor((float(wh) - kH * s) / 2)), kW * s, kH * s};
  g_menu_row = Upright(ww, wh) ? std::max(0.001f, (top + v.y) / 2 / float(wh)) : 0;
  return v;
}
void DrawGame(SDL_Renderer* r, SDL_Texture* small, SDL_Texture** big, int* big_k, const SDL_FRect& v) {
  const float s = v.h / kH;
  const int k = int(std::ceil(s));
  if (std::fabs(s - std::round(s)) < 0.001f || s < 1) { SDL_RenderTexture(r, small, nullptr, &v); return; }
  if (*big_k != k) {   // sharp at any size: to the next whole multiple, then smoothly down
    if (*big) SDL_DestroyTexture(*big);
    *big = SDL_CreateTexture(r, SDL_PIXELFORMAT_XRGB8888, SDL_TEXTUREACCESS_TARGET, kW * k, kH * k);
    if (*big) SDL_SetTextureScaleMode(*big, SDL_SCALEMODE_LINEAR);
    *big_k = k;
  }
  if (!*big) { SDL_RenderTexture(r, small, nullptr, &v); return; }
  SDL_SetRenderTarget(r, *big);
  SDL_RenderTexture(r, small, nullptr, nullptr);
  SDL_SetRenderTarget(r, nullptr);
  SDL_RenderTexture(r, *big, nullptr, &v);
}
void Line(SDL_Renderer* r, float x0, float y0, float x1, float y1, float w, SDL_FColor c) {
  const float dx = x1 - x0, dy = y1 - y0, n = std::max(0.001f, std::hypot(dx, dy)), nx = -dy / n * w / 2, ny = dx / n * w / 2;
  const SDL_Vertex v[4] = {{{x0 + nx, y0 + ny}, c, {}}, {{x1 + nx, y1 + ny}, c, {}}, {{x1 - nx, y1 - ny}, c, {}}, {{x0 - nx, y0 - ny}, c, {}}};
  const int order[6] = {0, 1, 2, 0, 2, 3};
  SDL_RenderGeometry(r, nullptr, v, 4, order, 6);
}
// Deflex in a level: which side's button is which deflector - "/" the left's, "\" the right's.
void DrawGuides(SDL_Renderer* r, int ww, int wh, const SDL_FRect& v, bool fingers) {
  const bool up = Upright(ww, wh);
  const float room = up ? float(wh) - (v.y + v.h) : v.x;
  if (room < 40) return;
  const float size = up ? std::min(room * 0.45f, float(ww) * 0.2f) : std::min(room * 0.5f, v.h * 0.12f);
  for (int side = 0; side < 2; ++side) {
    const float cx = up ? float(ww) * (side ? 0.75f : 0.25f) : side ? v.x + v.w + room / 2 : room / 2;
    const float cy = up ? v.y + v.h + room / 2 : v.y + v.h / 2, h = size / 2;
    const bool held = g_keys[side ? kRightButton : kLeftButton];
    const SDL_FColor c = held ? SDL_FColor{1, 0.6f, 0.25f, 1} : SDL_FColor{0.75f, 0.75f, 0.75f, 1};
    if (side) Line(r, cx - h, cy - h, cx + h, cy + h, std::max(2.f, size / 10), c);
    else Line(r, cx - h, cy + h, cx + h, cy - h, std::max(2.f, size / 10), c);
    if (!fingers) sans::Text(r, pads::Say(side ? "{RB} / {X}" : "{LB} / {A}"), cx, cy - h - size * 0.55f, size * 0.28f, {0.75f, 0.75f, 0.75f}, 1, 0);
  }
}
void DrawCrosshair(SDL_Renderer* r, const SDL_FRect& v) {
  const float s = v.h / kH, x = v.x + g_px * s, y = v.y + g_py * s, n = 5 * s, w = std::max(1.f, s * 0.75f);
  for (int pass = 0; pass < 2; ++pass) {
    const SDL_FColor c = pass ? SDL_FColor{1, 1, 1, 1} : SDL_FColor{0, 0, 0, 1};
    const float t = pass ? w : w + 2;
    Line(r, x - n, y, x - n * 0.35f, y, t, c), Line(r, x + n * 0.35f, y, x + n, y, t, c);
    Line(r, x, y - n, x, y - n * 0.35f, t, c), Line(r, x, y + n * 0.35f, x, y + n, t, c);
  }
}

enum Action { kEndGame = menu::kGameAction };
void InstallMenu(bool from_launcher) {
  menu::SetAccent(g_game->r, g_game->g, g_game->b);
  menu::Page p;
  p.Button("Resume", menu::kClose, true);
  p.Button("End this game", kEndGame, true);
  p.Header("PICTURE AND SOUND");
  p.Choice("Picture", "pcvm_scale", {"fit", "whole"}, {"Fill the screen (sharp)", "Whole pixels (a little smaller)"});
#ifndef __ANDROID__
  p.Button("Fullscreen", menu::kToggleFullscreen);
#endif
  p.Number("Volume", "volume", 0, 1.5, 0.05, "%.2f", 1);
  p.Header("CONTROLLER");
  p.Choice("Controller", "controller", {"auto"}, {"Any (last used)"})->refresh = pads::FillChoice;
  p.Number("Pointer speed", "pcvm_pointer_speed", 0.5, 2.0, 0.1, "%.1f", 1.0);
  p.Header("");
  p.Button(from_launcher ? "Return to launcher" : "Quit", menu::kQuit, true);
  std::string t = g_game->title;
  for (char& c : t) c = char(std::toupper(static_cast<unsigned char>(c)));
  menu::SetPage(t + " - SETTINGS", std::move(p));
}

fs::path FindZip(const fs::path& base) {
  std::error_code ec;
  for (const fs::path& d : {base / "library", base, base.parent_path().parent_path(), base.parent_path()})
    if (fs::exists(d / g_game->zip, ec)) return d / g_game->zip;
  return {};
}

int Fail(const std::string& what, bool headless) {
  std::fprintf(stderr, "pocketpc: %s\n", what.c_str());
  if (!headless) SDL_ShowSimpleMessageBox(SDL_MESSAGEBOX_ERROR, g_game->title, what.c_str(), nullptr);
  return 1;
}

}  // namespace

#ifdef __ANDROID__
// The screen's touches: Deflex and every menu take the finger itself (the stylus these games were made for); mowing has
// the stick on the left and the dog on the right.
void touch::Describe(Layout* l) {
  l->buttons = 0, l->tap = 0, l->twin = false, l->stick = Stick::Eight;
  l->plain = Deflex() || !g_play;
  l->row = g_menu_row;
}
#endif

int main(int argc, char** argv) {
  bool headless = false, from_launcher = false, menu_test = false;
  int win_w = 0, win_h = 0, exhibit_port = 0;
  std::string userdata, zip, script;
  std::vector<std::pair<std::string, std::string>> sets;
  vm::Setup setup;
  for (int i = 1; i < argc; ++i) {
    const std::string a = argv[i];
    auto val = [&](const char* n) { return a.rfind(n, 0) == 0 ? a.c_str() + std::strlen(n) : nullptr; };
    if (a == "--headless") headless = true;
    else if (a == "--from-launcher") from_launcher = true;
    else if (a == "--fast") setup.fast = true;
    else if (a == "--pure") setup.pure = true;
    else if (a == "--menu") menu_test = true;
    else if (const char* v = val("--game=")) {
      const Game* g = std::find_if(std::begin(kGames), std::end(kGames), [&](const Game& x) { return !std::strcmp(x.id, v); });
      if (g == std::end(kGames)) return Fail(std::string("no game called ") + v, headless);
      g_game = g;
    }
    else if (const char* v = val("--userdata=")) userdata = v;
    else if (const char* v = val("--exhibit=")) exhibit_port = std::atoi(v);   // (THE MUSEUM: its display and its pad)
    else if (const char* v = val("--zip=")) zip = v;
    else if (const char* v = val("--frames=")) g_last_frame = std::atoi(v);
    else if (const char* v = val("--trace=")) g_trace = std::atoi(v);
    else if (const char* v = val("--tick0=")) setup.tick0 = uint32_t(std::strtoul(v, nullptr, 0));
    else if (const char* v = val("--script=")) script = v;
    else if (const char* v = val("--window=")) std::sscanf(v, "%dx%d", &win_w, &win_h);
    else if (const char* v = val("--shot=")) {
      if (const char* c = std::strchr(v, ':')) g_shots[std::atoi(v)].push_back(c + 1);
    } else if (const char* v = val("--set=")) {
      if (const char* e = std::strchr(v, '=')) sets.push_back({std::string(v, e), e + 1});
    }
  }
  exhibit::Link museum;
  if (!museum.Start(exhibit_port)) return 1;   // (nobody came)
  if (!SDL_Init(headless ? 0 : SDL_INIT_VIDEO | SDL_INIT_AUDIO | SDL_INIT_GAMEPAD)) return Fail(SDL_GetError(), headless);
  museum.Ready();
  const char* base_text = SDL_GetBasePath();
  const fs::path base = base_text ? base_text : ".";
  const fs::path udir = userdata.empty() ? base / "userdata" : fs::absolute(userdata);
  std::error_code ec;
  setup.saves = udir / g_game->id;
  fs::create_directories(setup.saves, ec);
  if (from_launcher) runlog::Start(udir, g_game->id);
  settings::SetDefaultText("# Deflex and Hover Bovver 2\n");
  settings::Load((udir / "pocketpc_settings.txt").string());
  for (const auto& [k, v] : sets) settings::Set(k, v);
  volume::Init(udir, g_game->id);

  std::string err;
  const fs::path file = zip.empty() ? FindZip(base) : fs::path(zip);
  if (file.empty()) return Fail(std::string(g_game->zip) + " is not here: add it to the game files.", headless);
  setup.files = unzip::ReadAll(file, &err);
  if (setup.files.empty()) return Fail(file.string() + ": " + err, headless);
  if (!script.empty()) {
    std::ifstream f(script);
    for (std::string l; std::getline(f, l);) {
      std::istringstream in(l);
      Event e;
      if (l[0] != '#' && in >> e.frame >> e.what) in >> e.a >> e.b, g_script.push_back(e);
    }
  }
  const bool fast = setup.fast;
  setup.front.frame = OnFrame;
  setup.front.key = [](int vk) { return vk > 0 && vk < 256 && (g_keys[vk] || g_taps[vk] > 0); };
  setup.front.pointer = [](double* x, double* y) { *x = g_px, *y = g_py; };
  setup.front.sound = [](const uint8_t* w, size_t n, bool loop) { return g_sound.Play(w, n, loop); };
  setup.front.sounding = [] { return g_sound.Sounding(); };
  if (!vm::Load(std::move(setup), &err)) return Fail(err, headless);

  if (headless) {
    const auto t0 = std::chrono::steady_clock::now();
    const bool ok = vm::Run(&err);
    const double s = std::chrono::duration<double>(std::chrono::steady_clock::now() - t0).count();
    std::fprintf(stderr, "pocketpc: %s %d frames, %.0f million instructions in %.2f s%s%s\n", g_game->id, g_frames.load(), double(vm::Instructions()) / 1e6, s,
                 ok ? "" : ": ", ok ? "" : err.c_str());
    return ok ? 0 : 1;
  }

  SDL_Window* window = SDL_CreateWindow(g_game->title, win_w ? win_w : 1280, win_h ? win_h : 960,
                                        SDL_WINDOW_RESIZABLE | museum.WindowFlags() | (win_w ? 0 : SDL_WINDOW_HIGH_PIXEL_DENSITY));
  SDL_Renderer* ren = window ? crt::CreateRenderer(window) : nullptr;
  if (!ren) return Fail(SDL_GetError(), false);
  SDL_SetRenderVSync(ren, museum.on ? 0 : 1);
  if (!win_w && !museum.on && settings::Num("fullscreen", 1) != 0) SDL_SetWindowFullscreen(window, true);
  if (!fast) g_sound.Open();
  InstallMenu(from_launcher);
  if (menu_test) menu::Open(true);
  SDL_Texture* small = SDL_CreateTexture(ren, SDL_PIXELFORMAT_XRGB8888, SDL_TEXTUREACCESS_STREAMING, kW, kH);
  SDL_SetTextureScaleMode(small, SDL_SCALEMODE_NEAREST);
  SDL_Texture* big = nullptr;
  int big_k = 0;

  bool ok = true;
  std::atomic<bool> ended{false};
  std::thread game([&] { ok = vm::Run(&err), ended = true; });

  bool running = true, back_was = false, by_pad = false, mouse_seen = false;
  uint64_t last = SDL_GetTicksNS(), logged = last, mouse_at = 0;
  int logged_frames = 0;
  bool mouse_keys[2] = {};
  while (running && !ended) {
    if (!museum.Tick()) break;   // (the museum has gone)
    int ww = 0, wh = 0;
    SDL_GetRenderOutputSize(ren, &ww, &wh);
    g_view = Place(window, std::max(ww, 1), std::max(wh, 1));
    const float s = g_view.h / kH;
    auto point = [&](float x, float y) {   // the window's pixels -> the picture's; false: outside it
      const float px = (x - g_view.x) / s, py = (y - g_view.y) / s;
      g_px = std::clamp(px, 0.f, kW - 0.5f), g_py = std::clamp(py, 0.f, kH - 0.5f);
      return px >= 0 && px < kW && py >= 0 && py < kH;
    };
    bool open_menu = false;
    SDL_Event e;
    while (SDL_PollEvent(&e)) {
      pads::HandleEvent(e);
      if (menu::HandleEvent(e)) continue;
      if (e.type == SDL_EVENT_QUIT) running = false;
      else if (e.type == SDL_EVENT_KEY_DOWN && !e.key.repeat && !menu::IsOpen()) {
        if (e.key.scancode == SDL_SCANCODE_ESCAPE) open_menu = true;
        else if (e.key.scancode == SDL_SCANCODE_F11) SDL_SetWindowFullscreen(window, !(SDL_GetWindowFlags(window) & SDL_WINDOW_FULLSCREEN));
        else g_touched = false;
      } else if (e.type == SDL_EVENT_MOUSE_MOTION && e.motion.which != SDL_TOUCH_MOUSEID) {
        SDL_ConvertEventToRenderCoordinates(ren, &e);
        point(e.motion.x, e.motion.y);
        by_pad = g_touched = false, mouse_seen = true, mouse_at = SDL_GetTicksNS();
      } else if ((e.type == SDL_EVENT_MOUSE_BUTTON_DOWN || e.type == SDL_EVENT_MOUSE_BUTTON_UP) && e.button.which != SDL_TOUCH_MOUSEID) {
        SDL_ConvertEventToRenderCoordinates(ren, &e);
        const int b = e.button.button == SDL_BUTTON_LEFT ? 0 : e.button.button == SDL_BUTTON_RIGHT ? 1 : -1;
        if (b >= 0) mouse_keys[b] = e.button.down && point(e.button.x, e.button.y) && !menu::IsOpen();
      } else if (e.type >= SDL_EVENT_FINGER_DOWN && e.type <= SDL_EVENT_FINGER_CANCELED && !menu::IsOpen()) {
        const float x = e.tfinger.x, y = e.tfinger.y;
        if (e.type == SDL_EVENT_FINGER_DOWN) {
          bool ours = false;
#ifdef __ANDROID__
          ours = touch::OnButton(x, y);
#endif
          if (ours) continue;
          g_touched = true, by_pad = false;
          if (g_play && !Deflex()) continue;   // (mowing: the touch controls' stick and tap)
          int key = kLeftButton;
          if (g_play) key = x < 0.5f ? kLeftButton : kRightButton;
          else if (!point(x * float(ww), y * float(wh))) continue;
          g_fingers.push_back({e.tfinger.fingerID, key, g_frames, false});
        } else {
          for (Finger& f : g_fingers)
            if (f.id == e.tfinger.fingerID && !f.up) {
              if (e.type != SDL_EVENT_FINGER_MOTION) f.up = true;
              else if (!g_play) point(x * float(ww), y * float(wh));
            }
        }
      }
    }
    const uint64_t now = SDL_GetTicksNS();
    const float dt = std::min(0.1f, float(now - last) / 1e9f);
    last = now;

    SDL_Gamepad* pad = pads::Current();
    auto button = [&](SDL_GamepadButton b) { return pad && SDL_GetGamepadButton(pad, b); };
    auto axis = [&](SDL_GamepadAxis x) { return pad ? float(SDL_GetGamepadAxis(pad, x)) / 32767.f : 0.f; };
    const bool back = button(SDL_GAMEPAD_BUTTON_BACK);
    if (!menu::IsOpen() && ((back && !back_was) || open_menu)) menu::Open();
    else if (menu::IsOpen()) {
      menu::Nav nav = menu::ReadNav(pad, SDL_GetKeyboardState(nullptr));
      switch (menu::Update(nav, now)) {
        case menu::kQuit: running = false; break;
        case menu::kToggleFullscreen: SDL_SetWindowFullscreen(window, !(SDL_GetWindowFlags(window) & SDL_WINDOW_FULLSCREEN)); break;
        case kEndGame: g_taps[kEnd] = 4; break;
      }
    }
    back_was = back;
    const bool menu_open = menu::IsOpen();
    {
      std::lock_guard<std::mutex> lock(g_mutex);
      if (g_paused != menu_open) g_paused = menu_open, g_sound.Hold(menu_open), g_go.notify_all();
    }
    g_sound.gain = volume::Gain() * museum.Volume();

    // ---- what is held ----
    bool held[256] = {};
    if (!menu_open) {
      const bool play = g_play;
      const bool* k = SDL_GetKeyboardState(nullptr);
      static const struct { SDL_Scancode code; int vk; } kKeyboard[] = {{SDL_SCANCODE_LEFT, kLeft}, {SDL_SCANCODE_RIGHT, kRight}, {SDL_SCANCODE_UP, kUp},
          {SDL_SCANCODE_DOWN, kDown}, {SDL_SCANCODE_SPACE, kSpace}, {SDL_SCANCODE_END, kEnd}, {SDL_SCANCODE_HOME, kHome}, {SDL_SCANCODE_INSERT, kInsert}, {SDL_SCANCODE_TAB, kTab}};
      for (const auto& m : kKeyboard) held[m.vk] |= k[m.code];
      held[kLeftButton] |= mouse_keys[0], held[kRightButton] |= mouse_keys[1];
      // (a quick tap is held until the game has had two frames to see it)
      std::erase_if(g_fingers, [](const Finger& f) { return f.up && g_frames - f.since >= 2; });
      for (const Finger& f : g_fingers) held[f.key] = true;
      if (pad) {   // (src/pcvm's: owner 2026-12-14)
        held[kEnd] |= button(SDL_GAMEPAD_BUTTON_START);
        const bool l = button(SDL_GAMEPAD_BUTTON_LEFT_SHOULDER) || axis(SDL_GAMEPAD_AXIS_LEFT_TRIGGER) > 0.4f;
        const bool r = button(SDL_GAMEPAD_BUTTON_RIGHT_SHOULDER) || axis(SDL_GAMEPAD_AXIS_RIGHT_TRIGGER) > 0.4f;
        const float x[2] = {axis(SDL_GAMEPAD_AXIS_LEFTX), axis(SDL_GAMEPAD_AXIS_RIGHTX)}, y[2] = {axis(SDL_GAMEPAD_AXIS_LEFTY), axis(SDL_GAMEPAD_AXIS_RIGHTY)};
        const int dx = int(button(SDL_GAMEPAD_BUTTON_DPAD_RIGHT)) - int(button(SDL_GAMEPAD_BUTTON_DPAD_LEFT));
        const int dy = int(button(SDL_GAMEPAD_BUTTON_DPAD_DOWN)) - int(button(SDL_GAMEPAD_BUTTON_DPAD_UP));
        const float speed = float(settings::Num("pcvm_pointer_speed", 1));
        auto move = [&](float vx, float vy) {
          g_px = std::clamp(g_px + vx * dt, 0.f, kW - 0.5f), g_py = std::clamp(g_py + vy * dt, 0.f, kH - 0.5f);
          by_pad = true, g_touched = false;
        };
        const bool left_points = Deflex() || !play;
        for (int i = left_points ? 0 : 1; i < 2; ++i) {
          const float m = std::hypot(x[i], y[i]), dz = 0.18f;
          if (m <= dz) continue;
          const float t = std::min(1.f, (m - dz) / (1 - dz)), v = (40 + 260 * t * t) * speed * t / m;
          move(x[i] * v, y[i] * v);
        }
        if (Deflex()) {
          held[kLeftButton] |= l || button(SDL_GAMEPAD_BUTTON_SOUTH);
          held[kRightButton] |= r || button(SDL_GAMEPAD_BUTTON_WEST);
          if (dx || dy) move(float(dx) * 50, float(dy) * 50);
        } else {
          if (button(SDL_GAMEPAD_BUTTON_SOUTH)) held[kSpace] = held[kLeftButton] = true;
          held[kLeft] |= dx < 0, held[kRight] |= dx > 0, held[kUp] |= dy < 0, held[kDown] |= dy > 0;
          if (!left_points) {
            constexpr float dz = 0.3f;
            held[kLeft] |= x[0] < -dz, held[kRight] |= x[0] > dz, held[kUp] |= y[0] < -dz, held[kDown] |= y[0] > dz;
          }
        }
      }
    } else {
      g_fingers.clear(), mouse_keys[0] = mouse_keys[1] = false;
    }
    if (g_script.empty())
      for (int i = 0; i < 256; ++i) g_keys[i] = held[i];

    // ---- the picture ----
    {
      std::lock_guard<std::mutex> lock(g_mutex);
      if (g_fresh) SDL_UpdateTexture(small, nullptr, g_picture.data(), kW * 4), g_fresh = false;
    }
    SDL_SetRenderDrawColor(ren, 0, 0, 0, 255);
    SDL_RenderClear(ren);
    DrawGame(ren, small, &big, &big_k, g_view);
    if (g_play && Deflex()) DrawGuides(ren, ww, wh, g_view, g_touched || !pad);
    if (!g_play && by_pad) DrawCrosshair(ren, g_view);
#ifndef __ANDROID__
    if (mouse_seen && now - mouse_at < 2000000000ull && !g_play) SDL_ShowCursor();
    else SDL_HideCursor();
#else
    (void)mouse_seen, (void)mouse_at;
#endif
    if (menu::Shown()) menu::Draw(ren, ww, wh);
    menu::DrawToast(ren, ww, wh, now);
    museum.Send(ren);
    SDL_RenderPresent(ren);
    if (now - logged >= 10000000000ull) {
      std::fprintf(stderr, "pocketpc: %d frames, %.2f a second\n", g_frames.load(), (g_frames - logged_frames) * 1e9 / double(now - logged));
      logged = now, logged_frames = g_frames;
    }
  }
  {
    std::lock_guard<std::mutex> lock(g_mutex);
    g_quit = true;
  }
  vm::Stop();
  g_go.notify_all();
  game.join();
  g_sound.Close();
  if (!ok) Fail(std::string(g_game->title) + " stopped: " + err, false);
  pixfont::Shutdown();
  if (big) SDL_DestroyTexture(big);
  SDL_DestroyTexture(small);
  SDL_DestroyRenderer(ren);
  SDL_DestroyWindow(window);
  SDL_Quit();
  return ok ? 0 : 1;
}
