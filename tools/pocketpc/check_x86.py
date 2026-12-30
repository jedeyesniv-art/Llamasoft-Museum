"""Checks src/pocketpc/x86.cpp instruction by instruction: every distinct instruction in the two games' code is run on
random registers and memory by ours and by Unicorn (QEMU's x86), and what they leave is compared.
usage: python -I tools/pocketpc/check_x86.py EXE [EXE ...] [--trials=4]      (needs: pip install unicorn capstone; clang++)
"""
import ctypes, os, random, struct, subprocess, sys, tempfile
import capstone, unicorn
from unicorn import x86_const as U

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
CLANG = r'C:\Program Files\Microsoft Visual Studio\18\Community\VC\Tools\Llvm\x64\bin\clang++.exe'
SIZE = 0x1000000          # the test machine: 16 MB
LO, HI = 0x600000, 0xE00000   # where registers that point, point
GLUE = r'''
#include "x86.h"
struct S { uint32_t r[8], eip, flags; double st[8]; uint8_t used[8]; uint32_t top, cw, sw, fault; };
extern "C" __declspec(dllexport) void go(S* s, uint8_t* mem, uint32_t size) {
  x86::Cpu c;
  c.mem = mem, c.size = size;
  for (int i = 0; i < 8; ++i) c.r[i] = s->r[i], c.st[i] = s->st[i], c.used[i] = s->used[i];
  c.eip = s->eip, c.SetFlags(s->flags), c.top = s->top, c.cw = uint16_t(s->cw), c.sw = uint16_t(s->sw);
  c.Run(1);
  for (int i = 0; i < 8; ++i) s->r[i] = c.r[i], s->st[i] = c.st[i], s->used[i] = c.used[i];
  s->eip = c.eip, s->flags = c.Flags(), s->top = c.top, s->cw = c.cw, s->sw = c.sw;
  s->fault = !c.fault ? 0 : c.fault[0] == 'i' || c.fault[0] == 'x' ? 2 : 1;   // (2: an instruction it hasn't got)
}
'''


class S(ctypes.Structure):
    _fields_ = [('r', ctypes.c_uint32 * 8), ('eip', ctypes.c_uint32), ('flags', ctypes.c_uint32), ('st', ctypes.c_double * 8),
                ('used', ctypes.c_uint8 * 8), ('top', ctypes.c_uint32), ('cw', ctypes.c_uint32), ('sw', ctypes.c_uint32), ('fault', ctypes.c_uint32)]


GPR = [U.UC_X86_REG_EAX, U.UC_X86_REG_ECX, U.UC_X86_REG_EDX, U.UC_X86_REG_EBX, U.UC_X86_REG_ESP, U.UC_X86_REG_EBP, U.UC_X86_REG_ESI, U.UC_X86_REG_EDI]
FPR = [getattr(U, 'UC_X86_REG_FP%d' % i) for i in range(8)]
CF, PF, ZF, SF, DF, OF = 1, 4, 0x40, 0x80, 0x400, 0x800
ALL = CF | PF | ZF | SF | DF | OF
# flags an instruction leaves undefined (not compared)
UNDEF = {'mul': SF | ZF | PF, 'imul': SF | ZF | PF, 'div': ALL & ~DF, 'idiv': ALL & ~DF, 'shl': OF, 'shr': OF, 'sar': OF, 'rol': OF, 'ror': OF,
         'rcl': OF, 'rcr': OF, 'shld': OF, 'shrd': OF, 'sal': OF}
ROUGH = {'fsin', 'fcos', 'fsincos', 'fptan', 'fpatan', 'fyl2x', 'fyl2xp1', 'f2xm1', 'fldpi', 'fldl2e', 'fldl2t', 'fldlg2', 'fldln2',
         'fprem', 'fprem1', 'fscale'}
SKIP = {'hlt', 'int', 'int3', 'into', 'in', 'out', 'insb', 'insd', 'insw', 'outsb', 'outsd', 'outsw', 'iretd', 'iret', 'cli', 'sti', 'retf', 'retfq', 'ljmp', 'lcall',
        'les', 'lds', 'lss', 'bound', 'arpl', 'daa', 'das', 'aaa', 'aas', 'aam', 'aad', 'salc', 'enter', 'wait', 'cpuid', 'rdtsc', 'int1', 'syscall', 'sysenter', 'ud2'}


def f80(v):   # a double as Unicorn's (mantissa, exponent and sign)
    b = struct.unpack('<Q', struct.pack('<d', v))[0]
    s, e, m = b >> 63 << 15, b >> 52 & 0x7FF, b & (1 << 52) - 1
    if e == 0 and m == 0:
        return (0, s)
    return (1 << 63 | m << 11, s | (0x7FFF if e == 0x7FF else e - 1023 + 16383))


def dbl(t):
    m, se = t
    e = se & 0x7FFF
    if e == 0x7FFF:
        v = float('nan') if m << 1 & (1 << 64) - 1 else float('inf')
    else:
        try:
            v = float(m) * 2.0 ** (e - 16383 - 63) if e > 16383 - 1000 else 0.0
        except OverflowError:
            v = float('inf')
    return -v if se >> 15 else v


