"""A play folder's museum without its pictures twice (owner 2026-12-23: the release's size).

    python -I tools/museum/ship_pictures.py <the play folder's museum\\files>

Every surface, picture and model's picture is in Museum\\packed too, as the museum shows it (tex_pack.py). In the PLAY
FOLDER's copy only - Museum\\ here keeps everything:
  - a packed picture whose source is not shipped goes (the raw models');
  - a plain picture with its packed one goes (look.gd takes the packed one without it);
  - a model's own pictures become a dot each (Godot's glTF reader wants one there; look.gd puts the packed one in).
The files there are HARD LINKS to Museum\\'s: a changed one is taken away and written new, never written into.
Run it again: nothing more to do. It refuses any folder that is not a play folder's (no museum.exe beside it).
"""
import base64, json, os, re, struct, sys, urllib.parse, zlib

KEEP = ('art/cabs/',)          # (read as they are: arcade.gd _art)


def dot():                     # a 1 x 1 grey PNG
    def chunk(t, d): return struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d))
    return (b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', 1, 1, 8, 2, 0, 0, 0)) +
            chunk(b'IDAT', zlib.compress(b'\0\x80\x80\x80')) + chunk(b'IEND', b''))


DOT = dot()
# (the same as a JPEG, for a picture named .jpg: the reader goes by the name)
JPG = base64.b64decode(
    '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDABsSFBcUERsXFhceHBsgKEIrKCUlKFE6PTBCYFVlZF9VXVtqeJmBanGQc1tdhbWGkJ6j'
    'q62rZ4C8ybqmx5moq6T/wAALCAABAAEBAREA/8QAFAABAAAAAAAAAAAAAAAAAAAAAP/EABQQAQAAAAAAAAAAAAAAAAAAAAD/2gAI'
    'AQEAAD8AP//Z')


def put(path, data):           # (its time kept: look.gd compares it with the packed one's outside a play folder)
    t = os.stat(path)
    os.remove(path)
    with open(path, 'wb') as f: f.write(data)
    os.utime(path, ns=(t.st_atime_ns, t.st_mtime_ns))


def main():
    m = os.path.abspath(sys.argv[1])
    if not os.path.isfile(os.path.join(m, '..', 'museum.exe')) or not os.path.isdir(os.path.join(m, 'packed')):
        sys.exit('not a play folder\'s museum\\files: ' + m)
    size = lambda: sum(os.path.getsize(os.path.join(d, f)) for d, _, fs in os.walk(m) for f in fs)
    before = size()
    packed = {}
    for d, _, fs in os.walk(os.path.join(m, 'packed')):
        for f in fs:
            p = os.path.join(d, f)
            if f.endswith('.dds'): packed[os.path.relpath(p, os.path.join(m, 'packed')).replace('\\', '/')[:-4]] = p
    here = lambda r: os.path.join(m, *r.split('/'))
    gone = plain = dots = 0
    stale, models = [], {}
    for r, p in sorted(packed.items()):
        model = re.sub(r'\.(\d+)$', '', r)
        src = r if os.path.isfile(here(r)) else model if model != r and os.path.isfile(here(model)) else None
        if src is None:
            if not re.search(r'\.(glb|gltf)\.\d+$', r): continue      # (a plain picture already gone: an earlier run)
            os.remove(p)
            gone += 1
        elif os.path.getmtime(p) < os.path.getmtime(here(src)): stale.append(r)
        elif src != r: models.setdefault(model, set()).add(int(r.rsplit('.', 1)[1]))
        elif not r.startswith(KEEP):
            os.remove(here(r))
            plain += 1
    if stale: sys.exit('packed pictures older than their source - python -I tools/museum/tex_pack.py first: ' + ', '.join(stale[:5]))
    uses = {}                  # an outside picture -> is every model picture that is it packed?
    for model, idx in models.items():
        b = open(here(model), 'rb').read()
        if model.endswith('.gltf'):
            for i, im in enumerate(json.loads(b)['images']):
                if 'uri' in im and not im['uri'].startswith('data:'):
                    f = os.path.normpath(os.path.join(os.path.dirname(here(model)), urllib.parse.unquote(im['uri'])))
                    uses[f] = uses.get(f, True) and i in idx
            continue
        n, = struct.unpack_from('<I', b, 12)
        j = json.loads(b[20:20 + n])
        data = b[28 + n:28 + n + struct.unpack_from('<I', b, 20 + n)[0]]
        views = {im['bufferView'] for i, im in enumerate(j.get('images', [])) if i in idx and 'bufferView' in im}
        other = {im['bufferView'] for i, im in enumerate(j.get('images', [])) if i not in idx and 'bufferView' in im}
        views = {v for v in views - other if j['bufferViews'][v]['byteLength'] > len(DOT)}
        if not views: continue
        for im in j['images']:
            if im.get('bufferView') in views: im['mimeType'] = 'image/png'
        out = bytearray()
        for i, v in enumerate(j['bufferViews']):
            part = DOT if i in views else data[v.get('byteOffset', 0):v.get('byteOffset', 0) + v['byteLength']]
            out += b'\0' * (-len(out) % 4)
            v['byteOffset'], v['byteLength'] = len(out), len(part)
            out += part
        out += b'\0' * (-len(out) % 4)
        j['buffers'][0]['byteLength'] = len(out)
        t = json.dumps(j, separators=(',', ':'), ensure_ascii=False).encode()
        t += b' ' * (-len(t) % 4)
        put(here(model), struct.pack('<4sII', b'glTF', 2, 28 + len(t) + len(out)) + struct.pack('<I4s', len(t), b'JSON') + t +
            struct.pack('<I4s', len(out), b'BIN\0') + bytes(out))
        dots += len(views)
    for f, all_packed in uses.items():
        if all_packed and os.path.isfile(f) and os.path.getsize(f) > len(JPG):
            put(f, JPG if f.lower().endswith(('.jpg', '.jpeg')) else DOT)
            dots += 1
    print('museum pictures: %d plain ones and %d packed ones nobody reads left out, %d in models a dot: %d -> %d MB'
          % (plain, gone, dots, before / 1e6, size() / 1e6))


if __name__ == '__main__': main()
