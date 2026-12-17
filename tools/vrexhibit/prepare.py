"""A VR game as an exhibit in the museum (src/vrexhibit): makes the museum's own COPY of a game from the Steam install
(bring-your-own: never shipped, never in git) with our stand-ins beside it. The Steam install is not touched.

  minotaur_arcade   Minotaur Arcade Volume 1 (Goat Up VR)   -> Museum\\vr\\minotaur_arcade
      openvr_api.dll, xinput1_4.dll  (build\\vrexhibit: the museum as the headset and as the pad)
      opengl32.dll                   (build\\ma: the Gridrunner Collection's mod - the game's launcher skipped, its
                                      shaders fixed for NVIDIA) + gr2018_launch.txt (start = vr, a window)
  polybius          Polybius                                -> Museum\\vr\\polybius
      openvr_api.dll                 (build\\vrexhibit\\1.8: it asks for OpenVR 1.8's interfaces), xinput1_4.dll
      (its 1.7 GB of data is hard-linked, not copied, where the disk allows)

  moose_life        Moose Life                              -> Museum\\vr\\moose_life
      openvr_api.dll                 (build\\vrexhibit\\1.8: the same interfaces as Polybius; its launcher is Polybius's
                                      dialog - the stand-in presses its "VR Mode"), xinput1_4.dll
      (its 800 MB 001.larch hard-linked, not copied, where the disk allows)
  akka_arrh, i_robot  Akka Arrh, I, Robot (flat games: no VR on the PC)  -> Museum\\vr\\akka_arrh, i_robot
      xinput1_4.dll  (GLFW loads it: with the museum in its environment it loads openvr_api.dll beside it, whose flat
      mode is the exhibit - the arcade room's cabinets), openvr_api.dll, steam_appid.txt (run from the copy, not
      through Steam: Steam itself must be running)
  txk               TxK's 2015 VR demo (Tempest\\TxK VR Demo)  -> Museum\\vr\\txk\\txk_pc\\Game
      made by Frogacuda's TxKLauncher (--launch vr: it writes the patched copy, TxK-Stereo-Capture.exe, before it looks
      for a headset - with none it then stops); our TxK helper (build\\tempest\\txkpc\\xinput1_3.dll) put beside it

    python -I tools/vrexhibit/prepare.py [minotaur_arcade | polybius | moose_life | akka_arrh | i_robot | txk] [the game's folder]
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
    'akka_arrh': dict(src='Akka Arrh', exe='Project-A.exe', appid='2005680',
                      ours=(('vrexhibit', 'openvr_api.dll'), ('vrexhibit', 'xinput1_4.dll')), skip=set()),
    'i_robot': dict(src='I_Robot', exe='Project-I.exe', appid='2932910',
                    ours=(('vrexhibit', 'openvr_api.dll'), ('vrexhibit', 'xinput1_4.dll')), skip=set()),
    'moose_life': dict(src='MLBeta01', exe='MooselifeGL.exe',
                       ours=(('vrexhibit/1.8', 'openvr_api.dll'), ('vrexhibit', 'xinput1_4.dll')),
                       skip={'openvr_api.dll.sig', 'debug_log.txt'}),
}
game = sys.argv[1] if len(sys.argv) > 1 else 'minotaur_arcade'
if game == 'txk':
    import subprocess
    src = sys.argv[2] if len(sys.argv) > 2 else os.path.join(ROOT, 'Tempest', 'TxK VR Demo')
    data = os.path.join(ROOT, 'Museum', 'vr', 'txk', 'txk_pc')
    launcher = os.path.join(src, 'TxKLauncher.exe')
    if not os.path.isfile(launcher): sys.exit('no TxKLauncher.exe in ' + src)
    subprocess.run([launcher, '--launch', 'vr', '--source', src, '--data-dir', data], timeout=300)
    exe = os.path.join(data, 'Game', 'TxK-Stereo-Capture.exe')
    if not os.path.isfile(exe): sys.exit('TxKLauncher made no ' + exe)
    helper = os.path.join(ROOT, 'build', 'tempest', 'txkpc', 'xinput1_3.dll')
    if not os.path.isfile(helper): sys.exit('not built: ' + helper)
    shutil.copy2(helper, os.path.join(data, 'Game', 'xinput1_3.dll'))
    print("the museum's copy:", os.path.dirname(exe))
    sys.exit(0)
if game not in GAMES: sys.exit('which game: ' + ' | '.join(GAMES))
G = GAMES[game]
SRC = sys.argv[2] if len(sys.argv) > 2 else os.path.join(STEAM, G['src'])
OUT = os.path.join(ROOT, 'Museum', 'vr', game)
ours = {name.lower() for _, name in G['ours']} | G['skip']
if not os.path.isfile(os.path.join(SRC, G['exe'])):
    sys.exit('no %s in %s' % (G['exe'], SRC))
os.makedirs(OUT, exist_ok=True)
names = []   # (the game's files, its folders' too - Akka Arrh's and I, Robot's Assets)
for d, _, fs in os.walk(SRC):
    for f in fs:
        names.append(os.path.relpath(os.path.join(d, f), SRC))
for name in names:
    a = os.path.join(SRC, name)
    if name.lower() not in ours:
        b = os.path.join(OUT, name)
        os.makedirs(os.path.dirname(b), exist_ok=True)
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
if G.get('appid'):
    with open(os.path.join(OUT, 'steam_appid.txt'), 'w', newline='\n') as f: f.write(G['appid'])
if game == 'minotaur_arcade':
    with open(os.path.join(OUT, 'gr2018_launch.txt'), 'w', newline='\n') as f:
        f.write('# The museum\'s copy (tools/vrexhibit/prepare.py): straight into VR mode, in a window.\n'
                'mode = last\nfullscreen = 0\nstart = vr\n')
print('the museum\'s copy:', OUT)
for name in sorted(os.listdir(OUT)):
    if os.path.isdir(os.path.join(OUT, name)): print('  %-22s (a folder)' % name); continue
    print('  %-22s %10d' % (name, os.path.getsize(os.path.join(OUT, name))))
