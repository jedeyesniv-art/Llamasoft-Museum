"""The smoke run: every game in the collection started the way a test can start it, its pictures saved and compared
with the approved ones (owner 2026-12-15: the safety net for the shared-code clean-up and every polish pass after).

  python -I tools/smoke_all.py                 the checks of the programs the uncommitted changes touch (git: changed
                                               and new files; CHANGED_FILES below) - window checks included when
                                               their program is touched (the launcher, a Tempest program)
  python -I tools/smoke_all.py --since REV     ... the changes since that commit (e.g. HEAD~1) and uncommitted ones
  python -I tools/smoke_all.py --all           everything that can run without a window
  python -I tools/smoke_all.py --all --windows also the checks that need a window (they take the screen a moment)
  python -I tools/smoke_all.py --only amc,lz    only checks whose name contains one of these
  python -I tools/smoke_all.py --bless [names] the pictures of the last run become the approved ones (all, or these)
  python -I tools/smoke_all.py --twice         run each check twice: says which ones don't repeat themselves

Each check runs with its own --userdata under logs\\smokeall\\ (never the owner's saves). A check FAILS when the
program crashed, ended early, didn't say what it must say, or a picture is missing / (nearly) black. Against the
approved pictures (tests\\golden\\, git-ignored: they are pictures of the games) a picture is SAME, CHANGED (how many
pixels, a diff picture beside it) or NEW (none approved yet). Exact checks are the headless ones that run the same
every time; the window ones are compared loosely (only the share of lit pixels); the synths that follow the music's
timing only have to draw something (DRAWN). Real pads are switched off for the tests (NO_PADS).

Coverage: the launcher's tiles (llamasoft.exe --list-tiles) and retro8's versions (retro8.exe --list) each have a
check here or a reason they can't (SKIP below: Steam games are never started by tests; some programs have no test
mode yet). A tile with neither is reported as UNCOVERED - add a check when adding a game.

Results: a table on the screen, logs\\smokeall\\report.txt, logs\\smokeall\\sheet.png (every picture).
"""
import argparse
import os
import re
import shutil
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
B = os.path.join(ROOT, 'build')
OUT = os.path.join(ROOT, 'logs', 'smokeall')
GOLDEN = os.path.join(ROOT, 'tests', 'golden')

# Tiles no check covers, and why (the coverage report lists them as skipped, not uncovered).
# A real pad plugged in must not play the tests (it did: Defender 2 read the owner's pad): SDL's pad drivers off.
# DirectInput has two names: SDL 2's (SDL_DIRECTINPUT_ENABLED) and SDL 3's (SDL_JOYSTICK_DIRECTINPUT) - with SDL 2's
# alone a DualSense that was on still reached llamatron (2026-12-27: defender_2 and photon_storm CHANGED, "gamepad 1
# connected: PS5 Controller" in their logs; SAME with the pad off).
NO_PADS = {k: '0' for k in ('SDL_JOYSTICK_RAWINPUT', 'SDL_JOYSTICK_HIDAPI', 'SDL_XINPUT_ENABLED', 'SDL_JOYSTICK_WGI',
                            'SDL_DIRECTINPUT_ENABLED', 'SDL_JOYSTICK_DIRECTINPUT', 'SDL_JOYSTICK_GAMEINPUT')}

# retro8 versions not run, and why
SKIP_VERSION = {
}
SKIP = {
    'neon': 'no test mode (ReXGlue program)',
    'neon_rev': 'a Steam game under our hook',
    'lightshow': 'no headless mode (its synths in windows)',
    'deflex': 'a Windows program (pcvm): no test mode',
    'hover_bovver_2': 'a Windows program (pcvm): no test mode',
    'grpp': "Frogacuda's Gridrunner++: no test mode",
    'mino_rescue_vr': 'VR',
}
SKIP_PREFIX = {'mino_': 'touchHLE: no headless mode', 'more_': 'a link'}


