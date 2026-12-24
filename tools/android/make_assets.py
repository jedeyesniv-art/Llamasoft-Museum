"""The files the Android app carries -> build-android/assets (app.zip, app.version, app.size) and its icon -> build-android/res.
The app unpacks app.zip into its own folder at its first start and after an update (SetupActivity.java): that folder is
what Collection\\ is in a PC play folder, so its layout is tools/package_collection.ps1's.
usage: make_assets.py [--no-games] [--no-documents]
  --no-games: without the game files (the player adds them: Menu > Add game files)"""
import hashlib, os, shutil, subprocess, sys, tempfile, zipfile

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
OUT = os.path.join(ROOT, 'build-android')
# the game files whose programs are in the app so far (tools/gamefiles.py's table: where each goes)
GAMES = ('Vic/', 'C64/', 'ZX/', 'Atari8/', 'Gridrunner/', 'Atari/', 'Lightsynth/', 'Minotaur/')
# the programs, by the names the launcher looks for (they are lib*.so here): an empty file each, where it is on a PC
PROGRAMS = ('retro8.exe', 'llamatron.exe', 'd2k.exe', 'sgr.exe', 'lightsynth\\psychedelia.exe', 'lightsynth\\colourspace.exe',
            'lightsynth\\vlm.exe', 'lightsynth\\vlm2.exe', 'lightsynth\\Trip-A-Tron\\tripatron.exe', 'tempest/t2k.exe', 'tempest/t2k_native.exe', 'tempest/t3k.exe', 'grpp\\grpp_enhanced.exe')
STORED = ('.png', '.webp', '.jpg', '.zip', '.ogg')


def tree(folder, to, skip=()):
    for d, _, files in os.walk(folder):
        for f in sorted(files):
            path = os.path.join(d, f)
            rel = os.path.relpath(path, folder).replace(os.sep, '/')
            if not rel.startswith(tuple(skip) or ('\0',)):
                yield path, to + rel


def main():
    files = []
    files += tree(os.path.join(ROOT, 'art', 'panels'), 'art/')
    files += tree(os.path.join(ROOT, 'art', 'sounds'), 'sounds/')
    files += tree(os.path.join(ROOT, 'Atari', 'd2k_art'), 'd2k_art/')
    files += tree(os.path.join(ROOT, 'build', 'roms'), 'roms/')
    files += tree(os.path.join(ROOT, 'build', 'system'), 'system/')
    files += tree(os.path.join(ROOT, 'third_party', 'grpp', 'assets'), 'grpp/assets/')
    files += [(os.path.join(ROOT, 'res', f), f) for f in ('gamefiles.tsv', 'credits.txt')]
    if '--no-documents' not in sys.argv:
        files += tree(os.path.join(ROOT, 'Museum', 'documents'), 'documents/')
    if '--no-games' not in sys.argv:
        missing = []
        for line in open(os.path.join(ROOT, 'res', 'gamefiles.tsv'), encoding='utf-8'):
            p = line.rstrip('\n').split('\t')
            if line.startswith('#') or len(p) < 4 or p[0] != 'ship' or not p[3].startswith(GAMES) or '/d2k_art/' in p[3] or p[3].startswith('Minotaur/MinotaurRescueVR/'):
                continue
            path = os.path.join(ROOT, *p[3].split('/'))
            files.append((path, 'library/' + p[3])) if os.path.exists(path) else missing.append(p[3])
        if missing:
            print('not here, so not packed:', *missing, sep='\n  ')
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run([sys.executable, '-I', os.path.join(ROOT, 'tools', 'games_text.py'), 'ship', os.path.join(tmp, 'games')],
                       check=True, stdout=subprocess.DEVNULL)
        files += tree(os.path.join(tmp, 'games'), 'games/')
        subprocess.run([sys.executable, '-I', os.path.join(ROOT, 'tools', 'licences.py'), os.path.join(tmp, 'licences'), '--edition=android'], check=True)
        files += tree(os.path.join(tmp, 'licences'), 'licences/')
        write(files)
    # touchHLE's own files, read out of the app (its paths.rs ResourceFile)
    hle = os.path.join(ROOT, 'third_party', 'touchhle')
    for name in ('touchHLE_dylibs', 'touchHLE_fonts'):
        shutil.copytree(os.path.join(hle, name), os.path.join(OUT, 'assets', name), dirs_exist_ok=True)
    shutil.copy(os.path.join(hle, 'touchHLE_default_options.txt'), os.path.join(OUT, 'assets'))
    # OpenMinotaur's games: its own archive, read out of the app where it lies
    mino = os.path.join(ROOT, 'third_party', 'openminotaur')
    subprocess.run([sys.executable, '-I', os.path.join(mino, 'tools', 'bundle_game_assets.py'), '--source',
                    os.path.join(mino, 'assets', 'games'), '--archive', os.path.join(OUT, 'assets', 'game-assets.zip')], check=True)
    icon()


def write(files):
    assets = os.path.join(OUT, 'assets')
    os.makedirs(assets, exist_ok=True)
    seen, digest, total = set(), hashlib.sha256(), 0
    with zipfile.ZipFile(os.path.join(assets, 'app.zip'), 'w') as z:
        for name in PROGRAMS:
            digest.update(name.encode())
            z.writestr(entry(name), b'')
        for path, name in sorted(files, key=lambda f: f[1]):
            if name in seen:
                continue
            seen.add(name)
            data = open(path, 'rb').read()
            digest.update(name.encode() + b'\0' + data)
            total += len(data)
            z.writestr(entry(name), data, zipfile.ZIP_STORED if name.lower().endswith(STORED) else zipfile.ZIP_DEFLATED)
    open(os.path.join(assets, 'app.version'), 'w').write(digest.hexdigest()[:32])
    open(os.path.join(assets, 'app.size'), 'w').write(str(total))
    print('%d files, %.0f MB; app.zip %.0f MB' % (len(seen), total / 1e6, os.path.getsize(os.path.join(assets, 'app.zip')) / 1e6))


def entry(name):
    z = zipfile.ZipInfo(name, (2026, 1, 1, 0, 0, 0))   # (the same files: the same zip)
    z.filename = name   # (a \ kept: the launcher's own names have them)
    return z


def icon():
    from PIL import Image
    src = Image.open(os.path.join(ROOT, 'art', 'steam', 'icon_256.png')).convert('RGBA')
    for dpi, size in (('mdpi', 48), ('hdpi', 72), ('xhdpi', 96), ('xxhdpi', 144), ('xxxhdpi', 192)):
        d = os.path.join(OUT, 'res', 'mipmap-' + dpi)
        os.makedirs(d, exist_ok=True)
        src.resize((size, size), Image.LANCZOS).save(os.path.join(d, 'ic_launcher.png'))


if __name__ == '__main__':
    main()
