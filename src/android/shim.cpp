// shim.cpp - see shim.h. Compiled WITHOUT the renames (it calls the real SDL functions).
#include "shim.h"

#include <SDL3/SDL.h>
#include <dlfcn.h>
#include <jni.h>
#include <unistd.h>

#include <algorithm>
#include <cstdlib>
#include <cstring>
#include <filesystem>
#include <fstream>

#include "touch.h"
#include "../unzip.h"

namespace fs = std::filesystem;

// (a program without our menu: these are not there)
namespace menu {
bool IsOpen() __attribute__((weak));
void Finger(int what, float x, float y) __attribute__((weak));
}
namespace blmenu {   // (the Atari programs')
bool IsOpen() __attribute__((weak));
void Finger(int what, float x, float y) __attribute__((weak));
}
namespace lsmenu {   // (Trip-A-Tron's)
bool IsOpen() __attribute__((weak));
void Finger(int what, float x, float y) __attribute__((weak));
}
namespace hangwatch { void Beat() __attribute__((weak)); }   // (hangwatch.cpp, in the programs that have it)
namespace unzip {
std::vector<Entry> ReadAll(const std::filesystem::path& zip, std::string* err) __attribute__((weak));
}

namespace {

constexpr Uint64 kLatchNs = 90000000ull;   // a key that came down and up at once is seen held this long
Uint64 g_esc_until = 0, g_enter_until = 0;

using Finger = void (*)(int, float, float);
// The menu that is open: is there one, and what takes fingers for it (null: made for a pad alone).
bool MenuOpen(Finger* takes = nullptr) {
  const struct { bool (*open)(); Finger finger; } all[] = {{menu::IsOpen, menu::Finger}, {blmenu::IsOpen, blmenu::Finger}, {lsmenu::IsOpen, lsmenu::Finger}};
  bool open = false;   // (the Atari programs' menu:: stands in front of the one that is drawn)
  for (const auto& m : all)
    if (m.open && m.open()) {
      open = true;
      if (takes && m.finger) *takes = m.finger;
    }
  return open;
}
Finger MenuFinger() {
  Finger f = nullptr;
  MenuOpen(&f);
  return f;
}

std::string Env(const char* name) {
  const char* v = std::getenv(name);
  return v ? v : "";
}

// The key that opens this program's menu: Esc, but where that is the old machine's own.
SDL_Scancode MenuKey() {
  static const SDL_Scancode key = [] {
    const std::string p = Env("LM_PROGRAM");
    return p == "llamatron" ? SDL_SCANCODE_F1 : p == "psychedelia" || p == "colourspace" ? SDL_SCANCODE_F10
         : p == "tripatron" ? SDL_SCANCODE_UNKNOWN : SDL_SCANCODE_ESCAPE;
  }();
  return key;
}

// A method of the activity (App.java): void / boolean ones only.
struct Call {
  JNIEnv* env = nullptr;
  jobject activity = nullptr;
  jclass cls = nullptr;
  Call() {
    env = static_cast<JNIEnv*>(SDL_GetAndroidJNIEnv());
    activity = static_cast<jobject>(SDL_GetAndroidActivity());
    if (env && activity) cls = env->GetObjectClass(activity);
  }
  ~Call() {
    if (cls) env->DeleteLocalRef(cls);
    if (activity) env->DeleteLocalRef(activity);
  }
  jmethodID Method(const char* name, const char* sig) {
    if (!cls) return nullptr;
    jmethodID m = env->GetMethodID(cls, name, sig);
    if (env->ExceptionCheck()) env->ExceptionClear(), m = nullptr;
    return m;
  }
};

std::string BareName(std::string p) {   // "tempest\\t3k.exe" -> "t3k"
  for (char& c : p) if (c == '\\') c = '/';
  if (const size_t s = p.rfind('/'); s != std::string::npos) p.erase(0, s + 1);
  if (p.size() > 4 && p.compare(p.size() - 4, 4, ".exe") == 0) p.resize(p.size() - 4);
  return p;
}

}  // namespace

