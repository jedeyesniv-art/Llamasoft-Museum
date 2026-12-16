"""A VR game as an exhibit in the museum (src/vrexhibit): makes the museum's own COPY of Minotaur Arcade Volume 1 from
the Steam install (bring-your-own: never shipped, never in git) with our stand-ins beside it:
  openvr_api.dll, xinput1_4.dll  (build\\vrexhibit: the museum as the headset and as the pad)
  opengl32.dll                   (build\\ma: the Gridrunner Collection's mod - the game's launcher skipped, its shaders
                                  fixed for NVIDIA) + gr2018_launch.txt (start = vr, a window)
The Steam install is not touched.

    python -I tools/vrexhibit/prepare.py [the game's folder]     -> Museum\\vr\\minotaur_arcade
"""
import os, shutil, sys
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
SRC = sys.argv[1] if len(sys.argv) > 1 else r'C:\Program Files (x86)\Steam\steamapps\common\Minotaur Arcade Volume 1'
OUT = os.path.join(ROOT, 'Museum', 'vr', 'minotaur_arcade')
OURS = {'openvr_api.dll', 'xinput1_4.dll', 'opengl32.dll', 'd3d11.dll', 'gr2018_launch.txt'}
if not os.path.isfile(os.path.join(SRC, 'MinotaurArcade.exe')):
    sys.exit('no MinotaurArcade.exe in ' + SRC)
os.makedirs(OUT, exist_ok=True)
for name in os.listdir(SRC):
    a = os.path.join(SRC, name)
    if os.path.isfile(a) and name.lower() not in OURS:
        b = os.path.join(OUT, name)
        if not os.path.isfile(b) or os.path.getsize(a) != os.path.getsize(b) or os.path.getmtime(a) > os.path.getmtime(b):
            shutil.copy2(a, b)
for folder, names in (('vrexhibit', ('openvr_api.dll', 'xinput1_4.dll')), ('ma', ('opengl32.dll',))):
    for name in names:
        a = os.path.join(ROOT, 'build', folder, name)
        if not os.path.isfile(a): sys.exit('not built: ' + a)
        shutil.copy2(a, os.path.join(OUT, name))
with open(os.path.join(OUT, 'gr2018_launch.txt'), 'w', newline='\n') as f:
    f.write('# The museum\'s copy (tools/vrexhibit/prepare.py): straight into VR mode, in a window.\n'
            'mode = last\nfullscreen = 0\nstart = vr\n')
print('the museum\'s copy:', OUT)
for name in sorted(os.listdir(OUT)): print('  %-22s %9d' % (name, os.path.getsize(os.path.join(OUT, name))))
