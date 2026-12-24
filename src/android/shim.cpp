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
namespace unzip {
std::vector<Entry> ReadAll(const std::filesystem::path& zip, std::string* err) __attribute__((weak));
}

namespace {

constexpr Uint64 kLatchNs = 90000000ull;   // a key that came down and up at once is seen held this long
Uint64 g_esc_until = 0, g_enter_until = 0;

bool MenuOpen() { return menu::IsOpen && menu::IsOpen(); }

std::string Env(const char* name) {
  const char* v = std::getenv(name);
  return v ? v : "";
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

extern "C" {

const char* LM_GetBasePath() {
  static const std::string base = [] {
    std::string b = Env("LM_BASE");
    if (!b.empty() && b.back() != '/') b += '/';
    return b;
  }();
  return base.empty() ? SDL_GetBasePath() : base.c_str();
}

bool LM_PollEvent(SDL_Event* e) {
  if (!e) return SDL_PollEvent(nullptr);
  while (SDL_PollEvent(e)) {
    if ((e->type == SDL_EVENT_KEY_DOWN || e->type == SDL_EVENT_KEY_UP) && e->key.scancode == SDL_SCANCODE_AC_BACK) {
      e->key.scancode = SDL_SCANCODE_ESCAPE;
      e->key.key = SDLK_ESCAPE;
      if (e->type == SDL_EVENT_KEY_DOWN) g_esc_until = SDL_GetTicksNS() + kLatchNs;
      return true;
    }
    if (e->type == SDL_EVENT_KEY_DOWN && e->key.scancode == SDL_SCANCODE_RETURN) g_enter_until = SDL_GetTicksNS() + kLatchNs;
    const bool finger = e->type >= SDL_EVENT_FINGER_DOWN && e->type <= SDL_EVENT_FINGER_CANCELED;
    const bool as_mouse = (e->type == SDL_EVENT_MOUSE_MOTION && e->motion.which == SDL_TOUCH_MOUSEID) ||
                          ((e->type == SDL_EVENT_MOUSE_BUTTON_DOWN || e->type == SDL_EVENT_MOUSE_BUTTON_UP) &&
                           e->button.which == SDL_TOUCH_MOUSEID);
    if (finger && MenuOpen() && menu::Finger) {
      menu::Finger(e->type == SDL_EVENT_FINGER_DOWN ? 0 : e->type == SDL_EVENT_FINGER_MOTION ? 1 : e->type == SDL_EVENT_FINGER_UP ? 2 : 3,
                   e->tfinger.x, e->tfinger.y);
      continue;
    }
    // (a touch as the mouse: the launcher's taps; a game has the touch controls instead)
    if (as_mouse && (MenuOpen() || !android::IsLauncher())) continue;
    return true;
  }
  return false;
}

const bool* LM_GetKeyboardState(int* n) {
  static bool keys[SDL_SCANCODE_COUNT];
  int have = 0;
  const bool* real = SDL_GetKeyboardState(&have);
  std::memcpy(keys, real, size_t(std::min<int>(have, SDL_SCANCODE_COUNT)));
  const Uint64 now = SDL_GetTicksNS();
  if (now < g_esc_until) keys[SDL_SCANCODE_ESCAPE] = true;
  if (now < g_enter_until) keys[SDL_SCANCODE_RETURN] = true;
  if (n) *n = SDL_SCANCODE_COUNT;
  return keys;
}

bool LM_RenderPresent(SDL_Renderer* r) {
  if (!android::IsLauncher()) {
    touch::Suspend(MenuOpen());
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

int TakeFiles(const std::vector<std::string>& uris, const std::string& dir) {
  std::error_code ec;
  fs::create_directories(dir, ec);
  int taken = 0, serial = 0;
  for (const std::string& u : uris) {
    size_t size = 0;
    void* data = SDL_LoadFile(u.c_str(), &size);   // (content://: SDL asks Android for it)
    if (!data) { SDL_Log("game files: %s: %s", u.c_str(), SDL_GetError()); continue; }
    fs::path out;
    do out = fs::path(dir) / ("added_" + std::to_string(++serial) + ".bin"); while (fs::exists(out, ec));
    std::ofstream(out, std::ios::binary).write(static_cast<const char*>(data), std::streamsize(size));
    const bool zip = size > 4 && std::memcmp(data, "PK\3\4", 4) == 0;
    SDL_free(data);
    ++taken;
    if (zip && unzip::ReadAll) {   // (a folder of game files sent as one zip; the zip itself is kept: some games want it)
      std::string err;
      int n = 0;
      for (const auto& e : unzip::ReadAll(out, &err)) {
        if (e.data.empty()) continue;
        std::ofstream(fs::path(dir) / (out.stem().string() + "_" + std::to_string(++n) + ".bin"), std::ios::binary)
            .write(reinterpret_cast<const char*>(e.data.data()), std::streamsize(e.data.size()));
      }
    }
  }
  return taken;
}

}  // namespace android