// THE MUSEUM'S TEMPEST 3000, NATIVE TEMPEST 2000 / 2500 AND VLM-2 (exhibit_host.cpp: no window): they draw with SDL's GPU renderer,
// and Vulkan has no surface to give there (without it Tempest 2000 fell back to its Original graphics - "why are we using Jaguar
// Tempest 2000?" - and VLM-2 drew its picture on the processor, 7 - 20 a second). Their renderer is made without a window and draws into a texture that stands for the window's picture. The other
// programs do as well on OpenGL ES. (Neon does the same itself: neon_native.cpp.)
namespace {
SDL_Renderer* g_free = nullptr;     // the renderer without a window
SDL_Texture* g_screen = nullptr;    // ... and what it draws into
SDL_Window* g_stands_for = nullptr; // ... the size of this window, followed (Tempest 2000 sizes its own after)
bool WithoutWindow() {
  static const bool yes = !Env("LM_EXHIBIT").empty() && [] {
    const std::string p = Env("LM_PROGRAM");
    return p == "t3k" || p == "t2k_native" || p == "vlm2";
  }();
  return yes;
}
void FollowWindow() {
  int w = 0, h = 0;
  if (!g_free || !g_stands_for || !SDL_GetWindowSizeInPixels(g_stands_for, &w, &h) || w < 1 || h < 1 || (w == g_screen->w && h == g_screen->h)) return;
  SDL_Texture* t = SDL_CreateTexture(g_free, SDL_PIXELFORMAT_RGBA32, SDL_TEXTUREACCESS_TARGET, w, h);
  if (!t) return;
  if (SDL_GetRenderTarget(g_free) == g_screen) SDL_SetRenderTarget(g_free, t);
  SDL_DestroyTexture(g_screen);
  g_screen = t;
}
}  // namespace

