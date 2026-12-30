"""Holds src/pocketpc (our 386) against the real thing: Deflex and Hover Bovver 2 played by the same script with the same
clock on this PC's own processor (Llamasoft's program on src/pcvm's ptc.dll) and by build/pocketpc.exe, their pictures
compared. Windows only; no window opens. usage: python -I tools/pocketpc/check_games.py [--pure] [--every=10] [--out=DIR]
"""
import os, shutil, subprocess, sys, zipfile
from concurrent.futures import ThreadPoolExecutor
from PIL import Image, ImageChops

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
arg = lambda n, d: next((a.split('=', 1)[1] for a in sys.argv if a.startswith('--%s=' % n)), d)
EVERY = int(arg('every', 10))
PURE = ['--pure'] if '--pure' in sys.argv else []   # (without our own two loops: vm.cpp UseOurs)
OUT = os.path.abspath(arg('out', os.path.join(ROOT, 'logs', 'pocketpc', 'check')))


def tap(f, x, y):
    return ['%d point %d %d' % (f, x, y), '%d tap lbutton' % (f + 2)]


# start game, the second player, a new game (the first difficulty), level 1
MENUS = [*tap(60, 120, 200), *tap(110, 120, 243), *tap(150, 120, 147), *tap(200, 120, 188), *tap(260, 120, 196)]


def deflex():   # deflectors now and then
    return 'deflex', 'deflex-windows.zip', MENUS + ['%d tap %s' % (f, ('lbutton', 'rbutton')[f // 23 % 2]) for f in range(330, 1500, 23)], 1500


def hover():   # past the story, then mowing up and down with the dog out
    s = MENUS + ['400 tap lbutton', '440 tap lbutton']
    for k, f in enumerate(range(480, 1500, 40)):
        d = ('right', 'down', 'left', 'up', 'left', 'down')[k % 6]
        s += ['%d key %s down' % (f, d), '%d key %s up' % (f + 38, d)]
        if k % 5 == 3:
            s.append('%d tap space' % (f + 5))
    return 'hover_bovver_2', 'hover-bovver-2-grand-theft-flymo-windows.zip', s, 1500


def run(game):
    name, archive, script, frames = game
    d = os.path.join(OUT, name)
    shutil.rmtree(d, ignore_errors=True)
    os.makedirs(os.path.join(d, 'real'))
    z = zipfile.ZipFile(os.path.join(ROOT, archive))
    for n in z.namelist():
        rel = n.split('/', 1)[1] if '/' in n else n
        if rel and not n.endswith('/'):
            to = os.path.join(d, 'real', rel)
            os.makedirs(os.path.dirname(to), exist_ok=True)
            open(to, 'wb').write(z.read(n))
    shutil.copy(os.path.join(ROOT, 'build', 'pcvm', 'ptc.dll'), os.path.join(d, 'real', 'ptc.dll'))
    script.sort(key=lambda l: int(l.split()[0]))
    open(os.path.join(d, 'script.txt'), 'w').write('\n'.join(script) + '\n')
    shots = list(range(EVERY, frames + 1, EVERY))
    open(os.path.join(d, 'real', 'pcvm_test.txt'), 'w').write(
        'fast = 1\nhidden = 1\nmute = 1\ntick0 = 5000\nquit = %d\nscript = ../script.txt\nshots = %s\n' % (frames, ','.join('%d:r%d.bmp' % (f, f) for f in shots)))
    exe = next(f for f in os.listdir(os.path.join(d, 'real')) if f.lower().endswith('.exe'))
    real = subprocess.Popen([os.path.join(d, 'real', exe)], cwd=os.path.join(d, 'real'))
    ours = subprocess.run([os.path.join(ROOT, 'build', 'pocketpc.exe'), '--game=' + name, '--headless', '--fast', *PURE, '--tick0=5000', '--frames=%d' % frames,
                           '--userdata=' + os.path.join(d, 'u'), '--script=' + os.path.join(d, 'script.txt'), *('--shot=%d:%s' % (f, os.path.join(d, 'o%d.bmp' % f)) for f in shots)],
                          capture_output=True, text=True, timeout=120)
    try:
        real.wait(60)
    except subprocess.TimeoutExpired:
        real.kill()
        return name, 'the real program did not finish', False
    same = 0
    distinct = set()
    for f in shots:
        a, b = (Image.open(p).convert('RGB') if os.path.exists(p) else None for p in (os.path.join(d, 'real', 'r%d.bmp' % f), os.path.join(d, 'o%d.bmp' % f)))
        if not a or not b:
            return name, 'frame %d is missing (%s)' % (f, 'the real one' if not a else 'ours'), False
        box = ImageChops.difference(a, b).getbbox()
        if box:
            return name, 'the first %d pictures are the same, frame %d is not (%s)' % (same, f, box), False
        same += 1
        distinct.add(b.tobytes())
    return name, 'all %d pictures are the same (%d different ones, to frame %d)  %s' % (same, len(distinct), frames, ours.stderr.strip().split('\n')[-1]), True


with ThreadPoolExecutor(2) as pool:
    results = list(pool.map(run, (deflex(), hover())))
for name, what, ok in results:
    print(('ok    ' if ok else 'WRONG ') + name + ': ' + what)
sys.exit(not all(ok for _, _, ok in results))
