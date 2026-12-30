// x86.cpp - see x86.h.
#include "x86.h"

#include <cfenv>
#include <cmath>
#include <limits>
#include <type_traits>
#include <utility>

namespace x86 {
namespace {

inline uint32_t Parity(uint32_t v) {   // 1: even
  v &= 0xFF, v ^= v >> 4;
  return (0x9669u >> (v & 15)) & 1;
}

// An instruction's ModRM operand.
struct Rm {
  uint32_t reg = 0, rm = 0, ea = 0;
  bool is_reg = false;
};

struct Step {
  Cpu& c;
  const uint8_t* p;          // the next byte of code
  uint32_t seg = 0;          // FS: its base

  uint8_t F8() { return *p++; }
  uint16_t F16() { uint16_t v; std::memcpy(&v, p, 2); p += 2; return v; }
  uint32_t F32() { uint32_t v; std::memcpy(&v, p, 4); p += 4; return v; }
  template <class T> T Imm() {
    T v;
    std::memcpy(&v, p, sizeof v);
    p += sizeof v;
    return v;
  }

  Rm Mod() {
    const uint32_t b = F8(), mod = b >> 6;
    Rm m;
    m.reg = b >> 3 & 7, m.rm = b & 7;
    if (mod == 3) { m.is_reg = true; return m; }
    uint32_t a = 0;
    if (m.rm == 4) {
      const uint32_t s = F8(), base = s & 7, idx = s >> 3 & 7;
      if (base == 5 && mod == 0) a = F32();
      else a = c.r[base];
      if (idx != 4) a += c.r[idx] << (s >> 6);
    } else if (m.rm == 5 && mod == 0) {
      a = F32();
    } else {
      a = c.r[m.rm];
    }
    if (mod == 1) a += uint32_t(int32_t(int8_t(F8())));
    else if (mod == 2) a += F32();
    m.ea = a + seg;
    return m;
  }

  template <class T> T Reg(uint32_t n) {
    if constexpr (sizeof(T) == 1) return uint8_t(n < 4 ? c.r[n] : c.r[n - 4] >> 8);
    else return T(c.r[n]);
  }
  template <class T> void SetReg(uint32_t n, T v) {
    if constexpr (sizeof(T) == 4) c.r[n] = v;
    else if constexpr (sizeof(T) == 2) c.r[n] = (c.r[n] & 0xFFFF0000u) | v;
    else if (n < 4) c.r[n] = (c.r[n] & 0xFFFFFF00u) | v;
    else c.r[n - 4] = (c.r[n - 4] & 0xFFFF00FFu) | uint32_t(v) << 8;
  }
  template <class T> T Get(const Rm& m) { return m.is_reg ? Reg<T>(m.rm) : c.Rd<T>(m.ea); }
  template <class T> void Put(const Rm& m, T v) {
    if (m.is_reg) SetReg<T>(m.rm, v);
    else c.Wr<T>(m.ea, v);
  }

  template <class T> void Res(T v) {
    c.zr = v, c.pr = v;
    c.sr = uint32_t(int32_t(std::make_signed_t<T>(v)));
  }
  template <class T> T Add(T a, T b, uint32_t in = 0) {
    const uint64_t s = uint64_t(a) + b + in;
    const T v = T(s);
    c.cf = uint32_t(s >> (sizeof(T) * 8)) & 1;
    c.of = uint32_t(T((a ^ v) & (b ^ v)) >> (sizeof(T) * 8 - 1)) & 1;
    Res<T>(v);
    return v;
  }
  template <class T> T Sub(T a, T b, uint32_t in = 0) {
    const T v = T(a - b - in);
    c.cf = uint64_t(a) < uint64_t(b) + in;
    c.of = uint32_t(T((a ^ b) & (a ^ v)) >> (sizeof(T) * 8 - 1)) & 1;
    Res<T>(v);
    return v;
  }
  template <class T> T Logic(T v) {
    c.cf = c.of = 0;
    Res<T>(v);
    return v;
  }
  template <class T> T Alu(uint32_t op, T a, T b) {   // (CMP is 7: its result isn't kept)
    switch (op) {
      case 0: return Add<T>(a, b);
      case 1: return Logic<T>(a | b);
      case 2: return Add<T>(a, b, c.cf);
      case 3: return Sub<T>(a, b, c.cf);
      case 4: return Logic<T>(a & b);
      case 5: return Sub<T>(a, b);
      case 6: return Logic<T>(a ^ b);
      default: return Sub<T>(a, b);
    }
  }
  template <class T> T Inc(T a) {
    const T v = T(a + 1);
    c.of = v == T(T(1) << (sizeof(T) * 8 - 1));
    Res<T>(v);
    return v;
  }
  template <class T> T Dec(T a) {
    const T v = T(a - 1);
    c.of = a == T(T(1) << (sizeof(T) * 8 - 1));
    Res<T>(v);
    return v;
  }
  template <class T> T Shift(uint32_t op, T a, uint32_t n) {
    constexpr uint32_t kBits = sizeof(T) * 8;
    n &= 31;
    if (!n) return a;
    const uint32_t hi = kBits - 1;
    switch (op) {
      case 0: {   // ROL
        const uint32_t k = n % kBits;
        const T v = k ? T(a << k | a >> (kBits - k)) : a;
        c.cf = v & 1, c.of = (v >> hi & 1) ^ c.cf;
        return v;
      }
      case 1: {   // ROR
        const uint32_t k = n % kBits;
        const T v = k ? T(a >> k | a << (kBits - k)) : a;
        c.cf = v >> hi & 1, c.of = c.cf ^ (v >> (hi - 1) & 1);
        return v;
      }
      case 2: {   // RCL
        for (n %= kBits + 1; n; --n) {
          const uint32_t out = a >> hi & 1;
          a = T(a << 1 | c.cf), c.cf = out;
        }
        c.of = (a >> hi & 1) ^ c.cf;
        return a;
      }
      case 3: {   // RCR
        n %= kBits + 1;
        c.of = (a >> hi & 1) ^ c.cf;
        for (; n; --n) {
          const uint32_t out = a & 1;
          a = T(a >> 1 | T(c.cf) << hi), c.cf = out;
        }
        return a;
      }
      case 5: {   // SHR
        c.cf = uint32_t(uint64_t(a) >> (n - 1)) & 1, c.of = a >> hi & 1;
        const T v = T(uint64_t(a) >> n);
        Res<T>(v);
        return v;
      }
      case 7: {   // SAR
        const int64_t s = std::make_signed_t<T>(a);
        c.cf = uint32_t(s >> (n - 1)) & 1, c.of = 0;
        const T v = T(s >> n);
        Res<T>(v);
        return v;
      }
      default: {   // SHL
        const uint64_t s = uint64_t(a) << n;
        const T v = T(s);
        c.cf = uint32_t(s >> kBits) & 1, c.of = (v >> hi & 1) ^ c.cf;
        Res<T>(v);
        return v;
      }
    }
  }

