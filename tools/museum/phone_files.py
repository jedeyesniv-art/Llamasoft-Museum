"""The museum's files for Android: one zip for the GitHub release and the list of it the .apk carries (src/android/museum_files.h).

    python -I tools/museum/phone_files.py <a release's Collection\\museum\\files> <tag, as v1.4.0> [out folder: dist]
        -> <out>\\LlamasoftMuseum-Android-museum-<version>.zip, build-android\\museum\\list\\museum_files.tsv (then build the .apk)

A PC release's files, with a phone's own in place of some: Museum\\packed_phone for packed (tex_phone.py), and each film the smallest
copy made of it (Museum\\loops\\phone, small: film_small.py) under the film's own name - a phone never plays the others. Not the
theatre's films (films/): the app has no player for them (filmbox).
Nothing changed since the list there: that list stays, its zip the older release's - no new download for anyone, no new zip to put up.
"""
import hashlib, os, struct, sys, zipfile
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
IN = 'Collection/museum/files/'
STORED = ('.ogv', '.ogg', '.webp', '.jpg', '.jpeg', '.png', '.mp4', '.film')   # (packed already)


def tree(top):
    return {os.path.relpath(os.path.join(d, f), top).replace('\\', '/'): os.path.join(d, f) for d, _, fs in os.walk(top) for f in fs}


def main():
    src, tag = os.path.abspath(sys.argv[1]), sys.argv[2]
    out = sys.argv[3] if len(sys.argv) > 3 else os.path.join(ROOT, 'dist')
    version = tag.lstrip('v')
    museum = os.path.join(ROOT, 'Museum')
    files = {r: p for r, p in tree(src).items() if not r.startswith(('packed/', 'packed_phone/', 'loops/small/', 'loops/phone/', 'films/'))}
    files.update({'packed_phone/' + r: p for r, p in tree(os.path.join(museum, 'packed_phone')).items()})
    # (a texture made for a model or picture that is not shipped: left out, as ship_pictures.py does)
    shipped = tree(os.path.join(src, 'packed'))
    lost = [r for r in files if r.startswith('packed_phone/') and r[13:].rsplit('.', 1)[0] + '.dds' not in shipped]
    for r in lost: del files[r]
    missing = [r for r in shipped if 'packed_phone/' + r.rsplit('.', 1)[0] + '.tex' not in files]
    if missing: sys.exit('no phone copy of %d textures (tex_phone.py): %s ...' % (len(missing), missing[0]))
    smaller = 0
    for r in [r for r in files if r.startswith('loops/') and r.count('/') == 1 and r.endswith('.ogv')]:
        for d in ('phone', 'small'):
            p = os.path.join(museum, 'loops', d, r[6:])
            if os.path.isfile(p): files[r] = p; smaller += 1; break
    with ThreadPoolExecutor(8) as ex:
        shas = dict(zip(files, ex.map(lambda p: hashlib.file_digest(open(p, 'rb'), 'sha256').hexdigest(), files.values())))
    listing = os.path.join(ROOT, 'build-android', 'museum', 'list', 'museum_files.tsv')
    if os.path.isfile(listing):
        had = {}
        for l in open(listing, encoding='utf-8'):
            v = l.rstrip('\n').split('\t')
            if v[0] == 'file': had[v[6]] = v[2]
        if had == {IN + r: s for r, s in shas.items()}:
            print('nothing changed: the list stays (%s)' % listing); return
    name = 'LlamasoftMuseum-Android-museum-%s.zip' % version
    os.makedirs(out, exist_ok=True)
    path = os.path.join(out, name)
    # (by folder and kind: neighbours in the zip are fetched in one go)
    with zipfile.ZipFile(path, 'w') as z:
        for r in sorted(files):
            i = zipfile.ZipInfo(IN + r, (2026, 1, 1, 0, 0, 0))
            i.compress_type = zipfile.ZIP_STORED if r.lower().endswith(STORED) else zipfile.ZIP_DEFLATED
            with open(files[r], 'rb') as f: z.writestr(i, f.read(), compresslevel=9)
    lines = ['llamasoft-museum-files\t1', 'version\t' + version, 'edition\tphone', 'zip\t' + name, 'tag\t' + tag]
    with zipfile.ZipFile(path) as z, open(path, 'rb') as f:
        for r in sorted(files):
            i = z.getinfo(IN + r)
            f.seek(i.header_offset)
            h = f.read(30)
            at = i.header_offset + 30 + sum(struct.unpack('<HH', h[26:30]))
            lines.append('\t'.join(['file', str(i.file_size), shas[r], str(at), str(i.compress_size), str(i.compress_type), IN + r]))
    os.makedirs(os.path.dirname(listing), exist_ok=True)
    with open(listing, 'w', encoding='utf-8', newline='\n') as f: f.write('\n'.join(lines) + '\n')
    print('%s: %.0f MB (%.0f unpacked), %d files; %d films smaller, %d textures of nothing shipped left out' % (
        name, os.path.getsize(path) / 1e6, sum(os.path.getsize(p) for p in files.values()) / 1e6, len(files), smaller, len(lost)))


main()
