# basic_list.py - a BASIC game's listing, for disasm\ (our listings: not in git - a listing holds the whole game).
#
#   python -I tools/basic_list.py <file.prg>     Commodore BASIC V2 (VIC-20 / C64): the program at its load address
#   python -I tools/basic_list.py <file.z80>     ZX Spectrum BASIC: a 48K .z80 snapshot's program (version 1 or 2/3
#                                                header), with PPC (the line running) - the pad's screens go by it
# e.g. python -I tools/basic_list.py Vic/blitzkrieg-vic20.prg > disasm/blitzkrieg_vic20.bas
# Control codes as {hex}; Spectrum numbers' hidden five-byte forms left out.
import sys

CBM = ("END FOR NEXT DATA INPUT# INPUT DIM READ LET GOTO RUN IF RESTORE GOSUB RETURN REM STOP ON WAIT LOAD SAVE VERIFY "
       "DEF POKE PRINT# PRINT CONT LIST CLR CMD SYS OPEN CLOSE GET NEW TAB( TO FN SPC( THEN NOT STEP + - * / ^ AND OR "
       "> = < SGN INT ABS USR FRE POS SQR RND LOG EXP COS SIN TAN ATN PEEK LEN STR$ VAL ASC CHR$ LEFT$ RIGHT$ MID$ "
       "GO").split()
ZX = ("RND INKEY$ PI FN POINT SCREEN$ ATTR AT TAB VAL$ CODE VAL LEN SIN COS TAN ASN ACS ATN LN EXP INT SQR SGN ABS "
      "PEEK IN USR STR$ CHR$ NOT BIN OR AND <= >= <> LINE THEN TO STEP DEF_FN CAT FORMAT MOVE ERASE OPEN# CLOSE# MERGE "
      "VERIFY BEEP CIRCLE INK PAPER FLASH BRIGHT INVERSE OVER OUT LPRINT LLIST STOP READ DATA RESTORE NEW BORDER "
      "CONTINUE DIM REM FOR GO_TO GO_SUB INPUT LOAD LIST LET PAUSE NEXT POKE PRINT PLOT RUN SAVE RANDOMIZE IF CLS DRAW "
      "CLEAR RETURN COPY").split()


def cbm(d):
    base, d, p = d[0] | d[1] << 8, d[2:], 0
    while p + 4 <= len(d):
        nxt = d[p] | d[p + 1] << 8
        if nxt == 0: return
        q, s, quote = p + 4, '', False
        while q < len(d) and d[q]:
            c = d[q]
            if c == 0x22: quote = not quote
            if c >= 0x80 and not quote and c - 0x80 < len(CBM): s += CBM[c - 0x80]
            elif c == 0xFF and not quote: s += 'PI'
            elif 32 <= c < 127: s += chr(c)
            else: s += '{%02x}' % c
            q += 1
        print(d[p + 2] | d[p + 3] << 8, s)
        p = nxt - base


def z80_ram(d):
    """A 48K snapshot's RAM from $4000."""
    pc = d[6] | d[7] << 8
    def unpack(body, size):
        out, i = bytearray(), 0
        while i < len(body) and len(out) < size:
            if body[i] == 0xED and i + 1 < len(body) and body[i + 1] == 0xED:
                out += bytes([body[i + 3]]) * body[i + 2]; i += 4
            else:
                out.append(body[i]); i += 1
        return out
    if pc:   # version 1: one 48K block
        body = d[30:]
        return bytearray(body[:49152]) if not d[12] & 0x20 else unpack(body, 49152)
    p, ram = 32 + (d[30] | d[31] << 8), bytearray(49152)
    while p < len(d):   # version 2 / 3: 16K pages (48K: 8 = $4000, 4 = $8000, 5 = $C000)
        n, page = d[p] | d[p + 1] << 8, d[p + 2]
        block = d[p + 3:p + 3 + (16384 if n == 0xFFFF else n)]
        data = block if n == 0xFFFF else unpack(block, 16384)
        at = {8: 0, 4: 0x4000, 5: 0x8000}.get(page)
        if at is not None: ram[at:at + 16384] = data[:16384]
        p += 3 + (16384 if n == 0xFFFF else n)
    return ram


def zx(d):
    ram = z80_ram(d)
    pk = lambda a: ram[a - 0x4000]
    w = lambda a: pk(a) | pk(a + 1) << 8
    prog, vars_ = w(23635), w(23627)
    print(f'REM (snapshot: PROG ${prog:04X}, VARS ${vars_:04X}, PPC {w(23621)}, RAMTOP ${w(23730):04X})')
    p = prog
    while p < vars_:
        n, ln = pk(p) << 8 | pk(p + 1), w(p + 2)
        q, s, end = p + 4, '', p + 4 + ln
        while q < end:
            c = pk(q)
            if c == 0x0E: q += 6; continue
            if c >= 0xA5: s += ' ' + ZX[c - 0xA5] + ' '
            elif 32 <= c < 127: s += chr(c)
            elif c != 13: s += '{%02x}' % c
            q += 1
        print(n, s)
        p = end


if __name__ == '__main__':
    data = open(sys.argv[1], 'rb').read()
    (zx if sys.argv[1].lower().endswith('.z80') else cbm)(data)
