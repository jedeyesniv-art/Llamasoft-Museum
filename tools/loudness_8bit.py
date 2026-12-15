"""The 8-bit versions' loudness, for src/volume.cpp's table (the "even out the games' loudness" switch): each version
(retro8 --list, or those named) played headless for 100 s of busy random play - random directions, fire often
(tools/gridrunner busy_input's way) and A every few seconds (the BASIC games' start / fire through their pad maps) -
recorded with --wav (before our gain), measured over frames 600-6000 as tools/tempest/loudness.py does (ITU-R
BS.1770-4: integrated LUFS) with the sample peak. Prints the table's lines.

python -I tools/loudness_8bit.py [--missing] [version ...]   (--missing: only those not in src/volume.cpp's table)
Recordings in logs/loud8/.
"""
import concurrent.futures
import importlib.util
import os
import random
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
B = os.path.join(ROOT, 'build')
OUT = os.path.join(ROOT, 'logs', 'loud8')
FRAMES = 6000

spec = importlib.util.spec_from_file_location('loudness', os.path.join(ROOT, 'tools', 'tempest', 'loudness.py'))
loud = importlib.util.module_from_spec(spec)
spec.loader.exec_module(loud)


def inputs(seed):
    rnd = random.Random(seed)
    args, f = [], 300
    while f < FRAMES:
        n = rnd.randint(3, 40)
        for d in rnd.choice([[], ['up'], ['down'], ['left'], ['right'], ['up', 'left'], ['down', 'right']]):
            args.append(f'--press={f}:{d}:{n}')
        if rnd.random() < 0.6:
            args.append(f'--press={f}:b:{rnd.randint(2, n)}')
        f += n
    args += [f'--padbtn={f}:a:6' for f in range(300, FRAMES, 240)]
    return args


# Into play where random input doesn't get there: Batalyx's LB = the next sub-game (from its title: AMC II).
EXTRA = {'batalyx_c64': ['--padbtn=400:lb:6', '--padbtn=1200:lb:6', '--padbtn=2000:lb:6'], 'batalyx_c64_native': ['--padbtn=400:lb:6']}


def measure(vid):
    wav = os.path.join(OUT, vid + '.wav')
    cmd = [os.path.join(B, 'retro8.exe'), '--game=' + vid, '--headless', f'--frames={FRAMES}',
           '--userdata=' + os.path.join(OUT, 'ud', vid), '--wav=' + wav] + inputs(11) + EXTRA.get(vid, [])
    subprocess.run(cmd, cwd=ROOT, capture_output=True, timeout=900)
    x, rate = loud.read(wav)
    fps = 50.0 if '_zx' in vid else 60.0   # (frames to seconds: near enough for the window)
    part = x[int(600 / fps * rate):int(FRAMES / fps * rate)]
    lufs = loud.measure(part, rate)[0]
    peak = 20 * __import__('math').log10(max(1e-9, float(abs(part).max())))
    return vid, lufs, peak


def main():
    names = [a for a in sys.argv[1:] if not a.startswith('--')]
    if not names:
        r = subprocess.run([os.path.join(B, 'retro8.exe'), '--list'], capture_output=True, text=True, cwd=ROOT)
        names = [l.split()[0] for l in (r.stdout + r.stderr).splitlines() if l.strip() and not l.startswith(' ')]
    if '--missing' in sys.argv:
        src = open(os.path.join(ROOT, 'src', 'volume.cpp'), encoding='utf-8').read()
        have = set(re.findall(r'\{"([a-z0-9_]+)",\s*-?[0-9.]+f', src))
        names = [n for n in names if n not in have]
    os.makedirs(OUT, exist_ok=True)
    with concurrent.futures.ThreadPoolExecutor(4) as ex:
        for vid, lufs, peak in ex.map(measure, names):
            print(f'    {{"{vid}", {lufs:.2f}f, k8Bit}},   // peak {peak:.1f}')


if __name__ == '__main__':
    main()