# Which programs a changed file can affect (owner 2026-12-15: "why test T2K when changing a retro8 game?"): the first
# rule whose prefix the path starts with; ALL = every program (the build, the smoke run itself, an unknown source).
# Programs are the checks' executables. The shared kit (src/ menu, pixfont, ...) is built into these five.
KIT = {'retro8', 'llamasoft', 'sgr', 'llamatron', 'd2k'}
TEMPEST = {'t2k', 'txk', 't2k_native', 't3k'}
SYNTHS = {'psychedelia', 'colourspace', 'vlm', 'vlm2', 'tripatron'}
ALL = 'ALL'
CHANGED_FILES = [
    # (the launcher's own tables in the folds' folders, before the folds)
    ('src/tempest/tempest_tiles.cpp', {'llamasoft'}), ('src/lightsynth/ls_tiles.cpp', {'llamasoft'}),
    ('src/tempest/t3k_compress', {'llamasoft', 't3k'}),
    ('src/tempest/', TEMPEST), ('third_party/tempest/', TEMPEST), ('cmake/tempest', TEMPEST), ('res/tempest/', TEMPEST),
    ('src/lightsynth/tripatron/', {'tripatron'}), ('src/lightsynth/', SYNTHS), ('cmake/lightsynth', SYNTHS),
    ('res/lightsynth/', SYNTHS),
    ('src/atari/d2k/', {'d2k'}), ('src/atari/', {'llamatron'}), ('cmake/atari', {'llamatron', 'd2k'}),
    ('res/atari/', {'llamatron', 'd2k'}), ('third_party/virtualjaguar/', {'d2k'}),
    ('third_party/musashi/', {'llamatron', 'sgr', 'tripatron'}),
    ('src/gridrunner/sgr/', {'sgr'}), ('cmake/gridrunner', {'sgr'}), ('src/gridrunner/', set()),
    ('src/games8.', {'retro8', 'llamasoft'}), ('src/unzip.', {'retro8', 'llamasoft', 'sgr'}),
    ('src/native/', {'retro8'}), ('src/retro8_main.cpp', {'retro8'}), ('src/lr_host.', {'retro8'}),
    ('src/stick.', {'retro8'}), ('src/scores8.', {'retro8'}), ('src/scores.', {'retro8', 'llamasoft'}), ('src/scores_online.', {'llamasoft'}), ('server/scores/', {'llamasoft'}), ('tests/scores_online_test', {'llamasoft'}), ('src/libretro.h', {'retro8'}), ('third_party/chips/', {'retro8'}),
    ('src/launcher', {'llamasoft'}), ('src/museum_start', {'llamasoft'}), ('src/catalogue.', {'llamasoft'}), ('src/gamefiles.', {'llamasoft'}),
    ('src/steam_shortcut.', {'llamasoft'}), ('src/vr_runtime.', {'llamasoft'}), ('src/wine_prefix.', {'llamasoft', 'wine_prefix_test'}),
    ('tests/wine_prefix_test', {'wine_prefix_test'}), ('src/update/', {'llamasoft', 'update_test'}),
    ('tests/update_test', {'update_test'}), ('tools/update_check', {'update_test'}), ('tools/release_manifest', {'update_test'}), ('src/minotaur/', {'llamasoft'}), ('res/credits.txt', {'llamasoft'}),
    ('res/gamefiles.tsv', {'llamasoft'}), ('res/collection.rc', {'llamasoft'}), ('art/', {'llamasoft'}),
    # (every menu's look and letters: src/menu_look.h)
    ('src/menu_look', KIT | TEMPEST | SYNTHS), ('src/sansfont', KIT | TEMPEST | SYNTHS), ('src/titled.', KIT | TEMPEST | SYNTHS),
    ('src/menu.', KIT), ('src/pixfont.', KIT), ('src/controls.', KIT), ('src/pads', KIT), ('src/padnames', KIT | TEMPEST | SYNTHS),
    ('src/settings.', KIT), ('src/runlog.', KIT), ('src/crt', KIT), ('src/volume.', KIT), ('src/radial.', KIT),
    ('src/exhibit.', {'retro8'}), ('src/collection.h', KIT), ('src/shaders/', KIT),
    ('src/pcvm/', set()), ('src/pocketpc/', set()), ('src/museum/', {'museum'}), ('src/pshid.h', set()), ('src/filmbox/', {'museum'}), ('src/musicbox/', SYNTHS | {'museum'}), ('cmake/filmbox', {'museum'}), ('cmake/musicbox', {'museum'}),   # (no checks: the pcvm games, VR)
    ('tools/smoke_all.py', ALL), ('CMakeLists.txt', ALL), ('build.bat', ALL), ('cmake/', ALL),
    ('third_party/patches/sdl', ALL), ('third_party/SDL', ALL),
    ('third_party/', {'retro8'}),   # (the rest: the emulator cores, their libraries)
    ('src/', ALL),                  # (a source not listed: everything, to be safe)
]


def program_of(check):
    name = os.path.splitext(os.path.basename(check.cmd[0]))[0].lower()
    return 'museum' if name.startswith('godot') else name


def changed_files(since):
    def git(*args):
        r = subprocess.run(['git', *args], cwd=ROOT, capture_output=True, text=True)
        return [x.strip().replace('\\', '/') for x in r.stdout.splitlines() if x.strip()]
    files = set(git('diff', '--name-only', since or 'HEAD')) | set(git('ls-files', '--others', '--exclude-standard'))
    return sorted(files)


def affected(files):
    """The programs these files can affect, and why (file -> programs); ALL for everything."""
    progs, why = set(), []
    for f in files:
        for prefix, ps in CHANGED_FILES:
            if f.startswith(prefix):
                if ps == ALL:
                    return ALL, [f'{f}: everything']
                progs |= ps
                if ps:
                    why.append(f'{f}: {", ".join(sorted(ps))}')
                break
    return progs, why


class Check:
    def __init__(self, name, tile, cmd, shots, expect=(), timeout=300, min_lit=0.0, exact=True, window=False,
                 env=None, log_arg=False, judge=None, may_blank=False, golden=True):
        self.name, self.tile, self.cmd, self.expect = name, tile, cmd, expect
        self.shots = shots            # [(frame label, path)]: pictures the program saves
        self.timeout, self.min_lit, self.exact, self.window, self.env = timeout, min_lit, exact, window, env
        self.log_arg = log_arg        # the program writes its log only with --log=<file>
        self.judge = judge            # judge(text) -> (ok, note) or None: an extra pass rule on the log
        self.may_blank = may_blank    # every picture blank is still a pass (see the check)
        self.golden = golden          # False: its pictures are only looked at (blank / dark), never compared


def o(*p):
    return os.path.join(OUT, *p)


def ud(name):
    return '--userdata=' + o('ud', name)


def shot_args(name, frames):
    """--shot=F:<bmp> for each frame; returns (args, shots)."""
    args, shots = [], []
    for f in frames:
        p = o('shots', f'{name}@{f}.bmp')
        args.append(f'--shot={f}:{p}')
        shots.append((str(f), p))
    return args, shots


def retro8_versions():
    r = subprocess.run([os.path.join(B, 'retro8.exe'), '--list'], capture_output=True, text=True, cwd=ROOT)
    out = []
    for line in (r.stdout + r.stderr).splitlines():
        m = re.match(r'^([a-z0-9_]+)\s+(.*?)\s+\[(.+)\]$', line)
        if m:
            out.append((m.group(1), m.group(2), m.group(3)))
    return out


def tiles():
    f = o('tiles.txt')
    subprocess.run([os.path.join(B, 'llamasoft.exe'), '--list-tiles=' + f], cwd=ROOT)
    out = []
    for line in open(f, encoding='utf-8', errors='replace'):
        parts = line.rstrip('\n').split('\t')
        if len(parts) >= 4:
            out.append((parts[0], parts[1], parts[2], parts[3].split()))
    return out


def play_rate(text, need=49.5):
    """llamatron.exe / tripatron.exe: play reached at full rate (their 'drawn N frames/s while playing' lines)."""
    rates = re.findall(r'drawn ([0-9.]+) frames/s while playing', text)
    if not rates:
        return False, 'never reached play'
    r = float(rates[-1])
    return r >= need, f'play at {r} frames/s'


WALK_MEDIAN = 16.7   # ms a frame: a place slower than 60 a second on this PC fails
WALK_WORST = 100.0   # ms: one frame this long once a place has settled fails


def walk_places():
    """How many places main.gd's warp_places() has."""
    s = open(os.path.join(ROOT, 'src', 'museum', 'main.gd'), encoding='utf-8').read()
    s = s[s.index('func warp_places()'):]
    return len(re.findall(r'^\t\t\["', s[:s.index('\n\t]')], re.M))


