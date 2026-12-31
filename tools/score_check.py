"""The 8-bit games' score log checked (src/scores8.cpp): random play in retro8 with a save folder of its own, the log
it wrote against the scores read here from memory dumps; then a save state loaded in a run marks it (native versions).
Games random play scores nothing in have a score put in their memory instead, in play (SETS; native versions): the log
must have it. (That the number is the one on the screen was looked at in pictures, 2026-12-27.)
"again": the number was seen to go back to 0 for a new game, so it is no high score (told, not a failure).
Usage: python -I tools/score_check.py [version id ...] [--part=1/2] [--frames=N]   (default: every version with a rule)"""
import os, re, struct, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EXE = os.path.join(ROOT, 'build', 'retro8.exe')
STEP = 50
opt = dict(a[2:].split('=', 1) for a in sys.argv[1:] if a.startswith('--'))
FRAMES = int(opt.get('frames', 5000))
src = open(os.path.join(ROOT, 'src', 'scores8.cpp'), encoding='utf-8').read()
H = r'(0x[0-9A-Fa-f]+)'
part_of = lambda name: re.search(r'constexpr \w+ %s\[\] = \{(.*?)\n?\};' % name, src, re.S).group(1)
RULES = [(v, int(a, 16), int(n), int(z, 16), int(s, 16)) for v, a, n, z, s in
         re.findall(r'\{"(\w+)", %s, (\d+), %s, (0x[0-9A-Fa-f]+|0)\}' % (H, H), part_of('kRules'))]
ALSO = [(v, int(a, 16)) for v, a in re.findall(r'\{"(\w+)", %s\}' % H, part_of('kAlso'))]
TURNS = [(v, int(c, 16), int(t, 16)) for v, c, t in re.findall(r'\{"(\w+)", %s, %s\}' % (H, H), part_of('kTurns'))]
BASIC = [(v, n, int(t), g, int(k)) for v, n, t, g, k in re.findall(r'\{"(\w+)", "([\w$]+)", (\d+), "(\w*)", (\d+),', part_of('kBasic'))]
IDS = re.findall(r'^\s*\{"(\w+)", "\w+", "', open(os.path.join(ROOT, 'src', 'games8.cpp'), encoding='utf-8').read(), re.M)
row = lambda table, game: next((r for r in table if game.startswith(r[0])), None)
want = [a for a in sys.argv[1:] if not a.startswith('--')] or [i for i in IDS if row(RULES, i) or row(BASIC, i)]
if 'part' in opt:
    k, n = map(int, opt['part'].split('/'))
    want = want[k - 1::n]
base = os.path.join(ROOT, 'logs', 'scorecheck')
os.makedirs(base, exist_ok=True)
OUT = tempfile.mkdtemp(prefix='run_', dir=base)   # (its own folder: parts run side by side)

# How each game gets from its title into play, for random input after it: pad buttons by frame.
START = ['250:a:12', '400:start:12', '520:a:12', '640:start:12', '800:a:12']
STARTS = {'hover_bovver_c64': ['500:a:12', '900:a:12', '1100:a:12'], 'hover_bovver_a8': ['900:start:12'],
          'mama_llama_c64': ['700:a:12', '1000:x:12'], 'metagalactic_llamas_c64': ['1000:a:12'],
          'rmc_c64': ['700:a:12'], 'iridis_alpha_c64': ['700:a:12', '1000:a:12'], 'voidrunner_c64': ['700:a:12'],
          'batalyx_c64': ['600:rb:12'], 'syncro': ['600:start:12'], 'traxx': ['400:a:12'],
          'gridrunner': [], 'matrix': [], 'laser_zone': []}   # (fire alone)
# When random input starts, where not at 200. (Matrix C16: its tape loads first - input before that is typed at BASIC's
# prompt, and it never runs. The others: it would play with their options.)
LATE = {'matrix_c16': 1500, 'hover_bovver_c64': 1400, 'metagalactic_llamas_c64': 1400, 'iridis_alpha_c64': 1400, 'rmc_c64': 900,
        'voidrunner_c64': 900}
