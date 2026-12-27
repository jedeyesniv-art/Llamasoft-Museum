"""The arcade's films (src/museum/arcade.gd): each working cabinet's attract mode, with its sound, played on its screen
while nobody plays it. Owner 2026-12-17: "Let's also make a video for them to play as an attract mode so it's lively
when we go in, with sound too". IT STARTS THE GAMES (the museum's copies, Museum\\vr - Steam must be running): ask the
owner first.

For each game: build\\vrexhibit\\proc_audio.exe records the game's own sound (Windows' process loopback) while the
museum (--x=warp24,nointro,arcfilmN) saves its pictures, 30 a second by the clock, over its stretch (arcade.gd
FILM_WINDOW) -> Museum\\film\\arcade_<id>\\; then the sound is cut to the pictures (start.txt and the recording's .txt:
the wall clock of each) -> Museum\\loops\\arcade_<id>.wav, and Godot writes the pictures as Museum\\loops\\arcade_<id>.ogv
(src/museum/film.tscn --forward). Never shipped (the player's own games).

The films are 640 x 360 (seen across the room; played, the game's own picture is on the screen): three of them at
1280 x 720 cost the museum's frames (Theora decoding: 95% of frames 14.7 ms, not 8.3).

    python -I tools/museum/film_arcade.py [akka] [irobot] [polybius] [pong] [defender] [--encode-only]   (none: all five)
"""
import os, subprocess, sys, time, wave
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
GODOT = os.path.join(ROOT, 'third_party', 'godot', 'Godot_v4.8-stable_win64_console.exe')
GAMES = {'akka': (0, 'Project-A.exe'), 'irobot': (1, 'Project-I.exe'), 'polybius': (2, 'Polybius.exe'),
         'pong': (3, 'd2k.exe'),   # (Plazma Pong: Defender 2000's, d2k.exe --plazma-pong - not a Steam game)
         'defender': (4, 'd2k.exe')}   # (Classic Defender: d2k.exe --classic)
FPS = 30
SIZE = {'pong': (480, 360), 'defender': (480, 360)}   # (the films' size: 640 x 360, Plazma Pong's 4:3 picture 480 x 360 - never stretched)


def film(gid, encode_only):
    n, exe = GAMES[gid]
    frames = os.path.join(ROOT, 'Museum', 'film', 'arcade_' + gid)
    raw = frames + '.wav'
    loops = os.path.join(ROOT, 'Museum', 'loops')
    os.makedirs(loops, exist_ok=True)
    if not encode_only: record(gid, n, exe, frames, raw)
    encode(gid, frames, raw, loops)


def record(gid, n, exe, frames, raw):
    if os.path.exists(os.path.join(frames, 'done.txt')): os.remove(os.path.join(frames, 'done.txt'))   # (an earlier run's)
    log = open(os.path.join(ROOT, 'logs', 'film_arcade_%s.txt' % gid), 'w')
    audio = subprocess.Popen([os.path.join(ROOT, 'build', 'vrexhibit', 'proc_audio.exe'), '--exe=' + exe, '--seconds=200',
                              '--out=' + raw, '--wait=120'], stdout=log, stderr=subprocess.STDOUT)
    museum = subprocess.Popen([GODOT, '--path', os.path.join(ROOT, 'src', 'museum'), '--', '--x=warp24,nointro,aside,arcfilm%d' % n,
                               '--quit-after=100000', '--userdata=' + os.path.join(ROOT, 'logs', 'film_arcade')],
                              stdout=log, stderr=subprocess.STDOUT)
    done = os.path.join(frames, 'done.txt')
    t0 = time.time()
    while time.time() - t0 < 400 and museum.poll() is None and not os.path.exists(done): time.sleep(0.5)
    # (the console exe starts the museum as its child: the tree closed, or the museum stayed open when a film failed;
    # the game goes when the museum's link does)
    subprocess.run(['taskkill', '/F', '/T', '/PID', str(museum.pid)], capture_output=True)
    museum.wait()
    try:
        audio.wait(timeout=60)
    except subprocess.TimeoutExpired:
        audio.kill()
    if not os.path.exists(done): sys.exit('%s: no film (logs\\film_arcade_%s.txt)' % (gid, gid))


def encode(gid, frames, raw, loops):
    W, H = SIZE.get(gid, (640, 360))
    log = open(os.path.join(ROOT, 'logs', 'film_arcade_%s_encode.txt' % gid), 'w')
    shots = sorted(f for f in os.listdir(frames) if f.startswith('film_'))
    # the sound cut to the pictures
    lag = (int(open(os.path.join(frames, 'start.txt')).read()) - int(open(raw + '.txt').read())) / 1000.0
    w = wave.open(raw)
    rate, ch = w.getframerate(), w.getnchannels()
    w.setpos(int(lag * rate))
    data = w.readframes(int(len(shots) / FPS * rate))
    out = wave.open(os.path.join(loops, 'arcade_%s.wav' % gid), 'wb')
    out.setnchannels(ch)
    out.setsampwidth(2)
    out.setframerate(rate)
    out.writeframes(data)
    out.close()
    # the pictures as a film (an override.cfg for this encode only: the writer's window the frames' size)
    override = os.path.join(ROOT, 'src', 'museum', 'override.cfg')
    open(override, 'w').write('[display]\nwindow/size/viewport_width.movie=%d\nwindow/size/viewport_height.movie=%d\n'
                              'window/size/viewport_width=%d\nwindow/size/viewport_height=%d\n\n[editor]\n'
                              'movie_writer/video_quality=0.85\nmovie_writer/ogv/encoding_speed=0\nmovie_writer/ogv/keyframe_interval=30\n' % (W, H, W, H))
    try:
        subprocess.run([GODOT, '--path', os.path.join(ROOT, 'src', 'museum'), 'res://film.tscn', '--resolution', '%dx%d' % (W, H),
                        '--write-movie', os.path.join(loops, 'arcade_%s.ogv' % gid), '--fixed-fps', str(FPS), '--',
                        '--frames=' + frames, '--forward'], stdout=log, stderr=subprocess.STDOUT, check=True)
    finally:
        os.remove(override)
    print('%-9s %d pictures (%.1f s), the sound %.1f s in -> Museum\\loops\\arcade_%s.ogv + .wav'
          % (gid, len(shots), len(shots) / FPS, lag, gid))


only = '--encode-only' in sys.argv
for g in [a for a in sys.argv[1:] if not a.startswith('--')] or list(GAMES):
    film(g, only)