def walk_judge(text):
    """The museum's walk (src/museum/smoke_walk.gd): every place stood in, no error printed, no slow place."""
    errors = [x.strip() for x in text.splitlines() if re.match(r'\s*(SCRIPT |USER |SHADER )?ERROR:', x)]
    if errors:
        return False, f'{len(errors)} errors, the first: {errors[0][:160]}'
    if not re.search(r'^walkcheck: \d+ steps tried, 0 bad', text, re.M):   # (walk_check.gd: nobody lifted, stuck or put through a wall)
        return False, 'the walk check: ' + '; '.join(re.findall(r'^walkcheck: (-?\d.*)', text, re.M)[:3] or ['never ran'])
    rows = re.findall(r'^walk: (\d+)\t(.*?)\t(\w+)\tstands (\w+)\tmedian ([\d.]+)\tworst ([\d.]+)\tarriving ([\d.]+)', text, re.M)
    if 'walk: done' not in text or len(rows) != walk_places():
        return False, f'only {len(rows)} of {walk_places()} places walked'
    bad = [f'{n} ({i}): not a place to stand' for i, n, _, may, *_ in rows if may != 'yes']
    bad += [f'{n} ({i}): {m} ms a frame' for i, n, _, _, m, _, _ in rows if float(m) > WALK_MEDIAN]
    bad += [f'{n} ({i}): a frame of {w} ms' for i, n, _, _, _, w, _ in rows if float(w) > WALK_WORST]
    slow = max(rows, key=lambda r: float(r[4]))
    jump = max(rows, key=lambda r: float(r[6]))
    return not bad, '; '.join(bad) or (f'{len(rows)} places; slowest {slow[4]} ms a frame ({slow[1]}), '
                                       f'longest arriving {jump[6]} ms ({jump[1]})')


VR_STEPS = 9   # vr.gd _tour_steps: the hall's


def vr_judge(text):
    """The museum in VR (src/museum/vr.gd vrtour): two simulated views, no headset - its sums right, every step drawn."""
    errors = [x.strip() for x in text.splitlines() if re.match(r'\s*(SCRIPT |USER |SHADER )?ERROR:', x)
              and not re.search(r'OpenXR|XR viewport has not been resized|BUG: Unreferenced|leaked at exit|Pages in use', x)]
    if errors:
        return False, f'{len(errors)} errors, the first: {errors[0][:160]}'
    steps = re.findall(r'^vr tour: (\w+) - gpu ([\d.]+) ms', text, re.M)
    if 'vr: checked - 0 wrong' not in text or len(steps) != VR_STEPS:
        return False, f'only {len(steps)} of {VR_STEPS} steps, or the sums are wrong'
    slow = max(steps, key=lambda r: float(r[1]))
    return True, f'{len(steps)} steps in two views; the most {slow[1]} ms of the card ({slow[0]})'


