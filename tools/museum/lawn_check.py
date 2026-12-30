"""The lawn's gardens (src/museum/lawn_check.gd): mown out, does the museum go on to the next one - and to the right one?

  python -I tools/museum/lawn_check.py [N ...]    from gardens N (1-16; default 1, 2, 6); 0 = the game over: a fresh lawn

One museum at a time (they share ports), its window off the screen; about 30 s each. The gardens' own pictures of what
they should be come from the same game run alone (retro8, headless). Pictures in logs\\lawncheck\\.
"""
import hashlib
import os
import re
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GODOT = os.path.join(ROOT, 'third_party', 'godot', 'Godot_v4.8-stable_win64_console.exe')
SEED = os.path.join(ROOT, 'Museum', 'lawn')
OUT = os.path.join(ROOT, 'logs', 'lawncheck')


def retro8(frames, *args):
    subprocess.run([os.path.join(ROOT, 'build', 'retro8.exe'), '--game=hover_bovver_c64_native', '--headless', f'--frames={frames}',
                    '--userdata=' + os.path.join(OUT, 'r8'), '--loadstate=5:' + os.path.join(SEED, 'exhibit_start.state'), *args],
                   cwd=ROOT, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def garden(n):
    """Garden n's cells, unmown, as lawn_check.gd sums them up."""
    ram = os.path.join(OUT, f'garden{n}.bin')
    retro8(925, f'--poke=30:21:{n - 1 if n > 1 else 16:x}', '--poke=30:22:0', '--poke=30:23:0', f'--ramdump=915:{ram}')
    s = open(ram, 'rb').read()[0x400:0x400 + 840]
    s = bytes(0x73 if c == 0x7B else 0x76 if c == 0x77 else c for c in s)
    return hashlib.md5(s.hex().encode()).hexdigest()


def main():
    os.makedirs(OUT, exist_ok=True)
    wrong = 0
    for n in [int(a) for a in sys.argv[1:]] or [1, 2, 6]:
        ud = os.path.join(OUT, f'ud{n}')
        shutil.rmtree(ud, ignore_errors=True)
        save = os.path.join(ud, 'hover_bovver_lawn')
        shutil.copytree(SEED, save)
        at = os.path.join(save, 'exhibit_start.state')
        if n: retro8(40, f'--poke=30:21:{n:x}', '--poke=30:22:0', '--poke=30:23:0', f'--savestate=31:{at}')
        else: retro8(3475, f'--savestate=3470:{at}')   # (caught with the last mower: the lawn rolls away)
        r = subprocess.run([GODOT, '--path', os.path.join(ROOT, 'src', 'museum'), '--', f'--x=nointro,warp2,lawncheck_{n},win1280x800,aside',
                            '--auto-lawn', '--quit-after=12000', '--userdata=' + ud], capture_output=True, text=True, errors='replace', timeout=120)
        got = re.search(r'lawncheck: (.*)', r.stdout)
        ok = got is not None and (garden(n + 1) if n else 'a fresh lawn') in got[1]
        wrong += not ok
        print(f'from {n or "a game over"}: {"ok" if ok else "WRONG"} - {got[1] if got else r.stdout[-300:]}', flush=True)
    print(f'lawncheck: {wrong} wrong')
    return wrong


if __name__ == '__main__':
    sys.exit(main())
