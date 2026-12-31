// exhibit_host.cpp - libexhibit.so (a PROGRAM, not a library: the app unpacks only lib*.so, and may start what it unpacked):
// one of our programs run for the museum on Android, with no activity, no window and no Java - as build\retro8.exe
// --exhibit=<port> is on a PC. The museum (src/museum/starter.gd) starts
//     libexhibit.so <program> <LM_BASE> <LM_OUTSIDE> <args ...>
// and this loads lib<program>.so from beside itself and calls its SDL_main. SDL draws into memory (its offscreen / dummy
// driver); the picture goes to the museum by the link (src/exhibit.h). docs/android/ANDROID.md THE MUSEUM.
#include <dlfcn.h>
#include <jni.h>
#include <signal.h>
#include <sys/prctl.h>
#include <unistd.h>

#include <cstdio>
#include <cstdlib>
#include <map>
#include <string>
#include <vector>

namespace {

// NO JAVA HERE, AND SDL ASKS FOR IT (its Android half: the app's name, its folders, the keyboard ...): a Java that is there and
// knows nothing. Every call answers 0 / null, a text is an empty one.
long Nothing(...) { return 0; }
const char* NoText(JNIEnv*, jstring, jboolean* copy) { if (copy) *copy = JNI_FALSE; return ""; }
void* g_env_table[sizeof(JNINativeInterface) / sizeof(void*)];
void* g_env = g_env_table;   // (what a JNIEnv* points at: a pointer to the table)
jint GiveEnv(JavaVM*, void** env, jint) { *env = &g_env; return JNI_OK; }
jint Attach(JavaVM*, JNIEnv** env, void*) { *env = reinterpret_cast<JNIEnv*>(&g_env); return JNI_OK; }
jint Fine(JavaVM*) { return JNI_OK; }

// SDLActivity's native calls, as SDL registers them while it loads: a libSDL3.so of its own (Gridrunner++'s) keeps their names
// to itself, and one never told that it is in front waits for that for ever at its first event.
bool g_loading = false;
std::map<std::string, void*> g_activity;
jclass FindClass(JNIEnv*, const char* name) {
  const std::string n = name ? name : "";
  const bool it = g_loading && n.size() > 11 && n.compare(n.size() - 11, 11, "SDLActivity") == 0;
  return it ? reinterpret_cast<jclass>(&g_loading) : nullptr;
}
jint Register(JNIEnv*, jclass, const JNINativeMethod* m, jint n) {
  if (g_loading) for (jint i = 0; i < n; ++i) g_activity[m[i].name] = m[i].fnPtr;
  return 0;
}

JavaVM* NoJava() {
  for (void*& f : g_env_table) f = reinterpret_cast<void*>(&Nothing);
  auto* e = reinterpret_cast<JNINativeInterface*>(g_env_table);
  e->GetVersion = [](JNIEnv*) -> jint { return JNI_VERSION_1_6; };
  e->GetStringUTFChars = NoText;
  e->FindClass = FindClass;
  e->RegisterNatives = Register;
  static JNIInvokeInterface vm{};
  vm.DestroyJavaVM = Fine;
  vm.AttachCurrentThread = Attach;
  vm.DetachCurrentThread = Fine;
  vm.GetEnv = GiveEnv;
  vm.AttachCurrentThreadAsDaemon = Attach;
  static const JNIInvokeInterface* it = &vm;
  return reinterpret_cast<JavaVM*>(&it);
}

}  // namespace