def make_checks(versions):
    c = []
    # The 8-bit games (retro8: native and emulated), each the same way: the title, fire twice, a while later.
    for vid, title, image in versions:
        if vid in SKIP_VERSION:
            continue
        a, s = shot_args(vid, (400, 1490))
        c.append(Check(vid, None, [os.path.join(B, 'retro8.exe'), '--game=' + vid, '--headless', '--frames=1500',
                                   ud(vid), '--press=500:b:10', '--press=700:b:10'] + a, s))
    # Llamasoft on the Atari (llamatron.exe): tools/atari/smoke_all.ps1's scripts, into play.
    atari = [
        ('llamatron', 'llamatron', 'TRON1MEG.PRG', '--press=150:j1fire --press=3000:j0fire', 3600, 'play'),
        ('andes_attack_st', 'andes_attack_st', 'ANDES.BOY', '--press=300:ga:5 --press=600:ga:1500 --press=600:gl0@1:1500', 2600, 'play'),
        ('defender_2', 'defender_2', 'DEFENDR2.PRG', '--press=1600:ga:3 --press=1900:ga:3 --press=1950:grt:600', 2700, 'play'),
        ('hardcore', 'hardcore', 'HARDCORE.PRG', '--press=600:ga:5 --press=1500:ga:800 --press=1500:gl0@0.3:800', 2600, 'play'),
        ('photon_storm', 'photon_storm', 'PHOTON.YAK', '--press=1500:ga:5 --press=1700:gl0@0.9:600 --press=1700:ga:600', 2500, 'play'),
        ('rmc_st/ste', 'rmc_st', 'REVSTE1M.TOS', ' '.join(f'--press={f}:ga:5' for f in range(300, 2000, 300)) + ' --press=2100:gl0@1:1000 --press=2100:grt:1000', 3200, 'play'),
        ('rmc_st/tt', 'rmc_st', 'REVTT.TOS', ' '.join(f'--press={f}:ga:5' for f in range(300, 2000, 300)) + ' --press=2100:gl0@1:1000 --press=2100:grt:1000', 3200, 'play'),
        ('llamazap', 'llamazap', 'LLAMAZAP.PRG', ' '.join(f'--press={f}:ga:3' for f in range(300, 4500, 300)) + ' --press=4500:ga:2000 --press=4600:gl0@1:800', 6600, 'runs'),
    ]
    for name, tile, prog, presses, frames, kind in atari:
        n = name.replace('/', '_')
        a, s = shot_args(n, (frames - 10,))
        c.append(Check(name, tile, [os.path.join(B, 'llamatron.exe'), '--headless', '--program=' + prog, ud(n),
                                    '--log=' + o('logs', n + '.log'), *presses.split(), f'--frames={frames}'] + a, s,
                       expect=('starting ' + prog,), log_arg=True, judge=play_rate if kind == 'play' else None))
    # Trip-A-Tron and Colourspace ST (tripatron.exe, the same machine)
    trip = os.path.join(B, 'lightsynth', 'Trip-A-Tron', 'tripatron.exe')
    stick = ' '.join(f'--press={1700 + 100 * i}:gl{deg}@0.8:90' for i, deg in enumerate(range(0, 360, 45)))
    for name, prog, presses in (('trip_a_tron', 'TRIP.PRG', '--press=1500:mleft:5 --press=1600:ga:5 ' + stick),
                                ('colourspace_st', 'YAK.PRG', '--press=1500:ga:5 ' + stick)):
        a, s = shot_args(name, (2150, 2600, 3050, 3490) if name == 'colourspace_st' else (2100, 2490))   # (Colourspace ST: drawn late;
        # four pictures over 22 s: its performer picks moves at random to the music - "Stillness" draws nothing for a
        # while; without the music it draws next to nothing)
        c.append(Check(name, name, [trip, '--headless', '--program=' + prog, ud(name), '--log=' + o('logs', name + '.log'),
                                    '--music=' + test_music(), *presses.split(),
                                    '--frames=' + ('3500' if name == 'colourspace_st' else '2500')] + a, s, log_arg=True,
                       exact=True if name == 'trip_a_tron' else None,
                       # (Colourspace ST starts on a random preset; some - preset 7, symmetry V, shape A - draw nothing
                       # for 20 s and more while its performer plays on: about one run in four. Its program is the
                       # Lightsynth Collection's - noted for there. Here: it ran to the end without a crash.)
                       may_blank=name == 'colourspace_st'))
    # Defender 2000 (d2k.exe on its Virtual Jaguar)
    a, s = shot_args('defender_2000', (600, 1990))
    c.append(Check('defender_2000', 'defender_2000',
                   [os.path.join(B, 'd2k.exe'), os.path.join(ROOT, 'Atari', 'Defender 2000 (1996).jag'), '--headless',
                    '--frames=2000', ud('defender_2000'), '--press=900:b', '--press=1100:b', '--press=1300:b'] + a, s))
    # ... and its Plazma Pong, a second player joining at 1200 (their paddle up, the score from 0 - 0)
    g, gs = shot_args('hidden_gridrunner', (1000, 1400))
    a, s = shot_args('plazma_pong', (1190, 1400))
    c.append(Check('plazma_pong', 'defender_2000',
                   [os.path.join(B, 'd2k.exe'), os.path.join(ROOT, 'Atari', 'Defender 2000 (1996).jag'), '--headless',
                    '--plazma-pong', '--frames=1410', ud('plazma_pong'), '--press2=1200:up:60'] + a, s))
    # ... and straight into Classic (the museum's Defender cabinet)
    a, s = shot_args('classic_defender', (1000, 1490))
    c.append(Check('hidden_gridrunner', 'defender_2000',   # (d2k_hidden.cpp)
                   [os.path.join(B, 'd2k.exe'), os.path.join(ROOT, 'Atari', 'Defender 2000 (1996).jag'), '--headless',
                    '--gridrunner', '--frames=1410', ud('hidden_gridrunner'), '--press=1100:b:200'] + g, gs))
    c.append(Check('classic_defender', 'defender_2000',
                   [os.path.join(B, 'd2k.exe'), os.path.join(ROOT, 'Atari', 'Defender 2000 (1996).jag'), '--headless',
                    '--classic', '--frames=1500', ud('classic_defender')] + a, s))
    # Super Gridrunner (sgr.exe: ST, Amiga)
    for ed, extra in (('st', []), ('amiga', ['--amiga'])):
        n = 'super_gridrunner_' + ed
        a, s = shot_args(n, (2390,))
        c.append(Check('super_gridrunner/' + ed, 'super_gridrunner',
                       [os.path.join(B, 'sgr.exe'), '--headless', *extra, '--frames=2400', ud(n),
                        '--log=' + o('logs', n + '.log'), '--press=900:ga:5', '--press=1200:ga:5'] + a, s, log_arg=True))
    # The light synths (Lightsynth fold)
    # (instruments: nothing on the screen until they are played - a beat to listen to, the stick moved round)
    music = '--music=' + test_music()
    moves = [f'--joy={300 + 120 * i}:{d}:100' for i, d in enumerate('r d l u rd lu f r'.split())]
    for name, exe, play in (('psychedelia', 'psychedelia.exe', moves), ('colourspace', 'colourspace.exe', moves),
                            ('vlm', 'vlm.exe', []), ('vlm2', 'vlm2.exe', [])):
        a, s = shot_args(name, (700, 1490))
        c.append(Check(name, name, [os.path.join(B, 'lightsynth', exe), '--headless', '--frames=1500', ud(name),
                                    music, *play] + a, s, exact=True if name == 'vlm' else None))   # (the rest follow the music's timing)
    # The Tempest Collection's programs (tools/tempest/smoke_test.py's checks)
    t = os.path.join(B, 'tempest')
    jag = os.path.join(ROOT, 'Tempest', 'Tempest 2000 (1994).jag')
    a, s = shot_args('t2k_jaguar', (2290,))
    c.append(Check('t2k/jaguar', 't2k', [os.path.join(t, 't2k.exe'), jag, '--headless', '--frames=2300', ud('t2k'),
                                         '--set=remaster=0', *[f'--press={f}:b' for f in (400, 600, 800, 1000, 1500)]] + a,
                   s, expect=('loaded',), timeout=900, min_lit=0.10))
    a, s = shot_args('txk_vita', (1890,))
    c.append(Check('txk/vita', 'txk', [os.path.join(t, 'txk.exe'), '--headless', '--frames=1900', ud('txk')] + a, s,
                   timeout=900, exact=False))
    # its Direct3D shaders are built in: the made file must match the sources (tools/tempest/t2kn_shaders.py)
    c.append(Check('t2k/shaders', 't2k_native', [sys.executable, '-I', os.path.join(ROOT, 'tools', 'tempest', 't2kn_shaders.py'),
                                                 '--check'], [], expect=('all built in',)))
    for g in ('t2k/native', 't2500'):
        n = g.replace('/', '_')
        pic = o('shots', n + '@win1800.bmp')
        env = {'T2KN_WINDOW': '960x720', 'T2KN_WINSHOT': '1800:' + pic,
               'T2KN_PRESS': ','.join(f'{150 * i}:fire' for i in range(1, 13))}
        c.append(Check(g, g.split('/')[0], [os.path.join(t, 't2k_native.exe'), jag, ud(n), '--quit-after=45']
                       + (['--t2500'] if g == 't2500' else []), [('win1800', pic)], expect=('winshot 1800',),
                       min_lit=0.10, exact=None if g == 't2500' else False, window=True, env=env))
    pic = o('shots', 't3k@win3700.bmp')
    c.append(Check('t3k', 't3k', [os.path.join(t, 't3k.exe'), '--check', '--fine-check-limit=600', '--winsize=960x720',
                                  ud('t3k'), '--winshot=3700:' + pic], [('win3700', pic)],
                   expect=('Native selected level',), min_lit=0.08, exact=False, window=True))
    # The launcher itself, in each view, on Gridrunner, with a score log made here (its best shown: lscores::Look)
    folder = o('ud', 'launcher_scores')
    os.makedirs(folder, exist_ok=True)
    with open(os.path.join(folder, 'scores.tsv'), 'w', newline='\n') as f:
        f.write('a\t1798300000\tgridrunner_c64_native\t\t2600\t\tenhanced\nb\t1798310000\tgridrunner_vic20_native\t\t940\t\tenhanced\n'
                'c\t1798320000\tgridrunner_vic20_native\t\t4540\t\tenhanced\nb\t1798310000\tgridrunner_vic20_native\t\t9400\t\tenhanced,state\n'
                'd\t1798330000\t3d_labyrinth_vic20_native\tmaze 4\t95\t\tenhanced,time\ne\t1798340000\t3d_labyrinth_vic20_native\tmaze 4\t50\t\tenhanced,time\n'
                'f\t1798350000\tlaser_zone_c64_native\t\t700\tPlayer 2\tenhanced\ng\t1798350000\tlaser_zone_c64_native\t\t900\t\tenhanced\n')
    for view in ('grid', 'mosaic', 'list'):
        pic = o('shots', f'launcher_{view}@90.bmp')
        c.append(Check('launcher/' + view, None, [os.path.join(B, 'llamasoft.exe'), '--set=view=' + view, '--userdata=' + folder,
                                                  '--set=shelf=all', '--select=8', '--set=fullscreen=0', '--shot=' + pic], [('90', pic)],
                       min_lit=0.05, exact=False, window=True))
    # a game's documents, from the list: Gridrunner's instruction sheet, its second page
    pic = o('shots', 'launcher_documents@90.bmp')
    c.append(Check('launcher/documents', None, [os.path.join(B, 'llamasoft.exe'), '--set=view=list', '--set=shelf=all',
                                                '--set=fullscreen=0', '--select=8', '--script=20:d,30:a,50:rb', '--shot=' + pic],
                   [('90', pic)], expect=('id gridrunner ', 'page 2/2 zoom 1.00 shown'), min_lit=0.2, exact=False, window=True))
    # the high scores (Back > High scores, H), on a score log made here: Gridrunner's, then its second board
    pic = o('shots', 'launcher_scores@90.bmp')
    c.append(Check('launcher/scores', None, [os.path.join(B, 'llamasoft.exe'), '--userdata=' + folder, '--set=fullscreen=0',
                                             '--set=shelf=all', '--select=8', '--script=30:h,50:right', '--shot=' + pic], [('90', pic)],
                   expect=('gridrunner board 2/2 VIC-20, Enhanced: rows 2 first 9,400',), min_lit=0.01, exact=False, window=True))
    # the pad's Y held: the high scores; let go at once: a favourite
    pic = o('shots', 'launcher_hold_y@90.bmp')
    c.append(Check('launcher/hold-y', None, [os.path.join(B, 'llamasoft.exe'), '--userdata=' + o('ud', 'launcher_hold_y'), '--set=fullscreen=0',
                                             '--set=shelf=all', '--select=8', '--script=30:pady+,330:pady-', '--shot=' + pic], [('90', pic)],
                   expect=('high scores: gridrunner',), min_lit=0.01, exact=False, window=True))
    for k in '123':
        c.append(Check('scores8/' + k, None, [sys.executable, '-I', os.path.join(ROOT, 'tools', 'score_check.py'),
                                              '--part=' + k + '/3', '--jobs=5'], [], expect=('\n0 of ',)))
    c.append(Check('scores_online', None, [sys.executable, '-I', os.path.join(ROOT, 'tools', 'scores_online_check.py')], [],
                   expect=('\n0 wrong',)))
    # the credits page (Back > Credits; res/credits.txt), its top and its end
    for part, at in (('top', '0'), ('end', '99999')):
        pic = o('shots', f'launcher_credits-{part}@90.bmp')
        c.append(Check('launcher/credits-' + part, None, [os.path.join(B, 'llamasoft.exe'), '--credits=' + at,
                                                        '--set=fullscreen=0', '--shot=' + pic], [('90', pic)],
                       min_lit=0.02, exact=False, window=True))
    # The Deck: Proton told to load our helpers (src/wine_prefix.*), on a made-up Steam folder
    c.append(Check('launcher/proton', None, [os.path.join(B, 'wine_prefix_test.exe'), OUT], [], expect=('0 wrong',)))
    c.append(Check('launcher/update', None, [sys.executable, '-I', os.path.join(ROOT, 'tools', 'update_check.py'),
                                             os.path.join(OUT, 'update')], [], expect=('0 wrong',)))
    # The museum: every place its warps go to, on an empty save (its window off the screen)
    walk = os.path.join(OUT, 'ud', 'museum')
    c.append(Check('museum/walk', None, [os.path.join(ROOT, 'third_party', 'godot', 'Godot_v4.8-stable_win64_console.exe'),
                                         '--path', os.path.join(ROOT, 'src', 'museum'), '--',
                                         '--x=nointro,smokewalk,walkcheck,novsync,win1280x800,aside', '--quit-after=999999',
                                         '--userdata=' + walk],
                   [(str(i), os.path.join(walk, 'walk', f'{i:02d}.png')) for i in range(walk_places())],
                   min_lit=0.004, exact=False, window=True, judge=walk_judge, golden=False))   # (the Tower is dark: 1.8 % lit)
    # ... the ways out of a game (leave_check.gd), with a pretend pad
    c.append(Check('museum/leave', None, [os.path.join(ROOT, 'third_party', 'godot', 'Godot_v4.8-stable_win64_console.exe'),
                                          '--path', os.path.join(ROOT, 'src', 'museum'), '--',
                                          '--x=nointro,prompts,leavecheck,win1280x800,aside', '--quit-after=999999',
                                          '--userdata=' + os.path.join(OUT, 'ud', 'museum_leave')],
                   [], window=True, expect=('leavecheck: 0 wrong',)))
    # ... Neon in the holodeck has the whole pad (neon_pad_check.gd)
    c.append(Check('museum/neonpad', None, [os.path.join(ROOT, 'third_party', 'godot', 'Godot_v4.8-stable_win64_console.exe'),
                                            '--path', os.path.join(ROOT, 'src', 'museum'), '--',
                                            '--x=nointro,warp23,holosynth5,holoneon,win1280x800,aside', '--quit-after=999999',
                                            '--userdata=' + os.path.join(OUT, 'ud', 'museum_neonpad')],
                   [], window=True, expect=('neonpad: 0 wrong',)))
    # ... VLM-2's triggers (hold, freeze) wherever it is played (vlm2_pad_check.gd)
    for name, x in (('theatre', 'warp23,holosynth1'), ('zone', 'warp9'), ('tunnel', 'warp11')):
        c.append(Check('museum/vlm2_' + name, None, [os.path.join(ROOT, 'third_party', 'godot', 'Godot_v4.8-stable_win64_console.exe'),
                                                     '--path', os.path.join(ROOT, 'src', 'museum'), '--',
                                                     f'--x=nointro,{x},vlm2pad,win1280x800,aside', '--quit-after=999999',
                                                     '--userdata=' + os.path.join(OUT, 'ud', 'museum_vlm2_' + name)],
                       [], window=True, expect=('vlm2pad: 0 wrong',)))
    # ... and the old light synths the whole pad, keyboard and mouse (synth_keys_check.gd)
    for name, n in (('trip', 2), ('cspace', 3), ('psy', 4)):
        c.append(Check('museum/keys_' + name, None, [os.path.join(ROOT, 'third_party', 'godot', 'Godot_v4.8-stable_win64_console.exe'),
                                                     '--path', os.path.join(ROOT, 'src', 'museum'), '--',
                                                     f'--x=nointro,warp23,holosynth{n},holokeys,win1280x800,aside', '--quit-after=999999',
                                                     '--userdata=' + os.path.join(OUT, 'ud', 'museum_keys_' + name)],
                       [], window=True, expect=('synthkeys: 0 wrong',)))
    # ... and left by its own menu's "Return to launcher": put down, not started again (synth_quit_check.gd)
    c.append(Check('museum/synth_quit', None, [os.path.join(ROOT, 'third_party', 'godot', 'Godot_v4.8-stable_win64_console.exe'),
                                               '--path', os.path.join(ROOT, 'src', 'museum'), '--',
                                               '--x=nointro,warp23,holosynth4,holoquitmenu,win1280x800,aside', '--quit-after=999999',
                                               '--userdata=' + os.path.join(OUT, 'ud', 'museum_synth_quit')],
                   [], window=True, expect=('synthquit: 0 wrong',)))
    # the rooms' music goes on to the next track (music_check.gd; no window)
    c.append(Check('museum/next_track', None, [os.path.join(ROOT, 'third_party', 'godot', 'Godot_v4.8-stable_win64_console.exe'),
                                               '--headless', '--path', os.path.join(ROOT, 'src', 'museum'), '--max-fps', '60',
                                               'res://music_check.tscn', '--', '--dir=' + os.path.join(OUT, 'ud', 'next_track')],
                   [], expect=('next_track: ok',)))
    # ... the theatre's views and its Lightshow (theatre_check.gd)
    c.append(Check('museum/theatre', None, [os.path.join(ROOT, 'third_party', 'godot', 'Godot_v4.8-stable_win64_console.exe'),
                                            '--path', os.path.join(ROOT, 'src', 'museum'), '--',
                                            '--x=nointro,warp23,holosynth0,theatrecheck,thclean,win1280x800,aside', '--quit-after=999999',
                                            '--userdata=' + os.path.join(OUT, 'ud', 'museum_theatre')],
                   [], window=True, expect=('theatrecheck: 0 wrong',)))
    c.append(Check('museum/theatre_air', None, [os.path.join(ROOT, 'third_party', 'godot', 'Godot_v4.8-stable_win64_console.exe'),
                                            '--path', os.path.join(ROOT, 'src', 'museum'), '--',
                                            '--x=nointro,warp23,holosynth0,theatrecheck,thair,thclean,win1280x800,aside', '--quit-after=999999',
                                            '--userdata=' + os.path.join(OUT, 'ud', 'museum_theatre_air')],
                   [], window=True, expect=('theatrecheck: 0 wrong',)))
    c.append(Check('museum/theatre_mix', None, [os.path.join(ROOT, 'third_party', 'godot', 'Godot_v4.8-stable_win64_console.exe'),
                                            '--path', os.path.join(ROOT, 'src', 'museum'), '--',
                                            '--x=nointro,warp23,holosynth0,theatrecheck,thmix,thclean,win1280x800,aside', '--quit-after=999999',
                                            '--userdata=' + os.path.join(OUT, 'ud', 'museum_theatre_mix')],
                   [], window=True, expect=('theatrecheck: 0 wrong',)))
    # ... Heart of Neon on its screen (heart_film_check.gd): the trailer; the film, if a copy is in quarantine\heartofneon
    for part, name in (('trailer1', 'trailer'), ('filmonly', 'film')):
        if name == 'film' and not os.path.isdir(os.path.join(ROOT, 'quarantine', 'heartofneon')): continue
        c.append(Check('museum/' + name, None, [os.path.join(ROOT, 'third_party', 'godot', 'Godot_v4.8-stable_win64_console.exe'),
                                                '--path', os.path.join(ROOT, 'src', 'museum'), '--',
                                                '--x=nointro,warp23,filmcheck,' + part + ',thclean,win1280x800,aside', '--quit-after=999999',
                                                '--userdata=' + os.path.join(OUT, 'ud', 'museum_' + name)],
                       [], window=True, expect=('filmcheck: 0 wrong',)))
    # ... the lawn mown out: the next garden (tools/museum/lawn_check.py)
    c.append(Check('museum/lawn', None, [sys.executable, '-I', os.path.join(ROOT, 'tools', 'museum', 'lawn_check.py'), '0', '2'],
                   [], window=True, expect=('lawncheck: 0 wrong',)))
    # ... and in a headset, as far as that goes without one: the hall and the menus in two views
    vr = os.path.join(OUT, 'ud', 'museum_vr')
    names = ['wall', 'turned', 'lawn_side', 'playing', 'after', 'menu', 'guide', 'about', 'mowing']
    c.append(Check('museum/vr', None, [os.path.join(ROOT, 'third_party', 'godot', 'Godot_v4.8-stable_win64_console.exe'),
                                       '--xr-mode', 'on', '--path', os.path.join(ROOT, 'src', 'museum'), '--',
                                       '--x=vrsim,vrtour,vrcheck,vrbig,nointro,prompts,win1280x720,aside,warp1',
                                       '--userdata=' + vr],
                   [(n, os.path.join(vr, f'{i:02d}_{n}_vr.jpg')) for i, n in enumerate(names)],
                   min_lit=0.02, exact=False, window=True, judge=vr_judge, golden=False))
    return c


