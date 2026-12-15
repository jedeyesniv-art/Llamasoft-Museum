# blitzkrieg_extract.py - Blitzkrieg (VIC-20, 1982; the tape says "BLITZKREIG"): the game off its tape as one .prg.
#
#   python -I tools/blitzkrieg_extract.py [Vic/blitzkrieg-vic20.tap] [Vic/blitzkrieg-vic20.prg]
#
# The tape (NOTES.md "Blitzkrieg") is a plain ROM-loader tape, recorded twice, three files:
#   BLITZKREIG    $1001-$115D  BASIC: the loader. POKE56,28:CLR (BASIC's top down to $1C00, over the characters),
#                              its title ("BY LLAMASOFT SOFTWARE ... JEFF MINTER 1982"), POKE36869,255 (the characters
#                              from $1C00), LOAD"",1,1 the next file, then LOAD / RUN typed into the keyboard buffer.
#                              (Also: POKE788,194 and POKE37150,2 - the STOP and RESTORE keys off.)
#   BLITZKREIG 2  $1C00-$1DFE  the characters (the headers' end addresses are one past the last byte)
#   B 3           $1001-$19CB  BASIC: the game
# The emulated version plays the tape itself (VICE runs the loader). Our VIC-20 (vic20lite) puts one program in RAM and
# types RUN, so this writes one: the game's BASIC with a line 0 doing what the loader did - POKE56,28, BASIC's end of
# program (45 / 46, as LOAD would have left it) and CLR, PRINTCHR$(8) - its lines relinked, then the characters at
# $1C00 (the gap zeros). The STOP / RESTORE pokes are left out (the menu is ours).
import hashlib, os, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def pulses(d):
    ver, i, out = d[12], 20, []
    while i < len(d):
        v = d[i]; i += 1
        if v == 0:
            if ver >= 1: v = (d[i] | d[i + 1] << 8 | d[i + 2] << 16) // 8; i += 3
            else: v = 256
        out.append(v)
    return out


def blocks(tap):
    """The tape's blocks with good checksums: (sync byte, body)."""
    d = open(tap, 'rb').read()
    if d[:12] != b'C64-TAPE-RAW' or d[13] != 1: sys.exit('not a VIC-20 TAP')
    # VIC-20 ROM loader at this tape's speed: short ~45, medium ~61, long ~82 (TAP units)
    c = ''.join('S' if v < 53 else 'M' if v < 72 else 'L' if v < 120 else 'X' for v in pulses(d))
    out, i = [], 0
    while (i := c.find('LM', i)) >= 0:
        data, j = [], i
        while c[j:j + 2] == 'LM':
            j += 2
            bits = []
            for _ in range(9):
                pr = c[j:j + 2]
                if pr not in ('SM', 'MS'): break
                bits.append(pr == 'MS'); j += 2
            if len(bits) < 9 or (sum(bits[:8]) + bits[8]) % 2 != 1: break   # (odd parity)
            data.append(sum(b << n for n, b in enumerate(bits[:8])))
        i = max(j, i + 2)
        if len(data) < 11: continue
        body, x = bytes(data[9:-1]), 0
        for v in body: x ^= v
        if x == data[-1]: out.append((data[0], body))
    return out


def files(tap):
    """name -> (start, data), each file's header then its data block (either copy, both checked equal)."""
    bl, got = blocks(tap), {}
    for k, (sync, body) in enumerate(bl):
        if len(body) != 192 or body[0] != 1: continue
        start, end = body[1] | body[2] << 8, body[3] | body[4] << 8
        name = body[5:21].decode('latin1').rstrip()
        for sync2, data in bl[k + 1:]:
            if len(data) == end - start:
                if name in got and got[name][1] != data: sys.exit(f'{name}: the copies differ')
                got[name] = (start, data)
                break
    return got


def line0(vartab):
    t = (b'\x97' + b'56,28:' + b'\x97' + b'45,%d:' % (vartab & 0xFF) + b'\x97' + b'46,%d:' % (vartab >> 8)
         + b'\x9c:' + b'\x99\xc7(8)')
    return t


def relink(lines, base):
    """[(number, text)] -> BASIC bytes from `base` (link pointers rebuilt), and the end of the program."""
    out, at = bytearray(), base
    for n, text in lines:
        nxt = at + 4 + len(text) + 1
        out += bytes([nxt & 0xFF, nxt >> 8, n & 0xFF, n >> 8]) + text + b'\0'
        at = nxt
    out += b'\0\0'
    return bytes(out), at + 2


def parse(data, base):
    lines, p = [], 0
    while True:
        nxt = data[p] | data[p + 1] << 8
        if nxt == 0: return lines
        q = data.index(0, p + 4)
        lines.append((data[p + 2] | data[p + 3] << 8, data[p + 4:q]))
        p = nxt - base


def main():
    tap = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, 'Vic', 'blitzkrieg-vic20.tap')
    dst = sys.argv[2] if len(sys.argv) > 2 else os.path.join(ROOT, 'Vic', 'blitzkrieg-vic20.prg')
    f = files(tap)
    for need in ('BLITZKREIG', 'BLITZKREIG 2', 'B 3'):
        if need not in f: sys.exit(f'{need}: no good copy on the tape')
    (gs, game), (cs, chars) = f['B 3'], f['BLITZKREIG 2']
    if gs != 0x1001 or cs != 0x1C00 or len(chars) != 511: sys.exit('not the tape expected')
    lines = parse(game, 0x1001)
    # (line 0 holds the end's own digits: settle it)
    vartab = 0x1001
    for _ in range(4):
        prog, end = relink([(0, line0(vartab))] + lines, 0x1001)
        vartab = end
    prog, end = relink([(0, line0(vartab))] + lines, 0x1001)
    assert end == vartab and end <= 0x1C00, hex(end)
    img = bytearray(0x1E00 - 0x1001)
    img[:len(prog)] = prog
    img[0x1C00 - 0x1001:0x1C00 - 0x1001 + len(chars)] = chars
    out = bytes([0x01, 0x10]) + bytes(img)
    open(dst, 'wb').write(out)
    print(f'{dst}: {len(out)} bytes, the game {len(game)} bytes ({len(lines)} lines) + line 0, BASIC to ${end:04X}, '
          f'characters at $1C00; md5 {hashlib.md5(out).hexdigest()}')


if __name__ == '__main__':
    main()
