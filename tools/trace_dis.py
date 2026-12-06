"""A listing of a game's 6502 code from a RAM dump, guided by a run's PC profile (retro8 --ramdump + --pcprof):
addresses the CPU ran are code for certain; from them every branch / JSR / JMP target is followed (recursive descent) to
code the run never reached. The rest is data (.BYTE rows, 8 a line, text shown alongside). Labels: s_XXXX (JSR
targets), j_XXXX (other jumps / branches); hit counts (CPU cycles in the run) on the right of executed lines.

python -I tools/trace_dis.py <ram.bin> <prof.csv> <from hex> <to hex> <out.asm> [extra entry hex ...]"""
import os
import sys

T = '''00 BRK imp|01 ORA izx|05 ORA zp|06 ASL zp|08 PHP imp|09 ORA imm|0A ASL acc|0D ORA abs|0E ASL abs|10 BPL rel|11 ORA izy|15 ORA zpx|16 ASL zpx|18 CLC imp|19 ORA aby|1D ORA abx|1E ASL abx|20 JSR abs|21 AND izx|24 BIT zp|25 AND zp|26 ROL zp|28 PLP imp|29 AND imm|2A ROL acc|2C BIT abs|2D AND abs|2E ROL abs|30 BMI rel|31 AND izy|35 AND zpx|36 ROL zpx|38 SEC imp|39 AND aby|3D AND abx|3E ROL abx|40 RTI imp|41 EOR izx|45 EOR zp|46 LSR zp|48 PHA imp|49 EOR imm|4A LSR acc|4C JMP abs|4D EOR abs|4E LSR abs|50 BVC rel|51 EOR izy|55 EOR zpx|56 LSR zpx|58 CLI imp|59 EOR aby|5D EOR abx|5E LSR abx|60 RTS imp|61 ADC izx|65 ADC zp|66 ROR zp|68 PLA imp|69 ADC imm|6A ROR acc|6C JMP ind|6D ADC abs|6E ROR abs|70 BVS rel|71 ADC izy|75 ADC zpx|76 ROR zpx|78 SEI imp|79 ADC aby|7D ADC abx|7E ROR abx|81 STA izx|84 STY zp|85 STA zp|86 STX zp|88 DEY imp|8A TXA imp|8C STY abs|8D STA abs|8E STX abs|90 BCC rel|91 STA izy|94 STY zpx|95 STA zpx|96 STX zpy|98 TYA imp|99 STA aby|9A TXS imp|9D STA abx|A0 LDY imm|A1 LDA izx|A2 LDX imm|A4 LDY zp|A5 LDA zp|A6 LDX zp|A8 TAY imp|A9 LDA imm|AA TAX imp|AC LDY abs|AD LDA abs|AE LDX abs|B0 BCS rel|B1 LDA izy|B4 LDY zpx|B5 LDA zpx|B6 LDX zpy|B8 CLV imp|B9 LDA aby|BA TSX imp|BC LDY abx|BD LDA abx|BE LDX aby|C0 CPY imm|C1 CMP izx|C4 CPY zp|C5 CMP zp|C6 DEC zp|C8 INY imp|C9 CMP imm|CA DEX imp|CC CPY abs|CD CMP abs|CE DEC abs|D0 BNE rel|D1 CMP izy|D5 CMP zpx|D6 DEC zpx|D8 CLD imp|D9 CMP aby|DD CMP abx|DE DEC abx|E0 CPX imm|E1 SBC izx|E4 CPX zp|E5 SBC zp|E6 INC zp|E8 INX imp|E9 SBC imm|EA NOP imp|EC CPX abs|ED SBC abs|EE INC abs|F0 BEQ rel|F1 SBC izy|F5 SBC zpx|F6 INC zpx|F8 SED imp|F9 SBC aby|FD SBC abx|FE INC abx'''
OPS = {int(o, 16): (n, m) for o, n, m in (e.split() for e in T.split('|'))}
LEN = {'imp': 1, 'acc': 1, 'imm': 2, 'zp': 2, 'zpx': 2, 'zpy': 2, 'izx': 2, 'izy': 2, 'rel': 2,
       'abs': 3, 'abx': 3, 'aby': 3, 'ind': 3}
# hardware names (VIC-20) for the listing
HW = {0x9000: 'VIC_HORIZ', 0x9001: 'VIC_VERT', 0x9002: 'VIC_COLS', 0x9003: 'VIC_ROWS', 0x9004: 'VIC_RASTER',
      0x9005: 'VIC_MEMPTR', 0x900A: 'VIC_VOICE1', 0x900B: 'VIC_VOICE2', 0x900C: 'VIC_VOICE3',
      0x900D: 'VIC_NOISE', 0x900E: 'VIC_VOLUME', 0x900F: 'VIC_COLOUR', 0x9111: 'VIA1_PA', 0x9113: 'VIA1_DDRA',
      0x9120: 'VIA2_PB', 0x9122: 'VIA2_DDRB', 0x911F: 'VIA1_PA2'}
# (C64: no overlap with the VIC-20's)
for _i in range(8):
    HW[0xD000 + 2 * _i] = 'SP%dX' % _i
    HW[0xD001 + 2 * _i] = 'SP%dY' % _i
    HW[0xD027 + _i] = 'SP%dCOL' % _i