def test_music():
    """A made-up beat (120 bpm: a thump and a rising tone, 30 s) for the light synths to listen to."""
    import math
    import struct
    import wave
    p = o('music.wav')
    if not os.path.exists(p):
        rate, frames = 44100, []
        for i in range(rate * 30):
            t = i / rate
            beat = t % 0.5
            v = math.sin(2 * math.pi * 60 * t) * math.exp(-beat * 18) * 0.8
            v += math.sin(2 * math.pi * (220 + 110 * (t % 4)) * t) * 0.25
            s = int(max(-1, min(1, v)) * 30000)
            frames.append(struct.pack('<hh', s, s))
        with wave.open(p, 'wb') as w:
            w.setnchannels(2)
            w.setsampwidth(2)
            w.setframerate(rate)
            w.writeframes(b''.join(frames))
    return p


def blank(img):
    """True when the picture is one flat colour (nothing drawn), however bright."""
    from PIL import ImageStat
    return max(ImageStat.Stat(img).stddev) < 1.0


def lit(img):
    h = img.convert('L').histogram()
    return sum(h[24:]) / max(1, sum(h))


def golden_path(check, label):
    return os.path.join(GOLDEN, f'{check.name.replace("/", "_")}@{label}.png')


def compare(check, label, path):
    """'SAME' / 'CHANGED n%' / 'NEW' (and a diff picture), with the picture's lit share."""
    from PIL import Image, ImageChops
    img = Image.open(path).convert('RGB')
    share = -1.0 if blank(img) else lit(img)   # (-1: one flat colour, nothing drawn)
    if not check.golden:
        return share, 'DRAWN'
    g = golden_path(check, label)
    if not os.path.exists(g):
        return share, 'NEW'
    ref = Image.open(g).convert('RGB')
    if check.exact is None:   # (pictures that follow the music's timing: only that something is drawn)
        return share, 'DRAWN'
    if not check.exact:
        ls = lit(ref)
        return share, 'SAME' if abs(ls - share) < 0.05 else f'CHANGED (lit {ls:.0%} -> {share:.0%})'
    if ref.size != img.size:
        return share, f'CHANGED (size {ref.size} -> {img.size})'
    diff = ImageChops.difference(ref, img)
    if not diff.getbbox():
        return share, 'SAME'
    n = diff.convert('L').point(lambda v: 255 if v else 0).histogram()[255]
    mask = diff.convert('L').point(lambda v: 255 if v else 0)
    out = img.copy()   # the changed pixels in magenta
    out.paste((255, 0, 255), mask=mask)
    out.save(o('shots', f'{check.name.replace("/", "_")}@{label}.diff.png'))
    return share, f'CHANGED ({n / (img.size[0] * img.size[1]):.2%} of pixels)'