def same(a, b, rough):
    if a != a or b != b:
        return a != a and b != b
    if a == b:
        return True
    return abs(a - b) <= max(abs(a), abs(b)) * (1e-13 if rough else 0) or (rough and abs(a - b) < 1e-13)


def text(exe):
    d = open(exe, 'rb').read()
    pe = struct.unpack_from('<I', d, 60)[0]
    so = pe + 24 + struct.unpack_from('<H', d, pe + 20)[0]
    size, va, raw, off = struct.unpack_from('<4I', d, so + 8)
    return d[off:off + size]


def main():
    exes = [a for a in sys.argv[1:] if not a.startswith('--')]
    trials = next((int(a[9:]) for a in sys.argv if a.startswith('--trials=')), 4)
    tmp = tempfile.mkdtemp()
    open(os.path.join(tmp, 'glue.cpp'), 'w').write(GLUE)
    src = os.path.join(ROOT, 'src', 'pocketpc')
    subprocess.run([CLANG, '-shared', '-O2', '-std=c++20', '-Wall', '-Wextra', '-D_CRT_SECURE_NO_WARNINGS', '-I' + src, os.path.join(tmp, 'glue.cpp'),
                    os.path.join(src, 'x86.cpp'), '-o', os.path.join(tmp, 'x86.dll')], check=True)
    lib = ctypes.CDLL(os.path.join(tmp, 'x86.dll'))
    md = capstone.Cs(capstone.CS_ARCH_X86, capstone.CS_MODE_32)
    md.skipdata = True
    forms = {}
    for exe in exes:
        for i in md.disasm(text(exe), 0x401000):
            if i.id and i.mnemonic.split()[-1] not in SKIP and i.bytes[0] not in (0x8E, 0x8C, 0x06, 0x07, 0x0E, 0x16, 0x17, 0x1E, 0x1F):
                forms[bytes(i.bytes)] = i.mnemonic + ' ' + i.op_str
    print(len(forms), 'distinct instructions')
    rnd = random.Random(1)
    base = bytes(rnd.getrandbits(8) for _ in range(4096))
    ours = (ctypes.c_uint8 * (SIZE + 16))()
    uc = unicorn.Uc(unicorn.UC_ARCH_X86, unicorn.UC_MODE_32)
    uc.mem_map(0, SIZE)
    noise = (base * (SIZE // 4096 + 1))[:SIZE]
    ctypes.memmove(ours, noise, SIZE)
    uc.mem_write(0, noise)
    writes = []
    uc.hook_add(unicorn.UC_HOOK_MEM_WRITE, lambda u, t, a, n, v, d: writes.append((a, n)))
    CODE = 0x500000
    done = skipped = 0
    bad, unknown = {}, {}

    def number():
        k = rnd.random()
        if k < .55: return rnd.randrange(LO, HI)
        if k < .75: return rnd.randrange(0, 64)
        if k < .85: return -rnd.randrange(1, 300) & 0xFFFFFFFF
        return rnd.choice((0, 1, 0x7FFFFFFF, 0x80000000, 0xFFFFFFFF, 0x8000, 0x7FFF, 0xFF, 0x80, rnd.getrandbits(32)))

    def real():
        k = rnd.random()
        if k < .4: return rnd.uniform(-10, 10)
        if k < .6: return float(rnd.randrange(-100, 100))
        if k < .8: return rnd.uniform(-1, 1) * 10.0 ** rnd.randrange(-20, 20)
        return rnd.choice((0.0, -0.0, 1.0, -1.0, 0.5, 2.5, -2.5, 1e300, float('inf'), 65536.5))

    for code, name in forms.items():
        first = name.split()[0]
        mn = name.split()[1] if first in ('rep', 'repe', 'repne', 'repz', 'repnz', 'lock') else first
        pad = code + b'\x90' * (16 - len(code))
        ctypes.memmove(ctypes.addressof(ours) + CODE, pad, 16)
        uc.mem_write(CODE, pad)
        uc.ctl_remove_cache(CODE, CODE + 16)
        for _ in range(trials):
            s = S()
            regs = [number() for _ in range(8)]
            regs[4] = rnd.randrange(LO, HI) & ~3
            if rnd.random() < .7: regs[5] = rnd.randrange(LO, HI) & ~3
            if first != mn: regs[1] = rnd.randrange(0, 40)
            if mn == 'idiv' or mn == 'div':
                if rnd.random() < .8: regs[2] = 0 if regs[0] < 1 << 31 else 0xFFFFFFFF
            flags = 0x202 | rnd.getrandbits(12) & (CF | PF | ZF | SF | OF) | (DF if rnd.random() < .1 else 0)
            fpu = 0xD8 <= code[0] <= 0xDF
            st = [real() for _ in range(8)]
            # (the games change the rounding around a conversion to a whole number alone)
            cw = 0x027F | ((rnd.randrange(4) << 10) if mn in ('fist', 'fistp', 'frndint') else 0)
            for k, v in enumerate(regs):
                s.r[k] = v
                uc.reg_write(GPR[k], v)
            s.eip, s.flags = CODE, flags
            uc.reg_write(U.UC_X86_REG_EFLAGS, flags)
            if fpu:
                if mn in ('fprem', 'fprem1', 'fscale', 'fyl2x', 'f2xm1', 'fsin', 'fcos', 'fptan', 'fpatan', 'fsincos'):
                    st = [rnd.uniform(-1, 1) if mn == 'f2xm1' else abs(rnd.uniform(.01, 50)) if mn == 'fyl2x' else rnd.uniform(-50, 50) for _ in range(8)]
                for k in range(8):   # five on the stack: ST(0) = register 3
                    s.st[k], s.used[k] = st[k], k >= 3
                    uc.reg_write(FPR[k], f80(st[k]))
                s.top, s.cw, s.sw = 3, cw, 0
                uc.reg_write(U.UC_X86_REG_FPCW, cw)
                uc.reg_write(U.UC_X86_REG_FPSW, 3 << 11)
                uc.reg_write(U.UC_X86_REG_FPTAG, 0x003F)
            writes.clear()
            failed = None
            try:
                uc.emu_start(CODE, CODE + len(code)) if first != mn else uc.emu_start(CODE, 0xFFFFFFF0, count=1)
            except unicorn.UcError as e:
                failed = e
            before = bytes(ours[CODE:CODE + 16])
            lib.go(ctypes.byref(s), ours, SIZE)
            touched = [(a, n) for a, n in writes if a + n <= SIZE]
            what = []
            if s.fault == 2:
                unknown[name] = code.hex()
            elif s.fault or failed:
                skipped += 1   # (an address outside, a division: no machine to compare with)
            else:
                done += 1
                for k in range(8):
                    if uc.reg_read(GPR[k]) != s.r[k]: what.append('r%d %x %x' % (k, uc.reg_read(GPR[k]), s.r[k]))
                if uc.reg_read(U.UC_X86_REG_EIP) != s.eip: what.append('eip %x %x' % (uc.reg_read(U.UC_X86_REG_EIP), s.eip))
                mask = ALL & ~UNDEF.get(mn, 0)
                n = code[-1] if code[0] in (0xC0, 0xC1) else regs[1] if code[0] in (0xD2, 0xD3) else 1
                if mn in ('shl', 'shr', 'sar', 'sal', 'rol', 'ror', 'rcl', 'rcr') and n & 31 == 1: mask |= OF
                if mn in ('shl', 'shr', 'sar', 'sal') and n & 31 >= 32: mask &= ~CF
                diff = (uc.reg_read(U.UC_X86_REG_EFLAGS) ^ s.flags) & mask
                if diff: what.append('flags %x (n %d)' % (diff, n))
                if fpu:
                    sw = uc.reg_read(U.UC_X86_REG_FPSW)
                    if (sw >> 11 & 7) != s.top: what.append('top')
                    if mn in ('fcom', 'fcomp', 'fcompp', 'fucom', 'fucomp', 'fucompp', 'ftst', 'fxam', 'ficom', 'ficomp', 'fprem1', 'fprem') and (sw ^ s.sw) & 0x4500:
                        what.append('C bits %x %x' % (sw & 0x4500, s.sw & 0x4500))
                    for k in range(8):
                        if s.used[k] and not same(dbl(uc.reg_read(FPR[k])), s.st[k], mn in ROUGH):
                            what.append('st[%d] %r %r (%r)' % (k, dbl(uc.reg_read(FPR[k])), s.st[k], st[k]))
                for a, n in touched:
                    x, y = bytes(uc.mem_read(a, n)), bytes(ours[a:a + n])
                    if x != y and not (mn in ('fnstenv', 'fnsave')): what.append('mem %x %s %s' % (a, x.hex(), y.hex()))
            if what: bad.setdefault(name, what)
            for a, n in touched:   # as it was, both
                old = noise[a:a + n] if not CODE <= a < CODE + 16 else pad[a - CODE:a - CODE + n]
                uc.mem_write(a, old)
                ctypes.memmove(ctypes.addressof(ours) + a, old, len(old))
            if len(touched) > 1 and len(touched) >= 40 or s.fault or failed:   # (something else may have been written)
                ctypes.memmove(ours, noise, SIZE) if s.fault == 1 and mn.startswith(('movs', 'stos')) else None
                ctypes.memmove(ctypes.addressof(ours) + CODE, pad, 16)
    print('%d runs compared, %d without an answer to compare' % (done, skipped))
    print('NOT IN OURS (%d):' % len(unknown), *('%s  [%s]' % (k, v) for k, v in list(unknown.items())[:60]), sep='\n  ')
    print('DIFFERENT (%d):' % len(bad), *('%s: %s' % (k, '; '.join(v[:3])) for k, v in list(bad.items())[:60]), sep='\n  ')
    sys.exit(bool(bad))


main()
