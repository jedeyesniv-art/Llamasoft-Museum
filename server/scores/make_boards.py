"""boards.js: the boards the scores server takes, and the most a score there can be - from the launcher's own list and
the digits each game shows (src/scores8.cpp). Run it after a game or a board is added, then put the server up again.
    python -I server/scores/make_boards.py [--check]      --check: only says whether boards.js is as it should be"""
import os, re, subprocess, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
with tempfile.TemporaryDirectory() as t:
    f = os.path.join(t, 'boards.tsv')
    subprocess.run([os.path.join(ROOT, 'build', 'llamasoft.exe'), '--list-boards=' + f], check=True, timeout=60)
    rows = [l.split('\t') for l in open(f, encoding='utf-8').read().splitlines()]
src = open(os.path.join(ROOT, 'src', 'scores8.cpp'), encoding='utf-8').read()
digits = {v: int(n) for v, n in re.findall(r'\{"(\w+)", 0x[0-9A-Fa-f]+, (\d+), 0x[0-9A-Fa-f]+, (?:0x[0-9A-Fa-f]+|0)\}', src)}


def most(key, low):
    if low:
        return 24 * 3600 - 1
    game, system = key.split(':')[:2]
    n = digits.get(game + '_' + {'atari8': 'a8'}.get(system, system))
    return 10 ** n - 1 if n else 2 ** 31 - 1 if game.startswith('mino_') else 9999999


out = '// Made by make_boards.py: board -> [1: the least is the best (seconds), the most a score can be].\nexport default {\n'
out += ''.join("  '%s': [%s, %d],\n" % (k, low, most(k, low == '1')) for k, low in rows) + '};\n'
p = os.path.join(HERE, 'boards.js')
same = os.path.exists(p) and open(p, encoding='utf-8').read() == out
if '--check' in sys.argv:
    print('boards.js is right' if same else 'boards.js is OLD: run server/scores/make_boards.py')
    sys.exit(not same)
open(p, 'w', encoding='utf-8', newline='\n').write(out)
print(len(rows), 'boards', '(as before)' if same else '(changed)')