def run(check):
    for _, p in check.shots:
        if os.path.exists(p):
            os.remove(p)
    log = o('logs', check.name.replace('/', '_') + ('.out' if check.log_arg else '.log'))
    t0 = time.time()
    note, ok = '', True
    try:
        with open(log, 'w') as f:
            r = subprocess.run(check.cmd, stdout=f, stderr=subprocess.STDOUT, cwd=ROOT, timeout=check.timeout,
                               env=dict(os.environ, **NO_PADS, **(check.env or {})))
        code = r.returncode
    except subprocess.TimeoutExpired:
        code, ok, note = None, False, f'timed out after {check.timeout} s'
    text = ''
    for p in dict.fromkeys((log, o('logs', check.name.replace('/', '_') + '.log'))):   # (the same file but with log_arg)
        if os.path.exists(p):
            text += open(p, errors='replace').read()
    if ok and code not in (0, None):
        ok, note = False, f'exit code {code}'
    if ok and re.search(r'CRASH|unhandled exception|Assertion failed', text):
        ok, note = False, 'crashed'
    if ok and (m := re.search(r'ended after (\d+) frames', text)) and check.cmd and any(
            a.startswith('--frames=') and int(m.group(1)) < int(a[9:]) for a in check.cmd):
        ok, note = False, f'ended early at frame {m.group(1)}'
    for e in check.expect:
        if ok and e not in text:
            ok, note = False, f'never said "{e}"'
    if ok and check.judge:
        ok, note = check.judge(text)
    pics = []
    for label, p in check.shots:
        if not os.path.exists(p):
            if ok:
                ok, note = False, f'no picture {label}'
            pics.append((label, p, None, 'MISSING'))
            continue
        share, verdict = compare(check, label, p)
        if share < 0 and check.exact is None:
            pass   # (a picture that follows the music may be blank at that moment: judged below, all of them)
        elif share < 0 and ok:
            ok, note = False, f'picture {label} blank (one colour)'
        elif share < check.min_lit and ok:
            ok, note = False, f'picture {label} nearly black ({share:.1%} lit)'
        pics.append((label, p, share, verdict))
    if ok and check.exact is None and not check.may_blank and pics and all(sh is not None and sh < 0 for _, _, sh, _ in pics):
        ok, note = False, 'every picture blank (one colour)'
    return check, ok, note, pics, time.time() - t0


