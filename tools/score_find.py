"""Where an 8-bit game keeps its score: random play in retro8 (headless, busy_replay.py's input), the machine's memory
dumped every so often, and the runs of digits in it that climb. Digits = one byte each, in the encodings the games use
(screen codes $30 / $B0 / $10 / $00..., blanks round them, or packed BCD). For the table in src/scores8.cpp.
Usage: python -I tools/score_find.py <version id> [<version id> ...] [--frames=9000] [--every=150] [--seed=3] [--out=logs\\scorefind]
       [--bcd=1] [--press=500:b:10,...] (retro8's --press)
Prints each candidate: its address, digits, encoding, and the values over the run (a fall back to 0 = a new game)."""
import os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
opts = {'bcd': '0', 'limit': '20', 'press': '', 'frames': '6000', 'every': '100', 'seed': '3', 'out': os.path.join('logs', 'scorefind')}
games = []
for a in sys.argv[1:]:
    if a.startswith('--'):
        k, v = a[2:].split('=', 1)
        opts[k] = v
    else:
        games.append(a)
frames, every = int(opts['frames']), int(opts['every'])
out = os.path.join(ROOT, opts['out'])
os.makedirs(out, exist_ok=True)
replay = os.path.join(out, 'busy_%s.csv' % opts['seed'])
subprocess.run([sys.executable, '-I', os.path.join(ROOT, 'tools', 'busy_replay.py'), replay, '200', str(frames), opts['seed']], check=True)
BASES = [0x30, 0xB0, 0x10, 0x90, 0x00, 0x80]


def run(game):
    at = list(range(every, frames, every))
    files = [os.path.join(out, '%s_%d.bin' % (game, f)) for f in at]
    for f in files:
        if os.path.exists(f):
            os.remove(f)
    cmd = [os.path.join(ROOT, 'build', 'retro8.exe'), '--game=' + game, '--headless', '--frames=%d' % frames,
           '--replay=' + replay, '--userdata=' + os.path.join(out, 'ud_' + game),
           *['--shot=%d:%s' % (frames * k // 4 - 1, os.path.join(out, '%s_%d.bmp' % (game, k))) for k in (1, 2, 3, 4)]]
    cmd += ['--press=' + x for x in opts['press'].split(',') if x]
    cmd += ['--ramdump=%d:%s' % (f, p) for f, p in zip(at, files)]
    try:
        subprocess.run(cmd, cwd=ROOT, capture_output=True, timeout=int(opts['limit']))
    except subprocess.TimeoutExpired:
        return game, ['timed out']
    dumps = [open(f, 'rb').read() for f in files if os.path.exists(f)]
    if len(dumps) < 5:
        return game, ['no memory dumps']
    return game, find(dumps)


def climbs(vals):
    """Mostly rising, a few falls (new games), and it did move."""
    seen = [v for v in vals if v is not None]
    if len(seen) < len(vals) / 3 or len(set(seen)) < 4:
        return False
    falls = sum(1 for x, y in zip(seen, seen[1:]) if y < x)
    return falls <= 3 and falls <= len(set(seen)) / 3


def show(vals):
    out = []
    for v in vals:
        if not out or out[-1] != v:
            out.append(v)
    return ' '.join('-' if v is None else str(v) for v in out)


def find(dumps):
    lines = []
    late = dumps[len(dumps) // 3:]
    cols = [bytes(c) for c in zip(*late)]   # each address over time
    for base in BASES:   # digits, blanks before or after them allowed (a BASIC game's PRINT)
        blanks = {0x20, 0xA0} if base in (0x30, 0xB0) else {0x00} if base == 0x10 else set()
        good = set(range(base, base + 10)) | blanks
        ok = [len(c.translate(None, bytes(good))) <= len(c) * 0.3 for c in cols]
        moves = [k and len(set(c).intersection(range(base, base + 10))) > 1 for c, k in zip(cols, ok)]
        a = 0
        while a < 65536:
            if not ok[a]:
                a += 1
                continue
            b = a
            while b < 65536 and ok[b]:
                b += 1
            hit = [k for k in range(a, b) if moves[k]]
            if hit and hit[-1] - hit[0] < 10:
                x, y = hit[0], hit[-1] + 1
                while x > a and hit[-1] - x < 8 and any(base <= d[x - 1] < base + 10 for d in late):
                    x -= 1
                while y < b and y - x < 9 and any(base <= d[y] < base + 10 for d in late):
                    y += 1
                vals = []
                for d in dumps:
                    v = [c for c in d[x:y] if c not in blanks]
                    vals.append(int(''.join(str(c - base) for c in v)) if v and all(base <= c < base + 10 for c in v) else None)
                if climbs(vals):
                    lines.append('$%04X x%d digits $%02X: %s' % (x, y - x, base, show(vals)))
            a = b
    for n in (2, 3, 4) if opts['bcd'] == '1' else ():   # (--bcd=1: slow, noisy) packed BCD, high or low byte first
        for a in range(65536 - n):
            for order in (1, -1):
                vals = []
                for d in dumps:
                    v = d[a:a + n][::order]
                    vals.append(int(v.hex()) if all(c >> 4 < 10 and c & 15 < 10 for c in v) else None)
                    if vals[-1] is None and len(vals) > len(dumps) // 3:
                        break
                if len(vals) == len(dumps) and None not in vals[len(dumps) // 3:] and climbs(vals) and max(v or 0 for v in vals) >= 100:
                    lines.append('$%04X x%d bcd %s: %s' % (a, n, 'high first' if order == 1 else 'low first', show(vals)))
    return lines or ['nothing found']


with ThreadPoolExecutor(8) as pool:
    for game, lines in pool.map(run, games):
        print('==', game, flush=True)
        for l in lines[:12]:
            print('  ', l[:200])