  bool Cond(uint32_t cc) {
    bool v;
    switch (cc >> 1) {
      case 0: v = c.of; break;
      case 1: v = c.cf; break;
      case 2: v = c.zr == 0; break;
      case 3: v = c.cf || c.zr == 0; break;
      case 4: v = c.sr >> 31; break;
      case 5: v = Parity(c.pr); break;
      case 6: v = (c.sr >> 31) != c.of; break;
      default: v = c.zr == 0 || (c.sr >> 31) != c.of; break;
    }
    return v != bool(cc & 1);
  }

  // The string instructions. rep: 0 none, 1 REP / REPE, 2 REPNE.
  template <class T> void Str(uint32_t op, int rep) {
    const uint32_t d = c.df ? uint32_t(0u - sizeof(T)) : uint32_t(sizeof(T));
    uint32_t &si = c.r[ESI], &di = c.r[EDI], &cx = c.r[ECX];
    if (rep && !cx) return;
    if (rep && !c.df && op != 0xA6 && op != 0xAE && op != 0xAC) {   // a block at once
      const uint64_t n = uint64_t(cx) * sizeof(T);
      auto in = [&](uint32_t a) { return a >= 0x10000 && a + n <= c.size; };
      if (in(di) && (op == 0xAA || in(si))) {
        if (op == 0xAA && sizeof(T) == 1) {
          std::memset(c.mem + di, int(c.r[EAX] & 0xFF), size_t(n));
        } else if (op == 0xAA) {
          const T v = T(c.r[EAX]);
          for (uint64_t i = 0; i < n; i += sizeof(T)) std::memcpy(c.mem + di + i, &v, sizeof v);
        } else if (di + n <= si || si + n <= di) {
          std::memcpy(c.mem + di, c.mem + si, size_t(n));
        } else {   // (overlapping: one at a time, as the machine does)
          for (uint64_t i = 0; i < n; i += sizeof(T)) std::memmove(c.mem + di + i, c.mem + si + i, sizeof(T));
        }
        di += uint32_t(n), cx = 0;
        if (op == 0xA4) si += uint32_t(n);
        return;
      }
    }
    do {
      switch (op) {
        case 0xA4: c.Wr<T>(di, c.Rd<T>(si + seg)); si += d, di += d; break;
        case 0xAA: c.Wr<T>(di, T(c.r[EAX])); di += d; break;
        case 0xAC: SetReg<T>(0, c.Rd<T>(si + seg)); si += d; break;
        case 0xA6: Sub<T>(c.Rd<T>(si + seg), c.Rd<T>(di)); si += d, di += d; break;
        case 0xAE: Sub<T>(T(c.r[EAX]), c.Rd<T>(di)); di += d; break;
      }
      if (!rep) return;
      --cx;
      if ((op == 0xA6 || op == 0xAE) && (c.zr == 0) != (rep == 1)) return;
    } while (cx && !c.stop);
  }

