// x86.h - a small 386 + x87 interpreter for the Pocket PC games' PC versions (Deflex, Hover Bovver 2: plain 32-bit
// Visual C++ 6 code, no MMX) on machines without an x86 of their own. Flat memory, no paging, no protection: what the
// two programs use, checked instruction by instruction against another emulator (tools/pocketpc/check_x86.py).
#pragma once
#include <cstdint>
#include <cstring>

namespace x86 {

enum Reg { EAX, ECX, EDX, EBX, ESP, EBP, ESI, EDI };

struct Cpu {
  uint32_t r[8] = {};
  uint32_t eip = 0;
  uint32_t cf = 0, of = 0;             // 0 / 1
  uint32_t zr = 1, sr = 0, pr = 1;     // ZF = zr is 0; SF = sr's top bit; PF = the parity of pr's low byte
  uint32_t df = 0;
  uint32_t fs = 0;                     // the FS segment's base (the thread's block)
  double st[8] = {};
  uint8_t used[8] = {};                // a register of the stack holds something
  uint32_t top = 0;
  uint16_t cw = 0x027F, sw = 0;        // (Windows starts a program at 53 bits: a double's own precision)

  uint8_t* mem = nullptr;              // guest address 0; size bytes (+ 16 spare)
  uint32_t size = 0;
  uint64_t count = 0;                  // instructions so far

  bool stop = false;                   // set by the host, or by a fault
  const char* fault = nullptr;         // what went wrong (fault_at: the address meant, eip: where)
  uint32_t fault_at = 0;
  // HLT: a call out to the host. eip is just past it; the host pops the return address and the arguments itself.
  void (*host)(Cpu&) = nullptr;

  uint32_t Flags() const;
  void SetFlags(uint32_t f);
  template <class T> T Rd(uint32_t a) {
    if (a - 0x10000u >= size - 0x10000u) { Fault("read", a); return 0; }
    T v;
    std::memcpy(&v, mem + a, sizeof v);
    return v;
  }
  template <class T> void Wr(uint32_t a, T v) {
    if (a - 0x10000u >= size - 0x10000u) { Fault("write", a); return; }
    std::memcpy(mem + a, &v, sizeof v);
  }
  void Fault(const char* what, uint32_t at) {
    if (!fault) fault = what, fault_at = at;
    stop = true;
  }
  void Push(uint32_t v) { r[ESP] -= 4; Wr<uint32_t>(r[ESP], v); }
  uint32_t Pop() { const uint32_t v = Rd<uint32_t>(r[ESP]); r[ESP] += 4; return v; }

  // Runs until stop, or for about n instructions.
  void Run(uint64_t n = ~0ull);
};

}  // namespace x86
