# iridis_extract.py - Iridis Alpha: the game off its original tape (Retro Gamer 12's coverdisc, Llamasoft's 1996
# emulator set: C64/iridisalpha-c64.tap) as one .prg - the uncracked game (owner 2026-12-14), no crack intro.
#
#   python tools/iridis_extract.py [C64/iridisalpha-c64.tap] [C64/iridisalpha-c64.prg]
#
# The tape: KERNAL LOAD of "IRIDIS", then a turbo loader (the colour bars) - about 3 minutes even with VICE's
# warp. It loads everything into RAM ($0810-$FFFF; the title code parked at $E7F0- under the KERNAL until the game
# moves it down), then runs its last block at $0810: SEI, NMI vector ($0318) = $4000 (MainControlLoop, mwenge's
# "execution starts here"), CIA2 timer A one-shot of 16 cycles with its NMI on, CLI, JMP * - the NMI starts the
# game. The 1995 crack we used before (mwenge's orig/iridisalpha.prg) keeps the same $0810 code after its intro.
#
# This script lets VICE do the loading (retro8 --game=iridis_alpha_c64 <the tap>, headless: deterministic; our bug
# fixes off, so the tape's own bytes are taken) and takes RAM at frame 10561: the load done (nothing but the I/O
# changes after 10560), $0810 not yet run (the NMI vector is still the KERNAL's $FE47; the game has set its own,
# $6B3E, by 10562). It checks that moment, then writes a .prg from $0801 to $FFFF: the game's memory as the tape
# left it (the I/O area's RAM - never loaded - as it stands). Our loaders put a .prg straight into RAM (VICE's
# autostart injects; c64lite's InjectProgram), so the parts under the ROMs and the I/O land where the tape put them.
# Only $0801-$080F is free before the loader's $0810, so:
#   $0801  BASIC: 10 SYS2061, $080D JMP $CF00  } over the tape's own bytes there, kept at $D000 / $D010 (RAM under
#   $CF00  copies the start code to $0340      } the I/O: the game never uses it)
#   $0340  SEI, $01 = $34 (all RAM), the kept bytes back to $0801 and $CF00, $01 = $37 (the KERNAL's NMI path, as
#          the loader left it), JMP $0810 - the tape's own last block starts the game, as from the tape.
# The result's game bytes equal the crack's unpacked game (mwenge's assembled ia-bench.prg but for variables and
# $BFFF, "The Byte that Broke" - the tape has the bug too; games8::BugFixes mends it as before).
import hashlib, os, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FRAME = 10561
START = 0x0340      # the start code's home (the tape buffer)
SAVE_AT = 0xD000    # the tape's bytes under the stub, kept here (RAM under the I/O: never loaded)
LOADER_END = bytes.fromhex('78a9408d1903a9008d1803a9108d04dda9008d05dda97f8d0ddda9818d0ddda9198d0edd584c3508')


def ram_at_load_end(tap):
    out = os.path.join(ROOT, 'logs', 'iridis_extract')
    os.makedirs(out, exist_ok=True)
    dump = os.path.join(out, 'ram.bin')
    if os.path.exists(dump): os.remove(dump)
    r = subprocess.run([os.path.join(ROOT, 'build', 'retro8.exe'), '--game=iridis_alpha_c64', '--headless',
                        f'--frames={FRAME + 2}', r'--userdata=logs\iridis_extract', '--set=bug_fixes=off',
                        f'--ramdump={FRAME}:{dump}', os.path.abspath(tap)],
                       cwd=ROOT, capture_output=True, text=True, timeout=900)
    if not os.path.exists(dump): sys.exit('no RAM dump:\n' + r.stderr[-1500:])
    return open(dump, 'rb').read()


MOVER_AT = 0xCF00     # the mover's home while it runs (put back before the game starts)


def start_code(n_low, n_mover):
    def restore(n, src, dst):
        return bytes([0xA2, n - 1,                               # LDX #n-1
                      0xBD, src & 0xFF, src >> 8,                # LDA src,X
                      0x9D, dst & 0xFF, dst >> 8,                # STA dst,X
                      0xCA, 0x10, 0xF7])                         # DEX; BPL
    return (bytes([0x78, 0xA9, 0x34, 0x85, 0x01])                # SEI; LDA #$34; STA $01
            + restore(n_low, SAVE_AT, 0x0801) + restore(n_mover, SAVE_AT + 0x10, MOVER_AT)
            + bytes([0xA9, 0x37, 0x85, 0x01, 0x4C, 0x10, 0x08]))  # LDA #$37; STA $01; JMP $0810


def main():
    tap = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, 'C64', 'iridisalpha-c64.tap')
    dst = sys.argv[2] if len(sys.argv) > 2 else os.path.join(ROOT, 'C64', 'iridisalpha-c64.prg')
    ram = ram_at_load_end(tap)
    if ram[0x810:0x810 + len(LOADER_END)] != LOADER_END: sys.exit('not the expected loader code at $0810')
    if ram[0x318:0x31A] != bytes([0x47, 0xFE]): sys.exit('the game had already started at frame %d' % FRAME)
    if ram[0xBFF9:0xC006] != bytes.fromhex('cef8bff00160bd07a9088df8bf'): sys.exit('$BFF9: not the tape\'s own bytes')

    basic = bytes([0x0B, 0x08, 0x0A, 0x00, 0x9E]) + b'2061' + bytes([0, 0, 0])
    low = basic + bytes([0x4C, MOVER_AT & 0xFF, MOVER_AT >> 8])          # $080D JMP $CF00
    assert len(low) == 0x0F                                               # $0801-$080F, clear of $0810
    sc_len = len(start_code(1, 1))
    code_at = MOVER_AT + 11
    mover = bytes([0xA2, sc_len - 1,                             # LDX #len-1
                   0xBD, code_at & 0xFF, code_at >> 8,           # LDA code,X
                   0x9D, START & 0xFF, START >> 8,               # STA $0340,X
                   0xCA, 0x10, 0xF7])                            # DEX; BPL
    mover += bytes([0x4C, START & 0xFF, START >> 8])             # JMP $0340 (11 + 3: the code follows at +14)
    code_at = MOVER_AT + len(mover)
    mover = mover[:2] + bytes([0xBD, code_at & 0xFF, code_at >> 8]) + mover[5:]
    at_mover = mover + start_code(len(low), len(mover) + sc_len)
    assert len(at_mover) == len(mover) + sc_len <= 0x80 and START + sc_len <= 0x3FC

    mem = bytearray(ram)
    mem[SAVE_AT:SAVE_AT + len(low)] = ram[0x801:0x801 + len(low)]
    mem[SAVE_AT + 0x10:SAVE_AT + 0x10 + len(at_mover)] = ram[MOVER_AT:MOVER_AT + len(at_mover)]
    mem[0x801:0x801 + len(low)] = low
    mem[MOVER_AT:MOVER_AT + len(at_mover)] = at_mover
    prg = bytes([0x01, 0x08]) + bytes(mem[0x801:0x10000])
    open(dst, 'wb').write(prg)
    print('stub: $0801-$080F + $CF00-$%04X (the tape\'s bytes there kept at $D000 / $D010)' % (MOVER_AT + len(at_mover) - 1))
    print(dst, len(prg), 'bytes, $0801-$FFFF, md5', hashlib.md5(prg).hexdigest())


main()