  template <class T> void Group3(const Rm& m) {   // F6 / F7
    constexpr uint32_t kBits = sizeof(T) * 8;
    using S = std::make_signed_t<T>;
    const T v = Get<T>(m);
    auto wide = [&](uint64_t w) {   // AX, DX:AX, EDX:EAX
      if constexpr (sizeof(T) == 1) SetReg<uint16_t>(EAX, uint16_t(w));
      else SetReg<T>(EAX, T(w)), SetReg<T>(EDX, T(w >> kBits));
    };
    auto whole = [&]() -> uint64_t {
      if constexpr (sizeof(T) == 1) return c.r[EAX] & 0xFFFF;
      else return uint64_t(Reg<T>(EDX)) << kBits | Reg<T>(EAX);
    };
    auto quotient = [&](uint64_t q, uint64_t rem) {
      if constexpr (sizeof(T) == 1) SetReg<uint16_t>(EAX, uint16_t((q & 0xFF) | (rem & 0xFF) << 8));
      else SetReg<T>(EAX, T(q)), SetReg<T>(EDX, T(rem));
    };
    switch (m.reg) {
      case 0: case 1: Logic<T>(T(v & Imm<T>())); break;
      case 2: Put<T>(m, T(~v)); break;
      case 3: { const T w = Sub<T>(0, v); Put<T>(m, w); break; }
      case 4: {
        const uint64_t w = uint64_t(Reg<T>(EAX)) * v;
        wide(w);
        c.cf = c.of = (w >> kBits) != 0;
        break;
      }
      case 5: {
        const int64_t w = int64_t(S(Reg<T>(EAX))) * S(v);
        wide(uint64_t(w));
        c.cf = c.of = w != S(w);
        break;
      }
      case 6: {
        const uint64_t w = whole();
        if (!v || w / v > std::numeric_limits<T>::max()) { c.Fault("divide", v); break; }
        quotient(w / v, w % v);
        break;
      }
      default: {
        int64_t w;
        if constexpr (sizeof(T) == 1) w = int16_t(whole());
        else if constexpr (sizeof(T) == 2) w = int32_t(whole());
        else w = int64_t(whole());
        const int64_t s = S(v);
        if (!s || (s == -1 && w == std::numeric_limits<int64_t>::min())) { c.Fault("divide", v); break; }
        const int64_t q = w / s;
        if (q != S(q)) { c.Fault("divide", v); break; }
        quotient(uint64_t(q), uint64_t(w % s));
        break;
      }
    }
  }

  // ---- the x87: doubles (Windows runs it at 53 bits) ----
  double& St(uint32_t i) { return c.st[(c.top + i) & 7]; }
  void FPush(double v) { c.top = (c.top - 1) & 7, c.st[c.top] = v, c.used[c.top] = 1; }
  void FPop() { c.used[c.top] = 0, c.top = (c.top + 1) & 7; }
  double FArith(uint32_t op, double a, double b) {
    switch (op) {
      case 0: return a + b;
      case 1: return a * b;
      case 4: return a - b;
      case 5: return b - a;
      case 6: return a / b;
      default: return b / a;
    }
  }
  void FCmp(double a, double b) {
    c.sw &= uint16_t(~0x4500);
    if (std::isnan(a) || std::isnan(b)) c.sw |= 0x4500;
    else if (a < b) c.sw |= 0x0100;
    else if (a == b) c.sw |= 0x4000;
  }
  double Round(double v) {   // by the control word
    switch (c.cw >> 10 & 3) {
      case 0: return std::nearbyint(v);   // (the host's mode is never changed: to nearest, even)
      case 1: return std::floor(v);
      case 2: return std::ceil(v);
      default: return std::trunc(v);
    }
  }
  template <class T> T ToInt(double v) {
    v = Round(v);
    const double lim = std::ldexp(1.0, int(sizeof(T) * 8 - 1));
    if (!(v >= -lim && v < lim)) return std::numeric_limits<T>::min();
    return T(v);
  }
  double Rd80(uint32_t a) {
    const uint64_t m = c.Rd<uint64_t>(a);
    const uint16_t se = c.Rd<uint16_t>(a + 8);
    const int e = se & 0x7FFF;
    double v;
    if (e == 0x7FFF) v = (m << 1) ? std::numeric_limits<double>::quiet_NaN() : std::numeric_limits<double>::infinity();
    else v = std::ldexp(double(m), e - 16383 - 63);
    return se & 0x8000 ? -v : v;
  }
  void Wr80(uint32_t a, double v) {
    uint64_t b;
    std::memcpy(&b, &v, 8);
    const uint16_t sign = uint16_t(b >> 48 & 0x8000);
    const int e = int(b >> 52 & 0x7FF);
    uint64_t m = b & 0xFFFFFFFFFFFFFull;
    uint16_t x;
    if (e == 0x7FF) x = 0x7FFF, m = 1ull << 63 | m << 11;
    else if (e == 0 && m == 0) x = 0;
    else if (e == 0) {
      int k = 0;
      while (!(m >> 63)) m <<= 1, ++k;
      x = uint16_t(16383 - 1022 - 52 + 63 - k);
    } else {
      x = uint16_t(e - 1023 + 16383), m = 1ull << 63 | m << 11;
    }
    c.Wr<uint64_t>(a, m), c.Wr<uint16_t>(a + 8, uint16_t(sign | x));
  }
  uint16_t Status() const { return uint16_t((c.sw & ~0x3800) | c.top << 11); }
  void Env(uint32_t a, bool load) {   // FNSTENV / FLDENV, 32-bit
    if (load) {
      c.cw = c.Rd<uint16_t>(a), c.sw = c.Rd<uint16_t>(a + 4), c.top = c.sw >> 11 & 7;
      const uint16_t t = c.Rd<uint16_t>(a + 8);
      for (int i = 0; i < 8; ++i) c.used[i] = (t >> i * 2 & 3) != 3;
      return;
    }
    uint32_t t = 0;
    for (int i = 0; i < 8; ++i) t |= (c.used[i] ? (c.st[i] == 0 ? 1u : 0u) : 3u) << i * 2;
    c.Wr<uint32_t>(a, 0xFFFF0000u | c.cw), c.Wr<uint32_t>(a + 4, 0xFFFF0000u | Status());
    c.Wr<uint32_t>(a + 8, 0xFFFF0000u | t);
    for (int i = 12; i < 28; i += 4) c.Wr<uint32_t>(a + uint32_t(i), 0);
  }
  void Fault87(uint32_t op) { c.Fault("x87 instruction", op); }