# (frame, what is set: an address or a BASIC variable, to what; buttons after it; frames run on; the log then)
SETS = {'batalyx_c64': (1500, [(0x07B7, '00012345')], [], 60, [12345]), 'syncro_c64': (1500, [(0x0742, '012345')], [], 60, [12345]),
        'syncro_ii_c64': (1500, [(0x07DE, '00012345')], [], 60, [12345]),
        'traxx_vic20': (1500, [(0x1035, '01234'), (0x1046, '00777')], [], 60, [1234, 777]),
        'mama_llama_c64': (1350, [(0x07C8, '0012345')], [], 60, [12345]),
        'romc_c64': (1500, [(0xCDCF, '0000012345')], [], 60, [12345]),   # (its total moves only when a stage is done)
        'blitzkrieg_vic20': (1500, [('SC', 123)], [], 60, [1230]), 'rox_64_c64': (900, [('PT', 12300)], [], 60, [12300]),
        'super_deflex_zx': (1500, [('sc', 12345)], [], 60, [12345]),
        '3d_labyrinth_vic20': (3500, [('PY', 22)], ['3600:left:12', '3800:left:12'], 900, None),   # (at the exit: a time)
        'deflex_v_vic20': (2000, [('CH', 6), ('S', None)], [], 900, None)}   # (the last target, in the ball's way: a time)
made = {}


def replay(first):
    if first not in made:
        made[first] = os.path.join(OUT, 'busy_%d.csv' % first)
        subprocess.run([sys.executable, '-I', os.path.join(ROOT, 'tools', 'busy_replay.py'), made[first], str(first), str(FRAMES), '3'], check=True)
    return made[first]


def play(game, name, extra, frames=0, random=True):
    ud = os.path.join(OUT, name)
    start = next((v for k, v in STARTS.items() if game.startswith(k)), START)
    r = subprocess.run([EXE, '--game=' + game, '--headless', '--frames=%d' % (frames or FRAMES)] + (['--replay=' + replay(next((n for k, n in LATE.items() if game.startswith(k)), 200))] if random else []) + [
                        '--userdata=' + ud] + ['--padbtn=' + s for s in start] + extra,
                       cwd=ROOT, capture_output=True, text=True, errors='replace', timeout=100)
    runs = {}
    p = os.path.join(ud, 'scores.tsv')
    if os.path.exists(p):
        for line in open(p, encoding='utf-8'):
            f = line.rstrip('\n').split('\t')
            runs[f[0]] = (int(f[4]), f[6], f[2], f[3])
    return r, list(runs.values())


def number(e, m):   # a five-byte BASIC number
    return 0 if e == 0 else int((struct.unpack('>I', bytes([m[0] | 128]) + m[1:4])[0]) * 2.0 ** (e - 160) + 0.5)


def cbm(d, name):
    at, end = struct.unpack_from('<HH', d, 0x2D)
    key = (name + '\0')[:2].encode()
    while at + 7 <= end:
        if d[at:at + 2] == key:
            return number(d[at + 2], d[at + 3:at + 7])
        at += 7


def zx(d, name):    # found by its bytes, not by walking the table as the program does
    key = bytes([(ord(name[0]) & 31) | 0xA0]) + name[1:-1].encode() + bytes([ord(name[-1]) | 128])
    at = d.find(key, struct.unpack_from('<H', d, 23627)[0])
    if at >= 0:
        at += len(key)
        return d[at + 2] | d[at + 3] << 8 if d[at] == 0 else number(d[at], d[at + 1:at + 5])


def place(game, d, name):   # where a variable's five bytes are
    if '_zx' in game:
        key = bytes([(ord(name[0]) & 31) | 0xA0]) + name[1:-1].encode() + bytes([ord(name[-1]) | 128])
        return d.find(key, struct.unpack_from('<H', d, 23627)[0]) + len(key)
    at, end = struct.unpack_from('<HH', d, 0x2D)
    while at + 7 <= end:
        if d[at:at + 2] == (name + '\0')[:2].encode():
            return at + 2
        at += 7
    raise ValueError('no variable ' + name)


