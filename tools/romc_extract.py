# romc_extract.py - Return of the Mutant Camels ("Mutant Camels 2"): the game off its Mastertronic tape as one .prg.
#
#   python tools/romc_extract.py [C64/romc-c64.tap] [C64/romc-c64.prg]
#
# The tape (C64/romc-c64.tap, Ric64's C64 Tape Archive; NOTES.md "Mutant Camels 2") boots a turbo loader that
# replaces the KERNAL LOAD (vector $0330 -> $0378); code in screen memory calls LOAD three times, then JMP $C000.
# What they load: $E000-$FEFF (RAM under the KERNAL; $FF00-$FFFF is never loaded) and $0801-$CFFF, in 256-byte
# blocks, with small blocks into the loader itself ($03xx: its protection) in between. About 5 minutes of tape.
#
# This script lets VICE do the loading (retro8 --game=romc_c64 <the tap>, headless: deterministic) and takes RAM at
# frame 18310: the load done (the last game byte, $CFFF, lands at ~18304), the game not yet started ($C000 sets the
# NMI vector $0318 = $C031 by 18312). It checks that moment, then writes the game's memory as it stands, unpacked:
# a .prg from $0801 to $FF00 + the start code's room. Both our loaders put a .prg straight into RAM - VICE's autostart
# by injection (mem_inject: RAM, whatever the CPU sees there), c64lite by InjectProgram - so the parts under the I/O
# ($D000-$DFFF: zeros, the tape never loads there) and the KERNAL ($E000-$FEFF) land where the tape put them. (Not for
# a real KERNAL LOAD, which would write the I/O registers: retro8's tape mode is off for this version.)
#   $0801  BASIC: 10 SYS2061                  } over the game's first SAVED bytes, which are kept at $FF00
#   $080D  copies the start code to $0340 (the tape buffer) and jumps there
#   $0340  SEI, $01 = $34 (all RAM), the saved bytes back from $FF00 to $0801, $01 = $37 as LOAD left it, $0800 = 0
#          as the boot left it, CLI as LOAD returns, JMP $C000 - the game starts as from the tape, at once.
import hashlib, os, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FRAME = 18310
START = 0x0340      # the start code's home (the tape buffer)
SAVE_AT = 0xFF00    # the game's bytes under the stub, kept here (never loaded by the tape)

def ram_at_load_end(tap):
    # (the version romc_c64's settings, with the tape given as the image in place of its .prg)
    out = os.path.join(ROOT, 'logs', 'romc_extract')
    os.makedirs(out, exist_ok=True)
    dump = os.path.join(out, 'ram.bin')
    if os.path.exists(dump): os.remove(dump)
    r = subprocess.run([os.path.join(ROOT, 'build', 'retro8.exe'), '--game=romc_c64', '--headless',
                        f'--frames={FRAME + 4}', r'--userdata=logs\romc_extract', f'--ramdump={FRAME}:{dump}',
                        os.path.abspath(tap)],
                       cwd=ROOT, capture_output=True, text=True, timeout=900)
    if not os.path.exists(dump): sys.exit('no RAM dump:\n' + r.stderr[-1500:])
    return open(dump, 'rb').read()

def start_code(saved_len):
    n = saved_len
    assert 0 < n <= 128
    return bytes([0x78,                                          # SEI
                  0xA9, 0x34, 0x85, 0x01,                        # LDA #$34; STA $01
                  0xA2, n - 1,                                   # LDX #n-1
                  0xBD, SAVE_AT & 0xFF, SAVE_AT >> 8,            # LDA $FF00,X
                  0x9D, 0x01, 0x08,                              # STA $0801,X
                  0xCA, 0x10, 0xF7,                              # DEX; BPL
                  0xA9, 0x37, 0x85, 0x01,                        # LDA #$37; STA $01
                  0xA9, 0x00, 0x8D, 0x00, 0x08,                  # LDA #0; STA $0800
                  0x58, 0x4C, 0x00, 0xC0])                       # CLI; JMP $C000

def main():
    tap = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, 'C64', 'romc-c64.tap')
    dst = sys.argv[2] if len(sys.argv) > 2 else os.path.join(ROOT, 'C64', 'romc-c64.prg')
    ram = ram_at_load_end(tap)
    # the moment: the boot's three LOADs + JMP $C000 in screen memory, the NMI vector not yet the game's
    if ram[0x400:0x40C] != bytes.fromhex('20d5ff20d5ff20d5ff4c00c0'): sys.exit('not the expected boot code at $0400')
    if ram[0x318:0x31A] == bytes([0x31, 0xC0]): sys.exit('the game had already started at frame %d' % FRAME)
    lo, hi = ram[0x801:0xD000], ram[0xE000:0xFF00]

    basic = bytes([0x0B, 0x08, 0x0A, 0x00, 0x9E]) + b'2061' + bytes([0, 0, 0])
    MOVER_LEN = 14
    code_at = 0x080D + MOVER_LEN
    sc_len = len(start_code(1))
    mover = bytes([0xA2, sc_len - 1,                             # LDX #len-1
                   0xBD, code_at & 0xFF, code_at >> 8,           # LDA code,X
                   0x9D, START & 0xFF, START >> 8,               # STA $0340,X
                   0xCA, 0x10, 0xF7,                             # DEX; BPL
                   0x4C, START & 0xFF, START >> 8])              # JMP $0340
    assert len(mover) == MOVER_LEN
    saved_len = len(basic) + len(mover) + sc_len
    stub = basic + mover + start_code(saved_len)
    assert len(stub) == saved_len

    mem = bytearray(0x10000)
    mem[0x801:0xD000] = lo
    mem[0xE000:0xFF00] = hi
    mem[SAVE_AT:SAVE_AT + saved_len] = lo[:saved_len]
    mem[0x801:0x801 + saved_len] = stub
    body = bytes(mem[0x801:SAVE_AT + saved_len])
    prg = bytes([0x01, 0x08]) + body
    open(dst, 'wb').write(prg)
    print('stub %d bytes (the game\'s $0801-$%04X kept at $%04X)' % (saved_len, 0x800 + saved_len, SAVE_AT))
    print(dst, len(prg), 'bytes, $0801-$%04X, md5' % (SAVE_AT + saved_len - 1), hashlib.md5(prg).hexdigest())
    print('image md5s: $0801-$CFFF', hashlib.md5(lo).hexdigest(), ' $E000-$FEFF', hashlib.md5(hi).hexdigest())

main()