extern "C" {

SDL_Renderer* LM_CreateRendererWithProperties(SDL_PropertiesID props) {
  const char* name = SDL_GetStringProperty(props, SDL_PROP_RENDERER_CREATE_NAME_STRING, "");
  auto* window = static_cast<SDL_Window*>(SDL_GetPointerProperty(props, SDL_PROP_RENDERER_CREATE_WINDOW_POINTER, nullptr));
  if (!window || g_free || !WithoutWindow() || std::strcmp(name, "gpu") != 0) return SDL_CreateRendererWithProperties(props);
  int w = 0, h = 0;
  SDL_GetWindowSizeInPixels(window, &w, &h);
  SDL_ClearProperty(props, SDL_PROP_RENDERER_CREATE_WINDOW_POINTER);
  SDL_Renderer* r = SDL_CreateRendererWithProperties(props);
  SDL_SetPointerProperty(props, SDL_PROP_RENDERER_CREATE_WINDOW_POINTER, window);
  if (!r) return nullptr;
  g_screen = SDL_CreateTexture(r, SDL_PIXELFORMAT_RGBA32, SDL_TEXTUREACCESS_TARGET, w, h);
  if (!g_screen || !SDL_SetRenderTarget(r, g_screen)) {
    SDL_DestroyRenderer(r);
    g_screen = nullptr;
    return nullptr;
  }
  g_stands_for = window;
  return g_free = r;
}
SDL_Renderer* LM_CreateRenderer(SDL_Window* window, const char* name) {
  if (!name || std::strcmp(name, "gpu") != 0 || !WithoutWindow()) return SDL_CreateRenderer(window, name);
  SDL_PropertiesID props = SDL_CreateProperties();
  SDL_SetPointerProperty(props, SDL_PROP_RENDERER_CREATE_WINDOW_POINTER, window);
  SDL_SetStringProperty(props, SDL_PROP_RENDERER_CREATE_NAME_STRING, name);
  SDL_Renderer* r = LM_CreateRendererWithProperties(props);
  SDL_DestroyProperties(props);
  return r;
}
bool LM_SetRenderTarget(SDL_Renderer* r, SDL_Texture* t) {
  if (!t && r == g_free) FollowWindow();
  return SDL_SetRenderTarget(r, !t && r && r == g_free ? g_screen : t);
}
SDL_Texture* LM_GetRenderTarget(SDL_Renderer* r) {
  SDL_Texture* t = SDL_GetRenderTarget(r);
  return t == g_screen ? nullptr : t;
}
bool LM_GetRenderOutputSize(SDL_Renderer* r, int* w, int* h) {
  if (!r || r != g_free) return SDL_GetRenderOutputSize(r, w, h);
  FollowWindow();
  if (w) *w = g_screen->w;
  if (h) *h = g_screen->h;
  return true;
}
void LM_DestroyRenderer(SDL_Renderer* r) {
  if (r && r == g_free) g_free = nullptr, g_screen = nullptr, g_stands_for = nullptr;   // (its textures go with it)
  SDL_DestroyRenderer(r);
}

const char* LM_GetBasePath() {
  static const std::string base = [] {
    std::string b = Env("LM_BASE");
    if (b.empty()) return b;
    if (b.back() != '/') b += '/';
    // (the folded-in collections' programs live in folders of their own, as in a PC play folder)
    static const struct { const char *program, *folder; } kFolders[] = {
        {"psychedelia", "lightsynth/"}, {"colourspace", "lightsynth/"}, {"vlm", "lightsynth/"}, {"vlm2", "lightsynth/"},
        {"tripatron", "lightsynth/Trip-A-Tron/"}, {"neon", "lightsynth/Neon/"}, {"t2k", "tempest/"}, {"t2k_native", "tempest/"}, {"t3k", "tempest/"}, {"txk", "tempest/"}};
    for (const auto& f : kFolders)
      if (Env("LM_PROGRAM") == f.program) b += f.folder;
    return b;
  }();
  return base.empty() ? SDL_GetBasePath() : base.c_str();
}

bool LM_PollEvent(SDL_Event* e) {
  // A finger is no mouse in a game: Tempest, Super Gridrunner, Trip-A-Tron ... ask SDL for the mouse's own state, and the
  // stick's thumb was a spinner turning and its button held (fire). A real mouse or spinner stays one.
  static const bool no_touch_mouse = !android::IsLauncher() && SDL_SetHint(SDL_HINT_TOUCH_MOUSE_EVENTS, "0");
  (void)no_touch_mouse;
  if (!e) return SDL_PollEvent(nullptr);
  while (SDL_PollEvent(e)) {
    if ((e->type == SDL_EVENT_KEY_DOWN || e->type == SDL_EVENT_KEY_UP) && e->key.scancode == SDL_SCANCODE_AC_BACK) {
      const SDL_Scancode opens = MenuOpen() ? SDL_SCANCODE_ESCAPE : MenuKey();
      if (opens == SDL_SCANCODE_UNKNOWN) {   // (its menu opens with the pad's Back alone)
        const bool down = e->type == SDL_EVENT_KEY_DOWN;
        *e = SDL_Event{};
        e->type = down ? SDL_EVENT_GAMEPAD_BUTTON_DOWN : SDL_EVENT_GAMEPAD_BUTTON_UP;
        e->gbutton.button = SDL_GAMEPAD_BUTTON_BACK;
        e->gbutton.down = down;
        return true;
      }
      e->key.scancode = opens;
      e->key.key = SDL_GetKeyFromScancode(opens, SDL_KMOD_NONE, false);
      if (e->type == SDL_EVENT_KEY_DOWN && opens == SDL_SCANCODE_ESCAPE) g_esc_until = SDL_GetTicksNS() + kLatchNs;
      return true;
    }
    if (e->type == SDL_EVENT_KEY_DOWN && e->key.scancode == SDL_SCANCODE_RETURN) g_enter_until = SDL_GetTicksNS() + kLatchNs;
    const bool finger = e->type >= SDL_EVENT_FINGER_DOWN && e->type <= SDL_EVENT_FINGER_CANCELED;
    const bool as_mouse = (e->type == SDL_EVENT_MOUSE_MOTION && e->motion.which == SDL_TOUCH_MOUSEID) ||
                          ((e->type == SDL_EVENT_MOUSE_BUTTON_DOWN || e->type == SDL_EVENT_MOUSE_BUTTON_UP) &&
                           e->button.which == SDL_TOUCH_MOUSEID);
    if (const Finger takes = finger ? MenuFinger() : nullptr) {
      takes(e->type == SDL_EVENT_FINGER_DOWN ? 0 : e->type == SDL_EVENT_FINGER_MOTION ? 1 : e->type == SDL_EVENT_FINGER_UP ? 2 : 3,
                   e->tfinger.x, e->tfinger.y);
      continue;
    }
    // (a touch as the mouse: the launcher's taps; a game has the touch controls instead)
    if (as_mouse && (MenuFinger() || !android::IsLauncher())) continue;
    return true;
  }
  return false;
}

const bool* LM_GetKeyboardState(int* n) {
  // (a game's own keyboard scan asks thousands of times a frame: nothing latched, nothing to do)
  if (!g_esc_until && !g_enter_until) return SDL_GetKeyboardState(n);
  static bool keys[SDL_SCANCODE_COUNT];
  int have = 0;
  const bool* real = SDL_GetKeyboardState(&have);
  std::memcpy(keys, real, size_t(std::min<int>(have, SDL_SCANCODE_COUNT)));
  const Uint64 now = SDL_GetTicksNS();
  if (now < g_esc_until) keys[SDL_SCANCODE_ESCAPE] = true;
  else g_esc_until = 0;
  if (now < g_enter_until) keys[SDL_SCANCODE_RETURN] = true;
  else g_enter_until = 0;
  if (n) *n = SDL_SCANCODE_COUNT;
  return keys;
}

bool LM_RenderPresent(SDL_Renderer* r) {
  if (hangwatch::Beat) hangwatch::Beat();
  if (!android::IsLauncher()) {
    touch::Suspend(MenuFinger() != nullptr);   // (a menu fingers can't work: the touch pad does)
    touch::Draw(r);
  }
  return SDL_RenderPresent(r);
}

}  // extern "C"

