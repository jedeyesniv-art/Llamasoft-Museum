"""The lawn a new save starts with: Museum\\lawn\\ (six files, not in git) - the Hover Bovver game's two states and the
museum's kept copies of its lawn and house (src/museum/main.gd A NEW SAVE'S LAWN).

  python -I tools/museum/lawn_seed.py     about a minute and a half; a museum window opens off the screen

Two runs on an empty save: the museum plays the game to its first lawn (the two states), then - started again with
them - keeps its pictures of the lawn and the house; each quits by itself when its files are written. Make them again after
a change to the native Hover Bovver's saved states (src/native/c64lite.cpp) or to the CRT look the kept screen shows.
"""
import os
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GODOT = os.path.join(ROOT, 'third_party', 'godot', 'Godot_v4.8-stable_win64_console.exe')
SET = ['exhibit_start.state', 'exhibit_state1.state', 'lawn_start.c64s', 'lawn_house.png', 'lawn_house.cells', 'lawn_screen.png']


def main():
    ud = os.path.join(ROOT, 'logs', 'lawn_seed')
    shutil.rmtree(ud, ignore_errors=True)
    for _ in range(2):
        subprocess.run([GODOT, '--path', os.path.join(ROOT, 'src', 'museum'), '--',
                        '--x=nointro,lawnmake,warp2,win1280x800,aside', '--quit-after=9000', '--userdata=' + ud],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=150)
    made = os.path.join(ud, 'hover_bovver_lawn')
    missing = [f for f in SET if not os.path.exists(os.path.join(made, f))]
    if missing:
        print('not made: ' + ', '.join(missing))
        return 1
    out = os.path.join(ROOT, 'Museum', 'lawn')
    os.makedirs(out, exist_ok=True)
    for f in SET:
        shutil.copyfile(os.path.join(made, f), os.path.join(out, f))
    print('made', out)
    return 0


if __name__ == '__main__':
    sys.exit(main())
