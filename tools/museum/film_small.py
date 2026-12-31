"""The Tempest Zone's films made small for the Steam Deck -> Museum\\loops\\small\\<name>.ogv (room4.gd, station.gd take
them on the Deck: Paths.film). Godot decodes a film on the museum's main thread, every frame of it whatever the frame
rate: the Zone's four full-size films took 33-44 ms of each Deck frame (owner 2026-12-21, the Deck's performance log;
4.3 ms on the PC). Each is played through once by src/museum/film.tscn --ogv under Godot's movie writer at the new size,
30 a second (the arcade's films were made 640 x 360 at 30 for the same reason - film_arcade.py).

THE HALL'S TOO (owner 2026-12-21: "the main room needs attention next for framerate. We start around 60 but in the
middle of the room I get around 40"; "The Sheep corridor dips to around 20 when I first go into it" - its log: the
films 9-22 ms a frame): every screen's loop (Museum\\loops\\<game id>.ogv, record.bat: 640 x 480 at 60; the Gridrunner
wall's 960 x 720; the Sheep corridor's 1440 x 1080) at 30 a second, at most 960 wide; the second room's Colourspace
wall at 25. screen.gd / room2.gd take them on the Deck (their sound from the full film's own .ogg).

    python -I tools/museum/film_small.py [name ...]   (none: all of them; one already made and newer is kept)
"""
import os, subprocess, sys
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
GODOT = os.path.join(ROOT, 'third_party', 'godot', 'Godot_v4.8-stable_win64_console.exe')
FPS = 30
TO_PHONE = '--phone' in sys.argv[1:]
NAMES = [a for a in sys.argv[1:] if a != '--phone']
FILMS = {   # name: the small size (half each way; never stretched - the same shape as the full film)
    't2k_logo': (1008, 432),      # 2016 x 864 at 60
    't4k_logo': (640, 360),       # 1280 x 720 at 60
    't3k_logo': (640, 360),       # 1280 x 720 at 30
    't2k_attract': (640, 480),    # 640 x 480 at 60: the size kept (the Jaguar's picture on the TV), the rate halved
    'colourspace_wall': (960, 540, 25),   # 1280 x 720 at 50 (its light: colourspace_wall.txt, by the film's time)
    'neonrev_25': (960, 540),     # 1920 x 1080 at 30: the corridor's video wall (its light: .light.json, by time)
    'space_giraffe': (960, 540),  # 1280 x 720 at 30: the void's living room, behind its menu
}
# A PHONE'S (--phone -> Museum\loops\phone; Paths.phone): in the Tempest Zone the small two still took 11 ms of processor a frame
PHONE = {'t2k_logo': (672, 288), 't4k_logo': (480, 270), 't3k_logo': (480, 270), 't2k_attract': (480, 360),
         'colourspace_wall': (640, 360, 25), 'neonrev_25': (640, 360), 'space_giraffe': (640, 360),
         'arcade_akka': (480, 270), 'arcade_irobot': (480, 270), 'arcade_polybius': (480, 270), 'arcade_pong': (384, 288), 'arcade_defender': (384, 288)}
WIDEST = 960                      # the screens' loops: their own size up to this, at FPS


if TO_PHONE: FILMS = PHONE


def theora_size(path):
    b = open(path, 'rb').read(4096)
    i = b.find(b'\x80theora')
    h = b[i + 7:]
    return int.from_bytes(h[7:10], 'big'), int.from_bytes(h[10:13], 'big')


def screen_loops():
    d = os.path.join(ROOT, 'Museum', 'loops')
    return sorted(f[:-4] for f in os.listdir(d) if f.endswith('_native.ogv'))


def small(name):
    src = os.path.join(ROOT, 'Museum', 'loops', name + '.ogv')
    if name in FILMS:
        W, H = FILMS[name][:2]
        fps = FILMS[name][2] if len(FILMS[name]) > 2 else FPS
    else:
        W, H = theora_size(src)
        if W > WIDEST: W, H = WIDEST, round(H * WIDEST / W / 2) * 2
        fps = FPS
    out_dir = os.path.join(ROOT, 'Museum', 'loops', 'phone' if TO_PHONE else 'small')
    os.makedirs(out_dir, exist_ok=True)
    out = os.path.join(out_dir, name + '.ogv')
    if not NAMES and os.path.exists(out) and os.path.getmtime(out) >= os.path.getmtime(src):
        return
    override = os.path.join(ROOT, 'src', 'museum', 'override.cfg')
    open(override, 'w').write('[display]\nwindow/size/viewport_width.movie=%d\nwindow/size/viewport_height.movie=%d\n'
                              'window/size/viewport_width=%d\nwindow/size/viewport_height=%d\n\n[editor]\n'
                              'movie_writer/video_quality=0.85\nmovie_writer/ogv/encoding_speed=0\nmovie_writer/ogv/keyframe_interval=30\n' % (W, H, W, H))
    log = open(os.path.join(ROOT, 'logs', 'film_small_%s.txt' % name), 'w')
    try:
        subprocess.run([GODOT, '--path', os.path.join(ROOT, 'src', 'museum'), 'res://film.tscn', '--resolution', '%dx%d' % (W, H),
                        '--write-movie', out, '--fixed-fps', str(fps), '--', '--ogv=' + src], stdout=log, stderr=subprocess.STDOUT, check=True)
    finally:
        os.remove(override)
    print('%-12s %d x %d at %d -> %s (%.1f MB, was %.1f)' % (name, W, H, fps, out, os.path.getsize(out) / 1e6, os.path.getsize(src) / 1e6))


for n in NAMES or list(FILMS) + ([] if TO_PHONE else screen_loops()):
    small(n)
