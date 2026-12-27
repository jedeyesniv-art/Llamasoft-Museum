"""A release's lists for the launcher's updater (src/update/update.h).

    python -I tools/release_manifest.py installed <release folder> <version> <collection|museum>
        before zipping: Collection\\installed.tsv, the files this release puts down (its sizes and SHA-256)
    python -I tools/release_manifest.py zip <release zip> <out folder>
        after: files-<edition>-<version>.tsv (the same, with where each file lies in the zip) and latest-<edition>.tsv
        (what the launchers ask for: the version, its notes from res\\changes.txt). These two and the zip are the
        GitHub release's files, its tag v<version>.
    python -I tools/release_manifest.py apk <LlamasoftMuseum-x.y.z.apk> <version> <out folder>
        latest-android.tsv: the same for the app (its .apk's name, size and SHA-256). It goes on the release too.

A list holds no Game Files\\ and no userdata\\: the updater would refuse it.
"""
import hashlib, os, struct, sys, zipfile
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
HEAD = 'llamasoft-museum-files\t1'
LIST = 'Collection/installed.tsv'


def sha(path):
    with open(path, 'rb') as f: return hashlib.file_digest(f, 'sha256').hexdigest()


def write(path, lines):
    with open(path, 'w', encoding='utf-8', newline='\n') as f: f.write('\n'.join(lines) + '\n')


def notes(version):
    """res\\changes.txt: "= 1.0.1" and the lines under it."""
    out, on = [], False
    for l in open(os.path.join(ROOT, 'res', 'changes.txt'), encoding='utf-8'):
        l = l.rstrip()
        if l.startswith('='): on = l[1:].strip() == version
        elif on and l and not l.startswith('#'): out.append(l)
    return out


def installed(top, version, edition):
    paths = []
    for d, _, fs in os.walk(top):
        for f in fs:
            r = os.path.relpath(os.path.join(d, f), top).replace('\\', '/')
            if r != LIST and not r.lower().startswith('game files/'): paths.append(r)
    bad = [r for r in paths if 'userdata' in r.lower().split('/')]
    if bad: sys.exit('saves in the release: ' + bad[0])
    paths.sort()
    with ThreadPoolExecutor(8) as ex: shas = list(ex.map(lambda r: sha(os.path.join(top, r)), paths))
    write(os.path.join(top, LIST), [HEAD, 'version\t' + version, 'edition\t' + edition] +
          ['file\t%d\t%s\t0\t0\t0\t%s' % (os.path.getsize(os.path.join(top, r)), s, r) for r, s in zip(paths, shas)])
    print('installed.tsv: %s %s, %d files' % (version, edition, len(paths)))


def of_zip(path, out):
    z = zipfile.ZipFile(path)
    folder = z.infolist()[0].filename.split('/')[0] + '/'
    lines = z.read(folder + LIST).decode('utf-8').splitlines()
    head = dict(l.split('\t') for l in lines[1:3])
    version, edition = head['version'], head['edition']
    made = lines[:3] + ['zip\t' + os.path.basename(path)]
    with open(path, 'rb') as f:
        for l in lines[3:]:
            _, size, digest, _, _, _, name = l.split('\t')
            i = z.getinfo(folder + name)
            f.seek(i.header_offset)
            h = f.read(30)
            if h[:4] != b'PK\3\4' or i.file_size != int(size) or i.compress_type not in (0, 8): sys.exit('not as listed: ' + name)
            at = i.header_offset + 30 + sum(struct.unpack('<HH', h[26:30]))
            made.append('\t'.join(['file', size, digest, str(at), str(i.compress_size), str(i.compress_type), name]))
    os.makedirs(out, exist_ok=True)
    files = 'files-%s-%s.tsv' % (edition, version)
    write(os.path.join(out, files), made)
    n = notes(version)
    if not n: print('WARNING: res\\changes.txt says nothing about', version)
    write(os.path.join(out, 'latest-%s.tsv' % edition), ['llamasoft-museum-latest\t1', 'version\t' + version, 'tag\tv' + version,
          'files\t%s\t%s' % (files, sha(os.path.join(out, files)))] + ['new\t' + l for l in n])
    print('%s, latest-%s.tsv: version %s, %d files' % (files, edition, version, len(made) - 4))


def of_apk(path, version, out):
    os.makedirs(out, exist_ok=True)
    n = notes(version)
    if not n: print('WARNING: res\\changes.txt says nothing about', version)
    write(os.path.join(out, 'latest-android.tsv'), ['llamasoft-museum-latest\t1', 'version\t' + version, 'tag\tv' + version,
          'apk\t%s\t%d\t%s' % (os.path.basename(path), os.path.getsize(path), sha(path))] + ['new\t' + l for l in n])
    print('latest-android.tsv: version %s' % version)


if __name__ == '__main__':
    if len(sys.argv) == 5 and sys.argv[1] == 'installed': installed(*sys.argv[2:])
    elif len(sys.argv) == 4 and sys.argv[1] == 'zip': of_zip(*sys.argv[2:])
    elif len(sys.argv) == 5 and sys.argv[1] == 'apk': of_apk(*sys.argv[2:])
    else: sys.exit(__doc__)
