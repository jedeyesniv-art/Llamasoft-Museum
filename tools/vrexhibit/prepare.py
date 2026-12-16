"""A VR game as an exhibit in the museum (src/vrexhibit): makes the museum's own COPY of a game from the Steam install
(bring-your-own: never shipped, never in git) with our stand-ins beside it. The Steam install is not touched.

  minotaur_arcade   Minotaur Arcade Volume 1 (Goat Up VR)   -> Museum\\vr\\minotaur_arcade
      openvr_api.dll, xinput1_4.dll  (build\\vrexhibit: the museum as the headset and as the pad)
      opengl32.dll                   (build\\ma: the Gridrunner Collection's mod - the game's launcher skipped, its
                                      shaders fixed for NVIDIA) + gr2018_launch.txt (start = vr, a window)
  polybius          Polybius                                -> Museum\\vr\\polybius
      openvr_api.dll                 (build\\vrexhibit\\1.8: it asks for OpenVR 1.8's interfaces), xinput1_4.dll
      (its 1.7 GB of data is hard-linked, not copied, where the disk allows)

    python -I tools/vrexhibit/prepare.py [minotaur_arcade | polybius] [the game's folder]
"""
import os, shutil, sys
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
STEAM = r'C:\Program Files (x86)\Steam\steamapps\common'
GAMES = {
    'minotaur_arcade': dict(src='Minotaur Arcade Volume 1', exe='MinotaurArcade.exe',
                            ours=(('vrexhibit', 'openvr_api.dll'), ('vrexhibit', 'xinput1_4.dll'), ('ma', 'opengl32.dll')),
                            skip={'d3d11.dll', 'gr2018_launch.txt'}),
    'polybius': dict(src='POLYBIUS', exe='Polybius.exe',
                     ours=(('vrexhibit/1.8', 'openvr_api.dll'), ('vrexhibit', 'xinput1_4.dll')),
                     skip={'openvr_api.dll.sig', 'steam_api.lib', 'steam_api64.lib'}),
}
game = sys.argv[1] if len(sys.argv) > 1 else 'minotaur_arcade'
if game not in GAMES: sys.exit('which game: ' + ' | '.join(GAMES))
G = GAMES[game]
SRC = sys.argv[2] if len(sys.argv) > 2 else os.path.join(STEAM, G['src'])
OUT = os.path.join(ROOT, 'Museum', 'vr', game)
ours = {name.lower() for _, name in G['ours']} | G['skip']
if not os.path.isfile(os.path.join(SRC, G['exe'])):
    sys.exit('no %s in %s' % (G['exe'], SRC))
os.makedirs(OUT, exist_ok=True)
for name in os.listdir(SRC):
    a = os.path.join(SRC, name)
    if os.path.isfile(a) and name.lower() not in ours:
        b = os.path.join(OUT, name)
        if not os.path.isfile(b) or os.path.getsize(a) != os.path.getsize(b) or os.path.getmtime(a) > os.path.getmtime(b):
            if os.path.isfile(b): os.remove(b)
            if os.path.getsize(a) > 64 << 20:
                try:
                    os.link(a, b)
                    print('  (hard-linked: %s)' % name)
                    continue
                except OSError:
                    print('  (copying %s, %d MB)' % (name, os.path.getsize(a) >> 20))
            shutil.copy2(a, b)
for folder, name in G['ours']:
    a = os.path.join(ROOT, 'build', folder, name)
    if not os.path.isfile(a): sys.exit('not built: ' + a)
    shutil.copy2(a, os.path.join(OUT, name))
if game == 'minotaur_arcade':
    with open(os.path.join(OUT, 'gr2018_launch.txt'), 'w', newline='\n') as f:
        f.write('# The museum\'s copy (tools/vrexhibit/prepare.py): straight into VR mode, in a window.\n'
                'mode = last\nfullscreen = 0\nstart = vr\n')
print('the museum\'s copy:', OUT)
for name in sorted(os.listdir(OUT)): print('  %-22s %10d' % (name, os.path.getsize(os.path.join(OUT, name))))
