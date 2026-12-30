// vm.cpp - see vm.h. The programs are Visual C++ 6's: nearly all of what they ask of Windows is their C library's
// (files, memory, code pages at the start); the game itself asks for the clock, the keys, the pointer and a sound.
#include "vm.h"

#include <SDL3/SDL.h>

#include <algorithm>
#include <atomic>
#include <chrono>
#include <cstdio>
#include <cstring>
#include <map>
#include <memory>
#include <thread>

#include "x86.h"

namespace fs = std::filesystem;

namespace vm {
namespace {

// The guest's memory: the thread's block, a page of HLTs (one per imported function), the stack, the program, the heap.
constexpr uint32_t kSize = 0x4000000, kTeb = 0x20000, kCalls = 0x30000, kStackTop = 0x1F0000, kImage = 0x400000, kHeap = 0x800000;
constexpr uint32_t kConsole = 0x200, kOwnWindow = 0x100;   // window handles
constexpr int kConW = 480, kConH = 640, kTitleBar = 26;     // the console the games ask for (src/pcvm)

Setup S;
x86::Cpu C;
std::vector<uint8_t> g_mem;
std::string g_exe;
std::map<std::string, const std::vector<uint8_t>*> g_files;   // the zip's, by lower-case name
std::atomic<bool> g_stop{false};
bool g_exited = false;
std::string g_why;
uint32_t g_last_error = 0;

// ---- memory ----
uint32_t g_brk = kHeap;
std::map<uint32_t, uint32_t> g_blocks;                    // address -> its class's size
std::map<uint32_t, std::vector<uint32_t>> g_free;         // by class
uint32_t ClassOf(uint32_t n) {   // 16 bytes up; quarter steps between the powers of two
  n = std::max(n, 16u);
  uint32_t step = 16;
  while (step * 8 < n) step *= 2;
  return (n + step - 1) / step * step;
}
uint32_t Alloc(uint32_t n) {
  if (n > kSize) return 0;
  const uint32_t k = ClassOf(n);
  uint32_t a;
  if (auto& f = g_free[k]; !f.empty()) {
    a = f.back(), f.pop_back();
  } else {
    if (g_brk + k > kSize - 0x1000) return 0;
    a = g_brk, g_brk += k;
  }
  g_blocks[a] = k;
  std::memset(&g_mem[a], 0, k);
  return a;
}
void Free(uint32_t a) {
  const auto it = g_blocks.find(a);
  if (it == g_blocks.end()) return;
  g_free[it->second].push_back(a);
  g_blocks.erase(it);
}

uint32_t Rd(uint32_t a) { return C.Rd<uint32_t>(a); }
void Wr(uint32_t a, uint32_t v) { C.Wr<uint32_t>(a, v); }
std::string Text(uint32_t a) {
  std::string s;
  for (uint8_t c; a && s.size() < 1024 && (c = C.Rd<uint8_t>(a)); ++a) s += char(c);
  return s;
}
uint32_t NewText(const std::string& s) {
  const uint32_t a = Alloc(uint32_t(s.size()) + 1);
  std::memcpy(&g_mem[a], s.c_str(), s.size() + 1);
  return a;
}

// ---- files ----
struct File {
  std::string name;
  std::vector<uint8_t> data;
  uint32_t at = 0;
  bool dirty = false;
};
std::map<uint32_t, std::unique_ptr<File>> g_open;
uint32_t g_next_handle = 0x1000;

std::string Name(std::string s) {   // "data\\0" -> "data/0"
  for (char& c : s) c = c == '\\' ? '/' : char(std::tolower(static_cast<unsigned char>(c)));
  if (s.rfind("c:/game/", 0) == 0) s.erase(0, 8);
  while (s.rfind("./", 0) == 0) s.erase(0, 2);
  return s;
}
bool Inside(const std::string& n) { return !n.empty() && n[0] != '/' && n.find("..") == std::string::npos && n.find(':') == std::string::npos; }
bool ReadFile(const std::string& n, std::vector<uint8_t>* out) {
  if (!Inside(n)) return false;
  size_t size = 0;
  std::error_code ec;
  if (const fs::path p = S.saves / n; !S.saves.empty() && fs::is_regular_file(p, ec))
    if (void* d = SDL_LoadFile(p.string().c_str(), &size)) {
      out->assign(static_cast<uint8_t*>(d), static_cast<uint8_t*>(d) + size);
      SDL_free(d);
      return true;
    }
  const auto it = g_files.find(n);
  if (it == g_files.end()) return false;
  *out = *it->second;
  return true;
}
void Flush(File& f) {
  if (!f.dirty) return;
  f.dirty = false;
  if (S.saves.empty()) return;
  std::error_code ec;
  const fs::path to = S.saves / f.name, part = to.string() + ".part";
  fs::create_directories(to.parent_path(), ec);
  if (SDL_SaveFile(part.string().c_str(), f.data.data(), f.data.size())) fs::rename(part, to, ec);
  else ec = std::make_error_code(std::errc::io_error);
  if (ec) std::fprintf(stderr, "pocketpc: %s could not be written\n", f.name.c_str());
}
uint32_t Open(const std::string& path, uint32_t access, uint32_t how) {
  auto f = std::make_unique<File>();
  f->name = Name(path);
  const bool there = ReadFile(f->name, &f->data), writes = access & 0x40000000u;
  g_last_error = 0;
  if (!Inside(f->name) || (!there && (how == 3 || how == 5))) { g_last_error = 2; return ~0u; }
  if (there && how == 1) { g_last_error = 80; return ~0u; }
  if (how == 2 || how == 5) f->data.clear(), f->dirty = true;
  if (!there && writes) f->dirty = true;
  const uint32_t h = g_next_handle += 4;
  g_open[h] = std::move(f);
  return h;
}
File* At(uint32_t h) {
  const auto it = g_open.find(h);
  return it == g_open.end() ? nullptr : it->second.get();
}

// ---- the clock ----
// Both games mark the time at a frame's start, then ask again and again from another place until 30 ms have gone. The
// clock here steps on by exactly that once it is the display's turn: 33.3 frames a second, and the core asleep between.
using Clock = std::chrono::steady_clock;
uint32_t g_now, g_mark, g_last_site;
bool g_asked;                 // the last call out was this one too
Clock::time_point g_due;
void Sleep(Clock::time_point until) {
  while (!g_stop && Clock::now() < until) std::this_thread::sleep_for(std::min<Clock::duration>(until - Clock::now(), std::chrono::milliseconds(20)));
}
uint32_t Ticks(uint32_t site) {
  if (S.fast) return g_now++;
  if (g_asked && site == g_last_site) {   // waiting
    const uint32_t gone = g_now - g_mark, step = gone < 30 ? 30 - gone : 1;
    const auto now = Clock::now();
    g_due += std::chrono::milliseconds(step);
    if (g_due < now - std::chrono::milliseconds(45)) g_due = now;   // (it was held up: from here, not in a rush)
    Sleep(g_due);
    g_now += step;
  } else {
    g_mark = g_now;
  }
  g_last_site = site, g_asked = true;
  return g_now;
}

// ---- sound ----
uint32_t PlaySound(uint32_t what, uint32_t flags, bool memory) {
  if (S.fast) return 1;
  if (!what) { S.front.sound(nullptr, 0, false); return 1; }
  if ((flags & 0x10) && S.front.sounding()) return 0;   // SND_NOSTOP
  int ms = 0;
  if (memory) {
    const uint32_t bytes = Rd(what + 4) + 8;
    if (Rd(what) != 0x46464952 || bytes > kSize - what) return 0;
    ms = S.front.sound(&g_mem[what], bytes, flags & 8);
  } else {
    std::vector<uint8_t> d;
    if (!ReadFile(Name(Text(what)), &d)) return 0;
    ms = S.front.sound(d.data(), d.size(), flags & 8);
  }
  if (!(flags & 1)) Sleep(Clock::now() + std::chrono::milliseconds(ms));   // (not SND_ASYNC: until it has ended)
  return 1;
}

// ---- code pages: the C library's start-up; Western European, a letter a byte ----
uint16_t Type1(uint32_t c) {
  uint16_t t = 0;
  if (c >= 'A' && c <= 'Z') t |= 0x101;
  if (c >= 'a' && c <= 'z') t |= 0x102;
  if (c >= '0' && c <= '9') t |= 0x4;
  if (c == ' ' || (c >= 9 && c <= 13)) t |= 0x8;
  if (c > ' ' && c < 127 && !(t & 0x107)) t |= 0x10;
  if (c < 32 || c == 127) t |= 0x20;
  if (c == ' ' || c == 9) t |= 0x40;
  if ((c >= '0' && c <= '9') || (c >= 'A' && c <= 'F') || (c >= 'a' && c <= 'f')) t |= 0x80;
  if (c >= 0xC0 && c < 0x100 && c != 0xD7 && c != 0xF7) t |= c < 0xDF ? 0x101 : 0x102;
  return t;
}
uint32_t Convert(uint32_t src, uint32_t n, int from, uint32_t dst, uint32_t room, int to, uint32_t map = 0) {
  if (n == ~0u) {
    n = 0;
    while (from == 1 ? C.Rd<uint8_t>(src + n) : C.Rd<uint16_t>(src + n * 2)) ++n;
    ++n;
  }
  if (!room) return n;
  if (n > room) { g_last_error = 122; return 0; }
  for (uint32_t i = 0; i < n; ++i) {
    uint32_t c = from == 1 ? C.Rd<uint8_t>(src + i) : C.Rd<uint16_t>(src + i * 2);
    if (map & 0x100 && Type1(c) & 1) c += 32;
    if (map & 0x200 && Type1(c) & 2 && c != 0xDF && c != 0xFF) c -= 32;
    if (to == 1) C.Wr<uint8_t>(dst + i, uint8_t(c));
    else C.Wr<uint16_t>(dst + i * 2, uint16_t(c));
  }
  return n;
}

// ---- OpenPTC: its objects are blocks of the guest's memory ----
// A format: bits, r, g, b, a. A surface: width, height, its format, its pixels, is it the console.
constexpr uint32_t kFormat = 20, kSurface = 36, kSurfaceFormat = 8, kSurfacePixels = 28, kSurfaceConsole = 32;
uint32_t g_console = 0, g_title = 0;
void Copy(uint32_t to, uint32_t from, uint32_t n) {
  for (uint32_t i = 0; i < n; i += 4) Wr(to + i, Rd(from + i));
}
void PutFormat(uint32_t at, uint32_t bits, uint32_t r, uint32_t g, uint32_t b, uint32_t a) {
  Wr(at, bits), Wr(at + 4, r), Wr(at + 8, g), Wr(at + 12, b), Wr(at + 16, a);
}
uint32_t Bytes(uint32_t format) { return std::max(1u, Rd(format) / 8); }
std::vector<uint16_t> g_picture(size_t(kW) * kH);
uint32_t OpenConsole(uint32_t title, uint32_t w, uint32_t h, uint32_t format) {
  g_title = title;
  Wr(g_console, w), Wr(g_console + 4, h);
  if (format) Copy(g_console + kSurfaceFormat, format, kFormat);
  if (!Rd(g_console + kSurfaceFormat)) PutFormat(g_console + kSurfaceFormat, 16, 0xF800, 0x7E0, 0x1F, 0);
  if (!Rd(g_console + kSurfacePixels)) Wr(g_console + kSurfacePixels, Alloc(w * h * Bytes(g_console + kSurfaceFormat)));
  return 0;
}

// ---- the calls ----
using Fn = uint32_t (*)(const uint32_t* a);   // (its arguments, read off the stack)
struct Api {
  const char* name;
  int args;
  Fn fn;
};
uint32_t g_site = 0;   // where the call came from
#define A [](const uint32_t* a [[maybe_unused]]) -> uint32_t
const Api kApi[] = {
    // files
    {"CreateFileA", 7, A { return Open(Text(a[0]), a[1], a[4]); }},
    {"ReadFile", 5, A {
       File* f = At(a[0]);
       if (!f) { g_last_error = 6; return 0; }
       const uint32_t n = std::min<uint32_t>(a[2], uint32_t(f->data.size()) - std::min<uint32_t>(f->at, uint32_t(f->data.size())));
       if (n && (a[1] < 0x10000 || uint64_t(a[1]) + n > kSize)) { C.Fault("write", a[1]); return 0; }
       if (n) std::memcpy(&g_mem[a[1]], &f->data[f->at], n);
       f->at += n;
       if (a[3]) Wr(a[3], n);
       return 1;
     }},
    {"WriteFile", 5, A {
       if (a[1] < 0x10000 || uint64_t(a[1]) + a[2] > kSize) { C.Fault("read", a[1]); return 0; }
       if (a[3]) Wr(a[3], a[2]);
       File* f = At(a[0]);
       if (!f) { std::fwrite(&g_mem[a[1]], 1, a[2], stderr); return 1; }   // (its standard output)
       if (f->data.size() < size_t(f->at) + a[2]) f->data.resize(size_t(f->at) + a[2]);
       std::memcpy(f->data.data() + f->at, &g_mem[a[1]], a[2]);
       f->at += a[2], f->dirty = true;
       return 1;
     }},
    {"SetFilePointer", 4, A {
       File* f = At(a[0]);
       if (!f) { g_last_error = 6; return ~0u; }
       const int64_t to = int64_t(int32_t(a[1])) + (a[3] == 0 ? 0 : a[3] == 1 ? int64_t(f->at) : int64_t(f->data.size()));
       if (to < 0 || to > int64_t(kSize)) { g_last_error = 131; return ~0u; }
       g_last_error = 0;
       return f->at = uint32_t(to);
     }},
    {"SetEndOfFile", 1, A { if (File* f = At(a[0])) f->data.resize(f->at), f->dirty = true; return 1; }},
    {"FlushFileBuffers", 1, A { if (File* f = At(a[0])) Flush(*f); return 1; }},
    {"CloseHandle", 1, A { if (File* f = At(a[0])) Flush(*f), g_open.erase(a[0]); return 1; }},
    {"GetFileType", 1, A { return At(a[0]) ? 1 : 2; }},
    {"GetStdHandle", 1, A { return 0x10 + (a[0] & 0xF); }},
    {"SetStdHandle", 2, A { return 1; }},
    {"SetHandleCount", 1, A { return a[0]; }},
    // memory
    {"HeapCreate", 3, A { return 0x500; }},
    {"HeapDestroy", 1, A { return 1; }},
    {"HeapAlloc", 3, A { return Alloc(a[2]); }},
    {"HeapFree", 3, A { Free(a[2]); return 1; }},
    {"HeapReAlloc", 4, A {
       const auto it = g_blocks.find(a[2]);
       if (it == g_blocks.end()) return 0;
       if (a[3] <= it->second) return a[2];
       const uint32_t old = it->second, to = Alloc(a[3]);
       if (to) std::memcpy(&g_mem[to], &g_mem[a[2]], old), Free(a[2]);
       return to;
     }},
    {"VirtualAlloc", 4, A { return a[0] ? a[0] : (Alloc(a[1] + 0xFFFF) + 0xFFFF) & ~0xFFFFu; }},   // (whole: never given back)
    {"VirtualFree", 3, A { return 1; }},
    {"IsBadReadPtr", 2, A { return a[0] < 0x10000 || uint64_t(a[0]) + a[1] > kSize; }},
    {"IsBadWritePtr", 2, A { return a[0] < 0x10000 || uint64_t(a[0]) + a[1] > kSize; }},
    {"IsBadCodePtr", 1, A { return a[0] < kImage || a[0] >= kHeap; }},
    // the start and the end
    {"GetVersion", 0, A { return 2195u << 16 | 5; }},   // Windows 2000
    {"GetCommandLineA", 0, A { static const uint32_t t = NewText("\"C:\\game\\" + g_exe + "\""); return t; }},
    {"GetStartupInfoA", 1, A { for (uint32_t i = 4; i < 68; i += 4) Wr(a[0] + i, 0); Wr(a[0], 68); return 0; }},
    {"GetModuleHandleA", 1, A { return a[0] ? 0 : kImage; }},
    {"GetModuleFileNameA", 3, A {
       const std::string s = "C:\\game\\" + g_exe;
       if (a[2] <= s.size()) return 0;
       for (uint32_t i = 0; i <= s.size(); ++i) C.Wr<uint8_t>(a[1] + i, uint8_t(s.c_str()[i]));
       return uint32_t(s.size());
     }},
    {"GetModuleFileNameW", 3, A { return 0; }},
    {"GetEnvironmentStrings", 0, A { static const uint32_t t = Alloc(16); return t; }},
    {"GetEnvironmentStringsW", 0, A { static const uint32_t t = Alloc(16); return t; }},
    {"FreeEnvironmentStringsA", 1, A { return 1; }},
    {"FreeEnvironmentStringsW", 1, A { return 1; }},
    {"LoadLibraryA", 1, A { return 0; }},
    {"GetProcAddress", 2, A { return 0; }},
    {"GetLastError", 0, A { return g_last_error; }},
    {"GetCurrentProcess", 0, A { return ~0u; }},
    {"SetUnhandledExceptionFilter", 1, A { return 0; }},
    {"UnhandledExceptionFilter", 1, A { return 0; }},
    {"RtlUnwind", 4, A { return 0; }},
    {"RaiseException", 4, A { C.Fault("exception", a[0]); return 0; }},
    {"ExitProcess", 1, A { g_exited = C.stop = true; return 0; }},
    {"TerminateProcess", 2, A { g_exited = C.stop = true; return 1; }},
    // code pages
    {"GetACP", 0, A { return 1252; }},
    {"GetOEMCP", 0, A { return 437; }},
    {"GetCPInfo", 2, A { for (uint32_t i = 0; i < 18; ++i) C.Wr<uint8_t>(a[1] + i, i == 0 ? 1 : i == 4 ? '?' : 0); return 1; }},
    {"MultiByteToWideChar", 6, A { return Convert(a[2], a[3], 1, a[4], a[5], 2); }},
    {"WideCharToMultiByte", 8, A { if (a[7]) Wr(a[7], 0); return Convert(a[2], a[3], 2, a[4], a[5], 1); }},
    {"LCMapStringA", 6, A { return Convert(a[2], a[3], 1, a[4], a[5], 1, a[1]); }},
    {"LCMapStringW", 6, A { return Convert(a[2], a[3], 2, a[4], a[5], 2, a[1]); }},
    {"GetStringTypeA", 5, A { for (uint32_t i = 0; i < a[3]; ++i) C.Wr<uint16_t>(a[4] + i * 2, a[1] == 1 ? Type1(C.Rd<uint8_t>(a[2] + i)) : 0); return 1; }},
    {"GetStringTypeW", 4, A { for (uint32_t i = 0; i < a[2]; ++i) C.Wr<uint16_t>(a[3] + i * 2, a[0] == 1 ? Type1(C.Rd<uint16_t>(a[1] + i * 2)) : 0); return 1; }},
    // its own window (the Pocket PC template's): never shown, never sent a message
    {"FindWindowA", 2, A { return 0; }},
    {"RegisterClassA", 1, A { return 1; }},
    {"CreateWindowExA", 12, A { return kOwnWindow; }},
    {"ShowWindow", 2, A { return 1; }},
    {"UpdateWindow", 1, A { return 1; }},
    {"DefWindowProcA", 4, A { return 0; }},
    {"PostQuitMessage", 1, A { return 0; }},
    {"LoadIconA", 2, A { return 1; }},
    {"GetStockObject", 1, A { return 1; }},
    // the game's: time, keys, the stylus, sounds
    {"GetTickCount", 0, A { return Ticks(g_site); }},
    {"GetAsyncKeyState", 1, A { return S.front.key(int(a[0])) ? 0x8000 : 0; }},
    {"GetWindowRect", 2, A { Wr(a[1], 0), Wr(a[1] + 4, 0), Wr(a[1] + 8, kConW), Wr(a[1] + 12, kConH + kTitleBar); return 1; }},
    {"GetClientRect", 2, A { Wr(a[1], 0), Wr(a[1] + 4, 0), Wr(a[1] + 8, kConW), Wr(a[1] + 12, kConH); return 1; }},
    {"GetCursorPos", 1, A {
       double x = kW / 2.0, y = kH / 2.0;
       S.front.pointer(&x, &y);
       Wr(a[0], uint32_t(int(x * kConW / kW))), Wr(a[0] + 4, uint32_t(int(y * kConH / kH) + kTitleBar));
       return 1;
     }},
    {"PlaySoundA", 3, A { return PlaySound(a[0], a[2], a[2] & 4); }},
    {"sndPlaySoundA", 2, A { return PlaySound(a[0], a[1], a[1] & 4); }},
    // OpenPTC (the ones the games' wrapper calls; the rest answer 0)
    {"ptc_format_create", 0, A { return Alloc(kFormat); }},
    {"ptc_format_create_indexed", 1, A { const uint32_t f = Alloc(kFormat); Wr(f, a[0]); return f; }},
    {"ptc_format_create_direct", 5, A { const uint32_t f = Alloc(kFormat); PutFormat(f, a[0], a[1], a[2], a[3], a[4]); return f; }},
    {"ptc_format_destroy", 1, A { Free(a[0]); return 0; }},
    {"ptc_format_assign", 2, A { Copy(a[0], a[1], kFormat); return 0; }},
    {"ptc_format_bits", 1, A { return Rd(a[0]); }},
    {"ptc_format_bytes", 1, A { return Rd(a[0]) / 8; }},
    {"ptc_format_r", 1, A { return Rd(a[0] + 4); }},
    {"ptc_format_g", 1, A { return Rd(a[0] + 8); }},
    {"ptc_format_b", 1, A { return Rd(a[0] + 12); }},
    {"ptc_format_a", 1, A { return Rd(a[0] + 16); }},
    {"ptc_format_direct", 1, A { return Rd(a[0]) > 8; }},
    {"ptc_format_indexed", 1, A { return Rd(a[0]) == 8; }},
    {"ptc_format_equals", 2, A { for (uint32_t i = 0; i < kFormat; i += 4) if (Rd(a[0] + i) != Rd(a[1] + i)) return 0; return 1; }},
    {"ptc_area_create", 4, A { const uint32_t r = Alloc(16); for (uint32_t i = 0; i < 4; ++i) Wr(r + i * 4, a[i]); return r; }},
    {"ptc_area_destroy", 1, A { Free(a[0]); return 0; }},
    {"ptc_area_assign", 2, A { Copy(a[0], a[1], 16); return 0; }},
    {"ptc_area_left", 1, A { return Rd(a[0]); }},
    {"ptc_area_top", 1, A { return Rd(a[0] + 4); }},
    {"ptc_area_right", 1, A { return Rd(a[0] + 8); }},
    {"ptc_area_bottom", 1, A { return Rd(a[0] + 12); }},
    {"ptc_area_width", 1, A { return Rd(a[0] + 8) - Rd(a[0]); }},
    {"ptc_area_height", 1, A { return Rd(a[0] + 12) - Rd(a[0] + 4); }},
    {"ptc_palette_create", 0, A { return Alloc(1024); }},
    {"ptc_palette_destroy", 1, A { Free(a[0]); return 0; }},
    {"ptc_palette_assign", 2, A { Copy(a[0], a[1], 1024); return 0; }},
    {"ptc_mode_create_invalid", 0, A { return Alloc(16); }},
    {"ptc_mode_destroy", 1, A { Free(a[0]); return 0; }},
    {"ptc_mode_assign", 2, A { Copy(a[0], a[1], 16); return 0; }},
    {"ptc_mode_valid", 1, A { return Rd(a[0]); }},
    {"ptc_surface_create", 3, A {
       const uint32_t s = Alloc(kSurface);
       Wr(s, a[0]), Wr(s + 4, a[1]), Copy(s + kSurfaceFormat, a[2], kFormat);
       Wr(s + kSurfacePixels, Alloc(a[0] * a[1] * Bytes(a[2])));
       return s;
     }},
    {"ptc_surface_destroy", 1, A { Free(Rd(a[0] + kSurfacePixels)), Free(a[0]); return 0; }},
    {"ptc_surface_lock", 1, A { return Rd(a[0] + kSurfacePixels); }},
    {"ptc_surface_unlock", 1, A { return 0; }},
    {"ptc_surface_width", 1, A { return Rd(a[0]); }},
    {"ptc_surface_height", 1, A { return Rd(a[0] + 4); }},
    {"ptc_surface_pitch", 1, A { return Rd(a[0]) * Bytes(a[0] + kSurfaceFormat); }},
    {"ptc_surface_format", 1, A { return a[0] + kSurfaceFormat; }},
    {"ptc_surface_copy", 2, A {
       const uint32_t px = Rd(a[0] + kSurfacePixels);
       if (Rd(a[1] + kSurfaceConsole) && Rd(a[0]) == uint32_t(kW) && Rd(a[0] + 4) == uint32_t(kH) && Rd(a[0] + kSurfaceFormat) == 16 && !C.stop)
         std::memcpy(g_picture.data(), &g_mem[px], g_picture.size() * 2);
       return 0;
     }},
    {"ptc_console_create", 0, A { g_console = Alloc(kSurface); Wr(g_console + kSurfaceConsole, 1); return g_console; }},
    {"ptc_console_option", 2, A { return 1; }},
    {"ptc_console_open", 3, A { return OpenConsole(a[1], kConW, kConH, 0); }},
    {"ptc_console_open_format", 4, A { return OpenConsole(a[1], kConW, kConH, a[2]); }},
    {"ptc_console_open_resolution", 6, A { return OpenConsole(a[1], a[2], a[3], a[4]); }},
    {"ptc_console_update", 1, A { S.front.frame(g_picture.data()); return 0; }},
    {"ptc_console_update_area", 2, A { S.front.frame(g_picture.data()); return 0; }},
    {"ptc_console_window", 1, A { return kConsole; }},
    {"ptc_console_width", 1, A { return Rd(a[0]); }},
    {"ptc_console_height", 1, A { return Rd(a[0] + 4); }},
    {"ptc_console_pitch", 1, A { return Rd(a[0]) * 2; }},
    {"ptc_console_pages", 1, A { return 2; }},
    {"ptc_console_format", 1, A { return a[0] + kSurfaceFormat; }},
    {"ptc_console_lock", 1, A { return Rd(a[0] + kSurfacePixels); }},
    {"ptc_console_name", 1, A { return g_title; }},
    {"ptc_console_title", 1, A { return g_title; }},
    {"ptc_console_information", 1, A { return g_title; }},
};
#undef A
const struct { int ordinal; const char* name; int bytes; } kPtc[] = {
#include "ptc_table.inc"
};

struct Call {
  std::string name;
  int args = 0;
  Fn fn = nullptr;
  bool known = false;   // (without a function: answers 0)
};
std::vector<Call> g_calls;

// ---- the two loops that were nine tenths of the work, in our own code ----
// (Both programs are unoptimised builds of the same library: 30 instructions a pixel. The rest runs as it is.)
struct Library {
  const char* exe;
  uint32_t blit, backdrop;   // the functions
  uint32_t max_x;            // max_x, max_y, mode, sheet's width: four in a row
  uint32_t screen;           // the picture's pixels, then the origin's x and y; +0x1C min_x, min_y; +0x40 the two
};                           // colours (16 bits each); +0x44 the sheet's pixels
const Library kLibraries[] = {{"deflex.exe", 0x4083A4, 0x407A54, 0x420DAC, 0x42C118}, {"hoverbovver.exe", 0x4083C0, 0x407A74, 0x422DC4, 0x440844}};
const Library* g_lib = nullptr;

// blit(mode, sheet x, y, x, y, w, h): a piece of a sprite sheet, clipped; black is clear (or a flat colour, by `mode`).
void Blit() {
  const uint32_t sp = C.r[x86::ESP], g = g_lib->screen;
  int32_t a[7];
  for (uint32_t i = 0; i < 7; ++i) a[i] = int32_t(Rd(sp + 4 + i * 4));
  auto& [mode, sx, sy, x, y, w, h] = a;
  x += int32_t(Rd(g + 4)), y += int32_t(Rd(g + 8));
  const int32_t max_x = int32_t(Rd(g_lib->max_x)), max_y = int32_t(Rd(g_lib->max_x + 4)), min_x = int32_t(Rd(g + 0x1C)), min_y = int32_t(Rd(g + 0x20));
  if (y > max_y || x > max_x || y + h < min_y || x + w < min_x) return;
  if (x < min_x) { const int32_t d = min_x - x; x += d, sx += d, w -= d; }
  if (y < min_y) { const int32_t d = min_y - y; y += d, sy += d, h -= d; }
  if (x + w > max_x) w = max_x - x;
  if (y + h > max_y) h = max_y - y;
  const uint32_t how = mode ? Rd(g_lib->max_x + 8) : 4, pitch = Rd(g_lib->max_x + 12);
  if (how > 4 || (mode && how > 3)) return;
  const uint16_t ink = C.Rd<uint16_t>(g + 0x40), paper = C.Rd<uint16_t>(g + 0x42);
  for (int32_t j = 0; j < h && !C.stop; ++j) {
    uint32_t from = Rd(g + 0x44) + 2 * (uint32_t(sy + j) * pitch + uint32_t(sx)), to = Rd(g) + 2 * (uint32_t(y + j) * uint32_t(kW) + uint32_t(x));
    for (int32_t i = 0; i < w; ++i, from += 2, to += 2) {
      const uint16_t v = C.Rd<uint16_t>(from);
      switch (how) {
        case 0: if (v) C.Wr<uint16_t>(to, v); break;
        case 1: if (v) C.Wr<uint16_t>(to, ink); break;
        case 2: C.Wr<uint16_t>(to, v ? v : paper); break;
        case 3: C.Wr<uint16_t>(to, v ? ink : paper); break;
        default: C.Wr<uint16_t>(to, v); break;
      }
    }
  }
}
// The turning, zooming backdrop: a 32 x 32 pattern of bits, two colours.
void Backdrop() {
  const uint32_t sp = C.r[x86::ESP];
  auto arg = [&](uint32_t at) { return Rd(sp + at - 4); };   // (as its code has them: from EBP)
  auto colour = [](uint32_t c) { return uint16_t((c >> 27 & 31) << 11 | (c >> 18 & 63) << 5 | (c >> 11 & 31)); };
  const uint16_t off = colour(arg(0x44)), on = colour(arg(0x48));
  uint32_t bits[32], u = arg(0xC), v = arg(0x10);
  for (uint32_t i = 0; i < 32; ++i) bits[i] = Rd(arg(8) + i * 4);
  const uint32_t ux = arg(0x14), vx = arg(0x18), uy = arg(0x1C), vy = arg(0x20), to = Rd(g_lib->screen) + 2 * (arg(0x50) * uint32_t(kW) + arg(0x4C));
  const int32_t w = int32_t(arg(0x54)), h = int32_t(arg(0x58));
  for (int32_t j = 0; j < h && !C.stop; ++j, u += uy, v += vy)
    for (int32_t i = 0; i < w; ++i) {
      const uint32_t a = u + uint32_t(i) * ux, b = v + uint32_t(i) * vx;
      C.Wr<uint16_t>(to + 2 * uint32_t(j * kW + i), bits[b >> 24 & 31] >> (a >> 24 & 31) & 1 ? on : off);
    }
}
void UseOurs() {
  static const uint8_t blit[] = {0x55, 0x8B, 0xEC, 0x83, 0xEC, 0x20, 0xA1}, backdrop[] = {0x55, 0x8B, 0xEC, 0x83, 0xEC, 0x30, 0xA1};
  for (const Library& l : kLibraries)
    if (g_exe == l.exe && !std::memcmp(&g_mem[l.blit], blit, 7) && Rd(l.blit + 7) == l.screen + 0x44 && !std::memcmp(&g_mem[l.backdrop], backdrop, 7) &&
        Rd(l.backdrop + 7) == l.screen)
      g_lib = &l, g_mem[l.blit] = g_mem[l.backdrop] = 0xF4;
}

void Host(x86::Cpu& c) {
  if (g_stop) { c.stop = true; return; }
  if (g_lib && (c.eip - 1 == g_lib->blit || c.eip - 1 == g_lib->backdrop)) {
    c.eip - 1 == g_lib->blit ? Blit() : Backdrop();
    c.eip = c.Pop();
    return;
  }
  const uint32_t n = c.eip - 1 - kCalls;
  if (n >= g_calls.size()) { c.Fault("call", c.eip); return; }
  const Call& k = g_calls[n];
  const uint32_t sp = c.r[x86::ESP];
  uint32_t a[12] = {};
  g_site = c.Rd<uint32_t>(sp);
  for (int i = 0; i < k.args && i < 12; ++i) a[i] = c.Rd<uint32_t>(sp + 4 + uint32_t(i) * 4);
  if (!k.known) { g_why = k.name + " is not here"; c.Fault("call", c.eip); return; }
  static Fn ticks = nullptr;
  if (!ticks && k.name == "GetTickCount") ticks = k.fn;
  if (k.fn != ticks) g_asked = false;
  c.r[x86::EAX] = k.fn ? k.fn(a) : 0;
  c.r[x86::ESP] = sp + 4 + uint32_t(k.args) * 4;
  c.eip = g_site;
}

uint32_t AddCall(const std::string& name, int ptc_bytes) {
  Call k{name, std::max(0, ptc_bytes) / 4, nullptr, ptc_bytes >= 0};
  for (const Api& a : kApi)
    if (name == a.name) k.args = a.args, k.fn = a.fn, k.known = true;
  g_calls.push_back(k);
  const uint32_t at = kCalls + uint32_t(g_calls.size()) - 1;
  g_mem[at] = 0xF4;
  return at;
}

bool LoadExe(const std::vector<uint8_t>& d, std::string* err) {
  auto u16 = [&](size_t o) { return o + 2 <= d.size() ? uint32_t(d[o] | d[o + 1] << 8) : 0u; };
  auto u32 = [&](size_t o) { return u16(o) | u16(o + 2) << 16; };
  const size_t pe = u32(60), opt = pe + 24;
  if (u16(0) != 0x5A4D || u32(pe) != 0x4550 || u16(pe + 4) != 0x14C || u32(opt + 28) != kImage || u32(opt + 56) > kHeap - kImage) {
    *err = "not the program expected";
    return false;
  }
  std::memcpy(&g_mem[kImage], d.data(), std::min<size_t>(d.size(), 0x1000));
  const size_t table = opt + u16(pe + 20);
  for (size_t i = 0; i < u16(pe + 6); ++i) {
    const size_t s = table + i * 40;
    const uint32_t va = u32(s + 12), raw = u32(s + 16), off = u32(s + 20);
    const uint32_t n = off < d.size() ? std::min<uint32_t>(raw, uint32_t(d.size()) - off) : 0;
    if (uint64_t(va) + n > kHeap - kImage) { *err = "a damaged program"; return false; }
    if (n) std::memcpy(&g_mem[kImage + va], &d[off], n);
  }
  for (uint32_t at = kImage + u32(opt + 104); at > kImage && Rd(at + 12); at += 20) {
    const uint32_t iat = kImage + Rd(at + 16), names = Rd(at) ? kImage + Rd(at) : iat;
    for (uint32_t i = 0; const uint32_t v = Rd(names + i * 4); ++i) {
      std::string name;
      int bytes = -1;
      if (v >> 31) {   // (ptc.dll: by number)
        for (const auto& p : kPtc)
          if (p.ordinal == int(v & 0xFFFF)) name = p.name, bytes = p.bytes;
      } else {
        name = Text(kImage + v + 2);
      }
      Wr(iat + i * 4, AddCall(name, bytes));
    }
  }
  C.eip = kImage + u32(opt + 16);
  return !C.stop;
}

}  // namespace

bool Load(Setup setup, std::string* err) {
  S = std::move(setup);
  g_mem.assign(kSize + 16, 0);
  C.mem = g_mem.data(), C.size = kSize, C.host = Host;
  const std::vector<uint8_t>* exe = nullptr;
  for (const unzip::Entry& e : S.files) {
    std::string n = Name(e.name);
    if (n.empty() || n.back() == '/') continue;
    if (const size_t s = n.find('/'); s != std::string::npos) n.erase(0, s + 1);   // (the zip's one folder)
    g_files[n] = &e.data;
    if (n.size() > 4 && n.compare(n.size() - 4, 4, ".exe") == 0) exe = &e.data, g_exe = n;
  }
  if (!exe) { *err = "no program in the zip"; return false; }
  if (!LoadExe(*exe, err)) return false;
  if (!S.pure) UseOurs();
  Wr(kTeb, ~0u), Wr(kTeb + 4, kStackTop), Wr(kTeb + 8, 0x100000), Wr(kTeb + 0x18, kTeb);
  C.fs = kTeb;
  C.r[x86::ESP] = kStackTop;
  C.Push(AddCall("ExitProcess", -1));   // (where its entry point returns to)
  g_now = S.tick0 ? S.tick0 : uint32_t(SDL_GetPerformanceCounter()) & 0x7FFFFFFF;
  g_due = Clock::now();
  return true;
}

bool Run(std::string* err) {
  C.Run();
  for (auto& [h, f] : g_open) Flush(*f);
  if (g_exited || g_stop) return true;
  char b[256];
  std::snprintf(b, sizeof b, "%s %08x at %08x %s (eax %x ecx %x edx %x ebx %x esp %x ebp %x esi %x edi %x)", C.fault ? C.fault : "stopped", C.fault_at,
                C.eip, g_why.c_str(), C.r[0], C.r[1], C.r[2], C.r[3], C.r[4], C.r[5], C.r[6], C.r[7]);
  *err = b;
  return false;
}
void Stop() { g_stop = true; }
uint64_t Instructions() { return C.count; }
std::vector<uint32_t> Callers() {
  std::vector<uint32_t> v{g_site};
  for (uint32_t f = C.r[x86::EBP]; f > 0x100000 && f < kStackTop && v.size() < 32;) {
    const uint32_t up = Peek32(f);
    v.push_back(Peek32(f + 4));
    if (up <= f) break;
    f = up;
  }
  return v;
}
uint32_t Peek32(uint32_t at) {
  uint32_t v = 0;
  if (at >= 0x10000 && at < kSize) std::memcpy(&v, &g_mem[at], 4);
  return v;
}

}  // namespace vm