namespace android {

bool IsLauncher() {
  static const bool yes = Env("LM_PROGRAM") == "launcher";
  return yes;
}

bool HaveProgram(const std::string& name) {
  const std::string bare = BareName(name);
  return !bare.empty() && access((Env("LM_LIBS") + "/lib" + bare + ".so").c_str(), R_OK) == 0;
}

bool Start(const std::string& program, const std::vector<std::string>& args) {
  Call c;
  const jmethodID m = c.Method("startProgram", "(Ljava/lang/String;[Ljava/lang/String;)Z");
  if (!m) return false;
  jclass str = c.env->FindClass("java/lang/String");
  jobjectArray a = c.env->NewObjectArray(jsize(args.size()), str, nullptr);
  for (size_t k = 0; k < args.size(); ++k) {
    jstring s = c.env->NewStringUTF(args[k].c_str());
    c.env->SetObjectArrayElement(a, jsize(k), s);
    c.env->DeleteLocalRef(s);
  }
  jstring p = c.env->NewStringUTF(BareName(program).c_str());
  const bool ok = c.env->CallBooleanMethod(c.activity, m, p, a);
  if (c.env->ExceptionCheck()) { c.env->ExceptionDescribe(); c.env->ExceptionClear(); return false; }
  c.env->DeleteLocalRef(p);
  c.env->DeleteLocalRef(a);
  c.env->DeleteLocalRef(str);
  return ok;
}

bool Running() {
  Call c;
  const jmethodID m = c.Method("programRunning", "()Z");
  return m && c.env->CallBooleanMethod(c.activity, m);
}

void Kill() {
  Call c;
  if (const jmethodID m = c.Method("killProgram", "()V")) c.env->CallVoidMethod(c.activity, m);
}

// The file's own name (a content:// address has none in it).
static std::string DisplayName(const std::string& uri) {
  Call c;
  const jmethodID m = c.Method("displayName", "(Ljava/lang/String;)Ljava/lang/String;");
  if (!m) return {};
  jstring u = c.env->NewStringUTF(uri.c_str());
  jstring s = static_cast<jstring>(c.env->CallObjectMethod(c.activity, m, u));
  std::string name;
  if (c.env->ExceptionCheck()) c.env->ExceptionClear(), s = nullptr;
  if (s) {
    const char* p = c.env->GetStringUTFChars(s, nullptr);
    name = p;
    c.env->ReleaseStringUTFChars(s, p);
    c.env->DeleteLocalRef(s);
  }
  c.env->DeleteLocalRef(u);
  return name;
}

std::vector<Taken> TakeFiles(const std::vector<std::string>& uris, const std::string& dir) {
  std::error_code ec;
  fs::create_directories(dir, ec);
  std::vector<Taken> all;
  int serial = 0;
  std::vector<char> piece(1 << 20);   // (a disc image may be bigger than the memory there is)
  for (const std::string& u : uris) {
    SDL_IOStream* in = SDL_IOFromFile(u.c_str(), "rb");   // (content://: SDL asks Android for it)
    if (!in) {
      SDL_Log("game files: %s: %s", u.c_str(), SDL_GetError());
      const std::string n = DisplayName(u);
      all.push_back({n.empty() ? "A file" : n, {}, false});
      continue;
    }
    // its own name where Android tells it: some files are known by name (Tempest's disc)
    std::string name = DisplayName(u);
    for (char& c : name) if (c == '/' || c == '\\') c = '_';
    if (name.empty() || name[0] == '.') name = "added_" + std::to_string(++serial) + ".bin";
    std::string ext = fs::path(name).extension().string();
    for (char& c : ext) c = char(std::tolower(static_cast<unsigned char>(c)));
    fs::path to = dir;
    Taken t{name, {}, ext == ".mp3" || ext == ".flac" || ext == ".wav"};
    if (t.music) to = fs::path(Env("LM_OUTSIDE")) / "Music";   // (for the light synths)
    fs::create_directories(to, ec);
    const fs::path out = to / name, part = to / (name + ".part");
    bool ok = true, zip = false, first = true;
    {
      std::ofstream f(part, std::ios::binary);
      for (size_t n; (n = SDL_ReadIO(in, piece.data(), piece.size())) > 0; first = false) {
        if (first) zip = n > 4 && std::memcmp(piece.data(), "PK\3\4", 4) == 0;
        if (!f.write(piece.data(), std::streamsize(n))) break;
      }
      ok = f.good() && !first && SDL_GetIOStatus(in) == SDL_IO_STATUS_EOF;
    }
    SDL_CloseIO(in);
    if (ok) fs::rename(part, out, ec);
    if (!ok || ec) { SDL_Log("game files: %s could not be copied", name.c_str()); fs::remove(part, ec); all.push_back(t); continue; }
    t.files.push_back(out.string());
    if (zip && unzip::ReadAll) {   // (a folder of game files sent as one zip; the zip itself is kept: some games want it)
      std::string err;
      int n = 0;
      for (const auto& e : unzip::ReadAll(out, &err)) {
        if (e.data.empty()) continue;
        const fs::path piece_out = fs::path(dir) / (out.stem().string() + "_" + std::to_string(++n) + ".bin");
        t.files.push_back(piece_out.string());
        std::ofstream(piece_out, std::ios::binary)
            .write(reinterpret_cast<const char*>(e.data.data()), std::streamsize(e.data.size()));
      }
    }
    all.push_back(t);
  }
  return all;
}

}  // namespace android