int main(int argc, char** argv) {
  if (argc < 4) { std::fprintf(stderr, "exhibit_host PROGRAM BASE OUTSIDE [args]\n"); return 2; }
  prctl(PR_SET_PDEATHSIG, SIGKILL);   // (the museum gone, however it went: this too)
  char self[1024] = {};
  const ssize_t n = readlink("/proc/self/exe", self, sizeof self - 1);
  std::string libs = n > 0 ? std::string(self, size_t(n)) : std::string();
  libs = libs.substr(0, libs.rfind('/'));
  // (a library asked for by its bare name - an emulator core, src/lightsynth/lr_host.cpp - is looked for where the linker was
  // told at the START of a program: told, and started again in its own place)
  const char* told = getenv("LD_LIBRARY_PATH");
  if (!told || libs != told) {
    setenv("LD_LIBRARY_PATH", libs.c_str(), 1);
    execv(self, argv);
    std::perror("exec");
  }
  const std::string program = argv[1], lib = libs + "/lib" + program + ".so";
  setenv("LM_BASE", argv[2], 1);
  setenv("LM_OUTSIDE", argv[3], 1);
  setenv("LM_LIBS", libs.c_str(), 1);
  setenv("LM_PROGRAM", program.c_str(), 1);
  setenv("LM_EXHIBIT", "1", 1);
  setenv("HOME", argv[2], 1);
  setenv("TMPDIR", argv[2], 1);
  setenv("SDL_VIDEO_DRIVER", "offscreen,dummy", 0);
  setenv("SDL_VIDEODRIVER", "offscreen", 0);   // (SDL 2's name for it: touchHLE)
  setenv("SDL_RENDER_DRIVER", "opengles2,software", 0);   // (the phone's own chip, drawn to no window: EGL)
  setenv("SDL_VULKAN_LIBRARY", "libvulkan.so", 0);   // (SDL's offscreen driver asks for Linux's libvulkan.so.1: Neon)
  if (chdir(argv[2]) != 0) std::perror("chdir");
  // (what it says, kept: the player's userdata/logs/exhibit_<program>.log)
  const std::string said = std::string(argv[3]) + "/userdata/logs/exhibit_" + program + ".log";
  // (the music box ANSWERS on its output, read by the museum: src/museum/music.gd)
  const bool answers = program == "musicbox";
  if (!answers && std::freopen(said.c_str(), "w", stderr)) std::setvbuf(stderr, nullptr, _IOLBF, 0), dup2(fileno(stderr), fileno(stdout));
  for (int i = 1; i < argc && !answers; ++i) std::fprintf(stderr, i + 1 < argc ? "%s " : "%s\n", argv[i]);
  void* h = dlopen(lib.c_str(), RTLD_NOW | RTLD_GLOBAL);
  if (!h) { std::fprintf(stderr, "exhibit_host: %s\n", dlerror()); return 3; }
  using Main = int (*)(int, char**);
  Main run = reinterpret_cast<Main>(dlsym(h, "SDL_main"));
  if (!run) run = reinterpret_cast<Main>(dlsym(h, "main"));   // (a plain program, without SDL: the music box)
  if (!run) { std::fprintf(stderr, "exhibit_host: no SDL_main in %s\n", lib.c_str()); return 4; }
  if (auto load = reinterpret_cast<jint (*)(JavaVM*, void*)>(dlsym(h, "JNI_OnLoad"))) g_loading = true, load(NoJava(), nullptr);
  g_loading = false;
  // (SDL makes its locks in nativeSetupJNI, and waits for the activity to be in front before it makes a renderer: told so, as SDLActivity.java would)
  JNIEnv* env = reinterpret_cast<JNIEnv*>(&g_env);
  for (const char* what : {"nativeSetupJNI", "nativeInitMainThread", "nativeResume"}) {
    void* tell = g_activity.count(what) ? g_activity[what] : nullptr;
    if (!tell) tell = dlsym(h, (std::string("Java_org_libsdl_app_SDLActivity_") + what).c_str());
    if (!tell) tell = dlsym(h, (std::string("Java_org_libsdl2_app_SDLActivity_") + what).c_str());   // (touchHLE's SDL 2)
    if (tell) reinterpret_cast<void (*)(JNIEnv*, jclass)>(tell)(env, nullptr);
  }
  if (void (*ready)() = reinterpret_cast<void (*)()>(dlsym(h, "SDL_SetMainReady"))) ready();
  std::vector<char*> a{argv[1]};
  for (int i = 4; i < argc; ++i) a.push_back(argv[i]);
  a.push_back(nullptr);
  const int code = run(int(a.size()) - 1, a.data());
  if (!answers) std::fprintf(stderr, "it ended: %d\n", code);
  std::fflush(nullptr);
  _exit(code);
}