  void Fpu(uint32_t op) {   // D8..DF
    const Rm m = Mod();
    if (!m.is_reg) {
      const uint32_t a = m.ea;
      switch (op) {
        case 0xD8: case 0xDC: case 0xDA: case 0xDE: {   // arithmetic with m32, m64, i32, i16
          double v;
          if (op == 0xD8) { const uint32_t b = c.Rd<uint32_t>(a); float f; std::memcpy(&f, &b, 4); v = f; }
          else if (op == 0xDC) { const uint64_t b = c.Rd<uint64_t>(a); std::memcpy(&v, &b, 8); }
          else if (op == 0xDA) v = int32_t(c.Rd<uint32_t>(a));
          else v = int16_t(c.Rd<uint16_t>(a));
          if (m.reg == 2 || m.reg == 3) {
            FCmp(St(0), v);
            if (m.reg == 3) FPop();
          } else {
            St(0) = FArith(m.reg, St(0), v);
          }
          return;
        }
        case 0xD9:
          switch (m.reg) {
            case 0: { const uint32_t b = c.Rd<uint32_t>(a); float f; std::memcpy(&f, &b, 4); FPush(f); return; }
            case 2: case 3: {
              const float f = float(St(0));
              uint32_t b;
              std::memcpy(&b, &f, 4);
              c.Wr<uint32_t>(a, b);
              if (m.reg == 3) FPop();
              return;
            }
            case 4: Env(a, true); return;
            case 5: c.cw = c.Rd<uint16_t>(a); return;
            case 6: Env(a, false); return;
            case 7: c.Wr<uint16_t>(a, c.cw); return;
          }
          break;
        case 0xDB:
          switch (m.reg) {
            case 0: FPush(int32_t(c.Rd<uint32_t>(a))); return;
            case 2: case 3: c.Wr<uint32_t>(a, uint32_t(ToInt<int32_t>(St(0)))); if (m.reg == 3) FPop(); return;
            case 5: FPush(Rd80(a)); return;
            case 7: Wr80(a, St(0)); FPop(); return;
          }
          break;
        case 0xDD:
          switch (m.reg) {
            case 0: { const uint64_t b = c.Rd<uint64_t>(a); double v; std::memcpy(&v, &b, 8); FPush(v); return; }
            case 2: case 3: {
              uint64_t b;
              std::memcpy(&b, &St(0), 8);
              c.Wr<uint64_t>(a, b);
              if (m.reg == 3) FPop();
              return;
            }
            case 4: Env(a, true); for (uint32_t i = 0; i < 8; ++i) St(i) = Rd80(a + 28 + i * 10); return;
            case 6:
              Env(a, false);
              for (uint32_t i = 0; i < 8; ++i) Wr80(a + 28 + i * 10, St(i));
              Init();
              return;
            case 7: c.Wr<uint16_t>(a, Status()); return;
          }
          break;
        case 0xDF:
          switch (m.reg) {
            case 0: FPush(int16_t(c.Rd<uint16_t>(a))); return;
            case 2: case 3: c.Wr<uint16_t>(a, uint16_t(ToInt<int16_t>(St(0)))); if (m.reg == 3) FPop(); return;
            case 5: FPush(double(int64_t(c.Rd<uint64_t>(a)))); return;
            case 7: c.Wr<uint64_t>(a, uint64_t(ToInt<int64_t>(St(0)))); FPop(); return;
          }
          break;
      }
      Fault87(op << 8 | m.reg << 3);
      return;
    }
    const uint32_t i = m.rm;
    switch (op) {
      case 0xD8:
        if (m.reg == 2 || m.reg == 3) {
          FCmp(St(0), St(i));
          if (m.reg == 3) FPop();
        } else {
          St(0) = FArith(m.reg, St(0), St(i));
        }
        return;
      case 0xDC: case 0xDE:
        if (m.reg == 2 || m.reg == 3) {
          if (op == 0xDE && m.reg == 3 && i == 1) { FCmp(St(0), St(1)); FPop(); FPop(); return; }   // FCOMPP
          break;
        }
        // (ST(i) is where it goes: SUB / SUBR and DIV / DIVR stand the other way round here)
        St(i) = FArith(m.reg < 4 ? m.reg : m.reg ^ 1, St(i), St(0));
        if (op == 0xDE) FPop();
        return;
      case 0xDA:
        if (m.reg == 5 && i == 1) { FCmp(St(0), St(1)); FPop(); FPop(); return; }   // FUCOMPP
        break;
      case 0xDB:
        if (m.reg == 4 && i == 2) { c.sw &= 0x7F00; return; }   // FNCLEX
        if (m.reg == 4 && i == 3) { Init(); return; }
        if (m.reg == 4 && i < 5) return;                        // (the 287's)
        break;
      case 0xDD:
        switch (m.reg) {
          case 0: c.used[(c.top + i) & 7] = 0; return;
          case 2: case 3: St(i) = St(0); c.used[(c.top + i) & 7] = 1; if (m.reg == 3) FPop(); return;
          case 4: case 5: FCmp(St(0), St(i)); if (m.reg == 5) FPop(); return;
        }
        break;
      case 0xDF:
        if (m.reg == 4 && i == 0) { SetReg<uint16_t>(EAX, Status()); return; }
        break;
      case 0xD9:
        if (m.reg == 0) { FPush(St(i)); return; }
        if (m.reg == 1) {
          std::swap(St(0), St(i));
          std::swap(c.used[c.top], c.used[(c.top + i) & 7]);
          return;
        }
        if (m.reg == 2 && i == 0) return;   // FNOP
        if (Fpu9(m.reg << 3 | i)) return;
        break;
    }
    Fault87(op << 8 | 0xC0 | m.reg << 3 | i);
  }
  void Init() {
    c.cw = 0x037F, c.sw = 0, c.top = 0;
    std::memset(c.used, 0, sizeof c.used);
  }
  void Remainder(bool nearest) {
    const double a = St(0), b = St(1);
    c.sw &= uint16_t(~0x4700);
    int q = 0;
    double v;
    if (nearest) {
      v = std::remquo(a, b, &q);
    } else {   // (truncated: remquo's quotient put back)
      v = std::fmod(a, b);
      std::remquo(std::fabs(a), std::fabs(b), &q);
      if (std::fabs(v) * 2 > std::fabs(b) || (std::fabs(v) * 2 == std::fabs(b) && !(q & 1))) --q;
    }
    q = std::abs(q);
    if (q & 1) c.sw |= 0x0200;
    if (q & 2) c.sw |= 0x4000;
    if (q & 4) c.sw |= 0x0100;
    St(0) = v;
  }
  bool Fpu9(uint32_t f) {   // D9 E0..FF
    constexpr double kPi = 3.14159265358979323846;
    switch (f) {
      case 0x20: St(0) = -St(0); return true;
      case 0x21: St(0) = std::fabs(St(0)); return true;
      case 0x24: FCmp(St(0), 0.0); return true;
      case 0x25: {   // FXAM
        const double v = St(0);
        c.sw &= uint16_t(~0x4700);
        if (std::signbit(v)) c.sw |= 0x0200;
        if (!c.used[c.top]) c.sw |= 0x4100;
        else if (std::isnan(v)) c.sw |= 0x0100;
        else if (std::isinf(v)) c.sw |= 0x0500;
        else if (v == 0) c.sw |= 0x4000;
        else c.sw |= 0x0400;   // (a double's denormal is an ordinary number in 80 bits)
        return true;
      }
      case 0x28: FPush(1.0); return true;
      case 0x29: FPush(3.32192809488736234787); return true;
      case 0x2A: FPush(1.44269504088896340736); return true;
      case 0x2B: FPush(kPi); return true;
      case 0x2C: FPush(0.30102999566398119521); return true;
      case 0x2D: FPush(0.69314718055994530942); return true;
      case 0x2E: FPush(0.0); return true;
      case 0x30: St(0) = std::expm1(St(0) * 0.69314718055994530942); return true;
      case 0x31: St(1) *= std::log2(St(0)); FPop(); return true;
      case 0x32: St(0) = std::tan(St(0)); FPush(1.0); c.sw &= uint16_t(~0x0400); return true;
      case 0x33: St(1) = std::atan2(St(1), St(0)); FPop(); return true;
      case 0x34: {   // FXTRACT
        int e = 0;
        const double v = St(0), k = std::frexp(v, &e);
        if (v == 0) { St(0) = -std::numeric_limits<double>::infinity(); FPush(v); return true; }
        St(0) = e - 1;
        FPush(k * 2);
        return true;
      }
      case 0x35: Remainder(true); return true;
      case 0x36: c.top = (c.top - 1) & 7; return true;
      case 0x37: c.top = (c.top + 1) & 7; return true;
      case 0x38: Remainder(false); return true;
      case 0x39: St(1) *= std::log1p(St(0)) * 1.44269504088896340736; FPop(); return true;
      case 0x3A: St(0) = std::sqrt(St(0)); return true;
      case 0x3B: { const double v = St(0); St(0) = std::sin(v); FPush(std::cos(v)); c.sw &= uint16_t(~0x0400); return true; }
      case 0x3C: St(0) = Round(St(0)); return true;
      case 0x3D: {
        const double s = std::trunc(St(1));
        St(0) = std::ldexp(St(0), s > 4000 ? 4000 : s < -4000 ? -4000 : int(s));
        return true;
      }
      case 0x3E: St(0) = std::sin(St(0)); c.sw &= uint16_t(~0x0400); return true;
      case 0x3F: St(0) = std::cos(St(0)); c.sw &= uint16_t(~0x0400); return true;
    }
    return false;
  }

