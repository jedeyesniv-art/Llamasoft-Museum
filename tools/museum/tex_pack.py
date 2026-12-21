"""THE PACKED TEXTURES (src/museum/look.gd): the museum's surfaces, pictures and models' pictures compressed once for
the graphics card -> Museum\\packed\\ (owner 2026-12-21, the Steam Deck: "still a large stutter entering the Neon
Void" - the museum held 5 GB of textures, every picture 4 bytes a pixel, and the Deck's GPU shares its 16 GB; the
Deck swapped). The work is tools/museum/tex_pack.gd's, run by Godot's editor (the exported museum cannot compress).

    python -I tools/museum/tex_pack.py              what is missing or older than its source
    python -I tools/museum/tex_pack.py --all        all of it again
    python -I tools/museum/tex_pack.py --only=crt_tv   (those whose path has that in it)

Museum\\ is never in git; the packaging ships Museum\\packed with the rest (tools/package_collection.ps1).
"""
import os, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
GODOT = os.path.join(ROOT, 'third_party', 'godot', 'Godot_v4.8-stable_win64_console.exe')

if __name__ == '__main__':
    if not os.path.exists(GODOT):
        sys.exit('no Godot: bash tools/get_third_party.sh')
    args = [GODOT, '--headless', '--path', os.path.join(ROOT, 'src', 'museum'), '-s', os.path.join(HERE, 'tex_pack.gd'),
            '--', '--root=' + ROOT] + sys.argv[1:]
    sys.exit(subprocess.run(args).returncode)
