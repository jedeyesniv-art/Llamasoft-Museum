// hangwatch.cpp - when a program's main loop stops for 5 seconds: what every thread is doing, written to
// Android/data/<app>/files/hang-<program>.txt (readable over USB). For a lock that only happens on somebody's phone.
// In a program that has this file (android/CMakeLists.txt), each picture shown is a beat (shim.cpp LM_RenderPresent).
// Addresses are library + offset: tools/android/hang.sh names them from the unstripped libraries.
#include <SDL3/SDL.h>
#include <dirent.h>
#include <dlfcn.h>
#include <semaphore.h>
#include <signal.h>
#include <sys/syscall.h>
#include <ucontext.h>
#include <unistd.h>
#include <unwind.h>

#include <atomic>
#include <cerrno>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <ctime>
#include <string>
#include <thread>

namespace hangwatch {
namespace {

constexpr int kMaxFrames = 48;
constexpr Uint64 kStallNs = 5000000000ull;
std::atomic<Uint64> g_beat{0};
std::atomic<bool> g_background{false};
std::atomic<int> g_wanted{0};   // the thread asked (a late answer from another is dropped)
uintptr_t g_pc[kMaxFrames];
int g_count = 0;
sem_t g_done;
const int kSignal = SIGRTMIN + 7;

_Unwind_Reason_Code Frame(_Unwind_Context* c, void*) {
  if (g_count >= kMaxFrames) return _URC_END_OF_STACK;
  if (const uintptr_t pc = _Unwind_GetIP(c)) g_pc[g_count++] = pc;
  return _URC_NO_REASON;
}

void OnSignal(int, siginfo_t*, void* uc) {
  const int saved = errno, me = int(syscall(SYS_gettid));
  if (g_wanted.load() == me) {
    const auto* m = &static_cast<ucontext_t*>(uc)->uc_mcontext;
    g_count = 0;
#if defined(__aarch64__)
    g_pc[g_count++] = uintptr_t(m->pc);
    g_pc[g_count++] = uintptr_t(m->regs[30]);
#elif defined(__x86_64__)
    g_pc[g_count++] = uintptr_t(m->gregs[REG_RIP]);
#endif
    _Unwind_Backtrace(Frame, nullptr);
    sem_post(&g_done);
  }
  errno = saved;
}

std::string ReadLine(const std::string& path) {
  char b[128] = {};
  if (FILE* f = std::fopen(path.c_str(), "r")) {
    if (std::fgets(b, sizeof b, f)) b[std::strcspn(b, "\n")] = 0;
    std::fclose(f);
  }
  return b;
}

void Dump(FILE* out) {
  const int self = int(syscall(SYS_gettid));
  DIR* d = opendir("/proc/self/task");
  if (!d) return;
  while (const dirent* e = readdir(d)) {
    const int tid = std::atoi(e->d_name);
    if (tid <= 0 || tid == self) continue;
    const std::string dir = std::string("/proc/self/task/") + e->d_name;
    std::fprintf(out, "\nthread %d \"%s\" waits in %s\n", tid, ReadLine(dir + "/comm").c_str(), ReadLine(dir + "/wchan").c_str());
    std::fflush(out);
    while (sem_trywait(&g_done) == 0) {}
    g_wanted = tid;
    if (syscall(SYS_tgkill, getpid(), tid, kSignal) != 0) continue;
    timespec until{};
    clock_gettime(CLOCK_REALTIME, &until);
    until.tv_sec += 1;
    const bool answered = sem_timedwait(&g_done, &until) == 0;
    g_wanted = 0;
    if (!answered) { std::fprintf(out, "  (no answer)\n"); continue; }
    for (int i = 0; i < g_count; ++i) {
      Dl_info in{};
      if (dladdr(reinterpret_cast<void*>(g_pc[i]), &in) && in.dli_fname) {
        const char* name = std::strrchr(in.dli_fname, '/');
        std::fprintf(out, "  %s+0x%llx %s\n", name ? name + 1 : in.dli_fname,
                     static_cast<unsigned long long>(g_pc[i] - uintptr_t(in.dli_fbase)), in.dli_sname ? in.dli_sname : "");
      } else std::fprintf(out, "  0x%llx\n", static_cast<unsigned long long>(g_pc[i]));
    }
  }
  closedir(d);
}

bool SDLCALL Watch(void*, SDL_Event* e) {
  if (e->type == SDL_EVENT_WILL_ENTER_BACKGROUND || e->type == SDL_EVENT_DID_ENTER_BACKGROUND) g_background = true;
  if (e->type == SDL_EVENT_DID_ENTER_FOREGROUND) { g_beat = SDL_GetTicksNS(); g_background = false; }
  return true;
}

void Start() {
  sem_init(&g_done, 0, 0);
  struct sigaction sa {};
  sa.sa_sigaction = OnSignal;
  sa.sa_flags = SA_SIGINFO | SA_RESTART | SA_ONSTACK;
  sigaction(kSignal, &sa, nullptr);
  SDL_AddEventWatch(Watch, nullptr);
  std::thread([] {
    Uint64 told = 0;   // the beat a stall was written down for
    for (;;) {
      SDL_Delay(1000);
      const Uint64 beat = g_beat;
      if (g_background || beat == told || SDL_GetTicksNS() < beat + kStallNs) continue;
      told = beat;
      const char* dir = SDL_GetAndroidExternalStoragePath();
      const char* prog = std::getenv("LM_PROGRAM");
      const std::string file = std::string(dir ? dir : ".") + "/hang-" + (prog ? prog : "program") + ".txt";
      std::fprintf(stderr, "hangwatch: no picture for 5 seconds: %s\n", file.c_str());
      FILE* out = std::fopen(file.c_str(), "w");
      if (!out) continue;
      const std::time_t now = std::time(nullptr);
      std::fprintf(out, "%s: no picture for 5 seconds; %s", prog ? prog : "", std::ctime(&now));
      Dump(out);
      std::fputs("\n(end)\n", out);
      std::fclose(out);
    }
  }).detach();
}

}  // namespace

void Beat() {
  static const bool started = (g_beat = SDL_GetTicksNS(), Start(), true);
  (void)started;
  g_beat = SDL_GetTicksNS();
}

}  // namespace hangwatch