  // The instructions that come in 16 and 32 bits (T); op: the opcode. False: not one of them.
  template <class T> bool Sized(uint32_t op) {
    if (op < 0x40) {
      const uint32_t f = op >> 3;
      switch (op & 7) {
        case 1: {
          const Rm m = Mod();
          const T v = Alu<T>(f, Get<T>(m), Reg<T>(m.reg));
          if (f != 7) Put<T>(m, v);
          return true;
        }
        case 3: {
          const Rm m = Mod();
          const T v = Alu<T>(f, Reg<T>(m.reg), Get<T>(m));
          if (f != 7) SetReg<T>(m.reg, v);
          return true;
        }
        case 5: {
          const T v = Alu<T>(f, Reg<T>(EAX), Imm<T>());
          if (f != 7) SetReg<T>(EAX, v);
          return true;
        }
      }
      return false;
    }
    if (op < 0x48) { SetReg<T>(op & 7, Inc<T>(Reg<T>(op & 7))); return true; }
    if (op < 0x50) { SetReg<T>(op & 7, Dec<T>(Reg<T>(op & 7))); return true; }
    if (op >= 0x91 && op < 0x98) {
      const T v = Reg<T>(EAX);
      SetReg<T>(EAX, Reg<T>(op & 7)), SetReg<T>(op & 7, v);
      return true;
    }
    if (op >= 0xB8 && op < 0xC0) { SetReg<T>(op & 7, Imm<T>()); return true; }
    switch (op) {
      case 0x69: case 0x6B: {
        const Rm m = Mod();
        const int64_t a = std::make_signed_t<T>(Get<T>(m));
        const int64_t b = op == 0x69 ? int64_t(std::make_signed_t<T>(Imm<T>())) : int64_t(int8_t(F8()));
        IMul<T>(m.reg, a * b);
        return true;
      }
      case 0x81: case 0x83: {
        const Rm m = Mod();
        const T a = Get<T>(m), b = op == 0x81 ? Imm<T>() : T(int8_t(F8()));
        const T v = Alu<T>(m.reg, a, b);
        if (m.reg != 7) Put<T>(m, v);
        return true;
      }
      case 0x85: { const Rm m = Mod(); Logic<T>(T(Get<T>(m) & Reg<T>(m.reg))); return true; }
      case 0x87: { const Rm m = Mod(); const T v = Get<T>(m); Put<T>(m, Reg<T>(m.reg)); SetReg<T>(m.reg, v); return true; }
      case 0x89: { const Rm m = Mod(); Put<T>(m, Reg<T>(m.reg)); return true; }
      case 0x8B: { const Rm m = Mod(); SetReg<T>(m.reg, Get<T>(m)); return true; }
      case 0x8D: { const uint32_t s = seg; seg = 0; const Rm m = Mod(); seg = s; SetReg<T>(m.reg, T(m.ea)); return true; }
      case 0x98:
        if constexpr (sizeof(T) == 4) c.r[EAX] = uint32_t(int32_t(int16_t(c.r[EAX])));
        else SetReg<uint16_t>(EAX, uint16_t(int16_t(int8_t(c.r[EAX]))));
        return true;
      case 0x99: SetReg<T>(EDX, std::make_signed_t<T>(Reg<T>(EAX)) < 0 ? T(~T(0)) : T(0)); return true;
      case 0xA1: SetReg<T>(EAX, c.Rd<T>(F32() + seg)); return true;
      case 0xA3: c.Wr<T>(F32() + seg, Reg<T>(EAX)); return true;
      case 0xA9: Logic<T>(T(Reg<T>(EAX) & Imm<T>())); return true;
      case 0xC1: { const Rm m = Mod(); const T a = Get<T>(m); Put<T>(m, Shift<T>(m.reg, a, F8())); return true; }
      case 0xD1: { const Rm m = Mod(); Put<T>(m, Shift<T>(m.reg, Get<T>(m), 1)); return true; }
      case 0xD3: { const Rm m = Mod(); Put<T>(m, Shift<T>(m.reg, Get<T>(m), c.r[ECX] & 0xFF)); return true; }
      case 0xC7: { const Rm m = Mod(); Put<T>(m, Imm<T>()); return true; }
      case 0xF7: Group3<T>(Mod()); return true;
    }
    return false;
  }
  template <class T> void IMul(uint32_t reg, int64_t w) {
    const T v = T(w);
    c.cf = c.of = w != std::make_signed_t<T>(v);
    SetReg<T>(reg, v);
  }

