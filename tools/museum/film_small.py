"""The Tempest Zone's films made small for the Steam Deck -> Museum\\loops\\small\\<name>.ogv (room4.gd, station.gd take
them on the Deck: Paths.film). Godot decodes a film on the museum's main thread, every frame of it whatever the frame
rate: the Zone's four full-size films took 33-44 ms of each Deck frame (owner 2026-12-21, the Deck's performance log;
4.3 ms on the PC). Each is played through once by src/museum/film.tscn --ogv under Godot's movie writer at the new size,
30 a second (the arcade's films were made 640 x 360 at 30 for the same reason - film_arcade.py).

    python -I tools/museum/film_small.py [name ...]   (none: all four)
"""
import os, subprocess, sys
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
GODOT = os.path.join(ROOT, 'third_party', 'godot', 'Godot_v4.8-stable_win64_console.exe')
FPS = 30
FILMS = {   # name: the small size (half each way; never stretched - the same shape as the full film)
    't2k_logo': (1008, 432),      # 2016 x 864 at 60
    't4k_logo': (640, 360),       # 1280 x 720 at 60
    't3k_logo': (640, 360),       # 1280 x 720 at 30
    't2k_attract': (640, 480),    # 640 x 480 at 60: the size kept (the Jaguar's picture on the TV), the rate halved
}


def small(name):
    W, H = FILMS[name]
    src = os.path.join(ROOT, 'Museum', 'loops', name + '.ogv')
    out_dir = os.path.join(ROOT, 'Museum', 'loops', 'small')
    os.makedirs(out_dir, exist_ok=True)
    out = os.path.join(out_dir, name + '.ogv')
    override = os.path.join(ROOT, 'src', 'museum', 'override.cfg')
    open(override, 'w').write('[display]\nwindow/size/viewport_width.movie=%d\nwindow/size/viewport_height.movie=%d\n'
                              'window/size/viewport_width=%d\nwindow/size/viewport_height=%d\n\n[editor]\n'
                              'movie_writer/video_quality=0.85\nmovie_writer/ogv/encoding_speed=0\nmovie_writer/ogv/keyframe_interval=30\n' % (W, H, W, H))
    log = open(os.path.join(ROOT, 'logs', 'film_small_%s.txt' % name), 'w')
    try:
        subprocess.run([GODOT, '--path', os.path.join(ROOT, 'src', 'museum'), 'res://film.tscn', '--resolution', '%dx%d' % (W, H),
                        '--write-movie', out, '--fixed-fps', str(FPS), '--', '--ogv=' + src], stdout=log, stderr=subprocess.STDOUT, check=True)
    finally:
        os.remove(override)
    print('%-12s %d x %d at %d -> %s (%.1f MB, was %.1f)' % (name, W, H, FPS, out, os.path.getsize(out) / 1e6, os.path.getsize(src) / 1e6))


for n in sys.argv[1:] or list(FILMS):
    small(n)