def sheet(results):
    from PIL import Image, ImageDraw
    cells = [(c.name + '@' + label, p) for c, _, _, pics, _ in results for label, p, share, _ in pics if share is not None]
    if not cells:
        return
    w, h, cols = 320, 240, 8
    rows = (len(cells) + cols - 1) // cols
    s = Image.new('RGB', (w * cols, (h + 14) * rows), (20, 20, 20))
    d = ImageDraw.Draw(s)
    for i, (label, p) in enumerate(cells):
        x, y = (i % cols) * w, (i // cols) * (h + 14)
        im = Image.open(p).convert('RGB')
        im.thumbnail((w, h))
        s.paste(im, (x + (w - im.size[0]) // 2, y + 14 + (h - im.size[1]) // 2))
        d.text((x + 2, y + 1), label[:52], fill=(230, 230, 230))
    s.save(o('sheet.png'))


def bless(names):
    """The last run's pictures become the approved ones."""
    os.makedirs(GOLDEN, exist_ok=True)
    from PIL import Image
    n = 0
    for f in sorted(os.listdir(o('shots'))):
        if not f.endswith('.bmp'):
            continue
        stem = f[:-4]
        if names and not any(x in stem for x in names):
            continue
        Image.open(o('shots', f)).convert('RGB').save(os.path.join(GOLDEN, stem + '.png'))
        n += 1
    print(f'{n} pictures approved (tests\\golden)')


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--only', default='')
    ap.add_argument('--all', action='store_true')
    ap.add_argument('--since', default='')
    ap.add_argument('--windows', action='store_true')
    ap.add_argument('--bless', nargs='*')
    ap.add_argument('--twice', action='store_true')
    ap.add_argument('--jobs', type=int, default=max(2, (os.cpu_count() or 4) // 2))
    a = ap.parse_args()
    if a.bless is not None:
        bless(a.bless)
        return 0
    progs = ALL
    if not a.all and not a.only:   # (the programs the changes touch)
        files = changed_files(a.since)
        progs, why = affected(files)
        if not files:
            print('nothing changed' + (f' since {a.since}' if a.since else ' since the last commit') +
                  ' (--since REV: changes since a commit; --all: everything)')
            return 0
        if progs != ALL and not progs:
            print(f'{len(files)} changed files, none a program with a check - nothing to run (--all: everything)')
            return 0
        print('changes touch: ' + ('everything' if progs == ALL else ', '.join(sorted(progs))))
        for w in why[:12]:
            print('  ' + w)
        if len(why) > 12:
            print(f'  ... and {len(why) - 12} more')
    if os.path.isdir(OUT):
        shutil.rmtree(OUT)
    for d in ('ud', 'shots', 'logs'):
        os.makedirs(o(d), exist_ok=True)

    versions = retro8_versions()
    checks = make_checks(versions)
    tile_list = tiles()
    # coverage
    covered = {c.tile for c in checks} | {vid for vid, _, _ in versions if vid not in SKIP_VERSION}
    v_tiles = {vid: t for t, _, _, vs in tile_list for vid in vs}
    uncovered, skipped = [], []
    for tid, kind, target, vs in tile_list:
        if kind == 'versions':
            missing = [v for v in vs if v not in covered]
            if missing:
                uncovered.append(f'{tid} ({", ".join(missing)})')
        elif tid in covered:
            continue
        elif kind in ('steam', 'link', 'notyet'):
            skipped.append(f'{tid}: {kind}')
        elif tid in SKIP:
            skipped.append(f'{tid}: {SKIP[tid]}')
        elif any(tid.startswith(p) for p in SKIP_PREFIX):
            skipped.append(f'{tid}: {next(r for p, r in SKIP_PREFIX.items() if tid.startswith(p))}')
        else:
            uncovered.append(tid)

    if a.only:
        want = a.only.split(',')
        checks = [c for c in checks if any(w in c.name for w in want)]
    if progs != ALL:   # (only the touched programs' checks - their window checks too: nothing else tests them)
        checks = [c for c in checks if program_of(c) in progs]
    elif not a.windows:
        checks = [c for c in checks if not c.window]
    sub = progs != ALL or a.only   # (part of the collection: the coverage report is the full run's)
    print(f'{len(checks)} checks, {a.jobs} at a time', flush=True)

    results = []
    with ThreadPoolExecutor(max_workers=a.jobs) as ex:
        heads = [c for c in checks if not c.window]
        for r in ex.map(run, heads):
            results.append(r)
            print(line(r), flush=True)
    for c in checks:   # windows: one at a time
        if c.window:
            r = run(c)
            results.append(r)
            print(line(r), flush=True)

    flaky = []
    if a.twice:
        first = {c.name: [p for _, p, _, _ in pics] for c, _, _, pics, _ in results}
        keep = {}
        for c, _, _, pics, _ in results:
            for label, p, share, _ in pics:
                if share is not None:
                    keep[p] = open(p, 'rb').read()
        with ThreadPoolExecutor(max_workers=a.jobs) as ex:
            for c, ok, note, pics, _ in ex.map(run, [c for c in checks if not c.window]):
                for label, p, share, _ in pics:
                    if p in keep and (not os.path.exists(p) or open(p, 'rb').read() != keep[p]):
                        flaky.append(f'{c.name}@{label}')

    sheet(results)
    report = [line(r) for r in results]
    failed = [r for r in results if not r[1]]
    changed = [f'{r[0].name}@{label}: {v}' for r in results for label, _, _, v in r[3] if v.startswith('CHANGED')]
    new = sum(1 for r in results for *_, v in r[3] if v == 'NEW')
    report += ['', f'{len(results) - len(failed)} passed, {len(failed)} failed; {len(changed)} pictures changed, '
               f'{new} new (no approved picture yet)']
    if changed:
        report += ['changed:'] + ['  ' + x for x in changed]
    if flaky:
        report += ['not the same twice (compare loosely):'] + ['  ' + x for x in flaky]
    report += ['', f'coverage: {len(tile_list)} tiles, {len(versions)} retro8 versions']
    report += ['UNCOVERED: ' + x for x in uncovered] or ['every tile has a check or a reason']
    if not sub:
        report += ['skipped: ' + x for x in skipped]
        report += [f'skipped: {v} (retro8): {why}' for v, why in SKIP_VERSION.items()]
    open(o('report.txt'), 'w').write('\n'.join(report) + '\n')
    print('\n'.join(report[len(results):]))
    print(f'(report: logs\\smokeall\\report.txt, pictures: logs\\smokeall\\sheet.png)')
    return 1 if failed or uncovered else 0


def line(r):
    c, ok, note, pics, secs = r
    v = ', '.join(f'{label} {verdict}' for label, _, _, verdict in pics)
    return f'{"ok  " if ok else "FAIL"} {c.name:36s} {secs:5.0f}s  {note or v}' + (f'  [{v}]' if note and v else '')


if __name__ == '__main__':
    sys.exit(main())