HW.update({0xD010: 'SPXMSB', 0xD011: 'VIC_CR1', 0xD012: 'VIC_RASTER64', 0xD015: 'SPENA', 0xD016: 'VIC_CR2',
           0xD017: 'SPYEXP', 0xD018: 'VIC_MEM', 0xD019: 'VIC_IRQ', 0xD01A: 'VIC_IRQEN', 0xD01B: 'SPPRIO',
           0xD01C: 'SPMC', 0xD01D: 'SPXEXP', 0xD01E: 'SPSPCOL', 0xD01F: 'SPBGCOL', 0xD020: 'BORDER', 0xD021: 'BGCOL0',
           0xD022: 'BGCOL1', 0xD023: 'BGCOL2', 0xD025: 'SPMC0', 0xD026: 'SPMC1', 0xD418: 'SID_VOLUME',
           0xDC00: 'CIA1_PRA', 0xDC01: 'CIA1_PRB', 0xDC0D: 'CIA1_ICR', 0xDD00: 'CIA2_PRA'})
for _v in range(3):
    for _k, _n in enumerate(('FREQLO', 'FREQHI', 'PWLO', 'PWHI', 'CTRL', 'AD', 'SR')):
        HW[0xD400 + 7 * _v + _k] = 'SID_V%d_%s' % (_v + 1, _n)

ram = open(sys.argv[1], 'rb').read()
prof = {}
for line in open(sys.argv[2]).read().split()[1:]:
    pc, _, cyc = line.split(',')
    prof[int(pc, 16)] = prof.get(int(pc, 16), 0) + int(cyc)
lo, hi = int(sys.argv[3], 16), int(sys.argv[4], 16)
out = sys.argv[5]
extra = [int(x, 16) for x in sys.argv[6:]]

def decode(a):
    op = ram[a]
    if op not in OPS: return None
    n, m = OPS[op]
    ln = LEN[m]
    b = ram[(a + 1) & 0xFFFF] if ln > 1 else 0
    w = b | ram[(a + 2) & 0xFFFF] << 8 if ln > 2 else b
    return n, m, ln, b, w

code = {}        # addr -> length (instruction starts)
labels = {}      # addr -> name
todo = [a for a in prof if lo <= a <= hi] + [a for a in extra]
while todo:
    a = todo.pop()
    while lo <= a <= hi and a not in code:
        d = decode(a)
        if not d: break
        n, m, ln, b, w = d
        if any(a < c < a + ln for c in code): break   # (overlaps a known instruction: stop)
        code[a] = ln
        if m == 'rel':
            t = (a + 2 + (b - 256 if b > 127 else b)) & 0xFFFF
            labels.setdefault(t, 'j_%04X' % t); todo.append(t)
        elif n in ('JSR', 'JMP') and m == 'abs':
            labels[w] = ('s_%04X' if n == 'JSR' else 'j_%04X') % w if w not in labels or n == 'JSR' else labels[w]
            todo.append(w)
        if n in ('RTS', 'RTI', 'BRK') or (n == 'JMP'): break
        a += ln

def argtext(n, m, a, b, w):
    def name(x, digits):
        if x in labels: return labels[x]
        if x in HW: return HW[x]
        return ('$%02X' if digits == 2 else '$%04X') % x
    if m == 'rel': return name((a + 2 + (b - 256 if b > 127 else b)) & 0xFFFF, 4)
    return {'imp': '', 'acc': 'A', 'imm': '#$%02X' % b, 'zp': '$%02X' % b, 'zpx': '$%02X,X' % b, 'zpy': '$%02X,Y' % b,
            'izx': '($%02X,X)' % b, 'izy': '($%02X),Y' % b, 'abs': name(w, 4), 'abx': name(w, 4) + ',X',
            'aby': name(w, 4) + ',Y', 'ind': '(%s)' % name(w, 4)}[m]

def petscii(c):
    c &= 0x7F
    if 0x01 <= c <= 0x1A: return chr(c + 0x40)      # screen codes A..Z
    if 0x20 <= c <= 0x3F: return chr(c)
    if 0x41 <= c <= 0x5A: return chr(c)
    return '.'

lines = ['; ' + os.path.basename(out) + ' - our disassembly from a RAM dump in play and a PC profile (tools/trace_dis.py).',
         '; ran = CPU cycles at that address in the profiled run; no count = reached only by following branches.', '']
a = lo
total = sum(prof.values()) or 1
while a <= hi:
    if a in labels: lines.append('%s:' % labels[a])
    if a in code:
        n, m, ln, b, w = decode(a)
        raw = ' '.join('%02X' % ram[a + i] for i in range(ln))
        txt = '%s %s' % (n, argtext(n, m, a, b, w))
        hit = prof.get(a)
        lines.append('    %04X  %-9s %-22s%s' % (a, raw, txt, '; ran %d' % hit if hit else ''))
        a += ln
    else:
        start = a
        bs = []
        while a <= hi and a not in code and len(bs) < 8 and (a == start or a not in labels):
            bs.append(ram[a]); a += 1
        lines.append('    %04X  .BYTE %-40s ; %s' % (start, ','.join('$%02X' % x for x in bs), ''.join(petscii(x) for x in bs)))
open(out, 'w').write('\n'.join(lines) + '\n')
ran = sum(1 for x in code if x in prof)
print('instructions: %d (%d ran), labels %d -> %s' % (len(code), ran, len(labels), out))