  template <class T> bool Sized0F(uint32_t op) {
    switch (op) {
      case 0xAF: {
        const Rm m = Mod();
        using S = std::make_signed_t<T>;
        IMul<T>(m.reg, int64_t(S(Reg<T>(m.reg))) * S(Get<T>(m)));
        return true;
      }
      case 0xB6: { const Rm m = Mod(); SetReg<T>(m.reg, Get<uint8_t>(m)); return true; }
      case 0xBE: { const Rm m = Mod(); SetReg<T>(m.reg, T(int8_t(Get<uint8_t>(m)))); return true; }
      case 0xB7: { const Rm m = Mod(); SetReg<T>(m.reg, T(Get<uint16_t>(m))); return true; }
      case 0xBF: { const Rm m = Mod(); SetReg<T>(m.reg, T(int16_t(Get<uint16_t>(m)))); return true; }
      case 0xA4: case 0xA5: case 0xAC: case 0xAD: {   // SHLD / SHRD
        const Rm m = Mod();
        const uint32_t n = (op & 1 ? c.r[ECX] : F8()) & 31;
        if (!n) return true;
        const T a = Get<T>(m), b = Reg<T>(m.reg);
        constexpr uint32_t kBits = sizeof(T) * 8;
        if (n >= kBits) return false;
        const T v = op < 0xA8 ? T(a << n | b >> (kBits - n)) : T(a >> n | b << (kBits - n));
        c.cf = (op < 0xA8 ? a >> (kBits - n) : a >> (n - 1)) & 1;
        c.of = uint32_t(T(a ^ v) >> (kBits - 1)) & 1;
        Res<T>(v);
        Put<T>(m, v);
        return true;
      }
    }
    return false;
  }
};

}  // namespace

uint32_t Cpu::Flags() const {
  return 0x202 | cf | Parity(pr) << 2 | uint32_t(zr == 0) << 6 | (sr >> 31) << 7 | df << 10 | of << 11;
}
void Cpu::SetFlags(uint32_t f) {
  cf = f & 1, of = f >> 11 & 1, df = f >> 10 & 1;
  zr = !(f >> 6 & 1), sr = (f >> 7 & 1) << 31, pr = f >> 2 & 1 ? 0 : 1;
}

void Cpu::Run(uint64_t n) {
  Step s{*this, mem + eip};
  auto jump = [&](uint32_t to) {
    if (to - 0x10000u >= size - 0x10000u) { Fault("jump", to); return; }
    s.p = mem + to;
  };
  auto here = [&] { return uint32_t(s.p - mem); };
  while (!stop && n--) {
    const uint32_t start = here();
    ++count;
    s.seg = 0;
    bool wide = true;   // 32-bit operands
    int rep = 0;
    uint32_t op = s.F8();
    for (;; op = s.F8()) {
      if (op == 0x66) wide = false;
      else if (op == 0x64) s.seg = fs;
      else if (op == 0xF3) rep = 1;
      else if (op == 0xF2) rep = 2;
      else if (op != 0x2E && op != 0x36 && op != 0x3E && op != 0x26 && op != 0xF0 && op != 0x9B) break;
    }
    switch (op) {
      // ---- the commonest first in the compiler's eyes: a plain switch does it all ----
      case 0x50: case 0x51: case 0x52: case 0x53: case 0x55: case 0x56: case 0x57: case 0x54:
        if (!wide) { r[ESP] -= 2; Wr<uint16_t>(r[ESP], uint16_t(op == 0x54 ? r[ESP] + 2 : r[op & 7])); }
        else Push(r[op & 7]);
        break;
      case 0x58: case 0x59: case 0x5A: case 0x5B: case 0x5C: case 0x5D: case 0x5E: case 0x5F:
        if (!wide) { const uint16_t v = Rd<uint16_t>(r[ESP]); r[ESP] += 2; s.SetReg<uint16_t>(op & 7, v); }
        else r[op & 7] = Pop();
        break;
      case 0x60: { const uint32_t sp = r[ESP]; for (int i = 0; i < 8; ++i) Push(i == ESP ? sp : r[i]); break; }
      case 0x61: for (int i = 7; i >= 0; --i) { const uint32_t v = Pop(); if (i != ESP) r[i] = v; } break;
      case 0x68: Push(s.F32()); break;
      case 0x6A: Push(uint32_t(int32_t(int8_t(s.F8())))); break;
      case 0x70: case 0x71: case 0x72: case 0x73: case 0x74: case 0x75: case 0x76: case 0x77:
      case 0x78: case 0x79: case 0x7A: case 0x7B: case 0x7C: case 0x7D: case 0x7E: case 0x7F: {
        const int32_t d = int8_t(s.F8());
        if (s.Cond(op & 15)) jump(here() + uint32_t(d));
        break;
      }
      case 0x80: case 0x82: {
        const Rm m = s.Mod();
        const uint8_t a = s.Get<uint8_t>(m), v = s.Alu<uint8_t>(m.reg, a, s.F8());
        if (m.reg != 7) s.Put<uint8_t>(m, v);
        break;
      }
      case 0x84: { const Rm m = s.Mod(); s.Logic<uint8_t>(s.Get<uint8_t>(m) & s.Reg<uint8_t>(m.reg)); break; }
      case 0x86: {
        const Rm m = s.Mod();
        const uint8_t v = s.Get<uint8_t>(m);
        s.Put<uint8_t>(m, s.Reg<uint8_t>(m.reg)), s.SetReg<uint8_t>(m.reg, v);
        break;
      }
      case 0x88: { const Rm m = s.Mod(); s.Put<uint8_t>(m, s.Reg<uint8_t>(m.reg)); break; }
      case 0x8A: { const Rm m = s.Mod(); s.SetReg<uint8_t>(m.reg, s.Get<uint8_t>(m)); break; }
      case 0x8F: { const uint32_t v = Pop(); s.Put<uint32_t>(s.Mod(), v); break; }
      case 0x90: break;
      case 0x9C: Push(Flags()); break;
      case 0x9D: SetFlags(Pop()); break;
      case 0x9E: {   // SAHF (the overflow flag stays)
        const uint32_t o = of, d = df;
        SetFlags(r[EAX] >> 8 & 0xFF);
        of = o, df = d;
        break;
      }
      case 0x9F: s.SetReg<uint8_t>(4, uint8_t(Flags())); break;
      case 0xA0: s.SetReg<uint8_t>(0, Rd<uint8_t>(s.F32() + s.seg)); break;
      case 0xA2: { const uint32_t a = s.F32(); Wr<uint8_t>(a + s.seg, uint8_t(r[EAX])); break; }
      case 0xA4: case 0xA6: case 0xAA: case 0xAC: case 0xAE: s.Str<uint8_t>(op, rep); break;
      case 0xA5: case 0xA7: case 0xAB: case 0xAD: case 0xAF:
        if (wide) s.Str<uint32_t>(op - 1, rep);
        else s.Str<uint16_t>(op - 1, rep);
        break;
      case 0xA8: s.Logic<uint8_t>(uint8_t(r[EAX]) & s.F8()); break;
      case 0xB0: case 0xB1: case 0xB2: case 0xB3: case 0xB4: case 0xB5: case 0xB6: case 0xB7:
        s.SetReg<uint8_t>(op & 7, s.F8());
        break;
      case 0xC0: { const Rm m = s.Mod(); const uint8_t a = s.Get<uint8_t>(m); s.Put<uint8_t>(m, s.Shift<uint8_t>(m.reg, a, s.F8())); break; }
      case 0xD0: { const Rm m = s.Mod(); s.Put<uint8_t>(m, s.Shift<uint8_t>(m.reg, s.Get<uint8_t>(m), 1)); break; }
      case 0xD2: { const Rm m = s.Mod(); s.Put<uint8_t>(m, s.Shift<uint8_t>(m.reg, s.Get<uint8_t>(m), r[ECX] & 0xFF)); break; }
      case 0xC2: { const uint32_t k = s.F16(); const uint32_t to = Pop(); r[ESP] += k; jump(to); break; }
      case 0xC3: jump(Pop()); break;
      case 0xC6: { const Rm m = s.Mod(); s.Put<uint8_t>(m, s.F8()); break; }
      case 0xC9: r[ESP] = r[EBP]; r[EBP] = Pop(); break;
      case 0xD7: s.SetReg<uint8_t>(0, Rd<uint8_t>(r[EBX] + (r[EAX] & 0xFF) + s.seg)); break;
      case 0xD8: case 0xD9: case 0xDA: case 0xDB: case 0xDC: case 0xDD: case 0xDE: case 0xDF: s.Fpu(op); break;
      case 0xE0: case 0xE1: case 0xE2: {
        const int32_t d = int8_t(s.F8());
        --r[ECX];
        if (r[ECX] && (op == 0xE2 || (zr == 0) == (op == 0xE1))) jump(here() + uint32_t(d));
        break;
      }
      case 0xE3: { const int32_t d = int8_t(s.F8()); if (!r[ECX]) jump(here() + uint32_t(d)); break; }
      case 0xE8: { const uint32_t d = s.F32(); Push(here()); jump(here() + d); break; }
      case 0xE9: { const uint32_t d = s.F32(); jump(here() + d); break; }
      case 0xEB: { const int32_t d = int8_t(s.F8()); jump(here() + uint32_t(d)); break; }
      case 0xF4:
        eip = here();
        if (!host) { Fault("halt", start); break; }
        host(*this);
        if (!stop) jump(eip);
        else if (!fault) return;
        break;
      case 0xF5: cf ^= 1; break;
      case 0xF6: s.Group3<uint8_t>(s.Mod()); break;
      case 0xF8: cf = 0; break;
      case 0xF9: cf = 1; break;
      case 0xFC: df = 0; break;
      case 0xFD: df = 1; break;
      case 0xFE: {
        const Rm m = s.Mod();
        if (m.reg > 1) { Fault("instruction", op); break; }
        const uint8_t v = s.Get<uint8_t>(m);
        s.Put<uint8_t>(m, m.reg ? s.Dec<uint8_t>(v) : s.Inc<uint8_t>(v));
        break;
      }
      case 0xFF: {
        const Rm m = s.Mod();
        if (m.reg < 2) {
          if (wide) { const uint32_t v = s.Get<uint32_t>(m); s.Put<uint32_t>(m, m.reg ? s.Dec<uint32_t>(v) : s.Inc<uint32_t>(v)); }
          else { const uint16_t v = s.Get<uint16_t>(m); s.Put<uint16_t>(m, m.reg ? s.Dec<uint16_t>(v) : s.Inc<uint16_t>(v)); }
          break;
        }
        const uint32_t v = s.Get<uint32_t>(m);
        if (m.reg == 2) Push(here()), jump(v);
        else if (m.reg == 4) jump(v);
        else if (m.reg == 6) Push(v);
        else Fault("instruction", op);
        break;
      }
      case 0x0F: {
        op = s.F8();
        if (op >= 0x80 && op < 0x90) {
          const uint32_t d = s.F32();
          if (s.Cond(op & 15)) jump(here() + d);
        } else if (op >= 0x90 && op < 0xA0) {
          s.Put<uint8_t>(s.Mod(), s.Cond(op & 15));
        } else if (!(wide ? s.Sized0F<uint32_t>(op) : s.Sized0F<uint16_t>(op))) {
          Fault("instruction", 0x0F00 | op);
        }
        break;
      }
      case 0x00: case 0x08: case 0x10: case 0x18: case 0x20: case 0x28: case 0x30: case 0x38: {
        const Rm m = s.Mod();
        const uint8_t v = s.Alu<uint8_t>(op >> 3, s.Get<uint8_t>(m), s.Reg<uint8_t>(m.reg));
        if (op != 0x38) s.Put<uint8_t>(m, v);
        break;
      }
      case 0x02: case 0x0A: case 0x12: case 0x1A: case 0x22: case 0x2A: case 0x32: case 0x3A: {
        const Rm m = s.Mod();
        const uint8_t v = s.Alu<uint8_t>(op >> 3, s.Reg<uint8_t>(m.reg), s.Get<uint8_t>(m));
        if (op != 0x3A) s.SetReg<uint8_t>(m.reg, v);
        break;
      }
      case 0x04: case 0x0C: case 0x14: case 0x1C: case 0x24: case 0x2C: case 0x34: case 0x3C: {
        const uint8_t v = s.Alu<uint8_t>(op >> 3, uint8_t(r[EAX]), s.F8());
        if (op != 0x3C) s.SetReg<uint8_t>(0, v);
        break;
      }
      default:
        if (!(wide ? s.Sized<uint32_t>(op) : s.Sized<uint16_t>(op))) Fault("instruction", op);
    }
    if (fault) { eip = start; return; }
  }
  eip = here();
}

}  // namespace x86