def check_set(game):
    at, sets, keys, on, want_log = SETS[re.sub('_native$', '', game)]
    dump = os.path.join(OUT, game + '_set.bin')
    play(game, game + '_before', ['--ramdump=%d:%s' % (at - 1, dump)], at, random=False)
    d = open(dump, 'rb').read()
    poke = []
    for what, value in sets:
        if isinstance(what, int):
            zero = row(RULES, game)[3]
            poke += [(what + i, zero + int(c)) for i, c in enumerate(value)]
        elif value is None:   # (Deflex: its target's character on both sides of the ball)
            ball = cbm(d, what)
            poke += [(ball + k, 6) for k in (-4, -3, 3, 4) if (ball + k - 7680) // 22 == (ball - 7680) // 22]
        else:
            k = value.bit_length()
            five = [0, 0, value & 255, value >> 8, 0] if '_zx' in game else [128 + k] + list(((value << (32 - k)) & 0x7FFFFFFF).to_bytes(4, 'big'))
            poke += [(place(game, d, what) + i, b) for i, b in enumerate(five)]
    _, runs = play(game, game + '_set', ['--poke=%d:%x:%x' % (at, a, b) for a, b in poke] + ['--padbtn=' + k for k in keys], at + on, random=False)
    if want_log is None:   # a time: it can't be longer than the run
        ok = len(runs) == 1 and 'time' in runs[0][1].split(',') and 0 < runs[0][0] <= (at + on) / 50
    else:
        ok = sorted(s for s, _, _, _ in runs) == sorted(want_log)
    return game, ok, 'a score put in: log %s' % [(s, k, b) for s, k, _, b in runs]


def score(game, d, player):
    b = row(BASIC, game)
    if b:
        if player or not b[2]:
            return None
        n = (zx if '_zx' in game else cbm)(d, b[1])
        return None if n is None else n * b[2]
    _, at, n, zero, second = row(RULES, game)
    turn = row(TURNS, game)
    if turn and (d[turn[1]] == turn[2]) != bool(player) or player and not (turn or second):
        return None
    if player and not turn:
        at = second

    def digits(at):
        c = [x - zero for x in d[at:at + n]]
        return int(''.join(map(str, c))) if all(0 <= x <= 9 for x in c) else None
    v = digits(at)
    return None if v is None else v + sum(digits(a) or 0 for g, a in ALSO if game.startswith(g))


def check(game):
    if game.endswith('_native') and game[:-7] in SETS:
        return check_set(game)
    dumps = [(f, os.path.join(OUT, '%s_%d.bin' % (game, f))) for f in [*range(STEP, FRAMES, STEP), FRAMES - 12]]   # (near the end; the log believes a score after 10 frames)
    try:
        r, runs = play(game, game, ['--ramdump=%d:%s' % d for d in dumps])
        seen, best, again = [], [0, 0], False       # each run's last score, as the dumps have it
        for _, p in dumps:
            if not os.path.exists(p):
                return game, False, 'no memory dumps: ' + r.stderr[-200:]
            d = open(p, 'rb').read()
            os.remove(p)
            for player in (0, 1):
                v = score(game, d, player)
                if v is None:
                    continue
                if v == 0 and best[player]:
                    seen.append(best[player])
                    again = True
                best[player] = v
        seen += [b for b in best if b]
        got = [s for s, _, _, _ in runs]
        timed = row(BASIC, game) and not row(BASIC, game)[2]
        text = 'log %s, memory %s%s' % (got, seen, ', again' if again else '')
        if timed or not seen and not got:
            return game, None, 'no points in this play' if not got else text
        # (a point between the last dump and the reset: the log may have a little more, never less)
        ok = len(got) == len(seen) and all(g >= s for g, s in zip(sorted(got), sorted(seen)))
        ok = ok and all(('enhanced' in notes) == game.endswith('_native') and v == game for _, notes, v, _ in runs)
        if not game.endswith('_native') or 'nostate' in opt:
            return game, ok, text
        state = os.path.join(OUT, game + '.state')
        _, marked = play(game, game + '_state', ['--savestate=%d:%s' % (FRAMES * 2 // 3, state), '--loadstate=%d:%s' % (FRAMES * 2 // 3 + 200, state)])
        m = [notes for _, notes, _, _ in marked if 'state' in notes]
        return game, ok and len(m) >= 1, text + '; with a state loaded: %s' % [(s, k) for s, k, _, _ in marked]
    except subprocess.TimeoutExpired:
        return game, False, 'timed out'


for f in {200, *LATE.values()}:
    replay(f)
bad = none = 0
with ThreadPoolExecutor(int(opt.get('jobs', 6))) as pool:
    for game, ok, text in pool.map(check, want):
        bad += ok is False
        none += ok is None
        print({True: 'ok   ', False: 'BAD  ', None: '-    '}[ok], game, text, flush=True)
print('%d of %d bad, %d without points' % (bad, len(want), none))
sys.exit(bool(bad))
